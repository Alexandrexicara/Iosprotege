import "dotenv/config";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import rateLimit from "express-rate-limit";
import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import { randomBytes, randomInt, createHash } from "node:crypto";
import { Pool } from "pg";
import { z } from "zod";

const app = express();
const port = Number(process.env.PORT ?? 3000);
const jwtSecret = process.env.JWT_SECRET;
const databaseUrl = process.env.DATABASE_URL;
if (!jwtSecret || jwtSecret.length < 32) throw new Error("JWT_SECRET precisa ter ao menos 32 caracteres.");
if (!databaseUrl) throw new Error("DATABASE_URL não configurada.");
const pool = new Pool({ connectionString: databaseUrl, ssl: process.env.PGSSLMODE === "disable" ? false : { rejectUnauthorized: false } });

app.set("trust proxy", 1);
app.use(helmet());
const allowedOrigins = process.env.CORS_ORIGIN?.split(",").map(value => value.trim()).filter(Boolean) ?? [];
if (process.env.NODE_ENV === "production" && allowedOrigins.length === 0) throw new Error("CORS_ORIGIN deve conter o domínio HTTPS da central.");
app.use(cors({ origin: (origin, callback) => {
  if (!origin || allowedOrigins.includes(origin)) return callback(null, true);
  return callback(new Error("Origin not allowed"), false);
} }));
app.use(express.json({ limit: "32kb" }));
app.use("/v1/auth", rateLimit({ windowMs: 15 * 60 * 1000, limit: 30, standardHeaders: true, legacyHeaders: false }));

const hash = (value: string) => createHash("sha256").update(value).digest("hex");
const token = () => randomBytes(32).toString("base64url");
const schema = `
CREATE TABLE IF NOT EXISTS users (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), email TEXT UNIQUE NOT NULL,
 password_hash TEXT NOT NULL, created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS devices (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(), user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 name TEXT NOT NULL, platform TEXT NOT NULL DEFAULT 'ios', device_token_hash TEXT UNIQUE,
 pairing_code_hash TEXT, pairing_expires_at TIMESTAMPTZ, paired_at TIMESTAMPTZ,
 last_seen_at TIMESTAMPTZ, created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS locations (
 id BIGSERIAL PRIMARY KEY, device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
 latitude DOUBLE PRECISION NOT NULL, longitude DOUBLE PRECISION NOT NULL,
 accuracy_meters DOUBLE PRECISION, recorded_at TIMESTAMPTZ NOT NULL, received_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS locations_device_time_idx ON locations(device_id, recorded_at DESC);
CREATE TABLE IF NOT EXISTS device_commands (
 id BIGSERIAL PRIMARY KEY, device_id UUID NOT NULL REFERENCES devices(id) ON DELETE CASCADE,
 command TEXT NOT NULL CHECK (command IN ('alarm')), status TEXT NOT NULL DEFAULT 'pending',
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(), acknowledged_at TIMESTAMPTZ
);
`;
await pool.query(schema);

type AuthRequest = express.Request & { userId?: string };
function requireUser(req: AuthRequest, res: express.Response, next: express.NextFunction) {
 const header = req.headers.authorization;
 if (!header?.startsWith("Bearer ")) return res.status(401).json({ error: "authentication_required" });
 try { const decoded = jwt.verify(header.slice(7), jwtSecret!) as { sub: string }; req.userId = decoded.sub; next(); }
 catch { return res.status(401).json({ error: "invalid_session" }); }
}
async function requireDevice(req: express.Request, res: express.Response, next: express.NextFunction) {
 const bearer = req.headers.authorization?.replace(/^Bearer /, "");
 if (!bearer) return res.status(401).json({ error: "device_token_required" });
 const result = await pool.query("SELECT id FROM devices WHERE device_token_hash=$1 AND paired_at IS NOT NULL", [hash(bearer)]);
 if (!result.rowCount) return res.status(401).json({ error: "invalid_device_token" });
 res.locals.deviceId = result.rows[0].id; next();
}

app.get("/health", async (_req, res) => {
 try { await pool.query("SELECT 1"); res.json({ status: "ok", service: "protegephone-api", database: "connected", version: "1.0.0" }); }
 catch { res.status(503).json({ status: "degraded", database: "unavailable" }); }
});

const authSchema = z.object({ email: z.string().email().max(254), password: z.string().min(10).max(128) });
app.post("/v1/auth/register", async (req, res) => {
 const parsed = authSchema.safeParse(req.body); if (!parsed.success) return res.status(400).json({ error: "invalid_registration", details: parsed.error.flatten() });
 try {
  const passwordHash = await bcrypt.hash(parsed.data.password, 12);
  const user = await pool.query("INSERT INTO users(email,password_hash) VALUES(lower($1),$2) RETURNING id,email", [parsed.data.email,passwordHash]);
  const accessToken = jwt.sign({}, jwtSecret!, { subject: user.rows[0].id, expiresIn: "12h" });
  res.status(201).json({ token: accessToken, user: user.rows[0] });
 } catch (e: any) { if (e.code === "23505") return res.status(409).json({ error: "email_already_registered" }); res.status(500).json({ error: "registration_failed" }); }
});
app.post("/v1/auth/login", async (req, res) => {
 const parsed = authSchema.safeParse(req.body); if (!parsed.success) return res.status(400).json({ error: "invalid_credentials" });
 const result = await pool.query("SELECT id,email,password_hash FROM users WHERE email=lower($1)", [parsed.data.email]);
 if (!result.rowCount || !(await bcrypt.compare(parsed.data.password,result.rows[0].password_hash))) return res.status(401).json({ error: "email_or_password_incorrect" });
 res.json({ token: jwt.sign({},jwtSecret!,{subject:result.rows[0].id,expiresIn:"12h"}), user:{id:result.rows[0].id,email:result.rows[0].email} });
});

app.post("/v1/devices", requireUser, async (req: AuthRequest, res) => {
 const parsed = z.object({ name:z.string().min(2).max(80) }).safeParse(req.body);
 if (!parsed.success) return res.status(400).json({error:"invalid_device_name"});
 const code = String(randomInt(100000,999999));
 const result = await pool.query("INSERT INTO devices(user_id,name,pairing_code_hash,pairing_expires_at) VALUES($1,$2,$3,now()+interval '15 minutes') RETURNING id,name,pairing_expires_at", [req.userId,parsed.data.name,hash(code)]);
 res.status(201).json({...result.rows[0],pairingCode:code,note:"Digite este código no app do iPhone. Ele expira em 15 minutos e só pode ser usado uma vez."});
});
app.use("/v1/device/pair", rateLimit({ windowMs: 15 * 60 * 1000, limit: 10, standardHeaders: true, legacyHeaders: false }));
app.post("/v1/device/pair", async (req,res) => {
 const parsed=z.object({code:z.string().regex(/^\d{6}$/)}).safeParse(req.body);
 if(!parsed.success) return res.status(400).json({error:"invalid_pairing_code"});
 const deviceToken=token();
 const result=await pool.query("UPDATE devices SET device_token_hash=$1,pairing_code_hash=NULL,pairing_expires_at=NULL,paired_at=now(),last_seen_at=now() WHERE pairing_code_hash=$2 AND pairing_expires_at>now() RETURNING id,name", [hash(deviceToken),hash(parsed.data.code)]);
 if(!result.rowCount) return res.status(400).json({error:"pairing_code_invalid_or_expired"});
 res.json({device:result.rows[0],deviceToken});
});

app.post("/v1/device/location", requireDevice, async (req,res) => {
 const parsed=z.object({latitude:z.number().min(-90).max(90),longitude:z.number().min(-180).max(180),accuracyMeters:z.number().min(0).max(100000).optional(),recordedAt:z.string().datetime()}).safeParse(req.body);
 if(!parsed.success) return res.status(400).json({error:"invalid_location"});
 const d=res.locals.deviceId;
 await pool.query("INSERT INTO locations(device_id,latitude,longitude,accuracy_meters,recorded_at) VALUES($1,$2,$3,$4,$5)",[d,parsed.data.latitude,parsed.data.longitude,parsed.data.accuracyMeters ?? null,parsed.data.recordedAt]);
 await pool.query("UPDATE devices SET last_seen_at=now() WHERE id=$1",[d]);
 res.status(202).json({accepted:true});
});
app.get("/v1/device/commands", requireDevice, async (_req,res) => {
 const d=res.locals.deviceId;
 const result=await pool.query("UPDATE device_commands SET status='sent' WHERE id=(SELECT id FROM device_commands WHERE device_id=$1 AND status='pending' ORDER BY id LIMIT 1) RETURNING id,command",[d]);
 await pool.query("UPDATE devices SET last_seen_at=now() WHERE id=$1",[d]);
 res.json({commands:result.rows});
});
app.post("/v1/device/commands/:id/ack", requireDevice, async (req,res) => {
 await pool.query("UPDATE device_commands SET status='acknowledged',acknowledged_at=now() WHERE id=$1 AND device_id=$2",[req.params.id,res.locals.deviceId]);
 res.json({acknowledged:true});
});

app.get("/v1/devices",requireUser,async(req:AuthRequest,res)=>{
 const result=await pool.query(`SELECT d.id,d.name,d.paired_at,d.last_seen_at,l.latitude,l.longitude,l.accuracy_meters,l.recorded_at
 FROM devices d LEFT JOIN LATERAL (SELECT latitude,longitude,accuracy_meters,recorded_at FROM locations WHERE device_id=d.id ORDER BY recorded_at DESC LIMIT 1) l ON true
 WHERE d.user_id=$1 ORDER BY d.created_at DESC`,[req.userId]);
 res.json({devices:result.rows});
});
app.get("/v1/devices/:id/history",requireUser,async(req:AuthRequest,res)=>{
 const owned=await pool.query("SELECT id FROM devices WHERE id=$1 AND user_id=$2",[req.params.id,req.userId]);
 if(!owned.rowCount)return res.status(404).json({error:"device_not_found"});
 const history=await pool.query("SELECT latitude,longitude,accuracy_meters,recorded_at FROM locations WHERE device_id=$1 ORDER BY recorded_at DESC LIMIT 100",[req.params.id]);
 res.json({locations:history.rows});
});
app.post("/v1/devices/:id/alarm",requireUser,async(req:AuthRequest,res)=>{
 const owned=await pool.query("SELECT id FROM devices WHERE id=$1 AND user_id=$2 AND paired_at IS NOT NULL",[req.params.id,req.userId]);
 if(!owned.rowCount)return res.status(404).json({error:"paired_device_not_found"});
 const command=await pool.query("INSERT INTO device_commands(device_id,command) VALUES($1,'alarm') RETURNING id,created_at",[req.params.id]);
 res.status(202).json({queued:true,...command.rows[0],note:"O iPhone executará o alarme quando o app conseguir receber o comando e o iOS permitir."});
});
app.delete("/v1/devices/:id",requireUser,async(req:AuthRequest,res)=>{
 const result=await pool.query("DELETE FROM devices WHERE id=$1 AND user_id=$2",[req.params.id,req.userId]);
 if(!result.rowCount)return res.status(404).json({error:"device_not_found"});
 res.json({deleted:true});
});

app.listen(port,()=>console.log(`ProtegePhone API listening on port ${port}`));

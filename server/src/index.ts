import "dotenv/config";
import express from "express";
import cors from "cors";
import helmet from "helmet";
import { z } from "zod";

const app = express();
app.use(helmet());
app.use(cors({ origin: process.env.CORS_ORIGIN?.split(",") ?? false }));
app.use(express.json({ limit: "32kb" }));

const port = Number(process.env.PORT ?? 3000);

app.get("/health", (_req, res) => {
  res.json({ status: "ok", service: "protegephone-api", version: "0.1.0" });
});

// Scaffold only: production must add authenticated ownership checks,
// durable storage, rate limits, audit logs and retention controls.
const locationSchema = z.object({
  deviceId: z.string().min(8).max(128),
  latitude: z.number().min(-90).max(90),
  longitude: z.number().min(-180).max(180),
  accuracyMeters: z.number().min(0).max(100_000).optional(),
  recordedAt: z.string().datetime()
});

app.post("/v1/locations", (req, res) => {
  const parsed = locationSchema.safeParse(req.body);
  if (!parsed.success) {
    return res.status(400).json({ error: "invalid_location_payload" });
  }

  // Do not accept unauthenticated production writes.
  if (process.env.NODE_ENV === "production") {
    return res.status(501).json({ error: "authentication_and_storage_not_configured" });
  }

  return res.status(202).json({
    accepted: true,
    note: "Development scaffold only; no location has been persisted.",
    received: parsed.data
  });
});

app.listen(port, () => {
  console.log(`ProtegePhone API listening on port ${port}`);
});

# API ProtegePhone

## Deploy Render + Neon
- Root directory: `server`
- Build command: `npm install && npm run build`
- Start command: `npm start`
- Runtime: Node 22+
- Environment: `DATABASE_URL`, `JWT_SECRET` (32+ caracteres aleatórios), `CORS_ORIGIN` (URL da central), `NODE_ENV=production`.

A inicialização cria as tabelas necessárias no PostgreSQL e habilita pgcrypto. Endpoints: `GET /health`, `POST /v1/auth/register`, `POST /v1/auth/login`, `POST /v1/devices`, `POST /v1/device/pair`, `POST /v1/device/location`, `GET /v1/devices`, `GET /v1/devices/:id/history`, `POST /v1/devices/:id/alarm`.

O código de pareamento expira em 15 minutos e é de uso único. Tokens de aparelho são armazenados como hash no banco. O painel não pode consultar aparelhos de outra conta. O comando de alarme é uma fila consultada pelo app; não é um recurso de bloqueio ou rastreamento secreto.

# BitPlus admin hub

The web app for BitPlus staff (React, Vite, TypeScript): verify payments, process
exchanges, and manage accounts, rates, gateways and users. It has no data of its own;
everything comes from the [backend](../backend) API. Customers use
[bitplus-app](../bitplus-app) instead.

## Run with Docker

Start the backend first, then:

```bash
cp .env.example .env
docker compose up -d --build  # http://localhost:3000
```

Sign in with the `ADMIN_PHONE` and `ADMIN_PIN` from the backend's `.env`.

| Variable | Default | Meaning |
| --- | --- | --- |
| `BACKEND_URL` | `http://host.docker.internal:8080` | Backend address; nginx forwards `/api` to it |
| `ADMIN_PORT` | `3000` | Port the admin is served on |

## Development

```bash
npm install
npm run dev        # http://localhost:5173, forwards /api to http://localhost:8080
npm run build      # type check and production build into dist/
```

Set `BACKEND_URL` in the shell to forward to another backend.

WaafiPay is hidden. To show it, set `SHOW_WAAFI` to `true` in `src/features.ts` and
`WAAFI_ENABLED=true` on the backend.

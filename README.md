# BitPlus

USD ⇄ USDT exchange. Customers pay manually; staff verify each payment and send the
money out.

| Folder | What it is | Address |
| --- | --- | --- |
| [bitplus-app](bitplus-app) | Customer app (Flutter: Android APK and web) | http://localhost:8090 |
| [backend](backend) | API and database (Go, PostgreSQL) | http://localhost:8080 |
| [admin-hub](admin-hub) | Admin hub for staff (React) | http://localhost:3000 |
| [landing-page](landing-page) | Public page for customers, with the APK download (Next.js) | http://localhost:8000 |

```
customer → bitplus-app ─┐
                        ├─→ backend → PostgreSQL
staff    → admin-hub ───┘
```

## Run everything

```bash
cp backend/.env.example backend/.env
cp admin-hub/.env.example admin-hub/.env
cp bitplus-app/.env.example bitplus-app/.env
cp landing-page/.env.example landing-page/.env
# In backend/.env set JWT_SECRET, POSTGRES_PASSWORD, ADMIN_PHONE and ADMIN_PIN.
docker compose up -d --build
```

`docker compose logs -f backend` shows the API log. `docker compose down` stops
everything and keeps the database; adding `-v` **deletes the database**.

Each folder has its own README, Dockerfile, `docker-compose.yml` and `.env.example`,
and can be deployed separately.

## Before going live

- Put HTTPS in front of every part, and set `API_URL`, `APP_URL`, `APK_URL` and `CORS_ORIGIN` to the real addresses.
- Keep `SEED_DEMO=false`, and deposit the real opening balance in *Accounts*.
- Enter your own gateway numbers and dial scripts in *Rates & config*.
- Back up the database.

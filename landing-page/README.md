# BitPlus landing page

The public page that tells customers what BitPlus does and sends them to the
[customer app](../bitplus-app). In Somali; plain HTML, CSS and JavaScript with no
build step. The calculator reads the current fee from the [backend](../backend).

Sections: navigation, hero with calculator, services, how to use it, questions,
call to action, footer.

## Run with Docker

```bash
cp .env.example .env
docker compose up -d --build  # http://localhost:8000
```

| Variable | Meaning |
| --- | --- |
| `BACKEND_URL` | Backend address, for the fee only |
| `APP_URL` | Where the "open the app" buttons go |
| `APK_URL` | Android download link; empty hides the button |
| `CONTACT_PHONE`, `CONTACT_EMAIL` | Shown in the footer; empty hides them |
| `LANDING_PORT` | Port the page is served on (8000) |

## Development

```bash
node dev-server.mjs           # http://localhost:8000
```

Edit `public/index.html` for text, `public/style.css` for the look. `public/config.js`
holds the local settings; in Docker nginx replaces it with the values from `.env`.

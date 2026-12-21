# BitPlus landing page

The public page that tells customers what BitPlus does and gets them to install the
[Android app](../bitplus-app) or open it in the browser. Built with Next.js, React and
TypeScript. The calculator reads the current fee from the [backend](../backend).

Sections: navigation, hero (APK download, QR code, calculator), services, how it works,
questions, call to action, footer.

## Run with Docker

```bash
cp .env.example .env
docker compose up -d --build  # http://localhost:8000
```

| Variable | Meaning |
| --- | --- |
| `BACKEND_URL` | Backend address, for the fee only |
| `APP_URL` | Where the "open the app" buttons go |
| `APK_URL` | Android download address for the button and QR code; empty shows "coming soon" |
| `CONTACT_PHONE`, `CONTACT_EMAIL` | Shown on the page; empty hides them |
| `LANDING_PORT` | Port the page is served on (8000) |

They are read at run time: restart after a change, no rebuild.

## Publishing the APK

Upload it anywhere public, or serve it from this site: put it at
`public/download/bitplus.apk` before building and set
`APK_URL=https://your-site/download/bitplus.apk`. Build the APK with the real `API_URL`
and a release key first (see [bitplus-app](../bitplus-app)).

## Development

```bash
npm install
cp .env.example .env.local    # set BACKEND_URL=http://localhost:8080
npm run dev                   # http://localhost:8000
npm run typecheck
```

Text is in `app/page.tsx`, interactive parts in `components/`, styles in `app/globals.css`.

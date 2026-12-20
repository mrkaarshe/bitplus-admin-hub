# BitPlus backend

The BitPlus USD ⇄ USDT exchange API, written in Go with **Gin** and **PostgreSQL**.
The [admin hub](../admin-hub) and the [customer app](../bitplus-app) both use
`/api/v1`. The old Frappe-style `/api/method/…` and `/api/resource/…` endpoints are
still served too.

## Run with Docker

```bash
cp .env.example .env          # set JWT_SECRET, POSTGRES_PASSWORD, ADMIN_PHONE, ADMIN_PIN
docker compose up -d --build  # API and PostgreSQL; http://localhost:8080/api/v1/health
```

If port 5432 or 8080 is taken, change `DB_PORT` or `PORT` in `.env`. Every setting is
explained in `.env.example`.

For push notifications, put the Firebase service-account file in `secrets/` (it is
git-ignored) and set `FIREBASE_CREDENTIALS_FILE=/secrets/firebase.json`.

## Run without Docker

Needs Go 1.27 and PostgreSQL. Set `DATABASE_URL` in `.env`, then:

```bash
createdb bitplus
make run
```

Tables are created on startup. `SEED_DEMO=true` adds sample gateways and an
opening float so the whole flow can be tried on an empty database.

## Layout

```
cmd/server          entry point
internal/config     environment / .env settings
internal/models     row types
internal/store      SQL, ledger and exchange workflow (schema.sql lives here)
internal/api        Gin routes, JWT auth, handlers
internal/notify     SMTP e-mail and Firebase push (both optional)
internal/waafi      WaafiPay client (off)
```

## How an exchange moves money

| Status change | Ledger effect |
| --- | --- |
| Pending → Payment Verification | none; staff are e-mailed to verify the payment |
| → Processing | deposit to `User Transaction`, `Fee Collection` and `Broker` accounts of the **from** currency |
| → Completed | withdraw the customer's amount from `User Transaction Account` of the **to** currency |
| → Canceled / Failed | every movement booked for the exchange is reversed |

Each change runs in one database transaction with the accounts row-locked, so a
status can never be applied twice and balances cannot go negative.

## Manual payments

Every payment is manual: the customer sends the money to the gateway number, taps
*Confirm & Pay* in the app (→ Payment Verification), and staff check the money arrived
before choosing *Payment verified → process*. The app sends `from_number` with the
confirmation, so staff see which number or wallet the customer paid from.

The mobile app uses the same `/api/v1` API as the hub, with a customer token
(`CUSTOMER_TOKEN_TTL_HOURS`, 30 days).

## WaafiPay payment collection (off)

Kept in the code but switched off and hidden. To use it, set `WAAFI_ENABLED=true` on
the server and `SHOW_WAAFI` to `true` in `src/features.ts` of admin-hub.


A payment gateway is either **manual** (the customer pays, staff verify) or
**WaafiPay**: the server sends a payment prompt to the customer's phone
(EVC Plus / ZAAD / SAHAL) and the customer approves it with their PIN.

1. In the hub open *Rates & config*, fill in **Merchant UID, API user ID, API key**.
2. Set the USD gateway to **Use WaafiPay**.
3. The app (or staff, from the transaction dialog) requests payment for a Pending
   transaction. The request stays open until the customer answers.

| Provider answer | Result |
| --- | --- |
| Approved | payment saved, transaction → Processing, deposit booked, customer notified |
| Declined / rejected | transaction stays Pending, the customer can try again |
| No clear answer (timeout, network) | saved as **UNKNOWN**; nothing is retried. Staff check the merchant account and choose *Money received* or *Not received* |

A transaction can have only one live payment attempt, so a customer is never
prompted twice. `WAAFI_API_URL` selects production (default) or the sandbox
`https://sandbox.waafipay.com/asm` (test wallet `252611111111`, PIN `1212`).
Paying the customer out (USDT, or USD for USDT → USD) is still done by staff.

## Frappe-compatible API (older app versions)

Log in, then send `Authorization: token <api_key>:<api_secret>` (a new secret is
issued on every login, as before). The `sid` from login also works as a cookie.

| Endpoint | Notes |
| --- | --- |
| `/api/method/bitplus.api.check_if_exist` | `usr` |
| `/api/method/bitplus.api.register` | `mobile_no`, `pin`, `full_name` |
| `/api/method/bitplus.api.login` | `usr`, `pwd` → `sid`, `api_key`, `api_secret` |
| `/api/method/bitplus.api.logout`, `.me`, `.my_transactions` | |
| `/api/method/bitplus.api.update_fcm_token` | `token` |
| `/api/method/bitplus.api.pay_transaction` | `transaction` (BTR-…) → sends the WaafiPay prompt and waits; `{success, message, data}` |
| `/api/method/bitplus.api.send_update_email` | login required; always mails the configured staff address |
| `GET /api/resource/Exchange Rate`, `Payment Gateway`, `BitPlus Config` | read-only |
| `GET, POST, PUT /api/resource/Bit Transaction[/BTR-…]` | create; `PUT {"exchange_status": …}` to mark paid / cancel |
| `GET, POST, PUT /api/resource/Bit Transaction History[/…]` | `POST {transaction, status}` changes status; `PUT {"seen": 1}` |
| `GET, PUT /api/resource/User Data[/…]` | the caller's own profile and `fcm_token` |
| `GET /api/resource/Bit Notification` | the caller's notifications |

Lists accept `fields`, `filters` (dict or list form), `order_by`, `limit_start`
and `limit_page_length` (default 20, `0` = all). Parameters may be sent as query
string, form body or JSON. Method results are wrapped in `{"message": …}` and
resources in `{"data": …}`, with Frappe field names (`name`, `creation`, …).

Unlike the Frappe site, a customer only sees their own documents, and
`merchantuid` / `apiuserid` / `apikey` are never returned to the app.

## Admin hub API (`/api/v1`)

Responses are `{"success": true, "data": …}` or `{"success": false, "message": …}`.
Authenticated routes need `Authorization: Bearer <token>`. Amounts are decimal strings.

| Method | Path | Notes |
| --- | --- | --- |
| POST | `/auth/check` | `{usr}` → `{exist}` |
| POST | `/auth/register` | `{mobile_no, pin, full_name}` → `{token, user}` |
| POST | `/auth/login` | `{usr, pwd}` → `{token, user}` |
| GET | `/config`, `/rates`, `/gateways` | public |
| GET, PUT | `/me` | profile |
| PUT | `/me/fcm-token` | `{token}` |
| GET, POST | `/transactions` | list mine (+ `total_exchanged`) / create |
| GET | `/transactions/:id` | transaction, history, `allowed_statuses` |
| POST | `/transactions/:id/pay` | send the WaafiPay prompt (owner or staff) |
| POST | `/admin/payments/:id/resolve` | `{received}` for an unconfirmed payment |
| POST | `/transactions/:id/status` | `{status}`; customers: *Payment Verification* (optional `from_number`) or *Canceled* while Pending |
| GET | `/notifications` | |
| POST | `/notifications/seen`, `/notifications/:id/seen` | |
| GET | `/admin/stats`, `/admin/charts`, `/admin/transactions?status=`, `/admin/users` | admin |
| GET, POST | `/admin/notifications` | list / send a notification to one customer |
| PUT | `/admin/users/:id/enabled`, `/admin/rates/:currency`, `/admin/config` | admin |
| GET, POST, PUT, DELETE | `/admin/gateways[/:id]` | admin |
| GET, POST | `/admin/accounts`, `/admin/account-transactions` | admin |
| POST | `/admin/account-transactions/:id/cancel` | posts a reversing entry |
| GET | `/admin/ledger?account_id=` | admin |

## Differences from the Frappe app

- Self-registered users are plain customers (the old `register` also granted *System Manager*).
- Login returns a JWT instead of `api_key` / `api_secret`; five wrong PINs lock the account for 15 minutes.
- The public `send_update_email` endpoint was not ported (it let anyone send mail through the server).
- Fee split: `Fee Collection` receives the service fee **minus** the broker share, so the three
  deposits add up to the amount received (the old code deposited the full fee *and* the broker share).
- Ledger postings happen once per status change (the old `validate` hook re-posted on every save),
  and Canceled / Failed reverse them.
- The ledger is append-only: canceling posts a reversing entry instead of deleting rows.
- Money is `NUMERIC` / decimal, never floating point.

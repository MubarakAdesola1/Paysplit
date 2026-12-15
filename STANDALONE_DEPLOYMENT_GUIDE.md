# Deploy an independent PaySplit instance

This guide covers the Flutterwave v3 **Test Mode** deployment in this repository. It starts with a new Supabase project and an empty application database. Each instance has its own users, administrator allowlist, Dojah app, Flutterwave account and ledger. The reference application release is `10ac8b6`, with Alembic head `20261215_0021` at the time of writing. Always apply the head of the commit you deploy.

The frontend uses Supabase Auth and calls the FastAPI backend. The backend queries PostgreSQL directly, verifies access tokens with Supabase Auth, receives signed Dojah results, and creates and verifies Flutterwave checkouts. The current beneficiary flow settles entirely within the Test Mode ledger.

## Deployment order

1. In the appropriate service dashboard, Create or fork a GitHub repository you control and connect Render and Vercel to it.
2. In the appropriate service dashboard, Create your Supabase project, configure email confirmation and obtain a database connection URL. Obtain the Vercel production hostname from your own project before configuring redirect and CORS settings. You can redeploy Vercel once the backend URL is available.
3. In the appropriate service dashboard, Create your own Flutterwave Test Mode and Dojah sandbox configurations. Prepare an SMTP sender if reviewers will use signup with external email addresses.
4. From your terminal, Apply migrations to your new Supabase project. Deploy the API to Render and check readiness.
5. In the appropriate service dashboard, Configure Vercel, Supabase redirects and provider callbacks with your final hostnames.
6. In your browser, Create the administrator and employee accounts, then run the verification checklist below.

## 1. Accounts and services

| Service | Needed for | Account setup |
| --- | --- | --- |
| GitHub | Source and deployment integration | Create a GitHub account or use your organization. Fork the source or clone and push it to a repository you control. Give Render and Vercel access to that repository. [Fork a repository](https://docs.github.com/en/pull-requests/collaborating-with-pull-requests/working-with-forks/fork-a-repo) |
| Supabase | PostgreSQL and email/password Auth | Create a project in your own organization. Save its database password privately. Use your own project URL and publishable key. [Supabase Postgres](https://supabase.com/docs/guides/database/overview) |
| Render | Public HTTPS FastAPI service and optional email worker | Create a Render account or workspace, connect GitHub, and create a Python Web Service for `backend/`. [Render FastAPI guide](https://render.com/docs/deploy-fastapi) |
| Vercel | Static React/Vite frontend | Create a Vercel account or team, connect GitHub, and import the repository with `frontend/` as Root Directory. [Vite on Vercel](https://vercel.com/docs/frameworks/frontend/vite) |
| Flutterwave | NGN Test Mode collection and checkout | Create your own Flutterwave merchant account, switch to Test Mode and obtain the v3 secret key. Check that the account supports the test virtual-account and bank-transfer checkout flow below. [Flutterwave quickstart](https://developer.flutterwave.com/docs/quickstart) |
| Dojah | Nigerian KYC and liveness | Create your own Dojah workspace, sandbox app, EasyOnboard verification flow and webhook subscription. [Create a Dojah app](https://guides.dojah.io/user-manual/developers/configuration/creating-editing-apps) |
| SMTP provider and an inbox | Supabase verification, invitations and recovery, plus optional PaySplit financial emails | Create an account with an SMTP-capable provider, verify a sender or domain and obtain the SMTP host, port and credentials. Configure the Auth sender in Supabase. Configure the backend separately if you also want PaySplit transactional emails. [Supabase custom SMTP](https://supabase.com/docs/guides/auth/auth-smtp) |

Supabase's built-in sender restricts delivery to authorized project team addresses. New Free plan projects may also require custom SMTP, an email hook or a qualifying plan before the signup template can be edited. The application expects a six-digit signup code, so confirm template access before using the public signup flow. If you only need to exercise a private deployment before public email is ready, the project owner can create an email-confirmed test user they control through Supabase Auth. [Supabase email templates](https://supabase.com/docs/guides/auth/auth-email-templates) · [Supabase Auth SMTP limits](https://supabase.com/docs/guides/auth/auth-smtp)

The browser also loads Dojah's widget script from `https://widget.dojah.io/widget.js`. No separate object-storage, queue, scheduler, edge function, notification worker service or payout-provider account is required. Supabase Auth and the database are the only Supabase features required by this flow.

### Clone and own the deployment repository

Fork the upstream repository on GitHub, then clone your fork. The owner and repository below are placeholders.

```bash
git clone https://github.com/YOUR_GITHUB_OWNER/YOUR_PAYSPLIT_REPO.git paysplit
cd paysplit
git remote -v
git rev-parse HEAD
```

Connect your own repository and branch in both deployment dashboards. Work from the tracked Git checkout. Create environment files from the examples and fill them with credentials issued to your own accounts.

## 2. Complete environment reference

The backend reads `backend/.env` through Pydantic Settings. Process environment variables take precedence. The frontend reads `frontend/.env.local` in local development and Vercel variables at build time. Values prefixed with `VITE_` are embedded in the browser bundle. Provider signing secrets, API secret keys and database URLs belong only on the backend.

### Render and local backend

Set deployment values in **Render → Web Service → Environment**. For local runs, place local equivalents in `backend/.env`. “Required” below means required for the complete standalone flow; the API may start without some settings and return an error only when a feature is used.

| Variable | Required | Purpose | Obtain from | Platform | Side | Safe example | Exposure |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `APP_ENV` | Optional; set explicitly | Controls environment-specific features and API docs | Choose `production` on Render and `development` locally | Render, local | Backend | `production` | Public configuration |
| `DATABASE_URL` | Yes | Runtime database and Alembic target | Supabase **Connect** → Direct or Session pooler; local PostgreSQL for disposable testing | Render, local | Backend | `postgresql+psycopg://postgres.PROJECT_REF:ENCODED_PASSWORD@YOUR_POOLER_HOST:5432/postgres?sslmode=require` | Secret |
| `FRONTEND_ORIGINS` | Yes for deployed frontend | Exact browser origins allowed by CORS | Your Vercel hostname or local Vite URL | Render, local | Backend | `["https://your-paysplit.vercel.app"]` | Public configuration |
| `SUPABASE_URL` | Yes | Supabase project origin used to validate tokens | Your Supabase **Connect** dialog or API settings | Render, local | Backend | `https://your-project-ref.supabase.co` | Public |
| `SUPABASE_PUBLISHABLE_KEY` | Yes | Key for requests to Supabase Auth | Supabase **Settings → API Keys** → Publishable | Render, local | Backend | `sb_publishable_REPLACE_WITH_YOURS` | Publishable |
| `ADMIN_USER_IDS` | Yes for admin access | Comma-separated Supabase user UUID allowlist | Supabase **Authentication → Users** after creating the administrator | Render, local | Backend | `00000000-0000-4000-8000-000000000000` | Private identifier |
| `DOJAH_SANDBOX_APP_ID` | Yes for KYC | Selects the sandbox app for the widget | Dojah app configuration or widget Web SDK snippet | Render, local | Backend | `replace-with-sandbox-app-id` | Sent to browser |
| `DOJAH_SANDBOX_PUBLIC_KEY` | Yes for KYC | Initializes the Dojah widget | Dojah sandbox app public key or widget Web SDK snippet | Render, local | Backend | `replace-with-sandbox-public-key` | Sent to browser |
| `DOJAH_SANDBOX_WIDGET_ID` | Yes for KYC | Identifies the EasyOnboard flow | Dojah flow's Web SDK snippet | Render, local | Backend | `replace-with-sandbox-widget-id` | Sent to browser |
| `DOJAH_WEBHOOK_SECRET` | Yes for KYC | Verifies the Dojah sandbox webhook | Secret from your Dojah webhook subscription | Render, local | Backend | `replace-with-dojah-webhook-secret` | Secret |
| `SALARY_PAYMENT_PROVIDER` | Optional; set explicitly | Selects the salary adapter | Repository setting | Render, local | Backend | `flutterwave` | Public configuration |
| `FLUTTERWAVE_MODE` | Optional; set explicitly | Selects Flutterwave Test Mode | Repository setting | Render, local | Backend | `test` | Public configuration |
| `FLUTTERWAVE_TEST_SECRET_KEY` | Yes for salary setup and checkout | Authorizes server-side v3 calls | Flutterwave **Test Mode → Settings → API Keys** | Render, local | Backend | `FLWSECK_TEST-REPLACE_WITH_YOURS` | Secret |
| `FLUTTERWAVE_TEST_BVN` | Required for automatic provisioning | Supplies the synthetic 11-digit value for a permanent NGN test collection account | Flutterwave's approved sandbox fixture for your account | Render, local | Backend | `REPLACE_WITH_11_DIGIT_SANDBOX_FIXTURE` | Private synthetic fixture |
| `FLUTTERWAVE_TEST_ACCOUNT_MODE` | Optional; set explicitly | Selects one shared test collection account | Repository setting | Render, local | Backend | `shared` | Public configuration |
| `FLUTTERWAVE_TEST_COLLECTION_ACCOUNT` | Optional | Overrides automatic provisioning with your own existing compatible 10-digit test account | Your Flutterwave test account records, only after verifying checkout compatibility | Render, local | Backend | Leave unset | Private account identifier shown to eligible employees |
| `FLUTTERWAVE_RETURN_ORIGIN` | Yes for admin checkout | Origin to which Flutterwave returns the admin browser | Your frontend origin, also in `FRONTEND_ORIGINS` | Render, local | Backend | `https://your-paysplit.vercel.app` | Public |
| `FLUTTERWAVE_WEBHOOK_SECRET` | Optional; required for webhook delivery | Checks the Flutterwave v3 `verif-hash` header | Generate a random hash value for your Flutterwave webhook settings | Render, local | Backend | `replace-with-generated-webhook-secret` | Secret |
| `SMTP_HOST` | Optional; needed for backend email | Enables the outbox sender with a From address | SMTP provider | Render, local | Backend | `smtp.mail.example.com` | Public configuration |
| `SMTP_PORT` | Optional; default `587` | SMTP connection port | SMTP provider | Render, local | Backend | `587` | Public configuration |
| `SMTP_SECURITY` | Optional; default `starttls` | SMTP transport scheme, optionally `ssl` for implicit TLS | SMTP provider | Render, local | Backend | `starttls` | Public configuration |
| `SMTP_USERNAME` | Conditional | SMTP login; configure with the password when the provider requires authentication | SMTP provider | Render, local | Backend | `replace-with-smtp-user` | Private |
| `SMTP_PASSWORD` | Conditional | SMTP authentication credential | SMTP provider | Render, local | Backend | `replace-with-smtp-password` | Secret |
| `SMTP_FROM_EMAIL` | Required for backend email | Verified sender address for PaySplit notices | Your SMTP provider's verified sender | Render, local | Backend | `notifications@example.com` | Public; visible to recipients |

Origins accept a JSON array or comma-separated list. Use the exact scheme, hostname and port, without a path, query or wildcard. Use the same string, without a trailing slash, for `FLUTTERWAVE_RETURN_ORIGIN`. Set only one intended production frontend origin unless you have additional trusted clients. With no SMTP host or sender, in-app notices still work. SMTP username and password must either both be configured or both be empty.

### Vercel and local frontend

Set the values in **Vercel → Project Settings → Environment Variables → Production**. Set local values in `frontend/.env.local`.

| Variable | Required | Purpose | Obtain from | Platform | Side | Safe example | Exposure |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `VITE_API_BASE_URL` | Yes | Enables the API-backed UI and sets the API base URL; the client adds `/api/v1` if omitted | Your Render URL or local Uvicorn server | Vercel, local | Frontend | `https://your-paysplit-api.onrender.com/api/v1` | Public |
| `VITE_SUPABASE_URL` | Yes | Same Supabase project as the backend | Supabase **Connect** | Vercel, local | Frontend | `https://your-project-ref.supabase.co` | Public |
| `VITE_SUPABASE_PUBLISHABLE_KEY` | Yes | Same Auth publishable key as the backend | Supabase **Settings → API Keys** | Vercel, local | Frontend | `sb_publishable_REPLACE_WITH_YOURS` | Publishable |
| `VITE_DEMO_MODE` | Optional; keep false | Compatibility flag for older local UI behavior | Repository setting | Vercel, local | Frontend | `false` | Public configuration |

Use the Supabase **publishable** key. On older projects the legacy **anon** key serves the same public role. PaySplit does not read a Supabase service-role key or JWT signing secret. The backend supplies the publishable key as `apikey` and each signed-in user's access token as the bearer token to Supabase Auth. [Supabase API keys](https://supabase.com/docs/guides/getting-started/migrating-to-new-api-keys)

### Platform-provided variables and local tests

| Variable | Required | Purpose | Obtain from | Platform | Side | Safe example | Exposure |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `PORT` | Supplied automatically on Render | Used by the Uvicorn start command | Render Web Service runtime | Render | Backend startup | `10000` | Public configuration |
| `RENDER_GIT_COMMIT` | Supplied automatically on Render | Sets `X-PaySplit-Release` on a successful readiness response | Render runtime | Render | Backend | 40-character Git commit SHA | Public |
| `PYTHON_VERSION` | Optional; recommended for reproducibility | Pins the Render build and runtime Python | Choose an available Python 3.12 patch release | Render | Backend build | `3.12.11` | Public configuration |
| `TEST_DATABASE_URL` | Required only for database-backed pytest | Selects a disposable migrated database; some tests require a database name beginning with `paysplit_assessment` | Your local PostgreSQL server | Local test process | Backend tests | `postgresql+psycopg://test_owner:TEST_PASSWORD@127.0.0.1:5432/paysplit_assessment_test` | Secret |

Vercel's Node.js version is a project build setting. Choose Node.js 22 with a patch at least as new as 22.12. Choose the version in the Vercel dashboard. Supabase Auth email configuration is separate from the Render environment. In the Supabase dashboard, set the SMTP host, port, username, password, sender address and sender name for your Auth emails. These dashboard fields configure Auth mail separately from PaySplit's `SMTP_*` settings. [Render default variables](https://render.com/docs/environment-variables) · [Render Python version](https://render.com/docs/python-version) · [Vercel build settings](https://vercel.com/docs/builds/configure-a-build)

### Older or out-of-scope settings

The code still recognizes the settings below. They are unnecessary for this deployment. Leave conditional provider settings unset. Keep the two compatibility switches false if they appear in an example file. The older Alembic revisions still run in order because later revisions build on them.

| Variable | Required | Purpose and value source | Platform | Side | Safe example | Exposure |
| --- | --- | --- | --- | --- | --- | --- |
| `DEMO_MODE` | No | Existing local compatibility switch | Backend environment | Backend | `false` | Public configuration |
| `SALARY_SIMULATION_ENABLED` | No | Existing local salary simulation switch | Backend environment | Backend | `false` | Public configuration |
| `DEMO_DATABASE_URL` | No | Separate loopback database for the older local demo path | Local only | Backend | Unset | Secret |
| `ASSESSMENT_DATABASE_URL` | No | Older loopback assessment-mode database | Local only | Backend | Unset | Secret |
| `ASSESSMENT_ACCOUNTS` | No | Older assessment account map containing an owner UUID and notification recipient per account | Local only | Backend | Unset | Private identifiers |
| `FLUTTERWAVE_LIVE_CHECKOUT_ENABLED` | No | Live checkout feature switch; keep false | Backend environment | Backend | `false` | Public configuration |
| `FLUTTERWAVE_LIVE_SECRET_KEY` | No | Flutterwave Live Mode credential, from its live dashboard | Not configured | Backend | Unset | Secret |
| `DOJAH_LIVE_APP_ID` | No | Live Dojah app ID | Not configured | Backend | Unset | Public identifier |
| `DOJAH_LIVE_PUBLIC_KEY` | No | Live Dojah widget public key | Not configured | Backend | Unset | Publishable |
| `DOJAH_LIVE_WIDGET_ID` | No | Live Dojah widget ID | Not configured | Backend | Unset | Public identifier |
| `DOJAH_LIVE_WEBHOOK_SECRET` | No | Live Dojah webhook signing secret | Not configured | Backend | Unset | Secret |
| `PAYSTACK_TEST_SECRET_KEY` | No | Older Paystack test API credential | Not configured | Backend | Unset | Secret |
| `MONNIFY_API_KEY` | No | Older Monnify sandbox API key | Not configured | Backend | Unset | Private |
| `MONNIFY_SECRET_KEY` | No | Older Monnify sandbox secret | Not configured | Backend | Unset | Secret |
| `MONNIFY_CONTRACT_CODE` | No | Older Monnify sandbox contract identifier | Not configured | Backend | Unset | Private |
| `MONNIFY_SANDBOX_BVN` | No | Older Monnify sandbox identity fixture | Not configured | Backend | Unset | Private fixture |
| `MONNIFY_SANDBOX_NIN` | No | Older Monnify sandbox identity fixture | Not configured | Backend | Unset | Private fixture |
| `HEPAID_SECRET_KEY` | No | Older HePaid Test Mode key | Not configured | Backend | Unset | Secret |
| `HEPAID_WEBHOOK_SECRET` | No | Older HePaid webhook signing secret | Not configured | Backend | Unset | Secret |
| `HEPAID_SANDBOX_BVN` | No | Older HePaid sandbox identity fixture | Not configured | Backend | Unset | Private fixture |
| `HEPAID_RECIPIENT_ENCRYPTION_KEY` | No | Older HePaid recipient data encryption key | Not configured | Backend | Unset | Secret |
| `HEPAID_SANDBOX_PAYOUTS_ENABLED` | No | Older HePaid sandbox payout switch | Not configured | Backend | Unset | Public configuration |

Use `APP_ENV=production` or `development` with `FLUTTERWAVE_MODE=test`. The historic `APP_ENV=assessment` requires a separate loopback database and does not describe the hosted Flutterwave assessment deployment. Names such as `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `DOJAH_SECRET_KEY`, `FLUTTERWAVE_PUBLIC_KEY`, and `FLUTTERWAVE_ENCRYPTION_KEY` are not read by this application.

### Copyable templates

**Render backend** (Environment → bulk import or enter one key at a time). Replace placeholders before deployment. Omit a conditional variable entirely if it does not apply. In particular, a blank `FLUTTERWAVE_TEST_COLLECTION_ACCOUNT` is invalid.

```dotenv
APP_ENV=production
DEMO_MODE=false
SALARY_SIMULATION_ENABLED=false
PYTHON_VERSION=3.12.11
DATABASE_URL=postgresql+psycopg://postgres.PROJECT_REF:ENCODED_PASSWORD@YOUR_POOLER_HOST:5432/postgres?sslmode=require
FRONTEND_ORIGINS=["https://your-paysplit.vercel.app"]
SUPABASE_URL=https://your-project-ref.supabase.co
SUPABASE_PUBLISHABLE_KEY=sb_publishable_REPLACE_WITH_YOURS
ADMIN_USER_IDS=00000000-0000-4000-8000-000000000000
DOJAH_SANDBOX_APP_ID=replace-with-sandbox-app-id
DOJAH_SANDBOX_PUBLIC_KEY=replace-with-sandbox-public-key
DOJAH_SANDBOX_WIDGET_ID=replace-with-sandbox-widget-id
DOJAH_WEBHOOK_SECRET=replace-with-dojah-webhook-secret
SALARY_PAYMENT_PROVIDER=flutterwave
FLUTTERWAVE_MODE=test
FLUTTERWAVE_TEST_ACCOUNT_MODE=shared
FLUTTERWAVE_TEST_SECRET_KEY=FLWSECK_TEST-REPLACE_WITH_YOURS
FLUTTERWAVE_TEST_BVN=REPLACE_WITH_11_DIGIT_SANDBOX_FIXTURE
FLUTTERWAVE_RETURN_ORIGIN=https://your-paysplit.vercel.app
FLUTTERWAVE_LIVE_CHECKOUT_ENABLED=false
# FLUTTERWAVE_WEBHOOK_SECRET=replace-with-generated-webhook-secret
# FLUTTERWAVE_TEST_COLLECTION_ACCOUNT=REPLACE_WITH_10_DIGIT_TEST_ACCOUNT
# SMTP_HOST=smtp.mail.example.com
# SMTP_PORT=587
# SMTP_SECURITY=starttls
# SMTP_USERNAME=replace-with-smtp-user
# SMTP_PASSWORD=replace-with-smtp-password
# SMTP_FROM_EMAIL=notifications@example.com
```

**Vercel frontend**

```dotenv
VITE_API_BASE_URL=https://your-paysplit-api.onrender.com/api/v1
VITE_SUPABASE_URL=https://your-project-ref.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=sb_publishable_REPLACE_WITH_YOURS
VITE_DEMO_MODE=false
```

**Local backend and frontend.** Copy the [backend example](backend/.env.example) and [frontend example](frontend/.env.example). Keep your own Supabase and provider values when exercising your new integration locally. Use `APP_ENV=development`, `FRONTEND_ORIGINS=["http://localhost:5173"]`, `FLUTTERWAVE_RETURN_ORIGIN=http://localhost:5173`, and `VITE_API_BASE_URL=http://127.0.0.1:8000/api/v1`. Open Vite at `http://localhost:5173` so the origin matches. Add the equivalent local redirect URLs in Supabase. Dojah needs a public HTTPS webhook URL for remote delivery; use your new Render service for provider-backed KYC checks.

```bash
# Backend terminal from the repository root
cd backend
python3.12 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
cp -n .env.example .env
# Fill in .env using the settings above. Apply migrations before starting.
.venv/bin/alembic upgrade head
.venv/bin/uvicorn app.main:app --host 127.0.0.1 --port 8000
```

```bash
# Frontend terminal from the repository root
cd frontend
npm ci
cp -n .env.example .env.local
# Fill in the two Supabase variables and check the API URL in .env.local.
npm run dev -- --host localhost --port 5173 --strictPort
```

## 3. Supabase setup

### New project and database connection

1. In the appropriate service dashboard, Create a project under your own Supabase organization. Pick a region near Render and save the database password securely.
2. In the appropriate service dashboard, Open **Connect**. Copy the **Session pooler** connection string if connecting over IPv4. Use the direct connection only when the client can reach that endpoint. Both normally use port `5432`. Keep the pooler username, host and database from the dashboard. Do not guess the host from the region. Avoid the transaction pooler for this app's migration and shared-account provisioning path, which uses a PostgreSQL session advisory lock. [Supabase connection modes](https://supabase.com/docs/guides/database/connecting-to-postgres)
3. Fill in your database password, percent-encode URI-reserved characters in the password portion, and use `?sslmode=require` for Supabase. The backend accepts `postgresql://` or `postgresql+psycopg://` and normalizes to psycopg. Put the URL in Render and in your ignored local migration environment as needed. Treat the complete URL as a password.
4. In the appropriate service dashboard, Copy your Supabase project origin and publishable key. Use the same project in Render and Vercel.

### Apply all migrations

The first revision creates `paysplit`. Start with a new project and let Alembic create the schema. Alembic records its version in `public.paysplit_alembic_version`. The included migrations create the financial ledger, provider tables, notification outbox, admin audit tables, shared setup, settlement records and Wallet description. They do not import employee records or historical payments.

From the repository root:

```bash
cd backend
python3.12 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
cp -n .env.example .env
# Check .env points to YOUR new Supabase project, with APP_ENV=development
# and DEMO_MODE=false. Clear any stale DATABASE_URL exported in your shell.
.venv/bin/alembic heads
.venv/bin/alembic current
.venv/bin/alembic upgrade head
.venv/bin/alembic current
```

On an empty project, `current` is empty before the upgrade. Afterward it should match `heads`, currently `20261215_0021`. The repository uses a linear chain:

| Revisions | Scope |
| --- | --- |
| `20261209_0001` → `20261209_0004` | Application schema, profiles and Wallets, Beneficiaries and split rules, balanced ledger, identity and provider tables |
| `20261210_0005` → `20261212_0009` | Historical provider tables, notifications, payday and admin audit, salary preferences |
| `20261213_0010` → `20261214_0014` | Flutterwave accounts and payments, setup and split recovery, notification preferences, history destination snapshots |
| `20261215_0015` → `20261215_0021` | Rule review and pause states, shared salary setup and collection, immutable Test Mode settlements, Wallet description |

In the Supabase **SQL Editor**, verify connectivity, schema and migrations without selecting personal or financial data.

```sql
select current_database(), current_user;
select version_num from public.paysplit_alembic_version;
select to_regnamespace('paysplit') as app_schema,
       to_regclass('paysplit.ledger_entries') as ledger_view,
       to_regclass('paysplit.flutterwave_test_collection') as shared_collection,
       to_regclass('paysplit.test_beneficiary_settlements') as settlements;
select role_name, has_schema_privilege(role_name, 'paysplit', 'USAGE') as app_schema_access
from (values ('anon'), ('authenticated')) as client_roles(role_name);
```

The application uses the FastAPI database connection for application data. Keep `paysplit` out of the Supabase Data API exposed schemas. A new project's browser roles should not have `USAGE` on it. If someone explicitly added grants or exposed the schema, remove the exposure and review the grants before letting users sign in. Do not grant client roles direct access to the ledger. Use a migration connection with rights to create and own the application objects. The simplest documented setup uses your project database owner connection on the server. The admin directory can read display metadata from `auth.users` when its server database role has SELECT access and otherwise falls back to the application's stored email. Never grant browser roles access to `auth.users`.

### Authentication, email and redirects

1. In **Authentication → Providers → Email**, enable email/password signup and **Confirm email**. Use a six-digit email OTP. The browser sends users to `/check-email` and expects six numeric digits.
2. In **Authentication → Email Templates → Confirm signup**, include an OTP token in the content. The primary signup flow uses the code.

   ```html
   <h2>Your PaySplit verification code</h2>
   <p>Enter this six-digit code on the PaySplit signup screen.</p>
   <p><strong>{{ .Token }}</strong></p>
   ```

3. In **Authentication → URL Configuration**, set Site URL to your Vercel production origin. Add exact allowed redirect URLs for `https://your-paysplit.vercel.app/auth/confirm` and `https://your-paysplit.vercel.app/reset-password`. Add the same paths on `http://localhost:5173` if testing locally. The first path is the optional legacy signup-link landing page; the current signup flow normally consumes the code on `/check-email`.
4. In the **Reset password** template, preserve the confirmation link using `{{ .ConfirmationURL }}`. The app also supports a six-digit recovery code if the reset template contains `{{ .Token }}`. The return origin and allowlist must match the site from which recovery was requested.
5. For external inboxes, open **Authentication → SMTP Settings** and enter your verified From address and your provider's SMTP host, port, credentials and sender name. Test email delivery to an inbox you control outside the Supabase project team. This is distinct from Render's `SMTP_*` configuration for PaySplit financial notifications. [Supabase Auth redirects](https://supabase.com/docs/guides/auth/redirect-urls) · [Email templates](https://supabase.com/docs/guides/auth/auth-email-templates)

### Create the first administrator

1. Sign up on your own frontend with a dedicated administrator inbox and verify the OTP. If email delivery is still being configured, the project owner may create and confirm an account they control through **Authentication → Users**.
2. In **Authentication → Users**, copy that user's UUID. Put it in Render's `ADMIN_USER_IDS`. For multiple administrators, enter UUIDs separated by commas. Redeploy Render to apply the setting.
3. Sign in at `/admin/signin` using that verified Auth user. The server verifies the email-confirmed token, checks the UUID allowlist and records an audit event. A regular employee account receives HTTP 403 on admin routes; a signed-out request receives HTTP 401.
4. Register a separate employee account for KYC and salary tests. The employee directory normally excludes the configured administrator IDs.

Admin access belongs to the signed-in, allowlisted Auth identity. There is no shared admin password or SQL seed record required.

## 4. Flutterwave Test Mode

### Credentials and shared collection

1. In the appropriate service dashboard, Switch your merchant dashboard to **Test Mode**. Open **API Keys** and copy the v3 Test Mode secret to `FLUTTERWAVE_TEST_SECRET_KEY`. The backend checks for the `FLWSECK_TEST-` prefix. The frontend never receives this key. [Flutterwave authentication](https://developer.flutterwave.com/docs/authentication)
2. In the appropriate service dashboard, Confirm your Test Mode account supports permanent NGN virtual accounts and hosted bank-transfer checkout. Obtain Flutterwave's approved synthetic BVN fixture for your sandbox and set `FLUTTERWAVE_TEST_BVN`. Use a fixture that the permanent account API accepts for your merchant. [Flutterwave virtual accounts](https://developer.flutterwave.com/docs/virtual-accounts/introduction) · [Flutterwave test data](https://developer.flutterwave.com/docs/testing)
3. Leave `FLUTTERWAVE_TEST_COLLECTION_ACCOUNT` unset for normal provisioning. Sign in as an eligible employee, open **Salary Account Setup**, and choose **Set up salary account**. The backend requests one permanent NGN account through the v3 virtual-account API, saves the provider's account and marks the employee's setup complete. Each other employee must also complete salary setup to activate their access to the shared account.
4. If your own Flutterwave sandbox already has a compatible account, you can set its ten-digit number in `FLUTTERWAVE_TEST_COLLECTION_ACCOUNT`. This skips provider provisioning and the BVN fixture is no longer needed for that provisioning step. The override identifies the expected collection account; it does not change which destination Flutterwave Checkout assigns. Use it only after verifying that your Test Mode bank-transfer checkout reports that exact destination. The bank label may be absent for an override without a matching saved provider record.
5. Check `/api/v1/ready` response headers. `X-PaySplit-Salary-Setup` should be `shared`; `X-PaySplit-Shared-Account-Source` should change from `awaiting-setup` to `provider` after successful provisioning, or show `configured` if using the override. Readiness can pass while setup is still awaiting its first employee.

PaySplit initiates salary through **Admin → Manage Users → Pay salary**, with a unique owner, pay cycle and checkout reference. The server creates an NGN Flutterwave Standard checkout with `payment_options=banktransfer`. On return to `/payments/flutterwave/return`, the signed-in admin's browser submits the reference and transaction ID to PaySplit. The server fetches the verified Flutterwave transaction and checks its ID, reference, amount, NGN currency, successful status, bank-transfer payment type and `meta.virtualaccountnumber` against the saved payment. A transfer sent independently to a displayed account number lacks the PaySplit checkout reference needed for attribution. Some Flutterwave test merchants or checkout variants may return a one-off account or omit the destination metadata. If that happens, consult Flutterwave for a compatible v3 sandbox setup before assuming salary can be credited. [Flutterwave Standard Checkout](https://developer.flutterwave.com/docs/collections-inflow/flutterwave-standard)

### Optional signed webhook

The authenticated checkout return works without a Flutterwave webhook. Configure one if you also want delivery when the admin closes the checkout tab before returning.

1. In the appropriate service dashboard, In Flutterwave Test Mode, open webhook settings and set the URL to `https://your-paysplit-api.onrender.com/api/v1/webhooks/flutterwave`.
2. Generate a strong random secret hash and paste the same value into the Flutterwave webhook configuration and Render's `FLUTTERWAVE_WEBHOOK_SECRET`. For example, generate one in a private terminal with `openssl rand -hex 32`. Redeploy Render after saving the value.
3. Enable transaction or charge notifications and webhook retries if available. PaySplit handles the v3 JSON event `charge.completed` with `data.status=successful`, `data.tx_ref` and an integer `data.id`. Other events are ignored. PaySplit checks the legacy v3 `verif-hash` header against your configured value and independently verifies the transaction with Flutterwave. Use a v3 source that supplies that header. [Flutterwave v3 webhooks](https://developer.flutterwave.com/docs/webhooks)
4. With the secret configured, confirm that an unsigned request returns HTTP `401`. An optional endpoint with no signing secret returns HTTP `503`. Use a harmless signed probe to verify the shared secret without supplying a payment reference or transaction ID.

```bash
PAYSPLIT_API_ORIGIN='https://your-paysplit-api.onrender.com'
curl -sS -i -X POST "$PAYSPLIT_API_ORIGIN/api/v1/webhooks/flutterwave" \
  -H 'Content-Type: application/json' -d '{"event":"guide.signature_probe"}'
```

```bash
PAYSPLIT_API_ORIGIN='https://your-paysplit-api.onrender.com' python3 - <<'PY'
from getpass import getpass
import os
from urllib.request import Request, urlopen

url = os.environ["PAYSPLIT_API_ORIGIN"].rstrip("/") + "/api/v1/webhooks/flutterwave"
request = Request(
    url,
    data=b'{"event":"guide.signature_probe"}',
    headers={"Content-Type": "application/json", "verif-hash": getpass("Your webhook secret: ")},
)
with urlopen(request, timeout=15) as response:
    print(response.status, response.read().decode())
PY
```

The signed probe should return HTTP `200` with `{"status":"ignored"}`. It verifies local signature handling; use a real provider Test Mode checkout and Flutterwave's delivery log to verify provider delivery. If you can safely redeliver your own successful Test Mode event from the dashboard, confirm that it retains the same salary credit and split. Returning from the checkout again is also safe for the same verified reference and transaction ID. A credit can exist without a split if no rules were active.

### Test Mode beneficiary settlement

When a funded beneficiary split or **Send Money** succeeds, PaySplit records a balanced salary debit and an immutable Test Mode settlement. The UI shows the outcome as **Successful**. An insufficiently funded transfer fails without a debit. The Flutterwave configuration here concerns incoming Test Mode salary only.

## 5. Dojah sandbox setup

1. In the appropriate service dashboard, Create your Dojah workspace and a dedicated app under **Developers → Configuration**. Select the sandbox app and obtain the App ID and widget public key. The EasyOnboard flow's Web SDK snippet identifies the widget ID. Set these three values on Render. Do not paste the snippet into the frontend; PaySplit loads the widget using its authenticated backend response. [Create a Dojah app](https://guides.dojah.io/user-manual/developers/configuration/creating-editing-apps) · [EasyOnboard](https://docs.dojah.io/overview/identity-hub/easy-onboard)
2. In the appropriate service dashboard, Under **EasyOnboard → Verification flows**, create and publish a sandbox flow for **Nigeria** using that app. Enable government ID lookup for **BVN or NIN**, and add the selfie liveness check. Choose a flow that returns finalized results and enables webhook notifications. [Configure a verification flow](https://guides.dojah.io/user-manual/identity-verification/easyonboard/verification-flows/configuring-a-flow)
3. In the appropriate service dashboard, If the app or widget provides a web origin or allowed domain setting, authorize your Vercel frontend origin. Add a local origin only for intentional local widget testing, and allow browser camera access and popups. If a return URL is requested, use `https://your-paysplit.vercel.app/verification` as the browser landing page. PaySplit opens the widget in the browser and checks backend status on completion or close; there is no browser callback route that marks KYC approved.
4. In **Developers → Webhooks**, subscribe to EasyOnboard/widget verification notifications for the same sandbox app. Set delivery URL to `https://your-paysplit-api.onrender.com/api/v1/webhooks/dojah` and save the subscription secret as `DOJAH_WEBHOOK_SECRET` on Render. Use the signing secret issued for that specific webhook subscription. Apply your Render environment changes. [Dojah webhook configuration and signature handling](https://dojah.io/blog/real-time-transaction-monitoring-alerts)
5. Verify that a POST without a signature returns HTTP `401` once the webhook secret is set. PaySplit requires the hexadecimal HMAC-SHA256 of the exact raw request body in `x-dojah-signature`. If your project offers more than one signature header, confirm it supplies this one. A generic dashboard test payload can receive `200` with `ignored` because it does not belong to a PaySplit verification attempt.
6. Sign in as an email-confirmed employee. Open **Profile Verification** at `/verification`, start the widget from PaySplit and use Dojah-approved sandbox data and the liveness test process. Starting in PaySplit supplies a generated `reference_id`; opening a standalone widget link bypasses that association. On return, use **Check status** or reopen the verification page. The result should be **Verified**, then Salary Account Setup should become available.
7. Confirm the delivery in Dojah's logs. Approval requires a matching app flow's widget ID and current attempt reference, a successful `Completed` result, Nigeria, a successful BVN or NIN government data check and a successful selfie check. The stored attempt expires after 24 hours. The UI callback itself does not approve the user. The backend accepts `Failed` and `Abandoned` as unsuccessful terminal results.

## 6. Render backend deployment

In Render, select **New → Web Service** and connect your own GitHub repository. These settings fit the existing source layout; the repository does not ship a Render Blueprint.

| Render setting | Value |
| --- | --- |
| Source | Your GitHub PaySplit repository |
| Branch | Your chosen deployment branch, normally `main` |
| Root Directory | `backend` |
| Runtime | Python 3 |
| Build Command | `pip install -r requirements.txt` |
| Start Command | `uvicorn app.main:app --host 0.0.0.0 --port $PORT` |
| Health Check Path | `/api/v1/ready` |
| Environment | The Render template above, using the new project's values |
| Optional paid Pre-Deploy Command | `alembic upgrade head`, if you choose to run migrations in Render |

For an initial deploy or a plan without a pre-deploy command, run the migration from your terminal against your new Supabase project before deploying the backend. For later releases, run the matching migrations before traffic switches to the new code. Use a single migration runner; the web server does not migrate on startup. If choosing Render pre-deploy automation, use the same `DATABASE_URL` target as the runtime and avoid running it concurrently from your terminal. [Render FastAPI guide](https://render.com/docs/deploy-fastapi) · [Render deploy commands](https://render.com/docs/deploys) · [Render health checks](https://render.com/docs/health-checks)

```bash
PAYSPLIT_API_ORIGIN='https://your-paysplit-api.onrender.com'
curl -fsS "$PAYSPLIT_API_ORIGIN/api/v1/health"
curl -fsSi "$PAYSPLIT_API_ORIGIN/api/v1/ready"
curl -sS -i "$PAYSPLIT_API_ORIGIN/api/v1/admin/me"
```

Expect `{"status":"ok"}`, then readiness HTTP `200` with `{"status":"ready"}`, `X-PaySplit-Flutterwave-Mode: test` and the expected setup headers. Render supplies the commit SHA for `X-PaySplit-Release`. The signed-out admin response should be HTTP `401`. `/health` checks the process; `/ready` checks database access and application objects. API docs at `/docs`, `/redoc` and `/openapi.json` are available in development mode and disabled by `APP_ENV=production`.

## 7. Vercel frontend deployment

In Vercel, select **Add New → Project** and import your GitHub repository and configure the production environment.

| Vercel setting | Value |
| --- | --- |
| Framework Preset | Vite |
| Root Directory | `frontend` |
| Node.js | 22.x, at least 22.12 |
| Install Command | `npm ci` |
| Build Command | `npm run build` |
| Output Directory | `dist` |
| Environment | The four frontend variables above |
| Production URL | Your own Vercel hostname or configured custom domain |

The checked-in `frontend/vercel.json` rewrites client routes to `index.html`. Keep it in place. Set `VITE_API_BASE_URL` to your Render service's HTTPS URL with the `/api/v1` suffix. Keep a single suffix. Redeploy after changing frontend variables because the bundle is built with their values. [Vite on Vercel](https://vercel.com/docs/frameworks/frontend/vite) · [Vercel environment variables](https://vercel.com/docs/environment-variables)

After obtaining the final frontend hostname, use the same origin in Render's `FRONTEND_ORIGINS`, `FLUTTERWAVE_RETURN_ORIGIN`, Supabase Site URL and the redirect allowlist paths above. Adjust Dojah's authorized origin if used. If you use preview URLs, authorize each intended preview origin specifically and connect it to its intended backend. The configured Flutterwave return origin is a single URL, so use the production origin for the assessed flow.

```bash
PAYSPLIT_WEB_ORIGIN='https://your-paysplit.vercel.app'
PAYSPLIT_API_ORIGIN='https://your-paysplit-api.onrender.com'
curl -fsS -o /dev/null -w '%{http_code}\n' "$PAYSPLIT_WEB_ORIGIN/admin/signin"
curl -sS -i -X OPTIONS "$PAYSPLIT_API_ORIGIN/api/v1/me" \
  -H "Origin: $PAYSPLIT_WEB_ORIGIN" \
  -H 'Access-Control-Request-Method: GET' \
  -H 'Access-Control-Request-Headers: authorization,content-type'
```

The first request should return HTTP `200`. The second should return a successful preflight with `Access-Control-Allow-Origin` equal to the exact frontend origin. Open `/signup`, `/signin` and `/admin/signin` directly in a browser to check the static rewrite and Auth configuration.

## 8. Independent deployment checklist

| Location or setting | What to replace or verify |
| --- | --- |
| Git remote and deployment integrations | Connect Render and Vercel to your repository and branch. Create new service and project names. |
| Supabase URL and keys | Use your new project origin, publishable key, and full owner or approved runtime database connection string. Set both frontend and backend Auth variables to this project. |
| Auth users and application records | Create your own administrator and employee accounts through Auth. Apply migrations to a new DB. Do not import old users, settings, balances, payment references or verification results. |
| Admin IDs and email | Copy UUIDs from your Auth project. Use inboxes and verified sender addresses you control. |
| Render and Vercel domains | Replace every hostname used in build variables, CORS origins, Flutterwave return URLs, Supabase Site URL and redirect entries, and any configured Dojah web domain settings. |
| Flutterwave resources | Use your own Test Mode secret, approved sandbox fixture, webhook subscription and optional shared collection number. Start with a clean provider-backed shared setup when supported. |
| Dojah resources | Use your own app ID, public key, widget ID and webhook signing secret. Point deliveries to your new Render service. |
| SMTP credentials | Enter your own verified sender and credentials in Supabase Auth and, if wanted, on Render. Keep them out of Vercel's `VITE_*` variables. |
| [README](README.md), [backend guide](backend/README.md), [frontend guide](frontend/README.md) | These files link to the original assessment deployment. The links are documentary, with no runtime effect. Update your copy if you hand it to your own reviewers. |
| [Assessment audit](ASSESSMENT_AUDIT.md) and [Figma audit](FIGMA_AUDIT.md) | These describe the original release, design files, historical test paths and results. Treat them as evidence for that instance and record your own verification separately. |
| [Local launcher](scripts/dev-flutterwave.sh) | This optional helper expects an ignored `backend/.env.flutterwave-hosted` and uses ports 8002 and 5173. The regular local commands in this guide use your own `backend/.env` and avoid that dependency. If you use the helper, create your own file and check its database target first. |
| Test fixtures and frontend assets | Test UUIDs, reserved example addresses, sandbox data and design references are not required configuration values. No original Supabase project host, Render backend URL or Vercel frontend URL is hardcoded in the runtime application settings. |

External endpoints used by the selected path are the Dojah widget CDN, Flutterwave v3 API and checkout, your configured Supabase project and your optional SMTP host. The Flutterwave checkout URL is checked against the allowed provider hostnames in `backend/app/flutterwave.py`. Keep these provider integrations pointed at their documented endpoints. Use your own branded repository links and configuration wherever you distribute reviewer instructions.

## 9. End-to-end verification

Run these steps on your new instance with a dedicated test employee and test administrator. Use your own inboxes and only sandbox payment data.

1. **Register and verify:** On `/signup`, register the employee, receive the six-digit OTP, enter it on `/check-email`, and confirm the welcome screen opens. Sign out and sign in again at `/signin`.
2. **Resume onboarding:** Open the setup checklist. Save supported profile or destination details, reload, and confirm the app resumes from the completed step. Before KYC approval, confirm restricted setup and payment actions are gated.
3. **Verify KYC and setup:** Begin Dojah from `/verification`, complete the sandbox flow and wait for Verified status. Open `/setup`, complete salary account setup, and reload. The same shared collection should remain available to that employee.
4. **Create destinations and rules:** Open **Destinations**, create a Wallet and a Beneficiary, then create and review their split rules. For a simple check, use a 25% Wallet rule and a 25% Beneficiary rule, with different priorities. Confirm both are Active.
5. **Post one salary:** In a separate admin session at `/admin/signin`, choose **Manage Users → Pay salary** for the prepared employee. Enter ₦100 and an unused cycle. Open Flutterwave and choose **Bank Transfer**. Use the completion path provided by your Flutterwave sandbox, return to PaySplit, and wait for verification. Open the Pay-ins report and verify the employee, reference, confirmed amount and breakdown. With only the two example rules active, expect ₦25 in the Wallet, ₦25 Successful to the beneficiary, and ₦50 remaining from that credit.
6. **Check idempotency:** With the same admin session, refresh the completed return screen if the provider reference and transaction ID remain in the URL. The history should still show one credit and one automatic run for that cycle. If webhook delivery is configured, inspect or redeliver only your own Test Mode event and check the same result.
7. **Run manually:** Pause all the employee's active rules. Use a separate unused pay cycle to post another ₦100. Confirm it has no split yet. Reactivate the desired rules. Open **Split Rules → Run Now**, choose the unsplit cycle, click **Review Split**, then **Confirm Split**. The result should be Manual, and reopening the cycle should offer **View Run**.
8. **Send Money:** Open **Destinations → Beneficiary → Send Money** and send an amount within the available salary balance, such as ₦5. Confirm one Successful transaction and one ₦5 debit. Attempt more than the displayed balance and confirm that the balance and transfer count stay the same after rejection.
9. **History and receipts:** Open **Split Rules → Split History** and inspect both runs. Open **Transactions**, locate the beneficiary movement, open its receipt and verify amount and status. Use **Export Statement** to download a CSV or PDF. Refresh the employee view and check the balances and history persist.
10. **Notifications and admin:** Check the employee's in-app notices for verification, salary receipt and split completion. If optional backend SMTP is configured, verify delivery in your test inbox separately from signup OTP. In Admin Overview or the employee's **Pay-ins** tab, open **View details** and match the reference, credit and split outcomes to the employee record.

### Local regression tests

Use a separate disposable PostgreSQL database, with a name starting with `paysplit_assessment` for the full suite. Do not point pytest at the hosted database. `PAYSPLIT_TEST_DB` in this snippet is a shell convenience variable, not a PaySplit setting. Set `DATABASE_URL` only for the migration command; several tests purposely configure their own separate database settings.

```bash
cd backend
.venv/bin/python -m pip install -r requirements-dev.txt
PAYSPLIT_TEST_DB='postgresql+psycopg://test_owner:TEST_PASSWORD@127.0.0.1:5432/paysplit_assessment_test'
APP_ENV=development DEMO_MODE=false DATABASE_URL="$PAYSPLIT_TEST_DB" .venv/bin/alembic upgrade head
env -u DATABASE_URL -u APP_ENV -u DEMO_MODE TEST_DATABASE_URL="$PAYSPLIT_TEST_DB" .venv/bin/python -m pytest -q
```

```bash
cd frontend
npm ci
npm run build
node --test tests/*.test.js
```

## 10. Troubleshooting

| Symptom | Check and resolve |
| --- | --- |
| Flutterwave webhook returns HTTP `503` and “Flutterwave webhooks are not configured” | The backend has no effective `FLUTTERWAVE_WEBHOOK_SECRET`. If using delivery, set the matching Flutterwave Test Mode secret hash on Render and redeploy. The authenticated admin checkout return still works without a webhook. |
| Flutterwave webhook returns `401` or `ignored` | A `401` means the v3 `verif-hash` is missing or differs from the configured value. `ignored` can mean the event is not a successful `charge.completed`, or its reference does not match an intent in this instance. Check test account, endpoint and delivery details. |
| Shared account remains `awaiting-setup` or Pay salary is disabled | Sign in as the employee, confirm email, finish Dojah, and complete Salary Account Setup. Check whether you supplied a compatible Sandbox BVN and a v3 Test key. A system-wide account alone does not mark a fresh employee's setup complete. |
| “Flutterwave is still reconciling the shared Test Mode account request” | A provisioning call was dispatched without a usable recorded account result. Check the Flutterwave dashboard and logs for that provider request. Reconcile with Flutterwave before using an override. Do not reset the dispatch marker or provision replacement accounts blindly. |
| PaySplit says Flutterwave confirmed a different or missing virtual account | The transaction verification response must report `meta.virtualaccountnumber` matching the saved intent. Check your own account setup and Test Mode checkout compatibility with Flutterwave. Preserve the destination check. If the intent already exists, retain its reference while investigating; use an unused cycle for a new test. |
| Pay-in return asks for sign-in or reports a missing transaction ID | Keep the original allowlisted admin session signed in during checkout, configure the correct return origin, and let the provider redirect the browser. If eligible and the return URL has the original provider ID and reference, use **Verify again**. If signed webhook delivery already confirmed the payment, inspect **Pay-ins** before creating another checkout. |
| Alembic fails with duplicate schema, unknown revision or permission denied | Check the exact project host, database username and existing `alembic current`. In a fresh project, leave schema creation to the first revision. With an existing database, match the deployed checkout's revisions and investigate before applying more DDL. Run with a schema-owning migration role. Never stamp or drop a database to hide a mismatch. |
| Database is unreachable or readiness returns `503` | Check URL encoding, credentials, SSL, pooler host and port, and database network restrictions for your client. Try the Supabase Session pooler on port 5432 for IPv4. Compare `alembic current` with `heads`; `/health` by itself does not validate the database. |
| Browser CORS error | Match the exact frontend origin in Render's `FRONTEND_ORIGINS`. Save and redeploy. Check the OPTIONS probe above. Put the backend URL in `VITE_API_BASE_URL` and the frontend origin in `FLUTTERWAVE_RETURN_ORIGIN`. |
| Supabase Auth unavailable, invalid session or user forbidden | For Auth `503`, verify Render's Supabase URL/key and connectivity. For `401`, sign in again and ensure Vercel points to the same project as Render. For admin `403`, check email confirmation and compare the signed-in user's Auth UUID with `ADMIN_USER_IDS`. New Vercel values require a rebuild. |
| Signup OTP missing or not accepted | Check Email provider and Confirm email settings, six-digit OTP, signup template, sender verification, Supabase Auth logs, spam and rate limits. Default SMTP restricts recipients. Paste the newest code exactly and request a resend in PaySplit when needed. If a reset link fails, check exact redirect paths and disable provider link rewriting. |
| In-app notifications work but backend email does not | Auth email and financial email use separate senders. Check Render's `SMTP_HOST`, `SMTP_FROM_EMAIL`, matching username/password and TLS settings. Verify the sender and provider's permitted ports. Render Free blocks outbound ports 25, 465 and 587. Paid services can use 465 or 587. Supabase Auth SMTP runs independently. [Render SMTP port rules](https://render.com/articles/can-i-send-email-over-smtp-from-render) An SMTP `535` is an authentication error; correct the SMTP credentials. The in-app queue does not require SMTP. |
| Dojah webhook `503`, `401` or `ignored` | `503` means the backend signing secret is missing. `401` means the signature header, raw payload or secret did not match. For `ignored`, check the flow's widget ID, case-sensitive outcome, reference ID, event age and that you launched the widget from PaySplit. Dojah delivery logs and redacted backend logs can help locate which check failed. |
| Dojah modal cannot open or status stays pending | Confirm the sandbox app, public key, and widget ID belong together. Check browser access to `widget.dojah.io`, allowed origin, camera and popup settings. Confirm webhook notifications are enabled and the flow returns the required Nigeria, identity and selfie steps. |
| Render build or service startup fails | Check Root Directory `backend`, Python version, install logs, `app.main:app`, and binding to `0.0.0.0:$PORT`. Inspect environment validation errors. A configured backend must keep legacy flags disabled and migrate the correct target. |
| Vercel shows a sample experience, build error or nested-route `404` | Set the three frontend API/Auth variables in Production and redeploy. Check Root Directory `frontend`, Node.js 22, `npm ci`, `npm run build`, output `dist` and the checked-in SPA rewrite. Do not test the deployment with an empty API base URL. |

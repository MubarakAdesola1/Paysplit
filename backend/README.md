# PaySplit API

FastAPI serves the assessment API on Render with Supabase Auth, the existing PostgreSQL schema `paysplit`, Dojah sandbox KYC and Flutterwave Test Mode. [Hosted readiness](https://paysplit-backend-txwr.onrender.com/api/v1/ready) · [OpenAPI](https://paysplit-backend-txwr.onrender.com/docs)

## Run locally

```sh
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt -r requirements-dev.txt
cp .env.example .env
.venv/bin/alembic upgrade head
.venv/bin/uvicorn app.main:app --reload --port 8000
```

Populate the ignored `.env` before migrating. Set the local PostgreSQL `DATABASE_URL`, `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, and `FRONTEND_ORIGINS`. Add the exact approved Vite or production origin. Put authorized Supabase user IDs in `ADMIN_USER_IDS`.

Set `SALARY_PAYMENT_PROVIDER=flutterwave`, `FLUTTERWAVE_MODE=test`, the Flutterwave test secret and sandbox BVN, and `FLUTTERWAVE_RETURN_ORIGIN` to the frontend origin. Shared collection is the default in Test Mode. Set the configured Dojah sandbox app ID, public key, widget ID and webhook secret on the backend. Register the signed Dojah callback at `/api/v1/webhooks/dojah`.

Admin checkout confirms the payment on return from Flutterwave using authenticated server-side provider verification. If Flutterwave webhook delivery is configured, use the signed endpoint `/api/v1/webhooks/flutterwave` and its existing matching secret hash. The checkout return works independently. Keep Flutterwave, Dojah and SMTP secrets on the backend. In-app notifications work independently of SMTP.

## Regression tests

Point these commands at an existing disposable PostgreSQL database named with the `paysplit_assessment` prefix. Use the same value for both commands. Do not use the hosted assessment database for pytest.

```sh
PAYSPLIT_DISPOSABLE_URL=postgresql+psycopg://paysplit:your_local_password@127.0.0.1:5432/paysplit_assessment_test
DATABASE_URL="$PAYSPLIT_DISPOSABLE_URL" .venv/bin/alembic upgrade head
TEST_DATABASE_URL="$PAYSPLIT_DISPOSABLE_URL" .venv/bin/python -m pytest -q
```

Set `DATABASE_URL` only on the migration command. The suite configures separate regular and assessment settings in several tests. See the [assessment checklist](../ASSESSMENT_AUDIT.md) for current evidence.

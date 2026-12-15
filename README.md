# PaySplit

PaySplit allocates confirmed salary to Wallets and Beneficiaries. Employees set split rules and can run an unsplit pay cycle manually. The assessment uses Supabase Auth and PostgreSQL, Dojah sandbox KYC, and Flutterwave Test Mode.

- [Hosted application](https://frontend-delta-orcin-82.vercel.app/)
- [Admin sign-in](https://frontend-delta-orcin-82.vercel.app/admin/signin)
- [API readiness](https://paysplit-backend-txwr.onrender.com/api/v1/ready) and [OpenAPI](https://paysplit-backend-txwr.onrender.com/docs)
- [Verification checklist](ASSESSMENT_AUDIT.md) and [walkthrough script](DEMO.md)
- [Standalone deployment guide](STANDALONE_DEPLOYMENT_GUIDE.md) for a new Supabase project and independent provider accounts

## Reviewer access

Use [Sign up](https://frontend-delta-orcin-82.vercel.app/signup) with an inbox you control, verify the emailed code, and follow the onboarding checklist. Use the supplied assessment employee and admin accounts for the funded journey. Ask the submitter for access through the agreed private channel if those accounts were not supplied. Administrative access is limited to allowlisted Supabase users.

1. As an eligible employee, open Salary Setup and complete access to the shared collection account. Create a Wallet and Beneficiary, then review and activate their split rules.
2. As an admin, open Manage Users, select a verified employee with salary setup complete, and choose **Pay salary**. Use an unused pay cycle and choose **Bank Transfer** at Flutterwave Test Mode checkout. Allow Flutterwave to return to PaySplit.
3. Open employee Split History and Transactions. Check the confirmed salary, Wallet posting, beneficiary payout and remainder. The Admin Pay-ins view shows the payment reference and split breakdown.
4. For **Run Now**, receive a separate credit with all rules paused, activate the rules you want to run, then review and confirm the unsplit cycle. Beneficiary details also support **Send Money** from available salary funds. Open a receipt or export a CSV or PDF statement from Transactions.

## Local setup and checks

Use Python 3.12, PostgreSQL and Node.js 20.19+ or 22.12+. Follow the [backend configuration guide](backend/README.md) and [frontend configuration guide](frontend/README.md). Configure test provider settings in ignored environment files. Use a disposable PostgreSQL database for automated tests.

```sh
cd backend
python3 -m venv .venv
.venv/bin/python -m pip install -r requirements.txt -r requirements-dev.txt
cp .env.example .env
# Fill in local PostgreSQL and assessment provider settings before migrating.
.venv/bin/alembic upgrade head
.venv/bin/uvicorn app.main:app --reload --port 8000
```

```sh
cd frontend
npm ci
cp .env.example .env.local
# Configure Supabase and the API origin before starting Vite.
npm run dev
npm run build
node --test tests/*.test.js
```

The full backend suite needs a migrated, disposable PostgreSQL database. See the backend guide for the test command and database isolation.

## Assessment scope and limitations

The shared Flutterwave Test Mode account uses owner-specific checkout references. Funded beneficiary allocations post a balanced ledger debit and display Successful in PaySplit without moving external funds. Dedicated salary accounts, international KYC, Wallet-to-salary transfers and production compliance are outside the assessment. Hosted transactional email delivery and some notification events remain unverified or unavailable. The checklist distinguishes hosted evidence, local fixtures and open criteria.

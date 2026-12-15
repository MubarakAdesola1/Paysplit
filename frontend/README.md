# PaySplit frontend

Use Node.js 20.19+ or 22.12+.

```sh
npm ci
cp .env.example .env.local
npm run dev
npm run build
node --test tests/*.test.js
```

Configure `VITE_API_BASE_URL`, `VITE_SUPABASE_URL` and `VITE_SUPABASE_PUBLISHABLE_KEY` in the ignored `.env.local`. Local API URLs can include the `/api/v1` suffix. Match the Supabase project configured on the backend. Put only the Supabase publishable key in the frontend.

## Hosted deployment

Vercel builds from `frontend` with `npm ci`, `npm run build` and the `dist` output directory. `vercel.json` handles direct links to nested screens. Production points to `https://paysplit-backend-txwr.onrender.com/api/v1`. The frontend origin is `https://frontend-delta-orcin-82.vercel.app`.

Supabase email signup requires email confirmation, a six-digit OTP, and a confirmation template containing `{{ .Token }}`. Password recovery uses the approved `/reset-password` redirect on the same origin. For public email delivery, configure approved SMTP in Supabase and verify with an inbox outside the project team. This is separate from the backend transactional notification queue.

Start at [customer sign-in](https://frontend-delta-orcin-82.vercel.app/signin) or [admin sign-in](https://frontend-delta-orcin-82.vercel.app/admin/signin). See the [reviewer workflow](../README.md#reviewer-access) and [Figma audit](../FIGMA_AUDIT.md).

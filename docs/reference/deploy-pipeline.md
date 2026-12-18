# What the Deploy workflow does (`.github/workflows/deploy.yml`)

Read from the file on 2026-12-17. The file wins if this note and it ever differ.

- It runs on a push to `main` and on a manual run from any branch.
- Both start with `npm run typecheck` and `npm test`. If either fails, nothing is published:
  no key upload, no migration, no deploy.
- Both then apply pending migrations to the production database, then deploy the Worker and
  `site/`, then fetch `/api/health`.
- On a push only, a provider's live keys are uploaded: Uber (all four `UBER_PROD_*` secrets) and
  Stripe (both `STRIPE_LIVE_*` secrets), each only when its full set is present.
- A manual run uploads no Stripe or Uber keys and leaves the Worker's current ones in place.
- Runs go one at a time (`concurrency: deploy`) and a running deploy is not cancelled.

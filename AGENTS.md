# AGENTS.md

thebullandbloom.com: floral design by Anthony Demonia. A static site plus a Cloudflare Worker
store (Hono, TypeScript, D1 database, Stripe payments, Uber Direct delivery, Resend email).
Ryan Fuchs builds it; Anthony operates it. `README.md` is the fuller guide. Read it before
changing anything about deploys, secrets or config.

## Folder map
- `site/`: the pages and images, served as is, no build step.
- `src/`: the Worker. `routes/` (storefront, webhooks, admin), `core/` (pure logic),
  `adapters/` (Stripe, Google, Uber, Instagram, mail), `jobs/` (the 15-minute cron).
- `migrations/`: D1 schema, numbered `NNNN_name.sql`, applied in order.
- `store.config.json`: menu, prices, delivery zones, classes (`offers`), mail sender.
- `tests/`: vitest, mirrors `src/`; `tests/fakes/` stands in for outside services.
- `docs/superpowers/specs/` and `plans/`: the design and the build plans, dated.
- `scripts/`: one-off setup scripts that touch Cloudflare, Stripe, Google and Uber. Do not run.

## Check a change
Run from the repo root after `npm ci`:
- `npm run typecheck` (`tsc --noEmit`): passes.
- `npm test` (`vitest run`, local workerd with a throwaway D1, touches no remote). If a test
  fails, check whether it already fails on `main` before chasing it.
- There is no lint script. `npm run dev` (`wrangler dev`) serves locally and needs `.dev.vars`.

## Never without Ryan's word
- Anything that deploys: `npm run deploy`, `wrangler deploy`, the Deploy workflow, the setup
  scripts in `scripts/`.
- Pushing to `main`. A push to `main` runs the Deploy workflow, which swaps in the live Stripe
  and Uber keys and publishes production.
- Migrations against a real database: any `wrangler d1 ... --remote`, `scripts/launch-reset.sql`.
  Local (`--local`) is fine.
- Anything that spends or charges money: live Stripe calls, real Uber deliveries or quotes,
  ads, new paid Cloudflare resources.
- Secrets: never write them into the repo. `.dev.vars` stays untracked.

## Working here
- A new feature gets a spec in `docs/superpowers/specs/` (and a plan in `plans/`), dated
  `YYYY-MM-DD-<name>`, matching the existing ones.
- Decisions are logged with numbers (D11, D55, ...): in the spec's "Decisions" section
  (`docs/superpowers/specs/2026-09-07-store-design.md` section 3 for the store) or the dated
  spec of the feature that made them. Add new ones there, never only in chat.
- Tests run against local fakes only. Do not point a test at a live service.

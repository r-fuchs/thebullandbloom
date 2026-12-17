# The Bull and Bloom
<!-- project-sheet: v1 -->

## What it is

thebullandbloom.com: floral design by Anthony Demonia. A static site plus a Cloudflare Worker
store (Hono, TypeScript, D1 database, Stripe payments, Uber Direct delivery, Resend email).
Ryan Fuchs builds it; Anthony operates it. `README.md` is the fuller guide: read it before
changing anything about deploys, secrets or config.
- State file: none (`.github/workflows/deploy.yml` records how it ships).
- Decisions file: none of its own. Decisions carry numbers (D11, D55, ...) in the spec's
  "Decisions" section: for the store, section 3 of `docs/superpowers/specs/2026-09-07-store-design.md`.
  Add new ones there or in the dated spec of the feature that made them, never only in chat.
- Specs and plans: every new feature gets a dated spec in `docs/superpowers/specs/` AND a dated
  plan in `docs/superpowers/plans/`, named `YYYY-MM-DD-<name>`, matching the existing ones.
- Reference: `docs/reference/`. `rules-trace-2026-12-17.md` shows where each old rule went;
  `preview-versions-and-live-worker.md` covers version addresses and what a preview upload does.
- Folders: `site/` (pages and images, served as is, no build step); `src/` (the Worker:
  `routes/`, `core/`, `adapters/`, `jobs/` for the 15-minute cron); `migrations/` (D1 schema,
  `NNNN_name.sql`, applied in order); `store.config.json` (menu, prices, delivery zones, classes
  under `offers`, mail sender); `tests/` (mirrors `src/`, `tests/fakes/` stands in for outside
  services); `scripts/` (one-off scripts that touch the real Cloudflare, Stripe, Google and
  Uber accounts).

## How to check a change

Run from the repo root after `npm ci`:
- `npm run typecheck` (`tsc --noEmit`): prints nothing and exits 0 when it passes.
- `npm test` (`vitest run`, local workerd with a throwaway D1, fake keys, touches no remote):
  ends with "Test Files 50 passed (50), Tests 475 passed (475)" on 2026-12-17. The Deploy
  workflow runs these same two steps and stops before publishing if either fails.
- There is no lint script. `npm run dev` (`wrangler dev`) serves locally and needs `.dev.vars`.

## Where Ryan tries it

None yet: a push to `main` is production. There is no preview. The `workers.dev` address in the
README is the live Worker and the live database. Cloudflare version addresses also share the live
database and secrets, so a trial booking there makes a real hold (see `docs/reference/`).
Landing on `main` publishes the store. Building a preview is issue #27 ("Build a preview of the
store, so a change can be looked at before it is live"). Until it exists, a change is seen
locally with `npm run dev`.

## Objective and ranked list

Objective: not set yet. The ranked list is the repository's open issue list on GitHub
(`r-fuchs/thebullandbloom`), read top to bottom; no label or board sets the order yet.

## What must never happen here

What the pipeline does (`.github/workflows/deploy.yml`): a push to `main` and a manual run both
test, apply pending migrations to the production database, then deploy. On a push only, a
provider's live keys (Uber: all four `UBER_PROD_*`; Stripe: both `STRIPE_LIVE_*`) are uploaded
when that provider's full set of secrets is present. A manual run uploads no Stripe or Uber keys
and leaves the Worker's current ones.
- Anything that changes the live Worker or its release: `npm run deploy`, `wrangler deploy`,
  `versions deploy`, `secret put`, `delete` or `bulk`, `rollback`, the Deploy workflow (push or
  manual run) go live for customers; `versions upload` does not, but its address uses the live
  database and secrets and it can block the next release. [written stop; guard G1 planned]
  *(Design, Dec 17 2026)* (stop: live)
- Pushing or merging to `main`, here or on github.com: it runs the Deploy workflow. [written stop;
  guard G1 planned] *(Design, Dec 17 2026)* (stop: live)
- Running anything in `scripts/`, whatever it does: they touch the real accounts (for example
  `uber-cancel.sh` can cancel a real delivery and deploys nothing). [written stop; guard G1
  planned] *(Design, Dec 17 2026)* (stop: live)
- Migrations against a real database (any `wrangler d1 ... --remote`, `scripts/launch-reset.sql`),
  or any command carrying the live Stripe or Uber keys: the data cannot be put back. Local
  (`--local`) is fine. [written stop; guard G2 planned] *(Design, Dec 17 2026)* (stop: undo)
- Anything that spends or charges money (live Stripe calls, real Uber deliveries or quotes,
  ads, new paid Cloudflare resources). [written stop; guard G2 planned] *(Design, Dec 17 2026)*
  (stop: money)
- Sending, posting or sharing for the store under Ryan's or Anthony's name (customer mail,
  Instagram, ads). [written stop] *(Design, Dec 17 2026)* (stop: sent)
- Writing a secret into the repo (`.dev.vars` stays untracked), or pointing a test at a live
  service (tests use local fakes only). [written stop] *(Design, Dec 17 2026)*
- Today nothing automatic stops a deploy, a merge or a manual run, here or on github.com: these
  are written stops until guard G1 is built. GitHub's own protection (a rule on `main`, a
  required approval on the deploy job) is not on. *(Design, Dec 17 2026)*

## Exceptions

None.

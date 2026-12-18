# The Bull and Bloom
<!-- project-sheet: v1 -->

## What it is

thebullandbloom.com: floral design by Anthony Demonia. A static site plus a Cloudflare Worker
store (Hono, TypeScript, D1 database, Stripe payments, Uber Direct delivery, Resend email).
Ryan Fuchs builds it; Anthony operates it. `README.md` is the fuller guide: read it before changing
deploys, secrets or config.
- State file: none. Decisions file: none of its own. New numbered decisions (D11, ...) go in
  section 3 of `docs/superpowers/specs/2026-09-07-store-design.md` for the store, or in the dated
  spec of the feature that made them, never only in chat.
- Every new feature gets a dated spec in `docs/superpowers/specs/` AND a dated plan in
  `docs/superpowers/plans/`, named `YYYY-MM-DD-<name>`, like the existing ones.
- Reference: `docs/reference/` (rules trace, deploy pipeline, preview versions and the live Worker).
- Folders: `site/` (pages and images, no build step); `src/` (the Worker: `routes/`, `core/`,
  `adapters/`, `jobs/` for the 15-minute cron); `migrations/` (D1 schema, `NNNN_name.sql`, in
  order); `store.config.json` (menu, prices, delivery zones, classes under `offers`, mail
  sender); `tests/` (mirrors `src/`; `tests/fakes/` stands in for outside services);
  `scripts/` (one-off scripts that touch the real Cloudflare, Stripe, Google, Uber accounts).

## How to check a change

From the repo root after `npm ci`:
- `npm run typecheck` (`tsc --noEmit`): prints nothing and exits 0 when it passes.
- `npm test` (`vitest run`, local workerd, throwaway D1, fake keys, no remote): ends with "Test
  Files 50 passed (50), Tests 475 passed (475)" on 2026-12-17. The Deploy workflow runs both.
- No lint script. `npm run dev` (`wrangler dev`) needs `.dev.vars`.

## Where Ryan tries it

Try it: there is no preview, so he cannot try a version first (building one is issue #27); a change is tried locally with `npm run dev`
Handover check: `handover/check.sh release-next` (tested by `handover/test.sh`)
Live version: `handover/live.sh` (the last finished Deploy run, only if it succeeded; the Worker does not report its own version)
A version waits as the draft pull request from `release-next`, aimed at `main`; the check is true
at its last read only. A push to `main` is production; the `workers.dev` address is the live Worker
and database, and Cloudflare version addresses share its database and secrets (a trial booking
there makes a real hold; `docs/reference/`). A version lands only when `main` has not moved since
it was shown: run the check again just before landing, then `handover ready-to-land`. The merge
makes a new commit: `--lands-by content`.

## Objective and ranked list

Objective: not set yet
Ranked list: issues r-fuchs/thebullandbloom, order in #29
No label or board sets the order; the pinned issue holds it.

## What must never happen here

The pipeline: a push to `main` and a manual run both apply pending migrations to the
production database and deploy; a failed typecheck or test stops either before publishing; a push
uploads the live Stripe and Uber keys, a manual run leaves the Worker's current ones
(`docs/reference/deploy-pipeline.md`).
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

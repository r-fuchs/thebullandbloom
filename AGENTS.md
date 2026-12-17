# The Bull and Bloom
<!-- project-sheet: v1 -->

## What it is

thebullandbloom.com: floral design by Anthony Demonia. A static site plus a Cloudflare Worker
store (Hono, TypeScript, D1 database, Stripe payments, Uber Direct delivery, Resend email).
Ryan Fuchs builds it; Anthony operates it. `README.md` is the fuller guide: read it before
changing anything about deploys, secrets or config.
- State file: none. The pipeline file `.github/workflows/deploy.yml` is the record of how it ships.
- Decisions file: none of its own. Decisions carry numbers (D11, D55, ...) in the spec's
  "Decisions" section: for the store, section 3 of `docs/superpowers/specs/2026-09-07-store-design.md`.
  Add new ones there or in the dated spec of the feature that made them, never only in chat.
- Specs: `docs/superpowers/specs/`, plans in `docs/superpowers/plans/`, both dated
  `YYYY-MM-DD-<name>`, matching the existing ones.
- Reference: `docs/reference/`. `rules-trace-2026-12-17.md` shows where each old rule went.
- Folders: `site/` (pages and images, served as is, no build step); `src/` (the Worker:
  `routes/`, `core/`, `adapters/`, `jobs/` for the 15-minute cron); `migrations/` (D1 schema,
  `NNNN_name.sql`, applied in order); `store.config.json` (menu, prices, delivery zones, classes
  under `offers`, mail sender); `tests/` (mirrors `src/`, `tests/fakes/` stands in for outside
  services); `scripts/` (one-off setup scripts that touch the real Cloudflare, Stripe, Google
  and Uber accounts).

## How to check a change

Run from the repo root after `npm ci`:
- `npm run typecheck` (`tsc --noEmit`): prints nothing and exits 0 when it passes.
- `npm test` (`vitest run`, local workerd with a throwaway D1, fake keys, touches no remote):
  ends with "Test Files 50 passed (50), Tests 475 passed (475)" on 2026-12-17. The Deploy
  workflow runs these same two steps and stops before publishing if either fails.
- There is no lint script. `npm run dev` (`wrangler dev`) serves locally and needs `.dev.vars`.

## Where Ryan tries it

None yet: a push to `main` is production. There is no preview. The `workers.dev` address in the
README is the same Worker and the same database as the live store, so a manual run of the Deploy
workflow from any branch changes the live store and applies migrations to the real database.
Landing on `main` publishes the store with the live Stripe and Uber keys swapped in. Until
there is a real preview, a change is only seen locally (`npm run dev`) before it goes live. A
preview is the first item to add to the ranked list.

## Objective and ranked list

Objective: not set yet. The ranked list is the repository's open issue list on GitHub
(`r-fuchs/thebullandbloom`), read top to bottom; no label or board sets the order yet.

## What must never happen here

- Anything that deploys (`npm run deploy`, `wrangler deploy`, the Deploy workflow, the setup
  scripts in `scripts/`): it publishes the live store, and a manual run also changes the real
  database. [guard hook, G1] *(Design, Dec 17 2026)* (stop: live)
- Pushing or merging to `main`: the Deploy workflow runs on every push, swaps in the live Stripe
  and Uber keys and publishes production. A merge on GitHub counts the same as a push.
  [guard hook, G1] *(Design, Dec 17 2026)* (stop: live)
- Migrations against a real database (any `wrangler d1 ... --remote`, `scripts/launch-reset.sql`),
  or any command carrying the live Stripe or Uber keys: the data cannot be put back. Local
  (`--local`) is fine. [guard hook, G2] *(Design, Dec 17 2026)* (stop: undo)
- Anything that spends or charges money (live Stripe calls, real Uber deliveries or quotes,
  ads, new paid Cloudflare resources). [guard hook, G2] *(Design, Dec 17 2026)* (stop: money)
- A force push to `main`, or deleting a branch or worktree that holds work saved nowhere else.
  [guard hook, G8] *(Design, Dec 17 2026)* (stop: undo)
- Sending, posting or sharing for the store under Ryan's or Anthony's name (customer mail,
  Instagram, ads copy). [written stop] *(Design, Dec 17 2026)* (stop: sent)
- Writing a secret into the repo: `.dev.vars` stays untracked. [written stop] *(Design, Dec 17 2026)*
- Pointing a test at a live service: tests use local fakes only. [written stop]
  *(Design, Dec 17 2026)*
- Until GitHub's own protection is on (a rule on `main` and a required approval on the deploy
  job), the guard hook is the only guard. A merge or manual run started on github.com bypasses
  it, and nothing is yet set up to stop it there. *(Design, Dec 17 2026)*

## Exceptions

None.

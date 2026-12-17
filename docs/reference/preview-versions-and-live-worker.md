# Version addresses, previews and the live Worker

Facts from the Plan 7 launch (2026-10-02) and PR #13 (2026-10-12), taken from Ryan's saved
project notes. Not re-run since: they describe what happened then. What the repository itself
confirms is marked "repo".

## A version address is not a preview

- `wrangler versions upload --preview-alias <alias> --tag <tag> --var SITE_URL:<alias url>`
  uploads a version without making it live and gives an address
  `https://<alias>-thebullandbloom.thebullandbloom.workers.dev`. The alias address stays the same
  across re-uploads (it takes about 30 seconds to switch). The `https://<versionid8>-...`
  address works at once.
- That address shares the production database and the production secrets. Stripe is live there:
  a trial booking creates a real hold and a live Stripe Checkout session. Stop at the Stripe
  page, never pay.
- Cloudflare Access does not cover `workers.dev` (admin answers 401 there). The Stripe webhook
  points at thebullandbloom.com. The 15-minute cron runs only on the deployed version. So the
  paid path, email, admin and hold expiry can only be proven in production.
- A new migration must reach the production database before a version that needs it is
  looked at. Even an additive one can fail against existing rows (a unique index over
  duplicates) and block the release.
- Repo: `wrangler.toml` has `workers_dev = true`, so the `workers.dev` address of the
  production Worker is on. The README calls it the "preview URL", but it is the production Worker.

## An uploaded version can block the next release

- After a preview upload, the Deploy workflow's first `wrangler secret put` fails with "latest
  version of your Worker isn't currently deployed". Production then stays on the old version
  and no deploy step runs (PR #13, 2026-10-12).
- The same thing happened on Plan 5 (see the outcome section of
  `docs/superpowers/specs/2026-09-15-store-plan-5-vase-tax-zones-design.md`): fixed by promoting
  the uploaded version with `wrangler versions deploy` and rerunning.
- Fix used: a plain `wrangler deploy` from an up-to-date `main` checkout clears the stuck
  state, then the next push-to-main run passes. Ryan ran it.

## Every way to change the live Worker

Wrangler's own help lists these. Each changes what customers get, or what the Worker can do:
`wrangler deploy`, `npm run deploy`, `wrangler versions deploy` (promotes a version),
`wrangler versions upload` (creates a version and can block the next release, as above),
`wrangler secret put`, `secret delete`, `secret bulk` (each makes a new version go live at once),
`wrangler rollback`, `wrangler delete`, `wrangler triggers deploy`, the Deploy workflow, and the
setup scripts in `scripts/`.

## A trap when deploying by hand

Run `git merge --ff-only` as its own command and read its output before `wrangler deploy`.
Once a stale local `main` (137 commits behind) skipped the merge, so wrangler ran on the old
tree, found no `wrangler.toml` and generated `wrangler.jsonc`. Delete any generated
`wrangler.jsonc`. Vitest in the main checkout also reads `.worktrees/`, which doubles the test
count.

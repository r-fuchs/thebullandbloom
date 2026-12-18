# Where each old rule went (2026-12-17)

The old `AGENTS.md` became the project sheet. This file shows where every rule went. IDs
are from the rule stocktake (`stocktake-raw/07-bullandbloom-portfolio.md`). "Sheet" means
`AGENTS.md` in this repository.

## The old `AGENTS.md`, line by line

| old lines | what it said | now |
|---|---|---|
| 3-6 | what the project is, who builds and runs it, read `README.md` first | Sheet, "What it is" |
| 9-16 | folder map | Sheet, "What it is", Folders line. `scripts/` "Do not run" is now a guard under "What must never happen here" |
| 20 | `npm run typecheck` passes | Sheet, "How to check a change" |
| 21-22 | `npm test`, touches no remote | Sheet, "How to check a change" |
| 22-23 | if a test fails, check whether it already fails on `main` | standard workflow: "Working habits" (the main-line check) |
| 23 | no lint script; `npm run dev` needs `.dev.vars` | Sheet, "How to check a change" |
| 26-27 | never deploy without Ryan's word | Sheet, "What must never happen here", first line (G1, planned) |
| 28-29 | never push to `main` without Ryan's word | Sheet, second line (G1), now also covering a merge |
| 30-31 | no migrations against a real database; local is fine | Sheet, third line (G2) |
| 32-33 | no spending or charging money | Sheet, fourth line (G2) |
| 34 | never write secrets into the repo | Sheet, "What must never happen here", written stop |
| 37-38 | new feature gets a dated spec and plan | Sheet, "What it is" (Specs line); the sheet keeps the stricter project rule: a dated spec AND a dated plan for every new feature (the standard workflow only asks for a spec on non-trivial work) |
| 39-41 | decisions logged with numbers in the spec | Sheet, "What it is" (Decisions file line) |
| 42 | tests run against local fakes only | Sheet, "What must never happen here", written stop |

## Stocktake IDs

| IDs | where it went |
|---|---|
| BB-A-1 to BB-A-3 | Sheet, "What it is" |
| BB-A-4 to BB-A-9 | Sheet, "What it is" (Folders, Specs lines) |
| BB-A-10 | Sheet, "What must never happen here" (nothing in `scripts/` is run, whatever it does) |
| BB-A-11, BB-A-12, BB-A-14 | Sheet, "How to check a change" |
| BB-A-13 | standard workflow: "Working habits" (main-line check for a failing test) |
| BB-A-15, BB-A-16 | Sheet, first two lines of "What must never happen here" (G1) |
| BB-A-17 | Sheet, third line (G2) |
| BB-A-18 | Sheet, fourth line (G2) |
| BB-A-19 | Sheet, written stop on secrets |
| BB-A-20 | Sheet, "What it is" (Specs and plans line): spec AND plan for every new feature, stricter than the standard workflow |
| BB-A-21 | Sheet, "What it is" (Decisions file line) |
| BB-A-22 | Sheet, written stop on tests and live services |
| BB-C-1 | `CLAUDE.md` is the one line `@AGENTS.md` |
| BB-C-2 | kept as is (`vitest.config.ts`); it is the check behind BB-A-12 and BB-A-22 |
| BB-CI-1 to BB-CI-15 | kept as is (`.github/workflows/deploy.yml`, not changed). The sheet states what it does under "Where Ryan tries it" and the first two guards. BB-CI-3 ("merge only when DNS is ready") says the same as the sheet's second guard and stays in the workflow comment |
| BB-README-1 to BB-README-12 | kept as is (`README.md`, not changed) |
| BB-TEST-1 to BB-TEST-3 | kept as is (`tests/`, not changed) |
| BB-CONF-1 to BB-CONF-4 | kept as is (`store.config.json`, not changed) |
| BB-GIT-1 | kept as is (git facts, nothing to write) |

The line "never delete a branch or worktree holding unsaved work" and the general rule on sends under Ryan's name are in the standard workflow, not repeated on the sheet. The new reference file `preview-versions-and-live-worker.md` holds facts from Ryan's project notes about version addresses, which the old file lacked.

Nothing was deleted. No hard-won fact needed its own reference file: the long how-to
(deploys, secrets, config, classes) is already in `README.md`.

# Contributing: branches, PRs, board, messages

Rules 7 to 9 of [CLAUDE.md](../../CLAUDE.md), in full.

## Branches and PRs
- One branch per issue, `m<milestone>-<issue>-<slug>` (`m0-2-current-build`), a PR to `main`, never a push to `main`.
- The PR says `Closes #N`, the tests run and their results, and what was not verified. It adds its journal file.
- **A change over both repositories** is two PRs that name each other. The one here is merged first, then `witcher3-coop` moves its submodule
  forward. From there, write `Poop-Agency/WitcherOnline#N`.
- **Merge**: with the owner's OK. When someone else works on the project, a review from another person first: a full one above about 150 changed
  lines of mod code, a single reviewer below, or for docs and tools.
- The branch is deleted at the merge (`delete_branch_on_merge`); locally `git fetch --prune`.
- Stage files by name. Fetch and check that the PR is still open before pushing to its branch.

## Emillock's repositories (D5)
- `upstream` is for reading. After a clone: `git remote add upstream <url>`, then `git remote set-url --push upstream DISABLED`.
- A fix we want: `git cherry-pick -x <commit>` on a branch, a PR that names it, its tests run on our version.

## Issues and board
- One task = one issue, here for both repositories, on the ["Witcher 3 Co-op" board](https://github.com/orgs/Poop-Agency/projects/4), with its
  milestone, a priority (`P1-high`, `P2-medium`, `P3-low`) and its parts (`scripts`, `client`, `server`, `relay`, `test`).
- `in-game`: only playing can settle it. `question`: waits for the owner's answer.
- `python3 tools/task.py start N` (assigned, "In progress", start date), `review N` when the PR is open, `done N` once
  merged (end date). Needs `gh auth refresh -s project` once.
- A bug or a limit found on the way becomes an issue. The ROADMAP keeps the goals and the "done when".
- **The issues are public.** Before posting a log, remove addresses, account names and paths.

## Messages
- Write where the work is, on the PR or the issue, with the person's `@login`.
- `python3 tools/inbox.py` at session start (the hook in `.claude/settings.json` shows it too), handle, then `--done`.

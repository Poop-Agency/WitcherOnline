# Development journal

One file per pull request, so two PRs never write to the same file.

- **Read**: `python3 tools/journal.py` prints the latest entries with their "Next" lines (`-n 20` for more).
- **Write**: `python3 tools/journal.py --new <slug>` creates `<today>-<slug>.md`; the slug is the branch's name. In
  English, with your handle: what was done, verified and not verified, the failures with their exact message, the next action.

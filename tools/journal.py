#!/usr/bin/env python3
"""The development journal: one file per pull request in docs/dev/journal/ (rule 2 of CLAUDE.md).

    python3 tools/journal.py                    the 5 latest entries: their title and their "Next" lines
    python3 tools/journal.py -n 20              more of them
    python3 tools/journal.py --new <slug>       a new entry's file, to fill in (the slug: the PR's branch)

One file per PR, so two PRs never write to the same file. A file is docs/dev/journal/<date>-<slug>.md and starts with "# <date>: <title> (<handle>,
<platform>)", then what was done, the failures with their exact message, and a "- **Next**: ..." bullet. Windows: py -3 tools/journal.py
"""
import argparse
import re
import sys
from datetime import date
from pathlib import Path

JOURNAL = Path(__file__).resolve().parent.parent / "docs" / "dev" / "journal"
NAME = re.compile(r"(\d{4}-\d{2}-\d{2})-[a-z0-9][a-z0-9.-]*\.md")
TEMPLATE = """# {day}: <title> (<handle>, <platform>)

- **Done**: <what was done, with its issue and PR>
- **Verified**: <the tests run and their result; "not verified" for the rest>
- **Failures**: <the exact message of each, or "none">
- **Next**: <the next action>
"""


def entry_error(path):
    """Why `path` is not a journal entry, or None."""
    m = NAME.fullmatch(path.name)
    if m is None:
        return f"{path.name}: the name is not <yyyy-mm-dd>-<slug>.md (lower case, digits, '-' and '.')"
    first = path.read_text(encoding="utf-8").split("\n", 1)[0]
    # The whole line, not its date alone: "# 2026-11-17" by itself passed.
    if not re.fullmatch(re.escape(f"# {m.group(1)}: ") + r"\S.* \([^(),]+, [^()]+\)", first.rstrip()):
        return f"{path.name}: the first line is not '# {m.group(1)}: <title> (<handle>, <platform>)'"
    return None


def entries(folder=None):
    """The entries' files, the oldest first (by date, then by name)."""
    folder = JOURNAL if folder is None else folder
    return sorted(p for p in folder.glob("*.md") if NAME.fullmatch(p.name))


def next_lines(text):
    """The "- **Next" bullets of an entry, each with the lines that continue it."""
    found, current = [], None
    for line in text.splitlines():
        if re.match(r"- \*\*Next", line):
            current = [line]
            found.append(current)
        elif current is not None and line.startswith(" ") and line.strip():
            current.append(line)
        else:
            current = None
    return ["\n".join(lines) for lines in found]


def new_entry(slug, folder=None, day=None):
    folder = JOURNAL if folder is None else folder
    path = folder / f"{day or date.today().isoformat()}-{slug}.md"
    if NAME.fullmatch(path.name) is None:
        sys.exit(f"journal: '{slug}' is not a slug (lower case, digits, '-' and '.'): use the PR's branch name")
    if path.exists():
        sys.exit(f"journal: {path.name} exists already: add to it, or pick another slug")
    folder.mkdir(parents=True, exist_ok=True)
    path.write_text(TEMPLATE.format(day=path.name[:10]), encoding="utf-8", newline="\n")
    return path


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("-n", type=int, default=5, help="how many entries to show (default 5)")
    parser.add_argument("--new", metavar="SLUG", help="create docs/dev/journal/<today>-SLUG.md from the template")
    args = parser.parse_args()
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")

    if args.new:
        print(new_entry(args.new))
        return
    paths = entries()
    if not paths:
        print("journal: no entry in docs/dev/journal/ yet")
        return
    for path in paths[-args.n:] if args.n > 0 else []:
        text = path.read_text(encoding="utf-8")
        print(text.split("\n", 1)[0].lstrip("# "))
        print(f"  docs/dev/journal/{path.name}")
        for bullet in next_lines(text) or ["- (no Next line)"]:
            print("  " + bullet.replace("\n", "\n  "))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""What waits for you on GitHub (rule 9 of CLAUDE.md): read it before starting.

    python3 tools/inbox.py          this repo's notifications since your last --done + your open issues
    python3 tools/inbox.py --done   then mark them handled (and read on GitHub)
    python3 tools/inbox.py --hook   Claude Code hook (.claude/settings.json): at session start,
                                    and after a git pull / push / commit when something is unread

Notifications come to the GitHub account gh is logged in with: mentions (@login), comments
and reviews on your PRs and issues, assignments. To reach someone, comment on the PR or issue
and mention their login. Windows: py -3 tools/inbox.py

GitHub's "unread" flag is not enough: opening a notification on github.com, in the mobile app or
from its e-mail marks it read, and it vanished from here. So --done keeps its time
in local/inbox.json, and everything updated since then shows, read or not. Without that file (new
machine): unread notifications only.
"""
import argparse
import json
import re
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

REPO = "Poop-Agency/WitcherOnline"
STATE = Path(__file__).resolve().parent.parent / "local" / "inbox.json"  # {"done": "<ISO time>"}


def gh(*args):
    return subprocess.run(["gh", *args], check=True, capture_output=True, encoding="utf-8").stdout


def last_done():
    try:
        return json.loads(STATE.read_text(encoding="utf-8"))["done"]
    except (OSError, ValueError, KeyError):
        return None


def report():
    """(text, count of notifications to handle)"""
    since = last_done()
    # ponytail: one page of 100, enough between two sessions
    query = f"all=true&since={since}&per_page=100" if since else "per_page=100"
    notes = json.loads(gh("api", f"repos/{REPO}/notifications?{query}"))
    lines = [f"{len(notes)} notification(s) " + (f"since your last --done ({since[:16]})" if since else "unread")]
    for n in notes:
        # A CI run (CheckSuite: "README diagrams workflow run failed") has no subject url.
        url = n["subject"]["url"]
        number = f" #{url.rsplit('/', 1)[-1]}" if url else ""
        kind = "PR" if n["subject"]["type"] == "PullRequest" else n["subject"]["type"]
        seen = "" if n["unread"] else "  (already read on GitHub)"
        lines.append(f"  {n['updated_at'][:16]}  {n['reason']:<16} {kind}{number}  {n['subject']['title']}{seen}")

    issues = json.loads(gh("issue", "list", "-R", REPO, "--assignee", "@me", "--json", "number,title"))
    lines.append(f"{len(issues)} open issue(s) assigned to you")
    lines += [f"  #{i['number']}  {i['title']}" for i in issues]
    return "\n".join(lines), len(notes)


def hook():
    """Never fails nor blocks: no gh, no network -> no output."""
    try:
        event = json.load(sys.stdin)
        name = event.get("hook_event_name", "")
        command = event.get("tool_input", {}).get("command", "")
        if name == "PostToolUse" and not re.search(r"\bgit\s+(pull|push|commit)\b", command):
            return
        text, unread = report()
        if name == "PostToolUse" and not unread:
            return
        context = ("GitHub inbox (rule 9 of CLAUDE.md): read and handle it before anything else, "
                   "then python3 tools/inbox.py --done.\n" + text)
        print(json.dumps({"hookSpecificOutput": {"hookEventName": name, "additionalContext": context}}))
    except Exception:
        pass


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--done", action="store_true", help="mark this repo's notifications read")
    ap.add_argument("--hook", action="store_true", help="Claude Code hook mode (JSON on stdin)")
    args = ap.parse_args()
    if args.hook:
        return hook()

    # Taken before the report: whatever arrives while you read it shows next time.
    now = datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    text, count = report()
    print(text)

    if args.done:
        if count:
            gh("api", "-X", "PUT", f"repos/{REPO}/notifications", "-f", "read=true", "-f", f"last_read_at={now}")
        STATE.parent.mkdir(exist_ok=True)
        STATE.write_text(json.dumps({"done": now}) + "\n", encoding="utf-8")
        print(f"handled up to {now}")


if __name__ == "__main__":
    main()

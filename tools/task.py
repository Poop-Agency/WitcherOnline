#!/usr/bin/env python3
"""Move an issue on the project board (github.com/orgs/Poop-Agency/projects/4) and date it.

    python3 tools/task.py start 12    assign me, column "In progress", Start = today
    python3 tools/task.py review 12   column "In review" (PR open)
    python3 tools/task.py done 12     column "Done", End = today
    python3 tools/task.py done 12 --date 2026-10-26   any of them, another day

The "Roadmap" view draws each issue from Start to End. Needs gh with the "project" scope
(gh auth refresh -s project). Windows: py -3 tools/task.py ...
Taken from our other co-op mods (same authors).
"""
import argparse
import datetime
import json
import subprocess

OWNER, NUMBER = "Poop-Agency", "4"
REPO = "Poop-Agency/WitcherOnline"
# step: (the column, the date field)
STEPS = {"start": ("In progress", "Start"), "review": ("In review", None), "done": ("Done", "End")}


def pick(name, have):
    """`name`, checked against what the board has."""
    if name not in have:
        raise SystemExit(f"task.py: the board has no {name!r} (it has {sorted(have)})")
    return name


def gh(*args):
    # gh prints UTF-8; Windows would decode it with the locale's code page.
    return subprocess.run(["gh", *args], check=True, capture_output=True, encoding="utf-8").stdout


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("step", choices=STEPS)
    ap.add_argument("issue", type=int)
    ap.add_argument("--date", default=datetime.date.today().isoformat())
    args = ap.parse_args()
    columns, date_fields = STEPS[args.step]

    project = json.loads(gh("project", "view", NUMBER, "--owner", OWNER, "--format", "json"))["id"]
    fields = {f["name"]: f for f in json.loads(gh("project", "field-list", NUMBER, "--owner", OWNER,
                                                    "--limit", "100", "--format", "json"))["fields"]}
    url = f"https://github.com/{REPO}/issues/{args.issue}"
    item = json.loads(gh("project", "item-add", NUMBER, "--owner", OWNER, "--url", url, "--format", "json"))["id"]

    status = fields["Status"]
    options = {o["name"]: o["id"] for o in status["options"]}
    column = pick(columns, options)
    option = options[column]
    date_field = pick(date_fields, fields) if date_fields else None
    gh("project", "item-edit", "--project-id", project, "--id", item, "--field-id", status["id"],
       "--single-select-option-id", option)
    if date_field:
        gh("project", "item-edit", "--project-id", project, "--id", item, "--field-id", fields[date_field]["id"],
           "--date", args.date)
    if args.step == "start":
        gh("issue", "edit", str(args.issue), "-R", REPO, "--add-assignee", "@me")
    print(f"#{args.issue}: {column}" + (f", {date_field} {args.date}" if date_field else ""))


if __name__ == "__main__":
    main()

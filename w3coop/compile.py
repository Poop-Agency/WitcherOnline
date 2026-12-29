# compile.sh without Git Bash: deploys the mod and the test bot, then has the game compile the scripts and exit.
# Usage: compile.py <tag> [extra deploy args...]
# Exit code 0: no compile error, and the game loaded the mods. The game runs minimized, on a copy of the settings
# (sandbox.py), and the owner's Documents are compared before and after.
import os
import re
import subprocess
import sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, TOOLS)
from config import WO, WORK  # noqa: E402
from run_test import owner_docs_state  # noqa: E402
from sandbox import mods_refused  # noqa: E402


def deploy(extra: list[str]) -> subprocess.CompletedProcess:
    args = [sys.executable, "-I", os.path.join(TOOLS, "deploy.py"), "install", "--scripts-only", "--dlc", "--no-gwent"]
    table = os.path.join(WORK, "scene_inputs.txt")
    if os.path.exists(table):
        args += ["--extra", rf"{table}=mods\modWitcherOnline\scene_inputs.txt"]
    client = os.path.join(WO, "client", "build", "Release", "WitcherOnlineClient.asi")
    bot = os.path.join(TOOLS, "w3test")
    args += ["--extra", rf"{client}=bin\x64_dx12\WitcherOnlineClient.asi",
             "--extra", rf"{os.path.join(bot, 'modW3Test')}=mods\modW3Test",
             "--extra", rf"{os.path.join(bot, 'build', 'w3test.asi')}=bin\x64_dx12\w3test.asi"]
    return subprocess.run(args + extra, capture_output=True, text=True)


def main() -> int:
    tag, extra = sys.argv[1], sys.argv[2:]
    report = os.path.join(WORK, "compile", tag + ".txt")
    os.makedirs(os.path.dirname(report), exist_ok=True)
    if os.path.exists(report):
        os.remove(report)   # left by an earlier run with this tag
    done = deploy(extra)
    print((done.stdout + done.stderr).strip().splitlines()[-1] if done.returncode == 0 else done.stdout + done.stderr)
    if done.returncode:
        print("DEPLOY FAILED - nothing was compiled")
        return 1
    before = owner_docs_state()
    box = os.path.join(WORK, "sandbox-compile")
    env = dict(os.environ, WO_USERNAME="CompileBot", WO_SERVER_IP="127.0.0.1", WO_SERVER_PORT="41999")

    def check() -> str:
        run = subprocess.run([sys.executable, os.path.join(TOOLS, "w3run.py"), "--timeout", "60", "--tag", tag, "--errors", report,
                              "--show", "0", "--sandbox", box, "--", "-debugscripts", "-verifyscriptsandexit"],
                             capture_output=True, text=True, env=env)
        return run.stdout + run.stderr

    def crashed(output: str) -> bool:
        # the check closes with 0 or 3 when it ran to its end; anything else (0xC0000005) and nothing was judged
        code = re.search(r"exited rc=(\d+)", output)
        return bool(code) and int(code.group(1)) not in (0, 3)

    out = check()
    print("\n".join(l for l in out.splitlines() if re.search("ERRORS|exited|killed|not deployed", l)))
    if owner_docs_state() != before:
        print("THE OWNER'S DOCUMENTS CHANGED during the check")
        return 1
    text = open(report, encoding="utf-8").read() if os.path.exists(report) else ""
    errors = [l for l in text.splitlines() if l.startswith("Error")]
    for line in errors[:60]:
        print(re.sub(r"\((\d+)\)", r":\1", line, count=1))
    if crashed(out):
        print("THE GAME CRASHED during the check - not a pass")
        return 1
    refused = mods_refused(box)
    if refused:
        print("MODS REFUSED (" + ",".join(refused) + "): the game would not load them - not a pass")
        return 1
    if errors:
        print(f"errors: {len(errors)}")
        return 1
    if "exited rc=" not in out and not text:
        print("COMPILE CHECK DID NOT RUN:\n" + out[-2000:])
        return 1
    # A function over 64 KB of compiled code passes here and crashes the NEXT start, which reads the scripts back
    # from the game's cache (docs/dev/PITFALLS.md): so the game starts a second time.
    if crashed(check()):
        print("THE GAME CRASHED on its second start, reading the compiled scripts back: is a function over 64 KB?")
        return 1
    print("no compile errors")
    return 0


if __name__ == "__main__":
    sys.exit(main())

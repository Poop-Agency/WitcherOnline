# Test strategy

**"Tested by hand" is not a proof** (D10). A behavior has a scenario that drives two copies of the game and says PASS or FAIL. Play sessions
judge the feel, and find what no scenario looked for.

## What exists

| Level | Command | Needs |
|---|---|---|
| Server | [server/tests/README.md](../../server/tests/README.md), also in CI | Java 21, Python |
| Gwent tools | `gwent/tests/` ([gwent/README.md](../../gwent/README.md)) | Python, some with the game's files |
| Relay | `relay\selftest.py`, `relay\multi_peer_test.py` in `w3coop/`, also in CI | Windows |
| Everything compiles | `build-windows.yml`, on each push | nothing |
| Scripts compile | `compile.py <tag>` in `w3coop/` | Windows, the game |
| One player and a scripted member | `run_test.py party_play` in `w3coop/`; reverse control `W3T_FALLS=off` | Windows, the game once |
| Our features between two games | `run_test.py party_two`, `finisher_seen`, `dialog_pick`, `dialog_talk`, `dialog_shared` in `w3coop/`; reverse controls `W3T_HELP=off`, `W3T_FINISHERS=off` and `deaf`, `W3T_PICKS=off`, `W3T_TALKS=off` and `member-off` | Windows, the game twice |
| Co-op | `run_test.py <scenario>`, `run_suite.py` in `w3coop/` | Windows, the game twice, about 10.6 GB of graphics memory as measured by its author |

Every scenario: [`w3coop/docs/testing.md`](../../w3coop/docs/testing.md).
The whole suite, 2026-12-29: 62 of 67 scenarios pass; four depend on the save (#24), `ride_stall` comes and goes (#25).
First runs with two copies: 2026-12-29 (#5), about 11 GB of memory for both games; the minimum left free was 4 GB out of 32.

## Rules for a test

- First assert the state (both in the world, the party formed, the version), then act, then assert on a **measured value** on **both** sides.
- **Reverse control**: with the change off, the test must FAIL, for the expected reason.
- A fault of the testbed (a hung game, a dead server) is reported as such, never as a fault of the mod, nor as a pass.
- Name the save (`--save`): without it, a run takes the newest one and compares with nothing.
- A failure is run again alone before it is called a regression.
- For a change to what travels, run it once over an imitated bad connection too (`--delay`, `--jitter`, `--loss`).

## Three and four players

One PC runs two copies. How to test 3 and 4 is part of M2 (#12); stand-in players without a game exist for the server
(`server/tests/udp_review_test.py`).

## Each PR says

The game build, the scenarios run with their result, their reverse controls, and what was **not** verified.

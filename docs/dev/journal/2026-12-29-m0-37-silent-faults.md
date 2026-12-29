# 2026-12-29: four faults of the tools that passed unseen (EdouardSence, Linux)

- **Done** (#37): `scene_inputs.py` finds `bundle.py` again, lost since the two repositories became one; `deploy.py` refuses a source that is not there instead of
  removing the installed copy; a matrix stops when the server does not start; a suite that ran nothing no longer passes. CI runs all of `w3coop/tests`: the tests that
  read the game skip themselves.
- **Verified** on Linux, the Windows calls replaced by stand-ins: each new test fails on the code before and passes after. `scene_inputs.py` reads the bundles of build
  5.0.0.1145604: 6219 scenes, 3188 with a single beginning. Its tests against the game pass.
- **Not verified**: a deploy, a matrix or a suite with the real game.
- **Failures**: `test_focus_watch_drops_destroyed_windows` fails on Linux with the stand-ins, before and after: it needs a real Windows.
- **Next**: the review.

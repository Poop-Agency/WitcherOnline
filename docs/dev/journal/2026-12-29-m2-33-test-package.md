# 2026-12-29: a test package, 0.8.0, and its guide (Aure33, WSL2 and Windows)

- **Done** (#33): `CoopVersion()` says 0.8.0, so a player of 0.7.2 is warned. A one-page guide in French and in English (`w3coop/package/GUIDE-FR.txt`,
  `GUIDE.txt`), with the list of things to try for #8; the player README describes what 0.8.0 does. `build_package.py` also runs on Linux and refuses a Git LFS pointer
  in place of an asset bundle. `test_package.py` now runs in CI: it never needed the game.
- **Verified**: the package is built from a clean clone and the artifacts of the build of `f8a5963` (rebuilt once, for the digit names' fix, #36). 73 files: 59 are identical to the repository or to the artifacts, the
  others are written by the builder, or are the loader, the scene table, the guides, licenses and sources. No personal path or name, no test mod. Installed over 0.7.2 it replaces
  every file of the mod; only logs and the older source zip stay. Without the bundles the builder stops, as it should. The package's server passes `server_coop_test.py`.
  73 harness tests pass.
- **Failure**: `server_coop_test.py` still expected 16 channels (`FAIL channel limit not applied`): the limit went to 24 with #15 and the test was forgotten. It reads the
  limit from the server's source now.
- **In the game** (build 5.0.0.1145604, two copies, the package installed over 0.7.2, plus the test bot): `scene_follow`, `version_check`, `party_two` and
  `dialog_shared`, the leader speaking then the member, all pass. Game folder and saves identical afterwards.
- **Not verified**: joining through Steam between two PCs, and the round player menu's look. The relay fix of #40 is not in this package.
- **Next**: the evening on two PCs (#8), with the list at the end of `GUIDE-FR.txt`.

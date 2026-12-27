# 2026-12-28: project set up (Aure33, WSL2)

- **Done** (#1): `Poop-Agency/WitcherOnline` forked again, from Emillock's repository instead of the original (D1); `witcher3-coop`
  imported into `w3coop/` at `d655832`, its paths and its two workflows adapted (D6).
  Milestones M0 to M6, sixteen issues, the board, docs, rules, issue forms and tools, on the model of our other co-op mods. No mod code changed.
- **Verified** (read-only): `wnb_static_check.py` on build 5.0.0.1145604 finds the bridge's signatures, 279 registration sites of 279 in agreement, the short
  string pattern once. The import is identical to its source, file by file, before the adaptation. The
  channels and line numbers of CODEMAP.md, read at `e0a7b48`.
- **Not verified**: the game has not been launched with the mod; nothing has been built; what VISION.md says of 0.7.2 comes from its documentation.
- **Failures**: none.
- **Next**: M0.1 (#2), check the quest-facts pattern against the current build, then launch the game with the published 0.7.2 package, with the owner's go.

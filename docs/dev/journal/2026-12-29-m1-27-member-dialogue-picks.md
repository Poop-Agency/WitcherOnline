# 2026-12-29: any member picks the dialogue answer (Aure33, WSL2 and Windows)

- **Done** (#27): `dialogPicks.ws`, the channel `dp`, the scenarios `dialog_pick` and `dialog_talk`. A member's click is held and asked of the leader's game, which
  takes it as its own; it comes back the way the leader's picks already do, so two clicks at once cannot part the party. An ask names how many of the leader's picks
  the member had seen: a late one cannot answer the same question asked again. No answer from the leader in 10 s: the member goes on alone, as before.
- **Left as it was**: answers that open one's own shop, bench, storage or Gwent game, or that end the talk, stay the member's own.
- **Owner's decision**: the rules for falls stay as they are (VISION.md, #14).
- **Verified** on build 5.0.0.1145604, two copies of the game: `dialog_pick` passes, and fails with `W3T_PICKS=off` ("this game went on, and the leader's did not");
  `dialog_talk` passes with `mh206_old_man` (a contract) and `hr202_racemaster`, both games going on about 1 s after the click; `dialog_sync`, `party_two` and
  `scene_follow` pass. After the last change ("Waiting for" shows only once the member has clicked): `dialog_talk`, `dialog_pick` and `dialog_sync` again, PASS.
  Game folder and saves identical afterwards.
- **Failures**: three runs ended without a verdict when the PC ran short of memory (the guard closes the games); run again once it was free, all pass. `scene_follow` run by hand stops at its default 60 s (the leader needs about 73 s): `--duration 300`, as the suite does.
- **Not verified**: two games in different languages (#11), a timed question, a conversation with several questions in a row, three players, a slow link.
- **Next**: the owner's review; then the next choice in INVENTORY.md.

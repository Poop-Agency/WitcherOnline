# 2026-12-29: any member picks the dialogue answer (Aure33, WSL2 and Windows)

- **Done**: `dialogPicks.ws`, the channel `dp`, the scenario `dialog_pick`. A member's click is held and asked of the leader's game, which takes it as its own; it
  comes back the way the leader's picks already do, so two clicks at once cannot part the party. An ask names how many picks of the leader's the member had seen: a
  late one cannot answer the same question asked again. No answer from the leader in 10 s: the member goes on alone, as before.
- **Left as it was**: answers that open one's own shop, bench, storage or Gwent game, or that end the talk, stay the member's own.
- **Owner's decision**: the rules for falls stay as they are (VISION.md, #14).
- **Verified**: nothing in the game yet, not even that the scripts compile. The offline Python tests run on GitHub (no `pytest` on this machine).
- **Failures**: none yet.
- **Next**: compile, then `dialog_pick` and its reverse control `W3T_PICKS=off`, then `dialog_sync`, `party_two` and `scene_follow` again.

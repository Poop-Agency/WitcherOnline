# 2026-12-29: a member's conversations are the whole party's too (Aure33, WSL2 and Windows)

- **Done** (#30): a member who speaks to someone asks the leader's game, on the new channel `dt`, to speak to the same person (`SendTalkAsk`, `AnswerTalkAsk` in
  `coopEnemies.ws`). The leader's own quests decide what is said (D9), and the other members follow the leader (#29). A leader who is far, busy for more than 8 s,
  without that person or with nothing to hear from them stays outside, and the member goes on alone. Shops stay each player's own.
- **Verified** on build 5.0.0.1145604, two copies of the game: `dialog_shared` with `W3T_TALKS=member` passes with `mh206_old_man` and `hr202_racemaster`: the leader,
  who touches nothing, is in the same scene 1 to 2 s after the member; same journal steps, 204 crowns each, once. `member-shop` passes; `member-off` and `member-gone`
  fail as they should. The leader's direction (also with the person missing), `scene_follow`, `scene_safe`, `dialog_pick` and `dialog_sync` pass. Game folder and saves
  identical afterwards.
- **Failures**: in the first runs nobody spoke: the scenario had the member wait for the leader. The second runs used the old build, because the compile was skipped
  for lack of memory and the script went on; it stops now.
- **Not verified**: the leader's quest elsewhere than the member's, a leader in a fight or a menu, three players, a slow link.
- **Next**: the members' finishers (#15).

# 2026-12-29: the leader's conversations are the whole party's (Aure33, WSL2 and Windows)

- **Done** (#29): the leader's `sc` message names whom it spoke to; a member within 30 m, free and not in a menu speaks to the same person in its own world
  (`FollowTalk` in `coopEnemies.ws`). That starts what its own quests have for them, and takes them on. When the person is missing or has nothing to say, the scene
  itself is played, but only if it has a single beginning: 3188 of the game's 6220 scenes do. Shops stay each player's own. The option for the leader's cutscenes
  turns it off as well.
- **Verified** on build 5.0.0.1145604, two copies of the game: `dialog_shared` passes with `mh206_old_man` and `hr202_racemaster`: the member, who touches nothing,
  is in the same scene 1 to 2 s after the leader and answers for both; the same journal steps on both sides, 204 crowns each, once. Also passes with the person missing
  (`W3T_TALKS=gone`) and with a merchant (`shop`: stays outside); fails with `off` ("the leader talks, and this player hears nothing"). `scene_follow`, `scene_safe`,
  `dialog_pick`, `dialog_sync` and `cutscene_wait` pass; they ran before the last change, which only touches the shop filter. Game folder and saves identical afterwards.
- **Failures**: the merchant's first run brought the member into the shop: a script keeps "\\" as two backslashes, so the filter matched no path (PITFALLS.md).
- **Not verified**: a member whose quest is elsewhere than the leader's (it may hear another conversation, or none), a conversation with several questions, a scene
  the quest starts by itself, three players, a slow link.
- **Next**: a member's own conversations (#30).

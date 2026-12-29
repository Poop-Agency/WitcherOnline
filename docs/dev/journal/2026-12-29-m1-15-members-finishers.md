# 2026-12-29: a member's finishers, seen by everyone (Aure33, WSL2 and Windows)

- **Done** (#15): a member can land the game's own finishers again, and the leader and the others see them on the right victim. The leader agrees to each one
  (channel `fa`) and holds its monster until it is over. How: [FINISHERS.md](../FINISHERS.md), "Members' own finishers". The version is 0.8.1: the messages changed.
- **Verified** on build 5.0.0.1145604, two copies of the game: on the final code `finisher_seen` with `W3T_FINISH_BY=member` passes with
  `man_finisher_01_rp`, `man_finisher_dlc_torso_rp` (shown as another) and with the game's own choice and odds (`W3T_FINISHER=any`). Controls: with
  `W3T_FINISHERS=deaf` the bandit still dies (2 runs of 2); with `off` the test fails, "the bandit died with no finisher". One line earlier (the death animation
  skipped even without a finisher), these passed: `man_finisher_07_lp`, the leader's own (`01_rp`, `02_lp`), `party_two`, `enemy_attacks`, `kill_wound`,
  `shared_enemy`, `enemy_moves`.
- **Not verified**: three players or more, a bad connection (both games were on one PC: the leader's answer came 0.06 to 0.08 s after the blow), automatic
  finishers turned off in the options, a real fight.
- **Failures**: `MODS REFUSED` with no reason given, twice: a field read on what a function returns (`GetFinishers().on`), then a method called on an array a function
  returns (`GetMoveTargets().Size()`). `a body on its feet: up=1.47 ... ragdolled=false`: the monster was given its mind back before it was killed, and began a blow.
  The first unforced runs made no finisher at all: that slope has no 2 m of open ground, which the game asks for.
  Skipping the death animation for every held monster left it standing when no finisher came: `deaf` caught it.
- **Not solved**: on a slope, the leader's dead monster's place can slide up to 3 m from its body (#41).
- **Next**: the owner's OK, then a new package with this in it; three and four players at M3.

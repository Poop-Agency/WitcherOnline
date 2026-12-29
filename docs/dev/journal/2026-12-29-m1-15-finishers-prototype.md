# 2026-12-29: a member sees the leader's finisher (Aure33, WSL2 and Windows)

- **Done** (#15): `finishers.ws`, the channel `fi`, the scenario `finisher_seen`. The leader's finisher plays on the member's screen, on the right victim; the limb goes
  within 0.1 s of the leader's, and the body falls with the leader's victim. What the prototype taught: [FINISHERS.md](../FINISHERS.md).
- **Verified** on build 5.0.0.1145604, two copies of the game: `finisher_seen` passes with `man_finisher_01_rp`, `02_lp`, `07_lp` and `man_finisher_dlc_head_rp` (shown as
  another). Reverse control `W3T_FINISHERS=off`: "the copy died with no finisher". The server's tests pass with 24 channels.
- **The whole suite** (67 scenarios, over the night, each failure run again; most ran before the last changes to `finishers.ws`): 62 pass. The others, in issues: `enemy_projectiles`, `enemy_crowd`, `puppet_walk` and
  `quest_graph` depend on the save (#24); `ride_stall` passes one time in four, with the base mod too (#25). `gwent_selftest` was not run: it needs the board.
- **Testbed fixed**: `member_death`, `leader_death` and `save_reload` expected the game's own death, which our falls replace; in `igni_damage`, `member_death`,
  `mounted_fight` and `cutscene_wait` the monster stood idle, with the base mod as well. `compile.py` says when the game crashed, and starts it a second time.
- **Not verified**: finishers landed by a member, a bad connection, three players, automatic finishers turned off in the options, a real fight.
- **Failures**: the game crashed at its second start, 0xC0000005 at `witcher3.exe+2755965`: a function past 64 KB (#22). The copy got up halfway: the leader's game
  names the finisher again as a move once it is over. The body flew 2 m off: it was killed before it was limp. Five times the graphics driver dropped a game
  (`0x887a0020`) at its start.
- **Next**: the owner looks at it in a real fight; then members' own finishers, if wanted.

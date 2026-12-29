# Finishers seen by the whole party: study (#15)

Read from the scripts and the animation files of build 5.0.0.1145604 on 2026-12-28, **then built and run between two games on 2026-12-29**: see
"What the prototype showed". The design below is as first written. `game:` = the game's own
scripts, `content0/scripts/game/`; `mod:` = `witcher/mods/modWitcherOnline/content/scripts/local/`.

## Answer

**Done for the leader's and for members'; see the last two parts.** What the study said first: feasible, and worth a prototype, for the finishers the leader lands.** Those of members come second: they need the leader's agreement before the blow.
Between a quarter and a half of them can be shown exactly; the others need a replacement (below).

## How the game does it

- **Only on men, with a sword**: no woman, no monster, not on horseback, 2 m of free ground, under 0.4 m of height difference. The odds come from the player, except when
  forced (`game:gameplay/damage/damageManagerProcessor.ws`, `CanPerformFinisher`). A living target under Axii or Confusion is a separate case.
- **The victim is dead before the animation starts**: `Kill('Finisher')` (same file, 3209), then the signal `Finisher` once the blow blends out
  (`game:player/playerWitcher.ws`, 8037), then `SetupSimpleSyncAnim('DeathFinisher', thePlayer, victim)` (`game:behavior_tree/tasks/high_level/btTaskDeath.ws`, ~981).
- **Two animations with one name**, one in the killer's file and one in the victim's, aligned on the bone `Reference` (`game:gameplay/syncManager.ws`, ~230-300).
- **The limb is cut by the victim's animation itself**: its event `Dismemberment` calls `Dismember()` (`game:actor.ws`, 4471).
- That function also moves the camera and blocks interactions **of `thePlayer`**. It must never run for someone else's finisher.

## What we have today

- The others are told only "a finisher, on a monster or not" (`mod:anno.ws`, ~295). The ghost plays one of 8 at random, alone (`mod:remotePlayer.ws`, ~5887).
- The copy of the victim dies at once (`KillPuppet`, `mod:coopEnemies.ws`, 7825), so it is on the ground before the leader's animation has begun.
- Members cannot land a finisher: copies carry `DisableFinishers`, because it would kill the copy without the leader (`MakePuppet`).

## Which finishers can be shown

The male ghost loads the game's **victim** file. The mod's file therefore holds the killer's half under other names, `mp_man_finisher_*`. Playing `man_finisher_01_rp` on
the ghost risks playing the victim's half.

| Finishers | Names | Killer's half on the ghost | Victim's half |
|---|---|---|---|
| Base | 8 (`01_rp` to `08_lp`) | yes, as `mp_…` | yes |
| Remaster | 3 (`sword_v2_rp`, `sword_v3_lp`, `aard_01_rp`) | **no** | yes |
| Free DLC (arm, legs, head, neck, torso) | 8 | **no** | yes |

By the weights in `GetFinisherSynAnimName`, with all the DLC finishers on, base ones are 10 draws in 20 from the left stance and 6 in 21 from the right
(6 in 25 with the Aard skill). For the 11 others, the members see a **base finisher of the same stance, on both characters**: the right victim and a matching pair,
but not the same blow. Showing them exactly means adding their killer's half to the mod's animation file under an `mp_` name; how to build that is unknown.

## Design

**Leader.** Wrap `GetFinisherSynAnimName` (the name) and `SetupSimpleSyncAnim` (the victim). Send one message on a new channel `fi`: `epoch, counter, victim's netId, animation,
place and heading of both`, the places read once the pair is aligned. While a victim waits for its finisher, its death is not yet reported, for 1 s at most;
otherwise the copy falls first.

**Member.**
1. The copy found, alive, and within 60 m: hold its death, stop its mirrored movement and attacks.
2. Put the ghost and the copy where the leader says, and play both halves with `PlaySlotAnimationAsync` in `NPC_ANIM_SLOT`, the slot both already use. The game's own
   synchronisation is not needed, and neither the camera nor `thePlayer` is touched.
3. At the end, kill the copy through `KillPuppet`. If the animation already cut the limb, do not apply the wound from `dm` again.
4. **Any doubt means today's death**: no copy, unknown animation, a counter already heard, a copy already dead, the first message heard after joining (the server repeats the last one), ghost or copy gone, or 6 s elapsed.

The random gesture remains for finishers without a message. The channel is the 16th of the 16 the server allows (`MAX_COOP_CHANNELS`): raise the limit in the same change.

**Members' own finishers, later.** The member asks, the leader checks that the blow kills, answers, and plays it as above. The wait is a round trip before a blow the
player expects at once, so it is judged by playing, after the first part.

## Risks

| Risk | Guard |
|---|---|
| The body stands or jumps when the animation ends | the watch on bodies starts at the end of the finisher, not at the death |
| The copy is released or hit during the finisher | it counts as dead for hits, but not yet for the body |
| A second victim or loot | no new character is created; loot (`lt`) waits for the body |
| Slow motion on the leader's side only | the member plays at normal speed; the end is timed on its side |
| The leader's finisher is cut short | the member's ends alone, and the copy dies anyway |
| Two members or more | the message is the same for all; to check at M3 |

## Prototype and test

One finisher, `man_finisher_01_rp`, forced with `thePlayer.forceFinisher` and `forceFinisherAnimName`, leader to member.

- **Scenario `finisher_seen`**, two copies of the game, passes if on the member's side: the ghost and the right copy play their halves within 0.5 s of each other; they are
  at the leader's distance to 0.3 m; the copy is dead and lying 2.5 s after the end; there is one body; the member kept control and camera throughout.
- **Reverse control**: with the `fi` message off, the copy must die at once and the scenario must fail on the first point.
- **A first half with one copy of the game**: a scripted ally (`FakeAlly` in `w3coop/run_test.py`) leads, shares one human enemy
  (to write: it sends none today) and sends the message. It answers the three unknowns below before anything else is written.

## What the prototype showed (2026-12-29)

`finisher_seen` **passes** with two copies of the game, and fails with `W3T_FINISHERS=off` ("the copy died with no finisher"). Code: `mod:finishers.ws`, and
`PlayFinisherOn`, `EndFinisherOn` in `mod:coopEnemies.ws`. The three unknowns, answered:

1. **Yes, copies play the victim's half in `NPC_ANIM_SLOT`**, whole body. `FinisherSlot` refuses it on a living copy.
2. **No, `Dismemberment` does not cut the copy in time.** The leader's `dm` message does: the copy loses the limb within 0.1 s of the leader's victim.
3. **The body settles if it goes limp first and dies after** (0.1 to 0.3 s). Killed at once, it was pulled back upright and thrown 2 m away.

What changed from the design:

- **The leader's body decides the end.** The victim goes limp well before its animation is over (about 1.8 s of 3.0); its death is told at that moment, and the copy
  falls then. The animation's length is only the fallback.
- **No places are sent.** The ghost and the copy already follow the leader's; they stood at the same distance from each other as the originals to about 0.1 m.
- **The leader's game also names the finisher as a plain move of the monster**, once it is over. The copy ignores moves until it is dead, or it would begin again.
- **Unknown finishers are replaced** by `man_finisher_02_lp` or `man_finisher_01_rp`, by stance, on both characters.

## Members' own finishers (2026-12-29)

The game waits for the end of the sword blow before a finisher begins, and the round trip to the leader fits in that wait.

1. **The member's blow says that it could end in one** (`f:1` in `hit`), by the game's own rules and odds (`WO_MayFinish`).
2. **The leader decides.** If the blow kills a man who may have one, the monster is not killed: it is held where it stands, out of reach, and the answer
   goes out on `fa` (`HoldForFinisher`). Otherwise the blow is a plain one.
3. **The member makes the game's own finisher** on its copy, camera included (`BeginOwnFinisher`), and tells the others on `fi`.
4. **The leader plays the victim's half on the real monster** and the killer's on the member's character. The member's body decides the rest: where it
   stands, the limb it loses, when it goes limp. Then the monster dies by the member's blow, so the kill is the member's.
5. **No finisher within a second, or the party is over**: the monster just dies.

What the runs taught:

- **A copy keeps its template's own immortality**, so only the leader can say whether a man dies or faints.
- **The held monster is killed first and given its mind back after.** The other way round it began a sword blow in between: that carried its body off, and the member's
  dead copy played the blow too, stood up again and walked (1 run in 4). A copy now takes no blow once it is dead, whoever killed it.
- **It skips its own death animation if a finisher played** (`FinisherAnimStart`, as the game's victims do), and only then: without one it would die on its feet.
- **Not solved (#41): on a slope the leader's dead monster's place can slide up to 3 m from the body one sees**, which stays where it fell (1 run in 6 after the line above).
- **The game wants 2 m of open ground and under 0.4 m of height** for an unforced finisher: on a slope there are simply fewer of them, as in the game alone.

Not tested: more than one member, a bad connection, automatic finishers turned off in the options.

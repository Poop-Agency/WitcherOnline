# Known pitfalls

Add each new trap with its exact error message and its issue. Many more, with their measurements, are in
[testing.md](../../w3coop/docs/testing.md) and
[true-coop-design.md](../../w3coop/docs/true-coop-design.md). Those marked *inherited* come
from there or from the fork's history, and were not checked again.

## The game
- **A game update can move what the bridge looks for** (*inherited*): on 5.0.0.1090142 every earlier package crashed at startup. Run
  `python3 w3coop/wnb_static_check.py <witcher3.exe>` first: it only reads the file.
- **On a script error the game can switch the mods off without a word** (`Enabled=false` in `mods.settings`) and start as if all were well
  (*inherited*). `compile.sh` checks for it.
- **The engine's clock goes back when a save is loaded**, while the mod's objects live on (`anno.ws`, near the top): measure time with the mod's
  own clock.
- **Mods that replace the game's effect list** remove burning, bleeding or knockdown, with or without co-op (*inherited*).
- **The game's script check closes with code 3** when all is well, seen on 5.0.0.1145604 (#2): judge by the error window, `mods.settings` and the
  compiled scripts, not by the code. Command: `witcher3.exe -verifyscriptsandexit`, with `SteamAppId` and `SteamGameId` set to 292030.
- **`x64.final.redscripts` in `content\content0` is written again** when the mods change: it is the game's compiled scripts, mods included.

- **The scripts refuse to reach into an object a function returns** (`GetX().y`, read or written; calling a method on it is fine), nor to write a field of `thePlayer` directly: the mod is refused without a word. Put the object in a
  variable first (#15). The same goes for an array a function returns (`GetMoveTargets().Size()`).
- **An NPC given its AI back starts a blow within the frame** (#15): kill it first, then `CancelAIBehavior`. And nothing may play on a dead copy: it stands up again.
- **A function over 64 KB of compiled code crashes the game at its next start** (#15): 0xC0000005 at `witcher3.exe+2755965`, when it reads
  `x64.final.redscripts` back. The first start, which compiles, passes: a player would meet it the second time they play. `updateGeraltAnims`
  (`remotePlayer.ws`, about 3,000 lines) is just under: **add nothing to it** (#22). `compile.py` starts the game twice for this.
- **The leader's game names a monster's animation late as well as early** (#15): the `MV` move of a finisher arrives once it is over, and played on
  the copy it began again, on its feet. While something else drives a copy, its moves are ignored.
- **`FinisherSlot` takes no animation on a living copy** (#15): neither directly nor through a sync instance. `NPC_ANIM_SLOT` does.
- **The graphics driver can drop a game at its start** (`Device Removed Reason: 0x887a0020` in the crash report's `breadcrumbs.log`): seen 6 times in
  a night of about a hundred starts. Not the mod: run it again.
- **This build shows no text for a script error** (#3): it turns the mod off and goes on. `compile.py` says `MODS REFUSED`; find the line by emptying functions one
  at a time.
- **A missing DLC bundle makes a save load for ever** (#5): black window, one core busy, no message. Cause met: a clone without Git LFS holds 130-byte pointers.
  `deploy.py` refuses them; run `git lfs pull`.
- **An old Visual C++ library closes the game at start with 0.8.0 and older** (#43): 0xC0000005 in `msvcp140.dll`, no message, no mod log. Seen with 14.28 (2020) under Proton.
  Install the current Visual C++ Redistributable (x64); under Proton, `WINEDLLOVERRIDES="dinput8=n,b;msvcp140=b,n"`.
- **Under Proton the mod's loader is ignored** unless the game's launch options hold `WINEDLLOVERRIDES="dinput8=n,b"` (#43).

## WitcherScript
- **`state` is a keyword**, and a function may not add to a field through two objects (`theGame.x.y.n += 1` was refused): take a local variable.
- **`&&` and `||` evaluate both sides** (*inherited*, commit `fadf496`): `i < a.Size() && a[i].x` still reads out of range. Nest the `if`s.
- **`map` is a keyword in 5.x** (*inherited*, commit `7985fac`).

## Messages
- **A co-op message whose content did not change reaches the scripts once**: the client drops repeats. A message that must be heard again carries a
  counter.
- **Fields are separated by spaces**: a space inside a value travels as `*` (`CoopEncode`).
- **The scripts take the place of a player they know from `MOVE` alone**: `UPDATE1A` only places a new one.
- **A script keeps `"\\"` as two backslashes**: a search for `"\\shop_"` in a scene's path never matches (#29). Look for the words without one.
- **Two players with the same name**: the server refuses the second one.

## The repository
- **`/local/` is private, `scripts/local/` is the mod's code**: the ignore rule is anchored to the root for that reason. Check with `git status`
  that a new script file shows.
- **`gh` in a fork can aim at the parent repository**: run `gh repo set-default Poop-Agency/WitcherOnline` once per clone.
- **GitHub Actions can stay paused on a fork** until someone enables them in the repository's Actions tab (#7).
- **`#N` in `w3coop/`'s inherited files is not one of our issues**: those numbers are of Emillock's repositories.
- **The harness reads the Windows registry** (`config.py`): it does not run under Linux or WSL's Python.

# Known pitfalls

Add each new trap with its exact error message and its issue. Many more, with their measurements, are in `witcher3-coop`'s
[testing.md](https://github.com/Poop-Agency/witcher3-coop/blob/main/docs/testing.md) and
[true-coop-design.md](https://github.com/Poop-Agency/witcher3-coop/blob/main/docs/true-coop-design.md). Those marked *inherited* come
from there or from the fork's history, and were not checked again.

## The game
- **A game update can move what the bridge looks for** (*inherited*): on 5.0.0.1090142 every earlier package crashed at startup. Run
  `python3 wnb_static_check.py <witcher3.exe>` from `witcher3-coop` first: it only reads the file.
- **On a script error the game can switch the mods off without a word** (`Enabled=false` in `mods.settings`) and start as if all were well
  (*inherited*). `compile.sh` checks for it.
- **The engine's clock goes back when a save is loaded**, while the mod's objects live on (`anno.ws`, near the top): measure time with the mod's
  own clock.
- **Mods that replace the game's effect list** remove burning, bleeding or knockdown, with or without co-op (*inherited*).

## WitcherScript
- **`&&` and `||` evaluate both sides** (*inherited*, commit `fadf496`): `i < a.Size() && a[i].x` still reads out of range. Nest the `if`s.
- **`map` is a keyword in 5.x** (*inherited*, commit `7985fac`).

## Messages
- **A co-op message whose content did not change reaches the scripts once**: the client drops repeats. A message that must be heard again carries a
  counter.
- **Fields are separated by spaces**: a space inside a value travels as `*` (`CoopEncode`).
- **Two players with the same name**: the server refuses the second one.

## The repository
- **`/local/` is private, `scripts/local/` is the mod's code**: the ignore rule is anchored to the root for that reason. Check with `git status`
  that a new script file shows.
- **`gh` in a fork can aim at the parent repository**: run `gh repo set-default Poop-Agency/WitcherOnline` once per clone.
- **GitHub Actions can stay paused on a fork** until someone enables them in the repository's Actions tab (#7).
- **`witcher3-coop` pins this repository at one commit**: after a merge here, its submodule must be moved forward in a PR there.
- **The harness reads the Windows registry** (`config.py`): it does not run under Linux or WSL's Python.

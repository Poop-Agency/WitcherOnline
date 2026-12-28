# Architecture

How the parts fit. Where things are in the code: [CODEMAP.md](CODEMAP.md). The co-op's design, in depth:
[`w3coop/docs/true-coop-design.md`](../../w3coop/docs/true-coop-design.md).

```
 game scripts (.ws)  <->  client DLL  <- UDP ->  Java server  <- UDP ->  client DLL  <->  game scripts
   what is shared,        packets,               sends each               the same, in the other
   and how it plays       reading the game       player's to all          player's game
```

## The parts

| Part | Where | Role |
|---|---|---|
| Game scripts | `witcher/mods/modWitcherOnline/content/scripts/` | Everything one sees and plays: other players, party, shared monsters, quests, menus |
| Stand-ins | `witcher/mods/modWitcherOnlineCompat/` | Replace two optional mods, Custom Player Characters and Chill Out, when they are absent |
| Client | `client/`, C++, loaded by Ultimate ASI Loader | The network, and the functions the scripts call (`WO_Send`, `WO_Poll`, `WO_FactsPage`...) |
| Native bridge | `bridge/`, source taken from the 0.7.2 package (MIT) | Registers our functions in the game; finds its way by byte patterns |
| Server | `server/`, Java 21 | Receives each player's state and sends it to everyone; bans, whitelist, status page |
| Gwent board | `gwent/` | Patches to the game's own board, built by each player from their own game |
| Relay, package, tests | `w3coop/` | Carry the traffic over Steam, make the player's zip, drive two copies of the game |

## How they talk

- Presence (position, animations, appearance): `MOVE` and `UPDATE1A` to `UPDATE4`.
- Co-op: one packet type, `COOP`, with a channel name and its fields ([CODEMAP.md](CODEMAP.md)). The server keeps each player's last value per channel,
  forwards it on arrival, and repeats it when nothing new came for 100 ms, so that a lost packet is repaired.
- The server knows nothing of parties or places: it sends every packet to every player, and the scripts sort. To study for M2 (#12).
- Over Steam: `Host co-op.cmd` starts the server and a relay; `Join co-op.cmd` gives the game a local port that leads to them.

## Game builds

| Build of `witcher3.exe` | State |
|---|---|
| 5.0.0.1048522 | supported, by `w3coop/`'s documentation |
| 5.0.0.1090142 (2026-10-29) | supported, by the same |
| 5.0.0.1145604 | 0.7.2 starts, compiles its scripts, loads a save and reads the quest facts, one player, 2026-12-28 (#2); **co-op itself not tried** |

Two things depend on the build: the bridge's signatures (without them the game crashes at startup, or our functions are missing), and the byte pattern
that finds the quest facts (`FindFactsSite`: without it, quest-fact sync turns itself off and the log says so).

# What the original has that we do not

The goal: keep the fork, and give it everything the original does better. Compared on 2026-12-28: `rejuvenate7/WitcherOnline` 5.0, from its public
guide, its text file (`en.csv`) and its Java and C++ sources, against our base (0.7.2). Its game scripts cannot be read (D1), so **how well** its features work is
unknown. We write ours anew (D2).

## Written and tested

Tests: `run_test.py party_play` (one game against a scripted member, all of them) and `party_two` (two games: difficulty, falls, dissolving).

| Feature | Issue |
|---|---|
| The leader's difficulty for the whole party; one's own comes back on leaving | #13 |
| A fallen player waits for a friend instead of dying; everyone down costs crowns | #14 |
| An invitation the other player accepts or refuses | #14 |
| The leader dissolves the party | #14 |
| Word that a friend is down, or that one is too far from the leader | #14 |
| The leader's finishers seen by the others, on the right victim (`finisher_seen`, two games; 11 finishers of 19 shown as another). Members' own: not yet | #15 |
| Any member can pick the dialogue answer (`dialog_pick`, and `dialog_talk` in a real conversation) | #27 |

Written with them but **not tested at all**: word that a friend pauses the game or opens the photo mode, and that the leader is in another region.

## Missing: to choose

"Without the screen" means that the original has a Flash screen for it, whose source is not published: ours would use the menus we have, or need a new one.

| Feature | What we have today | Size |
|---|---|---|
| Chat window (Enter), to the party or to one player | set phrases in the player menu, `chat` in the console, text over the head | medium, without the screen |
| Player list with region and ping in the pause menu | `list` in the console | medium, without the screen |
| Server and name chosen in the main menu | the Steam relay picks the server | small use for friends over Steam |
| Guards and quest characters shared | people one can talk to are matched near a member | large |
| Fireworks everyone sees (`/firework`) | nothing | small |
| Monsters called at will (`/spawn`) | nothing | small; changes the balance |
| Boats shared by the party | the boat is seen; riding along exists for horses | to study |

## Left out on purpose

| Feature | Why |
|---|---|
| Duels, arena | player against player (D3) |
| Each player's packets only to those near | made for a public server; little to gain at 4, and the co-op relies on hearing everyone |
| Loading a save forbidden in a party | our base survives a load (`save_reload` in its suite) |

## The fork is ahead

Steam relay with nothing to configure, a member watches the leader's cutscenes, following the leader's travel, loot and rewards of shared kills, quest facts,
player effects, automated tests, readable scripts.

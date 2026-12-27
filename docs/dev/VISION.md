# Vision: The Witcher 3, together

## Must hold (the owner's request, 2026-12-27)

- Co-op between friends, up to 4 players. No player against player.
- The whole game, not only its fights: quests, dialogues, cutscenes, loot, travel.
- Everyone keeps their own save, and leaves the party with it unharmed.

## The model (inherited, D9)

The party leader's world counts. The leader's game owns the monsters; each member fights copies that do what the leader's
do, and their hits are applied in the leader's world. Quest progress goes from the leader to the members, never back.

## What the party shares

| Area | Today (0.7.2, by its documentation) | Aim |
|---|---|---|
| Monsters | shared near the leader and the members, 48 at most | the same at 4 |
| Hits, effects, signs, bombs, bolts | shared | the same at 4 |
| Loot of a shared kill | in both worlds, often a second set for the member | to decide (#9) |
| Quests, facts, rewards | leader to members | reliable over a whole playthrough |
| Dialogues, cutscenes | the leader's choices; a member can watch the leader's cutscene | the same |
| Difficulty | nothing found in the scripts | the leader's, for all (M3) |
| Death | nothing found that lets a friend help | a friend helps you up (M4) |
| Finishers | only the player who lands it sees it | everyone sees it (M5) |
| Players | tested with 2 | 4 (M2) |
| Gwent, trading, riding along, emotes, morphs | present | kept as they are |

## Open questions for the owner

Each one is asked when its milestone comes.

1. The second set of loot: a gift we keep, or a bug? (M1, #9)
2. Difficulty: when a member leaves, do they get their own setting back at once? (M3, #13)
3. Revive: how long down, at what cost, what when everyone is down, can one get up alone? (M4, #14)
4. The name and version numbers of our release. (M6, #16)

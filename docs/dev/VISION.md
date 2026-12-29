# Vision: The Witcher 3, together

## Must hold (the owner's request, 2026-12-27)

- Co-op between friends, up to 4 players. No player against player.
- The whole game, not only its fights: quests, dialogues, cutscenes, loot, travel.
- Everyone keeps their own save, and leaves the party with it unharmed.

## The model (inherited, D9)

The party leader's world counts. The leader's game owns the monsters; each member fights copies that do what the leader's
do, and their hits are applied in the leader's world. Quest progress goes from the leader to the members, never back.

## Falls (owner, 2026-12-29, #14)

A friend standing within 2.5 m for 3 s gets you up with half your health; alone, up after 30 s with a quarter; everyone down for 5 s, up with half, for 10% of
one's crowns (500 at most). Nothing hurts for 3 s after getting up. On a horse or a boat, or as Ciri, a death stays the game's own. The figures are at the top
of `partyPlay.ws`.

## What the party shares

| Area | Today (0.7.2, by its documentation) | Aim |
|---|---|---|
| Monsters | shared near the leader and the members, 48 at most | the same at 4 |
| Hits, effects, signs, bombs, bolts | shared | the same at 4 |
| Loot of a shared kill | in both worlds, often a second set for the member | to decide (#9) |
| Quests, facts, rewards | leader to members | reliable over a whole playthrough |
| Dialogues, cutscenes | anyone's answer, through the leader's game (#27); the leader's cutscenes start for the members near it, and a conversation for everyone near, whoever starts it (#29, #30) | the same |
| Difficulty | the leader's, for all (written, #13) | the same, checked between two games |
| Death | a friend helps you up (written, #14) | the same, checked between two games |
| Finishers | the others see another move, chosen at random | everyone sees the real one (#15) |
| Players | tested with 2 | 4 (M3) |
| Gwent, trading, riding along, emotes, morphs | present | kept as they are |

## Open questions for the owner

1. What to take next from the original: [INVENTORY.md](INVENTORY.md).
2. The second set of loot: a gift we keep, or a bug? (#9)
3. The name and version numbers of our release (#16). Until then `CoopVersion()` still says 0.7.2, and does not warn a player of the original 0.7.2.

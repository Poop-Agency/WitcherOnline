# Roadmap

A step is **done** only when its criterion is **verified** ([QA.md](QA.md)). Each milestone is a
[GitHub milestone](https://github.com/Poop-Agency/WitcherOnline/milestones); its steps are issues on the
[board](https://github.com/orgs/Poop-Agency/projects/4). Later milestones are
broken down when they come.

Legend: ⏳ in progress · ⬜ to do · ✅ done · ⛔ blocked

## ⏳ M0: foundations
- ✅ project setup: board, rules, docs (#1)
- ✅ **M0.1** the mod runs on game build 5.0.0.1145604 (#2, 2026-12-28)
- ⏳ **M0.2** Windows tools for building and testing (#3): in place, in review
- ⏳ **M0.3** build everything from source (#4): GitHub builds every part, in review
- ✅ **M0.4** testbed (#5): two copies play by script: `see_each_other` and `movement` pass (2026-12-29)
- ⬜ **M0.5** remove what an older Witcher Online left in the game folder (#6)
- ✅ **M0.6** CI green (#7, 2026-12-28)

**Done when** a package built from our repository starts the game, and `see_each_other` and `movement` pass with it.

## ⏳ M1: what the original does better
The owner's goal (2026-12-28): the fork, plus everything the original does better. The list, and what is left to choose: [INVENTORY.md](INVENTORY.md).
- ⏳ the leader's difficulty for all (#13): passes between two games (`party_two`)
- ⏳ helping a fallen friend up, invitations, dissolving the party (#14): the same, invitations against a scripted member only; rules confirmed by the owner (2026-12-29)
- ⏳ finishers for everyone (#15): [how](FINISHERS.md): the leader's and a member's, each seen by the other (`finisher_seen`, both ways); to judge in a real fight
- ⏳ any member picks the dialogue answer (#27): passes between two games, in a real conversation too (`dialog_pick`, `dialog_talk`)
- ⏳ a conversation is the whole party's, whoever starts it (#29, #30): passes between two games (`dialog_shared`)
- ⬜ what the owner picks in the inventory

**Done when** each feature chosen passes its test between two copies of the game, with its reverse control.

## ⬜ M2: two players, for real
- ✅ a test package, 0.8.0, and its guide (#33)
- ⬜ a real evening of play on two PCs (#8)
- ⬜ known limits of 0.7.2: second set of loot (#9), leftover quest state (#10), dialogue across languages (#11)
- ✅ a player whose name is all digits can play (#35): passes against the real server, not tried in the game
- ⏳ the game starts on a PC with an old Visual C++ library (#43): in review, passes with the library of 2020, not tried in the game

**Done when** two people play an evening without a blocking bug.

## ⬜ M3: three and four players
Scope: #12. Three real players or more have never been tested ([w3coop/docs/status.md](../../w3coop/docs/status.md)).
**Done when** a fight, a quest, a fall and a loaded save are checked at 4, and 2 players still pass the suite.

## ⬜ M4: our release
Scope: #16.
**Done when** a friend installs our package alone with the guide, and plays.

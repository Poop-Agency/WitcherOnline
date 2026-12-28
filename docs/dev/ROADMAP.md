# Roadmap

A step is **done** only when its criterion is **verified** ([QA.md](QA.md)). Each milestone is a
[GitHub milestone](https://github.com/Poop-Agency/WitcherOnline/milestones); its steps are issues on the
[board](https://github.com/orgs/Poop-Agency/projects/4). M0 and M1 are broken down; each later milestone has one scoping issue, and is
broken down when it comes.

Legend: ⏳ in progress · ⬜ to do · ✅ done · ⛔ blocked

## ⏳ M0: foundations
- ✅ project setup: board, rules, docs (#1)
- ✅ **M0.1** the mod runs on game build 5.0.0.1145604 (#2, 2026-12-28)
- ⬜ **M0.2** Windows tools for building and testing (#3)
- ⬜ **M0.3** build everything from source (#4)
- ⬜ **M0.4** testbed: two copies see each other by script (#5)
- ⬜ **M0.5** remove what an older Witcher Online left in the game folder (#6)
- ✅ **M0.6** CI green (#7, 2026-12-28)

**Done when** a package built from our repository starts the game, and `see_each_other` and `movement` pass with it.

## ⬜ M1: two players, for real
- ⬜ **M1.1** a real evening of play on two PCs (#8)
- ⬜ known limits of 0.7.2: second set of loot (#9), leftover quest state (#10), dialogue across languages (#11)

**Done when** two people play an evening without a blocking bug.

## ⬜ M2: three and four players
Scope: #12. Three real players or more have never been tested ([w3coop/docs/status.md](../../w3coop/docs/status.md)).
**Done when** a fight, a quest and a loaded save are checked at 4, and 2 players still pass the suite.

## ⬜ M3: shared difficulty
Scope: #13. The leader's difficulty applies to the whole party.
**Done when** a test at 2 covers joining, a change during play and leaving.

## ⬜ M4: revive
Scope: #14, with questions for the owner. A downed player is helped up by a friend.
**Done when** each case has its test at 2, then at 4: one down, several down, everyone down, the leader down.

## ⬜ M5: finishers for everyone
Scope: #15, a study first.
**Done when** the others see the finisher, nobody gets stuck, and no second monster is left.

## ⬜ M6: our release
Scope: #16.
**Done when** a friend installs our package alone with the guide, and plays.

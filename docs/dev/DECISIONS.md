# Decisions

One entry per decision: what, who, why. A replaced decision stays, marked **superseded by Dxx**.

## D1 (2026-12-27, owner): the base is Emillock's fork
`Emillock/WitcherOnline` 0.7.2, commit `e0a7b48`. Since its 5.0 update (commit `b46c3eb`) the original,
`rejuvenate7/WitcherOnline`, ships its game scripts only as a compiled file (`precompiled.rsblob`); no readable source of its co-op was
found in its history or on its contributors' public branches. The fork's scripts are all readable, and it comes with tests.
**Consequence**: everything here can be changed; the original's later features are not here.

## D2 (2026-12-27): the original's features are written anew
Shared difficulty, revive and finishers exist in the original 5.0. We write our own in the fork's scripts. The compiled file is not
decompiled or copied. If its authors publish their sources, under the GPL-3.0 the project carries, this is looked at again.

## D3 (2026-12-27, owner): co-op only
No duel, no arena, nothing player against player. It is the largest part of what the original added, and the owner does not want it.
Gwent between players stays: it came with the fork.

## D4 (2026-12-28, owner): up to 4 players
2 are validated first (M1), then 3 and 4 (M2), before new features: a feature written for 2 would be written twice.

## D5 (2026-12-28, owner): an independent project
We do not merge Emillock's updates regularly, nor send ours. The `upstream` remote is kept to read, its push address disabled. A fix of theirs
that we need is picked by hand, in its own PR that names the commit.
**Cost, known**: their later fixes do not arrive by themselves, support for a new game build above all.

## D6 (2026-12-28, owner): one repository
`Emillock/witcher3-coop` (Steam relay, player package, test harness) is imported into `w3coop/`, at commit `d655832`, under its MIT license. It was
first forked as a second repository; the owner preferred a single one the same day. A change to the mod and its test is now one PR, and no submodule has to follow.
**Consequence**: its history stays in Emillock's repository, and the numbers of issues in its files are not ours.

## D7 (2026-12-28): English in the repository, French with the owner
As in our other co-op mods. Files, issues, PRs and commits in English; replies to the owner in French.

## D8 (2026-12-28): public, GPL-3.0, no game file
A fork of a public repository is public. The licenses (MIT for `w3coop/`) and the credits stay. No file of the game, no save, no personal path.

## D9 (inherited): the leader's world is the authority
From [true-coop-design.md](../../w3coop/docs/true-coop-design.md): the leader's game owns the monsters, story goes from the leader to the members, everyone
keeps their own save. Nothing of ours changes it.

## D10 (2026-12-28): a script is the proof
A behavior is validated by a scripted test with two copies of the game and a reverse control ([QA.md](QA.md)). Play sessions judge the feel, and
find what no script looked for.

## D11 (2026-12-28, owner): what the original does better comes first
"Take the fork, and take everything the original does better." The features come before three and four players, which replaces the order given in D4; each is still
written for 4. The list is [INVENTORY.md](INVENTORY.md).

## D12 (2026-12-29, owner): everyone sees the same thing
"I just want us to play in co-op, all see the SAME thing and live the same experience." Between two pieces of work, the one that removes a difference between the
players' screens comes first. No chat window: the party is on voice.

# 2026-12-28: 0.7.2 runs on game build 5.0.0.1145604 (Aure33, WSL2 and Windows)

- **Done** (#2): the published 0.7.2 package installed in the game folder, after a checked backup of the saves and settings; what an older Witcher Online had left
  was moved aside, nothing deleted (part of #6). CI passes on `main`, all three workflows (#7).
- **Verified**: the pattern of `FindFactsSite` is in the executable, twice, with the same offsets. `-verifyscriptsandexit` closes in 6 s without an error window, and
  the compiled scripts hold the mod's classes. The owner loaded a save and walked two minutes: `registered WitcherOnline natives=11/11`,
  `facts: baseline of 13323 facts`, and on screen "You are not connected to any Witcher Online server.", as expected without a server. The saves are identical
  to the backup afterwards.
- **Not verified**: anything between two players on this build; saving with the mod on.
- **Failures**: none. A first script check ran 200 s because the launching script lost the option; the second one passed it.
- **Next**: M0.2 (#3), the Windows tools, with the owner's go for each.

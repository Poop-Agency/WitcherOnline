# 2026-12-29: the mod loads with an old Visual C++ library (EdouardSence, Linux)

- **Done** (#43): `_DISABLE_CONSTEXPR_MUTEX_CONSTRUCTOR` in the client's and the bridge's projects, and a CI step that refuses a build without it. Found while preparing the
  evening for two (#8) under Proton: the 0.8.0 package closed the game within a second, without a log.
- **Verified** without the game: a small program loads `dinput8.dll` and both `.asi` files in a copy of the game's Proton prefix, whose `msvcp140.dll` is 14.28.29334.0. The
  binaries of 0.8.0 end with code 5; this branch's, from CI, load and register 11 of 11 functions.
- **Failures**: `page fault on read access to 0x0000000000000000`, in `msvcp140 (+0x12eb0)` called by `witcheronlineclient.asi (+0xde0c)`.
- **Relay under Proton**: with the real Steam, it opens a lobby (`host`) and looks for a friend (`join`). It has to run through the Steam runtime's `_v2-entry-point`; with
  `umu-run`: `Steam init failed (1): Failed to load module '...\steamclient64.dll'`.
- **Not verified**: the game itself with these binaries; a Windows PC with such an old library; two players through a relay under Proton.
- **Next**: the game under Proton with 0.8.0 and the workaround of PITFALLS.md, then the evening.

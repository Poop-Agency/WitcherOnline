# Code map

Read at commit `e0a7b48` (0.7.2). Line numbers move: search for the name. `S/` stands for
`witcher/mods/modWitcherOnline/content/scripts/local/`.

## Scripts

| File | Contents |
|---|---|
| `S/coopEnemies.ws` | The co-op: shared monsters, hits, loot, journal, facts, rewards, scenes, ping. Class `r_CoopEnemies` |
| `S/dialogPicks.ws` | Any player of the party picks the dialogue answer. Class `r_DialogPicks`; its delays are at the top |
| `S/partyPlay.ws` | Difficulty, falls and help, invitations, party notices. Class `r_PartyPlay`; the rules are at the top |
| `S/client.ws` | Witcher Online's core: players, menus, chat, party, trading, settings |
| `S/remotePlayer.ws` | Another player's character: movement, fights, signs, horse, boat |
| `S/anno.ws` | Hooks into the game's own scripts |
| `S/w3coopParty.ws` | Console commands for the party and the player menu |
| `S/gwentDuel.ws`, `S/gwentHooks.ws` | Gwent between players, game side |
| `S/woText.ws` | The mod's text, generated from `content/en.csv` |
| `S/areaCompat.ws` | Region names of 5.x to the old numbers used on the network |

In `coopEnemies.ws`: `CoopVersion()` (9817, the version players compare), `COOP_SHARE_RANGE()` (9888, 60 m), the limit of 48 monsters (1129).

## Co-op messages (`COOP` channels)

| Channel | From | Contents | Sent by (line in `coopEnemies.ws`) |
|---|---|---|---|
| `en` | leader | the monsters: place, health, state, hits received | 1344 |
| `hit` | member | hits on copies, sent again until acknowledged | `SendHits`, 8331 |
| `hurt` | leader | hits of monsters on members | `SendHurts`, 2577 |
| `dm` | leader | wounds of dying monsters (cut limbs) | `SendWounds`, 3789 |
| `fi` | anyone | the finisher it lands: victim, animation, seconds since it began; a member's also says how its victim fares | `Send`, `SendOwn` in `finishers.ws` |
| `fa` | leader | a member's killing blow may become a finisher: the monster is held for it | `SendGrants` in `finishers.ws` |
| `lt` | leader | what a dead monster left | `SendDrops`, 3837 |
| `jr` | leader | journal changes, tracked quest, scene skips, rewards | `SendJournal`, 8449 |
| `jn` | leader | the whole journal, page by page | 8524 |
| `fx` | leader | quest facts changed this session, page by page | `SendFacts`, 9101 |
| `sc` | leader | the scene just entered or left, and whom the leader spoke to | `SendSceneLine`, 9217 |
| `np` | leader | people one can talk to near a member | `SendNearPeople`, 3539 |
| `pg`, `pr` | member, leader | round trip time, question and answer | 3641, 3692 |
| `hz` | anyone | the horse left behind, effects on the player, mod version | `SendParkedHorse`, 4548 |
| `pt` | anyone | bombs and bolts | `SendThrows`, 5368 |
| `dt` | member | whom it speaks to, for the leader's game to speak to them too | `SendTalkAsk` in `coopEnemies.ws` |
| `ps` | anyone | own party, difficulty, fall, whom one helps or invites, party dissolved | `SendState` in `partyPlay.ws` |
| `dp` | member | the answer it picked in a dialogue, for the leader's game to take | `SendAsk` in `dialogPicks.ws` |

The server accepts 24 channels per player (`MAX_COOP_CHANNELS`; 16 before `fi`); these are 19. A new one also goes in this table.

## Client (`client/`)

| Where | What |
|---|---|
| `NativeBridge.cpp`, `registrations[]` | The functions given to the scripts |
| `NativeBridge.cpp`, `FindFactsSite`, `ReadAllFacts` | Quest facts read in the game's memory; depends on the build |
| `NativeBridge.cpp`, `WO_SceneInputs` | The table that lets a member play the leader's cutscene (`scene_inputs.txt`, made by `w3coop/scene_inputs.py`) |
| `dllmain.cpp`, `ProcessOutbound`, `HandleServerPacket` | Packets out and in |

## Server (`server/src/`)

| Where | What |
|---|---|
| `WitcherServer.java`, `handleMessage` | Reception, sessions, names |
| `WitcherServer.java`, `broadcastLoop`, `snapshotRecipients` | Sending: every player receives everything |
| `PlayerSession.java`, `forwardCoop`, `repeatCoop` | Co-op channels of a player |
| `W3_SIM_DELAY_MS`, `W3_SIM_JITTER_MS`, `W3_SIM_LOSS_PCT` | Environment variables that imitate a bad connection |

# First session on a machine

Read when `local/setup.md` does not exist. Nothing here has been followed to the end yet: #3 and #4 correct it as they go.

1. **Platform**: building and testing need Windows. Reading and writing code works anywhere, the server and its tests too.
2. **Clones**, side by side: this repository (`git clone --recurse-submodules`, for `client/asio`) and `witcher3-coop`. In each:
   `gh repo set-default Poop-Agency/<name>`.
3. `gh` with the `project` scope: `gh auth refresh -s project`.
4. Copy `local/setup.template.md` to `local/setup.md` and fill it, asking the owner for the paths and checking read-only. Note the build of
   `witcher3.exe` and compare it with [ARCHITECTURE.md](ARCHITECTURE.md).
5. Ask for the permissions and write them there with the date. They hold for one machine.
6. **Build tools**, asking before installing anything: Visual Studio 2022 with the C++ desktop workload, JDK 21, Python 3.10+ for Windows, Git Bash,
   WitcherNativeBridge, Ultimate ASI Loader 9.7.4. Layout and commands:
   [`witcher3-coop/docs/building.md`](https://github.com/Poop-Agency/witcher3-coop/blob/main/docs/building.md).
7. **Before the first launch with the mod**: back up the saves and settings (`Documents\The Witcher 3`), and list what is in the game folder's
   `mods`, `dlc` and `bin\x64_dx12`.
8. Add a journal entry, without personal paths, then resume the ROADMAP.

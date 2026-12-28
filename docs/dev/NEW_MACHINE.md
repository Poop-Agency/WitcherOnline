# First session on a machine

Read when `local/setup.md` does not exist. Nothing here has been followed to the end yet: #3 and #4 correct it as they go.

1. **Platform**: building and testing need Windows. Reading and writing code works anywhere, the server and its tests too.
2. **Clone** with Git LFS installed, `git clone --recurse-submodules` (LFS for the DLC's bundles, the submodule for `client/asio`), then `gh repo set-default Poop-Agency/WitcherOnline`.
3. `gh` with the `project` scope: `gh auth refresh -s project`.
4. Copy `local/setup.template.md` to `local/setup.md` and fill it, asking the owner for the paths and checking read-only. Note the build of
   `witcher3.exe` and compare it with [ARCHITECTURE.md](ARCHITECTURE.md).
5. Ask for the permissions and write them there with the date. They hold for one machine.
6. **Build tools**, asking before installing anything: JDK 21, Python 3.10+ for Windows, Ultimate ASI Loader 9.7.4. Portable copies do. Visual Studio is
   not needed: take the compiled parts from the `native` and `server` artifacts of the last "Build (Windows)" run on GitHub. Layout and commands:
   [`w3coop/docs/building.md`](../../w3coop/docs/building.md).
7. **Before the first launch with the mod**: back up the saves and settings (`Documents\The Witcher 3`), and list what is in the game folder's
   `mods`, `dlc` and `bin\x64_dx12`.
8. Add a journal entry, without personal paths, then resume the ROADMAP.

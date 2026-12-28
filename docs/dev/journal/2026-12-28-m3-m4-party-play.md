# 2026-12-28: difficulty, falls and invitations, and a testbed that plays (Aure33, WSL2 and Windows)

- **Done** (#13, #14, part of #5): `partyPlay.ws` and its channel `ps`; the scenario `party_play`, in which one game plays against a party member acted by the
  harness; [INVENTORY.md](../INVENTORY.md) of what the original does better; the roadmap in the owner's order (D11).
- **Verified** on build 5.0.0.1145604: `party_play` passes its 13 steps in 113 s. Difficulty 2 became the leader's 3, then 4, then 2 again. Helped up at 50% health;
  alone after 30 s at 25%; everyone down cost 500 of 8659 crowns. Reverse control `W3T_FALLS=off`: the game's death screen came, as it should. The server's own
  tests pass. The game folder and the owner's saves are identical afterwards (280 and 118 files compared).
- **Not verified**: anything between two real games; a fall in a real fight, in water or from a height; the notices for pause, photo mode and another region;
  a save made while down; the package.
- **Failures**: every run hung on loading, black window and one core busy. The cause was the clone: `blob0.bundle` was a 134-byte Git LFS pointer in place of
  170 MB. Focus, start-up movies, sound and the online service were each suspected and cleared. `deploy.py` now refuses a pointer.
- **Next**: the owner's rules for falls (#14) and choices in the inventory; then two copies of the game (#5).

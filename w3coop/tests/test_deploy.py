"""Tests for the installer (deploy.py) in a folder that stands for the game's."""
import argparse
import os
import sys

import pytest

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, HERE)
import deploy  # noqa: E402


@pytest.fixture
def install(monkeypatch, tmp_path):
    """install(<src>=<game-relative dst>, ...) into tmp_path/game."""
    monkeypatch.setattr(deploy, "GAME", str(tmp_path / "game"))
    monkeypatch.setattr(deploy, "BACKUPS", str(tmp_path / "backups"))
    monkeypatch.setattr(deploy, "MANIFEST", str(tmp_path / "manifest.json"))
    return lambda *extra: deploy.install(argparse.Namespace(no_repo=True, no_gwent=True, extra=list(extra)))


def test_a_source_that_is_not_there_stops_the_install(install, tmp_path):
    client = tmp_path / "client.asi"
    client.write_bytes(b"built")
    install(f"{client}=client.asi")
    client.unlink()
    with pytest.raises(SystemExit, match="Nothing was installed"):
        install(f"{client}=client.asi")
    assert (tmp_path / "game" / "client.asi").read_bytes() == b"built"


def test_another_source_for_the_same_file_stands_in_for_it(install, tmp_path):
    other = tmp_path / "other.asi"
    other.write_bytes(b"other")
    install(f"{tmp_path / 'absent.asi'}=client.asi", f"{other}=client.asi")
    assert (tmp_path / "game" / "client.asi").read_bytes() == b"other"

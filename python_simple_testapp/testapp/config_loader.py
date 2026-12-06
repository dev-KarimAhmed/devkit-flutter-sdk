"""Loads `config.py`, falling back to `config.example.py` with a warning."""

from __future__ import annotations

import importlib.util
from pathlib import Path
from types import ModuleType

ROOT = Path(__file__).resolve().parent.parent


def load_config() -> ModuleType:
    path = ROOT / "config.py"
    if not path.exists():
        print(
            "config.py not found. Copy config.example.py to config.py and fill it in."
        )
        print("Using placeholder values from config.example.py.\n")
        path = ROOT / "config.example.py"
    spec = importlib.util.spec_from_file_location("testapp_config", path)
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module

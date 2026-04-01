"""Loads TOML layout files."""

import tomllib
from dataclasses import dataclass, field
from pathlib import Path


@dataclass
class Layout:
    name: str
    version: str
    macros: dict[str, str] = field(default_factory=dict)


def load(path: Path) -> Layout:
    with open(path, "rb") as f:
        data = tomllib.load(f)
    meta = data.get("meta", {})
    return Layout(
        name=meta.get("name", path.stem),
        version=str(meta.get("version", "1")),
        macros=data.get("macros", {}),
    )

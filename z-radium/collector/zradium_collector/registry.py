"""Loads the publication registry from sources.yaml."""

from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
from urllib.parse import urlparse

import yaml

DISCOVERY_MODES = frozenset({"pages", "youtube"})


@dataclass(frozen=True)
class Source:
    id: str
    name: str
    url: str
    category: str
    subcategory: str | None = None
    discovery: str = "pages"
    status: str = "active"
    note: str | None = None
    logo: str | None = None

    @property
    def host(self) -> str:
        return urlparse(self.url).netloc.lower()

    @property
    def origin(self) -> str:
        parsed = urlparse(self.url)
        return f"{parsed.scheme}://{parsed.netloc}"

    @property
    def is_archived(self) -> bool:
        return self.status == "archived"

    def to_public(self) -> dict:
        """The fields the app needs to show this publication."""
        entry = {
            "id": self.id,
            "name": self.name,
            "url": self.url,
            "category": self.category,
            "status": self.status,
        }
        if self.subcategory:
            entry["subcategory"] = self.subcategory
        if self.note:
            entry["note"] = self.note
        if self.logo:
            entry["logo"] = self.logo
        return entry


def load_sources(path: Path) -> list[Source]:
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    sources = [Source(**entry) for entry in data["sources"]]

    ids = [source.id for source in sources]
    duplicates = {source_id for source_id in ids if ids.count(source_id) > 1}
    if duplicates:
        raise ValueError(f"Duplicate source ids: {', '.join(sorted(duplicates))}")

    for source in sources:
        if source.discovery not in DISCOVERY_MODES:
            raise ValueError(f"{source.id}: unknown discovery mode '{source.discovery}'")
        if source.status not in {"active", "archived"}:
            raise ValueError(f"{source.id}: unknown status '{source.status}'")

    return sources

"""The morning run: discover new pieces, extract their metadata and publish the feed."""

from __future__ import annotations

import hashlib
import json
import logging
import os
import random
import re
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from pathlib import Path

from .discover import browse_articles, newest_articles
from .extract import Story, extract_story
from .http import BrowserClient
from .registry import Source, load_sources
from .youtube import recent_uploads

log = logging.getLogger(__name__)

FEED_VERSION = 1
CURRENT_RETENTION_DAYS = 60
ARCHIVE_RETENTION_DAYS = 120
SEEN_RETENTION_DAYS = 180
PARALLEL_SOURCES = 8
ARCHIVE_PAGES = 4


def run(
    sources_path: Path,
    data_dir: Path,
    public_dir: Path,
    per_source: int,
    archive_picks: int,
) -> dict:
    now = datetime.now(timezone.utc)
    sources = load_sources(sources_path)
    state = _load_json(data_dir / "state.json", {"seen": {}, "stories": []})
    seen: dict[str, str] = state["seen"]
    stories: dict[str, dict] = {story["url"]: story for story in state["stories"]}
    youtube_key = os.environ.get("YOUTUBE_API_KEY")
    current = [source for source in sources if not source.is_archived]

    # Each publication is read in its own browsing session; several at once,
    # since the pauses only apply between pages of the same site.
    with ThreadPoolExecutor(max_workers=PARALLEL_SOURCES) as pool:
        batches = pool.map(lambda source: collect_source(source, set(seen), per_source, youtube_key), current)
        for source, (visited, found) in zip(current, batches):
            for url in visited:
                seen[url] = now.isoformat(timespec="seconds")
            for story in found:
                seen[story.url] = now.isoformat(timespec="seconds")
                stories[story.url] = to_record(story, source, now, archive=False)
            log.info("%s: %d new", source.id, len(found))

    client = BrowserClient()
    for story, source in pick_archive_stories(client, sources, seen, archive_picks, now):
        seen[story.url] = now.isoformat(timespec="seconds")
        stories[story.url] = to_record(story, source, now, archive=True)

    kept = [story for story in stories.values() if _within_retention(story, now)]
    kept.sort(key=lambda story: story.get("published") or story["collected"], reverse=True)
    seen = {url: when for url, when in seen.items() if _age_days(when, now) <= SEEN_RETENTION_DAYS}

    _write_json(data_dir / "state.json", {"seen": seen, "stories": kept})
    feed = {
        "version": FEED_VERSION,
        "generated": now.isoformat(timespec="seconds"),
        "sources": [source.to_public() for source in sources],
        "stories": kept,
    }
    public_dir.mkdir(parents=True, exist_ok=True)
    _write_json(public_dir / "feed.json", feed, compact=True)
    (public_dir / ".nojekyll").touch()
    return feed


def collect_source(
    source: Source, seen: set[str], per_source: int, youtube_key: str | None
) -> tuple[list[str], list[Story]]:
    """Returns the URLs visited and the stories found for one publication."""
    if source.discovery == "youtube":
        if not youtube_key:
            log.info("%s: skipped, no YOUTUBE_API_KEY", source.id)
            return [], []
        return [], [story for story in recent_uploads(source, youtube_key, per_source) if story.url not in seen]

    client = BrowserClient()
    new_urls = [url for url in newest_articles(client, source, per_source * 3) if url not in seen][:per_source]
    found = [story for story in (fetch_story(client, url, source) for url in new_urls) if story is not None]
    return new_urls, found


def fetch_story(client: BrowserClient, url: str, source: Source) -> Story | None:
    page = client.get(url)
    if page is None or "html" not in page.content_type:
        return None
    story = extract_story(page.text, page.url)
    if story is None:
        return None
    story.headline = strip_publication_suffix(story.headline, source.name)
    return story


def pick_archive_stories(
    client: BrowserClient,
    sources: list[Source],
    seen: dict[str, str],
    count: int,
    now: datetime,
) -> list[tuple[Story, Source]]:
    """Picks a few older pieces from closed publications for the Time Machine feed."""
    archived = [source for source in sources if source.is_archived and source.discovery != "youtube"]
    if not archived or count <= 0:
        return []
    rng = random.Random(now.date().isoformat())
    rng.shuffle(archived)
    picks: list[tuple[Story, Source]] = []
    for source in archived:
        if len(picks) >= count:
            break
        candidates = [url for url in browse_articles(client, source, ARCHIVE_PAGES) if url not in seen]
        rng.shuffle(candidates)
        for url in candidates[:3]:
            story = fetch_story(client, url, source)
            if story is not None:
                picks.append((story, source))
                break
    return picks


def to_record(story: Story, source: Source, now: datetime, archive: bool) -> dict:
    record = {
        "id": hashlib.sha1(story.url.encode("utf-8")).hexdigest()[:12],
        "sourceId": source.id,
        "url": story.url,
        "headline": story.headline,
        "dek": story.dek,
        "authors": story.authors,
        "published": story.published,
        "collected": now.isoformat(timespec="seconds"),
        "section": story.section,
        "language": story.language,
        "readingMinutes": story.reading_minutes,
        "image": _drop_empty(vars(story.image)) if story.image else None,
        "clip": _drop_empty(vars(story.clip)) if story.clip else None,
        "archive": archive,
    }
    return _drop_empty(record)


def strip_publication_suffix(headline: str, publication: str) -> str:
    pattern = rf"\s*[|\-–—:·]\s*{re.escape(publication)}\s*$"
    return re.sub(pattern, "", headline, flags=re.I).strip() or headline


def _within_retention(story: dict, now: datetime) -> bool:
    limit = ARCHIVE_RETENTION_DAYS if story.get("archive") else CURRENT_RETENTION_DAYS
    return _age_days(story["collected"], now) <= limit


def _age_days(timestamp: str, now: datetime) -> float:
    try:
        moment = datetime.fromisoformat(timestamp)
    except ValueError:
        return float("inf")
    return (now - moment) / timedelta(days=1)


def _drop_empty(data: dict) -> dict:
    return {key: value for key, value in data.items() if value not in (None, "", [])}


def _load_json(path: Path, default: dict) -> dict:
    if not path.exists():
        return default
    return json.loads(path.read_text(encoding="utf-8"))


def _write_json(path: Path, data: dict, compact: bool = False) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    if compact:
        text = json.dumps(data, ensure_ascii=False, separators=(",", ":"))
    else:
        text = json.dumps(data, ensure_ascii=False, indent=1)
    path.write_text(text + "\n", encoding="utf-8")

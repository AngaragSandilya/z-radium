"""Recent uploads from YouTube channels, through the YouTube Data API v3."""

from __future__ import annotations

import logging
from urllib.parse import urlparse

import requests

from .extract import Clip, Image, Story
from .registry import Source

log = logging.getLogger(__name__)

API = "https://www.googleapis.com/youtube/v3"
TIMEOUT_SECONDS = 20


def channel_handle(source: Source) -> str:
    path = urlparse(source.url).path.strip("/")
    return path if path.startswith("@") else f"@{path}"


def recent_uploads(source: Source, api_key: str, limit: int) -> list[Story]:
    try:
        channel = _get("channels", api_key, part="contentDetails,snippet", forHandle=channel_handle(source))
        items = channel.get("items") or []
        if not items:
            log.warning("%s: channel not found", source.id)
            return []
        uploads = items[0]["contentDetails"]["relatedPlaylists"]["uploads"]
        playlist = _get("playlistItems", api_key, part="snippet,contentDetails", playlistId=uploads, maxResults=limit)
    except (requests.RequestException, KeyError, ValueError) as error:
        log.warning("%s: YouTube API request failed: %s", source.id, error)
        return []

    stories = []
    for item in playlist.get("items", []):
        snippet = item["snippet"]
        video_id = item["contentDetails"]["videoId"]
        thumbnails = snippet.get("thumbnails", {})
        best = next((thumbnails[size] for size in ("maxres", "standard", "high") if size in thumbnails), None)
        stories.append(
            Story(
                url=f"https://www.youtube.com/watch?v={video_id}",
                headline=snippet["title"],
                dek=_first_paragraph(snippet.get("description", "")),
                authors=[snippet.get("videoOwnerChannelTitle") or source.name],
                published=item["contentDetails"].get("videoPublishedAt") or snippet.get("publishedAt"),
                image=Image(url=best["url"]) if best else None,
                clip=Clip(url=f"https://www.youtube.com/embed/{video_id}", format="embed"),
            )
        )
    return stories


def _get(resource: str, api_key: str, **params) -> dict:
    response = requests.get(f"{API}/{resource}", params={**params, "key": api_key}, timeout=TIMEOUT_SECONDS)
    response.raise_for_status()
    return response.json()


def _first_paragraph(text: str, limit: int = 280) -> str | None:
    paragraph = text.strip().split("\n\n")[0].strip()
    if not paragraph:
        return None
    return paragraph if len(paragraph) <= limit else paragraph[:limit].rsplit(" ", 1)[0] + "…"

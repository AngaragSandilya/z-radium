"""Finds article links the way a reader would: from a publication's own pages.

The homepage or section page lists the newest pieces. For older pieces,
the reader follows the page's "older posts" or "next page" links.
"""

from __future__ import annotations

import re
from urllib.parse import urldefrag, urljoin, urlparse

from bs4 import BeautifulSoup

from .http import BrowserClient
from .registry import Source

NON_ARTICLE_SEGMENTS = {
    "about", "account", "advertise", "archive", "author", "authors", "careers", "category",
    "categories", "contact", "contributors", "donate", "events", "faq", "feed", "issue",
    "issues", "jobs", "login", "membership", "newsletter", "newsletters", "page", "podcast",
    "podcasts", "policies", "privacy", "search", "shop", "signin", "subscribe", "support",
    "tag", "tags", "terms", "topic", "topics", "wp-admin", "wp-content", "wp-json", "cart",
}
FILE_EXTENSION = re.compile(r"\.(jpe?g|png|gif|webp|svg|pdf|mp3|mp4|zip|xml|json|css|js)$", re.I)
NEXT_PAGE_TEXT = re.compile(r"^\s*(older|next|more|load more|previous posts|older posts|next page)\b", re.I)


def newest_articles(client: BrowserClient, source: Source, limit: int) -> list[str]:
    """Article links on the publication's listing page, in page order."""
    links, _ = read_listing(client, source.url, source)
    return links[:limit]


def browse_articles(client: BrowserClient, source: Source, pages: int) -> list[str]:
    """Article links from the listing page and the next few pages after it."""
    found: list[str] = []
    url: str | None = source.url
    for _ in range(pages):
        if url is None:
            break
        links, url = read_listing(client, url, source)
        found.extend(link for link in links if link not in found)
    return found


def read_listing(client: BrowserClient, url: str, source: Source) -> tuple[list[str], str | None]:
    """Returns the article links on a listing page and the address of the next page, if any."""
    page = client.get(url)
    if page is None or "html" not in page.content_type:
        return [], None
    soup = BeautifulSoup(page.text, "lxml")
    links: list[str] = []
    for anchor in soup.find_all("a", href=True):
        link = urldefrag(urljoin(page.url, anchor["href"]))[0].split("?")[0]
        if link not in links and looks_like_article(link, source):
            links.append(link)
    return links, _next_page(soup, page.url, source)


def looks_like_article(url: str, source: Source) -> bool:
    if not _within(url, source):
        return False
    path = urlparse(url).path.rstrip("/")
    if not path or FILE_EXTENSION.search(path):
        return False
    section = urlparse(source.url).path.rstrip("/")
    if section and not path.startswith(section + "/"):
        return False
    segments = [segment for segment in path.split("/") if segment]
    if any(segment.lower() in NON_ARTICLE_SEGMENTS for segment in segments):
        return False
    slug = segments[-1] if segments else ""
    has_date = re.search(r"/(19|20)\d{2}/\d{1,2}/", path + "/") is not None
    is_slug = slug.count("-") >= 2 and len(slug) >= 15
    is_id = re.fullmatch(r"\d{4,}", slug) is not None and len(segments) >= 2
    return has_date or is_slug or is_id


def _next_page(soup: BeautifulSoup, base: str, source: Source) -> str | None:
    link = soup.find("link", rel="next") or soup.find("a", rel="next")
    if link is None:
        link = next((anchor for anchor in soup.find_all("a", href=True) if NEXT_PAGE_TEXT.match(anchor.get_text())), None)
    if link is None or not link.get("href"):
        return None
    url = urljoin(base, link["href"])
    return url if _within(url, source) and url != base else None


def _within(url: str, source: Source) -> bool:
    host = urlparse(url).netloc.lower()
    base = source.host.removeprefix("www.")
    return host == base or host.endswith("." + base)

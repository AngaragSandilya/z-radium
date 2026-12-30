"""Extracts story metadata from an article page.

Sources, in order of preference: schema.org JSON-LD, Open Graph and
article meta tags, then the page's own markup (bylines, figures, credits).
"""

from __future__ import annotations

import json
import re
from dataclasses import asdict, dataclass, field
from datetime import datetime, timezone
from urllib.parse import urljoin, urlparse

from bs4 import BeautifulSoup, Tag

ARTICLE_TYPES = {
    "Article", "NewsArticle", "BlogPosting", "Report", "ScholarlyArticle",
    "AnalysisNewsArticle", "OpinionNewsArticle", "ReportageNewsArticle",
    "ReviewNewsArticle", "BackgroundNewsArticle", "LiveBlogPosting",
}
VIDEO_TYPES = {"VideoObject"}
WORDS_PER_MINUTE = 230
DEK_MAX_CHARS = 280
CREDIT_MAX_CHARS = 200
CREDIT_CLASS = re.compile(r"(^|[-_ ])(credit|credits|photo-credit|image-credit|byline-photo)($|[-_ ])", re.I)
CREDIT_PREFIX = re.compile(r"^(photo|photograph|image|illustration|video|film|art|artwork|credit)s?\b", re.I)


@dataclass
class Image:
    url: str
    credit: str | None = None
    caption: str | None = None


@dataclass
class Clip:
    url: str
    format: str  # "file" for a playable media file, "embed" for a hosted player page
    credit: str | None = None


@dataclass
class Story:
    url: str
    headline: str
    dek: str | None = None
    authors: list[str] = field(default_factory=list)
    published: str | None = None
    section: str | None = None
    language: str | None = None
    reading_minutes: int | None = None
    image: Image | None = None
    clip: Clip | None = None

    @property
    def is_deep_watch(self) -> bool:
        return self.clip is not None

    def to_dict(self) -> dict:
        data = asdict(self)
        return {key: value for key, value in data.items() if value not in (None, [], "")}


def extract_story(html: str, page_url: str) -> Story | None:
    soup = BeautifulSoup(html, "lxml")
    meta = _meta_tags(soup)
    linked = _linked_data(soup)
    article = _first_of_type(linked, ARTICLE_TYPES)
    video_object = _first_of_type(linked, VIDEO_TYPES)
    primary = article or video_object or {}

    headline = _clean(
        _text(primary.get("headline"))
        or _text(primary.get("name"))
        or meta.get("og:title")
        or meta.get("twitter:title")
        or (soup.title.string if soup.title else None)
    )
    if not headline:
        return None

    canonical = _canonical_url(soup, meta, page_url)
    story = Story(url=canonical, headline=headline)
    story.dek = _trim(_clean(
        _text(primary.get("description"))
        or meta.get("og:description")
        or meta.get("description")
        or meta.get("twitter:description")
    ), DEK_MAX_CHARS)
    story.authors = _authors(primary, meta, soup)
    story.published = _iso_date(
        _text(primary.get("datePublished"))
        or _text(primary.get("uploadDate"))
        or meta.get("article:published_time")
        or meta.get("og:published_time")
        or _time_element(soup)
    )
    story.section = _clean(_text(primary.get("articleSection")) or meta.get("article:section"))
    story.language = _language(soup, primary)
    story.reading_minutes = _reading_minutes(soup, primary)
    story.image = _image(primary, meta, soup, canonical)
    story.clip = _clip(video_object, meta, soup, canonical)
    return story


# --- Linked data -------------------------------------------------------------

def _linked_data(soup: BeautifulSoup) -> list[dict]:
    nodes: list[dict] = []
    for script in soup.find_all("script", type="application/ld+json"):
        try:
            data = json.loads(script.string or script.get_text() or "")
        except (json.JSONDecodeError, TypeError):
            continue
        nodes.extend(_flatten(data))
    return nodes


def _flatten(data) -> list[dict]:
    if isinstance(data, list):
        return [node for item in data for node in _flatten(item)]
    if isinstance(data, dict):
        nodes = [data]
        if "@graph" in data:
            nodes.extend(_flatten(data["@graph"]))
        if isinstance(data.get("video"), (dict, list)):
            nodes.extend(_flatten(data["video"]))
        return nodes
    return []


def _types(node: dict) -> set[str]:
    value = node.get("@type")
    if isinstance(value, list):
        return {str(item) for item in value}
    return {str(value)} if value else set()


def _first_of_type(nodes: list[dict], wanted: set[str]) -> dict | None:
    for node in nodes:
        if _types(node) & wanted:
            return node
    return None


# --- Meta tags ---------------------------------------------------------------

def _meta_tags(soup: BeautifulSoup) -> dict[str, str]:
    tags: dict[str, str] = {}
    for tag in soup.find_all("meta"):
        key = tag.get("property") or tag.get("name") or tag.get("itemprop")
        content = tag.get("content")
        if key and content:
            key = key.strip().lower()
            tags.setdefault(key, content.strip())
            if key == "article:author":
                tags.setdefault("article:author:all", "")
                tags["article:author:all"] += content.strip() + "\n"
    return tags


def _canonical_url(soup: BeautifulSoup, meta: dict[str, str], page_url: str) -> str:
    link = soup.find("link", rel="canonical")
    href = (link.get("href") if link else None) or meta.get("og:url")
    if href:
        absolute = urljoin(page_url, href)
        if urlparse(absolute).netloc:
            return absolute
    return page_url


# --- Authors -----------------------------------------------------------------

def _authors(primary: dict, meta: dict[str, str], soup: BeautifulSoup) -> list[str]:
    names = _names(primary.get("author")) or _names(primary.get("creator"))
    if not names:
        listed = [line for line in meta.get("article:author:all", "").splitlines() if line]
        names = [name for name in listed if not name.startswith("http")]
    if not names and meta.get("author"):
        names = _split_names(meta["author"])
    if not names:
        byline = soup.select_one('[rel="author"], .byline, .author-name, [itemprop="author"]')
        if byline:
            names = _split_names(re.sub(r"^\s*by\s+", "", byline.get_text(" "), flags=re.I))
    unique: list[str] = []
    for name in names:
        cleaned = _clean(name)
        if cleaned and cleaned not in unique and len(cleaned) < 80:
            unique.append(cleaned)
    return unique


def _names(value) -> list[str]:
    if not value:
        return []
    if isinstance(value, list):
        return [name for item in value for name in _names(item)]
    if isinstance(value, dict):
        name = value.get("name")
        return [name] if isinstance(name, str) else []
    if isinstance(value, str):
        return _split_names(value)
    return []


def _split_names(text: str) -> list[str]:
    parts = re.split(r",\s*|\s+and\s+|\s*&\s*", text.strip())
    return [part for part in parts if part]


# --- Dates, language, length -------------------------------------------------

def _time_element(soup: BeautifulSoup) -> str | None:
    element = soup.find("time", attrs={"datetime": True})
    return element["datetime"] if element else None


def _iso_date(value: str | None) -> str | None:
    if not value:
        return None
    text = value.strip().replace("Z", "+00:00")
    for parse in (datetime.fromisoformat, lambda raw: datetime.strptime(raw[:10], "%Y-%m-%d")):
        try:
            moment = parse(text)
        except ValueError:
            continue
        if moment.tzinfo is None:
            moment = moment.replace(tzinfo=timezone.utc)
        return moment.astimezone(timezone.utc).isoformat(timespec="seconds")
    return None


def _language(soup: BeautifulSoup, primary: dict) -> str | None:
    value = _text(primary.get("inLanguage"))
    if not value and soup.html:
        value = soup.html.get("lang")
    return value.split("-")[0].lower() if value else None


def _reading_minutes(soup: BeautifulSoup, primary: dict) -> int | None:
    count = primary.get("wordCount")
    if not isinstance(count, int):
        body = soup.find("article") or soup.find("main")
        if body is None:
            return None
        count = len(body.get_text(" ").split())
    if count < 150:
        return None
    return max(1, round(count / WORDS_PER_MINUTE))


# --- Image and credit ----------------------------------------------------------

def _image(primary: dict, meta: dict[str, str], soup: BeautifulSoup, base: str) -> Image | None:
    node = primary.get("image")
    if isinstance(node, list):
        node = node[0] if node else None
    url = None
    credit = None
    caption = None
    if isinstance(node, dict):
        url = node.get("url") or node.get("contentUrl")
        credit = _text(node.get("creditText")) or _text(node.get("copyrightNotice")) or _first_name(node.get("author"))
        caption = _text(node.get("caption"))
    elif isinstance(node, str):
        url = node
    url = url or meta.get("og:image") or meta.get("og:image:url") or meta.get("twitter:image")
    if not url:
        return None
    url = urljoin(base, url)
    figure = _figure_for(soup, url)
    if not credit:
        credit = _credit_in_markup(figure) or _credit_in_markup(soup.find("article") or soup.body)
    if not caption and figure is not None:
        figcaption = figure.find("figcaption")
        caption = _clean(figcaption.get_text(" ")) if figcaption else None
    return Image(url=url, credit=_trim(_clean(credit), CREDIT_MAX_CHARS), caption=_trim(caption, DEK_MAX_CHARS))


def _figure_for(soup: BeautifulSoup, image_url: str) -> Tag | None:
    """Finds the <figure> that shows the lead image, matched by file name."""
    stem = urlparse(image_url).path.rsplit("/", 1)[-1].split(".")[0]
    stem = re.sub(r"[-_]\d+x\d+$", "", stem)
    if len(stem) >= 6:
        for img in soup.find_all("img"):
            sources = " ".join(filter(None, [img.get("src"), img.get("data-src"), img.get("srcset")]))
            if stem in sources:
                figure = img.find_parent("figure")
                if figure is not None:
                    return figure
    article = soup.find("article") or soup
    return article.find("figure")


def _credit_in_markup(scope: Tag | None) -> str | None:
    if scope is None:
        return None
    for element in scope.find_all(True, class_=CREDIT_CLASS):
        text = _clean(element.get_text(" "))
        if text:
            return text
    figcaption = scope.find("figcaption")
    if figcaption is not None:
        for line in re.split(r"\s{2,}|\n", figcaption.get_text("\n")):
            line = _clean(line)
            if line and CREDIT_PREFIX.match(line):
                return line
    return None


def _first_name(value) -> str | None:
    names = _names(value)
    return names[0] if names else None


# --- Clip ----------------------------------------------------------------------

def _clip(node: dict | None, meta: dict[str, str], soup: BeautifulSoup, base: str) -> Clip | None:
    if node:
        credit = _trim(_clean(_text(node.get("creditText")) or _text(node.get("copyrightNotice"))), CREDIT_MAX_CHARS)
        if node.get("contentUrl"):
            return Clip(url=urljoin(base, node["contentUrl"]), format="file", credit=credit)
        if node.get("embedUrl"):
            return Clip(url=urljoin(base, node["embedUrl"]), format="embed", credit=credit)
    for key in ("og:video:secure_url", "og:video:url", "og:video"):
        if meta.get(key):
            url = urljoin(base, meta[key])
            return Clip(url=url, format="file" if re.search(r"\.(mp4|m3u8|webm)(\?|$)", url) else "embed")
    frame = soup.find("iframe", src=re.compile(r"(youtube\.com/embed|player\.vimeo\.com)"))
    if frame is not None:
        return Clip(url=urljoin(base, frame["src"]), format="embed")
    return None


# --- Text helpers --------------------------------------------------------------

def _text(value) -> str | None:
    if isinstance(value, str):
        return value
    if isinstance(value, list) and value and isinstance(value[0], str):
        return value[0]
    return None


def _clean(value: str | None) -> str | None:
    if not value:
        return None
    text = BeautifulSoup(value, "lxml").get_text(" ") if "<" in value else value
    text = re.sub(r"\s+", " ", text).strip()
    return text or None


def _trim(value: str | None, limit: int) -> str | None:
    if not value or len(value) <= limit:
        return value
    cut = value[:limit].rsplit(" ", 1)[0].rstrip(",;:")
    return cut + "…"

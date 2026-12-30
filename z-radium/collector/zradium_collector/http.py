"""An HTTP client that browses like a person reading on a phone.

Requests carry the headers of a mobile Chrome browser and are spaced out
at a reading pace, with some randomness. robots.txt is still honoured.
"""

from __future__ import annotations

import json
import logging
import random
import time
from dataclasses import dataclass
from urllib import robotparser
from urllib.parse import urljoin, urlparse

import requests

log = logging.getLogger(__name__)

TIMEOUT_SECONDS = 20
MAX_BYTES = 3_000_000

#: Seconds to wait between two requests to the same site.
PAUSE_RANGE = (4.0, 11.0)

BROWSER_HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 "
        "(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36"
    ),
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,*/*;q=0.8",
    "Accept-Language": "en-IN,en-GB;q=0.9,en;q=0.8",
    "Accept-Encoding": "gzip, deflate",
    "Upgrade-Insecure-Requests": "1",
    "Sec-Fetch-Dest": "document",
    "Sec-Fetch-Mode": "navigate",
    "Sec-Fetch-Site": "none",
    "Sec-Fetch-User": "?1",
}


@dataclass(frozen=True)
class Page:
    url: str
    status: int
    body: bytes
    encoding: str | None
    content_type: str

    @property
    def text(self) -> str:
        return self.body.decode(self.encoding or "utf-8", errors="replace")

    def json(self):
        return json.loads(self.text)


class BrowserClient:
    def __init__(self, pause_range: tuple[float, float] = PAUSE_RANGE) -> None:
        self.pause_range = pause_range
        self.session = requests.Session()
        self.session.headers.update(BROWSER_HEADERS)
        self._robots: dict[str, robotparser.RobotFileParser | None] = {}
        self._last_request: dict[str, float] = {}
        self._last_page: dict[str, str] = {}

    def robots(self, url: str) -> robotparser.RobotFileParser | None:
        origin = _origin(url)
        if origin not in self._robots:
            page = self._fetch(urljoin(origin, "/robots.txt"))
            if page is not None and page.status == 200:
                parser = robotparser.RobotFileParser()
                parser.parse(page.text.splitlines())
                self._robots[origin] = parser
            else:
                self._robots[origin] = None
        return self._robots[origin]

    def allowed(self, url: str) -> bool:
        parser = self.robots(url)
        return parser is None or parser.can_fetch("*", url)

    def get(self, url: str) -> Page | None:
        """Returns the page, or None if robots.txt disallows it or the request fails."""
        if not self.allowed(url):
            log.info("Disallowed by robots.txt: %s", url)
            return None
        page = self._fetch(url)
        if page is None or page.status != 200:
            return None
        return page

    def _fetch(self, url: str) -> Page | None:
        host = urlparse(url).netloc
        self._pause(url)
        headers = {}
        previous = self._last_page.get(host)
        if previous:
            # Arriving from another page on the same site, as a reader would.
            headers = {"Referer": previous, "Sec-Fetch-Site": "same-origin"}
        try:
            with self.session.get(url, headers=headers, timeout=TIMEOUT_SECONDS, stream=True) as response:
                chunks: list[bytes] = []
                size = 0
                for chunk in response.iter_content(chunk_size=65_536):
                    chunks.append(chunk)
                    size += len(chunk)
                    if size >= MAX_BYTES:
                        break
                if response.status_code != 200:
                    log.info("GET %s returned %s", url, response.status_code)
                content_type = response.headers.get("Content-Type", "")
                if "html" in content_type:
                    self._last_page[host] = response.url
                return Page(
                    url=response.url,
                    status=response.status_code,
                    body=b"".join(chunks),
                    encoding=response.encoding,
                    content_type=content_type,
                )
        except requests.RequestException as error:
            log.warning("GET %s failed: %s", url, error)
            return None

    def _pause(self, url: str) -> None:
        host = urlparse(url).netloc
        parser = self._robots.get(_origin(url))
        crawl_delay = parser.crawl_delay("*") if parser else None
        wait = max(random.uniform(*self.pause_range), float(crawl_delay or 0))
        elapsed = time.monotonic() - self._last_request.get(host, 0.0)
        if elapsed < wait:
            time.sleep(wait - elapsed)
        self._last_request[host] = time.monotonic()


def _origin(url: str) -> str:
    parsed = urlparse(url)
    return f"{parsed.scheme}://{parsed.netloc}"

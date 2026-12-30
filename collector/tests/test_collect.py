import json
from pathlib import Path

from zradium_collector import collect
from zradium_collector.http import Page

FIXTURES = Path(__file__).parent / "fixtures"
LISTING = """<html><body>
<a href="/2026/11/19/stories-of-meghalayas-women-farmers/">Story</a>
<a href="/about/">About</a>
</body></html>"""


class FakeClient:
    def get(self, url: str) -> Page | None:
        if url == "https://thelocavore.in":
            return _page(url, LISTING)
        if "stories-of-meghalayas-women-farmers" in url:
            return _page(url, (FIXTURES / "feature_markup.html").read_text(encoding="utf-8"))
        return None


def _page(url: str, html: str) -> Page:
    return Page(url=url, status=200, body=html.encode(), encoding="utf-8", content_type="text/html")


def test_run_writes_feed_and_remembers_what_it_saw(tmp_path, monkeypatch):
    sources = tmp_path / "sources.yaml"
    sources.write_text(
        "sources:\n"
        "  - id: the-locavore\n"
        "    name: The Locavore\n"
        "    url: https://thelocavore.in\n"
        "    category: India & South Asia\n",
        encoding="utf-8",
    )
    monkeypatch.setattr(collect, "BrowserClient", FakeClient)

    feed = collect.run(sources, tmp_path / "data", tmp_path / "public", 2, 0)

    assert [story["headline"] for story in feed["stories"]] == ["Stories of Meghalaya’s Women Farmers"]
    story = feed["stories"][0]
    assert story["sourceId"] == "the-locavore"
    assert story["archive"] is False
    assert feed["sources"][0]["name"] == "The Locavore"

    written = json.loads((tmp_path / "public" / "feed.json").read_text(encoding="utf-8"))
    assert written["stories"][0]["id"] == story["id"]

    again = collect.run(sources, tmp_path / "data", tmp_path / "public", 2, 0)
    assert len(again["stories"]) == 1

from pathlib import Path

from zradium_collector.discover import browse_articles, looks_like_article, newest_articles
from zradium_collector.http import Page
from zradium_collector.registry import Source, load_sources

AEON = Source(id="aeon", name="Aeon", url="https://aeon.co", category="Ideas & philosophy")
EOS = Source(id="dawn-eos", name="Dawn Eos", url="https://www.dawn.com/eos", category="India & South Asia")


def test_article_urls_are_recognised():
    assert looks_like_article("https://aeon.co/essays/the-origins-of-the-state-are-not-agrarian", AEON)
    assert looks_like_article("https://thelocavore.in/2026/11/19/stories/", Source(
        id="locavore", name="The Locavore", url="https://thelocavore.in", category="India & South Asia"))
    assert looks_like_article("https://www.dawn.com/eos/news/1958862", EOS)


def test_navigation_and_other_hosts_are_ignored():
    assert not looks_like_article("https://aeon.co/about", AEON)
    assert not looks_like_article("https://aeon.co/category/philosophy-of-mind-essays", AEON)
    assert not looks_like_article("https://example.org/essays/a-long-essay-title-here", AEON)
    assert not looks_like_article("https://aeon.co/images/a-long-file-name-here.jpg", AEON)


def test_section_sources_stay_within_their_section():
    assert not looks_like_article("https://www.dawn.com/news/1958862/some-news-story-title", EOS)


def test_registry_loads():
    sources = load_sources(Path(__file__).resolve().parent.parent / "sources.yaml")
    assert len({source.id for source in sources}) == len(sources)
    assert any(source.is_archived for source in sources)


class PagedSite:
    """Two listing pages joined by an "Older posts" link."""

    pages = {
        "https://aeon.co": '<a href="/essays/the-first-of-many-essays">One</a><a href="/about">About</a>'
        '<a href="/listing/2">Older posts</a>',
        "https://aeon.co/listing/2": '<a href="/essays/an-older-essay-from-before">Two</a>',
    }

    def get(self, url):
        html = self.pages.get(url)
        if html is None:
            return None
        return Page(url=url, status=200, body=html.encode(), encoding="utf-8", content_type="text/html")


def test_browsing_follows_older_posts():
    site = PagedSite()
    assert newest_articles(site, AEON, 5) == ["https://aeon.co/essays/the-first-of-many-essays"]
    assert browse_articles(site, AEON, 3) == [
        "https://aeon.co/essays/the-first-of-many-essays",
        "https://aeon.co/essays/an-older-essay-from-before",
    ]

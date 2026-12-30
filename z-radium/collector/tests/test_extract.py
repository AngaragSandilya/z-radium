from pathlib import Path

from zradium_collector.collect import strip_publication_suffix
from zradium_collector.extract import extract_story

FIXTURES = Path(__file__).parent / "fixtures"


def load(name: str) -> str:
    return (FIXTURES / name).read_text(encoding="utf-8")


def test_linked_data_takes_precedence():
    story = extract_story(load("essay_jsonld.html"), "https://aeon.co/essays/the-horse-made-the-state?ref=home")
    assert story.url == "https://aeon.co/essays/the-horse-made-the-state"
    assert story.headline == "The horse made the state"
    assert story.dek.startswith("The usual story says")
    assert story.authors == ["Jane Doe", "Ravi Kumar"]
    assert story.published == "2026-11-16T03:30:00+00:00"
    assert story.section == "History"
    assert story.language == "en"
    assert story.reading_minutes == 20
    assert story.image.credit == "Photo by A. Photographer/Agency"


def test_meta_tags_and_figure_credit():
    story = extract_story(load("feature_markup.html"), "https://thelocavore.in/2026/11/19/stories/")
    assert story.authors == ["Banteilang Syiem", "The Locavore"]
    assert story.published == "2026-11-19T10:30:00+00:00"
    assert story.image.url.endswith("mawstep-exhibition.jpg")
    assert story.image.caption.startswith("Visitors at the exhibition")
    assert story.clip is None


def test_figcaption_credit_line_is_kept_verbatim():
    html = load("feature_markup.html").replace(
        "Visitors at the exhibition in Mawstep. Photo: Banteilang Syiem",
        "Visitors at the exhibition in Mawstep.\nPhoto: Banteilang Syiem",
    )
    story = extract_story(html, "https://thelocavore.in/2026/11/19/stories/")
    assert story.image.credit == "Photo: Banteilang Syiem"


def test_video_object():
    story = extract_story(load("video_page.html"), "https://aeon.co/videos/birdsong")
    assert story.is_deep_watch
    assert story.clip.url == "https://media.example.org/birdsong.mp4"
    assert story.clip.format == "file"
    assert story.authors == ["Martín Benchimol"]
    assert story.published == "2026-11-18T00:00:00+00:00"
    assert story.image.credit == "Video still: Aeon"


def test_page_without_headline_is_skipped():
    assert extract_story("<html><head></head><body></body></html>", "https://example.org/") is None


def test_publication_suffix_is_removed():
    assert strip_publication_suffix("The horse made the state | Aeon", "Aeon") == "The horse made the state"
    assert strip_publication_suffix("Lamjai – Lamjai", "Lamjai") == "Lamjai"

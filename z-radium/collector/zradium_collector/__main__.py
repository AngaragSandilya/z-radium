"""Command-line entry point: python -m zradium_collector"""

from __future__ import annotations

import argparse
import logging
from pathlib import Path

from .collect import run

ROOT = Path(__file__).resolve().parent.parent


def main() -> None:
    parser = argparse.ArgumentParser(description="Collect new long reads and publish the Z-Radium feed.")
    parser.add_argument("--sources", type=Path, default=ROOT / "sources.yaml")
    parser.add_argument("--data", type=Path, default=ROOT / "data", help="where run state is kept")
    parser.add_argument("--out", type=Path, default=ROOT.parent / "public", help="where feed.json is written")
    parser.add_argument("--per-source", type=int, default=4, help="new pieces to take from each publication")
    parser.add_argument("--archive-picks", type=int, default=4, help="pieces to add to the Time Machine feed")
    args = parser.parse_args()

    logging.basicConfig(level=logging.INFO, format="%(levelname)s %(name)s: %(message)s")
    feed = run(args.sources, args.data, args.out, args.per_source, args.archive_picks)
    logging.info("Feed written with %d stories", len(feed["stories"]))


if __name__ == "__main__":
    main()

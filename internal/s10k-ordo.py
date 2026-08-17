#!/usr/bin/env python3
"""Print one Sanctus10k TSV row from the vendored Tridentine Calendar."""

import argparse
import datetime as dt
import pathlib
import sys


ROOT = pathlib.Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "vendor" / "tridentine_calendar"))

from tridentine_calendar import utils  # noqa: E402
from tridentine_calendar.tridentine_calendar import (  # noqa: E402
    LiturgicalSeason,
    LiturgicalYear,
)


def daily_ordo(day: dt.date) -> tuple[str, str, str, str, str]:
    calendar = LiturgicalYear(utils.liturgical_year(day))
    events = calendar[day]
    if events:
        event = events[0]
        rank = f"Class {event.rank}" if event.rank else ""
        season = event.season.full_name() if event.season else ""
        return day.isoformat(), event.name, event.color or "Green", rank, season

    # The upstream calendar leaves ordinary ferias empty. Give those days a
    # useful prompt label and the color of their liturgical season.
    season = LiturgicalSeason.from_date(day)
    return (
        day.isoformat(),
        f"{day:%A} Feria",
        season.color or "Green",
        "Feria",
        season.full_name(),
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("date", nargs="?", type=dt.date.fromisoformat,
                        default=dt.date.today())
    args = parser.parse_args()
    print("\t".join(daily_ordo(args.date)))


if __name__ == "__main__":
    main()

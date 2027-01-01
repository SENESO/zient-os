"""Unit tests for Zient Island prayer time parsing, countdown, and system stats."""

from __future__ import annotations

import sys
import unittest
from datetime import datetime
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from zient_island.prayer import compute_next_prayer, parse_aladhan_response
from zient_island.system_stats import collect_stats


class TestZientIsland(unittest.TestCase):
    def test_parse_and_next_prayer(self) -> None:
        sample = {
            "data": {
                "date": {"readable": "01 Jan 2027"},
                "timings": {
                    "Fajr": "05:18 (EET)",
                    "Sunrise": "06:51 (EET)",
                    "Dhuhr": "12:00 (EET)",
                    "Asr": "14:46 (EET)",
                    "Maghrib": "17:09 (EET)",
                    "Isha": "18:30 (EET)",
                },
            }
        }
        sched = parse_aladhan_response(sample, "Cairo", "Egypt")
        self.assertEqual(sched.timings["Fajr"], "05:18")

        nxt = compute_next_prayer(sched, now=datetime(2027, 1, 1, 13, 0, 0))
        self.assertEqual(nxt.name, "Asr")
        self.assertEqual(nxt.remaining_str, "1h 46m")

        after_isha = compute_next_prayer(sched, now=datetime(2027, 1, 1, 20, 0, 0))
        self.assertEqual(after_isha.name, "Fajr")

    def test_collect_stats_safe(self) -> None:
        stats = collect_stats(ROOT)
        self.assertGreaterEqual(stats.disk_free_gb, 0.0)


if __name__ == "__main__":
    unittest.main()

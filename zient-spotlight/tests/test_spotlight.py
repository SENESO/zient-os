"""Unit tests for Zient Spotlight search engine."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from zient_spotlight.search_engine import SpotlightResult, evaluate_math, search_spotlight


class TestZientSpotlight(unittest.TestCase):
    def test_safe_math_evaluation(self) -> None:
        self.assertEqual(evaluate_math("12 * 45"), "540")
        self.assertEqual(evaluate_math("(10 + 5) / 3"), "5")
        self.assertIsNone(evaluate_math("hello world"))
        self.assertIsNone(evaluate_math("2 ** 500"))

    def test_search_includes_math_and_web(self) -> None:
        results = search_spotlight("8 + 2", apps=[])
        self.assertEqual(results[0].kind, "math")
        self.assertEqual(results[0].payload, "10")
        self.assertTrue(any(r.kind == "web" for r in results))

    def test_search_filters_apps(self) -> None:
        fake_apps = [
            SpotlightResult("Firefox", "Web Browser", "app", "firefox", "firefox"),
            SpotlightResult("Calculator", "Math Tool", "app", "calc", "calc"),
        ]
        results = search_spotlight("fire", apps=fake_apps)
        self.assertEqual(results[0].title, "Firefox")


if __name__ == "__main__":
    unittest.main()

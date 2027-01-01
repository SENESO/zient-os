"""Daily Prayer Times fetcher (free Aladhan API, no API key) & countdown helper."""

from __future__ import annotations

import json
import urllib.parse
import urllib.request
from dataclasses import dataclass
from datetime import datetime, timedelta

PRAYER_ORDER = ("Fajr", "Sunrise", "Dhuhr", "Asr", "Maghrib", "Isha")


@dataclass(frozen=True)
class PrayerSchedule:
    city: str
    country: str
    date_label: str
    timings: dict[str, str]  # e.g. {"Fajr": "05:18", ...}


@dataclass(frozen=True)
class NextPrayer:
    name: str
    time_str: str
    remaining_str: str
    remaining_seconds: int


def parse_aladhan_response(payload: dict, city: str, country: str) -> PrayerSchedule:
    data = payload["data"]
    raw_timings = data["timings"]
    cleaned: dict[str, str] = {}
    for key in PRAYER_ORDER:
        val = str(raw_timings.get(key, "00:00")).split(" ", 1)[0].strip()
        cleaned[key] = val
    date_label = str(data.get("date", {}).get("readable", ""))
    return PrayerSchedule(city=city, country=country, date_label=date_label, timings=cleaned)


def fetch_prayer_times(city: str = "Cairo", country: str = "Egypt", method: int = 5, timeout: int = 6) -> PrayerSchedule:
    params = urllib.parse.urlencode({"city": city, "country": country, "method": method})
    url = f"https://api.aladhan.com/v1/timingsByCity?{params}"
    req = urllib.request.Request(url, headers={"User-Agent": "ZientOS-Island/0.1"})
    with urllib.request.urlopen(req, timeout=timeout) as resp:
        payload = json.loads(resp.read().decode("utf-8"))
    return parse_aladhan_response(payload, city=city, country=country)


def compute_next_prayer(schedule: PrayerSchedule, now: datetime | None = None) -> NextPrayer:
    ref = now or datetime.now()
    check_names = ("Fajr", "Dhuhr", "Asr", "Maghrib", "Isha")
    for name in check_names:
        t_str = schedule.timings.get(name)
        if not t_str or ":" not in t_str:
            continue
        hh, mm = (int(x) for x in t_str.split(":", 1))
        candidate = ref.replace(hour=hh, minute=mm, second=0, microsecond=0)
        if candidate > ref:
            secs = int((candidate - ref).total_seconds())
            h, rem = divmod(secs, 3600)
            m, _ = divmod(rem, 60)
            return NextPrayer(name=name, time_str=t_str, remaining_str=f"{h}h {m:02d}m", remaining_seconds=secs)

    # Past Isha -> next is tomorrow's Fajr
    fajr_str = schedule.timings.get("Fajr", "05:00")
    hh, mm = (int(x) for x in fajr_str.split(":", 1))
    tomorrow_fajr = (ref + timedelta(days=1)).replace(hour=hh, minute=mm, second=0, microsecond=0)
    secs = max(0, int((tomorrow_fajr - ref).total_seconds()))
    h, rem = divmod(secs, 3600)
    m, _ = divmod(rem, 60)
    return NextPrayer(name="Fajr", time_str=fajr_str, remaining_str=f"{h}h {m:02d}m", remaining_seconds=secs)

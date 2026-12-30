"""Download the year of campus weather that the ranking model is trained on.

    python tools/ml/weather.py

Writes campus_weather.csv: one row for every hour from 7 AM to 8 PM. The weather
is Open-Meteo's archive. Direct sunlight, in watts per square meter, was worked
out from satellite images. Data by Open-Meteo.com, under CC BY 4.0.
"""

import csv
from datetime import datetime
from pathlib import Path

import requests

OUT = Path(__file__).with_name("campus_weather.csv")
PLACE = {"latitude": 34.24, "longitude": -118.53, "timezone": "America/Los_Angeles",
         "start_date": "2025-12-01", "end_date": "2026-11-30"}


def hourly(host, **what):
    reply = requests.get(f"https://{host}.open-meteo.com/v1/archive", params=PLACE | what, timeout=60)
    reply.raise_for_status()
    return reply.json()["hourly"]


def write(weather, sun):
    direct = dict(zip(sun["time"], sun["direct_radiation"]))
    with OUT.open("w", newline="") as file:
        rows = csv.writer(file, lineterminator="\n")
        rows.writerow(["time", "feels_like_f", "precipitation_mm", "direct_sun_wm2"])
        for time, feels, rain in zip(weather["time"], weather["apparent_temperature"], weather["precipitation"]):
            if 7 <= datetime.fromisoformat(time).hour <= 20 and feels is not None and direct.get(time) is not None:
                rows.writerow([time, feels, rain, direct[time]])


if __name__ == "__main__":
    write(
        hourly("archive-api", hourly="apparent_temperature,precipitation", temperature_unit="fahrenheit"),
        hourly("satellite-api", hourly="direct_radiation", models="satellite_radiation_seamless"),
    )

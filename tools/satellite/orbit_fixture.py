"""Save the newest orbits for the app, and reference positions to test it with.

    python tools/satellite/orbit_fixture.py

Orbits come from CelesTrak. Positions come from the `sgp4` Python package,
which wraps the published reference code. `bb_app/test/orbit_test.dart` checks
that the Dart version gives the same answers. The app shows the saved orbits
when CelesTrak does not answer.
"""

import json
from datetime import datetime, timedelta
from pathlib import Path

import requests
from sgp4 import omm
from sgp4.api import Satrec, jday

APP = Path(__file__).resolve().parents[2] / "bb_app"
TEST = APP / "test/fixtures/sgp4.json"
SAVED = APP / "assets/campus/orbits.json"
SATELLITES = [40697, 42063, 60989, 39084, 49260]
MINUTES = [0, 37, 720, 3 * 1440, 10 * 1440]


def positions(elements):
    satellite = Satrec()
    omm.initialize(satellite, {k: str(v) for k, v in elements.items()})
    epoch = datetime.fromisoformat(elements["EPOCH"])
    for minutes in MINUTES:
        t = epoch + timedelta(minutes=minutes)
        day, part = jday(t.year, t.month, t.day, t.hour, t.minute,
                         t.second + t.microsecond / 1e6)
        error, km, _ = satellite.sgp4(day, part)
        if error:
            raise SystemExit(f"{elements['OBJECT_NAME']}: error {error}")
        yield [minutes, *(round(v, 4) for v in km)]


if __name__ == "__main__":
    result = []
    for number in SATELLITES:
        reply = requests.get("https://celestrak.org/NORAD/elements/gp.php",
                             params={"CATNR": number, "FORMAT": "JSON"}, timeout=20)
        reply.raise_for_status()
        elements = reply.json()[0]
        result.append({"elements": elements, "positions": list(positions(elements))})
        print(elements["OBJECT_NAME"], elements["EPOCH"])
    TEST.write_text(json.dumps(result, indent=1) + "\n")
    SAVED.write_text(json.dumps([r["elements"] for r in result], indent=1) + "\n")

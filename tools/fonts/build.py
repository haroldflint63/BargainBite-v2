"""Build the font files that ship with the app.

    python tools/fonts/build.py

The app uses four weights of Inter and one of Plus Jakarta Sans, with the
letters of European languages only. Both come from Google Fonts under the SIL
Open Font License 1.1. The license texts are saved next to the fonts.
"""

import io
from pathlib import Path

import requests
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer

OUT = Path(__file__).resolve().parents[2] / "bb_app/assets/fonts"
SOURCE = "https://raw.githubusercontent.com/google/fonts/main/ofl"
# Latin letters, punctuation, arrows, comparison signs and the Mac command key.
CHARACTERS = ("0020-007E,00A0-017F,02C6,02DA,02DC,2010-2015,2018-201E,2020-2022,2026,2030,"
              "2032-2033,2039-203A,2044,20AC,2122,2190-2193,2212,2248,2260,2264-2265,2318")
FEATURES = ["kern", "liga", "calt", "ccmp", "locl", "mark", "mkmk", "tnum"]
FONTS = {
    "Inter-Regular": ("inter/Inter[opsz,wght].ttf", {"opsz": 14, "wght": 400}),
    "Inter-Medium": ("inter/Inter[opsz,wght].ttf", {"opsz": 14, "wght": 500}),
    "Inter-SemiBold": ("inter/Inter[opsz,wght].ttf", {"opsz": 14, "wght": 600}),
    "Inter-Bold": ("inter/Inter[opsz,wght].ttf", {"opsz": 14, "wght": 700}),
    "PlusJakartaSans-Bold": ("plusjakartasans/PlusJakartaSans[wght].ttf", {"wght": 700}),
}


def download(path):
    reply = requests.get(f"{SOURCE}/{path}", timeout=60)
    reply.raise_for_status()
    return reply.content


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    options = subset.Options(layout_features=FEATURES, hinting=False, name_IDs=["*"])
    for name, (path, position) in FONTS.items():
        font = instancer.instantiateVariableFont(
            TTFont(io.BytesIO(download(path))), position, updateFontNames=True)
        subsetter = subset.Subsetter(options)
        subsetter.populate(unicodes=subset.parse_unicodes(CHARACTERS))
        subsetter.subset(font)
        font.save(OUT / f"{name}.ttf")
        print(f"{name}.ttf {(OUT / f'{name}.ttf').stat().st_size // 1024} KB")
    for family, folder in (("Inter", "inter"), ("PlusJakartaSans", "plusjakartasans")):
        (OUT / f"{family}-OFL.txt").write_bytes(download(f"{folder}/OFL.txt"))


if __name__ == "__main__":
    main()

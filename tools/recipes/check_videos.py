"""Check that every recipe video still exists and can be embedded.

    python tools/recipes/check_videos.py           report videos that are gone
    python tools/recipes/check_videos.py --update  also refresh titles and dates

It asks YouTube's public oEmbed service, which needs no key.
"""

import json
import sys
from datetime import date
from pathlib import Path

import requests

VIDEOS = Path(__file__).resolve().parent / "videos.json"


def main():
    videos = json.loads(VIDEOS.read_text(encoding="utf-8"))
    broken = []
    for recipe, video in videos.items():
        reply = requests.get("https://www.youtube.com/oembed",
                             params={"url": video["url"], "format": "json"}, timeout=20)
        if reply.status_code != 200:
            broken.append(f"{recipe}: {video['url']} answered {reply.status_code}")
            continue
        found = reply.json()
        video.update(creator=found["author_name"], title=found["title"],
                     checked=date.today().isoformat())
    if "--update" in sys.argv:
        lines = [f' "{k}": {json.dumps(v, ensure_ascii=False)}' for k, v in sorted(videos.items())]
        VIDEOS.write_text("{\n" + ",\n".join(lines) + "\n}\n", encoding="utf-8")
    print(f"{len(videos) - len(broken)} of {len(videos)} videos can be embedded")
    if broken:
        raise SystemExit("\n".join(broken))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Check that every photo and YouTube video in the v2 app still exists.

YouTube serves a normal page for deleted videos, so videos are checked through
its oEmbed endpoint, which returns an error for missing ones.
"""
import re
import subprocess
import sys
import urllib.parse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

DATA = Path(__file__).resolve().parent.parent / "bb_app/lib/v2/data"


def status(url):
    if "youtube.com/watch" in url:
        url = "https://www.youtube.com/oembed?url=" + urllib.parse.quote(url, safe="")
    command = ["curl", "-sSL", "-m", "20", "-o", "/dev/null", "-w", "%{http_code}", url]
    return subprocess.run(command, capture_output=True, text=True).stdout


urls = sorted(
    {
        url
        for path in DATA.glob("*.dart")
        for url in re.findall(r"'(https://[^'$]+)'", path.read_text())
    }
)
with ThreadPoolExecutor(8) as pool:
    results = list(zip(urls, pool.map(status, urls)))

broken = [(url, code) for url, code in results if code != "200"]
for url, code in broken:
    print(f"BROKEN {code} {url}")
print(f"{len(urls) - len(broken)} of {len(urls)} links work")
sys.exit(1 if broken or not urls else 0)

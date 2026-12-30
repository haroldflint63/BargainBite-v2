"""Make the campus vegetation layer from one Sentinel-2 scene.

    python tools/satellite/ndvi.py [scene id]

Without an id it takes the clearest scene of the last 60 days. The scene comes
from the public Sentinel-2 archive on AWS, found through Element 84's Earth
Search. Only the campus window is read, so little is downloaded.

NDVI = (B8 - B4) / (B8 + B4), from surface reflectance at 10 m. Pixels that the
scene classification marks as cloud, shadow, snow or bad are left out.
"""
import json
import math
import os
import sys
from datetime import datetime, timedelta, timezone
from pathlib import Path

import numpy as np
import rasterio
import requests
from PIL import Image
from rasterio.enums import Resampling
from rasterio.transform import from_bounds
from rasterio.vrt import WarpedVRT
from rasterio.warp import transform_bounds

ROOT = Path(__file__).resolve().parent.parent.parent
OUT = ROOT / "bb_app/assets/campus"
# West, south, east, north.
BOX = (-118.5350, 34.2340, -118.5210, 34.2510)
SEARCH = "https://earth-search.aws.element84.com/v1/search"
GOOD = (4, 5, 6)  # Vegetation, bare ground, water.
# Low to high, from bare to dense. Drawn see-through over the map.
RAMP = [(0.1, (222, 203, 164)), (0.25, (217, 217, 130)), (0.4, (140, 190, 90)), (0.6, (40, 140, 60)), (0.8, (0, 90, 45))]


def find(scene):
    if scene:
        body = {"collections": ["sentinel-2-l2a"], "ids": [scene]}
    else:
        end = datetime.now(timezone.utc)
        body = {"collections": ["sentinel-2-l2a"], "bbox": BOX, "limit": 30,
                "datetime": f"{(end - timedelta(days=60)).isoformat()}/{end.isoformat()}",
                "query": {"eo:cloud_cover": {"lt": 30}}}
    r = requests.post(SEARCH, json=body, timeout=30)
    r.raise_for_status()
    return sorted(r.json()["features"], key=lambda f: f["properties"]["eo:cloud_cover"])


def read(url):
    """The campus window at 10 m, on the map's own projection."""
    west, south, east, north = transform_bounds("EPSG:4326", "EPSG:3857", *BOX)
    # A web map meter is longer than a ground meter this far from the equator.
    size = 10 / math.cos(math.radians((BOX[1] + BOX[3]) / 2))
    width, height = round((east - west) / size), round((north - south) / size)
    grid = from_bounds(west, south, east, north, width, height)
    with rasterio.open(url) as src, WarpedVRT(src, crs="EPSG:3857", transform=grid, width=width, height=height,
                                              resampling=Resampling.nearest) as v:
        return v.read(1)


def scaled(item, name):
    asset = item["assets"][name]
    band = asset.get("raster:bands", [{}])[0]
    # Some copies in the archive already have the offset applied.
    done = item["properties"].get("earthsearch:boa_offset_applied", False)
    offset = 0 if done else band.get("offset", 0)
    raw = read(asset["href"]).astype(float)
    return np.where(raw == 0, np.nan, np.maximum(raw * band.get("scale", 1e-4) + offset, 0))


def vegetation(red, nir, clear):
    """NDVI for each pixel, and NaN where the ground cannot be seen."""
    ndvi = np.where(clear, (nir - red) / np.maximum(nir + red, 1e-6), np.nan)
    if np.nanmin(ndvi) < -1 or np.nanmax(ndvi) > 1:
        raise ValueError("NDVI is out of range. Check the band scale and offset.")
    return ndvi


def main():
    os.environ.update(AWS_NO_SIGN_REQUEST="YES", GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR")
    for item in find(sys.argv[1] if len(sys.argv) > 1 else None):
        red, nir = scaled(item, "red"), scaled(item, "nir")
        clear = np.isin(read(item["assets"]["scl"]["href"]), GOOD)
        share = clear.mean()
        print(item["id"], "clear over campus:", f"{share:.0%}")
        if share >= .9:
            break
    else:
        raise SystemExit("No scene is clear enough over campus.")
    ndvi = vegetation(red, nir, clear)
    stops, colors = [s for s, _ in RAMP], np.array([c for _, c in RAMP])
    filled = np.nan_to_num(ndvi, nan=0)
    rgba = np.dstack([np.interp(filled, stops, colors[:, i]) for i in range(3)] + [np.where(np.isnan(ndvi), 0, 200)])
    image = Image.fromarray(rgba.astype("uint8"), "RGBA")
    image.resize((image.width * 3, image.height * 3), Image.NEAREST).save(OUT / "ndvi.png", optimize=True)
    good = ndvi[~np.isnan(ndvi)]
    meta = dict(scene=item["id"], observed=item["properties"]["datetime"], box=BOX,
                clear_share=round(float(share), 3), mean=round(float(good.mean()), 3),
                green_share=round(float((good >= .4).mean()), 3), pixels=int(good.size))
    (OUT / "ndvi.json").write_text(json.dumps(meta, indent=1) + "\n")
    print(meta, "range", good.min().round(2), good.max().round(2), image.size)


if __name__ == "__main__":
    main()

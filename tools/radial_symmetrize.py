from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image


def sample_bilinear(img: Image.Image, x: float, y: float) -> tuple[int, int, int, int]:
    width, height = img.size
    if x < 0 or y < 0 or x >= width - 1 or y >= height - 1:
        return 0, 255, 0, 255

    x0 = int(math.floor(x))
    y0 = int(math.floor(y))
    x1 = x0 + 1
    y1 = y0 + 1
    tx = x - x0
    ty = y - y0
    px = img.load()

    c00 = px[x0, y0]
    c10 = px[x1, y0]
    c01 = px[x0, y1]
    c11 = px[x1, y1]
    out = []
    for i in range(4):
        top = c00[i] * (1.0 - tx) + c10[i] * tx
        bottom = c01[i] * (1.0 - tx) + c11[i] * tx
        out.append(int(round(top * (1.0 - ty) + bottom * ty)))
    return tuple(out)  # type: ignore[return-value]


def main() -> None:
    if len(sys.argv) != 5:
        raise SystemExit("usage: radial_symmetrize.py INPUT OUTPUT SECTORS SOURCE_CENTER_DEGREES")

    src = Path(sys.argv[1])
    out = Path(sys.argv[2])
    sectors = int(sys.argv[3])
    source_center = math.radians(float(sys.argv[4]))

    img = Image.open(src).convert("RGBA")
    width, height = img.size
    result = Image.new("RGBA", img.size, (0, 255, 0, 255))
    dst = result.load()

    cx = (width - 1) * 0.5
    cy = (height - 1) * 0.5
    sector_angle = (math.pi * 2.0) / sectors

    for y in range(height):
        dy = y - cy
        for x in range(width):
            dx = x - cx
            radius = math.hypot(dx, dy)
            theta = math.atan2(dy, dx)
            local = ((theta - source_center + sector_angle * 0.5) % sector_angle) - sector_angle * 0.5
            src_theta = source_center + local
            src_x = cx + math.cos(src_theta) * radius
            src_y = cy + math.sin(src_theta) * radius
            dst[x, y] = sample_bilinear(img, src_x, src_y)

    out.parent.mkdir(parents=True, exist_ok=True)
    result.save(out)
    print(out)


if __name__ == "__main__":
    main()

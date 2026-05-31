from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image


def alpha_bbox(img: Image.Image, threshold: int = 16) -> tuple[int, int, int, int] | None:
    px = img.load()
    width, height = img.size
    min_x = width
    min_y = height
    max_x = -1
    max_y = -1
    for y in range(height):
        for x in range(width):
            if px[x, y][3] > threshold:
                min_x = min(min_x, x)
                min_y = min(min_y, y)
                max_x = max(max_x, x)
                max_y = max(max_y, y)
    if max_x < min_x:
        return None
    return min_x, min_y, max_x, max_y


def main() -> None:
    if len(sys.argv) < 3 or len(sys.argv[1:]) % 2 != 0:
        raise SystemExit("usage: center_spinner_asset.py INPUT OUTPUT [INPUT OUTPUT ...]")

    for index in range(1, len(sys.argv), 2):
        src = Path(sys.argv[index])
        out = Path(sys.argv[index + 1])
        img = Image.open(src).convert("RGBA")
        bbox = alpha_bbox(img)
        if bbox == None:
            raise SystemExit(f"no visible pixels: {src}")

        width, height = img.size
        bbox_center_x = (bbox[0] + bbox[2]) * 0.5
        bbox_center_y = (bbox[1] + bbox[3]) * 0.5
        canvas_center_x = width * 0.5
        canvas_center_y = height * 0.5
        shift_x = int(round(canvas_center_x - bbox_center_x))
        shift_y = int(round(canvas_center_y - bbox_center_y))

        centered = Image.new("RGBA", img.size, (0, 0, 0, 0))
        centered.alpha_composite(img, (shift_x, shift_y))
        out.parent.mkdir(parents=True, exist_ok=True)
        centered.save(out)
        print(f"{src.name} -> {out.name} shift=({shift_x},{shift_y}) bbox={bbox}")


if __name__ == "__main__":
    main()

from __future__ import annotations

import argparse
import math
import shutil
from pathlib import Path

from PIL import Image, ImageFilter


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


def radial_symmetrize(img: Image.Image, sectors: int, source_center_degrees: float) -> Image.Image:
    src = img.convert("RGBA")
    width, height = src.size
    result = Image.new("RGBA", src.size, (0, 255, 0, 255))
    dst = result.load()
    cx = (width - 1) * 0.5
    cy = (height - 1) * 0.5
    sector_angle = (math.pi * 2.0) / sectors
    source_center = math.radians(source_center_degrees)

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
            dst[x, y] = sample_bilinear(src, src_x, src_y)
    return result


def remove_green(img: Image.Image) -> Image.Image:
    src = img.convert("RGBA")
    width, height = src.size
    matte = Image.new("L", src.size, 255)
    matte_px = matte.load()
    src_px = src.load()

    for y in range(height):
        for x in range(width):
            r, g, b, a = src_px[x, y]
            strongest_non_green = max(r, b)
            dominance = g - strongest_non_green
            if g >= 115 and dominance >= 55:
                alpha = 0
            elif g >= 80 and dominance >= 18:
                t = (dominance - 18.0) / 37.0
                t = max(0.0, min(1.0, t))
                alpha = int(round(a * (1.0 - t * t * (3.0 - 2.0 * t))))
            else:
                alpha = a
            matte_px[x, y] = alpha

    matte = matte.filter(ImageFilter.GaussianBlur(1.0))
    out = src.copy()
    out.putalpha(matte)
    px = out.load()
    for y in range(height):
        for x in range(width):
            r, g, b, a = px[x, y]
            if a <= 0:
                px[x, y] = (r, g, b, 0)
                continue
            green_spill = max(0, g - max(r, b))
            if green_spill > 0:
                g = max(max(r, b), g - int(green_spill * 0.85))
                px[x, y] = (r, g, b, a)
    return out


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--out-dir", default="assets/spinners")
    parser.add_argument("--name", required=True)
    parser.add_argument("--version", required=True)
    parser.add_argument("--symmetry", type=int, default=0)
    parser.add_argument("--source-angle", type=float, default=-90.0)
    args = parser.parse_args()

    src = Path(args.input)
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    raw_path = out_dir / f"{args.name}_chromakey_{args.version}_raw.png"
    chroma_path = out_dir / f"{args.name}_chromakey_{args.version}.png"
    generated_path = out_dir / f"{args.name}_generated_{args.version}.png"

    shutil.copyfile(src, raw_path)
    img = Image.open(raw_path).convert("RGBA")
    if args.symmetry > 1:
        img = radial_symmetrize(img, args.symmetry, args.source_angle)
    img.save(chroma_path)
    remove_green(img).save(generated_path)

    print(f"raw={raw_path}")
    print(f"chromakey={chroma_path}")
    print(f"generated={generated_path}")


if __name__ == "__main__":
    main()

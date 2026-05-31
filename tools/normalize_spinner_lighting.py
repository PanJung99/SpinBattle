from __future__ import annotations

import math
import sys
from pathlib import Path

from PIL import Image


def smooth_circular(values: list[float], radius: int) -> list[float]:
    result: list[float] = []
    count = len(values)
    for i in range(count):
        total = 0.0
        weight_total = 0.0
        for offset in range(-radius, radius + 1):
            weight = radius + 1 - abs(offset)
            total += values[(i + offset) % count] * weight
            weight_total += weight
        result.append(total / weight_total)
    return result


def main() -> None:
    if len(sys.argv) != 3:
        raise SystemExit("usage: normalize_spinner_lighting.py INPUT OUTPUT")

    src = Path(sys.argv[1])
    out = Path(sys.argv[2])
    img = Image.open(src).convert("RGBA")
    width, height = img.size
    center_x = (width - 1) * 0.5
    center_y = (height - 1) * 0.5
    max_radius = min(width, height) * 0.5

    bins = 360
    sums = [0.0] * bins
    weights = [0.0] * bins
    pixels = img.load()

    for y in range(height):
        dy = y - center_y
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a <= 24:
                continue
            dx = x - center_x
            dist = math.hypot(dx, dy)
            if dist < max_radius * 0.18 or dist > max_radius * 0.94:
                continue
            angle = int((math.degrees(math.atan2(dy, dx)) + 360.0) % 360.0)
            luma = 0.2126 * r + 0.7152 * g + 0.0722 * b
            weight = a / 255.0
            sums[angle] += luma * weight
            weights[angle] += weight

    profile = []
    weighted_total = 0.0
    total_weight = 0.0
    for i in range(bins):
        if weights[i] > 0.0:
            value = sums[i] / weights[i]
            weighted_total += value * weights[i]
            total_weight += weights[i]
        else:
            value = 1.0
        profile.append(value)

    target = weighted_total / max(total_weight, 1.0)
    profile = smooth_circular(profile, 22)

    strength = 0.82
    min_factor = 0.82
    max_factor = 1.16
    for y in range(height):
        dy = y - center_y
        for x in range(width):
            r, g, b, a = pixels[x, y]
            if a <= 0:
                continue
            dx = x - center_x
            angle = int((math.degrees(math.atan2(dy, dx)) + 360.0) % 360.0)
            raw_factor = target / max(profile[angle], 1.0)
            factor = 1.0 + (raw_factor - 1.0) * strength
            factor = max(min_factor, min(max_factor, factor))
            pixels[x, y] = (
                max(0, min(255, int(round(r * factor)))),
                max(0, min(255, int(round(g * factor)))),
                max(0, min(255, int(round(b * factor)))),
                a,
            )

    out.parent.mkdir(parents=True, exist_ok=True)
    img.save(out)
    print(out)


if __name__ == "__main__":
    main()

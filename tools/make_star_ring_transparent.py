import argparse
from collections import deque
from pathlib import Path

from PIL import Image


parser = argparse.ArgumentParser(description="Remove the light background from a spinner image.")
parser.add_argument("input", type=Path, help="Source image path")
parser.add_argument("output", type=Path, help="Output PNG path")
args = parser.parse_args()
src = args.input
out = args.output

img = Image.open(src).convert("RGBA")
w, h = img.size
pix = img.load()


def bg_like(color: tuple[int, int, int]) -> bool:
    r, g, b = color
    mx = max(color)
    mn = min(color)
    sat = mx - mn
    return (r > 120 and g > 120 and b > 120 and sat < 45) or (r > 175 and g > 175 and b > 175)


visited = bytearray(w * h)
queue: deque[tuple[int, int]] = deque()

for x in range(w):
    for y in (0, h - 1):
        if bg_like(pix[x, y][:3]):
            queue.append((x, y))
            visited[y * w + x] = 1

for y in range(h):
    for x in (0, w - 1):
        if not visited[y * w + x] and bg_like(pix[x, y][:3]):
            queue.append((x, y))
            visited[y * w + x] = 1

while queue:
    x, y = queue.popleft()
    r, g, b, _a = pix[x, y]
    pix[x, y] = (r, g, b, 0)

    for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
        if 0 <= nx < w and 0 <= ny < h:
            idx = ny * w + nx
            if not visited[idx] and bg_like(pix[nx, ny][:3]):
                visited[idx] = 1
                queue.append((nx, ny))

for y in range(1, h - 1):
    for x in range(1, w - 1):
        if pix[x, y][3] == 0:
            continue
        r, g, b, a = pix[x, y]
        if bg_like((r, g, b)):
            has_transparent_neighbor = any(
                pix[x + dx, y + dy][3] == 0
                for dx in (-1, 0, 1)
                for dy in (-1, 0, 1)
            )
            if has_transparent_neighbor:
                pix[x, y] = (r, g, b, min(a, 60))

out.parent.mkdir(parents=True, exist_ok=True)
img.save(out)
print(out)

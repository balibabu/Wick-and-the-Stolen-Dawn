import os

from PIL import Image

from art.common import ROOT, hx

GATE = os.path.join(ROOT, "assets/sprites/objects/gate.png")
OUT = os.path.join(ROOT, "assets/sprites/objects/gate_brazier.png")

FLAME = [
    "...o....",
    "..oo....",
    "..oao...",
    ".oaao...",
    ".oaao...",
    "oaayao..",
    "oayyyao.",
    "oayyyao.",
    ".oayyo..",
    "..ooo...",
]
COLORS = {"o": hx("E76F51"), "a": hx("F4A261"), "y": hx("FFD166")}


def _is_lock(pixel):
    r, g, b, a = pixel
    return a > 0 and r > 200 and g > 150 and b < 120


def gate_brazier():
    sheet = Image.open(GATE).convert("RGBA")
    w, h = sheet.size
    for frame in range(w // 32):
        tile = sheet.crop((frame * 32, 0, frame * 32 + 32, h))
        lock = [(x, y) for y in range(h) for x in range(32) if _is_lock(tile.getpixel((x, y)))]
        if lock:
            x0 = min(x for x, _ in lock) - 2
            y0 = min(y for _, y in lock) - 2
            for y in range(max(0, y0 - 1), min(h, y0 + len(FLAME) + 1)):
                for x in range(max(0, x0 - 1), min(32, x0 + 9)):
                    tile.putpixel((x, y), (0, 0, 0, 0))
            for dy, row in enumerate(FLAME):
                for dx, ch in enumerate(row):
                    if ch != ".":
                        tile.putpixel((x0 + dx, y0 + dy), COLORS[ch])
        sheet.paste(tile, (frame * 32, 0))
    sheet.save(OUT)


if __name__ == "__main__":
    gate_brazier()
    print("wrote", OUT)

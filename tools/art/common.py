import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ASSETS = os.path.join(ROOT, "assets")
W, H = 640, 360
T = 32
LW, LH = 320, 180
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
DARK = (26, 20, 35, 255)


def hx(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


def mix(a, b, t):
    return (int(round(a[0] + (b[0] - a[0]) * t)), int(round(a[1] + (b[1] - a[1]) * t)), int(round(a[2] + (b[2] - a[2]) * t)), a[3] if len(a) > 3 else 255)


def alpha(c, a):
    return (c[0], c[1], c[2], a)


def gradient(stops, steps):
    cols = []
    for i in range(steps):
        t = i / (steps - 1)
        for j in range(len(stops) - 1):
            p0, c0 = stops[j]
            p1, c1 = stops[j + 1]
            if t <= p1 + 1e-9 or j == len(stops) - 2:
                u = 0 if p1 <= p0 else max(0.0, min(1.0, (t - p0) / (p1 - p0)))
                cols.append(mix(c0, c1, u))
                break
    return cols


def gradient_image(w, h, stops, steps=28):
    cols = gradient(stops, steps)
    px = []
    for y in range(h):
        p = (y / max(1, h - 1)) * (steps - 1)
        i0 = int(p)
        i1 = min(steps - 1, i0 + 1)
        f = p - i0
        c0, c1 = cols[i0], cols[i1]
        for x in range(w):
            th = (BAYER[y % 4][x % 4] + 0.5) / 16
            px.append(c1 if th < f else c0)
    im = Image.new("RGB", (w, h))
    im.putdata(px)
    return im.convert("RGBA")


def blit(canvas, img, x, y):
    cw, ch = canvas.size
    x0, y0 = max(0, x), max(0, y)
    x1, y1 = min(cw, x + img.width), min(ch, y + img.height)
    if x0 >= x1 or y0 >= y1:
        return
    if (x0, y0, x1, y1) != (x, y, x + img.width, y + img.height):
        img = img.crop((x0 - x, y0 - y, x1 - x, y1 - y))
    canvas.alpha_composite(img, (x0, y0))


def glow_img(r, colour, steps=4, max_a=90):
    size = 2 * r
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = []
    for y in range(size):
        for x in range(size):
            dx, dy = x - r + 0.5, y - r + 0.5
            a = max(0.0, 1.0 - math.hypot(dx, dy) / r)
            lvl = int(a * steps + (BAYER[y % 4][x % 4] + 0.5) / 16)
            px.append((colour[0], colour[1], colour[2], int(max_a * lvl / steps)))
    im.putdata(px)
    return im


def add_outline(im, colour):
    src = im.load()
    w, h = im.size
    out = im.copy()
    op = out.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for nx, ny in ((x - 1, y), (x + 1, y), (x, y - 1), (x, y + 1)):
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                        op[x, y] = colour
                        break
    return out


class Layer:
    def __init__(self, w, h, scale=2, wrap_y=False):
        self.w, self.h, self.s = w, h, scale
        self.rows = 3 if wrap_y else 1
        self.oy = h if wrap_y else 0
        self.im = Image.new("RGBA", (w * 3, h * self.rows), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im, "RGBA")

    def _off(self):
        for ky in range(self.rows):
            for kx in range(3):
                yield self.w + kx * self.w, self.oy + ky * self.h

    def poly(self, pts, c):
        for ox, oy in self._off():
            self.d.polygon([(x + ox, y + oy) for x, y in pts], fill=c)

    def rect(self, x0, y0, x1, y1, c):
        for ox, oy in self._off():
            self.d.rectangle((x0 + ox, y0 + oy, x1 + ox, y1 + oy), fill=c)

    def ell(self, x0, y0, x1, y1, c):
        for ox, oy in self._off():
            self.d.ellipse((x0 + ox, y0 + oy, x1 + ox, y1 + oy), fill=c)

    def ring(self, x0, y0, x1, y1, c, width=1):
        for ox, oy in self._off():
            self.d.ellipse((x0 + ox, y0 + oy, x1 + ox, y1 + oy), outline=c, width=width)

    def arc(self, x0, y0, x1, y1, a0, a1, c, width=1):
        for ox, oy in self._off():
            self.d.arc((x0 + ox, y0 + oy, x1 + ox, y1 + oy), a0, a1, fill=c, width=width)

    def line(self, pts, c, width=1):
        for ox, oy in self._off():
            self.d.line([(x + ox, y + oy) for x, y in pts], fill=c, width=width)

    def px(self, x, y, c):
        for ox, oy in self._off():
            self.d.point((int(x + ox), int(y + oy)), fill=c)

    def paste(self, img, x, y):
        for ox, oy in self._off():
            blit(self.im, img, int(x + ox), int(y + oy))

    def result(self, offset=0):
        mid = self.im.crop((self.w + offset, self.oy, self.w * 2 + offset, self.oy + self.h))
        return mid.resize((self.w * self.s, self.h * self.s), Image.NEAREST)


def wave(x, k, ph=0.0):
    return math.sin(2 * math.pi * k * x / LW + ph)


def ridge(x, base, waves):
    return base + sum(a * wave(x, k, p) for a, k, p in waves)


def ridge_poly(L, base, waves, colour, bottom=LH):
    pts = [(x, ridge(x, base, waves)) for x in range(LW + 1)] + [(LW, bottom), (0, bottom)]
    L.poly(pts, colour)


def shard(L, cx, base_y, h, w, tilt, body, light, dark):
    tx = cx + tilt * h
    pts = [(tx, base_y - h), (cx + w / 2 + tilt * h * 0.4, base_y - h * 0.35), (cx + w * 0.3, base_y), (cx - w * 0.3, base_y), (cx - w / 2 + tilt * h * 0.4, base_y - h * 0.35)]
    L.poly(pts, body)
    L.poly([(tx, base_y - h), (cx - w / 2 + tilt * h * 0.4, base_y - h * 0.35), (cx - w * 0.3, base_y)], light)
    L.poly([(tx, base_y - h), (cx + w / 2 + tilt * h * 0.4, base_y - h * 0.35)], dark)


def pine(L, cx, base_y, h, body, snow):
    w = h * 0.55
    L.rect(cx - 1, base_y - h * 0.25, cx + 1, base_y - 1, hx("2A2F3A"))
    for i in range(3):
        yb = base_y - h * 0.15 - i * h * 0.27
        tw = w * (1 - i * 0.28)
        th = h * 0.42
        L.poly([(cx - tw / 2, yb), (cx + tw / 2, yb), (cx, yb - th)], body)
        L.line([(cx - tw / 2 + 1, yb - 1), (cx, yb - th + 1)], snow)
        L.line([(cx, yb - th + 1), (cx + tw / 2 - 1, yb - 1)], snow)


def gear(L, cx, cy, r, teeth, body, light, hub):
    n = teeth
    hw = math.pi / n * 0.42
    for i in range(n):
        a = 2 * math.pi * i / n
        pts = [(cx + (r - 2) * math.cos(a - hw), cy + (r - 2) * math.sin(a - hw)), (cx + (r + 4) * math.cos(a - hw * 0.75), cy + (r + 4) * math.sin(a - hw * 0.75)), (cx + (r + 4) * math.cos(a + hw * 0.75), cy + (r + 4) * math.sin(a + hw * 0.75)), (cx + (r - 2) * math.cos(a + hw), cy + (r - 2) * math.sin(a + hw))]
        L.poly(pts, body)
    L.ell(cx - r, cy - r, cx + r, cy + r, body)
    L.ring(cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1, light)
    L.ring(cx - r + 4, cy - r + 4, cx + r - 4, cy + r - 4, hub)
    L.ell(cx - 3, cy - 3, cx + 3, cy + 3, hub)
    for i in range(4):
        a = math.pi / 4 + i * math.pi / 2
        L.ell(cx + r * 0.45 * math.cos(a) - 2, cy + r * 0.45 * math.sin(a) - 2, cx + r * 0.45 * math.cos(a) + 2, cy + r * 0.45 * math.sin(a) + 2, hub)


def chain(L, x, y0, y1, light, dark):
    y = y0
    i = 0
    while y < y1:
        if i % 2 == 0:
            L.ring(x - 2, y, x + 2, y + 5, light)
        else:
            L.ring(x - 2, y + 1, x + 2, y + 6, dark)
        y += 5
        i += 1


def stal(L, cx, y_top, length, width, body, light, up=False):
    s = -1 if up else 1
    L.poly([(cx - width / 2, y_top), (cx + width / 2, y_top), (cx, y_top + s * length)], body)
    L.poly([(cx - width / 2, y_top), (cx, y_top + s * length), (cx - width * 0.15, y_top)], light)


def cloud(L, cx, cy, w, colour, highlight=None):
    h = w * 0.32
    L.ell(cx - w / 2, cy - h / 2, cx - w * 0.1, cy + h / 2, colour)
    L.ell(cx - w * 0.3, cy - h, cx + w * 0.2, cy + h / 2, colour)
    L.ell(cx, cy - h * 0.7, cx + w / 2, cy + h / 2, colour)
    L.rect(cx - w / 2, cy + h * 0.1, cx + w / 2, cy + h / 2, colour)
    if highlight:
        L.ell(cx - w * 0.26, cy - h * 0.9, cx + w * 0.1, cy - h * 0.1, highlight)


def stars(d, rng, count, w, h, ymax, colour, bright):
    for _ in range(count):
        x, y = rng.randrange(w), rng.randrange(ymax)
        a = rng.randint(120, 230)
        d.point((x, y), fill=alpha(colour, a))
        if rng.random() < 0.1:
            d.line([(x - 2, y), (x + 2, y)], fill=alpha(bright, 160))
            d.line([(x, y - 2), (x, y + 2)], fill=alpha(bright, 160))
            d.point((x, y), fill=bright)


def save_png(im, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, optimize=True)


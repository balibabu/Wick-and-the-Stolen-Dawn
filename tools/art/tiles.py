import math
import random

from PIL import Image, ImageDraw

from art.common import DARK, Layer, T, add_outline, alpha, blit, chain, gear, glow_img, hx, mix, pine, shard


PAL = {
    1: dict(base=hx("5A3E2B"), dark=hx("4A3223"), light=hx("6B4A33"), speck=hx("7A5A3A"), cap=hx("6A994E"), cap_light=hx("8DB96A"), cap_dark=hx("4F7A3A"), outline=hx("2A1B12"), side=hx("4F7A3A"), bottom=hx("3E2A1E")),
    2: dict(base=hx("3B2D5C"), dark=hx("2C2147"), light=hx("4D3C78"), speck=hx("5C4A8C"), cap=hx("4CC9F0"), cap_light=hx("A0E9FF"), cap_dark=hx("2F7FA8"), outline=hx("150F2B"), side=hx("2F7FA8"), bottom=hx("2C2147")),
    3: dict(base=hx("5C677D"), dark=hx("474F62"), light=hx("6E7A92"), speck=hx("7F8BA3"), cap=hx("F1FAEE"), cap_light=hx("FFFFFF"), cap_dark=hx("C9DBEA"), outline=hx("2B3140"), side=hx("C9DBEA"), bottom=hx("474F62")),
    4: dict(base=hx("2B2B2B"), dark=hx("1C1C1C"), light=hx("3D3D3D"), speck=hx("4A4A4A"), cap=hx("FF7B00"), cap_light=hx("FFD166"), cap_dark=hx("B35400"), outline=hx("0E0E0E"), side=hx("B35400"), bottom=hx("1C1C1C")),
    5: dict(base=hx("4A4E69"), dark=hx("35384D"), light=hx("5C607E"), speck=hx("6A6E8C"), cap=hx("E9C46A"), cap_light=hx("F7D99A"), cap_dark=hx("B8963F"), outline=hx("1C1E2E"), side=hx("B8963F"), bottom=hx("2E3145")),
}
CAP_H = {1: 7, 2: 3, 3: 8, 4: 3, 5: 2}


def tile_texture(world, rng):
    P = PAL[world]
    t = Layer(T, T, 1, wrap_y=True)
    t.rect(0, 0, T - 1, T - 1, P["base"])
    if world == 1:
        for _ in range(18):
            x, y = rng.randrange(T), rng.randrange(T)
            t.rect(x, y, x + rng.randint(1, 2), y + rng.randint(0, 1), P["dark"])
        for _ in range(14):
            t.px(rng.randrange(T), rng.randrange(T), P["light"])
        for _ in range(4):
            x, y = rng.randrange(T), rng.randrange(4, T - 2)
            t.line([(x, y), (x + 2, y + rng.choice([-1, 1])), (x + 5, y)], P["speck"])
    elif world == 2:
        for _ in range(7):
            x, y = rng.randrange(T), rng.randrange(T)
            t.poly([(x, y), (x + rng.randint(4, 10), y + rng.randint(-3, 3)), (x + rng.randint(1, 5), y + rng.randint(3, 8))], rng.choice([P["light"], P["dark"]]))
        for _ in range(1):
            x, y = rng.randrange(T), rng.randrange(T)
            pts = [(x, y)]
            for _ in range(4):
                x += rng.randint(3, 6)
                y += rng.randint(-3, 3)
                pts.append((x, y))
            t.line(pts, P["cap"])
            t.px(pts[0][0], pts[0][1], P["cap_light"])
            t.px(pts[2][0], pts[2][1], P["cap_light"])
        for _ in range(3):
            x, y = rng.randrange(T), rng.randrange(T)
            t.px(x, y, alpha(P["cap"], 140))
            t.px(x + 1, y + 1, alpha(P["cap"], 140))
    elif world == 3:
        for _ in range(7):
            x, y = rng.randrange(T), rng.randrange(T)
            t.poly([(x, y), (x + rng.randint(5, 11), y + rng.randint(-2, 2)), (x + rng.randint(2, 6), y + rng.randint(3, 7))], rng.choice([P["light"], P["dark"]]))
        for _ in range(3):
            x, y = rng.randrange(T), rng.randrange(T)
            t.line([(x, y), (x + 3, y + 2), (x + 5, y + 5)], P["dark"])
        for _ in range(8):
            t.px(rng.randrange(T), rng.randrange(T), P["speck"])
    elif world == 4:
        for _ in range(16):
            x, y = rng.randrange(T), rng.randrange(T)
            t.rect(x, y, x + rng.randint(1, 2), y + rng.randint(0, 1), rng.choice([P["dark"], P["light"]]))
        for _ in range(2):
            x, y = rng.randrange(T), rng.randrange(T)
            pts = [(x, y)]
            for _ in range(4):
                x += rng.randint(2, 5)
                y += rng.randint(-3, 3)
                pts.append((x, y))
            t.line(pts, P["dark"], 3)
            t.line(pts, P["cap"])
            t.px(pts[1][0], pts[1][1], P["cap_light"])
    else:
        for row in range(4):
            y0 = row * 8
            joints = [15, 31] if row % 2 == 0 else [7, 23]
            t.rect(0, y0, T - 1, y0, P["light"])
            t.rect(0, y0 + 6, T - 1, y0 + 7, P["dark"])
            for j in joints:
                t.rect(j, y0, j, y0 + 7, P["dark"])
            for j in joints:
                bx = j + 1
                tone = mix(P["base"], P["light"], rng.uniform(0.0, 0.22))
                t.rect(bx, y0 + 1, bx + 14, y0 + 5, tone)
                t.rect(bx, y0, bx + 14, y0, P["light"])
    return t.result()


def apply_exposure(im, world, mask):
    P = PAL[world]
    d = ImageDraw.Draw(im, "RGBA")
    ch = CAP_H[world]
    if world == 5:
        prof = [2] * T
    else:
        prof = [ch + round(1.4 * math.sin(2 * math.pi * 3 * x / T + 0.4)) + round(0.7 * math.sin(2 * math.pi * 7 * x / T + 2.0)) for x in range(T)]
    sprof = [3 + round(0.9 * math.sin(2 * math.pi * 5 * y / T + 1.0)) for y in range(T)]
    if mask & 1:
        for x in range(T):
            d.line([(x, 0), (x, prof[x] - 1)], fill=P["cap"])
            d.point((x, 1), fill=P["cap_light"])
            if prof[x] > 2:
                d.point((x, prof[x] - 1), fill=P["cap_dark"])
            if x % 6 == 2 and world != 5:
                d.point((x, prof[x]), fill=P["cap_dark"])
        if world == 5:
            d.line([(0, 2), (T - 1, 2)], fill=P["cap_dark"])
        if world == 1:
            for x in range(0, T, 4):
                if x % 8 == 0:
                    d.point((x, prof[x] + 1), fill=P["cap_dark"])
    if mask & 2:
        for y in range(T):
            d.line([(T - sprof[y], y), (T - 1, y)], fill=P["side"])
            d.point((T - sprof[y], y), fill=P["dark"])
    if mask & 8:
        for y in range(T):
            d.line([(0, y), (sprof[y] - 1, y)], fill=P["side"])
            d.point((sprof[y], y), fill=P["dark"])
    if mask & 4:
        for x in range(T):
            b = 3 + (1 if prof[x] > ch else 0)
            d.line([(x, T - b), (x, T - 1)], fill=P["bottom"])
            if x % 5 == 1:
                d.point((x, T - b - 1), fill=P["bottom"])
    if mask & 1:
        d.line([(0, 0), (T - 1, 0)], fill=P["outline"])
    if mask & 2:
        d.line([(T - 1, 0), (T - 1, T - 1)], fill=P["outline"])
    if mask & 4:
        d.line([(0, T - 1), (T - 1, T - 1)], fill=P["outline"])
    if mask & 8:
        d.line([(0, 0), (0, T - 1)], fill=P["outline"])


def platform_tile(world):
    P = PAL[world]
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    wood, wood_d, wood_l = hx("8B5A2B"), hx("6F4518"), hx("A66E3A")
    if world == 1:
        d.rectangle((0, 1, 31, 8), fill=wood)
        d.rectangle((0, 7, 31, 8), fill=wood_d)
        for x in range(3, 32, 7):
            d.point((x, 5), fill=wood_d)
            d.point((x + 1, 6), fill=wood_d)
        d.rectangle((0, 1, 31, 3), fill=P["cap"])
        d.rectangle((0, 1, 31, 1), fill=P["cap_light"])
        d.point((5, 4), fill=P["cap_dark"])
        d.point((19, 4), fill=P["cap_dark"])
    elif world == 2:
        d.rectangle((0, 1, 31, 8), fill=P["light"])
        d.rectangle((0, 5, 31, 8), fill=P["base"])
        d.rectangle((0, 7, 31, 8), fill=P["dark"])
        d.rectangle((0, 1, 31, 1), fill=P["cap_light"])
        d.rectangle((0, 2, 31, 2), fill=P["cap"])
        for x in (8, 22):
            d.point((x, 4), fill=P["cap"])
    elif world == 3:
        d.rectangle((0, 1, 31, 8), fill=wood)
        d.rectangle((0, 7, 31, 8), fill=wood_d)
        for x in range(4, 32, 8):
            d.point((x, 5), fill=wood_d)
        d.rectangle((0, 1, 31, 3), fill=P["cap"])
        d.rectangle((0, 1, 31, 1), fill=P["cap_light"])
        d.point((8, 4), fill=P["cap_dark"])
        d.point((24, 4), fill=P["cap_dark"])
    elif world == 4:
        d.rectangle((0, 1, 31, 8), fill=hx("3D3D3D"))
        d.rectangle((0, 1, 31, 1), fill=hx("7A7A7A"))
        d.rectangle((0, 8, 31, 8), fill=hx("1C1C1C"))
        for x in (5, 13, 21, 29):
            d.rectangle((x - 1, 3, x, 6), fill=P["cap"])
            d.point((x, 4), fill=P["cap_light"])
        for x in (1, 9, 17, 25):
            d.point((x, 3), fill=hx("8A8A8A"))
    else:
        d.rectangle((0, 1, 31, 8), fill=P["base"])
        d.rectangle((0, 7, 31, 8), fill=P["dark"])
        d.rectangle((0, 1, 31, 2), fill=P["cap"])
        d.rectangle((0, 1, 31, 1), fill=P["cap_light"])
        d.rectangle((0, 3, 31, 3), fill=P["cap_dark"])
        for x in range(0, 32, 16):
            d.line([(x, 4), (x, 6)], fill=P["dark"])
    d.rectangle((0, 0, 31, 0), fill=P["outline"])
    d.rectangle((0, 9, 31, 9), fill=P["outline"])
    return im


def ice_tile():
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, 31, 31), fill=hx("A8DADC"))
    d.rectangle((1, 1, 30, 1), fill=hx("E0F7F7"))
    d.rectangle((1, 1, 1, 30), fill=hx("E0F7F7"))
    d.rectangle((1, 30, 30, 30), fill=hx("7FB8BE"))
    d.rectangle((30, 1, 30, 30), fill=hx("7FB8BE"))
    for x0, y0, ln in ((5, 24, 9), (15, 26, 6), (22, 18, 8), (9, 9, 5)):
        d.line([(x0, y0), (x0 + ln, y0 - ln)], fill=hx("FFFFFF"))
        d.point((x0 + ln, y0 - ln), fill=hx("E0F7F7"))
    d.rectangle((0, 0, 31, 0), fill=hx("4F8A90"))
    d.rectangle((0, 31, 31, 31), fill=hx("4F8A90"))
    d.rectangle((0, 0, 0, 31), fill=hx("4F8A90"))
    d.rectangle((31, 0, 31, 31), fill=hx("4F8A90"))
    return im


def conveyor_tile(world, direction):
    P = PAL[world]
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, 31, 31), fill=hx("2E2E2E"))
    d.rectangle((0, 1, 31, 9), fill=hx("5A5A5A"))
    d.rectangle((0, 1, 31, 1), fill=hx("7A7A7A"))
    d.rectangle((0, 9, 31, 9), fill=hx("1C1C1C"))
    for x in (5, 15, 25):
        if direction < 0:
            d.line([(x + 4, 3), (x, 5), (x + 4, 7)], fill=hx("E9C46A"))
        else:
            d.line([(x - 4, 3), (x, 5), (x - 4, 7)], fill=hx("E9C46A"))
    for x in (3, 13, 23):
        d.ellipse((x, 14, x + 6, 20), fill=hx("444444"))
        d.ellipse((x + 1, 15, x + 5, 19), fill=hx("666666"))
        d.point((x + 2, 16), fill=hx("8A8A8A"))
    d.rectangle((0, 22, 31, 31), fill=hx("232323"))
    d.rectangle((0, 22, 31, 22), fill=P["cap_dark"])
    d.rectangle((0, 23, 31, 23), fill=P["cap"])
    d.rectangle((0, 0, 31, 0), fill=P["outline"])
    d.rectangle((0, 31, 31, 31), fill=P["outline"])
    d.rectangle((0, 0, 0, 31), fill=P["outline"])
    d.rectangle((31, 0, 31, 31), fill=P["outline"])
    return im


def crumble_tile(world):
    P = PAL[world]
    rng = random.Random(77 + world)
    tex = tile_texture(world, rng)
    d = ImageDraw.Draw(tex, "RGBA")
    d.rectangle((0, 0, 31, 31), fill=alpha(mix(P["base"], (255, 255, 255, 255), 0.3), 150))
    d.rectangle((0, 0, 31, 2), fill=alpha(P["cap"], 160))
    for pts in ([(3, 0), (6, 5), (4, 10), (9, 14), (7, 20), (12, 26), (10, 31)], [(31, 8), (24, 12), (22, 18), (16, 22), (18, 28)], [(14, 0), (17, 6), (15, 12), (20, 15)], [(0, 22), (5, 24), (8, 30)]):
        d.line(pts, fill=P["outline"])
        d.line([(x + 1, y) for x, y in pts], fill=alpha((255, 255, 255, 255), 60))
    e = ImageDraw.Draw(tex)
    for pts in ([(0, 0), (4, 0), (0, 4)], [(31, 0), (27, 0), (31, 3)], [(0, 31), (4, 31), (0, 28)], [(31, 31), (27, 31), (31, 28)], [(15, 0), (18, 0), (16, 3)], [(13, 31), (17, 31), (15, 28)]):
        e.polygon(pts, fill=(0, 0, 0, 0))
    return tex


def vanish_tile(world):
    P = PAL[world]
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((2, 2, 29, 29), fill=alpha(P["base"], 120))
    d.rectangle((2, 2, 29, 7), fill=alpha(P["light"], 90))
    d.line([(6, 26), (26, 6)], fill=alpha(P["cap"], 70))
    for x in range(1, 32, 6):
        d.line([(x, 1), (x + 3, 1)], fill=P["cap"])
        d.line([(x, 30), (x + 3, 30)], fill=P["cap"])
    for y in range(1, 32, 6):
        d.line([(1, y), (1, y + 3)], fill=P["cap"])
        d.line([(30, y), (30, y + 3)], fill=P["cap"])
    for x, y in ((1, 1), (30, 1), (1, 30), (30, 30)):
        d.point((x, y), fill=P["cap_light"])
    d.point((16, 16), fill=P["cap_light"])
    d.point((15, 15), fill=alpha(P["cap_light"], 150))
    d.point((17, 17), fill=alpha(P["cap_light"], 150))
    return im


def lava_tile():
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, 31, 31), fill=hx("F77F00"))
    for x, y, r in ((6, 12, 4), (21, 7, 3), (12, 23, 5), (27, 21, 3), (3, 28, 2), (17, 29, 2)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=hx("FFB703"))
    for x, y, r in ((16, 14, 4), (29, 29, 3), (2, 5, 3), (24, 14, 2)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=hx("D62828"))
    for x, y in ((8, 11), (13, 25), (22, 8), (26, 22), (5, 4)):
        d.point((x, y), fill=hx("FFE066"))
    d.rectangle((0, 0, 31, 2), fill=hx("FFB703"))
    for x in range(1, 32, 6):
        d.line([(x, 1), (x + 2, 1)], fill=hx("FFE066"))
    return im


def water_tile(world):
    icy = world == 3
    base = hx("A8DADC") if icy else hx("1D7FA6")
    hi = hx("DFF6F8") if icy else hx("7FD4F0")
    mid = hx("7FC4C8") if icy else hx("2A9DC4")
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((0, 0, 31, 31), fill=base)
    for x, y, w in ((3, 8, 6), (18, 6, 5), (10, 15, 7), (24, 17, 4), (5, 24, 5), (20, 27, 6)):
        d.line([(x, y), (x + w, y)], fill=mid)
    for x, y in ((4, 7), (12, 14), (21, 26), (25, 16)):
        d.point((x, y), fill=hx("FFFFFF"))
    d.rectangle((0, 0, 31, 2), fill=mid)
    for x in range(2, 32, 8):
        d.line([(x, 1), (x + 3, 1)], fill=hi)
    return im


def D():
    im = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im, "RGBA")


def blades(d, items, colour, light):
    for x, h, lean in items:
        d.line([(16, 31), (x, 31 - h)], fill=colour)
        d.point((x, 31 - h), fill=light)


def mushroom(im, cx, base_y, h, cap, cap_light, stem, glow_colour):
    g = glow_img(12, glow_colour, 4, 80)
    blit(im, g, cx - 12, base_y - h - 6)
    part = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    d = ImageDraw.Draw(part, "RGBA")
    d.rectangle((cx - 1, base_y - h + 2, cx + 1, base_y), fill=stem)
    d.ellipse((cx - 5, base_y - h - 2, cx + 5, base_y - h + 4), fill=cap)
    d.ellipse((cx - 3, base_y - h - 1, cx + 2, base_y - h + 1), fill=cap_light)
    d.point((cx + 3, base_y - h + 1), fill=(255, 255, 255, 180))
    part = add_outline(part, DARK)
    im.alpha_composite(part)
    return im


def decor_w1():
    out = []
    im, d = D()
    blades(d, [(9, 8, 0), (12, 12, 0), (15, 15, 0), (18, 13, 0), (21, 10, 0), (23, 7, 0)], hx("4F7A3A"), hx("8DB96A"))
    out.append(im)
    im, d = D()
    d.line([(16, 31), (16, 19)], fill=hx("4F7A3A"))
    d.line([(16, 26), (12, 23)], fill=hx("4F7A3A"))
    d.point((12, 23), fill=hx("6A994E"))
    d.line([(16, 28), (20, 25)], fill=hx("4F7A3A"))
    d.point((20, 25), fill=hx("6A994E"))
    bloom = Image.new("RGBA", (T, T), (0, 0, 0, 0))
    bd = ImageDraw.Draw(bloom, "RGBA")
    for p in ((-3, 0), (3, 0), (0, -3), (0, 3), (-2, -2), (2, -2), (-2, 2), (2, 2)):
        bd.point((16 + p[0], 17 + p[1]), fill=hx("FFD166"))
    bd.rectangle((15, 16, 17, 18), fill=hx("FFD166"))
    bd.point((16, 17), fill=hx("F4A261"))
    im.alpha_composite(add_outline(bloom, DARK))
    out.append(im)
    im, d = D()
    d.ellipse((6, 20, 17, 31), fill=hx("3F7D4A"))
    d.ellipse((13, 18, 24, 31), fill=hx("3F7D4A"))
    d.ellipse((10, 14, 20, 25), fill=hx("3F7D4A"))
    d.ellipse((8, 21, 14, 26), fill=hx("6A994E"))
    d.ellipse((15, 19, 21, 25), fill=hx("6A994E"))
    d.ellipse((11, 15, 17, 20), fill=hx("6A994E"))
    d.point((12, 16), fill=hx("8DB96A"))
    out.append(add_outline(im, DARK))
    im, d = D()
    d.rectangle((9, 22, 23, 31), fill=hx("8B5A2B"))
    d.rectangle((9, 22, 10, 31), fill=hx("A66E3A"))
    d.rectangle((22, 22, 23, 31), fill=hx("6F4518"))
    d.rectangle((11, 27, 12, 31), fill=hx("6F4518"))
    d.ellipse((9, 19, 23, 26), fill=hx("A66E3A"))
    d.ellipse((12, 21, 20, 24), outline=hx("8B5A2B"))
    d.ellipse((15, 22, 17, 23), fill=hx("8B5A2B"))
    d.rectangle((13, 20, 15, 20), fill=hx("C79052"))
    d.rectangle((6, 28, 9, 31), fill=hx("8B5A2B"))
    out.append(add_outline(im, DARK))
    im, d = D()
    d.line([(16, 31), (16, 5)], fill=hx("4F7A3A"))
    for y in range(8, 28, 4):
        d.line([(16, y), (11, y - 2)], fill=hx("6A994E"))
        d.point((11, y - 2), fill=hx("8DB96A"))
        d.line([(16, y + 2), (21, y)], fill=hx("6A994E"))
        d.point((21, y), fill=hx("8DB96A"))
    d.point((16, 5), fill=hx("8DB96A"))
    out.append(im)
    im, d = D()
    pts = [(16 + round(2 * math.sin(y / 3.5)), y) for y in range(0, 27)]
    d.line(pts, fill=hx("4F7A3A"))
    for y in (6, 13, 20, 25):
        d.rectangle((14 + round(2 * math.sin(y / 3.5)), y, 15 + round(2 * math.sin(y / 3.5)), y + 1), fill=hx("6A994E"))
        d.rectangle((17 + round(2 * math.sin((y + 3) / 3.5)), y + 3, 18 + round(2 * math.sin((y + 3) / 3.5)), y + 4), fill=hx("6A994E"))
    d.point((16, 26), fill=hx("8DB96A"))
    out.append(im)
    im, d = D()
    out.append(mushroom(im, 16, 31, 9, hx("63D8C0"), hx("A0F0DC"), hx("E0E7D6"), hx("63D8C0")))
    im, d = D()
    d.ellipse((7, 23, 25, 31), fill=hx("5A5A6A"))
    d.ellipse((10, 20, 22, 27), fill=hx("5A5A6A"))
    d.ellipse((11, 21, 18, 24), fill=hx("7A7A8A"))
    d.rectangle((9, 22, 15, 23), fill=hx("6A994E"))
    d.point((19, 24), fill=hx("7A7A8A"))
    out.append(add_outline(im, DARK))
    return out


def decor_w2():
    out = []
    cy, cl, cd = hx("4CC9F0"), hx("A0E9FF"), hx("2F7FA8")
    rock, rock_l, rock_d = hx("4D3C78"), hx("5C4A8C"), hx("3B2D5C")
    im, d = D()
    blit(im, glow_img(10, cy, 4, 70), 6, 20)
    for x, y, c in ((11, 29, cy), (14, 30, cl), (17, 28, cy), (20, 30, cy), (22, 29, cl), (15, 27, cd)):
        d.point((x, y), fill=c)
    out.append(im)
    im, d = D()
    blit(im, glow_img(14, cy, 4, 70), 2, 16)
    L = Layer(T, T, 1)
    shard(L, 13, 31, 13, 7, 0.1, cy, cl, cd)
    shard(L, 20, 31, 8, 5, -0.15, cy, cl, cd)
    part = add_outline(L.result(), hx("150F2B"))
    im.alpha_composite(part)
    out.append(im)
    im, d = D()
    d.polygon([(6, 31), (9, 24), (16, 22), (24, 25), (26, 31)], fill=rock)
    d.polygon([(9, 24), (16, 22), (24, 25), (17, 26)], fill=rock_l)
    d.polygon([(6, 31), (9, 29), (24, 30), (26, 31)], fill=rock_d)
    d.point((14, 28), fill=cy)
    out.append(add_outline(im, hx("150F2B")))
    im, d = D()
    out.append(mushroom(im, 16, 31, 8, hx("9B5DE5"), hx("C8A2FF"), hx("D8D2E8"), cy))
    im, d = D()
    blit(im, glow_img(12, cy, 4, 60), 4, 6)
    d.polygon([(10, 31), (13, 12), (16, 4), (19, 12), (22, 31)], fill=rock)
    d.polygon([(13, 12), (16, 4), (16, 31), (10, 31)], fill=rock_l)
    d.polygon([(16, 4), (19, 12), (22, 31), (16, 31)], fill=rock_d)
    d.point((16, 4), fill=cl)
    d.point((16, 5), fill=cy)
    out.append(add_outline(im, hx("150F2B")))
    im, d = D()
    d.polygon([(9, 0), (23, 0), (16, 22)], fill=rock)
    d.polygon([(9, 0), (16, 22), (13, 0)], fill=rock_l)
    d.polygon([(16, 22), (23, 0), (19, 0)], fill=rock_d)
    d.rectangle((15, 22, 16, 23), fill=cl)
    out.append(add_outline(im, hx("150F2B")))
    im, d = D()
    blit(im, glow_img(18, cy, 4, 80), -2, 10)
    L = Layer(T, T, 1)
    shard(L, 11, 31, 16, 7, 0.2, cy, cl, cd)
    shard(L, 19, 31, 22, 9, 0.05, cy, cl, cd)
    shard(L, 25, 31, 12, 6, -0.2, cy, cl, cd)
    shard(L, 15, 31, 9, 5, -0.1, cd, cy, cd)
    im.alpha_composite(add_outline(L.result(), hx("150F2B")))
    out.append(im)
    im, d = D()
    for cx, h in ((10, 6), (16, 9), (22, 5)):
        mushroom(im, cx, 31, h, cy, cl, hx("D8D2E8"), cy)
    out.append(im)
    return out


def decor_w3():
    out = []
    ice, ice_l, ice_d, ice_o = hx("A8DADC"), hx("E0F7F7"), hx("7FB8BE"), hx("4F8A90")
    rock, rock_l, rock_d = hx("5C677D"), hx("6E7A92"), hx("474F62")
    snow, snow_s = hx("F1FAEE"), hx("D7E6F0")
    im, d = D()
    d.ellipse((9, 27, 23, 31), fill=snow)
    d.arc((9, 27, 23, 31), 0, 180, fill=snow_s)
    blades(d, [(11, 9, 0), (14, 12, 0), (18, 10, 0), (21, 7, 0)], hx("B9A47A"), hx("E2D3A8"))
    out.append(im)
    im, d = D()
    d.ellipse((8, 22, 24, 31), fill=snow)
    d.ellipse((10, 23, 15, 26), fill=hx("FFFFFF"))
    d.arc((8, 22, 24, 31), 20, 160, fill=snow_s)
    out.append(add_outline(im, hx("7F98B0")))
    im, d = D()
    d.polygon([(6, 31), (9, 24), (16, 22), (24, 25), (26, 31)], fill=rock)
    d.polygon([(9, 24), (16, 22), (24, 25), (17, 26)], fill=rock_l)
    d.polygon([(6, 31), (9, 29), (24, 30), (26, 31)], fill=rock_d)
    d.polygon([(9, 24), (16, 22), (24, 25), (20, 24), (16, 25), (12, 24)], fill=snow)
    out.append(add_outline(im, hx("2B3140")))
    im, d = D()
    L = Layer(T, T, 1)
    shard(L, 16, 31, 14, 8, 0.0, ice, ice_l, ice_d)
    im.alpha_composite(add_outline(L.result(), ice_o))
    out.append(im)
    im, d = D()
    L = Layer(T, T, 1)
    pine(L, 16, 31, 26, hx("2F5D62"), snow)
    im.alpha_composite(add_outline(L.result(), hx("1C2F33")))
    out.append(im)
    im, d = D()
    for x0, x1, ln in ((9, 13, 14), (15, 19, 22), (21, 25, 10)):
        d.polygon([(x0, 0), (x1, 0), ((x0 + x1) // 2, ln)], fill=ice)
        d.line([(x0 + 1, 1), ((x0 + x1) // 2, ln - 1)], fill=ice_l)
        d.line([((x0 + x1) // 2, ln), (x1 - 1, 3)], fill=ice_d)
    out.append(add_outline(im, ice_o))
    im, d = D()
    d.ellipse((4, 24, 28, 33), fill=snow)
    d.ellipse((9, 19, 22, 28), fill=snow)
    d.arc((9, 19, 22, 28), 20, 160, fill=snow_s)
    d.arc((4, 24, 28, 33), 10, 170, fill=snow_s)
    out.append(im)
    im, d = D()
    L = Layer(T, T, 1)
    shard(L, 11, 31, 12, 6, 0.25, ice, ice_l, ice_d)
    shard(L, 17, 31, 18, 8, 0.0, ice, ice_l, ice_d)
    shard(L, 23, 31, 10, 5, -0.3, ice, ice_l, ice_d)
    d.rectangle((7, 29, 26, 31), fill=snow)
    im.alpha_composite(add_outline(L.result(), ice_o))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((7, 29, 26, 31), fill=snow)
    out.append(im)
    return out


def decor_w4():
    out = []
    iron, iron_l, iron_d, o = hx("5C5C5C"), hx("8A8A8A"), hx("3D3D3D"), hx("0E0E0E")
    glow, glow_l = hx("FF7B00"), hx("FFD166")
    im, d = D()
    d.ellipse((8, 27, 24, 32), fill=hx("3D3D3D"))
    d.ellipse((12, 25, 20, 29), fill=hx("4A4A4A"))
    blit(im, glow_img(12, glow, 3, 70), 4, 16)
    for x, y, c in ((11, 27, glow), (15, 25, glow_l), (19, 27, glow), (13, 29, glow_l), (21, 29, glow)):
        d.point((x, y), fill=c)
    out.append(im)
    im, d = D()
    blit(im, glow_img(14, glow, 4, 90), 2, 14)
    d.polygon([(16, 14), (21, 22), (20, 28), (12, 28), (11, 22)], fill=glow)
    d.polygon([(16, 17), (19, 23), (18, 27), (14, 27), (13, 23)], fill=glow_l)
    d.rectangle((14, 24, 17, 27), fill=hx("FFF3B0"))
    out.append(add_outline(im, o))
    im, d = D()
    d.polygon([(6, 31), (9, 24), (16, 22), (24, 25), (26, 31)], fill=hx("3D3D3D"))
    d.polygon([(9, 24), (16, 22), (24, 25), (17, 26)], fill=hx("4A4A4A"))
    d.polygon([(6, 31), (9, 29), (24, 30), (26, 31)], fill=hx("1C1C1C"))
    blit(im, glow_img(10, glow, 3, 60), 6, 14)
    d.line([(11, 26), (14, 28), (13, 31)], fill=glow)
    d.point((14, 28), fill=glow_l)
    out.append(add_outline(im, o))
    im, d = D()
    L = Layer(T, T, 1)
    gear(L, 16, 24, 6, 8, iron, iron_l, hx("2E2E2E"))
    im.alpha_composite(add_outline(L.result(), o))
    out.append(im)
    im, d = D()
    d.rectangle((13, 22, 19, 31), fill=iron_d)
    d.rectangle((11, 28, 21, 31), fill=iron_d)
    L = Layer(T, T, 1)
    gear(L, 16, 14, 10, 10, iron, iron_l, iron_d)
    im.alpha_composite(add_outline(L.result(), o))
    d = ImageDraw.Draw(im, "RGBA")
    d.rectangle((14, 23, 18, 29), fill=iron_d)
    d.rectangle((11, 29, 21, 31), fill=iron_d)
    d.point((15, 14), fill=glow)
    out.append(im)
    im, d = D()
    chain_pts = []
    L = Layer(T, T, 1)
    chain(L, 16, 0, 27, iron_l, iron)
    L.ell(13, 25, 19, 29, iron)
    L.ell(15, 26, 17, 28, (0, 0, 0, 0))
    im.alpha_composite(add_outline(L.result(), o))
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse((15, 26, 17, 28), fill=(0, 0, 0, 0))
    out.append(im)
    im, d = D()
    d.polygon([(6, 19), (24, 19), (24, 23), (21, 24), (21, 26), (23, 29), (9, 29), (11, 26), (11, 24), (6, 22)], fill=iron_d)
    d.rectangle((6, 19, 24, 20), fill=iron_l)
    d.rectangle((9, 29, 23, 31), fill=hx("2E2E2E"))
    d.rectangle((8, 31, 24, 31), fill=iron_l)
    out.append(add_outline(im, o))
    im, d = D()
    d.rectangle((13, 8, 19, 31), fill=iron_d)
    d.rectangle((13, 8, 14, 31), fill=iron)
    d.rectangle((11, 14, 21, 16), fill=iron)
    d.rectangle((11, 24, 21, 26), fill=iron)
    L = Layer(T, T, 1)
    gear(L, 16, 5, 5, 6, iron_l, hx("A8A8A8"), iron_d)
    im.alpha_composite(L.result())
    blit(im, glow_img(8, glow, 3, 80), 8, 12)
    d = ImageDraw.Draw(im, "RGBA")
    d.point((12, 15), fill=glow_l)
    d.point((19, 25), fill=glow)
    out.append(add_outline(im, o))
    return out


def decor_w5():
    out = []
    stone, stone_l, stone_d, o = hx("4A4E69"), hx("5C607E"), hx("35384D"), hx("1C1E2E")
    gold, gold_l, gold_d = hx("E9C46A"), hx("F7D99A"), hx("B8963F")
    im, d = D()
    blades(d, [(10, 8, 0), (13, 13, 0), (16, 16, 0), (19, 12, 0), (22, 9, 0)], stone, stone_l)
    d.point((13, 18), fill=gold)
    d.point((19, 20), fill=gold)
    out.append(im)
    im, d = D()
    d.ellipse((11, 19, 21, 28), fill=hx("E0DDD5"))
    d.rectangle((13, 27, 19, 31), fill=hx("E0DDD5"))
    d.rectangle((14, 29, 14, 31), fill=stone_d)
    d.rectangle((16, 29, 16, 31), fill=stone_d)
    d.rectangle((18, 29, 18, 31), fill=stone_d)
    d.rectangle((13, 22, 15, 25), fill=o)
    d.rectangle((17, 22, 19, 25), fill=o)
    d.point((16, 26), fill=stone_d)
    d.arc((11, 19, 21, 28), 180, 270, fill=hx("FFFFFF"))
    out.append(add_outline(im, o))
    im, d = D()
    d.ellipse((6, 20, 17, 31), fill=stone_d)
    d.ellipse((13, 18, 24, 31), fill=stone_d)
    d.ellipse((10, 14, 20, 25), fill=stone_d)
    d.ellipse((8, 21, 14, 26), fill=stone)
    d.ellipse((15, 19, 21, 25), fill=stone)
    d.ellipse((11, 15, 17, 20), fill=stone)
    d.point((12, 16), fill=stone_l)
    out.append(add_outline(im, o))
    im, d = D()
    d.polygon([(12, 18), (20, 18), (22, 22), (21, 29), (11, 29), (10, 22)], fill=gold)
    d.polygon([(12, 18), (14, 18), (13, 29), (11, 29), (10, 22)], fill=gold_l)
    d.rectangle((13, 17, 19, 18), fill=gold_d)
    d.rectangle((10, 29, 22, 31), fill=gold_d)
    out.append(add_outline(im, o))
    im, d = D()
    d.rectangle((14, 9, 18, 31), fill=stone)
    d.rectangle((14, 9, 14, 31), fill=stone_l)
    d.rectangle((18, 9, 18, 31), fill=stone_d)
    d.rectangle((11, 28, 21, 31), fill=stone)
    d.rectangle((11, 28, 21, 28), fill=gold)
    d.rectangle((12, 8, 20, 9), fill=gold)
    d.rectangle((13, 9, 19, 9), fill=gold_l)
    d.rectangle((15, 3, 17, 7), fill=hx("E0DDD5"))
    blit(im, glow_img(10, hx("FFD166"), 4, 90), 6, -4)
    d = ImageDraw.Draw(im, "RGBA")
    d.polygon([(16, 0), (18, 3), (16, 5), (14, 3)], fill=hx("FFD166"))
    d.point((16, 2), fill=hx("FFF6C2"))
    out.append(add_outline(im, o))
    im, d = D()
    d.rectangle((8, 0, 24, 1), fill=gold_d)
    d.rectangle((8, 0, 24, 0), fill=gold)
    d.point((8, 1), fill=gold_l)
    d.point((24, 1), fill=gold_l)
    d.polygon([(11, 2), (21, 2), (21, 18), (19, 15), (17, 21), (15, 16), (13, 23), (11, 19)], fill=hx("7A1F3D"))
    d.polygon([(17, 2), (21, 2), (21, 18), (19, 15), (17, 21)], fill=hx("5A1630"))
    d.rectangle((14, 8, 16, 10), fill=gold)
    d.point((15, 9), fill=gold_l)
    out.append(add_outline(im, o))
    im, d = D()
    d.polygon([(12, 12), (14, 8), (16, 13), (18, 9), (20, 14), (20, 31), (12, 31)], fill=stone)
    d.rectangle((13, 14, 13, 28), fill=stone_l)
    d.rectangle((16, 15, 16, 28), fill=stone_d)
    d.rectangle((19, 16, 19, 28), fill=stone_d)
    d.rectangle((10, 28, 22, 31), fill=stone)
    d.rectangle((10, 28, 22, 28), fill=gold)
    out.append(add_outline(im, o))
    im, d = D()
    d.rectangle((15, 17, 17, 31), fill=stone)
    d.rectangle((11, 29, 21, 31), fill=stone)
    d.rectangle((11, 29, 21, 29), fill=gold)
    d.line([(10, 16), (22, 16)], fill=gold_d)
    d.line([(10, 16), (10, 18)], fill=gold_d)
    d.line([(22, 16), (22, 18)], fill=gold_d)
    blit(im, glow_img(14, hx("FFD166"), 4, 90), 2, 0)
    for cx, cy in ((10, 12), (16, 10), (22, 12)):
        d.rectangle((cx - 1, cy + 1, cx + 1, cy + 4), fill=hx("E0DDD5"))
        d = ImageDraw.Draw(im, "RGBA")
        d.polygon([(cx, cy - 4), (cx + 2, cy - 1), (cx, cy + 1), (cx - 2, cy - 1)], fill=hx("FFD166"))
        d.point((cx, cy - 2), fill=hx("FFF6C2"))
        d = ImageDraw.Draw(im, "RGBA")
    out.append(add_outline(im, o))
    return out


DECOR = {1: decor_w1, 2: decor_w2, 3: decor_w3, 4: decor_w4, 5: decor_w5}


def tileset(world):
    rng = random.Random(1000 + world)
    sheet = Image.new("RGBA", (4 * T, 8 * T), (0, 0, 0, 0))
    tex = tile_texture(world, rng)
    for mask in range(16):
        t = tex.copy()
        apply_exposure(t, world, mask)
        sheet.paste(t, ((mask % 4) * T, (mask // 4) * T))
    sheet.alpha_composite(platform_tile(world), (0, 4 * T))
    sheet.alpha_composite(ice_tile(), (T, 4 * T))
    sheet.alpha_composite(conveyor_tile(world, -1), (2 * T, 4 * T))
    sheet.alpha_composite(conveyor_tile(world, 1), (3 * T, 4 * T))
    sheet.alpha_composite(crumble_tile(world), (0, 5 * T))
    sheet.alpha_composite(vanish_tile(world), (T, 5 * T))
    sheet.alpha_composite(lava_tile(), (2 * T, 5 * T))
    sheet.alpha_composite(water_tile(world), (3 * T, 5 * T))
    for i, img in enumerate(DECOR[world]()):
        sheet.alpha_composite(img, ((i % 4) * T, (6 + i // 4) * T))
    return sheet


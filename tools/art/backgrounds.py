import os
import math
import random

from PIL import Image, ImageDraw

from art.common import ASSETS, H, LH, LW, Layer, W, alpha, chain, cloud, gear, glow_img, gradient_image, hx, pine, ridge, ridge_poly, save_png, shard, stal, stars


def sky_w1():
    return gradient_image(LW, LH, [(0.0, hx("1B2A49")), (0.4, hx("3D3C6E")), (0.62, hx("8E4F78")), (0.78, hx("D9705A")), (0.9, hx("F4A261")), (1.0, hx("F4A261"))], 30).resize((W, H), Image.NEAREST)


def w1_far(rng):
    L = Layer(LW, LH, 2)
    ridge_poly(L, 118, [(9, 2, 0.3), (5, 5, 1.7), (2, 11, 0.9)], hx("3A4A74"))
    wv = [(8, 3, 1.1), (4, 7, 2.4), (2, 13, 0.2)]
    ridge_poly(L, 138, wv, hx("2D3A5A"))
    for x in range(5, LW, 9):
        y = ridge(x, 138, wv)
        L.ell(x - 2, y - 6, x + 2, y - 1, hx("2D3A5A"))
    L.rect(0, 150, LW - 1, LH - 1, hx("2D3A5A"))
    return L.result()


def w1_mid(rng):
    L = Layer(LW, LH, 2)
    tree = hx("1F4D3A")
    hi = hx("27614A")
    sh = hx("173C30")
    trunk = hx("2E2A38")
    for cx, cy, r in ((22, 96, 17), (96, 82, 22), (170, 100, 16), (248, 78, 24), (305, 98, 15)):
        L.rect(cx - 2, cy, cx + 2, 152, trunk)
        L.line([(cx, cy + 20), (cx + 10, cy + 12)], trunk, 2)
        L.line([(cx, cy + 26), (cx - 9, cy + 18)], trunk, 2)
        for ox, oy, rr in ((-r * 0.7, 0, r * 0.75), (r * 0.7, 2, r * 0.75), (0, -r * 0.6, r * 0.85), (0, 2, r), (-r * 0.35, -r * 0.4, r * 0.7), (r * 0.4, -r * 0.35, r * 0.7)):
            L.ell(cx + ox - rr, cy + oy - rr, cx + ox + rr, cy + oy + rr, tree)
        for ox, oy, rr in ((-r * 0.4, -r * 0.35, r * 0.45), (-r * 0.1, -r * 0.6, r * 0.4), (r * 0.45, -r * 0.2, r * 0.35)):
            L.ell(cx + ox - rr, cy + oy - rr, cx + ox + rr, cy + oy + rr, hi)
        L.ell(cx - r * 0.5, cy + r * 0.45, cx + r * 0.9, cy + r * 1.05, sh)
    L.rect(0, 150, LW - 1, LH - 1, hx("1A2E2A"))
    L.rect(0, 160, LW - 1, LH - 1, hx("152724"))
    L.rect(0, 170, LW - 1, LH - 1, hx("0F1E1C"))
    return L.result()


def w1_near(rng):
    L = Layer(LW, LH, 2)
    fern = hx("102E25")
    tip = hx("1E4D3A")
    for bx in (14, 70, 128, 185, 240, 296):
        for i in range(7):
            a = -1.1 + i * 0.37
            ln = 24 + (i % 3) * 5
            x0, y0 = bx, 182
            x1, y1 = bx + math.sin(a) * ln, y0 - math.cos(a) * ln
            xm, ym = (x0 + x1) / 2, (y0 + y1) / 2 - 4
            L.line([(x0, y0), (xm, ym), (x1, y1)], fern, 2)
            L.px(x1, y1, tip)
            L.px(xm + 2, ym, tip)
    for cx, h in ((44, 9), (104, 7), (160, 10), (218, 8), (270, 9)):
        L.paste(glow_img(14, hx("63D8C0"), 4, 80), cx - 14, 180 - h - 8)
        L.rect(cx - 1, 180 - h + 2, cx + 1, 181, hx("D8E2D0"))
        L.ell(cx - 5, 180 - h - 2, cx + 5, 180 - h + 4, hx("63D8C0"))
        L.ell(cx - 3, 180 - h - 1, cx + 2, 180 - h + 1, hx("A0F0DC"))
        L.ring(cx - 5, 180 - h - 2, cx + 5, 180 - h + 4, hx("0D2A24"))
    L.rect(0, 164, LW - 1, LH - 1, hx("0D1F1B"))
    L.rect(0, 172, LW - 1, LH - 1, hx("091714"))
    return L.result()


def sky_w2():
    return gradient_image(LW, LH, [(0.0, hx("09081A")), (0.55, hx("0D0B1E")), (1.0, hx("16123A"))], 16).resize((W, H), Image.NEAREST)


def w2_far(rng):
    L = Layer(LW, LH, 2)
    body, light = hx("191438"), hx("231D4C")
    for cx, ln, wd in ((20, 46, 14), (58, 30, 10), (97, 62, 18), (140, 36, 12), (181, 54, 16), (224, 28, 9), (263, 66, 20), (302, 40, 13)):
        stal(L, cx, 0, ln, wd, body, light)
    wv = [(6, 3, 0.5), (4, 7, 2.0), (2, 13, 1.1)]
    ridge_poly(L, 160, wv, body)
    for cx, ln, wd in ((36, 22, 12), (120, 30, 16), (205, 18, 10), (285, 26, 14)):
        stal(L, cx, ridge(cx, 160, wv) + 2, ln, wd, body, light, up=True)
    for _ in range(10):
        x, y = rng.randrange(LW), rng.randrange(60, 170)
        L.px(x, y, alpha(hx("4CC9F0"), 110))
    return L.result()


def w2_mid(rng):
    L = Layer(LW, LH, 2)
    rock, rock_l = hx("241E45"), hx("30285A")
    cy, cl, cd = hx("4CC9F0"), hx("A0E9FF"), hx("2F7FA8")
    L.paste(glow_img(40, cy, 4, 50), 20, 95)
    L.paste(glow_img(46, cy, 4, 55), 120, 85)
    L.paste(glow_img(38, cy, 4, 50), 230, 100)
    wv = [(5, 2, 0.8), (3, 9, 1.9)]
    ridge_poly(L, 148, wv, rock)
    for x in range(0, LW, 23):
        y = ridge(x, 148, wv)
        L.line([(x, y), (x + 10, y)], rock_l)
    for cx, s in ((44, 1.0), (150, 1.25), (250, 0.9)):
        base = ridge(cx, 148, wv) + 2
        shard(L, cx, base, 34 * s, 13 * s, 0.15, cy, cl, cd)
        shard(L, cx - 14 * s, base, 20 * s, 9 * s, 0.35, cy, cl, cd)
        shard(L, cx + 16 * s, base, 24 * s, 10 * s, -0.2, cy, cl, cd)
        shard(L, cx + 5 * s, base, 14 * s, 7 * s, -0.4, cd, cy, cd)
    L.rect(0, 150, LW - 1, LH - 1, hx("1C1738"))
    L.rect(0, 162, LW - 1, LH - 1, hx("140F2C"))
    L.rect(0, 170, LW - 1, LH - 1, hx("0D0A20"))
    return L.result()


def w2_near(rng):
    L = Layer(LW, LH, 2)
    rock, light = hx("0F0C22"), hx("1A1538")
    for cx, ln, wd in ((10, 22, 16), (48, 12, 9), (90, 30, 20), (150, 16, 12), (198, 26, 18), (250, 10, 8), (290, 28, 19)):
        stal(L, cx, 0, ln, wd, rock, light)
    L.rect(0, 0, LW - 1, 8, rock)
    for x in (60, 175, 262):
        L.line([(x, 20), (x, 44)], alpha(hx("A0E9FF"), 120))
        L.line([(x, 50), (x, 78)], alpha(hx("A0E9FF"), 90))
        L.px(x, 80, hx("A0E9FF"))
    wv = [(4, 4, 0.3), (3, 11, 2.2)]
    ridge_poly(L, 162, wv, rock)
    for cx in (30, 120, 210, 300):
        stal(L, cx, ridge(cx, 162, wv) + 2, 14, 10, rock, light, up=True)
    L.rect(0, 166, LW - 1, LH - 1, hx("070614"))
    return L.result()


def sky_w3():
    return gradient_image(LW, LH, [(0.0, hx("BDE0FE")), (1.0, hx("FFFFFF"))], 16).resize((W, H), Image.NEAREST)


def snowcap(L, px, py, xl, yl, xr, yr, colour, line_y):
    fl = (line_y - py) / (yl - py)
    fr = (line_y - py) / (yr - py)
    xa = px + (xl - px) * fl
    xb = px + (xr - px) * fr
    pts = [(px, py), (xb, line_y), (xa + (xb - xa) * 0.72, line_y - 3), (xa + (xb - xa) * 0.5, line_y + 2), (xa + (xb - xa) * 0.28, line_y - 3), (xa, line_y)]
    L.poly(pts, colour)


def w3_far(rng):
    L = Layer(LW, LH, 2)
    far, far_snow = hx("A9D9F2"), hx("E6F3FB")
    peaks = [(0, 118), (28, 84), (62, 122), (96, 70), (140, 126), (176, 92), (212, 128), (250, 62), (292, 124), (320, 118)]
    pts = [(0, LH)] + [(x, y) for x, y in peaks] + [(LW, LH)]
    L.poly(pts, far)
    for i in range(1, len(peaks) - 1):
        px_, py_ = peaks[i]
        xl, yl = peaks[i - 1]
        xr, yr = peaks[i + 1]
        snowcap(L, px_, py_, xl, yl, xr, yr, far_snow, py_ + 16)
    near, near_snow = hx("8ECAE6"), hx("F1FAEE")
    peaks = [(0, 140), (18, 106), (46, 150), (84, 98), (124, 152), (160, 116), (196, 154), (232, 92), (270, 150), (300, 120), (320, 140)]
    pts = [(0, LH)] + [(x, y) for x, y in peaks] + [(LW, LH)]
    L.poly(pts, near)
    for i in range(1, len(peaks) - 1):
        px_, py_ = peaks[i]
        xl, yl = peaks[i - 1]
        xr, yr = peaks[i + 1]
        snowcap(L, px_, py_, xl, yl, xr, yr, near_snow, py_ + 14)
    L.rect(0, 152, LW - 1, LH - 1, hx("9FD3EC"))
    return L.result()


def w3_mid(rng):
    L = Layer(LW, LH, 2)
    body, snow = hx("2F5D62"), hx("E9F4FA")
    L.rect(0, 150, LW - 1, LH - 1, hx("C9DEEA"))
    L.rect(0, 158, LW - 1, LH - 1, hx("A9C4D6"))
    L.rect(0, 164, LW - 1, LH - 1, hx("7A98AE"))
    for x in range(0, LW, 12):
        L.px(x, 150 + (x // 12) % 2, hx("E9F4FA"))
    for cx, h in ((14, 46), (52, 60), (88, 40), (126, 66), (168, 48), (210, 58), (250, 44), (290, 62)):
        pine(L, cx, 152, h, body, snow)
    L.rect(0, 170, LW - 1, LH - 1, hx("4E6B80"))
    return L.result()


def w3_near(rng):
    L = Layer(LW, LH, 2)
    rock, rock_l, snow, snow_s = hx("3E5560"), hx("4F6B78"), hx("F1FAEE"), hx("D7E6F0")
    for cx, w, h in ((20, 40, 20), (75, 26, 14), (128, 44, 24), (196, 30, 16), (250, 48, 22), (305, 28, 14)):
        L.ell(cx - w / 2, 180 - h, cx + w / 2, 182, rock)
        L.ell(cx - w / 4, 180 - h - 4, cx + w / 4, 180 - h + 4, rock)
        L.ell(cx - w / 2 + 3, 180 - h - 2, cx + w / 2 - 3, 180 - h + 5, snow)
        L.ell(cx - w / 4, 180 - h - 6, cx + w / 4, 180 - h + 2, snow)
        L.line([(cx - w / 2 + 4, 180 - h + 3), (cx + w / 2 - 4, 180 - h + 3)], snow_s)
        L.px(cx - w / 4, 180 - h // 2, rock_l)
    L.rect(0, 174, LW - 1, LH - 1, hx("2F4A55"))
    L.rect(0, 177, LW - 1, LH - 1, hx("263D47"))
    return L.result()


def sky_w4():
    return gradient_image(LW, LH, [(0.0, hx("3A0D0D")), (0.45, hx("7A1E10")), (0.75, hx("D9480F")), (0.9, hx("E85D04")), (1.0, hx("F48C06"))], 28).resize((W, H), Image.NEAREST)


def w4_far(rng):
    L = Layer(LW, LH, 2)
    dark, glow, glow_l = hx("4A1A16"), hx("F48C06"), hx("FFD166")
    for cx, w, top in ((70, 150, 92), (230, 170, 80), (320, 90, 110)):
        L.poly([(cx - w / 2, 160), (cx - 10, top), (cx + 10, top), (cx + w / 2, 160)], dark)
        L.rect(cx - 10, top, cx + 10, top + 1, glow)
        L.px(cx - 4, top, glow_l)
        L.px(cx + 5, top, glow_l)
        L.line([(cx + 6, top + 2), (cx + 14, top + 22)], glow, 2)
        L.px(cx + 14, top + 23, glow_l)
        for i in range(5):
            sx = cx - 2 + i * 6
            sy = top - 6 - i * 12
            L.ell(sx - 6 - i, sy - 4, sx + 6 + i, sy + 4, alpha(hx("6B3A36"), 70))
    L.rect(0, 158, LW - 1, LH - 1, hx("3A1210"))
    return L.result()


def w4_mid(rng):
    L = Layer(LW, LH, 2)
    iron, iron_l, iron_d = hx("2B1B1F"), hx("4A2A2E"), hx("1A0F12")
    rim = alpha(hx("E85D04"), 170)
    for cx, r in ((48, 26), (118, 14), (236, 22), (300, 12)):
        gear(L, cx, 112, r, 10, iron, iron_l, iron_d)
        L.arc(cx - r, 112 - r, cx + r, 112 + r, 20, 160, rim)
    for x in (92, 196, 272):
        chain(L, x, 0, 100 if x != 196 else 130, alpha(iron_l, 230), iron)
    for cx, top, w in ((160, 60, 18), (210, 84, 14)):
        L.rect(cx - w / 2, top, cx + w / 2, 160, iron)
        L.rect(cx - w / 2, top, cx - w / 2 + 2, 160, iron_l)
        L.rect(cx - w / 2 - 2, top, cx + w / 2 + 2, top + 4, iron_l)
        for i in range(4):
            sx = cx + i * 5
            sy = top - 10 - i * 10
            L.ell(sx - 8 - i * 2, sy - 4, sx + 6 + i * 2, sy + 5, alpha(hx("6B3A36"), 60))
    L.rect(0, 140, LW - 1, LH - 1, hx("2A1619"))
    L.rect(0, 140, LW - 1, 140, alpha(hx("E85D04"), 120))
    L.rect(0, 158, LW - 1, LH - 1, hx("1E1013"))
    L.rect(0, 170, LW - 1, LH - 1, hx("120809"))
    return L.result()


def w4_near(rng):
    L = Layer(LW, LH, 2)
    L.paste(glow_img(60, hx("FF7B00"), 5, 80), 40, 130)
    L.paste(glow_img(70, hx("FF7B00"), 5, 80), 150, 120)
    L.paste(glow_img(60, hx("FF7B00"), 5, 80), 260, 132)
    for _ in range(34):
        x, y = rng.randrange(LW), rng.randrange(70, 180)
        c = hx("FFD166") if rng.random() < 0.4 else hx("FF7B00")
        L.px(x, y, c)
        if rng.random() < 0.3:
            L.px(x, y + 1, alpha(c, 150))
    for cx, w in ((30, 60), (110, 40), (200, 70), (285, 46)):
        L.ell(cx - w / 2, 176, cx + w / 2, 190, hx("1A0E10"))
        L.ell(cx - w / 3, 170, cx + w / 3, 184, hx("1A0E10"))
        L.line([(cx - w / 3 + 2, 171), (cx + w / 3 - 2, 171)], alpha(hx("FF7B00"), 140))
    L.rect(0, 174, LW - 1, LH - 1, hx("120809"))
    return L.result()


def sky_w5():
    sky = gradient_image(LW, LH, [(0.0, hx("0A0020")), (0.5, hx("10002B")), (1.0, hx("2A0A4A"))], 18)
    d = ImageDraw.Draw(sky, "RGBA")
    rng = random.Random(55)
    stars(d, rng, 90, LW, LH, LH, hx("FFFFFF"), hx("E0D4FF"))
    return sky.resize((W, H), Image.NEAREST)


def w5_far(rng):
    L = Layer(LW, LH, 2)
    body, top, tower = hx("2A1F4D"), hx("3D3270"), hx("1E1740")
    for cx, cy, w in ((50, 70, 50), (170, 48, 36), (262, 96, 44), (110, 112, 26)):
        L.ell(cx - w / 2, cy - 6, cx + w / 2, cy + 8, body)
        L.poly([(cx - w / 2, cy + 2), (cx + w / 2, cy + 2), (cx + w / 6, cy + 10 + w / 3), (cx - w / 8, cy + 8 + w / 2), (cx - w / 2 + 4, cy + 6)], body)
        L.ell(cx - w / 2, cy - 7, cx + w / 2, cy + 4, top)
        L.rect(cx - w / 2 + 2, cy - 2, cx + w / 2 - 2, cy + 3, body)
        L.rect(cx - 3, cy - 20, cx + 3, cy - 4, tower)
        L.rect(cx - 5, cy - 22, cx + 5, cy - 19, tower)
        L.px(cx, cy - 15, hx("E9C46A"))
        L.line([(cx - w / 4, cy + 6), (cx - w / 4, cy + 14)], tower)
    return L.result()


def w5_mid(rng):
    L = Layer(LW, LH, 2)
    stone, stone_l, stone_d = hx("3A3556"), hx("4A4570"), hx("2A2644")
    banner, banner_d, gold = hx("7A1F3D"), hx("5A1630"), hx("E9C46A")
    for cx, top, w in ((36, 56, 30), (120, 40, 40), (212, 70, 26), (282, 30, 44)):
        L.rect(cx - w / 2, top, cx + w / 2, 160, stone)
        L.rect(cx - w / 2, top, cx - w / 2 + 3, 160, stone_l)
        L.rect(cx + w / 2 - 3, top, cx + w / 2, 160, stone_d)
        for i in range(int(w / 8)):
            L.rect(cx - w / 2 + i * 8, top - 5, cx - w / 2 + i * 8 + 4, top, stone)
        L.poly([(cx - w / 2 + 4, top), (cx + w / 2 - 4, top), (cx + w / 2 - 10, top + 6), (cx - w / 2 + 10, top + 3)], stone_l)
        for wy in range(top + 16, 150, 26):
            L.rect(cx - 2, wy, cx + 2, wy + 6, hx("1B1430"))
            if (wy // 26) % 2 == 0:
                L.rect(cx - 1, wy + 1, cx + 1, wy + 4, gold)
        L.line([(cx - w / 2 + 4, top - 6), (cx - w / 2 - 10, top - 6)], hx("1B1430"))
        L.poly([(cx - w / 2 - 10, top - 6), (cx - w / 2 - 2, top - 6), (cx - w / 2 - 2, top + 14), (cx - w / 2 - 4, top + 10), (cx - w / 2 - 6, top + 16), (cx - w / 2 - 10, top + 12)], banner)
        L.poly([(cx - w / 2 - 6, top - 6), (cx - w / 2 - 2, top - 6), (cx - w / 2 - 2, top + 14), (cx - w / 2 - 4, top + 10)], banner_d)
        L.px(cx - w / 2 - 6, top + 1, gold)
    for x0, x1, h in ((50, 100, 146), (140, 200, 150), (226, 262, 138)):
        L.rect(x0, h, x1, 160, stone_d)
        for x in range(x0, x1, 8):
            L.rect(x, h - 4, x + 4, h, stone_d)
    L.rect(0, 156, LW - 1, LH - 1, hx("1B1430"))
    L.rect(0, 166, LW - 1, LH - 1, hx("130F24"))
    L.rect(0, 172, LW - 1, LH - 1, hx("0F0A1E"))
    return L.result()


def w5_near(rng):
    L = Layer(LW, LH, 2)
    cloud_d, cloud_l = alpha(hx("241640"), 215), alpha(hx("3A2A5E"), 200)
    for cx, cy, w in ((40, 150, 90), (150, 160, 120), (270, 148, 100), (100, 70, 70), (230, 52, 60)):
        cloud(L, cx, cy, w, cloud_d, cloud_l)
    L.rect(0, 168, LW - 1, LH - 1, hx("1C1030"))
    L.rect(0, 174, LW - 1, LH - 1, hx("0F0A1E"))
    return L.result()


WORLDS = {
    1: (sky_w1, w1_far, w1_mid, w1_near),
    2: (sky_w2, w2_far, w2_mid, w2_near),
    3: (sky_w3, w3_far, w3_mid, w3_near),
    4: (sky_w4, w4_far, w4_mid, w4_near),
    5: (sky_w5, w5_far, w5_mid, w5_near),
}


def generate_backgrounds():
    for world, (sky, far, mid, near) in WORLDS.items():
        save_png(sky(), os.path.join(ASSETS, "backgrounds", "w%d_sky.png" % world))
        for name, fn in (("far", far), ("mid", mid), ("near", near)):
            save_png(fn(random.Random(200 + world)), os.path.join(ASSETS, "backgrounds", "w%d_%s.png" % (world, name)))


def compose(world, offset=0):
    sky, far, mid, near = WORLDS[world]
    rng = random.Random(200 + world)
    base = sky()
    base.alpha_composite(far(rng))
    base.alpha_composite(mid(rng), (offset, 0))
    base.alpha_composite(near(rng))
    return base


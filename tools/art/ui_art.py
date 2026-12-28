import math
import random

from PIL import Image, ImageDraw

from art.common import DARK, H, LH, LW, Layer, W, add_outline, alpha, blit, glow_img, gradient_image, hx, mix, stars

from art.backgrounds import compose


def title_bg():
    base = compose(1)
    L = Layer(LW, LH, 2)
    L.paste(glow_img(46, hx("F4A261"), 5, 60), 22, 10)
    L.ell(30, 30, 66, 66, hx("FFF4D6"))
    L.ell(36, 34, 46, 42, hx("F0E2BE"))
    L.ell(50, 48, 58, 56, hx("EEDCB4"))
    L.ell(40, 52, 44, 56, hx("F0E2BE"))
    L.arc(30, 30, 66, 66, 300, 60, hx("E0CFA4"), 2)
    for x, y in ((250, 150), (280, 120), (212, 165), (300, 175), (180, 135), (236, 182), (274, 192), (158, 160)):
        L.paste(glow_img(6, hx("FFD166"), 3, 120), x - 6, y - 6)
        L.px(x, y, hx("FFF6C2"))
    trunk = hx("0C1014")
    L.poly([(0, LH), (14, LH), (20, 100), (18, 40), (26, 0), (8, 0), (4, 80), (0, 120)], trunk)
    L.poly([(LW, LH), (304, LH), (300, 110), (304, 50), (296, 0), (314, 0), (318, 70), (320, 130)], trunk)
    L.paste(glow_img(30, hx("FFD166"), 5, 100), 60, 98)
    L.rect(116, 118, 120, 181, hx("1A1423"))
    L.rect(114, 116, 122, 118, hx("1A1423"))
    L.rect(116, 118, 141, 121, hx("1A1423"))
    L.rect(139, 118, 141, 128, hx("1A1423"))
    L.paste(glow_img(34, hx("FFD166"), 5, 110), 106, 100)
    L.paste(glow_img(70, hx("F4A261"), 4, 40), 20, 130)
    L.rect(132, 128, 148, 131, hx("5A3520"))
    L.rect(134, 131, 146, 146, hx("7A4A28"))
    L.rect(136, 132, 144, 145, hx("FFD166"))
    L.rect(138, 136, 142, 142, hx("FFF6C2"))
    L.rect(133, 146, 147, 149, hx("5A3520"))
    base.alpha_composite(L.result())
    vign = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vign, "RGBA")
    vd.rectangle((0, 0, W, 24), alpha(hx("1B2A49"), 90))
    vd.rectangle((0, 0, 24, H), alpha(hx("1B2A49"), 90))
    vd.rectangle((W - 24, 0, W, H), alpha(hx("1B2A49"), 90))
    base.alpha_composite(vign)
    return base


def bez(p0, p1, p2, t):
    u = 1 - t
    return (u * u * p0[0] + 2 * u * t * p1[0] + t * t * p2[0], u * u * p0[1] + 2 * u * t * p1[1] + t * t * p2[1])


def island(d, cx, cy, rx, ry, ph, coast, fill, edge):
    pts = []
    for i in range(28):
        a = 2 * math.pi * i / 28
        r = 1 + 0.1 * math.sin(3 * a + ph) + 0.07 * math.sin(5 * a + ph * 2)
        pts.append((cx + rx * r * math.cos(a), cy + ry * r * math.sin(a)))
    d.polygon(pts, fill=edge)
    inner = [(cx + (x - cx) * 0.9, cy + (y - cy) * 0.86 - 2) for x, y in pts]
    d.polygon(inner, fill=coast)
    inner2 = [(cx + (x - cx) * 0.78, cy + (y - cy) * 0.72 - 4) for x, y in pts]
    d.polygon(inner2, fill=fill)


def world_map():
    im = gradient_image(W, H, [(0.0, hx("0A1338")), (0.6, hx("132C5E")), (0.92, hx("1B3A6E")), (1.0, hx("1B3A6E"))], 24)
    d = ImageDraw.Draw(im, "RGBA")
    rng = random.Random(99)
    stars(d, rng, 80, W, H, 150, hx("FFFFFF"), hx("E0D4FF"))
    d.ellipse((538, 36, 582, 80), fill=alpha(hx("FFF4D6"), 40))
    d.ellipse((546, 44, 574, 72), fill=hx("FFF4D6"))
    d.ellipse((556, 40, 586, 70), fill=hx("1B2A5E"))
    sea = gradient_image(W, H - 150, [(0.0, hx("1F4A8C")), (0.5, hx("15346C")), (1.0, hx("0A1A3C"))], 20)
    im.alpha_composite(sea, (0, 150))
    d = ImageDraw.Draw(im, "RGBA")
    d.line([(0, 150), (W, 150)], fill=hx("6FA3DC"))
    d.line([(0, 151), (W, 151)], fill=alpha(hx("6FA3DC"), 120))
    for _ in range(120):
        x, y = rng.randrange(W), rng.randrange(156, H)
        ln = rng.randint(2, 5)
        d.line([(x, y), (x + ln, y)], fill=alpha(hx("5D8FC9"), rng.randint(80, 170)))
    centres = [(90, 188), (210, 178), (330, 196), (450, 180), (560, 192)]
    for i in range(4):
        p0, p2 = centres[i], centres[i + 1]
        p1 = ((p0[0] + p2[0]) / 2, min(p0[1], p2[1]) - 34)
        for k in range(18):
            t = (k + 0.5) / 18
            x, y = bez(p0, p1, p2, t)
            d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=hx("0A0F2A"))
            d.ellipse((x - 1, y - 1, x + 1, y + 1), fill=hx("F4E8C1"))
    for cx, cy in centres:
        for r in (46, 54):
            d.arc((cx - r, cy - r * 0.6 + 10, cx + r, cy + r * 0.6 + 10), 20, 160, fill=alpha(hx("8FC1E8"), 90))
    coast = hx("C8B27A")
    island(d, 90, 188, 60, 36, 0.3, coast, hx("3F7D4A"), hx("0A0F2A"))
    for tx, ty, r in ((66, 178, 10), (92, 170, 12), (116, 180, 9), (80, 196, 8)):
        d.rectangle((tx - 1, ty + r - 4, tx + 1, ty + r + 4), fill=hx("5A3E2B"))
        d.ellipse((tx - r, ty - r, tx + r, ty + r), fill=hx("1F4D3A"))
        d.ellipse((tx - r + 2, ty - r + 2, tx + 1, ty), fill=hx("27614A"))
    island(d, 210, 178, 54, 32, 1.1, hx("8A7FB5"), hx("3B2D5C"), hx("0A0F2A"))
    d.ellipse((194, 186, 226, 206), fill=hx("1A1230"))
    for sx, sy, h, w, tl in ((190, 190, 22, 8, 0.1), (212, 194, 30, 10, -0.1), (228, 190, 18, 7, 0.3)):
        pts = [(sx + tl * h, sy - h), (sx + w / 2, sy - h * 0.35), (sx + w * 0.3, sy), (sx - w * 0.3, sy), (sx - w / 2, sy - h * 0.35)]
        d.polygon(pts, fill=hx("4CC9F0"))
        d.polygon([(sx + tl * h, sy - h), (sx - w / 2, sy - h * 0.35), (sx - w * 0.3, sy)], fill=hx("A0E9FF"))
    island(d, 330, 196, 58, 34, 2.0, hx("D7E6F0"), hx("5C677D"), hx("0A0F2A"))
    d.polygon([(296, 200), (330, 142), (364, 200)], fill=hx("6E7A92"))
    d.polygon([(330, 142), (364, 200), (352, 200), (344, 190), (338, 196), (330, 186), (322, 194), (316, 188), (306, 200), (296, 200)], fill=hx("8E9AB0"))
    d.polygon([(330, 142), (346, 172), (338, 170), (334, 176), (330, 168), (326, 174), (322, 166), (316, 172)], fill=hx("F1FAEE"))
    for px_, py_ in ((306, 204), (350, 206)):
        d.ellipse((px_ - 3, py_ - 4, px_ + 3, py_ + 4), fill=hx("A8DADC"))
    island(d, 450, 180, 56, 34, 0.7, hx("6B4A3A"), hx("2B2B2B"), hx("0A0F2A"))
    d.polygon([(416, 186), (446, 134), (456, 134), (486, 186)], fill=hx("3D3D3D"))
    d.polygon([(446, 134), (456, 134), (460, 142), (450, 150), (442, 142)], fill=hx("FF7B00"))
    d.line([(450, 148), (452, 186)], fill=hx("FF7B00"), width=3)
    d.line([(450, 150), (451, 180)], fill=hx("FFD166"))
    for sx, sy in ((430, 196), (466, 200)):
        d.line([(sx, sy), (sx + 6, sy)], fill=hx("FF7B00"), width=2)
    island(d, 560, 192, 52, 32, 1.7, hx("9A8FB8"), hx("4A4E69"), hx("0A0F2A"))
    for tx, ty, tw, th in ((536, 172, 12, 30), (554, 160, 16, 42), (576, 176, 10, 26)):
        d.rectangle((tx, ty, tx + tw, ty + th), fill=hx("22243A"))
        for i in range(0, tw, 4):
            d.rectangle((tx + i, ty - 3, tx + i + 2, ty), fill=hx("22243A"))
        d.rectangle((tx + tw / 2 - 1, ty + 10, tx + tw / 2 + 1, ty + 14), fill=hx("E9C46A"))
        d.rectangle((tx + tw / 2 - 1, ty + 20, tx + tw / 2 + 1, ty + 24), fill=hx("E9C46A"))
    d.line([(562, 160), (562, 148)], fill=hx("22243A"))
    d.polygon([(562, 148), (576, 151), (562, 156)], fill=hx("7A1F3D"))
    cx, cy = 60, 60
    d.ellipse((cx - 22, cy - 22, cx + 22, cy + 22), outline=alpha(hx("F4E8C1"), 120), width=2)
    d.polygon([(cx, cy - 20), (cx + 5, cy - 4), (cx + 20, cy), (cx + 5, cy + 4), (cx, cy + 20), (cx - 5, cy + 4), (cx - 20, cy), (cx - 5, cy - 4)], fill=hx("F4E8C1"))
    d.polygon([(cx, cy - 20), (cx + 5, cy - 4), (cx, cy)], fill=hx("E9C46A"))
    d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=hx("0A0F2A"))
    return im


def panel_button(pressed):
    im = Image.new("RGBA", (48, 16), DARK)
    gold = hx("B48A3C") if pressed else hx("E9C46A")
    moss = hx("4F7A3A") if pressed else hx("6A994E")
    fill = hx("15172A") if pressed else hx("262A44")
    hi = fill if pressed else hx("363C60")
    lo = hx("1C1F33")
    d = ImageDraw.Draw(im)
    d.rectangle((1, 1, 46, 14), fill=gold)
    d.rectangle((2, 2, 45, 13), fill=moss)
    d.rectangle((3, 3, 44, 12), fill=fill)
    d.rectangle((3, 3, 44, 3), fill=hi)
    d.rectangle((3, 12, 44, 12), fill=lo)
    return im


def make_icon():
    S = 64
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    px = []
    for y in range(S):
        px.extend([mix(hx("1A1423"), hx("2E2C4E"), y / (S - 1))] * S)
    im.putdata(px)
    blit(im, glow_img(26, hx("FFD166"), 4, 100), 26, 24)
    blit(im, glow_img(28, hx("2A9D8F"), 3, 50), 2, 2)
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse((8, 7, 56, 58), fill=hx("1D6B66"))
    d.ellipse((10, 8, 53, 55), fill=hx("2A9D8F"))
    d.ellipse((13, 10, 42, 34), fill=hx("63D8C0"))
    d.polygon([(25, 14), (32, 2), (39, 14)], fill=hx("2A9D8F"))
    d.polygon([(28, 12), (32, 4), (36, 12)], fill=hx("63D8C0"))
    d.ellipse((17, 24, 47, 55), fill=hx("FFD6AE"))
    d.chord((17, 22, 47, 44), 180, 360, fill=hx("E8B48C"))
    d.ellipse((23, 34, 28, 41), fill=hx("231942"))
    d.ellipse((36, 34, 41, 41), fill=hx("231942"))
    d.rectangle((23, 34, 24, 35), fill=hx("FFFFFF"))
    d.rectangle((36, 34, 37, 35), fill=hx("FFFFFF"))
    d.ellipse((19, 42, 26, 46), fill=alpha(hx("F4978E"), 170))
    d.ellipse((38, 42, 45, 46), fill=alpha(hx("F4978E"), 170))
    d.line([(29, 46), (31, 48), (34, 48), (36, 46)], fill=hx("B5564A"))
    d.polygon([(12, 53), (52, 53), (52, 62), (12, 62)], fill=hx("E63946"))
    d.polygon([(12, 57), (52, 59), (52, 62), (12, 62)], fill=hx("A4202E"))
    d.polygon([(40, 58), (48, 58), (50, 64), (42, 64)], fill=hx("E63946"))
    d.polygon([(46, 58), (48, 58), (50, 64), (48, 64)], fill=hx("A4202E"))
    d.arc((43, 36, 59, 52), 180, 360, fill=hx("7A4A28"), width=2)
    d.rectangle((45, 46, 57, 59), fill=hx("7A4A28"))
    d.rectangle((46, 48, 56, 57), fill=hx("FFD166"))
    d.rectangle((49, 50, 54, 55), fill=hx("FFF6C2"))
    d.rectangle((43, 43, 59, 46), fill=hx("5A3520"))
    d.rectangle((44, 59, 58, 62), fill=hx("5A3520"))
    d.line([(51, 48), (51, 57)], fill=hx("7A4A28"))
    im = add_outline(im, DARK)
    return im.resize((512, 512), Image.NEAREST)


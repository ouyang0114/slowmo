"""生成《慢半拍》占位精灵图：纯几何、透明背景、4x 超采样抗锯齿。"""

import math
import os
from PIL import Image, ImageDraw

OUT = r"E:/Dev/slowmo/art"
PREVIEW = r"E:/tmp/sprite_preview"
S = 4  # 超采样倍数

BG = (20, 22, 28, 255)
PLAYER_BODY = (232, 246, 243, 255)
PLAYER_RIM = (31, 143, 128, 255)
PLAYER_CORE = (255, 194, 75, 255)
ENEMY_BODY = (255, 107, 91, 255)
ENEMY_RIM = (143, 43, 34, 255)
PICKUP_BODY = (255, 194, 75, 255)
PICKUP_RIM = (184, 119, 15, 255)
HEART_LINE = (214, 48, 45, 255)
HEART_EMPTY = (170, 170, 165, 255)


def canvas(size):
    return Image.new("RGBA", (size * S, size * S), (0, 0, 0, 0))


def finish(img, size):
    return img.resize((size, size), Image.LANCZOS)


def scale_pts(pts, cx, cy, k):
    return [(cx + (x - cx) * k, cy + (y - cy) * k) for x, y in pts]


def star(cx, cy, r_out, r_in, n=4, rot=-90):
    pts = []
    for i in range(n * 2):
        ang = math.radians(rot + i * 180.0 / n)
        r = r_out if i % 2 == 0 else r_in
        pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
    return pts


def arrow(cx, cy, r):
    return [
        (cx, cy - r),
        (cx + r * 0.78, cy + r * 0.25),
        (cx + r * 0.34, cy + r * 0.12),
        (cx + r * 0.30, cy + r * 0.95),
        (cx - r * 0.30, cy + r * 0.95),
        (cx - r * 0.34, cy + r * 0.12),
        (cx - r * 0.78, cy + r * 0.25),
    ]


def tri(cx, cy, r):
    return [
        (cx, cy + r),
        (cx + r * 0.92, cy - r * 0.62),
        (cx - r * 0.92, cy - r * 0.62),
    ]


def rimmed(size, pts, body, rim, rim_px=3.0, r_ref=26.0, core=None):
    """先画大一圈的描边色，再画缩小的填充色。"""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = size * S / 2.0
    d.polygon(pts, fill=rim)
    k = 1.0 - rim_px / r_ref
    d.polygon(scale_pts(pts, c, c, k), fill=body)
    if core:
        ck = 0.34
        d.polygon(scale_pts(pts, c, c, ck), fill=core)
    return finish(img, size)


def circle_pts(cx, cy, r, steps=96):
    return [
        (cx + r * math.cos(2 * math.pi * i / steps), cy + r * math.sin(2 * math.pi * i / steps))
        for i in range(steps)
    ]


def make_player_circle(size=64):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = size * S / 2.0
    d.polygon(circle_pts(c, c, 25 * S), fill=PLAYER_RIM)
    d.polygon(circle_pts(c, c, 21.5 * S), fill=PLAYER_BODY)
    d.polygon(circle_pts(c, c, 8 * S), fill=PLAYER_CORE)
    return finish(img, size)


def make_glow(size=64):
    """一层柔和的发光贴图，可叠在玩家下面做辉光。"""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = size * S / 2.0
    for i, alpha in ((30, 14), (27, 24), (24, 40), (21, 62)):
        d.polygon(circle_pts(c, c, i * S), fill=(120, 235, 215, alpha))
    return finish(img, size)


def heart_pts(cx, cy, half_w, steps=256):
    """经典心形参数方程，按包围盒等比缩放并居中到 (cx, cy)。"""
    raw = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        raw.append((x, -y))
    xs = [p[0] for p in raw]
    ys = [p[1] for p in raw]
    k = (2.0 * half_w) / (max(xs) - min(xs))
    ox = (min(xs) + max(xs)) / 2.0
    oy = (min(ys) + max(ys)) / 2.0
    return [(cx + (x - ox) * k, cy + (y - oy) * k) for x, y in raw]


def make_heart(size=64, stroke=5.0, color=HEART_LINE, filled=False):
    """爱心：filled=False 只描边，filled=True 实心填充。"""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = size * S / 2.0
    pts = heart_pts(c, c, 20.0 * S)
    w = max(1, int(round(stroke * S)))
    if filled:
        d.polygon(pts, fill=color)
    d.line(pts + [pts[0]], fill=color, width=w, joint="curve")
    return finish(img, size)


def make_pause(size=64, color=(255, 255, 255, 255)):
    """两条圆角竖条组成的暂停图标。"""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = size * S / 2.0
    w = 10 * S
    h = 40 * S
    gap = 10 * S
    r = 4 * S
    top = c - h / 2.0
    bot = c + h / 2.0
    d.rounded_rectangle([c - gap / 2 - w, top, c - gap / 2, bot], radius=r, fill=color)
    d.rounded_rectangle([c + gap / 2, top, c + gap / 2 + w, bot], radius=r, fill=color)
    return finish(img, size)


def make_play(size=64, color=(255, 255, 255, 255)):
    """向右的播放三角，用于暂停后恢复。"""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = size * S / 2.0
    h = 38 * S
    w = 32 * S
    left = c - w / 2.0 + 2 * S
    pts = [(left, c - h / 2.0), (left, c + h / 2.0), (left + w, c)]
    d.polygon(pts, fill=color)
    return finish(img, size)


def make_ring(size=128, radius=54.0, stroke=2.6, color=(120, 235, 215, 255)):
    """细圆环，用作擦弹时的扩散反馈。"""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = size * S / 2.0
    r = radius * S
    d.ellipse([c - r, c - r, c + r, c + r], outline=color, width=max(1, int(round(stroke * S))))
    return finish(img, size)


def make_dot(size=16, radius=6.5, color=(255, 255, 255, 255)):
    """粒子用的小圆点。"""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = size * S / 2.0
    r = radius * S
    d.ellipse([c - r, c - r, c + r, c + r], fill=color)
    return finish(img, size)


def build():
    os.makedirs(OUT, exist_ok=True)
    c64 = 64 * S / 2.0

    p32 = 32 * S / 2.0
    items = {
        "player_circle.png": make_player_circle(),
        "player_arrow.png": rimmed(64, arrow(c64, c64, 26 * S), PLAYER_BODY, PLAYER_RIM),
        "enemy_spike.png": rimmed(64, star(c64, c64, 26 * S, 11 * S), ENEMY_BODY, ENEMY_RIM),
        "enemy_triangle.png": rimmed(64, tri(c64, c64, 26 * S), ENEMY_BODY, ENEMY_RIM),
        "pickup_energy.png": rimmed(32, star(p32, p32, 13 * S, 5.5 * S, rot=-90),
                                    PICKUP_BODY, PICKUP_RIM, rim_px=2.0, r_ref=13.0),
        "player_glow.png": make_glow(),
        "ui_heart.png": make_heart(filled=True),
        "ui_heart_empty.png": make_heart(color=HEART_EMPTY),
        "ui_pause.png": make_pause(),
        "ui_play.png": make_play(),
        "fx_graze_ring.png": make_ring(),
        "fx_dot.png": make_dot(),
        "fx_shockwave.png": make_ring(size=256, radius=110.0, stroke=5.0),
    }
    for name, img in items.items():
        img.save(os.path.join(OUT, name))
        print("saved", name, img.size)

    # 预览图写到项目外，否则会被引擎当素材导入
    os.makedirs(PREVIEW, exist_ok=True)
    tile, pad, label_h = 96, 18, 20
    names = list(items.keys())
    W = pad + len(names) * (tile + pad)
    H = pad * 2 + tile + label_h
    sheet = Image.new("RGBA", (W, H), BG)
    d = ImageDraw.Draw(sheet)
    for i, name in enumerate(names):
        x = pad + i * (tile + pad)
        sheet.alpha_composite(items[name].resize((tile, tile), Image.LANCZOS), (x, pad))
        d.text((x, pad + tile + 4), name.replace(".png", ""), fill=(160, 160, 160, 255))
    sheet.save(os.path.join(PREVIEW, "_preview.png"))
    print("saved preview to", PREVIEW)


if __name__ == "__main__":
    build()

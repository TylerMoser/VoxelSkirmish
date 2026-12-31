"""Draws the action bar's icons for the melee weapons, white on nothing, 256 px, into vcom/UI/Icons/.

The Shortsword's is the icon set's own sword (Icons/white/3-gear/sword.png). The rest are
drawn here so that each can be told from the others at the 40 px they are shown at: every
weapon leans the way the guns' icons do, light ones short, heavy ones from corner to corner.

    python Icons/make_melee_icons.py        (from the repository's root; needs Pillow)
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

SIZE = 256
SCALE = 4  # Drawn larger, then its corners rounded off and brought down.
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "vcom", "UI", "Icons")


def icon(name, shapes, tilt=42, rounding=5.0):
    """shapes: polygons, up being the way the weapon points; made as large as fits."""
    big = SIZE * SCALE
    image = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(image)
    turn = math.radians(tilt)
    leaning = [
        [(x * math.cos(turn) + y * math.sin(turn), x * math.sin(turn) - y * math.cos(turn)) for x, y in shape]
        for shape in shapes
    ]
    xs = [x for shape in leaning for x, _ in shape]
    ys = [y for shape in leaning for _, y in shape]
    fit = big * 0.98 / max(max(xs) - min(xs), max(ys) - min(ys))
    middle = ((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2)
    for shape in leaning:
        draw.polygon(
            [((x - middle[0]) * fit + big / 2, (y - middle[1]) * fit + big / 2) for x, y in shape], fill=255)
    # Blurred and cut off again at half, every corner comes out round.
    image = image.filter(ImageFilter.GaussianBlur(rounding * SCALE))
    image = image.point(lambda v: 255 if v > 127 else 0)
    image = image.resize((SIZE, SIZE), Image.LANCZOS)
    done = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    done.putalpha(image)
    done.save(os.path.join(OUT, name + ".png"))


def box(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def arc(cx, cy, rx, ry, start, end, steps=24):
    """Points round an ellipse, in degrees from +x round by +y."""
    return [
        (cx + rx * math.cos(math.radians(start + (end - start) * i / steps)),
         cy + ry * math.sin(math.radians(start + (end - start) * i / steps)))
        for i in range(steps + 1)
    ]


def blade(half, foot, shoulder, tip):
    return [(-half, foot), (half, foot), (half, shoulder), (0, tip), (-half, shoulder)]


def axe_head(side, at, reach, tall, beard):
    """A blade out to one side (1 right, -1 left) of a haft, its middle at height `at`."""
    edge = arc(side * reach * 0.62, at, reach * 0.55, tall, -78, 78) if side > 0 else \
        arc(side * reach * 0.62, at, reach * 0.55, tall, 102, 258)
    if side < 0:
        edge.reverse()
    edge[0] = (edge[0][0], edge[0][1] - beard)
    return [(0, at - tall * 0.34)] + edge + [(0, at + tall * 0.42)]


icon("longsword", [
    blade(0.13, -0.5, 0.95, 1.2), box(-0.42, -0.64, 0.42, -0.42), box(-0.1, -1.0, 0.1, -0.5),
    arc(0, -1.02, 0.17, 0.17, 0, 360)])
icon("greatsword", [
    blade(0.24, -0.34, 0.86, 1.24), box(-0.6, -0.54, 0.6, -0.3), box(-0.1, -1.1, 0.1, -0.4),
    arc(0, -1.12, 0.19, 0.19, 0, 360)])
icon("handaxe", [box(-0.12, -0.9, 0.12, 0.84), axe_head(1, 0.42, 0.78, 0.5, 0.0)])
icon("battle_axe", [
    box(-0.1, -1.2, 0.1, 0.96), axe_head(1, 0.46, 0.92, 0.5, 0.42),
    [(0, 0.24), (-0.46, 0.46), (0, 0.68)]])
icon("great_axe", [
    box(-0.09, -1.3, 0.09, 1.2), axe_head(1, 0.5, 0.8, 0.62, 0.0), axe_head(-1, 0.5, 0.8, 0.62, 0.0)])
icon("light_hammer", [box(-0.12, -0.9, 0.12, 0.6), box(-0.5, 0.4, 0.5, 0.86)])
icon("warhammer", [
    box(-0.1, -1.2, 0.1, 0.9), box(0.0, 0.4, 0.66, 0.96), box(-0.24, 0.5, 0.1, 0.9),
    [(-0.16, 0.48), (-0.9, 0.52), (-0.16, 0.92)]])
icon("great_hammer", [
    box(-0.1, -1.3, 0.1, 0.6), box(-0.78, 0.2, 0.78, 1.0), box(-0.9, 0.1, -0.56, 1.1),
    box(0.56, 0.1, 0.9, 1.1)])

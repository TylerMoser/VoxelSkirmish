"""Draws the action bar's icons for Unleash and All Out Attack, white on nothing, 256 px, into vcom/UI/Icons/.

Unleash is a row of rounds, one after another, each with the streak of its flight behind it: Shoot's own icons
are targets and guns, and this has to be told from those at the 34 px it may be shown at. All Out Attack is a blade
coming down between two strokes of its swing, with nothing held up in front of it.

    python Icons/make_heavy_icons.py        (from the repository's root; needs Pillow)
"""
import math
import os

from PIL import Image, ImageDraw

SIZE = 256
SCALE = 4
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "vcom", "UI", "Icons")


def blank():
    image = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
    return image, ImageDraw.Draw(image)


def scaled(points):
    return [(x * SCALE, y * SCALE) for x, y in points]


def save(image, name):
    image = image.resize((SIZE, SIZE), Image.LANCZOS)
    done = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    done.putalpha(image)
    done.save(os.path.join(OUT, name), optimize=True)


def unleash():
    image, draw = blank()
    # Each round: how far down it is, where its nose is, and how long its streak.
    for y, nose, streak in ((52, 244, 92), (128, 206, 110), (204, 244, 92)):
        half, body = 27, 78
        left = nose - body
        draw.rounded_rectangle(scaled([(left, y - half), (nose - 34, y + half)]), radius=7 * SCALE, fill=255)
        draw.pieslice(scaled([(nose - 72, y - half), (nose, y + half)]), -90, 90, fill=255)
        gap = 14
        for off, share in ((-15, 0.72), (15, 1.0)):
            end = left - gap
            draw.rounded_rectangle(
                scaled([(end - streak * share, y + off - 7), (end, y + off + 7)]), radius=7 * SCALE, fill=255)
    save(image, "unleash.png")


def all_out():
    image, draw = blank()
    # The blade, from the top right down to the left: turned about the middle of the icon.
    turn = math.radians(45)

    def at(along, across):
        """[along] down the blade from the middle of the icon, [across] it."""
        x = -math.sin(turn) * along + math.cos(turn) * across
        y = math.cos(turn) * along + math.sin(turn) * across
        return 128 + x, 128 + y

    draw.polygon(scaled([at(150, 0), at(112, 25), at(-62, 25), at(-62, -25), at(112, -25)]), fill=255)
    draw.polygon(scaled([at(-74, 62), at(-98, 62), at(-98, -62), at(-74, -62)]), fill=255)
    draw.polygon(scaled([at(-98, 14), at(-150, 14), at(-150, -14), at(-98, -14)]), fill=255)
    # The strokes of its swing, to either side of it.
    for side in (-1, 1):
        for across, start, end in ((56, -34, 92), (88, 2, 66)):
            draw.polygon(scaled([
                at(start, side * (across - 1)), at((start + end) / 2, side * (across - 9)), at(end, side * (across - 1)),
                at((start + end) / 2, side * (across + 9))]), fill=255)
    save(image, "all_out_attack.png")


if __name__ == "__main__":
    unleash()
    all_out()

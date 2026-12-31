"""Draws the action bar's icon for Aim, white on nothing, 256 px, into vcom/UI/Icons/.

A gunsight: the icon set's own targets are Shoot's already, and this has to be told from that at
the 40 px they are shown at, so its cross reaches out past its ring and is open in the middle.

    python Icons/make_aim_icon.py        (from the repository's root; needs Pillow)
"""
import os

from PIL import Image, ImageDraw

SIZE = 256
SCALE = 4
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "vcom", "UI", "Icons", "aim.png")
# Of the icon's 256 pixels: the ring's outer edge and how thick it is, how thick the four arms of the
# cross are and where each starts from the middle, and the dot there.
RING = 104
RING_WIDTH = 24
ARM_WIDTH = 24
ARM_FROM = 46
DOT = 17


def main():
    big = SIZE * SCALE
    image = Image.new("L", (big, big), 0)
    draw = ImageDraw.Draw(image)
    middle = big / 2

    def disc(reach, fill):
        reach *= SCALE
        draw.ellipse([middle - reach, middle - reach, middle + reach, middle + reach], fill=fill)

    disc(RING, 255)
    disc(RING - RING_WIDTH, 0)
    half = ARM_WIDTH * SCALE / 2
    for turned in range(4):
        near, far = ARM_FROM * SCALE, big / 2 - 2 * SCALE
        box = [middle - half, middle - far, middle + half, middle - near]
        for _ in range(turned):
            left, top, right, bottom = (each - middle for each in box)
            box = [middle - bottom, middle + left, middle - top, middle + right]
        draw.rounded_rectangle(box, radius=half * 0.6, fill=255)
    disc(DOT, 255)
    image = image.resize((SIZE, SIZE), Image.LANCZOS)
    done = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    done.putalpha(image)
    done.save(OUT, optimize=True)


if __name__ == "__main__":
    main()

"""Draws the action bar's icon for Stabilize, white on nothing, 256 px, into vcom/UI/Icons/.

The icon set's own heart (white/1-game/heart.png) with a heartbeat cut through it: somebody coming round. The medkit's
cross is Use Medkit's already, and the line has to be told at the 40 px the icon is shown at, so it is thick and beats once.

    python Icons/make_stabilize_icon.py        (from the repository's root; needs Pillow)
"""
import os

from PIL import Image, ImageChops, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
HEART = os.path.join(HERE, "white", "1-game", "heart.png")
OUT = os.path.join(HERE, "..", "vcom", "UI", "Icons", "stabilize.png")
SIZE = 256
SCALE = 4
# Of the icon's 256 pixels: the heartbeat, from one edge to the other, and how thick it is.
BEAT = [(-20, 134), (74, 134), (102, 82), (140, 184), (166, 134), (276, 134)]
WIDTH = 23


def main():
    heart = Image.open(HEART).convert("RGBA").getchannel("A")
    beat = Image.new("L", (SIZE * SCALE, SIZE * SCALE), 0)
    draw = ImageDraw.Draw(beat)
    points = [(x * SCALE, y * SCALE) for x, y in BEAT]
    draw.line(points, fill=255, width=WIDTH * SCALE)
    half = WIDTH * SCALE / 2
    for x, y in points:
        draw.ellipse([x - half, y - half, x + half, y + half], fill=255)
    beat = beat.resize((SIZE, SIZE), Image.LANCZOS)
    done = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    done.putalpha(ImageChops.multiply(heart, ImageChops.invert(beat)))
    done.save(OUT, optimize=True)


if __name__ == "__main__":
    main()

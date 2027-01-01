"""The dwarf every dwarf is drawn on: bare-faced and with drums on his helmet, which no unit wears.
Each unit type's own script takes him from here (build_dwarf) and gives him a beard (../Beards), a
helmet (../Helmets) and whatever else is its own: ../DwarfGuardian is the first.

A stout dwarf in gold-trimmed white plate over a dark green robe, a helmet with two drum
ornaments, made from a reference picture of a painted miniature. Every voxel is on the grid; the
picture's slants are made by the rig (../RIG.md). Writes, beside this file:

    DwarfC.vox           the dwarf in the T-pose the game's rig needs (vcom/Scripts/Characters/
                         VoxelRig.gd, its DWARF layout), 30 voxels tall, 26 to its helmet's crown
    Preview.png          the dwarf from four sides, as drawn

    python make_dwarf_c.py [--bones <out.json>]

--bones also writes which bone each voxel of DwarfC.vox is drawn for, keyed "X,Y,Z" in the model's
own voxels, to check the layout's regions against.

Its proportions are the picture's, measured off it and rounded to whole voxels, but for its legs:
a thigh and a shin of 3 each (the hips' joint at z 7), two voxels shorter than the game's figure's,
so it reads as a dwarf (the animations are written for the figure's legs: ../RIG.md, "The dwarf").
It is stout by its width and depth, and short-legged by its robe, which hangs to its boots. Every part is centred on
the model's middle column (x 0, +x the dwarf's left) and the body on y 0 (-y its front). Bottom to
top:

    z 0       the soles, 4 wide, the toes 3 ahead of the legs
    z 1-3     the boots (z 1-2, a cuff at z 2) and the trousers, legs 4 by 3, a voxel apart
    z 4-6     the thighs
    z 7-9     the hips, under the robe
    z 3-9     the skirt, a voxel and more off the legs all round:
              - the robe (z 7-9), dark green, 13 wide and 8 deep, its corners off; in four flaps,
                front and back each side, which the rig turns a little outward, and swings out of
                the way of a thigh coming forward (or kicking back);
              - under each flap its hem of scale mail (z 3-6), dark steel lit along the top of
                each row of scales, a voxel wider outward than the robe and a voxel further
                forward of it, which the rig keeps hanging straight
    z 10-11   the belt, dark grey, and on it in front a plain buckle (z 10-12), a gold frame 5 across
    z 12-15   the breastplate, white, over the robe at the back: a belly 13 wide and 8 deep (z
              12-13), its corners off, then the chest 11 wide (z 14-15)
    z 15-16   the gorget, a gold band round the top of the chest, an orange gem in its front
    z 13-17   the arms straight out: a green sleeve (x 6-9, 3 by 3) flaring to a bell 5 by 5 (x
              10-11), a dark gauntlet (x 12-15) and a fist (x 16-17), 3 by 3: a voxel longer
              than the picture's, so a rifle held clear of the belly is in reach
    z 17-19   the pauldrons, white plate in two lames rimmed with gold, over each shoulder, the lower
              two thick, 8 deep and standing out a voxel past the sleeve's: the rig
              holds each at half its arm's turn about a hinge on the chest's top edge, so it
              slants down over the hanging arm as the picture's
    z 17-21   the hood, green, 7 by 7, its back corners rounded, framing the face a voxel back
              in it: fair skin, eyes, nose, mouth
    z 21-25   the helmet, a white dome over the hood, its gold brow in front in scrolls over the
              eyes, its point between them
    z 26-29   the two ornaments, drums 5 across and 4 tall, gold with a red band wound with a gold
              cord, and a red top,
              standing on the helmet's crown as drawn; the rig tilts each 40 degrees outward and a
              little back, as the picture's
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '_tools'))

import vox  # noqa: E402
import render  # noqa: E402

# Colours as the picture's lit faces show them; the rig's light shades the rest.
PLATE = (226, 228, 220)
PLATE_SHADE = (196, 196, 188)
GOLD = (204, 140, 62)
GOLD_LIGHT = (236, 190, 106)
GOLD_DARK = (146, 92, 42)
ORNAMENT_RED = (124, 50, 38)
ROBE = (44, 86, 58)
ROBE_SHADE = (32, 65, 45)
SKIN = (226, 176, 146)
EYE = (66, 92, 122)
MOUTH = (172, 104, 92)
GLOVE = (76, 54, 56)
BOOT = (58, 40, 40)
BOOT_CUFF = (84, 60, 56)
SOLE = (40, 30, 30)
TROUSER = (68, 52, 54)
BELT = (86, 82, 88)
BELT_DARK = (60, 56, 62)
GEM = (236, 128, 36)
SCALE_LIGHT = (150, 156, 166)
SCALE = (92, 98, 110)
SCALE_DARK = (56, 60, 70)

HEIGHT = 30
HALF_X = 17
HALF_Y = 5
FRONT = 7  # how far ahead of the body's middle the file begins, with room for any beard: every dwarf's alike


class Model:
    """Voxels by (x, y, z), each with its colour and the bone it is drawn for."""

    def __init__(self):
        self.colors = {}
        self.bones = {}

    def put(self, bone, x0, x1, y0, y1, z0, z1, color):
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self.colors[(x, y, z)] = color(x, y, z) if callable(color) else color
                    self.bones[(x, y, z)] = bone

    def cut(self, x, y, z):
        self.colors.pop((x, y, z), None)
        self.bones.pop((x, y, z), None)

    def recolor(self, x, y, z, color):
        if (x, y, z) in self.colors:
            self.colors[(x, y, z)] = color


def _side(s):
    return 'Left' if s > 0 else 'Right'


def _round_corners(m, xs, ys, zs):
    """Takes the four vertical edges off a box, rounding it."""
    for x in xs:
        for y in ys:
            for z in zs:
                m.cut(x, y, z)


def _legs(m):
    for s in (-1, 1):
        S = _side(s)
        # The sole, the toes three ahead of the leg, and the boot's toe cap over it.
        m.put(S + 'Foot', s, 4 * s, -3, 1, 0, 0, SOLE)
        m.put(S + 'Foot', s, 4 * s, -3, -2, 1, 1, BOOT)
        m.put(S + 'LowerLeg', s, 4 * s, -1, 1, 1, 2, lambda x, y, z: BOOT_CUFF if z == 2 else BOOT)
        m.put(S + 'LowerLeg', s, 4 * s, -1, 1, 3, 3, TROUSER)
        m.put(S + 'UpperLeg', s, 4 * s, -1, 1, 4, 6, TROUSER)
    m.put('Hips', -4, 4, -1, 1, 7, 9, TROUSER)


def _scale(u, z):
    """Scale mail: rows two voxels tall, each scale two across, lit along its top and dark
    between its rounded foot and the next one's, every other row offset by one."""
    if z % 2 == 0:
        return SCALE_LIGHT
    return SCALE_DARK if (u + z // 2) % 2 else SCALE


def _skirt(m):
    # The robe's middle columns, front and back, behind where the flaps part, stay on the hips.
    m.put('Hips', 0, 0, -4, -4, 7, 9, ROBE)
    m.put('Hips', 0, 0, -5, -5, 3, 6, lambda x, y, z: _scale(x, z))
    # Behind it in front a voxel to either side, so that where the flaps turn away from it there is
    # robe and mail to see and not the legs.
    for x in (-1, 1):
        m.put('Hips', x, x, -3, -3, 7, 9, ROBE_SHADE)
        m.put('Hips', x, x, -4, -4, 3, 6, lambda x, y, z: _scale(x, z))
    m.put('Hips', 0, 0, 3, 3, 7, 9, ROBE)
    m.put('Hips', 0, 0, 4, 4, 3, 6, lambda x, y, z: _scale(x, z))
    for s in (-1, 1):
        S = _side(s)
        robe = lambda x, y, z: ROBE_SHADE if z == 7 else ROBE  # noqa: E731
        # The robe: the front flap takes the front and the front half of the side, the back
        # flap the rest.
        m.put('Front' + S + 'Flap', s, 5 * s, -4, -4, 7, 9, robe)
        m.put('Front' + S + 'Flap', 6 * s, 6 * s, -3, -1, 7, 9, robe)
        m.put('Back' + S + 'Flap', s, 5 * s, 3, 3, 7, 9, robe)
        m.put('Back' + S + 'Flap', 6 * s, 6 * s, 0, 2, 7, 9, robe)
        # The hems of scale mail, a voxel wider and a voxel further out.
        m.put('Front' + S + 'Hem', s, 6 * s, -5, -5, 3, 6, lambda x, y, z: _scale(x, z))
        m.put('Front' + S + 'Hem', 7 * s, 7 * s, -4, -1, 3, 6, lambda x, y, z: _scale(y, z))
        m.put('Back' + S + 'Hem', s, 6 * s, 4, 4, 3, 6, lambda x, y, z: _scale(x, z))
        m.put('Back' + S + 'Hem', 7 * s, 7 * s, 0, 3, 3, 6, lambda x, y, z: _scale(y, z))


def _torso(m):
    # The belt, its corners off.
    m.put('Spine', -6, 6, -4, 3, 10, 11, lambda x, y, z: BELT if z == 11 else BELT_DARK)
    _round_corners(m, (-6, 6), (-4, 3), (10, 11))

    # The breastplate over the robe: white in front and down the front half of the sides, the
    # robe's green behind; the belly's lowest row a little shaded.
    def plate(x, y, z):
        if y <= -1:
            return PLATE_SHADE if z == 12 else PLATE
        return ROBE
    m.put('Spine', -6, 6, -4, 3, 12, 13, plate)
    m.put('Chest', -5, 5, -4, 3, 14, 15, plate)
    _round_corners(m, (-6, 6), (-4, 3), (12, 13))
    _round_corners(m, (-5, 5), (-4, 3), (14, 15))

    # The gorget: a gold band round the top of the chest, the gem in its front.
    m.put('Chest', -4, 4, -4, 2, 16, 16, GOLD)
    for x in (-4, 4):
        for y in (-4, 2):
            m.cut(x, y, 16)
    m.put('Chest', -4, 4, -4, -4, 15, 15, lambda x, y, z: GEM if x == 0 else GOLD)
    # The robe over the shoulders, under the pauldrons, and the hood's fold inside the gorget,
    # on the neck.
    for x in (-5, 5):
        m.put('Chest', x, x, -3, 2, 16, 16, ROBE)
    m.put('Neck', -3, 3, -3, 1, 16, 16, ROBE)

    # The buckle: a plain frame, the belt seen through it. No lower than the belt, or the robe's
    # flaps fold up over its foot as he kneels.
    m.put('Spine', -2, 2, -5, -5, 10, 12, GOLD)
    for x in range(-1, 2):
        m.cut(x, -5, 11)


def _arms(m):
    for s in (-1, 1):
        S = _side(s)
        m.put(S + 'UpperArm', 6 * s, 9 * s, -1, 1, 14, 16, ROBE)
        m.put(S + 'UpperArm', 10 * s, 11 * s, -2, 2, 13, 17,
              lambda x, y, z: ROBE_SHADE if abs(x) == 11 else ROBE)
        _round_corners(m, (10 * s, 11 * s), (-2, 2), (13, 17))
        m.put(S + 'LowerArm', 12 * s, 15 * s, -1, 1, 14, 16, GLOVE)
        m.put(S + 'Hand', 16 * s, 17 * s, -1, 1, 14, 16, GLOVE)

        # The pauldron: a lame two thick over the shoulder, its upper half standing out past the
        # lower over the sleeve's bell, its front and back edges turned down beside the arm; and
        # a smaller lame over it, a voxel clear of the hood. Each is rimmed with gold.
        P = S + 'Pauldron'
        m.put(P, 4 * s, 9 * s, -4, 3, 17, 17, PLATE_SHADE)
        m.put(P, 6 * s, 9 * s, -4, -4, 16, 16, PLATE_SHADE)
        m.put(P, 6 * s, 9 * s, 3, 3, 16, 16, PLATE_SHADE)
        m.put(P, 4 * s, 10 * s, -4, 3, 18, 18, lambda x, y, z: GOLD if abs(x) == 10 else PLATE)
        _round_corners(m, (10 * s,), (-4, 3), (18,))
        m.recolor(9 * s, -4, 18, GOLD)
        m.recolor(9 * s, 3, 18, GOLD)
        m.put(P, 5 * s, 8 * s, -3, 2, 19, 19, lambda x, y, z: GOLD if abs(x) == 8 else PLATE)
        m.recolor(6 * s, -3, 19, GOLD_LIGHT)
        m.recolor(6 * s, 2, 19, GOLD_LIGHT)


def _head(m):
    # The hood, its face a voxel back from its frame.
    m.put('Head', -3, 3, -4, 2, 17, 21, ROBE)
    m.put('Head', -3, 3, -5, -5, 17, 17, ROBE)  # under the chin
    for x in (-3, 3):
        m.put('Head', x, x, -5, -5, 18, 21, ROBE)
    face = {
        21: [SKIN] * 5,
        20: [SKIN, EYE, SKIN, EYE, SKIN],
        19: [SKIN] * 5,
        18: [SKIN, MOUTH, MOUTH, MOUTH, SKIN],
    }
    for z, row in face.items():
        for i, c in enumerate(row):
            m.put('Head', i - 2, i - 2, -4, -4, z, z, c)
    m.put('Head', 0, 0, -5, -5, 19, 19, SKIN)  # the nose
    # The hood rounded: its back edges, and the corners of its frame under the chin.
    _round_corners(m, (-3, 3), (2,), range(17, 22))
    for x in (-3, 3):
        m.cut(x, -5, 17)

    # The helmet: a dome over the hood.
    m.put('Head', -3, 3, -4, 2, 22, 24, PLATE)
    for z in (23, 24):
        _round_corners(m, (-3, 3), (-4, 2), (z,))
    for x in (-3, 3):
        for y in (-3, 1):
            m.cut(x, y, 24)
    for x in (-2, 2):
        for y in (-4, 2):
            m.cut(x, y, 24)
    m.put('Head', -2, 2, -3, 1, 25, 25, PLATE)
    _round_corners(m, (-2, 2), (-3, 1), (25,))
    # Its brow: gold scrolls over the eyes, their point between them.
    m.put('Head', -3, 3, -5, -5, 22, 22, lambda x, y, z: GOLD_LIGHT if abs(x) == 2 else GOLD)
    for x in (-3, 3):
        m.put('Head', x, x, -5, -5, 21, 21, GOLD)
    m.put('Head', 0, 0, -5, -5, 21, 21, GOLD_DARK)


def _ornaments(m):
    for s in (-1, 1):
        O = _side(s) + 'Ornament'

        def drum(x, y, z, s=s):
            u, v = abs(x) - 4, y + 1  # across the drum, from its middle
            rim = abs(u) == 2 or abs(v) == 2
            if z == 26:
                return GOLD_DARK
            if z == 29:
                if rim:
                    return GOLD
                return GOLD_LIGHT if u == 0 and v == 0 else ORNAMENT_RED
            if not rim:
                return GOLD
            # The band: red, a gold cord winding round it, one turn in three voxels round.
            around = round(math.degrees(math.atan2(v, u)) / 30.0)
            return GOLD if (around + z) % 3 == 0 else ORNAMENT_RED
        m.put(O, 2 * s, 6 * s, -3, 1, 26, 29, drum)
        _round_corners(m, (2 * s, 6 * s), (-3, 1), (26, 27, 28, 29))


def build_dwarf():
    m = Model()
    _legs(m)
    _skirt(m)
    _torso(m)
    _arms(m)
    _head(m)
    _ornaments(m)
    return m


def check_dwarf(m):
    zs = [p[2] for p in m.colors]
    assert min(zs) == 0 and max(zs) == HEIGHT - 1, (min(zs), max(zs))
    for (x, y, z), c in m.colors.items():
        assert abs(x) <= HALF_X and abs(y) <= HALF_Y, (x, y, z)
        assert m.colors.get((-x, y, z)) == c, ('not symmetric at', (x, y, z))
        b, b2 = m.bones[(x, y, z)], m.bones[(-x, y, z)]
        assert b.replace('Left', 'Right') == b2.replace('Left', 'Right'), ('bones not mirrored', (x, y, z), b, b2)


def _palette(colors):
    order = []
    for c in colors.values():
        if c not in order:
            order.append(c)
    return order


def write_vox(colors, name, offset):
    """Writes [colors] (centred coordinates) as [name].vox, shifted by [offset] into the box."""
    palette = _palette(colors)
    place = {c: i + 1 for i, c in enumerate(palette)}
    shifted = {(x + offset[0], y + offset[1], z + offset[2]): c for (x, y, z), c in colors.items()}
    size = tuple(max(p[i] for p in shifted) + 1 for i in range(3))
    assert min(min(p[i] for p in shifted) for i in range(3)) >= 0
    vox.write(os.path.join(HERE, name + '.vox'), size, {p: place[c] for p, c in shifted.items()},
              [c + (255,) for c in palette])
    return size, len(palette), shifted


def main():
    m = build_dwarf()
    check_dwarf(m)
    size, count, shifted = write_vox(m.colors, 'DwarfC', (HALF_X, FRONT, 0))
    views = ['front_left', 'front', 'side', 'back_right']
    images = [(v, render.render(shifted, v, scale=12)) for v in views]
    render.sheet(images, len(views), cell=(580, 480)).save(os.path.join(HERE, 'Preview.png'))
    print('DwarfC.vox: %d voxels, %d colours, %dx%dx%d' % ((len(m.colors), count) + size))
    if '--bones' in sys.argv:
        out = sys.argv[sys.argv.index('--bones') + 1]
        with open(out, 'w') as f:
            json.dump({'%d,%d,%d' % (x + HALF_X, y + FRONT, z): b for (x, y, z), b in m.bones.items()}, f)


if __name__ == '__main__':
    main()

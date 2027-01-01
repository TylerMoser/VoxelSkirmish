"""The person every Freeman is drawn on: a body with nothing decided but its size, the clothes and gear most of them share, and
what the game's rig needs to know of it all. ../Infantry has the first of them.

Sizes, in voxels, z the height (compare the dwarf's, ../DwarfC): four taller than he is to the eyes, narrower and shallower, with
legs to be seen.

    z 0-4    boots and shins, each leg 4 across and 3 deep, a voxel between them; the toes 2 ahead
    z 5-9    thighs
    z 10-12  hips, 9 across and 5 deep, the belt on their top row
    z 13-19  belly and chest, the same
    z 17-19  arms straight out, 3 by 3: upper arm to 9 from the middle, forearm to 13, hand to 15
    z 20     neck
    z 21-27  head, 7 by 7, the nose a voxel out, the eyes at 24, which is where the game has a unit's
    z 28 up  hair and hats, to 31 at the most

x is to the figure's left, -y its front. Everything on the head but the head itself is on a bone of its own, Hat, so that no hand
or gun is pushed aside by a brim.
"""
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '_tools'))

import dwarves  # noqa: E402  (the region fitting, and the paths of the others)

dwarf = dwarves.dwarf
Model = dwarf.Model

BLUE, BLUE_DARK, BLUE_LIGHT = (52, 80, 122), (38, 60, 94), (78, 110, 156)
LINEN, LINEN_DARK, LINEN_LIGHT = (206, 190, 158), (172, 154, 122), (226, 214, 188)
LEATHER, LEATHER_DARK, LEATHER_LIGHT = (120, 78, 48), (84, 54, 36), (152, 104, 66)
BUFF, BUFF_DARK, BUFF_LIGHT = (184, 146, 92), (152, 116, 70), (206, 172, 118)
BROWN, BROWN_DARK, BROWN_LIGHT = (102, 80, 60), (80, 62, 46), (124, 100, 76)
GREY, GREY_DARK, GREY_LIGHT = (108, 110, 114), (82, 84, 90), (136, 138, 142)
DRAB, DRAB_DARK, DRAB_LIGHT = (126, 118, 90), (98, 92, 70), (150, 142, 112)
OCHRE, OCHRE_DARK, OCHRE_LIGHT = (196, 148, 62), (156, 114, 46), (220, 178, 96)
STEEL, STEEL_DARK, STEEL_LIGHT = (140, 146, 154), (96, 102, 112), (178, 184, 192)
BRASS, BRASS_DARK, BRASS_LIGHT = (202, 146, 64), (142, 98, 44), (234, 193, 109)
BLACK, BLACK_LIGHT = (54, 50, 52), (80, 75, 77)
BOOT, BOOT_DARK, SOLE = (74, 54, 44), (56, 42, 36), (42, 32, 30)
SKIN, SKIN_DARK, MOUTH, EYE = (226, 176, 146), (202, 150, 122), (172, 104, 92), (46, 74, 112)
BROWN_HAIR, BLACK_HAIR = ((96, 66, 46), (78, 52, 36)), ((62, 54, 52), (48, 42, 42))
FAIR_HAIR, RED_HAIR, GREY_HAIR = ((190, 150, 88), (158, 120, 66)), ((148, 80, 42), (126, 67, 36)), ((158, 156, 152), (130, 128, 126))


# --- Drawing ---

def folds(base, dark, every=3):
    """Cloth hanging in folds: every third column in its own shadow."""
    return lambda x, y, z: dark if (abs(x) + abs(y) * 2) % every == every - 1 else base


def quilt(base, dark, light):
    """Padding sewn in columns, lit down the middle of each."""
    return lambda x, y, z: dark if (abs(x) + abs(y)) % 3 == 1 or z % 4 == 3 else light if (abs(x) + abs(y)) % 3 == 0 else base


def mail(x, y, z):
    return (STEEL_DARK, STEEL, STEEL_DARK, STEEL_LIGHT)[(x + y + 2 * (z % 2)) % 4]


def tone(color, x, y, z):
    return color(x, y, z) if callable(color) else color


def trunk(z):
    return 'Hips' if z <= 12 else 'Spine' if z <= 15 else 'Chest'


def both(m, bone, x0, x1, y0, y1, z0, z1, color):
    """A box on either side, on that side's bone; Left's is given."""
    for s in (1, -1):
        m.put(bone if s > 0 else bone.replace('Left', 'Right'), x0 * s, x1 * s, y0, y1, z0, z1, color)


def paint(m, where, color):
    for (x, y, z), bone in m.bones.items():
        if where(bone, x, y, z):
            m.colors[(x, y, z)] = tone(color, x, y, z)


def on(m, x, y, z, color, bone='Hat'):
    """One voxel; one that is the head's already stays the head's."""
    m.colors[(x, y, z)] = tone(color, x, y, z)
    if m.bones.get((x, y, z)) != 'Head' or bone == 'Head':
        m.bones[(x, y, z)] = bone


def disk(m, z, r, color, inner=-1.0, y0=0.0, x0=0.0, deep=1.0, bone='Hat', only=lambda x, y: True):
    """A round of a hat, [deep] times as long front to back as it is wide."""
    for x in range(-9, 10):
        for y in range(-10, 11):
            far = math.hypot(x - x0, (y - y0) / deep)
            if inner < far <= r and only(x, y):
                on(m, x, y, z, color, bone)


# --- The body ---

def person(top, trousers, hair=BROWN_HAIR, boots=(BOOT, BOOT_DARK), sleeve=None, forearm=None, hand=SKIN, belt=LEATHER_DARK, tall=4):
    """Him, dressed no further than colours go: [top] and [trousers] are each a colour or a pattern, [tall] how high his boots are."""
    m = Model()
    for s in (1, -1):
        S = dwarf._side(s)
        m.put(S + 'Foot', s, 4 * s, -3, 1, 0, 0, SOLE)
        m.put(S + 'Foot', s, 4 * s, -3, -2, 1, 1, boots[0])
        m.cut(4 * s, -3, 1)
        m.put(S + 'LowerLeg', s, 4 * s, -1, 1, 1, 4, trousers)
        m.put(S + 'LowerLeg', s, 4 * s, -1, 1, 1, tall, lambda x, y, z: boots[1] if z == tall and tall > 1 else boots[0])
        m.put(S + 'UpperLeg', s, 4 * s, -1, 1, 5, 9, trousers)
        arm(m, s, sleeve or top, forearm or sleeve or top, hand)
    m.put('Hips', -4, 4, -2, 2, 10, 11, trousers)
    m.put('Hips', -4, 4, -2, 2, 12, 12, belt)
    m.put('Spine', -4, 4, -2, 2, 13, 15, top)
    m.put('Chest', -4, 4, -2, 2, 16, 19, top)
    dwarf._round_corners(m, (-4, 4), (-2, 2), range(10, 20))
    m.put('Neck', -2, 2, -2, 2, 20, 20, SKIN_DARK)
    head(m, hair)
    return m


def arm(m, s, upper, lower, hand):
    S = dwarf._side(s)
    m.put(S + 'UpperArm', 5 * s, 9 * s, -1, 1, 17, 19, upper)
    m.put(S + 'LowerArm', 10 * s, 13 * s, -1, 1, 17, 19, lower)
    m.put(S + 'Hand', 14 * s, 15 * s, -1, 1, 17, 19, hand)


def head(m, hair):
    main, dark = hair

    def color(x, y, z):
        strand = dark if (x * 2 + y) % 3 == 0 else main
        if y == -3 and abs(x) <= 2:
            if z >= 26:
                return strand
            if z == 25:
                return dark if abs(x) in (1, 2) else SKIN
            return EYE if z == 24 and abs(x) == 1 else MOUTH if z == 22 and abs(x) <= 1 else SKIN
        if z >= 25:
            return strand
        if abs(x) == 3 and y in (0, 1) and z in (23, 24):
            return SKIN_DARK  # an ear
        return strand if z >= (22 if y >= 2 else 23) else SKIN
    m.put('Head', -3, 3, -3, 3, 21, 27, color)
    dwarf._round_corners(m, (-3, 3), (3,), range(21, 28))
    dwarf._round_corners(m, (-3, 3), (-3,), (21, 27))
    m.put('Head', 0, 0, -4, -4, 23, 23, SKIN)


def crop(m, hair):
    """A head of hair with nothing on it: a row over the skull, its edges off."""
    m.put('Hat', -2, 2, -3, 2, 28, 28, lambda x, y, z: hair[(x * 2 + y) % 3 == 0])
    dwarf._round_corners(m, (-2, 2), (-3, 2), (28,))


def long_hair(m, hair):
    """Down to the collar at the sides and behind."""
    paint(m, lambda b, x, y, z: b == 'Head' and (abs(x) == 3 and y >= -2 or y >= 2), lambda x, y, z: hair[(x + y) % 3 == 0])
    m.put('Head', -2, 2, 3, 3, 20, 20, hair[1])


def stubble(m, color=(188, 142, 118)):
    paint(m, lambda b, x, y, z: b == 'Head' and z in (21, 22) and y <= -1 and not (z == 22 and abs(x) <= 1 and y == -3), color)


def moustache(m, hair):
    m.put('Head', -2, 2, -4, -4, 22, 22, lambda x, y, z: hair[abs(x) == 2])
    m.recolor(0, -3, 22, MOUTH)


def beard(m, hair, low=21):
    """Short and full, along the jaw; [low] takes it down over the collar."""
    paint(m, lambda b, x, y, z: b == 'Head' and z in (21, 22) and y <= 0 and not (z == 22 and x == 0 and y == -3),
          lambda x, y, z: hair[(x + z) % 3 == 0])
    m.put('Head', -2, 2, -4, -4, low, 21, lambda x, y, z: hair[(x + z) % 3 == 0])
    for x in (-2, 2):
        m.put('Head', x, x, -4, -4, 22, 22, hair[0])


# --- Clothes ---

def skirt(m, upper, lower=None, low=4, flare=1, open_=0):
    """What hangs from the belt all round, in the four flaps the rig swings with the legs, their hems from z 6 down to [low]. With
    [open_], that many voxels to either side of the middle are left open in front, as a coat's are."""
    lower = lower or upper
    first = max(1, open_)
    top_low = max(7, low)
    if not open_:
        m.put('Hips', 0, 0, -3, -3, top_low, 11, upper)
        m.put('Hips', -1, 1, -2, -2, top_low, 9, upper)
    m.put('Hips', 0, 0, 3, 3, top_low, 11, upper)
    for s in (1, -1):
        S = dwarf._side(s)
        m.put('Front' + S + 'Flap', first * s, 4 * s, -3, -3, top_low, 11, upper)
        m.put('Front' + S + 'Flap', 5 * s, 5 * s, -2, -1, top_low, 11, upper)
        m.put('Back' + S + 'Flap', s, 4 * s, 3, 3, top_low, 11, upper)
        m.put('Back' + S + 'Flap', 5 * s, 5 * s, 0, 2, top_low, 11, upper)
        if low > 6:
            continue
        m.put('Front' + S + 'Hem', first * s, (4 + flare) * s, -3 - flare, -3 - flare, low, 6, lower)
        m.put('Front' + S + 'Hem', (5 + flare) * s, (5 + flare) * s, -2 - flare, -1, low, 6, lower)
        m.put('Back' + S + 'Hem', s, (4 + flare) * s, 3 + flare, 3 + flare, low, 6, lower)
        m.put('Back' + S + 'Hem', (5 + flare) * s, (5 + flare) * s, 0, 2 + flare, low, 6, lower)
    if low <= 6:
        if not open_:
            m.put('Hips', 0, 0, -3 - flare, -3 - flare, low, 6, lower)
        m.put('Hips', 0, 0, 3 + flare, 3 + flare, low, 6, lower)


def is_skirt(bone, x, y, z):
    return 'Flap' in bone or 'Hem' in bone or bone == 'Hips' and (abs(y) >= 3 or z <= 9)


def belt(m, color, buckle=BRASS, wide=1):
    """Round the outside of whatever he wears, with a plain buckle."""
    for z in range(13 - wide, 13):
        for x in range(-5, 6):
            for y in range(-3, 4):
                if (abs(x) == 5) != (abs(y) == 3):
                    m.put('Hips', x, x, y, y, z, z, color)
    if buckle:
        m.put('Hips', -1, 1, -4, -4, 12, 12, buckle)
        m.put('Hips', 0, 0, -4, -4, 12, 12, BLACK)


def over(m, x, y, z, color):
    """A voxel lying on his trunk, front or back, whatever he has on there."""
    step = -1 if y < 0 else 1
    while (x, y, z) in m.colors:
        y += step
    m.put(trunk(z), x, x, y, y, z, z, color)


def strap(m, side, color, stud=None, wide=2, low=13):
    """Over the shoulder on [side] and down to the other hip, front and back."""
    top = 20
    for z in range(low, top):
        at = round(-4 + 8 * (z - low) / (top - 1 - low))
        for x in range(at, at + wide):
            if abs(x) <= 4:
                for y in (-3, 3):
                    c = stud if stud and y < 0 and x == at and z % 2 == 0 else tone(color, x, y, z)
                    m.put(trunk(z), x * side, x * side, y, y, z, z, c)
    m.put('Chest', 3 * side, 4 * side, -2, 2, 20, 20, color)


def pouch(m, x, color=LEATHER, lid=LEATHER_LIGHT, back=False, wide=2, z=11):
    y = (3, 4) if back else (-4, -3)
    m.put('Hips', x, x + wide - 1, y[0], y[1], z, z + 1, lambda a, b, c: lid if c == z + 1 else color)


def collar(m, color, high=20):
    m.put('Chest', -3, 3, -3, 3, 20, high, color)
    dwarf._round_corners(m, (-3, 3), (-3, 3), range(20, high + 1))
    for z in range(20, high + 1):
        for x in range(-2, 3):
            for y in range(-2, 3):
                if z == 20:
                    m.put('Neck', x, x, y, y, 20, 20, SKIN_DARK)


def scarf(m, color, dark, tail=True):
    m.put('Chest', -3, 3, -3, 3, 20, 20, lambda x, y, z: dark if (x + y) % 3 == 0 else color)
    m.put('Chest', -2, 2, -4, -4, 19, 20, lambda x, y, z: dark if x % 2 else color)
    dwarf._round_corners(m, (-3, 3), (-3, 3), (20,))
    if tail:
        for z in range(16, 19):
            over(m, 2, -3, z, dark if z % 2 else color)
            over(m, 1, -3, z, color)


def shoulders(m, color, edge=None, long=8, sides=True):
    """Over the top of either arm, on the bones the rig tilts with it: a cape's sides, or a plate."""
    edge = edge or color
    for s in (1, -1):
        shoulder(m, s, color, edge, long, sides)


def shoulder(m, s, color, edge=None, long=8, sides=True):
    P = dwarf._side(s) + 'Pauldron'
    edge = edge or color
    m.put(P, 4 * s, long * s, -2, 2, 20, 20, lambda x, y, z: tone(edge if abs(x) == long else color, x, y, z))
    if sides:
        for y in (-2, 2):
            m.put(P, 5 * s, long * s, y, y, 18, 19, lambda x, y, z: tone(edge if abs(x) == long or z == 18 else color, x, y, z))


def cape(m, color, edge, low=16):
    """A short one, over the shoulders and round the chest."""
    for y in (-3, 3):
        m.put('Chest', -4, 4, y, y, low, 19, lambda x, y, z: tone(edge if z == low else color, x, y, z))
        dwarf._round_corners(m, (-4, 4), (y,), (low,))
    m.put('Chest', -4, 4, -2, 2, 20, 20, color)
    shoulders(m, color, edge)


def pack(m, color, lid, low=14, high=19, deep=3):
    m.put('Chest', -3, 3, 3, 2 + deep, low, high, lambda x, y, z: lid if z >= high - 1 or abs(x) == 2 and y == 2 + deep else color)
    dwarf._round_corners(m, (-3, 3), (2 + deep,), range(low, high + 1))
    for s in (1, -1):
        for z in range(15, 20):
            over(m, 3 * s, -3, z, lid)


def roll(m, color, band, y, z, wide=4):
    """A blanket, rolled and strapped across his back."""
    m.put('Chest', -wide, wide, y, y + 1, z, z + 1, lambda a, b, c: band if abs(a) == 2 else tone(color, a, b, c))


def cuffs(m, color, from_=12):
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) >= from_, color)


# --- His rig ---

# What every one of them has of VoxelRig.gd's layouts, and what else, by a bone that he has if he needs it.
PARTS = [('HUMAN_HAT', 'Hat'), ('HUMAN_SHOULDERS', 'Pauldron'), ('HUMAN_SKIRT', 'Flap'), ('HUMAN_TAIL', 'Tail')]


def shifted(m):
    """[his colours, his bones], each by place in the file."""
    move = [{tuple(a + b for a, b in zip(at, dwarves.SHIFT)): v for at, v in held.items()} for held in (m.colors, m.bones)]
    assert all(0 <= a <= 60 and b >= 0 and 0 <= c < 32 for a, b, c in move[0]), 'outside the box a unit fills'
    return move


def layout(m, constant, words='', notes=None, own=()):
    """His layout, as VoxelRig.gd has it: [words] over it, made from the PARTS he has the bones of, and as few regions as put
    every other voxel on the bone it is drawn for, those of each bone under its [notes]. [own] is the lines of what it says of
    bones no one else has, which go before the regions."""
    parts = ['HUMAN'] + [part for part, bone in PARTS if any(bone in held for held in m.bones.values())]
    out = ['## ' + line for line in words.strip().splitlines()]
    out += ['const %s := {' % constant, '\t"from": [%s],' % ', '.join(parts), *own, '\t"regions": [']
    return '\n'.join(out + dwarves.regions(m, parts, notes) + ['\t],', '}']) + '\n'


def recast(m, was, now, where=lambda bone, x, y, z: True):
    """Gives what is drawn in [was] the colour of what it is, where two things were drawn in one: each has its own place in the
    palette (../PALETTE.md)."""
    paint(m, lambda bone, x, y, z: m.colors[(x, y, z)] == was and where(bone, x, y, z), now)


def finish(name, m, layout_, faction=dwarves.palette.FREEMEN):
    """A finished one, in the palette of his [faction]: ../_tools/dwarves.py's finish()."""
    dwarves.finish(name, m, layout_, faction)


def write_all(people, prefix, words):
    """Draws [people], each [name, how he is drawn], into the folder given on the command line: those of the numbers after it, or all."""
    if len(sys.argv) < 2:
        sys.exit(words)
    for number in [int(a) for a in sys.argv[2:]] or range(1, len(people) + 1):
        m, name = people[number - 1][1](), '%s%d' % (prefix, number)
        colors, bones = shifted(m)
        used = sorted(set(colors.values()))
        path = os.path.join(sys.argv[1], name)
        dwarves.palette.vox.write(path + '.vox', tuple(max(at[i] for at in colors) + 1 for i in range(3)),
                                  {at: used.index(c) + 1 for at, c in colors.items()}, [c + (255,) for c in used])
        with open(path + '.json', 'w') as f:
            json.dump({'%d,%d,%d' % at: bone for at, bone in bones.items()}, f)
        with open(path + '.lay', 'w') as f:
            f.write(layout(m, name.upper()))
        print('%d. %s: %d voxels, %d colours, %d tall' % (number, people[number - 1][0], len(colors), len(used), max(at[2] for at in colors) + 1))

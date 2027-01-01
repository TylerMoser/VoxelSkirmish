"""Eight Initiates to choose from, the Dwarven Guilds' basic soldier: the simplest of the dwarves, in cloth, leather and wool
where the Guardian has plate, mail and gold. All have the trimmed beard of ../Beards (1) and the goat horns of ../Helmets
(1), a voxel shorter.

    python make_initiates.py <folder>

Writes Initiate1.vox ... Initiate8.vox into the folder, and beside each an Initiate<n>.json: which bone every voxel is
drawn for.

Each is the dwarf of ../DwarfC with his armour taken off (bare) and clothes put on, so all of them have his body and
joints, and all their rig needs besides his layout in VoxelRig.gd is the horns' part (LAYOUT, below).
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Helmets'))

import make_helmets as helmets  # noqa: E402

beards, dwarf = helmets.beards, helmets.dwarf

GREEN, GREEN_SHADE, GREEN_LIGHT = dwarf.ROBE, dwarf.ROBE_SHADE, helmets.GREEN_LIGHT
LINEN, LINEN_SHADE, LINEN_DARK = (206, 186, 148), (180, 158, 120), (142, 120, 88)
QUILT, QUILT_SHADE, QUILT_LIGHT = (184, 156, 108), (152, 126, 84), (204, 178, 130)
WOOL, WOOL_SHADE, WOOL_LIGHT = (122, 94, 68), (100, 76, 54), (142, 112, 82)
LEATHER, LEATHER_DARK, LEATHER_LIGHT = (120, 78, 48), (84, 54, 36), (152, 104, 66)
FLEECE, FLEECE_SHADE, FLEECE_LIGHT = (208, 192, 160), (188, 170, 136), (224, 210, 182)
IRON, IRON_DARK, IRON_LIGHT = (128, 132, 138), (92, 96, 104), (156, 160, 166)
ROPE, ROPE_DARK = (196, 164, 108), (152, 122, 76)
SKIN = dwarf.SKIN

# What his layout in VoxelRig.gd needs besides DWARF's, for the horns: to paste there for whichever is chosen.
LAYOUT = """
	"from": DWARF,
	"joints": {
		&"LeftOrnament": Vector3(2.5, 25, 2),
		&"RightOrnament": Vector3(-2.5, 25, 2),
	},
	"regions": [
		# The horns' roots, beside the top row of the cap; the rest of them is over it.
		[&"LeftOrnament", Vector3i(20, 4, 25), Vector3i(20, 6, 25)],
		[&"LeftOrnament", Vector3i(19, 4, 25), Vector3i(19, 4, 25)],
		[&"RightOrnament", Vector3i(14, 4, 25), Vector3i(14, 6, 25)],
		[&"RightOrnament", Vector3i(15, 4, 25), Vector3i(15, 4, 25)],
	],
	"turns": {
		&"LeftOrnament": Vector3(-8, 0, -20),
		&"RightOrnament": Vector3(-8, 0, 20),
	},
"""


# --- What all of them share ---

def horns(m):
    """The goat's horns of ../Helmets with a row less: straight up off the brow, curving back to the same point."""
    rows = {25: (-3, -1), 26: (-2, 0), 27: (-1, 0), 28: (0, 1), 29: (1, 1)}
    for z, (y0, y1) in rows.items():
        for y in range(y0, y1 + 1):
            for x in (2, 3) if z < 28 else (3,):
                helmets.put(m, x, y, z, helmets.GOAT_RING if z % 2 else helmets.GOAT)


def bare(beard=beards.trimmed):
    """The dwarf with no plate, mail or gold on him: a green robe and hood, a plain belt, no shoulder plates. With no
    [beard], one is to be drawn once he is dressed."""
    dwarf._ornaments = lambda m: None
    m = dwarf.build_dwarf()
    for (x, y, z), bone in list(m.bones.items()):
        if 'Pauldron' in bone:
            m.cut(x, y, z)
        elif bone in ('Chest', 'Spine') and z >= 12:
            m.recolor(x, y, z, GREEN)
    for x in range(-2, 3):  # the buckle
        for z in (10, 11, 12):
            m.cut(x, -5, z)
    m.cut(0, -5, 21)  # the helmet's brow, down to a straight band
    for x in (-3, 3):
        m.recolor(x, -5, 21, GREEN)
    if beard:
        beard(m)
    return m


def paint(m, where, color):
    """Colours every voxel [where](bone, x, y, z) says, by color(x, y, z) or all the one."""
    for (x, y, z), bone in m.bones.items():
        if where(bone, x, y, z):
            m.colors[(x, y, z)] = color(x, y, z) if callable(color) else color


def both(m, bone, x0, x1, y0, y1, z0, z1, color):
    """A box on either side, on that side's bone; Left's is given."""
    for s in (1, -1):
        m.put(bone if s > 0 else bone.replace('Left', 'Right'), x0 * s, x1 * s, y0, y1, z0, z1, color)


def cloth(base, shade):
    """Cloth hanging in folds: every third column in its own shadow."""
    return lambda x, y, z: shade if (abs(x) + abs(y) * 2) % 3 == 2 else base


def is_torso(bone, x, y, z):
    return bone in ('Chest', 'Spine') and z >= 12


def is_belt(bone, x, y, z):
    return bone == 'Spine' and z in (10, 11)


def is_skirt(bone, x, y, z):
    return 'Flap' in bone or bone == 'Hips' and z >= 7 and y in (-4, -3, 3)


def is_hem(bone, x, y, z):
    return 'Hem' in bone or bone == 'Hips' and z <= 6


def is_sleeve(bone, x, y, z):
    return 'UpperArm' in bone


def is_forearm(bone, x, y, z):
    return 'LowerArm' in bone


def is_hand(bone, x, y, z):
    return bone in ('LeftHand', 'RightHand')


def is_hood(bone, x, y, z):
    return bone == 'Neck' or bone == 'Head' and z <= 21 and (y > -4 or abs(x) == 3 or z == 17 and y == -5 and abs(x) > 2)


def is_cap(bone, x, y, z):
    return bone == 'Head' and z >= 22


def shorten(m):
    """The hem a row higher, and the trousers seen under it."""
    for (x, y, z), bone in list(m.bones.items()):
        if is_hem(bone, x, y, z) and z == 3:
            m.cut(x, y, z)


def cap(m, dome, band):
    paint(m, is_cap, dome)
    paint(m, lambda b, x, y, z: is_cap(b, x, y, z) and z == 22, band)


def buckle(m, color):
    """Smaller than the others', and as plain: a square frame, the belt seen through it."""
    m.put('Spine', -1, 1, -5, -5, 10, 12, color)
    m.cut(0, -5, 11)


def narrow(m):
    """The sleeves taken in on top, at their wide ends and at the shoulder, where a hanging arm turns its corner up: or
    they come through anything thinner than plate over it."""
    for (x, y, z), bone in list(m.bones.items()):
        if 'UpperArm' in bone and (z == 17 or z >= 15 and abs(y) == 2 or z == 16 and abs(x) == 6):
            m.cut(x, y, z)


def under(m, color):
    """What shows between the skirt's flaps where they part, the trousers: the same cloth, in shadow."""
    paint(m, lambda b, x, y, z: b == 'Hips' and z >= 7 and y not in (-4, 3) or 'UpperLeg' in b or 'LowerLeg' in b and z == 3, color)


def shoulders(m, color, top, edge):
    """A soft cap over each shoulder, two thick, its edge turned down over the arm."""
    narrow(m)
    both(m, 'LeftPauldron', 4, 8, -4, 3, 17, 17, color)
    both(m, 'LeftPauldron', 9, 9, -4, 3, 17, 17, edge)
    both(m, 'LeftPauldron', 5, 9, -3, 2, 18, 18, top)
    for y in (-4, 3):
        both(m, 'LeftPauldron', 6, 9, y, y, 16, 16, edge)


def rope(m):
    """A rope for a belt, knotted in front, its two ends hanging."""
    paint(m, lambda b, x, y, z: is_belt(b, x, y, z) and z == 11, lambda x, y, z: ROPE_DARK if (x + y) % 2 else ROPE)
    m.put('Spine', -1, 1, -5, -5, 11, 11, ROPE)
    m.put('Spine', 0, 0, -5, -5, 10, 10, ROPE_DARK)
    for x in (-1, 1):
        m.put('Spine', x, x, -5, -5, 10, 10, ROPE)


def belt(m, color=LEATHER_DARK, light=LEATHER):
    paint(m, is_belt, lambda x, y, z: light if z == 11 else color)


def wraps(m):
    """Strips of linen wound round the forearms, the hands bare."""
    paint(m, is_forearm, lambda x, y, z: LINEN_DARK if abs(x) % 2 else LINEN_SHADE)
    paint(m, is_hand, SKIN)


# --- The eight ---

def tunic(m):
    """The plainest there is: a green wool tunic, a rope round it, a cloth hood and bare hands. No armour at all."""
    shorten(m)
    fold = cloth(GREEN, GREEN_SHADE)
    under(m, GREEN_SHADE)
    paint(m, is_skirt, fold)
    paint(m, is_hem, lambda x, y, z: LINEN_SHADE if z == 4 else fold(x, y, z))
    paint(m, is_sleeve, lambda x, y, z: GREEN_SHADE if abs(x) == 11 else GREEN)
    paint(m, is_belt, GREEN_SHADE)
    rope(m)
    # A linen shirt showing at the neck.
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16 and abs(x) <= 4, GREEN_LIGHT)
    for x, z in ((-1, 16), (0, 16), (1, 16), (0, 15)):
        m.recolor(x, -4, z, LINEN)
    wraps(m)
    cap(m, GREEN, LEATHER)
    paint(m, lambda b, x, y, z: is_cap(b, x, y, z) and z >= 23 and abs(x) == 0, GREEN_SHADE)


def gambeson(m):
    """A long quilted coat, the padding other dwarves wear under their plate, with toggles, and a plain iron cap."""
    def quilt(x, y, z):
        u = x if abs(y) >= 3 else y
        return QUILT_SHADE if u % 2 else QUILT
    under(m, QUILT_SHADE)
    paint(m, lambda *at: is_torso(*at) or is_skirt(*at) or is_hem(*at), quilt)
    paint(m, lambda b, x, y, z: is_hem(b, x, y, z) and z == 3, GREEN)
    paint(m, is_sleeve, lambda x, y, z: QUILT_SHADE if abs(x) % 2 else QUILT)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16 and abs(x) <= 4, QUILT_LIGHT)
    shoulders(m, lambda x, y, z: QUILT_SHADE if abs(x) % 2 else QUILT,
              lambda x, y, z: QUILT if abs(x) % 2 else QUILT_LIGHT, QUILT_SHADE)
    for z in (14, 16):
        m.put('Chest', -1, 1, -5, -5, z, z, LEATHER_DARK)
    belt(m)
    buckle(m, IRON)
    paint(m, lambda b, x, y, z: is_forearm(b, x, y, z) or is_hand(b, x, y, z), LEATHER)
    paint(m, lambda b, x, y, z: is_forearm(b, x, y, z) and abs(x) == 12, LEATHER_LIGHT)
    cap(m, IRON, LEATHER)
    paint(m, lambda b, x, y, z: is_cap(b, x, y, z) and z >= 23 and x == 0, IRON_DARK)


def jerkin(m):
    """A sleeveless leather jerkin laced up the front over a green tunic, with leather shoulders and cap."""
    fold = cloth(GREEN, GREEN_SHADE)
    under(m, GREEN_SHADE)
    paint(m, is_skirt, fold)
    paint(m, is_hem, lambda x, y, z: GREEN_LIGHT if z == 3 else fold(x, y, z))
    paint(m, is_torso, lambda x, y, z: LEATHER_LIGHT if z == 15 and abs(x) > 2 else LEATHER)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16, LEATHER_DARK)
    # Open down the front, a linen shirt at the neck, and a lace across it.
    for z, across in ((16, LINEN), (15, ROPE), (14, LEATHER_DARK), (13, ROPE), (12, LEATHER_DARK)):
        for x in (-1, 0, 1):
            m.recolor(x, -4, z, across if across != LEATHER_DARK or x == 0 else LEATHER)
    shoulders(m, LEATHER, LEATHER, LEATHER_LIGHT)
    belt(m)
    buckle(m, dwarf.GOLD)
    paint(m, lambda b, x, y, z: is_forearm(b, x, y, z) or is_hand(b, x, y, z), LEATHER_DARK)
    paint(m, lambda b, x, y, z: is_forearm(b, x, y, z) and abs(x) in (12, 15), LEATHER)
    cap(m, LEATHER, LEATHER_DARK)
    paint(m, lambda b, x, y, z: is_cap(b, x, y, z) and z >= 23 and x == 0, LEATHER_LIGHT)


def apprentice(m):
    """Straight from the guild's workshop: a leather apron over a linen shirt, its sleeves rolled up, no hood."""
    paint(m, is_torso, lambda x, y, z: LINEN_SHADE if z == 12 else LINEN)
    paint(m, is_sleeve, lambda x, y, z: LINEN_SHADE if abs(x) == 10 else LINEN)
    paint(m, is_forearm, SKIN)
    paint(m, is_hand, LEATHER_DARK)
    paint(m, lambda b, x, y, z: is_forearm(b, x, y, z) and abs(x) == 15, LEATHER_DARK)
    fold = cloth(GREEN, GREEN_SHADE)
    under(m, GREEN_SHADE)
    paint(m, is_skirt, fold)
    paint(m, is_hem, fold)
    # The apron, from the chest to the hem, its bib a voxel out, its straps over the shoulders and crossed behind.
    front = lambda b, x, y, z: y <= -3 and abs(x) <= 5  # noqa: E731
    paint(m, lambda *at: (is_skirt(*at) or is_hem(*at)) and front(*at),
          lambda x, y, z: LEATHER_DARK if z == 3 or x == 0 and z < 9 else LEATHER_LIGHT if z == 6 else LEATHER)
    m.put('Spine', -4, 4, -5, -5, 12, 13, LEATHER)
    m.put('Chest', -3, 3, -5, -5, 14, 15, lambda x, y, z: LEATHER_LIGHT if z == 15 else LEATHER)
    for x in range(-2, 3):
        m.recolor(x, -5, 13, LEATHER_DARK)  # its pocket
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16 and abs(x) in (3, 4), LEATHER_DARK)
    for x in range(-4, 5):
        for z in (12, 13, 14, 15):
            if abs(x) in (z - 11, z - 12):
                m.recolor(x, 3, z, LEATHER_DARK)
    belt(m)
    buckle(m, IRON)
    for s in (-1, 1):  # a pouch on either hip
        m.put('Spine', 4 * s, 5 * s, -5, -5, 10, 11, lambda x, y, z: LEATHER_LIGHT if z == 11 else LEATHER)
    # His own hair in place of the hood, in strands all round.
    paint(m, is_hood, lambda x, y, z: beards.strands(x if y in (-5, 2) else y + 5, y, z))
    paint(m, lambda b, x, y, z: b == 'Neck', SKIN)
    cap(m, LEATHER, LEATHER_DARK)


def mantle(m):
    """A deep hood that falls to a cape over the shoulders, its edge cut in points, over a brown wool habit."""
    shorten(m)
    fold = cloth(WOOL, WOOL_SHADE)
    under(m, WOOL_SHADE)
    narrow(m)
    paint(m, lambda *at: is_skirt(*at) or is_hem(*at), fold)
    paint(m, lambda b, x, y, z: is_hem(b, x, y, z) and z == 4, WOOL_LIGHT)
    paint(m, lambda b, x, y, z: is_torso(b, x, y, z) and z <= 13, WOOL)
    paint(m, is_sleeve, lambda x, y, z: WOOL_SHADE if abs(x) == 11 else WOOL)
    paint(m, is_belt, WOOL_SHADE)
    rope(m)
    # The cape: a voxel out over the chest and back, and over each shoulder.
    m.put('Chest', -4, 4, -5, -5, 14, 16, GREEN)
    m.put('Chest', -4, 4, 4, 4, 14, 16, GREEN)
    m.put('Chest', -4, 4, 3, 3, 16, 16, GREEN)
    for x in range(-4, 5, 2):
        m.put('Spine', x, x, -5, -5, 13, 13, GREEN)
        m.put('Spine', x, x, 4, 4, 13, 13, GREEN)
    both(m, 'LeftPauldron', 4, 9, -4, 3, 17, 18, GREEN)
    both(m, 'LeftPauldron', 6, 9, -4, -4, 16, 16, GREEN_SHADE)
    both(m, 'LeftPauldron', 6, 9, 3, 3, 16, 16, GREEN_SHADE)
    for y in range(-3, 4, 2):
        both(m, 'LeftPauldron', 10, 10, y, y, 18, 18, GREEN_SHADE)
    for s in (-1, 1):
        for y in (-4, 3):
            m.cut(4 * s, y, 18)
            m.cut(9 * s, y, 18)
    wraps(m)
    cap(m, GREEN, LEATHER)
    paint(m, lambda b, x, y, z: is_cap(b, x, y, z) and z >= 23 and x == 0, GREEN_SHADE)


def fleece(m):
    """A sheepskin vest over a green tunic, open in front, and a cap with a fleece brim: a dwarf down from the hills."""
    def wool(x, y, z):
        tuft = (abs(x) * 73856093 ^ (y + 9) * 19349663 ^ z * 83492791) >> 3
        return (FLEECE_SHADE, FLEECE, FLEECE, FLEECE_LIGHT, FLEECE, FLEECE_SHADE, FLEECE)[tuft % 7]
    fold = cloth(GREEN, GREEN_SHADE)
    under(m, GREEN_SHADE)
    paint(m, is_skirt, fold)
    paint(m, is_hem, lambda x, y, z: wool(x, y, z) if z == 3 else fold(x, y, z))
    paint(m, lambda b, x, y, z: is_torso(b, x, y, z) and not (y == -4 and abs(x) <= 1), wool)
    for z in (13, 15):
        m.recolor(0, -4, z, GREEN_SHADE)
    # Its collar, thick, round the neck.
    m.put('Chest', -4, -2, -5, -5, 15, 16, wool)
    m.put('Chest', 2, 4, -5, -5, 15, 16, wool)
    narrow(m)
    both(m, 'LeftPauldron', 4, 9, -4, 3, 17, 17, wool)
    both(m, 'LeftPauldron', 5, 9, -3, 2, 18, 18, wool)
    for y in (-4, 3):
        both(m, 'LeftPauldron', 6, 9, y, y, 16, 16, wool)
    belt(m)
    buckle(m, dwarf.GOLD)
    paint(m, is_forearm, lambda x, y, z: wool(x, y, z) if abs(x) <= 13 else LEATHER)
    paint(m, is_hand, LEATHER)
    cap(m, LEATHER, LEATHER_DARK)
    m.put('Head', -3, 3, -5, -5, 22, 22, wool)
    m.put('Head', -3, 3, 3, 3, 21, 22, wool)
    for x in (-4, 4):
        m.put('Head', x, x, -4, 2, 21, 22, wool)


def recruit(m):
    """Kitted out from the stores: a green tunic, two leather straps crossed over it with a pouch on either hip, leather
    shoulders and an iron cap."""
    fold = cloth(GREEN, GREEN_SHADE)
    under(m, GREEN_SHADE)
    paint(m, is_skirt, fold)
    paint(m, is_hem, lambda x, y, z: LEATHER if z == 3 else fold(x, y, z))
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16, GREEN_LIGHT)
    for z, places in {16: (3, 4), 15: (2, 3), 14: (0, 1), 13: (1, 2), 12: (3, 4)}.items():
        for x in places:
            for s in (-1, 1):
                m.recolor(s * x, -4, z, LEATHER)
                m.recolor(s * x, 3 if z < 16 else 2, z, LEATHER)
    m.recolor(0, -4, 14, LEATHER_DARK)
    shoulders(m, LEATHER, LEATHER, LEATHER_DARK)
    belt(m)
    buckle(m, IRON)
    for s in (-1, 1):
        m.put('Spine', 4 * s, 5 * s, -5, -5, 10, 11, lambda x, y, z: LEATHER_LIGHT if z == 11 else LEATHER)
    paint(m, lambda b, x, y, z: is_forearm(b, x, y, z) or is_hand(b, x, y, z), LEATHER_DARK)
    paint(m, lambda b, x, y, z: is_forearm(b, x, y, z) and abs(x) == 12, LEATHER)
    cap(m, IRON, IRON_DARK)
    paint(m, lambda b, x, y, z: is_cap(b, x, y, z) and z >= 23 and x == 0, IRON_LIGHT)


def vest(m):
    """A short quilted vest in the guilds' green over a loose linen shirt, and a leather cap. No shoulders to it."""
    shorten(m)
    under(m, GREEN_SHADE)

    def quilt(x, y, z):
        u = x if abs(y) >= 3 else y
        return GREEN_SHADE if u % 2 else GREEN_LIGHT if z in (6, 9, 13) else GREEN
    paint(m, lambda *at: is_torso(*at) or is_skirt(*at) or is_hem(*at), quilt)
    paint(m, lambda b, x, y, z: is_hem(b, x, y, z) and z == 4, LEATHER)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16, LINEN)
    m.recolor(0, -4, 15, LINEN)
    paint(m, is_sleeve, lambda x, y, z: LINEN_SHADE if abs(x) == 11 or z == 14 else LINEN)
    paint(m, is_forearm, lambda x, y, z: LEATHER_LIGHT if abs(x) in (12, 15) else LEATHER)
    paint(m, is_hand, SKIN)
    belt(m)
    buckle(m, dwarf.GOLD)
    cap(m, LEATHER, LEATHER_DARK)


INITIATES = [tunic, gambeson, jerkin, apprentice, mantle, fleece, recruit, vest]


def build(clothes):
    m = bare()
    clothes(m)
    horns(m)
    return m


def check(m, name):
    for (x, y, z), color in m.colors.items():
        assert abs(x) <= dwarf.HALF_X and y >= -dwarf.FRONT and 0 <= z < 32, (name, x, y, z)
        assert m.colors.get((-x, y, z)) == color, (name, 'not symmetric at', (x, y, z))
        ours, theirs = m.bones[(x, y, z)], m.bones[(-x, y, z)]
        assert ours.replace('Left', 'Right') == theirs.replace('Left', 'Right'), (name, 'bones not mirrored', (x, y, z))


def main():
    folder = os.path.abspath(sys.argv[1])
    dwarf.HERE = folder
    for number, clothes in enumerate(INITIATES, 1):
        m = build(clothes)
        check(m, clothes.__name__)
        name = 'Initiate%d' % number
        size, count, _ = dwarf.write_vox(m.colors, name, (dwarf.HALF_X, dwarf.FRONT, 0))
        with open(os.path.join(folder, name + '.json'), 'w') as f:
            json.dump({'%d,%d,%d' % (x + dwarf.HALF_X, y + dwarf.FRONT, z): b for (x, y, z), b in m.bones.items()}, f)
        print('%s, %s: %d voxels, %d colours, %dx%dx%d' % ((name, clothes.__name__, len(m.colors), count) + size))


if __name__ == '__main__':
    main()

"""Fifteen Breakers to choose from, the Dwarven Guilds' melee specialist: no armour to speak of, strong arms, heavy fists, and
in a hurry to use them.

    python make_breakers.py <folder>
    python make_breakers.py --layout <number>

The first writes Breaker1.vox ... Breaker15.vox into the folder, and beside each a Breaker<n>.json: which bone every voxel is
drawn for. The second prints the layout one needs in VoxelRig.gd, to paste there.

Each is the dwarf of ../DwarfC with his armour off, dressed from what ../Initiates and ../Guildgunners have and what is here,
with a beard of ../Beards and mostly the horns of ../Guildgunners/make_greatcoats.py.
"""
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Guildgunners'))

import make_greatcoats as coats  # noqa: E402

gunners, wear, helmets, beards, dwarf = coats.gunners, coats.wear, coats.helmets, coats.beards, coats.dwarf
paint, both, on, skirts = wear.paint, wear.both, gunners.on, gunners.skirts
GREEN, GREEN_SHADE, GREEN_LIGHT = wear.GREEN, wear.GREEN_SHADE, wear.GREEN_LIGHT
LINEN, LINEN_SHADE, LINEN_DARK = wear.LINEN, wear.LINEN_SHADE, wear.LINEN_DARK
LEATHER, LEATHER_DARK, LEATHER_LIGHT = wear.LEATHER, wear.LEATHER_DARK, wear.LEATHER_LIGHT
IRON, IRON_DARK, IRON_LIGHT = wear.IRON, wear.IRON_DARK, wear.IRON_LIGHT
BLACK, BLACK_LIGHT, BRASS, BRASS_LIGHT, BRASS_DARK = (gunners.BLACK, gunners.BLACK_LIGHT, gunners.BRASS, gunners.BRASS_LIGHT,
                                                      gunners.BRASS_DARK)
GOLD, IVORY, IVORY_SHADE = dwarf.GOLD, gunners.IVORY, gunners.IVORY_SHADE
SKIN, SKIN_SHADE = dwarf.SKIN, (202, 150, 122)
WOAD = (54, 100, 138)
BEAR, BEAR_SHADE, BEAR_LIGHT = (100, 72, 50), (80, 56, 40), (126, 94, 66)
BEAR_PALE = (172, 136, 98)
BRONZE, BRONZE_SHADE, BRONZE_LIGHT = (188, 134, 64), (142, 96, 46), (230, 182, 104)
EMBER, EMBER_LIGHT = (232, 110, 36), (252, 184, 78)

AUBURN, BROWN, SABLE, GREY, BLOND = gunners.AUBURN, gunners.BROWN, gunners.SABLE, gunners.GREY, gunners.BLOND
FLAME = ((206, 98, 38), (172, 76, 30), (236, 140, 62))

NATURAL = helmets.HORN, helmets.HORN_RIDGE, helmets.HORN_TIP
DARK = gunners.DARK_HORN
PALE = (208, 192, 160), (178, 158, 122), (110, 92, 74)
STEEL = (152, 158, 168), (108, 114, 126), (206, 210, 216)
SOOT = (62, 54, 52), (46, 40, 40), EMBER


def horns(m, kind, colors):
    """A pair of the Greatcoat's horns, in these colours: [horn, its ridges, its tip]."""
    kept = coats.HORN, coats.RIDGE, coats.TIP
    coats.HORN, coats.RIDGE, coats.TIP = colors
    rig = kind(m)
    coats.HORN, coats.RIDGE, coats.TIP = kept
    return rig


def tone(color, x, y, z):
    """A colour, or a pattern's at that voxel."""
    return color(x, y, z) if callable(color) else color


# --- His arms and chest ---

def arm(m, s, color, shade):
    """His own arm in place of a sleeve: a shoulder, a thick upper arm and a thick forearm."""
    side = 'Left' if s > 0 else 'Right'
    for at, bone in list(m.bones.items()):
        if bone == side + 'UpperArm':
            m.cut(*at)
    m.put(side + 'UpperArm', 6 * s, 11 * s, -1, 1, 14, 16, color)
    m.put(side + 'UpperArm', 7 * s, 9 * s, -2, 2, 13, 17, lambda x, y, z: shade if z == 13 else color)
    m.put(side + 'LowerArm', 12 * s, 13 * s, -2, 2, 13, 17, lambda x, y, z: shade if z == 13 else color)
    for x in (7, 8, 9, 12, 13):
        dwarf._round_corners(m, (x * s,), (-2, 2), (13, 17))
    paint(m, lambda b, x, y, z: b in (side + 'LowerArm', side + 'Hand') and abs(x) >= 14 or b == side + 'LowerArm' and abs(y) < 2
          and 13 < z < 17, color)


def bare_arms(m, color=SKIN, shade=SKIN_SHADE):
    for s in (-1, 1):
        arm(m, s, color, shade)


def bare_chest(m):
    paint(m, wear.is_torso, SKIN)
    for z in range(12, 16):
        m.recolor(0, -4, z, SKIN_SHADE)
        m.recolor(0, 3, z, SKIN_SHADE)
    for x in (1, 2, 3, 4):
        for s in (-1, 1):
            m.recolor(x * s, -4, 13, SKIN_SHADE)
            m.recolor(x * s, 3, 13, SKIN_SHADE) if x < 3 else None


def bracers(m, color, edge, to=14, hands=None):
    """From the wrist (x 15) back to [to], the edges in another colour."""
    paint(m, lambda b, x, y, z: b.endswith('LowerArm') and abs(x) >= to, lambda x, y, z: edge if abs(x) in (to, 15) else color)
    if hands:
        paint(m, wear.is_hand, hands)


def fists(m, color, shade, light, huge=False):
    """Great gauntlets, five voxels through, or seven, their knuckles studded."""
    r = 3 if huge else 2
    for s in (-1, 1):
        side = 'Left' if s > 0 else 'Right'
        m.put(side + 'LowerArm', (13 if huge else 12) * s, 15 * s, -r, r, 15 - r, 15 + r,
              lambda x, y, z: light if abs(x) == 12 or huge and abs(x) == 13 else shade if abs(x) == 15 else color)
        m.put(side + 'Hand', 16 * s, 17 * s, -r, r, 15 - r, 15 + r,
              lambda x, y, z: light if abs(x) == 17 and z in (14, 16) and y in (-1, 1) else shade if huge and abs(x) == 17 and y == 0 else color)
        dwarf._round_corners(m, tuple(x * s for x in range(13 if huge else 12, 18)), (-r, r), (15 - r, 15 + r))


def band(m, side, color, wide=2, out=True):
    """A strap across him from his left shoulder (side 1) or his right to the other hip, in front and behind."""
    for z in range(12, 17):
        first = (z - 12) * 2 - 4 - wide // 2
        for i in range(wide):
            x = first + i
            if abs(x) > (4 if z == 16 else 5):
                continue
            c = color(x, z) if callable(color) else color
            if out:
                m.put(gunners.torso_bone(z), side * x, side * x, -5, -5, z, z, c)
            else:
                m.recolor(side * x, -4, z, c)
            m.recolor(side * x, 3 if z < 16 else 2, z, c)


def shoulder(m, s, color, shade, light, high=True):
    """One plate or pad over a shoulder."""
    side = 'Left' if s > 0 else 'Right'
    for (x, y, z), bone in list(m.bones.items()):
        if bone == side + 'UpperArm' and (z == 17 or z >= 15 and abs(y) == 2 or z == 16 and abs(x) == 6):
            m.cut(x, y, z)
    bone = side + 'Pauldron'
    m.put(bone, 4 * s, 9 * s, -4, 3, 17, 17, lambda x, y, z: tone(light if abs(x) == 9 else color, x, y, z))
    m.put(bone, 5 * s, 9 * s, -3, 2, 18, 18, color)
    if high:
        m.put(bone, 5 * s, 8 * s, -2, 1, 19, 19, light)
    for y in (-4, 3):
        m.put(bone, 6 * s, 9 * s, y, y, 16, 16, shade)


def big_buckle(m, color):
    """Broad and plain, a voxel wider than the others'."""
    m.put('Spine', -2, 2, -5, -5, 10, 12, color)
    for x in (-1, 0, 1):
        m.cut(x, -5, 11)


# --- His head ---

def own_hair(m):
    """No hood: his hair, in strands all round."""
    paint(m, wear.is_hood, lambda x, y, z: beards.strands(x if y in (-5, 2) else y + 5, y, z))
    paint(m, lambda b, x, y, z: b == 'Head' and z == 17 and y == -5 and abs(x) <= 2, SKIN)
    paint(m, lambda b, x, y, z: b == 'Neck', SKIN)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16 and abs(x) <= 4, SKIN)


def shaved(m):
    """No hood, no helmet, no hair but what stands on top."""
    for (x, y, z), bone in list(m.bones.items()):  # the hood's rim round his face, and the helmet's crown
        if bone == 'Head' and (y == -5 and z >= 19 or z == 25 or z == 24 and (abs(x) == 3 or y in (-4, 2))):
            m.cut(x, y, z)
    paint(m, lambda *at: wear.is_hood(*at) or wear.is_cap(*at), SKIN)
    paint(m, lambda b, x, y, z: b == 'Neck' or b == 'Chest' and z == 16 and abs(x) <= 4, SKIN)
    for s in (-1, 1):
        for z in (19, 20):
            on(m, 4 * s, -1, z, SKIN_SHADE)
        for x in (1, 2):
            on(m, x * s, -5, 21, beards.HAIR_SHADE)


def mane(m):
    """A crest of his own hair from brow to nape, stiff with grease."""
    tall = {-5: 2, -4: 4, -3: 5, -2: 6, -1: 6, 0: 6, 1: 6, 2: 6, 3: 5}
    for y, height in tall.items():
        for x in (-1, 0, 1):
            under = [z for z in range(17, 26) if m.bones.get((x, y, z)) == 'Head']
            z0 = under[-1] + 1 if under else {-5: 23, 3: 20}[y]
            top = z0 + height - abs(x)
            for z in range(z0, top):
                on(m, x, y, z, beards.HAIR_LIGHT if z == top - 1 else beards.HAIR_SHADE if (y + z) % 3 == 0 else beards.HAIR)


def kerchief(m, color, shade):
    """Tied round his head, the knot and its two ends behind."""
    paint(m, wear.is_cap, lambda x, y, z: shade if z == 22 else color)
    for x in (-1, 0, 1):
        on(m, x, 3, 22, color)
    for z in (20, 21):
        on(m, -1, 3, z, shade)
        on(m, 1, 3, z, shade)
    on(m, -1, 3, 19, shade)


def bear_head(m):
    """A bear's, its jaw over his brow, its hide down his back."""
    fur = gunners.tufts(BEAR, BEAR_SHADE, BEAR_LIGHT)
    paint(m, lambda *at: wear.is_hood(*at) or wear.is_cap(*at), fur)
    for x in range(-4, 5):
        for y in range(-5, 3):
            for z in range(23, 27):
                if m.bones.get((x, y, z)) == 'Head' or abs(x) == 4 and (y in (-5, 2) or z == 26) or z == 26 and y in (-5, 2):
                    continue
                on(m, x, y, z, fur(x, y, z))
    for x in range(-2, 3):  # the muzzle
        for y in (-7, -6):
            for z in (23, 24):
                if abs(x) == 2 and (y == -7 or z == 24):
                    continue
                on(m, x, y, z, BEAR_PALE)
    on(m, 0, -7, 24, BLACK)
    for s in (-1, 1):
        on(m, s, -7, 22, IVORY)
        on(m, 2 * s, -6, 22, IVORY)
        on(m, 2 * s, -5, 25, BLACK)
        for x, z in ((2, 27), (3, 27), (4, 27), (3, 28), (4, 28)):
            on(m, x * s, 0, z, BEAR_LIGHT if x < 4 and z == 27 else BEAR)
            on(m, x * s, 1, z, BEAR_SHADE)
    # The hide, and its paws over his shoulders.
    for z in range(10, 18):
        half = 4 if z > 12 else 3
        m.put(gunners.torso_bone(z), -half, half, 4, 4, z, z, fur)
    m.put('Chest', -4, 4, 3, 3, 16, 17, fur)
    for s in (-1, 1):
        shoulder(m, s, fur, BEAR_SHADE, fur)
        m.put('Chest', 4 * s, 5 * s, -5, -5, 14, 15, fur)
        m.put('Spine', 4 * s, 5 * s, -5, -5, 13, 13, IVORY)


def skull(m):
    """A great ram's skull on his brow, its muzzle down between his eyes."""
    wear.cap(m, LEATHER_DARK, LEATHER_DARK)
    for x in range(-3, 4):
        for z in range(22, 28):
            if abs(x) == 3 and z in (22, 26, 27) or abs(x) == 2 and z == 27:
                continue
            on(m, x, -5, z, IVORY_SHADE)
            on(m, x, -6, z, IVORY if (x + z) % 5 else IVORY_SHADE)
    for z in (20, 21, 22, 23):
        for x in (-1, 0, 1):
            if z == 20 and x:
                continue
            on(m, x, -7, z, IVORY)
    for s in (-1, 1):
        on(m, 2 * s, -6, 24, BLACK)
        on(m, 2 * s, -6, 23, BLACK)
        on(m, s, -7, 21, BLACK_LIGHT)
    for y in range(-4, 2):  # the back of it, over the cap
        for x in (-1, 0, 1):
            on(m, x, y, 26, IVORY_SHADE if x else IVORY)


def mask(m, plate, edge):
    """A steel face over his own, slits for his eyes."""
    for x in range(-2, 3):
        for z in range(17, 22):
            on(m, x, -5, z, BLACK if z == 20 and abs(x) in (1, 2) else edge if z == 21 or x == 0 else plate)
    on(m, 0, -6, 19, edge)
    on(m, 0, -6, 20, edge)
    for s in (-1, 1):
        for z in range(18, 22):
            m.recolor(3 * s, -5, z, edge)


# --- The fifteen ---

def berserker(m):
    """Bare to the belt and painted with woad, a strap across him, fur at his hem: an old ram's horns, a wild beard."""
    skirts(m, GREEN, GREEN_SHADE, BEAR_LIGHT)
    fur = gunners.tufts(BEAR, BEAR_SHADE, BEAR_LIGHT)
    paint(m, lambda b, x, y, z: wear.is_hem(b, x, y, z) and z in (3, 4), fur)
    bare_chest(m)
    bare_arms(m)
    for s in (-1, 1):  # woad: bars down his ribs and back, rings round his arms
        for x, z in ((3, 15), (4, 14), (5, 13), (3, 13), (4, 12)):
            m.recolor(x * s, -4, z, WOAD)
            m.recolor(x * s, 3, z, WOAD)
        paint(m, lambda b, x, y, z: b.endswith('UpperArm') and abs(x) in (8, 10), WOAD)
    wear.belt(m)
    big_buckle(m, IRON)
    bracers(m, LEATHER, LEATHER_DARK)
    own_hair(m)
    wear.cap(m, LEATHER, LEATHER_DARK)
    beards.bushy(m)
    for x in (-2, 2):
        m.recolor(x, -4, 19, WOAD)
        m.recolor(x, -4, 20, WOAD)
    return horns(m, coats.great_ram, NATURAL)


def smith(m, beard=beards.forked, horn=coats.half_curl):
    """From the forge: a scorched apron over bare shoulders, long gauntlets, a hammer through his belt behind; with this
    [beard], and this [horn] of make_greatcoats.py."""
    skirts(m, GREEN, GREEN_SHADE, GREEN_LIGHT)
    bare_chest(m)
    bare_arms(m)
    front = lambda y, x: y <= -3 and abs(x) <= 5  # noqa: E731
    paint(m, lambda b, x, y, z: (wear.is_skirt(b, x, y, z) or wear.is_hem(b, x, y, z)) and front(y, x),
          lambda x, y, z: BLACK if (x * 7 + z * 5) % 11 == 0 else LEATHER_DARK)
    m.put('Spine', -4, 4, -5, -5, 12, 13, LEATHER_DARK)
    m.put('Chest', -3, 3, -5, -5, 14, 15, lambda x, y, z: LEATHER if z == 15 else LEATHER_DARK)
    for x, z in ((3, 16), (4, 16)):
        for s in (-1, 1):
            m.recolor(x * s, -4, z, LEATHER_DARK)
    for x in range(-4, 5):
        for z in (12, 13, 14, 15):
            if abs(x) == 3:
                m.recolor(x, 3, z, LEATHER_DARK)
    wear.belt(m, BLACK, BLACK_LIGHT)
    big_buckle(m, BRASS)
    m.put('Spine', -2, 2, 4, 5, 12, 13, lambda x, y, z: IRON_LIGHT if abs(x) == 2 else IRON_DARK if x == 0 else IRON)  # the hammer
    m.put('Chest', -2, 2, 4, 5, 14, 14, lambda x, y, z: IRON_LIGHT if abs(x) == 2 else IRON_DARK if x == 0 else IRON)
    m.put('Spine', 0, 0, 4, 4, 9, 11, LEATHER_LIGHT)
    fists(m, LEATHER, LEATHER_DARK, LEATHER_LIGHT)
    own_hair(m)
    wear.cap(m, LEATHER_DARK, BLACK)
    beard(m)
    return horns(m, horn, DARK)


def ironfists(m):
    """A sleeveless green tunic, and great fists of iron."""
    skirts(m, GREEN, GREEN_SHADE, IRON)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16, LEATHER)
    for z in (13, 14, 15):
        m.recolor(0, -4, z, LEATHER)
    bare_arms(m)
    wear.belt(m)
    big_buckle(m, IRON_LIGHT)
    fists(m, IRON, IRON_DARK, IRON_LIGHT, True)
    wear.cap(m, IRON, IRON_DARK)
    beards.rounded(m)
    return horns(m, coats.wide_ram, NATURAL)


def bearhide(m):
    """In the hide of a bear he killed, its head on his."""
    skirts(m, LEATHER, LEATHER_DARK, BEAR)
    paint(m, wear.is_torso, GREEN)
    bare_arms(m)
    wear.belt(m)
    big_buckle(m, IRON)
    bracers(m, LEATHER, LEATHER_DARK, 12)
    beards.bushy(m)
    bear_head(m)


def skullhelm(m):
    """A great ram's skull for a helmet, horns and all, over dark leather and fur."""
    fur = gunners.tufts(gunners.FUR, gunners.FUR_SHADE, gunners.FUR_LIGHT)
    skirts(m, GREEN, GREEN_SHADE, IVORY_SHADE)
    paint(m, wear.is_torso, LEATHER_DARK)
    bare_arms(m)
    for s in (-1, 1):
        shoulder(m, s, fur, gunners.FUR_SHADE, fur)
    m.put('Chest', -4, 4, 3, 3, 15, 17, fur)
    for x in (-3, -1, 1, 3):  # a string of teeth
        m.recolor(x, -4, 15 if abs(x) == 3 else 14, IVORY)
    wear.belt(m)
    big_buckle(m, IVORY)
    bracers(m, LEATHER, IVORY_SHADE)
    beards.pointed(m)
    skull(m)
    return horns(m, coats.great_ram, PALE)


def charger(m):
    """All behind one shoulder: a studded iron plate to lead with, and steel horns that curl forward."""
    skirts(m, GREEN, GREEN_SHADE, IRON_DARK)
    paint(m, wear.is_torso, lambda x, y, z: LEATHER_DARK if z == 14 else LEATHER)
    arm(m, -1, SKIN, SKIN_SHADE)
    shoulder(m, 1, IRON, IRON_DARK, IRON_LIGHT)
    for x, y in ((6, -2), (6, 1), (8, -2), (8, 1)):
        for z in (19, 20):
            m.put('LeftPauldron', x, x, y, y, z, z, IRON_LIGHT)
        m.put('LeftPauldron', x, x, y, y, 20, 20, IVORY)
    band(m, 1, LEATHER_DARK, 3)
    wear.belt(m)
    big_buckle(m, IRON)
    gunners.gloves(m, LEATHER_DARK, IRON)
    paint(m, lambda b, x, y, z: b == 'RightLowerArm' and abs(x) <= 13, SKIN)
    wear.cap(m, IRON, IRON_DARK)
    beards.forked(m)
    return horns(m, coats.forward_ram, STEEL)


def firebrand(m):
    """No helmet, no shirt, no fear: a crest of flaming hair, woad down his face and arms, gold rings on his arms."""
    skirts(m, GREEN, GREEN_SHADE, GOLD)
    bare_chest(m)
    bare_arms(m)
    band(m, -1, LEATHER, 2)
    for x, z in ((3, 14), (4, 14), (4, 15), (3, 12), (4, 12)):
        m.recolor(-x, -4, z, WOAD)
        m.recolor(x, 3, z, WOAD)
        m.recolor(-x, 3, z, WOAD)
    paint(m, lambda b, x, y, z: b.endswith('UpperArm') and abs(x) == 11, GOLD)
    paint(m, lambda b, x, y, z: b == 'LeftUpperArm' and x in (7, 9), WOAD)
    wear.belt(m)
    big_buckle(m, GOLD)
    bracers(m, LEATHER, GOLD)
    shaved(m)
    beards.pointed(m)
    mane(m)
    for x in (-1, 1):
        m.recolor(x, -4, 19, WOAD)
        m.recolor(2 * x, -4, 19, WOAD)


def chain(m, side):
    """Of links as wide as his thumb, from one shoulder to the other hip, in front and behind."""
    for z in range(12, 17):
        first = (z - 12) * 2 - 5
        links = range(first, first + 4) if z % 2 else range(first + 1, first + 3)
        for x in links:
            if abs(x) > (4 if z == 16 else 5):
                continue
            c = IRON_DARK if not z % 2 else IRON_LIGHT if x in (first, first + 3) else IRON
            for y in (-5, 4 if z < 16 else 3):
                m.put(gunners.torso_bone(z), side * x, side * x, y, y, z, z, c)


def chainbreaker(m):
    """In the chains he broke: one slung across him, more wound round his arms, the shackles still on."""
    skirts(m, GREEN, GREEN_SHADE, LEATHER)
    bare_chest(m)
    bare_arms(m)
    chain(m, 1)
    wear.belt(m)
    big_buckle(m, IRON)
    for s in (-1, 1):
        side = 'Left' if s > 0 else 'Right'
        paint(m, lambda b, x, y, z: b == side + 'LowerArm' and abs(x) == 13, lambda x, y, z: IRON_DARK if (y + z) % 2 else IRON_LIGHT)
        paint(m, lambda b, x, y, z: b == side + 'UpperArm' and abs(x) in (9, 11), lambda x, y, z: IRON_DARK if (y + z) % 2 else IRON_LIGHT)
        m.put(side + 'LowerArm', 14 * s, 15 * s, -2, 2, 13, 17, lambda x, y, z: IRON_DARK if y == 0 else IRON)
        dwarf._round_corners(m, (14 * s, 15 * s), (-2, 2), (13, 17))
    wear.cap(m, IRON, IRON_DARK)
    beards.trimmed(m)
    return horns(m, coats.ram, NATURAL)


def ironface(m):
    """A steel mask with a beard of brass, a goat's horns, and iron on his shoulders."""
    skirts(m, GREEN, GREEN_SHADE, BRASS_DARK)
    paint(m, wear.is_torso, lambda x, y, z: BLACK_LIGHT if (x if abs(y) > 2 else y) % 2 else BLACK)
    for s in (-1, 1):
        shoulder(m, s, IRON, IRON_DARK, BRASS)
    wear.belt(m)
    big_buckle(m, BRASS)
    gunners.gloves(m, BLACK, BRASS_DARK)
    wear.cap(m, IRON, BRASS)
    mask(m, IRON, IRON_LIGHT)
    beards.rounded(m)
    mask(m, IRON, IRON_LIGHT)
    beards.hair(m, 0, 3, -6, -6, 17, 17)
    return horns(m, coats.short_goat, DARK)


def quarryman(m):
    """Straight from the rock face: shirt open, sleeves rolled, a kerchief round his head."""
    skirts(m, WOOL, WOOL_SHADE, LEATHER)
    paint(m, wear.is_torso, lambda x, y, z: LINEN_SHADE if z == 12 else LINEN)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16, LINEN_SHADE)
    for x, z in ((0, 16), (-1, 16), (1, 16), (0, 15), (-1, 15), (1, 15), (0, 14)):
        m.recolor(x, -4, z, SKIN)
    bare_arms(m)
    paint(m, lambda b, x, y, z: b.endswith('UpperArm') and abs(x) <= 8, lambda x, y, z: LINEN_SHADE if abs(x) == 8 else LINEN)
    for s in (-1, 1):
        for z in range(12, 17):  # braces
            m.recolor(3 * s, -4, z, LEATHER_DARK)
            m.recolor(3 * s, 3 if z < 16 else 2, z, LEATHER_DARK)
    wear.belt(m)
    big_buckle(m, IRON)
    bracers(m, LEATHER, LEATHER_DARK, 14, LEATHER)
    own_hair(m)
    kerchief(m, GREEN, GREEN_SHADE)
    beards.great(m)


WOOL, WOOL_SHADE = wear.WOOL, wear.WOOL_SHADE


def bruiser(m):
    """A short shirt of mail, bare arms, a bull's horns: a tavern brawl in iron."""
    skirts(m, GREEN, GREEN_SHADE, LEATHER)
    mail = lambda x, y, z: dwarf._scale(x if abs(y) >= 3 else y, z)  # noqa: E731
    paint(m, wear.is_torso, mail)
    paint(m, wear.is_skirt, mail)
    bare_arms(m)
    paint(m, lambda b, x, y, z: b.endswith('UpperArm') and abs(x) <= 8, lambda x, y, z: dwarf._scale(abs(x), z + y))
    wear.belt(m)
    big_buckle(m, GOLD)
    bracers(m, LEATHER, LEATHER_DARK, 12)
    wear.cap(m, IRON, IRON_DARK)
    beards.rounded(m)
    helmets.bull(m)
    return {'joint': (3.5, 23, 0.5), 'turn': (0, 0, 0)}


def headsman(m):
    """A black hood and black leather, bare arms, a goat's horns."""
    skirts(m, BLACK, (42, 38, 40), GREEN)
    paint(m, wear.is_torso, lambda x, y, z: IRON if (x + z) % 4 == 0 and z in (13, 15) and y in (-4, 3) else BLACK)
    bare_arms(m)
    for s in (-1, 1):
        shoulder(m, s, BLACK, (42, 38, 40), BLACK_LIGHT)
    m.put('Chest', -4, 4, 3, 3, 16, 17, BLACK_LIGHT)
    wear.belt(m, GREEN_SHADE, GREEN)
    big_buckle(m, IRON)
    bracers(m, BLACK, IRON_DARK, 13, BLACK)
    beards.goatee(m)
    gunners.deep_hood(m, lambda x, y, z: BLACK_LIGHT if x == 0 and z > 21 else BLACK)
    return horns(m, coats.long_goat, NATURAL)


def plaid(x, y, z):
    u = x if abs(y) >= 3 else y
    across, down = u % 4 == 0, z % 3 == 0
    return (212, 176, 88) if across and down else GREEN_LIGHT if across else GREEN_SHADE if down else GREEN


def highlander(m):
    """A great plaid in the guild's green, kilt and sash of a piece, over a loose shirt."""
    skirts(m, GREEN, GREEN_SHADE, GREEN)
    paint(m, lambda *at: wear.is_skirt(*at) or wear.is_hem(*at), plaid)
    paint(m, wear.is_torso, lambda x, y, z: LINEN_SHADE if z == 12 else LINEN)
    bare_arms(m)
    paint(m, lambda b, x, y, z: b.endswith('UpperArm') and abs(x) <= 9, lambda x, y, z: LINEN_SHADE if abs(x) == 9 else LINEN)
    band(m, 1, lambda x, z: plaid(x, -4, z), 4)
    for (x, y, z), bone in list(m.bones.items()):  # over his left shoulder, pinned
        if bone == 'LeftUpperArm' and (z == 17 or z == 16 and x == 6):
            m.cut(x, y, z)
    m.put('LeftPauldron', 4, 8, -4, 3, 17, 17, plaid)
    m.put('LeftPauldron', 5, 7, -3, 2, 18, 18, plaid)
    m.put('LeftPauldron', 6, 8, 3, 3, 14, 16, plaid)
    m.put('Chest', 3, 4, -6, -6, 15, 16, BRASS_LIGHT)
    wear.belt(m)
    big_buckle(m, BRASS)
    bracers(m, LEATHER, LEATHER_DARK)
    own_hair(m)
    wear.cap(m, GREEN, LEATHER)
    beards.forked(m)
    return horns(m, coats.spread_goat, PALE)


def forgeborn(m):
    """Black iron with the forge still in it: ember in every seam and at the tip of each horn."""
    seam = lambda x, y, z: EMBER if z == 14 and abs(x) in (2, 3) or z == 13 and abs(x) == 1 or z == 15 and abs(x) == 4 else BLACK  # noqa: E731
    skirts(m, GREEN_SHADE, (24, 50, 34), EMBER)
    paint(m, wear.is_torso, seam)
    for s in (-1, 1):
        shoulder(m, s, BLACK, BLACK, BLACK_LIGHT)
        for y in (-2, 0):
            m.recolor(7 * s, y, 19, EMBER)
            m.recolor(6 * s, y + 1, 19, EMBER_LIGHT)
    wear.belt(m, BLACK_LIGHT, BLACK)
    big_buckle(m, EMBER)
    fists(m, BLACK, BLACK_LIGHT, EMBER)
    wear.cap(m, BLACK, BLACK_LIGHT)
    kept = beards.GOLD, beards.GOLD_LIGHT
    beards.GOLD, beards.GOLD_LIGHT = EMBER, EMBER_LIGHT
    beards.great(m)
    beards.GOLD, beards.GOLD_LIGHT = kept
    return horns(m, coats.small_ram, SOOT)


def pitfighter(m):
    """Out of the fighting pits: bronze down one arm and on his head, the other arm bare."""
    skirts(m, GREEN, GREEN_SHADE, BRONZE)
    bare_chest(m)
    band(m, 1, LEATHER_DARK, 3)
    bare_arms(m)
    shoulder(m, 1, BRONZE, BRONZE_SHADE, BRONZE_LIGHT)
    plates = lambda x, y, z: BRONZE_SHADE if abs(x) % 2 else BRONZE  # noqa: E731
    paint(m, lambda b, x, y, z: b in ('LeftUpperArm', 'LeftLowerArm', 'LeftHand'), plates)
    paint(m, lambda b, x, y, z: b == 'RightLowerArm' and abs(x) >= 13, lambda x, y, z: LINEN_SHADE if abs(x) % 2 else LINEN)
    wear.belt(m)
    big_buckle(m, BRONZE_LIGHT)
    wear.cap(m, BRONZE, BRONZE_SHADE)
    beards.trimmed(m)
    for s in (-1, 1):  # its cheek plates, and a bar down over his nose
        for z in (18, 19, 20, 21):
            m.recolor(3 * s, -5, z, BRONZE)
    for x in (-2, -1, 0, 1, 2):
        on(m, x, -6, 22, BRONZE_LIGHT)
    return horns(m, coats.swept_back, DARK)


BREAKERS = [  # what each is drawn by, and his hair
    (berserker, AUBURN), (smith, AUBURN), (ironfists, BROWN), (bearhide, BLOND), (skullhelm, SABLE), (charger, AUBURN),
    (firebrand, FLAME), (chainbreaker, SABLE), (ironface, (BRASS, BRASS_DARK, BRASS_LIGHT)), (quarryman, GREY),
    (bruiser, AUBURN), (headsman, AUBURN), (highlander, FLAME), (forgeborn, SABLE), (pitfighter, BROWN)]


def build(number):
    dress, hair = BREAKERS[number - 1]
    beards.HAIR, beards.HAIR_SHADE, beards.HAIR_LIGHT = hair
    m = wear.bare(None)
    rig = dress(m) or {}
    for x, y, z in m.colors:
        assert abs(x) <= dwarf.HALF_X and y >= -dwarf.FRONT and 0 <= z < 32, (dress.__name__, x, y, z)
    return m, rig


def main():
    if sys.argv[1] == '--layout':
        print(gunners.layout(*build(int(sys.argv[2]))))
        return
    folder = os.path.abspath(sys.argv[1])
    dwarf.HERE = folder
    for number, (dress, _) in enumerate(BREAKERS, 1):
        m, _ = build(number)
        name = 'Breaker%d' % number
        size, count, _ = dwarf.write_vox(m.colors, name, (dwarf.HALF_X, dwarf.FRONT, 0))
        with open(os.path.join(folder, name + '.json'), 'w') as f:
            json.dump({'%d,%d,%d' % (x + dwarf.HALF_X, y + dwarf.FRONT, z): b for (x, y, z), b in m.bones.items()}, f)
        print('%s, %s: %d voxels, %d colours, %dx%dx%d' % ((name, dress.__name__, len(m.colors), count) + size))


if __name__ == '__main__':
    main()

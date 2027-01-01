"""Twelve Guildgunners to choose from, the Dwarven Guilds' gun specialist: more kit than an Initiate, less plate than the
Guardian, and most of it for shooting.

    python make_guildgunners.py <folder>
    python make_guildgunners.py --layout <number>

The first writes Guildgunner1.vox ... Guildgunner12.vox into the folder, and beside each a Guildgunner<n>.json: which bone
every voxel is drawn for. The second prints the layout one needs in VoxelRig.gd, to paste there.

Each is the dwarf of ../DwarfC with his armour off (../Initiates, bare), dressed, then given a beard of ../Beards and something
on his head. What stands up beside the helmet is on LeftOrnament and RightOrnament; everything else added to the head (a
lamp, goggles, a hat's brim) is on Crest, which goes with the head but does not count as it, so no hand is kept clear of it.

Unlike the other dwarves some are not the same on both sides: a strap over one shoulder, a lens over the eye he aims with
(his right: x below 0).
"""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', 'Initiates'))

import make_initiates as wear  # noqa: E402

helmets, beards, dwarf = wear.helmets, wear.beards, wear.dwarf
paint, both, cloth = wear.paint, wear.both, wear.cloth
GREEN, GREEN_SHADE, GREEN_LIGHT = wear.GREEN, wear.GREEN_SHADE, wear.GREEN_LIGHT
LINEN, LINEN_SHADE = wear.LINEN, wear.LINEN_SHADE
LEATHER, LEATHER_DARK, LEATHER_LIGHT = wear.LEATHER, wear.LEATHER_DARK, wear.LEATHER_LIGHT
IRON, IRON_DARK, IRON_LIGHT = wear.IRON, wear.IRON_DARK, wear.IRON_LIGHT
GOLD, GOLD_LIGHT, GOLD_DARK = dwarf.GOLD, dwarf.GOLD_LIGHT, dwarf.GOLD_DARK
PLATE, PLATE_SHADE, SKIN = dwarf.PLATE, dwarf.PLATE_SHADE, dwarf.SKIN
BRASS, BRASS_LIGHT, BRASS_DARK = (198, 152, 66), (232, 196, 112), (140, 100, 44)
GLASS, GLASS_LIGHT = (70, 150, 160), (170, 222, 224)
BLACK, BLACK_LIGHT = (54, 48, 48), (76, 68, 66)
FUR, FUR_SHADE, FUR_LIGHT = (134, 126, 116), (108, 100, 92), (164, 156, 144)
IVORY, IVORY_SHADE, TIP = helmets.IVORY, helmets.IVORY_SHADE, helmets.HORN_TIP
BOOK, PAGES = (128, 44, 40), (226, 214, 184)
MOSS, BARK = (88, 104, 54), (92, 74, 50)

AUBURN = (beards.HAIR, beards.HAIR_SHADE, beards.HAIR_LIGHT)
BROWN = ((96, 66, 46), (78, 52, 36), (122, 88, 62))
SABLE = ((62, 52, 50), (48, 40, 40), (84, 72, 68))
GREY = ((156, 152, 146), (130, 126, 122), (186, 182, 174))
BLOND = ((204, 156, 82), (176, 130, 64), (228, 188, 114))


def torso_bone(z):
    return 'Chest' if z >= 14 else 'Spine'


# --- On his head ---

def on(m, x, y, z, color, bone='Crest'):
    m.put(bone, x, x, y, y, z, z, color)


def goat(m):
    """The Initiate's."""
    wear.horns(m)
    return {'joint': (2.5, 25, 2), 'turn': (-8, 0, -20)}


def ibex(m):
    """Long and ringed, up off the brow and sweeping right back over his head."""
    path = helmets.curve([(2.7, -2, 24.5), (2.8, -2, 30.6), (3, 3, 33), (3.2, 7.5, 28.5)])
    helmets.tube(m, path, lambda t: 1.25 - 0.7 * t,
                 lambda t: TIP if t > 0.9 else helmets.GOAT_RING if int(t * 17) % 2 else helmets.GOAT)
    return {'joint': (2.5, 25, 1), 'turn': (0, 0, -16)}


YOUNG = """
..........
..####....
.######...
.##..###..
......##..
..#...##..
..##.###..
...####...
"""
OLD = """
...####...
..######..
..#######.
..##..###.
#.....###.
##...###..
########..
.######...
"""


def ram(m, curl, base, ridge, tip):
    kept = helmets.RAM, helmets.HORN, helmets.HORN_RIDGE, helmets.HORN_TIP
    helmets.RAM, helmets.HORN, helmets.HORN_RIDGE, helmets.HORN_TIP = curl, base, ridge, tip
    rig = helmets.ram(m)
    helmets.RAM, helmets.HORN, helmets.HORN_RIDGE, helmets.HORN_TIP = kept
    return rig


def full_helmet(m):
    """The white helmet with its gold brow, as in ../Helmets."""
    paint(m, wear.is_cap, PLATE)
    for x in range(-3, 4):
        on(m, x, -5, 22, GOLD_LIGHT if abs(x) == 2 else GOLD, 'Head')
    for x in (-3, 3):
        on(m, x, -5, 21, GOLD, 'Head')
    on(m, 0, -5, 21, GOLD_DARK, 'Head')


def strap(m, z, color):
    """Round his head outside the hood, but not across the face."""
    paint(m, lambda b, x, y, at: b == 'Head' and at == z and (abs(x) == 3 or y == 2 or abs(x) == 2 and y == 1), color)


def goggles_up(m):
    """Pushed up on to his helmet, their strap round it."""
    paint(m, lambda b, x, y, z: b == 'Head' and z == 23, LEATHER_DARK)
    for x in range(-2, 3):
        for z in range(22, 26):
            on(m, x, -5, z, LEATHER_DARK)
    lenses(m, -6, 23, BRASS, BRASS_LIGHT, BRASS_DARK)
    on(m, 0, -6, 24, BRASS_DARK)


def lenses(m, y, z, rim, top, under):
    """Two round glasses side by side, two voxels across and two tall from [z] up, in a rim."""
    for s in (-1, 1):
        for x in (1, 2):
            on(m, s * x, y, z, GLASS)
            on(m, s * x, y, z + 1, GLASS_LIGHT if s * x in (-2, 1) else GLASS)
            on(m, s * x, y, z + 2, top)
            on(m, s * x, y, z - 1, under)
        for up in (0, 1):
            on(m, s * 3, y, z + up, rim)
    on(m, 0, y, z + 1, rim)


def goggles_on(m):
    """Over his eyes, round and black, on a strap."""
    strap(m, 20, LEATHER_DARK)
    strap(m, 19, LEATHER_DARK)
    nose = m.colors[(0, -5, 19)]
    lenses(m, -5, 19, BLACK, BLACK_LIGHT, BLACK)
    on(m, 0, -5, 19, nose, 'Head')


def spectacles(m):
    """Half-moons, low on his nose, to look over."""
    for s in (-1, 1):
        for x in (1, 2):
            on(m, s * x, -5, 19, GLASS_LIGHT)
        on(m, s * 3, -5, 19, GOLD_LIGHT, 'Head')
    on(m, 0, -5, 20, GOLD_LIGHT)


def eyepiece(m):
    """A gunsmith's glass over the eye he aims with, on a strap."""
    strap(m, 20, LEATHER_DARK)
    on(m, 3, -5, 20, LEATHER_DARK, 'Head')
    for x in (-2, -1, 0):
        for z in (19, 20, 21):
            on(m, x, -5, z, BRASS_DARK)
    for x, z in ((-2, 20), (0, 20), (-1, 21), (-1, 19)):
        on(m, x, -6, z, BRASS_LIGHT if z == 21 else BRASS)
    on(m, -1, -6, 20, GLASS_LIGHT)


def spyglass(m):
    """A brass spyglass clamped to the right of his cap."""
    for y in range(-7, 4):
        big = y <= -5
        for x in range(-7, -3):
            for z in range(22, 26):
                corner = x in (-7, -4) and z in (22, 25)
                if corner or not big and (x == -7 or z == 25):
                    continue
                inner = x in (-6, -5) and z in (23, 24)
                color = GLASS if big and y == -7 and inner else BRASS_DARK if y in (-5, -1, 3) else BRASS_LIGHT if z >= 24 else BRASS
                if y == -7 and (x, z) == (-6, 24):
                    color = GLASS_LIGHT
                on(m, x, y, z, color)
    for x in (-4, -3):  # its clamp
        for y in (-2, 0):
            on(m, x, y, 24, IRON_DARK)


def lamp(m, dome):
    """The miner's lamp of ../Helmets, on a strap round a helmet of this colour."""
    paint(m, lambda b, x, y, z: b == 'Head' and z == 23, PLATE)
    helmets.lamp(m)
    paint(m, lambda b, x, y, z: b == 'Head' and z >= 24, dome)


def hat(m, felt, shade, band):
    """A broad hat, its brim pinned up on the gun's side, a long feather in the other."""
    paint(m, wear.is_cap, felt)
    for x in range(-3, 4):
        for y in range(-4, 3):
            if abs(x) == 3 and y in (-4, 2):
                continue
            for z in (23, 24, 25):
                on(m, x, y, z, band if z == 23 else felt)
            if abs(x) < 3 and -4 < y < 2:
                on(m, x, y, 26, shade if x == 0 else felt)
    for x in range(-7, 8):
        for y in range(-7, 7):
            if (x / 6.6) ** 2 + ((y + 1) / 6.4) ** 2 > 1 or m.bones.get((x, y, 22)) == 'Head':
                continue
            if x <= -5:  # pinned up
                if x == -5 and abs(y + 1) <= 3:
                    for z in (22, 23, 24):
                        on(m, -5, y, z, shade if z == 24 else felt)
                    on(m, -4, y, 22, felt)
                continue
            on(m, x, y, 22, shade if (x / 5.4) ** 2 + ((y + 1) / 5.2) ** 2 > 1 else felt)
    on(m, -6, -1, 23, BRASS_LIGHT)
    # The feather: a plume along the hat's left, up from the band and drooping behind.
    for y, low, high in ((-3, 24, 24), (-2, 24, 25), (-1, 24, 26), (0, 25, 27), (1, 25, 28), (2, 25, 28), (3, 25, 29), (4, 25, 29),
                         (5, 24, 29), (6, 24, 28), (7, 23, 27), (8, 23, 25)):
        for z in range(low, high + 1):
            on(m, 4 if y < 3 else 5, y, z, BOOK if y > 6 else LINEN_SHADE if z == low else PAGES)


def deep_hood(m, color):
    """The hood drawn up over the cap and forward over his eyes."""
    paint(m, lambda b, x, y, z: b == 'Head' and (wear.is_hood(b, x, y, z) or z >= 22), color)
    for x in range(-3, 4):
        for y, z in ((-6, 22), (-5, 23), (-6, 23)):
            if abs(x) == 3 and z == 23:
                continue
            on(m, x, y, z, color)
    for s in (-1, 1):
        for z in (20, 21):
            on(m, s * 3, -6, z, color)


# --- On his body ---

def gloves(m, color, cuff):
    paint(m, lambda b, x, y, z: wear.is_forearm(b, x, y, z) or wear.is_hand(b, x, y, z), color)
    paint(m, lambda b, x, y, z: wear.is_forearm(b, x, y, z) and abs(x) in (12, 13), cuff)


def bandolier(m, side):
    """A broad strap of cartridges over his left shoulder (side 1) or his right, standing out from the chest."""
    for z in range(12, 17):
        first = (z - 12) * 2 - 5
        for i in range(3):
            x = first + i
            if abs(x) > (4 if z == 16 else 5):
                continue
            color = BRASS_LIGHT if i == 1 else BRASS if i == 0 and z % 2 == 0 else LEATHER_DARK
            m.put(torso_bone(z), side * x, side * x, -5, -5, z, z, color)
            m.recolor(side * x, 3 if z < 16 else 2, z, LEATHER_DARK if i != 1 else LEATHER)


def pouches(m, color=LEATHER, lid=LEATHER_LIGHT):
    for s in (-1, 1):
        m.put('Spine', 4 * s, 5 * s, -5, -5, 10, 11, lambda x, y, z: lid if z == 11 else color)


def cartridge_box(m, color=LEATHER, lid=LEATHER_LIGHT):
    """On the back of his belt, where a camera over his shoulder sees it."""
    m.put('Spine', -3, 3, 4, 5, 10, 12, lambda x, y, z: lid if z == 12 else color)
    m.put('Spine', 0, 0, 5, 5, 11, 11, BRASS)


def powder_horn(m):
    """On his left hip, its strap over the other shoulder."""
    for z in range(12, 17):
        x = 4 - (z - 12) * 2
        for at in (x, x - 1):
            m.recolor(at, -4, z, LEATHER_DARK)
            m.recolor(at, 3 if z < 16 else 2, z, LEATHER_DARK)
    for x, z, color in ((3, 12, BRASS), (3, 11, BRASS), (4, 11, IVORY), (4, 10, IVORY), (5, 10, IVORY), (5, 11, IVORY_SHADE),
                        (6, 11, IVORY_SHADE), (6, 12, TIP)):
        m.put('Spine', x, x, -5, -5, z, z, color)


def skirts(m, main, shade, trim):
    fold = cloth(main, shade)
    wear.under(m, shade)
    paint(m, wear.is_skirt, fold)
    paint(m, wear.is_hem, lambda x, y, z: trim if z == 3 else fold(x, y, z))


def coat(m, main, shade, trim):
    """A long coat, open below the belt, its collar turned up and its cuffs turned back."""
    skirts(m, main, shade, trim)
    paint(m, lambda b, x, y, z: (wear.is_skirt(b, x, y, z) or wear.is_hem(b, x, y, z)) and y < -2 and abs(x) == 1, trim)
    paint(m, lambda b, x, y, z: b == 'Hips' and y < 0 and abs(x) <= 1 and z <= 9 and x == 0, BLACK)
    paint(m, wear.is_torso, lambda x, y, z: shade if x == 0 and y == -4 else main)
    paint(m, wear.is_sleeve, lambda x, y, z: shade if abs(x) == 11 else main)
    for z in (12, 14):
        for x in (-1, 1):
            m.recolor(x, -4, z, BRASS)
    for s in (-1, 1):
        m.put('Chest', 4 * s, 4 * s, -3, 2, 17, 17, trim)
        m.recolor(4 * s, -3, 16, trim)
    m.put('Chest', -4, 4, 3, 3, 16, 17, trim)
    both(m, 'LeftLowerArm', 12, 13, -2, 2, 13, 17, lambda x, y, z: trim if abs(x) == 13 else main)
    for s in (-1, 1):
        dwarf._round_corners(m, (12 * s, 13 * s), (-2, 2), (13, 17))


def quilted(m, main, shade, light):
    def quilt(x, y, z):
        u = x if abs(y) >= 3 else y
        return shade if u % 2 else light if z in (6, 9, 13) else main
    return quilt


def steel_shoulder(m, s):
    """One of the Guardian's shoulder plates."""
    bone = ('Left' if s > 0 else 'Right') + 'Pauldron'
    m.put(bone, 4 * s, 9 * s, -4, 3, 17, 17, PLATE_SHADE)
    for y in (-4, 3):
        m.put(bone, 6 * s, 9 * s, y, y, 16, 16, PLATE_SHADE)
    m.put(bone, 4 * s, 10 * s, -4, 3, 18, 18, lambda x, y, z: GOLD if abs(x) == 10 or abs(x) == 9 and y in (-4, 3) else PLATE)
    dwarf._round_corners(m, (10 * s,), (-4, 3), (18,))
    m.put(bone, 5 * s, 8 * s, -3, 2, 19, 19, lambda x, y, z: GOLD if abs(x) == 8 else PLATE)


def tufts(base, shade, light):
    def fur(x, y, z):
        tuft = (abs(x) * 73856093 ^ (y + 9) * 19349663 ^ z * 83492791) >> 3
        return (shade, base, base, light, base, shade, base)[tuft % 7]
    return fur


# --- The twelve ---

def miner(m):
    """The user's: the Apprentice of ../Initiates, helmet 8 and beard 4."""
    wear.apprentice(m)
    beards.bushy(m)
    full_helmet(m)
    lamp(m, PLATE)


def horned_miner(m):
    """The same with an iron helmet, and a ram's horns either side of the lamp."""
    wear.apprentice(m)
    beards.bushy(m)
    wear.cap(m, IRON, IRON_DARK)
    lamp(m, IRON)
    return ram(m, OLD, (150, 118, 84), (112, 84, 60), TIP)


def duster(m):
    """A long leather coat, brass goggles over his eyes, goat's horns."""
    coat(m, LEATHER, LEATHER_DARK, LEATHER_LIGHT)
    wear.belt(m, BLACK, BLACK_LIGHT)
    wear.buckle(m, BRASS)
    pouches(m, BLACK, BLACK_LIGHT)
    cartridge_box(m, BLACK, BLACK_LIGHT)
    gloves(m, BLACK, LEATHER)
    for s in (-1, 1):
        for x in (12, 13):
            paint(m, lambda b, a, y, z: b.endswith('LowerArm') and a == s * x and (abs(y) == 2 or z in (13, 17)),
                  LEATHER_LIGHT if x == 13 else LEATHER)
    wear.cap(m, LEATHER, LEATHER_DARK)
    beards.forked(m)
    goggles_on(m)
    return goat(m)


DARK_HORN = (104, 84, 70), (76, 60, 52), (46, 38, 36)


def greatcoat(m, horns=lambda m: ram(m, OLD, *DARK_HORN)):
    """A heavy green coat with a short cape to its shoulders, a cartridge belt over one, and a ram's dark horns, or [horns]
    of make_greatcoats.py."""
    coat(m, GREEN, GREEN_SHADE, GREEN_LIGHT)
    wear.shoulders(m, GREEN, GREEN, GREEN_LIGHT)
    wear.belt(m)
    wear.buckle(m, BRASS)
    bandolier(m, 1)
    cartridge_box(m)
    paint(m, wear.is_hand, LEATHER_DARK)
    paint(m, lambda b, x, y, z: wear.is_forearm(b, x, y, z) and abs(x) >= 14, LEATHER_DARK)
    wear.cap(m, IRON, IRON_DARK)
    beards.rounded(m)
    goggles_up(m)
    return horns(m)


def spotter(m):
    """The Vest of ../Initiates, with a gunsmith's glass over the eye he aims with."""
    wear.vest(m)
    bandolier(m, 1)
    cartridge_box(m)
    beards.goatee(m)
    eyepiece(m)
    return goat(m)


def bookkeeper(m):
    """The guild's accountant, come to collect: a waistcoat, spectacles, a watch chain, and the ledger on his belt."""
    skirts(m, (70, 62, 58), (56, 50, 48), BRASS_DARK)
    paint(m, wear.is_torso, lambda x, y, z: GREEN_SHADE if x == 0 and y == -4 else GREEN)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16, LINEN)
    for x in (-1, 0, 1):
        m.recolor(x, -4, 15, LINEN)
    for z in (12, 13, 14):
        for x in (-2, 2):
            m.recolor(x, -4, z, BRASS_LIGHT)
    for x, z in ((3, 12), (4, 12), (5, 13)):
        m.recolor(x, -4, z, GOLD_LIGHT)
    paint(m, wear.is_sleeve, lambda x, y, z: BLACK if abs(x) == 9 else LINEN_SHADE if abs(x) == 11 else LINEN)
    paint(m, lambda b, x, y, z: wear.is_forearm(b, x, y, z), lambda x, y, z: BLACK if abs(x) >= 13 else LINEN)
    paint(m, wear.is_hand, SKIN)
    wear.belt(m, BLACK, BLACK_LIGHT)
    wear.buckle(m, GOLD)
    m.put('Spine', -3, 3, 4, 5, 10, 13, lambda x, y, z: PAGES if y == 4 and (z == 13 or x == 3) else BOOK)
    for x, z in ((-1, 11), (0, 11), (1, 11), (-1, 12), (1, 12)):
        m.recolor(x, 5, z, GOLD)
    wear.cap(m, GREEN, BLACK)
    beards.pointed(m)
    spectacles(m)
    return ram(m, YOUNG, (208, 192, 160), (178, 158, 122), (110, 92, 74))


def hunter(m):
    """Down from the high passes: wolf's fur over his shoulders, a powder horn, and an ibex's great horns."""
    fur = tufts(FUR, FUR_SHADE, FUR_LIGHT)
    skirts(m, GREEN, GREEN_SHADE, FUR)
    paint(m, lambda b, x, y, z: wear.is_hem(b, x, y, z) and z == 3, fur)
    paint(m, wear.is_torso, LEATHER)
    wear.belt(m)
    wear.buckle(m, IRON)
    powder_horn(m)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16, fur)
    m.put('Chest', -4, 4, 3, 4, 15, 17, fur)
    for s in (-1, 1):
        m.put('Chest', 3 * s, 4 * s, -5, -5, 15, 16, fur)
    wear.narrow(m)
    both(m, 'LeftPauldron', 4, 9, -4, 3, 17, 17, fur)
    both(m, 'LeftPauldron', 5, 9, -3, 2, 18, 18, fur)
    for y in (-4, 3):
        both(m, 'LeftPauldron', 6, 9, y, y, 16, 16, fur)
    gloves(m, LEATHER_DARK, FUR)
    paint(m, lambda b, x, y, z: wear.is_forearm(b, x, y, z) and abs(x) <= 13, fur)
    wear.cap(m, LEATHER, LEATHER_DARK)
    beards.rounded(m)
    return ibex(m)


def stalker(m):
    """Patched in moss, bark and leaf from hood to hem, to lie unseen: a goat's horns through the hood."""
    def patches(x, y, z):
        place = (((x + 40) // 2) * 73856093 ^ ((y + 40) // 2) * 19349663 ^ (z // 2) * 83492791) >> 4
        return (GREEN, MOSS, GREEN_SHADE, BARK, GREEN, MOSS, GREEN_LIGHT)[place % 7]
    wear.mantle(m)
    paint(m, lambda *at: wear.is_torso(*at) or wear.is_skirt(*at) or wear.is_hem(*at) or 'Pauldron' in at[0], patches)
    paint(m, wear.is_sleeve, lambda x, y, z: GREEN_SHADE if abs(x) == 11 else BARK)
    paint(m, lambda b, x, y, z: wear.is_forearm(b, x, y, z), lambda x, y, z: BARK if abs(x) % 2 else MOSS)
    paint(m, wear.is_hand, LEATHER_DARK)
    wear.belt(m, LEATHER_DARK, LEATHER_DARK)
    pouches(m, BARK, MOSS)
    for x in range(-1, 2):  # no rope, a plain belt
        for z in (10, 11):
            m.cut(x, -5, z)
    for x in (-5, -2, 2, 5):  # strips hanging from the hem
        side = 'Left' if x > 0 else 'Right'
        m.put('Front' + side + 'Hem', x, x, -5, -5, 2, 3, MOSS if x % 2 else BARK)
        m.put('Back' + side + 'Hem', x, x, 4, 4, 2, 3, BARK if x % 2 else MOSS)
    beards.rounded(m)
    deep_hood(m, patches)
    return goat(m)


def veteran(m):
    """Half the Guardian's plate: breast and leading shoulder, the other padded for the gun's butt. A ram's horns."""
    skirts(m, GREEN, GREEN_SHADE, GOLD)
    paint(m, wear.is_torso, lambda x, y, z: GREEN if y > -1 else PLATE_SHADE if z == 12 else PLATE)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16 and abs(x) <= 4, GOLD)
    steel_shoulder(m, 1)
    for (x, y, z), bone in list(m.bones.items()):  # room for the pad over the other sleeve
        if bone == 'RightUpperArm' and (z == 17 or z >= 15 and abs(y) == 2 or z == 16 and x == -6):
            m.cut(x, y, z)
    pad = lambda x, y, z: LEATHER_DARK if x % 2 else LEATHER  # noqa: E731
    m.put('RightPauldron', -9, -4, -4, 3, 17, 17, pad)
    m.put('RightPauldron', -9, -5, -3, 2, 18, 18, pad)
    for y in (-4, 3):
        m.put('RightPauldron', -9, -6, y, y, 16, 16, LEATHER_DARK)
    wear.belt(m)
    wear.buckle(m, GOLD)
    cartridge_box(m)
    pouches(m)
    gloves(m, LEATHER_DARK, LEATHER)
    wear.cap(m, IRON, LEATHER_DARK)
    beards.forked(m)
    return ram(m, YOUNG, (150, 118, 84), (112, 84, 60), TIP)


def crossbelts(m):
    """Two cartridge belts crossed over a dark quilted coat, and a ram's horns forged in steel on an iron helmet."""
    quilt = quilted(m, (72, 76, 80), (58, 62, 66), (88, 92, 96))
    wear.under(m, BLACK)
    paint(m, lambda *at: wear.is_torso(*at) or wear.is_skirt(*at) or wear.is_hem(*at), quilt)
    paint(m, lambda b, x, y, z: wear.is_hem(b, x, y, z) and z == 3, GREEN)
    paint(m, wear.is_sleeve, lambda x, y, z: GREEN_SHADE if abs(x) == 11 else GREEN)
    wear.shoulders(m, IRON, IRON_LIGHT, IRON_DARK)
    bandolier(m, 1)
    bandolier(m, -1)
    wear.belt(m, BLACK, BLACK_LIGHT)
    wear.buckle(m, IRON_LIGHT)
    cartridge_box(m)
    gloves(m, BLACK, IRON_DARK)
    wear.cap(m, IRON, IRON_DARK)
    beards.trimmed(m)
    return ram(m, OLD, (152, 158, 168), (108, 114, 126), (206, 210, 216))


def musketeer(m):
    """A broad feathered hat in place of a helmet, and a cartridge belt across a green coat."""
    coat(m, GREEN, GREEN_SHADE, LEATHER)
    wear.belt(m)
    wear.buckle(m, BRASS)
    bandolier(m, 1)
    cartridge_box(m)
    paint(m, wear.is_hand, SKIN)
    paint(m, lambda b, x, y, z: wear.is_forearm(b, x, y, z) and abs(x) >= 14, LINEN)
    paint(m, lambda b, x, y, z: b == 'Chest' and z == 16 and y == -4 and abs(x) <= 2, LINEN)
    paint(m, lambda b, x, y, z: wear.is_hood(b, x, y, z), lambda x, y, z: beards.strands(x if y in (-5, 2) else y + 5, y, z))
    paint(m, lambda b, x, y, z: b == 'Head' and z == 17 and y == -5, beards.HAIR)
    beards.cheeks(m)
    beards.goatee(m)
    hat(m, LEATHER, LEATHER_DARK, BRASS_DARK)


def lookout(m):
    """A padded coat over mail, and a brass spyglass clamped to his iron cap."""
    wear.gambeson(m)
    paint(m, wear.is_hem, lambda x, y, z: dwarf._scale(x if abs(y) >= 4 else y, z))
    pouches(m)
    cartridge_box(m)
    beards.pointed(m)
    spyglass(m)


GUILDGUNNERS = [  # what each is drawn by, and his hair
    (miner, AUBURN), (horned_miner, AUBURN), (duster, BLOND), (greatcoat, BROWN), (spotter, AUBURN), (bookkeeper, GREY),
    (hunter, AUBURN), (stalker, BROWN), (veteran, AUBURN), (crossbelts, SABLE), (musketeer, BROWN), (lookout, AUBURN)]


def build(number):
    """The [number]th, and where the bones of what stands beside his helmet turn and by how much."""
    dress, hair = GUILDGUNNERS[number - 1]
    beards.HAIR, beards.HAIR_SHADE, beards.HAIR_LIGHT = hair
    m = wear.bare(None)
    rig = dress(m) or {}
    for x, y, z in m.colors:
        assert abs(x) <= dwarf.HALF_X and y >= -dwarf.FRONT and 0 <= z < 32, (dress.__name__, x, y, z)
    return m, rig


def layout(m, rig):
    """His layout in VoxelRig.gd: the dwarf's, with the beard's if any of it hangs, and a region for every voxel those would
    give to another bone."""
    bones = set(m.bones.values())
    shared = ['DWARF', 'DWARF_BEARD'] if 'Beard' in bones else ['DWARF']
    with open(os.path.join(HERE, '..', '..', 'vcom', 'Scripts', 'Characters', 'VoxelRig.gd'), encoding='utf-8') as f:
        text = f.read()
    regions = []
    for name in reversed(shared):
        block = text[text.index('const %s := {' % name):]
        found = re.findall(r'\[&"(\w+)", Vector3i\((\d+), (\d+), (\d+)\), Vector3i\((\d+), (\d+), (\d+)\)\]', block[:block.index('\n}')])
        regions += [(b, tuple(map(int, at[:3])), tuple(map(int, at[3:]))) for b, *at in found]
    amiss = {}
    for (x, y, z), bone in m.bones.items():
        at = (x + dwarf.HALF_X, y + dwarf.FRONT, z)
        given = next((b for b, low, high in regions if all(l <= v <= h for l, v, h in zip(low, at, high))), None)
        if given != bone:
            amiss.setdefault(bone, []).append(at)
    out = ['\t"from": [%s],' % ', '.join(shared)]
    (jx, jy, jz), (pitch, yaw, roll) = rig.get('joint', (3.5, 25, 0)), rig.get('turn', (0, 0, 0))
    joints, turns = [], []
    if 'LeftOrnament' in bones:
        joints += [('LeftOrnament', (jx, jy, jz)), ('RightOrnament', (-jx, jy, jz))]
        turns += [('LeftOrnament', (pitch, yaw, roll)), ('RightOrnament', (pitch, -yaw, -roll))]
    if 'Crest' in bones:
        joints.append(('Crest', (0, 25, 0)))
        out.append('\t"extra_bones": [[&"Crest", &"Head"]],')
    for key, places in (('joints', joints), ('turns', turns)):
        if places:
            out += ['\t"%s": {' % key] + ['\t\t&"%s": Vector3(%g, %g, %g),' % ((b,) + at) for b, at in places] + ['\t},']
    out.append('\t"regions": [')
    for bone, cells in amiss.items():
        out += ['\t\t[&"%s", Vector3i(%d, %d, %d), Vector3i(%d, %d, %d)],' % ((bone,) + low + high)
                for low, high in helmets.boxes(cells)]
    return '\n'.join(out + ['\t],'])


def main():
    if sys.argv[1] == '--layout':
        print(layout(*build(int(sys.argv[2]))))
        return
    folder = os.path.abspath(sys.argv[1])
    dwarf.HERE = folder
    for number, (dress, _) in enumerate(GUILDGUNNERS, 1):
        m, _ = build(number)
        name = 'Guildgunner%d' % number
        size, count, _ = dwarf.write_vox(m.colors, name, (dwarf.HALF_X, dwarf.FRONT, 0))
        with open(os.path.join(folder, name + '.json'), 'w') as f:
            json.dump({'%d,%d,%d' % (x + dwarf.HALF_X, y + dwarf.FRONT, z): b for (x, y, z), b in m.bones.items()}, f)
        print('%s, %s: %d voxels, %d colours, %dx%dx%d' % ((name, dress.__name__, len(m.colors), count) + size))


if __name__ == '__main__':
    main()

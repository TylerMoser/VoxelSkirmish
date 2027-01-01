"""Twenty more Cultists, numbers 21 to 40, as the user asked after the first twenty (make_cultists.py): all young men, their clothes torn,
half of them in robes and half in shirts and trousers. The same person, sallow, the same plum and the same sickly mark; their
faces are all to be seen, with no beard on any, a little less hollow than the others'. The user liked 21 most, and asked for him
without his pendant: 41, called 21B.

    python make_torn_cultists.py <folder> [numbers]

Writes what make_cultists.py does, and draws the first twenty too, by their own numbers.

What is torn is drawn three ways: a hole is what is under the cloth, with the cloth over it in shadow; a sleeve or a trouser leg ends at a
ragged edge with skin past it; and a hem is cut into strips of unlike lengths, which swing with the legs as any skirt does.
"""
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from make_cultists import *  # noqa: E402,F403
import make_cultists as first  # noqa: E402

PLUM_DEEP = (62, 42, 70)
SHADE = (182, 152, 138)  # under a young man's eyes
SOOT, CHAR = (74, 62, 62), (48, 42, 46)
EMBER, EMBER_LIGHT = (232, 110, 36), (252, 184, 78)
WEAL = (178, 116, 108)
sacking = folds(SACK, SACK_DARK, 4)
SKIRT = tuple(a + b + c for a in ('Front', 'Back') for b in ('Left', 'Right') for c in ('Flap', 'Hem'))


# --- Tearing ---

def outer(m, x, z, back=False, bones=('Spine', 'Chest', 'Hips') + SKIRT):
    ys = [y for y in range(-7, 9) if m.bones.get((x, y, z)) in bones]
    return (x, max(ys) if back else min(ys), z) if ys else None


def hole(m, cells, back=False, under=SKIN, frayed=PLUM_DEEP, bones=('Spine', 'Chest', 'Hips')):
    """Holes in what covers his trunk, at each (x, z): what is under it, and shadow along the top edge."""
    cells = set(cells)
    for x, z in cells:
        at = outer(m, x, z, back, bones)
        if at:
            m.recolor(*at, tone(under, x, at[1], z))
    for x, z in cells:
        at = outer(m, x, z + 1, back, bones)
        if at and (x, z + 1) not in cells:
            m.recolor(*at, frayed)


def slash(x, z, long, lean=1, steep=1):
    """The cells of a rip, down from (x, z): [steep] rows for every column to the side."""
    return [(x + lean * (i // steep), z - i) for i in range(long)]


def torn_sleeve(m, s, to, under=SKIN, frayed=PLUM_DEEP, seed=0):
    """The sleeve on side [s] ends near [to] from his middle."""
    for (x, y, z), b in list(m.bones.items()):
        if not ('Arm' in b or 'Hand' in b) or x * s <= 0:
            continue
        end = to + (y * 2 + z * 3 + seed) % 4 - 1
        if abs(x) > end and 'Hand' not in b:
            m.recolor(x, y, z, tone(under, x, y, z))
        elif abs(x) == end:
            m.recolor(x, y, z, frayed)


def torn_leg(m, s, low, frayed, under=SKIN, seed=0):
    """The trouser leg on side [s] ends near [low]."""
    for (x, y, z), b in list(m.bones.items()):
        if 'Leg' not in b or x * s <= 0:
            continue
        end = low + (x * 2 + y * 3 + seed) % 3
        if z < end:
            m.recolor(x, y, z, tone(under, x, y, z))
        elif z == end:
            m.recolor(x, y, z, frayed)


def knee(m, s, frayed, cells=((2, 4), (3, 4), (2, 5), (3, 5), (3, 6)), under=SKIN):
    """A trouser knee gone."""
    for x, z in cells:
        m.recolor(x * s, -1, z, under)
        if (x, z + 1) not in cells:
            m.recolor(x * s, -1, z + 1, frayed)


def tatters(m, seed, lows=(3, 4, 5, 7, 8), keep=None, edge=PLUM_DEEP):
    """What hangs from his belt cut into strips one to three voxels wide, each to a length of its own. [keep](x, y) may give one."""
    rng, ends, last = random.Random(seed), {}, None
    ring = sorted({(x, y) for (x, y, z), b in m.bones.items() if b in SKIRT or b == 'Hips' and abs(y) >= 3},
                  key=lambda p: math.atan2(p[0], -p[1]))
    left = 0
    for x, y in ring:
        if left == 0:
            left, last = rng.choice((1, 2, 2, 3, 3)), rng.choice([low for low in lows if low != last])
        left -= 1
        ends[(x, y)] = max(last, keep(x, y)) if keep else last
    for (x, y, z), b in list(m.bones.items()):
        if (x, y) in ends and (b in SKIRT or b == 'Hips' and abs(y) >= 3 and z < 12):
            if z < ends[(x, y)]:
                m.cut(x, y, z)
            elif z == ends[(x, y)] and edge:
                m.recolor(x, y, z, edge)


def bare_legs(m):
    paint(m, lambda b, x, y, z: 'Leg' in b or 'Foot' in b, lambda x, y, z: SKIN_DARK if z in (4, 5) and y == -1 and abs(x) in (2, 3) and z == 5 else SKIN)
    barefoot(m)


def whole(m):
    """Cuts away whatever the tearing has left hanging by nothing: what no face joins to the rest of him, but for hair, which an
    edge may hold, and a hem, which is a voxel out from what it hangs from."""
    steps = [(a, b, c) for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1) if 0 < abs(a) + abs(b) + abs(c) <= 2]

    def joined(p, q, face):
        return face or m.bones[p] == m.bones[q] == 'Hat' or {p[2], q[2]} == {6, 7} and 'Hem' in m.bones[min(p, q, key=lambda at: at[2])]
    held, todo = {(0, 0, 18)}, [(0, 0, 18)]
    while todo:
        p = todo.pop()
        for d in steps:
            q = (p[0] + d[0], p[1] + d[1], p[2] + d[2])
            if q in m.bones and q not in held and joined(p, q, sum(map(abs, d)) == 1):
                held.add(q), todo.append(q)
    for at in set(m.bones) - held:
        m.cut(*at)


def young(m):
    """The last thing done to each."""
    lost(m)
    whole(m)
    for at, c in list(m.colors.items()):
        if c == HOLLOW:
            m.recolor(*at, SHADE)
    return m


def thong(m, color=LEATHER_DARK):
    """A cord about his neck, and the god's eye cut out of driftwood on it."""
    for s in (1, -1):
        over(m, 2 * s, -3, 19, color), over(m, s, -3, 18, color)
    over(m, 0, -3, 17, SACK), over(m, -1, -3, 16, SACK), over(m, 1, -3, 16, SACK), over(m, 0, -3, 15, SACK_DARK)
    over(m, 0, -3, 16, SICKLY)


def hood_down(m, color, dark):
    m.put('Chest', -3, 3, 3, 4, 17, 20, color)
    m.put('Chest', -2, 2, 5, 5, 16, 18, dark)
    collar(m, dark)


def neck_open(m, deep=16, wide=1):
    """His collar torn down the front."""
    cells = [(x, z) for z in range(deep, 20) for x in range(-4, 5) if abs(x) <= wide * (z - deep + 1) / (20 - deep) + 0.4]
    hole(m, cells, under=lambda x, y, z: SKIN_DARK if x == 0 and z % 2 else SKIN)


# --- Hair ---

def strands(hair):
    return lambda x, y, z: hair[(x * 2 + y) % 3 == 0]


def mop(m, hair, fringe=(26, 25, 26, 26, 25, 26, 25), side=24, back=22):
    """Uncut for months: over his brow, ears and collar. [fringe] is how low it hangs for each x from -3."""
    c = strands(hair)
    disk(m, 28, 4.3, c)
    disk(m, 29, 2.6, c, y0=0.5)
    for i, low in enumerate(fringe):
        m.put('Hat', i - 3, i - 3, -4, -4, low, 27, c)
    for s in (1, -1):
        for y in range(-3, 4):
            m.put('Hat', 4 * s, 4 * s, y, y, side + (y * y + s) % 3 - (y > 1), 27, c)
    for x in range(-3, 4):
        m.put('Hat', x, x, 4, 4, back + (x * x + x) % 3, 27, c)


def swept(m, hair, s=1):
    """Long on top and hanging across one eye."""
    c = strands(hair)
    disk(m, 28, 3.9, c)
    m.put('Hat', -2, 2, -3, 1, 29, 29, c)
    for x in range(-3, 4):
        m.put('Hat', x, x, -4, -4, {3: 22, 2: 23, 1: 25, 0: 26, -1: 26, -2: 27, -3: 27}[x * s], 28 if x * s > -3 else 27, c)
    m.put('Hat', 4 * s, 4 * s, -3, 1, 24, 27, c)
    m.put('Hat', 4 * s, 4 * s, -3, -3, 22, 23, c)
    m.put('Hat', -3, 3, 4, 4, 24, 27, c)


def tufts(m, hair, wild=1):
    """Slept on, or never combed."""
    c = strands(hair)
    disk(m, 28, 3.9, c)
    for x, y, z in ((-2, -3, 29), (0, -2, 29), (2, -3, 29), (3, 0, 29), (-3, 1, 29), (1, 1, 29), (-1, 2, 29), (2, 3, 29), (-4, -2, 27), (4, -1, 27), (4, 2, 26), (-4, 1, 26),
                    (-1, -4, 27), (1, -4, 27), (2, -4, 26), (-3, -4, 27), (0, 4, 27), (2, 4, 26), (-2, 4, 26), (-3, 3, 28), (3, 3, 28)):
        on(m, x, y, z, c)
    if wild > 1:
        for x, y, z in ((-2, -3, 30), (2, -3, 30), (3, 0, 30), (4, 0, 30), (-3, 1, 30), (-4, 1, 30), (1, 1, 30), (1, 1, 31), (-1, 2, 30), (-1, 3, 31), (-5, -2, 28), (5, -1, 28), (5, 2, 27), (-5, 1, 27), (2, 4, 30), (0, -2, 30)):
            on(m, x, y, z, c)


def curls(m, hair):
    c = strands(hair)
    disk(m, 28, 4.5, c)
    disk(m, 29, 3.4, c)
    for x in range(-5, 6):
        for y in range(-5, 5):
            for z in (24, 25, 26, 27):
                far = max(abs(x), abs(y))
                if far == 4 and not (y == -4 and (z < 26 or abs(x) == 4)) and (z > 24 or y > -1) and not (abs(x) == 4 and abs(y) == 4):
                    on(m, x, y, z, c)
                elif far == 5 and (x + y + z) % 3 == 0 and z in (25, 27) and y > -4 and not (abs(x) >= 4 and abs(y) >= 4):
                    on(m, x, y, z, hair[1])
    for x, y in ((-2, -2), (1, -3), (3, 0), (-3, 1), (0, 2), (2, 3)):
        on(m, x, y, 30, c)


def bowl(m, hair):
    c = lambda x, y, z: hair[1] if z == 25 or (x * 2 + y) % 4 == 0 else hair[0]  # noqa: E731
    shell(m, 25, 27, c)
    disk(m, 28, 4.4, c)
    disk(m, 29, 2.8, c)


def undercut(m, hair):
    """Shaved at the sides, what is left thrown over."""
    paint(m, lambda b, x, y, z: b == 'Head' and (abs(x) == 3 or y == 3) and z >= 22 and m.colors[(x, y, z)] in hair, (158, 132, 118))
    c = strands(hair)
    m.put('Hat', -2, 2, -3, 3, 28, 28, c), m.put('Hat', -1, 2, -4, 3, 29, 29, c)
    m.put('Hat', 0, 2, -3, 1, 30, 30, c)
    m.put('Hat', 3, 3, -4, 2, 27, 28, c), m.put('Hat', 2, 3, -4, -4, 26, 28, c)


def tied(m, hair):
    crop(m, hair)
    c = strands(hair)
    m.put('Hat', -3, 3, 4, 4, 26, 27, c)
    m.put('Hat', -1, 1, 4, 5, 25, 26, c), m.put('Hat', 0, 0, 5, 5, 25, 25, PLUM_LIGHT)
    m.put('Hat', -1, 1, 5, 6, 21, 24, c), m.put('Hat', 0, 0, 5, 6, 19, 20, c)
    m.put('Hat', -3, -3, -4, -4, 22, 26, c), m.put('Hat', 3, 3, -4, -4, 24, 26, c)  # what got loose


# --- In robes ---

def acolyte(pendant=True):
    m = person(plum, plum, BROWN_HAIR)
    bare_legs(m)
    skirt(m, plum, low=3)
    tatters(m, 5)
    bell(m, plum, PLUM_DARK)
    torn_sleeve(m, 1, 12, seed=1)
    hole(m, [(2, 15), (3, 15), (3, 14), (2, 14), (3, 16)])
    hole(m, [(-2, 16), (-1, 16), (-2, 15), (-3, 15), (-2, 14)], back=True)
    rope(m)
    hood_down(m, plum, PLUM_DARK)
    neck_open(m, 18)
    if pendant:
        thong(m)
    else:  # his collar open as well: skin with a collar over it looks like something hung there
        for x in range(-2, 3):
            m.cut(x, -3, 20)
        m.recolor(0, -2, 19, SKIN)
    mop(m, BROWN_HAIR)
    return young(m)


def torn_hood():
    wrap = lambda x, y, z: LINEN_DARK if (abs(x) + z) % 3 == 0 else LINEN  # noqa: E731
    m = person(plum, wrap, BLACK_HAIR, boots=(LINEN_DARK, DRAB), tall=1)
    barefoot(m)
    skirt(m, plum, low=3, open_=2)
    tatters(m, 11, (3, 4, 5, 6, 8))
    bell(m, plum, PLUM_DARK)
    bracers(m, LINEN, LINEN_DARK, 13)
    rope(m, end=1)
    cape(m, plum, PLUM_DEEP, low=16)
    for x, y in ((-4, -3), (-3, -3), (-1, -3), (2, -3), (3, -3), (-2, 3), (-1, 3), (1, 3), (4, 3)):
        m.cut(x, y, 16)
    for x, y in ((-3, -3), (2, -3), (-1, 3)):
        m.cut(x, y, 17)
    hood(m, plum, PLUM_DARK, tail=3)
    c = strands(BLACK_HAIR)
    for x, z in ((-3, 27), (-2, 27), (-3, 26), (2, 26), (3, 26)):  # its edge gone in places, his hair through it
        m.cut(x, -4, z)
    for x, low in ((-3, 25), (-2, 24), (-1, 26), (1, 25), (2, 24), (3, 23)):
        m.put('Hat', x, x, -4, -4, low, 26, c)
    for x, y, z in ((4, 0, 25), (4, 0, 24), (4, 1, 25), (4, 1, 24), (4, -1, 25), (4, 0, 26), (-4, 1, 23), (-4, 1, 22), (-4, 2, 22), (-1, 4, 25), (0, 4, 25), (-1, 4, 24), (-2, 4, 24), (1, 4, 26),
                    (-4, -2, 21), (4, -2, 21), (4, 2, 21), (-2, 4, 21), (2, 4, 21), (2, 4, 22)):
        m.cut(x, y, z)
    for x, y in ((-2, 0), (-1, 0), (-2, 1), (-1, 1), (-2, -1)):
        m.recolor(x, y, 28, BLACK_HAIR[1])
    hole(m, slash(-2, 15, 3))
    patch(m, 2, 13, BROWN_LIGHT), patch(m, -3, 14, PLUM_LIGHT, back=True)
    return young(m)


def scourged():
    m = person(plum, rags, FAIR_HAIR)
    torn_leg(m, 1, 3, BROWN_DARK), torn_leg(m, -1, 5, BROWN_DARK, seed=1)
    barefoot(m)
    skirt(m, plum, low=3)
    tatters(m, 21, (4, 5, 6, 8, 9))
    bell(m, plum, PLUM_DARK)
    for (x, y, z) in [p for p, b in m.bones.items() if 'RightLowerArm' in b and (abs(p[1]) == 2 or p[2] in (16, 20))]:
        m.cut(x, y, z)
    paint(m, lambda b, x, y, z: b.startswith('Right') and ('Arm' in b or 'Hand' in b), lambda x, y, z: SKIN_DARK if x in (-9, -12) and z == 17 else SKIN)
    line = lambda z: round(2 - (19 - z) * 1.05)  # noqa: E731
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and x < line(z), lambda x, y, z: SKIN_DARK if (y == -2 and (x, z) in ((-2, 16), (-1, 16), (0, 17), (-3, 14))) else SKIN)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and x == line(z), PLUM_LIGHT)
    for x, z in ((-3, 19), (-2, 18), (-1, 17), (-4, 17), (-3, 16), (-2, 15), (0, 19), (1, 18), (-1, 19), (-4, 14), (-4, 15)):  # his back
        at = outer(m, x, z, True)
        if at and m.colors[at] in (SKIN, SKIN_DARK):
            m.recolor(*at, WEAL)
    rope(m, end=2)
    m.put('Hips', -5, -4, -4, -3, 7, 11, lambda x, y, z: PLUM_DEEP if (x + z) % 3 == 0 else PLUM)  # the other sleeve
    m.cut(-5, -4, 7), m.cut(-4, -3, 7)
    m.put('Hips', 6, 6, -1, -1, 9, 12, BROWN_DARK)  # what he does it with
    for y, low in ((-2, 5), (0, 4), (-1, 6)):
        m.put('Hips', 7 if y else 6, 7 if y else 6, y, y, low, 9, twist)
    tufts(m, FAIR_HAIR)
    return young(m)


def chanter():
    white = lambda x, y, z: LINEN_DARK if (abs(x) + abs(y) * 2) % 4 == 3 else LINEN_LIGHT  # noqa: E731
    m = person(white, plum, RED_HAIR, sleeve=white, forearm=plum, boots=(BLACK, BLACK_LIGHT), tall=1)
    end = lambda x, y: 8 + (x * 3 + y * 5) % 4 // 2 * 2 - (x % 5 == 0)  # noqa: E731
    skirt(m, lambda x, y, z: white(x, y, z) if z >= end(x, y) else plum(x, y, z), plum, low=3)
    tatters(m, 8, (3, 3, 4, 5, 6))
    for s in (1, -1):  # its wide sleeves, short, and in ribbons
        S = dwarf._side(s) + 'LowerArm'
        m.put(S, 10 * s, 11 * s, -2, 2, 16, 20, white), rounded(m, (10 * s, 11 * s), (-2, 2), (16, 20))
        for x, y, z in ((12, -2, 17), (12, -2, 18), (12, 1, 16), (12, 2, 19), (12, 0, 20), (13, 1, 16), (12, -1, 20)):
            m.put(S, x * s, x * s, y, y, z, z, LINEN)
        for y, z in ((-2, 19), (0, 16), (2, 17), (1, 20)):
            m.cut(11 * s, y, z)
    collar(m, PLUM_DARK)
    hole(m, [(-3, 14), (-4, 14), (-4, 13), (-3, 13), (-2, 13)], under=PLUM_DARK, frayed=LINEN_DARK), hole(m, [(3, 19), (4, 19), (4, 18)], under=PLUM_DARK, frayed=LINEN_DARK)
    hole(m, slash(-3, 18, 6, 1), back=True, under=PLUM_DARK, frayed=LINEN_DARK), hole(m, slash(-2, 18, 3, 1), back=True, under=PLUM_DARK, frayed=LINEN_DARK)
    for x, z in ((2, 9), (1, 10), (-4, 10), (3, 11)):
        at = outer(m, x, z)
        m.recolor(*at, DRAB_LIGHT)
    mark(m, EYE_MARK, 0, 16, inner=BLACK, color=SICKLY_DARK)
    bowl(m, RED_HAIR)
    return young(m)


def zealot():
    m = person(plum, rags, BLACK_HAIR, sleeve=SKIN)
    bare(m)
    wrap = lambda x, y, z: LINEN_DARK if z % 2 else SACK_DARK  # noqa: E731
    paint(m, lambda b, x, y, z: 'LowerLeg' in b, wrap)
    barefoot(m)
    skirt(m, plum, low=4)
    tatters(m, 33, (4, 5, 6, 7, 9))
    for s in (1, -1):  # where the sleeves were
        paint(m, lambda b, x, y, z, s=s: b == dwarf._side(s) + 'UpperArm' and (abs(x) == 5 or abs(x) == 6 and (y + z) % 2 == 0), PLUM_DEEP)
        P = dwarf._side(s) + 'UpperArm'
        m.put(P, 6 * s, 6 * s, -2, -2, 18, 18, PLUM), m.put(P, 6 * s, 6 * s, 0, 0, 20, 20, PLUM), m.put(P, 7 * s, 7 * s, 0, 0, 20, 20, PLUM_DARK)
    ink = lambda x, y, z: (abs(x) + {-1: 0, 0: 1, 1: 2}[y] + (z - 17)) % 4 == 0  # noqa: E731
    paint(m, lambda b, x, y, z: 'Arm' in b and abs(x) >= 8 and ink(x, y, z), SICKLY_DARK)
    paint(m, lambda b, x, y, z: 'Hand' in b and abs(x) == 15, SICKLY_DARK)
    belt(m, PLUM_DEEP, None)
    m.put('Hips', -3, -2, -4, -4, 6, 12, lambda x, y, z: PLUM_DEEP if (x + z) % 2 else PLUM_LIGHT)
    neck_open(m, 15, 2)
    hole(m, [(3, 14), (4, 14), (4, 13), (3, 13)]), hole(m, slash(3, 18, 4, -1), back=True)
    mark(m, MARK, 0, 17, back=True)
    undercut(m, BLACK_HAIR)
    young(m)
    for x in (-2, -1, 1, 2):  # a finger's breadth of paint from ear to ear
        m.recolor(x, -3, 23, SICKLY_DARK)
    m.recolor(0, -4, 23, SICKLY_DARK)
    return m


def novice():
    m = person(dirty, dirty, BROWN_HAIR)
    bare_legs(m)
    skirt(m, dirty, low=3)
    tatters(m, 14, (6, 7, 8, 9), keep=lambda x, y: 0 if x > 2 else 6, edge=DRAB_DARK)
    bell(m, dirty, DRAB_DARK)
    torn_sleeve(m, -1, 10, frayed=DRAB_DARK, seed=2)
    for (x, y, z) in [p for p, b in m.bones.items() if b == 'RightLowerArm' and (abs(p[1]) == 2 or p[2] in (16, 20)) and p[0] < -11]:
        m.cut(x, y, z)
    belt(m, PLUM, None)
    m.put('Hips', 2, 3, -4, -4, 5, 12, lambda x, y, z: PLUM if x == 2 else PLUM_DARK), m.cut(2, -4, 5)
    sash = lambda x, y, z: PLUM_DARK if (x + z) % 3 == 0 else PLUM  # noqa: E731
    strap(m, 1, sash, wide=2)
    hole(m, [(-3, 17), (-2, 17), (-3, 16), (-4, 16), (-3, 18)], frayed=DRAB_DARK), hole(m, [(3, 14), (4, 14), (3, 13)], frayed=DRAB_DARK)
    hole(m, [(-3, 15), (-2, 15), (-3, 14), (-2, 13), (-2, 14)], back=True, frayed=DRAB_DARK)
    collar(m, LINEN)
    shaved(m, (176, 150, 134))
    paint(m, lambda b, x, y, z: b == 'Head' and m.colors[(x, y, z)] in BROWN_HAIR and z < 25, SKIN)
    for x, z in ((0, 26), (-1, 26), (1, 26), (0, 25)):
        m.recolor(x, -3, z, SICKLY_DARK if z == 26 else SICKLY)
    return young(m)


def singed():
    def burnt(x, y, z):  # how far into the fire he stood
        return x * 0.9 - (z - 9) * 0.34 + ((x * 7 + y * 5 + z * 3) % 5) * 0.45

    def cloth(x, y, z):
        k = burnt(x, y, z)
        return (EMBER if (x + y * 2 + z) % 3 else EMBER_LIGHT) if 1.5 < k <= 1.9 else CHAR if k > 1.5 else SOOT if k > 0.9 else plum(x, y, z)
    m = person(cloth, rags, FAIR_HAIR)
    torn_leg(m, 1, 6, CHAR, lambda x, y, z: SOOT if (x + z * 2) % 4 == 0 else SKIN), torn_leg(m, -1, 3, BROWN_DARK)
    barefoot(m)
    skirt(m, cloth, low=3)
    tatters(m, 4, (3, 4, 5, 6), keep=lambda x, y: 9 if x >= 4 else 8 if x == 3 else 7 if x == 2 else 6 if x == 1 else 0, edge=None)
    for at in [p for p, b in m.bones.items() if (b in SKIRT or b == 'Hips' and abs(p[1]) >= 3) and p[0] > 0 and (p[0], p[1], p[2] - 1) not in m.bones and p[2] < 11]:
        m.recolor(*at, EMBER if (at[0] + at[1]) % 3 else EMBER_LIGHT)
    for s in (1, -1):
        paint(m, lambda b, x, y, z, s=s: ('Arm' in b) and x * s > 0, plum if s < 0 else CHAR)
    bell_ = Model()
    bell(bell_, plum, PLUM_DARK)
    for (x, y, z), b in bell_.bones.items():
        if x < 0:
            m.bones[(x, y, z)], m.colors[(x, y, z)] = b, bell_.colors[(x, y, z)]
    torn_sleeve(m, 1, 8, lambda x, y, z: SOOT if (x * 2 + y + z) % 5 == 0 else SKIN, EMBER)
    hole(m, [(3, 16), (4, 16), (3, 15), (4, 15), (2, 15), (3, 14), (4, 17)], under=lambda x, y, z: SOOT if x == 4 else SKIN, frayed=EMBER)
    hole(m, [(3, 17), (2, 16), (3, 16), (3, 15), (4, 16), (2, 15)], back=True, under=SKIN, frayed=EMBER)
    rope(m, end=-3)
    hood_down(m, lambda x, y, z: CHAR if x >= 2 else plum(x, y, z), PLUM_DARK)
    tufts(m, FAIR_HAIR)
    paint(m, lambda b, x, y, z: b in ('Hat', 'Head') and x >= 2 and z >= 25 and m.colors[(x, y, z)] in FAIR_HAIR, lambda x, y, z: CHAR if (x + y + z) % 3 else SOOT)
    for at in ((3, 0, 29), (4, 2, 26)):
        if at in m.colors:
            m.recolor(*at, EMBER)
    for at in ((2, -3, 22), (2, -3, 21), (3, -2, 22), (3, -2, 23), (3, -1, 22), (-2, -3, 23)):
        m.recolor(*at, SOOT)
    return young(m)


def marked():
    m = person(SKIN, rags, LANK_HAIR)
    bare(m, chest=True)
    bracers(m, PLUM_DARK, PLUM_DEEP, 12)
    barefoot(m)
    skirt(m, plum, low=3)
    tatters(m, 2, (3, 4, 5, 6))
    roll_ = lambda x, y, z: PLUM_LIGHT if (x + y + z) % 3 == 0 else PLUM_DARK if z == 12 else PLUM  # noqa: E731
    for z in (12, 13):  # the top of it, let down over his belt
        for x in range(-5, 6):
            for y in range(-3, 4):
                if (abs(x) == 5) != (abs(y) == 3) and not (z == 13 and (x * 3 + y) % 5 == 0):
                    m.put('Hips', x, x, y, y, z, z, roll_)
    for x0, low in ((-4, 4), (2, 6)):  # and its sleeves
        m.put('Hips', x0, x0 + 1, -5, -4, low, 12, lambda x, y, z: PLUM_DEEP if (x + z) % 3 == 0 else PLUM_DARK)
        m.cut(x0, -5, low), m.cut(x0 + 1, -4, low)
    big = {(x, z): 1 for x, z in ((-1, 2), (0, 2), (1, 2), (-2, 1), (2, 1), (-3, 0), (3, 0), (-2, -1), (2, -1), (-1, -2), (0, -2), (1, -2))}
    big.update({(0, 0): 2, (0, 1): 2, (-1, 0): 2, (1, 0): 2, (0, -1): 2})
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2, SKIN)
    mark(m, big, 0, 16, SICKLY_DARK, SICKLY)
    m.recolor(0, -2, 16, PUPIL)
    for z in range(14, 20):  # and his spine
        m.recolor(0, 2, z, SICKLY_DARK if z % 2 else SKIN_DARK), m.recolor(1 if z % 2 else -1, 2, z, SICKLY_DARK)
    paint(m, lambda b, x, y, z: 'UpperArm' in b and abs(x) in (7,), SICKLY_DARK)
    long_hair(m, LANK_HAIR)
    c = strands(LANK_HAIR)
    disk(m, 28, 3.9, c)
    m.put('Hat', -3, -1, -4, -4, 26, 27, c), m.put('Hat', 1, 3, -4, -4, 26, 27, c)
    for s in (1, -1):
        m.put('Hat', 3 * s, 3 * s, -4, -4, 21, 25, c), m.put('Hat', 4 * s, 4 * s, -3, 3, 22, 27, c)
    m.put('Hat', -3, 3, 4, 4, 20, 27, c)
    for x in (-3, -1, 2):
        m.cut(x, 4, 20)
    return young(m)


def ragpicker():
    cloths = (PLUM, PLUM_DARK, BROWN, PLUM, SACK, PLUM_LIGHT, PLUM_DARK)

    def pieced(x, y, z):
        i, j = (x + (20 if y < 0 else 42)) // 4, (z + (x + 20) // 4 % 2 * 2) // 4
        return cloths[(i * 2 + j * 3) % len(cloths)]
    m = person(pieced, folds(DRAB, DRAB_DARK), RED_HAIR, sleeve=lambda x, y, z: cloths[(abs(x) // 3 * 5 + (y + 1) // 2 + (x > 0)) % len(cloths)], boots=(LEATHER, LEATHER_DARK), tall=2)
    paint(m, lambda b, x, y, z: b == 'RightFoot' and y == -3, SKIN)  # a toe out
    skirt(m, pieced, low=4)
    tatters(m, 17, (4, 5, 6, 7, 9), edge=None)
    knee(m, -1, DRAB_DARK)
    torn_sleeve(m, -1, 11, frayed=SACK_DARK)
    bracers(m, SACK_DARK, LEATHER_DARK, 13)
    rope(m, end=-3)
    hole(m, [(3, 16), (2, 16), (3, 15), (2, 15), (3, 14)])
    scarf(m, PLUM, PLUM_DARK)
    bag = lambda x, y, z: SACK_DARK if (x + z) % 4 == 0 else SACK  # noqa: E731
    m.put('Chest', -2, 3, 3, 6, 11, 17, bag), rounded(m, (-2, 3), (6,), range(11, 18)), rounded(m, (-2, 3), (3, 6), (11,))  # what he has found
    m.put('Chest', 0, 1, 4, 5, 18, 18, twist), m.put('Chest', -1, 2, 3, 6, 19, 19, bag)
    m.put('Chest', -1, -1, 4, 4, 20, 21, BONE), m.put('Chest', 2, 2, 5, 5, 20, 22, PLUM_LIGHT), m.put('Chest', 1, 1, 6, 6, 20, 20, BRASS)
    m.recolor(0, 6, 14, SICKLY), m.recolor(1, 6, 14, SICKLY)
    strap(m, -1, twist, wide=1)
    curls(m, RED_HAIR)
    return young(m)


def clawed():
    m = person(plum, rags, BLACK_HAIR)
    torn_leg(m, 1, 4, BROWN_DARK), torn_leg(m, -1, 2, BROWN_DARK)
    barefoot(m)
    skirt(m, plum, low=3)
    tatters(m, 29, (3, 4, 5, 8))
    bell(m, plum, PLUM_DARK)
    torn_sleeve(m, 1, 7, seed=1)
    for (x, y, z) in [p for p, b in m.bones.items() if b == 'LeftLowerArm' and (abs(p[1]) == 2 or p[2] in (16, 20))]:
        m.cut(x, y, z)
    for i in range(4):  # that arm
        for y, z in ((-1, 19 - i // 2), (0, 19)):
            m.recolor(9 + i, y, z, SICKLY_DARK if (i + y) % 2 else SKIN)
    rope(m, end=-3)
    for x0 in (4, 1, -2):  # three claws, down across him, and a little of what they left in him
        cells = [(x, z) for x, z in slash(x0, 19, 7, -1, 2) if x >= -4]
        hole(m, cells)
        for x, z in cells[2:4]:
            at = outer(m, x, z, bones=('Spine', 'Chest'))
            m.recolor(*at, SICKLY_DARK)
    for x0 in (3, 0):
        hole(m, slash(x0, 18, 5, -1, 2), back=True, frayed=PLUM_LIGHT)
    collar(m, PLUM_DARK)
    swept(m, BLACK_HAIR, -1)
    for at in ((3, -2, 21), (3, -2, 22), (3, -1, 23), (2, -3, 21), (3, 0, 22)):  # and up his neck
        m.recolor(*at, SICKLY_DARK)
    return young(m)


# --- In shirts and trousers ---

def untucked(m, color, seed, edge, low=9):
    """The tail of his shirt, out and torn."""
    skirt(m, color, low=low)
    tatters(m, seed, (low, low + 1, low + 2, low), edge=edge)


def follower():
    m = person(plum, sacking, BROWN_HAIR)
    torn_leg(m, 1, 2, SACK_DARK), torn_leg(m, -1, 5, SACK_DARK, seed=1)
    knee(m, 1, SACK_DARK)
    barefoot(m)
    untucked(m, plum, 3, PLUM_DEEP, 8)
    rope(m, end=2)
    torn_sleeve(m, 1, 9), torn_sleeve(m, -1, 11, seed=2)
    neck_open(m, 18, 1)
    hole(m, [(4, 17), (3, 17), (4, 16), (4, 18)]), hole(m, [(-3, 13), (-4, 13), (-4, 14)])
    hole(m, slash(-2, 18, 5), back=True), hole(m, [(2, 14), (3, 14), (3, 13)], back=True)
    mark(m, EYE_MARK | {(-1, 0): 3, (1, 0): 3}, 0, 15, inner=PUPIL)
    swept(m, BROWN_HAIR)
    return young(m)


def farmhand():
    shirt = folds(LINEN, LINEN_DARK, 4)
    m = person(shirt, plum, FAIR_HAIR)
    torn_leg(m, 1, 4, PLUM_DEEP), torn_leg(m, -1, 2, PLUM_DEEP)
    knee(m, -1, PLUM_DEEP)
    paint(m, lambda b, x, y, z: b == 'LeftUpperLeg' and y == -1 and (x, z) in ((2, 8), (3, 8), (2, 7), (3, 7)), PLUM_LIGHT)
    barefoot(m)
    paint(m, lambda b, x, y, z: ('Foot' in b or 'LowerLeg' in b and z <= 1) and (x * 3 + y + z * 2) % 4 == 0, BROWN)
    belt(m, twist, None)
    torn_sleeve(m, 1, 8, frayed=DRAB), torn_sleeve(m, -1, 11, frayed=DRAB, seed=1)
    neck_open(m, 16, 1)
    hole(m, slash(-4, 17, 5, 1, 2), frayed=DRAB), hole(m, [(3, 14), (2, 14), (3, 13)], frayed=DRAB), hole(m, [(-2, 17), (-1, 17), (-2, 16), (-3, 16), (-1, 16), (-2, 15)], back=True, frayed=DRAB)
    for z in range(13, 20):  # one brace; the other hangs
        over(m, 3, -3, z, LEATHER), over(m, 3 - (19 - z) // 2, 3, z, LEATHER)
    m.put('Chest', 3, 3, -2, 2, 20, 20, LEATHER)
    m.put('Hips', -4, -4, -4, -4, 6, 12, LEATHER), m.put('Hips', -3, -3, -4, -4, 6, 6, LEATHER_DARK)
    scarf(m, PLUM, PLUM_DARK, tail=False)
    over(m, 0, -4, 18, PLUM_DARK), over(m, 1, -4, 17, PLUM)
    m.put('Chest', -1, 1, -4, -4, 18, 18, PLUM), m.put('Chest', 0, 0, -4, -4, 17, 17, SICKLY)
    mop(m, FAIR_HAIR, fringe=(25, 26, 26, 25, 26, 26, 25))
    for x, y, z in ((-2, 1, 30), (3, -2, 29), (-4, 0, 28), (2, 3, 29)):  # straw
        on(m, x, y, z, OCHRE_LIGHT)
    return young(m)


def deckhand():
    jersey = lambda x, y, z: LINEN if z % 2 else PLUM  # noqa: E731
    sleeve = lambda x, y, z: LINEN if abs(x) % 2 else PLUM  # noqa: E731
    cloth = folds(BROWN_DARK, (64, 50, 40))
    m = person(jersey, cloth, BLACK_HAIR, sleeve=sleeve)
    torn_leg(m, 1, 5, (64, 50, 40)), torn_leg(m, -1, 4, (64, 50, 40), seed=2)
    barefoot(m)
    rope(m, end=-4)
    torn_sleeve(m, 1, 6), torn_sleeve(m, -1, 9, seed=1)
    hole(m, [(4, 19), (3, 19), (4, 18), (3, 18), (2, 19), (4, 17)]), hole(m, [(-1, 15), (-2, 15), (-2, 14), (-1, 14), (0, 14), (-3, 14)]), hole(m, [(3, 14), (2, 13), (3, 13)])
    hole(m, [(1, 17), (2, 17), (2, 16), (1, 16), (3, 16), (2, 15)], back=True), hole(m, [(-3, 14), (-3, 13), (-2, 13)], back=True)
    arm_ = lambda x, y, z: (abs(x) + {-1: 0, 1: 2}.get(y, 1 if z == 19 else 3)) % 4 == 0  # noqa: E731
    paint(m, lambda b, x, y, z: b in ('LeftLowerArm', 'LeftUpperArm') and x >= 8 and arm_(x, y, z), SICKLY_DARK)  # an arm of it, wound about his
    m.recolor(14, 0, 19, SICKLY_DARK)
    knit = lambda x, y, z: PLUM_DEEP if z % 2 and (x + y) % 2 else PLUM_DARK  # noqa: E731
    shell(m, 26, 27, lambda x, y, z: PLUM_LIGHT if z == 26 else knit(x, y, z))
    m.put('Hat', -4, 4, -4, 4, 28, 28, knit), rounded(m, (-4, 4), (-4, 4), (28,))
    disk(m, 29, 3.7, knit), disk(m, 30, 2.6, knit, y0=0.8)
    c = strands(BLACK_HAIR)
    for x, low in ((-3, 24), (-2, 25), (2, 25), (3, 23)):
        m.put('Hat', x, x, -4, -4, low, 25, c)
    for s in (1, -1):
        m.put('Hat', 4 * s, 4 * s, -2, 3, 23, 25, c)
    m.put('Hat', -3, 3, 4, 4, 21, 25, c)
    for x in (-3, 0, 2):
        m.cut(x, 4, 21)
    return young(m)


def student():
    shirt = folds(LINEN_LIGHT, LINEN, 4)
    waist = folds(PLUM_DARK, PLUM_DEEP)
    grey = folds(GREY_DARK, (66, 68, 74))
    m = person(shirt, grey, BROWN_HAIR, boots=(BLACK, BLACK_LIGHT), tall=1)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and (y >= 0 or abs(x) >= 2), waist)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y <= 0 and x <= -2 and z <= 15 + (x % 2), shirt)  # half of it gone
    for z in (14, 16, 18):
        m.recolor(2, -2, z, BRASS)
    torn_leg(m, 1, 3, GREY_DARK, seed=1), knee(m, -1, (66, 68, 74)), knee(m, 1, (66, 68, 74), ((2, 7), (3, 7), (3, 8)))
    paint(m, lambda b, x, y, z: b == 'LeftFoot' or b == 'LeftLowerLeg' and z <= 1, SKIN)  # one shoe
    untucked(m, shirt, 6, LINEN_DARK, 9)
    belt(m, LEATHER_DARK, None)
    torn_sleeve(m, 1, 10, frayed=LINEN_DARK), torn_sleeve(m, -1, 8, frayed=LINEN_DARK, seed=2)
    hole(m, [(-3, 15), (-4, 14), (-3, 14), (-4, 15)], frayed=LINEN_DARK), hole(m, slash(2, 18, 5, -1), back=True, under=LINEN)
    collar(m, LINEN_LIGHT)
    m.put('Chest', -1, 0, -4, -3, 19, 19, OCHRE_DARK), m.put('Chest', 1, 1, -3, -3, 15, 18, lambda x, y, z: OCHRE_DARK if z % 2 else OCHRE)
    hole(m, [(0, 18), (0, 17)])
    paint(m, lambda b, x, y, z: b == 'RightHand' and abs(x) == 15, BLACK_LIGHT)
    m.put('Hips', 5, 7, -2, 2, 7, 11, lambda x, y, z: LINEN_LIGHT if x == 6 and (z == 11 or abs(y) == 2) else WEED_DARK if (y + z) % 4 else WEED)  # the book that did it
    m.recolor(7, 0, 9, SICKLY), m.recolor(7, 1, 9, SICKLY_DARK), m.recolor(7, -1, 9, SICKLY_DARK), m.recolor(7, 0, 10, SICKLY_DARK), m.recolor(7, 0, 8, SICKLY_DARK)
    c = strands(BROWN_HAIR)  # parted, once
    disk(m, 28, 3.9, c)
    m.put('Hat', -1, 3, -3, 2, 29, 29, c)
    m.put('Hat', -1, 3, -4, -4, 26, 28, c), m.put('Hat', 3, 3, -4, -4, 25, 25, c), m.put('Hat', -3, -2, -4, -4, 27, 27, c)
    m.put('Hat', 4, 4, -3, 2, 25, 28, c), m.put('Hat', -1, -1, 3, 3, 29, 30, c), m.put('Hat', -3, 3, 4, 4, 25, 27, c)
    for s in (1, -1):
        m.put('Hat', 2 * s, 2 * s, -4, -4, 23, 23, BRASS), m.put('Hat', s, s, -4, -4, 23, 23, BRASS)
        m.put('Hat', 3 * s, 3 * s, -4, -4, 24, 24, BRASS), m.put('Hat', 4 * s, 4 * s, -3, -1, 24, 24, BRASS_DARK)
    m.put('Hat', 0, 0, -4, -4, 24, 24, BRASS)
    m.recolor(0, -4, 23, SKIN)
    return young(m)


def stowaway():
    coat = folds(PLUM_DARK, PLUM_DEEP, 4)
    cloth = folds(BROWN, BROWN_DARK)
    m = person(SKIN, cloth, LANK_HAIR, sleeve=coat, boots=(LEATHER, LEATHER_DARK), tall=2)
    bare(m, arms=False, chest=True)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and (y >= 0 or abs(x) >= 4), coat)
    torn_leg(m, 1, 3, BROWN_DARK), knee(m, 1, BROWN_DARK), knee(m, -1, BROWN_DARK, ((2, 5), (2, 6), (3, 6)))
    paint(m, lambda b, x, y, z: 'Foot' in b and y == -3 and x in (1, 2, -3), SKIN)
    skirt(m, coat, low=3, open_=3)
    tatters(m, 12, (3, 4, 5, 6, 8))
    for z in range(13, 20):  # its edges, standing out from him
        for s in (1, -1):
            if not (s > 0 and z in (15, 16)):
                m.put(trunk(z), 3 * s, 4 * s, -3, -3, z, z, PLUM if (z + s) % 4 else PLUM_LIGHT)
    for (x, y, z), b in list(m.bones.items()):  # the rope is his trousers', under it
        if b == 'Hips' and z == 12 and y == -2 and abs(x) <= 3:
            m.recolor(x, y, z, twist(x, y, z))
    m.put('Hips', 0, 1, -3, -3, 12, 12, twist), m.put('Hips', 1, 1, -3, -3, 9, 11, twist)
    bell(m, coat, PLUM_DEEP)
    for s in (1, -1):  # sleeves too long for him
        paint(m, lambda b, x, y, z, s=s: b == dwarf._side(s) + 'Hand' and abs(x) == 14, PLUM_DEEP)
    paint(m, lambda b, x, y, z: b == 'LeftUpperArm' and (x, z) in ((7, 18), (8, 18), (7, 17), (8, 19)) and y == -1, SKIN)
    paint(m, lambda b, x, y, z: b == 'RightUpperArm' and (x, z) in ((-6, 18), (-7, 18), (-7, 17)), LINEN_DARK)
    hole(m, slash(-3, 18, 6), back=True, under=SKIN), patch(m, 1, 14, BROWN_LIGHT, back=True), patch(m, -3, 9, SACK_DARK, back=True)
    m.put('Chest', -4, 4, 3, 3, 19, 22, coat), m.put('Chest', -4, -4, -2, 3, 20, 21, PLUM_DARK), m.put('Chest', 4, 4, -2, 3, 20, 21, PLUM_DARK)  # its collar, up
    m.put('Chest', -3, 3, 4, 4, 20, 22, PLUM_DARK)
    thong(m)
    mop(m, LANK_HAIR, fringe=(25, 24, 26, 25, 26, 25, 24), side=24, back=23)
    return young(m)


def deserter():
    coat = folds(PLUM, PLUM_DARK, 4)
    white = folds(LINEN, LINEN_DARK, 4)
    m = person(coat, white, BROWN_HAIR, boots=(BOOT, BOOT_DARK), tall=4)
    knee(m, -1, DRAB, ((2, 5), (3, 5), (2, 6), (3, 6), (3, 7)))
    wrap = lambda x, y, z: LINEN_LIGHT if (x + z) % 3 else LINEN_DARK  # noqa: E731
    paint(m, lambda b, x, y, z: b == 'LeftUpperLeg' and z in (6, 7, 8), wrap)
    skirt(m, lambda x, y, z: LINEN_DARK if abs(x) <= 2 else coat(x, y, z), low=7, open_=2)
    tatters(m, 9, (7, 8, 9, 10))
    belt(m, LEATHER_DARK, BRASS)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1, lambda x, y, z: LINEN if z > 14 else LINEN_DARK)
    for z in range(13, 20):
        for s in (2, -2):
            over(m, s, -3, z, PLUM_LIGHT)
    for x, z in ((2, 18), (2, 14), (-2, 16)):  # what buttons he has left
        at = outer(m, x, z)
        m.recolor(*at, BRASS)
    torn_sleeve(m, 1, 6, seed=1), cuffs(m, PLUM_LIGHT, 12)
    paint(m, lambda b, x, y, z: b == 'LeftLowerArm', wrap), paint(m, lambda b, x, y, z: b == 'LeftUpperArm' and x == 9, SKIN)
    paint(m, lambda b, x, y, z: b == 'RightLowerArm' and x < -11, lambda x, y, z: PLUM_LIGHT if (y + z) % 3 else SKIN)
    shoulder(m, -1, OCHRE_DARK, OCHRE, 7, sides=False)
    for y in (-2, 0, 2):
        m.put('RightPauldron', -8, -8, y, y, 19, 20, OCHRE)
    hole(m, [(4, 15), (3, 15), (4, 14), (3, 14), (4, 16)], under=LINEN_DARK), hole(m, slash(-4, 17, 4, 1, 2), under=LINEN)
    hole(m, slash(3, 18, 5, -1), back=True, under=LINEN), hole(m, [(-3, 14), (-2, 14), (-3, 13)], back=True)
    collar(m, PLUM_LIGHT)
    m.cut(2, -3, 20), m.cut(1, -3, 20)
    tufts(m, BROWN_HAIR)
    shell(m, 25, 26, wrap)
    m.put('Hat', 4, 4, -2, -1, 24, 24, wrap)
    for x, z in ((-1, 26), (0, 26), (1, 26), (-1, 25), (1, 25), (0, 25)):  # whose side he is on now
        m.recolor(x, -4, z, SICKLY if (x, z) == (0, 25) else SICKLY_DARK)
    m.put('Hat', -4, -4, 3, 4, 21, 25, wrap), m.put('Hat', -3, -3, 5, 5, 20, 23, LINEN_DARK)
    return young(m)


def keeper():
    m = person(plum, sacking, BLACK_HAIR, sleeve=SKIN)
    bare(m)
    torn_leg(m, 1, 4, SACK_DARK, seed=1), torn_leg(m, -1, 5, SACK_DARK)
    knee(m, 1, SACK_DARK, ((2, 7), (3, 7), (2, 8)))
    barefoot(m)
    paint(m, lambda b, x, y, z: 'UpperArm' in b and (abs(x) == 5 or abs(x) == 6 and (y + z) % 2), PLUM_DEEP)
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 1, lambda x, y, z: SKIN_DARK if (x, z) in ((0, 17), (0, 15), (0, 13)) else SKIN)  # open down the front
    hole(m, [(2, 14), (2, 13), (3, 13)]), hole(m, [(-2, 17), (-3, 17), (-2, 16)]), hole(m, slash(-3, 18, 5), back=True), hole(m, [(2, 15), (3, 15), (3, 14)], back=True)
    untucked(m, plum, 13, PLUM_DEEP, 9)
    for (x, y, z) in [p for p, b in m.bones.items() if p[1] <= -2 and abs(p[0]) <= 1 and 7 <= p[2] <= 11 and (b in SKIRT or b == 'Hips' and p[1] <= -3)]:
        m.cut(x, y, z)
    belt(m, twist, None)
    bracers(m, PLUM_DARK, PLUM_DEEP, 12)
    skin = lambda x, y, z: OCTO_LIGHT if (x * 3 + y * 5 + z) % 8 == 0 else OCTO_DARK if (x + y * 2 + z * 3) % 7 == 0 else OCTO  # noqa: E731
    m.put('Chest', 4, 8, -3, 2, 20, 21, skin), rounded(m, (4, 8), (-3, 2), (20, 21))  # it chose him
    m.put('Chest', 4, 8, -2, 3, 22, 25, skin), rounded(m, (4, 8), (-2, 3), (22, 23, 24, 25))
    m.put('Chest', 5, 7, -1, 3, 26, 26, skin), m.put('Chest', 5, 7, 4, 4, 22, 25, OCTO_DARK)
    for x in (5, 7):
        m.put('Chest', x, x, -3, -3, 22, 23, OCHRE_LIGHT), m.recolor(x, -3, 22, BLACK)
    for arm_ in ([(4, -4, 20), (3, -4, 19), (2, -4, 18), (2, -4, 17), (1, -4, 16), (1, -4, 15), (2, -4, 14)], [(5, -4, 20), (5, -4, 19), (4, -4, 18), (4, -4, 17), (4, -4, 16), (3, -4, 15)],
                 [(3, -3, 20), (2, -3, 20), (1, -4, 20), (0, -4, 20), (-1, -4, 20), (-2, -4, 19), (-3, -4, 18), (-3, -4, 17)], [(4, 3, 20), (3, 3, 19), (2, 3, 18), (2, 3, 17), (1, 3, 16), (1, 3, 15), (2, 3, 14)],
                 [(4, 3, 21), (3, 4, 20), (1, 4, 20), (2, 4, 20), (0, 4, 19), (-1, 3, 19), (-2, 3, 18), (-2, 3, 17)], [(8, -2, 21), (9, -2, 21), (9, -2, 22), (10, -2, 23), (10, -2, 24), (9, -2, 25)]):
        last = arm_[0]
        for i, at in enumerate(arm_):
            way = list(last)
            for axis in (2, 1, 0):  # a face at a time, so that it holds together
                way[axis] = at[axis]
                if m.bones.get(tuple(way)) not in ('Head', 'Hat'):
                    m.put('Chest', way[0], way[0], way[1], way[1], way[2], way[2], OCTO_LIGHT if i % 3 == 1 else OCTO)
            last = at
    for (x, y, z) in ((4, -3, 19), (4, -3, 18), (5, -3, 19), (2, -3, 18), (2, -3, 17), (1, -3, 16), (1, -3, 15), (4, -3, 17), (-2, -3, 19), (-3, -3, 18), (0, -3, 20), (-1, -3, 20)):
        if (x, y, z) not in m.bones:
            m.put('Chest', x, x, y, y, z, z, OCTO_DARK)
    curls(m, BLACK_HAIR)
    for at in [p for p, b in m.bones.items() if b == 'Hat' and p[0] >= 5]:
        m.cut(*at)
    return young(m)


def dreamer():
    gown = folds(LINEN_LIGHT, LINEN, 4)
    stripes = lambda x, y, z: PLUM_DARK if (abs(x) + y) % 2 else PLUM_LIGHT  # noqa: E731
    m = person(gown, stripes, FAIR_HAIR, belt=LINEN)
    torn_leg(m, 1, 3, PLUM_DEEP), torn_leg(m, -1, 5, PLUM_DEEP, seed=1)
    barefoot(m)
    skirt(m, gown, low=5)
    tatters(m, 19, (5, 6, 7, 9, 10), edge=LINEN_DARK)
    bell(m, gown, LINEN_DARK)
    torn_sleeve(m, -1, 10, frayed=LINEN_DARK, seed=1)
    for (x, y, z) in [p for p, b in m.bones.items() if b == 'RightLowerArm' and (abs(p[1]) == 2 or p[2] in (16, 20)) and (p[0] < -11 or (p[1] + p[2]) % 3 == 0)]:
        m.cut(x, y, z)
    neck_open(m, 15, 1)
    hole(m, [(-3, 14), (-4, 14), (-3, 13), (-4, 13), (-3, 12)], frayed=LINEN_DARK), hole(m, slash(3, 17, 4, 1, 3), frayed=LINEN_DARK), hole(m, [(1, 14), (2, 14), (2, 13), (3, 13)], back=True, frayed=LINEN_DARK)
    blanket = lambda x, y, z: PLUM_LIGHT if (x + y) % 4 == 0 else PLUM  # noqa: E731
    m.put('Chest', -4, 4, 3, 3, 20, 20, blanket)  # his blanket, come with him
    for z in range(13, 21):
        m.put(trunk(z), -4, 4, 4, 4, z, z, blanket)
    tail = Model()
    skirt(tail, blanket, low=3)
    for (x, y, z), b in tail.bones.items():
        if y >= 3 and x <= 2:
            m.bones[(x, y, z)], m.colors[(x, y, z)] = b, tail.colors[(x, y, z)]
    m.put('Hips', -4, 4, 3, 4, 12, 12, blanket)
    for x, low in ((-5, 4), (-4, 3), (-3, 5), (-2, 5), (-1, 3), (0, 4), (1, 6), (2, 7)):
        for z in range(3, low):
            m.cut(x, 4, z)
    for x, z in ((3, 13), (4, 13), (4, 14), (3, 12), (4, 12), (-2, 16), (-1, 16), (-2, 15), (-1, 15), (-1, 9), (0, 9)):
        for y in ((4,) if z > 12 else (3, 4)):
            if m.bones.get((x, y, z)) in ('Spine', 'Chest', 'Hips') + SKIRT:
                m.cut(x, y, z)
    for s in (1, -1):
        m.put('Chest', 4 * s, 4 * s, -3, 3, 20, 20, blanket), m.put('Chest', 3 * s, 4 * s, -3, -3, 17 + (s < 0), 19, blanket)
    m.put('Chest', 4, 4, -3, -3, 15, 16, PLUM_DARK)
    tufts(m, FAIR_HAIR, wild=2)
    young(m)
    for x in (-1, 1):  # he is not awake
        m.recolor(x, -3, 24, SICKLY), m.recolor(2 * x, -3, 24, SICKLY_DARK)
        m.recolor(x, -3, 23, HOLLOW), m.recolor(2 * x, -3, 23, HOLLOW)
    m.recolor(0, -3, 21, LIPS)
    return m


def ruined_heir():
    velvet = folds(PLUM, PLUM_DARK)
    lace = lambda x, y, z: LINEN_LIGHT if (x + z) % 2 else LINEN  # noqa: E731
    m = person(velvet, velvet, BLACK_HAIR, boots=(LINEN_LIGHT, LINEN), tall=4)
    paint(m, lambda b, x, y, z: b == 'LeftFoot' or b == 'LeftLowerLeg' and z <= 1, SKIN)
    torn_leg(m, 1, 5, PLUM_DEEP), knee(m, -1, PLUM_DEEP, ((2, 6), (3, 6), (2, 7), (3, 7)))
    paint(m, lambda b, x, y, z: b == 'RightFoot', lambda x, y, z: BLACK if z else SOLE), m.put('RightFoot', -3, -2, -4, -4, 1, 1, BRASS)
    paint(m, lambda b, x, y, z: b == 'RightLowerLeg' and (x, z) in ((-2, 3), (-3, 3), (-3, 2)) and y == -1, SKIN)
    gold = lambda x, y, z: OCHRE_LIGHT if x == 0 and z % 2 else OCHRE_DARK if abs(x) == 2 else OCHRE  # noqa: E731
    paint(m, lambda b, x, y, z: b in ('Spine', 'Chest') and y == -2 and abs(x) <= 2, gold)
    skirt(m, velvet, low=4, open_=3)
    tatters(m, 23, (4, 5, 6, 8), edge=OCHRE_DARK)
    m.put('Hips', -2, 2, -3, -3, 10, 12, gold), m.cut(-2, -3, 10), m.cut(-1, -3, 10), m.cut(2, -3, 10)
    for z in range(13, 20):
        for s in (1, -1):
            over(m, 3 * s, -3, z, PLUM_LIGHT)
    m.put('Chest', -1, 1, -4, -3, 18, 20, lace), m.cut(1, -4, 18), m.put('Chest', -1, -1, -4, -4, 17, 17, lace)  # what was a cravat
    collar(m, PLUM_DARK), m.put('Chest', -1, 1, -4, -4, 19, 20, lace)
    for s in (1, -1):
        S = dwarf._side(s) + 'LowerArm'
        m.put(S, 11 * s, 12 * s, -2, 2, 16, 20, lambda x, y, z: OCHRE_DARK if abs(x) == 11 else PLUM_LIGHT), rounded(m, (11 * s, 12 * s), (-2, 2), (16, 20))
        paint(m, lambda b, x, y, z, S=S: b == S and abs(x) == 13, lace)
        for y, z in ((-1, 16), (1, 16), (0, 20), (2, 18)):
            m.put(S, 13 * s, 13 * s, y, y, z, z, LINEN)
    for y, z in ((-2, 17), (0, 16), (-1, 20), (2, 19), (-2, 18)):
        m.cut(12, y, z), m.cut(11, y, z) if y < 0 else None
    paint(m, lambda b, x, y, z: b == 'LeftUpperArm' and (x in (5, 6) and (x + y + z) % 2 == 0 or x == 6), lace)  # come away at the shoulder
    paint(m, lambda b, x, y, z: b == 'RightUpperArm' and (x, z) in ((-8, 18), (-7, 18), (-8, 17)), LINEN)
    hole(m, [(-2, 15), (-1, 15), (-2, 14), (-1, 14), (-2, 13)], under=SKIN, frayed=OCHRE_DARK), hole(m, slash(-3, 18, 6), back=True, under=LINEN), hole(m, [(3, 15), (2, 15), (3, 14)], back=True, under=LINEN)
    m.put('Chest', 2, 2, -3, -3, 15, 15, SICKLY), m.put('Chest', 2, 2, -3, -3, 16, 16, BRASS)
    tied(m, BLACK_HAIR)
    return young(m)


def fanatic():
    m = person(SKIN, SKIN, LANK_HAIR)
    bare(m, chest=True)
    bare_legs(m)
    paint(m, lambda b, x, y, z: b == 'Hips' or 'UpperLeg' in b and z >= 8, folds(BROWN_DARK, (64, 50, 40)))
    torn_leg(m, 1, 6, BROWN_DARK), torn_leg(m, -1, 5, BROWN_DARK, seed=1)
    paint(m, lambda b, x, y, z: 'Leg' in b and m.colors[(x, y, z)] not in (SKIN, SKIN_DARK, BROWN_DARK), folds(BROWN_DARK, (64, 50, 40)))
    skirt(m, plum, low=4)
    tatters(m, 40, (4, 5, 7, 9, 10), keep=lambda x, y: 9 if abs(x) >= 4 else 0)
    rope(m, end=2)
    scraps = {(x, z) for z in range(13, 20) for x in range(-4, 5) if x > 4 - (z - 12) * 0.55 or x < -4 + (z - 13) * 0.5 or z < 14 + (x * x + x) % 3 - 1}  # what is left of a shirt
    for x, z in scraps:
        m.recolor(x, -2, z, plum(x, -2, z))
        if (x + z) % 4:
            m.recolor(x, 2, z, plum(x, 2, z))
    for z in range(13, 20):
        for s in (4, -4):
            for y in (-1, 0, 1):
                m.recolor(s, y, z, plum(s, y, z)) if (y + z + s) % 4 else None
    m.recolor(4, -2, 16, SKIN) if (4, -2, 16) in m.colors else None
    wound = lambda x, y, z: PLUM_DEEP if (abs(x) + y + z) % 3 == 0 else PLUM_LIGHT if (abs(x) + z) % 4 == 0 else PLUM  # noqa: E731
    paint(m, lambda b, x, y, z: 'LowerArm' in b and abs(x) != 11, wound)
    for s, drop in ((1, 14), (-1, 13)):  # rags, trailing
        m.put(dwarf._side(s) + 'LowerArm', 12 * s, 12 * s, 0, 1, drop, 16, PLUM_DARK), m.cut(12 * s, 0, drop)
    paint(m, lambda b, x, y, z: 'Hand' in b and y == 0 and abs(x) == 15, SICKLY)
    c = strands(LANK_HAIR)
    long_hair(m, LANK_HAIR)
    paint(m, lambda b, x, y, z: b == 'Head' and y == -3 and z >= 25 and abs(x) <= 2, SKIN)
    m.recolor(-2, -3, 25, LANK_HAIR[1]), m.recolor(2, -3, 25, LANK_HAIR[1])
    for x, z in ((-1, 26), (1, 26), (0, 27), (0, 25), (0, 26)):  # the eye that matters
        m.recolor(x, -3, z, SICKLY)
    m.recolor(0, -3, 26, PUPIL)
    disk(m, 28, 3.8, c), disk(m, 29, 3.0, c, y0=0.8)
    for s in (1, -1):
        for y in range(-2, 4):
            m.put('Hat', 4 * s, 4 * s, y, y, 21 + (y * y + s) % 3, 28, c)
        for y, z in ((-1, 28), (1, 27), (3, 26), (0, 25), (2, 23)):
            on(m, 5 * s, y, z, c)
    for x, y, z in ((-3, 1, 30), (3, 2, 30), (0, 2, 30), (-1, 3, 31), (2, 0, 30), (-4, 1, 30), (4, 2, 30), (1, 3, 30), (-2, -1, 29), (-3, -2, 29), (2, -2, 29)):
        on(m, x, y, z, c)
    for x in range(-3, 4):
        m.put('Hat', x, x, 4, 4, 18 + (x * x + x) % 4, 28, c)
    return young(m)


TORN = [('Acolyte', acolyte), ('Torn Hood', torn_hood), ('Scourged', scourged), ('Chanter', chanter), ('Zealot', zealot),
        ('Novice', novice), ('Singed', singed), ('Marked', marked), ('Ragpicker', ragpicker), ('Clawed', clawed),
        ('Follower', follower), ('Farmhand', farmhand), ('Deckhand', deckhand), ('Student', student), ('Stowaway', stowaway),
        ('Deserter', deserter), ('Keeper', keeper), ('Dreamer', dreamer), ('Ruined Heir', ruined_heir), ('Fanatic', fanatic)]
# 41 is 21 with nothing about his neck, 21B in the pictures: the user would have the plainest of them wear no adornment.
CULTISTS = first.CULTISTS + TORN + [('Acolyte, no pendant', lambda: acolyte(pendant=False))]


if __name__ == '__main__':
    human.write_all(CULTISTS, 'Cultist', __doc__)

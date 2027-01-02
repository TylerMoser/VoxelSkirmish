"""What the scripts that draw the finished dwarves (../Dwarf*/make_dwarf_*.py) share: writing one in the Dwarven Guilds' palette,
and working out his layout for the game's rig. ../Human/human.py does the same for the Freemen with what is here.
"""
import itertools
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
CHARACTERS = os.path.dirname(HERE)
for folder in ('Breakers', 'Guildgunners', 'Initiates', 'Helmets', 'Beards', 'DwarfC'):
    sys.path.insert(0, os.path.join(CHARACTERS, folder))
sys.path.insert(0, HERE)

import make_dwarf_c as dwarf  # noqa: E402
import palette  # noqa: E402
import render  # noqa: E402

RIG = os.path.join(CHARACTERS, '..', '..', 'vcom', 'Scripts', 'Characters', 'VoxelRig.gd')
SHIFT = (dwarf.HALF_X, dwarf.FRONT, 0)  # from the drawing's coordinates to the file's


def finish(name, m, layout=None, faction=palette.DWARVEN_GUILDS):
    """Does what the script was asked to: writes the model and its preview, with --bones <out.json> which bone each voxel is
    drawn for as well, or with --layout only prints [layout]'s text. It is written in the palette of its [faction]."""
    if '--layout' in sys.argv:
        sys.stdout.write(layout())
        return
    for (x, y, z), bone in m.bones.items():
        assert abs(x) <= dwarf.HALF_X and y >= -dwarf.FRONT and 0 <= z < 32, (name, bone, x, y, z)
    folder = os.path.join(CHARACTERS, name)
    os.makedirs(folder, exist_ok=True)
    voxels = {tuple(a + b for a, b in zip(at, SHIFT)): c for at, c in m.colors.items()}
    size = faction.write(os.path.join(folder, name + '.vox'), voxels)
    views = ['front_left', 'front', 'side', 'back_right']
    images = [(view, render.render(faction.unified(voxels), view, scale=12)) for view in views]
    render.sheet(images, len(views), cell=(580, 480)).save(os.path.join(folder, 'Preview.png'))
    print('%s.vox: %d voxels, %d shades, %dx%dx%d' % ((name, len(voxels), len({faction.places[c] for c in voxels.values()})) + size))
    if '--bones' in sys.argv:
        with open(sys.argv[sys.argv.index('--bones') + 1], 'w') as f:
            json.dump({'%d,%d,%d' % tuple(a + b for a, b in zip(at, SHIFT)): bone for at, bone in m.bones.items()}, f)


def corners(m, bone, x, front, back, z, color):
    """A voxel at each corner of him, [x] to either side at [front] and at [back]: the user filled in those that showed as notches
    in a belt or a hem. In [bone], {end} is Front or Back and {side} Left or Right."""
    for s in (1, -1):
        for y, end in ((front, 'Front'), (back, 'Back')):
            m.put(bone.format(end=end, side=dwarf._side(s)), x * s, x * s, y, y, z, z, color)


def regions(m, shared, notes=None):
    """The lines of as few regions as give every voxel to the bone it was drawn for that the layouts it is made from ([shared], by
    their names in VoxelRig.gd) do not: those of each bone under its [notes], or with none, bone by bone."""
    drawn = {tuple(a + b for a, b in zip(at, SHIFT)): bone for at, bone in m.bones.items()}
    with open(RIG, encoding='utf-8') as f:
        text = f.read()
    given = []
    for name in reversed(shared):  # the later of "from" comes first
        block = text[text.index('const %s := {' % name):]
        found = re.findall(r'\[&"(\w+)", Vector3i\((\d+), (\d+), (\d+)\), Vector3i\((\d+), (\d+), (\d+)\)\]', block[:block.index('\n}')])
        given += [(bone, tuple(map(int, at[:3])), tuple(map(int, at[3:]))) for bone, *at in found]
    amiss = {}
    for at, bone in drawn.items():
        if next((b for b, low, high in given if all(l <= v <= h for l, v, h in zip(low, at, high))), None) != bone:
            amiss.setdefault(bone, set()).add(at)
    out = []
    for note, bones in notes if notes is not None else [(None, sorted(amiss))]:
        if note:
            out.append('\t\t# ' + note)
        for bone in bones:
            for low, high in _boxes(amiss.pop(bone), {at for at, b in drawn.items() if b != bone}):
                out.append('\t\t[&"%s", Vector3i(%d, %d, %d), Vector3i(%d, %d, %d)],' % ((bone,) + low + high))
    assert not amiss, ('no note for', {bone: len(cells) for bone, cells in amiss.items()})
    return out


def layout(constant, words, m, rig, notes):
    """His layout, as VoxelRig.gd has it: [words] over it, what he shares with the other dwarves, the joint and the turn of his
    horns ([rig]), and as few regions as give every voxel to the bone it was drawn for, those of each bone under its [notes]."""
    held = set(m.bones.values())
    shared = ['DWARF', 'DWARF_BEARD'] if 'Beard' in held else ['DWARF']
    out = ['## ' + line for line in words.strip().splitlines()]
    out += ['const %s := {' % constant, '\t"from": [%s],' % ', '.join(shared)]
    (jx, jy, jz), (pitch, yaw, roll) = rig['joint'], rig['turn']
    if 'Crest' in held:
        out += ['\t## What is on his helmet and is no horn: no hand is kept clear of it.', '\t"extra_bones": [[&"Crest", &"Head"]],']
    out += ['\t"joints": {', '\t\t# Each horn turns about its root, at the helmet\'s side.',
            '\t\t&"LeftOrnament": Vector3(%g, %g, %g),' % (jx, jy, jz), '\t\t&"RightOrnament": Vector3(%g, %g, %g),' % (-jx, jy, jz)]
    if 'Crest' in held:
        out.append('\t\t&"Crest": Vector3(0, 25, 0),')
    out += ['\t},', '\t"regions": [']
    out += regions(m, shared, notes)
    out += ['\t],', '\t"turns": {', '\t\t&"LeftOrnament": Vector3(%g, %g, %g),' % (pitch, yaw, roll),
            '\t\t&"RightOrnament": Vector3(%g, %g, %g),' % (pitch, -yaw or 0, -roll or 0), '\t},', '}']
    return '\n'.join(out) + '\n'


def _counter(cells, most):
    """How many of [cells] are in a box, from a table of sums, whatever its size."""
    wide, deep = most[0] + 2, most[1] + 2
    sums = [0] * (wide * deep * (most[2] + 2))

    def at(x, y, z):
        return x + wide * (y + deep * z)
    for z in range(1, most[2] + 2):
        for y in range(1, most[1] + 2):
            row = 0
            for x in range(1, most[0] + 2):
                row += (x - 1, y - 1, z - 1) in cells
                sums[at(x, y, z)] = row + sums[at(x, y - 1, z)] + sums[at(x, y, z - 1)] - sums[at(x, y - 1, z - 1)]

    def count(low, high):
        (a, b, c), (d, e, f) = low, (high[0] + 1, high[1] + 1, high[2] + 1)
        return (sums[at(d, e, f)] - sums[at(a, e, f)] - sums[at(d, b, f)] - sums[at(d, e, c)]
                + sums[at(a, b, f)] + sums[at(a, e, c)] + sums[at(d, b, c)] - sums[at(a, b, c)])
    return count


def _boxes(cells, others):
    """Few boxes with all of [cells] in them and none of [others], each grown as far as it goes; 255 is as far as there is."""
    most = tuple(max(at[i] for at in cells | others) for i in range(3))
    foreign = _counter(others, most)
    left, out = set(cells), []
    while left:
        held = _counter(left, most)
        best = None
        for start in sorted(left)[::max(1, len(left) // 6)]:
            for order in itertools.permutations(range(6)):
                low, high = list(start), list(start)
                for side in order:
                    axis, up = side // 2, side % 2
                    end = high if up else low
                    while (high[axis] < most[axis]) if up else (low[axis] > 0):
                        end[axis] += 1 if up else -1
                        if foreign(low, high):
                            end[axis] -= 1 if up else -1
                            break
                has = held(low, high)
                if best is None or has > best[0]:
                    best = has, tuple(low), tuple(high)
        _, low, high = best
        left = {at for at in left if not all(l <= v <= h for l, v, h in zip(low, at, high))}
        out.append((low, tuple(255 if h == m else h for h, m in zip(high, most))))
    return out

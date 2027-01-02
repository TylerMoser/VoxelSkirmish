"""The Dwarven Guilds' Guildgunner, their gun specialist: a heavy green coat with a short cape, a cartridge belt over one
shoulder, goggles pushed up on an iron cap, a round brown beard and a young ram's dark horns. The Greatcoat, 4 of
../Guildgunners, with horns B. Writes, beside this file:

    DwarfGuildgunner.vox   him in the T-pose the game's rig needs, in the Dwarven Guilds' palette (../_tools/palette.py)
    Preview.png   him from four sides, as drawn

    python make_dwarf_guildgunner.py [--bones <out.json>] [--layout]

--bones also writes which bone each voxel is drawn for, keyed "X,Y,Z" in the model's own voxels, to check the layout's regions
against. --layout only prints that layout, for vcom/Scripts/Characters/VoxelRig.gd, worked out from the drawing.
../_tools/build.py runs this and puts him in the game.
"""
import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '_tools'))

import dwarves  # noqa: E402  (first: it finds the others)
import make_greatcoats as greatcoats  # noqa: E402

NAME = 'DwarfGuildgunner'


def build():
    m, rig = greatcoats.build('B')
    dwarves.corners(m, '{end}{side}Hem', 6, -4, 3, 6, dwarves.dwarf.ROBE)
    for x in (-3, 3):  # the foot of his hood, at the corners behind
        m.put('Head', x, x, 2, 2, 17, 17, dwarves.dwarf.ROBE)
    return m, rig


def layout():
    m, rig = build()
    return dwarves.layout('DWARF_GUILDGUNNER', """
[code]Characters/DwarfGuildgunner.vox[/code]: the Dwarven Guilds' Guildgunner, in a coat and
cape with a round beard, goggles on his cap and a young ram's horns
([code]MagicaVoxel/Characters/DwarfGuildgunner/[/code] draws him).""", m, rig, [
        ('The goggles.', ['Crest']),
        ("The cape's collar, and the cartridge belt over his chest.", ['Chest', 'Spine']),
        ('The horns, beside the head and over it.', ['LeftOrnament', 'RightOrnament'])])


if __name__ == '__main__':
    dwarves.finish(NAME, build()[0], layout)

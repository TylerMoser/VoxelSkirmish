"""The palette every model of a faction shares, so that they can be recoloured together: the same colour for the same thing, at
the same place, in every one of their .vox files.

A row of eight places for each kind of thing, its shades from dark to light, with room left for more. To give a faction's cloth
another colour is to change its Cloth row, places 1 to 8, and nothing else, whichever of its models it is. So:

- what is drawn new uses a shade that is here, or adds one to the end of its row; no place ever moves or changes its meaning;
- a thing has its own row though its colour matches another's, or the two could never be told apart again;
- each palette is written whole into every model of its faction, used or not;
- what two factions both have, their cloth, leather, steel, gold, skin, is in the same row, its shades in the same order, in both.

    python MagicaVoxel/Characters/_tools/palette.py

writes, for each faction, its chart (../Palettes/<Name>.png), the same as a palette MagicaVoxel opens
(../Palettes/<Name>_MagicaVoxel.png) and the names of its rows and shades for the game, where a player recolours them by those
(vcom/Resources/Palettes/<Name>.tres), and checks every finished model against it.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
CHARACTERS = os.path.dirname(HERE)
sys.path.insert(0, HERE)

import vox  # noqa: E402

ROW = 8
NAMES = 'vcom/Resources/Palettes'
SPARE = (128, 128, 128)


class Palette:
    """[rows]: (its name, what is drawn in it, [(shade, colour, *the colours the scripts draw it in besides)])."""

    def __init__(self, name, models, rows):
        self.name, self.models, self.rows = name, models, rows
        self.colors = [SPARE] * 255
        self.places = {}  # colour as drawn -> place
        for r, (kind, _, shades) in enumerate(rows):
            assert len(shades) <= ROW, kind
            for s, (_, color, *drawn) in enumerate(shades):
                place = r * ROW + s + 1
                self.colors[place - 1] = color
                for c in {color, *drawn}:
                    assert c not in self.places, (name, 'two places for', c)
                    self.places[c] = place

    def write(self, path, voxels):
        """Writes a model: its [voxels], from 0, each in a colour as drawn."""
        strange = sorted({c for c in voxels.values() if c not in self.places})
        assert not strange, 'not in the palette of the %s: %s. Give each a shade in palette.py' % (self.name, strange)
        size = tuple(max(at[i] for at in voxels) + 1 for i in range(3))
        vox.write(path, size, {at: self.places[c] for at, c in voxels.items()}, [c + (255,) for c in self.colors])
        return size

    def unified(self, voxels):
        """The same voxels in the palette's own colours."""
        return {at: self.colors[self.places[c] - 1] for at, c in voxels.items()}

    def used(self, path):
        """{place: voxels} of a model, once sure that it has this palette and no colour outside it."""
        _, voxels, palette, _ = vox.read(path)
        assert [tuple(c[:3]) for c in palette[:255]] == self.colors, path + ' has another palette'
        count = {}
        for place in voxels.values():
            count[place] = count.get(place, 0) + 1
        assert set(count) <= set(self.places.values()), path + ' uses a place with no shade'
        return count


DWARVEN_GUILDS = Palette('DwarvenGuilds', ['DwarfInitiate', 'DwarfGuildgunner', 'DwarfBreaker', 'DwarfGuardian'], [
    ('Cloth', 'Robes, hoods, tunics, coats, the kilt under an apron', [
        ('dark', (32, 65, 45)),
        ('main', (44, 86, 58)),
        ('light', (62, 112, 76))]),
    ('Linen', 'Hems, arm wraps, a rope belt', [
        ('dark', (146, 121, 83), (142, 120, 88), (152, 122, 76)),
        ('main', (184, 160, 116), (180, 158, 120), (196, 164, 108)),
        ('light', (206, 186, 148))]),
    ('Leather', 'Belts, straps, aprons, caps, gauntlets', [
        ('dark', (84, 54, 36)),
        ('main', (120, 78, 48)),
        ('light', (152, 104, 66))]),
    ('Boots', 'Boots and their soles, the Guardian\'s cuffs and trousers', [
        ('sole', (40, 30, 30)),
        ('dark', (58, 40, 40)),
        ('main', (78, 56, 56), (84, 60, 56), (76, 54, 56), (68, 52, 54))]),
    ('Black', 'Dark belts, scorch marks', [
        ('main', (57, 52, 55), (54, 48, 48), (60, 56, 62)),
        ('light', (81, 75, 77), (76, 68, 66), (86, 82, 88))]),
    ('Steel', 'Mail, iron caps, rings, hammers', [
        ('shadow', (56, 60, 70)),
        ('dark', (92, 97, 107), (92, 96, 104), (92, 98, 110)),
        ('main', (128, 132, 138)),
        ('light', (153, 158, 166), (150, 156, 166), (156, 160, 166)),
        ('bright', (176, 182, 190))]),
    ('Plate', 'The Guardian\'s white armour', [
        ('dark', (196, 196, 188)),
        ('main', (226, 228, 220))]),
    ('Gold', 'Buckles, trim, cartridges, the rims of goggles', [
        ('dark', (142, 98, 44), (140, 100, 44), (146, 92, 42)),
        ('main', (202, 146, 64), (198, 152, 66), (204, 140, 62), (236, 128, 36)),
        ('light', (234, 193, 109), (232, 196, 112), (236, 190, 106))]),
    ('Pale horn', 'The Guardian\'s', [
        ('tip', (74, 58, 48)),
        ('ridge', (140, 106, 72)),
        ('main', (190, 156, 110))]),
    ('Dark horn', 'Everyone else\'s', [
        ('tip', (46, 38, 36)),
        ('ridge', (76, 60, 52), (74, 62, 56)),
        ('main', (104, 84, 70), (104, 88, 76))]),
    ('Red hair', 'Hair and beards, the Guildgunner\'s apart', [
        ('dark', (126, 67, 36)),
        ('main', (148, 80, 42)),
        ('light', (172, 98, 53))]),
    ('Brown hair', 'The Guildgunner\'s', [
        ('dark', (78, 52, 36)),
        ('main', (96, 66, 46)),
        ('light', (122, 88, 62))]),
    ('Skin', 'Faces, hands, bare arms; the mouth goes with them', [
        ('mouth', (172, 104, 92)),
        ('dark', (202, 150, 122)),
        ('main', (226, 176, 146))]),
    ('Eyes', '', [
        ('main', (66, 92, 122))]),
    ('Glass', 'Goggles. A solid colour, not MagicaVoxel\'s Glass', [
        ('main', (70, 150, 160)),
        ('light', (170, 222, 224))]),
])

FREEMEN = Palette('Freemen', ['FreemanInfantry', 'FreemanMarksman', 'FreemanRaider', 'Freeknight'], [
    ('Cloth', 'The blue every one of them wears some of: coats, a waistcoat, socks, a surcoat, plumes', [
        ('dark', (38, 60, 94), (44, 56, 82)),
        ('main', (52, 80, 122)),
        ('light', (78, 110, 156))]),
    ('Linen', 'Collars, breeches, gloves, hems, the Freeknight\'s badge', [
        ('dark', (206, 190, 158)),
        ('main', (226, 214, 188)),
        ('light', (232, 228, 216), (222, 218, 208), (240, 238, 230))]),
    ('Leather', 'Belts, straps, pouches, a bag', [
        ('dark', (84, 54, 36)),
        ('main', (120, 78, 48)),
        ('light', (152, 104, 66))]),
    ('Boots', 'Boots and everyone\'s soles; the Raider\'s are in Black', [
        ('sole', (42, 32, 30)),
        ('dark', (56, 42, 36)),
        ('main', (74, 54, 44))]),
    ('Black', 'The Raider\'s riding boots, the fur round his helmet, a pipe', [
        ('main', (54, 50, 52)),
        ('light', (80, 75, 77))]),
    ('Steel', 'Helmets, mail, a breastplate; the shadow is what is dark behind a visor', [
        ('shadow', (56, 60, 70)),
        ('dark', (96, 102, 112)),
        ('main', (140, 146, 154)),
        ('light', (178, 184, 192)),
        ('bright', (228, 228, 224))]),
    ('Facings', 'The Raider\'s collar, cuffs, sash and epaulettes', [
        ('dark', (156, 114, 46)),
        ('main', (196, 148, 62)),
        ('light', (220, 178, 96))]),
    ('Gold', 'Buckles, buttons, a crest, the cross on a helm', [
        ('dark', (142, 98, 44)),
        ('main', (202, 146, 64)),
        ('light', (234, 193, 109))]),
    ('Wool', 'Brown wool trousers, and the Marksman\'s tweed', [
        ('dark', (80, 62, 46)),
        ('main', (102, 80, 60)),
        ('light', (124, 100, 76)),
        ('pale', (134, 112, 82)),
        ('check', (156, 114, 48))]),
    ('Green', 'What is in the Marksman\'s game bag', [
        ('main', (92, 102, 62))]),
    ('Black hair', 'The Raider\'s', [
        ('dark', (48, 42, 42)),
        ('main', (62, 54, 52))]),
    ('Brown hair', 'The Infantry\'s', [
        ('dark', (78, 52, 36)),
        ('main', (96, 66, 46))]),
    ('Skin', 'Faces, hands; the mouth goes with them', [
        ('mouth', (172, 104, 92)),
        ('dark', (202, 150, 122)),
        ('main', (226, 176, 146))]),
    ('Eyes', '', [
        ('main', (46, 74, 112))]),
    ('Grey hair', 'The Marksman\'s', [
        ('dark', (130, 128, 126)),
        ('main', (158, 156, 152))]),
])

# Row 5, the others' Black, and row 7, their Plate and their Facings, are other things here: no Dark One wears any black.
DARK_ONES = Palette('DarkOnes', ['DarkCultist', 'DarkLegionnaire', 'DarkChosen', 'DarkLord'], [
    ('Cloth', 'The worn plum every one of them wears: robes, a surcoat, its rags', [
        ('dark', (78, 52, 86)),
        ('main', (104, 70, 110)),
        ('light', (130, 94, 134)),  # on none of them yet: here so that the first three are what every faction's are
        ('deep', (62, 42, 70))]),
    ('Linen', 'The Cultist\'s rope belt and his patch', [
        ('dark', (146, 118, 80)),
        ('main', (172, 154, 122))]),
    ('Leather', 'Belts', [
        ('dark', (84, 54, 36))]),
    ('Boots', 'The soles under their iron', [
        ('sole', (42, 32, 30))]),
    ('God\'s mark', 'The eye on their chests and backs, and the living one in the Chosen\'s', [
        ('dark', (112, 148, 62)),
        ('main', (164, 206, 88)),
        ('pupil', (40, 34, 42)),
        ('white', (226, 214, 188))]),
    ('Steel', 'Dark iron: helms, mail, plates; the shadow is what is dark behind a visor', [
        ('shadow', (54, 50, 52)),
        ('dark', (58, 59, 72)),
        ('main', (82, 84, 98)),
        ('light', (120, 123, 138))]),
    ('Silver', 'The trim of a helm and a buckle, the Legionnaire\'s and the Chosen\'s', [
        ('main', (178, 184, 192))]),
    ('Gold', 'The Lord\'s alone: his crown and all his trim', [
        ('dark', (154, 110, 44)),
        ('main', (206, 158, 62)),
        ('light', (242, 206, 116))]),
    ('Shell', 'The Chosen\'s claw, the plate over it and his eyestalk', [
        ('dark', (168, 84, 70)),
        ('main', (206, 116, 88)),
        ('light', (232, 164, 130)),
        ('spike', (224, 212, 182))]),
    ('Coral', 'What grows over the other side of him', [
        ('dark', (170, 86, 72)),
        ('main', (208, 118, 90)),
        ('light', (234, 166, 132))]),
    ('Tentacle', 'The Chosen\'s other hand', [
        ('dark', (74, 108, 106)),
        ('main', (104, 146, 134)),
        ('light', (158, 194, 166))]),
    ('Brown hair', 'The Cultist\'s', [
        ('dark', (78, 52, 36)),
        ('main', (96, 66, 46))]),
    ('Skin', 'The Cultist\'s, sallow; the mouth goes with it. Necks, under a helm', [
        ('mouth', (166, 122, 112)),
        ('dark', (180, 152, 134), (182, 152, 138)),
        ('main', (212, 186, 164))]),
    ('Eyes', 'What they see with; the glow is behind a visor, and on the end of the stalk', [
        ('main', (42, 36, 44)),
        ('glow', (166, 208, 90))]),
    ('Raw flesh', 'The lids round the eye in the Chosen\'s chest', [
        ('dark', (118, 64, 94)),
        ('main', (158, 92, 122))]),
    ('Jewels', 'Once in the Lord\'s crown and his buckle; on none of them now', [
        ('violet', (132, 96, 136)),
        ('green', (162, 204, 86))]),
])

PALETTES = [DWARVEN_GUILDS, FREEMEN, DARK_ONES]


def chart(palette, used, path):
    """Its rows, each shade with its place, and which models use it."""
    from PIL import Image, ImageDraw, ImageFont
    try:
        big, small = (ImageFont.truetype('segoeui.ttf', size) for size in (19, 13))
    except OSError:
        big = small = ImageFont.load_default()
    high, wide, left = 58, 84, 150
    image = Image.new('RGB', (left + wide * 5 + 20 + 128 * len(used), 40 + high * len(palette.rows) + 8), (36, 41, 50))
    draw = ImageDraw.Draw(image)
    columns = left + wide * 5 + 20
    for i, name in enumerate(used):
        draw.text((columns + 128 * i, 12), name.replace('Dwarf', '').replace('Freeman', '').replace('Dark', ''), fill=(225, 225, 225), font=small)
    for r, (kind, _, shades) in enumerate(palette.rows):
        y = 40 + r * high
        draw.text((12, y + 6), kind, fill=(235, 235, 235), font=big)
        draw.text((12, y + 31), 'places %d-%d' % (r * ROW + 1, r * ROW + ROW), fill=(150, 156, 166), font=small)
        for s, (shade, color, *_) in enumerate(shades):
            x = left + s * wide
            draw.rectangle((x, y, x + wide - 5, y + 32), fill=color)
            draw.text((x + 2, y + 34), '%d %s' % (r * ROW + s + 1, shade), fill=(200, 204, 210), font=small)
        for i, count in enumerate(used.values()):
            for s, (_, color, *_) in enumerate(shades):
                if r * ROW + s + 1 in count:
                    draw.rectangle((columns + 128 * i + s * 22, y + 6, columns + 128 * i + s * 22 + 18, y + 24), fill=color)
    image.save(path)


def game():
    """The folder the game's vcom/ is in, however deep in it these models are kept."""
    at = CHARACTERS
    while not os.path.isdir(os.path.join(at, 'vcom')):
        assert os.path.dirname(at) != at, 'no vcom/ over ' + CHARACTERS
        at = os.path.dirname(at)
    return at


def names(palette, path):
    """What its rows and shades are called, as the game's FactionPalette."""
    def strings(of):
        return 'PackedStringArray(%s)' % ', '.join('"%s"' % word for word in of)

    with open(path, 'w', encoding='utf-8', newline='\n') as file:
        file.write('[gd_resource type="Resource" script_class="FactionPalette" format=3]\n\n'
                   '[ext_resource type="Script" path="res://Scripts/Roster/FactionPalette.gd" id="1_palette"]\n\n'
                   '[resource]\nscript = ExtResource("1_palette")\n')
        file.write('groups = %s\n' % strings(kind for kind, _, _ in palette.rows))
        file.write('shades = Array[PackedStringArray]([%s])\n' % ', '.join(
            strings(shade for shade, *_ in shades) for _, _, shades in palette.rows))


def main():
    from PIL import Image
    folder = os.path.join(CHARACTERS, 'Palettes')
    os.makedirs(folder, exist_ok=True)
    os.makedirs(os.path.join(game(), NAMES), exist_ok=True)
    for palette in PALETTES:
        used = {name: palette.used(os.path.join(CHARACTERS, name, name + '.vox')) for name in palette.models}
        chart(palette, used, os.path.join(folder, palette.name + '.png'))
        strip = Image.new('RGBA', (256, 1), SPARE + (255,))
        for i, color in enumerate(palette.colors):
            strip.putpixel((i, 0), color + (255,))
        strip.save(os.path.join(folder, palette.name + '_MagicaVoxel.png'))
        names(palette, os.path.join(game(), NAMES, palette.name + '.tres'))
        print('%s: %d shades in %d rows, the same in %s' % (palette.name, len(set(palette.places.values())), len(palette.rows),
                                                             ', '.join(used)))


if __name__ == '__main__':
    main()

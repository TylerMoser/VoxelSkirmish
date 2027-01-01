"""Draws characters, puts them in the game and takes their pictures, in one go:

    python MagicaVoxel/Characters/_tools/build.py DwarfGuardian [another ...] [--game <a copy of vcom/>]

Runs MagicaVoxel/Characters/DwarfGuardian/make_dwarf_guardian.py, copies DwarfGuardian.vox into vcom/Characters/, has Godot
import and bake it (vcom/Scenes/DwarfGuardian.tscn), checks that every voxel is on the bone it was drawn for, and writes
Poses.png beside the model: the baked figure as the game animates it, from four sides and in play.
About 25 seconds for one, 45 for four. Stops at the first thing that goes wrong. With --game it is put in that copy of the
game, to try it, and the game itself is left alone.

The model needs a layout in vcom/Scripts/Characters/VoxelRig.gd first (../GUIDE.md). Godot is looked for
where CLAUDE.md says it is, or at $GODOT. Windows open off the screen while the pictures are taken.
"""
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
CHARACTERS = os.path.dirname(HERE)
GAME = os.path.join(CHARACTERS, '..', '..', 'vcom')
GODOT = os.environ.get('GODOT', r'C:\Program Files\Godot\Godot_v4.7-stable_win64_console.exe')

SIDES = ['three_quarter', 'front', 'side', 'back']
POSES = ['run_rifle', 'aim_rifle', 'crouch_rifle', 'hunker_rifle', 'strike_warhammer', 'strike_great_axe',
         'cheer_unarmed', 'reload_shotgun']
CELL = (300, 333)
LIKE = 'DwarfC'  # whose import settings a new model is given
AT_ONCE = 8  # how many Godots run side by side
CAPTION = 24


def snake(name):
    return re.sub(r'(?<!^)(?=[A-Z])', '_', name).lower()


def godot(game, env, *args):
    return subprocess.Popen([GODOT, '--path', game] + list(args), env=env,
                            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors='replace')


def finish(what, run, wanted=''):
    """Waits for [run], and stops everything if it failed, or never said [wanted]."""
    try:
        said = run.communicate(timeout=120)[0]
    except subprocess.TimeoutExpired:
        run.kill()
        sys.exit('%s: Godot did not finish.' % what)
    broken = [line for line in said.splitlines() if 'SCRIPT ERROR' in line or 'Parse Error' in line]
    if run.returncode != 0 or broken or wanted not in said:
        sys.exit('%s went wrong:\n%s' % (what, said))
    return said


def all_of(runs):
    """What each of [runs] said, (what it does, Godot's arguments, what it has to say) each, a few at a time."""
    with ThreadPoolExecutor(AT_ONCE) as pool:
        return list(pool.map(lambda run: finish(run[0], run[1](), run[2]), runs))


def build(names, game=GAME):
    game = os.path.abspath(game)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        # Godot keeps the player's saves and settings here: not theirs, in a run of ours.
        env = dict(os.environ, APPDATA=temp)

        def bones(name):
            return os.path.join(temp, name + '.json').replace('\\', '/')

        def run(*args):
            return lambda: godot(game, env, *args)

        for name in names:
            script = os.path.join(CHARACTERS, name, 'make_%s.py' % snake(name))
            subprocess.run([sys.executable, '-B', script, '--bones', bones(name)], check=True)
            vox = os.path.join(game, 'Characters', name + '.vox')
            settings = vox + '.import'
            if not os.path.exists(settings):
                # The importer's own defaults make a scene of it, at another scale: another figure's settings, less its id.
                with open(os.path.join(game, 'Characters', LIKE + '.vox.import'), encoding='utf-8') as f:
                    lines = [line for line in f.read().replace(LIKE + '.vox', name + '.vox').splitlines()
                             if not line.startswith('uid=')]
                with open(settings, 'w', encoding='utf-8', newline='\n') as f:
                    f.write('\n'.join(lines) + '\n')
            shutil.copyfile(os.path.join(CHARACTERS, name, name + '.vox'), vox)

        finish('Importing', godot(game, env, '--headless', '--import'))
        for said in all_of([('Baking ' + name, run('--headless', '--script', 'res://Scripts/Characters/BakeCharacter.gd', '--',
                                                   'res://Characters/%s.vox' % name, 'res://Scenes/%s.tscn' % name),
                             'BakeCharacter: res') for name in names]):
            print(said.strip().splitlines()[-1])
        for said in all_of([('Checking the bones of ' + name, run('--headless', '--script', os.path.join(HERE, 'check_bones.gd'), '--',
                                                                  'res://Characters/%s.vox' % name, bones(name)), '')
                            for name in names]):
            print(said.strip().splitlines()[-1])
        shots = [(side, side, ['stand_rifle'], 0) for side in SIDES] + [('poses', 'three_quarter', POSES, 1)]
        all_of([('Taking pictures of ' + name, run(
            '--position', '6000,4000', '--resolution', '360x400', '--script', 'res://Scripts/Characters/PreviewAnimations.gd', '--',
            *clips, '--frames', '3', '--view', view, '--over', 'aim_shotgun', '--scene', 'res://Scenes/%s.tscn' % name,
            '--out', os.path.join(temp, name, out).replace('\\', '/')), '') for name in names for out, view, clips, _ in shots])
        for name in names:
            pictures = [(os.path.join(temp, name, side, 'stand_rifle_00.png'), 'standing') for side in SIDES]
            pictures += [(os.path.join(temp, name, 'poses', '%s_01.png' % pose), pose) for pose in POSES]
            sheet(pictures, os.path.join(CHARACTERS, name, 'Poses.png'))


def main():
    args = sys.argv[1:]
    game = GAME
    if '--game' in args:
        at = args.index('--game')
        game = args[at + 1]
        del args[at:at + 2]
    if not args:
        sys.exit(__doc__)
    build(args, game)


def sheet(pictures, path):
    rows = (len(pictures) + 3) // 4
    image = Image.new('RGB', (CELL[0] * 4, (CELL[1] + CAPTION) * rows), (36, 41, 50))
    draw = ImageDraw.Draw(image)
    try:
        font = ImageFont.truetype('segoeui.ttf', 15)
    except OSError:
        font = ImageFont.load_default()
    for at, (picture, words) in enumerate(pictures):
        x, y = at % 4 * CELL[0], at // 4 * (CELL[1] + CAPTION)
        image.paste(Image.open(picture).convert('RGB').resize(CELL, Image.LANCZOS), (x, y))
        draw.text((x + 6, y + CELL[1] + 2), words, fill=(225, 225, 225), font=font)
    image.save(path)
    print('Pictures: ' + path)


if __name__ == '__main__':
    main()

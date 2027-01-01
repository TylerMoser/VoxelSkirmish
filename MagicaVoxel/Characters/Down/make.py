"""Films the four ways of going down and lays them side by side, numbered: Down.png,
DownMoving.png, DownClose.mp4 and DownGame.mp4. Only a prototype, to choose by (death.md, section 6).

    python make.py <folder for the films> <ffmpeg> [film] [close] [game]

With "film" it runs the game for each option, four at once, about half a minute a view; without, it only
lays out the films already there. The game's own files and the player's saves are not touched.
"""
import os
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parent.parent / "vcom"
GODOT = r"C:\Program Files\Godot\Godot_v4.7-stable_win64_console.exe"
NAMES = {1: "Slumped on the knees", 2: "Sitting collapsed", 3: "Curled on one side", 4: "On the back"}
CROPS = {"close": (100, 150, 1260, 640), "game": (280, 160, 1080, 620)}
MOMENTS = [("hit", 1.13), ("falling", 1.4), ("landing", 1.65), ("down", 4.3), ("chunks back", 5.0), ("up", 7.3), ("dead for good", 10.25)]
# The films start this much before the clock: the frames the map takes to settle.
LEAD = 0.433


def font(size):
    return ImageFont.truetype("arialbd.ttf", size)


def film(folder, option, view):
    env = dict(os.environ, APPDATA=str(folder / "appdata"))
    (folder / "appdata").mkdir(parents=True, exist_ok=True)
    subprocess.run([GODOT, "--path", str(PROJECT), "--resolution", "1280x720", "--fixed-fps", "30", "--write-movie",
        str(folder / f"{option}_{view}.avi"), "--script", str(HERE / "prototype.gd"), "--", str(option), view],
        env=env, timeout=110, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False)


def frame(ffmpeg, folder, option, view, at):
    from io import BytesIO
    got = subprocess.run([ffmpeg, "-v", "error", "-ss", f"{at + LEAD:.3f}", "-i", str(folder / f"{option}_{view}.avi"),
        "-frames:v", "1", "-f", "image2pipe", "-c:v", "png", "-"], capture_output=True, check=True).stdout
    return Image.open(BytesIO(got)).convert("RGB")


def badge(draw, at, option, size, name=True):
    x, y = at
    draw.ellipse((x, y, x + size, y + size), fill=(20, 24, 32), outline=(255, 205, 80), width=max(size // 14, 2))
    draw.text((x + size / 2, y + size / 2), str(option), font=font(int(size * 0.66)), fill=(255, 205, 80), anchor="mm")
    if name:
        draw.text((x + size * 1.25, y + size / 2), NAMES[option], font=font(int(size * 0.55)), fill="white", anchor="lm",
            stroke_width=3, stroke_fill=(20, 24, 32))


def sheet(ffmpeg, folder, pool):
    """Each option lying downed: from close to, and from the game's own camera."""
    width = 640
    jobs = [(option, view) for view in ("close", "game") for option in NAMES]
    frames = dict(zip(jobs, pool.map(lambda job: frame(ffmpeg, folder, job[0], job[1], 4.3), jobs)))
    heights = {view: round(width * (box[3] - box[1]) / (box[2] - box[0])) for view, box in CROPS.items()}
    out = Image.new("RGB", (width * 4 + 18, sum(heights.values()) + 6), (20, 24, 32))
    draw = ImageDraw.Draw(out)
    for option, view in jobs:
        at = ((option - 1) * (width + 6), 0 if view == "close" else heights["close"] + 6)
        out.paste(frames[option, view].crop(CROPS[view]).resize((width, heights[view]), Image.LANCZOS), at)
        if view == "close":
            badge(draw, (at[0] + 12, at[1] + 12), option, 52)
    out.save(HERE / "Down.png")


def strip(ffmpeg, folder, pool):
    """Each option from the hit to the end, a row an option."""
    width = 400
    box = CROPS["close"]
    height = round(width * (box[3] - box[1]) / (box[2] - box[0]))
    jobs = [(option, at) for option in NAMES for _, at in MOMENTS]
    frames = dict(zip(jobs, pool.map(lambda job: frame(ffmpeg, folder, job[0], "close", job[1]), jobs)))
    out = Image.new("RGB", (len(MOMENTS) * (width + 4), 40 + 4 * (height + 4)), (20, 24, 32))
    draw = ImageDraw.Draw(out)
    for column, (name, at) in enumerate(MOMENTS):
        draw.text((column * (width + 4) + width / 2, 20), name, font=font(24), fill="white", anchor="mm")
        for option in NAMES:
            place = (column * (width + 4), 40 + (option - 1) * (height + 4))
            out.paste(frames[option, at].crop(box).resize((width, height), Image.LANCZOS), place)
            if column == 0:
                badge(draw, (place[0] + 8, place[1] + 8), option, 40, False)
    out.save(HERE / "DownMoving.png")


def video(ffmpeg, folder, view, name):
    """All four at once, two by two, numbered, with the sound of the first."""
    over = Image.new("RGBA", (1920, 1080), (0, 0, 0, 0))
    draw = ImageDraw.Draw(over)
    for option in NAMES:
        badge(draw, ((option - 1) % 2 * 960 + 18, (option - 1) // 2 * 540 + 18), option, 54)
    draw.line((960, 0, 960, 1080), fill=(20, 24, 32), width=6)
    draw.line((0, 540, 1920, 540), fill=(20, 24, 32), width=6)
    over.save(folder / "over.png")
    # Cut to the middle of each film, where everything happens, as wide as it is high.
    cut = "crop=1152:648:88:60" if view == "close" else "crop=960:540:200:110"
    parts = "".join(f"[{at}:v]{cut},scale=960:540:flags=lanczos[v{at}];" for at in range(4))
    command = [ffmpeg, "-y", "-v", "error"]
    for option in NAMES:
        command += ["-i", str(folder / f"{option}_{view}.avi")]
    command += ["-i", str(folder / "over.png"), "-filter_complex",
        parts + "[v0][v1][v2][v3]xstack=inputs=4:layout=0_0|w0_0|0_h0|w0_h0[all];[all][4:v]overlay=0:0,format=yuv420p[out]",
        "-map", "[out]", "-map", "0:a?", "-c:v", "libx264", "-preset", "veryfast", "-crf", "20", "-c:a", "aac", "-movflags", "+faststart", str(HERE / name)]
    subprocess.run(command, check=True)


def main():
    folder, ffmpeg, words = Path(sys.argv[1]), sys.argv[2], sys.argv[3:]
    views = [view for view in ("close", "game") if view in words] or ["close", "game"]
    with ThreadPoolExecutor(4) as pool:
        if "film" in words:
            for view in views:
                list(pool.map(lambda option: film(folder, option, view), NAMES))
        sheet(ffmpeg, folder, pool)
        strip(ffmpeg, folder, pool)
        list(pool.map(lambda job: video(ffmpeg, folder, *job), [("close", "DownClose.mp4"), ("game", "DownGame.mp4")]))


main()

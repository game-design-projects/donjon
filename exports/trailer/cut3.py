# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow", "numpy"]
# ///
"""Cuts the Donjon trailer (v3) from films of the game, on the beats of the fight theme (172 BPM).

  uv run --script cut3.py <films dir> <out.mp4>          the whole trailer
  uv run --script cut3.py <films dir> --layer 5,300,900  a few frames of the drawn layer, as PNGs beside the films

The films come from film3.sh beside this file (tools/fight_film.gd, tools/explore_film.gd and tools/clan_shots.gd under
godot's --write-movie), each with a log whose `mark <name> <frame>` lines say where its moments are. Only the game's
picture is used: the HUD around it is cropped off, but for one close-up of the talk box while a line is typed into it. It
opens on the game's own opening film (assets/video/intro.ogv).

Where the trailer goes from one thing to the next a shape wipes over the picture and off it again (WIPES), the first
strikes land on a frame of the picture turned inside out ("impact"), and the Last Door is shown as something remembered
badly (`memory`): it comes closer in jumps, tears, splits into colours and goes out like an old screen.
"""
import math
import os
import re
import subprocess
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

P = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project: this file is in exports/trailer
F = sys.argv[1]
FPS = 30
BEAT = 60 / 172
W, H = 1920, 1080
PW, PH, PY = 1920, 824, 128  # the game's picture on the frame: full width, bars above and below
GAME_W = 1180  # how wide the game's screen is; a film made at twice that is read the same way
PICTURE = (23, 53, 1134, 486)  # the picture on that screen: x, y, width, height
TYPING = (12, 603, 320, 137)  # the talk box, close, while a line goes into it
REPLY = (90, 103, 1000, 429)  # the one you said it to, a little closer than the picture: what it makes of the line and what it says back
END = 144  # beats
PIXEL = P + "/assets/fonts/PressStart2P-Regular.ttf"
INK = (242, 234, 216)
TEAL = (143, 232, 217)
PALE = (232, 226, 208)


def fr(beat: float) -> int:
    return round(beat * BEAT * FPS)


# ---------------------------------------------------------------------------------------------- the lines (his wording)
CAPS = [
    (0, 8, "You succumbed to your greed."),
    (8, 15, "It was a trap."),
    (16, 24, "Now you are trapped in a mysterious labyrinth."),
    (24, 32, "Wick is here to help!"),
    (32, 40, "The walls are hiding stuff."),
    (40, 48, "Fight, befriend and even recruit anyone!"),
    (48, 56, "Talk to them."),
    (56, 64, "Be nice and they might tag along."),
    (64, 72, "The AI also works out how much each clan likes you."),
    (72, 80, "Advanced clan interactions."),
    (80, 88, "Or just fight."),
    (88, 96, "Be too cruel and the dungeon goes cold."),
    (96, 112, "Every monster attacks its own way."),
    (112, 120, "What is locked behind the last door?"),
]
CARD = (120, 128, "11 endings. I'm not spoiling them.")
FLOORS = [(16, 18, "B1F"), (18, 19, "B2F"), (19, 21, "B3F"), (21, 23, "B4F"), (23, 24, "B5F")]
TITLE = (128, END)

# ------------------------------------------------------------------------------------------------------ the drawn layer
_fonts: dict = {}


def font(size: int) -> ImageFont.FreeTypeFont:
    if size not in _fonts:
        _fonts[size] = ImageFont.truetype(PIXEL, size)
    return _fonts[size]


def typed(draw: ImageDraw.ImageDraw, text: str, size: int, cy: int, f: int, f0: int, color=INK) -> None:
    """The line, centred as a whole, written two letters a frame from f0."""
    width = draw.textlength(text, font=font(size))
    shown = text[: max(0, (f - f0) * 2 + 1)]
    draw.text(((W - width) / 2, cy - size / 2), shown, font=font(size), fill=color)


_pictures: dict = {}


def picture(name: str) -> Image.Image:
    if name not in _pictures:
        _pictures[name] = Image.open(f"{P}/assets/art/{name}.png").convert("L")
    return _pictures[name]


def story(name: str, tint, zoom: float, cx: float, cy: float, light: float) -> Image.Image:
    """A story drawing (white on black, 1024x683) across the picture, its point (cx, cy) in the middle, `zoom` times fit."""
    src = picture(name)
    s = zoom * PH / src.height
    bw, bh = PW / s, PH / s
    out = src.transform((PW, PH), Image.Transform.EXTENT, (cx - bw / 2, cy - bh / 2, cx + bw / 2, cy + bh / 2), resample=Image.Resampling.BICUBIC, fillcolor=0)
    return ImageOps.colorize(out, (0, 0, 0), tuple(round(c * light) for c in tint))


_wick: dict = {}


def wick(row: int, col: int, size: int) -> Image.Image:
    """One drawing of Wick off her sheet (6 across, 4 down: standing, hopping, glad, shivering), white on black."""
    key = (row, col, size)
    if key not in _wick:
        sheet = Image.open(P + "/tools/art/source/witch.set1.png").convert("L")
        cell = sheet.crop((col * 256, row * 256, col * 256 + 256, row * 256 + 256))
        _wick[key] = ImageOps.colorize(cell.resize((size, size), Image.Resampling.LANCZOS), (0, 0, 0), TEAL)
    return _wick[key]


# The end card's Wick, timed the way the game plays her (data/sprites.json, view/figure_anim.gd): she breathes and blinks,
# hops once, and then is glad and stays glad, the heart over her rocking between its two drawings.
TITLE_F = fr(TITLE[0])
BLINK_T = (fr(130) - TITLE_F) / FPS
HOP_T = (fr(132) - TITLE_F) / FPS - 3 / 14  # the top of her hop is on a beat
GLAD_T = (fr(136) - TITLE_F) / FPS - 4 / 9  # and so is the heart coming up


def wick_now(t: float) -> tuple:
    """Which drawing of her sheet (row, column) shows t seconds into the end card."""
    if t >= GLAD_T:
        k = int((t - GLAD_T) * 9)
        if k <= 5:
            return 2, k
        return 2, 5 if int((t - GLAD_T - 6 / 9) / 0.42) % 2 == 0 else 4
    if HOP_T <= t < HOP_T + 6 / 14:
        return 1, int((t - HOP_T) * 14)
    if BLINK_T <= t < BLINK_T + 0.16:
        return 0, 5 if t < BLINK_T + 0.1 else 4
    breath = (math.sin(t / 1.5 * math.tau) + 1) / 2
    return 0, 2 if breath > 0.72 else 1 if breath > 0.3 else 0


# ------------------------------------------------------------------------------------------------- the door, remembered
DOOR = (112, 120)
PUSH = [(1.0, 341), (1.24, 332), (1.52, 322), (1.9, 314)]  # how close the door is, and where on it, after each jump in: one every second beat
OTHER = [(113.5, "cg_premise"), (117.5, "cg_gate")]  # for 3 frames from this beat, something else is remembered in its place
OUT_F = 5  # frames it takes to go out, shut to a line across the middle like an old screen
_ys = np.arange(PH)
_xs = np.arange(PW)
_edge = np.clip(1.25 - 0.9 * np.hypot((_xs[None, :] - PW / 2) / (PW / 2), (_ys[:, None] - PH / 2) / (PH / 2)) ** 2.2, 0.0, 1.0)[..., None]  # darker towards the corners


def memory(f: int) -> Image.Image:
    """The Last Door as it is remembered on frame f: every picture of it is worked out from f alone, so a cut is the same each time."""
    g = f - fr(DOOR[0])
    left = fr(DOOR[1]) - f  # frames to go, this one counted
    rng = np.random.default_rng(f)
    step = min(len(PUSH) - 1, int(g / FPS / BEAT / 2))
    since = f - fr(DOOR[0] + step * 2)  # frames since it last jumped closer
    kick = max(0.0, 1 - since / 6)  # how hard the picture is shaken: at each jump, and gone 6 frames on
    if rng.random() < 0.07:
        kick = max(kick, 0.6)
    name = "cg_door"
    zoom, cy = PUSH[step]
    for beat, other in OTHER:
        if 0 <= f - fr(beat) < 3:
            name, zoom, cy, kick = other, 1.15, 341, 1.0
    zoom *= 1 + 0.0016 * since
    a = np.asarray(story(name, PALE, zoom, 512, cy, 1.0), dtype=np.float32)
    seen_twice = np.asarray(story(name, PALE, zoom * 0.93, 512 + 9 * math.sin(g / 7), cy, 1.0), dtype=np.float32)
    a = np.maximum(a, seen_twice * (0.3 + 0.3 * kick))  # the same door a little further off, over itself
    shift = np.sin(_ys / 38 + g * 0.45) * (2 + 12 * kick)  # every row drifts sideways, in a slow wave
    for _ in range(int(kick * 7) + int(rng.random() < 0.2)):  # and bands of rows are torn out of place
        y0, tall = int(rng.integers(0, PH - 80)), int(rng.integers(6, 80))
        shift[y0 : y0 + tall] += rng.integers(-160, 160)
    a = a[_ys[:, None], (_xs[None, :] - shift.astype(int)[:, None]) % PW]
    apart = int(3 + 24 * kick)  # red goes one way and blue the other
    a = np.stack([np.roll(a[..., 0], -apart, axis=1), a[..., 1], np.roll(a[..., 2], apart, axis=1)], axis=-1)
    small = Image.fromarray(a.clip(0, 255).astype(np.uint8)).resize((PW // 4, PH // 4), Image.Resampling.BILINEAR)
    a += 0.55 * np.asarray(small.filter(ImageFilter.GaussianBlur(7)).resize((PW, PH), Image.Resampling.BILINEAR), dtype=np.float32)  # its lines glow
    a[(_ys % 4) >= 2] *= 0.74  # the lines of a screen
    a += np.repeat(np.repeat(rng.normal(0, 5 + 26 * kick, (PH // 4, PW // 4, 1)), 4, axis=0), 4, axis=1)  # grain, coarse: fine grain made the file twice the size
    a *= _edge * (0.8 + 0.2 * rng.random()) * min(1.0, (g + 1) / 3)  # it flickers
    if rng.random() < 0.04 and kick < 0.5:
        a = 255 - a  # and now and then is seen inside out
    out = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    if left <= OUT_F:
        tall = max(3, round(PH * ((left - 1) / OUT_F) ** 2.2))
        line = Image.eval(out.resize((PW, tall), Image.Resampling.BILINEAR), lambda v: min(255, round(v * 1.8) + (150 if tall <= 3 else 0)))
        out = Image.new("RGB", (PW, PH), (0, 0, 0))
        out.paste(line, (0, (PH - tall) // 2))
    return out


# ------------------------------------------------------------------------------------------------------------ the wipes
# (the beat of a cut, a shape, its edge's colour[, mirrored]): the shape covers the picture over the WIPE_IN frames before
# the cut and goes off it, the way it was going, over the WIPE_OUT frames after. Only the picture: the line under it stays.
WIPES = [
    (24, "iris", TEAL), (32, "slash", INK), (40, "diamonds", INK), (48, "dots", TEAL), (56, "blinds", INK),
    (64, "slash", TEAL, True), (88, "curtain", PALE), (96, "blinds", TEAL, True),
]
WIPE_IN, WIPE_OUT = 4, 5
LEAD = 0.07  # how far ahead of the black its coloured edge runs, of the whole way


def shape(kind: str, p: float, leaving: bool) -> Image.Image:
    """How much of the picture the shape covers when it is p of the way over it (white is covered); `leaving`, it is on its way off."""
    mask = Image.new("L", (PW, PH), 0)
    draw = ImageDraw.Draw(mask)
    p = min(1.0, p)
    if p <= 0:
        return mask
    if p >= 1:
        draw.rectangle((0, 0, PW, PH), fill=255)
    elif kind == "slash":  # a leaning edge, left to right
        lean = 360
        x = (1 - p if leaving else p) * (PW + lean)
        draw.polygon([(x, 0), (PW, 0), (PW, PH), (x - lean, PH)] if leaving else [(0, 0), (x, 0), (x - lean, PH), (0, PH)], fill=255)
    elif kind == "curtain":  # straight down
        draw.rectangle((0, (1 - p) * PH, PW, PH) if leaving else (0, 0, PW, p * PH), fill=255)
    elif kind == "blinds":  # eight bars, every other one from the other side
        tall = PH / 8
        for i in range(8):
            from_left = (i % 2 == 0) != leaving
            draw.rectangle((0, i * tall, p * PW, (i + 1) * tall) if from_left else ((1 - p) * PW, i * tall, PW, (i + 1) * tall), fill=255)
    elif kind == "iris":  # a ring closing on the middle, and opening from it
        r = math.hypot(PW, PH) / 2 * (1 - p)
        draw.rectangle((0, 0, PW, PH), fill=255)
        draw.ellipse((PW / 2 - r, PH / 2 - r, PW / 2 + r, PH / 2 + r), fill=0)
    else:  # dots or diamonds growing on a grid, the left ones first; they leave from the left too
        cell = 64 if kind == "dots" else 96
        for row in range(-1, PH // cell + 2):
            for col in range(-1, PW // cell + 2):
                x, y = col * cell + (cell // 2 if kind == "dots" and row % 2 else 0), row * cell
                along = min(1.0, max(0.0, x / PW))
                r = min(1.0, max(0.0, p * 1.6 - 0.6 * (1 - along if leaving else along))) * cell * (0.8 if kind == "dots" else 1.1)
                if r > 0 and kind == "dots":
                    draw.ellipse((x - r, y - r, x + r, y + r), fill=255)
                elif r > 0:
                    draw.polygon([(x - r, y), (x, y - r), (x + r, y), (x, y + r)], fill=255)
    return mask


def wipe(img: Image.Image, f: int) -> None:
    for cut, kind, color, *mirrored in WIPES:
        g = f - fr(cut)
        if not -WIPE_IN <= g < WIPE_OUT:
            continue
        p = (g + WIPE_IN + 1) / WIPE_IN if g < 0 else 1 - (g + 1) / (WIPE_OUT + 1)
        for fill, cover in ((color, p + LEAD if p < 1 else 0.0), ((0, 0, 0), p)):
            mask = shape(kind, cover, g >= 0)
            img.paste(fill + (255,), (0, PY), ImageOps.mirror(mask) if mirrored else mask)


INTRO_W = round(854 * PH / 480 / 2) * 2  # the opening film (854x480) as tall as the game's picture
_sides: list = []


def sides() -> Image.Image:
    """Black coming in over the left and right edges of the opening film, which is narrower than the frame, so its edge isn't seen."""
    if not _sides:
        alpha = Image.new("L", (W, H), 0)
        draw = ImageDraw.Draw(alpha)
        x0 = (W - INTRO_W) // 2
        for x in range(120):
            a = round(255 * (1 - x / 120) ** 1.6)
            draw.line((x0 + x, PY, x0 + x, PY + PH), fill=a)
            draw.line((W - x0 - 1 - x, PY, W - x0 - 1 - x, PY + PH), fill=a)
        black = Image.new("RGBA", (W, H), (0, 0, 0, 255))
        black.putalpha(alpha)
        _sides.append(black)
    return _sides[0]


def layer(f: int) -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    if f < fr(16):
        img.alpha_composite(sides())
    for a, b, text in FLOORS:  # which floor the walk is on, above the picture
        if fr(a) <= f < fr(b):
            draw.text((40, PY - 52), text, font=font(24), fill=tuple(round(c * 0.62) for c in INK))
    if fr(DOOR[0]) <= f < fr(DOOR[1]):  # the Last Door
        img.paste(memory(f), (0, PY))
    wipe(img, f)
    if fr(CARD[0]) <= f < fr(CARD[1]) - 3:
        typed(draw, CARD[2], 40, H // 2, f, fr(CARD[0]) + 3)
    if f >= fr(TITLE[0]):  # DONJON, and Wick below it
        g = f - fr(TITLE[0])
        light = min(1.0, (g + 1) / 6)
        size = 160
        width = draw.textlength("DONJON", font=font(size))
        draw.text(((W - width) / 2, 250), "DONJON", font=font(size), fill=tuple(round(c * light) for c in INK))
        me = wick(*wick_now(g / FPS), 440)
        if light < 1.0:
            me = Image.eval(me, lambda v: round(v * light))
        img.paste(me, ((W - 440) // 2, 455))
    for a, b, text in CAPS:
        if fr(a) <= f < fr(b) - 2:
            typed(draw, text, 32, PY + PH + (H - PY - PH) // 2 + 2, f, fr(a) + 2)
    return img


if len(sys.argv) > 3 and sys.argv[2] == "--layer":
    for n in sys.argv[3].split(","):
        base = Image.new("RGBA", (W, H), (0, 0, 0, 255))
        base.alpha_composite(layer(int(n)))
        base.convert("RGB").save(f"{F}/layer_{int(n):04d}.png")
    sys.exit(0)


# ------------------------------------------------------------------------------------------------------------ the films
def marks(film: str) -> dict:
    out: dict = {}
    for line in open(f"{F}/{film}.log"):
        m = re.match(r"mark (\S+) (\d+)", line)
        if m:
            out.setdefault(m.group(1), []).append(int(m.group(2)))
    return out


_marks: dict = {}


def at(film: str, mark: str, off: int = 0, nth: int = 0) -> int:
    if film not in _marks:
        _marks[film] = marks(film)
    return _marks[film][mark][nth] + off


# (beats, film, first frame[, "flash"][, "impact"][, a part of the screen]) in order; "impact" turns the picture inside out
# for the 2 frames the strike lands on (IMPACT frames into the clip), the way a hit is drawn in anime; a film of None is black, for what the layer draws,
# and INTRO is the game's own opening film (assets/video/intro.ogv): hands reach for the chest, it opens onto a corridor and
# takes you in. A part of the screen (x, y, width, height) is shown in place of the game's picture: a close-up.
INTRO = "intro"
INTRO_LID = 64  # the frame of that film the lid starts to lift on
IMPACT = 11
T = [
    (16, INTRO, 0),
    (2, "e1", 148, "flash"), (1, "e2", 165), (2, "e3", 160), (2, "e4", 180), (1, "e5", 88),
    (8, "hello", 68),
    (2, "e4", 86), (6, "k3", at("k3", "crack", 3)),
    # a fight's flash comes 10 frames before its `intro` mark: each walk-up is cut so it lands on the second beat
    (2, "a_slime", at("a_slime", "intro", -20)), (2, "a_duelist", at("a_duelist", "intro", -20)),
    (2, "a_gazer", at("a_gazer", "intro", -21)), (2, "a_golem", at("a_golem", "intro", -21)),
    # the line is typed into the game's talk box, a letter every two frames, and sent; then the one it was said to
    (4, "say", at("say", "typing", 5), TYPING), (4, "say", at("say", "talk", 1), REPLY),
    (5, "a_slime", at("a_slime", "spare", 6)), (3, "a_slime", at("a_slime", "joined", 4)),
    (2, "b", at("b", "5_request_done", 4)),
    (1, "h_coil", at("h_coil", "teleport", 40)), (1, "h_burrow", at("h_burrow", "teleport", 40)),
    (1, "h_crew", at("h_crew", "teleport", 40)), (1, "h_old_stone", at("h_old_stone", "teleport", 40)),
    # the clans have heard you killed a rock: a bandit is glad of it, the rocks come after you, and the one that catches you says so
    (4, "likes", at("likes", "intro", -10)),
    (3, "hunt", at("hunt", "hunt", -3)), (3, "hunt", at("hunt", "caught", -10)),
    (2, "sapper", at("sapper", "strike_lands", -IMPACT), "impact"), (2, "cobra", at("cobra", "strike_lands", -IMPACT), "impact"),
    (2, "a_crusher", at("a_crusher", "strike_lands", -IMPACT), "impact"), (2, "captain", at("captain", "strike_lands", -IMPACT), "impact"),
    (1, "bandit", at("bandit", "strike_lands", 0, 1)), (1, "spitter", at("spitter", "strike_lands", 0, 1)),
    (1, "rock", at("rock", "strike_lands", 0, 1)),
    (5, "cold1", at("cold1", "cold", -21)),
    (2, "bandit", at("bandit", "dodge_chess", 42)), (2, "duelist", at("duelist", "dodge_queen", 28)),
    (2, "sapper", at("sapper", "dodge_bombs", 25)), (2, "crusher", at("crusher", "dodge_crush", 44)),
    (1, "gazer", at("gazer", "dodge_gaze", 47)), (1, "cobra", at("cobra", "dodge_venom", 40)),
    (1, "snake", at("snake", "dodge_shadow", 42)), (1, "adder", at("adder", "dodge_slither", 80)),
    (1, "boss", at("boss", "approach", 20)), (1, "boss", at("boss", "story", 18)), (2, "boss", at("boss", "dodge_tide", 62)),
    (32, None, 0),
]
assert sum(t[0] for t in T) == END, sum(t[0] for t in T)

out = sys.argv[2]
work = F + "/cut"
os.makedirs(work, exist_ok=True)
# Every clip is written as BT.709 in TV range and tagged so (a film is BT.601, which a player would show a little off at
# this size), and so every clip has the same header: where the header changes the decoder starts over, and the join used
# to lose the frames it was still holding there.
SAME = "setparams=range=tv:colorspace=bt709:color_primaries=bt709:color_trc=bt709:chroma_location=left"  # the tags, as a filter: the encoder takes them from the frames
TO_709 = "in_color_matrix=bt601:out_color_matrix=bt709"


def probe(name: str, *args: str) -> str:
    return subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", *args, "-of", "csv=p=0", name], capture_output=True, text=True, check=True).stdout.strip()


def game(film: str, part: tuple) -> str:
    """The filter that makes a part of a film's screen the frame's picture."""
    k = int(probe(f"{F}/{film}.avi", "-show_entries", "stream=width")) // GAME_W
    x, y, w, h = (v * k for v in part)
    return f"crop={w}:{h}:{x}:{y},scale={PW}:{PH}:flags=lanczos:in_range=pc:out_range=tv:{TO_709},format=yuv420p"


TAIL_F = 18  # frames of black after the fade out, while the music finishes going
beat = 0
names = []
for i, clip in enumerate(T):
    beats, film, first = clip[:3]
    n = fr(beat + beats) - fr(beat) + (TAIL_F if i == len(T) - 1 else 0)
    beat += beats
    name = f"{work}/{i:02d}.mp4"
    enc = ["-frames:v", str(n), "-an", "-r", str(FPS), "-c:v", "libx264", "-preset", "veryfast", "-crf", "12", "-pix_fmt", "yuv420p", name]
    if film is None:
        cmd = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"color=black:s={W}x{H}:r={FPS},format=yuv420p,{SAME}"] + enc
    elif film == INTRO:
        # its first picture is held while it comes up out of black, for as long as puts the lid lifting on beat 8, under
        # "It was a trap."; it is shown whole, as tall as the game's picture, and the cut comes as the chest has taken you in
        hold = fr(beat - beats + 8) - INTRO_LID
        vf = f"tpad=start={hold}:start_mode=clone,fade=t=in:st=0:d=0.6,scale=-2:{PH}:flags=lanczos:in_range=tv:out_range=tv:{TO_709},format=yuv420p,pad={W}:{H}:(ow-iw)/2:{PY}:black,setsar=1,{SAME}"
        cmd = ["ffmpeg", "-v", "error", "-y", "-i", P + "/assets/video/intro.ogv", "-vf", vf] + enc
    else:
        # a film that ends before the clip does holds its last picture, so the clips after it stay on their beats
        part = next((x for x in clip[3:] if isinstance(x, tuple)), PICTURE)
        vf = game(film, part) + (",fade=t=in:st=0:d=0.14:color=white" if "flash" in clip else "") + (f",negate=enable='between(n,{IMPACT},{IMPACT + 1})'" if "impact" in clip else "") + f",pad={W}:{H}:0:{PY}:black,setsar=1,tpad=stop_mode=clone:stop_duration=3,{SAME}"
        cmd = ["ffmpeg", "-v", "error", "-y", "-ss", f"{first / FPS:.4f}", "-i", f"{F}/{film}.avi", "-vf", vf] + enc
    subprocess.run(cmd, check=True)
    got = int(probe(name, "-count_frames", "-show_entries", "stream=nb_read_frames"))
    assert got == n, f"clip {i} ({film}) is {got} frames, wanted {n}"
    names.append(name)
headers = {probe(n, "-show_data_hash", "md5", "-show_entries", "stream=extradata_hash") for n in names}
assert len(headers) == 1, f"the clips' headers differ: {headers}"
with open(f"{work}/list.txt", "w") as listing:
    listing.write("".join(f"file '{n}'\n" for n in names))

frames = fr(END)
length = frames / FPS
tail = TAIL_F / FPS
final = [
    "ffmpeg", "-v", "error", "-y",
    "-f", "concat", "-safe", "0", "-i", f"{work}/list.txt",
    "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
    "-stream_loop", "1", "-i", P + "/assets/audio/set-fight.ogg",
    "-filter_complex",
    f"[1:v]scale=out_color_matrix=bt709:out_range=tv,format=yuva420p[drawn];[0:v][drawn]overlay=0:0:format=yuv420,fade=t=out:st={length - 0.9:.3f}:d=0.9,format=yuv420p,{SAME}[v];"
    f"[2:a]atrim=0:{length + tail:.3f},afade=t=out:st={length - 2.6:.3f}:d={2.6 + tail:.3f}[a]",
    "-map", "[v]", "-map", "[a]", "-t", f"{length + tail:.3f}",
    "-c:v", "libx264", "-preset", "slow", "-crf", "19", "-pix_fmt", "yuv420p", "-r", str(FPS), "-fps_mode", "cfr", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out,
]
pipe = subprocess.Popen(final, stdin=subprocess.PIPE)
for f in range(frames + TAIL_F):
    pipe.stdin.write(layer(f).tobytes())
pipe.stdin.close()
if pipe.wait() != 0:
    sys.exit("ffmpeg failed")
made = int(probe(out, "-count_frames", "-show_entries", "stream=nb_read_frames"))
assert made == frames + TAIL_F, f"the trailer is {made} frames, wanted {frames + TAIL_F}"
print("ok", out, f"{length + tail:.2f}s")

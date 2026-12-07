# /// script
# requires-python = ">=3.10"
# dependencies = ["pillow"]
# ///
"""Cuts the Donjon trailer (v3) from films of the game, on the beats of the fight theme (172 BPM).

  uv run --script cut3.py <films dir> <out.mp4>          the whole trailer
  uv run --script cut3.py <films dir> --layer 5,300,900  a few frames of the drawn layer, as PNGs beside the films

The films come from film3.sh beside this file (tools/fight_film.gd, tools/explore_film.gd and tools/clan_shots.gd under
godot's --write-movie), each with a log whose
`mark <name> <frame>` lines say where its moments are. Only the game's picture is used: the HUD around it is cropped off.
"""
import math
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont, ImageOps

P = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))  # the project: this file is in exports/trailer
F = sys.argv[1]
FPS = 30
BEAT = 60 / 172
W, H = 1920, 1080
PW, PH, PY = 1920, 824, 128  # the game's picture on the frame: full width, bars above and below
CROP = "crop=1134:486:23:53"  # the picture inside a filmed 1180x820 frame
END = 144  # beats
PIXEL = P + "/assets/fonts/PressStart2P-Regular.ttf"
INK = (242, 234, 216)
TEAL = (143, 232, 217)
GOLD = (255, 210, 122)
RED = (224, 82, 78)
PALE = (232, 226, 208)


def fr(beat: float) -> int:
    return round(beat * BEAT * FPS)


# ---------------------------------------------------------------------------------------------- the lines (his wording)
CAPS = [
    (0, 8, "You reached for the gold."),
    (8, 15, "It was a trap."),
    (16, 24, "Now you're 5 floors down."),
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
SAID = (48, "> do you like oranges?")  # what the player types to the slime, written out above the picture as it is typed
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


def mix(a, b, t: float):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def ease(t: float) -> float:
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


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


def layer(f: int) -> Image.Image:
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    beat = f / (BEAT * FPS)
    if f < fr(15):  # the bait, getting closer; it reddens once it is a trap
        t = f / fr(15)
        zoom = math.exp(math.log(1.62) * (0.55 * t + 0.45 * t * t))
        tint = mix(GOLD, RED, ease((beat - 8.4) / 5.5))
        light = min(1.0, f / 14)
        art = story("cg_premise", tint, zoom, 512 - 8 * t, 345 - 52 * t, light)
        img.paste(art, (0, PY))
    for a, b, text in FLOORS:  # which floor the walk is on, above the picture
        if fr(a) <= f < fr(b):
            draw.text((40, PY - 52), text, font=font(24), fill=tuple(round(c * 0.62) for c in INK))
    if fr(112) <= f < fr(120):  # the Last Door
        t = (f - fr(112)) / (fr(120) - fr(112))
        light = min(1.0, (f - fr(112)) / 8, (fr(120) - 1 - f) / 6)
        art = story("cg_door", PALE, math.exp(math.log(1.42) * t), 512 - 4 * t, 341 - 24 * t, max(0.0, light))
        img.paste(art, (0, PY))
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
    g = f - fr(SAID[0])
    if 0 <= g < 30:  # typed for 0.7 s, sent, and then the game's own picture has the words fly at the slime
        shown = SAID[1][: g + 2]
        width = draw.textlength(SAID[1], font=font(28))
        draw.text(((W - width) / 2, PY - 62), shown + ("_" if g < 24 and g % 8 < 5 else ""), font=font(28), fill=TEAL)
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


# (beats, film, first frame[, "flash"]) in order; a film of None is black, for what the layer draws
T = [
    (16, None, 0),
    (2, "e1", 148, "flash"), (1, "e2", 165), (2, "e3", 160), (2, "e4", 180), (1, "e5", 88),
    (8, "hello", 68),
    (2, "e4", 86), (6, "k3", at("k3", "crack", 3)),
    # a fight's flash comes 10 frames before its `intro` mark: each walk-up is cut so it lands on the second beat
    (2, "a_slime", at("a_slime", "intro", -20)), (2, "a_duelist", at("a_duelist", "intro", -20)),
    (2, "a_gazer", at("a_gazer", "intro", -21)), (2, "a_golem", at("a_golem", "intro", -21)),
    (8, "a_slime", at("a_slime", "talk", -23)),
    (5, "a_slime", at("a_slime", "spare", 6)), (3, "a_slime", at("a_slime", "joined", 4)),
    (3, "b", at("b", "5_request_done", 4)),
    (5, "pebble", at("pebble", "strike_lands", -11, 1)),
    (1, "h_coil", at("h_coil", "teleport", 40)), (1, "h_burrow", at("h_burrow", "teleport", 40)),
    (1, "h_crew", at("h_crew", "teleport", 40)), (1, "h_old_stone", at("h_old_stone", "teleport", 40)),
    (2, "h_coil", at("h_coil", "hall")), (2, "h_crew", at("h_crew", "walk", 22)),
    (2, "sapper", at("sapper", "strike_lands", -11)), (2, "cobra", at("cobra", "strike_lands", -11)),
    (2, "a_crusher", at("a_crusher", "strike_lands", -11)), (2, "captain", at("captain", "strike_lands", -11)),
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
GAME = f"{CROP},scale={PW}:{PH}:flags=lanczos,scale=in_range=pc:out_range=tv,format=yuv420p"
beat = 0
names = []
for i, clip in enumerate(T):
    beats, film, first = clip[:3]
    n = fr(beat + beats) - fr(beat)
    beat += beats
    name = f"{work}/{i:02d}.mp4"
    enc = ["-frames:v", str(n), "-an", "-r", str(FPS), "-c:v", "libx264", "-preset", "veryfast", "-crf", "12", "-pix_fmt", "yuv420p", name]
    if film is None:
        cmd = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", f"color=black:s={W}x{H}:r={FPS}"] + enc
    else:
        # a film that ends before the clip does holds its last picture, so the clips after it stay on their beats
        vf = GAME + (",fade=t=in:st=0:d=0.14:color=white" if "flash" in clip else "") + f",pad={W}:{H}:0:{PY}:black,setsar=1,tpad=stop_mode=clone:stop_duration=3"
        cmd = ["ffmpeg", "-v", "error", "-y", "-ss", f"{first / FPS:.4f}", "-i", f"{F}/{film}.avi", "-vf", vf] + enc
    subprocess.run(cmd, check=True)
    got = int(subprocess.run(["ffprobe", "-v", "error", "-count_frames", "-select_streams", "v:0", "-show_entries", "stream=nb_read_frames", "-of", "csv=p=0", name], capture_output=True, text=True, check=True).stdout.strip())
    assert got == n, f"clip {i} ({film}) is {got} frames, wanted {n}"
    names.append(name)
with open(f"{work}/list.txt", "w") as listing:
    listing.write("".join(f"file '{n}'\n" for n in names))

frames = fr(END)
length = frames / FPS
tail = 0.6
final = [
    "ffmpeg", "-v", "error", "-y",
    "-f", "concat", "-safe", "0", "-i", f"{work}/list.txt",
    "-f", "rawvideo", "-pix_fmt", "rgba", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
    "-stream_loop", "1", "-i", P + "/assets/audio/set-fight.ogg",
    "-filter_complex",
    f"[0:v][1:v]overlay=0:0:format=auto,fade=t=out:st={length - 0.9:.3f}:d=0.9,tpad=stop_mode=clone:stop_duration={tail},format=yuv420p[v];"
    f"[2:a]atrim=0:{length + tail:.3f},afade=t=out:st={length - 2.6:.3f}:d={2.6 + tail:.3f}[a]",
    "-map", "[v]", "-map", "[a]", "-t", f"{length + tail:.3f}",
    "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", out,
]
pipe = subprocess.Popen(final, stdin=subprocess.PIPE)
for f in range(frames):
    pipe.stdin.write(layer(f).tobytes())
pipe.stdin.close()
if pipe.wait() != 0:
    sys.exit("ffmpeg failed")
print("ok", out, f"{length + tail:.2f}s")

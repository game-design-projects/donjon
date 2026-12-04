#!/usr/bin/env python3
"""One page of every playable path with its words: the endings, each clan's path, the story's moments, what monsters say.

    python3 tools/paths_page.py [--out exports/paths] [--story DIR] [--clans DIR]

It reads the words from where the game reads them (data/*.json, src/game/texts.gd, src/rules/investigation.gd), so the page
is what the game says today. Every line on the page can be typed over; COPY MY CHANGES gives the list of old and new lines,
with the file and key of each, to hand back for the change to be made in the game. Nothing here writes to the game's files.

`--story` is a folder of tools/story_shots.gd pictures (<id>.png) and `--clans` one of tools/clan_shots.gd runs, a folder per
clan (burrow/10_the_hall.png ...); with neither, the story's moments use the drawings in assets/art. Pictures are shrunk with
`sips` (macOS) into <out>/img. MISSING at the foot of this file is the hand-kept list of what each path still lacks.
"""
import argparse
import html
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CLAN_ORDER = ["burrow", "old_stone", "crew", "coil"]
CLAN_COLOR = {"burrow": "#ff8a1f", "old_stone": "#a7a39b", "crew": "#e0524e", "coil": "#6bd36b", "hoard": "#ffe03a"}
SPECIES_CLAN = {"slime": "burrow", "rock": "old_stone", "bandit": "crew", "snake": "coil", "dragon": "hoard"}

# Lines of the eleven later requests that were filled in to make them work, not written by the designer.
STAND_INS = {
    "burrow_sound": ["wait", "fail", "done"], "burrow_escort": ["wait", "done"], "burrow_praise": ["wait", "fail", "done"],
    "old_stone_weight": ["wait"], "old_stone_fall": ["wait", "done"], "old_stone_eat": ["wait", "done"],
    "crew_stole": ["wait", "fail"], "crew_likes": ["wait"],
    "coil_nice": ["wait", "answer", "done"], "coil_company": ["ready"], "coil_lie": ["wait", "answer", "done"],
}

LINE_WHEN = {
    "ask": "asks", "wait": "if you come back early", "ready": "when you have it", "fail": "if you get it wrong",
    "answer": "the one you talk to says", "done": "when it's done", "miss": "if you said the wrong thing",
    "failed": "if you failed", "thanks": "paying you",
}

SPECIES_WHEN = {
    "attack": "attacking", "special": "its big attack", "defend": "defending", "flee": "running away",
    "converse": "talking", "not_ready": "asked to join too early", "demand_tribute": "asking for gold",
    "accept_tribute": "taking the gold", "refuse_tribute": "refusing the gold", "join_party": "joining you",
    "leave_peacefully": "spared, leaving", "attack_monster": "fighting for you", "pleased": "pleased", "hurt": "hurt",
    "scared": "scared", "puzzled": "didn't understand you", "stung": "insulted",
    "kin_spared": "you spared one of its clan", "kin_slain": "you killed one of its clan",
    "friend_spared": "you spared one of a clan it likes", "friend_slain": "you killed one of a clan it likes",
    "rival_slain": "you killed one of a clan it dislikes", "rival_kept": "you took in one of a clan it dislikes",
}


def data(name):
    return json.loads((ROOT / "data" / (name + ".json")).read_text())


def esc(s):
    return html.escape(str(s), quote=True)


def line(text, src, when="", stand_in=False, note=""):
    """One line of the game, typed over in place. `src` is file and key, which COPY MY CHANGES hands back."""
    flag = '<span class="pill stand">STAND-IN</span>' if stand_in else ""
    extra = '<span class="lnote">%s</span>' % esc(note) if note else ""
    return (
        '<div class="ln"><span class="when">%s</span><span class="body"><span class="tx" contenteditable="plaintext-only" '
        'spellcheck="true" role="textbox" aria-label="%s" data-src="%s" data-orig="%s">%s</span>%s%s'
        '<span class="src">%s</span></span></div>'
    ) % (esc(when), esc(src), esc(src), esc(text), esc(text), flag, extra, esc(src))


def lines_of(items, src, when=""):
    return "".join(line(t, "%s[%d]" % (src, i), when if i == 0 else "") for i, t in enumerate(items))


def figure(img, caption):
    if not img:
        return ""
    return '<figure><img src="%s" alt="%s" loading="lazy"><figcaption>%s</figcaption></figure>' % (esc(img), esc(caption), esc(caption))


def gap_list(ids):
    return "".join(gap(g) for g in MISSING if g["id"] in ids)


def gap(g):
    kind = {"missing": "MISSING", "unused": "WRITTEN, NOT SEEN", "writing": "WRITING", "check": "CHECK"}[g["kind"]]
    return (
        '<div class="gap %s" id="gap-%s"><div class="gaphead"><span class="pill k-%s">%s</span><b>%s</b></div><p>%s</p>'
        '<label class="want"><span>What I want here</span><textarea id="want-%s" data-gap="%s" data-title="%s" rows="2" '
        'placeholder="Type your idea, or leave it empty"></textarea></label></div>'
    ) % (g["kind"], g["id"], g["kind"], kind, esc(g["title"]), esc(g["text"]), g["id"], g["id"], esc(g["title"]))


class Shots:
    def __init__(self, out, story, clans):
        self.img = out / "img"
        self.img.mkdir(parents=True, exist_ok=True)
        self.story = story
        self.clans = clans

    def _shrink(self, source, name, width=880):
        target = self.img / (name + ".jpg")
        subprocess.run(
            ["sips", "-s", "format", "jpeg", "-s", "formatOptions", "72", "--resampleWidth", str(width), str(source), "--out", str(target)],
            check=True, capture_output=True,
        )
        return "img/%s.jpg" % name

    def moment(self, cg):
        """The picture of the story moment `cg`: the game's screenshot if one was taken, else the drawing."""
        if self.story and (self.story / (cg + ".png")).exists():
            return self._shrink(self.story / (cg + ".png"), "story_" + cg)
        art = ROOT / "assets" / "art" / ("cg_%s.png" % cg)
        return self._shrink(art, "cg_" + cg) if art.exists() else ""

    def clan(self, clan, shot):
        if self.clans and (self.clans / clan / (shot + ".png")).exists():
            return self._shrink(self.clans / clan / (shot + ".png"), "clan_%s_%s" % (clan, shot))
        return ""


def endings_from_code():
    """The five endings as src/game/texts.gd has them: [{id, route, text, when}], and the door's two lines."""
    code = (ROOT / "src" / "game" / "texts.gd").read_text()
    found = re.findall(r'route = "([^"]+)"\n\s*text = "([^"]+)"', code)
    when = {
        "THE GHOST ROUTE": "You reach the Last Door with a friend, and you never fought anyone (0 spared, 0 killed).",
        "THE QUIET ROUTE": "You reach the Last Door with a friend, and you killed nobody.",
        "THE BLOOD ROUTE": "You reach the Last Door with a friend, and you spared nobody.",
        "THE TANGLED ROUTE": "You reach the Last Door with a friend, and you spared at least 1 and killed at least 1.",
    }
    endings = []
    for route, text in found:
        ident = "end_" + route.replace("THE ", "").replace(" ROUTE", "").lower()
        endings.append({"id": ident, "route": route, "text": text, "when": when.get(route, "")})
    lonely = re.search(r'"route": "([^"]+)",\n\s*"text": "([^"]+)",\n\s*"tail": "([^"]+)"', code)
    endings.append({
        "id": "end_lonely", "route": lonely.group(1), "text": lonely.group(2), "tail": lonely.group(3),
        "when": "You reach the Last Door with no friend, and pick LEAVE ALONE. The run counts as not cleared.",
    })
    door = {
        "shut": re.search(r'const DOOR_SHUT := "([^"]+)"', code).group(1),
        "hint": re.search(r'const DOOR_HINT := "([^"]+)"', code).group(1),
        "floor_done": re.search(r'static func floor_done.*?return "([^"]+)"', code, re.S).group(1),
        "champion_down": re.search(r'static func champion_down.*?return "([^"]+)"', code, re.S).group(1),
    }
    return endings, door


def record_replies():
    """What a monster says back when shown a journal record (src/rules/investigation.gd): [(who, line)]."""
    code = (ROOT / "src" / "rules" / "investigation.gd").read_text()
    out = []
    for cond, said in re.findall(r'\n\t(?:if|return) ?([^\n]*?)\n?\t*(?:return )?\{"line": "([^"]+)"', code):
        out.append((cond.strip().rstrip(":"), said))
    familiar = re.findall(r'"(stone|crew|burrow|vex)": "([^"]+)"', code)
    return out, familiar, re.search(r'static func door_line.*?return "([^"]+)"', code, re.S).group(1)


def section_overview(floors, envoys, lore, clues, endings, shots):
    cols = []
    happens = {
        1: ["The opening: the gold was bait", "Wick joins you", "Clan members start asking for things"],
        2: ["More requests", "A finished clan's teleporter shows up at the stairs"],
        3: ["THE GATE at the stairs: lose 10 HP or leave a friend"],
        4: ["Last floor with requests on it"],
        5: ["VEXALITH", "THE LAST DOOR: opens only if a friend is with you", "One of the 5 endings"],
    }
    for depth in range(1, int(floors["run_floors"]) + 1):
        champ = floors["champions"][depth - 1]
        tones = lore["pieces"][str(depth)]
        recs = [c["title"] for c in clues if c["floor"] == depth]
        items = "".join("<li>%s</li>" % esc(x) for x in happens[depth])
        cols.append(
            '<div class="floor"><div class="fno">B%dF</div><div class="champ">%s</div><ul>%s</ul>'
            '<div class="sub">Wall writing</div><div class="mini">%s</div><div class="sub">Journal records</div><div class="mini">%s</div></div>'
            % (depth, esc(champ["name"]), items, " / ".join(esc(tones[t]["title"].title()) for t in ["warm", "wary", "cold"]), "<br>".join(esc(r) for r in recs))
        )
    rows = []
    for e in endings:
        rows.append(("ending", e["route"].title(), e["when"], "1 line and the run's numbers", "#endings"))
    for clan in CLAN_ORDER:
        c = envoys["clans"][clan]
        rows.append((clan, c["hall"]["name"].title(), "Do all %d of its requests, then take its teleporter at the next stairs." % len(c["requests"]), "Its lord says 3 lines and pays you. Then nothing.", "#clan-" + clan))
    rows.append(("hoard", "The Hoard", "No way onto it. The dragons have no requests, no hall and no lord.", "VEXALITH is the last fight. He has 1 line.", "#clan-hoard"))
    rows.append(("wick", "Wick", "She joins on B1F and stays unless you make her leave.", "She has no story lines of her own.", "#story"))
    rows.append(("mystery", "The walls (journal)", "Read the records and the wall writing. J opens the journal.", "1 extra line on a cleared ending if you found 4 of them.", "#records"))
    body = "".join(
        '<tr><td><span class="dot c-%s"></span><a href="%s">%s</a></td><td>%s</td><td>%s</td></tr>' % (kind, link, esc(name), esc(how), esc(end))
        for kind, name, how, end, link in rows
    )
    return (
        '<section id="overview"><h2>How a run goes</h2><p class="lead">5 floors down. The clan requests are spread over B1F to B4F. '
        'The ending is picked at the Last Door, only from how many monsters you spared and killed.</p>'
        '<div class="floors">%s</div>'
        '<h3>Every path you can play</h3><div class="scroll"><table class="paths"><thead><tr><th>Path</th><th>How you get on it</th><th>Where it ends today</th></tr></thead><tbody>%s</tbody></table></div>'
        "</section>"
    ) % ("".join(cols), body)


def section_endings(endings, door, floors, survival, legacy, door_line, shots):
    cards = []
    for e in endings:
        example = {"end_ghost": "Spared 0 · slain 0 · fled 2 · recruited 0", "end_quiet": "Spared 6 · slain 0 · fled 0 · recruited 2", "end_blood": "Spared 0 · slain 6 · fled 1 · recruited 0", "end_tangled": "Spared 3 · slain 2 · fled 0 · recruited 1"}
        tail = e.get("tail", example.get(e["id"], "") + " · still with you: WICK.")
        tail_src = "src/game/texts.gd › lonely_ending.tail" if "tail" in e else ""
        tail_html = line(tail, tail_src, "under it") if tail_src else '<div class="ln"><span class="when">under it</span><span class="body"><span class="fixed">%s</span><span class="lnote">the run\'s numbers, filled in by the game</span></span></div>' % esc(tail)
        cards.append(
            '<article class="card ending" id="%s">%s<div class="cardbody"><h3>%s</h3><p class="how"><b>How you get it:</b> %s</p>%s%s</div></article>'
            % (
                e["id"], figure(shots.moment(e["id"]), "The picture for " + e["route"].title()), esc(e["route"]), esc(e["when"]),
                line(e["text"], "src/game/texts.gd › %s.text" % e["id"], "the ending says"), tail_html,
            )
        )
    toll = floors["toll"]
    extra = (
        line(door["shut"], "src/game/texts.gd › DOOR_SHUT", "alone at the door")
        + line(door["hint"], "src/game/texts.gd › DOOR_HINT", "")
        + line(toll["ending"], "data/floors.json › toll.ending", "you left a friend at the gate", note="%s is the friend's name. It replaces the numbers.")
        + line(survival["lines"]["kept"], "data/survival.json › lines.kept", "you cooked a friend, nobody found out")
        + line(survival["lines"]["known"], "data/survival.json › lines.known", "you cooked a friend, someone found out")
        + line(legacy["lines"]["carried"], "data/legacy.json › lines.carried", "embers you earned", note="%d is how many")
        + line(door_line, "src/rules/investigation.gd › door_line", "you found 4 journal records")
    )
    return (
        '<section id="endings"><h2>The 5 endings</h2><p class="lead">Each ending is its picture, 1 line and the run\'s numbers. '
        'Then NEW RUN or MAIN MENU.</p><div class="cards">%s</div>'
        '<h3>Lines that can be added to an ending</h3><div class="block">%s</div>'
        '<h3>What the endings are missing</h3>%s</section>'
    ) % ("".join(cards), extra, gap_list(["end-clans", "end-door", "end-short", "end-tangled"]))


def request_block(clan, r):
    rows = []
    for key in ["ask", "wait", "ready", "fail", "miss", "answer", "done"]:
        if key in r:
            stand = key in STAND_INS.get(r["id"], [])
            who = LINE_WHEN[key]
            rows.append(line(r[key], "data/envoys.json › %s.%s" % (r["id"], key), who, stand))
    return (
        '<div class="quest"><div class="qhead"><span class="qwho">%s</span><span class="qlabel">%s</span></div>'
        '<p class="how"><b>What you do:</b> %s</p>%s</div>'
    ) % (esc(r["who"]), esc(r["label"]), esc(r["sub"]), "".join(rows))


def section_clans(envoys, clans, lords, floors, shots):
    out = ['<section id="clans"><h2>The clan paths</h2><p class="lead">Every clan path has the same 4 steps: its members ask for things, '
           'the teleporter opens, you land in its hall, its lord talks. Lines marked STAND-IN are ones I filled in so the quest works. They need your writing.</p>']
    shared = envoys["lines"]
    hall = envoys["hall"]
    out.append('<details class="block"><summary>Lines every clan shares (teleporter, paying, leaving)</summary>%s%s</details>' % (
        "".join(line(shared[k], "data/envoys.json › lines." + k, k.replace("_", " ")) for k in ["done_title", "done_line", "open_title", "open_line", "way_label", "way_sub", "farewell", "nothing_left", "taken_away", "eaten", "stormed_off", "missed"]),
        "".join(line(hall[k], "data/envoys.json › hall." + k, k.replace("_", " ")) for k in ["arrive", "minion", "hear", "hear_sub", "met_title", "met_line", "again", "out"]),
    ))
    for clan in CLAN_ORDER:
        c = envoys["clans"][clan]
        lord = lords["lords"][clan]
        feels = clans["clans"][clan]["feels"]
        feel_rows = "".join(
            line(f["why"], "data/clans.json › clans.%s.feels.%s.why" % (clan, other), "%s %s" % (f["how"], clans["clans"][other]["name"]))
            for other, f in feels.items()
        )
        quests = "".join(request_block(clan, r) for r in c["requests"])
        pics = "".join([
            figure(shots.clan(clan, "10_the_hall"), "Landing in " + c["hall"]["name"].title()),
            figure(shots.clan(clan, "12_the_lord_speaks"), lord["name"].title() + " talking"),
            figure(shots.moment("lord_" + clan), "The story picture for this hall"),
        ])
        lord_rows = lines_of(c["lord_says"], "data/envoys.json › clans.%s.lord_says" % clan, "the lord says")
        favour = "".join(line(lord["says"][k], "data/lords.json › lords.%s.says.%s" % (clan, k), LINE_WHEN.get(k, k)) for k in lord["says"])
        ids = ["clan-after", "clan-" + clan]
        out.append(
            '<article class="clan" id="clan-%s" style="--clan:%s"><h3><span class="swatch"></span>%s <span class="muted">lord: %s</span></h3>'
            '<div class="step"><div class="stepno">1</div><div><h4>Its members ask for things (%d requests)</h4>%s</div></div>'
            '<div class="step"><div class="stepno">2</div><div><h4>The teleporter opens</h4><p class="how">All %d done: the next stairs offer %s\'s teleporter beside the ways down.</p></div></div>'
            '<div class="step"><div class="stepno">3</div><div><h4>You land in the hall</h4>%s<div class="pics">%s</div></div></div>'
            '<div class="step"><div class="stepno">4</div><div><h4>%s talks, then pays %d gold and %d health</h4>%s</div></div>'
            '<h4>How this clan feels about the others</h4><div class="block">%s</div>'
            '<details class="block"><summary>%s\'s favour lines (written, but only seen in the test room)</summary>%s</details>'
            '<h4>What this path is missing</h4>%s</article>'
            % (
                clan, CLAN_COLOR[clan], esc(c["hall"]["name"]), esc(lord["name"]), len(c["requests"]), quests, len(c["requests"]),
                esc(c["hall"]["name"].title()), line(c["hall"]["line"], "data/envoys.json › clans.%s.hall.line" % clan, "the hall"), pics,
                esc(lord["name"]), hall["pays"]["gold"], hall["pays"]["heal"], lord_rows, feel_rows, esc(lord["name"]), favour, gap_list(ids),
            )
        )
    hoard = clans["clans"]["hoard"]["feels"]
    out.append(
        '<article class="clan" id="clan-hoard" style="--clan:%s"><h3><span class="swatch"></span>THE HOARD <span class="muted">the dragons</span></h3>'
        '<p class="how">The 5th clan. It has feelings about the others and its champions hold every floor, but there is no path to play.</p>'
        '<div class="block">%s</div><h4>What this path is missing</h4>%s</article>'
        % (CLAN_COLOR["hoard"], "".join(line(f["why"], "data/clans.json › clans.hoard.feels.%s.why" % o, "%s %s" % (f["how"], clans["clans"][o]["name"])) for o, f in hoard.items()), gap_list(["clan-hoard", "vex-short", "vex-name"]))
    )
    pact = lords["pact"]
    red = lords["redemption"]
    out.append('<details class="block"><summary>Lord lines for swearing to you and for forgiving you (written, not seen in a normal run)</summary>%s%s</details>' % (
        "".join(line(pact[k], "data/lords.json › pact." + k, k) for k in pact),
        "".join(line(red[k], "data/lords.json › redemption." + k, k.replace("_", " ")) for k in red),
    ))
    out.append(gap_list(["lords-unused"]))
    out.append("</section>")
    return "".join(out)


def section_story(floors, friends, coach, lore, clues, door, replies, familiar, shots):
    premise = floors["premise"]
    friend = floors["friend"]
    witch = friends["witch"]
    toll = floors["toll"]
    out = ['<section id="story"><h2>The main story</h2><p class="lead">The moments every run goes through, in order.</p>']
    out.append(
        '<article class="card wide">%s<div class="cardbody"><h3>1. The opening</h3>%s%s%s%s</div></article>'
        % (
            figure(shots.moment("premise"), "The opening picture"),
            line(premise["title"], "data/floors.json › premise.title", "title"), line(premise["line"], "data/floors.json › premise.line", "under the picture"),
            line(premise["banner"], "data/floors.json › premise.banner", "banner"), line(premise["door"], "data/floors.json › premise.door", "about the door"),
        )
    )
    reactions = "".join(lines_of(witch["reactions"][k], "data/friends.json › witch.reactions." + k, {"approve": "she likes what you did", "neutral": "no feeling", "disapprove": "she dislikes it", "leave": "she leaves", "betray": "you betrayed her"}[k]) for k in witch["reactions"])
    tips = "".join(line(coach["wick"][k], "data/coach.json › wick." + k, "tip: " + k) for k in coach["wick"])
    out.append(
        '<article class="card wide"><div class="cardbody"><h3>2. Wick joins you</h3>%s%s%s%s<h4>Everything else she says</h4>%s%s<h4>What is missing</h4>%s</div></article>'
        % (
            line(friend["line"], "data/floors.json › friend.line", "she shows up"), line(friend["joined"], "data/floors.json › friend.joined", ""),
            line(friend["line_film"], "data/floors.json › friend.line_film", "after the opening film"), line(witch["nature"], "data/friends.json › witch.nature", "who she is", note="not shown to the player: it tells the game how she acts"),
            reactions, tips, gap_list(["wick-lines"]),
        )
    )
    champs = "".join(line(c["lore"], "data/floors.json › champions[%d].lore" % i, "B%dF %s" % (i + 1, c["name"])) for i, c in enumerate(floors["champions"]))
    out.append(
        '<article class="card wide"><div class="cardbody"><h3>3. The champion of each floor</h3><p class="how">The log says 1 line about the champion when you arrive on its floor. Beat it or win it over and the picture says:</p>%s%s<h4>What is missing</h4>%s</div></article>'
        % (line(door["champion_down"], "src/game/texts.gd › champion_down", "it is beaten", note="%s is its name"), champs, gap_list(["champs-short"]))
    )
    out.append(
        '<article class="card wide">%s<div class="cardbody"><h3>4. The gate on B3F</h3><p class="how">Only if a friend is with you. You pick who pays.</p>%s</div></article>'
        % (
            figure(shots.moment("gate"), "The gate"),
            "".join(line(toll[k], "data/floors.json › toll." + k, w) for k, w in [("ask", "the gate"), ("hold_label", "choice 1"), ("hold_sub", ""), ("leave_label", "choice 2"), ("leave_sub", ""), ("held", "you held it"), ("left", "you left a friend"), ("others", "the friends still with you")]),
        )
    )
    out.append(
        '<article class="card wide">%s<div class="cardbody"><h3>5. Vexalith and the Last Door</h3>%s%s%s%s<h4>What is missing</h4>%s</div></article>'
        % (
            figure(shots.moment("vexalith"), "Vexalith") + figure(shots.moment("door"), "The Last Door, shut"),
            line(floors["champions"][-1]["lore"], "data/floors.json › champions[4].lore", "the fight starts"),
            line(door["shut"], "src/game/texts.gd › DOOR_SHUT", "at the door alone"), line(door["hint"], "src/game/texts.gd › DOOR_HINT", ""),
            '<p class="how">With a friend the door opens and you go straight to <a href="#endings">an ending</a>.</p>', gap_list(["vex-short", "end-door"]),
        )
    )
    out.append("</section>")
    walls = []
    for depth in sorted(lore["pieces"], key=int):
        row = []
        for tone in ["warm", "wary", "cold"]:
            p = lore["pieces"][depth][tone]
            src = "data/lore.json › pieces.%s.%s" % (depth, tone)
            row.append('<div class="wall t-%s">%s<div class="tone">%s halls</div>%s%s</div>' % (tone, figure(shots.moment("lore_%s_%s" % (depth, tone)), p["title"].title()), tone, line(p["title"], src + ".title", "title"), line(p["text"], src + ".text", "text")))
        walls.append('<h3>B%sF</h3><div class="walls">%s</div>' % (depth, "".join(row)))
    out.append('<section id="walls"><h2>Wall writing</h2><p class="lead">1 piece on every floor. Which of the 3 you read depends on how you played: warm if you were kind, wary if mixed, cold if cruel.</p>%s</section>' % "".join(walls))
    recs = "".join(
        '<div class="rec"><div class="rechead">B%dF · %s · %s</div>%s%s</div>'
        % (c["floor"], "at the stairs" if c["place"] == "stairs" else "hidden in a quiet corner", esc(c["source"]), line(c["title"], "data/investigation.json › %s.title" % c["id"], "title"), line(c["text"], "data/investigation.json › %s.text" % c["id"], "text"))
        for c in clues
    )
    who_says = [
        "it resents you", "Vexalith, shown the names at the door", "a snake, shown the Crew's tally", "a bandit, shown the door design",
        "a slime, shown Wick's things", "a scared monster, shown a record about the halls folding", "a curious monster, same record",
        "anyone else", "shown the same record twice", "you tell it a theory with no record", "talking about your theory",
    ]
    said = "".join(line(t, "src/rules/investigation.gd › reply %d" % (i + 1), who_says[i] if i < len(who_says) else who) for i, (who, t) in enumerate(replies)) + "".join(line(t, "src/rules/investigation.gd › response.familiar." + k, "its own clan's record: " + k) for k, t in familiar)
    out.append(
        '<section id="records"><h2>Journal records</h2><p class="lead">10 things you can find and show to monsters with ACT. They hint at the mystery of the walls.</p>'
        '<div class="recs">%s</div><h3>What a monster says when you show it a record</h3><div class="block">%s</div><h3>What is missing</h3>%s</section>' % (recs, said, gap_list(["records-voice"]))
    )
    return "".join(out)


def section_encounters(species, encounter, social, kinds, clans, warmth, npcs):
    out = ['<section id="encounters"><h2>Encounters</h2><p class="lead">What each kind of monster says. When Jev is on it writes new lines in the same voice, using the description at the top of each one.</p>']
    for sp, s in species.items():
        clan = SPECIES_CLAN[sp]
        base = "data/species.json › %s" % sp
        about = line(s["nature"], base + ".nature", "who it is", note="not shown: tells Jev how it talks") + line(s["values"], base + ".values", "what it wants")
        rows = "".join(lines_of(s["lines"][k], "%s.lines.%s" % (base, k), SPECIES_WHEN.get(k, k)) for k in s["lines"])
        react = "".join(lines_of(s["reactions"][k], "%s.reactions.%s" % (base, k), "in your party: " + k) for k in s["reactions"])
        acts = "".join(line(a["label"], "data/encounter.json › acts.%s[%d].label" % (sp, i), "ACT choice") for i, a in enumerate(encounter["acts"].get(sp, [])))
        ev = social["events"].get(sp, {})
        talk = line(ev.get("speech", ""), "data/social.json › events.%s.speech" % sp, "it stops the fight to say") if ev else ""
        for i, ch in enumerate(ev.get("choices", [])):
            talk += line(ch[1], "data/social.json › events.%s.choices[%d][1]" % (sp, i), "your choice") + line(ch[2], "data/social.json › events.%s.choices[%d][2]" % (sp, i), "")
        for extra in ["warned", "afraid"]:
            if extra in ev:
                v = ev[extra]
                talk += line(v["speech"] if isinstance(v, dict) else v, "data/social.json › events.%s.%s" % (sp, extra), "if it is " + extra)
        names = ", ".join(k["title"].title() for k in kinds["kinds"].values() if k["species"] == sp)
        out.append(
            '<article class="clan" id="sp-%s" style="--clan:%s"><h3><span class="swatch"></span>%s <span class="muted">%s · kinds: %s</span></h3>'
            '<div class="block">%s</div><details open class="block"><summary>In a fight (%d lines)</summary>%s</details>'
            '<details class="block"><summary>As a friend in your party</summary>%s</details>'
            '<details open class="block"><summary>Your ACT choices and the moment it talks to you</summary>%s%s</details></article>'
            % (sp, CLAN_COLOR[clan], esc(sp.upper()), esc(clans["clans"][clan]["name"]), esc(names), about, sum(len(v) for v in s["lines"].values()), rows, react, acts, talk)
        )
    out.append('<h3>What is missing</h3>%s' % gap_list(["talk-voice"]))
    mood = "".join(line(l[k], "data/warmth.json › levels.%s.%s" % (l["id"], k), "%s, going %s" % (l["id"], k)) for l in warmth["levels"] for k in ["up", "down"] if l.get(k))
    clan_lines = "".join(line(h["line"], "data/clans.json › hostility.%s.line" % h["id"], "a clan gets " + h["id"], note="%s is the clan") for h in clans["hostility"]) + "".join(line(h["line"], "data/clans.json › favour.%s.line" % h["id"], "a clan gets " + h["id"], note="%s is the clan") for h in clans["favour"])
    clan_lines += line(clans["felt"]["glad"], "data/clans.json › felt.glad", "after a fight", note="clan, deed, who, why") + line(clans["felt"]["sore"], "data/clans.json › felt.sore", "")
    out.append('<h3>How the dungeon reacts to you</h3><details open class="block"><summary>The torches (how the halls feel)</summary>%s</details><details open class="block"><summary>The clans</summary>%s</details>' % (mood, clan_lines))
    out.append("</section>")
    return "".join(out)


def section_missing():
    groups = [("The endings", "end-"), ("The clan paths", "clan-"), ("The lords", "lords-"), ("Wick, the champions, Vexalith", ("wick-", "champs-", "vex-")), ("Writing that doesn't match", ("records-", "talk-"))]
    rows = []
    for title, prefix in groups:
        items = [g for g in MISSING if g["id"].startswith(prefix)]
        rows.append('<h3>%s</h3><ul class="todo">%s</ul>' % (esc(title), "".join('<li><span class="pill k-%s">%s</span><a href="#gap-%s">%s</a></li>' % (g["kind"], {"missing": "MISSING", "unused": "NOT SEEN", "writing": "WRITING", "check": "CHECK"}[g["kind"]], g["id"], esc(g["title"])) for g in items)))
    return '<section id="missing"><h2>Everything that is missing</h2><p class="lead">The same notes as above, in 1 list. Click one to jump to it and type what you want there.</p>%s</section>' % "".join(rows)


PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Donjon Paths and Writing</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=Press+Start+2P&family=VT323&family=Atkinson+Hyperlegible:wght@400;700&display=swap" rel="stylesheet">
<style>
:root {
  /* One dark world, like the game: stone-blue ground, torch gold for what you can act on, each clan in its own colour. */
  --ground: #12131a; --panel: #1b1d27; --panel-2: #232634; --rule: #343849; --ink: #e9e4d6; --dim: #9a9db0;
  --gold: #ffd27a; --warn: #ff9d5c; --bad: #ff6b6b; --note: #8fe8d8;
  --display: "Press Start 2P", "Courier New", monospace; --game: "VT323", "Courier New", monospace;
  --body: "Atkinson Hyperlegible", "Helvetica Neue", Arial, sans-serif;
  color-scheme: dark;
}
* { box-sizing: border-box; }
html { scroll-behavior: smooth; scroll-padding-top: 64px; }
body { margin: 0; background: var(--ground); color: var(--ink); font: 16px/1.5 var(--body); }
a { color: var(--gold); }
header.top { padding: 28px 24px 8px; max-width: 1180px; margin: 0 auto; }
header.top h1 { font: 20px/1.5 var(--display); margin: 0 0 10px; color: var(--gold); text-wrap: balance; }
header.top p { margin: 0; color: var(--dim); max-width: 70ch; }
nav.bar { position: sticky; top: 0; z-index: 5; background: #0d0e14ee; border-bottom: 1px solid var(--rule); backdrop-filter: blur(6px); }
nav.bar .in { max-width: 1180px; margin: 0 auto; padding: 8px 24px; display: flex; gap: 6px 14px; flex-wrap: wrap; align-items: center; }
nav.bar a { font: 10px/1.6 var(--display); text-decoration: none; color: var(--ink); padding: 6px 4px; }
nav.bar a:hover, nav.bar a:focus-visible { color: var(--gold); }
nav.bar .grow { flex: 1; }
button { font: 10px/1.4 var(--display); background: var(--gold); color: #1a1408; border: 0; padding: 9px 12px; cursor: pointer; border-radius: 2px; }
button.ghost { background: transparent; color: var(--dim); border: 1px solid var(--rule); }
button:focus-visible, a:focus-visible, .tx:focus-visible, textarea:focus-visible, summary:focus-visible { outline: 2px solid var(--note); outline-offset: 2px; }
#count { font: 10px/1.4 var(--display); color: var(--dim); }
#count.some { color: var(--note); }
main { max-width: 1180px; margin: 0 auto; padding: 0 24px 80px; }
section { padding-top: 34px; }
h2 { font: 16px/1.5 var(--display); color: var(--gold); margin: 0 0 8px; border-bottom: 2px solid var(--rule); padding-bottom: 10px; text-wrap: balance; }
h3 { font: 12px/1.6 var(--display); margin: 26px 0 10px; text-wrap: balance; }
h4 { font: 700 15px/1.4 var(--body); margin: 16px 0 6px; color: var(--ink); }
.lead { color: var(--dim); max-width: 75ch; margin: 0 0 14px; }
.muted { color: var(--dim); font: 400 13px var(--body); margin-left: 8px; }
.how { margin: 4px 0 8px; color: var(--dim); max-width: 80ch; }
.how b { color: var(--ink); }
.floors { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 10px; }
.floor { background: var(--panel); border: 1px solid var(--rule); border-top: 3px solid var(--gold); padding: 12px; min-width: 0; }
.fno { font: 12px var(--display); color: var(--gold); }
.champ { font: 22px/1.1 var(--game); margin: 6px 0; }
.floor ul { margin: 0 0 8px; padding-left: 18px; font-size: 14px; }
.sub { font: 8px var(--display); color: var(--dim); margin: 10px 0 4px; }
.mini { font-size: 13px; color: var(--dim); }
.scroll { overflow-x: auto; }
table.paths { border-collapse: collapse; width: 100%; min-width: 640px; font-size: 14px; }
table.paths th { text-align: left; font: 8px var(--display); color: var(--dim); padding: 8px; border-bottom: 1px solid var(--rule); }
table.paths td { padding: 9px 8px; border-bottom: 1px solid var(--rule); vertical-align: top; }
.dot { display: inline-block; width: 10px; height: 10px; margin-right: 8px; background: var(--gold); }
.c-burrow { background: #ff8a1f; } .c-old_stone { background: #a7a39b; } .c-crew { background: #e0524e; } .c-coil { background: #6bd36b; } .c-hoard { background: #ffe03a; } .c-wick { background: #8fe8d8; } .c-mystery { background: #d9a0ff; }
.cards { display: grid; grid-template-columns: repeat(auto-fill, minmax(330px, 1fr)); gap: 14px; }
.card { background: var(--panel); border: 1px solid var(--rule); min-width: 0; }
.card.wide { display: grid; grid-template-columns: minmax(0, 380px) minmax(0, 1fr); margin-bottom: 14px; }
.card.wide > .cardbody:first-child { grid-column: 1 / -1; }
.cardbody { padding: 14px 16px; min-width: 0; }
.cardbody h3 { margin-top: 0; }
figure { margin: 0; }
figure img { display: block; width: 100%; max-width: 100%; height: auto; image-rendering: auto; background: #000; }
figcaption { font-size: 12px; color: var(--dim); padding: 4px 8px 8px; }
.block { background: var(--panel); border: 1px solid var(--rule); padding: 8px 14px; margin: 8px 0; }
details.block > summary { cursor: pointer; font: 700 14px var(--body); padding: 4px 0; color: var(--ink); }
.ln { display: grid; grid-template-columns: 170px minmax(0, 1fr); gap: 4px 12px; padding: 5px 0; border-top: 1px dashed #2a2d3b; align-items: baseline; }
.ln:first-child, summary + .ln, h3 + .ln, p + .ln { border-top: 0; }
.when { font-size: 12px; color: var(--dim); text-transform: lowercase; }
.body { min-width: 0; }
.tx, .fixed { font: 21px/1.25 var(--game); color: var(--ink); white-space: pre-wrap; overflow-wrap: anywhere; }
.tx { display: inline; padding: 1px 4px; margin-left: -4px; border-bottom: 1px dotted #555a70; cursor: text; }
.tx:hover { background: #2a2e40; }
.tx.changed { background: #16332f; color: var(--note); border-bottom-color: var(--note); }
.src { display: block; font: 11px/1.4 ui-monospace, Menlo, monospace; color: #6d7188; overflow-wrap: anywhere; }
.lnote { display: block; font-size: 12px; color: var(--dim); }
.pill { display: inline-block; font: 7px/1 var(--display); padding: 4px 5px; margin: 0 6px; vertical-align: middle; border-radius: 2px; color: #14151c; background: var(--dim); }
.pill.stand, .k-writing { background: var(--warn); } .k-missing { background: var(--bad); } .k-unused { background: #b9a4ff; } .k-check { background: var(--note); }
.clan { border-left: 4px solid var(--clan); padding: 4px 0 4px 18px; margin: 30px 0; }
.clan > h3 { color: var(--clan); font-size: 14px; }
.swatch { display: inline-block; width: 12px; height: 12px; background: var(--clan); margin-right: 10px; }
.step { display: grid; grid-template-columns: 34px minmax(0, 1fr); gap: 10px; margin: 14px 0; }
.stepno { font: 12px var(--display); color: #14151c; background: var(--clan); width: 28px; height: 28px; display: grid; place-items: center; }
.step h4 { margin-top: 3px; }
.quest { background: var(--panel); border: 1px solid var(--rule); padding: 10px 14px; margin: 8px 0; }
.qhead { display: flex; gap: 12px; flex-wrap: wrap; align-items: baseline; }
.qwho { font: 24px/1 var(--game); color: var(--clan); }
.qlabel { font: 9px var(--display); color: var(--dim); }
.pics { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 10px; margin-top: 10px; }
.pics figure { background: var(--panel); border: 1px solid var(--rule); }
.walls { display: grid; grid-template-columns: repeat(3, minmax(0, 1fr)); gap: 12px; }
.wall { background: var(--panel); border: 1px solid var(--rule); border-top: 3px solid var(--rule); padding: 0 12px 10px; min-width: 0; }
.wall figure { margin: 0 -12px 8px; }
.wall .ln { grid-template-columns: 44px minmax(0, 1fr); }
.ending .ln { grid-template-columns: 1fr; }
.t-warm { border-top-color: #ffd27a; } .t-wary { border-top-color: #e8e2d0; } .t-cold { border-top-color: #8fa3b8; }
.tone { font: 8px var(--display); color: var(--dim); margin-bottom: 4px; }
.recs { display: grid; grid-template-columns: repeat(auto-fill, minmax(340px, 1fr)); gap: 12px; }
.rec { background: var(--panel); border: 1px solid var(--rule); padding: 10px 14px; min-width: 0; }
.rec .ln { grid-template-columns: 44px minmax(0, 1fr); }
.rechead { font: 8px/1.6 var(--display); color: var(--dim); }
.gap { background: var(--panel-2); border: 1px solid var(--rule); border-left: 4px solid var(--dim); padding: 10px 14px; margin: 8px 0; }
.gap.missing { border-left-color: var(--bad); } .gap.unused { border-left-color: #b9a4ff; } .gap.writing { border-left-color: var(--warn); } .gap.check { border-left-color: var(--note); }
.gaphead .pill { margin-left: 0; }
.gap p { margin: 6px 0 8px; max-width: 85ch; }
.want { display: grid; gap: 4px; }
.want span { font-size: 12px; color: var(--dim); }
textarea { width: 100%; background: #10111a; color: var(--ink); border: 1px solid var(--rule); padding: 8px; font: 15px/1.4 var(--body); resize: vertical; }
textarea.filled { border-color: var(--note); }
.todo { list-style: none; padding: 0; margin: 0; display: grid; gap: 6px; }
.todo .pill { margin-left: 0; margin-right: 10px; min-width: 62px; text-align: center; }
#out { position: fixed; inset: auto 16px 16px 16px; max-width: 760px; margin: 0 auto; background: #0b0c12; border: 1px solid var(--note); padding: 12px; display: none; z-index: 9; }
#out.show { display: block; }
#out textarea { height: 220px; font: 12px/1.4 ui-monospace, Menlo, monospace; }
#out .row { display: flex; gap: 8px; justify-content: space-between; align-items: center; margin-bottom: 8px; font-size: 13px; color: var(--dim); }
@media (max-width: 860px) {
  .floors { grid-template-columns: 1fr 1fr; } .walls { grid-template-columns: 1fr; } .card.wide { grid-template-columns: 1fr; }
  .ln { grid-template-columns: 1fr; } .cards { grid-template-columns: 1fr; } .recs { grid-template-columns: 1fr; }
}
@media (prefers-reduced-motion: reduce) { html { scroll-behavior: auto; } }
</style>
</head>
<body>
<header class="top">
<h1>DONJON: PATHS AND WRITING</h1>
<p>Every path you can play, with its pictures and every line the game says on it. Click any line and type over it to change the writing. When you're done, press COPY MY CHANGES and paste the list to Claude: it puts them in the game. Built from the game's files on __DATE__.</p>
</header>
<nav class="bar" aria-label="Sections"><div class="in">
<a href="#overview">RUN</a><a href="#endings">ENDINGS</a><a href="#clans">CLANS</a><a href="#story">STORY</a><a href="#walls">WALLS</a><a href="#records">RECORDS</a><a href="#encounters">MONSTERS</a><a href="#missing">MISSING</a>
<span class="grow"></span><span id="count">0 CHANGES</span><button id="copy" type="button">COPY MY CHANGES</button><button id="reset" class="ghost" type="button">UNDO ALL</button>
</div></nav>
<main>
__BODY__
</main>
<div id="out" role="dialog" aria-label="Your changes"><div class="row"><span id="outmsg">Copied. Paste this to Claude.</span><button id="close" class="ghost" type="button">CLOSE</button></div><textarea id="outtext" readonly aria-label="Your changes as text"></textarea></div>
<script>
(function () {
  var KEY = "donjon-paths-edits-v1";
  var saved = {};
  try { saved = JSON.parse(localStorage.getItem(KEY) || "{}"); } catch (e) { saved = {}; }
  var lines = Array.prototype.slice.call(document.querySelectorAll(".tx"));
  var wants = Array.prototype.slice.call(document.querySelectorAll("textarea[data-gap]"));
  function store() { try { localStorage.setItem(KEY, JSON.stringify(saved)); } catch (e) {} }
  function mark(el) {
    var changed = el.textContent !== el.dataset.orig;
    el.classList.toggle("changed", changed);
    return changed;
  }
  function count() {
    var n = lines.filter(function (el) { return el.classList.contains("changed"); }).length;
    var seen = {};
    lines.forEach(function (el) { if (el.classList.contains("changed")) seen[el.dataset.src] = 1; });
    n = Object.keys(seen).length + wants.filter(function (t) { return t.value.trim() !== ""; }).length;
    var c = document.getElementById("count");
    c.textContent = n + (n === 1 ? " CHANGE" : " CHANGES");
    c.classList.toggle("some", n > 0);
  }
  lines.forEach(function (el) {
    var src = el.dataset.src;
    if (saved.lines && saved.lines[src] !== undefined && saved.lines[src].orig === el.dataset.orig) el.textContent = saved.lines[src].now;
    mark(el);
    el.addEventListener("input", function () {
      // The same line can be shown twice on the page: keep every copy the same.
      lines.forEach(function (other) { if (other !== el && other.dataset.src === src) { other.textContent = el.textContent; mark(other); } });
      saved.lines = saved.lines || {};
      if (mark(el)) saved.lines[src] = { orig: el.dataset.orig, now: el.textContent }; else delete saved.lines[src];
      store(); count();
    });
    el.addEventListener("keydown", function (e) { if (e.key === "Enter") { e.preventDefault(); el.blur(); } });
  });
  wants.forEach(function (t) {
    if (saved.wants && saved.wants[t.dataset.gap]) t.value = saved.wants[t.dataset.gap];
    t.classList.toggle("filled", t.value.trim() !== "");
    t.addEventListener("input", function () {
      saved.wants = saved.wants || {};
      if (t.value.trim() !== "") saved.wants[t.dataset.gap] = t.value; else delete saved.wants[t.dataset.gap];
      t.classList.toggle("filled", t.value.trim() !== "");
      store(); count();
    });
  });
  count();
  function report() {
    var parts = [], seen = {};
    lines.forEach(function (el) {
      if (!el.classList.contains("changed") || seen[el.dataset.src]) return;
      seen[el.dataset.src] = 1;
      parts.push(el.dataset.src + "\\n  OLD: " + el.dataset.orig + "\\n  NEW: " + el.textContent);
    });
    var text = "";
    if (parts.length) text += "CHANGE THESE LINES IN THE GAME (" + parts.length + ")\\n\\n" + parts.join("\\n\\n") + "\\n\\n";
    var ideas = wants.filter(function (t) { return t.value.trim() !== ""; }).map(function (t) { return "[" + t.dataset.gap + "] " + t.dataset.title + "\\n  I WANT: " + t.value.trim(); });
    if (ideas.length) text += "WHAT I WANT FOR THE MISSING PARTS (" + ideas.length + ")\\n\\n" + ideas.join("\\n\\n") + "\\n";
    return text || "No changes yet. Click a line and type over it, or fill in a 'What I want here' box.";
  }
  document.getElementById("copy").addEventListener("click", function () {
    var text = report();
    var box = document.getElementById("out"), msg = document.getElementById("outmsg");
    document.getElementById("outtext").value = text;
    box.classList.add("show");
    msg.textContent = "Select the text below and copy it, then paste it to Claude.";
    try { navigator.clipboard.writeText(text).then(function () { msg.textContent = "Copied. Paste this to Claude."; }, function () {}); } catch (e) {}
  });
  document.getElementById("close").addEventListener("click", function () { document.getElementById("out").classList.remove("show"); });
  var armed = false;
  document.getElementById("reset").addEventListener("click", function () {
    var b = this;
    if (!armed) { armed = true; b.textContent = "SURE? CLICK AGAIN"; setTimeout(function () { armed = false; b.textContent = "UNDO ALL"; }, 3000); return; }
    armed = false; b.textContent = "UNDO ALL";
    lines.forEach(function (el) { el.textContent = el.dataset.orig; mark(el); });
    wants.forEach(function (t) { t.value = ""; t.classList.remove("filled"); });
    saved = {}; store(); count();
  });
})();
</script>
</body>
</html>
"""


# What each path still lacks. `kind`: missing (nothing there), unused (written, but a normal run never shows it),
# writing (there, but the wording needs work), check (a decision to make). Ids start with the path they belong to.
MISSING = [
    {"id": "end-clans", "kind": "missing", "title": "The clan paths don't lead to an ending",
     "text": "The ending is picked only from how many monsters you spared and killed. Doing all of a clan's requests and meeting its lord changes nothing at the Last Door. A run where the Burrow loves you and a run where you never spoke to it get the same ending."},
    {"id": "end-door", "kind": "missing", "title": "Nothing says what is behind the Last Door",
     "text": "With a friend the door opens and the game goes straight to the route card. There is no line or picture about going through it, and nothing about who is in the walls."},
    {"id": "end-short", "kind": "missing", "title": "Every ending is 1 line",
     "text": "Each ending is a picture, 1 sentence and the run's numbers. Wick, the friends who came with you, the friend left at the gate and the lords you met are not mentioned (only a friend left at the chain or a cooked friend adds a line)."},
    {"id": "end-tangled", "kind": "check", "title": "Tangled covers almost every run",
     "text": "1 kill and 20 spared is TANGLED. 20 kills and 1 spared is also TANGLED. Most players will get this one, so it may need to split (mostly kind, mostly cruel) or have more than 1 text."},
    {"id": "clan-after", "kind": "missing", "title": "A clan path stops after the lord talks",
     "text": "The lord says 3 lines, pays 8 gold and 6 health, and after that only says it has said its piece. There is no choice to make in the hall, no second visit, and nothing later in the run that remembers you were there."},
    {"id": "clan-burrow", "kind": "missing", "title": "Mother Gloop tells you to ask Wick, but you can't",
     "text": "Her last line is \"She is sorry about something. Ask her gently.\" Wick has no lines for this, so there is nothing to ask. It needs a Wick moment after this hall, or a different last line."},
    {"id": "clan-old_stone", "kind": "check", "title": "Bedrock says who is in the walls",
     "text": "His third line (\"the walls are thieves... soft ones, who came alone\") is the answer to the mystery, said plainly. Decide if he should say that much. PEBBLE's request also makes you cook a slime friend, which makes the Burrow FURIOUS. Check that is the trade you want."},
    {"id": "clan-crew", "kind": "missing", "title": "The Crew has 4 requests, the others have 5",
     "text": "It needs 1 more request to match. Also MAGPIE and GRAVEL both ask for 5 kills (snakes, bandits), so 2 of the 19 requests are the same kind."},
    {"id": "clan-coil", "kind": "missing", "title": "The Coiled One's hint about Vexalith is never used",
     "text": "It says \"The Door wants two. He never had a second. Remember that when you meet him.\" When you meet Vexalith there is nothing you can do or say with that."},
    {"id": "clan-hoard", "kind": "missing", "title": "The Hoard has no path",
     "text": "No dragon asks for anything, there is no hall and no lord. The Burrow's requests are all about dragons, and the Hoard hates the Crew, but none of that can be played from the Hoard's side."},
    {"id": "lords-unused", "kind": "unused", "title": "The lords' favour lines are not in a normal run",
     "text": "Each lord has ask, wait, ready and thanks lines for a favour, plus lines for swearing to you (\"SWEARS TO YOU\") and for forgiving you. Since the clan requests went in, a lord only stands in its hall and says its 3 story lines, so these lines only show in the TEST ROOM."},
    {"id": "wick-lines", "kind": "missing", "title": "Wick has no story lines",
     "text": "She has 7 short reactions and 6 tutorial tips. What she is sorry about is only hinted at on the walls (\"A SMALLER HAND\") and in a journal record. She never talks about it, and she says nothing at the gate, at Vexalith or at the Last Door."},
    {"id": "champs-short", "kind": "missing", "title": "The first 4 champions have 1 line each and no picture",
     "text": "EMBERLING, CINDERA, ASHKA and SCORIA each get 1 sentence in the log when you arrive on their floor. They say nothing themselves, and beating or sparing them only shows \"IS OUT OF YOUR WAY\"."},
    {"id": "vex-short", "kind": "missing", "title": "Vexalith has 1 line",
     "text": "He built the dungeon and the door, and he gets 1 sentence under his picture when the fight starts. Nothing changes if you kill him, spare him or win him over, and he has no words of his own about the door for two."},
    {"id": "vex-name", "kind": "check", "title": "A normal dragon can be called Vexalith",
     "text": "\"Vexalith\" is first in the list of names for ordinary dragons (data/species.json), so a dragon on an earlier floor can turn up with the final boss's name."},
    {"id": "records-voice", "kind": "writing", "title": "The journal records and replies sound different from the rest of the game",
     "text": "The 10 records and the replies to them are written in a stiff, formal voice (\"It cannot prove who returned.\"). Every kind of monster gives the same replies, so a slime that normally says \"...bloop?\" answers \"I have not seen enough to swear what that means. Keep the record.\""},
    {"id": "talk-voice", "kind": "writing", "title": "The mid-fight talk moments are out of character",
     "text": "When a monster stops the fight to talk (data/social.json), it speaks in full polite sentences. The slime says \"Everyone leaves. Will you stay a little? Please do not hurt me.\" and the rock says \"Stillness. One quiet breath together, or are you going to strike while I rest?\" These don't match how the same monsters talk everywhere else."},
]


def plain_text(body):
    """Every line of the page as plain numbered text: the file to rewrite in, and the map that says where each number lives."""
    import re
    out, table, seen, heads, last_when = [], {}, set(), {}, None
    token = re.compile(
        r'<(h[234])[^>]*>(.*?)</\1>'
        r'|<div class="ln"><span class="when">([^<]*)</span><span class="body"><span class="tx"[^>]*?data-src="([^"]*)" data-orig="([^"]*)">'
        r'.*?</span>(<span class="pill stand">)?', re.S)
    for m in token.finditer(body):
        if m.group(1):
            level = int(m.group(1)[1])
            heads = {k: v for k, v in heads.items() if k < level}
            heads[level] = html.unescape(re.sub(r"<[^>]+>", "", m.group(2))).strip()
            continue
        src, text = html.unescape(m.group(4)), html.unescape(m.group(5))
        if src in seen:
            continue
        seen.add(src)
        for level in sorted(heads):
            mark = {2: "=" * 60, 3: "-" * 60}.get(level)
            if out and out[-1] == "":
                out.pop()
            out += ["", mark, heads[level].upper(), mark, ""] if mark else ["", heads[level] + ":"]
            last_when = None
        heads = {}
        when = html.unescape(m.group(3)).strip()
        if m.group(6):
            when = (when + " " if when else "") + "(stand-in I wrote, needs your writing)"
        if when and when != last_when:
            out.append("    " + when)
        last_when = when or last_when
        n = len(table) + 1
        table[str(n)] = {"src": src, "text": text}
        out.append("[%d] %s" % (n, text.replace("\n", " ")))
    head = [
        "DONJON: ALL THE GAME'S TEXT",
        "",
        "Rewrite any line right here and save the file. Keep the [number] at the start of the line.",
        "Indented lines say who talks or when. They aren't in the game.",
        "%s and %d get filled in by the game with a name or a number. Keep them in the line.",
        "When you're done, tell Claude and the changed lines go into the game.",
    ]
    return "\n".join(head + out) + "\n", table


def main():
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--out", default=str(ROOT / "exports" / "paths"))
    ap.add_argument("--story", default="")
    ap.add_argument("--clans", default="")
    ap.add_argument("--date", default="")
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    shots = Shots(out, Path(args.story) if args.story else None, Path(args.clans) if args.clans else None)
    floors, envoys, clans, lords, lore = data("floors"), data("envoys"), data("clans"), data("lords"), data("lore")
    clues = data("investigation")["clues"]
    endings, door = endings_from_code()
    replies, familiar, door_line = record_replies()
    body = "".join([
        section_overview(floors, envoys, lore, clues, endings, shots),
        section_endings(endings, door, floors, data("survival"), data("legacy"), door_line, shots),
        section_clans(envoys, clans, lords, floors, shots),
        section_story(floors, data("friends"), data("coach"), lore, clues, door, replies, familiar, shots),
        section_encounters(data("species"), data("encounter"), data("social"), data("kinds"), clans, data("warmth"), data("npcs")),
        section_missing(),
    ])
    import datetime
    stamp = args.date or datetime.date.today().strftime("%-d %b %Y")
    (out / "index.html").write_text(PAGE.replace("__DATE__", stamp).replace("__BODY__", body))
    text, table = plain_text(body)
    (out / "game-text.txt").write_text(text)
    (out / "game-text.map.json").write_text(json.dumps(table, indent=1, ensure_ascii=False))
    print("paths_page: %s/index.html, %d lines of the game, %d pictures, %d notes on what is missing" % (out, body.count('class="tx"'), len(list((out / "img").glob("*.jpg"))), len(MISSING)))


if __name__ == "__main__":
    main()

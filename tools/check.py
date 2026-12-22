#!/usr/bin/env python3
"""Static checks for PokeWatch. No simulator needed; runs in a few seconds.

Usage: tools/check.py            (from anywhere; exits 1 if a check fails)

Each check guards against a bug that shipped once:
  fonts      every string we draw has a glyph in its font (1.5.2 "é",
             1.6.0 font filter dropping "!" and ".")
  months     month names in other watch languages ("Août" in French);
             names confirmed in the simulator fail, CLDR guesses only warn
  sprites    colors that snap to the wrong palette entry: near-black
             outlines turning grey, reds turning pink (1.6.0 Charizard)
  layouts    text box lines and HUD names fit on every screen size
  placement  opponent sprites stay on screen and off the time, date,
             steps, their name/level/HP and the player's name
  pokeballs  the same for both pokeballs, under every opponent
  levels     opponent levels agree with their evolution levels
  devices    every product in manifest.xml has a layout for its screen
  pokedex    data/pokedex.xml, source/Pokedex.mc and the settings agree
  version    manifest.xml and the AppVersion property agree

Sprite and font checks read ../resources (not versioned); they are skipped
when it is missing.
"""
import json
import math
import os
import re
import struct
import sys
import zlib
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
SDK_DEVICES = Path.home() / "Library/Application Support/Garmin/ConnectIQ/Devices"

failures = []
warnings = []


def fail(check, msg):
    failures.append(f"[{check}] {msg}")


def warn(check, msg):
    warnings.append(f"[{check}] {msg}")


# ---------------------------------------------------------------- inputs

def strip_comments(xml_text):
    return re.sub(r"<!--.*?-->", "", xml_text, flags=re.S)


def load_xml(path):
    return ET.fromstring(strip_comments(path.read_text(encoding="utf-8")))


def resource_path(ref):
    """Resource filenames in data/*.xml are relative to data/."""
    return (DATA / ref).resolve()


def parse_fnt(path):
    """BMFont text format -> ({codepoint: (xadvance, xoffset, width, yoffset, height)}, lineHeight)."""
    glyphs, line_height = {}, 0
    for line in path.read_text(encoding="utf-8").splitlines():
        if line.startswith("common "):
            line_height = int(re.search(r"lineHeight=(\d+)", line).group(1))
        elif line.startswith("char "):
            cid = int(re.search(r"\bid=(\d+)", line).group(1))
            num = lambda k: int(re.search(r"\b%s=(-?\d+)" % k, line).group(1))
            glyphs[cid] = (num("xadvance"), num("xoffset"), num("width"), num("yoffset"), num("height"))
    return glyphs, line_height


class Font:
    def __init__(self, fid, path, filt):
        self.id = fid
        self.path = path
        glyphs, self.line_height = parse_fnt(path)
        self.missing_from_file = set()
        if filt is not None:
            self.missing_from_file = {c for c in filt if ord(c) not in glyphs}
            glyphs = {k: v for k, v in glyphs.items() if chr(k) in filt}
        self.glyphs = glyphs

    def missing(self, text):
        return sorted({c for c in text if ord(c) not in self.glyphs})

    def width(self, text):
        """Pen advance of the whole string (what TEXT_JUSTIFY_CENTER centers)."""
        return sum(self.glyphs.get(ord(c), (0,) * 5)[0] for c in text)

    def boxes(self, text):
        """Inked rectangle (x0, y0, x1, y1) of each glyph, relative to the pen start and text top."""
        pen, out = 0, []
        for c in text:
            adv, xo, w, yo, h = self.glyphs.get(ord(c), (0,) * 5)
            if w > 1 and h > 1:  # skip the space's 1-px placeholder
                out.append((pen + xo, yo, pen + xo + w - 1, yo + h - 1))
            pen += adv
        return out


def load_fonts():
    fonts = {}
    for f in load_xml(DATA / "fonts.xml"):
        fonts[f.get("id")] = Font(f.get("id"), resource_path(f.get("filename")), f.get("filter"))
    return fonts


def load_layouts():
    """source-layout/<shape>-<size>/Layout.mc -> {name: dict}."""
    layouts = {}
    for mc in sorted((ROOT / "source-layout").glob("*/Layout.mc")):
        name = mc.parent.name
        shape, size = name.split("-")
        values = {"name": name, "shape": shape, "W": int(size), "H": int(size)}
        for key, val in re.findall(r"const\s+(\w+)\s*=\s*([^;]+);", mc.read_text()):
            val = val.strip()
            values[key] = val == "true" if val in ("true", "false") else int(val)
        layouts[name] = values
    return layouts


def load_pokedex_raw():
    return {item.get("id"): json.loads(item.text) for item in load_xml(DATA / "pokedex.xml")}


def load_pokedex():
    """data/pokedex.xml entries, with each opponent's level from source/Pokedex.mc
    put back in: opponents become [name, level, dx, dy] like players' [name, attack, dx, dy]."""
    entries = load_pokedex_raw()
    _, _, levels = pokedex_lists()
    for js, lvl in levels.items():
        e = entries.get(js)
        if isinstance(e, list) and len(e) == 3:
            entries[js] = [e[0], lvl, e[1], e[2]]
    return entries


def pokedex_lists():
    """Resource ids listed in source/Pokedex.mc, per function."""
    src = (ROOT / "source" / "Pokedex.mc").read_text()

    def body(fn):
        m = re.search(r"function\s+%s\s*\(\)\s*\{(.*?)\n    \}" % fn, src, re.S)
        return m.group(1) if m else ""

    def rows(fn):
        b = re.sub(r"//[^\n]*", "", body(fn))
        return re.findall(r"Rez\.Drawables\.(\w+)\s*,\s*Rez\.JsonData\.(\w+)(?:\s*,\s*(\d+))?", b)

    opp = rows("opponents")
    levels = {js: int(l) for _, js, l in opp if l}
    return [(b, j) for b, j, _ in opp], [(b, j) for b, j, _ in rows("players")], levels


# ---------------------------------------------------------------- PNG

def read_png(path):
    """Minimal PNG decoder -> (width, height, [(r, g, b, a), ...])."""
    raw = path.read_bytes()
    if raw[:8] != b"\x89PNG\r\n\x1a\n":
        raise ValueError("not a PNG")
    pos, idat, plte, trns = 8, b"", None, None
    while pos < len(raw):
        length, ctype = struct.unpack(">I4s", raw[pos:pos + 8])
        chunk = raw[pos + 8:pos + 8 + length]
        pos += 12 + length
        if ctype == b"IHDR":
            w, h, depth, color, _, _, interlace = struct.unpack(">IIBBBBB", chunk)
        elif ctype == b"PLTE":
            plte = [tuple(chunk[i:i + 3]) for i in range(0, len(chunk), 3)]
        elif ctype == b"tRNS":
            trns = chunk
        elif ctype == b"IDAT":
            idat += chunk
    if interlace:
        raise ValueError("interlaced PNG not supported")
    channels = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[color]
    if depth == 16:
        raise ValueError("16-bit PNG not supported")
    bpp = max(1, channels * depth // 8)
    stride = (w * channels * depth + 7) // 8
    data = zlib.decompress(idat)
    rows, prev = [], bytearray(stride)
    for y in range(h):
        ftype = data[y * (stride + 1)]
        line = bytearray(data[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for i in range(stride):
            a = line[i - bpp] if i >= bpp else 0
            b = prev[i]
            c = prev[i - bpp] if i >= bpp else 0
            if ftype == 1:
                line[i] = (line[i] + a) & 255
            elif ftype == 2:
                line[i] = (line[i] + b) & 255
            elif ftype == 3:
                line[i] = (line[i] + (a + b) // 2) & 255
            elif ftype == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                line[i] = (line[i] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        rows.append(line)
        prev = line

    def samples(line):
        if depth == 8:
            return list(line)
        per = 8 // depth
        out = []
        for byte in line:
            for k in range(per):
                out.append((byte >> (8 - depth * (k + 1))) & ((1 << depth) - 1))
        return out[:w * channels]

    pixels = []
    for line in rows:
        s = samples(line)
        for x in range(w):
            if color == 6:
                pixels.append(tuple(s[x * 4:x * 4 + 4]))
            elif color == 2:
                r, g, b = s[x * 3:x * 3 + 3]
                pixels.append((r, g, b, 255))
            elif color == 3:
                r, g, b = plte[s[x]]
                a = trns[s[x]] if trns and s[x] < len(trns) else 255
                pixels.append((r, g, b, a))
            elif color == 0:
                v = s[x] * 255 // ((1 << depth) - 1)
                pixels.append((v, v, v, 255))
            elif color == 4:
                pixels.append((s[x * 2], s[x * 2], s[x * 2], s[x * 2 + 1]))
    return w, h, pixels


# ---------------------------------------------------------------- checks

def check_version():
    manifest = (ROOT / "manifest.xml").read_text()
    m = re.search(r'<iq:application[^>]*\bversion="([^"]+)"', manifest)
    prop = re.search(r'id="AppVersion"[^>]*>([^<]+)<', (DATA / "properties.xml").read_text())
    if not m or not prop:
        fail("version", "could not read the version from manifest.xml or data/properties.xml")
    elif m.group(1) != prop.group(1):
        fail("version", f"manifest.xml says {m.group(1)}, AppVersion property says {prop.group(1)}")


def check_pokedex(entries):
    opponents, players, levels = pokedex_lists()
    raw = load_pokedex_raw()
    drawables = {b.get("id") for b in load_xml(DATA / "drawables.xml")}

    for bmp, js in opponents + players:
        if bmp not in drawables:
            fail("pokedex", f"Pokedex.mc uses Rez.Drawables.{bmp}, missing from data/drawables.xml")
        if js not in entries:
            fail("pokedex", f"Pokedex.mc uses Rez.JsonData.{js}, missing from data/pokedex.xml")

    listed = {js for _, js in opponents + players}
    for js in entries:
        if js not in listed:
            fail("pokedex", f"data/pokedex.xml entry '{js}' is not listed in source/Pokedex.mc")

    def shape(js, n, what):
        e = raw.get(js)
        if e is not None and not (isinstance(e, list) and len(e) == n and isinstance(e[0], str)
                                  and all(isinstance(v, int) for v in e[1:])):
            fail("pokedex", f"'{js}' must be {what}, got {e}")
    for _, js in opponents:
        shape(js, 3, "[name, dx, dy]")
    for _, js in players:
        shape(js, 4, "[name, attack, dx, dy]")
    for _, js in players:
        e = entries.get(js)
        if e and isinstance(e[1], int) and not 0 <= e[1] <= 3:
            fail("pokedex", f"'{js}' has attack {e[1]}, expected 0-3")

    # Opponent rows: [bitmap, data, level], by increasing level, Missingno last.
    # A player at level L (4-100) picks among the CHOICES rows nearest L.
    src = (ROOT / "source" / "Pokedex.mc").read_text()
    missing = [js for _, js in opponents if js not in levels]
    if missing:
        fail("pokedex", f"opponents() rows without a level: {missing}")
    order = [levels.get(js, 0) for _, js in opponents]
    if order != sorted(order):
        bad = next(i for i in range(1, len(order)) if order[i] < order[i - 1])
        fail("pokedex", f"opponents() must go by increasing level: {opponents[bad][1]} (L{order[bad]}) "
                        f"comes after L{order[bad - 1]}")
    if not opponents or opponents[-1][1] != "missingno":
        fail("pokedex", "Missingno must be the last opponents() row (Pokedex.missingnoIndex)")
    elif levels.get("missingno") != 99 or any(l >= 99 for js, l in levels.items() if js != "missingno"):
        fail("pokedex", "Missingno must be L99, above every other opponent")
    m = re.search(r"const CHOICES = (\d+);", src)
    choices = int(m.group(1)) if m else 0
    if choices < 4:
        fail("pokedex", f"CHOICES is {choices}: a player must always have at least 4 opponents to meet")
    elif len(opponents) - 1 < choices:
        fail("pokedex", f"only {len(opponents) - 1} opponents for CHOICES = {choices}")

    settings = load_xml(DATA / "settings.xml")
    values = []
    for s in settings:
        if s.get("propertyKey") == "@Properties.YourPokemon":
            values = [int(e.get("value")) for e in s.iter("listEntry")]
    if values != list(range(len(players))):
        fail("pokedex", f"YourPokemon setting values {values} do not match the {len(players)} players in Pokedex.mc")


def opponent_names(entries):
    opponents, _, _ = pokedex_lists()
    return [entries[js][0] for _, js in opponents if js in entries]


def player_names(entries):
    _, players, _ = pokedex_lists()
    return [entries[js][0] for _, js in players if js in entries]


ATTACKS = ["Thunder", "Bubble", "Ember", "Psywave"]
CUSTOM_NAME_MAX = 8      # settings.xml maxLength
CUSTOM_NAME_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789!."
VIEW_LITERALS = ['"Wild "', '"appeared!"', '"Enemy "', '"fainted!"', '"Victory!"', '" used"',
                 '"HP:"', '":L"']


def box_lines(entries):
    """(first lines, second lines) the text box can show."""
    first = ["Victory!"]
    for n in opponent_names(entries):
        first += ["Wild " + n, "Enemy " + n]
    for n in player_names(entries):
        first.append(n + " used")
    second = ["appeared!", "fainted!"] + [a + "!" for a in ATTACKS]
    return first, second


def check_view_literals():
    """The strings below are copied from PokeWatchView.mc; notice if it changes."""
    src = (ROOT / "source" / "PokeWatchView.mc").read_text()
    for lit in VIEW_LITERALS:
        if lit not in src:
            fail("fonts", f"{lit} no longer appears in PokeWatchView.mc: update the strings in tools/check.py")
    pokedex_src = (ROOT / "source" / "Pokedex.mc").read_text()
    if "[" + ", ".join('"%s"' % a for a in ATTACKS) + "]" not in pokedex_src:
        fail("fonts", "attack names in Pokedex.mc changed: update ATTACKS in tools/check.py")


def check_fonts(fonts, layouts, entries):
    for f in fonts.values():
        if f.missing_from_file:
            fail("fonts", f"{f.id}: filter lists {''.join(sorted(f.missing_from_file))!r}, "
                          f"which {f.path.name} has no glyph for")
        # The resource compiler silently drops characters above 255 (seen with
        # ♀ and ♂, which now live on ª and º).
        high = sorted(chr(c) for c in f.glyphs if c > 255)
        if high:
            fail("fonts", f"{f.path.name} has glyphs above 255, which the compiler drops: {''.join(high)!r}")

    def need(font_id, texts, what):
        font = fonts[font_id]
        for t in texts:
            miss = font.missing(t)
            if miss:
                fail("fonts", f"{font_id} ({font.path.name}) cannot draw {''.join(miss)!r} in {what} {t!r}")

    names = [n.upper() for n in opponent_names(entries) + player_names(entries)]
    need("pokeTime", ["0123456789:"], "the time")
    need("pokeTextTinyBold", ["HP:"], "the HUD")
    need("pokeTextSmall", [":L0123456789", "0123456789"], "levels/steps")
    need("pokeTextSmall", ["Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec"], "the date")
    name_fonts = {"pokeTextMediumSmall" if l["SMALL_FONTS"] else "pokeTextMedium" for l in layouts.values()}
    box_fonts = {"pokeTextBoxSmall" if l["SMALL_FONTS"] else "pokeTextSmall" for l in layouts.values()}
    for fid in sorted(name_fonts):
        need(fid, names, "the name")
    for fid in sorted(box_fonts):
        need(fid, sum(box_lines(entries), []), "the text box line")

    # Custom names (CustomName setting): letters, digits, "!" and "." could
    # all be drawn in 1.5, so they must stay drawable. The HUD shows the name
    # upper-cased; the text box shows it as typed ("<name> used").
    for fid in sorted(name_fonts):
        need(fid, [CUSTOM_NAME_CHARS.upper()], "custom names")
    for fid in sorted(box_fonts):
        need(fid, [CUSTOM_NAME_CHARS], "custom names")


# Month names as the watch formats them for the date line
# (Gregorian.info(..., FORMAT_MEDIUM).month). "simulator" entries were
# printed by the simulator; the others are CLDR abbreviations and may
# differ from Garmin's: confirm in the simulator (Settings > Language).
MONTHS = {
    "French (simulator)": "Jan. Fév. Mar. Avr. Mai Juin Juil. Août Sept. Octobre Nov. Déc.",
    "German (simulator)": "Jan Feb Mrz Apr Mai Jun Jul Aug Sep Okt Nov Dez",
    "Spanish": "ene feb mar abr may jun jul ago sep oct nov dic",
    "Italian": "gen feb mar apr mag giu lug ago set ott nov dic",
    "Portuguese": "jan fev mar abr mai jun jul ago set out nov dez",
    "Dutch": "jan feb mrt apr mei jun jul aug sep okt nov dec",
}


def check_months(fonts):
    font = fonts["pokeTextSmall"]
    for lang, months in MONTHS.items():
        for m in months.split():
            miss = font.missing(m)
            if miss:
                report = fail if "simulator" in lang else warn
                report("months", f"{lang} '{m}': {font.path.name} has no {''.join(miss)!r} (date line)")


def visible_half_width(layout, y, radius=None):
    """Half the width available around the screen's center line at row y."""
    W, H = layout["W"], layout["H"]
    if layout["shape"] != "round":
        return W / 2
    r = W / 2 if radius is None else radius
    dy = abs(y + 0.5 - H / 2)
    return math.sqrt(max(r * r - dy * dy, 0))


# Text box lines that already crossed the box edge, kept as is on purpose
# (the 240 layout is the original v1.5 design). Maximum overflow in pixels
# per layout: the check fails only if a line goes further.
ACCEPTED_TEXT_OVERFLOW = {
    "round-208": 0.5,   # "Enemy Charmander"
    "round-240": 7.8,   # "Enemy Charmander"; "Wild Charmander" 4.6
    "round-260": 1.6,   # "Enemy Charmander"
}


def check_layouts(fonts, layouts, entries):
    ball = 14  # box_ball.png is 14x14
    custom = "W" * CUSTOM_NAME_MAX  # fonts are monospaced: any 8 characters
    for name, L in sorted(layouts.items()):
        W = L["W"]
        box_font = fonts["pokeTextBoxSmall" if L["SMALL_FONTS"] else "pokeTextSmall"]
        name_font = fonts["pokeTextMediumSmall" if L["SMALL_FONTS"] else "pokeTextMedium"]
        lh = box_font.line_height

        # Text box: every glyph of each line, centered, must stay inside the
        # box's inner edge (round: the 1-px inner arc; with a pixel to spare).
        first, second = box_lines(entries)
        first = first + [custom + " used"]
        cx, cy = W / 2, L["H"] / 2
        for dy, lines in ((L["TEXT_DY1"], first), (L["TEXT_DY2"], second)):
            top = L["BOX_Y"] + dy
            for t in lines:
                left = W // 2 - box_font.width(t) // 2
                worst = None
                for x0, y0, x1, y1 in box_font.boxes(t):
                    for x in (x0, x1):
                        for y in (y0, y1):
                            px, py = left + x, top + y
                            if L["ROUND"]:
                                # distance from the arc's center to the pixel's far corner
                                fx = px + (1 if px >= cx else 0)
                                fy = py + 1
                                gap = L["ARC_R2"] - math.hypot(fx - cx, fy - cy)
                            else:
                                inner_l = L["BOX_X"] + ball // 2 + 2
                                inner_b = L["BOX_Y2"] + ball // 2 - 3
                                gap = min(px - inner_l, (W - 1 - inner_l) - px, inner_b - py)
                            worst = gap if worst is None else min(worst, gap)
                limit = -ACCEPTED_TEXT_OVERFLOW[name] if name in ACCEPTED_TEXT_OVERFLOW else 1
                if worst is not None and worst < limit - 0.05:
                    fail("layouts", f"{name}: text box line {t!r} at y={top} "
                                    f"{'touches' if worst >= 0 else 'crosses'} the box edge ({worst:.1f} px)")

        # HUD names must stay on screen
        def hud(x, y, texts, what):
            nlh = name_font.line_height
            for t in texts:
                right = x + name_font.width(t.upper())
                room = min(W / 2 + visible_half_width(L, yy) for yy in range(y, y + nlh))
                if right > room:
                    fail("layouts", f"{name}: {what} {t.upper()!r} ends at x={right}, screen edge at {int(room)}")

        hud(L["OPP_HUD_X"], L["OPP_HUD_Y"], opponent_names(entries), "opponent name")
        hud(L["SELF_HUD_X"], L["SELF_HUD_Y"], player_names(entries) + [custom], "player name")


def check_devices(layouts):
    manifest = (ROOT / "manifest.xml").read_text()
    products = re.findall(r'<iq:product id="([^"]+)"', manifest)
    jungle = (ROOT / "monkey.jungle").read_text()
    qualified = dict(re.findall(r"^([\w-]+)\.sourcePath\s*=\s*source;source-layout/([\w-]+)", jungle, re.M))
    base = re.search(r"^base\.sourcePath\s*=\s*source;source-layout/([\w-]+)", jungle, re.M).group(1)
    if not SDK_DEVICES.is_dir():
        warn("devices", f"no device files at {SDK_DEVICES}; skipped")
        return
    for p in products:
        cfg = SDK_DEVICES / p / "compiler.json"
        if not cfg.exists():
            fail("devices", f"{p}: not in the installed SDK devices (download it in the SDK Manager, or remove it)")
            continue
        info = json.loads(cfg.read_text())
        family = info.get("deviceFamily", "")
        res = info.get("resolution", {})
        layout = layouts.get(qualified.get(family, base))
        shape = family.split("-")[0]
        if layout is None or layout["shape"] != shape or layout["W"] != res.get("width") \
                or layout["H"] != res.get("height"):
            fail("devices", f"{p} ({family}) gets layout {qualified.get(family, base)}: "
                            f"add a layout for its {res.get('width')}x{res.get('height')} {shape} screen")
        if info.get("displayType") == "amoled":
            fail("devices", f"{p}: AMOLED screens are not supported by this face")
        if info.get("bitsPerPixel", 8) < 2:
            fail("devices", f"{p}: monochrome screens are not supported")


def opponent_obstacles(fonts, L, name):
    """Rectangles (x0, y0, x1, y1), inclusive, an opponent sprite must not touch."""
    W = L["W"]
    small = L["SMALL_FONTS"]
    name_font = fonts["pokeTextMediumSmall" if small else "pokeTextMedium"]
    text = fonts["pokeTextSmall"]
    tw = fonts["pokeTime"].width("00:00")
    rects = [
        (W // 2 - tw // 2, L["TIME_Y"], W // 2 + tw // 2, L["TIME_Y"] + fonts["pokeTime"].line_height - 1),
        (W // 2 - 50, L["DATE_Y"], W // 2 + 50, L["DATE_Y"] + text.line_height - 1),      # "Octobre 31"
        (W // 2 - 25, L["STEPS_Y"], W // 2 + 25, L["STEPS_Y"] + text.line_height - 1),    # "99999"
    ]
    x, y = L["OPP_HUD_X"], L["OPP_HUD_Y"]
    rects.append((x, y, x + name_font.width(name.upper()) - 1, y + name_font.line_height - 1))
    rects.append((x + 28, y + 15, x + 28 + text.width(":L100") - 1, y + 15 + text.line_height - 1))
    rects.append((x + 3, y + 30, x + 27 + 78 - 1, y + 37))                                  # HP: and bar
    sx, sy = L["SELF_HUD_X"], L["SELF_HUD_Y"]
    rects.append((sx, sy, sx + name_font.width("W" * CUSTOM_NAME_MAX) - 1, sy + name_font.line_height - 1))
    return rects


def sprite_clash(L, mask, ox, oy, rects):
    """First problem for the opaque pixels `mask` drawn at (ox, oy), or None."""
    W, H = L["W"], L["H"]
    for (x, y) in mask:
        px, py = ox + x, oy + y
        if L["ROUND"]:
            if math.hypot(px + 0.5 - W / 2, py + 0.5 - H / 2) > W / 2 - 1:
                return "goes off screen"
        elif not (0 <= px < W and 0 <= py < H):
            return "goes off screen"
        for i, (x0, y0, x1, y1) in enumerate(rects):
            if x0 - 1 <= px <= x1 + 1 and y0 - 1 <= py <= y1 + 1:
                return ["covers the time", "covers the date", "covers the step count", "covers its name",
                        "covers its level", "covers its HP bar", "covers the player's name"][i]
    return None


def sprite_mask(path):
    w, h, px = read_png(path)
    return [(x, y) for y in range(h) for x in range(w) if px[y * w + x][3] >= 128]


def check_opponent_placement(fonts, layouts, entries):
    opponents, _, _ = pokedex_lists()
    files = {b.get("id"): b.get("filename") for b in load_xml(DATA / "drawables.xml")}
    for bmp, js in opponents:
        if js not in entries or bmp not in files:
            continue
        name, _, dx, dy = entries[js]
        mask = sprite_mask(resource_path(files[bmp]))
        for lname, L in sorted(layouts.items()):
            problem = sprite_clash(L, mask, L["OPP_X"] + dx, L["OPP_Y"] + dy, opponent_obstacles(fonts, L, name))
            if problem:
                fail("placement", f"{lname}: {name} {problem} (offset {dx},{dy} in data/pokedex.xml)")


# Gen 1 evolutions: (from, to, level), by data/pokedex.xml id. Level is None for
# stone and trade evolutions, which are assumed to happen by STONE_BY at the
# latest (stones and trading come mid-game). Opponents evolve as soon as they can.
STONE_BY = 35
EVOLUTIONS = [
    ("bulbasaur", "ivysaur", 16), ("ivysaur", "venusaur", 32), ("charmander", "charmeleon", 16),
    ("charmeleon", "charizard", 36), ("squirtle", "wartortle", 16), ("wartortle", "blastoise", 36),
    ("caterpie", "metapod", 7), ("metapod", "butterfree", 10), ("weedle", "kakuna", 7),
    ("kakuna", "beedrill", 10), ("pidgey", "pidgeotto", 18), ("pidgeotto", "pidgeot", 36),
    ("rattata", "raticate", 20), ("spearow", "fearow", 20), ("ekans", "arbok", 22),
    ("pikachu", "raichu", None), ("sandshrew", "sandslash", 22), ("nidoranF", "nidorina", 16),
    ("nidorina", "nidoqueen", None), ("nidoranM", "nidorino", 16), ("nidorino", "nidoking", None),
    ("clefairy", "clefable", None), ("vulpix", "ninetales", None),
    ("jigglypuff", "wigglytuff", None), ("zubat", "golbat", 22), ("oddish", "gloom", 21),
    ("gloom", "vileplume", None), ("paras", "parasect", 24), ("venonat", "venomoth", 31),
    ("diglett", "dugtrio", 26), ("meowth", "persian", 28), ("psyduck", "golduck", 33),
    ("mankey", "primeape", 28), ("growlithe", "arcanine", None), ("poliwag", "poliwhirl", 25),
    ("poliwhirl", "poliwrath", None), ("abra", "kadabra", 16), ("kadabra", "alakazam", None),
    ("machop", "machoke", 28), ("machoke", "machamp", None), ("bellsprout", "weepinbell", 21),
    ("weepinbell", "victreebel", None), ("tentacool", "tentacruel", 30),
    ("geodude", "graveler", 25), ("graveler", "golem", None), ("ponyta", "rapidash", 40),
    ("slowpoke", "slowbro", 37), ("magnemite", "magneton", 30), ("doduo", "dodrio", 31),
    ("seel", "dewgong", 34), ("grimer", "muk", 38), ("shellder", "cloyster", None),
    ("gastly", "haunter", 25), ("haunter", "gengar", None), ("drowzee", "hypno", 26),
    ("krabby", "kingler", 28), ("voltorb", "electrode", 30), ("exeggcute", "exeggutor", None),
    ("cubone", "marowak", 28), ("koffing", "weezing", 35), ("rhyhorn", "rhydon", 42),
    ("horsea", "seadra", 32), ("goldeen", "seaking", 33), ("staryu", "starmie", None),
    ("magikarp", "gyarados", 20), ("eevee", "vaporeon", None), ("eevee", "jolteon", None),
    ("eevee", "flareon", None), ("omanyte", "omastar", 40), ("kabuto", "kabutops", 40),
    ("dratini", "dragonair", 30), ("dragonair", "dragonite", 55),
]


def check_evolution_levels(entries):
    """No opponent is at or past the level it would evolve at, every evolved
    form is at least its evolution level, and a stone or trade evolution is
    above its pre-evolution, which stays under STONE_BY."""
    for a, b, lvl in EVOLUTIONS:
        if a not in entries or b not in entries:
            fail("levels", f"EVOLUTIONS names {a if a not in entries else b}, which data/pokedex.xml lacks")
            continue
        (na, la), (nb, lb) = entries[a][:2], entries[b][:2]
        if lvl is not None:
            if la >= lvl:
                fail("levels", f"{na} is L{la}, but it evolves into {nb} at L{lvl}")
            if lb < lvl:
                fail("levels", f"{nb} is L{lb}, below the L{lvl} it evolves at")
        else:
            if lb <= la:
                fail("levels", f"{nb} is L{lb}, not above its pre-evolution {na} (L{la})")
            if la >= STONE_BY:
                fail("levels", f"{na} is L{la}, but it would have become {nb} by L{STONE_BY}")


def check_pokeballs(fonts, layouts, entries):
    """The closed and opening pokeballs (drawn as in PokeWatchView.drawPokeBall
    and drawOpeningPokeBall) stay off the HUDs, the time and the screen edge."""
    view = (ROOT / "source" / "PokeWatchView.mc").read_text()
    pokedex = (ROOT / "source" / "Pokedex.mc").read_text()
    const = lambda src, name: int(re.search(rf"const {name} = (\d+);", src).group(1))
    files = {b.get("id"): b.get("filename") for b in load_xml(DATA / "drawables.xml")}
    balls = []
    for bid, ink_const, dx in (("pokeball", "BALL_INK_BOTTOM", 0), ("pokeballOpening", "OPENING_INK_BOTTOM", 10)):
        mask = sprite_mask(resource_path(files[bid]))
        bottom = max(y for _, y in mask)
        if const(view, ink_const) != bottom:
            fail("pokeballs", f"{ink_const} is {const(view, ink_const)} in PokeWatchView.mc, "
                              f"but {bid}'s last ink row is {bottom}")
        balls.append((bid, mask, dx, const(view, ink_const)))
    dx_max, dy_max = const(pokedex, "BALL_DX_MAX"), const(pokedex, "BALL_DY_MAX")
    opponents, _, _ = pokedex_lists()
    for _, js in opponents:
        if js not in entries:
            continue
        name, _, dx, dy = entries[js]
        for lname, L in sorted(layouts.items()):
            bx = L["OPP_X"] + min(max(dx, 0), dx_max)
            by = L["OPP_Y"] + min(max(dy, 0), dy_max) + 35
            rects = opponent_obstacles(fonts, L, name)
            for bid, mask, ox, ink in balls:
                y = min(by, L["SELF_HUD_Y"] - 2 - ink)
                problem = sprite_clash(L, mask, bx + ox, y, rects)
                if problem:
                    fail("pokeballs", f"{lname}: {bid} under {name} {problem}")


# The 64-color palette of the 8-bit MIP watches (Vivoactive 3, fenix 6, ...)
PALETTE_64 = [(r, g, b) for r in (0, 85, 170, 255) for g in (0, 85, 170, 255) for b in (0, 85, 170, 255)]


def nearest(c, palette):
    return min(palette, key=lambda p: (p[0] - c[0]) ** 2 + (p[1] - c[1]) ** 2 + (p[2] - c[2]) ** 2)


def check_sprites():
    for b in load_xml(DATA / "drawables.xml"):
        fn = b.get("filename")
        if not fn or b.get("id") == "LauncherIcon":
            continue
        path = resource_path(fn)
        explicit = [c.text.strip() for c in b.iter("color")]
        palette = [tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) for h in explicit] or PALETTE_64
        try:
            _, _, pixels = read_png(path)
        except (OSError, ValueError, KeyError) as e:
            warn("sprites", f"{path.name}: could not read ({e}); skipped")
            continue
        grey, pink = {}, {}
        for r, g, bl, a in pixels:
            if a < 128:
                continue
            m = nearest((r, g, bl), palette)
            if max(r, g, bl) <= 0x40 and m != (0, 0, 0):
                grey[(r, g, bl, m)] = grey.get((r, g, bl, m), 0) + 1
            # Warm color (red/orange) gaining blue: turns pink or peach
            if r == max(r, g, bl) and r - bl >= 0x80 and bl < 0x40 and m[2] >= 0x55 and m[2] > bl + 0x18:
                pink[(r, g, bl, m)] = pink.get((r, g, bl, m), 0) + 1
        # A color on one or two pixels is anti-aliasing noise, not a visible outline
        grey = {k: n for k, n in grey.items() if n >= 3}
        pink = {k: n for k, n in pink.items() if n >= 3}
        for (r, g, bl, m), n in grey.items():
            fail("sprites", f"{path.name}: near-black #{r:02X}{g:02X}{bl:02X} ({n} px) becomes grey "
                            f"#{m[0]:02X}{m[1]:02X}{m[2]:02X}; give the bitmap an explicit <palette>")
        for (r, g, bl, m), n in pink.items():
            fail("sprites", f"{path.name}: #{r:02X}{g:02X}{bl:02X} ({n} px) becomes washed-out "
                            f"#{m[0]:02X}{m[1]:02X}{m[2]:02X}; give the bitmap an explicit <palette>")


# ---------------------------------------------------------------- main

def main():
    entries = load_pokedex()
    layouts = load_layouts()
    check_version()
    check_pokedex(entries)
    check_view_literals()
    check_devices(layouts)

    if (ROOT / "resources").is_dir():
        fonts = load_fonts()
        check_fonts(fonts, layouts, entries)
        check_months(fonts)
        check_layouts(fonts, layouts, entries)
        check_opponent_placement(fonts, layouts, entries)
        check_pokeballs(fonts, layouts, entries)
        check_evolution_levels(entries)
        check_sprites()
    else:
        warn("resources", "resources/ is missing: font, layout and sprite checks skipped")

    for w in warnings:
        print("warning " + w)
    for f in failures:
        print("FAIL    " + f)
    print(f"{len(failures)} failure(s), {len(warnings)} warning(s)")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())

#!/usr/bin/env python3
"""Render Natter Forever's lead image from the client's own chat art.

    FOREVER_CORE=/path/to/forever-core python3 tools/screenshots.py

Needs Pillow and the wowmock library (env FOREVER_CORE, default sibling forever-core checkout). Assets are
fetched from wago.tools once and cached under ~/.cache/wowmock/<build>/. The chat lines are the text the addon's
filters produce, drawn in the stock ChatFrame's own art.
"""

import os
import sys
from pathlib import Path

from PIL import ImageChops  # Pillow comes from the uv dev group

ROOT = Path(__file__).resolve().parents[1]
FOREVER_CORE = Path(os.environ.get("FOREVER_CORE", ROOT.parent / "forever-core")).expanduser()
WOWMOCK = FOREVER_CORE / "tools" / "wowmock"
if not (WOWMOCK / "wowmock.py").is_file():
    sys.exit(f"wowmock.py not found in {WOWMOCK}; set FOREVER_CORE to the forever-core checkout")
sys.path.insert(0, str(WOWMOCK))

# wowmock resolves from $FOREVER_CORE/tools/wowmock at runtime (sys.path above), so ty cannot see it.
from wowmock import (  # ty: ignore[import-not-found]  # noqa: E402
    ARIALN,
    FONTS,
    NORMAL,
    Font,
    Ui,
    atlas_markup,
    colored,
    scene,
    wrap_text,
)

OUT = ROOT / "docs" / "screenshots"
UI_ART_BUILD = "1.60.1.70124"
CHAT_TEXT = 4
CHAT_WIDTH, CHAT_SIZE = 330, 18  # a narrowed window at ChatFontNormal's largest size, so the lines read small
CHAT_TAB = FONTS["GameFontNormalSmall"]  # ChatTabTemplate's ButtonText
# Host chrome for the stock frame in UI_ART_BUILD, by the FileDataID the client draws it with: the client's own
# ChatFrame art, not the addon's, and no atlas covers it.
CHAT_ART = {
    "background": 130937,  # Interface\ChatFrame\ChatFrameBackground
    "corner": 374189,  # Interface\ChatFrame\UI-ChatFrame-BorderCorner
    "left": 374190,  # Interface\ChatFrame\UI-ChatFrame-BorderLeft
    "top": 374191,  # Interface\ChatFrame\UI-ChatFrame-BorderTop
    "tab-bg-left": 374162,  # Interface\ChatFrame\ChatFrameTab-BGLeft
    "tab-bg-mid": 374164,  # Interface\ChatFrame\ChatFrameTab-BGMid
    "tab-bg-right": 374166,  # Interface\ChatFrame\ChatFrameTab-BGRight
    "tab-selected-left": 374174,  # Interface\ChatFrame\ChatFrameTab-SelectedLeft
    "tab-selected-mid": 374176,  # Interface\ChatFrame\ChatFrameTab-SelectedMid
    "tab-selected-right": 374178,  # Interface\ChatFrame\ChatFrameTab-SelectedRight
    "input-left": 375507,  # Interface\ChatFrame\UI-ChatInputBorder-Left2
    "input-mid": 389190,  # Interface\ChatFrame\UI-ChatInputBorder-Mid2
    "input-right": 375508,  # Interface\ChatFrame\UI-ChatInputBorder-Right2
}
# The frame fades to DEFAULT_CHATFRAME_ALPHA (0.25) when the cursor is away; over the plain backdrop it is raised so
# the lines read, as a dark scene stands in for the game world here.
CHAT_ALPHA = 0.6
GREY = (0.5, 0.5, 0.5)  # GRAY_FONT_COLOR, the client's own secondary chat colour, as Chat.Grey uses
# ChatTypeInfo colours.
CHAT_TYPE = {
    "channel": (1.0, 0.7529, 0.7529),
    "guild": (0.25, 1.0, 0.25),
    "whisper": (1.0, 0.5, 1.0),
}
# RAID_CLASS_COLORS.
CHAT_CLASS = {
    "mage": (0.41, 0.8, 0.94),
    "warrior": (0.78, 0.61, 0.43),
    "warlock": (0.58, 0.51, 0.79),
}
# The tooltip quality colours, as the client wraps an item link's display text.
CHAT_ITEM_QUALITY = {0: "9d9d9d", 1: "ffffff", 2: "1eff00", 3: "0070dd", 4: "a335ee", 5: "ff8000"}
WEB_BLUE = (0x66 / 255, 0xBB / 255, 1.0)  # Chat/WebLinks.lua COLOR
PLAYER = "Mirren"  # the character whose chat window this is


def grey(text):
    """Chat.Grey: a level after a name, a fold's count."""
    return colored(text, GREY)


def sender(name, cls, level):
    """The client's bracketed sender, class-coloured, with Chat/ClassLevels.lua's grey level after the name."""
    return f"[{colored(name, CHAT_CLASS[cls])} {grey(str(level))}]"


def item_link(ui, item_id):
    """An item link with Chat/ItemIcons.lua's icon: the 64-texel square crop's 5 to 59 box, at the line's height."""
    item = ui.item(item_id)
    icon = f"|T{item.icon}:0:0:0:0:64:64:5:59:5:59|t "
    return f"|cff{CHAT_ITEM_QUALITY[item.quality]}{icon}[{item.name}]|r"


def web_link(url):
    """Chat/WebLinks.lua: the address in brackets, in its light blue."""
    return colored(f"[{url}]", WEB_BLUE)


def mention(name):
    """Chat/Mentions.lua: the player's name in NORMAL_FONT_COLOR after the chat bubble icon the line starts with."""
    return atlas_markup("communities-icon-chat", 12, 12) + " " + colored(name, NORMAL)


def host(ui, key):
    """A stock ChatFrame texture. Read through _image because the public texture() refuses pre-Legion chrome."""
    return ui._image(CHAT_ART[key])


def additive(image):
    """An ADD-layer texture as straight alpha, so it lights the tab under it instead of painting its black."""
    r, g, b, a = image.split()
    light = ImageChops.multiply(ImageChops.lighter(ImageChops.lighter(r, g), b), a)
    out = image.copy()
    out.putalpha(light)
    return out


def tabs(ui, canvas, x, y, names, selected=0):
    """ChatTabTemplate: Background left/mid/right 16x32, the selected tab's ADD layer in NORMAL_FONT_COLOR, and
    PanelTemplates_TabResize's width (the text + 20) with tabs one unit apart."""
    parts = {
        (kind, side): host(ui, f"tab-{kind}-{side}") for kind in ("bg", "selected") for side in ("left", "mid", "right")
    }
    lit = {side: additive(parts["selected", side]) for side in ("left", "mid", "right")}
    for index, label in enumerate(names):
        width = max(32, canvas.text_width(label, CHAT_TAB) + 20)
        alpha = 1.0 if index == selected else 0.6
        canvas.draw(parts["bg", "left"], x - 2, y, 16, 32, (1, 1, 1, alpha))
        canvas.draw(parts["bg", "mid"], x + 14, y, width - 28, 32, (1, 1, 1, alpha))
        canvas.draw(parts["bg", "right"], x + width - 14, y, 16, 32, (1, 1, 1, alpha))
        if index == selected:
            canvas.draw(lit["left"], x - 2, y, 16, 32, (*NORMAL, alpha))
            canvas.draw(lit["mid"], x + 14, y, width - 28, 32, (*NORMAL, alpha))
            canvas.draw(lit["right"], x + width - 14, y, 16, 32, (*NORMAL, alpha))
        canvas.text(x, y + 16, label, CHAT_TAB, justify="CENTER", width=width)
        x += width + 1


def edit_box(ui, canvas, x, y, width, font, header, colour, typed):
    """ChatFrameEditBoxTemplate: 32-high border art (left and right 32 wide, the middle tiled), the header at LEFT 15
    in the channel's colour, then what is typed."""
    canvas.draw(host(ui, "input-left"), x, y, 32, 32)
    canvas.draw(host(ui, "input-right"), x + width - 32, y, 32, 32)
    mid = host(ui, "input-mid")
    for at in range(x + 32, x + width - 32, 32):
        step = min(32, x + width - 32 - at)
        canvas.draw(mid.crop((0, 0, round(mid.width * step / 32), mid.height)), at, y, step, 32)
    used = canvas.text(x + 15, y + 16 - font.height / 2, header, font, colour)
    canvas.text(x + 15 + used + 4, y + 16 - font.height / 2, typed, font)


def chat_frame(ui, rows, tab_names, typed):
    """A docked ChatFrame1 with its tab row and edit box: FloatingBorderedFrame's background and border, lines
    bottom-aligned, the edit box 2 under the frame's bottom left."""
    font = Font(ARIALN, CHAT_SIZE, (1, 1, 1), (1, -1))  # ChatFontNormal at the player's font size
    probe = ui.canvas(1, 1)
    laid = [(wrap_text(probe, text, font, CHAT_WIDTH - 2 * CHAT_TEXT - 8), colour) for text, colour in rows]
    total = CHAT_SIZE * sum(len(lines) for lines, _ in laid)
    height = total + 20  # 8 above the first line, 6 below the last
    canvas = ui.canvas(CHAT_WIDTH + 26, height + 48 + 34)
    left, top = 6, 36
    bg_x, bg_y, bg_w, bg_h = left - 2, top + 3, CHAT_WIDTH + 17, height - 9
    canvas.draw(host(ui, "background"), bg_x, bg_y, bg_w, bg_h, (0, 0, 0, CHAT_ALPHA))
    # FloatingBorderedFrame's border: 8-square corners 4 outside the background, 16-wide edges that tile along it
    # (the art is uniform on that axis, so drawing the edge at the length is the same pixels).
    corner, edge_left, edge_top = host(ui, "corner"), host(ui, "left"), host(ui, "top")
    shade = (1, 1, 1, CHAT_ALPHA)
    canvas.draw(corner, bg_x - 4, bg_y - 4, 8, 8, shade)
    canvas.draw(corner, bg_x + bg_w - 4, bg_y - 4, 8, 8, shade, flip_h=True)
    canvas.draw(corner, bg_x - 4, bg_y + bg_h - 4, 8, 8, shade, flip_v=True)
    canvas.draw(corner, bg_x + bg_w - 4, bg_y + bg_h - 4, 8, 8, shade, flip_h=True, flip_v=True)
    canvas.draw(edge_left, bg_x - 4, bg_y + 4, 16, bg_h - 8, shade)
    canvas.draw(edge_left, bg_x + bg_w - 12, bg_y + 4, 16, bg_h - 8, shade, flip_h=True)
    canvas.draw(edge_top, bg_x + 4, bg_y - 4, bg_w - 8, 16, shade)
    canvas.draw(edge_top, bg_x + 4, bg_y + bg_h - 12, bg_w - 8, 16, shade, flip_v=True)
    tabs(ui, canvas, left, bg_y - 32, tab_names)
    y = bg_y + bg_h - 6 - total
    for lines, colour in laid:
        for line in lines:
            canvas.text(bg_x + 2 + CHAT_TEXT, y, line, font, colour)
            y += CHAT_SIZE
    edit_box(ui, canvas, left - 5, top + height + 2, CHAT_WIDTH + 32, font, "Guild:", CHAT_TYPE["guild"], typed)
    return canvas


def lead(ui):
    """The chat window with the options on: short channel names, class colours with levels, item icons, a repeat
    folded to x3, a mention of the player, a web link and an unread whisper count on the Telyra tab."""
    telyra = sender("Telyra", "mage", 34)
    brannoc = sender("Brannoc", "warrior", 22)
    grimwick = sender("Grimwick", "warlock", 41)
    band = item_link(ui, 281927)  # Boulderheart Band
    gem = item_link(ui, 7909)  # Aquamarine
    rows = [
        (f"[Trade] {telyra}: WTS {band} and {gem}, 40s the pair, pst", CHAT_TYPE["channel"]),
        (f"[General] {brannoc}: anyone know where the Defias traitor is? {grey('x3')}", CHAT_TYPE["channel"]),
        (f"[G] {brannoc}: route for tonight {web_link('https://example.org/deadmines-route')}", CHAT_TYPE["guild"]),
        (f"[G] {grimwick}: {mention(PLAYER)} can you pull the next pack? I am out of mana", CHAT_TYPE["guild"]),
    ]
    canvas = chat_frame(ui, rows, ("General", "Combat Log", "(3) Telyra"), "see you at the entrance")
    return scene(ui, [(canvas, 0, 0)], 8)


def main():
    ui = Ui(build=UI_ART_BUILD, scale=2)
    OUT.mkdir(parents=True, exist_ok=True)
    lead(ui).save(OUT / "lead.png")
    print(OUT / "lead.png")


if __name__ == "__main__":
    main()

"""Draws the window of Free Hub from the real Lua code of the suite, without the game (see tests/hub_ui.lua).
An approximation: text smoothing, icons of the game and models are not the real ones.

Usage (from the repository folder):  python tests/render.py <output folder> [scene name part] [addons folder]
Needs: pip install lupa pillow   (and Arial Narrow, the font of the game's ARIALN.TTF, in the Windows fonts)
"""
import os
import re
import sys

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hubload  # noqa: E402

OUT = sys.argv[1] if __name__ == "__main__" else "."
FONT = os.path.join(os.environ.get("WINDIR", "C:/Windows"), "Fonts", "ARIALN.TTF")
FONTS, IMAGES = {}, {}
MEASURE = ImageFont.truetype(FONT, 100)
REPOS = os.path.dirname(hubload.ROOT)
TOKEN = re.compile(r"\|T([^:|]*):(\d+):?(\d*)[^|]*\|t|\|c(\w{8})|\|r")


def measure(text, size):
    return MEASURE.getlength(text) * size / 100


def font(px):
    px = max(4, round(px * 2) / 2)
    if px not in FONTS:
        FONTS[px] = ImageFont.truetype(FONT, px)
    return FONTS[px]


def texture(path):
    path = str(path)
    m = re.search(r"AddOns[\\/](Free\w+)[\\/](.*)", path)
    if m:
        if path not in IMAGES:
            base = hubload.ROOT if m.group(1) == "FreeHub" else os.path.join(REPOS, m.group(1))
            f = os.path.join(base, m.group(2).replace("\\", "/"))
            f = f if os.path.splitext(f)[1] else f + ".tga"
            IMAGES[path] = Image.open(f).convert("RGBA") if os.path.exists(f) else None
            if IMAGES[path] is None:
                print("   missing image", path)
        return IMAGES[path]
    if re.search("white8x8", path, re.I):
        return None
    im = Image.new("RGBA", (32, 32), (90, 84, 76, 255))
    ImageDraw.Draw(im).ellipse([8, 8, 24, 24], fill=(140, 130, 116, 255))
    return im


def rgba(c, alpha):
    c = [c[i] if c[i] is not None else 1 for i in (1, 2, 3, 4)] if c else [1, 1, 1, 1]
    return tuple(round(max(0, min(1, v)) * 255) for v in c[:3]) + (round(255 * max(0, min(1, c[3] * alpha))),)


def pieces(text, color):
    pos, cur = 0, color
    for m in TOKEN.finditer(text):
        if m.start() > pos:
            yield text[pos:m.start()], cur
        if m.group(4):
            h = m.group(4)
            cur = tuple(int(h[i:i + 2], 16) for i in (2, 4, 6)) + (color[3],)
        elif m.group(1) is None:
            cur = color
        pos = m.end()
    if pos < len(text):
        yield text[pos:], cur


def draw(lua, root, pw, ph):
    """the whole screen, pw x ph pixels"""
    k = ph / 768.0
    img = Image.new("RGBA", (pw, ph), (58, 66, 52, 255))
    H = 768.0
    for it in lua.Dump(root).values():
        box = [it.l * k, (H - it.t) * k, it.r * k, (H - it.b) * k]
        clip = [0, 0, pw, ph]
        if it.clip:
            c = it.clip
            clip = [max(0, round(c.l * k)), max(0, round((H - c.t) * k)), min(pw, round(c.r * k)), min(ph, round((H - c.b) * k))]
        if clip[2] <= clip[0] or clip[3] <= clip[1]:
            continue
        if it.kind in ("FontString", "EditBox"):
            if not it.text:
                continue
            f = font(it.size * it.e * k)
            if it.insets:
                box[0] += it.insets[1] * it.e * k
            wide = lambda s: sum(f.getlength(t) for t, _ in pieces(s, (0, 0, 0, 0)))
            W, lines = box[2] - box[0], []
            for para in str(it.text).split("\n"):
                if it.limited and it.wrap and wide(para) > W + 1.5:
                    cur = ""
                    for word in para.split(" "):
                        if cur and wide(cur + " " + word) > W + 1.5:
                            lines.append(cur)
                            cur = word
                        else:
                            cur = cur + " " + word if cur else word
                    lines.append(cur)
                else:
                    if it.limited and W > 0 and wide(para) > W + 1.5:
                        while para and wide(para + "...") > W:
                            para = para[:-1]
                        para += "..."
                    lines.append(para)
            lh = it.size * 1.2 * it.e * k
            x0, y0 = int(min(box[0], box[2])) - 400, int(box[1]) - 40
            layer = Image.new("RGBA", (pw, ph), (0, 0, 0, 0)) if False else Image.new("RGBA", (max(4, int(abs(W)) + 800), max(4, int(lh * len(lines) + (box[3] - box[1])) + 80)), (0, 0, 0, 0))
            d = ImageDraw.Draw(layer)
            y = (box[1] + box[3]) / 2 - lh * len(lines) / 2
            for line in lines:
                w = wide(line)
                x = box[0] if (it.justify == "LEFT" or it.kind == "EditBox") else box[2] - w if it.justify == "RIGHT" else (box[0] + box[2] - w) / 2
                for t, c in pieces(line, rgba(it.color, it.alpha)):
                    d.text((x - x0, y - y0 + lh / 2), t, font=f, fill=c, anchor="lm")
                    x += f.getlength(t)
                y += lh
            at = (x0, y0)
        else:
            if not (it.vcolor or it.texture):
                continue
            c = rgba(it.vcolor, it.alpha)
            b = [round(v) for v in box]
            w, h = b[2] - b[0], b[3] - b[1]
            if w <= 0 or h <= 0 or w > 9000 or h > 9000:
                continue
            tex = texture(it.texture) if it.texture else None
            if tex is None:
                layer = Image.new("RGBA", (w, h), c)
            else:
                tc = it.texcoord
                if tc and len(tc) >= 4:
                    T = tex.size
                    x0, x1, y0, y1 = tc[1] * T[0], tc[2] * T[0], tc[3] * T[1], tc[4] * T[1]
                    if x0 > x1:
                        tex, x0, x1 = tex.transpose(Image.FLIP_LEFT_RIGHT), T[0] - x0, T[0] - x1
                    if y0 > y1:
                        tex, y0, y1 = tex.transpose(Image.FLIP_TOP_BOTTOM), T[1] - y0, T[1] - y1
                    if x1 - x0 >= 1 and y1 - y0 >= 1:
                        tex = tex.crop((round(x0), round(y0), round(x1), round(y1)))
                tex = tex.resize((w, h), Image.LANCZOS)
                layer = Image.merge("RGBA", [ch.point(lambda v, m=m: v * m // 255) for ch, m in zip(tex.split(), c)])
            at = (b[0], b[1])
        cx0, cy0 = max(clip[0], at[0]), max(clip[1], at[1])
        cx1, cy1 = min(clip[2], at[0] + layer.size[0]), min(clip[3], at[1] + layer.size[1])
        if cx1 <= cx0 or cy1 <= cy0:
            continue
        img.alpha_composite(layer.crop((cx0 - at[0], cy0 - at[1], cx1 - at[0], cy1 - at[1])), (cx0, cy0))
    return img


def scene(name, screen, addon, scale=None, size=None, lua="", uiscale=None, saved=None, crop=False, repos=None):
    """screen: pixels; uiscale: UIParent's scale (default: 768 / height or .64, what the game allows)"""
    pw, ph = screen
    ui = uiscale or max(0.64, 768 / ph)
    before = "SetScreen(%d, %d, %f)" % (pw, ph, ui)
    rt, g, _ = hubload.load(measure, repos or REPOS, before=before, saved=saved, only=[a for a in hubload.SUITE if a != "FreeUI" or addon == a])
    if addon != "FreeHub":
        g.FreeHub.Open(g.FreeHub, addon)
    else:
        g.FreeHub.Toggle(g.FreeHub)
    g.Settle()
    if scale:
        g.FreeHub.SetWindowScale(g.FreeHub, scale)
    if size:
        g.FreeHubDB.w, g.FreeHubDB.h = size
        g.UIParent.scripts = g.UIParent.scripts
        rt.execute("local f = FreeHub:GetFrame(); f:Hide(); f:Show()")
    g.Settle()
    if lua:
        rt.execute(lua)
        g.Settle()
    for e in list(g.ERRORS.values())[:4]:
        print("  error", e)
    img = draw(g, g.UIParent, pw, ph)
    if crop:
        r, k = g.FAKEUI.Rect(g.FreeHub.GetFrame(g.FreeHub)), ph / 768
        img = img.crop((max(0, int(r.l * k) - 420), max(0, int((768 - r.t) * k) - 30), min(pw, int(r.r * k) + 420), min(ph, int((768 - r.b) * k) + 30)))
    img.convert("RGB").save(os.path.join(OUT, name + ".png"))
    f = g.FreeHub.GetFrame(g.FreeHub)
    print(name, "| size %dx%d scale %.2f" % (f.GetWidth(f), f.GetHeight(f), f.GetScale(f)))


# opens the n-th drop-down list of the page, from the bottom of the window
OPEN = "local all = PageLists(); if all[%d] then all[%d].button:Click() end"
SCALELIST = "for i = 1, #FRAMES do local f = FRAMES[i]; for _, r in ipairs(f.regions) do if r.kind == 'FontString' and tostring(r.text):match('^Scale %d') and f.kind == 'Button' then f:Click() end end end"


SCENES = [
    ("1366_first_bars", dict(screen=(1366, 768), addon="FreeBars")),
    ("1366_first_page", dict(screen=(1366, 768), addon="FreeHub")),
    ("1366_first_fuf", dict(screen=(1366, 768), addon="FreeUnitFrames")),
    ("1366_low_chat", dict(screen=(1366, 768), addon="FreeChat", size=(760, 420))),
    ("1366_low_lfg", dict(screen=(1366, 768), addon="FreeLFG", size=(850, 440), scale=0.9)),
    ("1366_scale1_guild", dict(screen=(1366, 768), addon="FreeGuild", scale=1)),
    ("1366_list_fuf", dict(screen=(1366, 768), addon="FreeUnitFrames", lua=OPEN % (1, 1))),
    ("1366_list_fuf_low", dict(screen=(1366, 768), addon="FreeUnitFrames", size=(900, 450), scale=0.8, lua=OPEN % (2, 2))),
    ("1366_list_chat", dict(screen=(1366, 768), addon="FreeLFG", size=(850, 440), scale=0.8, lua=OPEN % (1, 1))),
    ("1366_scale_list", dict(screen=(1366, 768), addon="FreeHub", lua=SCALELIST)),
    ("1080_first_bars", dict(screen=(1920, 1080), addon="FreeBars")),
    ("1080_fuf", dict(screen=(1920, 1080), addon="FreeUnitFrames")),
    ("1080_nameplates_80", dict(screen=(1920, 1080), addon="FreeNameplates", scale=0.8)),
    ("5120_bars", dict(screen=(5120, 1440), addon="FreeBars", uiscale=768 / 1440, crop=True)),
    ("5120_fuf_120", dict(screen=(5120, 1440), addon="FreeUnitFrames", uiscale=768 / 1440, scale=1.2, crop=True)),
]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    only = sys.argv[2] if len(sys.argv) > 2 else ""
    if len(sys.argv) > 3:
        REPOS = sys.argv[3]
    for name, kw in SCENES:
        if only in name:
            scene(name, **kw)

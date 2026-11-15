"""Overture app icon: a refinement of the original hand-drawn manuscript-score icon
(commit 873dd72), recoloured to the app palette: ochre staff and notes on ink. Three two-line staff groups with hand-drawn eighth notes, middle group
denser; uniform stroke weight, round ends, centred inside the iOS icon grid.
Usage: python3 overture-score-icon.py [out.png] [--tinted]"""
import sys, math
from PIL import Image, ImageDraw

S = 4                         # supersampling
N = 1024 * S
INK = (18, 16, 14)            # the app's ink background, #12100E (GuideTheme.ink / Paper)
OCHRE = (201, 147, 63)        # the app's ochre accent, #C9933F (AccentColor)
W = 24                        # stroke weight at 1024 (original ~20, uneven)
GAP = 84                      # distance between the two lines of a staff group
PITCH = 258                   # distance between group tops
L, R = 292, 732               # staff line extent (x)
HEAD_RX, HEAD_RY, TILT = 21, 15, -24
STEM = 78                    # head centre to stem top

def P(v): return v * S

class Pen:
    def __init__(self, d, color): self.d, self.c = d, color
    def line(self, x0, y0, x1, y1, w=W):
        self.d.line([(P(x0), P(y0)), (P(x1), P(y1))], fill=self.c, width=P(w))
        for x, y in ((x0, y0), (x1, y1)):
            r = w / 2; self.d.ellipse([P(x - r), P(y - r), P(x + r), P(y + r)], fill=self.c)
    def head(self, cx, cy):
        pts = []
        for i in range(72):
            a = 2 * math.pi * i / 72
            x, y = HEAD_RX * math.cos(a), HEAD_RY * math.sin(a)
            t = math.radians(TILT)
            pts.append((P(cx + x * math.cos(t) - y * math.sin(t)), P(cy + x * math.sin(t) + y * math.cos(t))))
        self.d.polygon(pts, fill=self.c)

def note(pen, sx, line_y, flag=True):
    """Eighth note hanging on a staff line: head just below the line, stem through it."""
    hy = line_y + 27
    hx = sx - HEAD_RX + W / 2 - 2
    pen.head(hx, hy)
    pen.line(sx, hy - 6, sx, hy - STEM)
    if flag: pen.line(sx, hy - STEM, sx + 18, hy - STEM + 20)

def pair(pen, sx, line_y, span=64):
    """Two beamed eighth notes."""
    hy = line_y + 27
    for x in (sx, sx + span):
        pen.head(x - HEAD_RX + W / 2 - 2, hy)
        pen.line(x, hy - 6, x, hy - STEM)
    pen.line(sx, hy - STEM, sx + span, hy - STEM)

def group(pen, top, dense):
    bot = top + GAP
    pen.line(L, top, R, top); pen.line(L, bot, R, bot)
    X = lambda f: L + f * (R - L)
    if not dense:
        note(pen, X(.12), top); pair(pen, X(.31), top)
        note(pen, X(.70), bot); note(pen, X(.88), bot)
    else:
        note(pen, X(.12), top); pair(pen, X(.40), top); note(pen, X(.90), top)
        note(pen, X(.26), bot); pair(pen, X(.62), bot)

def render(out, tinted=False):
    bg, fg = ((0, 0, 0), (236, 236, 236)) if tinted else (INK, OCHRE)
    glyph = Image.new('L', (N, N), 0)
    pen = Pen(ImageDraw.Draw(glyph), 255)
    for i, dense in enumerate((False, True, False)):
        group(pen, i * PITCH + 200, dense)
    # optical centring: centre the ink bounding box, nudged 1% above true centre
    box = glyph.getbbox()
    cx, cy = (box[0] + box[2]) / 2, (box[1] + box[3]) / 2
    dx, dy = N / 2 - cx, N / 2 - cy - P(8)
    glyph = glyph.transform((N, N), Image.AFFINE, (1, 0, -dx, 0, 1, -dy), resample=Image.BICUBIC)
    img = Image.new('RGB', (N, N), bg)
    img.paste(Image.new('RGB', (N, N), fg), (0, 0), glyph)
    img = img.resize((1024, 1024), Image.LANCZOS)
    img.save(out)
    b = [round(v / S) for v in glyph.getbbox()]
    print(out, 'ink bbox', b)

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'overture-score-1024.png'
    render(out, '--tinted' in sys.argv)

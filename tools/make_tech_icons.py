"""연구 아이콘 생성 (기획서 5.4): 핵심 노드 마름모, 작은 노드 둥근 네모. 도형으로 그린 벡터풍 그림.

실행: python tools/make_tech_icons.py  →  assets/ui/tech_icons/<연구 id>.png
핵심 128x128, 작은 노드 64x64로 저장한다(게임에서는 32x32·16x16 크기로 줄여 보여 준다).
그림 좌표는 0~100 칸(그림 영역)이고, 크게 그린 뒤 줄여 매끈하게 만든다.
"""
import math
import os
import re
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "assets", "ui", "tech_icons")
SS = 4  # 저장 크기의 4배로 그린다

K = (22, 20, 26)
C = {
    "w": (236, 232, 220), "s": (170, 176, 186), "d": (92, 96, 108), "y": (244, 204, 72),
    "o": (226, 130, 48), "r": (204, 62, 52), "b": (140, 92, 52), "g": (110, 196, 80),
    "G": (56, 120, 52), "u": (70, 130, 210), "c": (140, 210, 240), "n": (196, 120, 60),
    "p": (226, 214, 186), "B": (176, 124, 76), "N": (232, 170, 110), "R": (150, 44, 38),
}
# 가지 색: (바탕, 테두리) (기획서 5.4)
BRANCH = {
    "": ((58, 52, 46), (170, 150, 120)),
    "food": ((30, 54, 30), (120, 200, 90)),
    "gold": ((60, 48, 20), (236, 190, 70)),
    "science": ((24, 38, 68), (100, 160, 236)),
    "war": ((64, 26, 26), (226, 90, 80)),
}


class Pen:
    """0~100 칸 좌표로 외곽선 있는 도형을 그린다."""

    def __init__(self, d: ImageDraw.ImageDraw, x0: float, size: float):
        self.d, self.x0, self.k = d, x0, size / 100.0
        self.ow = 5 * self.k  # 외곽선 두께

    def p(self, x: float, y: float) -> tuple:
        return (self.x0 + x * self.k, self.x0 + y * self.k)

    def box(self, b: tuple) -> list:
        return [*self.p(b[0], b[1]), *self.p(b[2], b[3])]

    def poly(self, pts: list, col: str, ol: bool = True) -> None:
        q = [self.p(*a) for a in pts]
        self.d.polygon(q, fill=C[col], outline=K if ol else None, width=int(self.ow) if ol else 0)

    def rect(self, b: tuple, col: str, r: float = 0, ol: bool = True) -> None:
        self.d.rounded_rectangle(self.box(b), radius=r * self.k, fill=C[col], outline=K if ol else None, width=int(self.ow) if ol else 0)

    def oval(self, b: tuple, col: str, ol: bool = True) -> None:
        self.d.ellipse(self.box(b), fill=C[col], outline=K if ol else None, width=int(self.ow) if ol else 0)

    def line(self, pts: list, col: str, w: float, ol: bool = True) -> None:
        q = [self.p(*a) for a in pts]
        if ol:
            self.d.line(q, fill=K, width=int((w + 2 * 4) * self.k), joint="curve")
            for a in (q[0], q[-1]):
                rr = (w / 2 + 4) * self.k
                self.d.ellipse([a[0] - rr, a[1] - rr, a[0] + rr, a[1] + rr], fill=K)
        self.d.line(q, fill=C[col], width=int(w * self.k), joint="curve")
        for a in (q[0], q[-1]):
            rr = w / 2 * self.k
            self.d.ellipse([a[0] - rr, a[1] - rr, a[0] + rr, a[1] + rr], fill=C[col])

    def ring(self, b: tuple, col: str, w: float) -> None:
        self.d.ellipse(self.box(b), outline=K, width=int((w + 8) * self.k))
        inset = 4
        self.d.ellipse(self.box((b[0] + inset, b[1] + inset, b[2] - inset, b[3] - inset)), outline=C[col], width=int(w * self.k))

    def arc(self, b: tuple, a0: float, a1: float, col: str, w: float) -> None:
        self.d.arc(self.box(b), a0, a1, fill=K, width=int((w + 8) * self.k))
        self.d.arc(self.box((b[0] + 4, b[1] + 4, b[2] - 4, b[3] - 4)), a0, a1, fill=C[col], width=int(w * self.k))


def circ(cx: float, cy: float, r: float, a0: float, a1: float, n: int = 24) -> list:
    return [(cx + r * math.cos(math.radians(a0 + (a1 - a0) * i / n)), cy + r * math.sin(math.radians(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def star(cx: float, cy: float, r1: float, r2: float, n: int) -> list:
    return [(cx + (r1 if i % 2 == 0 else r2) * math.sin(math.pi * i / n), cy - (r1 if i % 2 == 0 else r2) * math.cos(math.pi * i / n)) for i in range(2 * n)]


def drop(cx: float, cy: float, r: float, top: float) -> list:
    return [(cx, top)] + circ(cx, cy, r, -60, 240)


def flame(q: Pen, cx: float, by: float, s: float, col: str, ol: bool) -> None:
    base = [(0, -46), (12, -26), (26, -16), (32, 4), (24, 22), (0, 30), (-24, 22), (-32, 4), (-24, -12), (-12, -4), (-10, -24)]
    q.poly([(cx + x * s, by + y * s) for x, y in base], col, ol)


# ---- 핵심 노드 ----
def settlement(q: Pen) -> None:
    q.rect((16, 42, 84, 92), "w")
    q.poly([(50, 8), (94, 46), (6, 46)], "r")
    q.rect((26, 58, 44, 92), "b")
    q.rect((56, 56, 76, 74), "u")


def toolmaking(q: Pen) -> None:
    for b in ((14, 16, 40, 42), (60, 16, 86, 42), (37, 6, 63, 32)):
        q.oval(b, "r")
    q.poly([(8, 38), (92, 38), (78, 92), (22, 92)], "B")
    for y in (54, 70):
        q.line([(18, y), (82, y)], "b", 5, ol=False)


def irrigation(q: Pen) -> None:
    q.rect((0, 76, 18, 98), "G")
    q.rect((82, 76, 100, 98), "G")
    q.rect((14, 80, 86, 96), "u")
    q.poly(drop(50, 48, 22, 2), "c")
    q.oval((36, 40, 46, 52), "w", ol=False)


def fishing(q: Pen) -> None:
    q.poly([(24, 50), (2, 28), (2, 72)], "u")
    q.oval((14, 26, 92, 74), "c")
    q.d.chord(q.box((14, 26, 92, 74)), 20, 160, fill=C["u"], outline=K, width=int(q.ow))
    q.oval((68, 36, 82, 50), "w", ol=False)
    q.d.ellipse(q.box((73, 40, 80, 47)), fill=K)


def waterwheel(q: Pen) -> None:
    q.rect((0, 80, 100, 98), "u")
    for a in range(0, 180, 45):
        dx, dy = 34 * math.cos(math.radians(a)), 34 * math.sin(math.radians(a))
        q.line([(50 - dx, 44 - dy), (50 + dx, 44 + dy)], "b", 5)
    q.ring((12, 6, 88, 82), "B", 8)
    q.oval((42, 36, 58, 52), "s")


def tools(q: Pen) -> None:
    q.line([(50, 96), (50, 44)], "b", 8)
    q.line([(24, 8), (24, 40), (76, 40), (76, 8)], "s", 7)
    q.line([(50, 4), (50, 40)], "s", 7)


def crop_rotation(q: Pen) -> None:
    cols = ["y", "g", "y", "g"]
    for i, col in enumerate(cols):
        y = 8 + i * 22
        q.poly([(14, y), (94, y), (86, y + 18), (6, y + 18)], col)


def windmill(q: Pen) -> None:
    q.poly([(36, 42), (64, 42), (74, 96), (26, 96)], "B")
    q.rect((43, 74, 57, 96), "b", 6)
    for a in (45, 135, 225, 315):
        ux, uy = math.cos(math.radians(a)), math.sin(math.radians(a))
        px, py = -uy, ux
        h = (50, 36)
        q.poly([(h[0] + px * 4, h[1] + py * 4), (h[0] + ux * 46 + px * 9, h[1] + uy * 46 + py * 9), (h[0] + ux * 46 - px * 3, h[1] + uy * 46 - py * 3), (h[0] - px * 4, h[1] - py * 4)], "w")
    q.oval((42, 28, 58, 44), "s")


def math_(q: Pen) -> None:
    for b in ((6, 6, 94, 18), (6, 82, 94, 94), (6, 6, 18, 94), (82, 6, 94, 94)):
        q.rect(b, "b")
    for i, y in enumerate((34, 50, 66)):
        q.line([(18, y), (82, y)], "s", 3, ol=False)
        for j, x in enumerate((26, 40, 64) if i != 1 else (30, 56, 70)):
            q.oval((x - 6, y - 6, x + 6, y + 6), "r" if (i + j) % 2 else "y")


def measures(q: Pen) -> None:
    q.poly([(30, 94), (70, 94), (60, 82), (40, 82)], "y")
    q.line([(50, 84), (50, 14)], "y", 7)
    q.line([(12, 24), (88, 24)], "y", 6)
    for cx in (20, 80):
        q.line([(cx - 10, 58), (cx, 26), (cx + 10, 58)], "d", 2, ol=False)
        q.d.chord(q.box((cx - 18, 44, cx + 18, 72)), 0, 180, fill=C["y"], outline=K, width=int(q.ow))
    q.oval((44, 6, 56, 18), "y")


def commerce(q: Pen) -> None:
    q.oval((14, 32, 86, 98), "B")
    q.poly([(34, 12), (66, 12), (58, 36), (42, 36)], "B")
    q.rect((34, 30, 66, 40), "y", 4)
    q.oval((36, 52, 64, 80), "y")
    q.line([(50, 58), (50, 74)], "o", 4, ol=False)


def construction(q: Pen) -> None:
    for b in ((4, 60, 48, 76), (52, 60, 96, 76), (4, 80, 26, 96), (30, 80, 70, 96), (74, 80, 96, 96)):
        q.rect(b, "r", 2)
    q.line([(30, 52), (58, 20)], "b", 8)
    q.poly([(40, 6), (80, 26), (72, 40), (32, 20)], "s")


def currency(q: Pen) -> None:
    q.oval((8, 8, 92, 92), "o")
    q.oval((16, 14, 86, 84), "y", ol=False)
    q.d.ellipse(q.box((32, 30, 70, 68)), outline=C["o"], width=int(6 * q.k))
    q.oval((24, 20, 40, 34), "p", ol=False)


def banking(q: Pen) -> None:
    q.rect((4, 82, 96, 96), "s")
    for x in (14, 34, 54, 74):
        q.rect((x, 38, x + 12, 82), "w")
    q.rect((8, 30, 92, 40), "s")
    q.poly([(50, 4), (96, 30), (4, 30)], "s")


def guilds(q: Pen) -> None:
    q.poly([(22, 8), (86, 8), (86, 70), (54, 56), (22, 70)], "r")
    q.poly(star(54, 32, 15, 7, 5), "y")
    q.line([(18, 4), (18, 96)], "b", 7)


def writing(q: Pen) -> None:
    q.rect((22, 14, 78, 86), "p")
    for y in (32, 44, 56, 68):
        q.line([(32, y), (68 if y != 68 else 56, y)], "d", 3, ol=False)
    q.rect((10, 6, 90, 22), "b", 8)
    q.rect((10, 78, 90, 94), "b", 8)


def philosophy(q: Pen) -> None:
    q.arc((2, 50, 30, 80), 90, 270, "y", 6)
    q.poly([(70, 60), (96, 48), (92, 60), (76, 72)], "y")
    q.d.chord(q.box((12, 40, 82, 96)), 180, 360, fill=C["y"], outline=K, width=int(q.ow))
    q.rect((16, 62, 78, 72), "o", 4)
    flame(q, 50, 34, 0.5, "o", True)
    flame(q, 50, 36, 0.28, "y", False)


def shipbuilding(q: Pen) -> None:
    q.line([(4, 92), (96, 92)], "u", 6)
    q.poly([(4, 60), (96, 60), (80, 84), (20, 84)], "B")
    for x in (32, 50, 68):
        q.line([(x, 62), (x, 82)], "b", 3, ol=False)
    q.line([(46, 8), (46, 60)], "b", 5)
    q.poly([(52, 10), (52, 52), (86, 52)], "w")


def astronomy(q: Pen) -> None:
    q.poly(circ(40, 50, 34, 70, 290) + circ(58, 46, 26, 250, 110), "y")  # 초승달: 바깥 원 왼쪽 + 안쪽 원 왼쪽
    for cx, cy, r in ((80, 18, 18), (88, 62, 12), (64, 88, 10)):
        q.poly(star(cx, cy, r, r * 0.35, 4), "w")


def navigation(q: Pen) -> None:
    for a in range(0, 360, 45):
        ux, uy = math.cos(math.radians(a)), math.sin(math.radians(a))
        q.line([(50 + ux * 16, 50 + uy * 16), (50 + ux * 46, 50 + uy * 46)], "b", 6)
    q.ring((18, 18, 82, 82), "B", 8)
    q.oval((38, 38, 62, 62), "y")


def education(q: Pen) -> None:
    q.poly([(6, 22), (48, 30), (48, 90), (6, 82)], "p")
    q.poly([(52, 30), (94, 22), (94, 82), (52, 90)], "w")
    for i in range(3):
        y = 44 + i * 12
        q.line([(14, y - 4), (40, y)], "d", 3, ol=False)
        q.line([(60, y), (86, y - 4)], "d", 3, ol=False)
    q.poly([(50, 4), (80, 16), (50, 26), (20, 16)], "u")


def compass(q: Pen) -> None:
    q.oval((8, 8, 92, 92), "s")
    q.oval((18, 18, 82, 82), "w")
    q.poly([(50, 20), (60, 50), (40, 50)], "r")
    q.poly([(40, 50), (60, 50), (50, 80)], "d")
    q.d.ellipse(q.box((45, 45, 55, 55)), fill=K)


def printing(q: Pen) -> None:
    q.rect((14, 64, 86, 96), "p")
    for y in (74, 84):
        q.line([(24, y), (76, y)], "d", 3, ol=False)
    q.rect((12, 8, 22, 64), "b")
    q.rect((78, 8, 88, 64), "b")
    q.rect((8, 4, 92, 16), "b")
    q.line([(50, 16), (50, 38)], "s", 6)
    q.rect((26, 38, 74, 50), "s")


def cartography(q: Pen) -> None:
    q.poly([(6, 18), (36, 10), (36, 84), (6, 92)], "p")
    q.poly([(36, 10), (64, 18), (64, 92), (36, 84)], "w")
    q.poly([(64, 18), (94, 10), (94, 84), (64, 92)], "p")
    q.poly([(14, 36), (30, 30), (40, 44), (28, 56), (14, 52)], "g")
    for x, y in ((40, 62), (50, 56), (60, 50)):
        q.oval((x - 2, y - 2, x + 2, y + 2), "r", ol=False)
    q.line([(68, 30), (84, 46)], "r", 5, ol=False)
    q.line([(84, 30), (68, 46)], "r", 5, ol=False)


def mining(q: Pen) -> None:
    q.line([(50, 22), (50, 96)], "b", 8)
    q.arc((8, 12, 92, 72), 200, 340, "s", 10)


def bronze(q: Pen) -> None:
    for y in (58, 28):
        q.poly([(14, y + 12), (86, y + 12), (94, y + 34), (6, y + 34)], "n")
        q.poly([(24, y), (76, y), (86, y + 12), (14, y + 12)], "N")


def archery(q: Pen) -> None:
    q.line([(14, 86), (86, 14)], "w", 2, ol=False)
    q.arc((0, 0, 100, 100), 135, 315, "b", 8)
    q.line([(20, 80), (76, 24)], "s", 5)
    q.poly([(94, 6), (70, 14), (86, 30)], "s")
    q.poly([(20, 80), (8, 84), (16, 92)], "r")


def masonry(q: Pen) -> None:
    rows = [((4, 48), (52, 96)), ((4, 26), (30, 70), (74, 96)), ((4, 48), (52, 96))]
    for i, row in enumerate(rows):
        y = 10 + i * 28
        for x0, x1 in row:
            q.rect((x0, y, x1, y + 24), "s", 5)


def ironwork(q: Pen) -> None:
    q.poly([(4, 28), (80, 28), (96, 36), (80, 46), (64, 46), (58, 62), (72, 74), (72, 88), (28, 88), (28, 74), (42, 62), (36, 46), (14, 46)], "d")
    q.line([(18, 34), (74, 34)], "s", 3, ol=False)
    for x, y in ((60, 10), (70, 4), (80, 14)):
        q.poly(star(x, y + 4, 5, 2, 4), "y", ol=False)


def fortification(q: Pen) -> None:
    q.rect((20, 30, 80, 96), "s")
    for x in (14, 42, 70):
        q.rect((x, 8, x + 16, 32), "s")
    q.rect((14, 26, 86, 36), "s")
    q.d.chord(q.box((38, 62, 62, 86)), 180, 360, fill=K)
    q.d.rectangle(q.box((38, 74, 62, 96)), fill=K)
    q.d.rectangle(q.box((46, 44, 54, 56)), fill=K)


def armor(q: Pen) -> None:
    pts = circ(50, 50, 38, 180, 360) + [(88, 92), (62, 92), (62, 64), (38, 64), (38, 92), (12, 92)]
    q.poly(pts, "s")
    q.d.rectangle(q.box((22, 48, 78, 58)), fill=K)
    q.line([(50, 14), (50, 40)], "w", 3, ol=False)
    q.line([(50, 4), (50, 14)], "r", 8)


def furnace(q: Pen) -> None:
    flame(q, 50, 62, 1.3, "r", True)
    flame(q, 50, 68, 0.86, "o", False)
    flame(q, 50, 74, 0.46, "y", False)


def engineering(q: Pen) -> None:
    pts = []
    for i in range(8):
        a = i * 45
        for da, r in ((-14, 30), (-9, 44), (9, 44), (14, 30)):
            pts.append((50 + r * math.cos(math.radians(a + da)), 50 + r * math.sin(math.radians(a + da))))
    q.poly(pts, "s")
    q.oval((36, 36, 64, 64), "d")


def drill(q: Pen) -> None:
    q.line([(18, 6), (44, 34)], "b", 5)
    q.line([(82, 6), (56, 34)], "b", 5)
    q.rect((12, 40, 88, 88), "r", 6)
    q.line([(14, 50), (26, 78), (38, 50), (50, 78), (62, 50), (74, 78), (86, 50)], "y", 4, ol=False)
    q.oval((12, 30, 88, 50), "w")


def siege(q: Pen) -> None:
    q.poly([(38, 74), (54, 38), (64, 74)], "b")
    q.line([(24, 74), (80, 18)], "B", 7)
    q.oval((72, 2, 94, 24), "d")
    q.rect((6, 68, 94, 80), "b", 3)
    q.oval((10, 72, 32, 94), "d")
    q.oval((68, 72, 90, 94), "d")


# ---- 작은 노드 ----
def s_food(q: Pen) -> None:
    q.rect((18, 6, 82, 94), "B", 20)
    for y in (28, 72):
        q.line([(20, y), (80, y)], "b", 6, ol=False)


def s_fish(q: Pen) -> None:
    for i in range(4):
        v = 10 + i * 27
        q.line([(v, 6), (v, 94)], "w", 6)
        q.line([(6, v), (94, v)], "w", 6)


def s_farm1(q: Pen) -> None:
    q.poly([(22, 30), (78, 30), (90, 94), (10, 94)], "p")
    q.rect((34, 8, 66, 32), "p", 6)
    q.line([(30, 30), (70, 30)], "b", 6)
    q.oval((34, 52, 66, 80), "g")


def s_farm2(q: Pen) -> None:
    q.line([(50, 76), (50, 36)], "g", 7)
    q.oval((10, 22, 50, 46), "g")
    q.oval((50, 10, 90, 36), "g")
    q.d.chord(q.box((4, 66, 96, 112)), 180, 360, fill=C["b"], outline=K, width=int(q.ow))


def s_house1(q: Pen) -> None:
    q.rect((40, 36, 94, 50), "y")
    q.rect((72, 48, 80, 66), "y")
    q.rect((86, 48, 94, 72), "y")
    q.oval((4, 22, 48, 66), "y")
    q.d.ellipse(q.box((18, 36, 34, 52)), fill=K)


def s_house2(q: Pen) -> None:
    for y in (70, 48, 26):
        q.rect((14, y, 86, y + 18), "o")
        q.oval((14, y - 10, 86, y + 10), "y")


def s_build(q: Pen) -> None:
    q.poly([(6, 40), (26, 20), (96, 20), (76, 40)], "N")
    q.poly([(76, 40), (96, 20), (96, 62), (76, 82)], "R")
    q.rect((6, 40, 76, 82), "r")


def s_sci1(q: Pen) -> None:
    q.rect((14, 6, 86, 94), "u", 6)
    q.rect((70, 12, 86, 88), "w")
    q.rect((28, 22, 60, 38), "y")


def s_sci2(q: Pen) -> None:
    q.poly(star(50, 54, 46, 20, 5), "y")


def s_boat(q: Pen) -> None:
    q.poly([(4, 62), (96, 62), (80, 90), (20, 90)], "B")
    q.line([(46, 6), (46, 62)], "b", 6)
    q.poly([(54, 8), (54, 54), (90, 54)], "w")


def s_hp(q: Pen) -> None:
    q.poly([(12, 6), (88, 6), (88, 46), (50, 96), (12, 46)], "r")
    q.rect((42, 18, 58, 70), "w", ol=False)
    q.rect((24, 34, 76, 50), "w", ol=False)


def s_tower(q: Pen) -> None:
    q.line([(50, 50), (50, 96)], "b", 12)
    q.poly([(50, 2), (86, 56), (14, 56)], "s")


def s_atk(q: Pen) -> None:
    q.poly([(90, 4), (96, 10), (40, 70), (30, 60)], "s")
    q.line([(16, 56), (44, 84)], "y", 9)
    q.line([(26, 74), (8, 92)], "b", 10)


DRAW = {name.rstrip("_"): fn for name, fn in globals().items() if callable(fn) and not name.startswith("_") and name not in ("circ", "star", "drop", "flame", "Pen", "read_branches", "big", "small", "main")}
DRAW["math"] = math_


def read_branches() -> dict:
    src = open(os.path.join(ROOT, "assets", "scripts", "balance.gd"), encoding="utf-8").read()
    out = {}
    for mt in re.finditer(r'"([a-z0-9_]+)": \{"name": "[^"]+", "desc": "[^"]*", "branch": "([a-z]*)"(.*)', src):
        out[mt.group(1)] = (mt.group(2), '"bonus"' in mt.group(3))
    return out


def big(tid: str, branch: str) -> Image.Image:
    bg, edge = BRANCH[branch]
    s = 128 * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = s / 2
    for r, col in [(c, (12, 12, 16)), (c * .9, edge), (c * .78, bg)]:
        d.polygon([(c, c - r), (c + r, c), (c, c + r), (c - r, c)], fill=col)
    d.polygon([(c, c - c * .78), (c + c * .78, c), (c - c * .78, c)], fill=tuple(min(255, int(v * 1.25 + 8)) for v in bg))  # 위쪽 밝은 면
    DRAW[tid](Pen(d, s * 0.29, s * 0.42))
    return img.resize((128, 128), Image.LANCZOS)


def small(tid: str, branch: str) -> Image.Image:
    bg, edge = BRANCH[branch]
    s = 64 * SS
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, s - 1, s - 1], radius=s * .22, fill=(12, 12, 16))
    d.rounded_rectangle([s * .06, s * .06, s * .94, s * .94], radius=s * .18, fill=edge)
    d.rounded_rectangle([s * .14, s * .14, s * .86, s * .86], radius=s * .12, fill=bg)
    DRAW[tid](Pen(d, s * 0.22, s * 0.56))
    return img.resize((64, 64), Image.LANCZOS)


def main() -> None:
    techs = read_branches()
    missing = set(techs) - set(DRAW)
    assert not missing, "그림이 없는 연구: %s" % missing
    os.makedirs(OUT, exist_ok=True)
    for tid, (branch, is_small) in techs.items():
        (small if is_small else big)(tid, branch).save(os.path.join(OUT, tid + ".png"))
    print("icons: %d" % len(techs))


if __name__ == "__main__":
    main()

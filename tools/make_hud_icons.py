"""HUD 아이콘 생성 (기획서 7.2): 자원·건설 카테고리·적 종류. 바탕 없이 도형만 그린 벡터풍.

실행: python tools/make_hud_icons.py  →  assets/ui/hud_icons/<이름>.png (64x64)
그림 도구(Pen 등)는 make_tech_icons.py의 것을 그대로 쓴다.
"""
import math
import os
from PIL import Image, ImageDraw

from make_tech_icons import Pen, circ, star, ROOT, SS

OUT = os.path.join(ROOT, "assets", "ui", "hud_icons")
SIZE = 64


def gold(q: Pen) -> None:
    q.oval((8, 8, 92, 92), "y")
    q.oval((24, 24, 76, 76), "o", ol=False)
    q.poly(star(50, 50, 20, 9, 4), "y", ol=False)


def food(q: Pen) -> None:  # 빵
    q.oval((6, 30, 94, 86), "N")
    for x in (30, 50, 70):
        q.line([(x - 6, 44), (x + 6, 60)], "B", 5, ol=False)


def pop(q: Pen) -> None:  # 사람
    q.oval((32, 6, 68, 42), "N")
    q.poly(circ(50, 96, 40, 180, 360), "u")


def build(q: Pen) -> None:  # 망치
    q.line([(30, 92), (62, 40)], "b", 12)
    q.poly([(50, 11), (94, 38), (82, 57), (38, 30)], "s")  # 손잡이에 수직인 네모 머리


def cat_commerce(q: Pen) -> None:  # 동전 더미
    for y in (66, 50, 34):
        q.oval((14, y, 86, y + 26), "y")
    q.oval((26, 38, 74, 56), "o", ol=False)


def cat_production(q: Pen) -> None:  # 밀
    q.line([(50, 96), (50, 30)], "G", 6)
    for i, y in enumerate((22, 38, 54)):
        q.oval((24, y, 48, y + 16), "y")
        q.oval((52, y, 76, y + 16), "y")
    q.oval((40, 4, 60, 26), "y")


def cat_military(q: Pen) -> None:  # 칼
    q.poly([(50, 0), (62, 12), (62, 66), (38, 66), (38, 12)], "s")
    q.rect((18, 62, 82, 76), "o")
    q.rect((42, 74, 58, 92), "b")
    q.oval((40, 88, 60, 100), "o")


def cat_naval(q: Pen) -> None:  # 배 키
    for a in range(0, 180, 45):
        dx, dy = 46 * math.cos(math.radians(a)), 46 * math.sin(math.radians(a))
        q.line([(50 - dx, 50 - dy), (50 + dx, 50 + dy)], "B", 8)
    q.ring((16, 16, 84, 84), "b", 10)
    q.oval((38, 38, 62, 62), "B")


def cat_science(q: Pen) -> None:  # 플라스크
    q.poly([(38, 6), (62, 6), (62, 36), (90, 92), (10, 92), (38, 36)], "w")
    q.poly([(24, 64), (76, 64), (88, 90), (12, 90)], "c", ol=False)
    q.rect((32, 2, 68, 12), "s")


def pirate(q: Pen) -> None:  # 두건 쓴 해골
    q.oval((18, 22, 82, 86), "w")
    q.poly(circ(50, 52, 34, 180, 360) + [(84, 40), (16, 40)], "r")
    q.oval((30, 50, 46, 66), "d", ol=False)
    q.oval((54, 50, 70, 66), "d", ol=False)
    q.rect((40, 74, 60, 84), "d", ol=False)


def crossbow(q: Pen) -> None:
    q.arc((8, 12, 92, 72), 200, 340, "b", 8)
    q.line([(14, 30), (50, 56), (86, 30)], "w", 2, ol=False)
    q.line([(50, 20), (50, 94)], "B", 9)
    q.poly([(50, 4), (60, 22), (40, 22)], "s")


def axe(q: Pen) -> None:
    q.line([(34, 96), (58, 10)], "b", 9)
    q.poly([(54, 14), (92, 6), (96, 50), (62, 40)], "s")


def shield(q: Pen) -> None:
    q.poly([(12, 10), (88, 10), (88, 50), (50, 94), (12, 50)], "u")
    q.poly([(44, 18), (56, 18), (56, 78), (50, 84), (44, 78)], "y", ol=False)


def captain(q: Pen) -> None:  # 삼각 모자
    q.oval((26, 40, 74, 90), "N")
    q.poly([(4, 46), (50, 6), (96, 46), (50, 36)], "d")
    q.poly(star(50, 24, 9, 4, 5), "w", ol=False)


DRAW = {f.__name__: f for f in (gold, food, pop, build, cat_commerce, cat_production, cat_military, cat_naval, cat_science, pirate, crossbow, axe, shield, captain)}


def render(fn) -> Image.Image:
    big = SIZE * SS
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    pad = big * 0.06
    fn(Pen(ImageDraw.Draw(img), pad, big - 2 * pad))
    return img.resize((SIZE, SIZE), Image.LANCZOS)


def main() -> None:
    os.makedirs(OUT, exist_ok=True)
    for name, fn in DRAW.items():
        render(fn).save(os.path.join(OUT, name + ".png"))
    assert len(os.listdir(OUT)) >= len(DRAW)  # 자체 점검: 아이콘 수
    print("HUD 아이콘 %d개 → %s" % (len(DRAW), OUT))


if __name__ == "__main__":
    main()

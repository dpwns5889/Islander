"""연구 아이콘 생성 (기획서 5.4): 핵심 노드 32x32 마름모, 작은 노드 16x16 네모.

실행: python tools/make_tech_icons.py  →  assets/ui/tech_icons/<연구 id>.png
그림은 아래 문자 격자(핵심 12x12, 작은 노드 8x8)로 정한다. '.'은 투명.
"""
import os
from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "tech_icons")

PAL = {
    "k": (26, 24, 30), "w": (236, 232, 220), "s": (170, 176, 186), "d": (96, 100, 112),
    "y": (244, 204, 72), "o": (226, 130, 48), "r": (204, 62, 52), "b": (140, 92, 52),
    "g": (110, 196, 80), "G": (56, 120, 52), "u": (70, 130, 210), "c": (140, 210, 240),
    "n": (196, 120, 60),
}
# 가지 색: (바탕, 테두리)
BRANCH = {
    "": ((58, 52, 46), (170, 150, 120)),
    "food": ((30, 54, 30), (120, 200, 90)),
    "gold": ((60, 48, 20), (236, 190, 70)),
    "science": ((24, 38, 68), (100, 160, 236)),
    "war": ((64, 26, 26), (226, 90, 80)),
}

BIG = {
    "settlement": """
.....kk.....
....krrk....
...krrrrk...
..krrrrrrk..
.krrrrrrrrk.
kkkkkkkkkkkk
.kwwwwwwwwk.
.kwbbwwkkwk.
.kwbbwwkuwk.
.kwbbwwkkwk.
.kwbbwwwwwk.
.kkkkkkkkkk.""",
    "toolmaking": """
............
...rr..rr...
..rrrrrrrr..
..rrwrrrwr..
.kkkkkkkkkk.
.kbybybybyk.
.kybybybybk.
..kbybybyk..
..kybybybk..
...kbybyk...
...kkkkkk...
............""",
    "irrigation": """
.....kk.....
....kuuk....
...kuccuk...
...kucuuk...
..kuuuuuuk..
..kuuuuuuk..
...kuuuuk...
....kkkk....
gg........gg
GGkkkkkkkkGG
GGkuuuuuukGG
GGkkkkkkkkGG""",
    "fishing": """
............
............
......kkk...
....kkcccck.
k..kccccckwk
kkkcccccccck
kuukccccccck
kkkuuuuuuuk.
k..kuuuuuk..
....kkkkk...
............
............""",
    "waterwheel": """
....bbbb....
..bb.bb.bb..
.b...bb...b.
.b...bb...b.
b....bb....b
bbbbbbbbbbbb
b....bb....b
.b...bb...b.
.b...bb...b.
..bb.bb.bb..
.uuuubbuuuu.
uuuuuuuuuuuu""",
    "tools": """
..s..s..s...
..s..s..s...
..s..s..s...
..ssssssss..
.....b......
.....b......
.....b......
.....b......
.....b......
.....b......
.....b......
.....b......""",
    "crop_rotation": """
y.y.y.y.y.y.
yyyyyyyyyyyy
gggggggggggg
bbbbbbbbbbbb
g.g.g.g.g.g.
gggggggggggg
bbbbbbbbbbbb
y.y.y.y.y.y.
yyyyyyyyyyyy
bbbbbbbbbbbb
g.g.g.g.g.g.
gggggggggggg""",
    "windmill": """
ww.......ww.
.ww.....ww..
..ww...ww...
...wwkww....
....kbk.....
...wwkww....
..wwkbbkww..
.ww.kbbk.ww.
ww.kbbbbk.ww
...kbbbbk...
..kbbkkbbk..
..kkkkkkkk..""",
    "math": """
bbbbbbbbbbbb
b..........b
bsrrsssssssb
b..........b
bssssyysyysb
b..........b
bsrsssssrrsb
b..........b
bsssyyssssyb
b..........b
bbbbbbbbbbbb
.b........b.""",
    "measures": """
.....yy.....
yyyyyyyyyyyy
.y...yy...y.
y.y..yy..y.y
y.y..yy..y.y
y..y.yy.y..y
yyyy.yy.yyyy
.....yy.....
.....yy.....
....yyyy....
...yyyyyy...
............""",
    "commerce": """
....kkkk....
.....bb.....
....kbbk....
...kbbbbk...
..kbbbbbbk..
.kbbbyybbbk.
.kbbybbbbbk.
.kbbbyybbbk.
.kbbbbbybbk.
.kbbbyybbbk.
..kbbbbbbk..
...kkkkkk...""",
    "construction": """
..ssssss....
..ssssss....
.....bb.....
.....bb.....
.....bb.....
.....bb.....
rrrkrrrkrrrr
kkkkkkkkkkkk
rkrrrkrrrkrr
kkkkkkkkkkkk
rrrkrrrkrrrr
kkkkkkkkkkkk""",
    "currency": """
...kkkkkk...
..kyyyyyyk..
.kyyooooyyk.
kyyoyyyyoyyk
kyoyyyyyyoyk
kyoyywwyyoyk
kyoyywwyyoyk
kyoyyyyyyoyk
kyyoyyyyoyyk
.kyyooooyyk.
..kyyyyyyk..
...kkkkkk...""",
    "banking": """
.....ss.....
...ssssss...
.ssssssssss.
ssssssssssss
.s.s.ss.s.s.
.s.s.ss.s.s.
.s.s.ss.s.s.
.s.s.ss.s.s.
.s.s.ss.s.s.
ssssssssssss
ssssssssssss
............""",
    "guilds": """
.k..........
.kyyyyyyyy..
.kyrrrrrry..
.kyrryyrry..
.kyrryyrry..
.kyrrrrrry..
.kyyrrrryy..
.k.yyrryy...
.k...yy.....
.k..........
.k..........
kkk.........""",
    "writing": """
.bbbbbbbbbb.
bwwwwwwwwwwb
.bbbbbbbbbb.
..wwwwwwww..
..wkkkkkkw..
..wwwwwwww..
..wkkkkkww..
..wwwwwwww..
..wkkkkkkw..
.bbbbbbbbbb.
bwwwwwwwwwwb
.bbbbbbbbbb.""",
    "philosophy": """
.....y......
....yoy.....
....yoy.....
.....y......
......kk....
.yyyyyyykk..
yyyyyyyyy.k.
.yyyyyyyy.k.
..yyyyyykk..
...yyyyy....
....kkk.....
............""",
    "shipbuilding": """
.....k......
.....k......
....wk......
...wwk......
..wwwk......
.wwwwk......
.....k......
bbbbbbbbbbbb
.bbbbbbbbbb.
..bbbbbbbb..
uuuuuuuuuuuu
.uu..uu..uu.""",
    "astronomy": """
....yyy.....
...yy.......
..yy....w...
..yy...www..
..yy....w...
..yy........
...yy.......
....yyy..w..
........www.
...w.....w..
..www.......
...w........""",
    "navigation": """
.....b......
.b...b...b..
..b.bbb.b...
...b...b....
..b.....b...
bbb..y..bbb.
..b.....b...
...b...b....
..b.bbb.b...
.b...b...b..
.....b......
............""",
    "education": """
............
.kkkk..kkkk.
kwwwwkkwwwwk
kwkkwkkwkkwk
kwwwwkkwwwwk
kwkkwkkwkkwk
kwwwwkkwwwwk
kwkkwkkwkkwk
kwwwwkkwwwwk
.kkkkkkkkkk.
.....kk.....
............""",
    "compass": """
...kkkkkk...
..kwwwwwwk..
.kwwwwrwwwk.
kwwwwrrwwwwk
kwwwwrrwwwwk
kwwwwkkwwwwk
kwwwwsswwwwk
kwwwwsswwwwk
kwwwwwswwwwk
.kwwwwwwwwk.
..kwwwwwwk..
...kkkkkk...""",
    "printing": """
.....kk.....
.....ss.....
.....ss.....
..ssssssss..
..ssssssss..
............
.kkkkkkkkkk.
.kwwwwwwwwk.
.kwkkwkkwwk.
.kwwwwwwwwk.
.kwkkkwkkwk.
.kkkkkkkkkk.""",
    "cartography": """
yyyyyyyyyyyy
ywwwwwwwwwwy
ywgggwwuuuwy
ywggwwwwuuwy
ywwwwrwwwwwy
ywwwrwrwwwwy
ywwwwrwwgwwy
ywuwwwwgggwy
ywuuwwwwggwy
ywwwwwwwwwwy
yyyyyyyyyyyy
............""",
    "mining": """
..sssssss...
.s...b...s..
s....b....s.
.....b......
.....b......
.....b......
.....b......
.....b......
.....b......
.....b......
.....b......
............""",
    "bronze": """
............
....nnnn....
...nyyyyn...
..nyyyyyyn..
.nnnnnnnnnn.
.nnnnnnnnnn.
............
....nnnn....
...nyyyyn...
..nyyyyyyn..
.nnnnnnnnnn.
.nnnnnnnnnn.""",
    "archery": """
bb..........
.bb.......ss
..b......sss
..b.....s.s.
...b...s....
...b..s.....
...b.s......
...bs.......
..sbb.......
.s.b........
s.b.........
bb..........""",
    "masonry": """
sssksssksssk
sssksssksssk
kkkkkkkkkkkk
skssskssskss
skssskssskss
kkkkkkkkkkkk
sssksssksssk
sssksssksssk
kkkkkkkkkkkk
skssskssskss
skssskssskss
kkkkkkkkkkkk""",
    "ironwork": """
............
............
.dddddddddd.
ddddddddddd.
..ddddddd...
....ddd.....
....ddd.....
...ddddd....
..ddddddd...
..ddddddd...
............
............""",
    "fortification": """
ss.ss.ss.ss.
sssssssssss.
.sssssssss..
.sssssssss..
.sssskksss..
.sssskksss..
.sssssssss..
.ssskkksss..
.sssk.ksss..
.sssk.ksss..
sssssssssss.
............""",
    "armor": """
....ssss....
..ssssssss..
.ssssssssss.
.ssssssssss.
.sskkkkkkss.
.sssskksssss
.sssskkssss.
.sss.kk.sss.
.ss..kk..ss.
.ss......ss.
............
............""",
    "furnace": """
.....r......
....rr......
....rrr.....
...rrorr....
..rrooorr...
..rooyoor...
.rrooyyorr..
.rooyyyyor..
.roooyyoor..
..rroooor...
...rrrrr....
............""",
    "engineering": """
............
.....ss.....
..s.ssss.s..
..ssssssss..
..sss..sss..
ssss....ssss
ssss....ssss
..sss..sss..
..ssssssss..
..s.ssss.s..
.....ss.....
............""",
    "drill": """
b..........b
.b........b.
..b......b..
.wwwwwwwwww.
wwwwwwwwwwww
rrrrrrrrrrrr
ryryryryryry
rryryryryryr
ryryryryryry
rrrrrrrrrrrr
.rrrrrrrrrr.
............""",
    "siege": """
..........kk
.........kbk
........bb..
.......bb...
......bb....
.....bb.....
....bb......
bbbbbbbbbbbb
.b..b..b..b.
kkk.....kkk.
kkk.....kkk.
............""",
}

SMALL = {
    "s_food": """
..kkkk..
.kbbbbk.
kbbbbbbk
kkkkkkkk
kbbbbbbk
kkkkkkkk
kbbbbbbk
.kkkkkk.""",
    "s_fish": """
wwwwwwww
w..w..ww
w..w..ww
wwwwwwww
w..w..ww
w..w..ww
wwwwwwww
........""",
    "s_farm1": """
..kkkk..
...bb...
..kbbk..
.kbbbbk.
kbbggbbk
kbggggbk
kbbbbbbk
.kkkkkk.""",
    "s_farm2": """
...gg...
.gggg...
.gg.g.gg
....ggg.
....g...
....g...
bbbbbbbb
.bbbbbb.""",
    "s_house1": """
........
.yyy....
y...y...
y...y...
.yyyyyyy
.....y.y
.....y.y
........""",
    "s_house2": """
.yyyyyy.
yooooooy
.yyyyyy.
yooooooy
.yyyyyy.
yooooooy
.yyyyyy.
........""",
    "s_build": """
........
rrrkrrrk
kkkkkkkk
rkrrrkrr
kkkkkkkk
rrrkrrrk
kkkkkkkk
........""",
    "s_sci1": """
.kkkkkk.
kuuuuuwk
kuuuuuwk
kuuyyuwk
kuuuuuwk
kuuuuuwk
kkkkkkwk
.kkkkkk.""",
    "s_sci2": """
....y...
....y...
...yyy..
yyyyyyyy
..yyyyy.
..yy.yy.
.y.....y
........""",
    "s_boat": """
...k....
...kw...
...kww..
...kwww.
...kwwww
...k....
bbbbbbb.
.bbbbb..""",
    "s_hp": """
ssssssss
srrrrrrs
srrwwrrs
srwwwwrs
srrwwrrs
.srrrrs.
..srrs..
...ss...""",
    "s_tower": """
...ss...
..ssss..
.ssssss.
ssssssss
...bb...
...bb...
...bb...
...bb...""",
    "s_atk": """
.......s
......ss
.....ss.
....ss..
.y.ss...
..yy....
.byy....
b..y....""",
}

BRANCH_OF = {}  # 연구 id → 가지, assets/scripts/balance.gd의 TECHS에서 읽는다 (기획서 5.4)


def read_branches() -> None:
    import re
    src = open(os.path.join(os.path.dirname(__file__), "..", "assets", "scripts", "balance.gd"), encoding="utf-8").read()
    for m in re.finditer(r'"([a-z0-9_]+)": \{"name": "[^"]+", "desc": "[^"]*", "branch": "([a-z]*)"', src):
        BRANCH_OF[m.group(1)] = m.group(2)


def grid(art: str, n: int) -> list:
    rows = [r for r in art.strip("\n").split("\n")][:n]
    rows = [(r + "." * n)[:n] for r in rows] + ["." * n] * (n - len(rows))
    return rows


def paint(img: Image.Image, art: str, n: int, off: int) -> None:
    for y, row in enumerate(grid(art, n)):
        for x, ch in enumerate(row):
            if ch in PAL:
                img.putpixel((off + x, off + y), PAL[ch] + (255,))


def big(tid: str) -> Image.Image:
    bg, edge = BRANCH[BRANCH_OF[tid]]
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    for y in range(32):
        for x in range(32):
            d = abs(x - 15.5) + abs(y - 15.5)
            if d <= 15.5:
                img.putpixel((x, y), ((12, 12, 16) if d > 14.5 else edge if d > 12.5 else bg) + (255,))
    paint(img, BIG[tid], 12, 10)
    return img


def small(tid: str) -> Image.Image:
    bg, edge = BRANCH[BRANCH_OF[tid]]
    img = Image.new("RGBA", (16, 16), (12, 12, 16, 255))
    for y in range(1, 15):
        for x in range(1, 15):
            img.putpixel((x, y), (edge if x in (1, 14) or y in (1, 14) else bg) + (255,))
    paint(img, SMALL[tid], 8, 4)
    return img


def main() -> None:
    read_branches()
    missing = set(BRANCH_OF) - set(BIG) - set(SMALL)
    assert not missing, "그림이 없는 연구: %s" % missing
    os.makedirs(OUT, exist_ok=True)
    for tid in BRANCH_OF:
        (small(tid) if tid in SMALL else big(tid)).save(os.path.join(OUT, tid + ".png"))
    print("아이콘 %d개" % len(BRANCH_OF))


if __name__ == "__main__":
    main()

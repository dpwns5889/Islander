class_name Balance
extends RefCounted
## 밸런스 수치 한 곳 (기획서 5장, 6장). 조정은 여기서만 한다.

const HOUSE: int = 1
const PORT: int = 2
const BARRACKS: int = 3
const MARKET: int = 4
const FARM: int = 5
const FISHERY: int = 6 ## 낚시터
const TRADING_POST: int = 7 ## 교역소
const TOWER: int = 9 ## 방어탑
const SHOOTING_RANGE: int = 13 ## 사격장 (원거리 병사 생산)
const LIBRARY: int = 10 ## 도서관 (임시명)
const LAB: int = 11 ## 연구소 (임시명)
const MINE: int = 12 ## 광산 (산 칸 전용)
const OBSERVATORY: int = 14 ## 천문대 (산 칸 전용, 과학)
const MANSION: int = 15 ## 저택 (집의 진화) (기획서 5.2.1)
const FARMSTEAD: int = 16 ## 농장 (밭의 진화)
const FISH_VILLAGE: int = 17 ## 어촌 (낚시터의 진화)
const SMELTER: int = 18 ## 제련소 (광산의 진화)
const FORTRESS: int = 19 ## 요새 (방어탑의 진화)
const SMITHY: int = 20 ## 대장간: 골드로 병사 공격·체력 강화 연구 (기획서 5.1.2)
const LIGHTHOUSE: int = 21 ## 등대: 시야, 해적선 알림
const SHIPYARD: int = 22 ## 조선소: 전함 생산 (물 위)
const ROAD: int = 23 ## 흙길: 유닛이 지나갈 수 있는 유일한 건물, 이동속도 + (기획서 5.1)
const STONE_ROAD: int = 24 ## 돌길 (흙길의 진화)
const MAX_LEVEL: int = 3
const UPGRADE_COST_RATE: Array[float] = [2.0, 3.0] ## 레벨 2·3으로 올리는 비용: 건설비의 이 배수 (기획서 5.2)
const EVOLVE_COST_RATE: float = 0.7 ## 기존 레벨 3 건물을 진화시키는 비용: 진화 건물 건설 비용의 이 비율 (기획서 5.2.1)

## cost: 건설 골드, hp: 체력(M3부터), sand: 모래 위 건설 가능 여부, sea: 인접 바다 필요 여부
## road: 길(유닛이 지나가고 해적이 노리지 않음), max_level: 최대 레벨(없으면 MAX_LEVEL), evolve_cost: 70% 규칙 대신 정한 진화 비용
const BUILDINGS: Dictionary = {
	HOUSE: {"name": "집", "cost": 20, "hp": 30, "sand": true, "sea": false, "evolves_to": MANSION, "model": "house", "color": Color(0.6, 0.4, 0.2)},
	PORT: {"name": "항구", "cost": 50, "hp": 50, "sand": true, "sea": true, "color": Color(0.15, 0.25, 0.6)},
	BARRACKS: {"name": "병영", "cost": 30, "hp": 60, "sand": true, "sea": false, "model": "barracks", "color": Color(0.45, 0.45, 0.5)},
	MARKET: {"name": "시장", "cost": 50, "hp": 40, "tech": "measures", "sand": true, "sea": false, "color": Color(0.85, 0.65, 0.1)},
	FARM: {"name": "밭", "cost": 25, "hp": 30, "sand": false, "sea": false, "evolves_to": FARMSTEAD, "model": "field", "color": Color(0.35, 0.55, 0.2)},
	FISHERY: {"name": "낚시터", "cost": 25, "hp": 30, "sand": true, "sea": false, "tech": "fishing", "on_water": true, "evolves_to": FISH_VILLAGE, "model": "fishery", "color": Color(0.2, 0.65, 0.75)},
	TRADING_POST: {"name": "교역소", "cost": 40, "hp": 40, "tech": "commerce", "sand": true, "sea": false, "on_water": true, "open_sea": true, "unique": true, "color": Color(0.7, 0.35, 0.75)},
	LIBRARY: {"name": "도서관", "cost": 40, "hp": 40, "tech": "writing", "sand": true, "sea": false, "evolves_to": LAB, "model": "library", "color": Color(0.55, 0.35, 0.65)},
	LAB: {"name": "대학", "cost": 80, "hp": 80, "tech": "education", "sand": true, "sea": false, "model": "university", "color": Color(0.25, 0.7, 0.6)},
	MINE: {"name": "광산", "cost": 60, "hp": 60, "tech": "mining", "sand": false, "sea": false, "mountain_only": true, "evolves_to": SMELTER, "model": "mine", "color": Color(0.5, 0.45, 0.4)},
	SHOOTING_RANGE: {"name": "사격장", "cost": 30, "hp": 60, "tech": "archery", "sand": false, "sea": false, "model": "archery_range", "color": Color(0.3, 0.5, 0.35)},
	OBSERVATORY: {"name": "천문대", "cost": 60, "hp": 60, "tech": "astronomy", "sand": false, "sea": false, "mountain_only": true, "model": "observatory", "color": Color(0.3, 0.3, 0.6)},
	TOWER: {"name": "방어탑", "cost": 40, "hp": 100, "tech": "archery", "sand": true, "sea": false, "evolves_to": FORTRESS, "model": "defense_tower", "color": Color(0.35, 0.4, 0.55)},
	MANSION: {"name": "저택", "cost": 40, "hp": 60, "tech": "currency", "sand": true, "sea": false, "color": Color(0.85, 0.6, 0.3)},
	FARMSTEAD: {"name": "농장", "cost": 50, "hp": 60, "tech": "crop_rotation", "sand": false, "sea": false, "color": Color(0.5, 0.75, 0.25)},
	FISH_VILLAGE: {"name": "어촌", "cost": 50, "hp": 60, "tech": "compass", "sand": true, "sea": false, "on_water": true, "color": Color(0.1, 0.45, 0.7)},
	SMELTER: {"name": "제련소", "cost": 120, "hp": 120, "tech": "furnace", "sand": false, "sea": false, "mountain_only": true, "color": Color(0.7, 0.4, 0.3)},
	SMITHY: {"name": "대장간", "cost": 50, "hp": 60, "tech": "bronze", "sand": true, "sea": false, "color": Color(0.4, 0.25, 0.2)},
	LIGHTHOUSE: {"name": "등대", "cost": 50, "hp": 40, "tech": "compass", "sand": true, "sea": true, "color": Color(0.95, 0.95, 0.85)},
	SHIPYARD: {"name": "조선소", "cost": 60, "hp": 60, "tech": "shipbuilding", "sand": true, "sea": false, "on_water": true, "color": Color(0.5, 0.35, 0.2)},
	ROAD: {"name": "흙길", "cost": 10, "hp": 10, "sand": true, "sea": false, "road": true, "max_level": 1, "evolves_to": STONE_ROAD, "color": Color(0.55, 0.42, 0.28)},
	STONE_ROAD: {"name": "돌길", "cost": 20, "hp": 10, "tech": "construction", "sand": true, "sea": false, "road": true, "max_level": 1, "evolve_cost": 20, "color": Color(0.62, 0.62, 0.6)},
	FORTRESS: {"name": "요새", "cost": 80, "hp": 200, "tech": "siege", "sand": true, "sea": false, "color": Color(0.5, 0.55, 0.8)},
}

## 건설 메뉴 카테고리 (아래에서 위로 펼쳐지는 드롭다운). 진화 건물은 목록에 없고 진화로만 얻는다 (기획서 5.2.1, 7.2)
const CATEGORIES: Array = [
	{"name": "생산", "ids": [ROAD, HOUSE, FARM, FISHERY, MINE]},
	{"name": "군사·해상", "ids": [BARRACKS, PORT, TOWER, SMITHY, SHIPYARD, LIGHTHOUSE]}, # 사격장은 보류: 원거리 분대도 병영이 만든다 (기획서 5.1)
	{"name": "상업", "ids": [MARKET, TRADING_POST]},
	{"name": "과학", "ids": [LIBRARY, OBSERVATORY]},
]

const U_GUARD: int = 0
const U_PIRATE: int = 1
const U_SHIP: int = 2
const U_BOAT: int = 3
const U_ARCHER: int = 4
const U_PIKE: int = 5 ## 파이크병
const U_CROSSBOW: int = 6 ## 석궁수 (적)
const U_AXE: int = 7 ## 도끼병 (적)
const U_SHIELD: int = 8 ## 방패병 (적)
const U_CAPTAIN: int = 9 ## 선장 (보스 라운드의 적)
const U_SPEAR: int = 10 ## 창병
const U_LONGBOW: int = 11 ## 장궁병
const U_ARBALEST: int = 12 ## 쇠뇌병
const U_SETTLER: int = 13 ## 개척자: 공격하지 않고 정착해 도시가 된다 (기획서 4장)
const U_GALLEY: int = 14 ## 전함: 갤리선 (조선소 레벨 1) (기획서 6장)
const U_DROMON: int = 15 ## 전함: 드로몬 (레벨 2)
const U_CARRACK: int = 16 ## 전함: 캐럭 (레벨 3)
const WARSHIP_KINDS: Array[int] = [U_GALLEY, U_DROMON, U_CARRACK] ## 바다로만 다니는 아군 전함
const ENEMY_KINDS: Array[int] = [U_PIRATE, U_CROSSBOW, U_AXE, U_SHIELD, U_CAPTAIN]
const SOLDIER_KINDS: Array[int] = [U_GUARD, U_SPEAR, U_PIKE, U_ARCHER, U_LONGBOW, U_ARBALEST, U_SETTLER] ## 아군 유닛 (개척자도 병사 목록에 든다)
const UNITS: Dictionary = {
	U_GUARD: {"name": "경비병", "hp": 30.0, "atk": 5.0, "speed": 1.5, "reach": 0.7, "color": Color(0.2, 0.4, 1.0)},
	U_PIRATE: {"name": "해적", "hp": 25.0, "atk": 2.0, "speed": 1.2, "reach": 0.7, "color": Color(0.15, 0.05, 0.1)},
	U_SHIP: {"name": "해적선", "hp": 60.0, "atk": 0.0, "speed": 2.0, "reach": 0.7, "color": Color(0.45, 0.3, 0.15)},
	U_BOAT: {"name": "보트", "hp": 1.0, "atk": 0.0, "speed": 2.5, "reach": 0.7, "color": Color(0.85, 0.75, 0.55)},
	U_ARCHER: {"name": "궁수", "hp": 20.0, "atk": 3.0, "speed": 1.5, "reach": 2.0, "ranged": true, "color": Color(0.2, 0.75, 0.3)},
	U_SPEAR: {"name": "창병", "hp": 40.0, "atk": 6.0, "speed": 1.5, "reach": 0.7, "color": Color(0.3, 0.55, 1.0)},
	U_PIKE: {"name": "파이크병", "hp": 55.0, "atk": 7.0, "speed": 2.0, "reach": 0.7, "color": Color(0.95, 0.55, 0.1)},
	U_LONGBOW: {"name": "장궁병", "hp": 25.0, "atk": 4.0, "speed": 1.5, "reach": 2.5, "ranged": true, "color": Color(0.3, 0.85, 0.4)},
	U_ARBALEST: {"name": "쇠뇌병", "hp": 25.0, "atk": 6.0, "speed": 1.5, "reach": 2.5, "ranged": true, "color": Color(0.1, 0.6, 0.45)},
	U_SETTLER: {"name": "개척자", "hp": 20.0, "atk": 0.0, "speed": 1.5, "reach": 0.7, "color": Color(0.95, 0.85, 0.3)},
	U_GALLEY: {"name": "갤리선", "hp": 60.0, "atk": 4.0, "speed": 3.0, "reach": 2.0, "ranged": true, "color": Color(0.55, 0.75, 0.95)},
	U_DROMON: {"name": "드로몬", "hp": 90.0, "atk": 6.0, "speed": 3.0, "reach": 2.0, "ranged": true, "color": Color(0.35, 0.6, 0.95)},
	U_CARRACK: {"name": "캐럭", "hp": 130.0, "atk": 8.0, "speed": 3.0, "reach": 2.0, "ranged": true, "color": Color(0.15, 0.4, 0.9)},
	U_CROSSBOW: {"name": "석궁수", "hp": 18.0, "atk": 3.0, "speed": 1.1, "reach": 1.8, "ranged": true, "color": Color(0.55, 0.15, 0.3)},
	U_AXE: {"name": "도끼병", "hp": 40.0, "atk": 4.0, "speed": 1.2, "reach": 0.7, "color": Color(0.45, 0.1, 0.1)},
	U_SHIELD: {"name": "방패병", "hp": 100.0, "atk": 2.0, "speed": 0.9, "reach": 0.7, "color": Color(0.3, 0.3, 0.35)},
	U_CAPTAIN: {"name": "선장", "hp": 80.0, "atk": 5.0, "speed": 1.1, "reach": 0.7, "color": Color(0.7, 0.05, 0.05)},
}
const UNIT_SCALE: Dictionary = {U_AXE: 1.1, U_SHIELD: 1.25, U_CAPTAIN: 1.6} ## 강한 적은 더 크게 그린다
const ENEMY_FIRST_WAVE: Dictionary = {U_CROSSBOW: 5, U_AXE: 8, U_SHIELD: 12, U_CAPTAIN: 10} ## 새 적이 처음 나오는 웨이브 (기획서 6장)

## 웨이브의 총 전투력(예산): 기준점 [웨이브, 점수]. 사이는 선형으로 잇고 반올림. 보스 라운드는 선장 점수가 따로 더해진다 (기획서 6장)
const ENEMY_BUDGET: Array = [[1, 2], [4, 3], [7, 6], [10, 12], [15, 30], [20, 52], [25, 80], [30, 110]]
const ENEMY_POWER: Dictionary = {U_PIRATE: 1, U_CROSSBOW: 1, U_AXE: 3, U_SHIELD: 4, U_CAPTAIN: 8} ## 적 한 명의 전투력 점수
const ENEMY_DRAW_ORDER: Array[int] = [U_SHIELD, U_AXE, U_CROSSBOW, U_PIRATE] ## 상륙 순서(강한 적이 먼저)
const HEAVY_POWER: int = 3 ## 이 점수 이상인 적은 뽑힐 가중치가 절반이다
const NEW_KIND_GUARANTEE: int = 3 ## 새 종류는 처음 나온 웨이브부터 이 웨이브 수 동안 최소 1명이 반드시 나온다
const CAPTAINS: Dictionary = {10: 1, 20: 2, 30: 2} ## 보스 라운드의 선장 수
const TOWER_ATK_LV: Array[float] = [4.0, 6.0, 8.0]
const TOWER_RANGE_LV: Array[float] = [3.0, 3.5, 4.0]
const FORTRESS_ATK_LV: Array[float] = [11.0, 13.0, 16.0] ## 요새 (기획서 5.2.1)
const FORTRESS_RANGE_LV: Array[float] = [4.5, 4.75, 5.0]
const TOWER_INTERVAL: float = 1.0
const HQ_HP: float = 100.0
const HQ_MODEL: String = "castle" ## 본부 모델: 레벨 구분 없이 놓을 때 번호를 무작위로 고른다 (기획서 7.2)
const HQ_LOSS_RATE: float = 0.3 ## 본부가 파괴될 때마다 줄어드는 골드·식량 비율
const BUILDING_EDGE: float = 0.5 ## 건물 칸 중심에서 가장자리까지 (건물 공격 거리는 가장자리부터 잰다) (기획서 6장)
const UNIT_GAP: float = 0.3 ## 유닛끼리 이 거리보다 가까우면 서로 밀어낸다
const LUNGE_TIME: float = 0.22 ## 공격할 때 앞으로 약진했다 돌아오는 시간(초)
const LUNGE_DIST: float = 0.35 ## 약진하는 거리(칸)
const GUARD_RANGE: float = 5.0 ## 명령 없는 병사가 자동으로 상대하는 적의 거리(칸, 자기 위치 기준) (기획서 6장)
const AGGRO_RANGE: float = 2.5 ## 집결지가 있을 때 병사가 이 거리 안의 적만 상대한다
const BATTLE_SPEEDS: Array[int] = [1, 2, 4] ## 전투 배속
const ATTACK_INTERVAL: float = 1.0
const PIRATES_PER_SHIP: int = 3
const MIN_PIRATES_PER_SHIP: int = 2 ## 해적선 한 척의 최소 인원. 한 명만 타고 오는 배는 없다 (기획서 6장)
const SHIP_SPAWN_TIME: float = 2.0 ## 모든 해적선이 이 시간(초) 안에 나타난다 (기획서 6장)
const HQ_GUARDS: int = 2 ## 시작 경비병 수. 첫 도시를 세울 때 한 번만 나온다 (기획서 2장)
## 유닛 생산: 버튼 한 번에 1명(척), 골드만 든다. 병종은 생산을 시작할 때의 병영 레벨로 정한다 (기획서 6장)
const TRAIN: Dictionary = {
	"melee": {"name": "근접", "units": [U_GUARD, U_SPEAR, U_PIKE], "gold": 10, "time": 10.0},
	"ranged": {"name": "원거리", "units": [U_ARCHER, U_LONGBOW, U_ARBALEST], "gold": 15, "time": 15.0, "tech": "archery"},
	"naval": {"name": "전함", "units": [U_GALLEY, U_DROMON, U_CARRACK], "gold": 40, "time": 30.0, "tech": "shipbuilding", "building": SHIPYARD, "naval": true},
}
const TRAIN_QUEUE: int = 5 ## 병영마다 대기열 칸 수
const POP_BASE: int = 12 ## 첫 도시일 때 인구 상한 (시작 경비병 포함)
const POP_PER_CITY: int = 6 ## 도시가 하나 늘 때마다 인구 상한 +6
const POP_PER_CITY_LEVEL: int = 1 ## 도시마다 레벨 2부터 레벨당 인구 상한 +1
const POP_MAX: int = 60
const GROUP_COUNT: int = 9 ## 부대 번호 1~9
## 개척자 (기획서 4장)
const SETTLER_COST: Vector2i = Vector2i(30, 30) ## 기본 비용 (골드, 식량)
const SETTLER_COST_RATE: float = 0.5 ## 도시가 하나 늘 때마다 비용 +50%
const SETTLER_TIME: float = 30.0 ## 생산 시간(게임 초), 도시마다 한 번에 1명
const CITY_MIN_DIST: int = 4 ## 다른 도시와 떨어져야 하는 거리(가로·세로 차이 중 큰 값)
## 안개·유적지·미니맵 (기획서 3장, 7.2)
const VISION_RANGE: float = 4.0 ## 유닛(분대·개척자) 주변 이 거리(칸) 안을 밝힌다
const RUIN_COUNT: int = 12 ## 유적지 수 (평원·사막 모래 칸)
const RUIN_GOLD: Vector2i = Vector2i(60, 100) ## 유적지 골드 보상 범위
const RUIN_RELIC_CHANCE: float = 0.1 ## 유적지에서 유물을 얻을 확률 (다 모았으면 골드) (기획서 3장, 5.7)
const RUIN_RP_CHANCE: float = 0.3 ## 연구포인트 +1을 줄 확률 (나머지 60%는 골드)
const FOG_COLOR: Color = Color(0.2, 0.22, 0.28) ## 밝히지 않은 칸
const MINIMAP_SIZE: float = 200.0 ## 미니맵 한 변(논리 픽셀)
const GROUP_DOUBLE_TAP: float = 0.4 ## 숫자키를 이 시간(초) 안에 두 번 누르면 카메라가 부대로 간다
## 실시간 진행 (기획서 2장). 모두 게임 시간(초)이라 배속을 따른다
const PRODUCTION_TICK: float = 10.0 ## 이 간격마다 골드·식량·연구수치를 받는다
const WAVE_FIRST_DELAY: float = 60.0 ## 첫 웨이브가 오기까지
const WAVE_INTERVAL: float = 60.0 ## 그 뒤 웨이브 간격
const BUILD_TIME: float = 10.0 ## 건설·레벨업·진화 공사 시간 (기획서 5.1.1)
const CALL_WAVE_GOLD: float = 0.5 ## 웨이브를 앞당겨 부르면 남은 1초당 받는 골드(내림) (기획서 9.1)
const VICTORY_SAFETY: float = 300.0 ## 마지막 웨이브가 온 뒤 적이 막혀 남아도 이 시간이 지나면 정리하고 승리 (기획서 9.1)
const REPAIR_TIME: float = 5.0 ## 수리하면 이 시간에 걸쳐 체력이 찬다 (기획서 5.2.2)
const REPAIR_ENEMY_RANGE: float = 3.0 ## 이 거리(칸) 안에 적이 있으면 수리할 수 없다
const COMBAT_PITCH: float = 35.0 ## 카메라 시작 기울기(도): 쿼터뷰 하나 (기획서 7.2)
const COMBAT_YAW: float = 45.0 ## 카메라 시작 좌우 회전(도)
const CAM_PITCH_MIN: float = 35.0 ## 좌클릭 드래그로 기울일 수 있는 범위(도) (기획서 7.2)
const CAM_PITCH_MAX: float = 90.0
const CAM_ROTATE_SENS: float = 0.3 ## 좌클릭 드래그 1픽셀당 회전 각도(도)
const CAM_DRAG_THRESHOLD: float = 6.0 ## 좌클릭을 이 거리(논리 픽셀) 넘게 끌면 회전, 아니면 클릭 (기획서 7.2)
const EDGE_PAN_MARGIN: float = 12.0 ## 화면 가장자리 이 폭(논리 픽셀) 안에 마우스가 있으면 카메라가 움직인다 (기획서 7.2, 9.1)
const EDGE_PAN_SPEED: float = 1.0 ## 가장자리 이동 속도: 1초에 화면 세로 크기의 이 배수만큼
const PIXEL_HEIGHT: int = 360 ## 도트 화면의 세로 픽셀 수. 1080p는 3배, 1440p는 4배로 정수 배 확대된다 (기획서 7.2)
const ZOOM_MIN: float = 0.4 ## 휠 최대 확대 배율 (기획서 7.2, 9.1)
const ZOOM_MAX: float = 3.0 ## 휠 최대 축소 배율 (넓은 맵을 멀리서 본다)
const ZOOM_START: float = 3.0 ## 시작 위치를 고를 때의 배율
const ZOOM_STEP: float = 0.9 ## 휠 한 칸당 배율
const COMBAT_CAM_SIZE: float = 13.5 ## 배율 1일 때 카메라에 세로로 담기는 크기 (기획서 7.2)

const HQ_LEVEL_FOOD: Array[int] = [5, 12, 22, 35, 50, 70, 95, 125, 160, 200, 245, 295, 350, 410, 475, 545, 620, 700, 785] ## 본부 레벨 2~20이 되는 식량 누적량. 그 뒤는 hq_level_food가 이어 계산한다 (기획서 5.3)
const HQ_LEVEL_FOOD_STEP: int = 5 ## 레벨 20 이후 레벨마다 늘어나는 필요 식량의 증가폭(마지막 구간 85에서 +5씩)


## 본부 레벨 lv에서 lv+1이 되는 식량 누적량. 최고 레벨은 없다 (기획서 5.3)
static func hq_level_food(lv: int) -> int:
	if lv - 1 < HQ_LEVEL_FOOD.size():
		return HQ_LEVEL_FOOD[lv - 1]
	var n: int = lv - HQ_LEVEL_FOOD.size() # 표 다음 몇 번째 레벨인지
	var last: int = HQ_LEVEL_FOOD[-1]
	var step: int = HQ_LEVEL_FOOD[-1] - HQ_LEVEL_FOOD[-2]
	return last + n * step + HQ_LEVEL_FOOD_STEP * n * (n + 1) / 2
const TERRITORY_SQUARE_CHANCE: float = 0.6 ## 영역 확장 때 정사각형 우선으로 고를 확률 (나머지는 무작위) (기획서 5.3)
const TERRITORY_START_RADIUS: int = 1 ## 본부 영역의 시작 크기: 본부 칸 주변 이 거리까지 (3x3) (기획서 5.3)

const EXPLORE_GOLD_MIN: int = 60 ## 유적지 보상 골드 (기획서 3장, R5에서 다시 씀)
const EXPLORE_GOLD_MAX: int = 100
const EXPLORE_RP_CHANCE: float = 0.3 ## 골드 대신 연구포인트 +1을 얻을 확률

## 맵 생성 (기획서 3장, 9.1)
const MAP_SIZE: int = 96 ## 맵 한 변 칸 수
const MAP_EDGE_SEA: int = 4 ## 맵 가장자리에서 항상 바다인 폭
const MAP_LAND_RATIO: float = 0.35 ## 가장자리 안쪽 칸 중 땅 비율
const MAP_NOISE_FREQ: float = 0.045 ## 섬 노이즈 주파수 (낮을수록 큰 섬)
const MAP_MIN_ISLAND: int = 10 ## 이보다 작은 섬은 바다로 지운다
const MAP_FOREST_RATIO: float = 0.15 ## 해안이 아닌 땅 중 숲 비율
const MAP_MOUNTAIN_RATIO: float = 0.08 ## 해안이 아닌 땅 중 산 비율
const MAP_DESERT_FREQ: float = 0.02 ## 사막 지대 노이즈 주파수 (낮을수록 큰 덩어리)
const MAP_DESERT_RATE: float = 0.15 ## 해안이 아닌 땅 중 사막 지대 비율. 그 안의 평원·숲은 모래가 된다
const MAP_RIVER_COUNT: int = 4 ## 산에서 바다로 흐르는 강 수
const MAP_RIVER_MIN: int = 4 ## 강 길이(칸) 최소
const MAP_RIVER_MAX: int = 20 ## 강 길이(칸) 최대
const MAP_RIVER_TRIES: int = 200 ## 강 자리를 찾는 시도 횟수 상한
const START_ISLAND_PLAINS: int = 30 ## 첫 도시는 평원이 이만큼 이상인 섬의 평원 칸에만 세운다
const FOREST_SPEED: float = 0.7 ## 숲 위 이동속도 배율 (아군·적 모두) (기획서 3장)
const SEA_CROSS_SPEED: float = 0.4 ## 바닷길이 막혔을 때 해적이 바다 칸을 걸어 건너는 속도 배율 (기획서 6장)
const RIVER_SPEED: float = 0.4 ## 강 위 이동속도 배율 (아군·적 모두) (기획서 3장)
const RIVER_ROAD_COST_MULT: int = 2 ## 강 위 길(다리) 건설비 배율 (기획서 5.1)
const ROAD_SPEED: Dictionary = {ROAD: 1.2, STONE_ROAD: 1.4} ## 길 위 이동속도 배율: 지형 배율 대신 쓴다 (아군·적 모두) (기획서 5.1)
const SAND_HP_RATE: float = 0.5 ## 모래 위 건물·도시의 최대 체력 배율 (기획서 3장)
const RIVER_FARM_BONUS: float = 0.2 ## 강과 4방향으로 닿은 밭·농장 식량 보너스 (농기구·풍차와 더한다) (기획서 3장)
const FOREST_BUILD_RATE: float = 2.0 ## 숲 위 건설·레벨업·진화 시간 배율 (기획서 3장)
## 산에 지을 수 있는 건물 (평원·숲은 땅 건물 전부, 모래는 건물의 sand 값) (기획서 3장)
const MOUNTAIN_BUILDINGS: Array[int] = [TOWER, FORTRESS, MINE, SMELTER, OBSERVATORY]
const MINE_GOLD_LV: Array[int] = [10, 16, 24] ## 광산 정산 골드 (기획서 5.1)
const SMELTER_GOLD_LV: Array[int] = [34, 41, 48] ## 제련소 정산 골드 (기획서 5.2.1)
const HQ_BASE_GOLD: int = 10 ## 살아 있는 본부마다 웨이브 정산 때 받는 기본 골드 (기획서 5.1)

const WIN_WAVE: int = 30 ## 이 웨이브를 이기면 승리 화면 (이후 무한 모드로 계속할 수 있다) (기획서 9.1)
const ENEMY_CITY_RATE: float = 0.15 ## 도시가 하나 늘 때마다 적 체력·공격 증가량 (기획서 6장)
const START_GOLD: int = 50
const START_FOOD: int = 20

## 건물 레벨별 수치 (인덱스 0 = 레벨 1) (기획서 5.2)
const HP_MULT: Array[float] = [1.0, 1.5, 2.0]
## 파손과 수리 (기획서 5.2.2)
const DMG_STAGE1: float = 0.6 ## 체력 비율이 이 이하면 파손 1단계
const DMG_STAGE2: float = 0.3 ## 이 이하면 파손 2단계
const DMG_PERF: Array[float] = [1.0, 0.75, 0.5] ## 파손 단계별 건물 성능
const SOLDIER_DMG_FLOOR: float = 0.5 ## 병영 병사 능력 = 이 값 + (1 - 이 값) × 건물 체력 비율
const REPAIR_RATE: float = 0.5 ## 건물 수리비 = 투자 골드 × 잃은 체력 비율 × 이 값
const HQ_REPAIR_COST: int = 50 ## 본부 수리비 = 이 값 × 잃은 체력 비율
const HOUSE_GOLD_LV: Array[int] = [3, 5, 7]
const MANSION_GOLD_LV: Array[int] = [17, 21, 24] ## 저택 정산 골드 (기획서 5.2.1)
const FARM_FOOD_LV: Array[int] = [5, 8, 12]
const FARMSTEAD_FOOD_LV: Array[int] = [17, 20, 24] ## 농장 정산 식량 (기획서 5.2.1)
const PORT_CAPACITY_LV: Array[int] = [4, 6, 8]
const TOOLMAKING_FOOD: int = 2 ## 도구 연구: 정산 식량 +2 (기획서 5.4)
const ENGINEERING_UPGRADE_DISCOUNT: float = 0.2 ## 공학 연구: 건물 레벨업 비용 -20%
const CURRENCY_GOLD_MULT: float = 1.2 ## 화폐 연구: 정산 골드 ×1.2
const BOAT_SPEED_LV: Array[float] = [1.0, 1.0, 1.3]
const FISHERY_MULT_LV: Array[float] = [1.0, 1.5, 2.0]
const FISH_VILLAGE_MULT_LV: Array[float] = [2.8, 3.4, 4.0] ## 어촌 식량 배율 (기획서 5.2.1)
const FISH_CAP: int = 40
const FISH_BASE: int = 3
const FISH_DIV: int = 6
const FISH_MAX: int = 9
const TRADE_FIRST_DELAY: float = 120.0 ## 교역소를 지은 뒤 거래 NPC가 처음 오기까지(초) (기획서 5.6)
const TRADE_INTERVAL: float = 360.0 ## 그 뒤 방문 간격(초)
const TRADE_STAY: float = 60.0 ## 한 번 오면 머무는 시간(초)
const RELIC_PRICE: int = 500 ## 교역 NPC에게 유물 하나를 사는 골드 (방문당 1개) (기획서 5.6)
## 유물: 판 끝까지 유지되는 보너스. grade는 RELIC_GRADE_NAMES 번호. 이름은 임시, color는 아이콘이 없을 때의 칸 색 (기획서 5.7)
const RELICS: Dictionary = {
	"gold_pouch": {"grade": 0, "name": "금화 주머니", "desc": "생산 골드 +10%", "color": Color(0.85, 0.7, 0.2)},
	"horn": {"grade": 0, "name": "풍요의 뿔", "desc": "생산 식량 +10%", "color": Color(0.45, 0.7, 0.25)},
	"scroll": {"grade": 1, "name": "고대 두루마리", "desc": "생산 틱마다 연구수치 +1", "color": Color(0.55, 0.4, 0.75)},
	"banner": {"grade": 1, "name": "전사의 깃발", "desc": "모든 병사 공격 +10%", "color": Color(0.8, 0.25, 0.2)},
	"amulet": {"grade": 1, "name": "수호의 부적", "desc": "모든 병사 체력 +10%", "color": Color(0.25, 0.5, 0.85)},
	"guild_seal": {"grade": 1, "name": "장인 조합 인장", "desc": "확장한 건물의 이어짐 보너스 칸마다 +10%", "color": Color(0.8, 0.6, 0.3)},
	"hawk_eye": {"grade": 0, "name": "매의 눈", "desc": "방어탑·요새 사거리 +0.5칸", "color": Color(0.6, 0.55, 0.45)},
	"wall_stone": {"grade": 0, "name": "성벽의 돌", "desc": "건물·도시 최대 체력 +15%", "color": Color(0.5, 0.5, 0.55)},
	"hammer": {"grade": 1, "name": "장인의 망치", "desc": "건설·레벨업·진화 시간 -20%", "color": Color(0.7, 0.45, 0.25)},
	"tools_kit": {"grade": 0, "name": "수리공의 도구", "desc": "수리비 -30%", "color": Color(0.35, 0.6, 0.55)},
	"compass": {"grade": 0, "name": "항해 나침반", "desc": "아군 이동속도 +10%", "color": Color(0.2, 0.65, 0.8)},
	"bounty": {"grade": 2, "name": "해적의 현상금", "desc": "웨이브 적 +20%, 생산 골드 +40%", "color": Color(0.75, 0.15, 0.3)},
	"war_drum": {"grade": 2, "name": "징병관의 북", "desc": "유닛 비용 +50%, 생산 시간 −30%", "color": Color(0.55, 0.3, 0.15)},
}
const RELIC_GRADE_NAMES: Array[String] = ["일반", "희귀", "전설"] ## 유물 등급 (기획서 5.7)
const RELIC_GRADE_WEIGHTS: Array[float] = [0.6, 0.3, 0.1] ## 교역 NPC에서 등급이 나올 비율. 유적지는 희귀까지만
const RUIN_RELIC_MAX_GRADE: int = 1
const RELIC_BOUNTY_BUDGET_MULT: float = 1.2 ## 해적의 현상금: 웨이브 예산 ×1.2 (선장 제외, 반올림)
const RELIC_BOUNTY_GOLD_MULT: float = 1.4
const RELIC_DRUM_COST_MULT: float = 1.5 ## 징병관의 북: 유닛 생산 비용 ×1.5 (올림, 전함 제외)
const RELIC_DRUM_TIME_MULT: float = 0.7 ## 징병관의 북: 유닛 생산 시간 −30%
const RELIC_GOLD_MULT: float = 1.1
const RELIC_FOOD_MULT: float = 1.1
const RELIC_RESEARCH: int = 1
const RELIC_ATK_MULT: float = 1.1
const RELIC_HP_MULT: float = 1.1
const RELIC_TOWER_RANGE: float = 0.5
const RELIC_BUILDING_HP_MULT: float = 1.15
const RELIC_BUILD_TIME_MULT: float = 0.8
const RELIC_REPAIR_MULT: float = 0.7
const RELIC_SPEED_MULT: float = 1.1
const MARKET_HOUSE_BONUS_LV: Array[float] = [0.25, 0.4, 0.6] ## 시장과 4방향으로 붙은 집의 정산 골드 보너스 (기획서 5.1)
const LIBRARY_RESEARCH_LV: Array[int] = [3, 4, 5] ## 웨이브 정산 때 얻는 연구수치 (기획서 5.4)
const LAB_RESEARCH_LV: Array[int] = [6, 7, 9] ## 대학 (기획서 5.2.1)
const OBSERVATORY_RESEARCH_LV: Array[int] = [4, 6, 8] ## 천문학 보너스 +1이 이미 들어간 값 (기획서 5.4)
const RESEARCH_FIRST: int = 15 ## 첫 연구포인트에 필요한 연구수치 (기획서 5.4)
const RESEARCH_STEP: float = 0.15 ## 포인트를 얻을 때마다 다음 기준이 이만큼 늘어난다(내림, 25웨이브 무렵 트리 전부)
const HQ_RESEARCH: int = 1 ## 살아 있는 본부마다 정산 때 받는 연구수치


## 연구 (가지식 트리, POE식): 가운데 정착에서 네 가지가 뻗는다. 노드마다 부모 하나, 비용은 깊이로 정한다 (기획서 5.4)
## branch: 가지(food·gold·science·war, 정착은 ""), pre: 부모 [하나], bonus: 작은 노드(◦)의 효과 (키 → 값, tech_bonus로 더한다)
const TECHS: Dictionary = {
	"settlement": {"name": "정착", "desc": "집 레벨 2", "branch": "", "pre": []},
	"toolmaking": {"name": "채집", "desc": "생산 틱 식량 +2", "branch": "food", "pre": ["settlement"]},
	"irrigation": {"name": "관개", "desc": "밭 레벨 2, 밭·농장 식량 +10%", "branch": "food", "pre": ["toolmaking"]},
	"fishing": {"name": "낚시", "desc": "낚시터 해금", "branch": "food", "pre": ["toolmaking"]},
	"waterwheel": {"name": "물레방아", "desc": "밭 레벨 3", "branch": "food", "pre": ["irrigation"]},
	"s_food": {"name": "◦ 저장고", "desc": "생산 틱 식량 +1", "branch": "food", "pre": ["irrigation"], "bonus": {"food_tick": 1.0}},
	"s_fish": {"name": "◦ 그물", "desc": "낚시터·어촌 식량 +5%", "branch": "food", "pre": ["fishing"], "bonus": {"fish": 0.05}},
	"s_farm1": {"name": "◦ 비료", "desc": "밭·농장 식량 +5%", "branch": "food", "pre": ["waterwheel"], "bonus": {"farm": 0.05}},
	"tools": {"name": "농기구", "desc": "밭·농장 식량 +20%", "branch": "food", "pre": ["waterwheel"]},
	"crop_rotation": {"name": "대규모 경작", "desc": "농장 진화", "branch": "food", "pre": ["tools"]},
	"s_farm2": {"name": "◦ 개간", "desc": "밭·농장 식량 +5%", "branch": "food", "pre": ["tools"], "bonus": {"farm": 0.05}},
	"windmill": {"name": "풍차", "desc": "밭·농장 식량 +50%", "branch": "food", "pre": ["crop_rotation"]},
	"math": {"name": "수학", "desc": "집 골드 +20%", "branch": "gold", "pre": ["settlement"]},
	"measures": {"name": "물물교환", "desc": "시장 해금, 집 레벨 3", "branch": "gold", "pre": ["math"]},
	"s_house1": {"name": "◦ 임대", "desc": "집·저택 골드 +5%", "branch": "gold", "pre": ["math"], "bonus": {"house": 0.05}},
	"commerce": {"name": "상업", "desc": "교역소 해금, 시장 레벨 2", "branch": "gold", "pre": ["measures"]},
	"construction": {"name": "건축", "desc": "건설·레벨업·진화 시간 -20%, 돌길 진화", "branch": "gold", "pre": ["measures"]},
	"currency": {"name": "화폐", "desc": "저택 진화, 시장 레벨 3, 생산 골드 +20%", "branch": "gold", "pre": ["commerce"]},
	"s_build": {"name": "◦ 규격 자재", "desc": "건설비 -3%", "branch": "gold", "pre": ["construction"], "bonus": {"build_cost": 0.03}},
	"banking": {"name": "은행", "desc": "교역소 레벨 2, 생산 골드 +15%", "branch": "gold", "pre": ["currency"]},
	"s_house2": {"name": "◦ 세금", "desc": "집·저택 골드 +5%", "branch": "gold", "pre": ["currency"], "bonus": {"house": 0.05}},
	"guilds": {"name": "길드", "desc": "교역소 레벨 3, 건설비 -15%", "branch": "gold", "pre": ["banking"]},
	"writing": {"name": "문자", "desc": "도서관 해금", "branch": "science", "pre": ["settlement"]},
	"philosophy": {"name": "철학", "desc": "도서관 레벨 2, 도시마다 연구수치 +1", "branch": "science", "pre": ["writing"]},
	"shipbuilding": {"name": "조선", "desc": "조선소 해금, 낚시터·항구 레벨 2", "branch": "science", "pre": ["writing"]},
	"s_sci1": {"name": "◦ 기록 보관", "desc": "연구수치 +5%", "branch": "science", "pre": ["writing"], "bonus": {"science": 0.05}},
	"astronomy": {"name": "천문학", "desc": "천문대 해금, 도서관 레벨 3", "branch": "science", "pre": ["philosophy"]},
	"navigation": {"name": "항해술", "desc": "낚시터·항구 레벨 3, 보트 속도 +25%, 교역 NPC +30초", "branch": "science", "pre": ["shipbuilding"]},
	"education": {"name": "교육", "desc": "대학 진화, 천문대 레벨 2", "branch": "science", "pre": ["astronomy"]},
	"s_sci2": {"name": "◦ 관측 일지", "desc": "연구수치 +5%", "branch": "science", "pre": ["astronomy"], "bonus": {"science": 0.05}},
	"compass": {"name": "나침반", "desc": "등대 해금, 어촌 진화", "branch": "science", "pre": ["navigation"]},
	"s_boat": {"name": "◦ 돛", "desc": "보트 이동속도 +10%", "branch": "science", "pre": ["navigation"], "bonus": {"boat": 0.1}},
	"printing": {"name": "인쇄술", "desc": "천문대 레벨 3, 과학 건물 연구수치 +30%", "branch": "science", "pre": ["education"]},
	"cartography": {"name": "지도 제작", "desc": "유닛 시야 +1칸, 남은 유적지를 미니맵에 표시", "branch": "science", "pre": ["compass"]},
	"mining": {"name": "채광", "desc": "광산 해금", "branch": "war", "pre": ["settlement"]},
	"bronze": {"name": "청동 주조", "desc": "대장간 해금, 병영 레벨 2", "branch": "war", "pre": ["mining"]},
	"archery": {"name": "궁술", "desc": "방어탑·원거리 유닛 해금", "branch": "war", "pre": ["mining"]},
	"masonry": {"name": "석공", "desc": "광산 레벨 2, 건물·도시 최대 체력 +10%", "branch": "war", "pre": ["mining"]},
	"ironwork": {"name": "철기 제작", "desc": "병영·광산 레벨 3", "branch": "war", "pre": ["bronze"]},
	"s_hp": {"name": "◦ 방패", "desc": "모든 병사 체력 +3%", "branch": "war", "pre": ["bronze"], "bonus": {"soldier_hp": 0.03}},
	"fortification": {"name": "축성", "desc": "방어탑 레벨 2", "branch": "war", "pre": ["archery"]},
	"s_tower": {"name": "◦ 화살촉", "desc": "방어탑·요새 공격 +5%", "branch": "war", "pre": ["archery"], "bonus": {"tower_atk": 0.05}},
	"armor": {"name": "갑옷 제작", "desc": "모든 병사 체력 +20%", "branch": "war", "pre": ["ironwork"]},
	"furnace": {"name": "용광로", "desc": "제련소 진화, 모든 병사 공격 +20%", "branch": "war", "pre": ["ironwork"]},
	"s_atk": {"name": "◦ 숫돌", "desc": "모든 병사 공격 +3%", "branch": "war", "pre": ["ironwork"], "bonus": {"soldier_atk": 0.03}},
	"engineering": {"name": "공학", "desc": "방어탑 레벨 3, 레벨업·진화 비용 -20%", "branch": "war", "pre": ["fortification"]},
	"drill": {"name": "군사 훈련", "desc": "인구 상한 +6", "branch": "war", "pre": ["armor"]},
	"siege": {"name": "공성 기계", "desc": "요새 진화, 방어탑·요새 공격 +25%", "branch": "war", "pre": ["engineering"]},
}
const TECH_COST_BY_DEPTH: Array[int] = [1, 1, 1, 2, 2, 3] ## 정착에서의 깊이 → 연구 비용(연구포인트), 마지막 값은 그 뒤 깊이에도 쓴다 (기획서 5.4)
const TECH_BRANCHES: Dictionary = {"science": Vector2(0, -1), "gold": Vector2(1, 0), "food": Vector2(0, 1), "war": Vector2(-1, 0)} ## 가지 → 화면에서 뻗는 방향 (기획서 5.4)
## 기본 건물의 레벨 2·3을 여는 연구 [레벨 2, 레벨 3]. 없는 건물(진화 건물 등)은 연구 없이 올린다 (기획서 5.2)
const LEVEL_TECHS: Dictionary = {
	HOUSE: ["settlement", "measures"], FARM: ["irrigation", "waterwheel"], FISHERY: ["shipbuilding", "navigation"],
	MINE: ["masonry", "ironwork"], BARRACKS: ["bronze", "ironwork"], SHOOTING_RANGE: ["bronze", "ironwork"],
	MARKET: ["commerce", "currency"], TRADING_POST: ["banking", "guilds"], LIBRARY: ["philosophy", "astronomy"],
	OBSERVATORY: ["education", "printing"], TOWER: ["fortification", "engineering"], PORT: ["shipbuilding", "navigation"],
}
## 연구 효과 수치 (기획서 5.4)
const ARMOR_HP_MULT: float = 1.2 ## 갑옷 제작: 병사 체력
const FURNACE_ATK_MULT: float = 1.2 ## 용광로: 병사 공격
const DRILL_POP: int = 6 ## 군사 훈련: 인구 상한 +6
const BANKING_GOLD: float = 0.15 ## 은행: 생산 골드 +15% (화폐 +20%와 더한다)
const GUILD_BUILD_DISCOUNT: float = 0.15 ## 길드: 건설비 -15% (반올림)
const PHILOSOPHY_RESEARCH: int = 1 ## 철학: 도시마다 생산 틱 연구수치 +1 더
const PRINTING_SCIENCE_MULT: float = 1.3 ## 인쇄술: 과학 건물 연구수치 합계 ×1.3
const NAVIGATION_BOAT_SPEED: float = 1.25 ## 항해술: 보트 이동속도
const NAVIGATION_TRADE_STAY: float = 30.0 ## 항해술: 교역 NPC 머무는 시간 +30초
const CARTOGRAPHY_VISION: float = 1.0 ## 지도 제작: 유닛 시야 +1칸
const MASONRY_HP_MULT: float = 1.1 ## 석공: 건물·도시 최대 체력
const CONSTRUCTION_TIME_MULT: float = 0.8 ## 건축: 공사 시간
const SIEGE_TOWER_ATK_MULT: float = 1.25 ## 공성 기계: 방어탑·요새 공격
const WARSHIP_SEARCH: int = 6 ## 땅 칸에 이동 명령을 내리면 이 거리(칸) 안의 가장 가까운 물 칸으로 간다
## 대장간 강화 연구 (기획서 5.1.2): 줄 → 이름. 단계마다 모든 병사 +FORGE_STEP
const FORGE_LINES: Dictionary = {"atk": "공격 강화", "hp": "체력 강화"}
const FORGE_COST: Array[int] = [200, 400, 700, 1100, 1600] ## 단계 1~5 비용(골드)
const FORGE_STEP: float = 0.1 ## 단계마다 기본의 +10%
const FORGE_TIME: float = 30.0 ## 한 단계 연구 시간(게임 초)
const FORGE_MAX_BY_LEVEL: Array[int] = [2, 4, 5] ## 대장간 레벨 1~3이 열 수 있는 마지막 단계
const LIGHTHOUSE_VISION_LV: Array[float] = [6.0, 8.0, 10.0] ## 등대 시야 반경(칸)


## 건물 id를 to_level로 올리는 데 필요한 연구, 없으면 "" (기획서 5.2)
static func level_tech(id: int, to_level: int) -> String:
	return LEVEL_TECHS[id][to_level - 2] if LEVEL_TECHS.has(id) and to_level >= 2 else ""


## 연구수치로 이미 포인트를 gained개 얻었을 때 다음 포인트에 필요한 연구수치 (기획서 5.4)
static func research_threshold(gained: int) -> int:
	return RESEARCH_FIRST + floori(gained * RESEARCH_STEP)


static func tech_cost(id: String) -> int:
	if TECHS[id].has("bonus"):
		return 1 # 작은 노드는 깊이와 상관없이 1점 (기획서 5.4)
	return TECH_COST_BY_DEPTH[mini(tech_depth(id), TECH_COST_BY_DEPTH.size() - 1)] # 가운데에서 멀수록 비싸다 (기획서 5.4)


## 정착에서 몇 칸 떨어졌는지 (정착 0)
static func tech_depth(id: String) -> int:
	var d: int = 0
	while not TECHS[id]["pre"].is_empty():
		id = TECHS[id]["pre"][0]
		d += 1
	return d


## 마친 연구의 작은 노드 보너스 key를 모두 더한 값 (기획서 5.4)
static func tech_bonus(done: Dictionary, key: String) -> float:
	var sum: float = 0.0
	for id: String in done:
		sum += float(TECHS.get(id, {}).get("bonus", {}).get(key, 0.0))
	return sum


static func tech_prereqs(id: String) -> Array:
	return TECHS[id]["pre"]


## 건물을 to_level로 올리는 비용: 레벨 2는 건설비 ×2, 레벨 3은 ×3 (기획서 5.2)
static func upgrade_cost(id: int, to_level: int) -> int:
	var base: int = BUILDINGS[id]["cost"]
	return roundi(base * (UPGRADE_COST_RATE[0] if to_level <= 2 else UPGRADE_COST_RATE[1]))


static func house_gold(level: int, id: int = HOUSE) -> int:
	return (MANSION_GOLD_LV if id == MANSION else HOUSE_GOLD_LV)[level - 1]


## 낚시터·어촌 식량 배율 (기획서 5.2.1)
static func fishing_mult(id: int, level: int) -> float:
	return (FISH_VILLAGE_MULT_LV if id == FISH_VILLAGE else FISHERY_MULT_LV)[level - 1]


static func is_tower(id: int) -> bool:
	return id == TOWER or id == FORTRESS


static func tower_atk(id: int, level: int) -> float:
	return (FORTRESS_ATK_LV if id == FORTRESS else TOWER_ATK_LV)[level - 1]


static func tower_range(id: int, level: int) -> float:
	return (FORTRESS_RANGE_LV if id == FORTRESS else TOWER_RANGE_LV)[level - 1]


## 모델 파일 경로: 종류별 폴더 안에 레벨마다 한 폴더(바리에이션은 v1 하나), 파손 단계는 _dmg1·_dmg2. level 0은 레벨 구분 없는 모델(본부) (기획서 7.2)
static func model_path(kind: String, level: int, stage: int = 0) -> String:
	var name: String = "%s_t%d_v1" % [kind, level] if level > 0 else "%s_v1" % kind
	var suffix: String = "" if stage == 0 else "_dmg%d" % stage
	return "res://assets/models/%s/%s/%s%s.glb" % [kind, name, name, suffix]


## 공사 모델 경로: 진행도(0~1) 0~33% → 1, 34~66% → 2, 67~99% → 3 (기획서 5.1.1, 7.2)
static func build_model_path(kind: String, progress: float) -> String:
	var pct: int = floori(progress * 100.0)
	var stage: int = 1 + int(pct >= 34) + int(pct >= 67)
	return "res://assets/models/%s/%s_build/%s_build%d.glb" % [kind, kind, kind, stage]


## 강화 모델 경로: to_level(2~3)로 올리는 공사 중에 보인다 (기획서 5.1.1, 7.2)
static func upgrade_model_path(kind: String, to_level: int) -> String:
	return "res://assets/models/%s/%s_upgrade/%s_t%d_v1_upgrade.glb" % [kind, kind, kind, to_level]


## 체력 비율(0~1)에 따른 파손 단계 0~2 (기획서 5.2.2)
static func damage_stage(ratio: float) -> int:
	if ratio <= DMG_STAGE2 + 0.0001:
		return 2
	return 1 if ratio <= DMG_STAGE1 + 0.0001 else 0


## 병영·사격장 건물 체력 비율에 따른 병사 체력·공격 배율 (기획서 5.2.2)
static func soldier_damage_mult(ratio: float) -> float:
	return SOLDIER_DMG_FLOOR + (1.0 - SOLDIER_DMG_FLOOR) * clampf(ratio, 0.0, 1.0)


## 건물 확장 (기획서 5.2.3)
const EXPAND_MAX: int = 4 ## 한 건물의 최대 칸 수
const EXPAND_BONUS: float = 0.05 ## 완공된 칸이 하나 늘 때마다 생산 +5%
const RELIC_EXPAND_BONUS: float = 0.10 ## 장인 조합 인장이 있으면 칸마다 +10%


## 화살표로 넓힐 수 있는 건물: 밭(농장)·집(저택)
static func expandable(id: int) -> bool:
	return id == HOUSE or id == MANSION or id == FARM or id == FARMSTEAD


## 확장한 1칸의 값: 그 레벨까지의 1칸 투자 골드. 진화 건물은 기본 건물 최고 레벨 + 진화비 + 진화 뒤 강화비
static func expand_cost(id: int, level: int) -> int:
	for base: int in BUILDINGS:
		if evolve_to(base) == id:
			return invested(base, max_level(base)) + evolve_cost(id) + invested(id, level) - int(BUILDINGS[id]["cost"])
	return invested(id, level)


## 건물에 들인 골드: 건설비 + level까지의 강화비 (기획서 5.2.2)
static func invested(id: int, level: int) -> int:
	var total: int = BUILDINGS[id]["cost"]
	for to in range(2, level + 1):
		total += upgrade_cost(id, to)
	return total


## 수리비: full골드 × 잃은 체력 비율, 올림 (부동소수 오차로 1골드 더 받지 않게 조금 뺀다)
static func repair_price(full: float, ratio: float) -> int:
	return maxi(0, ceili(full * (1.0 - clampf(ratio, 0.0, 1.0)) - 0.001))


## 진화 건물 id, 없으면 0 (기획서 5.2.1)
static func evolve_to(id: int) -> int:
	return int(BUILDINGS[id].get("evolves_to", 0))


## 기존 레벨 3 건물을 to 건물로 진화시키는 비용
static func evolve_cost(to: int) -> int:
	return int(BUILDINGS[to].get("evolve_cost", roundi(BUILDINGS[to]["cost"] * EVOLVE_COST_RATE)))


## 건물의 최대 레벨: 길은 1 (기획서 5.2.1)
static func max_level(id: int) -> int:
	return int(BUILDINGS[id].get("max_level", MAX_LEVEL))


## 유닛이 지나가는 길인지 (기획서 5.1)
static func is_road(id: int) -> bool:
	return BUILDINGS.get(id, {}).get("road", false)


## 다른 건물이 진화해서 되는 건물인지
static func is_evolved(id: int) -> bool:
	for k in BUILDINGS:
		if int(BUILDINGS[k].get("evolves_to", 0)) == id:
			return true
	return false



## 낚시터 식량: 이어진 바다 칸 수와 레벨로 정한다 (기획서 5.1)
static func fishing_food(sea_cells: int, level: int, id: int = FISHERY) -> int:
	var base: int = mini(FISH_MAX, FISH_BASE + floori(mini(sea_cells, FISH_CAP) / float(FISH_DIV)))
	return floori(base * fishing_mult(id, level))


## 레벨별 효과 설명 (UI)
static func effect_text(id: int, level: int) -> String:
	var i: int = level - 1
	if id == HOUSE or id == MANSION:
		return "골드 +%d" % house_gold(level, id)
	if id == MINE:
		return "산 위에만 · 골드 +%d" % MINE_GOLD_LV[i]
	if id == SMELTER:
		return "산 위에만 · 골드 +%d" % SMELTER_GOLD_LV[i]
	if id == FARM:
		return "식량 +%d" % FARM_FOOD_LV[i]
	if id == FARMSTEAD:
		return "식량 +%d" % FARMSTEAD_FOOD_LV[i]
	if id == BARRACKS:
		return "유닛 생산: %s · %s" % [UNITS[TRAIN["melee"]["units"][i]]["name"], UNITS[TRAIN["ranged"]["units"][i]]["name"]]
	if id == SHOOTING_RANGE:
		return "보류 (원거리 유닛은 병영이 만든다)"
	if id == PORT:
		return "보트 탑승 %d명%s" % [PORT_CAPACITY_LV[i], ", 보트 속도 +30%" if level == MAX_LEVEL else ""]
	if id == MARKET:
		return "붙어 있는 집의 정산 골드 +%d%%" % roundi(MARKET_HOUSE_BONUS_LV[i] * 100.0)
	if id == LIBRARY:
		return "연구수치 +%d (첫 %d점부터 연구포인트 1)" % [LIBRARY_RESEARCH_LV[i], RESEARCH_FIRST]
	if id == LAB:
		return "연구수치 +%d (첫 %d점부터 연구포인트 1)" % [LAB_RESEARCH_LV[i], RESEARCH_FIRST]
	if id == OBSERVATORY:
		return "산 위에만 · 연구수치 +%d" % OBSERVATORY_RESEARCH_LV[i]
	if id == FISHERY or id == FISH_VILLAGE:
		return "물 위에 설치 · 식량 +%d~%d (이어진 물가가 넓을수록)" % [fishing_food(0, level, id), fishing_food(FISH_CAP, level, id)]
	if id == TRADING_POST:
		return "%d분마다 거래 NPC 방문 · 유물 %d골드 · 1개만" % [roundi(TRADE_INTERVAL / 60.0), RELIC_PRICE]
	if id == SMITHY:
		return "공격·체력 강화 연구 %d단계까지 (단계마다 모든 병사 +%d%%)" % [FORGE_MAX_BY_LEVEL[i], roundi(FORGE_STEP * 100.0)]
	if id == SHIPYARD:
		var w: Dictionary = UNITS[TRAIN["naval"]["units"][i]]
		return "물 위에 설치 · 전함 생산: %s (체력 %d, 공격 %d)" % [w["name"], roundi(w["hp"]), roundi(w["atk"])]
	if id == LIGHTHOUSE:
		return "시야 %d칸 · 해적선 접근 알림" % roundi(LIGHTHOUSE_VISION_LV[i])
	if is_road(id):
		return "이동속도 +%d%%" % roundi((ROAD_SPEED[id] - 1.0) * 100.0)
	if is_tower(id):
		return "해적 자동 공격 %d · 사거리 %s칸" % [roundi(tower_atk(id, level)), str(tower_range(id, level))]
	return ""


## 웨이브 n의 일반 적 총 전투력 (선장 제외)
static func wave_budget(wave: int) -> int:
	var a: Array = ENEMY_BUDGET
	if wave <= a[0][0]:
		return a[0][1]
	for i in range(1, a.size()):
		if wave <= a[i][0]:
			var t: float = float(wave - a[i - 1][0]) / float(a[i][0] - a[i - 1][0])
			return roundi(lerpf(float(a[i - 1][1]), float(a[i][1]), t))
	var last: Array = a[a.size() - 1]
	var prev: Array = a[a.size() - 2]
	return roundi(last[1] + float(last[1] - prev[1]) / float(last[0] - prev[0]) * (wave - last[0]))


## 웨이브의 적 구성: 종류 → 인원. 보스 라운드는 선장을 먼저 넣고, 총 전투력(예산)이 다 찰 때까지 그 웨이브에 나올 수 있는 종류를 무작위로 뽑는다.
## 같은 (run_seed, 웨이브)는 항상 같은 결과라서 준비 단계 예고와 전투가 일치한다 (기획서 6장)
static func enemy_composition(wave: int, run_seed: int = 0, bounty: bool = false) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([run_seed, wave])
	var kinds: Array[int] = [U_PIRATE]
	for k in [U_CROSSBOW, U_AXE, U_SHIELD]:
		if ENEMY_FIRST_WAVE[k] <= wave:
			kinds.append(k)
	var n: Dictionary = {}
	var left: int = roundi(wave_budget(wave) * RELIC_BOUNTY_BUDGET_MULT) if bounty else wave_budget(wave) # 해적의 현상금 (기획서 5.7)
	for k in kinds: # 새 종류는 처음 몇 웨이브 동안 최소 1명
		if wave < ENEMY_FIRST_WAVE.get(k, 0) + NEW_KIND_GUARANTEE and ENEMY_POWER[k] <= left:
			n[k] = 1
			left -= ENEMY_POWER[k]
	while left > 0:
		var pool: Array[int] = []
		var weights: Array[float] = []
		for k in kinds:
			if ENEMY_POWER[k] <= left:
				pool.append(k)
				weights.append(0.5 if ENEMY_POWER[k] >= HEAVY_POWER else 1.0)
		var pick: int = pool[rng.rand_weighted(PackedFloat32Array(weights))]
		n[pick] = n.get(pick, 0) + 1
		left -= ENEMY_POWER[pick]
	var out: Dictionary = {}
	var caps: int = CAPTAINS.get(wave, 0)
	if caps > 0:
		out[U_CAPTAIN] = caps
	for k in ENEMY_DRAW_ORDER:
		if n.has(k):
			out[k] = n[k]
	var total: int = 0
	for k in out:
		total += out[k]
	if total < MIN_PIRATES_PER_SHIP: # 한 명짜리 배는 없다
		out[U_PIRATE] = out.get(U_PIRATE, 0) + MIN_PIRATES_PER_SHIP - total
	return out


## 웨이브의 적 총 인원
static func pirate_count(wave: int, run_seed: int = 0, bounty: bool = false) -> int:
	var total: int = 0
	var comp: Dictionary = enemy_composition(wave, run_seed, bounty)
	for k in comp:
		total += comp[k]
	return total


## 웨이브 구성의 총 전투력 점수 (선장 포함)
static func wave_power(wave: int, run_seed: int = 0, bounty: bool = false) -> int:
	var p: int = 0
	var comp: Dictionary = enemy_composition(wave, run_seed, bounty)
	for k in comp:
		p += ENEMY_POWER[k] * comp[k]
	return p


## 해적선에 태우는 순서(강한 적이 먼저)로 늘어놓은 적 종류 목록
static func enemy_queue(wave: int, run_seed: int = 0, bounty: bool = false) -> Array[int]:
	var q: Array[int] = []
	var comp: Dictionary = enemy_composition(wave, run_seed, bounty)
	for kind in comp:
		for i in comp[kind]:
			q.append(kind)
	return q


## 이 웨이브에 처음 나오는 새 적 종류
static func new_enemy_kinds(wave: int) -> Array[int]:
	var out: Array[int] = []
	for kind in ENEMY_FIRST_WAVE:
		if ENEMY_FIRST_WAVE[kind] == wave:
			out.append(kind)
	return out


## 해적선은 한 척에 최대 PIRATES_PER_SHIP명을 태운다 (기획서 6장)
static func ship_count(wave: int, run_seed: int = 0, bounty: bool = false) -> int:
	return ceili(pirate_count(wave, run_seed, bounty) / float(PIRATES_PER_SHIP))


## 개척자 비용 (골드, 식량): 기본 × (1 + 0.5 × (도시 수 − 1)), 반올림 (기획서 4장)
static func settler_cost(cities: int) -> Vector2i:
	var k: float = 1.0 + SETTLER_COST_RATE * maxi(cities - 1, 0)
	return Vector2i(roundi(SETTLER_COST.x * k), roundi(SETTLER_COST.y * k))


## 인구 상한: min(60, 12 + 6 × (도시 수 − 1)) (기획서 6장)
static func pop_cap(cities: int) -> int:
	return mini(POP_MAX, POP_BASE + POP_PER_CITY * maxi(cities - 1, 0))


## 웨이브의 목표 도시 번호(0부터, 세운 순서). run_seed와 웨이브 번호로 정해 예고와 실제가 같다 (기획서 6장)
static func wave_target(wave: int, run_seed: int, cities: int) -> int:
	return posmod(hash([run_seed, wave, "target"]), maxi(cities, 1))


## 해적 체력·공격 배율: 살아 있는 도시 수에 비례 (기획서 6장)
static func enemy_mult(cities: int) -> float:
	return 1.0 + ENEMY_CITY_RATE * maxi(cities - 1, 0)

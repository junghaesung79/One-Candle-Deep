# 자동 생성 파일. 고치지 말고 prototype/scripts/export_godot_data.ts 를 다시 돌려요.
# 규칙 모듈(prototype/src/core.js)의 데이터를 v2.2 시험 프리셋을 적용한 값으로 옮겼어요.
# 함수였던 자리는 null 이고, 손으로 옮긴 코드(godot/core/parts)가 채워요. 목록은 맨 아래 FUNCTION_SLOTS.
# 숫자: JS에서 정수인 값은 int, 아닌 값은 float 로 적었어요. 객체 키는 모두 String 이에요.
class_name DataGen
extends RefCounted

static func make() -> Dictionary:
	return {
		"CONFIG": {
			"W": 15,
			"H": 11,
			"START": {
				"x": 7,
				"y": 5
			},
			"days": 15,
			"payments": [
				{
					"day": 3,
					"name": "계약금",
					"amount": 300
				},
				{
					"day": 6,
					"name": "1차 중도금",
					"amount": 1000
				},
				{
					"day": 9,
					"name": "2차 중도금",
					"amount": 2400
				},
				{
					"day": 12,
					"name": "3차 중도금",
					"amount": 4800
				},
				{
					"day": 15,
					"name": "잔금",
					"amount": 8000
				}
			],
			"candleMax": 80,
			"hitCost": 1,
			"awakeHitCost": 2,
			"travelBase": 2,
			"probeCost": 2,
			"probesPerDay": 2,
			"igniteCost": 4,
			"lowLight": 15,
			"lowLightRadius": 2.5,
			"embers": 5,
			"hpMax": 3,
			"mineDmg": 1,
			"blasterMissCandle": 4,
			"collapseLoss": 0.5,
			"streakLadder": [1, 1.25, 1.5, 1.75, 2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75, 4, 4.25, 4.5, 4.75, 5, 5.25, 5.5, 5.75, 6],
			"streakCapIdx": 8,
			"streakCapPlusHat": 4,
			"streakCapPlusLastCard": 8,
			"numberCap": 5,
			"startChainMin": 12,
			"genRetries": 60,
			"density": [
				{
					"m": 13,
					"t": 8,
					"tiers": [90, 10, 0],
					"res": 0.25,
					"rv": 1
				},
				{
					"m": 14,
					"t": 8,
					"tiers": [80, 20, 0],
					"res": 0.25,
					"rv": 1
				},
				{
					"m": 15,
					"t": 9,
					"tiers": [70, 28, 2],
					"res": 0.25,
					"rv": 1
				},
				{
					"m": 16,
					"t": 9,
					"tiers": [55, 38, 7],
					"res": 0.25,
					"rv": 1
				},
				{
					"m": 17,
					"t": 10,
					"tiers": [45, 43, 12],
					"res": 0.25,
					"rv": 1
				},
				{
					"m": 18,
					"t": 10,
					"tiers": [35, 47, 18],
					"res": 0.25,
					"rv": 1
				},
				{
					"m": 19,
					"t": 11,
					"tiers": [28, 50, 22],
					"res": 0.25,
					"rv": 1
				},
				{
					"m": 20,
					"t": 11,
					"tiers": [22, 50, 28],
					"res": 0.25,
					"rv": 1
				},
				{
					"m": 21,
					"t": 12,
					"tiers": [18, 50, 32],
					"res": 0.25,
					"rv": 1
				}
			],
			"treasureNearMine": 0.5,
			"treasureValue": {
				"1": 20,
				"2": 50,
				"3": 120
			},
			"scorchMul": 0.5,
			"chunks": {
				"3": {
					"depth": 3,
					"w": 2,
					"h": 2,
					"value": 60
				},
				"6": {
					"depth": 4,
					"w": 2,
					"h": 2,
					"value": 100
				},
				"9": {
					"depth": 5,
					"w": 2,
					"h": 2,
					"value": 160
				},
				"12": {
					"depth": 5,
					"w": 3,
					"h": 2,
					"value": 220
				},
				"15": {
					"depth": 5,
					"w": 3,
					"h": 2,
					"value": 260
				}
			},
			"mutationCount": {
				"8": 1,
				"15": 2
			},
			"roomsPerDay": {
				"one": 0.5
			},
			"shop": {
				"tools": 3,
				"cons": 0,
				"reroll": 40,
				"rerollUp": 40,
				"sellBack": 0.5,
				"passiveSlots": 8,
				"consSlots": 0,
				"stack": 3,
				"merchantDiscount": 0,
				"merchantService": {
					"price": 50,
					"candle": 10
				},
				"rarityWeight": {
					"일반": 50,
					"고급": 35,
					"희귀": 15
				}
			},
			"spring": {
				"hp": 1,
				"candle": 15
			},
			"stages": [
				{
					"startDepth": 1,
					"rowShift": 0,
					"valueMul": 1
				},
				{
					"startDepth": 1,
					"rowShift": 0,
					"valueMul": 1.5
				},
				{
					"startDepth": 1,
					"rowShift": 1,
					"valueMul": 1.5
				},
				{
					"startDepth": 1,
					"rowShift": 2,
					"valueMul": 1.5
				},
				{
					"startDepth": 1,
					"rowShift": 3,
					"valueMul": 1.5
				},
				{
					"startDepth": 1,
					"rowShift": 3,
					"valueMul": 1.5
				}
			],
			"rulePool": ["pair", "border", "lonely", "tally", "minepair", "cols", "diag", "trio", "band"],
			"gradeMul": [1, 1, 1, 1, 1, 1, 1, 1, 1],
			"twinBoth": false,
			"fizzle": "melt",
			"usefulMin": 2,
			"usefulTries": 25,
			"usefulRules": ["pair", "tally", "minepair", "diag", "trio", "band"],
			"usefulMinBy": {
				"band": 1
			},
			"usefulMineRules": ["lonely", "rows", "border", "cols"],
			"usefulMineMin": 3,
			"sheetCap": 6,
			"matchCandle": 10,
			"refinerMin": 3,
			"forkBonus": {
				"pool": ["value", "candle", "streak", "more"],
				"valueMul": 1.2,
				"candle": 4,
				"streak": 1,
				"moreMines": 3,
				"moreTreasures": 2
			},
			"gift": {
				"n": 3,
				"rarity": "일반",
				"tutorial": ["gloves", "lonelamp", "dripdish"]
			},
			"tutorialShopDay1": ["firstdig", "amulet", "nuggetbag"],
			"voidCompare": {
				"1": 1110,
				"2": 2420,
				"3": 3130,
				"4": 4350,
				"5": 5250
			},
			"firstFloorRule": true,
			"stairShown": true,
			"countsShown": true,
			"features": {
				"gang": false,
				"orders": false,
				"mutations": false,
				"awake": false,
				"forkBonus": false,
				"rooms": false,
				"embers": false,
				"lowLight": false,
				"sellBack": false,
				"probeBase": false,
				"gravel": "chain",
				"startGift": false,
				"stampReward": true,
				"chord": true,
				"chunkShown": true,
				"relicBox": true,
				"toolSell": true,
				"fusion": true,
				"loan": true,
				"fadedChalk": true,
				"keepsake": true,
				"consumables": true,
				"toolStages": true,
				"backRoom": true
			},
			"relic": {
				"chance": 0.25,
				"fuseNight": "stamp",
				"fuseFrom": "box",
				"fuseMax": 0,
				"bigStreak": true,
				"minDepth": 2,
				"minDay": 2,
				"pityDay": 7,
				"n": 2,
				"rarity": {
					"일반": 30,
					"고급": 45,
					"희귀": 25
				},
				"junk": 40,
				"sellSite": 0.25,
				"sellShop": 0.5,
				"sellBonus": 0.5,
				"beltSlots": 2,
				"loanMul": 1.5
			},
			"toolStages": [
				["gloves", "crown", "firstdig", "amulet", "nuggetbag", "horseshoe", "borderline", "sieve", "ledger", "deeppick", "deeppocket", "interest", "giftwrap", "countlamp", "herbbag", "sheet", "dripdish", "belt"],
				["flint", "resthand", "matchtin", "quickhand", "refiner", "wedge", "sparkbook", "tireless", "pick7", "stubjar", "regular", "chalkcount", "perfectlog", "hotpick", "wage"],
				["lonelamp", "paireye", "plumbline", "triosack", "lonechest", "bignum", "dusk", "crackedhelm", "tornsleeve", "firstknot", "windguard", "stairchart", "fanshovel", "blastbook", "safesign", "deepmap", "combobank", "sparkfan"],
				["charmthread", "surveybook", "gravelbox", "moonsieve", "bigtumble", "fusebundle", "firegloves", "counterfire", "sootmap", "chunkchisel", "jewelglass", "tallyrule", "bandcharm", "piggy", "shelf"],
				["wickshears", "busyhand", "kwakbox", "stubpack", "bandbox", "junkbox", "fadedfuse", "minepairbook", "crosspick", "colsledger", "gobletstand", "veincollector", "apron", "whetstone", "fadebrush", "nervemark", "dosign"],
				["shortwick", "emptycharm", "fullset", "mimic", "haggle", "lastcard", "scale", "dowse", "atlas", "matchbundle", "bundle", "goblinbag", "matchchest", "waistpouch", "minecart", "kwakmark", "goldtooth"]
			],
			"backRoom": {
				"stakes": [100, 200, 400],
				"games": ["env", "match", "bj"],
				"env": [0, 1, 3],
				"match": {
					"n": 5,
					"ladder": [1.2, 1.6, 2.4, 5]
				},
				"bj": {
					"top": 10,
					"start": 2,
					"bust": 21,
					"pay": {
						"17": 0.7,
						"18": 1,
						"19": 1.3,
						"20": 1.8,
						"21": 3
					},
					"low": 0.4
				}
			},
			"chainGravel": {
				"min": 8,
				"per": 1
			},
			"fadedChalk": {
				"o": [0, 0, 1],
				"x": [0, 1, 2]
			},
			"keepsake": {
				"share": 0.25
			},
			"consumables": {
				"stub": 3,
				"bandage": 1,
				"boxChance": 0.35,
				"box": [
					{
						"id": "bandage",
						"n": 2,
						"w": 45
					},
					{
						"id": "stub",
						"n": 2,
						"w": 45
					},
					{
						"id": "mapscrap",
						"n": 1,
						"w": 10
					}
				]
			},
			"endless": {
				"every": 3,
				"mul": 1.5,
				"round": 100,
				"minesPerStamp": 1,
				"minesMax": 8
			},
			"genVersion": "2.2.2",
			"ruleTune": {
				"pair": {
					"t": -2
				},
				"border": {
					"t": 2
				},
				"lonely": {
					"t": 4
				},
				"tally": {
					"t": -7
				},
				"minepair": {
					"t": -6,
					"up": 0
				},
				"cols": {
					"t": 4
				},
				"diag": {
					"t": -2
				},
				"trio": {
					"t": -3
				},
				"band": {
					"t": 4
				}
			},
			"firstRunDiscount": 1,
			"stampReward": {
				"n": 3,
				"cash": [60, 150, 300, 500],
				"rarity": [
					[60, 35, 5],
					[45, 40, 15],
					[30, 45, 25],
					[20, 45, 35]
				]
			},
			"toolSet": "22",
			"gradeRules": {},
			"gradePenalty": {
				"2": {
					"candle": -10
				},
				"3": {
					"candle": -10,
					"capMinus": 4
				},
				"4": {
					"candle": -10,
					"capMinus": 4,
					"mines": 2
				},
				"5": {
					"candle": -10,
					"capMinus": 4,
					"mines": 2,
					"stair": 2
				},
				"6": {
					"candle": -10,
					"capMinus": 4,
					"mines": 2,
					"stair": 2,
					"shopMinus": 1
				},
				"7": {
					"candle": -10,
					"capMinus": 4,
					"mines": 2,
					"stair": 2,
					"shopMinus": 1,
					"collapseAll": 1
				},
				"8": {
					"candle": -10,
					"capMinus": 4,
					"mines": 2,
					"stair": 2,
					"shopMinus": 1,
					"collapseAll": 1,
					"noGift": 1
				},
				"9": {
					"candle": -10,
					"capMinus": 4,
					"mines": 2,
					"stair": 2,
					"shopMinus": 1,
					"collapseAll": 1,
					"noGift": 1,
					"hp": -1
				}
			},
			"gradePenOrder": ["candle", "capMinus", "mines", "stair", "shopMinus", "collapseAll", "noGift", "hp"],
			"gradeNames": ["달못 1호 갱", "달못 2호 갱", "달못 3호 갱", "달못 4호 갱", "달못 5호 갱", "달못 6호 갱", "달못 7호 갱", "달못 8호 갱", "달못 9호 갱"],
			"nuggetBag": 3,
			"dripPer": 4,
			"dripMax": 120,
			"deepPocket": 10,
			"cartRate": 0.85,
			"kwakMarkBack": 0.5,
			"goldTooth": {
				"add": 10,
				"loss": 0.1
			},
			"interest": {
				"per": 10,
				"max": 100
			},
			"piggyGrow": 40,
			"haggle": {
				"start": 20,
				"up": 20
			},
			"shelfPlus": 1,
			"giftWrapMul": 2,
			"emptyCharm": 0.15,
			"fullSet": 0.04,
			"lensMinMult": 1.5,
			"fx": {
				"breakStop": 60,
				"treasureStop": 110,
				"boxStop": 120,
				"mineStop": 140,
				"ringMs": 35,
				"ringMinMs": 12,
				"chainMaxMs": 600,
				"openAnimMs": 120,
				"startChainMs": 600
			},
			"preset": "v22"
		},
		"KEEPSAKES": [
			{
				"id": "thickcandle",
				"name": "굵은 초",
				"icon": "kCandle",
				"desc": "하루 촛불이 10 늘어납니다",
				"candle": 10
			},
			{
				"id": "ironhelm",
				"name": "무쇠 투구",
				"icon": "kHelm",
				"desc": "체력이 1 늘어납니다",
				"hp": 1
			},
			{
				"id": "boots",
				"name": "가벼운 장화",
				"icon": "kBoots",
				"desc": "계단을 오갈 때 촛불이 1 덜 듭니다",
				"travel": -1
			},
			{
				"id": "notebook",
				"name": "옛 광부 수첩",
				"icon": "kBook",
				"desc": "층마다 바랜 X가 하나 더 있고, 바랜 O가 자주 보입니다",
				"faded": {
					"o": [0, 1, 1],
					"x": [1, 2, 3]
				}
			},
			{
				"id": "lamp",
				"name": "큰 등잔",
				"icon": "kLamp",
				"desc": "층에 도착할 때 주변이 더 넓게 열립니다",
				"lamp": 2
			},
			{
				"id": "gravelnet",
				"name": "자갈 거름망",
				"icon": "kNet",
				"desc": "자갈이 8칸이 아니라 5칸만 열려도 나옵니다",
				"gravelMin": 5
			},
			{
				"id": "pursestring",
				"name": "질긴 주머니 끈",
				"icon": "kPurse",
				"desc": "쓰러져도 오늘 주머니를 3분의 1만 잃습니다",
				"collapseLoss": 0.3333333333333333
			},
			{
				"id": "koocard",
				"name": "구 실장 명함",
				"icon": "kCard",
				"desc": "도장 선물을 넷 중에서 고릅니다",
				"giftPlus": 1
			},
			{
				"id": "rustykey",
				"name": "녹슨 열쇠",
				"icon": "kKey",
				"desc": "옛 연장함에서 도구를 셋 중에서 고릅니다",
				"boxPlus": 1
			},
			{
				"id": "prayer",
				"name": "아침 기도문",
				"icon": "kPrayer",
				"desc": "하루를 콤보 2단계에서 시작합니다",
				"streakStart": 2
			}
		],
		"CHARACTERS": [
			{
				"id": "miner",
				"name": "광부",
				"line": "달못 탄광이 문 닫던 날까지 막장에 있었습니다",
				"color": "#c4432b",
				"x": {
					"name": "발파",
					"desc": "X 칸을 누르면 촛불 4를 써서 터뜨립니다. 지뢰면 주변이 열리고, 보물이면 녹아 없어집니다"
				},
				"o": {
					"name": "캐기",
					"desc": "O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다"
				},
				"weak": ""
			},
			{
				"id": "surveyor",
				"name": "측량사",
				"line": "구 실장은 이 사람이 그린 도면만 믿습니다",
				"color": "#3e8a8a",
				"surveyPerDay": 2,
				"x": {
					"name": "발파",
					"desc": "X 칸을 누르면 촛불 4를 써서 터뜨립니다"
				},
				"o": {
					"name": "청진",
					"desc": "O 칸을 누르면 캐기 전에 촛불 2를 써서 먼저 두드려 봅니다. 지뢰면 터뜨리지 않고 X로 바꿔 두고, 지뢰가 아니면 그대로 캡니다. 하루 2번까지 쓸 수 있습니다"
				},
				"weak": ""
			},
			{
				"id": "foreman",
				"name": "갱 반장",
				"line": "옛 일꾼들이 아직도 반장님이라고 부릅니다",
				"color": "#3d6fb8",
				"oSkill": "crew",
				"crewWage": 10,
				"x": {
					"name": "발파",
					"desc": "X 칸을 누르면 촛불 4를 써서 터뜨립니다"
				},
				"o": {
					"name": "맡기기",
					"desc": "O 칸은 일꾼에게 맡기고, 촛불 대신 오늘 주머니에서 일당 10을 냅니다. 캔 값이 오르면 일당도 오릅니다. 주머니가 모자라면 촛불을 써서 직접 캡니다. 지뢰면 평소처럼 다칩니다"
				},
				"weak": ""
			},
			{
				"id": "veiner",
				"name": "광맥꾼",
				"line": "한번 잡은 광맥은 끝까지 따라갑니다",
				"color": "#b84f7a",
				"oSkill": "vein",
				"veinMineExtra": 1,
				"x": {
					"name": "발파",
					"desc": "X 칸을 누르면 촛불 4를 써서 터뜨립니다"
				},
				"o": {
					"name": "이어 캐기",
					"desc": "O 칸을 누르면 그 칸과 이어 붙은 O 칸을 차례로 모두 캡니다. 촛불은 첫 칸에만 1이 듭니다. 지뢰를 만나면 거기서 멈추고, 그 지뢰에는 체력이 1 더 줄어듭니다"
				},
				"weak": ""
			},
			{
				"id": "gambler",
				"name": "노름꾼",
				"line": "숫자가 맞다 싶으면 크게 겁니다. 심 씨 가게에 외상이 있습니다",
				"color": "#8e4fa8",
				"innate": ["betchalk"],
				"x": {
					"name": "발파",
					"desc": "X 칸을 누르면 촛불 4를 써서 터뜨립니다"
				},
				"o": {
					"name": "걸기",
					"desc": "O 칸을 캐서 보물이면 콤보가 한 번에 2개 단계 오릅니다. 지뢰면 체력이 1 더 줄어듭니다"
				},
				"weak": ""
			},
			{
				"id": "defuser",
				"name": "해체공",
				"line": "곽 씨 밑에서 가스 빼는 일을 배웠습니다. 손가락이 아홉 개입니다",
				"color": "#4f8a4a",
				"innate": ["tongs"],
				"igniteDelta": 1,
				"x": {
					"name": "해체",
					"desc": "X 칸을 누르면 촛불 5를 써서 조심스럽게 해체합니다. 지뢰면 터뜨리고, 지뢰가 아니면 녹이지 않고 꺼냅니다. 꺼낸 보물은 그을려 값이 절반이고, 쓴 촛불은 돌아오지 않습니다"
				},
				"o": {
					"name": "캐기",
					"desc": "O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다"
				},
				"weak": ""
			},
			{
				"id": "jeweler",
				"name": "세공사",
				"line": "시내 금은방에서 원석을 다듬었습니다",
				"color": "#c9a227",
				"oSkill": "gentle",
				"oExtra": 2,
				"oBonus": 0.5,
				"x": {
					"name": "발파",
					"desc": "X 칸을 누르면 촛불 4를 써서 터뜨립니다"
				},
				"o": {
					"name": "살살 캐기",
					"desc": "O 칸은 살살 캐서 촛불이 2 더 듭니다. 보물이면 값이 50% 높습니다. 지뢰면 평소처럼 다칩니다"
				},
				"weak": ""
			},
			{
				"id": "powderman",
				"name": "화약 장수",
				"line": "곽 씨는 이 사람과 한 갱에 들어가지 않습니다",
				"color": "#6a7080",
				"xSkill": "powder",
				"xCost": 3,
				"powderValue": 10,
				"x": {
					"name": "화약 캐기",
					"desc": "X 칸을 누르면 촛불 3으로 터뜨리지 않고 캐냅니다. 지뢰면 화약 값 10을 받고 콤보가 오르며, 주변은 열리지 않습니다. 지뢰가 아니면 체력이 1 줄고 그 칸 보물은 녹습니다"
				},
				"o": {
					"name": "캐기",
					"desc": "O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다"
				},
				"weak": ""
			},
			{
				"id": "carpenter",
				"name": "목수",
				"line": "달못 갱도 버팀목의 절반을 깎았습니다",
				"color": "#9a6532",
				"xSkill": "prop",
				"xCost": 1,
				"x": {
					"name": "버팀목",
					"desc": "X 칸을 누르면 촛불 1로 그 칸을 흙으로 메우고 기둥을 세웁니다. 그 칸에 무엇이 있었는지는 알 수 없습니다. 기둥 칸은 열린 칸처럼 지나다닐 수 있습니다"
				},
				"o": {
					"name": "캐기",
					"desc": "O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다"
				},
				"weak": ""
			},
			{
				"id": "blaster",
				"name": "폭파공",
				"line": "귀가 조금 어둡습니다",
				"color": "#e0782b",
				"innate": ["fuse"],
				"x": {
					"name": "큰 발파",
					"desc": "X 칸을 누르면 촛불 4로 두 걸음 안에 있는 X 칸까지 한꺼번에 터뜨립니다. 함께 터진 X 가운데 지뢰가 아닌 칸이 있으면 그 칸마다 촛불이 4 더 듭니다"
				},
				"o": {
					"name": "캐기",
					"desc": "O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다"
				},
				"weak": ""
			}
		],
		"RULES": {
			"plain": {
				"name": "맨땅",
				"sign": "규칙이 없습니다. 숫자만 보면 됩니다",
				"help": "보물과 지뢰가 아무 데나 묻혀 있습니다",
				"icon": "rPlain"
			},
			"pair": {
				"name": "짝 광맥",
				"sign": "보물 바로 옆에 보물이 하나 더 있습니다",
				"help": "위·아래·왼쪽·오른쪽 중 한 칸입니다. 대각선은 아닙니다",
				"icon": "rPair"
			},
			"lonely": {
				"name": "외톨이 광맥",
				"sign": "보물 주변 8칸에는 다른 보물이 없습니다",
				"help": "보물을 캤다면 그 주변에 묻힌 것은 전부 지뢰입니다",
				"icon": "rLonely"
			},
			"rows": {
				"name": "가로줄 광맥",
				"sign": "보물은 가로 세 줄에만 있습니다",
				"help": "세 줄은 서로 붙어 있지 않습니다. 그 밖의 줄에 묻힌 것은 전부 지뢰입니다",
				"icon": "rRows"
			},
			"tally": {
				"name": "눈금 광맥",
				"sign": "왼쪽 벽 눈금이 그 줄에 남은 보물 수입니다",
				"help": "눈금이 0인 줄에 묻힌 것은 전부 지뢰입니다",
				"icon": "rTally"
			},
			"minepair": {
				"name": "지뢰 짝 광맥",
				"sign": "지뢰가 둘씩 붙어 있습니다",
				"help": "위·아래·왼쪽·오른쪽으로 붙습니다. 대각선은 아닙니다. 혼자 떨어져 묻힌 것은 보물입니다",
				"icon": "rMinePair"
			},
			"border": {
				"name": "테두리 광맥",
				"sign": "보물은 바깥 두 줄에만 있습니다",
				"help": "안쪽에 묻힌 것은 전부 지뢰입니다",
				"icon": "rBorder"
			},
			"cols": {
				"name": "세로줄 광맥",
				"sign": "보물은 세로 세 줄에만 있습니다",
				"help": "세 줄은 서로 붙어 있지 않습니다. 그 밖의 줄에 묻힌 것은 전부 지뢰입니다",
				"icon": "rCols"
			},
			"diag": {
				"name": "대각선 광맥",
				"sign": "보물 바로 대각선 칸에 보물이 하나 더 있습니다",
				"help": "대각선 네 칸 중 한 칸입니다. 위·아래·왼쪽·오른쪽에는 보물이 없습니다",
				"icon": "rDiag"
			},
			"trio": {
				"name": "무리 광맥",
				"sign": "보물은 셋씩 모여 있습니다",
				"help": "위·아래·왼쪽·오른쪽으로 이어진 셋입니다. 무리끼리는 닿지 않습니다",
				"icon": "rTrio"
			},
			"band": {
				"name": "금 띠 광맥",
				"sign": "보물 주변에는 지뢰가 없습니다",
				"help": "보물을 캤다면 그 주변에 묻힌 것은 전부 보물입니다",
				"icon": "rBand"
			}
		},
		"RULE_IDS": ["plain", "pair", "lonely", "rows", "tally", "minepair", "border", "cols", "diag", "trio", "band"],
		"CHUNK_RULES": ["plain", "lonely", "border"],
		"GANG": [
			{
				"id": "smell",
				"name": "냄새가 진한 날",
				"desc": "모든 층에 지뢰가 2개, 보물이 2개 더 묻혀 있습니다"
			},
			{
				"id": "quiet",
				"name": "조용한 날",
				"desc": "모든 층에 지뢰가 2개, 보물이 1개 덜 묻혀 있습니다"
			},
			{
				"id": "shallow",
				"name": "바람이 잘 드는 날",
				"desc": "촛불 90으로 시작합니다"
			},
			{
				"id": "rough",
				"name": "공기가 탁한 날",
				"desc": "촛불 70으로 시작합니다. 대신 자갈과 큰 덩이를 뺀 보물 값이 20% 오릅니다"
			},
			{
				"id": "deep",
				"name": "사다리가 튼튼한 날",
				"desc": "계단을 내려갈 때 촛불이 평소보다 1 덜 듭니다"
			},
			{
				"id": "dry",
				"name": "마른 갱",
				"desc": "발파에 촛불이 3만 듭니다"
			},
			{
				"id": "moon",
				"name": "손이 잘 풀린 날",
				"desc": "콤보가 1단계에서 시작합니다. 끊기면 0단계로 돌아갑니다"
			},
			{
				"id": "ember",
				"name": "불씨가 오래가는 날",
				"desc": "촛불이 꺼진 뒤 불씨가 두 번 더, 일곱 번입니다"
			},
			{
				"id": "gravel",
				"name": "자갈이 굵은 날",
				"desc": "자갈 값이 두 배입니다"
			},
			{
				"id": "thin",
				"name": "벽이 얇은 날",
				"desc": "두드려 보기를 2번 더, 모두 4번 쓸 수 있습니다. 촛불은 그대로 2씩 듭니다"
			},
			{
				"id": "idle",
				"name": "곽 씨가 한가한 날",
				"desc": "쓰러져도 주머니의 4분의 1만 잃습니다"
			},
			{
				"id": "toss",
				"name": "밤새 바닥이 꺼진 날",
				"desc": "지하 2층에서 시작합니다. 내려가는 촛불은 안 듭니다"
			},
			{
				"id": "twin",
				"name": "쌍둥이 지뢰",
				"desc": "모든 층에서 지뢰가 위아래나 옆으로 둘씩 붙어 있습니다. 하나를 찾으면 짝이 바로 옆입니다",
				"good": true
			}
		],
		"ORDERS": [
			{
				"id": "blast4",
				"group": "발파",
				"text": "발파로 지뢰 4개를 터뜨려 주십시오",
				"goal": 4,
				"reward": {
					"cons": "powder",
					"n": 2
				}
			},
			{
				"id": "chain3",
				"group": "발파",
				"text": "발파 한 번에 지뢰 3개 이상을 터뜨려 주십시오",
				"goal": 1,
				"reward": {
					"pocket": 60
				}
			},
			{
				"id": "clean3",
				"group": "발파",
				"text": "보물을 그을리지 않고 지뢰를 터뜨리는 발파를 3번 해 주십시오",
				"goal": 3,
				"reward": {
					"cons": "powder",
					"n": 2
				}
			},
			{
				"id": "streak3",
				"group": "콤보",
				"text": "콤보 ×3을 한 번 찍어 주십시오",
				"goal": 1,
				"reward": {
					"candle": 8
				}
			},
			{
				"id": "deepStreak",
				"group": "콤보",
				"text": "콤보 ×2 이상인 채로 지하 4층에 도착해 주십시오",
				"goal": 1,
				"reward": {
					"pocket": 80
				}
			},
			{
				"id": "noMine",
				"group": "콤보",
				"text": "지뢰를 한 번도 터뜨리지 않고 보물 4개 이상을 캐서 하루를 마쳐 주십시오",
				"goal": 1,
				"reward": {
					"pocket": 100
				},
				"atEnd": true
			},
			{
				"id": "xRight",
				"group": "분필",
				"text": "직접 그은 X 6칸을 맞혀 주십시오. 틀린 X가 나오면 실패입니다",
				"goal": 6,
				"reward": {
					"candle": 6
				}
			},
			{
				"id": "chalkO",
				"group": "분필",
				"text": "O를 그은 칸에서 보물 5개를 캐 주십시오. O 칸에서 지뢰가 나오면 실패입니다",
				"goal": 5,
				"reward": {
					"pocket": 50
				}
			},
			{
				"id": "bigNum",
				"group": "분필",
				"text": "4 이상인 숫자와 닿은 칸에서 보물 3개를 캐 주십시오",
				"goal": 3,
				"reward": {
					"pocket": 80
				}
			},
			{
				"id": "chain20",
				"group": "깊이",
				"text": "층에 도착할 때 말고, 한 번에 21칸 이상을 열어 주십시오",
				"goal": 1,
				"reward": {
					"candle": 5
				}
			},
			{
				"id": "floor5",
				"group": "깊이",
				"text": "한 층에서 보물 5개를 캐 주십시오",
				"goal": 5,
				"reward": {
					"candle": 6
				}
			},
			{
				"id": "reach5",
				"group": "깊이",
				"text": "지하 5층에 도착해 주십시오",
				"goal": 1,
				"reward": {
					"pocket": 60
				}
			},
			{
				"id": "noProbe",
				"group": "분필",
				"text": "두드려 보기를 한 번도 쓰지 않고 보물 8개를 캐 주십시오",
				"goal": 8,
				"reward": {
					"pocket": 60
				}
			},
			{
				"id": "emberT",
				"group": "분필",
				"text": "불씨로 보물 2개를 캐 주십시오",
				"goal": 2,
				"reward": {
					"pocket": 80
				}
			},
			{
				"id": "keep20",
				"group": "깊이",
				"text": "지하 4층이나 그보다 깊은 층에서 촛불 21 이상을 남기고 올라가 주십시오",
				"goal": 1,
				"reward": {
					"pocket": 50
				},
				"atEnd": true
			},
			{
				"id": "gems2",
				"group": "콤보",
				"text": "청록 보석 2개를 캐 주십시오",
				"goal": 2,
				"reward": {
					"pocket": 80
				}
			}
		],
		"MUTATIONS": {
			"blur": {
				"name": "뭉개진 숫자",
				"warn": "그날은 큰 숫자가 뭉개집니다. 4와 5가 똑같이 \"4+\"로 보입니다.",
				"today": "4와 5가 모두 4+로 보입니다"
			},
			"sleepy": {
				"name": "묻힌 계단",
				"warn": "계단 틈이 흙으로 막혀 빛이 새지 않을 겁니다. 0 옆에 혼자 남은 바위를 찾으십시오.",
				"today": "밑줄도 새는 빛도 없습니다. 계단은 0 옆에 남은 바위 밑에 있습니다"
			},
			"noprobe": {
				"name": "마른 손",
				"warn": "벽을 두드려도 소리가 안 나는 날입니다. 두드려 보기는 쓸 수 없습니다.",
				"today": "두드려 보기를 쓸 수 없습니다"
			},
			"nap": {
				"name": "들뜬 지반",
				"warn": "덩이 근처 지반이 처음부터 흔들립니다. 촛불을 넉넉히 남겨 가십시오.",
				"today": "큰 덩이 층에서는 도착하자마자 한 번 캘 때마다 촛불이 2 듭니다"
			},
			"twin": {
				"name": "쌍둥이 지뢰",
				"warn": "지뢰가 둘씩 붙어 나옵니다.",
				"today": "모든 층에서 지뢰가 둘씩 붙어 있습니다"
			},
			"quake": {
				"name": "여진",
				"warn": "지뢰 하나가 터지면 닿아 있는 지뢰도 같이 터집니다. 다치는 건 한 번입니다.",
				"today": "지뢰를 터뜨리면 주변 8칸으로 닿은 지뢰도 터집니다. 체력은 1만 줄어듭니다"
			}
		},
		"MUTATION_IDS": ["blur", "sleepy", "noprobe", "nap"],
		"TUTORIAL_MUT8": "blur",
		"TOOLS": [
			{
				"id": "gloves",
				"axis": "콤보",
				"rarity": "일반",
				"name": "배짱 장갑",
				"short": "장갑",
				"price": 120,
				"kind": "passive",
				"icon": "gloves",
				"sets": ["21", "22"],
				"desc": "하루 한 번, 콤보가 끊겨도 0단계로 떨어지지 않고 1개 단계만 내려갑니다",
				"hooks": {
					"on_day_start": null,
					"on_streak_break": null
				}
			},
			{
				"id": "lens",
				"axis": "콤보",
				"rarity": "고급",
				"name": "감정 렌즈",
				"short": "렌즈",
				"price": 180,
				"kind": "passive",
				"icon": "lens",
				"sets": ["21"],
				"desc": "콤보가 1단계 이상일 때 깬 칸 주변에 보물이 있으면, 그 칸 숫자 옆에 보석 점이 찍힙니다",
				"hooks": {
					"on_break": null
				}
			},
			{
				"id": "lastcard",
				"axis": "콤보",
				"rarity": "희귀",
				"name": "마지막 패",
				"short": "패",
				"price": 250,
				"kind": "passive",
				"icon": "card",
				"sets": ["21", "22"],
				"desc": "체력이 1 남으면 콤보가 8개 단계 더 높이까지 오릅니다"
			},
			{
				"id": "crown",
				"axis": "콤보",
				"rarity": "고급",
				"name": "늙은 광부 모자",
				"short": "모자",
				"price": 240,
				"kind": "passive",
				"icon": "crown",
				"sets": ["22"],
				"desc": "콤보가 4개 단계 더 높이까지 오릅니다"
			},
			{
				"id": "amulet",
				"axis": "콤보",
				"rarity": "고급",
				"name": "곽 씨 부적",
				"short": "부적",
				"price": 200,
				"kind": "passive",
				"icon": "amulet",
				"sets": ["22"],
				"desc": "하루 한 번, 콤보가 4단계 이상일 때 지뢰를 쳐도 체력이 줄지 않습니다. 콤보는 끊깁니다",
				"hooks": {
					"on_day_start": null,
					"on_mine": null
				}
			},
			{
				"id": "betchalk",
				"axis": "콤보",
				"rarity": "일반",
				"name": "내기 분필",
				"short": "내기 분필",
				"price": 110,
				"kind": "passive",
				"icon": "betchalk",
				"sets": ["21"],
				"desc": "O를 그은 칸이 보물이면 콤보가 2개 단계 오릅니다. 지뢰면 피해가 1 더 큽니다",
				"hooks": {
					"on_mark_hit": null
				}
			},
			{
				"id": "fuse",
				"axis": "발파",
				"rarity": "일반",
				"name": "긴 도화선",
				"short": "도화선",
				"price": 130,
				"kind": "passive",
				"icon": "fuse",
				"sets": ["21"],
				"desc": "X 칸을 발파하면 두 걸음 안의 다른 X 칸도 함께 터집니다. 촛불은 한 번만 듭니다"
			},
			{
				"id": "refiner",
				"axis": "발파",
				"rarity": "희귀",
				"name": "사금 접시",
				"short": "사금 접시",
				"price": 360,
				"kind": "passive",
				"icon": "refiner",
				"sets": ["21", "22"],
				"desc": "발파 한 번에 지뢰가 3개 이상 터지면 터진 자리마다 금 알갱이가 남습니다. 이 금 알갱이로는 콤보가 오르지 않습니다",
				"hooks": {
					"on_blast_mine": null
				}
			},
			{
				"id": "sieve",
				"axis": "발파",
				"rarity": "고급",
				"name": "그을음 체",
				"short": "그을음 체",
				"price": 240,
				"kind": "passive",
				"icon": "sieve",
				"sets": ["21", "22"],
				"desc": "발파 한 번에 지뢰가 2개 이상 터지면 휩쓸린 보물이 그을리지 않습니다. 제값을 받고 콤보도 오릅니다",
				"hooks": {
					"on_blast": null
				}
			},
			{
				"id": "tongs",
				"axis": "발파",
				"rarity": "희귀",
				"name": "해체 집게",
				"short": "집게",
				"price": 310,
				"kind": "passive",
				"icon": "tongs",
				"sets": ["21"],
				"desc": "발파한 X 칸이 지뢰가 아니면 녹이지 않고 꺼냅니다. 이때 촛불은 1이 들고, 보물은 그을려 반값이 됩니다"
			},
			{
				"id": "wedge",
				"axis": "발파",
				"rarity": "고급",
				"name": "울림 쐐기",
				"short": "쐐기",
				"price": 220,
				"kind": "passive",
				"icon": "wedge",
				"sets": ["21", "22"],
				"desc": "보물이나 지뢰를 없애 옆 숫자가 0이 되면, 그 숫자 칸에서 두 칸 안의 안전한 칸이 함께 열립니다"
			},
			{
				"id": "tapper",
				"axis": "발파",
				"rarity": "일반",
				"name": "청진 망치",
				"short": "망치",
				"price": 120,
				"kind": "passive",
				"icon": "tapper",
				"sets": [],
				"desc": "하루 두 번, 촛불 2를 써서 칸을 두드려 지뢰인지 알아봅니다"
			},
			{
				"id": "belt",
				"axis": "",
				"rarity": "희귀",
				"name": "넓은 연장 띠",
				"short": "연장 띠",
				"price": 260,
				"kind": "passive",
				"icon": "belt",
				"sets": ["22"],
				"desc": "도구 칸이 두 칸 늘어납니다"
			},
			{
				"id": "regular",
				"axis": "",
				"rarity": "일반",
				"name": "심 씨 단골 장부",
				"short": "단골 장부",
				"price": 110,
				"kind": "passive",
				"icon": "regular",
				"sets": ["22"],
				"desc": "도구를 팔 때 상점에서는 제값을 다 받고, 갱에서 곽 씨에게 넘기면 4분의 3을 받습니다"
			},
			{
				"id": "shortwick",
				"axis": "",
				"rarity": "고급",
				"name": "짧은 심지",
				"short": "짧은 심지",
				"price": 180,
				"kind": "passive",
				"icon": "kWick",
				"sets": ["22"],
				"desc": "하루 촛불이 15 줄어듭니다. 대신 큰 덩이를 뺀 보물 값이 25% 높습니다",
				"candle": -15,
				"treasureBonus": 0.25
			},
			{
				"id": "crackedhelm",
				"axis": "콤보",
				"rarity": "일반",
				"name": "금 간 투구",
				"short": "금 간 투구",
				"price": 130,
				"kind": "passive",
				"icon": "kCrack",
				"sets": ["22"],
				"desc": "체력이 1 줄어듭니다. 대신 콤보가 2개 단계 더 높이까지 오릅니다",
				"hp": -1,
				"capPlus": 2
			},
			{
				"id": "firstdig",
				"axis": "콤보",
				"rarity": "고급",
				"name": "첫 삽",
				"short": "첫 삽",
				"price": 180,
				"kind": "passive",
				"icon": "firstdig",
				"sets": ["22"],
				"desc": "층마다 처음 캔 보물은 콤보가 2개 단계 오릅니다",
				"hooks": {
					"on_floor_enter": null,
					"on_treasure": null
				}
			},
			{
				"id": "lonelamp",
				"axis": "보물",
				"rarity": "일반",
				"name": "외톨이 등",
				"short": "외톨이 등",
				"price": 120,
				"kind": "passive",
				"icon": "lonelamp",
				"sets": ["22"],
				"desc": "외톨이 광맥 층에서 보물을 캐면 콤보가 1개 단계 더 오릅니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "nuggetbag",
				"axis": "보물",
				"rarity": "일반",
				"name": "금 알갱이 주머니",
				"short": "알갱이 주머니",
				"price": 110,
				"kind": "passive",
				"icon": "nuggetbag",
				"sets": ["22"],
				"desc": "금 알갱이 값이 3 높습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "dripdish",
				"axis": "",
				"rarity": "일반",
				"name": "촛농 받이",
				"short": "촛농 받이",
				"price": 110,
				"kind": "passive",
				"icon": "dripdish",
				"sets": ["22"],
				"desc": "올라가기로 하루를 끝내면 남은 촛불 1당 4씩, 120까지 금고에 들어옵니다",
				"hooks": {
					"on_day_end": null
				}
			},
			{
				"id": "whetstone",
				"axis": "콤보",
				"rarity": "고급",
				"name": "숫돌",
				"short": "숫돌",
				"price": 200,
				"kind": "passive",
				"icon": "whet",
				"sets": ["22"],
				"desc": "콤보가 끝까지 올랐을 때 보물을 캐면 촛불 2를 얻습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "bignum",
				"axis": "콤보",
				"rarity": "고급",
				"name": "큰 숫자 부적",
				"short": "큰 숫자",
				"price": 180,
				"kind": "passive",
				"icon": "tag5",
				"sets": ["22"],
				"desc": "5 이상인 숫자 칸이 열릴 때마다 콤보가 1개 단계 오릅니다",
				"hooks": {
					"on_opened": null
				}
			},
			{
				"id": "dusk",
				"axis": "콤보",
				"rarity": "고급",
				"name": "저녁 교대",
				"short": "저녁 교대",
				"price": 190,
				"kind": "passive",
				"icon": "dusk",
				"sets": ["22"],
				"desc": "촛불이 10 이하로 남았을 때 캔 보물은 콤보가 2개 단계 오릅니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "pick7",
				"axis": "콤보",
				"rarity": "일반",
				"name": "일곱 번째 곡괭이",
				"short": "일곱째",
				"price": 120,
				"kind": "passive",
				"icon": "pick7",
				"sets": ["22"],
				"desc": "캔 보물을 날이 바뀌어도 이어서 셉니다. 일곱 번째 보물마다 값이 두 배입니다",
				"badge": null,
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "tireless",
				"axis": "콤보",
				"rarity": "고급",
				"name": "쉬지 않는 곡괭이",
				"short": "쉬지 않는",
				"price": 200,
				"kind": "passive",
				"icon": "pickgold",
				"sets": ["22"],
				"desc": "지뢰를 한 번도 치지 않고 층을 떠날 때마다 보물 값이 5%씩, 40%까지 오릅니다. 지뢰를 치면 0%로 돌아갑니다",
				"badge": null,
				"hooks": {
					"on_floor_leave": null,
					"on_mine": null,
					"on_treasure": null
				}
			},
			{
				"id": "chalkcount",
				"axis": "분필",
				"rarity": "고급",
				"name": "분필 주판",
				"short": "주판",
				"price": 190,
				"kind": "passive",
				"icon": "chalkcount",
				"sets": ["22"],
				"desc": "O를 그은 칸에서 보물이 나올 때마다 보물 값이 1%씩 오릅니다",
				"badge": null,
				"hooks": {
					"on_mark_hit": null,
					"on_treasure": null
				}
			},
			{
				"id": "blastbook",
				"axis": "발파",
				"rarity": "고급",
				"name": "발파 장부",
				"short": "발파 장부",
				"price": 200,
				"kind": "passive",
				"icon": "blastbook",
				"sets": ["22"],
				"desc": "발파로 지뢰가 하나 터질 때마다 보물 값이 2%씩 오릅니다. 발파로 보물이 녹으면 4% 내려갑니다",
				"badge": null,
				"hooks": {
					"on_blast_mine": null,
					"on_blast_melt": null,
					"on_treasure": null
				}
			},
			{
				"id": "safesign",
				"axis": "보물",
				"rarity": "고급",
				"name": "무사고 표지판",
				"short": "무사고",
				"price": 200,
				"kind": "passive",
				"icon": "safesign",
				"sets": ["22"],
				"desc": "다치지 않고 하루를 마칠 때마다 보물 값이 6%씩 오릅니다. 다치면 0%로 돌아갑니다",
				"badge": null,
				"hooks": {
					"on_hurt": null,
					"on_day_end": null,
					"on_treasure": null
				}
			},
			{
				"id": "deepmap",
				"axis": "깊이",
				"rarity": "고급",
				"name": "깊은 갱 지도",
				"short": "깊은 지도",
				"price": 190,
				"kind": "passive",
				"icon": "deepmap",
				"sets": ["22"],
				"desc": "지하 2층부터, 이번 계약에서 처음 닿는 깊이까지 내려갈 때마다 하루 촛불이 2씩 늘어납니다",
				"badge": null,
				"hooks": {
					"on_floor_enter": null
				}
			},
			{
				"id": "perfectlog",
				"axis": "보물",
				"rarity": "고급",
				"name": "싹쓸이 장부",
				"short": "싹쓸이",
				"price": 200,
				"kind": "passive",
				"icon": "perfectlog",
				"sets": ["22"],
				"desc": "층의 보물을 모두 캐고 지뢰를 한 번도 치지 않은 채 그 층을 떠날 때마다 보물 값이 5%씩 오릅니다",
				"badge": null,
				"hooks": {
					"on_floor_leave": null,
					"on_treasure": null
				}
			},
			{
				"id": "hotpick",
				"axis": "보물",
				"rarity": "고급",
				"name": "달아오른 곡괭이",
				"short": "달아오른",
				"price": 180,
				"kind": "passive",
				"icon": "hotpick",
				"sets": ["22"],
				"desc": "곡괭이로 바위를 깰 때마다 이 층의 보물 값이 1%씩 오릅니다. 층을 떠나면 0%로 돌아갑니다",
				"badge": null,
				"hooks": {
					"on_floor_enter": null,
					"on_break": null,
					"on_treasure": null
				}
			},
			{
				"id": "wage",
				"axis": "금고",
				"rarity": "고급",
				"name": "일당 봉투",
				"short": "일당 봉투",
				"price": 180,
				"kind": "passive",
				"icon": "wage",
				"sets": ["22"],
				"desc": "오늘 보물을 캘 때마다 웃돈이 2%씩, 40%까지 오릅니다. 올라가기로 하루를 끝내면 오늘 주머니에 그 비율만큼 웃돈이 붙습니다. 쓰러지면 받지 못합니다",
				"badge": null,
				"hooks": {
					"on_treasure": null,
					"on_day_end": null
				}
			},
			{
				"id": "combobank",
				"axis": "콤보",
				"rarity": "고급",
				"name": "콤보 저금통",
				"short": "저금통",
				"price": 170,
				"kind": "passive",
				"icon": "combobank",
				"sets": ["22"],
				"desc": "콤보가 끊길 때 잃은 단계 하나마다 다음 보물 값이 10%씩, 두 배까지 오릅니다. 그 보물을 캐면 0%로 돌아갑니다",
				"badge": null,
				"hooks": {
					"on_streak_break": null,
					"on_treasure": null
				}
			},
			{
				"id": "sparkfan",
				"axis": "발파",
				"rarity": "고급",
				"name": "불티 받이",
				"short": "불티 받이",
				"price": 180,
				"kind": "passive",
				"icon": "sparkfan",
				"sets": ["22"],
				"desc": "오늘 발파로 지뢰를 3개 터뜨릴 때마다, 다음 발파 한 번은 터진 지뢰마다 주변 5×5가 열립니다",
				"badge": null,
				"hooks": {
					"on_blast_mine": null
				}
			},
			{
				"id": "apron",
				"axis": "콤보",
				"rarity": "고급",
				"name": "장인 앞치마",
				"short": "앞치마",
				"price": 200,
				"kind": "passive",
				"icon": "apron",
				"sets": ["22"],
				"desc": "오늘 아직 지뢰를 치지 않았을 때 4 이상인 숫자를 열면, 다음에 지뢰를 쳐도 한 번은 콤보가 끊기지 않습니다",
				"badge": null,
				"hooks": {
					"on_opened": null,
					"on_mine": null
				}
			},
			{
				"id": "horseshoe",
				"axis": "콤보",
				"rarity": "고급",
				"name": "말발굽",
				"short": "말발굽",
				"price": 210,
				"kind": "passive",
				"icon": "shoe",
				"sets": ["22"],
				"desc": "오늘 지뢰를 치거나 발파로 보물을 녹이기 전까지 보물 값이 25% 높습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "flint",
				"axis": "발파",
				"rarity": "일반",
				"name": "곽 씨 부싯돌",
				"short": "부싯돌",
				"price": 120,
				"kind": "passive",
				"icon": "flint",
				"sets": ["22"],
				"desc": "콤보가 4단계 이상에서 끊기면 성냥이 하나 생깁니다",
				"hooks": {
					"on_streak_break": null
				}
			},
			{
				"id": "firegloves",
				"axis": "발파",
				"rarity": "고급",
				"name": "화약 장갑",
				"short": "화약 장갑",
				"price": 200,
				"kind": "passive",
				"icon": "fireglove",
				"sets": ["22"],
				"desc": "곡괭이로 지뢰를 쳐서 다치면 그 지뢰 주변의 X 칸이 촛불 없이 함께 터집니다",
				"hooks": {
					"on_mine": null
				}
			},
			{
				"id": "fusebundle",
				"axis": "발파",
				"rarity": "일반",
				"name": "도화선 묶음",
				"short": "도화선 묶음",
				"price": 120,
				"kind": "passive",
				"icon": "bundle",
				"sets": ["22"],
				"desc": "한 층에서 발파를 세 번 할 때마다, 다음에 캔 보물 하나는 콤보가 2개 단계 오릅니다",
				"badge": null,
				"hooks": {
					"on_floor_enter": null,
					"on_ignite": null,
					"on_treasure": null
				}
			},
			{
				"id": "counterfire",
				"axis": "발파",
				"rarity": "희귀",
				"name": "맞불",
				"short": "맞불",
				"price": 280,
				"kind": "passive",
				"icon": "twofire",
				"sets": ["22"],
				"desc": "발파 한 번에 지뢰를 2개 이상 터뜨리면 콤보가 1개 단계 오릅니다",
				"hooks": {
					"on_blast": null
				}
			},
			{
				"id": "sparkbook",
				"axis": "발파",
				"rarity": "고급",
				"name": "불꽃 장부",
				"short": "불꽃 장부",
				"price": 230,
				"kind": "passive",
				"icon": "firebook",
				"sets": ["22"],
				"desc": "콤보가 4단계 이상일 때 발파하면 드는 촛불이 2로 줄어듭니다",
				"hooks": {
					"on_ignite": null
				}
			},
			{
				"id": "resthand",
				"axis": "발파",
				"rarity": "일반",
				"name": "쉬는 손",
				"short": "쉬는 손",
				"price": 110,
				"kind": "passive",
				"icon": "hand",
				"sets": ["22"],
				"desc": "한 번도 발파하지 않고 층을 떠나면 성냥이 하나 생깁니다",
				"hooks": {
					"on_floor_enter": null,
					"on_ignite": null,
					"on_floor_leave": null
				}
			},
			{
				"id": "surveybook",
				"axis": "열림",
				"rarity": "고급",
				"name": "측량 수첩",
				"short": "측량 수첩",
				"price": 200,
				"kind": "passive",
				"icon": "xbook",
				"sets": ["22"],
				"desc": "한 번에 10칸 이상 열리면, 숫자로 보아 지뢰가 확실한 칸에 X가 저절로 그어집니다",
				"hooks": {
					"on_chain_open": null
				}
			},
			{
				"id": "charmthread",
				"axis": "열림",
				"rarity": "일반",
				"name": "부적 실",
				"short": "부적 실",
				"price": 130,
				"kind": "passive",
				"icon": "spool",
				"sets": ["22"],
				"desc": "한 번에 20칸 이상 열리면, 다음에 지뢰를 쳐도 한 번은 콤보가 끊기지 않습니다",
				"badge": null,
				"hooks": {
					"on_chain_open": null,
					"on_mine": null
				}
			},
			{
				"id": "fanshovel",
				"axis": "열림",
				"rarity": "희귀",
				"name": "부채 삽",
				"short": "부채 삽",
				"price": 300,
				"kind": "passive",
				"icon": "fan",
				"sets": ["22"],
				"desc": "보물을 캐면 그 주변에서 숫자로 보아 안전한 칸이 함께 열립니다",
				"hooks": {
					"on_break": null
				}
			},
			{
				"id": "matchtin",
				"axis": "열림",
				"rarity": "일반",
				"name": "성냥 통",
				"short": "성냥 통",
				"price": 110,
				"kind": "passive",
				"icon": "matchbox",
				"sets": ["22"],
				"desc": "한 번에 25칸 이상 열리면 성냥이 하나 생깁니다",
				"hooks": {
					"on_chain_open": null
				}
			},
			{
				"id": "quickhand",
				"axis": "열림",
				"rarity": "일반",
				"name": "날랜 손",
				"short": "날랜 손",
				"price": 110,
				"kind": "passive",
				"icon": "quick",
				"sets": ["22"],
				"desc": "주변 한꺼번에 열기로 8칸 이상 열리면 촛불 1을 돌려받습니다",
				"hooks": {
					"on_chord": null
				}
			},
			{
				"id": "bigtumble",
				"axis": "열림",
				"rarity": "희귀",
				"name": "큰 와르르",
				"short": "큰 와르르",
				"price": 260,
				"kind": "passive",
				"icon": "tumble",
				"sets": ["22"],
				"desc": "한 번에 30칸 이상 열리면 다음에 캔 보물은 값이 두 배입니다",
				"badge": null,
				"hooks": {
					"on_chain_open": null,
					"on_treasure": null
				}
			},
			{
				"id": "gravelbox",
				"axis": "열림",
				"rarity": "일반",
				"name": "자갈 상자",
				"short": "자갈 상자",
				"price": 110,
				"kind": "passive",
				"icon": "crate",
				"sets": ["22"],
				"desc": "자갈 값이 두 배입니다"
			},
			{
				"id": "fadebrush",
				"axis": "분필",
				"rarity": "일반",
				"name": "바랜 자국 솔",
				"short": "자국 솔",
				"price": 120,
				"kind": "passive",
				"icon": "brush",
				"sets": ["22"],
				"desc": "바랜 O 칸을 캐면 콤보가 2개 단계 오릅니다",
				"hooks": {
					"on_mark_hit": null
				}
			},
			{
				"id": "sootmap",
				"axis": "분필",
				"rarity": "고급",
				"name": "검댕 지도",
				"short": "검댕 지도",
				"price": 200,
				"kind": "passive",
				"icon": "sootmap",
				"sets": ["22"],
				"desc": "층마다 한 번, 발파로 지뢰가 터진 자리에서 두 걸음 떨어진 보물 한 칸에 O가 그어집니다",
				"hooks": {
					"on_floor_enter": null,
					"on_blast_mine": null
				}
			},
			{
				"id": "nervemark",
				"axis": "분필",
				"rarity": "일반",
				"name": "배짱 표",
				"short": "배짱 표",
				"price": 130,
				"kind": "passive",
				"icon": "ticket",
				"sets": ["22"],
				"desc": "숫자로 확실히 알 수 있는 칸이 하나도 없을 때 캔 칸이 보물이면 콤보가 2개 단계 오릅니다",
				"hooks": {
					"on_hit": null,
					"on_mark_hit": null
				}
			},
			{
				"id": "countlamp",
				"axis": "정보",
				"rarity": "일반",
				"name": "안전등",
				"short": "안전등",
				"price": 110,
				"kind": "passive",
				"icon": "lantern",
				"sets": ["22"],
				"desc": "숫자로 확실히 알 수 있는 칸이 없으면 등불이 꺼져 알려 줍니다",
				"iconNow": null
			},
			{
				"id": "scale",
				"axis": "정보",
				"rarity": "희귀",
				"name": "보물 저울",
				"short": "저울",
				"price": 300,
				"kind": "passive",
				"icon": "scale",
				"sets": ["22"],
				"desc": "층마다 한 번, 촛불 3을 써서 숫자 하나를 지뢰 몇 개와 보물 몇 개로 나눠 보여 줍니다",
				"active": {
					"target": "number",
					"cost": 3,
					"aim": "나눠 볼 숫자 칸을 누르십시오. 촛불이 3 듭니다. 오른쪽 클릭하면 그만둡니다",
					"need": "숫자가 보이는 칸을 고르십시오",
					"spent": "보물 저울은 이 층에서 이미 썼습니다"
				},
				"left": null,
				"badge": null,
				"use": null
			},
			{
				"id": "dowse",
				"axis": "정보",
				"rarity": "고급",
				"name": "수맥 추",
				"short": "수맥 추",
				"price": 190,
				"kind": "passive",
				"icon": "pendulum",
				"sets": ["22"],
				"desc": "하루 한 번, 고른 칸 주변 5×5 안에 보물이 몇 개인지 알려 줍니다",
				"active": {
					"target": "cell",
					"aim": "추를 드리울 칸을 누르십시오. 그 칸 주변 5×5에 묻힌 보물을 셉니다. 오른쪽 클릭하면 그만둡니다",
					"spent": "수맥 추는 오늘 이미 썼습니다"
				},
				"left": null,
				"badge": null,
				"use": null
			},
			{
				"id": "paireye",
				"axis": "보물",
				"rarity": "일반",
				"name": "짝 눈",
				"short": "짝 눈",
				"price": 110,
				"kind": "passive",
				"icon": "eyes",
				"sets": ["22"],
				"desc": "짝 광맥 층에서 보물을 캐면 그 보물의 짝이 묻힌 칸이 반짝입니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "borderline",
				"axis": "보물",
				"rarity": "일반",
				"name": "테두리 금줄",
				"short": "금줄",
				"price": 120,
				"kind": "passive",
				"icon": "frame",
				"sets": ["22"],
				"bonus": 60,
				"desc": "테두리 광맥 층의 보물은 값이 60 높습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "tallyrule",
				"axis": "보물",
				"rarity": "고급",
				"name": "눈금 자",
				"short": "눈금 자",
				"price": 190,
				"kind": "passive",
				"icon": "ruler",
				"sets": ["22"],
				"rowCandle": 3,
				"desc": "눈금 광맥 층에서 한 줄의 보물을 다 캐면 촛불 3을 얻습니다",
				"rowDone": null,
				"hooks": {
					"on_treasure": null,
					"on_break": null
				}
			},
			{
				"id": "minepairbook",
				"axis": "보물",
				"rarity": "고급",
				"name": "지뢰 짝 장부",
				"short": "짝 장부",
				"price": 200,
				"kind": "passive",
				"icon": "twomine",
				"sets": ["22"],
				"desc": "지뢰 짝 광맥 층에서 짝을 이룬 지뢰 둘이 한 번의 발파로 함께 터지면 그 자리에 금 알갱이가 남습니다",
				"hooks": {
					"on_blast_mine": null
				}
			},
			{
				"id": "veincollector",
				"axis": "보물",
				"rarity": "희귀",
				"name": "광맥 수집가",
				"short": "광맥 수집가",
				"price": 280,
				"kind": "passive",
				"icon": "jar",
				"sets": ["22"],
				"per": 0.1,
				"desc": "오늘 아직 들어가지 않은 광맥의 층에 들어갈 때마다 그날 보물 값이 10%씩 오릅니다",
				"badge": null,
				"hooks": {
					"on_floor_enter": null,
					"on_treasure": null
				}
			},
			{
				"id": "jewelglass",
				"axis": "보물",
				"rarity": "고급",
				"name": "보석상 돋보기",
				"short": "돋보기",
				"price": 190,
				"kind": "passive",
				"icon": "loupe",
				"sets": ["22"],
				"desc": "청록 보석을 캐면 콤보가 1개 단계 더 오릅니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "gobletstand",
				"axis": "보물",
				"rarity": "희귀",
				"name": "금잔 받침",
				"short": "금잔 받침",
				"price": 260,
				"kind": "passive",
				"icon": "cup",
				"sets": ["22"],
				"desc": "금잔을 캐면 콤보가 끝까지 오릅니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "chunkchisel",
				"axis": "보물",
				"rarity": "고급",
				"name": "큰 덩이 정",
				"short": "덩이 정",
				"price": 210,
				"kind": "passive",
				"icon": "chisel",
				"sets": ["22"],
				"bonus": 0.5,
				"desc": "큰 덩이 값이 50% 높습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "plumbline",
				"axis": "보물",
				"rarity": "일반",
				"name": "다림줄",
				"short": "다림줄",
				"price": 120,
				"kind": "passive",
				"icon": "thread",
				"sets": ["22"],
				"desc": "세로줄 광맥 층에서 보물을 캐면 그 세로줄 바로 양옆 줄에 묻힌 지뢰에 X가 그어집니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "crosspick",
				"axis": "보물",
				"rarity": "고급",
				"name": "엇갈린 곡괭이",
				"short": "엇갈린 곡괭이",
				"price": 190,
				"kind": "passive",
				"icon": "tape",
				"sets": ["22"],
				"desc": "대각선 광맥 층에서 대각선으로 붙은 두 보물을 잇달아 캐면 콤보가 1개 단계 더 오릅니다",
				"hooks": {
					"on_floor_enter": null,
					"on_treasure": null
				}
			},
			{
				"id": "triosack",
				"axis": "보물",
				"rarity": "고급",
				"name": "무리 자루",
				"short": "무리 자루",
				"price": 200,
				"kind": "passive",
				"icon": "coins",
				"sets": ["22"],
				"bonus": 40,
				"desc": "무리 광맥 층에서 한 무리의 셋째 보물을 캐면 그 보물 값이 40 높습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "bandcharm",
				"axis": "보물",
				"rarity": "고급",
				"name": "띠 부적",
				"short": "띠 부적",
				"price": 190,
				"kind": "passive",
				"icon": "insure",
				"sets": ["22"],
				"desc": "금 띠 광맥 층에서 보물을 캐면 콤보가 2개 단계 더 오릅니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "lonechest",
				"axis": "보물",
				"rarity": "희귀",
				"name": "외톨이 보물함",
				"short": "보물함",
				"price": 280,
				"kind": "passive",
				"icon": "lonechest",
				"sets": ["22"],
				"desc": "외톨이 광맥 층에서 캔 보물은 값이 두 배입니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "colsledger",
				"axis": "보물",
				"rarity": "고급",
				"name": "세로줄 장부",
				"short": "세로줄 장부",
				"price": 200,
				"kind": "passive",
				"icon": "colsledger",
				"sets": ["22"],
				"desc": "세로줄 광맥 층에서 한 세로줄의 마지막 보물을 캐면 그 보물 값이 세 배입니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "stairchart",
				"axis": "깊이",
				"rarity": "일반",
				"name": "계단 표",
				"short": "계단 표",
				"price": 120,
				"kind": "passive",
				"icon": "stairchart",
				"sets": ["22"],
				"desc": "계단을 내려갈 때 세 번에 한 번은 촛불이 들지 않습니다",
				"badge": null,
				"hooks": {
					"on_descend_cost": null,
					"on_descend": null
				}
			},
			{
				"id": "deeppocket",
				"axis": "깊이",
				"rarity": "일반",
				"name": "깊은 주머니",
				"short": "깊은 주머니",
				"price": 110,
				"kind": "passive",
				"icon": "sack",
				"sets": ["22"],
				"desc": "계단을 내려갈 때마다 금고에 10이 들어옵니다",
				"badge": null,
				"hooks": {
					"on_descend": null
				}
			},
			{
				"id": "deeppick",
				"axis": "깊이",
				"rarity": "고급",
				"name": "심층 곡괭이",
				"short": "심층 곡괭이",
				"price": 200,
				"kind": "passive",
				"icon": "pickdeep",
				"sets": ["22"],
				"desc": "지하 4층부터 캔 보물은 값이 25% 높습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "minecart",
				"axis": "깊이",
				"rarity": "일반",
				"name": "광차",
				"short": "광차",
				"price": 130,
				"kind": "passive",
				"icon": "cart",
				"sets": ["22"],
				"desc": "지하 1~2층에서 캔 보물은 바로 금고로 들어갑니다. 쓰러져도 잃지 않지만 값은 85%만 받습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "kwakmark",
				"axis": "깊이",
				"rarity": "고급",
				"name": "곽 씨 표식",
				"short": "곽 씨 표식",
				"price": 200,
				"kind": "passive",
				"icon": "flag",
				"sets": ["22"],
				"desc": "쓰러져 잃은 돈이 그 층에 떨어집니다. 다음 날 그 깊이에 가면 절반을 되찾습니다",
				"badge": null,
				"hooks": {
					"on_night": null,
					"on_floor_enter": null
				}
			},
			{
				"id": "goldtooth",
				"axis": "깊이",
				"rarity": "일반",
				"name": "금 이빨",
				"short": "금 이빨",
				"price": 120,
				"kind": "passive",
				"icon": "tooth",
				"sets": ["22"],
				"desc": "보물을 캘 때마다 10을 더 받습니다. 대신 다칠 때마다 오늘 주머니의 10%를 잃습니다",
				"hooks": {
					"on_treasure": null,
					"on_hurt": null
				}
			},
			{
				"id": "interest",
				"axis": "금고",
				"rarity": "고급",
				"name": "이자 장부",
				"short": "이자 장부",
				"price": 200,
				"kind": "passive",
				"icon": "interest",
				"sets": ["22"],
				"desc": "밤마다 금고 100당 이자 10이 붙습니다. 하룻밤에 100까지입니다",
				"badge": null,
				"hooks": {
					"on_night": null
				}
			},
			{
				"id": "piggy",
				"axis": "금고",
				"rarity": "일반",
				"name": "저금 단지",
				"short": "저금 단지",
				"price": 110,
				"kind": "passive",
				"icon": "bank",
				"sets": ["22"],
				"desc": "밤마다 이 단지를 팔 때 받는 값이 40씩 오릅니다",
				"badge": null,
				"hooks": {
					"on_night": null
				}
			},
			{
				"id": "dosign",
				"axis": "금고",
				"rarity": "희귀",
				"name": "도 씨 단골 패",
				"short": "단골 패",
				"price": 160,
				"kind": "passive",
				"icon": "dosign",
				"sets": ["22"],
				"desc": "도 씨 평상에서 판돈에 상한이 없습니다. 100·200·400 단추를 누를 때마다 판돈이 그만큼 더 오릅니다"
			},
			{
				"id": "haggle",
				"axis": "금고",
				"rarity": "고급",
				"name": "흥정 수첩",
				"short": "흥정 수첩",
				"price": 190,
				"kind": "passive",
				"icon": "haggle",
				"sets": ["22"],
				"desc": "상점의 '다른 물건' 값이 40이 아니라 20부터 시작해 20씩 오릅니다"
			},
			{
				"id": "shelf",
				"axis": "금고",
				"rarity": "고급",
				"name": "진열대",
				"short": "진열대",
				"price": 220,
				"kind": "passive",
				"icon": "shelf",
				"sets": ["22"],
				"desc": "상점 진열이 한 자리 늘어납니다"
			},
			{
				"id": "giftwrap",
				"axis": "금고",
				"rarity": "일반",
				"name": "선물 보자기",
				"short": "선물 보자기",
				"price": 120,
				"kind": "passive",
				"icon": "giftwrap",
				"sets": ["22"],
				"desc": "도장 선물로 금고 돈을 고르면 두 배를 받습니다"
			},
			{
				"id": "emptycharm",
				"axis": "금고",
				"rarity": "희귀",
				"name": "빈 칸 부적",
				"short": "빈 칸 부적",
				"price": 280,
				"kind": "passive",
				"icon": "emptyslot",
				"sets": ["22"],
				"desc": "빈 도구 칸 하나마다 보물 값이 15% 높습니다. 이 부적이 든 칸도 빈 칸으로 칩니다",
				"badge": null,
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "fullset",
				"axis": "금고",
				"rarity": "고급",
				"name": "한 벌 연장",
				"short": "한 벌 연장",
				"price": 200,
				"kind": "passive",
				"icon": "toolset",
				"sets": ["22"],
				"desc": "가진 도구 하나마다 보물 값이 4% 높습니다",
				"badge": null,
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "mimic",
				"axis": "금고",
				"rarity": "희귀",
				"name": "본뜬 연장",
				"short": "본뜬 연장",
				"price": 320,
				"kind": "passive",
				"icon": "mirror",
				"sets": ["22"],
				"desc": "바로 오른쪽 칸에 있는 도구의 효과를 한 번 더 냅니다"
			},
			{
				"id": "herbbag",
				"axis": "소모품",
				"rarity": "일반",
				"name": "약초 주머니",
				"short": "약초 주머니",
				"price": 120,
				"kind": "passive",
				"icon": "csHerb",
				"sets": ["22"],
				"desc": "지뢰를 한 번도 치지 않고 하루를 마치면 붕대가 하나 생깁니다",
				"hooks": {
					"on_day_end": null
				}
			},
			{
				"id": "wickshears",
				"axis": "소모품",
				"rarity": "고급",
				"name": "심지 가위",
				"short": "심지 가위",
				"price": 180,
				"kind": "passive",
				"icon": "csShears",
				"sets": ["22"],
				"desc": "올라가기로 하루를 끝내면 남은 촛불 5당 몽당초가 하나씩 생깁니다",
				"hooks": {
					"on_day_end": null
				}
			},
			{
				"id": "atlas",
				"axis": "소모품",
				"rarity": "희귀",
				"name": "옛 갱도 지도첩",
				"short": "지도첩",
				"price": 280,
				"kind": "passive",
				"icon": "csAtlas",
				"sets": ["22"],
				"desc": "지하 5층부터, 그날 지뢰를 한 번도 치지 않은 채 이번 계약에서 처음 닿는 깊이까지 내려가면 지도 조각이 하나 생깁니다",
				"hooks": {
					"on_floor_enter": null
				}
			},
			{
				"id": "matchbundle",
				"axis": "소모품",
				"rarity": "희귀",
				"name": "성냥 다발",
				"short": "성냥 다발",
				"price": 260,
				"kind": "passive",
				"icon": "csBundle",
				"sets": ["22"],
				"desc": "성냥이 셋 이상일 때 성냥을 쓰면 셋을 한꺼번에 쓰고, 터진 지뢰마다 주변 5×5가 열립니다",
				"hooks": {
					"on_consumable_use": null
				}
			},
			{
				"id": "bundle",
				"axis": "소모품",
				"rarity": "고급",
				"name": "보따리",
				"short": "보따리",
				"price": 200,
				"kind": "passive",
				"icon": "csSack",
				"sets": ["22"],
				"desc": "가진 소모품 하나마다 보물 값이 2% 높습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "busyhand",
				"axis": "소모품",
				"rarity": "고급",
				"name": "부지런한 손",
				"short": "부지런한 손",
				"price": 190,
				"kind": "passive",
				"icon": "csHand",
				"sets": ["22"],
				"desc": "소모품을 쓸 때마다 콤보가 1개 단계 오릅니다",
				"hooks": {
					"on_consumable_used": null
				}
			},
			{
				"id": "firstknot",
				"axis": "소모품",
				"rarity": "일반",
				"name": "응급 매듭",
				"short": "응급 매듭",
				"price": 120,
				"kind": "passive",
				"icon": "csKnot",
				"sets": ["22"],
				"desc": "체력이 가득할 때 붕대를 쓰면 콤보가 2개 단계 오릅니다",
				"hooks": {
					"on_consumable_check": null,
					"on_consumable_used": null
				}
			},
			{
				"id": "tornsleeve",
				"axis": "소모품",
				"rarity": "일반",
				"name": "찢은 소매",
				"short": "찢은 소매",
				"price": 120,
				"kind": "passive",
				"icon": "csSleeve",
				"sets": ["22"],
				"desc": "하루 한 번, 곡괭이로 지뢰를 쳐서 체력이 1 남으면 붕대가 하나 생깁니다",
				"hooks": {
					"on_mine": null,
					"on_break": null
				}
			},
			{
				"id": "stubjar",
				"axis": "소모품",
				"rarity": "일반",
				"name": "초 동강 통",
				"short": "초 동강 통",
				"price": 120,
				"kind": "passive",
				"icon": "csJar",
				"sets": ["22"],
				"desc": "층의 보물을 모두 캐고 떠나면 몽당초가 하나 생깁니다",
				"hooks": {
					"on_floor_leave": null
				}
			},
			{
				"id": "goblinbag",
				"axis": "소모품",
				"rarity": "희귀",
				"name": "알뜰 주머니",
				"short": "알뜰 주머니",
				"price": 300,
				"kind": "passive",
				"icon": "csGoblin",
				"sets": ["22"],
				"desc": "밤마다 지도 조각을 뺀 소모품 가운데 가장 많이 가진 것이 하나 더 생깁니다",
				"hooks": {
					"on_shop_open": null
				}
			},
			{
				"id": "junkbox",
				"axis": "소모품",
				"rarity": "고급",
				"name": "잡동사니 상자",
				"short": "잡동사니 상자",
				"price": 210,
				"kind": "passive",
				"icon": "csJunk",
				"sets": ["22"],
				"desc": "서로 다른 소모품을 세 가지 이상 가지고 있으면 보물 값이 20% 높습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "stubpack",
				"axis": "소모품",
				"rarity": "고급",
				"name": "몽당초 꾸러미",
				"short": "몽당초 꾸러미",
				"price": 180,
				"kind": "passive",
				"icon": "csStubPack",
				"sets": ["22"],
				"desc": "하루를 시작할 때 가진 몽당초 하나마다 그날 촛불이 1 많습니다",
				"hoard": {
					"cons": "stub",
					"per": 1,
					"stat": "candle"
				}
			},
			{
				"id": "bandbox",
				"axis": "소모품",
				"rarity": "고급",
				"name": "붕대 상자",
				"short": "붕대 상자",
				"price": 190,
				"kind": "passive",
				"icon": "csBandBox",
				"sets": ["22"],
				"desc": "하루를 시작할 때 가진 붕대 셋마다 그날 체력이 1 많습니다",
				"hoard": {
					"cons": "bandage",
					"per": 3,
					"stat": "hp"
				}
			},
			{
				"id": "matchchest",
				"axis": "소모품",
				"rarity": "희귀",
				"name": "성냥 궤",
				"short": "성냥 궤",
				"price": 240,
				"kind": "passive",
				"icon": "csMatchChest",
				"sets": ["22"],
				"desc": "가진 성냥 넷마다 콤보가 1개 단계 더 높이까지 오릅니다",
				"hoard": {
					"cons": "matchstick",
					"per": 4,
					"stat": "cap"
				}
			},
			{
				"id": "windguard",
				"axis": "소모품",
				"rarity": "일반",
				"name": "바람막이",
				"short": "바람막이",
				"price": 110,
				"kind": "passive",
				"icon": "csLantern",
				"sets": ["22"],
				"desc": "촛불이 5 이하일 때 몽당초를 켜면 촛불이 3이 아니라 6 늘어납니다",
				"hooks": {
					"on_consumable_use": null
				}
			},
			{
				"id": "kwakbox",
				"axis": "소모품",
				"rarity": "고급",
				"name": "곽 씨 성냥갑",
				"short": "성냥갑",
				"price": 200,
				"kind": "passive",
				"icon": "csMatchbox",
				"sets": ["22"],
				"desc": "층마다 한 번, 성냥으로 지뢰를 2개 이상 터뜨리면 성냥이 하나 돌아옵니다",
				"hooks": {
					"on_consumable_used": null
				}
			},
			{
				"id": "fadedfuse",
				"axis": "소모품",
				"rarity": "일반",
				"name": "바랜 도화선",
				"short": "바랜 도화선",
				"price": 130,
				"kind": "passive",
				"icon": "csFadedFuse",
				"sets": ["22"],
				"desc": "바랜 X 칸을 발파하면 촛불이 들지 않습니다",
				"hooks": {
					"on_ignite_cost": null
				}
			},
			{
				"id": "waistpouch",
				"axis": "소모품",
				"rarity": "고급",
				"name": "허리 주머니",
				"short": "허리 주머니",
				"price": 180,
				"kind": "passive",
				"icon": "csWaist",
				"sets": ["22"],
				"consSlotFree": 1,
				"desc": "가장 많이 가진 소모품 한 가지는 도구 칸을 차지하지 않습니다"
			},
			{
				"id": "bigblast",
				"axis": "발파",
				"rarity": "합침",
				"name": "곽 씨의 큰 발파",
				"short": "큰 발파",
				"price": 490,
				"kind": "passive",
				"icon": "bigblast",
				"sets": ["22"],
				"fusion": ["refiner", "sieve"],
				"desc": "발파로 터진 지뢰 자리마다 금 알갱이가 남고, 이 금 알갱이로도 콤보가 오릅니다. 발파 한 번에 지뢰가 2개 이상 터지면 휩쓸린 보물이 그을리지 않습니다"
			},
			{
				"id": "moontongs",
				"axis": "발파",
				"rarity": "합침",
				"name": "명인 집게",
				"short": "명인 집게",
				"price": 550,
				"kind": "passive",
				"icon": "moontongs",
				"sets": [],
				"fusion": ["tongs", "sieve"],
				"desc": "발파한 X 칸이 지뢰가 아니면 제값으로 꺼냅니다. X 칸이 모두 지뢰가 아니었으면 촛불도 들지 않습니다. 발파 한 번에 지뢰가 2개 이상 터지면 휩쓸린 보물이 그을리지 않습니다"
			},
			{
				"id": "toughcharm",
				"axis": "콤보",
				"rarity": "합침",
				"name": "질긴 부적",
				"short": "질긴 부적",
				"price": 400,
				"kind": "passive",
				"icon": "toughcharm",
				"sets": ["22"],
				"fusion": ["gloves", "amulet"],
				"desc": "배짱 장갑과 곽 씨 부적의 효과를 함께 내고, 둘 다 하루에 두 번씩 쓰입니다"
			},
			{
				"id": "deadcrown",
				"axis": "콤보",
				"rarity": "합침",
				"name": "막장 왕관",
				"short": "막장 왕관",
				"price": 490,
				"kind": "passive",
				"icon": "deadcrown",
				"sets": ["22"],
				"fusion": ["lastcard", "crown"],
				"desc": "콤보가 4개 단계 더 높이까지 오르고, 체력이 1 남으면 12개 단계 더 높이까지 오릅니다. 보물을 캘 때마다 촛불 1을 얻습니다",
				"hooks": {
					"on_treasure": null
				}
			},
			{
				"id": "ledger",
				"axis": "열림",
				"rarity": "고급",
				"name": "연쇄 장부",
				"short": "장부",
				"price": 230,
				"kind": "passive",
				"icon": "ledger",
				"sets": ["21", "22"],
				"desc": "한 번에 15칸 이상 열리면 촛불 3을 얻습니다. 층에 도착하며 열리는 칸은 세지 않습니다",
				"hooks": {
					"on_chain_open": null
				}
			},
			{
				"id": "moonsieve",
				"axis": "열림",
				"rarity": "고급",
				"name": "선광 체",
				"short": "선광 체",
				"price": 180,
				"kind": "passive",
				"icon": "moonsieve",
				"sets": ["21", "22"],
				"desc": "칸이 10개 열릴 때마다 다음 보물 값이 10%씩, 두 배까지 오릅니다. 보물을 캐면 0%로 돌아갑니다",
				"badge": null,
				"hooks": {
					"on_day_start": null,
					"on_chain_open": null,
					"on_treasure": null
				}
			},
			{
				"id": "sheet",
				"axis": "분필",
				"rarity": "일반",
				"name": "현장 검수표",
				"short": "검수표",
				"price": 140,
				"kind": "passive",
				"icon": "sheet",
				"sets": ["21", "22"],
				"desc": "층을 떠날 때 그은 X가 모두 지뢰였으면 X 하나마다 촛불 1을 얻습니다. 한 층에 6까지입니다",
				"hooks": {
					"on_floor_leave": null
				}
			},
			{
				"id": "powder",
				"rarity": "소모품",
				"name": "화약",
				"short": "화약",
				"price": 40,
				"kind": "consumable",
				"icon": "powder",
				"sets": ["21"],
				"desc": "고른 X 칸을 촛불 없이 발파합니다"
			},
			{
				"id": "match",
				"rarity": "소모품",
				"name": "성냥 묶음",
				"short": "성냥",
				"price": 50,
				"kind": "consumable",
				"icon": "match",
				"sets": ["21"],
				"desc": "촛불이 꺼진 뒤에만 켤 수 있습니다. 켜면 촛불이 10 늘어나 다시 불이 붙습니다"
			}
		],
		"CONSUMABLES": [
			{
				"id": "matchstick",
				"name": "성냥",
				"icon": "cMatch",
				"target": "x",
				"desc": "성냥을 누른 뒤 X 칸을 누르면 촛불 없이 발파합니다"
			},
			{
				"id": "bandage",
				"name": "붕대",
				"icon": "cBandage",
				"desc": "누르면 체력 1을 되찾습니다"
			},
			{
				"id": "stub",
				"name": "몽당초",
				"icon": "cStub",
				"desc": "누르면 촛불이 3 늘어납니다"
			},
			{
				"id": "mapscrap",
				"name": "지도 조각",
				"icon": "cMap",
				"desc": "누르면 이 층에서 아직 숫자로 알 수 없는 지뢰 하나에 바랜 X가 그어집니다"
			}
		],
		"TEXT": {
			"deedTitle": "광산 계약서",
			"stampName": ["첫 도장", "두 번째 도장", "마지막 도장"],
			"stampName5": ["첫 도장", "두 번째 도장", "세 번째 도장", "네 번째 도장", "마지막 도장"],
			"endless": {
				"ask": "장마가 늦어지는 동안 더 파시겠다면 특약 9번대로 3일마다 관리비를 받겠습니다.",
				"button": "끝없는 갱으로",
				"name": "끝없는 도장",
				"tag": "끝없는 갱",
				"ok": ["끝없는 도장 하나 더 찍습니다. 남은 금고 {left}.", "받았습니다. 더 파시겠다면 말리지 않겠습니다."],
				"fail": ["여기까지입니다. {short} 모자라셨습니다.", "오늘은 받을 수 없겠습니다. 끝없는 갱은 여기서 닫겠습니다."],
				"begin": "끝없는 갱에 들어섰습니다. 3일마다 도장을 찍고, 도장마다 층에 지뢰가 하나씩 늘어납니다",
				"title": "끝없는 갱 {day}일째에서 멈췄습니다",
				"sub": "끝없는 도장 {n}개"
			},
			"firstRun": {
				"deedHand": "아, 이걸 깜빡했습니다. 광산 권리증입니다. 첫 도장은 3일째 밤, 300입니다.",
				"deedTake": "받기",
				"more": "나머지 도장은 권리증과 달력에서 볼 수 있습니다",
				"unlocked": "이번 계약에서 열린 것",
				"none": "새로 열린 것이 없습니다",
				"nextUnlock": "다음에 올 사람: {name} · {cond}",
				"newChar": "새 얼굴",
				"newTools": "새 연장",
				"newToolsLine": "심 씨 가게에 {n}종이 들어왔습니다",
				"nextTools": "다음 연장: {name}({day}일째)을 찍으면 {n}종이 더 들어옵니다",
				"toolLocked": "{name}을 한 번이라도 찍으면 심 씨 가게에 들어옵니다",
				"fadedBubble": "곽 씨: \"바랜 자국이네. 앞사람이 그은 거라 늘 맞네.\"",
				"boxBubble": "곽 씨: \"불이 흔들리면 근처에 옛 연장함이 묻혀 있네.\"",
				"progress": "{name}까지 {amt} 중 {have}"
			},
			"charLock": {
				"surveyor": "첫 계약 안내를 마치면 열립니다",
				"defuser": "처음 완납하면 열립니다",
				"gambler": "한 계약에서 도장 셋을 찍으면 열립니다",
				"blaster": "달못 2호 갱을 완납하면 열립니다",
				"jeweler": "금잔을 처음 캐면 열립니다",
				"veiner": "한 층에서 O를 다섯 번 맞히면 열립니다",
				"foreman": "처음 쓰러지면 열립니다",
				"carpenter": "발파로 터뜨린 지뢰가 모두 합쳐 100개가 되면 열립니다",
				"powderman": "한 층에서 X를 열 칸 긋고 모두 맞히면 열립니다"
			},
			"skill": {
				"gentle": "살살 캐기: 값 +50%",
				"vein": "이어 캐기: O 칸 {n}개를 잇달아 캤습니다",
				"veinStop": "이어 캐기가 지뢰에서 멈췄습니다",
				"prop": "버팀목: 칸을 묻고 기둥을 세웠습니다",
				"sealed": "기둥을 세운 칸입니다",
				"propBury": "버팀목: 지뢰가 아니었습니다. {name} 묻혀 사라졌습니다",
				"propEmpty": "버팀목: 지뢰가 아니었습니다",
				"powder": "화약 캐기: 지뢰에서 화약을 캐냈습니다",
				"powderMiss": "화약 캐기: 지뢰가 아니었습니다. 체력 -1",
				"powderMelt": "{name} 녹아 버렸습니다",
				"propChunk": "버팀목: 큰 덩이 자리라 막을 것이 없습니다"
			},
			"grace": {
				"quote": "첫 도장은 기다려 드리겠습니다. 모자란 {n}, 두 번째 도장 값에 얹어 두겠습니다.",
				"line": "두 번째 도장 값에 {n} 얹었습니다. 이자는 없습니다"
			},
			"seed": {
				"label": "시드",
				"hint": "비우면 무작위",
				"apply": "이 시드로",
				"copy": "복사",
				"copied": "복사했습니다",
				"other": "다른 판본의 시드라 광산이 다를 수 있습니다",
				"mark": "시드 계약"
			},
			"collapse": ["자네 끌어내는 것도 이제 손에 익었네.", "숨은 붙어 있군. 그럼 됐네.", "끌어낸 값으로 {n} 받았네. 나머지는 금고에 넣어 두었네.", "내일 보세. 내일이 도장 날은 아니지…"],
			"collapseEmber": "불 꺼진 데서 더 쳤군. 다음엔 그냥 나오게.",
			"dayEnd": {
				"normal": "오늘 금고에 {n} 넣으셨습니다. 다음 도장까지 {short} 남았습니다.",
				"over": "다음 도장 값은 이미 찼습니다. 남는 돈은 손님 몫입니다.",
				"eve": "내일이 도장 찍는 날입니다. {short} 모자랍니다.",
				"chunkLeft": "덩이를 그대로 두고 오셨습니다. 밤사이 무너지면 흙 밑입니다.",
				"emberT": "불이 꺼진 뒤에도 {n}개를 더 캐셨습니다. 장부에 따로 적어 두겠습니다."
			},
			"pay": {
				"1": {
					"ok": ["{amt} 받았습니다. 첫 도장 찍습니다.", "오늘부터 이 갱은 손님 앞으로 잡아 둡니다. 내일부터는 시세 ×{mul}로 받겠습니다.", "금고에 {left} 남았습니다. 두 번째 도장 날 조건은 아래에 적어 두었습니다."],
					"fail": ["{short} 모자랍니다. 계약은 여기까지입니다.", "3일은 짧습니다. 다들 그렇게 말씀하십니다.", "도장은 다음에 찍겠습니다. 장마가 걷히면 이 갱은 다른 손님에게 다시 나갑니다."]
				},
				"2": {
					"ok": ["두 번째 돈, 중도금 {amt} 받았습니다. 도장 둘입니다.", "여기까지 오는 분이 절반입니다. 내일부터 시세는 ×{mul}입니다.", "{left} 남았습니다. 영수증은 권리증 뒷면으로 갈음합니다."],
					"fail": ["{short} 모자랍니다. 특약 5번에 따라 계약을 해지합니다.", "먼저 내신 도장 값은 돌려드리지 않습니다. 특약 2번입니다.", "시세 ×3은 도장 둘부터입니다. 하나로는 안 됩니다."]
				},
				"3": {
					"ok": ["마지막 돈, 잔금 {amt} 받았습니다. 도장 셋입니다. 이제 손님 광산입니다.", "권리증 드립니다. 갱구 열쇠도 이제 손님이 가지십시오.", "금고에 {left} 남기셨습니다. 장부에 적어 두겠습니다."],
					"fail": ["{short} 모자랍니다. 특약 5번에 따라 도장 둘에서 해지합니다.", "장마가 옵니다. 갱이 물에 잠기면 저도 못 엽니다.", "권리증은 돌려받겠습니다."]
				}
			},
			"pay5": {
				"1": {
					"ok": ["{amt} 받았습니다. 첫 도장 찍습니다.", "오늘부터 이 갱은 손님 앞으로 잡아 둡니다.", "금고에 {left} 남았습니다. 다음 도장도 3일 뒤입니다."],
					"fail": ["{short} 모자랍니다. 계약은 여기까지입니다.", "3일은 짧습니다. 다들 그렇게 말씀하십니다.", "도장은 다음에 찍겠습니다. 장마가 걷히면 이 갱은 다른 손님에게 다시 나갑니다."]
				},
				"2": {
					"ok": ["1차 중도금 {amt} 받았습니다. 도장 둘입니다.", "손이 빨라지셨습니다. 9일째 밤에 또 뵙겠습니다.", "금고에 {left} 남았습니다."],
					"fail": ["{short} 모자랍니다. 도장은 하나에서 멈춥니다.", "먼저 내신 도장 값은 돌려드리지 않습니다. 특약 2번입니다.", "새 계약서는 제 책상에 늘 있습니다."]
				},
				"3": {
					"ok": ["2차 중도금 {amt} 받았습니다. 도장 셋, 절반을 넘으셨습니다.", "다음 3차 중도금은 이번 값의 두 배입니다.", "{left} 남았습니다."],
					"fail": ["{short} 모자랍니다. 특약 5번에 따라 계약을 해지합니다.", "도장 둘은 장부에 적어 두겠습니다.", "갱구 열쇠는 오늘 밤 돌려받겠습니다."]
				},
				"4": {
					"ok": ["3차 중도금 {amt} 받았습니다. 도장 넷입니다.", "장마까지 3일입니다. 잔금은 15일째 밤에 받습니다.", "{left} 남았습니다."],
					"fail": ["{short} 모자랍니다. 특약 5번에 따라 도장 셋에서 해지합니다.", "이번 철에 네 번째 도장에서 멈추신 분이 손님까지 일곱입니다.", "낸 돈은 돌려드리지 않습니다."]
				},
				"5": {
					"ok": ["잔금 {amt} 받았습니다. 도장 다섯입니다. 이제 손님 광산입니다.", "권리증 드립니다. 갱구 열쇠도 이제 손님이 가지십시오.", "금고에 {left} 남기셨습니다. 장부에 적어 두겠습니다."],
					"fail": ["{short} 모자랍니다. 특약 5번에 따라 도장 넷에서 해지합니다.", "장마가 옵니다. 갱이 물에 잠기면 저도 못 엽니다.", "권리증은 돌려받겠습니다."]
				}
			},
			"payFixed": {
				"stamp": "도장 {n}개: 내일부터 캔 값 ×{mul}",
				"stamp2": "도장 {n}개: {change}",
				"next0": "다음은 {name} {amt} · {day}일째",
				"next1": "다음은 {name} {amt} · {day}일째. 그날 변덕은 아래에 있습니다",
				"next2": "다음은 {name} {amt} · {day}일째. 그날 변덕 둘은 아래에 있습니다"
			},
			"rate": {
				"0": "도장 0개: 캔 값 ×{mul} · 금 알갱이 {g} · 청록 보석 {b} · 금잔 {r}. 도장 1개면 ×{next}입니다",
				"1": "도장 1개: 캔 값 ×{mul} · 금 알갱이 {g} · 청록 보석 {b} · 금잔 {r}. 도장 2개면 ×{next}입니다",
				"2": "도장 2개: 캔 값 ×{mul} · 금 알갱이 {g} · 청록 보석 {b} · 금잔 {r}. 장마까지 이 값입니다"
			},
			"voidBody": ["{day}일째 밤, {short} 모자랐습니다. 갱구는 잠겼습니다", "권리증에 도장 {n}개를 찍었습니다. {total}개를 다 찍어야 광산이 넘어옵니다", "도구는 갱 안에 두고 나왔습니다. 다음 계약은 1일째, 첫 도장부터입니다"],
			"deedBack": "특약 7번: 장마로 갱이 잠긴 동안 생긴 일은 매수인이 책임집니다.",
			"deedNext": "장부에는 달못 9호 갱까지 있습니다. 번호가 클수록 특약이 깁니다.",
			"chunk": {
				"morning4": "오늘 지하 {n}층에 큰 덩이가 묻혀 있습니다. 네 칸이 네모로 붙어 있습니다",
				"morning6": "오늘 지하 {n}층에 큰 덩이가 묻혀 있습니다. 가로 세 칸, 세로 두 칸, 여섯 칸짜리입니다",
				"where": "이 층 어딘가에 큰 덩이가 있습니다",
				"floor": "큰 덩이 층 · 숫자는 덩이를 칸마다 따로 셉니다",
				"awake": "벽이 울립니다. 덩이 둘레 지반이 흔들리기 시작했습니다",
				"awakeBar": "지반 흔들림 · 이 층에서는 한 번 캘 때 촛불이 2 듭니다",
				"napArrive": "벽이 이미 울리고 있습니다. 덩이 둘레 지반이 들떠 있습니다",
				"last": "한 칸 남았습니다. 천장에서 흙이 떨어집니다",
				"done": "덩이가 빠졌습니다. 지반은 아직 흔들립니다",
				"leave": "큰 덩이가 {n}칸 남았습니다. 다 캐지 않으면 값을 받지 못합니다. 그래도 떠나시겠습니까?",
				"fizzle": "불발 · 큰 덩이는 발파로 안 열립니다"
			},
			"fizzle": {
				"empty": "불발 · 촛불 -{n}",
				"melt": "불발 · 보물이 녹아 없어졌습니다",
				"meltName": "불이 닿은 {name} 녹아 버렸습니다",
				"meltFirst": "보물도 불이 닿으면 녹습니다. X는 지뢰가 확실한 칸에만 그으십시오"
			},
			"ember": {
				"start": "촛불이 꺼졌습니다. 불씨가 {n} 번 남았습니다",
				"bar": "숫자는 안 보입니다. 분필 표시는 보입니다",
				"last": "마지막 불씨입니다",
				"mine": "불씨로 친 칸이 지뢰였습니다. 쓰러졌습니다",
				"out": "불씨가 다했습니다. 벽을 더듬어 갱 밖으로 나왔습니다",
				"relit": "불이 다시 붙었습니다. 남은 불씨 {n}개는 그대로입니다",
				"noFire": "불씨로는 발파를 할 수 없습니다"
			},
			"lowLight": "촛불이 15 남았습니다. 멀리 있는 숫자는 흐리게 보입니다",
			"shopTalk": ["도장 값 모으는 중이면 구경만 해. 사라고 조르는 집 아니야.", "저 끝 게 제일 좋은 거야. 아니, 제일 비싼 거지.", "진열은 그대로 둘게. 산 자리는 비워 두고."],
			"boardTalk": "주문서 두 장 붙여 놨어. 한 장만 떼 가.",
			"bubbles": {
				"gravel": "한 번에 많이 열리면 자갈이 나옵니다. 자갈도 주머니에 들어갑니다",
				"ember": "불씨일 때 지뢰를 터뜨리면 체력이 남아 있어도 쓰러집니다",
				"gold": "금빛 점이 찍힌 숫자는 큰 덩이에 닿아 있습니다"
			},
			"ops": {
				"chalk": "오른쪽 클릭으로 분필을 긋습니다. X, O, 지움 순서입니다",
				"probe": "알아볼 칸을 누르십시오. 촛불이 2 듭니다. 그만두려면 오른쪽 클릭을 하십시오",
				"powder": "화약으로 터뜨릴 X 칸을 누르십시오. 그만두려면 오른쪽 클릭이나 버튼을 다시 누르십시오",
				"needX": "X를 그은 칸에만 쓸 수 있습니다",
				"noX": "먼저 오른쪽 클릭으로 X를 그으십시오",
				"xCell": "X 칸입니다. 캐려면 오른쪽 클릭으로 X를 지우고, 터뜨리려면 발파를 쓰십시오",
				"aimed": "한 번 더 누르면 캡니다 · 촛불 −{n}",
				"stair": "계단을 한 번 더 누르면 내려갑니다",
				"stairBlocked": "계단이 막혀 있어 오늘은 더 내려갈 수 없습니다",
				"noPath": "가는 길이 없습니다",
				"returnAsk": "오늘은 여기서 올라가시겠습니까? 버리는 촛불 {c} · 금고로 가는 주머니 {p}"
			},
			"stairShown": "계단 자리는 처음부터 보입니다. 숫자를 읽어 그곳까지 갈 길을 찾으십시오",
			"candleOut": "촛불이 다 탔습니다. 오늘은 여기까지입니다",
			"chord": {
				"need": "주변에 그은 X·O 수가 숫자와 같을 때 한꺼번에 열 수 있습니다",
				"none": "주변에 열 칸이 없습니다",
				"hint": "한 번 더 누르면 주변 칸을 한꺼번에 엽니다 · 촛불 −{n}"
			},
			"reward": {
				"title": "도장 선물",
				"enter": "도장 기념입니다. 하나 고르십시오.",
				"cashEnter": "도구가 싫으시면 금고에 {cash} 넣어 드리겠습니다.",
				"button": "이걸로 받기",
				"cash": "금고에 {cash} 받기",
				"full": "도구 칸이 가득 찼습니다. 도구를 팔거나 소모품을 버려 칸을 비우면 고를 수 있습니다"
			},
			"box": {
				"arrive": "촛불이 크게 흔들립니다. 이 층 어딘가에 옛 연장함이 묻혀 있습니다",
				"dug": "옛 연장함을 캤습니다. 안에 든 도구 가운데 하나를 고릅니다",
				"scorched": "그을린 연장함입니다. 쓸 만한 건 하나뿐입니다",
				"melt": "불이 닿은 옛 연장함이 녹아 버렸습니다",
				"title": "옛 연장함",
				"kwak": ["형님들 쓰던 거로군. 하나 골라 가게.", "녹은 털었네. 고르게.", "이런 게 아직 묻혀 있었군."],
				"kwakScorch": "그을려서 하나밖에 못 건졌네.",
				"full": "도구 칸이 가득 찼습니다. 내려놓을 도구를 고르면 곽 씨가 값의 4분의 1에 사 갑니다",
				"pass": "곽 씨에게 넘기기 +{n}",
				"passEmpty": "곽 씨에게 넘기기 +{n} (고물값)",
				"passed": "곽 씨가 연장함을 받아 갔습니다. 주머니 +{n}",
				"dropped": "{name} 곽 씨에게 넘겼습니다. 주머니 +{n}",
				"took": "{name} 챙겼습니다"
			},
			"short": {
				"quote": "오늘 밤 안에 채우시면 도장 찍습니다.",
				"sell": "도구를 팔아 채우기",
				"loanAsk": "모자란 {short}, 내가 빌려줄게. 다음 도장 날 도장 값이랑 같이 {repay} 갚아.",
				"loan": "심 씨에게 빌리기: 지금 {short} 받고, 다음 도장 날 {repay} 더 내기",
				"loanUsed": "심 씨 급전은 한 계약에 한 번입니다",
				"lastNo": "마지막 도장은 빌릴 수 없습니다",
				"giveUp": "계약 해지",
				"payNow": "도장 찍기",
				"loanLine": "심 씨 빚 {n} · 다음 도장 날 도장 값과 함께 냅니다"
			},
			"keep": {
				"dug": "옛 연장함을 캤습니다. 안에 유물이 하나 들어 있습니다",
				"title": "옛 연장함 · 유물",
				"kwak": "사람 물건이로군. 챙길 텐가?",
				"take": "챙기기",
				"leave": "두고 가기",
				"took": "{name} 챙겼습니다. 이번 계약이 끝날 때까지 남습니다",
				"left": "유물을 두고 왔습니다",
				"note": "유물은 도구 칸 밖에 둡니다. 팔 수 없고 계약이 끝날 때까지 남습니다",
				"row": "유물"
			},
			"faded": {
				"locked": "오래된 자국이라 지워지지 않습니다",
				"lockedGiven": "확실한 지뢰라 지워지지 않습니다"
			},
			"unknownTool": "이름 모를 연장",
			"unknownKeep": "이름 모를 유물",
			"revealed": "이름을 알아냈습니다",
			"coach": {
				"skip": "안내 건너뛰기",
				"skipAsk": "첫 계약 안내를 건너뛰겠습니까? 이번 계약에서는 처음 만나는 장면 안내도 띄우지 않습니다. 내용은 모두 안내서에 있습니다.",
				"skipYes": "건너뛰기",
				"skipNo": "계속 배우기",
				"treasure": "여기 숫자는 주변 8칸의 지뢰와 보물을 함께 세네. 빛나는 칸을 캐 보게.",
				"treasureDone": "숫자 1이 이 보물을 셌습니다.",
				"mine": "이번엔 빛나는 이 칸을 캐 보게. 내가 옆에 있네.",
				"mineDone": "지뢰였네. 다치면 체력이 줄고, 셋을 다 잃으면 쓰러지네. 처음이니 붕대를 감아 주지.",
				"markO": "분필도 써 보세. 오른쪽 클릭 한 번이면 X, 두 번이면 O일세. 보물이 있을 것 같은 이 칸에 O를 그어 보게.",
				"markONudge": "빛나는 칸에 오른쪽 클릭을 두 번 해서 O를 긋게.",
				"digO": "O는 보물이라고 적어 둔 메모일세. 누르면 그냥 캐지. 캐 보게.",
				"digONudge": "빛나는 O 칸을 눌러 캐게.",
				"mark": "이번엔 지뢰 같은 칸이네. 오른쪽 클릭 한 번으로 X를 그어 보게. X는 여기 지뢰가 있다는 표시일세.",
				"markNudge": "빛나는 칸에 오른쪽 클릭으로 X를 긋게.",
				"blast": "X 칸을 누르면 발파하네. 촛불 4가 들고, 지뢰면 주변이 한꺼번에 열리지. 보물이었으면 녹고.",
				"blastDone": "발파로 지뢰를 지우고 주변을 열었습니다.",
				"blastNudge": "빛나는 X 칸을 눌러 발파하게.",
				"tour": [
					["candleBox", "촛불일세. 바위를 캘 때마다 하나씩 타고, 다 타면 그날은 끝이네. 오른쪽 하트가 체력이고."],
					["sign", "표지판일세. 층마다 보물 묻히는 법이 다르니, 들어서면 이것부터 읽게."],
					["stairSt", "아직 묻혀 있는 보물하고 지뢰 수."],
					["streakBox", "보물을 잇달아 캐면 콤보가 올라 값이 커지지. 지뢰를 치면 끊기네."],
					["pocketBox", "오늘 캔 돈은 주머니에 들어가네. 쓰러지면 절반을 잃으니, 넉넉하면 올라가기로 금고에 넣게."],
					["vaultBox", "금고 돈으로 3일마다 도장을 찍네. 다음 도장까지 얼마 남았는지 여기 있지."],
					["toolsBox", "밤에 심 씨한테 산 도구는 여기 들어가네."],
					["charBox", "자네가 누군지 적힌 칸이네. X 칸이나 O 칸을 누르면 무엇을 하는지 나와 있지."],
					["descBox", "마우스를 올린 칸이 무엇인지, 누르면 어떻게 되는지는 여기 나오네."],
					["runBar", "맨 위 줄엔 날짜와 달력, 설정이 있네. 도장 날은 달력을 보게."]
				],
				"next": "다음",
				"last": "시작하기",
				"shopBuy": "밤마다 심 씨 상점이 열리네. 금고 돈으로 도구를 사면 내일부터 도구 칸에서 힘을 쓰지. 하나 골라 사기를 눌러 보게.",
				"shopLook": "밤마다 심 씨 상점이 열리네. 금고 돈으로 도구를 사면 내일부터 도구 칸에서 힘을 쓰지. 오늘은 돈이 모자라니 구경만 하게.",
				"shopReroll": "다른 물건을 누르면 진열이 바뀌네. 누를 때마다 값이 오르고, 다음 밤엔 다시 40부터일세.",
				"shopDay": "다 됐으면 다음 날로 가게. 내일은 오늘 산 도구를 들고 내려가지.",
				"pay": "3일마다 도장 날이네. 그날 밤 금고 돈으로 값을 내면 도장이 찍히고, 다섯이면 광산은 자네 것일세. 모자라면 계약은 거기서 끝이네.",
				"gift": "도장을 찍으면 구 실장이 선물을 주네. 도구 셋 가운데 하나를 고르거나 금고 돈을 받게.",
				"chord": "이 숫자 주변에 그은 표시 수가 숫자와 같아졌네. 서 있는 숫자를 한 번 더 누르면 나머지를 한꺼번에 여네. 촛불은 1일세.",
				"chordNudge": "서 있는 숫자를 한 번 더 누르게.",
				"screenNudge": "빛나는 단추를 누르게.",
				"stair": "저기 계단 보이지? 바위를 다 깰 건 없네. 계단 바위를 캐고, 올라서서 한 번 더 누르게.",
				"fork": "여기서 다음 층을 고르네. 내려가면 촛불이 들고 이 층으로는 못 돌아오지. 오늘은 더 파기를 누르게.",
				"forkDone": "계단은 언제든 다시 누를 수 있습니다.",
				"nudge": "거기 말고 빛나는 데를 누르게.",
				"forkNudge": "아직 내려가지 말고 더 파기를 누르게.",
				"who": "곽 씨",
				"note": "곽 씨의 낙서",
				"ok": "확인",
				"close": "닫기",
				"tipWho": "처음"
			},
			"gradePenText": {
				"candle": "하루 촛불이 {n}입니다",
				"capMinus": "콤보가 끝까지 올라도 {n}개 단계 낮은 데서 멈춥니다",
				"mines": "층마다 지뢰가 {n}개 더 묻힙니다",
				"stair": "계단을 내려갈 때 촛불이 {n} 더 듭니다",
				"shopMinus": "상점 진열이 {n}개 줄어듭니다",
				"collapseAll": "쓰러지면 오늘 주머니를 모두 잃습니다",
				"noGift": "도장 선물이 없습니다",
				"hp": "최대 체력이 {n} 줄어듭니다",
				"none": "불리한 조건이 없습니다",
				"added": "새로"
			},
			"blasterMiss": "지뢰가 아닌 X가 {k}칸 섞여 있었습니다. 촛불 -{n}.",
			"fuse": {
				"talk": "이 둘, 합쳐지겠네. 품삯은 안 받네.",
				"hint": "곽 씨: \"이건 짝이 있으면 합쳐지겠네.\"",
				"boxHint": "곽 씨: \"옛 연장이군. 이건 뭔가하고 합쳐지는데…\"",
				"recipe": "합치기: {mate} 합치면 {name} · 둘 가운데 하나는 연장함에서 나온 것이어야 합니다",
				"old": "연장함에서 나온 옛 연장",
				"button": "합치기",
				"done": "곽 씨가 {a} {b} 합쳐 {name} 만들었습니다"
			},
			"chunkShownFloor": "큰 덩이 층 · 금빛 테두리가 덩이 자리입니다. 숫자는 덩이를 칸마다 따로 셉니다",
			"stageChange": {
				"mul": "내일부터 캔 값 ×{mul}",
				"deep": "내일부터 갱이 한 층 깊어져 지뢰도 보물도 늘어납니다",
				"same": "캔 값은 그대로입니다"
			},
			"daily": "오늘의 광산",
			"deeper": "깊을수록 보물이 많고 비싼 보물이 잘 나옵니다. 지뢰도 늘고, 내려가는 촛불도 늘어납니다",
			"terms": {
				"콤보": "지뢰를 치지 않고 보물을 연달아 캐면 콤보가 1개 단계씩 오르고, 8단계까지 오르면 보물 값이 세 배입니다. 지뢰를 치면 0단계로 돌아갑니다",
				"오늘 주머니": "오늘 캔 돈입니다. 올라가면 금고로 옮깁니다. 쓰러지면 절반을 잃습니다",
				"금고": "모아 둔 돈입니다. 도장 값을 내고 도구를 삽니다. 쓰러져도 줄지 않습니다",
				"도장": "광산 값을 나눠 낼 때마다 권리증에 도장을 찍습니다. 도장 찍는 날 밤에 금고가 모자라면 계약이 끝납니다",
				"촛불": "하루 동안 일할 수 있는 양입니다. 바위를 캐면 1, 발파하면 4, 계단을 내려가면 2 + 도착하는 층 번호만큼 탑니다. 다 타면 그날은 끝납니다",
				"체력": "지뢰를 치면 1 줄어듭니다. 0이 되면 쓰러져서 오늘 주머니의 절반을 잃습니다. 다음 날 다시 찹니다",
				"광맥": "그 층에 보물이 묻힌 규칙입니다. 규칙을 알면 숫자만으로는 모르는 칸이 보물인지 지뢰인지 가릴 수 있습니다",
				"발파": "촛불 4를 써서 X를 그은 칸에 불을 붙입니다. 지뢰면 다치지 않고 터져서 주변이 열립니다. 보물이면 녹아 없어집니다",
				"두드려 보기": "고른 칸 하나가 지뢰인지 아닌지 알려 줍니다. 촛불이 2 듭니다",
				"가진 도구": "갖고만 있어도 효과가 나는 도구입니다. 칸이 가득 차면 하나를 팔거나 바꿔서 자리를 만듭니다",
				"옛 연장함": "지하 2층부터 가끔 보물 자리에 묻혀 있습니다. 숫자에는 보물로 셉니다. 캐면 도구 하나를 고르거나 유물을 챙기고, 불에 닿으면 녹습니다",
				"버튼으로 쓰는 것": "버튼을 누르고 갱에서 칸을 골라 씁니다",
				"남은 보물·지뢰": "이 층에 아직 묻혀 있는 보물과 지뢰의 수입니다. 다 세면 마지막 칸도 알 수 있습니다",
				"큰 덩이": "도장 찍는 날 묻히는 큰 보물입니다. 금빛 테두리 안 칸을 다 캐야 값을 받습니다",
				"지하 층": "깊을수록 보물이 많고 비싼 보물이 잘 나옵니다. 지뢰도 늘고, 내려가는 촛불도 늘어납니다",
				"시세": "도장을 찍으면 다음 날부터 캔 값이 오르거나 갱이 깊어집니다"
			},
			"mineJudge": {
				"known": "피할 수 있었던 칸입니다. 숫자와 표지판만으로 지뢰인 줄 알 수 있었습니다",
				"bet": "보물 아니면 지뢰인 칸이었습니다. 이번에는 지뢰였습니다",
				"unknown": "숫자만으로는 가리기 어려운 칸이었습니다"
			},
			"light": {
				"first": "저쪽 바닥에 빛이 번져 있습니다. 계단이 가까이 있습니다",
				"none": "오늘은 어디에도 빛이 안 샙니다",
				"graffiti": "빛이 새는 쪽에 계단이 있습니다.",
				"rock": "빛이 새는 바위 밑이 계단입니다."
			},
			"gift": {
				"title": "중개소 선물",
				"enter": "계약 기념입니다. 셋 가운데 하나 가져가십시오.",
				"enter2": "고르신 건 장마까지 손님 겁니다. 그 뒤엔 갱에 두고 나오셔야 합니다.",
				"button": "이걸로 받기",
				"after": "나머지 둘은 심 씨 가게에 나올 수도 있습니다. 그땐 제값입니다."
			},
			"opening": [
				{
					"cap": "달못 탄광이 문을 닫고, 폐광 하나가 헐값에 나왔습니다."
				},
				{
					"who": "구 실장",
					"cap": "장마가 오면 갱은 물에 잠깁니다. 그 전 15일 동안 다섯 번에 나눠 받겠습니다."
				},
				{
					"cap": "촛불 하나와 곡괭이 한 자루를 챙겨 갱구에 섰습니다. 옆에서 구조꾼 곽 씨가 손을 들었습니다."
				}
			],
			"guide": {
				"title": "안내서",
				"goalH": "목적",
				"flowH": "하루와 계약의 흐름",
				"basicH": "기본",
				"meetH": "만난 것",
				"unmet": "아직 만나지 않았습니다",
				"note": "처음",
				"goal": "장마가 오기 전 15일 동안 광산 값을 다섯 번에 나눠 냅니다. 3일마다 밤에 도장을 찍고, 다섯 번째 도장을 찍으면 광산이 넘어옵니다. 도장 찍는 날 금고가 모자라면 계약이 끝납니다.",
				"flow": [
					["낮", "갱에서 숫자를 읽고 바위를 깨 보물을 캡니다. 촛불이 다 타거나 올라가기를 누르면 하루가 끝납니다."],
					["층", "계단으로 내려갈수록 보물이 많고 비쌉니다. 갈림길에서 다음 층의 광맥을 고릅니다."],
					["밤", "오늘 주머니가 금고로 들어갑니다. 상점에서 도구를 사거나 팝니다."],
					["도장 찍는 날", "3일마다 밤에 금고에서 도장 값을 냅니다. 도장마다 선물을 하나 고르고, 그 뒤로 캔 값이 오르거나 갱이 깊어집니다."],
					["계약 끝", "마지막 도장을 찍고 금고에 남은 돈이 점수입니다. 마지막 도장 뒤에는 끝없는 갱에서 더 버틸 수 있습니다."]
				],
				"basic": [
					["숫자", "숫자는 주변 8칸의 아직 안 깨진 지뢰와 보물을 합친 수입니다."],
					["콤보", "보물을 연달아 캐면 콤보가 1개 단계씩 오르고, 8단계까지 오르면 보물 값이 세 배입니다. 지뢰를 치면 0단계로 돌아갑니다."],
					["체력", "지뢰를 치면 1 줄어듭니다. 0이 되면 쓰러져서 오늘 주머니의 절반을 잃습니다."],
					["광맥", "층마다 보물이 묻힌 규칙이 하나 있고, 화면 위 표지판에 적혀 있습니다. 규칙을 알면 숫자만으로는 모르는 칸도 가릴 수 있습니다."],
					["분필", "오른쪽 클릭할 때마다 X, O, 지움 순서로 바뀝니다. 지뢰나 보물이라고 생각한 칸에 적어 두는 표시입니다."],
					["발파", "X를 그은 칸을 누르면 촛불 4를 써서 불을 붙입니다. 지뢰면 다치지 않고 터지고, 보물이면 녹아 없어집니다."],
					["주변 한꺼번에 열기", "숫자만큼 주변에 X나 O를 그었으면, 그 숫자를 한 번 더 눌러 나머지 덮인 칸을 한꺼번에 엽니다. 촛불은 1만 듭니다."]
				],
				"meet": {
					"flow": ["밤과 도장", "하루는 갱에서 캐고 밤에는 상점에 들릅니다. 3일마다 밤에 도장을 찍고, 다섯 번째 도장이면 광산이 넘어옵니다. 흐름은 일시 정지 화면의 안내서에서 다시 볼 수 있습니다."],
					"gift": ["도장 선물", "도장을 찍은 밤마다 도구 셋 가운데 하나를 고르거나 금고 돈을 받습니다. 마지막 도장에는 없습니다."],
					"box": ["옛 연장함", "지하 2층부터 가끔 보물 자리에 묻혀 있습니다. 숫자에는 보물로 셉니다. 캐면 그 자리에서 도구 하나를 고릅니다."],
					"relic": ["유물", "옛 연장함에 가끔 사람 물건이 들어 있습니다. 도구 칸 밖에 따로 두고 팔 수 없으며, 효과는 이번 계약 끝까지 갑니다."],
					"fuse": ["도구 합치기", "도장을 찍은 밤, 짝이 맞는 도구 둘을 가지고 있으면 곽 씨가 하나로 합쳐 줍니다. 둘 가운데 하나는 옛 연장함에서 나온 것이어야 합니다."],
					"reroll": ["다른 물건", "상점 진열을 새 물건으로 바꿉니다. 한 밤에 누를 때마다 값이 40씩 오르고, 다음 밤에 40으로 돌아갑니다."],
					"chunk": ["큰 덩이", "도장 찍는 날마다 큰 보물이 묻힙니다. 금빛 테두리 안 칸을 다 캐야 값을 받고, 숫자는 덩이를 칸마다 따로 셉니다."],
					"faded": ["바랜 분필 자국", "앞서 다녀간 광부가 그은 X와 O입니다. 늘 맞고, 오른쪽 클릭으로도 바뀌지 않습니다."],
					"loan": ["심 씨 급전", "도장 값이 모자란 밤, 한 계약에 한 번 심 씨에게 모자란 만큼 빌릴 수 있습니다. 다음 도장 날 도장 값에 얹어 더 갚습니다."],
					"endless": ["끝없는 갱", "장마가 늦어지면 마지막 도장 뒤에도 3일마다 관리비로 1.5배 도장을 찍으며 버틸 수 있습니다."],
					"payoff": ["남은 도장 모두 찍기", "금고 돈으로 남은 도장 값을 한꺼번에 낼 수 있습니다. 내면 계약이 끝나고, 끝없는 갱으로 이어 갈 수 있습니다. 더 캐려면 그대로 다음 날로 갑니다."],
					"cons": ["소모품", "도구 칸에 들어가는 한 번 쓰는 물건입니다. 같은 것은 한 칸에 쌓이고, 칸을 눌러서 씁니다. 팔 수는 없고 버릴 수는 있습니다."],
					"backroom": ["도 씨 평상", "상점 창 위 '도 씨 평상' 탭으로 들어갑니다. 하룻밤 한 판이고, 놀이는 밤마다 바뀝니다. 금고에서 100·200·400 가운데 하나를 걸고, 건 판은 끝까지 합니다."],
					"backmatch": ["성냥개비 뽑기", "성냥을 하나씩 뽑습니다. 성한 것이 나올수록 받을 돈이 오르고, 부러진 것을 뽑으면 판돈을 잃습니다. 그 전에는 언제든 멈출 수 있습니다."]
				}
			},
			"axisName": {
				"콤보": "콤보 도구",
				"발파": "발파 도구",
				"와르르": "와르르 도구",
				"분필": "분필 도구",
				"정보": "정보 도구",
				"열림": "열림 도구",
				"보물": "보물 도구",
				"깊이": "깊이·하루 도구",
				"금고": "금고·칸 도구",
				"소모품": "소모품 도구",
				"": "두루 쓰는 도구"
			},
			"vaultTools": {
				"kwakBack": "곽 씨 표식: 어제 떨어뜨린 돈의 절반 {n}을 되찾았습니다",
				"toothLoss": "금 이빨: 다쳐서 오늘 주머니 {n}을 잃었습니다",
				"kwakLine": "그중 곽 씨 표식으로 되찾은 돈",
				"toothLine": "그중 금 이빨로 잃은 돈",
				"vaultNote": "금고로 바로",
				"moved": "{name} 자리를 옮겼습니다",
				"cart": "광차",
				"moveHint": "도구를 끌어 다른 칸에 놓으면 자리가 바뀝니다"
			},
			"cons": {
				"kind": "소모품",
				"got": "{name} {n}개를 챙겼습니다",
				"noRoom": "도구 칸이 가득 차서 {name} 챙기지 못했습니다",
				"dropped": "{name} 버렸습니다",
				"armed": "성냥을 켰습니다. 촛불 없이 발파할 X 칸을 누르십시오",
				"cancel": "오른쪽 클릭이나 성냥을 다시 누르면 그만둡니다",
				"xHint": "누르면 촛불 없이 터뜨립니다",
				"have": "지금 {n}개",
				"hpFull": "체력이 가득합니다. 붕대는 그대로 둡니다",
				"mapNone": "이 층에는 숫자로 모르는 지뢰가 남아 있지 않습니다. 지도 조각은 그대로 둡니다",
				"bandage": "붕대를 감았습니다. 체력이 {n} 늘었습니다",
				"stub": "몽당초를 켰습니다. 촛불이 {n} 늘었습니다",
				"mapscrap": "지도 조각을 펼쳤습니다. 지뢰 하나에 바랜 X가 그어졌습니다",
				"noSell": "팔 수 없습니다. 버리면 돈을 받지 않습니다",
				"dropAsk": "{name} {n}개를 버리시겠습니까? 돈은 받지 않습니다",
				"drop": "버리기",
				"boxNote": "소모품 · 같은 것끼리 한 칸에 쌓입니다"
			},
			"backRoom": {
				"door": "도 씨 평상",
				"title": "도 씨 평상",
				"tabShop": "심 씨 가게",
				"tabPq": "도 씨 평상",
				"tabDone": "오늘은 끝",
				"who": "도 씨",
				"again": "한 판 더",
				"meetWho": "심 씨",
				"meet": "저녁마다 도 씨가 우리 가게 앞 평상에서 판을 벌여. 구경은 공짜야.",
				"stakeH": "판돈",
				"vault": "금고",
				"reset": "다시",
				"bet": "걸기",
				"leave": "나가기",
				"stakeNone": "판돈 단추를 누르십시오",
				"stakeSum": "판돈 {n}",
				"poor": "금고에 100이 없어 판에 앉을 수 없습니다",
				"live": "판이 끝나야 나갈 수 있습니다",
				"games": {
					"env": {
						"name": "사발 야바위",
						"rule": "빈 자리, 동전 하나, 금 알갱이 셋을 막걸리 사발 셋으로 덮어 섞습니다. 사발 하나를 고르면 그 밑에 든 만큼 받습니다.",
						"faces": ["빈 사발", "동전 하나", "금 알갱이 셋"],
						"labels": ["빈 사발", "본전", "세 배"],
						"pick": "사발 하나를 누르십시오",
						"watch": "도 씨가 사발을 섞습니다"
					},
					"match": {
						"name": "성냥개비 뽑기",
						"rule": "도 씨가 바닥에 늘어놓은 성냥 다섯 가운데 하나의 머리를 부러뜨리고, 손으로 머리 쪽을 덮어 섞습니다. 꼬리를 하나씩 뽑아 성한 것이 나올 때마다 받을 돈이 오르고, 언제든 챙길 수 있습니다.",
						"pick": "꼬리 하나를 누르면 그 성냥을 뽑습니다",
						"watch": "도 씨가 하나를 부러뜨려 손으로 덮고 섞습니다",
						"take": "챙기기 {n}",
						"takeNone": "챙기기",
						"burnt": "부러진 성냥",
						"ladderH": "뽑은 개수 · 받을 돈",
						"count": "남은 성냥 {n}개 · 부러진 것 {b}개",
						"countPre": "성냥 {n}개 · 걸면 도 씨가 하나를 부러뜨립니다",
						"next": "한 개 더 성하면 {n}",
						"first": "한 개 성하면 {n}",
						"unit": "{k}개"
					},
					"bj": {
						"name": "스물하나",
						"rule": "1부터 10까지 새긴 놋쇠 패를 받습니다. 멈춘 합만큼 받고, 21을 넘으면 판돈을 잃습니다.",
						"hit": "한 장 더",
						"stand": "멈추기",
						"sumH": "합",
						"tableH": "멈추면",
						"low": "16 이하",
						"over": "22 이상"
					}
				},
				"result": {
					"envWin": "{face}입니다. 금고에 {n이} 들어왔습니다.",
					"envEven": "동전 하나입니다. 판돈 {s이} 그대로 돌아왔습니다.",
					"envLose": "빈 사발입니다. 판돈 {s을} 잃었습니다.",
					"matchTake": "성냥 {k}개에서 멈췄습니다. 금고에 {n이} 들어왔습니다.",
					"matchAll": "넷 다 성했습니다. 금고에 {n이} 들어왔습니다.",
					"matchLose": "부러진 성냥입니다. 판돈 {s을} 잃었습니다.",
					"bjStand": "{sum}에서 멈췄습니다. 금고에 {n이} 들어왔습니다.",
					"bjBust": "{sum}, 21을 넘었습니다. 판돈 {s을} 잃었습니다."
				},
				"log": {
					"win": "도 씨 평상: 판돈 {s}, 받은 돈 {n}",
					"lose": "도 씨 평상: 판돈 {s을} 잃었습니다"
				},
				"talk": {
					"open": ["어서 와. 평상 끝자리는 늘 비워 둬.", "앉아. 등불 밑이 제일 잘 보여.", "오늘은 파리만 날렸어. 마침 잘 왔네.", "갱에서 막 올라온 얼굴이구먼. 앉아서 숨 좀 돌려.", "갱이 하나씩 닫히니 평상에 사람이 늘어."],
					"openSign": ["그 패를 들고 왔네. 오늘은 얼마든 받아 줄게.", "단골 패 손님이시구먼. 판돈은 자네가 정해."],
					"poor": ["빈 주머니로는 못 앉아. 구경만 하고 가.", "금고부터 채워 와. 평상 자리는 비워 둘게."],
					"env": ["잘 봐 둬. 봐도 소용은 없겠지만.", "사발 셋 가운데 하나는 비었어. 눈 깜빡이지 마."],
					"match": ["부러진 놈은 하나뿐이야. 골라 봐.", "꼬리만 보면 다 똑같지."],
					"bj": ["두 장 줬어. 합부터 세 봐.", "스물하나까지는 괜찮아. 한 끗이라도 넘으면 내 거고."],
					"safe": ["아직 성하네. 한 번 더 갈 거야?", "손이 안 떨리는구먼.", "여기서 챙겨도 아무도 뭐라 안 해."],
					"hit": ["음, 나쁘지 않은 숫자네.", "한 장 더 받을 거야?", "패가 자네 편인지 아직 모르겠어."],
					"win": ["아까운 돈이 나가는구먼. 가져가.", "오늘은 패가 자네 편이었네.", "운이 붙었어. 다음엔 내가 받을 차례야."],
					"big": ["허, 이건 나도 오랜만에 보는 판이네.", "장부를 새로 사야겠어. 가져가."],
					"even": ["본전이야. 서로 잃은 건 없네.", "오늘은 비긴 걸로 하자. 그냥 돌려줄게."],
					"part": ["반은 돌려줄게. 나머지는 내 거고.", "조금 덜 잃었네."],
					"lose": ["고마워. 이 돈은 잘 쓸게.", "등잔 기름값은 벌었네. 또 와."],
					"loseEnv": ["사발 밑이 비었네. 내가 뺀 건 아니야."],
					"loseMatch": ["부러진 놈을 뽑았구먼. 아까 그 똑 소리 들었지."],
					"loseBj": ["넘었네. 그 패는 내가 걷을게."],
					"take": ["거기서 멈추는 사람은 드물어. 셈이 빠르네.", "에이, 벌써 챙겨? 한 개만 더 뽑지."]
				},
				"gambler": {
					"open": ["또 왔네. 지난번 외상은 장마 전에 갚는 거지.", "노름꾼이 폐광을 샀다며. 동네에 소문 다 났어.", "자네 손버릇은 내가 제일 잘 알아. 앉아."],
					"env": ["자네한텐 설명 안 해도 되지. 시작해."],
					"match": ["자네한텐 설명 안 해도 되지. 시작해."],
					"bj": ["자네한텐 설명 안 해도 되지. 패 받아."],
					"win": ["손은 안 녹슬었네. 그래도 외상 장부는 안 지워.", "이 돈으로 갱도 값부터 내. 또 여기 붓지 말고."],
					"big": ["예전 그 손 그대로구먼. 동네에 말하지 마."],
					"lose": ["자네는 늘 한 장이 많아. 예전부터 그랬지.", "외상은 외상이고, 이건 따로 받을게."]
				}
			}
		},
		"TUTORIAL": {
			"seed": 20261120,
			"floors": {
				"1": {
					"rule": "plain",
					"start": [7, 5],
					"map": ["..............m", "g..m..g..m..G..", "...............", ".m...g.......g.", "...............", ".......@...m.s.", ".g.............", ".............m.", "...............", "m..g..m..g..m..", "..m....m...m..m"],
					"graffiti": [
						{
							"x": 9,
							"y": 7,
							"w": 3,
							"text": "밑줄 그어진 숫자 옆에 계단이 있습니다.",
							"stairHint": true
						},
						{
							"x": 9,
							"y": 0,
							"w": 5,
							"text": "빛이 새는 쪽에 계단이 있습니다.",
							"stairHint": true
						}
					],
					"glow": [
						[5, 3]
					],
					"coach": {
						"treasure": [5, 3],
						"mine": [11, 5],
						"oCell": [13, 3],
						"blast": [13, 7]
					}
				},
				"2": {
					"rule": "pair",
					"options": ["plain", "pair"],
					"bonus": {
						"plain": "candle",
						"pair": "streak"
					},
					"start": [13, 5],
					"maps": {
						"pair": ["...............", "...............", "m..m..m........", "...........g...", "......m...mg...", "g......m..m..@.", "gm..m.....m....", "..m.........g..", ".........mg.g..", "....s.....G....", "......m......m."],
						"plain": ["...............", "...............", ".......mm......", "..m.m....g..mm.", "...gm..........", "....g....g...@.", "..m............", ".m...gm.m.gm...", ".m.......G..G..", "....s..........", "......m........"]
					},
					"glow": {
						"plain": [
							[12, 8]
						]
					},
					"graffitiRule": {},
					"graffiti2": ""
				},
				"3": {
					"rule": "border",
					"options": ["border", "lonely"],
					"bonus": {
						"border": "value",
						"lonely": "candle"
					},
					"start": [4, 9],
					"map": ["mG..m....g.....", "......g..m.g...", ".....m.......G.", "...............", ".....m.........", "...............", ".m....X.m....m.", ".m.....X...m...", ".O..........m..", "....@......gs.m", "..g.....gm....."]
				}
			},
			"later": {
				"2-1": {
					"rule": "border",
					"k": 1,
					"text": "쓰러지면 제가 끌어냅니다. 수고비로 주머니 절반, 금고는 안 건드립니다. (옆 갱 곽)"
				},
				"2-2": {
					"options": ["pair", "lonely"],
					"k": {
						"pair": 0,
						"lonely": 0
					},
					"text": "숫자로는 못 가르는 두 칸입니다. 저라면 다른 쪽부터 풉니다."
				},
				"3-3": {
					"options": ["border", "lonely"],
					"text": "큰 덩이 둘레의 숫자부터 푸십시오. 콤보를 이어 가며 덩이를 캐면 값이 커집니다."
				}
			},
			"gang": {
				"2": "thin",
				"3": "moon"
			},
			"firstRule": {
				"2": "border"
			},
			"b3Graffiti": {
				"x": "",
				"o": "불이 꺼져도 O는 보입니다. 미리 그어 두십시오.",
				"stair": "계단이 무너져 막혔습니다. 남은 보물을 캐고 올라가기를 누르십시오."
			}
		},
		"TREASURE_NAMES": {
			"1": "금 알갱이",
			"2": "청록 보석",
			"3": "금잔"
		}
	}

const FUNCTION_SLOTS = ["TOOLS[0].hooks.on_day_start", "TOOLS[0].hooks.on_streak_break", "TOOLS[1].hooks.on_break", "TOOLS[4].hooks.on_day_start", "TOOLS[4].hooks.on_mine", "TOOLS[5].hooks.on_mark_hit", "TOOLS[7].hooks.on_blast_mine", "TOOLS[8].hooks.on_blast", "TOOLS[16].hooks.on_floor_enter", "TOOLS[16].hooks.on_treasure", "TOOLS[17].hooks.on_treasure", "TOOLS[18].hooks.on_treasure", "TOOLS[19].hooks.on_day_end", "TOOLS[20].hooks.on_treasure", "TOOLS[21].hooks.on_opened", "TOOLS[22].hooks.on_treasure", "TOOLS[23].badge", "TOOLS[23].hooks.on_treasure", "TOOLS[24].badge", "TOOLS[24].hooks.on_floor_leave", "TOOLS[24].hooks.on_mine", "TOOLS[24].hooks.on_treasure", "TOOLS[25].badge", "TOOLS[25].hooks.on_mark_hit", "TOOLS[25].hooks.on_treasure", "TOOLS[26].badge", "TOOLS[26].hooks.on_blast_mine", "TOOLS[26].hooks.on_blast_melt", "TOOLS[26].hooks.on_treasure", "TOOLS[27].badge", "TOOLS[27].hooks.on_hurt", "TOOLS[27].hooks.on_day_end", "TOOLS[27].hooks.on_treasure", "TOOLS[28].badge", "TOOLS[28].hooks.on_floor_enter", "TOOLS[29].badge", "TOOLS[29].hooks.on_floor_leave", "TOOLS[29].hooks.on_treasure", "TOOLS[30].badge", "TOOLS[30].hooks.on_floor_enter", "TOOLS[30].hooks.on_break", "TOOLS[30].hooks.on_treasure", "TOOLS[31].badge", "TOOLS[31].hooks.on_treasure", "TOOLS[31].hooks.on_day_end", "TOOLS[32].badge", "TOOLS[32].hooks.on_streak_break", "TOOLS[32].hooks.on_treasure", "TOOLS[33].badge", "TOOLS[33].hooks.on_blast_mine", "TOOLS[34].badge", "TOOLS[34].hooks.on_opened", "TOOLS[34].hooks.on_mine", "TOOLS[35].hooks.on_treasure", "TOOLS[36].hooks.on_streak_break", "TOOLS[37].hooks.on_mine", "TOOLS[38].badge", "TOOLS[38].hooks.on_floor_enter", "TOOLS[38].hooks.on_ignite", "TOOLS[38].hooks.on_treasure", "TOOLS[39].hooks.on_blast", "TOOLS[40].hooks.on_ignite", "TOOLS[41].hooks.on_floor_enter", "TOOLS[41].hooks.on_ignite", "TOOLS[41].hooks.on_floor_leave", "TOOLS[42].hooks.on_chain_open", "TOOLS[43].badge", "TOOLS[43].hooks.on_chain_open", "TOOLS[43].hooks.on_mine", "TOOLS[44].hooks.on_break", "TOOLS[45].hooks.on_chain_open", "TOOLS[46].hooks.on_chord", "TOOLS[47].badge", "TOOLS[47].hooks.on_chain_open", "TOOLS[47].hooks.on_treasure", "TOOLS[49].hooks.on_mark_hit", "TOOLS[50].hooks.on_floor_enter", "TOOLS[50].hooks.on_blast_mine", "TOOLS[51].hooks.on_hit", "TOOLS[51].hooks.on_mark_hit", "TOOLS[52].iconNow", "TOOLS[53].left", "TOOLS[53].badge", "TOOLS[53].use", "TOOLS[54].left", "TOOLS[54].badge", "TOOLS[54].use", "TOOLS[55].hooks.on_treasure", "TOOLS[56].hooks.on_treasure", "TOOLS[57].rowDone", "TOOLS[57].hooks.on_treasure", "TOOLS[57].hooks.on_break", "TOOLS[58].hooks.on_blast_mine", "TOOLS[59].badge", "TOOLS[59].hooks.on_floor_enter", "TOOLS[59].hooks.on_treasure", "TOOLS[60].hooks.on_treasure", "TOOLS[61].hooks.on_treasure", "TOOLS[62].hooks.on_treasure", "TOOLS[63].hooks.on_treasure", "TOOLS[64].hooks.on_floor_enter", "TOOLS[64].hooks.on_treasure", "TOOLS[65].hooks.on_treasure", "TOOLS[66].hooks.on_treasure", "TOOLS[67].hooks.on_treasure", "TOOLS[68].hooks.on_treasure", "TOOLS[69].badge", "TOOLS[69].hooks.on_descend_cost", "TOOLS[69].hooks.on_descend", "TOOLS[70].badge", "TOOLS[70].hooks.on_descend", "TOOLS[71].hooks.on_treasure", "TOOLS[72].hooks.on_treasure", "TOOLS[73].badge", "TOOLS[73].hooks.on_night", "TOOLS[73].hooks.on_floor_enter", "TOOLS[74].hooks.on_treasure", "TOOLS[74].hooks.on_hurt", "TOOLS[75].badge", "TOOLS[75].hooks.on_night", "TOOLS[76].badge", "TOOLS[76].hooks.on_night", "TOOLS[81].badge", "TOOLS[81].hooks.on_treasure", "TOOLS[82].badge", "TOOLS[82].hooks.on_treasure", "TOOLS[84].hooks.on_day_end", "TOOLS[85].hooks.on_day_end", "TOOLS[86].hooks.on_floor_enter", "TOOLS[87].hooks.on_consumable_use", "TOOLS[88].hooks.on_treasure", "TOOLS[89].hooks.on_consumable_used", "TOOLS[90].hooks.on_consumable_check", "TOOLS[90].hooks.on_consumable_used", "TOOLS[91].hooks.on_mine", "TOOLS[91].hooks.on_break", "TOOLS[92].hooks.on_floor_leave", "TOOLS[93].hooks.on_shop_open", "TOOLS[94].hooks.on_treasure", "TOOLS[98].hooks.on_consumable_use", "TOOLS[99].hooks.on_consumable_used", "TOOLS[100].hooks.on_ignite_cost", "TOOLS[105].hooks.on_treasure", "TOOLS[106].hooks.on_chain_open", "TOOLS[107].badge", "TOOLS[107].hooks.on_day_start", "TOOLS[107].hooks.on_chain_open", "TOOLS[107].hooks.on_treasure", "TOOLS[108].hooks.on_floor_leave"]

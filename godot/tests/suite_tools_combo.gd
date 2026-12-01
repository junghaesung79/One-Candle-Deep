# prototype/tests/tools_combo.test.ts 를 옮긴 것: 콤보·발파·열림 도구(reviews/23 3.1~3.3). 도구마다 효과 하나씩
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

# 손으로 그린 층(15×11). . 빈칸  m 지뢰  X 분필 X가 그어진 지뢰  g 금 알갱이  @ 서 있는 자리(열린 칸)
static func blank() -> Array:
	var a := []
	for i in 11: a.append("...............")
	return a

static func put(rows: Array, marks: Array) -> Array:
	var out := rows.duplicate()
	for m in marks:
		var s: String = out[m[1]]
		out[m[1]] = s.substr(0, m[0]) + m[2] + s.substr(m[0] + 1)
	return out

# 도구를 쥐고 하루를 시작한 뒤 층을 그림으로 바꿔요. 자갈은 0으로 둬요(자갈 상자 검사만 따로)
func setup(tools: Array, map_: Array, opt: Dictionary = {}) -> Dictionary:
	var r: Dictionary = Core.newRun(opt.get("seed", 4242))
	r.owned.append_array(tools)
	Core.startDay(r)
	var px := 7
	var py := 5
	for y in map_.size():
		var x: int = map_[y].find("@")
		if x >= 0: px = x; py = y
	if not map_.any(func(row): return row.contains("s")): map_ = put(map_, [[11, 9, "s"]])   # 층에는 계단이 하나 있어야 해요
	var f: Dictionary = Core.floorFromMap(map_.map(func(row): return row.replace("@", ".")), 1, opt.get("rule", "plain"), px, py, 7)
	if not opt.get("gravel", false):
		for c in f.cells: c.res = 0
	var me: Dictionary = Core.cellAt(f, px, py)
	me.cover = "open"
	r.d.floor = f; r.d.px = px; r.d.py = py; r.d.candle = 60
	return r

func cell(r: Dictionary, x: int, y: int) -> Dictionary:
	return Core.cellAt(r.d.floor, x, y)

func mc(r: Dictionary):
	return Core.consumableCount(r, "matchstick")

# 왼쪽 위 구석에 지뢰를 몰아 둔 넓은 빈 층: 가운데를 깨면 크게 열려요
func wide() -> Array:
	return put(blank(), [[0, 0, "m"], [1, 0, "m"], [0, 1, "m"], [14, 10, "m"], [13, 10, "m"], [7, 5, "@"]])

func cases() -> Array:
	return [
		["모두 v2.2 상점 풀에 있고 그림이 있어요", t_pool],
		["숫돌: 콤보가 끝까지 오른 채로 캐면 촛불 2", t_whetstone],
		["큰 숫자 부적: 5 이상인 숫자가 열리면 콤보 1개 단계", t_bignum],
		["저녁 교대: 촛불 10 이하에서 캔 보물은 콤보 2개 단계", t_dusk],
		["일곱 번째 곡괭이: 일곱 번째 보물은 두 배, 날을 넘겨 셉니다", t_pick7],
		["쉬지 않는 곡괭이: 지뢰 없이 층을 떠나면 5%, 지뢰를 치면 0", t_tireless],
		["장인 앞치마: 4 이상을 연 뒤 지뢰를 쳐도 콤보가 그대로", t_apron],
		["말발굽: 첫 실수 전까지 보물 값 25%", t_horseshoe],
		["곽 씨 부싯돌: 4단계 이상에서 끊기면 성냥", t_flint],
		["화약 장갑: 곡괭이로 지뢰를 쳐서 다치면 주변 X가 촛불 없이 터짐", t_firegloves],
		["도화선 묶음: 한 층에서 세 번 발파하면 다음 보물 콤보 2개 단계", t_fusebundle],
		["맞불: 한 번에 지뢰 둘 이상이면 콤보 1개 단계", t_counterfire],
		["불꽃 장부: 콤보 4단계 이상이면 발파 촛불 2", t_sparkbook],
		["쉬는 손: 발파 없이 층을 떠나면 성냥", t_resthand],
		["연쇄 장부(v2.2): 한 번에 15칸 이상 열리면 촛불 3", t_ledger],
		["선광 체(v2.2): 열린 칸 10개마다 다음 보물 10%, 최대 두 배", t_moonsieve],
		["측량 수첩: 한 번에 10칸 이상 열리면 확실한 지뢰에 X", t_surveybook],
		["부적 실: 한 번에 20칸 이상 열리면 다음 지뢰에 콤보가 그대로", t_charmthread],
		["부채 삽: 보물을 캐면 주변의 안전이 확실한 칸이 열림", t_fanshovel],
		["성냥 통: 한 번에 25칸 이상 열리면 성냥", t_matchtin],
		["날랜 손: 주변 한꺼번에 열기로 8칸 이상이면 촛불 1을 돌려받음", t_quickhand],
		["큰 와르르: 한 번에 30칸 이상 열리면 다음에 캔 보물 두 배", t_bigtumble],
		["자갈 상자: 와르르 자갈 값 두 배", t_gravelbox],
	]

func t_pool():
	var ids := ["whetstone", "bignum", "dusk", "pick7", "tireless", "apron", "horseshoe", "flint", "firegloves", "fusebundle", "counterfire", "sparkbook", "resthand",
		"ledger", "moonsieve", "surveybook", "charmthread", "fanshovel", "matchtin", "quickhand", "bigtumble", "gravelbox"]
	var pool: Array = Core.toolPool().map(func(t): return t.id)
	for id in ids:
		var t = Core.TOOL_BY_ID.get(id)
		T.check(t != null and pool.has(id) and J.t(t.get("icon")) and J.t(t.get("desc")) and t.price > 0, id + " in v22 pool")
	var re := RegEx.create_from_string("R\\d|[a-z]{4,}")
	T.check(Core.TOOLS.filter(func(t): return ids.has(t.id)).all(func(t): return re.search(t.desc) == null), "no internal codes in text")
	return true

func t_whetstone():
	var r := setup(["whetstone"], put(blank(), [[8, 5, "g"], [7, 5, "@"]]))
	r.d.streak = Core.streakCapIdx(r)
	Core.hit(r, 8, 5)
	T.eq(r.d.candle, 60 - 1 + 2, "candle +2 back")
	return true

func t_bignum():
	var map_ := put(blank(), [[8, 4, "m"], [9, 4, "m"], [9, 5, "m"], [9, 6, "m"], [8, 6, "m"], [7, 5, "@"]])
	var r := setup(["bignum"], map_); Core.hit(r, 8, 5)
	T.check(J.eq(Core.numAt(r.d.floor, cell(r, 8, 5)), 5) and r.d.streak == 1, "streak 1 on a 5")
	var q := setup([], map_); Core.hit(q, 8, 5)
	T.eq(q.d.streak, 0, "no streak without the tool")
	return true

func t_dusk():
	var r := setup(["dusk"], put(blank(), [[8, 5, "g"], [7, 5, "@"]]))
	r.d.candle = 8; Core.hit(r, 8, 5)
	T.eq(r.d.streak, 2, "streak 2")
	return true

func t_pick7():
	var r := setup(["pick7"], put(blank(), [[8, 5, "g"], [6, 5, "g"], [7, 5, "@"]]))
	r.toolRun = {"pick7": {"n": 5}}
	Core.hit(r, 6, 5)
	T.eq(Core.toolBadge(r, "pick7"), "6", "badge 6")
	var before = r.d.pocketLines.treasure
	r.d.streak = 0; Core.hit(r, 8, 5)
	T.eq(r.d.pocketLines.treasure - before, 40, "seventh nugget 20 x2 = 40")
	Core.returnUp(r)
	T.eq(r.toolRun.pick7.n, 7, "count kept past the day")
	return true

func t_tireless():
	var r := setup(["tireless"], put(blank(), [[8, 5, "g"], [6, 5, "m"], [7, 5, "@"]]))
	r.toolRun = {"tireless": {"k": 2}}
	Core.hit(r, 8, 5)
	T.eq(r.d.pocketLines.treasure, 22, "nugget 20 +10% = 22")
	T.eq(Core.toolBadge(r, "tireless"), "10", "badge shows percent")
	Core.hit(r, 6, 5)
	T.eq(r.toolRun.tireless.k, 0, "reset on mine")
	var q := setup(["tireless"], put(blank(), [[7, 5, "@"]]))
	Core.returnUp(q)
	T.eq(q.toolRun.tireless.k, 1, "one stack after a clean floor")
	return true

func t_apron():
	var map_ := put(blank(), [[8, 4, "m"], [9, 4, "m"], [9, 5, "m"], [9, 6, "m"], [6, 5, "m"], [7, 5, "@"]])
	var r := setup(["apron"], map_); Core.hit(r, 8, 5)
	T.check(T.kt(r.toolRun.apron, "armed"), "armed by a 4")
	r.d.streak = 3; Core.hit(r, 6, 5)
	T.check(r.d.streak == 3 and r.d.hp == r.d.hpMax - 1, "streak kept, hp lost")
	var q := setup([], map_); Core.hit(q, 8, 5); q.d.streak = 3; Core.hit(q, 6, 5)
	T.eq(q.d.streak, 0, "breaks without the tool")
	return true

func t_horseshoe():
	var r := setup(["horseshoe"], put(blank(), [[8, 5, "g"], [6, 5, "m"], [7, 4, "g"], [7, 5, "@"]]))
	Core.hit(r, 8, 5)
	T.eq(r.d.pocketLines.treasure, 25, "20 +25%")
	Core.hit(r, 6, 5); r.d.streak = 0
	var p = r.d.pocketLines.treasure
	Core.hit(r, 7, 4)
	T.eq(r.d.pocketLines.treasure - p, 20, "no bonus after a mine")
	return true

func t_flint():
	var r := setup(["flint"], put(blank(), [[8, 5, "m"], [6, 5, "m"], [7, 5, "@"]]))
	r.d.streak = 4; Core.hit(r, 8, 5)
	T.eq(mc(r), 1, "one matchstick")
	r.d.streak = 3; Core.hit(r, 6, 5)
	T.eq(mc(r), 1, "not from step 3")
	return true

func t_firegloves():
	var r := setup(["firegloves"], put(blank(), [[8, 5, "m"], [9, 5, "X"], [9, 6, "m"], [7, 5, "@"]]))
	Core.hit(r, 8, 5)
	T.check(J.t(cell(r, 9, 5).removed) and J.t(cell(r, 9, 6).removed), "X mine and its neighbor blew")
	T.check(r.d.candle == 59 and r.d.hp == r.d.hpMax - 1, "only the hit cost, one damage")
	var q := setup([], put(blank(), [[8, 5, "m"], [9, 5, "X"], [7, 5, "@"]]))
	Core.hit(q, 8, 5)
	T.check(not J.t(cell(q, 9, 5).removed), "stays without the tool")
	return true

func t_fusebundle():
	var r := setup(["fusebundle"], put(blank(), [[8, 4, "m"], [12, 2, "m"], [8, 5, "g"], [7, 5, "@"]]))
	for p in [[6, 4], [6, 6], [7, 6]]:   # 빈 칸 발파(불발)도 발파 한 번
		Core.mark(r, p[0], p[1], 1); Core.ignite(r, p[0], p[1])
	T.eq(T.num(r.toolRun.fusebundle, "charges"), 1, "one charge")
	r.d.streak = 0; Core.hit(r, 8, 5)
	T.check(r.d.streak == 2 and not T.kt(r.toolRun.fusebundle, "charges"), "streak 2, used")
	return true

func t_counterfire():
	var r := setup(["counterfire"], put(blank(), [[8, 5, "X"], [9, 5, "m"], [12, 2, "m"], [7, 5, "@"]]))
	var res = Core.ignite(r, 8, 5)
	T.check(J.eq(res.get("mines"), 2) and r.d.streak == 1, "streak 1")
	return true

func t_sparkbook():
	var r := setup(["sparkbook"], put(blank(), [[8, 5, "X"], [12, 2, "m"], [7, 5, "@"]]))
	r.d.streak = 3; T.eq(Core.igniteCost(r), 4, "cost 4 at step 3")
	r.d.streak = 4; T.eq(Core.igniteCost(r), 2, "cost 2 at step 4")
	Core.ignite(r, 8, 5)
	T.eq(r.d.candle, 58, "spent 2")
	return true

func t_resthand():
	var r := setup(["resthand"], put(blank(), [[7, 5, "@"]]))
	Core.returnUp(r)
	T.eq(mc(r), 1, "one matchstick")
	var q := setup(["resthand"], put(blank(), [[8, 5, "X"], [12, 2, "m"], [7, 5, "@"]]))
	Core.ignite(q, 8, 5); Core.returnUp(q)
	T.eq(mc(q), 0, "none after a blast")
	return true

func t_ledger():
	var r := setup(["ledger"], wide()); Core.hit(r, 8, 5)
	T.eq(r.d.candle, 60 - 1 + 3, "candle +3")
	return true

func t_moonsieve():
	var r := setup(["moonsieve"], put(wide(), [[14, 0, "g"], [13, 0, "m"], [14, 1, "m"], [13, 1, "m"]]))
	Core.hit(r, 8, 5)
	T.eq(Core.toolBadge(r, "moonsieve"), "100", "charged to 100%")
	var t := cell(r, 14, 0)
	t.cover = "rock"; r.d.px = 14; r.d.py = 2; cell(r, 14, 2).cover = "open"
	cell(r, 14, 1).haz = null; cell(r, 14, 1).cover = "open"; r.d.px = 14; r.d.py = 1
	var p = r.d.pocketLines.treasure
	r.d.streak = 0; Core.hit(r, 14, 0)
	T.eq(r.d.pocketLines.treasure - p, 40, "nugget doubled")
	return true

func t_surveybook():
	var map_ := put(blank(), [[4, 4, "m"], [0, 0, "m"], [14, 10, "m"], [7, 5, "@"]])
	var r := setup(["surveybook"], map_, {"rule": "border"}); Core.hit(r, 8, 5)
	T.eq(cell(r, 4, 4).mark, 1, "inner mine marked")
	var q := setup([], map_, {"rule": "border"}); Core.hit(q, 8, 5)
	T.eq(cell(q, 4, 4).mark, 0, "not without the tool")
	return true

func t_charmthread():
	var r := setup(["charmthread"], put(wide(), [[7, 6, "m"]]))
	r.d.px = 7; r.d.py = 5
	Core.hit(r, 8, 4)
	T.check(T.kt(r.toolRun.charmthread, "armed"), "armed")
	r.d.px = 7; r.d.py = 5; cell(r, 7, 5).cover = "open"
	r.d.streak = 2; Core.hit(r, 7, 6)
	T.check(r.d.streak == 2 and not T.kt(r.toolRun.charmthread, "armed"), "kept once")
	return true

func t_fanshovel():
	var map_ := put(blank(), [[8, 5, "g"], [9, 4, "m"], [6, 5, "m"], [3, 3, "m"], [12, 8, "m"], [7, 5, "@"]])
	var prep := func(r: Dictionary) -> Dictionary:
		var m: Dictionary = cell(r, 9, 4)
		m.faded = 1; m.mark = 1
		return r
	var r: Dictionary = prep.call(setup(["fanshovel"], map_)); Core.hit(r, 8, 5)
	T.check(cell(r, 8, 6).cover == "open" and cell(r, 9, 5).cover == "open" and cell(r, 9, 4).cover != "open", "safe neighbours opened, mine kept")
	var q: Dictionary = prep.call(setup([], map_)); Core.hit(q, 8, 5)
	T.check(cell(q, 8, 6).cover != "open", "closed without the tool")
	return true

func t_matchtin():
	var r := setup(["matchtin"], wide()); Core.hit(r, 8, 5)
	T.eq(mc(r), 1, "one matchstick")
	return true

func t_quickhand():
	var r := setup(["quickhand"], put(wide(), [[6, 4, "X"]]))
	var res = Core.chord(r, 7, 5)
	T.check(T.kt(res, "ok") and r.d.candle == 60, "chord cost refunded")
	return true

func t_bigtumble():
	var r := setup(["bigtumble"], put(wide(), [[14, 0, "g"], [13, 0, "m"], [13, 1, "m"], [14, 1, "m"]]))
	Core.hit(r, 8, 5)
	T.check(T.kt(r.toolRun.bigtumble, "armed"), "armed")
	cell(r, 14, 1).haz = null; cell(r, 14, 1).cover = "open"; r.d.px = 14; r.d.py = 1
	var p = r.d.pocketLines.treasure
	r.d.streak = 0; Core.hit(r, 14, 0)
	T.eq(r.d.pocketLines.treasure - p, 40, "nugget doubled")
	return true

func t_gravelbox():
	var r := setup(["gravelbox"], wide())
	var q := setup([], wide())
	Core.hit(r, 8, 5); Core.hit(q, 8, 5)
	T.check(q.d.pocketLines.gravel > 0 and J.eq(r.d.pocketLines.gravel, q.d.pocketLines.gravel * 2), "gravel doubled")
	return true

# prototype/tests/chars.test.ts 를 옮긴 것: 캐릭터(01 15.6). X·O 칸 스킬, 고르는 순서, 열리는 조건에 쓰는 기록, 봇 한 판
# 줄인 것: 봇 사례는 JS가 캐릭터마다 3판(8001~8003)인데 Godot 봇이 한 판 20초 안팎이라 평소엔 캐릭터마다 1판(8001)만 돌려요(FULL=1 이면 3판)
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		["판 준비 화면 순서가 열 명이에요", t_order],
		["첫 판은 광부로만 해요", t_tutorialMiner],
		["세공사: O 칸은 촛불 2 더, 보물 값 +50%, 지뢰는 평소처럼", t_jeweler],
		["광맥꾼: 이어진 O를 잇달아 캐고 촛불은 첫 칸만, 지뢰에서 멈추고 피해 +1", t_veiner],
		["갱 반장: O 칸은 촛불 대신 일당, 콤보는 평소처럼, 지뢰는 평소처럼 다쳐요(R141)", t_foreman],
		["목수: X 칸을 묻고 기둥을 세워요. 무엇이었는지 알리지 않고 숫자도 그대로예요(R141)", t_carpenter],
		["화약 장수: X 칸이 지뢰면 화약 10(시세·콤보)과 콤보, 아니면 체력 1과 보물이 녹아요", t_powderman],
		["주변 한꺼번에 열기는 스킬과 상관없이 O·X를 믿어요", t_chord],
		["열리는 조건에 쓰는 기록이 쌓여요", t_stats],
		["봇이 새 캐릭터 다섯으로 끝까지 가요", t_bot, true],
	]

# 판을 비우고 플레이어를 세운 뒤, 옆 칸에 보물·지뢰를 놓아요(테스트 전용)
class Scene:
	var Core: CoreRules
	var run: Dictionary
	var d: Dictionary
	var f: Dictionary
	var px: int
	var py: int
	func at(dx: int, dy: int) -> Dictionary:
		return Core.cellAt(f, px + dx, py + dy)
	func put(dx: int, dy: int, haz, mark: int = 0, tier: int = 1) -> Dictionary:
		var c := at(dx, dy)
		c.haz = haz; c.tier = tier if haz == "treasure" else 0; c.mark = mark
		return c
	func press(dx: int, dy: int):
		var c := at(dx, dy)
		return Core.ignite(run, c.x, c.y) if c.mark == 1 else Core.hit(run, c.x, c.y)

func scene(ch: String, seed: int = 4242) -> Scene:
	var run: Dictionary = Core.newRun(seed, {"char": ch})
	Core.startDay(run)
	var d: Dictionary = run.d
	var f: Dictionary = d.floor
	for c in f.cells:
		if J.t(c.stair): continue
		J.assign(c, [{"haz": null, "tier": 0, "removed": false, "melted": false, "mark": 0, "faded": 0, "givenX": false, "box": false, "chunk": false, "cover": "rock", "scorch": false, "fizzle": false, "probe": null}])
	f.chunk = null
	var px := 3
	var py := 3
	if f.cells.any(func(c): return J.t(c.stair) and maxi(absi(c.x - 3), absi(c.y - 3)) <= 4):
		px = CONFIG.W - 4; py = CONFIG.H - 4
	Core.cellAt(f, px, py).cover = "open"
	J.assign(d, [{"px": px, "py": py, "candle": 50, "hp": 3, "streak": 0, "pocket": 0}])
	run.phase = "mine"; run.boxOffer = null
	var s := Scene.new()
	s.Core = Core; s.run = run; s.d = d; s.f = f; s.px = px; s.py = py
	return s

# ---------- 사례 ----------
func t_order():
	T.eq(Core.CHARACTERS.map(func(c): return c.id), ["miner", "surveyor", "foreman", "veiner", "gambler", "defuser", "jeweler", "powderman", "carpenter", "blaster"], "character order")
	for c in Core.CHARACTERS:
		T.check(J.t(c.x.get("desc")), c.id + " x desc")
		T.check(J.t(c.o.get("desc")), c.id + " o desc")
	for id in ["jeweler", "veiner", "foreman", "carpenter", "powderman"]:
		T.check(String(J.or2(Core.TEXT.charLock.get(id), "")).ends_with("열립니다"), id + " lock text ends with 열립니다")
	return true

func t_tutorialMiner():
	T.eq(Core.newRun(1, {"tutorial": true, "char": "veiner"}).char, "miner", "tutorial forces miner")
	T.eq(Core.newRun(1, {"char": "veiner"}).char, "veiner", "normal run keeps the character")
	return true

func t_jeweler():
	var m := scene("miner"); m.put(1, 0, "treasure", 2); m.press(1, 0)
	var minerGain = m.d.pocketLines.treasure
	var s := scene("jeweler"); s.put(1, 0, "treasure", 2)
	var c0 = s.d.candle
	var r = s.press(1, 0)
	T.check(T.kt(r, "ok"), "ok")
	T.eq(c0 - s.d.candle, 3, "costs 3 candles")
	T.eq(s.d.pocketLines.treasure, floori(minerGain * 1.5), "value +50%")
	T.eq(s.d.streak, 1, "streak 1")
	# 표시 없는 칸은 그냥 캐요
	var u := scene("jeweler"); u.put(1, 0, "treasure", 0)
	var c1 = u.d.candle
	u.press(1, 0)
	T.eq(c1 - u.d.candle, 1, "plain dig costs 1")
	T.eq(u.d.pocketLines.treasure, minerGain, "plain dig plain value")
	# 지뢰면 평소처럼 다쳐요
	var b := scene("jeweler"); b.put(1, 0, "mine", 2)
	var c2 = b.d.candle
	b.press(1, 0)
	T.eq(b.d.hp, 2, "mine hurts")
	T.eq(c2 - b.d.candle, 3, "mine O costs 3")
	# 촛불이 모자라도 효과는 다 나고 촛불은 0에서 멈춰요(R141)
	var sh := scene("jeweler"); sh.put(1, 0, "treasure", 2); sh.d.candle = 2
	T.check(T.kt(sh.press(1, 0), "ok"), "short candle still ok")
	T.check(J.t(sh.at(1, 0).removed), "short candle: removed")
	T.eq(sh.d.candle, 0, "candle stops at 0")
	return true

func t_veiner():
	var s := scene("veiner")
	s.put(1, 0, "treasure", 2); s.put(2, 0, "treasure", 2); s.put(3, 1, "treasure", 2)
	var c0 = s.d.candle
	var r = s.press(1, 0)
	T.eq(J.and2(r.get("ok"), r.get("vein")), 3, "vein 3")
	T.eq(c0 - s.d.candle, 1, "only the first costs")
	T.check([s.at(1, 0), s.at(2, 0), s.at(3, 1)].all(func(c): return J.t(c.removed)), "all three dug")
	T.eq(s.d.streak, 3, "streak 3")
	var b := scene("veiner")
	b.put(1, 0, "treasure", 2); b.put(2, 0, "mine", 2); b.put(3, 0, "treasure", 2)
	b.press(1, 0)
	T.check(J.t(b.at(1, 0).removed), "first dug")
	T.check(J.t(b.at(2, 0).removed), "mine hit")
	T.check(not J.t(b.at(3, 0).removed), "stops at the mine")
	T.eq(b.d.hp, 3 - CONFIG.mineDmg - 1, "damage +1")
	T.eq(b.d.streak, 0, "streak reset")
	return true

func t_foreman():
	var s := scene("foreman"); s.d.pocket = 100
	s.put(1, 0, "treasure", 2)
	var wage = Core.crewWage(s.run)
	var c0 = s.d.candle
	T.eq(wage, J.round_(10 * Core.stage(s.run).valueMul), "wage")
	T.check(T.kt(s.press(1, 0), "ok"), "ok")
	T.eq(s.d.candle, c0, "no candle")
	T.eq(s.d.streak, 1, "streak 1")
	T.eq(s.d.pocketLines.fee, wage, "fee line")
	var b := scene("foreman"); b.d.pocket = 100; b.put(1, 0, "mine", 2)
	b.press(1, 0)
	T.eq(b.d.hp, 3 - CONFIG.mineDmg, "mine hurts as usual")
	# 주머니가 모자라면 촛불로 캐요
	var p := scene("foreman"); p.d.pocket = 0; p.put(1, 0, "treasure", 2)
	var c1 = p.d.candle
	p.press(1, 0)
	T.eq(c1 - p.d.candle, 1, "empty pocket: candle")
	T.eq(T.num(p.d.pocketLines, "fee"), 0, "no fee")
	return true

func t_carpenter():
	var s := scene("carpenter")
	var mine := s.put(1, 0, "mine", 1)
	var nb := s.put(2, 0, "treasure", 0)
	T.eq(Core.igniteCost(s.run), 1, "ignite cost 1")
	var num0 = Core.numAt(s.f, s.at(0, 0))
	var c0 = s.d.candle
	var r = s.press(1, 0)
	T.eq(J.and2(r.get("ok"), r.get("sealed")), true, "sealed")
	T.eq(c0 - s.d.candle, 1, "costs 1")
	T.check(T.kt(mine, "sealed") and not J.t(mine.removed) and mine.cover != "open" and mine.mark == 0, "mine sealed, not removed")
	T.eq(Core.numAt(s.f, s.at(0, 0)), num0, "number unchanged")
	T.eq(s.d.hp, 3, "no damage")
	T.check(not J.t(nb.removed), "neighbour not removed")
	T.check(nb.cover != "open", "neighbour still covered")
	T.check(not T.kt(Core.hit(s.run, mine.x, mine.y), "ok"), "sealed cell cannot be dug")
	var b := scene("carpenter")
	var t := b.put(1, 0, "treasure", 1)
	b.press(1, 0)
	T.check(T.kt(t, "sealed") and not J.t(t.removed), "treasure sealed too")
	T.eq(b.d.pocketLines.treasure, 0, "no value")
	# 성냥을 켜 두면(d.freeX) X 칸 스킬도 촛불 없이 하고 성냥이 타요
	var m := scene("powderman"); m.put(1, 0, "mine", 1); m.d.freeX = {"id": "matchstick"}
	var c1 = m.d.candle
	m.press(1, 0)
	T.eq(m.d.candle, c1, "free with a match")
	T.eq(m.d.get("freeX"), null, "match used")
	return true

func t_powderman():
	var s := scene("powderman"); s.d.streak = 2
	var mine := s.put(1, 0, "mine", 1)
	var nb := s.put(2, 0, "treasure", 0)
	var mult = Core.streakMult(s.run)
	var c0 = s.d.candle
	T.check(T.kt(s.press(1, 0), "ok"), "ok")
	T.eq(c0 - s.d.candle, 3, "costs 3")
	T.check(J.t(mine.removed) and not J.t(mine.scorch), "mine removed, not scorched")
	T.eq(s.d.pocketLines.treasure, floori(10 * Core.stage(s.run).valueMul * J.or2(s.f.get("valueMul"), 1) * mult + 1e-6), "powder 10 with rate and combo")
	T.eq(s.d.streak, 3, "combo +1")
	T.eq(s.d.hp, 3, "no damage")
	T.check(nb.cover != "open", "neighbour stays covered")
	var b := scene("powderman"); b.d.streak = 1
	var t := b.put(1, 0, "treasure", 1)
	b.press(1, 0)
	T.eq(b.d.hp, 2, "wrong X: hp -1")
	T.check(T.kt(t, "melted") and J.t(t.removed), "treasure melts")
	T.eq(b.d.pocketLines.treasure, 0, "no value")
	var e := scene("powderman"); e.put(1, 0, null, 1)
	e.press(1, 0)
	T.eq(e.d.hp, 2, "empty X: hp -1")
	return true

func t_chord():
	var s := scene("foreman")
	# 숫자 칸 (1,0) 위에 서서, 주변의 O 칸 하나를 믿고 나머지를 열어요
	s.put(2, 0, "treasure", 2); s.at(1, 0).cover = "open"; s.d.px += 1
	var r = Core.chord(s.run, s.d.px, s.d.py)
	T.check(T.kt(r, "ok"), "chord ok")
	T.check(s.at(2, 0).cover != "open", "O cell is not dug by the crew")   # 왼쪽 at 은 처음 선 자리 기준이에요(JS와 같아요)
	return true

func t_stats():
	var g := scene("miner"); g.put(1, 0, "treasure", 0, 3); g.press(1, 0)
	T.eq(g.run.stats.goblets, 1, "goblets")
	var o := scene("veiner")
	for k in range(1, 6): o.put(k, 0, "treasure", 2)
	o.press(1, 0)
	T.eq(o.run.stats.oFloorMax, 5, "oFloorMax")
	var bl := scene("miner"); bl.put(1, 0, "mine", 1); bl.put(2, 0, "mine", 0); bl.press(1, 0)
	T.eq(bl.run.stats.blastMines, 2, "blastMines")
	var x := scene("miner")
	for k in 10: x.put(-2 + (k % 5), 2 + floori(k / 5.0), "mine", 1)
	Core.debugEndDay(x.run)
	T.eq(x.run.stats.xFloor10, 1, "xFloor10")
	var xb := scene("miner")
	for k in 10: xb.put(-2 + (k % 5), 2 + floori(k / 5.0), "mine", 1)
	xb.put(-2, 4, null, 1)
	Core.debugEndDay(xb.run)
	T.eq(T.num(xb.run.stats, "xFloor10"), 0, "a wrong X spoils xFloor10")
	return true

func t_bot():
	for ch in ["jeweler", "veiner", "foreman", "carpenter", "powderman"]:
		for s in range(1, T.n(3, 1) + 1):
			var r: Dictionary = Bot.playRun(CoreRules.new(), 8000 + s, {"policy": "normal", "char": ch})
			T.check(J.t(r.get("final")), ch + " " + str(s) + " finished")
	return true

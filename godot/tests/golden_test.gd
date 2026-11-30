# 시드 기준 데이터 시험: prototype/tests/golden.test.ts 를 그대로 옮긴 것.
# 정해진 시드와 정해진 선택으로 15일을 돌려 층 지문과 밤 상점 진열을 JS가 만든 기준(prototype/tests/golden/seeds.json)과 비교해요.
# 실행: cd godot && godot --headless --script res://tests/golden_test.gd
extends SceneTree

const SEEDS := [1, 2, 3, 12345, 4294967295]
const GOLDEN := "res://../prototype/tests/golden/seeds.json"

func fnv(parts: Array) -> String:
	var h := J.u32(2166136261)
	for p in parts:
		var s := J.str_(p)
		for i in s.length():
			h = J.bxor(h, s.unicode_at(i))
			h = J.u32(J.imul(h, 16777619))
		h = J.bxor(h, 0x7c)
		h = J.u32(J.imul(h, 16777619))
	return "%08x" % J.u32(h)

func floorPrint(f: Dictionary) -> String:
	var parts: Array = [f.depth, f.rule]
	var i := 0
	for c in f.cells:
		if J.t(c.get("haz")) or J.t(c.get("stair")) or J.t(c.get("box")) or J.t(c.get("faded")):
			parts.append(J.str_(i) + ":" + J.str_(J.or2(c.get("haz"), "")) + J.str_(J.or2(c.get("tier"), "")) + ("s" if J.t(c.get("stair")) else "") + ("b" if J.t(c.get("box")) else "") + J.str_(J.or2(c.get("faded"), "")))
		i += 1
	return fnv(parts)

func runPrints(Core: CoreRules, seed: int) -> Array:
	var r: Dictionary = Core.newRun(seed)
	r.cash = 10000000
	var days := []
	var day := 1
	while day <= 15 and r.phase != "final":
		if (r.phase == "deed" or r.phase == "gift") and not J.t(r.get("giftDone")): Core.chooseGift(r, 0)
		Core.startDay(r)
		var floors := [floorPrint(r.d.floor)]
		for k in 4:
			var f: Dictionary = r.d.floor
			if not J.t(f.get("stair")): break
			f.stair.found = true
			f.forkOptions = Core.forkOptions(r, f.depth + 1)
			r.d.px = f.stair.x
			r.d.py = f.stair.y
			r.d.candle = 80
			if not J.t(Core.descend(r, 0).get("ok")) and r.phase != "mine": break
			if not is_same(r.d.floor, f): floors.append(floorPrint(r.d.floor))
		Core.debugEndDay(r)
		Core.afterSettle(r)
		if r.phase == "payment": Core.afterPayment(r)
		if r.phase == "gift": Core.chooseGift(r, 0)
		var shop := ""
		if r.get("shop") != null: shop = J.join(r.shop.stock, ",")
		days.append({"day": day, "floors": floors, "shop": shop})
		if r.phase == "shop": Core.nextDay(r)
		day += 1
	return days

func _init() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../prototype/tests/golden/seeds.json")
	var before = JSON.parse_string(FileAccess.get_file_as_string(path))
	if before == null:
		print("GOLDEN_FAIL 기준 파일을 못 읽었어요: ", path); quit(1); return
	var fails := 0
	var shown := 0
	for s in SEEDS:
		var Core := CoreRules.new()
		var now := runPrints(Core, s)
		var ref: Array = before.seeds[str(s)]
		if now.size() != ref.size():
			fails += 1
			print("시드 ", s, ": 날 수가 달라요 ", now.size(), " vs ", ref.size())
		for i in mini(now.size(), ref.size()):
			var a: Dictionary = now[i]
			var b: Dictionary = ref[i]
			var fa: Array = a.floors
			var fb: Array = b.floors
			var same: bool = a.shop == b.shop and fa.size() == fb.size()
			if same:
				for j in fa.size(): if fa[j] != fb[j]: same = false
			if not same:
				fails += 1
				if shown < 12:
					shown += 1
					print("시드 ", s, " ", a.day, "일째: 층 ", fa, " / 기준 ", fb, "  상점 ", a.shop, " / 기준 ", b.shop)
	print("GOLDEN_OK" if fails == 0 else "GOLDEN_FAIL 어긋난 날 " + str(fails))
	quit(0 if fails == 0 else 1)

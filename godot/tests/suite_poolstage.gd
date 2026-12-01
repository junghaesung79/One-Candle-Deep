# prototype/tests/poolstage.test.ts 를 옮긴 것: 도구 풀 단계(R157)
extends RefCounted

var T
var Core: CoreRules
var CONFIG: Dictionary

func before_each() -> void:
	Core = CoreRules.new(); CONFIG = Core.CONFIG

func cases() -> Array:
	return [
		["단계 표가 풀을 빠짐없이 한 번씩 나눠요", t_table],
		["0단계 판은 진열에 0단계 도구만, 단계가 없는 판은 모두", t_stage0],
	]

func t_table():
	var pool: Array = Core.toolPool().map(func(t): return t.id)
	var all: Array = T.flat(CONFIG.toolStages)
	T.check(all.size() == pool.size(), "every tool has exactly one stage: " + str(all.size()) + " vs " + str(pool.size()))
	T.check(pool.all(func(id): return all.has(id)), "no tool left out")
	var uniq := {}
	for id in all: uniq[id] = true
	T.check(uniq.size() == all.size(), "no duplicates")
	T.check(CONFIG.toolStages.size() == 6, "start + five stamps")
	T.eq(J.join([0, 1, 2, 3, 4, 5, 9].map(func(n): return Core.poolStageFor(n)), ","), "0,1,2,3,4,5,5", "stamps to stage")
	return true

func t_stage0():
	var seen := {}
	for s in 30:
		var r: Dictionary = Core.newRun(7100 + s, {"poolStage": 0})
		T.check(Core.toolPool(r).size() == CONFIG.toolStages[0].size(), "stage 0 pool size")
		Core.startDay(r); Core.debugEndDay(r); Core.afterSettle(r)
		var k := 0
		while k < 3 and r.get("shop") != null:
			for id in r.shop.stock:
				if J.t(id): seen[id] = true
			r.cash = 100000; Core.reroll(r)
			k += 1
	T.check(seen.size() > 5, "shops were opened: " + str(seen.size()))
	var bad: Array = seen.keys().filter(func(id): return Core.toolStageOf(id) > 0)
	T.check(bad.is_empty(), "only stage-0 tools in stage-0 shops: " + J.join(bad, ","))
	var full: Dictionary = Core.newRun(7200)
	T.check(full.get("poolStage") == null and Core.toolPool(full).size() == Core.toolPool().size(), "no stage means the whole pool")
	var mid: Dictionary = Core.newRun(7201, {"poolStage": 2})
	T.check(Core.toolPool(mid).size() == T.flat(CONFIG.toolStages.slice(0, 3)).size(), "stage 2 pool = first three groups")
	return true

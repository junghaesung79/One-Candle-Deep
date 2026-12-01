# 도구 하나의 효과(prototype/bot/onetool.ts를 옮긴 것, 05 8.4 방식): 보통 봇이 그 도구 하나를 Day 1부터 들고 무구매로 15일. 평일 하루 수입 평균
# 실행: cd godot && godot --headless --script res://bot/onetool.gd -- <도구 id 또는 none> [판 수=60]
extends SceneTree

const U = preload("res://bot/measure_util.gd")

func _init() -> void:
	var env := CoreRules.new()
	var id := U.arg(0, "none")
	var N := int(U.arg(1, "60"))
	if id != "none" and not env.TOOL_BY_ID.has(id):
		push_error("모르는 도구 " + id)
		quit(1)
		return
	var inc := []
	for s in range(1, N + 1):
		var r: Dictionary = Bot.playRun(env, 4000 + s, {"policy": "normal", "spend": false, "noGift": true, "startTools": [] if id == "none" else [id]})
		for d in r.days:
			if not J.t(env.paymentFor(d.day, r.run)): inc.append(d.income)
	print(U.json({"id": id, "weekday": J.round_(J.div(U.sum(inc), inc.size()))}))
	quit(0)

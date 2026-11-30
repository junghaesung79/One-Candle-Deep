# 봇 따라 두기 시험: JS 봇이 남긴 단계별 상태(prototype/tests/golden/bot_trace.json, scripts/bot_trace.ts)와
# Godot으로 옮긴 규칙·봇이 같은 줄을 내는지 비교해요. 처음 어긋난 단계를 보여 줘요.
# 실행: cd godot && godot --headless --script res://tests/trace_test.gd   (환경 변수 ONLY=normal:1 로 한 판만)
extends SceneTree

func traceLine(run: Dictionary) -> String:
	var d = run.get("d")
	var dd := "-"
	if d != null:
		var depth = d.floor.depth if d.get("floor") != null else "-"
		dd = J.join([d.pocket, d.candle, d.hp, d.streak, depth], ",")
	var keeps: Array = run.get("keeps") if run.get("keeps") != null else []
	return J.join([run.phase, run.day, run.cash, dd, J.join(run.owned, "+"), J.join(keeps, "+")], "|")

func _init() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../prototype/tests/golden/bot_trace.json")
	var ref = JSON.parse_string(FileAccess.get_file_as_string(path))
	if ref == null:
		print("TRACE_FAIL 기준 파일을 못 읽었어요: ", path); quit(1); return
	var only := OS.get_environment("ONLY")
	var ok := 0
	var bad := 0
	for key in ref.runs.keys():
		if only != "" and key != only: continue
		var pol: String = key.split(":")[0]
		var seed := int(key.split(":")[1])
		var lines: Array = []
		var Core := CoreRules.new()
		var r: Dictionary = Bot.playRun(Core, seed, {"policy": pol, "trace": func(run): lines.append(traceLine(run))})
		var fin = r.get("final")
		lines.append("END|" + JSON.stringify({"success": J.t(J.g(fin, "success")), "stamps": J.g(fin, "stamps"), "cash": r.run.cash}))
		var exp: Array = ref.runs[key]
		var first := -1
		for i in maxi(lines.size(), exp.size()):
			var a = lines[i] if i < lines.size() else "(없음)"
			var b = exp[i] if i < exp.size() else "(없음)"
			if a != b and not (i == exp.size() - 1 and _endSame(a, b)):
				first = i; break
		if first < 0:
			ok += 1
		else:
			bad += 1
			print(key, " 단계 ", first, "에서 어긋남")
			print("  Godot: ", lines[first] if first < lines.size() else "(없음)")
			print("  JS   : ", exp[first] if first < exp.size() else "(없음)")
			if first > 0: print("  바로 앞: ", exp[first - 1])
	print("TRACE ", ok, "판 같음, ", bad, "판 다름")
	print("TRACE_OK" if bad == 0 else "TRACE_FAIL")
	quit(0 if bad == 0 else 1)

func _endSame(a: String, b: String) -> bool:   # 마지막 줄 JSON 은 키 순서·숫자 표기만 다를 수 있어요
	if not a.begins_with("END|") or not b.begins_with("END|"): return false
	var x = JSON.parse_string(a.substr(4))
	var y = JSON.parse_string(b.substr(4))
	return x != null and y != null and J.t(x.success) == J.t(y.success) and J.eq(x.stamps, y.stamps) and J.eq(x.cash, y.cash)

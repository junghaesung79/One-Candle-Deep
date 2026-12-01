# 규칙 시험 전부 돌리기: prototype/tests/*.test.ts 를 옮긴 스위트(tests/suite_*.gd)를 차례로 돌려요.
# 실행: cd godot && godot --headless --script res://tests/run_all.gd
#   스위트 몇 개만: godot --headless --script res://tests/run_all.gd -- rules chars   (또는 환경 변수 ONLY=rules,chars)
#   무거운 사례(봇 한 판, 연장함 찾기 같은 긴 반복) 빼기: QUICK=1
#   생성기·봇 반복 수를 JS와 같게: FULL=1 (Godot 규칙·봇이 JS보다 훨씬 느려서 평소엔 줄여 돌려요. 줄인 수는 스위트 머리 주석에)
# 끝 줄에 ALL_OK 또는 ALL_FAIL 과 실패 목록이 나와요. 실패가 있으면 종료 코드 1.
# 스위트 모양: extends RefCounted, var T(도우미 t.gd), func cases() -> Array([이름, Callable, 무거운가]),
#   있으면 before_each()를 사례마다 먼저 불러요. 사례 함수는 끝에서 true를 돌려줘요(스크립트 오류로 중간에 멈추면 null이 와서 실패로 셉니다).
extends SceneTree

const SUITES := ["rules", "chars", "consumables", "tools_combo", "tools_cons", "tools_info", "tools_vault", "payoff", "poolstage", "veins", "generator", "bot"]
const TH := preload("res://tests/t.gd")

func _init() -> void:
	var only: Array = []
	for a in OS.get_cmdline_user_args(): only.append(a)
	var env := OS.get_environment("ONLY")
	if env != "": for a in env.split(","): only.append(a.strip_edges())
	var quick := OS.get_environment("QUICK") == "1"
	var T = TH.new()
	T.full = OS.get_environment("FULL") == "1"
	var t0 := Time.get_ticks_msec()
	var nCases := 0
	for name in SUITES:
		if only.size() and not only.has(name): continue
		var path: String = "res://tests/suite_" + name + ".gd"
		var scr = load(path)
		T.suite = name
		if scr == null or not scr.can_instantiate():
			T.case_ = "(불러오기)"; T.fail("스위트를 불러오지 못했어요: " + path); continue
		var s = scr.new()
		s.T = T
		var ts := Time.get_ticks_msec()
		var f0: int = T.fails.size()
		var n := 0
		for c in s.cases():
			if quick and c.size() > 2 and c[2]:
				T.skip(c[0], "QUICK=1 이라 뺐어요(무거운 사례)"); continue
			if s.has_method("before_each"): s.before_each()
			T.case_ = c[0]
			var ok = c[1].call()
			if ok != true: T.fail("스크립트 오류로 중간에 멈췄어요(위 SCRIPT ERROR 참고)")
			n += 1
		nCases += n
		print("[", name, "] 사례 ", n, ", 실패 ", T.fails.size() - f0, ", ", "%.1f" % ((Time.get_ticks_msec() - ts) / 1000.0), "초")
	print("")
	for sk in T.skips: print("건너뜀  ", sk)
	for f in T.fails: print("실패    ", f)
	print("사례 ", nCases, ", 검사 ", T.checks, ", 실패 ", T.fails.size(), ", 건너뜀 ", T.skips.size(), ", 모두 ", "%.1f" % ((Time.get_ticks_msec() - t0) / 1000.0), "초")
	print("ALL_OK" if T.fails.is_empty() else "ALL_FAIL " + str(T.fails.size()))
	quit(0 if T.fails.is_empty() else 1)

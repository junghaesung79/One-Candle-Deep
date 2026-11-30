# 도구 훅이 받는 ctx. core.js toolCtx(run, tool, key)가 돌려주는 객체를 클래스로 옮겼어요(godot/PORTING.md).
# 함수 이름과 인자는 JS 그대로. 규칙은 모두 core(CoreRules)로 넘겨요.
# run.toolState[key], run.toolRun[key] 준비는 CoreRules.toolCtx 가 먼저 해 둬요.
class_name ToolCtx
extends RefCounted

var core   # CoreRules
var run
var state
var keep
var tool
var copy: bool

func _init(core_, run_, tool_, key) -> void:
	core = core_
	run = run_
	tool = tool_
	state = run.toolState[key]
	keep = run.toolRun[key]
	copy = key != tool.id

func _proc(label) -> void:
	core.fx(run, {"t": "proc", "id": tool.id, "icon": tool.get("icon"), "label": label})

func addVault(n, label = null) -> void:   # 금고로 바로(쓰러져도 안 잃어요)
	core.vaultAdd(run, n, label)

func addPocket(n, line = null) -> void:
	var d = run.get("d")
	if not J.t(d): return
	d.pocket = max(0, d.pocket + n)
	var key = line if typeof(line) == TYPE_STRING else ("undefined" if line == null else J.str_(line))   # JS 객체 키는 글자
	d.pocketLines[key] = J.or2(d.pocketLines.get(key), 0) + abs(n)
	if d.floorsVisited.size() > 0:
		var rec = core.curFloorRec(run)
		rec.value += n

func log(text, kind = null) -> void:
	core.log(run, text, kind)

func proc(label = null) -> void:
	_proc(label)

func addCandle(n, label = null):
	if not J.t(run.get("d")): return 0
	var g = core.addCandle(run, n)
	_proc((J.str_(label) + " · " if J.t(label) else "") + "촛불 +" + J.str_(g))
	return g

func treasure(x, y, base, label = null, opt = null) -> void:
	core.gainTreasure(run, x, y, base, J.assign({"label": label, "tool": tool}, [opt]))

func mult():
	return core.streakMult(run)

func cell(x, y):
	return core.cellAt(run.d.floor, x, y)

func floor():
	return run.d.floor

func treasureNear(c) -> bool:
	return core.treasureNear(run.d.floor, c)

func owns(id) -> bool:
	return core.owns(run, id)

func addConsumable(id, n, label = null):   # 소모품을 만드는 도구용
	var g = core.addConsumable(run, id, n, "tool:" + tool.id)
	if J.t(g): _proc((J.str_(label) + " · " if J.t(label) else "") + J.str_(core.CONS_BY_ID[id].name) + " +" + J.str_(g))
	return g

func consumableCount(id):
	return core.consumableCount(run, id)

func streakUpBy(n, label = null) -> void:   # 보물을 캐지 않고 콤보를 올리는 도구용(소모품 도구)
	if not J.t(run.get("d")) or n <= 0: return
	core.streakUp(run, n)
	_proc(label if J.t(label) else ("콤보 +" + J.str_(n)))

# 콤보·발파·열림 도구용(reviews/23 3.1~3.3): 판 끝까지 남는 셈(toolState는 날마다 비워져요), 콤보 올리기, 칸 열기, 발파 예약
func runState():
	var R = run.get("toolRun")
	if not J.t(R):
		R = {}
		run["toolRun"] = R
	if not J.t(R.get(tool.id)): R[tool.id] = {}
	return R[tool.id]

func streak():
	return run.d.streak if J.t(run.get("d")) else 0

func streakCap():
	return core.streakCapIdx(run)

func streakUp(n, label = null) -> void:
	if not J.t(run.get("d")): return
	var b = run.d.streak
	core.streakUp(run, n)
	if run.d.streak > b: _proc(label if J.t(label) else ("콤보 +" + J.str_(run.d.streak - b)))

func open(c) -> bool:
	var act = run.get("act")
	if not J.t(act) or not core.covered(c) or core.liveHaz(c) or J.t(c.stair): return false
	core.openRaw(run, c, 1)
	act.chainCount += 1
	act.gravel += core.cellRes(c)
	if core.numAt(run.d.floor, c) == 0: core.chainFrom(run, c)
	return true

func queueBlast(x, y, ev = null) -> void:
	var act = run.get("act")
	if J.t(act):
		if not J.t(act.get("queued")): act["queued"] = []
		act.queued.append({"x": x, "y": y, "ev": ev if J.t(ev) else null})

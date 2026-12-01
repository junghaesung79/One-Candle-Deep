# 화면 뼈대(회색 상자 단계). 웹 프로토타입 prototype/src/ui.js 의 renderOverlay·afterAction 흐름을 옮긴 것.
# 규칙은 core(CoreRules), 판 상태는 run(Dictionary). 화면 조각은 ui/screens/<이름>.gd 의 static func build(m) -> Control.
# 판 위(ui/board_view.gd)와 머리·오른쪽 띠·아래 기록(ui/hud.gd)은 따로. 없는 파일은 '준비 중' 자리로 보여요.
# 규칙과 약속: godot/UI_PORTING.md
extends Control

const SAVE_RUN := "user://ocd2_run.txt"
const SAVE_SETTINGS := "user://ocd2_settings.txt"
const SAVE_CODEX := "user://ocd2_codex.txt"

var core: CoreRules
var run = null                      # 진행 중인 판(Dictionary) 또는 null
var ui := {                         # 화면 상태(JS의 ui 객체). 판 저장에 들어가지 않아요
	"title": true,                  # 타이틀을 보는 중
	"opening": null,                # 오프닝 만화 몇 번째 컷(null이면 아님)
	"look": null,                   # 장면 위에 얹는 보기 창: "pause" | "settings" | "guide" | "codex" | "cal" | "bag" | "confirm"
	"sub": null,                    # 장면 안의 하위 상태: "back"(도 씨 평상) 등
	"mode": null,                   # 판 위 조작 모드(분필 등). hud/board 가 씀
	"aim": null,                    # 조준한 칸 {x, y}
}
var settings := {}                  # 이 기기 설정·통계(판과 상관없이 남음)
var codex := {}                     # 도감(본 도구·광맥)

var hud: Control = null
var board: Control = null
var fx: Control = null              # 판·띠 위 연출(날아가는 숫자, 흔들림 등, ui/fx.gd). hud 위, 안내·장면 아래
var coach: Coach = null             # 첫 계약 강제 튜토리얼(곽 씨 안내). hud 위, 장면·보기 창 아래
var overlay: Control                # 장면(정산·상점·타이틀 등)
var look: Control                   # 보기 창(일시 정지·달력·가방·설정·도감·확인 창)
var _confirm = null                 # {text, ok, cancel, on_ok}

func _ready() -> void:
	Kit.setup_fallbacks()   # 굵은 글꼴·숫자 글꼴에 없는 글자는 보통 글꼴로
	core = CoreRules.new()
	settings = _load_var(SAVE_SETTINGS, {})
	codex = _load_var(SAVE_CODEX, {})
	run = _load_var(SAVE_RUN, null)
	_build_layout()
	refresh()

# ---------- 배치(1280×720, 웹 #stage 와 같은 좌표) ----------
func _build_layout() -> void:
	var bg := ColorRect.new()
	bg.color = Kit.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var bv = _new_or_null("res://ui/board_view.gd")
	if bv != null:
		board = bv
		board.position = Vector2(44, 64)
		board.size = Vector2(720, 528)
		add_child(board)
		if board.has_method("setup"): board.setup(self)
	else:
		var ph := Kit.panel(Rect2(40, 60, 728, 536))
		ph.add_child(Kit.label("판 그림 준비 중(ui/board_view.gd)", 14, Kit.MUTED))
		add_child(ph)
	var hd = _new_or_null("res://ui/hud.gd")
	if hd != null:
		hud = hd
		hud.set_anchors_preset(Control.PRESET_FULL_RECT)
		hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(hud)
		if hud.has_method("setup"): hud.setup(self)
	var fxn = _new_or_null("res://ui/fx.gd")
	if fxn != null:
		fx = fxn
		fx.set_anchors_preset(Control.PRESET_FULL_RECT)
		fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fx)
		if fx.has_method("setup"): fx.setup(self)
	coach = Coach.new()
	add_child(coach)
	coach.setup(self)
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	look = Control.new()
	look.set_anchors_preset(Control.PRESET_FULL_RECT)
	look.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(look)

func _new_or_null(path: String):
	if not ResourceLoader.exists(path): return null
	var s = load(path)
	return s.new() if s != null and s.can_instantiate() else null

# ---------- 다시 그리기(JS renderOverlay) ----------
func refresh() -> void:
	if coach != null: coach.update()   # 첫 판 안내 단계를 먼저 넘겨요(기록 줄·갈림길 안내가 같은 그림에 맞게)
	if hud != null and hud.has_method("refresh"): hud.refresh()
	if board != null: board.queue_redraw()
	Kit.clear(overlay)
	Kit.clear(look)
	var scene := scene_name()
	if scene != "": overlay.add_child(_screen(scene))
	var lk := look_name()
	if lk != "": look.add_child(_screen(lk))
	if hud != null and hud.has_method("set_scene"): hud.set_scene(scene)   # 장면이 덮을 때 날짜 줄만 위에 남기기 등
	if coach != null: coach.sync()

# 지금 보여 줄 장면. "" 이면 판 위(채굴 화면)
func scene_name() -> String:
	if ui.opening != null: return "opening"
	if ui.title or run == null: return "title"
	if ui.get("sweep") != null: return ""   # 층을 떠나며 답을 공개하는 동안은 판을 보여 줘요(정산 창은 그 뒤에)
	if run.get("boxOffer") != null and Time.get_ticks_msec() >= int(J.or2(ui.get("boxAt"), 0)): return "box"   # 옛 연장함: 빛기둥이 솟는 걸 본 뒤(0.7초) 고르는 창
	match run.phase:
		"deed": return "setup"
		"gift": return "gift"
		"settle": return "settle"
		"payment": return "payment"
		"shop":
			if J.t(run.get("deedLater")) and not J.t(run.get("deedHanded")): return "deed_late"
			if ui.sub == "back": return "back_room"
			return "shop"
		"final": return "final"
	return ""

func look_name() -> String:
	if _confirm != null: return "confirm"
	return "" if ui.look == null else String(ui.look)

func _screen(name: String) -> Control:
	var path := "res://ui/screens/%s.gd" % name
	if ResourceLoader.exists(path):
		var s = load(path)
		if s != null and s.has_method("build"):
			var c = s.build(self)
			if c is Control: return c
	var d := Kit.dialog("준비 중: " + name, 520, 200)
	d.content.add_child(Kit.para("이 화면은 아직 Godot으로 옮기지 않았습니다(ui/screens/%s.gd)." % name, 460, 14, Kit.SUB))
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim())
	root.add_child(d.root)
	if run != null and run.phase != "mine" and name != "title":
		d.content.add_child(Kit.button("타이틀로", func(): go_title(), true))
	return root

# ---------- 행동(JS 행동 래퍼) ----------
# 규칙 함수를 부르고 화면을 다시 그려요. 예: m.act("buy", [slot])  → core.buy(run, slot)
func act(fn: String, args: Array = []):
	var r = core.callv(fn, [run] + args)
	after_action()
	return r

var _last_phase = null

func after_action() -> void:
	if run != null:
		var ph = run.phase
		if ph != "mine":
			ui.mode = null
		if ph != _last_phase:   # 장면이 바뀌면 장면 안 하위 상태(평상, 갈림길)를 비워요(JS afterAction)
			if not (ph == "shop" and ui.sub == "back"): ui.sub = null
		_last_phase = ph
		save_run()
	refresh()
	if fx != null and fx.has_method("drain"): fx.drain()   # 규칙이 남긴 연출 사건(run.fx 등)을 띄워요(JS drainFx)

func set_look(name) -> void:   # 보기 창 열기/닫기(null)
	ui.look = name
	refresh()

func ask_confirm(text: String, ok_label: String, on_ok: Callable, cancel_label: String = "그만두기") -> void:
	_confirm = {"text": text, "ok": ok_label, "cancel": cancel_label, "on_ok": on_ok}
	refresh()

func confirm_state():
	return _confirm

func close_confirm(accepted: bool) -> void:
	var c = _confirm
	_confirm = null
	if accepted and c != null: c.on_ok.call()
	refresh()

# ---------- 새 판·이어하기·타이틀(웹 startNewRun, resumeRun, showTitle, beginDay) ----------
func start_new_run(tutorial: bool, o: Dictionary = {}) -> void:
	if Meta.inProgress(run): Meta.countRun(self, false)   # 진행 중인 판을 버리면 진 판으로 세요
	clear_save()
	ui.title = false
	ui.look = null
	var who: String = String(J.or2(settings.get("char"), "miner"))
	if not Meta.charOpen(self, who): who = "miner"
	var grade: int = 1 if tutorial else int(max(1, min(Meta.gradeOpenOf(self, who), J.or2(o.get("grade"), J.or2(settings.get("grade"), 1)))))
	var seed_set: bool = (not tutorial) and o.get("seed") != null   # 시드를 넣은 판
	var seed = core.TUTORIAL.seed if tutorial else (o.seed if seed_set else core.randomSeed())
	var pool_stage = null if seed_set else Meta.poolStageNow(self)   # 도구 풀 단계(R157). 시드 판은 모두가 같은 판을 받게 모든 연장
	run = core.newRun(seed, {"tutorial": tutorial, "record": true, "grade": grade, "char": who, "poolStage": pool_stage})
	run.seedSet = seed_set
	_reset_view()
	ui.peekChar = null
	ui.peekGrade = null
	ui.opening = 0 if (tutorial and not J.t(settings.get("openingSeen"))) else null   # R52: 첫 판만 자동
	if tutorial and ui.opening == null:   # 첫 판 안내는 판 준비 없이 곧장 지하 1층(권리증은 첫 밤에)
		run.deedLater = true
		begin_day()
		return
	after_action()

# 하루 시작(웹 beginDay): 판 준비·선물 뒤, 아침에 갱으로
func begin_day() -> void:
	if run.orders.size() and not J.t(run.get("order")): core.chooseOrder(run, int(J.or2(ui.get("sel"), 0)))
	var before = run.logSeq
	core.startDay(run)
	ui.logFrom = before   # 하루 시작 때 로그를 비움(그날 로그만)
	ui.dayT0 = Time.get_unix_time_from_system() * 1000.0   # 플레이 기록(웹 beginDay): 하루 걸린 시간·판 클릭 수
	ui.dayClicks = 0
	ui.dayRecorded = false
	if ui.get("giftLine") != null:
		run.logSeq += 1
		run.log.append({"text": ui.giftLine, "id": run.logSeq})
		ui.giftLine = null
	ui.sub = null
	after_action()

func resume() -> void:
	if run == null: return
	run.fx = []
	ui.title = false
	ui.look = null
	ui.opening = null
	_reset_view()
	refresh()

func go_title() -> void:
	if run != null: save_run()
	ui.title = true
	ui.look = null
	ui.sub = null
	ui.opening = null
	_reset_view()
	refresh()

func give_up() -> void:   # 계약 포기(웹 oGiveUp): 계약이 해지돼요. 판 끝 화면으로
	if run == null: return
	ui.sub = null
	ui.look = null
	var np = core.nextPayment(run)
	run.payment = {"short": max(0, (np.amount if np != null else 0) - run.cash)}
	run.final = {"success": false, "score": 0, "stamps": run.stamps, "day": run.day, "short": run.payment.short, "body": ["계약을 포기했습니다. 낸 도장 값은 돌려받지 못합니다."]}
	run.phase = "final"
	after_action()

func _reset_view() -> void:   # 웹 resetView 의 화면 상태 부분
	ui.sub = null
	ui.sel = 0
	ui.mode = null
	ui.aim = null
	ui.rulesSeen = {}
	ui.tipPending = null
	ui.bubblesSeen = {}             # 첫 판 안내(coach.gd): 처음 만나는 장면 줄, 곽 씨 상자
	ui.seenMine = false
	ui.firstBreakDone = false
	ui.evQ = []
	ui.evCur = null
	ui.coachPrev = null
	ui.coachNudge = null
	ui.coachDoneAt = 0
	ui.forkNudge = false
	ui.screenNudge = false
	ui.settleKey = null             # 장면 연출 시작 표시(settle·payment·final·setup): 다시 들어오면 처음부터
	ui.payKey = null
	ui.finalKey = null
	ui.setupKey = null
	ui.backAnim = null              # 도 씨 평상 연출 시각
	ui.backFx = null
	ui.backOpenAt = null

# ---------- 저장(판은 GDScript 값 그대로 글로 저장해 int/float 를 지켜요) ----------
func save_run() -> void:
	if run == null: return
	_save_var(SAVE_RUN, run)

func clear_save() -> void:
	if FileAccess.file_exists(SAVE_RUN): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_RUN))

func save_settings() -> void:
	_save_var(SAVE_SETTINGS, settings)

func save_codex() -> void:
	_save_var(SAVE_CODEX, codex)

func _save_var(path: String, v) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null: f.store_string(var_to_str(v))

func _load_var(path: String, def):
	if not FileAccess.file_exists(path): return def
	var v = str_to_var(FileAccess.get_file_as_string(path))
	return def if v == null else v

# ---------- 키(판 위 조작은 마우스만. 키는 Esc·Tab·R과 창 넘기기뿐) ----------
func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo): return
	if ui.get("sweep") != null:   # 답 공개 중: 아무 키나 누르면 건너뛰기만 해요
		if board != null and board.has_method("end_sweep"): board.end_sweep()
		get_viewport().set_input_as_handled()
		return
	if scene_name() == "" and look_name() == "" and run != null and run.phase == "mine" and not (e.keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]):
		if fx != null and fx.has_method("flush_all"): fx.flush_all()   # 판 위 연출 건너뛰기(웹 flushAll)
	match e.keycode:
		KEY_ESCAPE:
			if _confirm != null: close_confirm(false)
			elif ui.look == "settings" and not ui.title and run != null: set_look("pause")   # 설정을 닫으면 일시 정지로(웹과 같게)
			elif ui.look != null: set_look(null)
			elif scene_name() == "back_room" and not J.t(core.backInfo(run).live) and ui.get("tipPending") == null:
				load("res://ui/screens/shop.gd").close_back(self)   # 평상: 판이 끝났으면 닫아요
			elif not ui.title and run != null: set_look("pause")
		KEY_TAB:
			if not ui.title and run != null: set_look(null if ui.look == "bag" else "bag")
		KEY_R:   # 첫 판 강제 안내 동안은 올라가기 키를 받지 않아요
			if hud != null and hud.has_method("ask_return") and (coach == null or coach.state() == null): hud.ask_return()
		_:
			if OS.is_debug_build() and run != null: _debug_key(e.keycode)
	get_viewport().set_input_as_handled()

func _debug_key(k: int) -> void:   # 디버그 키(개발 빌드에서만): F2 판 공개, F3 촛불 가득, F4 금고 +500, F8 오늘 끝, F9 하루 넘김
	match k:
		KEY_F2: ui.reveal = not J.t(ui.get("reveal")); refresh()
		KEY_F3: act("debugFillCandle")
		KEY_F4: run.cash += 500; after_action()
		KEY_F8: act("debugEndDay")
		KEY_F9: act("debugSkipDay")

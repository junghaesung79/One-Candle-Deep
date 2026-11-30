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
var overlay: Control                # 장면(정산·상점·타이틀 등)
var look: Control                   # 보기 창(일시 정지·달력·가방·설정·도감·확인 창)
var _confirm = null                 # {text, ok, cancel, on_ok}

func _ready() -> void:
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
	if hud != null and hud.has_method("refresh"): hud.refresh()
	if board != null: board.queue_redraw()
	Kit.clear(overlay)
	Kit.clear(look)
	var scene := scene_name()
	if scene != "": overlay.add_child(_screen(scene))
	var lk := look_name()
	if lk != "": look.add_child(_screen(lk))
	if hud != null and hud.has_method("set_scene"): hud.set_scene(scene)   # 장면이 덮을 때 날짜 줄만 위에 남기기 등

# 지금 보여 줄 장면. "" 이면 판 위(채굴 화면)
func scene_name() -> String:
	if ui.opening != null: return "opening"
	if ui.title or run == null: return "title"
	if J.t(run.get("practice")): return "back_room"
	if run.get("boxOffer") != null: return "box"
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

func after_action() -> void:
	if run != null:
		if run.phase != "mine":
			ui.mode = null
		save_run()
	refresh()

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

# ---------- 새 판·이어하기·타이틀 ----------
func start_new_run(tutorial: bool, o: Dictionary = {}) -> void:
	clear_save()
	ui.title = false
	ui.look = null
	ui.sub = null
	var who: String = String(J.or2(settings.get("char"), "miner"))
	var grade: int = 1 if tutorial else int(max(1, J.or2(o.get("grade"), J.or2(settings.get("grade"), 1))))
	var seed = core.TUTORIAL.seed if tutorial else (o.seed if o.get("seed") != null else core.randomSeed())
	run = core.newRun(seed, {"tutorial": tutorial, "record": true, "grade": grade, "char": who, "poolStage": o.get("poolStage")})
	run.seedSet = (not tutorial) and o.get("seed") != null
	after_action()

func resume() -> void:
	ui.title = false
	refresh()

func go_title() -> void:
	ui.title = true
	ui.look = null
	ui.sub = null
	refresh()

func give_up() -> void:   # 계약 포기: 진행 중인 판을 버려요
	clear_save()
	run = null
	go_title()

# ---------- 저장(판은 GDScript 값 그대로 글로 저장해 int/float 를 지켜요) ----------
func save_run() -> void:
	if run == null or J.t(run.get("practice")): return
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
	match e.keycode:
		KEY_ESCAPE:
			if _confirm != null: close_confirm(false)
			elif ui.look != null: set_look(null)
			elif not ui.title and run != null: set_look("pause")
		KEY_TAB:
			if not ui.title and run != null: set_look(null if ui.look == "bag" else "bag")
		KEY_R:
			if hud != null and hud.has_method("ask_return"): hud.ask_return()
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

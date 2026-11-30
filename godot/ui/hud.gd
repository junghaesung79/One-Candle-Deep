# 머리 줄·아래 기록·오른쪽 띠(회색 상자 단계). 웹 prototype/src/ui.js 의 updateHUD, setDesc, goalLine, veinDiagram, hintText, renderLog,
# 도구 칸(bindSlotEvents, bindReorder), 행동 래퍼(askReturn, toolClick, consClick, toggleMode, forkGo)와 갈림길 창(forkHtml)을 옮긴 것.
# 자리와 크기는 prototype/index.html 의 #hdr, #legend, #orderLine, #log, #side(#runBar … #descBox) 그대로예요. 그림 대신 색 사각형과 짧은 글자.
# 날아가는 숫자·흔들림·계산 연출은 넣지 않았고, 결과 글귀는 기록 줄에 남아요.
extends Control

const SIDE_X := 808.0
const SIDE_W := 432.0
const TERMS_TIP := true   # 용어 설명은 글자에 마우스를 올리면 뜨는 도움말로
const X_VERB := {"defuser": "해체합니다", "blaster": "크게 터뜨립니다", "carpenter": "버팀목을 댑니다", "powderman": "화약을 캐냅니다"}
const O_VERB := {"gambler": "걸고 캡니다", "jeweler": "살살 캡니다", "veiner": "이어 캡니다", "foreman": "일꾼에게 맡깁니다"}

var m = null
# 머리
var hdr: HBoxContainer
var floor_lbl: Label
var sign_panel: PanelContainer
var sign_name: RichTextLabel
var sign_text: Label
var mut_lbl: Label
var stair_rt: RichTextLabel
# 아래
var legend: Panel
var legend_rt: RichTextLabel
var order_lbl: Label
var log_panel: Panel
var log_lines: Array = []
# 오른쪽 띠
var run_bar: Panel
var day_rt: RichTextLabel
var left_lbl: Label
var cal_btn: Button
var gear_btn: Button
var candle_box: Panel
var candle_val: Label
var awake_rt: RichTextLabel
var hearts: HBoxContainer
var bar_bg: ColorRect
var bar_fill: ColorRect
var bar_pre: ColorRect
var bar_low: ColorRect
var embers_rt: RichTextLabel
var candle_cost: RichTextLabel
var streak_box: Panel
var streak_val: Label
var steps: HBoxContainer
var pocket_box: Panel
var pocket_note: RichTextLabel
var pocket_val: Label
var return_btn: Button
var vault_box: Panel
var vault_rt: RichTextLabel
var goal_rt: RichTextLabel
var tools_box: Panel
var own_lbl: Label
var keep_row: HBoxContainer
var slots: HBoxContainer
var use_wrap: Control
var use_slots: HBoxContainer
var char_box: Panel
var desc_box: Panel
var hint_rt: RichTextLabel
var hint_line: ColorRect
var desc_rt: RichTextLabel
var fork_root: Control
var side_rest: Array = []     # 장면이 덮을 때 숨기는 것(날짜 줄 빼고 전부)
var _slots_key := ""
var _use_key := ""
var _keep_key := ""
var _char_key := ""
var _scene := ""

# ---------- 만들기 ----------
func setup(main) -> void:
	m = main
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_header()
	_build_bottom()
	_build_side()
	fork_root = Control.new()
	fork_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	fork_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fork_root)
	set_process(true)

func _style(bg: Color, line: Color, width: int = 2) -> StyleBoxFlat:
	var s := Kit.box(bg, line, width)
	s.set_content_margin_all(0)
	return s

func _abs_panel(rect: Rect2, bg: Color = Kit.PANEL, line: Color = Kit.PANEL_LINE) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", _style(bg, line))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p

func _at(parent: Control, c: Control, pos: Vector2, sz: Vector2 = Vector2.ZERO) -> Control:
	c.position = pos
	if sz != Vector2.ZERO: c.size = sz
	parent.add_child(c)
	return c

func _rt(w: float, size: int = 14) -> RichTextLabel:
	var r := Kit.rich("", 0, size)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.fit_content = false
	r.custom_minimum_size = Vector2(w, size + 8)
	r.size = Vector2(w, size + 8)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.clip_contents = true
	return r

func _term(c: Control, term: String) -> void:   # 용어 설명(웹 data-term 말풍선)을 도움말로
	var t = m.core.TEXT.get("terms", {}).get(term)
	if t == null or not TERMS_TIP: return
	c.tooltip_text = term + "\n" + String(t)
	c.mouse_filter = Control.MOUSE_FILTER_PASS

func _build_header() -> void:
	hdr = Kit.hbox([], 12)
	hdr.position = Vector2(40, 8)
	hdr.size = Vector2(728, 48)
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hdr)
	floor_lbl = Kit.label("지상", 22, Kit.ACC, true)
	floor_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	floor_lbl.size_flags_vertical = Control.SIZE_FILL
	_term(floor_lbl, "지하 층")
	hdr.add_child(floor_lbl)
	sign_panel = PanelContainer.new()
	var ss := Kit.box(Color("#2a2018"), Color("#5a3d28"), 2)
	ss.content_margin_left = 8; ss.content_margin_right = 8; ss.content_margin_top = 2; ss.content_margin_bottom = 2
	sign_panel.add_theme_stylebox_override("panel", ss)
	sign_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sign_panel.custom_minimum_size.y = 44
	sign_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	sign_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_term(sign_panel, "광맥")
	sign_panel.gui_input.connect(_on_sign_input)
	var sv := Kit.vbox([], 0)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_name = Kit.rich("", 0, 15)
	sign_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_text = Kit.label("", 14, Color("#efe7d6"))
	sign_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sign_text.clip_text = true
	sign_text.custom_minimum_size.x = 100
	sv.add_child(sign_name)
	sv.add_child(sign_text)
	sign_panel.add_child(sv)
	hdr.add_child(sign_panel)
	var right := Kit.hbox([], 8)
	right.custom_minimum_size.x = 250
	right.alignment = BoxContainer.ALIGNMENT_END
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mut_lbl = Kit.label("", 12, Kit.WARN)
	mut_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stair_rt = Kit.rich("", 0, 14)
	stair_rt.mouse_filter = Control.MOUSE_FILTER_PASS
	stair_rt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_term(stair_rt, "남은 보물·지뢰")
	right.add_child(mut_lbl)
	right.add_child(stair_rt)
	hdr.add_child(right)

func _build_bottom() -> void:
	legend = _abs_panel(Rect2(40, 600, 728, 26))
	add_child(legend)
	legend_rt = _at(legend, _rt(708, 14), Vector2(10, 2))
	order_lbl = Kit.label("", 12, Kit.SUB)
	order_lbl.position = Vector2(50, 630)
	order_lbl.size = Vector2(708, 20)
	order_lbl.clip_text = true
	add_child(order_lbl)
	log_panel = _abs_panel(Rect2(40, 652, 728, 52))
	add_child(log_panel)
	for i in 3:
		var l := Kit.label("", 14, Kit.MUTED)
		l.position = Vector2(10, 3 + i * 22)
		l.size = Vector2(708, 22)
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		log_panel.add_child(l)
		log_lines.append(l)

func _build_side() -> void:
	# 날짜·달력·톱니 줄
	run_bar = _abs_panel(Rect2(SIDE_X, 12, SIDE_W, 48))
	add_child(run_bar)
	day_rt = _at(run_bar, _rt(150, 15), Vector2(12, 12))
	left_lbl = _at(run_bar, Kit.label("", 12, Kit.MUTED), Vector2(166, 15))
	gear_btn = Kit.button("설정", func(): _open_look("pause"))
	gear_btn.tooltip_text = "설정"
	_at(run_bar, gear_btn, Vector2(SIDE_W - 6 - 56, 6), Vector2(56, 36))
	cal_btn = Kit.button("달력", func(): _open_look("cal"))
	cal_btn.tooltip_text = "달력"
	_at(run_bar, cal_btn, Vector2(SIDE_W - 6 - 56 - 8 - 56, 6), Vector2(56, 36))
	# 촛불
	candle_box = _abs_panel(Rect2(SIDE_X, 72, SIDE_W, 92))
	add_child(candle_box)
	var cimg := ColorRect.new()   # 촛불 그림 자리
	cimg.color = Color("#2a2633")
	cimg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(candle_box, cimg, Vector2(12, 22), Vector2(48, 48))
	var wick := ColorRect.new(); wick.color = Color("#efe7d6"); wick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(cimg, wick, Vector2(18, 20), Vector2(12, 24))
	var flame := ColorRect.new(); flame.color = Kit.ACC; flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(cimg, flame, Vector2(20, 8), Vector2(8, 11))
	var clbl := _at(candle_box, Kit.label("촛불", 14, Kit.TEXT, true), Vector2(70, 10))
	_term(clbl, "촛불")
	candle_val = _at(candle_box, Kit.label("0", 24, Kit.ACC, true), Vector2(112, 2))
	awake_rt = _at(candle_box, _rt(110, 12), Vector2(170, 10))
	hearts = Kit.hbox([], 2)
	hearts.alignment = BoxContainer.ALIGNMENT_END
	hearts.position = Vector2(280, 8)
	hearts.size = Vector2(140, 20)
	_term(hearts, "체력")
	candle_box.add_child(hearts)
	bar_bg = ColorRect.new(); bar_bg.color = Color("#2a2633"); bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(candle_box, bar_bg, Vector2(70, 40), Vector2(350, 10))
	bar_fill = ColorRect.new(); bar_fill.color = Kit.ACC; bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(bar_bg, bar_fill, Vector2(0, 0), Vector2(0, 10))
	bar_pre = ColorRect.new(); bar_pre.color = Color("#ff9a4d"); bar_pre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(bar_bg, bar_pre, Vector2(0, 0), Vector2(0, 10))
	bar_low = ColorRect.new(); bar_low.color = Kit.MUTED; bar_low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(bar_bg, bar_low, Vector2(0, -3), Vector2(2, 16))
	embers_rt = _at(candle_box, _rt(350, 12), Vector2(70, 36))
	candle_cost = _at(candle_box, _rt(350, 12), Vector2(70, 58))
	# 콤보
	streak_box = _abs_panel(Rect2(SIDE_X, 168, SIDE_W, 52))
	add_child(streak_box)
	var cic := ColorRect.new(); cic.color = Color("#ff8a3d"); cic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(streak_box, cic, Vector2(12, 8), Vector2(14, 14))
	var slbl := _at(streak_box, Kit.label("콤보", 14, Kit.TEXT, true), Vector2(34, 5))
	_term(slbl, "콤보")
	streak_val = Kit.label("×1", 16, Kit.TEXT, true)
	streak_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_at(streak_box, streak_val, Vector2(SIDE_W - 12 - 120, 3), Vector2(120, 22))
	steps = Kit.hbox([], 3)
	steps.position = Vector2(12, 32)
	steps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	streak_box.add_child(steps)
	# 오늘 주머니
	pocket_box = _abs_panel(Rect2(SIDE_X, 232, SIDE_W, 94))
	add_child(pocket_box)
	var pic := ColorRect.new(); pic.color = Color("#a8781c"); pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(pocket_box, pic, Vector2(12, 14), Vector2(14, 14))
	var plbl := _at(pocket_box, Kit.label("오늘 주머니", 14, Kit.TEXT, true), Vector2(34, 11))
	_term(plbl, "오늘 주머니")
	pocket_note = _at(pocket_box, _rt(180, 12), Vector2(130, 12))
	pocket_val = Kit.label("0", 24, Color("#f2c14e"), true)
	pocket_val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_at(pocket_box, pocket_val, Vector2(SIDE_W - 12 - 120, 4), Vector2(120, 32))
	return_btn = Kit.button("올라가기", func(): ask_return())
	_at(pocket_box, return_btn, Vector2(12, 46), Vector2(SIDE_W - 24, 38))
	# 금고 + 다음 도장
	vault_box = _abs_panel(Rect2(SIDE_X, 330, SIDE_W, 42))
	add_child(vault_box)
	var vic := ColorRect.new(); vic.color = Kit.ACC; vic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(vault_box, vic, Vector2(12, 14), Vector2(14, 14))
	vault_rt = _at(vault_box, _rt(150, 14), Vector2(34, 9))
	_term(vault_rt, "금고")
	goal_rt = _at(vault_box, _rt(250, 12), Vector2(SIDE_W - 12 - 250, 11))
	_term(goal_rt, "도장")
	# 도구
	tools_box = _abs_panel(Rect2(SIDE_X, 384, SIDE_W, 92))
	add_child(tools_box)
	own_lbl = _at(tools_box, Kit.label("가진 도구", 12, Kit.MUTED, true), Vector2(12, 8))
	_term(own_lbl, "가진 도구")
	keep_row = Kit.hbox([], 4)
	keep_row.alignment = BoxContainer.ALIGNMENT_END
	keep_row.position = Vector2(SIDE_W - 12 - 260, 4)
	keep_row.size = Vector2(260, 20)
	tools_box.add_child(keep_row)
	slots = Kit.hbox([], 4)
	slots.position = Vector2(12, 32)
	slots.size = Vector2(408, 48)
	tools_box.add_child(slots)
	use_wrap = Control.new()
	use_wrap.position = Vector2(12, 86)
	use_wrap.size = Vector2(408, 60)
	use_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools_box.add_child(use_wrap)
	var ulbl := _at(use_wrap, Kit.label("버튼으로 쓰는 것", 12, Kit.MUTED, true), Vector2(0, 0))
	_term(ulbl, "버튼으로 쓰는 것")
	use_slots = Kit.hbox([], 6)
	use_slots.position = Vector2(0, 18)
	use_wrap.add_child(use_slots)
	# 캐릭터
	char_box = _abs_panel(Rect2(SIDE_X, 480, SIDE_W, 46))
	add_child(char_box)
	# 설명 칸
	desc_box = _abs_panel(Rect2(SIDE_X, 538, SIDE_W, 166), Color("#17151d"), Color("#2a2633"))
	desc_box.clip_contents = true
	add_child(desc_box)
	hint_rt = Kit.rich("", SIDE_W - 24, 12)
	hint_rt.position = Vector2(12, 8)
	hint_rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_box.add_child(hint_rt)
	hint_line = ColorRect.new(); hint_line.color = Color("#2a2633"); hint_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_box.add_child(hint_line)
	desc_rt = Kit.rich("", SIDE_W - 24, 12)
	desc_rt.add_theme_color_override("default_color", Kit.SUB)
	desc_rt.add_theme_constant_override("line_separation", 6)
	desc_rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_box.add_child(desc_rt)
	side_rest = [candle_box, streak_box, pocket_box, vault_box, tools_box, char_box, desc_box, hdr, legend, order_lbl, log_panel]

# 첫 계약 화면 둘러보기·처음 만나는 장면이 밝힐 자리(웹 요소 id → 화면 좌표, coach.gd)
func coach_rect(id: String) -> Rect2:
	var c: Control = null
	match id:
		"candleBox": c = candle_box
		"sign": c = sign_panel
		"stairSt": c = stair_rt
		"streakBox": c = streak_box
		"pocketBox": c = pocket_box
		"vaultBox": c = vault_box
		"toolsBox": c = tools_box
		"charBox": c = char_box
		"descBox": c = desc_box
		"runBar": c = run_bar
	if c == null or not c.is_visible_in_tree(): return Rect2(40, 60, 728, 536)
	return c.get_global_rect()

func _layout_side(use_row: bool) -> void:   # v2.1 버튼 줄이 있으면 도구 칸이 길어져요
	var th := 92 + (62 if use_row else 0)
	tools_box.size.y = th
	char_box.position.y = 384 + th + 4
	desc_box.position.y = char_box.position.y + 46 + 4 + 8
	desc_box.size.y = 704 - desc_box.position.y
	use_wrap.visible = use_row

# ---------- 다시 그리기(JS updateHUD) ----------
func refresh() -> void:
	if m == null: return
	var run = m.run
	if run == null:
		visible = false
		return
	visible = true
	var ui = m.ui
	var d = run.get("d")
	var in_mine: bool = d != null and (run.phase == "mine" or run.phase == "room")
	if not in_mine:   # 하루 시작 때 기록을 비워요(그날 기록만, JS beginDay 의 logFrom)
		ui.logFrom = int(J.or2(run.get("logSeq"), 0))
		ui.judge = null
	if ui.get("sub") == "fork" and run.phase != "mine": ui.sub = null
	if d == null or run.phase != "mine": ui.aim = null
	elif ui.get("aim") != null:
		var ac = m.core.cellAt(d.floor, ui.aim.x, ui.aim.y)
		if ac == null or ac.cover == "open": ui.aim = null
	_drain_fx()
	_reveal(run.owned + m.core.innate(run) + J.or2(run.get("keeps"), []))
	_update_header(run, d)
	_update_run_bar(run)
	_update_candle(run, d, in_mine)
	_update_streak(run, d)
	_update_pocket(run, d, in_mine)
	_update_tools(run, d, in_mine)
	_update_char(run, d)
	refresh_desc()
	_update_bottom(run, d)
	_build_fork()

# 판 위에서 마우스를 움직일 때: 설명 칸, 촛불 막대 미리 보기만
func refresh_desc() -> void:
	var run = m.run
	if run == null: return
	var ui = m.ui
	var hint := _hint_text()
	if ui.get("descCons") != null:   # 쓰고 나면 개수가 바로 바뀌어요
		if J.t(m.core.consumableCount(run, ui.descCons)): ui.desc = _cons_desc(ui.descCons)
		else:
			ui.descCons = null
			ui.desc = null
	var dh = ui.get("desc")
	if dh == null:
		dh = ""
		var g = run.get("gang")
		if g != null: dh += "[b][color=#ffd25a]오늘 갱 상태[/color][/b] " + _e(g.name) + " · " + _e(g.desc) + "\n"
		var d = run.get("d")
		if d != null and J.or2(d.get("mutations"), []).size() > 0:
			for mu in d.mutations:
				var M = m.core.MUTATIONS[mu]
				dh += "[color=#e5484d]오늘 변덕: " + _e(M.name) + "[/color] · " + _e(M.today) + "\n"
	hint_rt.text = "[b]" + hint + "[/b]" if hint != "" else ""
	var hh: float = hint_rt.get_content_height() if hint != "" else 0.0
	hint_line.visible = hint != ""
	hint_line.position = Vector2(12, 8 + hh + 6)
	hint_line.size = Vector2(SIDE_W - 24, 1)
	desc_rt.position = Vector2(12, 8 + (hh + 13 if hint != "" else 0))
	desc_rt.text = String(dh)
	var d2 = run.get("d")
	if d2 != null: _update_bar(d2)

func set_scene(name: String) -> void:   # 장면이 덮을 때: 판 안 장면이면 날짜 줄만 장면 위에 남기고 나머지는 숨겨요(웹 #stage.page/barUp)
	_scene = name
	var page: bool = name in ["gift", "settle", "payment", "shop", "deed_late"]
	var full_hide: bool = name in ["title", "opening", "setup", "final"]
	var show: bool = name == "" or name == "box"
	for c in side_rest: c.visible = show
	legend.visible = show and legend_rt.text != ""
	order_lbl.visible = show and order_lbl.text != ""
	if full_hide or m.run == null:
		run_bar.visible = false
	else:
		run_bar.visible = true
	fork_root.visible = name == ""
	# 날짜 줄을 장면(overlay) 위, 보기 창(look) 아래로 옮겨요. 아니면 hud 안으로 되돌려요
	if page and m.look != null:
		if run_bar.get_parent() != m:
			run_bar.get_parent().remove_child(run_bar)
			m.add_child(run_bar)
		m.move_child(run_bar, m.look.get_index())
	elif run_bar.get_parent() != self:
		run_bar.get_parent().remove_child(run_bar)
		add_child(run_bar)
		move_child(run_bar, fork_root.get_index())

func _process(_dt: float) -> void:
	var j = m.ui.get("judge") if m != null else null   # 지뢰 판정 한 줄은 4초 뒤 사라져요
	if j != null and Time.get_ticks_msec() > int(j.until):
		m.ui.judge = null
		if m.run != null: _update_bottom(m.run, m.run.get("d"))

# ---------- 규칙이 남긴 일(run.fx) 비우기(JS drainFx 가운데 연출 빼고 남는 것) ----------
func _drain_fx() -> void:
	var run = m.run
	var list = run.get("fx")
	if not (list is Array) or list.size() == 0: return
	run.fx = []
	if run.get("d") == null: return
	var procs := []
	for e in list:
		if m.coach != null: m.coach.on_fx(e)   # 처음 만나는 장면(옛 말풍선) 줄 세우기
		match String(e.get("t", "")):
			"break": m.ui.firstBreakDone = true
			"open":
				if J.t(e.get("floorStart")) and run.d.get("floor") != null: _rule_seen(run.d.floor.rule)
			"mine": m.ui.seenMine = true
			"judge": m.ui.judge = {"text": e.text, "kind": e.get("kind"), "until": Time.get_ticks_msec() + 4650}
			"proc": procs.append(e)
	if procs.size() > 0:   # 계산 연출 대신 기록 줄 요약 한 줄
		if procs.size() * 60 + 450 > 1200: procs = _merge_procs(procs)
		var parts := []
		for pr in procs:
			var t = m.core.TOOL_BY_ID.get(pr.get("id"))
			parts.append((String(t.short) + " " + String(pr.label)) if t != null else String(pr.label))
		run.logSeq = int(J.or2(run.get("logSeq"), 0)) + 1
		run.log.append({"text": " · ".join(parts), "id": run.logSeq, "kind": "good"})

func _merge_procs(ps: Array) -> Array:
	var out := []
	var by := {}
	for p in ps:
		var id = p.get("id")
		if by.has(id):
			by[id].n += 1
			by[id].label = String(by[id].base) + " ×" + str(by[id].n)
		else:
			var q: Dictionary = p.duplicate()
			q.n = 1
			q.base = p.label
			by[id] = q
			out.append(q)
	return out

func _meta():
	return load("res://ui/meta.gd") if ResourceLoader.exists("res://ui/meta.gd") else null

func _meta_has(s, fn: String) -> bool:
	if s == null: return false
	for mt in s.get_script_method_list():
		if mt.name == fn: return true
	return false

func _rule_seen(r) -> void:
	var s = _meta()
	if _meta_has(s, "ruleSeen"):
		s.call("ruleSeen", m, r)
		return
	if m.settings.get("rulesSeen") == null: m.settings.rulesSeen = {}
	if not J.t(m.settings.rulesSeen.get(r)):
		m.settings.rulesSeen[r] = 1
		m.save_settings()

# 처음 가진 도구는 이름이 열려요(JS reveal): 도감에 적고 설명 칸에 이름을 띄워요
func _reveal(ids: Array) -> void:
	var nw := []
	var s = _meta()
	if _meta_has(s, "codexMark"):
		nw = s.call("codexMark", m, ids)
	else:
		if m.codex.get("seen") == null: m.codex.seen = {}
		for id in ids:
			if id != null and not J.t(m.codex.seen.get(id)):
				m.codex.seen[id] = 1
				nw.append(id)
		if nw.size() > 0: m.save_codex()
	if nw == null or nw.size() == 0: return
	var run = m.run
	if run.get("newSeen") == null: run.newSeen = []
	run.newSeen.append_array(nw)
	var last = nw[nw.size() - 1]
	var t = m.core.TOOL_BY_ID.get(last)
	if t == null: t = m.core.KEEP_BY_ID.get(last)
	if t == null: return
	m.ui.desc = "[color=#ffd25a]" + _e(m.core.TEXT.revealed) + "[/color] " + _b(t.name) + "\n" + _e(t.desc)
	m.ui.shopNote = {"h": m.ui.desc, "at": Time.get_ticks_msec()}

# ---------- 머리 ----------
func _update_header(run, d) -> void:
	var core = m.core
	var f = d.get("floor") if d != null else null
	if f != null:
		floor_lbl.text = "지하 %d층" % int(f.depth)
		var R = core.RULES[f.rule]
		var ck = f.get("chunk")
		var nm := _e(R.name)
		if ck != null and not J.t(ck.get("done")): nm += " " + _badge("큰 덩이" if J.t(core.CONFIG.features.get("chunkShown")) else "이 층 어딘가에 큰 덩이가 있습니다", true)
		if ck != null and J.t(ck.get("done")): nm += " " + _badge("큰 덩이를 캤습니다", true)
		sign_name.text = "[b][color=#ffd25a]" + nm + "[/color][/b]"
		sign_text.text = String(R.sign)
		var h := ""
		if J.t(core.CONFIG.get("countsShown")):
			var rem = core.remaining(f)
			h += "[color=#ffd25a]보물[/color] [b]%d[/b]   [color=#ff7a6b]지뢰[/color] [b]%d[/b]" % [int(rem.t), int(rem.m)]
		var bx = f.get("box")
		if bx != null and bx.get("state") == "buried": h += "   [font_size=12][color=#ffd25a]연장함[/color][/font_size]"
		if not J.t(core.CONFIG.get("stairShown")):
			var st = f.get("stair")
			h += "   [font_size=12]" + ("[color=#c9b49c]계단을 찾았습니다[/color]" if st != null and J.t(st.get("found")) else "[color=#a59fb3]계단을 아직 못 찾았습니다[/color]") + "[/font_size]"
		stair_rt.text = h
		stair_rt.tooltip_text = String(core.TEXT.terms.get("남은 보물·지뢰", "")) if h != "" else ""
	else:
		floor_lbl.text = "지상"
		sign_name.text = ""
		sign_text.text = ""
		stair_rt.text = ""
	sign_panel.visible = f != null
	var muts := []
	if d != null:
		for mu in J.or2(d.get("mutations"), []): muts.append(String(core.MUTATIONS[mu].name))
	mut_lbl.text = " · ".join(muts)
	mut_lbl.tooltip_text = ""
	if muts.size() > 0:
		var tips := []
		for mu in d.mutations: tips.append(String(core.MUTATIONS[mu].name) + ": " + String(core.MUTATIONS[mu].today))
		mut_lbl.tooltip_text = "\n".join(tips)
		mut_lbl.mouse_filter = Control.MOUSE_FILTER_PASS

func _on_sign_input(e: InputEvent) -> void:   # 표지판을 누르면 광맥 풀이와 그림을 설명 칸에
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	var run = m.run
	var f = run.d.get("floor") if run != null and run.get("d") != null else null
	if f == null: return
	var R = m.core.RULES[f.rule]
	m.ui.desc = _b(R.name) + "\n" + _e(R.sign) + "\n[color=#a59fb3]" + _e(R.help) + "[/color]\n" + vein_bb(f.rule)
	refresh_desc()

# ---------- 날짜 줄 ----------
func _update_run_bar(run) -> void:
	var core = m.core
	day_rt.text = "[b][color=#ffd25a]%d[/color]일째[/b] [color=#a59fb3]%s[/color]" % [int(run.day), ("· " + String(core.TEXT.endless.tag)) if J.t(run.get("endless")) else ("/ " + str(core.CONFIG.days))]
	var left := ""
	if J.t(run.get("endless")):
		var g = core.goalInfo(run)
		if g != null: left = "도장까지 %d일" % int(g.daysLeft)
	left_lbl.text = left
	left_lbl.position.x = 12 + day_rt.get_content_width() + 8
	var ok := _lookable() and m.ui.get("sub") == null
	cal_btn.disabled = not ok
	gear_btn.disabled = not ok

func _lookable() -> bool:   # 달력·일시 정지를 열 수 있는 화면(JS lookable)
	var run = m.run
	if run == null or J.t(m.ui.get("title")) or m.ui.get("opening") != null or run.get("boxOffer") != null: return false
	var p = run.phase
	if p == "mine": return true
	return p in ["shop", "gift", "settle", "payment"] or (p == "room" and run.get("room") != null and run.room.get("kind") == "merchant")

func _open_look(name: String) -> void:
	if not _lookable() or m.ui.get("sub") != null: return
	m.ui.mode = null
	m.set_look(name)

# ---------- 촛불 ----------
func _update_candle(run, d, in_mine: bool) -> void:
	var core = m.core
	var CONFIG = core.CONFIG
	if d == null:
		candle_val.text = "0"
		_fill_hearts(0, 0)
		bar_fill.size.x = 0
		bar_pre.visible = false
		candle_cost.text = ""
		embers_rt.text = ""
		awake_rt.text = ""
		return
	candle_val.text = "0" if J.t(d.get("embersOn")) else str(int(d.candle))
	candle_val.add_theme_color_override("font_color", Color("#ff9a4d") if d.candle <= CONFIG.lowLight else Kit.ACC)
	if J.t(d.get("embersOn")):
		bar_bg.visible = false
		var tot: int = int(CONFIG.embers) + (2 if core.gang(run, "ember") else 0)
		var dots := ""
		for i in tot: dots += ("[color=#ffb347]■[/color]" if i < int(d.embers) else "[color=#5d5868]■[/color]")
		embers_rt.text = dots + " 불씨 %d · %s" % [int(d.embers), String(core.TEXT.ember.bar)]
		candle_cost.text = "[color=#a59fb3]캐기와 이동만 할 수 있습니다[/color]"
	else:
		bar_bg.visible = true
		embers_rt.text = ""
		var em := ""
		if J.t(d.get("embersGiven")): em = ("[color=#ffd25a]남은 불씨 %d[/color]" % int(d.embers)) if d.embers > 0 else "[color=#e5484d]불씨가 없습니다[/color]"
		candle_cost.text = em
	_update_bar(d)
	var f = d.get("floor")
	awake_rt.text = _badge("지반 흔들림", false) if f != null and J.t(f.get("awake")) and not (f.get("chunk") != null and J.t(f.chunk.get("done"))) else ""
	_fill_hearts(int(d.hp), int(d.hpMax))

func _update_bar(d) -> void:
	var CONFIG = m.core.CONFIG
	var cmax: float = max(float(d.candleMax), float(d.candle), 1.0)
	var W := bar_bg.size.x
	bar_fill.size.x = W * float(d.candle) / cmax
	var pc: float = min(float(J.or2(m.ui.get("preCost"), 0)), float(d.candle))   # 누르면 탈 촛불을 막대 끝에 미리 보여 줘요
	bar_pre.visible = pc > 0 and not J.t(d.get("embersOn"))
	if pc > 0:
		bar_pre.position.x = W * (float(d.candle) - pc) / cmax
		bar_pre.size.x = W * pc / cmax
	bar_low.visible = J.t(CONFIG.features.get("lowLight"))
	bar_low.position.x = W * float(CONFIG.lowLight) / cmax

func _fill_hearts(hp: int, hp_max: int) -> void:
	Kit.clear(hearts)
	for k in hp_max:
		var h := Panel.new()
		h.custom_minimum_size = Vector2(16, 16)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_stylebox_override("panel", _style(Kit.WARN if k < hp else Color("#2a2633"), Color("#7a2a24"), 2))
		hearts.add_child(h)

# ---------- 콤보 ----------
func _update_streak(run, d) -> void:
	Kit.clear(steps)
	if d == null:
		streak_val.text = "×1"
		return
	var cap: int = int(m.core.streakCapIdx(run))
	var mul: float = float(m.core.streakMult(run))
	streak_val.text = mult_txt(mul)
	var at_max: bool = int(d.streak) >= cap and cap > 0
	streak_box.add_theme_stylebox_override("panel", _style(Kit.PANEL, Kit.ACC if at_max else Kit.PANEL_LINE))
	var n: int = max(cap, 1)
	for j in n:   # 켜진 칸 수 = 단계, 칸 수 = 상한
		var on: bool = j < int(d.streak)
		var b := Panel.new()
		b.custom_minimum_size = Vector2(floori(110.0 / n), 8)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_theme_stylebox_override("panel", _style(Color("#ffb347") if on else Color("#2a2633"), Color("#ff8a3d") if on else Kit.PANEL_LINE, 1))
		steps.add_child(b)

static func mult_txt(x: float) -> String:   # 콤보 한 단계 +0.25 라 소수 둘째 자리까지
	return "×" + J.str_(J.round_(x * 100) / 100.0)

# ---------- 오늘 주머니·금고 ----------
func _update_pocket(run, d, in_mine: bool) -> void:
	var pocket_show: int = max(0, J.round_(d.pocket)) if d != null and in_mine else 0   # 밤에는 이미 금고로 들어갔어요
	pocket_val.text = Kit.fmt(pocket_show)
	var danger: bool = d != null and in_mine and ((int(d.hp) == 1 and not (J.t(run.get("tutorial")) and run.day == 1)) or J.t(d.get("embersOn")))
	pocket_box.add_theme_stylebox_override("panel", _style(Kit.PANEL, Color("#c4432b") if danger else Kit.PANEL_LINE))
	pocket_note.text = _badge("쓰러지면 절반을 잃습니다", false) if danger else ""
	return_btn.disabled = not in_mine
	var rs := Kit.box(Kit.BTN, Color("#c4432b") if danger else Kit.INK)
	return_btn.add_theme_stylebox_override("normal", rs)
	vault_rt.text = "금고 [b]" + Kit.fmt(run.cash) + "[/b]"
	goal_rt.text = "[right]" + goal_line(run) + "[/right]"
	var loan = run.get("loan")
	var G = m.core.goalInfo(run)
	goal_rt.tooltip_text = ("심 씨에게 갚을 돈(" + Kit.fmt(loan.amount) + ")을 더한 값입니다") if loan != null and G != null and J.eq(loan.get("day"), G.day) else String(m.core.TEXT.terms.get("도장", ""))

func goal_line(run) -> String:   # "다음 도장까지 120 · 3일째"
	var G = m.core.goalInfo(run)
	if G == null: return ""
	if int(G.daysLeft) == 0:
		return ("[color=#e5484d]오늘 도장 찍는 날[/color] · [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] 모자랍니다") if G.left > 0 else "[color=#ffd25a]오늘 도장 찍는 날[/color] · 도장 값이 찼습니다"
	if G.left <= 0: return "[color=#ffd25a]도장 값이 찼습니다[/color] · %d일째" % int(G.day)
	return "다음 도장까지 [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] · %d일째" % int(G.day)

# ---------- 올라가기(확인 창) ----------
func ask_return() -> void:
	var run = m.run
	if run == null or J.t(m.ui.get("title")) or (run.phase != "mine" and run.phase != "room"): return
	if m.ui.get("look") != null or m.confirm_state() != null or m.ui.get("sub") != null or m.scene_name() != "": return
	var d = run.d
	var msg: String
	if J.t(d.get("embersOn")): msg = "버리는 불씨 %d · 금고로 가는 주머니 %s" % [int(d.embers), Kit.fmt(d.pocket)]
	else: msg = J.replace1(J.replace1(m.core.TEXT.ops.returnAsk, "{c}", J.str_(d.candle)), "{p}", Kit.fmt(d.pocket))
	m.ask_confirm(msg, "올라가기", _do_return, "계속 파기")

func _do_return() -> void:
	if m.run != null and (m.run.phase == "mine" or m.run.phase == "room"):
		m.core.returnUp(m.run)
		m.after_action()

# ---------- 도구 칸 ----------
func _update_tools(run, d, in_mine: bool) -> void:
	var core = m.core
	var CONFIG = core.CONFIG
	var cl: Array = J.or2(run.get("consumables"), [])
	var owned: Array = run.owned
	var n_sl: int = max(int(core.slotsOf(run)), owned.size() + cl.size())
	var sl_w: int = mini(48, floori((408 - 4 * (n_sl - 1)) / float(n_sl)))   # 칸이 늘면 작아져요(한 줄). 소모품은 도구 뒤 칸에
	own_lbl.text = "가진 도구 %d/%d" % [int(core.slotsUsed(run)), int(core.slotsOf(run))]
	var md = m.ui.get("mode")
	var live: bool = in_mine and run.phase == "mine"
	var specs := []
	for s in n_sl:
		var id = owned[s] if s < owned.size() else null
		var ce = cl[s - owned.size()] if s >= owned.size() and s - owned.size() < cl.size() else null
		if ce != null:
			specs.append({"kind": "cons", "id": ce.id, "n": int(ce.n), "oi": s, "on": md != null and md.kind == "cuse" and md.get("id") == ce.id})
		elif id != null:
			var t = core.TOOL_BY_ID[id]
			var tl = null
			if live and t.get("left") is Callable: tl = t.left.call(run)
			var tic = t.get("icon")
			if live and t.get("iconNow") is Callable: tic = t.iconNow.call(run)
			specs.append({"kind": "tool", "id": id, "oi": s, "badge": core.toolBadge(run, id), "act": t.get("active") != null,
				"on": t.get("active") != null and md != null and md.kind == "tuse" and md.get("id") == id, "spent": tl != null and J.eq(tl, 0),
				"copied": core.mimicTarget(run) == id and s > 0 and owned[s - 1] == "mimic", "icon": tic})
		else:
			specs.append({"kind": "empty", "oi": s})
	var key := var_to_str([specs, sl_w])
	if key != _slots_key:
		_slots_key = key
		Kit.clear(slots)
		for sp in specs: slots.add_child(_make_slot(sp, sl_w))
	# 유물 줄
	var keeps: Array = J.or2(run.get("keeps"), [])
	var kkey := ",".join(keeps)
	if kkey != _keep_key:
		_keep_key = kkey
		Kit.clear(keep_row)
		if keeps.size() > 0:
			keep_row.add_child(Kit.label(String(core.TEXT.keep.row), 12, Kit.MUTED, true))
			for kid in keeps: keep_row.add_child(_make_keep(kid))
	# 버튼으로 쓰는 것(v2.1만): 두드려 보기와 소모품 칸
	var use_row: bool = int(CONFIG.shop.get("consSlots", 0)) > 0 or J.t(CONFIG.features.get("probeBase"))
	var cons_arr: Array = J.or2(run.get("cons"), [])
	var any_use: bool = (d != null and (J.t(d.get("probesMax")) or J.t(CONFIG.features.get("probeBase")))) or cons_arr.any(func(a): return a != null)
	_layout_side(use_row or any_use)
	if use_row or any_use:
		var ukey := var_to_str([md, cons_arr, d.get("probes") if d != null else null, d.get("probesMax") if d != null else null, any_use])
		if ukey != _use_key:
			_use_key = ukey
			_build_use_slots(run, d, md, cons_arr)
		use_slots.modulate.a = 1.0 if any_use else 0.0

func _make_slot(sp: Dictionary, w: int) -> Control:
	var core = m.core
	var s := Slot.new()
	s.hud = self
	s.oi = sp.oi
	s.custom_minimum_size = Vector2(w, w)
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := Color("#2a2633")
	var line := Kit.PANEL_LINE
	var txt := ""
	var txt_col := Kit.TEXT
	match sp.kind:
		"empty":
			bg = Color(0, 0, 0, 0)
		"cons":
			var ck = core.CONS_BY_ID.get(sp.id)
			line = Color("#c9b49c")
			txt = String(ck.name) if ck != null else String(sp.id)
			s.cons_id = sp.id
			if sp.on:
				line = Kit.ACC
				bg = Color("#3a3220")
			s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		"tool":
			var t = core.TOOL_BY_ID[sp.id]
			line = Kit.RARITY.get(String(t.get("rarity", "일반")), Kit.RARITY["일반"])
			txt = String(J.or2(t.get("short"), t.name))
			s.tool_id = sp.id
			s.draggable = true
			s.active = sp.act
			if sp.on:
				line = Kit.ACC
				bg = Color("#3a3220")
			if sp.spent: txt_col = Color(0.95, 0.93, 0.89, 0.35)
			s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if sp.act else Control.CURSOR_DRAG
	var st := _style(bg, line, 2)
	s.add_theme_stylebox_override("panel", st)
	if sp.get("copied", false):
		var inset := Panel.new()
		inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inset.set_anchors_preset(Control.PRESET_FULL_RECT)
		var ist := _style(Color(0, 0, 0, 0), Color(0.72, 0.53, 0.18, 0.55), 2)
		ist.expand_margin_left = -2; ist.expand_margin_right = -2; ist.expand_margin_top = -2; ist.expand_margin_bottom = -2
		inset.add_theme_stylebox_override("panel", ist)
		s.add_child(inset)
	if txt != "":
		var l := Kit.label(txt, 11 if w >= 44 else 9, txt_col, true)
		l.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.position = Vector2(2, 2)
		l.size = Vector2(w - 4, w - 4)
		l.clip_text = true
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(l)
	var badge := ""
	if sp.kind == "cons": badge = str(sp.n)
	elif sp.kind == "tool": badge = String(sp.badge)
	if badge != "":
		var bl := Kit.label(badge, 11, Kit.TEXT, true)
		bl.add_theme_color_override("font_outline_color", Kit.INK)
		bl.add_theme_constant_override("outline_size", 4)
		bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		bl.position = Vector2(0, w - 15)
		bl.size = Vector2(w - 3, 14)
		bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		s.add_child(bl)
	if sp.kind != "empty": s.mouse_entered.connect(slot_hover.bind(s))
	if sp.kind != "empty": s.mouse_exited.connect(slot_leave.bind(s))
	return s

func _make_keep(kid) -> Control:
	var k = m.core.KEEP_BY_ID.get(kid)
	var p := Panel.new()
	p.custom_minimum_size = Vector2(20, 20)
	p.add_theme_stylebox_override("panel", _style(Color("#1c1a24"), Kit.RARITY["유물"], 1))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	if k != null:
		var l := Kit.label(String(k.name).substr(0, 1), 11, Kit.ACC, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = Vector2(20, 20)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(l)
		p.mouse_entered.connect(_set_desc.bind(_b(k.name) + " [color=#a59fb3]유물[/color]\n" + _e(k.desc)))
		p.mouse_exited.connect(_clear_desc)
	return p

func _build_use_slots(run, d, md, cons_arr: Array) -> void:   # v2.1: 두드려 보기·소모품 버튼
	var core = m.core
	var CONFIG = core.CONFIG
	Kit.clear(use_slots)
	var mk = md.kind if md != null else null
	if not (d != null and not J.t(d.get("probesMax")) and not J.t(CONFIG.features.get("probeBase"))):
		var b := Kit.button("두드려 보기\n%s · −2" % (("%d/%d" % [int(d.probes), int(d.probesMax)]) if d != null else ""), func(): toggle_mode("probe", null), mk == "probe", not _mode_ok("probe"))
		b.custom_minimum_size = Vector2(96, 40)
		b.add_theme_font_size_override("font_size", 12)
		b.mouse_entered.connect(_set_desc.bind("[b][color=#ffd25a]두드려 보기[/color][/b]\n고른 칸 하나가 지뢰인지 아닌지 알려 줍니다. 촛불이 2 듭니다"))
		b.mouse_exited.connect(_clear_desc)
		use_slots.add_child(b)
	for u in int(CONFIG.shop.get("consSlots", 0)):
		var a = cons_arr[u] if u < cons_arr.size() else null
		var b2: Button
		if a != null:
			var t = core.TOOL_BY_ID[a.id]
			b2 = Kit.button(String(t.short) + "\n×" + str(int(a.n)), func(): toggle_mode("cons", u), mk == "cons" and md.get("slot") == u)
			b2.mouse_entered.connect(_set_desc.bind(_b(t.name) + " [color=#a59fb3]" + _axis_name(t) + "[/color]\n" + _e(t.desc)))
			b2.mouse_exited.connect(_clear_desc)
		else:
			b2 = Kit.button("빈 칸", Callable(), false, true)
		b2.custom_minimum_size = Vector2(96, 40)
		b2.add_theme_font_size_override("font_size", 12)
		use_slots.add_child(b2)

func slot_hover(s) -> void:
	var core = m.core
	if s.tool_id != null:
		var t = core.TOOL_BY_ID[s.tool_id]
		m.ui.desc = _b(t.name) + " [color=#a59fb3]" + _axis_name(t) + "[/color]\n" + _e(t.desc) + _mimic_line(t.id)
	elif s.cons_id != null:
		m.ui.descCons = s.cons_id
		m.ui.desc = _cons_desc(s.cons_id)
	refresh_desc()

func slot_leave(_s) -> void:
	m.ui.descCons = null
	m.ui.desc = null
	refresh_desc()

func slot_click(s) -> void:
	if s.cons_id != null: cons_click(s.cons_id)
	elif s.tool_id != null and s.active: tool_click(s.tool_id)

# 도구 자리 바꾸기: 끌어 다른 칸(도구·소모품·빈 칸)에 놓아요(JS bindReorder)
func slot_drop(from: int, to: int) -> void:
	var run = m.run
	if run == null or from == to: return
	if J.t(m.core.moveTool(run, from, to).get("ok")): m.after_action()

func _axis_name(t) -> String:   # 화면에 '축'을 쓰지 않는다
	if t.get("kind") == "consumable": return "한 번 쓰는 물건"
	var A = m.core.TEXT.axisName
	return String(A.get(String(J.or2(t.get("axis"), "")), A.get("", "")))

func _mimic_line(id) -> String:
	if id != "mimic" or m.run == null: return ""
	var mt = m.core.mimicTarget(m.run)
	return "\n[color=#c9c3d6]" + _e(("지금 베끼는 도구: " + String(m.core.TOOL_BY_ID[mt].name)) if mt != null else "오른쪽 칸에 도구가 없습니다") + " · " + _e(m.core.TEXT.vaultTools.moveHint) + "[/color]"

func _cons_desc(id) -> String:
	var k = m.core.CONS_BY_ID.get(id)
	if k == null: return ""
	return _b(k.name) + " [color=#a59fb3]" + _e(m.core.TEXT.cons.kind) + " · " + str(int(m.core.consumableCount(m.run, id))) + "개[/color]\n" + _e(k.desc)

# 소모품 칸: 누르면 씀. 성냥은 켜 두고 X 칸을 고르는 상태로(다시 누르거나 오른쪽 클릭이면 그만둠)
func cons_click(id) -> void:
	var run = m.run
	var ui = m.ui
	if run == null or run.phase != "mine" or ui.get("sub") != null or run.get("d") == null: return
	var k = m.core.CONS_BY_ID.get(id)
	if k == null or not J.t(m.core.consumableCount(run, id)): return
	var md = ui.get("mode")
	if md != null and md.kind == "cuse" and md.get("id") == id:
		ui.mode = null
		m.refresh()
		return
	if not m.core.canAct(run): return
	if k.get("target") == "x":
		if not run.d.floor.cells.any(func(c): return c.cover != "open" and c.mark == 1):
			_say(m.core.TEXT.ops.noX)
			return
		ui.mode = {"kind": "cuse", "id": id}
		ui.aim = null
		m.refresh()
		return
	ui.mode = null
	m.core.useConsumable(run, id)
	m.after_action()

# 누르는 도구(보물 저울, 수맥 추): 도구 칸을 누르면 고르기 상태, 다시 누르거나 오른쪽 클릭이면 그만둠
func tool_click(id) -> void:
	var run = m.run
	var ui = m.ui
	if run == null or run.phase != "mine" or ui.get("sub") != null or run.get("d") == null: return
	var t = m.core.TOOL_BY_ID.get(id)
	if t == null or t.get("active") == null: return
	var md = ui.get("mode")
	if md != null and md.kind == "tuse" and md.get("id") == id:
		ui.mode = null
		m.refresh()
		return
	if not m.core.canAct(run): return
	if t.get("left") is Callable and t.left.call(run) <= 0:
		_say(t.active.spent)
		return
	if J.t(t.active.get("cost")) and run.d.candle < t.active.cost:
		_say(m.core.josa(t.name, "을", "를") + " 쓰려면 촛불이 " + J.str_(t.active.cost) + " 있어야 합니다.")
		return
	ui.mode = {"kind": "tuse", "id": id}
	ui.aim = null
	m.refresh()

func _mode_ok(kind: String) -> bool:
	var run = m.run
	var d = run.get("d")
	if d == null or run.phase != "mine": return false
	if kind == "probe": return int(J.or2(d.get("probes"), 0)) > 0 and d.candle >= m.core.CONFIG.probeCost and not J.t(d.get("embersOn"))
	return true

func toggle_mode(kind: String, slot) -> void:   # v2.1 두드려 보기·소모품 버튼
	var run = m.run
	var ui = m.ui
	if run == null or run.phase != "mine" or ui.get("sub") != null: return
	var md = ui.get("mode")
	if md != null and md.kind == kind and md.get("slot") == slot:
		ui.mode = null
		m.refresh()
		return
	var d = run.d
	if kind == "cons":
		var a = run.cons[slot]
		if a == null: return
		if a.id == "match":
			m.core.useCons(run, slot)
			m.after_action()
			return
		if J.t(d.get("embersOn")):
			_say(m.core.TEXT.ember.noFire)
			return
	elif not _mode_ok(kind):
		_say("불씨로는 두드려 볼 수 없습니다." if J.t(d.get("embersOn")) else "오늘은 더 두드려 볼 수 없습니다." if int(J.or2(d.get("probes"), 0)) <= 0 else "두드려 보려면 촛불이 2 있어야 합니다.")
		return
	if kind == "cons" and not d.floor.cells.any(func(c): return c.cover != "open" and c.mark == 1):
		_say(m.core.TEXT.ops.noX)
		return
	ui.mode = {"kind": kind, "slot": slot}
	ui.aim = null
	m.refresh()

func _say(text) -> void:
	var run = m.run
	run.logSeq = int(J.or2(run.get("logSeq"), 0)) + 1
	run.log.append({"text": String(text), "id": run.logSeq})
	m.refresh()

# ---------- 캐릭터 칸: 지금 캐릭터와 X·O 스킬(마우스를 올리면 설명 칸에 자세히) ----------
func _update_char(run, d) -> void:
	var core = m.core
	var chc = core.charOf(run)
	var key := String(chc.id) + "|" + (("%s/%s|%s" % [str(d.get("survey")), str(d.get("surveyMax")), str(core.igniteCost(run))]) if d != null else "")
	if key == _char_key: return
	_char_key = key
	Kit.clear(char_box)
	var x_extra := "촛불 " + (J.str_(core.igniteCost(run)) if d != null else J.str_(int(core.CONFIG.igniteCost) + int(J.or2(chc.get("igniteDelta"), 0))))
	var o_extra := ""
	if chc.id == "surveyor": o_extra = ("오늘 %s/%s번" % [J.str_(d.get("survey")), J.str_(d.get("surveyMax"))]) if d != null else ("하루 %s번" % J.str_(chc.surveyPerDay))
	elif chc.get("oSkill") == "crew": o_extra = "일당 " + (J.str_(core.crewWage(run)) if d != null else J.str_(chc.crewWage))
	elif chc.get("oSkill") == "gentle": o_extra = "촛불 " + (J.str_(core.oCost(run)) if d != null else J.str_(int(core.CONFIG.hitCost) + int(J.or2(chc.get("oExtra"), 0))))
	var plain_o: bool = chc.o.name == "캐기"   # O가 그냥 캐기면 보일 것이 없어요
	var row := Kit.hbox([], 8)
	row.position = Vector2(12, 6)
	row.size = Vector2(SIDE_W - 24, 32)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	char_box.add_child(row)
	var face := ColorRect.new()
	face.color = Color(String(J.or2(chc.get("color"), "#c4432b")))
	face.custom_minimum_size = Vector2(22, 22)
	face.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(face)
	var nm := Kit.label(String(chc.name), 15, Kit.TEXT, true)
	nm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nm.size_flags_vertical = Control.SIZE_FILL
	var tip := ("약점: " + String(chc.weak)) if J.t(chc.get("weak")) else String(J.or2(chc.get("perk"), ""))
	if tip != "":
		nm.tooltip_text = tip
		nm.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(nm)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sp)
	row.add_child(_skill_row("x", chc.x, x_extra))
	if not plain_o: row.add_child(_skill_row("o", chc.o, o_extra))

func _skill_row(k: String, sk, extra: String) -> Control:
	var h := Kit.hbox([], 5)
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	var mk := Label.new()
	mk.text = "X" if k == "x" else "O"
	mk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mk.custom_minimum_size = Vector2(18, 18)
	mk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mk.add_theme_font_size_override("font_size", 12)
	mk.add_theme_font_override("font", Kit.bold_font())
	mk.add_theme_color_override("font_color", Color("#ff8f6b") if k == "x" else Color("#7fe9ef"))
	mk.add_theme_stylebox_override("normal", _style(Color(0, 0, 0, 0), Color("#c4432b") if k == "x" else Color("#3e8a8a"), 2))
	mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(mk)
	var r := Kit.rich("[b]" + _e(sk.name) + "[/b]" + ((" [color=#a59fb3]" + _e(extra) + "[/color]") if extra != "" else ""), 0, 12)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(r)
	h.mouse_entered.connect(_set_desc.bind(_b(("X 칸" if k == "x" else "O 칸") + " · " + String(sk.name)) + "\n" + _e(sk.desc)))
	h.mouse_exited.connect(_clear_desc)
	return h

# ---------- 판 아래: 범례 줄, 주문 줄, 기록 ----------
func _update_bottom(run, d) -> void:
	var core = m.core
	var ui = m.ui
	var md = ui.get("mode")
	var lg := ""
	if md != null:   # 고르기 상태 안내
		var t := ""
		if md.kind == "probe": t = core.TEXT.ops.probe
		elif md.kind == "cuse": t = core.TEXT.cons.armed
		elif md.kind == "tuse": t = core.TOOL_BY_ID[md.id].active.aim
		else: t = core.TEXT.ops.powder
		lg = "[b][color=#ffd25a]" + _e(t) + "[/color][/b]"
	elif ui.get("judge") != null and d != null and run.phase == "mine":
		lg = "[color=#c4432b]지뢰[/color] [b][color=" + ("#e5484d" if ui.judge.get("kind") == "known" else "#ffd25a") + "]" + _e(ui.judge.text) + "[/color][/b]"
	elif d != null and J.t(d.get("embersOn")):
		lg = "[b][color=#e5484d]촛불이 꺼지고 불씨만 남았습니다. 지뢰를 터뜨리면 바로 쓰러집니다[/color][/b] [color=#34303f]|[/color] [color=#a59fb3]" + _e(core.TEXT.ember.bar) + "[/color]"
	legend_rt.text = lg
	legend.visible = lg != "" and (_scene == "" or _scene == "box")
	var o = run.get("order")
	var ol := ""
	if o != null:
		var def = core.ORDER_BY_ID[o.id]
		ol = "주문: " + String(def.text) + " (" + str(min(int(o.prog), int(def.goal))) + "/" + str(int(def.goal)) + ")" + (" 이뤘습니다" if J.t(o.get("done")) else " 못 이뤘습니다" if J.t(o.get("failed")) else "")
	order_lbl.text = ol
	var tall := ol == ""
	order_lbl.visible = not tall and (_scene == "" or _scene == "box")
	log_panel.position.y = 630 if tall else 652
	log_panel.size.y = 74 if tall else 52
	var from := int(J.or2(ui.get("logFrom"), 0))
	var L := []
	for e in run.log:
		if int(J.or2(e.get("id"), 0)) > from: L.append(e)
	var keep := 3 if tall else 2
	if L.size() > keep: L = L.slice(L.size() - keep)
	for i in log_lines.size():
		var lab: Label = log_lines[i]
		if i < L.size():
			var e = L[i]
			lab.text = String(e.text)
			var col := Kit.MUTED
			if e.get("kind") == "note": col = Color("#d8cfa8")
			elif i == L.size() - 1: col = Color("#ff9a4d") if e.get("kind") == "bad" else Kit.TEXT
			lab.add_theme_color_override("font_color", col)
		else: lab.text = ""

# ---------- 설명 칸 윗줄: 마우스를 올린 칸에서 할 일(JS hintText). 촛불 막대의 미리 보기(ui.preCost)도 여기서 ----------
func _hint_text() -> String:
	var ui = m.ui
	var run = m.run
	var core = m.core
	ui.preCost = 0
	var d = run.get("d")
	if d == null or run.phase != "mine": return ""
	var f = d.floor
	var aim_on: bool = J.t(m.settings.get("aim"))
	var md = ui.get("mode")
	var h = ui.get("hover")
	if md != null and md.kind == "cuse":
		var hc = core.cellAt(f, h.x, h.y) if h != null else null
		return _e(core.TEXT.cons.xHint if hc != null and hc.cover != "open" and hc.mark == 1 else core.TEXT.cons.cancel)
	if md != null and md.kind == "tuse": return "오른쪽 클릭이나 도구를 다시 누르면 그만둡니다"
	if md != null: return "오른쪽 클릭이나 버튼을 다시 누르면 그만둡니다"
	var ch = core.charOf(run)
	var oc := func(q): return core.oCost(run) if q.mark == 2 and not J.t(d.get("embersOn")) else core.hitCost(run)   # 갱 반장 0, 세공사 +2
	var aim_txt := func(q) -> String:
		ui.preCost = core.igniteCost(run) if q.mark == 1 else oc.call(q)
		if q.mark == 1: return "한 번 더 누르면 " + String(X_VERB.get(ch.id, "터뜨립니다")) + " · 촛불 −" + J.str_(core.igniteCost(run))
		return J.replace1(core.TEXT.ops.aimed, "{n}", J.str_(oc.call(q)))
	var aim = ui.get("aim")
	if h == null:
		var ac0 = core.cellAt(f, aim.x, aim.y) if aim != null else null
		return _e(aim_txt.call(ac0)) if ac0 != null else ""
	var c = core.cellAt(f, h.x, h.y)
	if c.cover != "open":
		var is_x: bool = c.mark == 1
		var survey: bool = c.mark == 2 and int(J.or2(d.get("survey"), 0)) > 0
		var verb: String = String(X_VERB.get(ch.id, "터뜨립니다")) if is_x else "청진하고 캡니다" if survey else String(O_VERB.get(ch.id, "캡니다")) if c.mark == 2 else "캡니다"
		var cost = core.igniteCost(run) if is_x else (core.hitCost(run) + core.CONFIG.probeCost) if survey else oc.call(c)
		if not aim_on: ui.preCost = cost
		if aim != null and aim.x == h.x and aim.y == h.y: return _e(aim_txt.call(c))
		if not aim_on: return ("누르면 " if core.cheb(d.px, d.py, h.x, h.y) == 1 else "누르면 걸어가서 ") + verb + " · 촛불 −" + J.str_(cost)
		return "누르면 옆으로 갑니다. 한 번 더 누르면 " + verb
	if h.x == d.px and h.y == d.py and core.onStair(run): return _e(core.TEXT.ops.stair)
	if J.t(c.get("scaled")) and core.numAt(f, c) > 0:
		var sS = core.scaleSplit(f, c)
		return "보물 저울: 지뢰 " + str(sS.m) + " · 보물 " + str(sS.t) + ((" · 큰 덩이 " + str(sS.k)) if J.t(sS.k) else "")
	var ci = core.chordInfo(run, h.x, h.y)   # 주변 한꺼번에 열기
	var ready: bool = ci != null and J.t(ci.ready)
	if ready and (not aim_on or (h.x == d.px and h.y == d.py)): ui.preCost = core.hitCost(run)
	if ready:
		if h.x == d.px and h.y == d.py: return _e(J.replace1(core.TEXT.chord.hint, "{n}", J.str_(core.hitCost(run))))
		if not aim_on: return "누르면 걸어가서 주변 칸을 한꺼번에 엽니다 · 촛불 −" + J.str_(core.hitCost(run))
		return "누르면 그 숫자로 걸어갑니다. 한 번 더 누르면 주변 칸을 한꺼번에 엽니다"
	var fs0 = f.get("stair")
	if fs0 != null and J.t(fs0.get("found")) and fs0.x == h.x and fs0.y == h.y and not aim_on: return "누르면 걸어가서 내려갈 층을 고릅니다"
	if h.x == d.px and h.y == d.py and ci != null and int(ci.marked) > 0: return _e(core.TEXT.chord.need)
	return "누르면 그 칸으로 걸어갑니다"

# ---------- 광맥 그림(5×5): g 보물, m 지뢰, o 보물이 나올 수 있는 칸, x 보물이 없는 칸, 숫자는 눈금 ----------
const VEIN_PAT := {
	"plain": ["..g..", "m....", "...m.", ".g...", "....m"],
	"pair": [".....", ".gg..", ".....", "...g.", "...g."],
	"border": ["ooooo", "oxxxo", "oxmxo", "oxxxo", "ogooo"],
	"lonely": [".....", ".xxx.", ".xgx.", ".xxx.", "....."],
	"rows": ["xxxxx", "oogoo", "xxxxx", "xxxxx", "ooogo"],
	"tally": ["1g...", "0xxxx", "2.g.g", "0xxxx", "1...g"],
	"minepair": [".....", ".mm..", ".....", "...m.", "...m."],
	"cols": ["xgxox", "xoxox", "xoxgx", "xgxox", "xoxgx"],
	"diag": [".....", ".g...", "..g..", "....g", "...g."],
	"trio": [".....", ".ggg.", ".....", "...g.", "..gg."],
	"band": ["m...m", ".ooo.", ".ogo.", ".ooo.", "m..m."],
}
const VEIN_COL := {".": "#3a3542", "o": "#6b5320", "g": "#5fe0e8", "m": "#c4432b", "x": "#26222e"}

static func vein_bb(rule) -> String:   # 설명 칸용(BBCode 표)
	var P = VEIN_PAT.get(rule)
	if P == null: return ""
	var h := "[font_size=9][table=5]"
	for row in P:
		for i in 5:
			var ch: String = row[i]
			var digit := ch >= "0" and ch <= "9"
			var bg: String = VEIN_COL["."] if digit else VEIN_COL.get(ch, VEIN_COL["."])
			var tx := ch if digit else ("×" if ch == "x" else " ")
			h += "[cell bg=" + bg + " padding=2,0,2,0][color=#c9c3d6] " + tx + " [/color][/cell]"
	return h + "[/table][/font_size]"

static func vein_grid(rule) -> Control:   # 갈림길 카드용(칸 그림)
	var P = VEIN_PAT.get(rule)
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 1)
	g.add_theme_constant_override("v_separation", 1)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if P == null: return g
	for row in P:
		for i in 5:
			var ch: String = row[i]
			var digit := ch >= "0" and ch <= "9"
			var c := ColorRect.new()
			c.custom_minimum_size = Vector2(12, 12)
			c.color = Color(VEIN_COL["."] if digit else VEIN_COL.get(ch, VEIN_COL["."]))
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if digit or ch == "x":
				var l := Kit.label(ch if digit else "×", 9, Color("#8a8496") if ch == "x" else Kit.SUB)
				l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				l.size = Vector2(12, 12)
				c.add_child(l)
			g.add_child(c)
	return g

# ---------- 갈림길(JS forkHtml, forkGo): 고를 때 다른 것만 보여요 ----------
func _build_fork() -> void:
	Kit.clear(fork_root)
	var run = m.run
	if m.ui.get("sub") != "fork" or run == null or run.phase != "mine" or run.get("d") == null: return
	var core = m.core
	var d = run.d
	var f = d.floor
	var opts: Array = J.or2(f.get("forkOptions"), [])
	var cost = core.descendCost(run, int(f.depth) + 1)
	fork_root.add_child(Kit.dim(Color(0.043, 0.04, 0.063, 0.6)))
	var dl := Kit.dialog("지하 %d층으로 내려갑니다" % (int(f.depth) + 1), 760, 150)
	fork_root.add_child(dl.root)
	var c: VBoxContainer = dl.content
	c.add_child(Kit.rich("[font_size=16]촛불 [b][color=#ffd25a]−" + J.str_(cost) + "[/color][/b] [color=#a59fb3](" + J.str_(d.candle) + " → " + J.str_(max(0, d.candle - cost)) + ")[/color]" + ((" " + _badge("촛불이 모자랍니다", false)) if d.candle < cost else "") + "[/font_size]", 700, 16))
	var cards := Kit.hbox([], 14)
	c.add_child(cards)
	var sel := int(J.or2(m.ui.get("sel"), 0))
	for i in opts.size():
		var o = opts[i]
		var card := PanelContainer.new()
		var cs := Kit.box(Kit.PANEL, Kit.ACC if sel == i else Kit.PANEL_LINE, 2)
		cs.set_content_margin_all(12)
		card.add_theme_stylebox_override("panel", cs)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(_on_fork_card.bind(i))   # 카드는 고르기만, 내려가기 단추로 정해요
		var v := Kit.vbox([], 4)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(v)
		if o.kind == "floor":
			var R = core.RULES[o.rule]
			var fresh: bool = not J.t(J.or2(m.settings.get("rulesSeen"), {}).get(o.rule))   # 처음 보는 광맥에만 풀이 한 줄
			v.add_child(Kit.label(String(R.name), 16, Kit.ACC, true))
			v.add_child(Kit.para(String(R.sign), 300, 14, Kit.TEXT))
			v.add_child(vein_grid(o.rule))
			v.add_child(Kit.para(String(R.help) if fresh else "", 300, 12, Kit.MUTED))
			var est = o.get("est")
			if est != null:
				var et: String = ("보물 %s · 지뢰 %s" % [J.str_(est.t), J.str_(est.m)]) if J.t(core.CONFIG.get("countsShown")) else ("보물 %s쯤 · 지뢰 %s쯤" % [J.str_(est.t), J.str_(est.m)])
				if J.t(est.get("tierUp")): et += " · 보물 등급 +1"
				if J.t(est.get("v")): et += " · 다 캐면 약 [b][color=#ffd25a]" + J.str_(est.v) + "[/color][/b]"
				v.add_child(Kit.rich(et, 300, 14))
			if J.t(o.get("bonus")): v.add_child(Kit.label(_bonus_text(o.bonus), 14, Kit.ACC, true))
			if J.t(o.get("chunk")): v.add_child(Kit.rich(_badge("큰 덩이 %s×%s" % [J.str_(d.chunkSpec.w), J.str_(d.chunkSpec.h)], true), 0, 12))
		elif o.kind == "spring":
			v.add_child(Kit.label("샘", 16, Kit.ACC, true))
			v.add_child(Kit.para("체력 +1이나 촛불 +" + J.str_(core.CONFIG.spring.candle) + " 중 하나를 고릅니다", 300, 14))
			v.add_child(Kit.label("그다음 지하 " + J.str_(o.depth) + "층(맨땅)", 12, Kit.MUTED))
		else:
			v.add_child(Kit.label("상인 방", 16, Kit.ACC, true))
			v.add_child(Kit.para("도구 3개와 한 번 쓰는 물건 1개를 금고 돈으로 삽니다", 300, 14))
			v.add_child(Kit.label("그다음 지하 " + J.str_(o.depth) + "층(맨땅)", 12, Kit.MUTED))
		cards.add_child(card)
	var fc: bool = run.get("coachStep") == "fork"   # 첫 판 강제 튜토리얼: 내려가기를 막고 더 파기를 누르게 해요(R143)
	if fc:   # 웹 #forkCoach: 곽 씨 상자. 내려가기를 누르면 다시 말해요
		var nudged: bool = J.t(m.ui.get("forkNudge"))
		m.ui.forkNudge = false
		var fp := PanelContainer.new()
		var fst := Kit.box(Color("#2a2418"), Kit.ACC, 2)
		fst.content_margin_left = 14; fst.content_margin_right = 14; fst.content_margin_top = 10; fst.content_margin_bottom = 10
		fp.add_theme_stylebox_override("panel", fst)
		fp.name = "ForkCoach"
		fp.add_child(Kit.rich("[b][color=#ffd25a]" + _e(core.TEXT.coach.who) + "[/color]  " + _e(core.TEXT.coach.forkNudge if nudged else core.TEXT.coach.fork) + "[/b]", 680, 15))
		c.add_child(fp)
	var row := Kit.hbox([], 8)
	row.alignment = BoxContainer.ALIGNMENT_END
	var stay := Kit.button("더 파기", _fork_stay)
	stay.name = "ForkStay"
	if fc: Coach.mark(stay)
	row.add_child(stay)
	var go := Kit.button("내려가기", func(): fork_go(int(J.or2(m.ui.get("sel"), 0))), true)
	go.name = "ForkGo"
	if fc: go.modulate.a = 0.35
	row.add_child(go)
	c.add_child(row)

func _fork_stay() -> void:
	m.ui.sub = null
	m.refresh()

func _set_desc(h: String) -> void:   # JS setDesc
	m.ui.desc = h
	refresh_desc()

func _clear_desc() -> void:
	m.ui.desc = null
	refresh_desc()

func _on_fork_card(e: InputEvent, i: int) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		m.ui.sel = i
		m.refresh()

func _bonus_text(b) -> String:
	var B = m.core.CONFIG.get("forkBonus", {})
	match String(b):
		"value": return "덤: 이 층 보물 값 ×" + J.str_(B.get("valueMul"))
		"candle": return "덤: 도착하면 촛불 +" + J.str_(B.get("candle"))
		"streak": return "덤: 콤보가 한 단계 오른 채로 시작합니다"
		"more": return "덤: 더 묻힌 층 · 지뢰 +" + J.str_(B.get("moreMines")) + ", 보물 +" + J.str_(B.get("moreTreasures"))
		"merchant": return "덤: 가는 길에 상인 방"
		"spring": return "덤: 가는 길에 샘"
	return ""

func fork_go(i: int) -> void:
	var run = m.run
	if run == null or run.phase != "mine": return
	if run.get("coachStep") == "fork":   # 첫 판 강제 튜토리얼: 아직 내려가지 않아요
		m.ui.forkNudge = true
		m.refresh()
		return
	var f = run.d.floor
	var opts: Array = J.or2(f.get("forkOptions"), [])
	if i < 0 or i >= opts.size(): return
	var o = opts[i]
	m.ui.sel = i
	var go := func():
		if m.run == null or m.run.phase != "mine": return
		var r = m.core.descend(m.run, i)
		if J.t(r.get("ok")):
			m.ui.sub = null
			if o.kind == "floor": _rule_seen(o.rule)
		m.after_action()
	var ck = f.get("chunk")
	if ck != null and not J.t(ck.get("done")) and int(J.or2(ck.get("dug"), 0)) > 0:
		m.ask_confirm(J.replace1(m.core.TEXT.chunk.leave, "{n}", J.str_(int(ck.total) - int(ck.dug))), "네", go, "아니요")
	else: go.call()

# 갈림길 키(창 넘기기·고르기)와 Esc(고르기 상태·갈림길 닫기). main.gd 보다 먼저 받아요
func _unhandled_input(e: InputEvent) -> void:
	if m == null or m.run == null or not (e is InputEventKey and e.pressed and not e.echo): return
	if m.confirm_state() != null or m.ui.get("look") != null: return
	var ui = m.ui
	if ui.get("sub") == "fork" and m.run.phase == "mine":
		var n: int = J.or2(m.run.d.floor.get("forkOptions"), []).size()
		match e.keycode:
			KEY_ESCAPE:
				ui.sub = null
				m.refresh()
			KEY_LEFT, KEY_A:
				ui.sel = 0
				m.refresh()
			KEY_RIGHT, KEY_D:
				ui.sel = mini(1, max(0, n - 1))
				m.refresh()
			KEY_1: fork_go(0)
			KEY_2: fork_go(1)
			KEY_ENTER, KEY_KP_ENTER: fork_go(int(J.or2(ui.get("sel"), 0)))
			_: return
		get_viewport().set_input_as_handled()
		return
	if e.keycode == KEY_ESCAPE and ui.get("mode") != null and m.run.phase == "mine":
		ui.mode = null
		m.refresh()
		get_viewport().set_input_as_handled()

# ---------- 글자 도우미 ----------
static func _e(s) -> String:   # BBCode 글자 막기
	return String(s).replace("[", "[lb]")

static func _b(s) -> String:   # 설명 칸의 굵은 글(금빛)
	return "[b][color=#ffd25a]" + _e(s) + "[/color][/b]"

static func _badge(text: String, gold: bool) -> String:
	return "[bgcolor=" + ("#3a3220" if gold else "#3a0f14") + "][font_size=12][b][color=" + ("#ffd25a" if gold else "#f1ece2") + "] " + _e(text) + " [/color][/b][/font_size][/bgcolor]"

# ---------- 도구 칸 하나(끌어 자리 바꾸기, 누르기) ----------
class Slot extends Panel:
	var hud = null
	var oi := -1
	var tool_id = null
	var cons_id = null
	var draggable := false
	var active := false
	var _press = null

	func _get_drag_data(_p: Vector2) -> Variant:
		if not draggable: return null
		var prev := ColorRect.new()
		prev.size = size
		prev.color = Color(1, 0.82, 0.35, 0.35)
		set_drag_preview(prev)
		modulate.a = 0.45
		_press = null
		return {"slotFrom": oi}

	func _can_drop_data(_p: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("slotFrom")

	func _drop_data(_p: Vector2, data: Variant) -> void:
		hud.slot_drop(int(data.slotFrom), oi)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAG_END: modulate.a = 1.0

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _press = e.position
			elif _press != null:
				var near: bool = e.position.distance_to(_press) < 6
				_press = null
				if near: hud.slot_click(self)

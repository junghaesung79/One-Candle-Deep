# 머리 줄·아래 기록·오른쪽 띠. 웹 prototype/src/ui.js 의 drawCandle, updateHUD, setDesc, goalLine, veinDiagram, hintText, renderLog,
# 도구 칸(toolBadge, bindSlotEvents, bindReorder), 행동 래퍼(askReturn, toolClick, consClick, toggleMode, forkGo)와 갈림길 창(forkHtml)을 옮긴 것.
# 자리·크기·색은 prototype/index.html 의 #hdr, #legend, #orderLine, #log, #side(#runBar … #descBox)와 픽셀 틀 CSS 그대로예요.
# 연출 시각은 웹처럼 m.ui 에 둬요(ms, Time.get_ticks_msec): slotPop(칸 들썩임 150), revealAt(처음 가진 도구 금빛 1200), streakFx(콤보 끊김 480),
# pocketPending(날아가는 돈), blinks(blink(): 촛불 칸 깜빡임 900, 주머니 테 200, 주문 줄 1200). 화면 상태가 바뀌면 m.ui.hudDirty = true 로 다시 그려요.
extends Control

const SIDE_X := 808.0
const SIDE_W := 432.0
const X_VERB := {"defuser": "해체합니다", "blaster": "크게 터뜨립니다", "carpenter": "버팀목을 댑니다", "powderman": "화약을 캐냅니다"}
const O_VERB := {"gambler": "걸고 캡니다", "jeweler": "살살 캡니다", "veiner": "이어 캡니다", "foreman": "일꾼에게 맡깁니다"}
const GOLD_POCKET := Color("#f2c14e")
const SIGN_TX := Color("#efe7d6")

var m = null
# 머리
var hdr: HBoxContainer
var floor_row: HBoxContainer
var floor_num: Label
var floor_pre: Label
var floor_post: Label
var sign_panel: PanelContainer
var sign_icon: TextureRect
var sign_name_row: HBoxContainer
var sign_text: Label
var mut_row: HBoxContainer
var stair_row: HBoxContainer
# 아래
var legend: Panel
var legend_row: HBoxContainer
var order_lbl: RichTextLabel
var log_panel: Panel
var log_lines: Array = []
# 오른쪽 띠
var run_bar: Panel
var day_row: HBoxContainer
var cal_btn: Button
var gear_btn: Button
var candle_box: Panel
var candle_art: CandleArt
var candle_main: Control
var candle_val: Label
var awake_holder: HBoxContainer
var hearts: HBoxContainer
var bar: CandleBar
var embers_row: HBoxContainer
var candle_cost: RichTextLabel
var streak_box: Panel
var streak_val: Label
var steps: HBoxContainer
var pocket_box: Panel
var pocket_note: HBoxContainer
var pocket_val: Label
var return_btn: Button
var vault_box: Panel
var vault_num: Label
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
var desc_vein: Control
var fork_root: Control
var side_rest: Array = []     # 장면이 덮을 때 숨기는 것(날짜 줄 빼고 전부)
var _slots_key := ""
var _use_key := ""
var _keep_key := ""
var _char_key := ""
var _hdr_key := ""
var _scene := ""
var _danger := false
var _streak_state := ""
var _cmain_h := 0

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

func _abs_panel(rect: Rect2, style: StyleBox = null) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", style if style != null else Kit.panel_style())
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p

func _at(parent: Control, c: Control, pos: Vector2, sz: Vector2 = Vector2.ZERO) -> Control:
	c.position = pos
	if sz != Vector2.ZERO: c.size = sz
	parent.add_child(c)
	return c

# 가로 줄(.prow): 가운데 맞춤, 간격 gap
func _prow(parent: Control, pos: Vector2, sz: Vector2, gap: int = 8) -> HBoxContainer:
	var h := Kit.hbox([], gap)
	h.position = pos
	h.size = sz
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(h)
	return h

func _lab(text: String, size: int, color: Color, bold: bool = false, font: Font = null) -> Label:
	var l := Kit.label(text, size, color, bold)
	if font != null: l.add_theme_font_override("font", font)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _rt(size: int = 14) -> RichTextLabel:
	var r := Kit.rich("", 0, size)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r

func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

func _term(c: Control, word: String) -> void:   # 웹 data-term: 마우스를 올리면 그 말 아래 풀이
	Kit.term(c, m.core, word)

func _build_header() -> void:
	hdr = Kit.hbox([], 12)
	hdr.position = Vector2(40, 8)
	hdr.size = Vector2(728, 48)
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hdr)
	floor_row = Kit.hbox([], 0)   # #floorName: '지하 <px>1</px>층'
	floor_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	floor_pre = _lab("지하 ", 22, Kit.ACC, true)
	floor_num = _lab("1", 22, Kit.ACC, false, Kit.px_font())
	floor_post = _lab("층", 22, Kit.ACC, true)
	floor_row.add_child(floor_pre)
	floor_row.add_child(floor_num)
	floor_row.add_child(floor_post)
	_term(floor_row, "지하 층")
	hdr.add_child(floor_row)
	# 표지판(#sign): 나무 판, 안쪽 한 겹, 모서리 깎기
	sign_panel = PanelContainer.new()
	var ss := Kit.pix(Color("#2a2018"), Kit.STONE, 2, [["tl", 4, Color(1, 0.957, 0.863, 0.05)], ["ring", 2, Color("#5a3d28")]])
	ss.content_margin_left = 12; ss.content_margin_right = 12; ss.content_margin_top = 5; ss.content_margin_bottom = 5
	sign_panel.add_theme_stylebox_override("panel", ss)
	sign_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sign_panel.custom_minimum_size = Vector2(0, 44)
	sign_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sign_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	sign_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sign_panel.gui_input.connect(_on_sign_input)
	_term(sign_panel, "광맥")
	sign_panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sh := Kit.hbox([], 8)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_icon = Kit.icon("rules.plain", 32)
	sh.add_child(sign_icon)
	var sv := Kit.vbox([], 1)
	sv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sign_name_row = Kit.hbox([], 6)
	sign_name_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign_text = _lab("", 14, SIGN_TX)
	sign_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	sign_text.clip_text = true
	sign_text.custom_minimum_size.x = 60
	sign_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.add_child(sign_name_row)
	sv.add_child(sign_text)
	sh.add_child(sv)
	sign_panel.add_child(sh)
	hdr.add_child(sign_panel)
	var right := Kit.hbox([], 8)   # #hdrRight: 폭 250, 오른쪽 맞춤
	right.custom_minimum_size = Vector2(250, 48)
	right.alignment = BoxContainer.ALIGNMENT_END
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mut_row = Kit.hbox([], 0)
	mut_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mut_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	stair_row = Kit.hbox([], 0)
	stair_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stair_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(mut_row)
	right.add_child(stair_row)
	hdr.add_child(right)

func _build_bottom() -> void:
	legend = _abs_panel(Rect2(40, 600, 728, 26))
	add_child(legend)
	legend_row = _prow(legend, Vector2(12, 0), Vector2(704, 26), 10)
	order_lbl = _rt(12)   # #orderLine: 12 px, 판 아래 한 줄
	order_lbl.add_theme_color_override("default_color", Kit.SUB)
	order_lbl.position = Vector2(50, 630)
	order_lbl.size = Vector2(708, 20)
	order_lbl.fit_content = false
	order_lbl.clip_contents = true
	order_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(order_lbl)
	log_panel = _abs_panel(Rect2(40, 652, 728, 52))
	add_child(log_panel)
	for i in 3:   # #log: 14 px, 줄 높이 22
		var l := Kit.label("", 14, Kit.MUTED)
		l.position = Vector2(12, 5 + i * 22)
		l.size = Vector2(704, 22)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		log_panel.add_child(l)
		log_lines.append(l)

func _icon_btn(name: String, tip: String, f: Callable) -> Button:   # .ibtn: 36×36, 그림 32
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	Kit.style_button(b, "icon")
	for st in ["normal", "hover", "pressed", "disabled"]:
		b.get_theme_stylebox(st).set_content_margin_all(2)
	var ic := Kit.icon(name, 32)
	ic.position = Vector2(2, 2)
	b.add_child(ic)
	b.tooltip_text = ""
	Kit.tip(b, "", tip)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(f)
	return b

func _build_side() -> void:
	# 날짜·달력·톱니 줄(#runBar)
	run_bar = _abs_panel(Rect2(SIDE_X, 12, SIDE_W, 48))
	add_child(run_bar)
	day_row = _prow(run_bar, Vector2(14, 0), Vector2(320, 48), 8)
	gear_btn = _at(run_bar, _icon_btn("ui.gear", "설정", func(): _open_look("pause")), Vector2(SIDE_W - 2 - 6 - 36, 6), Vector2(36, 36))
	cal_btn = _at(run_bar, _icon_btn("ui.cal", "달력", func(): _open_look("cal")), Vector2(SIDE_W - 2 - 6 - 36 - 8 - 36, 6), Vector2(36, 36))
	# 촛불(#candleBox)
	candle_box = _abs_panel(Rect2(SIDE_X, 72, SIDE_W, 92))
	add_child(candle_box)
	candle_art = CandleArt.new()
	candle_art.hud = self
	_at(candle_box, candle_art, Vector2(14, 22), Vector2(48, 48))
	candle_main = Control.new()
	candle_main.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(candle_box, candle_main, Vector2(72, 10), Vector2(346, 72))
	var prow := _prow(candle_main, Vector2(0, 0), Vector2(346, 32), 8)
	var clbl := _lab("촛불", 14, Kit.TEXT, true)
	Kit.dot_under(clbl)
	_term(clbl, "촛불")
	prow.add_child(clbl)
	candle_val = _lab("0", 24, Kit.ACC, false, Kit.px_font())
	prow.add_child(candle_val)
	awake_holder = Kit.hbox([], 0)
	awake_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	awake_holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow.add_child(awake_holder)
	prow.add_child(_spacer())
	hearts = Kit.hbox([], 2)
	hearts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_term(hearts, "체력")
	prow.add_child(hearts)
	bar = CandleBar.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_at(candle_main, bar, Vector2(0, 38), Vector2(346, 12))
	embers_row = _prow(candle_main, Vector2(0, 34), Vector2(346, 16), 3)
	candle_cost = _rt(12)
	candle_cost.add_theme_color_override("default_color", Kit.MUTED)
	_at(candle_main, candle_cost, Vector2(0, 55))
	# 콤보(#streakBox)
	streak_box = _abs_panel(Rect2(SIDE_X, 168, SIDE_W, 52))
	add_child(streak_box)
	var srow := _prow(streak_box, Vector2(14, 7), Vector2(404, 22), 8)
	var cic := Kit.icon("ui.combo", 16)
	var cwrap := CenterContainer.new()
	cwrap.custom_minimum_size = Vector2(20, 20)
	cwrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cwrap.add_child(cic)
	srow.add_child(cwrap)
	var slbl := _lab("콤보", 14, Kit.TEXT, true)
	Kit.dot_under(slbl)
	_term(slbl, "콤보")
	srow.add_child(slbl)
	srow.add_child(_spacer())
	streak_val = _lab("×1", 16, Kit.TEXT, false, Kit.px_font())
	srow.add_child(streak_val)
	steps = _prow(streak_box, Vector2(14, 33), Vector2(404, 12), 3)
	# 오늘 주머니(#pocketBox): 가죽 띠 한 겹
	pocket_box = _abs_panel(Rect2(SIDE_X, 232, SIDE_W, 92), _pocket_style(Kit.STONE))
	add_child(pocket_box)
	var prow2 := _prow(pocket_box, Vector2(14, 10), Vector2(404, 24), 8)
	prow2.add_child(Kit.icon("pouch", 16))
	var plbl := _lab("오늘 주머니", 14, Kit.TEXT, true)
	Kit.dot_under(plbl)
	_term(plbl, "오늘 주머니")
	prow2.add_child(plbl)
	pocket_note = Kit.hbox([], 0)
	pocket_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pocket_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	prow2.add_child(pocket_note)
	prow2.add_child(_spacer())
	pocket_val = _lab("0", 24, GOLD_POCKET, false, Kit.px_font())
	prow2.add_child(pocket_val)
	return_btn = Kit.button("올라가기", func(): ask_return())
	_at(pocket_box, return_btn, Vector2(14, 42), Vector2(404, 38))
	# 금고 + 다음 도장(#vaultBox)
	vault_box = _abs_panel(Rect2(SIDE_X, 328, SIDE_W, 44))
	add_child(vault_box)
	var vrow := _prow(vault_box, Vector2(14, 10), Vector2(404, 22), 8)
	vrow.add_child(Kit.icon("coins", 16))
	var vtxt := Kit.hbox([], 0)
	vtxt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vtxt.add_child(_lab("금고 ", 14, Kit.TEXT))
	vault_num = _lab("0", 16, Kit.TEXT, true, Kit.px_font())
	vtxt.add_child(vault_num)
	_term(vtxt, "금고")
	vrow.add_child(vtxt)
	vrow.add_child(_spacer())
	goal_rt = _rt(12)
	goal_rt.fit_content = true
	goal_rt.mouse_filter = Control.MOUSE_FILTER_PASS
	vrow.add_child(goal_rt)
	# 도구(#toolsBox)
	tools_box = _abs_panel(Rect2(SIDE_X, 384, SIDE_W, 92))
	add_child(tools_box)
	var trow := _prow(tools_box, Vector2(14, 8), Vector2(404, 22), 8)
	own_lbl = _lab("가진 도구", 12, Kit.MUTED, true)
	Kit.dot_under(own_lbl)
	_term(own_lbl, "가진 도구")
	trow.add_child(own_lbl)
	trow.add_child(_spacer())
	keep_row = Kit.hbox([], 4)
	keep_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	keep_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(keep_row)
	slots = _prow(tools_box, Vector2(14, 34), Vector2(404, 48), 4)
	slots.mouse_filter = Control.MOUSE_FILTER_PASS
	use_wrap = Control.new()
	use_wrap.position = Vector2(14, 88)
	use_wrap.size = Vector2(404, 58)
	use_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tools_box.add_child(use_wrap)
	var ulbl := _at(use_wrap, _lab("버튼으로 쓰는 것", 12, Kit.MUTED, true), Vector2(0, 0))
	_term(ulbl, "버튼으로 쓰는 것")
	use_slots = Kit.hbox([], 6)
	use_slots.position = Vector2(0, 18)
	use_wrap.add_child(use_slots)
	# 캐릭터(#charBox)
	char_box = _abs_panel(Rect2(SIDE_X, 480, SIDE_W, 46))
	add_child(char_box)
	# 설명 칸(#descBox): 읽는 칸은 한 단 낮게(파인 홈)
	desc_box = _abs_panel(Rect2(SIDE_X, 538, SIDE_W, 166), Kit.pix(Color("#17151d"), Color("#2a2633"), 2, [["tl", 2, Color(0, 0, 0, 0.35)]]))
	desc_box.clip_contents = true
	add_child(desc_box)
	hint_rt = Kit.rich("", SIDE_W - 28, 12)
	hint_rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_rt.position = Vector2(14, 10)
	Kit.line_h(hint_rt, 12, 20)
	hint_rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_box.add_child(hint_rt)
	hint_line = ColorRect.new(); hint_line.color = Color("#2a2633"); hint_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_box.add_child(hint_line)
	desc_rt = Kit.rich("", SIDE_W - 28, 12)
	desc_rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_rt.add_theme_color_override("default_color", Kit.SUB)
	Kit.line_h(desc_rt, 12, 20)
	desc_rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_box.add_child(desc_rt)
	desc_vein = Control.new()
	desc_vein.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_box.add_child(desc_vein)
	side_rest = [candle_box, streak_box, pocket_box, vault_box, tools_box, char_box, desc_box, hdr, legend, order_lbl, log_panel]

func _pocket_style(line: Color) -> StyleBox:   # #pocketBox: 먹선, 가죽 띠(#2e2416) 위로 빛과 그늘
	return Kit.pix(Kit.PANEL, line, 2, [["ring", 2, Color("#2e2416")], ["br", 2, Kit.BEVEL_LO], ["tl", 2, Kit.BEVEL_HI]])

# 첫 계약 화면 둘러보기·처음 만나는 장면이 밝힐 자리(웹 요소 id → 화면 좌표, coach.gd)
func coach_rect(id: String) -> Rect2:
	var c: Control = null
	match id:
		"candleBox": c = candle_box
		"sign": c = sign_panel
		"stairSt": c = stair_row
		"streakBox": c = streak_box
		"pocketBox": c = pocket_box
		"vaultBox": c = vault_box
		"toolsBox": c = tools_box
		"charBox": c = char_box
		"descBox": c = desc_box
		"runBar": c = run_bar
	if c == null or not c.is_visible_in_tree(): return Rect2(40, 60, 728, 536)
	return c.get_global_rect()

func _layout_side(use_row: bool, sl_w: int) -> void:   # 도구 칸 높이 = 칸 크기 + 44. v2.1 버튼 줄이 있으면 더 길어져요
	var th := 44 + sl_w + (66 if use_row else 0)
	tools_box.size.y = th
	char_box.position.y = 384 + th + 4
	desc_box.position.y = char_box.position.y + 46 + 4 + 8
	use_wrap.position.y = 2 + 6 + 22 + 4 + sl_w + 6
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
	m.ui.hudDirty = false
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
	_drain_fx()   # run.fx 를 비우고 사건마다 한 번씩 coach → fx 로 넘겨요(JS drainFx)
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
		if g != null: dh += _b("오늘 갱 상태") + " " + _e(g.name) + " · " + _e(g.desc) + "\n"
		var d = run.get("d")
		if d != null and J.or2(d.get("mutations"), []).size() > 0:
			var ms := []
			for mu in d.mutations:
				var M = m.core.MUTATIONS[mu]
				ms.append("[color=#e5484d]오늘 변덕: " + _e(M.name) + "[/color] · " + _e(M.today))
			dh += "\n".join(ms) + "\n"
	# #hint: 굵은 흰 글, 최소 20, 아래 6 + 가는 줄 + 6. 비어도 자리는 그대로(설명이 흔들리지 않게)
	hint_rt.text = "[b]" + hint + "[/b]" if hint != "" else ""
	var hh: float = maxf(20.0, hint_rt.get_content_height() if hint != "" else 0.0)
	hint_line.color = Color("#2a2633") if hint != "" else Color(0, 0, 0, 0)
	hint_line.position = Vector2(14, 10 + hh + 6)
	hint_line.size = Vector2(SIDE_W - 28, 1)
	desc_rt.position = Vector2(14, 10 + hh + 6 + 1 + 6)
	# 광맥 그림 표시({vein:rule})는 글 아래 칸 그림으로
	var text := String(dh)
	var vein := ""
	var at := text.find("{vein:")
	if at >= 0:
		var end := text.find("}", at)
		vein = text.substr(at + 6, end - at - 6)
		text = text.substr(0, at).strip_edges(false, true)
	desc_rt.text = text
	Kit.clear(desc_vein)
	if vein != "":
		desc_vein.position = Vector2(14, desc_rt.position.y + desc_rt.get_content_height() + 6)
		desc_vein.add_child(vein_grid(vein))
	var d2 = run.get("d")
	if d2 != null: _update_bar(d2)

func set_scene(name: String) -> void:   # 장면이 덮을 때: 판 안 장면이면 날짜 줄만 장면 위에 남기고 나머지는 숨겨요(웹 #stage.page/barUp)
	_scene = name
	var page: bool = name in ["gift", "settle", "payment", "shop", "deed_late"]
	var full_hide: bool = name in ["title", "opening", "setup", "final"]
	var show: bool = name == "" or name == "box"
	for c in side_rest: c.visible = show
	legend.visible = show and legend_row.get_child_count() > 0
	order_lbl.visible = show and order_lbl.text != ""
	run_bar.visible = not (full_hide or m.run == null)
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

# 연출 시각에 맞춰 매 틀 고치는 것: 촛불 그림, 막대, 주머니(날아가는 돈), 콤보 끊김, 깜빡임
func _process(_dt: float) -> void:
	if m == null or m.run == null: return
	var ui = m.ui
	var now := Time.get_ticks_msec()
	if J.t(ui.get("hudDirty")): refresh()
	var j = ui.get("judge")   # 지뢰 판정 한 줄은 4초 뒤 사라져요
	if j != null and now > int(j.until):
		ui.judge = null
		_update_bottom(m.run, m.run.get("d"))
	var d = m.run.get("d")
	var in_mine: bool = d != null and (m.run.phase == "mine" or m.run.phase == "room")
	if in_mine:
		var ps := Kit.fmt(maxi(0, J.round_(float(d.pocket) - float(J.or2(ui.get("pocketPending"), 0)))))
		if pocket_val.text != ps: pocket_val.text = ps
	_streak_fx(now)
	_blinks(now)

# 깜빡임(웹 blinkEl): m.ui.blinks[id] = {cls, until, t0}. 연출 층(fx.blink)이 걸고, 띠가 매 틀 그려요
func blink(id: String, cls: String, ms: int) -> void:
	if m.ui.get("blinks") == null: m.ui.blinks = {}
	m.ui.blinks[id] = {"cls": cls, "t0": Time.get_ticks_msec(), "until": Time.get_ticks_msec() + ms}

const BLINK_MS := {"flick": 900, "blink": 200, "acc": 1200, "flash": 300}

func _blink_on(key: String, now: int):   # key "id.cls" → 진행(0~1) 또는 null
	var B = m.ui.get("blinks")
	var id := key.get_slice(".", 0)
	var cls := key.get_slice(".", 1)
	if B == null or not B.has(id): return null
	var b = B[id]
	if String(b.get("cls", "")) != cls or now >= int(b.until): return null
	var t0: int = int(b.get("t0", int(b.until) - int(BLINK_MS.get(cls, 300))))
	return clampf(float(now - t0) / float(maxi(1, int(b.until) - t0)), 0.0, 1.0)

# 연출 층이 날아가는 돈이 닿거나 깜빡임을 걸 때 바로 불러요: 주머니 숫자, 깜빡임, 콤보
func refresh_pocket() -> void:
	if m == null or m.run == null: return
	var d = m.run.get("d")
	if d != null and (m.run.phase == "mine" or m.run.phase == "room"):
		pocket_val.text = Kit.fmt(maxi(0, J.round_(float(d.pocket) - float(J.or2(m.ui.get("pocketPending"), 0)))))
	var now := Time.get_ticks_msec()
	_streak_fx(now)
	_blinks(now)

func _blinks(now: int) -> void:
	var f = _blink_on("candleBox.flick", now)   # @keyframes flick: 밝기 1 → 1.9 → 0.7 → 1.6 → 1
	var k := 1.0
	if f != null:
		var KF := [[0.0, 1.0], [0.15, 1.9], [0.3, 0.7], [0.45, 1.6], [1.0, 1.0]]
		for i in KF.size() - 1:
			if f >= KF[i][0] and f <= KF[i + 1][0]:
				var t: float = (f - KF[i][0]) / (KF[i + 1][0] - KF[i][0])
				t = 1.0 - (1.0 - t) * (1.0 - t)   # ease-out
				k = lerpf(KF[i][1], KF[i + 1][1], t)
				break
	candle_box.modulate = Color(k, k, k, 1)
	var pb: bool = _blink_on("pocketBox.blink", now) != null
	var line := Kit.ACC if pb else (Color("#c4432b") if _danger else Kit.STONE)
	var ps = pocket_box.get_theme_stylebox("panel")
	if ps.border_color != line:
		ps.border_color = line
		ps.emit_changed()
	var oa: bool = _blink_on("orderLine.acc", now) != null
	order_lbl.add_theme_color_override("default_color", Kit.ACC if oa else Kit.SUB)
	var lf: bool = _blink_on("legend.flash", now) != null
	var ls = legend.get_theme_stylebox("panel")
	var lc := Kit.ACC if lf else Kit.STONE
	if ls is Kit.PixBox and ls.border_color != lc:
		ls.border_color = lc
		ls.emit_changed()

# ---------- 규칙이 남긴 일(run.fx) 비우기(JS drainFx). 사건 처리는 fx.gd 가 하고, 연출 층이 없을 때만 여기서 ----------
func _drain_fx() -> void:
	var run = m.run
	var list = run.get("fx")
	if not (list is Array) or list.size() == 0: return
	run.fx = []
	if run.get("d") == null: return
	if m.fx != null and m.fx.has_method("push"):   # 길은 하나: coach.on_fx(처음 만나는 장면) → fx.push(연출·판정 줄·요약 기록 줄)
		for e in list:
			if m.coach != null and m.coach.has_method("on_fx"): m.coach.on_fx(e)
			else: m.fx.push(e)
		return
	# 연출 층이 없을 때만: 웹 drainFx 가운데 연출 빼고 남는 것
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
			m.ui.slotPop = J.or2(m.ui.get("slotPop"), {})
			m.ui.slotPop[pr.get("id")] = Time.get_ticks_msec()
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

func _rule_seen(r) -> void:
	Meta.ruleSeen(m, r)

# 처음 가진 도구는 이름이 열려요(JS reveal): 도감에 적고 설명 칸에 이름을 띄우고, 칸이 1.2초 금빛으로 번져요(ui.revealAt)
func _reveal(ids: Array) -> void:
	var nw: Array = Meta.codexMark(m, ids)
	if nw == null or nw.size() == 0: return
	var now := Time.get_ticks_msec()
	if m.ui.get("revealAt") == null: m.ui.revealAt = {}
	for id in nw: m.ui.revealAt[id] = now
	var run = m.run
	if run.get("newSeen") == null: run.newSeen = []
	run.newSeen.append_array(nw)
	var last = nw[nw.size() - 1]
	var t = m.core.TOOL_BY_ID.get(last)
	if t == null: t = m.core.KEEP_BY_ID.get(last)
	if t == null: return
	m.ui.desc = "[color=#ffd25a]" + _e(m.core.TEXT.revealed) + "[/color] " + _b(t.name) + "\n" + _e(t.desc)
	m.ui.shopNote = {"h": m.ui.desc, "at": now}

# ---------- 머리 ----------
func _update_header(run, d) -> void:
	var core = m.core
	var f = d.get("floor") if d != null else null
	var muts: Array = J.or2(d.get("mutations"), []) if d != null else []
	var key := var_to_str([f.depth if f != null else null, f.rule if f != null else null, f.get("chunk") if f != null else null,
		core.remaining(f) if f != null and J.t(core.CONFIG.get("countsShown")) else null, f.get("box") if f != null else null,
		f.get("stair") if f != null else null, muts])
	if key == _hdr_key: return
	_hdr_key = key
	Kit.clear(sign_name_row)
	Kit.clear(stair_row)
	Kit.clear(mut_row)
	if f != null:
		floor_pre.text = "지하 "
		floor_num.text = str(int(f.depth))
		floor_post.text = "층"
		var R = core.RULES[f.rule]
		sign_icon.texture = Spr.tex("rules." + String(f.rule))
		var nm := _lab(String(R.name), 15, Kit.ACC, true)
		sign_name_row.add_child(nm)
		var ck = f.get("chunk")
		if ck != null and not J.t(ck.get("done")): sign_name_row.add_child(Kit.badge("큰 덩이" if J.t(core.CONFIG.features.get("chunkShown")) else "이 층 어딘가에 큰 덩이가 있습니다", true))
		if ck != null and J.t(ck.get("done")): sign_name_row.add_child(Kit.badge("큰 덩이를 캤습니다", true))
		sign_text.text = String(R.sign)
		# 남은 보물·지뢰, 연장함, 계단(웹 #stairSt)
		if J.t(core.CONFIG.get("countsShown")):
			var rem = core.remaining(f)
			var g := Kit.hbox([], 2)
			g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			g.add_child(Kit.icon("ui.treasure" if Spr.has("ui.treasure") else "gem", 16 if Spr.has("ui.treasure") else 24))
			g.add_child(_lab(str(int(rem.t)), 14, Kit.TEXT, true, Kit.px_font()))
			var sp := Control.new(); sp.custom_minimum_size.x = 8; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
			g.add_child(sp)
			g.add_child(Kit.icon("mine", 24))
			g.add_child(_lab(str(int(rem.m)), 14, Kit.TEXT, true, Kit.px_font()))
			_term(g, "남은 보물·지뢰")
			stair_row.add_child(g)
			stair_row.add_child(_gap_x(10))
		var bx = f.get("box")
		if bx != null and bx.get("state") == "buried":   # 이 층에 옛 연장함이 묻혀 있어요(어느 칸인지는 안 보여요)
			var bg := Kit.hbox([Kit.icon("icons.box", 16), _lab("연장함", 12, Kit.ACC)], 4)
			bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			_term(bg, "옛 연장함")
			stair_row.add_child(bg)
			stair_row.add_child(_gap_x(10))
		if not J.t(core.CONFIG.get("stairShown")):
			var st = f.get("stair")
			var found: bool = st != null and J.t(st.get("found"))
			stair_row.add_child(Kit.icon("icons.stairs" if found else "icons.stairsDim", 32))
			stair_row.add_child(_lab(" 계단을 찾았습니다" if found else " 계단을 아직 못 찾았습니다", 12, Color("#c9b49c") if found else Kit.MUTED))
	else:
		floor_pre.text = "지상"
		floor_num.text = ""
		floor_post.text = ""
		sign_text.text = ""
	sign_panel.modulate.a = 1.0 if f != null else 0.0
	sign_panel.mouse_filter = Control.MOUSE_FILTER_STOP if f != null else Control.MOUSE_FILTER_IGNORE
	for mu in muts:
		var ic := Kit.icon("muts." + String(mu), 32)
		Kit.tip(ic, "", String(core.MUTATIONS[mu].name) + ": " + String(core.MUTATIONS[mu].today))
		mut_row.add_child(ic)

func _gap_x(w: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = w
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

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
	Kit.clear(day_row)
	var dr := Kit.hbox([], 0)   # #runDay: '<px>n</px>일째 <muted>/ 15</muted>'
	dr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dr.add_child(_lab(str(int(run.day)), 16, Kit.ACC, false, Kit.px_font()))
	dr.add_child(_lab("일째 ", 15, Kit.TEXT, true))
	dr.add_child(_lab(("· " + String(core.TEXT.endless.tag)) if J.t(run.get("endless")) else ("/ " + str(core.CONFIG.days)), 15, Kit.MUTED))
	day_row.add_child(dr)
	if J.t(run.get("endless")):
		var g = core.goalInfo(run)
		if g != null: day_row.add_child(_lab("도장까지 %d일" % int(g.daysLeft), 12, Kit.MUTED))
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
	Kit.clear(awake_holder)
	Kit.clear(embers_row)
	if d == null:
		candle_val.text = "0"
		_fill_hearts(0, 0)
		bar.visible = false
		candle_cost.text = ""
		return
	candle_val.text = "0" if J.t(d.get("embersOn")) else str(int(d.candle))
	candle_val.add_theme_color_override("font_color", Color("#ff9a4d") if d.candle <= CONFIG.lowLight else Kit.ACC)
	var cost := ""
	var embers_on: bool = J.t(d.get("embersOn"))
	if embers_on:
		bar.visible = false
		var tot: int = int(CONFIG.embers) + (2 if core.gang(run, "ember") else 0)
		for i in tot: embers_row.add_child(Kit.icon("emberOn" if i < int(d.embers) else "emberOff", 16))
		var el := _lab(" 불씨 %d · %s" % [int(d.embers), String(core.TEXT.ember.bar)], 12, Kit.TEXT)
		embers_row.add_child(el)
		cost = "캐기와 이동만 할 수 있습니다"
	else:
		bar.visible = true
		if J.t(d.get("embersGiven")): cost = ("[color=#ffd25a]남은 불씨 %d[/color]" % int(d.embers)) if d.embers > 0 else "[color=#e5484d]불씨가 없습니다[/color]"
	embers_row.visible = embers_on
	candle_cost.text = cost
	# #candleMain 은 칸 안에서 위아래 가운데(줄 수가 바뀌면 자리도 웹처럼 같이 움직여요)
	var h := 32 + (20 if embers_on else 23) + (15 if cost != "" else 0)
	candle_main.position.y = 10 + roundf((72 - h) / 2.0)
	embers_row.position.y = 34
	bar.position.y = 38
	candle_cost.position.y = 32 + (20 if embers_on else 23)
	_update_bar(d)
	var f = d.get("floor")
	if f != null and J.t(f.get("awake")) and not (f.get("chunk") != null and J.t(f.chunk.get("done"))):
		awake_holder.add_child(_gap_x(8))
		awake_holder.add_child(Kit.badge("지반 흔들림", false))
	_fill_hearts(int(d.hp), int(d.hpMax))

func _update_bar(d) -> void:
	var CONFIG = m.core.CONFIG
	var cmax: float = max(float(d.candleMax), float(d.candle), 1.0)
	var pc: float = min(float(J.or2(m.ui.get("preCost"), 0)), float(d.candle))   # 누르면 탈 촛불을 막대 끝에 미리 보여 줘요
	if J.t(d.get("embersOn")): pc = 0
	bar.set_values(float(d.candle) / cmax, (float(d.candle) - pc) / cmax if pc > 0 else -1.0, pc / cmax, float(CONFIG.lowLight) / cmax if J.t(CONFIG.features.get("lowLight")) else -1.0)

func _fill_hearts(hp: int, hp_max: int) -> void:
	var key := "%d/%d" % [hp, hp_max]
	if hearts.get_meta("k", "") == key: return
	hearts.set_meta("k", key)
	Kit.clear(hearts)
	for k in hp_max: hearts.add_child(Kit.icon("heart" if k < hp else "heartE", 32))

# ---------- 콤보 ----------
func _update_streak(run, d) -> void:
	Kit.clear(steps)
	_streak_state = ""
	if d == null:
		streak_val.text = "×1"
		return
	var cap: int = int(m.core.streakCapIdx(run))
	var n: int = max(cap, 1)
	var sw: int = floori(110.0 / n)
	for j in n:   # 켜진 칸 수 = 단계(0단계면 다 꺼짐), 칸 수 = 상한
		var on: bool = j < int(d.streak)
		var b := Panel.new()
		b.custom_minimum_size = Vector2(sw + 4, 12)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_theme_stylebox_override("panel", Kit.pix(Color("#ffb347") if on else Color("#17141d"), Kit.STONE, 2, [], 0))
		if on:   # 켜진 칸: 위쪽 2 px 밝게
			var hl := ColorRect.new()
			hl.color = Color("#ffe0a0")
			hl.position = Vector2(2, 2)
			hl.size = Vector2(sw, 2)
			hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(hl)
		steps.add_child(b)
	_streak_fx(Time.get_ticks_msec())

# 콤보 값과 테두리. 끊기는 순간(ui.streakFx.kind == "break") 0.48초 동안 '×a → ×b'와 흐린 테
func _streak_fx(now: int) -> void:
	var run = m.run
	var d = run.get("d")
	if d == null: return
	var cap: int = int(m.core.streakCapIdx(run))
	var mul: float = float(m.core.streakMult(run))
	var fxs = m.ui.get("streakFx")
	var broke: bool = fxs != null and fxs.get("kind") == "break" and now < int(fxs.t0) + 480 and now >= int(fxs.t0)
	var at_max: bool = int(d.streak) >= cap and cap > 0
	var txt := (mult_txt(float(m.core.CONFIG.streakLadder[int(fxs.from)])) + " → " + mult_txt(mul)) if broke else mult_txt(mul)
	var line := Kit.ACC if at_max else (Kit.MUTED if broke else Kit.STONE)   # 웹은 .max 가 .broke 보다 뒤라 금빛이 이겨요
	var state := txt + "|" + line.to_html()
	if state == _streak_state: return
	_streak_state = state
	streak_val.text = txt
	streak_box.add_theme_stylebox_override("panel", Kit.panel_style(Kit.PANEL, line))

static func mult_txt(x: float) -> String:   # 콤보 한 단계 +0.25 라 소수 둘째 자리까지
	return "×" + J.str_(J.round_(x * 100) / 100.0)

# ---------- 오늘 주머니·금고 ----------
func _update_pocket(run, d, in_mine: bool) -> void:
	var pocket_show: int = maxi(0, J.round_(float(d.pocket) - float(J.or2(m.ui.get("pocketPending"), 0)))) if d != null and in_mine else 0   # 밤에는 이미 금고로 들어갔어요
	pocket_val.text = Kit.fmt(pocket_show)
	var danger: bool = d != null and in_mine and ((int(d.hp) == 1 and not (J.t(run.get("tutorial")) and run.day == 1)) or J.t(d.get("embersOn")))   # R38
	if danger != _danger or pocket_note.get_child_count() != (1 if danger else 0):
		_danger = danger
		Kit.clear(pocket_note)
		if danger:
			var bw := Kit.hbox([_gap_x(4), Kit.badge("쓰러지면 절반을 잃습니다", false)], 0)
			pocket_note.add_child(bw)
		Kit.style_button(return_btn, "danger" if danger else "normal")   # #bReturn.hot: 붉게 켜진 단추
	return_btn.disabled = not in_mine
	vault_num.text = Kit.fmt(run.cash)
	goal_rt.text = goal_line(run)
	var loan = run.get("loan")
	var G = m.core.goalInfo(run)
	var tip := ("심 씨에게 갚을 돈(" + Kit.fmt(loan.amount) + ")을 더한 값입니다") if loan != null and G != null and J.eq(loan.get("day"), G.day) else String(m.core.TEXT.terms.get("도장", ""))
	Kit.tip(goal_rt, "도장", tip)

func goal_line(run) -> String:   # 02 6.1: "다음 도장까지 120 · 3일째"
	var G = m.core.goalInfo(run)
	if G == null: return ""
	if int(G.daysLeft) == 0:
		return ("[color=#e5484d]오늘 도장 찍는 날[/color] · [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] 모자랍니다") if G.left > 0 else "[color=#ffd25a]오늘 도장 찍는 날[/color] · 도장 값이 찼습니다"
	if G.left <= 0: return "[color=#ffd25a]도장 값이 찼습니다[/color] · %d일째" % int(G.day)
	return "다음 도장까지 [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] · %d일째" % int(G.day)

# ---------- 올라가기(확인 창) ----------
func ask_return() -> void:
	var run = m.run
	if m.ui.get("sweep") != null or run == null or J.t(m.ui.get("title")) or (run.phase != "mine" and run.phase != "room"): return
	if m.ui.get("look") != null or m.confirm_state() != null or m.ui.get("sub") != null or m.scene_name() != "": return
	var d = run.d
	var msg: String
	if J.t(d.get("embersOn")): msg = "버리는 불씨 %d · 금고로 가는 주머니 %s" % [int(d.embers), Kit.fmt(d.pocket)]
	else: msg = J.replace1(J.replace1(m.core.TEXT.ops.returnAsk, "{c}", J.str_(d.candle)), "{p}", Kit.fmt(d.pocket))
	m.ask_confirm(msg, "올라가기", _do_return, "계속 파기")

func _do_return() -> void:   # 판에서 올라가면 덮인 답을 먼저 공개해요(웹 startSweep)
	var up := func():
		if m.run != null and (m.run.phase == "mine" or m.run.phase == "room"):
			m.core.returnUp(m.run)
			m.after_action()
	if m.run != null and m.run.phase == "mine" and m.board != null and m.board.has_method("start_sweep"):
		m.board.start_sweep(up)
		m.refresh()
	else: up.call()

# ---------- 도구 칸 ----------
func _update_tools(run, d, in_mine: bool) -> void:
	var core = m.core
	var CONFIG = core.CONFIG
	var cl: Array = J.or2(run.get("consumables"), [])
	var owned: Array = run.owned
	var n_sl: int = max(int(core.slotsOf(run)), owned.size() + cl.size())
	var sl_w: int = mini(48, floori((408 - 4 * (n_sl - 1)) / float(n_sl)))   # 칸이 늘면 작아져요(한 줄). 소모품은 도구 뒤 칸에
	own_lbl.text = "가진 도구 %d/%d" % [int(core.slotsUsed(run)), int(core.slotsOf(run))]
	own_lbl.get_child(0).queue_redraw()
	var md = m.ui.get("mode")
	var live: bool = in_mine and run.phase == "mine"
	if m.ui.get("toolIcon") == null: m.ui.toolIcon = {}
	if m.ui.get("slotPop") == null: m.ui.slotPop = {}
	var specs := []
	for s in n_sl:
		var id = owned[s] if s < owned.size() else null
		var ce = cl[s - owned.size()] if s >= owned.size() and s - owned.size() < cl.size() else null
		if ce != null:
			var ck = core.CONS_BY_ID.get(ce.id)
			specs.append({"kind": "cons", "id": ce.id, "n": int(ce.n), "oi": s, "icon": String(ck.icon) if ck != null else "", "on": md != null and md.kind == "cuse" and md.get("id") == ce.id})
		elif id != null:
			var t = core.TOOL_BY_ID[id]
			var tl = null
			if live and t.get("left") is Callable: tl = t.left.call(run)
			var tic = t.get("icon")
			if live and t.get("iconNow") is Callable:   # 등불이 꺼지는 순간 칸이 들썩여요
				tic = t.iconNow.call(run)
				var was = m.ui.toolIcon.get(id)
				m.ui.toolIcon[id] = tic
				if was != null and was != tic and tic != t.icon: m.ui.slotPop[id] = Time.get_ticks_msec()
			specs.append({"kind": "tool", "id": id, "oi": s, "badge": str(J.or2(core.toolBadge(run, id), "")), "act": t.get("active") != null,
				"on": t.get("active") != null and md != null and md.kind == "tuse" and md.get("id") == id, "spent": tl != null and J.eq(tl, 0),
				"copied": core.mimicTarget(run) == id and s > 0 and owned[s - 1] == "mimic", "icon": String(tic), "rar": String(t.get("rarity", "일반"))})
		else:
			specs.append({"kind": "empty", "oi": s})
	var key := var_to_str([specs, sl_w])
	if key != _slots_key:
		_slots_key = key
		Kit.clear(slots)
		for sp in specs: slots.add_child(_make_slot(sp, sl_w))
	# 유물 줄: 도구 칸 위 오른쪽 작은 그림. 마우스를 올리면 설명
	var keeps: Array = J.or2(run.get("keeps"), [])
	var kkey := ",".join(keeps)
	if kkey != _keep_key:
		_keep_key = kkey
		Kit.clear(keep_row)
		if keeps.size() > 0:
			keep_row.add_child(_lab(String(core.TEXT.keep.row), 12, Kit.MUTED, true))
			for kid in keeps: keep_row.add_child(_make_keep(kid))
	# 버튼으로 쓰는 것(v2.1만): 두드려 보기와 소모품 칸. 쓸 것이 없으면 자리만 남겨요
	var use_row: bool = int(CONFIG.shop.get("consSlots", 0)) > 0 or J.t(CONFIG.features.get("probeBase"))
	var cons_arr: Array = J.or2(run.get("cons"), [])
	var any_use: bool = (d != null and (J.t(d.get("probesMax")) or J.t(CONFIG.features.get("probeBase")))) or cons_arr.any(func(a): return a != null)
	_layout_side(use_row or any_use, sl_w)
	if use_row or any_use:
		var ukey := var_to_str([md, cons_arr, d.get("probes") if d != null else null, d.get("probesMax") if d != null else null, any_use])
		if ukey != _use_key:
			_use_key = ukey
			_build_use_slots(run, d, md, cons_arr)
		use_wrap.modulate.a = 1.0 if any_use else 0.0

func _make_slot(sp: Dictionary, w: int) -> Control:
	var s := Slot.new()
	s.hud = self
	s.oi = sp.oi
	s.kind = sp.kind
	s.w = w
	s.custom_minimum_size = Vector2(w, w)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	var ic_px := 32 if w >= 44 else 16
	match sp.kind:
		"cons":
			s.cons_id = sp.id
			s.on = sp.on
			s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		"tool":
			s.tool_id = sp.id
			s.draggable = true
			s.active = sp.act
			s.on = sp.on
			s.spent = sp.spent
			s.copied = sp.copied
			s.rar = Kit.RARITY.get(sp.rar, Kit.RARITY["일반"])
			s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if sp.act else Control.CURSOR_DRAG
	if sp.kind != "empty":
		var ic := Kit.icon("icons." + String(sp.icon), ic_px)
		ic.position = Vector2(floorf((w - ic_px) / 2.0), floorf((w - ic_px) / 2.0))
		if sp.get("spent", false): ic.modulate.a = 0.35
		s.add_child(ic)
		s.ic = ic
		var badge := str(sp.n) if sp.kind == "cons" else String(sp.badge)
		if badge != "":   # .cnt: 오른쪽 아래 숫자(먹빛 그림자)
			var bl := Kit.label(badge, 11, Kit.TEXT, true)
			bl.add_theme_font_override("font", Kit.px_font())
			bl.add_theme_color_override("font_shadow_color", Kit.INK)
			bl.add_theme_constant_override("shadow_offset_x", 1)
			bl.add_theme_constant_override("shadow_offset_y", 1)
			bl.add_theme_color_override("font_outline_color", Kit.INK)
			bl.add_theme_constant_override("outline_size", 2)
			bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			bl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			bl.position = Vector2(0, w - 12)
			bl.size = Vector2(w - 1, 13)
			bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			s.add_child(bl)
			s.cnt = bl
		s.mouse_entered.connect(slot_hover.bind(s))
		s.mouse_exited.connect(slot_leave.bind(s))
	return s

func _make_keep(kid) -> Control:   # .keep: 금빛 1 px 테, 그림 16
	var k = m.core.KEEP_BY_ID.get(kid)
	var p := KeepIcon.new()
	p.hud = self
	p.kid = kid
	p.custom_minimum_size = Vector2(20, 20)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	if k != null:
		var ic := Kit.icon("icons." + String(k.icon), 16)
		ic.position = Vector2(2, 2)
		p.add_child(ic)
		p.mouse_entered.connect(_set_desc.bind(_b(k.name) + " [color=#a59fb3]유물[/color]\n" + _e(k.desc)))
		p.mouse_exited.connect(_clear_desc)
	return p

func _build_use_slots(run, d, md, cons_arr: Array) -> void:   # v2.1: 두드려 보기·소모품 버튼(.uslot 96×40)
	var core = m.core
	var CONFIG = core.CONFIG
	Kit.clear(use_slots)
	var mk = md.kind if md != null else null
	if not (d != null and not J.t(d.get("probesMax")) and not J.t(CONFIG.features.get("probeBase"))):
		var b := _uslot("두드려 보기\n%s · −2" % (("%d/%d" % [int(d.probes), int(d.probesMax)]) if d != null else ""), "", mk == "probe", not _mode_ok("probe"))
		b.pressed.connect(func(): toggle_mode("probe", null))
		b.mouse_entered.connect(_set_desc.bind("[b][color=#ffd25a]두드려 보기[/color][/b]\n고른 칸 하나가 지뢰인지 아닌지 알려 줍니다. 촛불이 2 듭니다"))
		b.mouse_exited.connect(_clear_desc)
		use_slots.add_child(b)
	for u in int(CONFIG.shop.get("consSlots", 0)):
		var a = cons_arr[u] if u < cons_arr.size() else null
		var b2: Button
		if a != null:
			var t = core.TOOL_BY_ID[a.id]
			b2 = _uslot(String(t.short) + "\n×" + str(int(a.n)), "icons." + String(t.icon), mk == "cons" and md.get("slot") == u, false)
			b2.pressed.connect(func(): toggle_mode("cons", u))
			b2.mouse_entered.connect(_set_desc.bind(_b(t.name) + " [color=#a59fb3]" + _axis_name(t) + "[/color]\n" + _e(t.desc)))
			b2.mouse_exited.connect(_clear_desc)
		else:
			b2 = _uslot("빈 칸", "", false, true)
		use_slots.add_child(b2)

func _uslot(text: String, icon_name: String, on: bool, off: bool) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.custom_minimum_size = Vector2(96, 40)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Kit.bold_font())
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_constant_override("line_spacing", 2)
	Kit.style_button(b, "on" if on else "icon")
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s = b.get_theme_stylebox(st)
		s.content_margin_left = 8 + (20 if icon_name != "" else 0)
		s.content_margin_top = 2
		s.content_margin_bottom = 2
	b.add_theme_color_override("font_color", Color("#fff4c2") if on else Kit.TEXT)
	if off:
		b.add_theme_color_override("font_color", Color("#5d5868"))
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	else: b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if icon_name != "":
		var ic := Kit.icon(icon_name, 16)
		ic.position = Vector2(8, 12)
		b.add_child(ic)
	return b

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

# 도구 자리 바꾸기: 끌어 다른 칸(도구·소모품·빈 칸)에 놓아요(JS bindReorder). 옮긴 도구는 들썩여요(ui.slotPop)
func slot_drop(from: int, to: int) -> void:
	var run = m.run
	if run == null or from == to: return
	var id = run.owned[from] if from < run.owned.size() else null
	if J.t(m.core.moveTool(run, from, to).get("ok")):
		if id != null:
			if m.ui.get("slotPop") == null: m.ui.slotPop = {}
			m.ui.slotPop[id] = Time.get_ticks_msec()
		m.after_action()

func _axis_name(t) -> String:   # 화면에 '축'을 쓰지 않는다
	return Meta.axisName(m, t)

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
	if run == null or run.phase != "mine" or ui.get("sub") != null or ui.get("sweep") != null or run.get("d") == null: return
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
	if ui.get("slotPop") == null: ui.slotPop = {}
	ui.slotPop["c:" + String(id)] = Time.get_ticks_msec()
	m.after_action()

# 누르는 도구(보물 저울, 수맥 추): 도구 칸을 누르면 고르기 상태, 다시 누르거나 오른쪽 클릭이면 그만둠
func tool_click(id) -> void:
	var run = m.run
	var ui = m.ui
	if run == null or run.phase != "mine" or ui.get("sub") != null or ui.get("sweep") != null or run.get("d") == null: return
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
	if run == null or run.phase != "mine" or ui.get("sub") != null or ui.get("sweep") != null: return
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
	var row := _prow(char_box, Vector2(14, 8), Vector2(404, 24), 8)
	var who := Kit.hbox([Kit.icon("minerBy." + String(chc.id), 24), _lab(String(chc.name), 15, Kit.TEXT, true)], 8)
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tip := ("약점: " + String(chc.weak)) if J.t(chc.get("weak")) else String(J.or2(chc.get("perk"), ""))
	if tip != "": Kit.tip(who, "", tip)
	row.add_child(who)
	row.add_child(_spacer())
	var sk := Kit.hbox([], 14)
	sk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sk.add_child(_skill_row("x", chc.x, x_extra))
	if not plain_o: sk.add_child(_skill_row("o", chc.o, o_extra))
	row.add_child(sk)

# .skRow: X·O 표(18×18, 2 px 테) + 이름 + 흐린 덧말
func _skill_row(k: String, sk, extra: String) -> Control:
	var h := Kit.hbox([], 5)
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.add_child(mark_box(k))
	h.add_child(_lab(String(sk.name), 12, Kit.TEXT, true))
	if extra != "": h.add_child(_lab(extra, 12, Kit.MUTED))
	h.mouse_entered.connect(_set_desc.bind(_b(("X 칸" if k == "x" else "O 칸") + " · " + String(sk.name)) + "\n" + _e(sk.desc)))
	h.mouse_exited.connect(_clear_desc)
	return h

static func mark_box(k: String) -> Control:   # .mk.x / .mk.o
	var mk := Label.new()
	mk.text = "X" if k == "x" else "O"
	mk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mk.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mk.custom_minimum_size = Vector2(18, 18)
	mk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mk.add_theme_font_size_override("font_size", 12)
	mk.add_theme_font_override("font", Kit.bold_font())
	mk.add_theme_color_override("font_color", Color("#ff8f6b") if k == "x" else Color("#7fe9ef"))
	var st := Kit.pix(Color(0, 0, 0, 0), Color("#c4432b") if k == "x" else Color("#3e8a8a"), 2, [], 0)
	st.set_content_margin_all(0)
	mk.add_theme_stylebox_override("normal", st)
	mk.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return mk

# ---------- 판 아래: 범례 줄, 주문 줄, 기록 ----------
func _update_bottom(run, d) -> void:
	var core = m.core
	var ui = m.ui
	var md = ui.get("mode")
	Kit.clear(legend_row)
	if md != null:   # 고르기 상태 안내(화면 아래 한 줄)
		var t := ""
		if md.kind == "probe": t = core.TEXT.ops.probe
		elif md.kind == "cuse": t = core.TEXT.cons.armed
		elif md.kind == "tuse": t = core.TOOL_BY_ID[md.id].active.aim
		else: t = core.TEXT.ops.powder
		legend_row.add_child(_lab(t, 14, Kit.ACC, true))
	elif ui.get("judge") != null and d != null and run.phase == "mine":
		legend_row.add_child(Kit.icon("mine", 24))
		legend_row.add_child(_lab(String(ui.judge.text), 14, Kit.WARN if ui.judge.get("kind") == "known" else Kit.ACC, true))
	elif d != null and J.t(d.get("embersOn")):
		legend_row.add_child(_lab("촛불이 꺼지고 불씨만 남았습니다. 지뢰를 터뜨리면 바로 쓰러집니다", 14, Kit.WARN, true))
		legend_row.add_child(_lab("|", 14, Kit.PANEL_LINE))
		legend_row.add_child(_lab(String(core.TEXT.ember.bar), 14, Kit.MUTED))
	var has_lg := legend_row.get_child_count() > 0   # #legend:empty: 할 말이 없을 땐 빈 상자를 그리지 않아요
	legend.visible = has_lg and (_scene == "" or _scene == "box")
	var o = run.get("order")
	var ol := ""
	if o != null:
		var def = core.ORDER_BY_ID[o.id]
		ol = "주문: " + _e(def.text) + " (" + str(min(int(o.prog), int(def.goal))) + "/" + str(int(def.goal)) + ")" + (" [color=#ffd25a]이뤘습니다[/color]" if J.t(o.get("done")) else " [color=#a59fb3]못 이뤘습니다[/color]" if J.t(o.get("failed")) else "")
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
	if c == null: return ""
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

# 설명 칸(ui.desc)에 넣는 광맥 그림 표시. 설명 칸이 글 아래에 칸 그림(vein_grid)으로 그려요
static func vein_bb(rule) -> String:
	return "{vein:" + String(rule) + "}" if VEIN_PAT.has(rule) else ""

static func vein_grid(rule) -> Control:   # .vein: 12 px 칸 5×5, 간격 1, 위 6 아래 2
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
				l.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	fork_root.add_child(Kit.dim(Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.6)))
	var dl := Kit.dialog("지하 %d층으로 내려갑니다" % (int(f.depth) + 1), 760)
	fork_root.add_child(dl.root)
	var c: VBoxContainer = dl.content
	c.add_theme_constant_override("separation", 0)
	Kit.gap(c, 10)
	var cl := Kit.hbox([], 0)
	cl.add_child(_lab("촛불 ", 16, Kit.TEXT))
	cl.add_child(_lab("−" + J.str_(cost), 16, Kit.ACC, true))
	cl.add_child(_lab(" (" + J.str_(d.candle) + " → " + J.str_(max(0, d.candle - cost)) + ")", 16, Kit.MUTED))
	if d.candle < cost:
		cl.add_child(_gap_x(6))
		cl.add_child(Kit.badge("촛불이 모자랍니다", false))
	c.add_child(cl)
	Kit.gap(c, 14)
	var cards := Kit.hbox([], 14)
	c.add_child(cards)
	var sel := int(J.or2(m.ui.get("sel"), 0))
	for i in opts.size():
		cards.add_child(_fork_card(opts[i], i, sel == i, d))
	var fc: bool = run.get("coachStep") == "fork"   # 첫 판 강제 튜토리얼: 내려가기를 막고 더 파기를 누르게 해요(R143)
	if fc:   # 웹 #forkCoach: 곽 씨 상자. 내려가기를 누르면 다시 말하고 흔들려요
		var nudged: bool = J.t(m.ui.get("forkNudge"))
		m.ui.forkNudge = false
		Kit.gap(c, 14)
		var fp := PanelContainer.new()
		fp.add_theme_stylebox_override("panel", Kit.coach_style())
		fp.name = "ForkCoach"
		var fr := Kit.rich("[color=#ffd25a]" + _e(core.TEXT.coach.who) + "[/color]  " + _e(core.TEXT.coach.forkNudge if nudged else core.TEXT.coach.fork), 670, 15)
		fr.add_theme_font_override("normal_font", Kit.bold_font())
		Kit.line_h(fr, 15, 21)
		fp.add_child(fr)
		c.add_child(fp)
		if nudged: Shaker.start(fp)
	Kit.gap(c, 14)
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

# .fork.panel: 고르면 안쪽 금빛 두 줄, 올리면 조금 밝게
func _fork_card(o, i: int, on: bool, d) -> Control:
	var core = m.core
	var card := PanelContainer.new()
	var base := Kit.pix(Color("#26222e") if on else Kit.PANEL, Kit.STONE, 2, [["br", 2, Kit.BEVEL_LO], ["tl", 2, Kit.BEVEL_HI], ["ring", 2, Kit.ACC]] if on else [["tl", 4, Kit.HI4], ["ring", 2, Color("#26222e")]])
	base.set_content_margin_all(16)
	var hov: Kit.PixBox = base.copy()
	if not on: hov.bg_color = Color("#221f2a")
	card.add_theme_stylebox_override("panel", base)
	card.mouse_entered.connect(func(): card.add_theme_stylebox_override("panel", hov))
	card.mouse_exited.connect(func(): card.add_theme_stylebox_override("panel", base))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 196
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.gui_input.connect(_on_fork_card.bind(i))   # 카드는 고르기만, 내려가기 단추로 정해요
	var v := Kit.vbox([], 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(v)
	var W := 310.0
	var tx := func(s: String) -> Label:
		var l := Kit.para(s, W, 15, SIGN_TX)
		Kit.line_h(l, 15, 21)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return l
	var hp2 := func(s: String) -> Label:
		var l := Kit.para(s, W, 12, Kit.MUTED)
		Kit.line_h(l, 12, 18)
		l.custom_minimum_size.y = 36
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return l
	if o.kind == "floor":
		var R = core.RULES[o.rule]
		var fresh: bool = not J.t(J.or2(m.settings.get("rulesSeen"), {}).get(o.rule))   # 처음 보는 광맥에만 풀이 한 줄(자리는 늘 같아요)
		v.add_child(Kit.icon("rules." + String(o.rule), 48))
		Kit.gap(v, 8)
		v.add_child(_lab(String(R.name), 19, Kit.TEXT, true))
		Kit.gap(v, 4)
		v.add_child(tx.call(String(R.sign)))
		Kit.gap(v, 6)
		v.add_child(vein_grid(o.rule))
		Kit.gap(v, 10)
		v.add_child(hp2.call(String(R.help) if fresh else ""))
		var est = o.get("est")
		if est != null:
			var et: String = ("보물 %s · 지뢰 %s" % [J.str_(est.t), J.str_(est.m)]) if J.t(core.CONFIG.get("countsShown")) else ("보물 %s쯤 · 지뢰 %s쯤" % [J.str_(est.t), J.str_(est.m)])
			if J.t(est.get("tierUp")): et += " · 보물 등급 +1"
			if J.t(est.get("v")): et += " · 다 캐면 약 [b][color=#ffd25a]" + J.str_(est.v) + "[/color][/b]"
			Kit.gap(v, 6)
			var nr := Kit.rich(et, W, 15)
			nr.add_theme_color_override("default_color", Kit.SUB)
			nr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(nr)
		Kit.gap(v, 6)
		var ex := Kit.hbox([], 6)
		ex.custom_minimum_size.y = 26
		ex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if J.t(o.get("bonus")): ex.add_child(_lab(_bonus_text(o.bonus), 14, Kit.ACC, true))
		if J.t(o.get("chunk")): ex.add_child(Kit.badge("큰 덩이 %s×%s" % [J.str_(d.chunkSpec.w), J.str_(d.chunkSpec.h)], true))
		v.add_child(ex)
	elif o.kind == "spring":
		v.add_child(Kit.icon("icons.spring", 48))
		Kit.gap(v, 8)
		v.add_child(_lab("샘", 19, Kit.TEXT, true))
		Kit.gap(v, 4)
		v.add_child(tx.call("체력 +1이나 촛불 +" + J.str_(core.CONFIG.spring.candle) + " 중 하나를 고릅니다"))
		Kit.gap(v, 8)
		v.add_child(hp2.call("그다음 지하 " + J.str_(o.depth) + "층(맨땅)"))
	else:
		v.add_child(Kit.icon("icons.merchant", 48))
		Kit.gap(v, 8)
		v.add_child(_lab("상인 방", 19, Kit.TEXT, true))
		Kit.gap(v, 4)
		v.add_child(tx.call("도구 3개와 한 번 쓰는 물건 1개를 금고 돈으로 삽니다"))
		Kit.gap(v, 8)
		v.add_child(hp2.call("그다음 지하 " + J.str_(o.depth) + "층(맨땅)"))
	return card

func _fork_stay() -> void:
	m.ui.sub = null
	m.refresh()

func _set_desc(h: String) -> void:   # JS setDesc
	m.ui.desc = h
	m.ui.descAt = Time.get_ticks_msec()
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
	var leave := func():   # 촛불이 모자라면 공개 없이 안내만. 아니면 덮인 답을 공개한 뒤 내려가요(웹 startSweep)
		if m.run == null or m.run.phase != "mine": return
		if float(m.run.d.candle) < float(m.core.descendCost(m.run, o.depth)) or m.board == null or not m.board.has_method("start_sweep"):
			go.call()
			return
		m.ui.sub = null
		m.board.start_sweep(go)
		m.refresh()
	var ck = f.get("chunk")
	if ck != null and not J.t(ck.get("done")) and int(J.or2(ck.get("dug"), 0)) > 0:
		m.ask_confirm(J.replace1(m.core.TEXT.chunk.leave, "{n}", J.str_(int(ck.total) - int(ck.dug))), "네", leave, "아니요")
	else: leave.call()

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

# ---------- 촛불 그림(웹 drawCandle): 24×24 점을 2배로. 불꽃은 160 ms(어두우면 110 ms)마다 흔들리고, 꺼지면 연기 ----------
class CandleArt extends Control:
	var hud = null

	func _process(_dt: float) -> void:
		if is_visible_in_tree(): queue_redraw()

	func _px(x: int, y: int, c: String) -> void:
		draw_rect(Rect2(x * 2, y * 2, 2, 2), Color(c))

	func _draw() -> void:
		if hud == null or hud.m == null or hud.m.run == null: return
		var d = hud.m.run.get("d")
		if d == null: return
		var now := Time.get_ticks_msec()
		var ratio: float = clampf(float(d.candle) / maxf(1.0, float(d.candleMax)), 0.0, 1.0)
		for x in range(6, 18):
			_px(x, 22, "#3a3542")
			_px(x, 21, "#9aa0b0")
		var h: int = maxi(1, roundi(ratio * 14)) if d.candle > 0 else 0
		var top := 20 - h + 1
		for y in range(top, 21):
			_px(8, y, "#3a3542")
			for x in range(9, 14): _px(x, y, "#efe7d6")
			_px(14, y, "#c9c0ad")
			_px(15, y, "#3a3542")
		var wy := top - 1
		if d.candle > 0:
			_px(11, wy, "#1a120b")
			var period := 160 if ratio > 0.4 else 110
			var fr := int(floor(now / float(period))) % 3
			var small: bool = d.candle <= hud.m.core.CONFIG.lowLight
			_px(11, wy - 1, "#ffd25a")
			_px(11, wy - 2, "#fff4c2")
			if not small:
				_px(10, wy - 2, "#ffd25a")
				_px(12, wy - 2, "#ffd25a")
				_px(11, wy - 3, "#fff4c2")
				_px(11 + (-1 if fr == 1 else 1 if fr == 2 else 0), wy - 4, "#ffd25a")
		else:
			var s := int(floor(now / 300.0)) % 3
			_px(11, 19, "#e8743a")
			_px(11 + (s - 1), 17, "#5d5868")
			_px(12, 15 - s % 2, "#5d5868")

# ---------- 촛불 막대(#candleBar): 먹선 테 안 금빛 막대, 탈 촛불 미리 보기(줄무늬), 어두워지는 자리 표시. 너비는 0.12초에 걸쳐 따라가요 ----------
class CandleBar extends Control:
	var ratio := 0.0
	var shown := -1.0
	var from := 0.0
	var t0 := 0
	var pre_at := -1.0
	var pre_w := 0.0
	var low := -1.0

	func set_values(r: float, p_at: float, p_w: float, lo: float) -> void:
		if r != ratio:
			from = shown if shown >= 0 else r
			t0 = Time.get_ticks_msec()
			ratio = r
		pre_at = p_at
		pre_w = p_w
		low = lo
		queue_redraw()

	func _process(_dt: float) -> void:
		if shown != ratio: queue_redraw()

	func _draw() -> void:
		var k := clampf(float(Time.get_ticks_msec() - t0) / 120.0, 0.0, 1.0)
		shown = lerpf(from, ratio, k) if shown >= 0 else ratio
		if k >= 1.0: shown = ratio
		draw_rect(Rect2(0, 0, size.x, size.y), Color("#0b0a10"))
		draw_rect(Rect2(2, 2, size.x - 4, size.y - 4), Color("#14121a"))
		var W := size.x - 4
		var fw := floorf(W * shown)
		if fw > 0:   # 위 2 px 밝게, 아래 2 px 어둡게
			draw_rect(Rect2(2, 2, fw, 8), Color("#ffd25a"))
			draw_rect(Rect2(2, 2, fw, 2), Color("#fff4c2"))
			draw_rect(Rect2(2, 8, fw, 2), Color("#c9a227"))
		if pre_at >= 0 and pre_w > 0:   # repeating-linear-gradient(90deg, #ff9a4d 0 3px, #5a3d28 3px 5px)
			var x0 := 2 + floorf(W * pre_at)
			var x1 := minf(2 + W, x0 + maxf(1, roundf(W * pre_w)))
			var x := x0
			while x < x1:
				draw_rect(Rect2(x, 2, minf(3, x1 - x), 8), Color("#ff9a4d"))
				if x + 3 < x1: draw_rect(Rect2(x + 3, 2, minf(2, x1 - x - 3), 8), Color("#5a3d28"))
				x += 5
		if low >= 0:   # 어두워지는 자리: 위아래로 4 px 튀어나온 2 px 줄
			draw_rect(Rect2(2 + floorf(W * low), -4 + 2, 2, size.y + 4), Color("#a59fb3"))

# ---------- 도구 칸 하나(.slot): 파인 홈, 희귀도 테. 끌어 자리 바꾸기, 누르기, 들썩임(150 ms), 처음 가진 도구 금빛(1.2초) ----------
class Slot extends Control:
	var hud = null
	var oi := -1
	var kind := "empty"
	var w := 48
	var tool_id = null
	var cons_id = null
	var draggable := false
	var active := false
	var on := false
	var spent := false
	var copied := false
	var rar := Color("#7c7889")
	var ic: TextureRect = null
	var cnt: Label = null
	var _press = null
	var _hover := false
	var _drop_at := 0
	var _dragging := false
	var _off := 0.0

	func _ready() -> void:
		mouse_entered.connect(func(): _hover = true; queue_redraw())
		mouse_exited.connect(func(): _hover = false; queue_redraw())

	func _key() -> String:
		return ("c:" + String(cons_id)) if cons_id != null else String(tool_id)

	func _process(_dt: float) -> void:
		if hud == null or kind == "empty":
			if _drop_at > 0: queue_redraw()
			return
		var now := Time.get_ticks_msec()
		var ui = hud.m.ui
		var pop = J.or2(ui.get("slotPop"), {}).get(_key())
		var target := -3.0 if pop != null and now - int(pop) < 150 else 0.0   # .slot.bump: 3 px 위로(transition 0.08s)
		var step: float = 3.0 * _dt / 0.08
		var o := _off
		if _off < target: _off = minf(target, _off + step)
		elif _off > target: _off = maxf(target, _off - step)
		var rv = J.or2(ui.get("revealAt"), {}).get(tool_id) if tool_id != null else null
		var reveal: bool = rv != null and now - int(rv) < 1200
		if o != _off or reveal or _drop_at > 0 or get_meta("rv", false) != reveal:
			set_meta("rv", reveal)
			if ic != null: ic.position.y = floorf((w - ic.size.y) / 2.0) + roundf(_off)
			if cnt != null: cnt.position.y = w - 12 + roundf(_off)
			queue_redraw()

	func _draw() -> void:
		var now := Time.get_ticks_msec()
		var ui = hud.m.ui if hud != null else {}
		var pop = J.or2(ui.get("slotPop"), {}).get(_key()) if kind != "empty" else null
		var bump: bool = pop != null and now - int(pop) < 150
		var s: Kit.PixBox
		if kind == "empty":   # .slot.empty
			s = Kit.pix(Color("#121017"), Color("#26222e"), 2, [["tl", 2, Color(0, 0, 0, 0.5)]])
		else:
			var line := rar if kind == "tool" else Color("#8a7a62")
			var bg := Color("#17141d")
			if (active or kind == "cons") and _hover: bg = Color("#34303f")
			if on:
				line = Kit.ACC
				bg = Color("#3a3220")
			if bump: line = Kit.ACC
			var layers := [["br", 2, Color(1, 0.957, 0.863, 0.05)], ["tl", 2, Color(0, 0, 0, 0.45)]]
			if copied: layers = [["ring", 2, Color(184 / 255.0, 134 / 255.0, 46 / 255.0, 0.55)]]
			if on: layers = [["ring", 2, Kit.ACC]]
			s = Kit.pix(bg, line, 2, layers)
		var r := Rect2(0, roundf(_off), size.x, size.y)
		s.draw(get_canvas_item(), r)
		var inner := r.grow(-2)
		if _drop_at > 0 and now - _drop_at < 120:   # .slot.dropOn: 놓을 자리
			_ring(inner, 2, Kit.ACC)
		elif _drop_at > 0: _drop_at = 0
		var rv = J.or2(ui.get("revealAt"), {}).get(tool_id) if tool_id != null else null
		if rv != null and now - int(rv) < 1200:   # @keyframes reveal: 금빛 두 겹이 두 번 깜빡이고 사라져요
			var f: float = float(now - int(rv)) / 1200.0
			var a2 := 1.0 if f < 0.75 else 1.0 - (f - 0.75) / 0.25
			var a4 := 0.0
			if f < 0.25: a4 = 1.0 - f / 0.25
			elif f < 0.5: a4 = (f - 0.25) / 0.25
			elif f < 0.75: a4 = 1.0 - (f - 0.5) / 0.25
			_ring(inner, 4, Color(1, 210 / 255.0, 90 / 255.0, 0.5 * a4))
			_ring(inner, 2, Color(1, 210 / 255.0, 90 / 255.0, a2))

	func _ring(r: Rect2, t: float, c: Color) -> void:
		if c.a <= 0: return
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, t), c)
		draw_rect(Rect2(r.position.x, r.end.y - t, r.size.x, t), c)
		draw_rect(Rect2(r.position.x, r.position.y + t, t, r.size.y - 2 * t), c)
		draw_rect(Rect2(r.end.x - t, r.position.y + t, t, r.size.y - 2 * t), c)

	func _get_drag_data(_p: Vector2) -> Variant:
		if not draggable: return null
		var prev := Control.new()   # 끄는 동안: 칸 그림이 손을 따라가요
		if ic != null:
			var t := TextureRect.new()
			t.texture = ic.texture
			t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_SCALE
			t.size = ic.size
			t.position = -ic.size / 2.0
			t.modulate.a = 0.8
			prev.add_child(t)
		set_drag_preview(prev)
		modulate.a = 0.45   # .slot.drag
		_dragging = true
		_press = null
		return {"slotFrom": oi}

	func _can_drop_data(_p: Vector2, data: Variant) -> bool:
		var ok: bool = data is Dictionary and data.has("slotFrom")
		if ok:
			_drop_at = Time.get_ticks_msec()
			queue_redraw()
		return ok

	func _drop_data(_p: Vector2, data: Variant) -> void:
		_drop_at = 0
		hud.slot_drop(int(data.slotFrom), oi)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_DRAG_END:
			modulate.a = 1.0
			_dragging = false

	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed: _press = e.position
			elif _press != null:
				var near: bool = e.position.distance_to(_press) < 6
				_press = null
				if near: hud.slot_click(self)

# ---------- 유물 그림(.keep): 금빛 1 px 테. 처음 가지면 금빛 깜빡임(1.2초) ----------
class KeepIcon extends Control:
	var hud = null
	var kid = null

	func _process(_dt: float) -> void:
		var rv = J.or2(hud.m.ui.get("revealAt"), {}).get(kid) if hud != null else null
		var on: bool = rv != null and Time.get_ticks_msec() - int(rv) < 1200
		if on or get_meta("rv", false): queue_redraw()
		set_meta("rv", on)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#d9a62a"))
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color("#1c1a24"))
		var rv = J.or2(hud.m.ui.get("revealAt"), {}).get(kid) if hud != null else null
		if rv != null:
			var f: float = float(Time.get_ticks_msec() - int(rv)) / 1200.0
			if f < 1.0:
				var a2 := 1.0 if f < 0.75 else 1.0 - (f - 0.75) / 0.25
				draw_rect(Rect2(Vector2.ZERO, size), Color(1, 210 / 255.0, 90 / 255.0, a2), false, 2.0)

# ---------- 흔들기(@keyframes coachShake 0.25s: 25% −4 px, 75% +4 px) ----------
class Shaker extends Node:
	var target: Control = null
	var t0 := 0
	var base := 0.0

	static func start(c: Control) -> void:
		var s := Shaker.new()
		s.target = c
		s.t0 = Time.get_ticks_msec()
		c.add_child(s)

	func _process(_dt: float) -> void:
		if target == null or not is_instance_valid(target): return
		var f := float(Time.get_ticks_msec() - t0) / 250.0
		var dx := 0.0
		if f < 0.25: dx = -4.0 * f / 0.25
		elif f < 0.75: dx = -4.0 + 8.0 * (f - 0.25) / 0.5
		elif f < 1.0: dx = 4.0 * (1.0 - (f - 0.75) / 0.25)
		if f >= 1.0:
			target.pivot_offset = Vector2.ZERO
			target.position.x -= base
			queue_free()
			return
		target.position.x += dx - base
		base = dx

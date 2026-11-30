# 설정 창(웹 ui.js settingsHtml·setRow·setTg·setVol·closeSettings): 탭 다섯 개, 창 높이는 늘 같아요.
# 탭은 m.ui.setTab 에 둬요(게임 | 화면 | 소리 | 조작 | 기록). 바꾼 값은 m.settings 에 넣고 m.save_settings().
# 소리는 아직 없어서 웹처럼 자리만 보여 주고 막아 둬요. 플레이 기록(내려받기·지우기)은 Godot에 아직 기록이 없어 단추를 막아 둬요.
extends RefCounted

const SET_TABS := [["game", "게임"], ["view", "화면"], ["sound", "소리"], ["ctrl", "조작"], ["rec", "기록"]]
const LINE := Color("#2a2633")
const META := "res://ui/meta.gd"

static func build(m) -> Control:
	var tab: String = String(J.or2(m.ui.get("setTab"), "game"))
	var in_run: bool = m.run != null and not J.t(m.ui.get("title"))
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim())
	var d := Kit.dialog("설정", 620)
	var v: VBoxContainer = d.content
	# 탭 줄
	var tabs := Kit.hbox([], 0)
	for t in SET_TABS:
		tabs.add_child(_tab_btn(m, t[0], t[1], t[0] == tab))
	var tabs_box := PanelContainer.new()
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color(0, 0, 0, 0)
	ts.border_color = Color("#0f0d14")
	ts.border_width_bottom = 2
	tabs_box.add_theme_stylebox_override("panel", ts)
	tabs_box.add_child(tabs)
	v.add_child(tabs_box)
	# 몸통: 높이 300 고정(탭을 바꿔도 창이 흔들리지 않게)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(564, 300)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var b := Kit.vbox([], 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(b)
	v.add_child(sc)
	match tab:
		"game": _game(m, b, in_run)
		"view": _view(m, b)
		"sound": _sound(m, b)
		"ctrl": _ctrl(m, b)
		_: _rec(m, b)
	var foot := Kit.hbox([], 8)
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_child(Kit.button("닫기", func(): close_settings(m), true))
	var pad := Control.new()
	pad.custom_minimum_size.y = 4
	v.add_child(pad)
	v.add_child(foot)
	root.add_child(d.root)
	_center(d.frame)
	return root

# 닫으면 판 안에서는 일시 정지로, 타이틀에서는 그냥 닫아요(웹 closeSettings)
static func close_settings(m) -> void:
	var in_run: bool = m.run != null and not J.t(m.ui.get("title"))
	m.set_look("pause" if in_run and _lookable(m) else null)

static func _lookable(m) -> bool:   # 웹 lookable: 판과, 판 안의 장면(정산, 도장 찍는 날, 도장 선물, 상점)
	var run = m.run
	if run == null or J.t(m.ui.get("title")) or m.ui.get("opening") != null or run.get("boxOffer") != null: return false
	var p = run.phase
	return p == "mine" or p == "shop" or p == "gift" or p == "settle" or p == "payment" or (p == "room" and run.get("room") != null and run.room.get("kind") == "merchant")

# ---------- 탭 ----------
static func _game(m, b: VBoxContainer, in_run: bool) -> void:
	var run = m.run
	if in_run and J.t(run.get("tutorial")) and not J.t(m.settings.get("tutorialDone")):
		b.add_child(set_row("첫 계약 안내 건너뛰기", "정해진 층 대신 보통 계약으로 새로 시작합니다", [Kit.button("건너뛰기", func():
			m.settings.tutorialDone = true
			m.save_settings()
			m.start_new_run(false))]))
	else:
		b.add_child(set_row("첫 계약 안내 다시 하기", "정해진 층으로 처음부터 배웁니다", [Kit.button("다시 하기", func():
			var msg := "지금 계약을 버리고 첫 계약 안내로 새로 시작하시겠습니까? 버린 계약은 진 계약으로 셉니다." if in_run and _in_progress(run) else "첫 계약 안내(정해진 층)로 시작하시겠습니까?"
			m.ask_confirm(msg, "네", func(): m.start_new_run(true), "아니요"))]))
	if in_run:
		b.add_child(_h3("이번 계약"))
		var C = m.core.CONFIG
		var note := "규칙 " + ("2차 기획 v2.1" if C.get("preset") == "v21" else "v2.2 시험") + ((" · " + String(m.core.TEXT.daily) + " " + str(run.daily)) if J.t(run.get("daily")) else "")
		var copy := Kit.button(String(m.core.TEXT.seed.copy), Callable())
		copy.pressed.connect(func():
			DisplayServer.clipboard_set(m.core.seedCode(run.seed))
			copy.text = String(m.core.TEXT.seed.copied))
		b.add_child(set_row(String(m.core.charOf(run).name) + " · " + _seed_line(m), note, [copy]))

static func _view(m, b: VBoxContainer) -> void:
	b.add_child(set_row("화면 흔들림", "", [set_tg(m, J.t(m.settings.get("shake", true)), func(): _flip(m, "shake", true))]))
	b.add_child(set_row("지뢰 플래시", "지뢰가 터질 때 화면이 번쩍입니다", [set_tg(m, J.t(m.settings.get("flash", true)), func(): _flip(m, "flash", true))]))
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	b.add_child(set_row("전체 화면", "", [set_tg(m, full, func():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		m.refresh())]))

static func _sound(m, b: VBoxContainer) -> void:
	# 소리는 아직 없어서 자리만 보여 주고 막아 둬요(누르면 오해하니까)
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(560, 4 * 52)
	var body := Kit.vbox([], 0)
	body.custom_minimum_size.x = 560
	body.modulate.a = 0.25
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(set_row("전체 음량", "", set_vol(m, "all")))
	body.add_child(set_row("음악", "", set_vol(m, "music")))
	body.add_child(set_row("효과음", "", set_vol(m, "sfx")))
	var bg := set_tg(m, m.settings.get("bgMute") != false, Callable())
	bg.disabled = true
	body.add_child(set_row("창이 뒤에 있으면 소리 끄기", "", [bg]))
	wrap.add_child(body)
	var veil := ColorRect.new()
	veil.color = Color(20 / 255.0, 18 / 255.0, 26 / 255.0, 0.55)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_STOP
	var vv := Kit.vbox([Kit.label("소리는 아직 없습니다", 16, Color("#e8e2f0")), Kit.label("음악과 효과음은 나중에 들어갑니다", 12, Kit.MUTED)], 6)
	vv.alignment = BoxContainer.ALIGNMENT_CENTER
	for c in vv.get_children(): c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vv.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.add_child(vv)
	wrap.add_child(veil)
	b.add_child(wrap)

static func _ctrl(m, b: VBoxContainer) -> void:
	b.add_child(set_row("조준", "켜면 한 번 눌러 고르고, 한 번 더 눌러 캐거나 터뜨립니다. 끄면 한 번만 눌러도 걸어가서 캐거나 터뜨립니다", [set_tg(m, J.t(m.settings.get("aim")), func():
		m.settings.aim = not J.t(m.settings.get("aim"))
		m.ui.aim = null
		m.save_settings()
		m.refresh())]))
	b.add_child(_h3("키보드"))
	# 키 안내는 여기 한 곳에만(CLAUDE.md 작업 규칙)
	var keys := [["Esc", "일시 정지, 창 닫기"]]
	if m.core.CONFIG.get("preset") == "v21": keys.append(["Tab", "가방"])
	keys += [["R", "올라가기"], ["Enter · Space", "다음 화면"], ["숫자 키", "카드 고르기"]]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("v_separation", 6)
	grid.add_theme_constant_override("h_separation", 0)
	for k in keys:
		var a := Kit.label(k[0], 14, Kit.ACC)
		a.custom_minimum_size.x = 140
		grid.add_child(a)
		grid.add_child(Kit.label(k[1], 14))
	b.add_child(grid)

static func _rec(m, b: VBoxContainer) -> void:
	var stats := String(_meta(m, "statsLine", [], _stats_line(m)))
	var best := String(_meta(m, "bestLine", [], ""))
	var plog := String(_meta(m, "playlogSummary", [], "아직 기록한 날이 없습니다"))
	var txt := stats + (("\n" + best) if best != "" else "") + "\n" + plog
	var n := Kit.para(txt, 560, 12, Kit.MUTED)
	n.add_theme_constant_override("line_spacing", 4)
	b.add_child(n)
	var gap := Control.new()
	gap.custom_minimum_size.y = 8
	b.add_child(gap)
	var get_b := Kit.button("내려받기", Callable(), false, true)
	var clr_b := Kit.button("지우기", Callable(), false, true)
	b.add_child(set_row("플레이 기록", "하루가 끝날 때마다 이 브라우저에 쌓입니다", [get_b, clr_b]))
	b.add_child(set_row("오프닝 만화", "", [Kit.button("다시 보기", func():
		m.ui.look = null
		m.ui.opening = 0
		m.refresh())]))

# ---------- 줄·단추(웹 setRow·setTg·setVol) ----------
static func set_row(text: String, note: String, ctrls: Array) -> Control:
	var box := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = LINE
	s.border_width_bottom = 1
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	box.add_theme_stylebox_override("panel", s)
	box.custom_minimum_size.y = 52
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := Kit.hbox([], 16)
	var left := Kit.vbox([], 2)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(Kit.para(text, 0.0, 15))
	if note != "": left.add_child(Kit.para(note, 0.0, 12, Kit.MUTED))
	row.add_child(left)
	var ctl := Kit.hbox([], 6)
	ctl.alignment = BoxContainer.ALIGNMENT_END
	ctl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c in ctrls: ctl.add_child(c)
	row.add_child(ctl)
	box.add_child(row)
	return box

static func set_tg(_m, on: bool, f: Callable) -> Button:
	var b := Kit.button("켬" if on else "끔", f)
	b.custom_minimum_size.x = 56
	if on:
		b.add_theme_color_override("font_color", Kit.ACC)
		b.add_theme_stylebox_override("normal", Kit.box(Kit.BTN, Color("#a8781c")))
	return b

static func vol_of(m, k: String) -> int:
	var v = m.settings.get("vol", {})
	if v is Dictionary and v.get(k) != null: return int(v[k])
	return {"all": 80, "music": 70, "sfx": 80}[k]

static func set_vol(m, k: String) -> Array:   # 소리가 들어오면 editable 을 켜고 값을 m.settings.vol 에 저장해요
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 10
	s.value = vol_of(m, k)
	s.custom_minimum_size = Vector2(180, 16)
	s.editable = false
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var num := Kit.label(str(vol_of(m, k)), 14)
	num.custom_minimum_size.x = 32
	s.value_changed.connect(func(x):
		var vol = m.settings.get("vol", {})
		if not (vol is Dictionary): vol = {}
		vol[k] = int(x)
		m.settings.vol = vol
		num.text = str(int(x))
		m.save_settings())
	return [s, num]

static func _tab_btn(m, id: String, text: String, on: bool) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_font_override("font", Kit.bold_font())
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0, 0, 0, 0)
	st.border_color = Kit.ACC if on else Color(0, 0, 0, 0)
	st.border_width_bottom = 2
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	for k in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(k, st)
	b.add_theme_color_override("font_color", Kit.ACC if on else Kit.MUTED)
	b.add_theme_color_override("font_hover_color", Kit.ACC if on else Kit.TEXT)
	b.add_theme_color_override("font_pressed_color", Kit.ACC)
	b.pressed.connect(func():
		m.ui.setTab = id
		m.refresh())
	return b

static func _h3(text: String) -> Control:   # .setBody h3: 위 14, 아래 4
	var v := Kit.vbox([], 0)
	var top := Control.new()
	top.custom_minimum_size.y = 14
	v.add_child(top)
	v.add_child(Kit.label(text, 14, Kit.MUTED, true))
	var bot := Control.new()
	bot.custom_minimum_size.y = 4
	v.add_child(bot)
	return v

static func _flip(m, key: String, def: bool) -> void:
	m.settings[key] = not J.t(m.settings.get(key, def))
	m.save_settings()
	m.refresh()

static func _in_progress(r) -> bool:   # 웹 inProgress
	return r != null and r.phase != "final" and (r.get("d") != null or r.day > 1)

# ---------- 판 밖 기록(ui/meta.gd). 아직 없으면 웹과 같은 글로 대신해요 ----------
static func _meta(m, fn: String, args: Array, def):
	if ResourceLoader.exists(META):
		var s = load(META)
		if s != null and s.has_method(fn): return s.callv(fn, [m] + args)
	return def

static func _stats_line(m) -> String:   # 웹 statsLine
	var S = m.settings.get("stats")
	if not (S is Dictionary) or not J.t(S.get("plays")): return "아직 끝낸 계약이 없습니다"
	return "계약 " + str(S.plays) + "번" + " · 완납 " + str(S.clears) + "(" + str(J.round_(float(S.clears) / S.plays * 100)) + "%) · 연속 완납 " + str(S.streak) + "(최고 " + str(S.bestStreak) + ")"

static func _seed_line(m) -> String:   # 웹 seedLine
	var r = _meta(m, "seedLine", [], null)
	if r != null: return String(r)
	var T = m.core.TEXT.seed
	return String(T.label) + " " + m.core.seedCode(m.run.seed) + " · " + String(m.core.CONFIG.genVersion) + ((" · " + String(T.mark)) if J.t(m.run.get("seedSet")) else "")

static func _center(frame: Control) -> void:   # 웹 .dlg: 화면 한가운데
	frame.resized.connect(func(): frame.position = ((Vector2(1280, 720) - frame.size) / 2.0).floor())

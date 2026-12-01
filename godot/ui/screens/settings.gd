# 설정 창(웹 ui.js settingsHtml·setRow·setTg·setVol·volOf·blip·closeSettings, index.html .setDlg): 탭 다섯 개, 몸통 높이 300 고정.
# 탭은 m.ui.setTab 에 둬요(게임 | 화면 | 소리 | 조작 | 기록). 바꾼 값은 m.settings 에 넣고 m.save_settings().
# 소리는 아직 없어서 웹처럼 자리만 보여 주고 막아 둬요(SOUND_READY). 밀대와 미리 듣기 소리(blip)는 만들어 두었어요.
# 플레이 기록(하루 끝마다 쌓임)은 settle.gd 의 playlog_* 로 읽고, 내려받기·지우기를 해요.
extends RefCounted

const SET_TABS := [["game", "게임"], ["view", "화면"], ["sound", "소리"], ["ctrl", "조작"], ["rec", "기록"]]
const LINE := Color("#2a2633")
const SETTLE := "res://ui/screens/settle.gd"
const SOUND_READY := false   # 음악·효과음이 들어오면 true: 가림막을 걷고 밀대를 움직이게 해요

static func build(m) -> Control:
	var tab: String = String(J.or2(m.ui.get("setTab"), "game"))
	var in_run: bool = m.run != null and not J.t(m.ui.get("title"))
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim())
	var d := Kit.dialog("설정", 620, -1, true)
	var v: VBoxContainer = d.content
	v.add_theme_constant_override("separation", 0)
	Kit.gap(v, 10)
	# 탭 줄(.setTabs): 아래 2 px 먹선, 고른 탭은 금빛 밑줄
	var tabs := Kit.hbox([], 0)
	for t in SET_TABS: tabs.add_child(_tab_btn(m, t[0], t[1], t[0] == tab))
	var tabs_box := Control.new()
	tabs_box.custom_minimum_size = Vector2(556, 34)
	var under := ColorRect.new()
	under.color = Kit.STONE
	under.position = Vector2(0, 32)
	under.size = Vector2(556, 2)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs_box.add_child(under)
	tabs.position = Vector2.ZERO
	tabs.size = Vector2(556, 34)
	tabs_box.add_child(tabs)
	v.add_child(tabs_box)
	Kit.gap(v, 10)
	# 몸통(.setBody): 높이 300 고정(탭을 바꿔도 창이 흔들리지 않게)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(556, 300)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Kit.style_scroll(sc)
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
	Kit.gap(v, 14)
	var foot := Kit.hbox([], 8)
	foot.alignment = BoxContainer.ALIGNMENT_END
	foot.add_child(Kit.button("닫기", func(): close_settings(m), true))
	v.add_child(foot)
	root.add_child(d.root)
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
			var msg := "지금 계약을 버리고 첫 계약 안내로 새로 시작하시겠습니까? 버린 계약은 진 계약으로 셉니다." if in_run and Meta.inProgress(run) else "첫 계약 안내(정해진 층)로 시작하시겠습니까?"
			m.ask_confirm(msg, "네", func(): m.start_new_run(true), "아니요"))]))
	if in_run:
		b.add_child(_h3("이번 계약"))
		var C = m.core.CONFIG
		var note := "규칙 " + ("2차 기획 v2.1" if C.get("preset") == "v21" else "v2.2 시험") + ((" · " + String(m.core.TEXT.daily) + " " + str(run.daily)) if J.t(run.get("daily")) else "")
		var copy := Kit.button(String(m.core.TEXT.seed.copy), Callable())
		copy.pressed.connect(func():
			DisplayServer.clipboard_set(m.core.seedCode(run.seed))
			copy.text = String(m.core.TEXT.seed.copied))
		b.add_child(set_row(String(m.core.charOf(run).name) + " · " + Meta.seedLine(m), note, [copy]))

static func _view(m, b: VBoxContainer) -> void:
	b.add_child(set_row("화면 흔들림", "", [set_tg(m, J.t(m.settings.get("shake", true)), func(): _flip(m, "shake", true))]))
	b.add_child(set_row("지뢰 플래시", "지뢰가 터질 때 화면이 번쩍입니다", [set_tg(m, J.t(m.settings.get("flash", true)), func(): _flip(m, "flash", true))]))
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN or DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	b.add_child(set_row("전체 화면", "", [set_tg(m, full, func():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
		m.refresh())]))

static func _sound(m, b: VBoxContainer) -> void:
	var wrap := Control.new()   # .soon: 몸통은 흐리게, 위에 가림막
	wrap.custom_minimum_size = Vector2(556, 4 * 52)
	var body := Kit.vbox([], 0)
	body.custom_minimum_size.x = 556
	body.add_child(set_row("전체 음량", "", set_vol(m, "all")))
	body.add_child(set_row("음악", "", set_vol(m, "music")))
	body.add_child(set_row("효과음", "", set_vol(m, "sfx")))
	body.add_child(set_row("창이 뒤에 있으면 소리 끄기", "", [set_tg(m, m.settings.get("bgMute") != false, func():
		m.settings.bgMute = m.settings.get("bgMute") == false
		m.save_settings()
		m.refresh())]))
	wrap.add_child(body)
	if SOUND_READY:
		b.add_child(wrap)
		return
	body.modulate.a = 0.25   # .soonBody: 누르면 오해하니까 막아 둬요
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var veil := ColorRect.new()   # .soonVeil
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
	# 키 안내는 여기 한 곳에만(CLAUDE.md 작업 규칙). .keyGrid: 140 | 나머지, 줄 간격 6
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
	var S = load(SETTLE) if ResourceLoader.exists(SETTLE) else null   # 플레이 기록은 정산 화면이 하루 끝마다 쌓아요
	var stats := Meta.statsLine(m)
	var best := Meta.bestLine(m)
	var plog: String = S.playlog_summary() if S != null else "아직 기록한 날이 없습니다"
	var txt := stats + (("\n" + best) if best != "" else "") + "\n" + plog
	var n := Kit.note(txt, 556)
	Kit.line_h(n, 12, 20)
	b.add_child(n)
	Kit.gap(b, 8)
	var get_b := Kit.button("내려받기", func():
		var path: String = S.playlog_download() if S != null else ""
		m.ui.playlogSaved = ("저장했습니다: " + path) if path != "" else null
		m.refresh(), false, S == null)
	var clr_b := Kit.button("지우기", func():
		var cnt: int = S.playlog_load().size() if S != null else 0
		m.ask_confirm("기록한 날 " + str(cnt) + "일을 지우시겠습니까? 되돌릴 수 없습니다.", "지우기", func():
			S.playlog_clear()
			m.ui.playlogSaved = null
			m.refresh(), "그대로 두기"), false, S == null)
	var note := "하루가 끝날 때마다 이 기기에 쌓입니다"
	if m.ui.get("playlogSaved") != null: note += "\n" + String(m.ui.playlogSaved)
	b.add_child(set_row("플레이 기록", note, [get_b, clr_b]))
	b.add_child(set_row("오프닝 만화", "", [Kit.button("다시 보기", func():
		m.ui.look = null
		m.ui.opening = 0
		m.refresh())]))

# ---------- 줄·단추(웹 setRow·setTg·setVol) ----------
# .setRow: 왼쪽 글(15) + 흐린 풀이(12), 오른쪽 조작. 최소 높이 52, 아래 가는 줄
static func set_row(text: String, note: String, ctrls: Array) -> Control:
	var box := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = LINE
	s.border_width_bottom = 1
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	box.add_theme_stylebox_override("panel", s)
	box.custom_minimum_size.y = 52
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := Kit.hbox([], 16)
	var left := Kit.vbox([], 2)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(Kit.para(text, 0.0, 15))
	if note != "": left.add_child(Kit.note(note))
	row.add_child(left)
	var ctl := Kit.hbox([], 6)
	ctl.alignment = BoxContainer.ALIGNMENT_END
	ctl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for c in ctrls: ctl.add_child(c)
	row.add_child(ctl)
	box.add_child(row)
	return box

# .setTg: 폭 56, 켜면 금빛 글과 금빛 테
static func set_tg(_m, on: bool, f: Callable) -> Button:
	var b := Kit.button("켬" if on else "끔", f)
	b.custom_minimum_size.x = 56
	if on:
		b.add_theme_color_override("font_color", Kit.ACC)
		b.add_theme_color_override("font_hover_color", Kit.ACC)
		for st in ["normal", "hover", "pressed"]:
			var s = b.get_theme_stylebox(st)
			s.border_color = Color("#a8781c")
	return b

static func vol_of(m, k: String) -> int:   # 웹 volOf
	var v = m.settings.get("vol", {})
	if v is Dictionary and v.get(k) != null: return int(v[k])
	return {"all": 80, "music": 70, "sfx": 80}[k]

# 밀대(0~100, 10씩) + 숫자. 움직이는 동안 숫자를 바꾸고, 놓으면 저장하고 짧게 한 번 울려요(웹 oninput·onchange)
static func set_vol(m, k: String) -> Array:
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 10
	s.value = vol_of(m, k)
	s.custom_minimum_size = Vector2(180, 20)
	s.editable = SOUND_READY
	s.focus_mode = Control.FOCUS_NONE
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Kit.style_slider(s)
	var num := Kit.label(str(vol_of(m, k)), 11)   # .setNum: 폭 34, 오른쪽 맞춤
	num.add_theme_font_override("font", Kit.px_font())
	num.custom_minimum_size.x = 34
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	s.drag_started.connect(func(): s.set_meta("drag", true))
	s.drag_ended.connect(func(_changed):
		s.set_meta("drag", false)
		m.save_settings()
		blip(m, k))
	s.value_changed.connect(func(x):
		var vol = m.settings.get("vol", {})
		if not (vol is Dictionary): vol = {}
		vol[k] = int(x)
		m.settings.vol = vol
		num.text = str(int(x))
		if not s.get_meta("drag", false):   # 끌지 않고 눌러 바꾼 값
			m.save_settings()
			blip(m, k))
	return [s, num]

# 음량을 바꾸면 짧게 한 번 울려 들려줘요(웹 blip): 네모파 음악 392 Hz, 효과음 660 Hz. 0.06 × 음량에서 0.12초에 걸쳐 줄고 0.13초에 멈춰요
static func blip(m, k: String) -> void:
	var gain: float = vol_of(m, "all") / 100.0 * vol_of(m, "music" if k == "music" else "sfx") / 100.0
	if gain <= 0.0 or m == null or not m.is_inside_tree(): return
	var rate := 44100.0
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = rate
	gen.buffer_length = 0.3
	var p := AudioStreamPlayer.new()
	p.stream = gen
	m.add_child(p)
	p.play()
	var pb = p.get_stream_playback()
	if pb == null:
		p.queue_free()
		return
	var freq := 392.0 if k == "music" else 660.0
	var v0 := 0.06 * gain
	var n := int(0.13 * rate)
	var frames := PackedVector2Array()
	frames.resize(n)
	for i in n:
		var t := i / rate
		var env := v0 * pow(0.0001 / v0, minf(t / 0.12, 1.0))
		var sq := 1.0 if fmod(t * freq, 1.0) < 0.5 else -1.0
		frames[i] = Vector2(sq * env, sq * env)
	pb.push_buffer(frames)
	p.get_tree().create_timer(0.5).timeout.connect(p.queue_free)

# .setTabs button: 바탕·테 없이 아래 2 px 줄. 고른 탭은 금빛 글과 금빛 밑줄, 올리면 흰 글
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
	for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]: b.add_theme_stylebox_override(k, st)
	b.add_theme_color_override("font_color", Kit.ACC if on else Kit.MUTED)
	b.add_theme_color_override("font_hover_color", Kit.ACC if on else Kit.TEXT)
	b.add_theme_color_override("font_pressed_color", Kit.ACC)
	b.add_theme_color_override("font_hover_pressed_color", Kit.ACC)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.pressed.connect(func():
		m.ui.setTab = id
		m.refresh())
	return b

static func _h3(text: String) -> Control:   # .setBody h3: 위 14, 아래 4
	return Kit.h3(text, 14, 4)

static func _flip(m, key: String, def: bool) -> void:
	m.settings[key] = not J.t(m.settings.get(key, def))
	m.save_settings()
	m.refresh()

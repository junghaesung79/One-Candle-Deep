# 타이틀(웹 titleHtml·titleNew, reviews/17). 켤 때 한 번 지나가요. 메뉴는 쓸 일이 생기면 하나씩 늘어요.
# 그림(장마 앞 밤의 갱구와 촛불)은 아직 없어요. 어두운 바탕에 이름과 단추만.
extends RefCounted

const TEMP_GAMES := [["env", "임시: 사발 야바위"], ["match", "임시: 성냥"], ["bj", "임시: 스물하나"]]

static func build(m) -> Control:
	Meta.initSettings(m)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim(Kit.INK))
	var has_save := Meta.inProgress(m.run) and not J.t(m.run.get("practice"))
	var st: Dictionary = J.or2(m.settings.get("stats"), {})
	var fresh := not J.t(m.settings.get("tutorialDone")) and not has_save
	var menu := Kit.vbox([], 0)
	menu.position = Vector2(104, 138)
	menu.custom_minimum_size.x = 360
	menu.add_child(Kit.label("ONE CANDLE", 40, Kit.TEXT, true))
	menu.add_child(Kit.label("DEEP", 40, Kit.TEXT, true))
	var btns := Kit.vbox([], 8)
	btns.custom_minimum_size.x = 360
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 48
	menu.add_child(spacer)
	if has_save:
		var b := _big(Kit.button("이어하기\n" + Meta.saveLine(m, m.run), func(): m.resume(), true))
		btns.add_child(b)
	var nb := Kit.button("시작하기" if fresh else "새로 하기", func(): _title_new(m), not has_save)
	btns.add_child(_big(nb) if not has_save else _plain(nb))
	if J.t(st.get("plays")) or J.or2(m.codex.get("seen"), {}).size(): btns.add_child(_plain(Kit.button("도감", func(): m.set_look("codex"))))
	btns.add_child(_plain(Kit.button("안내서", func(): m.set_look("guide"))))
	btns.add_child(_plain(Kit.button("설정", func(): m.set_look("settings"))))
	menu.add_child(btns)
	root.add_child(menu)
	if OS.is_debug_build():   # 임시 단추, 나중에 뺌: 저장된 판을 건드리지 않는 평상 연습
		var tmp := Kit.hbox([], 8)
		tmp.position = Vector2(104, 640)
		for g in TEMP_GAMES:
			var game: String = g[0]
			tmp.add_child(Kit.button(g[1], func(): m.start_practice(game)))
		root.add_child(tmp)
	if J.t(st.get("plays")):
		var sl := Kit.label("계약 %s번 · 한 계약에서 가장 많이 찍은 도장 %s개" % [J.str_(st.plays), J.str_(J.or2(st.get("maxStamps"), 0))], 13, Kit.MUTED)
		sl.position = Vector2(104, 680)
		root.add_child(sl)
	return root

static func _big(b: Button) -> Button:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 20)
	b.custom_minimum_size.y = 52
	return b

static func _plain(b: Button) -> Button:
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size.y = 42
	return b

static func _title_new(m) -> void:
	var go := func(): m.start_new_run(not J.t(m.settings.get("tutorialDone")))
	if Meta.inProgress(m.run) and not J.t(m.run.get("practice")):
		m.ask_confirm("이어하던 계약(%s일째)을 버리고 새로 하시겠습니까? 버린 계약은 진 계약으로 셉니다." % J.str_(m.run.day), "새로 하기", go, "그만두기")
	else:
		go.call()

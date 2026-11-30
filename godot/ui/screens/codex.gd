# 도감(웹 ui.js codexHtml·codexToolHint): 처음엔 이름이 가려져 있고 얻으면 열려요. 합친 도구도 처음 만들 때 열려요.
# 못 얻은 칸은 실루엣과 ???만. 얻는 법은 머리에 한 줄, 칸마다 되풀이하지 않아요(못 얻은 칸은 올려 두면 풍선 글로).
# 본 것은 m.codex.seen. 그림 대신 32×32 자리 상자.
extends RefCounted

const META := "res://ui/meta.gd"

static func build(m) -> Control:
	var core = m.core
	var C = core.CONFIG
	var seen_map = m.codex.get("seen", {})
	if not (seen_map is Dictionary): seen_map = {}
	var all: Array = core.TOOLS.filter(func(t): return t.get("kind") == "passive" and (not J.t(t.get("sets")) or J.indexOf(t.sets, C.toolSet) >= 0))
	var KS: Array = core.KEEPSAKES
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim(Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.85)))
	var d := Kit.dialog("도감", 1000)
	d.frame.custom_minimum_size.y = 640
	d.frame.position.y = 40   # 720 − 640 의 절반(가운데)
	var v: VBoxContainer = d.content
	var head := Kit.para("한 번 얻으면 이름과 효과가 열립니다. 상점, 옛 연장함, 도장 선물에서 얻습니다", 0.0, 12, Kit.MUTED)
	v.add_child(head)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var b := Kit.vbox([], 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(b)
	v.add_child(sc)
	b.add_child(_h3("도구", _cnt(all, seen_map), all.size(), 4))
	var g1 := _grid()
	for t in all:
		var sub: String = "합친 도구" if J.t(t.get("fusion")) else _axis_name(core, t) + " · " + String(t.rarity)
		var hint: String = "두 도구를 합치면 나옵니다. 하나는 연장함에서 나온 것이어야 합니다" if J.t(t.get("fusion")) else codex_tool_hint(m, t.id)
		g1.add_child(_cell(t, sub, String(t.get("desc", "")), hint, seen_map.has(t.id) and J.t(seen_map[t.id]), Kit.RARITY.get(String(t.get("rarity", "")), Kit.PANEL_LINE)))
	b.add_child(g1)
	b.add_child(_h3("유물", _cnt(KS, seen_map), KS.size(), 16))
	var g2 := _grid()
	for k in KS:
		g2.add_child(_cell(k, "유물", String(k.get("desc", "")), "옛 연장함에서 가끔 나옵니다", seen_map.has(k.id) and J.t(seen_map[k.id]), Kit.RARITY["유물"]))
	b.add_child(g2)
	var foot := Kit.hbox([Kit.button("닫기", func(): m.set_look(null), true)])
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(foot)
	root.add_child(d.root)
	return root

# 아직 가게에 들어오지 않은 도구는 몇 번째 도장을 찍으면 들어오는지
static func codex_tool_hint(m, id) -> String:
	var core = m.core
	var k: int = core.toolStageOf(id)
	if not J.t(core.CONFIG.features.get("toolStages")) or k <= _pool_stage_now(m): return "상점, 옛 연장함, 도장 선물에서 얻습니다"
	var names = core.stampNames(m.run) if m.run != null and not J.t(m.ui.get("title")) else ["첫 도장", "두 번째 도장", "세 번째 도장", "네 번째 도장", "마지막 도장"]
	var nm = names[k - 1] if k - 1 >= 0 and k - 1 < names.size() else ""
	return J.replace1(String(core.TEXT.firstRun.toolLocked), "{name}", J.or2(nm, ""))

static func _pool_stage_now(m) -> int:   # 웹 poolStageNow: 지금까지 찍어 본 가장 많은 도장 수 → 도구 풀 단계
	if ResourceLoader.exists(META):
		var s = load(META)
		if s != null and s.has_method("poolStageNow"): return int(s.poolStageNow(m))
	var st = m.settings.get("stats", {})
	return int(m.core.poolStageFor(st.get("maxStamps") if st is Dictionary else null))

static func _axis_name(core, t) -> String:   # 웹 axisName: 화면에 '축'을 쓰지 않아요
	if t.get("kind") == "consumable": return "한 번 쓰는 물건"
	var A = core.TEXT.axisName
	return String(A.get(String(J.or2(t.get("axis"), "")), A.get("", "")))

static func _cnt(list: Array, seen_map: Dictionary) -> int:
	var n := 0
	for x in list:
		if seen_map.has(x.id) and J.t(seen_map[x.id]): n += 1
	return n

static func _grid() -> GridContainer:   # .codexGrid: 세 칸, 간격 8
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return g

# .codexCell: 그림 32 | 이름, 갈래, (얻었으면) 효과. 못 얻은 칸은 그림을 어둡게, 이름은 ???
static func _cell(x, sub: String, desc: String, hint: String, seen: bool, rar: Color) -> Control:
	var p := PanelContainer.new()
	var s := Kit.box(Kit.PANEL, rar if seen else Kit.PANEL_LINE)
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size = Vector2(302, 88)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not seen: p.tooltip_text = hint
	var icon := ColorRect.new()
	icon.custom_minimum_size = Vector2(32, 32)
	icon.color = Color("#3a3446") if seen else Color(0, 0, 0, 0.5)
	icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := Kit.vbox([], 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(Kit.label(String(x.name) if seen else "???", 14, Kit.TEXT, true))
	col.add_child(Kit.para(sub, 0.0, 12, Kit.MUTED))
	if seen:
		var dl := Kit.para(desc, 0.0, 12, Kit.TEXT)
		col.add_child(dl)
	for c in col.get_children(): c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Kit.hbox([icon, col], 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	return p

static func _h3(text: String, n: int, total: int, top: int) -> Control:   # 제목 + 흐린 'n / 전체'
	var v := Kit.vbox([], 0)
	var a := Control.new()
	a.custom_minimum_size.y = maxi(8, top)
	v.add_child(a)
	v.add_child(Kit.hbox([Kit.label(text, 14, Kit.MUTED, true), Kit.label(str(n) + " / " + str(total), 14, Kit.MUTED)], 6))
	var z := Control.new()
	z.custom_minimum_size.y = 4
	v.add_child(z)
	return v

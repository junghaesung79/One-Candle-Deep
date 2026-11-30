# 안내서(웹 ui.js guideHtml, R124): 목적과 흐름, 기본, 만난 것. 만나지 않은 것은 ???로.
# 타이틀과 일시 정지에서 열어요. 닫으면 보던 장면 그대로.
extends RefCounted

const META := "res://ui/meta.gd"
const UNSEEN := Color("#6f6880")

static func build(m) -> Control:
	var G = m.core.TEXT.guide
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim(Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.85)))
	var d := Kit.dialog(String(G.title), 820)
	d.frame.custom_minimum_size.y = 620
	d.frame.position.y = 50   # 720 − 620 의 절반(가운데)
	var v: VBoxContainer = d.content
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var b := Kit.vbox([], 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(b)
	v.add_child(sc)
	b.add_child(_h3(String(G.goalH), 0))
	var goal := Kit.para(String(G.goal), 750, 15)
	goal.add_theme_constant_override("line_spacing", 4)
	b.add_child(goal)
	b.add_child(_h3(String(G.flowH), 10))
	for f in G.flow: b.add_child(_row(String(f[0]), String(f[1]), false))
	b.add_child(_h3(String(G.basicH), 12))
	for f in G.basic: b.add_child(_row(String(f[0]), String(f[1]), false))
	var keys: Array = G.meet.keys()
	var seen := 0
	var rows := []
	for k in keys:
		var M = G.meet[k]
		if _tip_seen(m, String(k)):
			seen += 1
			rows.append(_row(String(M[0]), String(M[1]), false))
		else:
			rows.append(_row("???", String(G.unmet), true))
	var mh := Kit.hbox([Kit.label(String(G.meetH), 14, Kit.MUTED, true), Kit.label(str(seen) + " / " + str(keys.size()), 14, Kit.MUTED)], 6)
	b.add_child(_h3_box(mh, 12))
	for r in rows: b.add_child(r)
	var foot := Kit.hbox([Kit.button("닫기", func(): m.set_look(null), true)])
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(foot)
	root.add_child(d.root)
	return root

# .gRow: 이름(150 폭, 금빛) | 풀이. 아래 가는 줄
static func _row(a: String, b: String, unseen: bool) -> Control:
	var box := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.border_color = Color("#2a2633")
	s.border_width_bottom = 1
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	box.add_theme_stylebox_override("panel", s)
	var name := Kit.label(a, 14, UNSEEN if unseen else Kit.ACC, true)
	name.custom_minimum_size.x = 150
	name.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var txt := Kit.para(b, 0.0, 14, UNSEEN if unseen else Kit.TEXT)
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(Kit.hbox([name, txt], 12))
	return box

static func _h3(text: String, top: int) -> Control:
	return _h3_box(Kit.label(text, 14, Kit.MUTED, true), top)

static func _h3_box(c: Control, top: int) -> Control:   # .dlg h3: 위 8(+top), 아래 4
	var v := Kit.vbox([], 0)
	var a := Control.new()
	a.custom_minimum_size.y = maxi(8, top)
	v.add_child(a)
	v.add_child(c)
	var z := Control.new()
	z.custom_minimum_size.y = 4
	v.add_child(z)
	return v

# 웹 tipSeen. ui/meta.gd 가 있으면 그쪽을, 없으면 같은 규칙으로 m.settings 를 봐요
static func _tip_seen(m, k: String) -> bool:
	if ResourceLoader.exists(META):
		var s = load(META)
		if s != null and s.has_method("tipSeen"): return J.t(s.tipSeen(m, k))
	var tips = m.settings.get("tips", {})
	var once = m.settings.get("bubblesOnce", {})
	if not (tips is Dictionary): tips = {}
	if not (once is Dictionary): once = {}
	return J.t(tips.get(k)) or J.t(once.get(k)) or (k == "chunk" and J.t(once.get("gold"))) or (k == "box" and J.t(once.get("boxHere")))

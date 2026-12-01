# 안내서(웹 ui.js guideHtml, R124): 목적과 흐름, 기본, 만난 것. 만나지 않은 것은 ???로.
# 타이틀과 일시 정지에서 열어요. 닫으면 보던 장면 그대로. 820×620 보기 창, 몸통은 두루마리.
extends RefCounted

const UNSEEN := Color("#6f6880")

static func build(m) -> Control:
	var G = m.core.TEXT.guide
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim(Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.85)))
	var d := Kit.dialog(String(G.title), 820, 50, true)
	d.frame.custom_minimum_size.y = 620
	var v: VBoxContainer = d.content
	v.add_theme_constant_override("separation", 0)
	Kit.gap(v, 10)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	Kit.style_scroll(sc)
	var b := Kit.vbox([], 0)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pad := MarginContainer.new()   # 두루마리 막대 자리(padding-right 6)
	pad.add_theme_constant_override("margin_right", 6)
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_child(b)
	sc.add_child(pad)
	v.add_child(sc)
	b.add_child(Kit.h3(String(G.goalH), 8, 4))
	var goal := Kit.para(String(G.goal), 740, 15)
	Kit.line_h(goal, 15, 22)
	b.add_child(goal)
	Kit.gap(b, 10)
	b.add_child(Kit.h3(String(G.flowH), 8, 4))
	for f in G.flow: b.add_child(_row(String(f[0]), String(f[1]), false))
	b.add_child(Kit.h3(String(G.basicH), 12, 4))
	for f in G.basic: b.add_child(_row(String(f[0]), String(f[1]), false))
	var keys: Array = G.meet.keys()
	var seen := 0
	var rows := []
	for k in keys:
		var M = G.meet[k]
		if Meta.tipSeen(m, String(k)):
			seen += 1
			rows.append(_row(String(M[0]), String(M[1]), false))
		else:
			rows.append(_row("???", String(G.unmet), true))
	var mh := Kit.hbox([Kit.label(String(G.meetH), 14, Kit.MUTED, true), Kit.label(str(seen) + " / " + str(keys.size()), 14, Kit.MUTED)], 6)
	var mv := Kit.vbox([], 0)
	Kit.gap(mv, 12)
	mv.add_child(mh)
	Kit.gap(mv, 4)
	b.add_child(mv)
	for r in rows: b.add_child(r)
	Kit.gap(v, 12)
	var foot := Kit.hbox([Kit.button("닫기", func(): m.set_look(null), true)])
	foot.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(foot)
	root.add_child(d.root)
	return root

# .gRow: 이름(150 폭, 금빛 굵게) | 풀이(14, 줄 높이 20). 위아래 5, 아래 가는 줄. 못 만난 것은 흐린 보라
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
	Kit.line_h(txt, 14, 20)
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(Kit.hbox([name, txt], 12))
	return box

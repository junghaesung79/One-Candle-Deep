# 화면 안 확인 창(웹 ui.js askConfirm·closeConfirm, index.html #cmodal). 브라우저 confirm 대신 화면 안에 그려요.
# 보기 창 가운데 가장 위. m.confirm_state() = {text, ok, cancel} 을 그리고, 단추는 m.close_confirm(true/false).
extends RefCounted

static func build(m) -> Control:
	var st = m.confirm_state()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := Kit.dim(Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.72))
	root.add_child(dim)
	if st == null: return root
	var frame := PanelContainer.new()
	var s := Kit.box(Kit.PANEL, Kit.INK)
	s.content_margin_left = 26
	s.content_margin_right = 26
	s.content_margin_top = 22
	s.content_margin_bottom = 22
	frame.add_theme_stylebox_override("panel", s)
	frame.custom_minimum_size.x = 340
	var v := Kit.vbox([], 16)
	var msg := Kit.para(String(st.get("text", "")), 0.0, 15)
	# 글이 길면 480 폭에서 접고, 짧으면 340 폭(웹 min-width 340, max-width 480)
	var w: float = clamp(ThemeDB.fallback_font.get_string_size(msg.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x, 340.0 - 52.0, 480.0 - 52.0)
	msg.custom_minimum_size.x = w
	v.add_child(msg)
	var row := Kit.hbox([], 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(Kit.button(String(st.get("cancel", "아니요")), func(): m.close_confirm(false)))
	row.add_child(Kit.button(String(st.get("ok", "네")), func(): m.close_confirm(true), true))
	v.add_child(row)
	frame.add_child(v)
	root.add_child(frame)
	# 웹처럼 화면 한가운데(크기가 정해진 뒤 자리 맞추기)
	frame.resized.connect(func(): frame.position = ((Vector2(1280, 720) - frame.size) / 2.0).floor())
	return root

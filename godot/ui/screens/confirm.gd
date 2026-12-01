# 화면 안 확인 창(웹 ui.js askConfirm·closeConfirm, index.html #cmodal). 브라우저 confirm 대신 화면 안에 그려요.
# 보기 창 가운데 가장 위: 금빛 테 두 겹 틀(Kit.dlg_style("modal")). m.confirm_state() = {text, ok, cancel} 을 그리고, 단추는 m.close_confirm(true/false).
extends RefCounted

static func build(m) -> Control:
	var st = m.confirm_state()
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim(Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.72)))
	if st == null: return root
	var frame := PanelContainer.new()
	var s := Kit.dlg_style("modal")
	s.content_margin_left = 28    # 테두리 2 + 안쪽 26
	s.content_margin_right = 28
	s.content_margin_top = 24     # 테두리 2 + 안쪽 22
	s.content_margin_bottom = 24
	frame.add_theme_stylebox_override("panel", s)
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := Kit.vbox([], 16)
	var msg := Kit.para(String(st.get("text", "")), 0.0, 15)
	Kit.line_h(msg, 15, 24)   # line-height 1.6
	# 글이 길면 480 폭에서 접고, 짧으면 340 폭(웹 min-width 340, max-width 480)
	var w: float = clamp(Kit.reg_font().get_string_size(msg.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x + 2, 340.0 - 56.0, 480.0 - 56.0)
	msg.custom_minimum_size.x = w
	v.add_child(msg)
	var row := Kit.hbox([], 10)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_child(Kit.button(String(st.get("cancel", "아니요")), func(): m.close_confirm(false)))
	row.add_child(Kit.button(String(st.get("ok", "네")), func(): m.close_confirm(true), true))
	v.add_child(row)
	frame.add_child(v)
	root.add_child(frame)
	Kit.center(frame)   # 웹처럼 화면 한가운데
	return root

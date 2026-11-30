# 일시 정지(웹 ui.js pauseHtml). 할 일만 있어요. 고르는 값은 모두 설정 창에.
# 계속하기 | 설정·안내서·도감 | 계약 포기·타이틀로
extends RefCounted

static func build(m) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim())
	var d := Kit.dialog("일시 정지", 320)
	var v: VBoxContainer = d.content
	v.add_theme_constant_override("separation", 8)
	var btns := Kit.vbox([], 8)
	btns.add_child(_btn("계속하기", func(): m.set_look(null), true))
	btns.add_child(_gap())
	btns.add_child(_btn("설정", func(): m.set_look("settings")))
	btns.add_child(_btn("안내서", func(): m.set_look("guide")))
	btns.add_child(_btn("도감", func(): m.set_look("codex")))
	btns.add_child(_gap())
	var give := _btn("계약 포기", func(): m.ask_confirm("계약을 포기하시겠습니까? 계약이 해지됩니다.", "네", func(): _give_up(m), "아니요"))
	give.add_theme_color_override("font_color", Color("#ff9a8a"))
	give.add_theme_color_override("font_hover_color", Color("#ff9a8a"))
	btns.add_child(give)
	btns.add_child(_btn("타이틀로", func(): m.go_title()))
	v.add_child(btns)
	root.add_child(d.root)
	_center(d.frame)
	return root

# 웹 oGiveUp 그대로: 낸 도장은 돌려받지 못하고 마지막 화면(final)으로 가요.
# main.give_up()은 지금 판을 지우고 타이틀로 가서 마지막 화면이 안 나와요. 그래서 여기서 웹과 같은 상태를 만들어요
static func _give_up(m) -> void:
	var run = m.run
	if run == null: return
	m.ui.look = null
	var np = m.core.nextPayment(run)
	var amt = np.amount if np != null else 0
	run.payment = {"short": max(0, amt - run.cash)}
	run.final = {"success": false, "score": 0, "stamps": run.stamps, "day": run.day, "short": run.payment.short, "body": ["계약을 포기했습니다. 낸 도장 값은 돌려받지 못합니다."]}
	run.phase = "final"
	m.after_action()

static func _btn(text: String, f: Callable, primary := false) -> Button:   # .pauseBtns button: 16px, 위아래 10
	var b := Kit.button(text, f, primary)
	b.add_theme_font_size_override("font_size", 16)
	b.custom_minimum_size.y = 42
	return b

static func _gap() -> Control:   # 무리 사이 8 px 더(웹 margin-top: 8px). 높이 0 + 상자 간격 8
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func _center(frame: Control) -> void:   # 웹 .dlg: 화면 한가운데
	frame.resized.connect(func(): frame.position = ((Vector2(1280, 720) - frame.size) / 2.0).floor())

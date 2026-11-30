# 화면 조각을 만드는 작은 도구 모음(회색 상자 단계). 색은 웹 프로토타입(prototype/index.html)의 값을 그대로 써요.
# 그림·연출은 아직 없어요. 화면마다 같은 모양을 쓰게 여기서만 만들어요.
class_name Kit
extends RefCounted

const BG := Color("#14121a")
const PANEL := Color("#1d1a24")
const PANEL_LINE := Color("#34303f")
const INK := Color("#0b0a10")
const TEXT := Color("#f1ece2")
const MUTED := Color("#a59fb3")
const SUB := Color("#c9c3d6")
const ACC := Color("#ffd25a")
const WARN := Color("#e5484d")
const GOOD := Color("#7ccf6a")
const BTN := Color("#2e2938")
const BTN_HOVER := Color("#3a3446")
const PRIMARY := Color("#6b4a12")
const PRIMARY_HOVER := Color("#82591a")
const WOOD := Color("#6b4a2a")
const DIM := Color(0.04, 0.035, 0.06, 0.78)

# 희귀도 테두리(R125): 일반 회색, 고급 녹색, 희귀 청색, 합침 보라, 유물 금색
const RARITY := {"일반": Color("#8f8a99"), "고급": Color("#5fae5a"), "희귀": Color("#4f8fd6"), "합침": Color("#9a6ad6"), "유물": Color("#d9a520")}

static var _font_bold: FontFile = null

static func bold_font() -> Font:
	if _font_bold == null: _font_bold = load("res://assets/fonts/NanumSquareOTF_acB.otf")
	return _font_bold

static func box(color: Color, line: Color = PANEL_LINE, width: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = line
	s.set_border_width_all(width)
	s.set_content_margin_all(8)
	return s

# 자리 잡은 판(웹의 .panel). rect 는 부모 기준 좌표
static func panel(rect: Rect2, color: Color = PANEL, line: Color = PANEL_LINE) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	p.add_theme_stylebox_override("panel", box(color, line))
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p

static func label(text: String, size: int = 14, color: Color = TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold: l.add_theme_font_override("font", bold_font())
	return l

# 여러 줄 글(줄바꿈). width 를 주면 그 폭에서 접어요
static func para(text: String, width: float = 0.0, size: int = 14, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if width > 0: l.custom_minimum_size.x = width
	return l

# 굵은 글·색을 섞을 때: [b], [color=#ffd25a] 같은 BBCode
static func rich(bbcode: String, width: float = 0.0, size: int = 14) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = bbcode
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_font_override("bold_font", bold_font())
	r.add_theme_color_override("default_color", TEXT)
	if width > 0: r.custom_minimum_size.x = width
	else: r.autowrap_mode = TextServer.AUTOWRAP_OFF
	return r

static func button(text: String, on_press: Callable, primary: bool = false, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", bold_font())
	b.add_theme_font_size_override("font_size", 14)
	var base := PRIMARY if primary else BTN
	var hov := PRIMARY_HOVER if primary else BTN_HOVER
	b.add_theme_stylebox_override("normal", box(base, INK))
	b.add_theme_stylebox_override("hover", box(hov, INK))
	b.add_theme_stylebox_override("pressed", box(base.darkened(0.2), INK))
	b.add_theme_stylebox_override("disabled", box(Color("#1f1c26"), INK))
	b.add_theme_color_override("font_color", Color("#fff4c2") if primary else TEXT)
	b.add_theme_color_override("font_disabled_color", Color("#5d5868"))
	if on_press.is_valid(): b.pressed.connect(on_press)
	return b

static func hbox(children: Array = [], gap: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap)
	for c in children: h.add_child(c)
	return h

static func vbox(children: Array = [], gap: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap)
	for c in children: v.add_child(c)
	return v

# 화면 전체를 덮는 어두운 바탕(창 뒤). 클릭이 아래로 새지 않아요
static func dim(color: Color = DIM) -> ColorRect:
	var d := ColorRect.new()
	d.color = color
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	return d

# 나무 틀 창(웹의 .dlg). 가운데 정렬. content 에 내용을 넣어요. 돌려주는 것: {root, content}
static func dialog(title: String, width: float = 640.0, top: float = -1.0) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := PanelContainer.new()
	var s := box(PANEL, INK)
	s.set_content_margin_all(22)
	s.content_margin_left = 28
	s.content_margin_right = 28
	s.shadow_color = Color(0.02, 0.016, 0.03, 0.6)
	s.shadow_offset = Vector2(8, 8)
	s.shadow_size = 0
	frame.add_theme_stylebox_override("panel", s)
	frame.custom_minimum_size.x = width
	var v := vbox([], 10)
	if title != "":
		var t := label(title, 22, ACC, true)
		v.add_child(t)
	frame.add_child(v)
	root.add_child(frame)
	frame.position = Vector2((1280 - width) / 2.0, 60 if top < 0 else top)
	return {"root": root, "content": v, "frame": frame}

static func clear(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()

static func fmt(n) -> String:   # 1,234 처럼 세 자리 쉼표
	var neg: bool = n < 0
	var s := str(abs(int(n)))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if neg else "") + s + out

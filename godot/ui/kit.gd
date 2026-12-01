# 화면 조각을 만드는 도구 모음. 색과 틀은 웹 프로토타입(prototype/index.html)의 CSS 값을 그대로 써요.
# 픽셀 틀(2026-11-29 CSS): 2 px 점, 모서리 한 점 깎기, 위·왼쪽 빛, 아래·오른쪽 그늘, 흐린 그림자 없음.
# 화면마다 같은 모양을 쓰게 여기서만 만들어요. 그림은 Spr(ui/spr.gd), 글꼴은 Galmuri11.
class_name Kit
extends RefCounted

const BG := Color("#14121a")
const PANEL := Color("#1d1a24")
const PANEL_LINE := Color("#34303f")
const INK := Color("#0b0a10")
const STONE := Color("#0f0d14")       # .panel 바깥 먹선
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
const DIM := Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.82)   # .dim

# 희귀도 테두리(R125, CSS data-rar): 일반 회색, 고급 녹색, 희귀 청색, 합침 보라, 유물 금색
const RARITY := {"일반": Color("#7c7889"), "고급": Color("#4f9a4a"), "희귀": Color("#3d7fd9"), "합침": Color("#9b6fd6"), "유물": Color("#d9a62a")}

static var _font_bold: Font = null
static var _font_reg: Font = null

static func bold_font() -> Font:
	if _font_bold == null: _font_bold = load("res://assets/fonts/Galmuri11-Bold.ttf")
	return _font_bold

static func reg_font() -> Font:
	if _font_reg == null: _font_reg = load("res://assets/fonts/Galmuri11.ttf")
	return _font_reg

# 글꼴에 없는 글자는 보통 굵기 Galmuri11로 그려요(웹 브라우저가 다른 글꼴로 대신 그리는 것과 같게).
# 굵은 Galmuri11에는 '−'(U+2212)가 없고, Press Start 2P에는 한글이 없어요. load 는 같은 자원을 돌려주니 한 번만 걸면 모든 화면에 닿아요.
# main._ready 가 맨 처음 불러요
# Kit 의 static 변수가 글꼴을 붙들고 있어서, 다른 파일이 load 해도 같은 자원(대신 글꼴이 걸린 것)을 받아요
static func setup_fallbacks() -> void:
	var reg: Font = reg_font()
	for f in [bold_font(), px_font()]:
		if f != reg and not f.fallbacks.has(reg):
			var fb: Array[Font] = [reg]
			f.fallbacks = fb

# 숫자 글꼴(웹 .px = Press Start 2P). 파일이 없으면 Galmuri11 보통 굵기
static var _font_px: Font = null

static func px_font() -> Font:
	if _font_px == null:
		_font_px = load("res://assets/fonts/PressStart2P-Regular.ttf") if ResourceLoader.exists("res://assets/fonts/PressStart2P-Regular.ttf") else reg_font()
	return _font_px

# ---------- 픽셀 틀 ----------
# CSS 의 border + 여러 겹 inset box-shadow + clip-path(모서리 깎기) + 딱 떨어지는 그림자를 사각형으로 그려요.
# layers 는 아래에서 위 차례(CSS box-shadow 목록을 거꾸로 적어요): ["tl", 두께, 색] 위·왼쪽 띠, ["br", …] 아래·오른쪽 띠, ["ring", …] 네 변.
# 모두 테두리 안쪽 가장자리에서부터 그려요. StyleBoxFlat 과 자주 쓰는 이름(bg_color, border_color, set_border_width_all …)이 같아서 바꿔 끼워도 돼요.
class PixBox extends StyleBox:
	var bg_color := Color(0, 0, 0, 0)
	var border_color := Color(0, 0, 0, 0)
	var line_w := 0
	var cut := 2
	var layers: Array = []
	var shadow_color := Color(0, 0, 0, 0)
	var shadow_offset := Vector2.ZERO
	var shadow_size := 0                  # 쓰지 않음(StyleBoxFlat 과 이름만 맞춤)
	var dy := 0.0                         # 누른 단추: 1 px 아래로

	func set_border_width_all(w: int) -> void:
		line_w = w
		emit_changed()

	func set_corner_radius_all(_r: int) -> void:
		pass

	func copy() -> PixBox:   # duplicate() 는 스크립트 값을 옮기지 않아서 손으로 베껴요
		var s := PixBox.new()
		s.bg_color = bg_color
		s.border_color = border_color
		s.line_w = line_w
		s.cut = cut
		s.layers = layers.duplicate(true)
		s.shadow_color = shadow_color
		s.shadow_offset = shadow_offset
		s.dy = dy
		s.content_margin_left = content_margin_left
		s.content_margin_right = content_margin_right
		s.content_margin_top = content_margin_top
		s.content_margin_bottom = content_margin_bottom
		return s

	func _draw(ci: RID, rect: Rect2) -> void:
		var r := rect
		r.position.y += dy
		if shadow_color.a > 0.0: _cut_rect(ci, Rect2(r.position + shadow_offset, r.size), shadow_color, 0)
		var inner := r.grow(-line_w)
		if bg_color.a > 0.0: _cut_rect(ci, inner, bg_color, maxi(0, cut - line_w))
		for L in layers:
			var w: float = L[1]
			var c: Color = L[2]
			if c.a <= 0.0: continue
			match String(L[0]):
				"tl":
					_rect(ci, Rect2(inner.position.x, inner.position.y, inner.size.x, w), c)
					_rect(ci, Rect2(inner.position.x, inner.position.y + w, w, inner.size.y - w), c)
				"br":
					_rect(ci, Rect2(inner.position.x, inner.end.y - w, inner.size.x, w), c)
					_rect(ci, Rect2(inner.end.x - w, inner.position.y, w, inner.size.y - w), c)
				"ring":
					_rect(ci, Rect2(inner.position.x, inner.position.y, inner.size.x, w), c)
					_rect(ci, Rect2(inner.position.x, inner.end.y - w, inner.size.x, w), c)
					_rect(ci, Rect2(inner.position.x, inner.position.y + w, w, inner.size.y - 2 * w), c)
					_rect(ci, Rect2(inner.end.x - w, inner.position.y + w, w, inner.size.y - 2 * w), c)
		if line_w > 0 and border_color.a > 0.0:
			var k: float = maxi(cut, 0)
			_rect(ci, Rect2(r.position.x + k, r.position.y, r.size.x - 2 * k, line_w), border_color)
			_rect(ci, Rect2(r.position.x + k, r.end.y - line_w, r.size.x - 2 * k, line_w), border_color)
			_rect(ci, Rect2(r.position.x, r.position.y + k, line_w, r.size.y - 2 * k), border_color)
			_rect(ci, Rect2(r.end.x - line_w, r.position.y + k, line_w, r.size.y - 2 * k), border_color)

	func _rect(ci: RID, r: Rect2, c: Color) -> void:
		if r.size.x > 0 and r.size.y > 0: RenderingServer.canvas_item_add_rect(ci, r, c)

	func _cut_rect(ci: RID, r: Rect2, c: Color, k: int) -> void:
		if k <= 0:
			_rect(ci, r, c)
			return
		_rect(ci, Rect2(r.position.x + k, r.position.y, r.size.x - 2 * k, r.size.y), c)
		_rect(ci, Rect2(r.position.x, r.position.y + k, k, r.size.y - 2 * k), c)
		_rect(ci, Rect2(r.end.x - k, r.position.y + k, k, r.size.y - 2 * k), c)

# 픽셀 틀 하나. 안쪽 여백은 테두리 두께로 시작해요(필요하면 content_margin_* 을 고쳐요)
static func pix(bg: Color, line: Color = INK, line_w: int = 2, layers: Array = [], cut: int = 2) -> PixBox:
	var s := PixBox.new()
	s.bg_color = bg
	s.border_color = line
	s.line_w = line_w
	s.layers = layers
	s.cut = cut
	s.set_content_margin_all(line_w)
	return s

const HI4 := Color(1.0, 244 / 255.0, 220 / 255.0, 0.04)
const BEVEL_HI := Color(1.0, 244 / 255.0, 220 / 255.0, 0.07)
const BEVEL_LO := Color(0, 0, 0, 0.35)

# .panel: 어두운 돌판. 바깥 먹선, 안쪽 한 겹(#26222e), 위·왼쪽만 살짝 밝게, 모서리 깎기
static func panel_style(bg: Color = PANEL, line: Color = STONE) -> PixBox:
	return pix(bg, line, 2, [["tl", 4, HI4], ["ring", 2, Color("#26222e")]])

# .panel[data-rar]: 희귀도 테두리 판(안쪽 한 겹 없이)
static func rar_style(rar: Color, bg: Color = PANEL) -> PixBox:
	return pix(bg, rar, 2, [["tl", 4, HI4]])

# var(--bevel) 만 두른 돌판(.cday, .suChip, .charPick)
static func bevel_style(bg: Color, line: Color = STONE) -> PixBox:
	return pix(bg, line, 2, [["br", 2, BEVEL_LO], ["tl", 2, BEVEL_HI]])

# 나무 틀 창(.dlg). kind: "scene"(장면 창), "look"(보기 창, 한 층 위), "modal"(확인 창, 가장 위)
static func dlg_style(kind: String = "scene") -> PixBox:
	var s: PixBox
	match kind:
		"look":
			s = pix(PANEL, INK, 2, [["tl", 6, Color(1.0, 244 / 255.0, 220 / 255.0, 0.05)], ["ring", 4, Color("#2a1c12")], ["ring", 2, Color("#8a6a3a")]], 0)
			s.shadow_color = Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.7)
			s.shadow_offset = Vector2(10, 10)
		"modal":
			s = pix(PANEL, INK, 2, [["ring", 4, Color("#2a1c12")], ["ring", 2, Color("#a8781c")]], 0)
			s.shadow_color = Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.75)
			s.shadow_offset = Vector2(10, 10)
		_:
			s = pix(PANEL, INK, 2, [["tl", 6, HI4], ["ring", 4, Color("#2a1c12")], ["ring", 2, WOOD]], 0)
			s.shadow_color = Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.6)
			s.shadow_offset = Vector2(8, 8)
	s.content_margin_left = 30   # 테두리 2 + 안쪽 28
	s.content_margin_right = 30
	s.content_margin_top = 24    # 테두리 2 + 안쪽 22
	s.content_margin_bottom = 24
	return s

# 안내 상자(.forkCoach, #coachBox): 금빛 테, 안쪽 먹빛 한 겹, 딱 떨어지는 그림자
static func coach_style() -> PixBox:
	var s := pix(Color("#2a2418"), ACC, 2, [["ring", 2, Color("#3a2608")]], 0)
	s.shadow_color = Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.6)
	s.shadow_offset = Vector2(6, 6)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s

# 단추 틀(button): kind "normal" | "primary" | "danger"(위험 단추가 눌릴 때·붉게 켜진 올라가기) | "icon"(.ibtn) | "on"(켜진 단추, .uslot.on 같은 금빛)
# state "normal" | "hover" | "pressed" | "disabled"
static func btn_style(kind: String = "normal", state: String = "normal") -> PixBox:
	var bg := BTN
	var hi := Color("#4a4458")
	var lo := Color("#1a1720")
	match kind:
		"primary", "on":
			bg = PRIMARY; hi = Color("#c9a227"); lo = Color("#3a2608")
			if state == "hover": bg = PRIMARY_HOVER; hi = Color("#f2c14e")
			elif state == "pressed": hi = Color("#3a2608"); lo = Color("#a8781c")
		"danger":
			bg = Color("#3a1a1c"); hi = Color("#c4432b"); lo = Color("#1a0c0e")
			if state == "pressed": hi = Color("#1a0c0e"); lo = Color("#c4432b")
		"icon":
			bg = Color("#26222e"); hi = Color("#3a3546"); lo = Color("#15121b")
			if state == "hover": bg = Color("#34303f"); hi = Color("#6f6880"); lo = Color("#1a1720")
			elif state == "pressed": bg = Color("#34303f"); hi = Color("#1a1720"); lo = Color("#3a3446")
		_:
			if state == "hover": bg = BTN_HOVER; hi = Color("#6f6880")
			elif state == "pressed": hi = Color("#1a1720"); lo = Color("#3a3446")
	var s: PixBox
	if state == "disabled": s = pix(Color("#1f1c26"), INK, 2, [])
	else: s = pix(bg, INK, 2, [["br", 2, lo], ["tl", 2, hi]])
	s.content_margin_left = 14    # 테두리 2 + 안쪽 12
	s.content_margin_right = 14
	s.content_margin_top = 8      # 테두리 2 + 안쪽 6
	s.content_margin_bottom = 8
	if state == "pressed" and kind != "icon":   # 누르면 1 px 내려가요
		s.dy = 1
		s.content_margin_top = 9
		s.content_margin_bottom = 7
	return s

# 단추에 픽셀 틀과 글자색을 입혀요. pad 를 주면 안쪽 여백(가로, 세로)을 바꿔요(예: .pauseBtns 16·10)
static func style_button(b: Button, kind: String = "normal", pad: Vector2 = Vector2(-1, -1)) -> void:
	for st in ["normal", "hover", "pressed", "disabled"]:
		var s := btn_style(kind, st)
		if pad.x >= 0:
			s.content_margin_left = pad.x + 2
			s.content_margin_right = pad.x + 2
		if pad.y >= 0:
			s.content_margin_top = pad.y + 2 + (1 if st == "pressed" and kind != "icon" else 0)
			s.content_margin_bottom = pad.y + 2 - (1 if st == "pressed" and kind != "icon" else 0)
		b.add_theme_stylebox_override(st, s)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover_pressed", b.get_theme_stylebox("pressed"))
	var fc := TEXT
	var fh := Color("#fff4dc")
	if kind == "primary" or kind == "on":
		fc = Color("#fff4c2"); fh = Color("#fffbe6")
	b.add_theme_color_override("font_color", fc)
	b.add_theme_color_override("font_hover_color", fh)
	b.add_theme_color_override("font_pressed_color", fh)
	b.add_theme_color_override("font_hover_pressed_color", fh)
	b.add_theme_color_override("font_focus_color", fc)
	b.add_theme_color_override("font_disabled_color", Color("#5d5868"))

# 자리 잡은 판(웹의 .panel). rect 는 부모 기준 좌표. 기본 색이면 .panel 틀(먹선 + 안쪽 한 겹), 색을 주면 그 바탕·테두리
static func panel(rect: Rect2, color: Color = PANEL, line: Color = PANEL_LINE) -> Panel:
	var p := Panel.new()
	p.position = rect.position
	p.size = rect.size
	var s: PixBox
	if line == PANEL_LINE: s = panel_style(color)
	else: s = pix(color, line, 2, [["tl", 4, HI4]])
	s.set_content_margin_all(8)
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p

# 평평한 상자(StyleBoxFlat). 예전부터 쓰던 꼴이라 그대로 둬요. 웹 틀을 맞추려면 pix·panel_style·btn_style 을 써요
static func box(color: Color, line: Color = PANEL_LINE, width: int = 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = line
	s.set_border_width_all(width)
	s.set_content_margin_all(8)
	return s

static func label(text: String, size: int = 14, color: Color = TEXT, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold: l.add_theme_font_override("font", bold_font())
	return l

# 줄 높이(CSS line-height px)를 맞춘 글. 글꼴 높이를 빼고 남는 만큼 줄 사이를 벌려요
static func line_h(l: Control, size: int, lh: int) -> void:
	var f: Font = null
	if l is Label: f = l.get_theme_font("font") if l.has_theme_font_override("font") else reg_font()
	elif l is RichTextLabel: f = l.get_theme_font("normal_font") if l.has_theme_font_override("normal_font") else reg_font()
	var extra := maxi(0, lh - int(ceil(f.get_height(size)))) if f != null else maxi(0, lh - size)
	if l is Label: l.add_theme_constant_override("line_spacing", extra)
	elif l is RichTextLabel: l.add_theme_constant_override("line_separation", extra)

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

# .dlg h2: 21 px 금빛, 아래로 먹빛 그림자 2 px
static func h2(text: String, size: int = 21) -> Label:
	var l := label(text, size, ACC, true)
	l.add_theme_color_override("font_shadow_color", Color("#3a2608"))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 0)
	return l

# .dlg h3: 14 px 흐린 굵은 글. top·bottom 은 위아래 여백(CSS margin 8 0 4)
static func h3(text: String, top: int = 8, bottom: int = 4) -> Control:
	var v := vbox([], 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gap(v, top)
	v.add_child(label(text, 14, MUTED, true))
	gap(v, bottom)
	return v

# .note: 12 px 흐린 글
static func note(text: String, width: float = 0.0) -> Label:
	return para(text, width, 12, MUTED)

static func gap(v: Control, h: int) -> void:
	if h <= 0: return
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)

# .badge: 12 px 굵은 꼬리표. gold 면 금빛(.badge.gold)
static func badge(text: String, gold: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	var s := pix(Color("#3a3220") if gold else Color("#3a0f14"), Color("#a8781c") if gold else Color("#c4432b"), 2, [], 0)
	s.content_margin_left = 7
	s.content_margin_right = 7
	s.content_margin_top = 2
	s.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := label(text, 12, ACC if gold else TEXT, true)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return p

# 그림 한 장을 px×px 로(웹 iconHtml(name, px)). 그림이 없으면 빈 자리
static func icon(name: String, px: int) -> TextureRect:
	var r := TextureRect.new()
	r.texture = Spr.tex(name)
	r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = Vector2(px, px)
	r.size = Vector2(px, px)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return r

static func button(text: String, on_press: Callable, primary: bool = false, disabled: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", bold_font())
	b.add_theme_font_size_override("font_size", 14)
	style_button(b, "primary" if primary else "normal")
	if on_press.is_valid(): b.pressed.connect(on_press)
	return b

static func hbox(children: Array = [], gap_px: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", gap_px)
	for c in children: h.add_child(c)
	return h

static func vbox(children: Array = [], gap_px: int = 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", gap_px)
	for c in children: v.add_child(c)
	return v

# 화면 전체를 덮는 어두운 바탕(창 뒤, 웹 .dim). 클릭이 아래로 새지 않아요
static func dim(color: Color = DIM) -> ColorRect:
	var d := ColorRect.new()
	d.color = color
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	return d

# 나무 틀 창(웹의 .dlg). content 에 내용을 넣어요. 돌려주는 것: {root, content, frame, title}
# top 을 주지 않으면 웹처럼 화면 한가운데. look=true 면 보기 창 틀(#look .dlg, 한 층 위)
static func dialog(title: String, width: float = 640.0, top: float = -1.0, look: bool = false) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", dlg_style("look" if look else "scene"))
	frame.custom_minimum_size.x = width
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := vbox([], 10)
	var t: Label = null
	if title != "":
		t = h2(title)
		v.add_child(t)
	frame.add_child(v)
	root.add_child(frame)
	frame.minimum_size_changed.connect(frame.reset_size)   # 글이 접히며 잠깐 커졌던 크기가 남지 않게
	if top < 0:
		frame.position = Vector2((1280 - width) / 2.0, 60)
		center(frame)
	else:
		frame.position = Vector2((1280 - width) / 2.0, top)
	return {"root": root, "content": v, "frame": frame, "title": t}

# 창을 화면 한가운데에(웹 .dlg: left 50%, top 50%, translate -50%). cy 를 주면 그 높이가 가운데(판 안 장면은 390)
static func center(frame: Control, cy: float = 360.0) -> void:
	var f := func(): frame.position = Vector2(floorf((1280 - frame.size.x) / 2.0), floorf(cy - frame.size.y / 2.0))
	frame.resized.connect(f)
	if not frame.minimum_size_changed.is_connected(frame.reset_size): frame.minimum_size_changed.connect(frame.reset_size)
	f.call()

# ---------- 두루마리 막대·밀대 ----------
# #stage ::-webkit-scrollbar: 폭 10, 바탕 #14121a, 손잡이 #4a4458(먹빛 2 px 테, 위·왼쪽 빛)
static func style_scroll(sc: ScrollContainer) -> void:
	var vb := sc.get_v_scroll_bar()
	var track := pix(BG, BG, 0, [], 0)
	track.set_content_margin_all(0)
	var grab := pix(Color("#4a4458"), BG, 2, [["tl", 2, Color("#6f6880")]], 0)
	grab.set_content_margin_all(0)
	var grab_h := pix(Color("#5d5868"), BG, 2, [["tl", 2, Color("#6f6880")]], 0)
	grab_h.set_content_margin_all(0)
	vb.add_theme_stylebox_override("scroll", track)
	vb.add_theme_stylebox_override("scroll_focus", track)
	vb.add_theme_stylebox_override("grabber", grab)
	vb.add_theme_stylebox_override("grabber_highlight", grab_h)
	vb.add_theme_stylebox_override("grabber_pressed", grab_h)
	vb.custom_minimum_size.x = 10

static var _thumb: ImageTexture = null

# .setCtl input[type=range]: 높이 12 홈, 손잡이 12×20 금빛(먹선, 아래·오른쪽 그늘)
static func style_slider(s: HSlider) -> void:
	var track := pix(Color("#0f0d14"), INK, 2, [["tl", 2, Color(0, 0, 0, 0.6)]], 0)
	track.set_content_margin_all(0)
	track.content_margin_top = 6
	track.content_margin_bottom = 6
	s.add_theme_stylebox_override("slider", track)
	var empty := StyleBoxEmpty.new()
	s.add_theme_stylebox_override("grabber_area", empty)
	s.add_theme_stylebox_override("grabber_area_highlight", empty)
	if _thumb == null:
		var img := Image.create(12, 20, false, Image.FORMAT_RGBA8)
		img.fill(INK)
		img.fill_rect(Rect2i(2, 2, 8, 16), ACC)
		img.fill_rect(Rect2i(8, 2, 2, 16), Color("#a8781c"))
		img.fill_rect(Rect2i(2, 16, 8, 2), Color("#a8781c"))
		_thumb = ImageTexture.create_from_image(img)
	s.add_theme_icon_override("grabber", _thumb)
	s.add_theme_icon_override("grabber_highlight", _thumb)
	s.add_theme_icon_override("grabber_disabled", _thumb)
	s.add_theme_constant_override("center_grabber", 1)

# ---------- 용어 설명 말풍선(#termTip) ----------
# 말에 마우스를 올리면 그 말 아래에 떠요(판 위 숫자를 가리지 않게). 화면 밖으로 나가면 위로
static var _tip: Control = null

static func tip(c: Control, head: String, body: String) -> void:   # 다시 부르면 글만 바꿔요
	c.set_meta("tip_head", head)
	c.set_meta("tip_body", body)
	if c.has_meta("tip_on"): return
	c.set_meta("tip_on", true)
	if c.mouse_filter == Control.MOUSE_FILTER_IGNORE: c.mouse_filter = Control.MOUSE_FILTER_PASS
	if c.mouse_default_cursor_shape == Control.CURSOR_ARROW: c.mouse_default_cursor_shape = Control.CURSOR_HELP
	c.mouse_entered.connect(func(): _show_tip(c, String(c.get_meta("tip_head", "")), String(c.get_meta("tip_body", ""))))
	c.mouse_exited.connect(func(): hide_tip())
	c.tree_exiting.connect(func(): hide_tip())

# 웹 data-term: core TEXT.terms 의 풀이를 말풍선으로
static func term(c: Control, core, word: String) -> void:
	var t = core.TEXT.get("terms", {}).get(word)
	if t == null: return
	tip(c, word, String(t))

static func hide_tip() -> void:
	if _tip != null and is_instance_valid(_tip): _tip.queue_free()
	_tip = null

static func _show_tip(c: Control, head: String, body: String) -> void:
	hide_tip()
	if not c.is_inside_tree(): return
	var p := PanelContainer.new()
	var s := pix(PANEL, INK, 2, [["ring", 2, Color("#a8781c")]], 0)
	s.shadow_color = Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.7)
	s.shadow_offset = Vector2(4, 4)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var r := rich(("[b]" + head.replace("[", "[lb]") + "[/b]\n" if head != "" else "") + body.replace("[", "[lb]"), 0, 12)
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var w: float = minf(272.0, reg_font().get_string_size(body, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 4)
	w = maxf(w, bold_font().get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 4)
	r.custom_minimum_size.x = minf(272.0, w)
	line_h(r, 12, 19)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(r)
	p.z_index = 100
	c.get_tree().root.add_child(p)
	_tip = p
	var place := func():
		if not is_instance_valid(c) or not c.is_inside_tree(): return
		var cr := c.get_global_rect()
		var x := cr.position.x
		var y := cr.end.y + 6
		if x + p.size.x > 1270: x = 1270 - p.size.x
		if y + p.size.y > 712: y = cr.position.y - p.size.y - 6
		p.position = Vector2(maxf(4, x), maxf(4, y))
	p.resized.connect(place)
	place.call()

# 말에 점선 밑줄([data-term] .lbl: underline dotted #6b6578)
static func dot_under(l: Label) -> void:
	var d := DotLine.new()
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_child(d)

class DotLine extends Control:
	func _draw() -> void:
		var l := get_parent() as Label
		if l == null: return
		var f: Font = l.get_theme_font("font")
		var fs: int = l.get_theme_font_size("font_size")
		var w: float = f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y: float = floorf((size.y + fs) / 2.0) + 2
		var x := 0.0
		while x < w:
			draw_rect(Rect2(x, y, 1, 1), Color("#6b6578"))
			x += 2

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

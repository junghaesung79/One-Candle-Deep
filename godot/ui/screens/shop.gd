# 밤 상점(심 씨 가게). 웹 prototype/src/ui.js 의 toolCardFace·shopHtml·pqTabsHtml·buyTool·goNextDay 와 index.html 의 .shopDlg·.tcard·.pqView 를 옮긴 것.
# 판매대 뒤 심 씨, 판매대 위에 세운 도구 카드, 오른쪽 끝 등불 아래 도 씨 평상. 아래는 가진 것 | 설명·합치기·단추.
# 픽셀 틀(먹선, 모서리 한 점 깎기, 위·왼쪽 빛)·도구 카드·단추·탭·'처음' 안내 같은 그리기 도우미는 도 씨 평상(back_room.gd),
# 옛 연장함(box.gd), 도장 선물(gift.gd)도 같이 써요. 상인 방(v2.1 광산 안 상인)은 옮기지 않았어요.
extends RefCounted

const DLG := Rect2(100, 72, 1080, 636)    # 웹 .shopDlg 1080×636. #stage.page 에서 위 72 px(날짜 줄) 아래
const CARD := Vector2(176, 248)
const INK := Color("#0b0a10")
const INK2 := Color("#0f0d14")             # 바위 판(.panel) 바깥 선
const WARN_T := Color("#ff8a7a")
const PAPER := Color("#efe7d6")
const PAPER_INK := Color("#1a120b")
const PAPER_WHO := Color("#6b4a2a")
const SHADOW := Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.6)
const SHADOW5 := Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.5)
# 희귀도 테두리(웹 .tcard[data-rar] --rc, 그림 창 --rt). 일반 회색, 고급 녹색, 희귀 청색, 합침 보라, 유물 금색(R125)
const RC := {"일반": Color("#7c7889"), "고급": Color("#4f9a4a"), "희귀": Color("#3d7fd9"), "합침": Color("#9b6fd6"), "유물": Color("#d9a62a")}
const RT := {"일반": Color("#2a2633"), "고급": Color("#1f3a24"), "희귀": Color("#16284a"), "합침": Color("#2e1f44"), "유물": Color("#3a2e10")}
const CONS_RC := Color("#c9b49c")
const CONS_RT := Color("#2e2618")
# 단추 빛깔(웹 #stage button / button.primary). 누르면 빛과 그늘이 뒤집혀요
const PAL_BTN := {"bg": Color("#2e2938"), "hi": Color("#4a4458"), "lo": Color("#1a1720"), "fg": Color("#f1ece2"),
	"bg_h": Color("#3a3446"), "hi_h": Color("#6f6880"), "lo_h": Color("#1a1720"), "fg_h": Color("#fff4dc"),
	"hi_p": Color("#1a1720"), "lo_p": Color("#3a3446"), "bg_d": Color("#1f1c26"), "fg_d": Color("#5d5868")}
const PAL_PRI := {"bg": Color("#6b4a12"), "hi": Color("#c9a227"), "lo": Color("#3a2608"), "fg": Color("#fff4c2"),
	"bg_h": Color("#82591a"), "hi_h": Color("#f2c14e"), "lo_h": Color("#3a2608"), "fg_h": Color("#fffbe6"),
	"hi_p": Color("#3a2608"), "lo_p": Color("#a8781c"), "bg_d": Color("#1f1c26"), "fg_d": Color("#5d5868")}

# ================= 그리기 도우미 =================
# 사각형 몇 장으로 그리는 판. ops: ["r", rect, color] 채우기, ["ring", rect, w, color] 테, ["cut", rect, color] 모서리 깎은 2 px 먹선,
# ["bev", rect, w, hi, lo] 안쪽 위·왼쪽 빛과 아래·오른쪽 그늘, ["tex", texture, rect, modulate], ["poly", points, color], ["dash", rect, color] 점선 테
class Pix extends Control:
	var ops: Array = []
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		for o in ops: op(o)
		paint()
	func paint() -> void:
		pass
	func op(o: Array) -> void:
		match o[0]:
			"r": draw_rect(o[1], o[2])
			"ring": ring(o[1], o[2], o[3])
			"cut": cut(o[1], o[2])
			"bev": bev(o[1], o[2], o[3], o[4])
			"tex":
				if o[1] != null: draw_texture_rect(o[1], o[2], false, o[3] if o.size() > 3 else Color.WHITE)
			"poly": draw_colored_polygon(o[1], o[2])
			"dash": dash(o[1], o[2])
	func ring(r: Rect2, w: float, c: Color) -> void:
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, w), c)
		draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), c)
		draw_rect(Rect2(r.position.x, r.position.y + w, w, r.size.y - 2 * w), c)
		draw_rect(Rect2(r.end.x - w, r.position.y + w, w, r.size.y - 2 * w), c)
	func cut(r: Rect2, c: Color) -> void:   # clip-path 모서리 한 점 깎기: 네 귀퉁이 2×2 는 비워요
		draw_rect(Rect2(r.position.x + 2, r.position.y, r.size.x - 4, 2), c)
		draw_rect(Rect2(r.position.x + 2, r.end.y - 2, r.size.x - 4, 2), c)
		draw_rect(Rect2(r.position.x, r.position.y + 2, 2, r.size.y - 4), c)
		draw_rect(Rect2(r.end.x - 2, r.position.y + 2, 2, r.size.y - 4), c)
	func bev(r: Rect2, w: float, hi: Color, lo: Color) -> void:
		if lo.a > 0:
			draw_rect(Rect2(r.position.x, r.end.y - w, r.size.x, w), lo)
			draw_rect(Rect2(r.end.x - w, r.position.y, w, r.size.y), lo)
		if hi.a > 0:
			draw_rect(Rect2(r.position.x, r.position.y, r.size.x, w), hi)
			draw_rect(Rect2(r.position.x, r.position.y, w, r.size.y), hi)
	func dash(r: Rect2, c: Color) -> void:   # 2 px 점선 테(소모품)
		var x := r.position.x
		while x < r.end.x:
			draw_rect(Rect2(x, r.position.y, 2, 2), c)
			draw_rect(Rect2(x, r.end.y - 2, 2, 2), c)
			x += 4
		var y := r.position.y + 4
		while y < r.end.y - 2:
			draw_rect(Rect2(r.position.x, y, 2, 2), c)
			draw_rect(Rect2(r.end.x - 2, y, 2, 2), c)
			y += 4

# 단추 바탕(단추 뒤에 그려요, show_behind_parent). 상태는 단추에서 읽어요
class BtnBg extends Pix:
	var b: Button = null
	var pal: Dictionary = {}
	var coach := false        # 첫 계약 안내가 누르라고 빛내는 단추(웹 button.coachOn: 0.8초에 두 번 깜박)
	var on := false           # 켜진 단추(판돈 고름 등): primary 빛깔로
	func _process(_d: float) -> void:
		if coach: queue_redraw()
	func paint() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var P: Dictionary = pal
		var dm := b.get_draw_mode()
		var st := "d" if b.disabled else ("p" if dm == BaseButton.DRAW_PRESSED or dm == BaseButton.DRAW_HOVER_PRESSED else ("h" if dm == BaseButton.DRAW_HOVER else ""))
		var bg: Color = P.bg
		var hi: Color = P.hi
		var lo: Color = P.lo
		if st == "h":
			bg = P.bg_h; hi = P.hi_h; lo = P.lo_h
		elif st == "p":
			bg = P.bg_h if P.has("bg_h") else P.bg; hi = P.hi_p; lo = P.lo_p
		elif st == "d":
			bg = P.bg_d; hi = P.get("hi_d", Color(0, 0, 0, 0)); lo = Color(0, 0, 0, 0)
		if coach and st != "d":
			bg = Color("#9a6e1c") if (Time.get_ticks_msec() / 400) % 2 == 1 else Color("#6b4a12")
			hi = Color("#f2c14e"); lo = Color("#3a2608")
		draw_rect(r.grow(-2), bg)
		bev(r.grow(-2), 2, hi, lo)
		cut(r, P.get("ink", Color("#0b0a10")))

# 도구 카드 몸(웹 .tcard + toolCardFace). 마우스를 올리거나 고르면 8 px 떠오르고 테가 금빛이 돼요
class CardBody extends Pix:
	var rc := Color("#7c7889")
	var rt := Color("#2a2633")
	var lifted := false
	var gold := false
	var empty := false
	var unk := false
	var poor := false
	func paint() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if empty:
			draw_rect(r, Color(20 / 255.0, 18 / 255.0, 26 / 255.0, 0.6))
			ring(r, 2, Color("#0b0a10"))
			ring(r.grow(-2), 2, Color("#2a2633"))
			return
		draw_rect(Rect2(Vector2(4, 12 if lifted else 4), size), Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.5))
		draw_rect(r, Color("#241f2c"))
		var pb := r.grow(-2)
		bev(pb, 7, Color(1, 244 / 255.0, 220 / 255.0, 0.05), Color(0, 0, 0, 0))
		ring(pb, 5, Color("#15121b"))
		ring(pb, 3, Color("#ffd25a") if gold else rc)
		ring(r, 2, Color("#0b0a10"))
		# 희귀도 보석(45도 돌린 네모)
		var c := Vector2(158, 17)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(10, 0), c + Vector2(0, 10), c + Vector2(-10, 0)]), Color("#0b0a10"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(0, 7), c + Vector2(-7, 0)]), rc)
		var lt := Color(1, 1, 1, 0.35)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 0), c + Vector2(0, -7), c + Vector2(0, -5), c + Vector2(-5, 0)]), lt)
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(7, 0), c + Vector2(5, 0), c + Vector2(0, -5)]), lt)
		# 그림 창: 희귀도 빛이 도는 바탕 + 세로 결
		var a := Rect2(12, 32, 152, 76)
		draw_rect(a, rt)
		var x := a.position.x + 6
		while x < a.end.x:
			draw_rect(Rect2(x, a.position.y, 2, a.size.y), Color(1, 1, 1, 0.04))
			x += 8
		bev(a.grow(-2), 2, Color(0, 0, 0, 0.5), Color(1, 1, 1, 0.06))
		ring(a, 2, Color("#0b0a10"))
		# 나무 이름판
		draw_rect(Rect2(6, 112, 164, 24), Color("#3a2f24"))
		draw_rect(Rect2(6, 114, 164, 2), Color("#5a4a3a"))
		draw_rect(Rect2(6, 112, 164, 2), Color("#0b0a10"))
		draw_rect(Rect2(6, 134, 164, 2), Color("#0b0a10"))
		# 파인 설명 칸
		draw_rect(Rect2(12, 142, 152, 78), Color("#1a1620"))
		bev(Rect2(12, 142, 152, 78), 2, Color(0, 0, 0, 0.45), Color(0, 0, 0, 0))

# 카드 자리(누르는 곳). 몸(body)만 떠오르게 해서 아래 끝에서 마우스가 들락거려도 흔들리지 않아요
class CardHit extends Control:
	var body: CardBody = null
	var sel := false
	var hover_on := true
	var on_hover: Callable
	var on_click: Callable
	func _ready() -> void:
		mouse_entered.connect(_enter)
		mouse_exited.connect(_exit)
		_apply(false)
	func _enter() -> void:
		if on_hover.is_valid(): on_hover.call()
		if hover_on:
			_apply(true)
			var p := get_parent()
			if p != null and get_meta("raise", false): p.move_child(self, -1)   # 진열이 넷이면 겹친 카드가 올라와요
	func _exit() -> void:
		_apply(false)
	func _apply(h: bool) -> void:
		if body == null: return
		var up := sel or (h and hover_on)
		body.lifted = up
		body.gold = up
		body.position.y = -8 if up else 0
		body.queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and on_click.is_valid():
			accept_event()
			on_click.call()

# 평상 문(웹 .pqView): 마우스를 올리면 간판이 금빛, 불빛이 밝아져요
class PqView extends Pix:
	var shut := false
	var hov := false
	var glow: TextureRect = null
	func paint() -> void:
		# 간판
		var s := Rect2(13, 0, 44, 20)
		if hov: ring(s.grow(2), 2, Color("#ffd25a"))
		else: draw_rect(Rect2(s.position + Vector2(2, 2), s.size), Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.5))
		draw_rect(s, Color("#5a3d28"))
		draw_rect(Rect2(15, 2, 40, 2), Color("#8a5f38"))
		ring(s, 2, Color("#0b0a10"))
	func set_hov(h: bool) -> void:
		hov = h
		if glow != null: glow.modulate = Color(1.5, 1.5, 1.5) if h else Color.WHITE
		for c in get_children():
			if c.has_meta("sign"): c.add_theme_color_override("font_color", Color("#ffd25a") if h else Color("#efe7d6"))
		queue_redraw()

# ---------- 단추 ----------
# 웹 단추 모양(먹선, 모서리 깎기, 위·왼쪽 빛). pad: 안쪽 여백(가로, 세로)
static func btn(text: String, cb: Callable, primary: bool = false, disabled: bool = false, font_size: int = 14, pad: Vector2 = Vector2(12, 6), pal = null) -> Button:
	var b := Button.new()
	b.text = text
	b.disabled = disabled
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", Kit.bold_font())
	b.add_theme_font_size_override("font_size", font_size)
	var P: Dictionary = pal if pal is Dictionary else (PAL_PRI if primary else PAL_BTN)
	for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = pad.x + 2; e.content_margin_right = pad.x + 2
		e.content_margin_top = pad.y + 2; e.content_margin_bottom = pad.y + 2
		b.add_theme_stylebox_override(st, e)
	_btn_colors(b, P)
	var bg := BtnBg.new()
	bg.b = b
	bg.pal = P
	bg.name = "Bg"
	bg.show_behind_parent = true
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(bg)
	for sg in [b.mouse_entered, b.mouse_exited, b.button_down, b.button_up]: sg.connect(bg.queue_redraw)
	if cb.is_valid(): b.pressed.connect(cb)
	return b

static func _btn_colors(b: Button, P: Dictionary) -> void:
	b.add_theme_color_override("font_color", P.fg)
	b.add_theme_color_override("font_hover_color", P.fg_h)
	b.add_theme_color_override("font_pressed_color", P.fg_h)
	b.add_theme_color_override("font_hover_pressed_color", P.fg_h)
	b.add_theme_color_override("font_focus_color", P.fg)
	b.add_theme_color_override("font_disabled_color", P.fg_d)

# 켜진 단추(웹 .on: 판돈 고름 등)는 primary 빛깔로
static func btn_on(b: Button) -> void:
	var bg = b.get_node_or_null("Bg")
	if bg == null: return
	bg.pal = PAL_PRI
	_btn_colors(b, PAL_PRI)
	bg.queue_redraw()

# 첫 계약 안내가 누르라고 빛내는 단추(웹 button.coachOn)
static func coach_on(b: Button) -> void:
	var bg = b.get_node_or_null("Bg")
	if bg == null:
		Coach.mark(b)
		return
	bg.coach = true
	_btn_colors(b, {"fg": Color("#fff4c2"), "fg_h": Color("#fff4c2"), "fg_d": Color("#5d5868")})

# 그림 한 장(정수배, 점 그대로)
static func icon(name: String, px: float) -> TextureRect:
	var t := Spr.tex(name)
	var sc: float = px / float(t.get_width()) if t != null else 1.0
	var r := Spr.rect(name, sc)
	r.custom_minimum_size = Vector2(px, px * (t.get_height() / float(t.get_width()) if t != null else 1.0))
	r.size = r.custom_minimum_size
	r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN   # 줄 안에서도 늘어나지 않게
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r

# 숫자 글꼴(웹 .px: Press Start 2P). 한글 글자가 없어 숫자·기호에만 써요
static var _px_font: Font = null
static func px_font() -> Font:
	if _px_font == null: _px_font = load("res://assets/fonts/PressStart2P-Regular.ttf")
	return _px_font

static func px(c: Control) -> Control:   # Label·Button 글꼴을 숫자 글꼴로
	c.add_theme_font_override("font", px_font())
	return c

static func lab(text: String, sz: int, col: Color, bold: bool = false) -> Label:
	var l := Kit.label(text, sz, col, bold)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func at(c: Control, x: float, y: float, w: float = -1, h: float = -1) -> Control:
	c.position = Vector2(x, y)
	if w >= 0 and h >= 0: c.size = Vector2(w, h)
	return c

# 웹 .panel(바위 판): 바깥 먹선, 안쪽 돌 테, 위·왼쪽 빛. line 을 주면 그 색 테(희귀도·합치기)
static func stone(r: Rect2, bg: Color = Color("#1d1a24"), line = null, dotted: bool = false) -> Pix:
	var p := Pix.new()
	p.position = r.position
	p.size = r.size
	var z := Rect2(Vector2.ZERO, r.size)
	p.ops.append(["r", z.grow(-2), bg])
	p.ops.append(["bev", z.grow(-2), 4, Color(1, 244 / 255.0, 220 / 255.0, 0.04), Color(0, 0, 0, 0)])
	if line == null:
		p.ops.append(["ring", z.grow(-2), 2, Color("#26222e")])
		p.ops.append(["cut", z, INK2])
	elif dotted:
		p.ops.append(["dash", z, line])
	else:
		p.ops.append(["cut", z, line])
	return p

# 웹 .dlg(나무 틀 창): 먹선, 나무 테 두 겹, 아래·오른쪽으로 딱 떨어지는 그림자
# look: 보기 창(#look .dlg, 도 씨 평상)은 테가 한 단 밝고 그림자가 조금 더 길어요
static func dlg_frame(r: Rect2, line: Color = INK, look: bool = false) -> Pix:
	var p := Pix.new()
	p.position = r.position
	p.size = r.size
	var z := Rect2(Vector2.ZERO, r.size)
	var so := 10.0 if look else 8.0
	p.ops.append(["r", Rect2(so, so, r.size.x, r.size.y), Color(5 / 255.0, 4 / 255.0, 8 / 255.0, 0.7 if look else 0.6)])
	p.ops.append(["r", z, Color("#1d1a24")])
	p.ops.append(["bev", z.grow(-2), 6, Color(1, 244 / 255.0, 220 / 255.0, 0.05 if look else 0.04), Color(0, 0, 0, 0)])
	p.ops.append(["ring", z.grow(-2), 4, Color("#2a1c12")])
	p.ops.append(["ring", z.grow(-2), 2, Color("#8a6a3a") if look else Color("#6b4a2a")])
	p.ops.append(["ring", z, 2, line])
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	return p

# 내용에 맞춰 높이가 정해지는 창(웹 .dlg, 연장함·선물). cy: 창 가운데 높이(웹 top 50%), top: 창이 길 때 위 끝 한계.
# 돌려주는 것: {frame(Pix), content(VBox)}. 제목은 h2(21 px 금빛, 글자 그림자) + 아래 10 px
static func auto_dlg(root: Control, width: float, cy: float, top: float, title: Control = null) -> Dictionary:
	var frame := dlg_frame(Rect2(0, 0, width, 100))
	root.add_child(frame)
	var v := Kit.vbox([], 0)
	v.position = Vector2(30, 24)
	v.custom_minimum_size.x = width - 60
	frame.add_child(v)
	if title != null:
		v.add_child(title)
		var g := Control.new(); g.custom_minimum_size.y = 10
		v.add_child(g)
	v.resized.connect(func():
		var h: float = v.size.y + 48
		frame.size = Vector2(width, h)
		frame.ops = dlg_frame(Rect2(0, 0, width, h)).ops
		frame.queue_redraw()
		frame.position = Vector2(round((1280 - width) / 2.0), round(max(top, cy - h / 2.0))))
	return {"frame": frame, "content": v}

# 창 제목(웹 .dlg h2): 그림(있으면) + 글 + 붙임표
static func h2_title(text: String, ic: String = "", badge: String = "") -> HBoxContainer:
	var h := Kit.hbox([], 8)
	if ic != "": h.add_child(icon(ic, 32))
	var t := lab(text, 21, Kit.ACC, true)
	t.add_theme_color_override("font_shadow_color", Color("#3a2608"))
	t.add_theme_constant_override("shadow_offset_x", 2)
	t.add_theme_constant_override("shadow_offset_y", 2)
	t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(t)
	if badge != "": h.add_child(badge_label(badge))
	return h

# '처음' 안내를 내용에 맞춰 크기가 바뀌는 창 위에 얹어요
static func tip_attach(m, tip: Dictionary, frame: Control) -> void:
	var o := tip_overlay(m, tip, frame.size)
	frame.add_child(o)
	frame.resized.connect(func():   # 창 크기가 정해지면 어둠과 안내 자리를 맞춰요
		o.size = frame.size
		var d: Control = o.get_meta("dim")
		d.size = frame.size - Vector2(4, 4)
		var p: Control = o.get_meta("box")
		p.custom_minimum_size.x = frame.size.x - 48
		p.position.y = frame.size.y - 2 - 58 - p.size.y)

# 종이 말풍선(웹 .shopBub / .brBub): 누구(작은 갈색) + 말(굵은 먹색). tail: "left"(왼쪽 위 54) | "down"(아래 92)
static func paper_bubble(who: String, text: String, width: float, tail: String = "left") -> Control:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = PAPER
	s.border_color = INK
	s.set_border_width_all(2)
	s.content_margin_left = 12; s.content_margin_right = 12; s.content_margin_top = 10; s.content_margin_bottom = 10
	s.shadow_color = SHADOW
	s.shadow_offset = Vector2(4, 4)
	s.shadow_size = 0
	p.add_theme_stylebox_override("panel", s)
	p.custom_minimum_size.x = width
	var w := lab(who, 12, PAPER_WHO, true)
	var t := Kit.para(text, width - 24, 14, PAPER_INK)
	t.add_theme_font_override("font", Kit.bold_font())
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Kit.vbox([w, t], 0))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tl := Pix.new()   # 꼬리(먹선 세모). 컨테이너가 안쪽 여백(12, 10) 자리에 놓으니 그만큼 빼서 그려요
	p.add_child(tl)
	p.resized.connect(func():
		var o := Vector2(-12, -10)
		if tail == "left": tl.ops = [["poly", PackedVector2Array([o + Vector2(0, 56), o + Vector2(0, 68), o + Vector2(-6, 62)]), INK]]
		elif tail == "down": tl.ops = [["poly", PackedVector2Array([o + Vector2(94, p.size.y), o + Vector2(106, p.size.y), o + Vector2(100, p.size.y + 6)]), INK]]
		tl.queue_redraw())
	return p

# 상자 바탕: PanelContainer 뒤에 Pix 를 깔아요. 컨테이너가 Pix 를 안쪽 여백 자리에 놓으니 그만큼 빼고 그려요.
# pad: 안쪽 여백(왼쪽, 위, 오른쪽, 아래). mk: 상자 전체 사각형을 받아 ops 를 돌려주는 함수
static func backed(p: PanelContainer, pad: Array, mk: Callable) -> void:
	var e := StyleBoxEmpty.new()
	e.content_margin_left = pad[0]; e.content_margin_top = pad[1]; e.content_margin_right = pad[2]; e.content_margin_bottom = pad[3]
	p.add_theme_stylebox_override("panel", e)
	var bg := Pix.new()
	bg.show_behind_parent = true
	p.add_child(bg)
	p.resized.connect(func():
		bg.ops = mk.call(Rect2(Vector2(-pad[0], -pad[1]), p.size))
		bg.queue_redraw())

# 금고 칸(웹 .shopVault): 동전 그림 + 이름 + 금빛 숫자
static func vault_box(label: String, cash) -> Control:
	var h := Kit.hbox([icon("coins", 32), lab(label, 15, Kit.TEXT, true), px(lab(Kit.fmt(cash), 18, Kit.ACC))], 8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var p := PanelContainer.new()
	backed(p, [10, 6, 16, 6], func(z: Rect2): return [["r", z.grow(-2), Color("#1a1410")], ["bev", z.grow(-4), 4, Color(1, 244 / 255.0, 220 / 255.0, 0.05), Color(0, 0, 0, 0)], ["ring", z.grow(-2), 2, Color("#5a3d28")], ["cut", z, INK]])
	p.add_child(h)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	return p

# 제목 줄(웹 .dlg h2 + .h2sub + .badge): 곁말은 한 단 낮게, 제목은 금빛, 글자 그림자
static func h2_row(sub: String, title: String, badge: String = "") -> HBoxContainer:
	var h := Kit.hbox([], 0)
	var shadow := Color("#3a2608")
	if sub != "":
		var s := lab(sub, 16, Kit.SUB)
		s.add_theme_color_override("font_shadow_color", shadow)
		s.add_theme_constant_override("shadow_offset_x", 2)
		s.add_theme_constant_override("shadow_offset_y", 2)
		s.size_flags_vertical = Control.SIZE_SHRINK_END
		s.add_theme_constant_override("line_spacing", 0)
		h.add_child(s)
	var t := lab(title, 24, Kit.ACC, true)
	t.add_theme_color_override("font_shadow_color", shadow)
	t.add_theme_constant_override("shadow_offset_x", 2)
	t.add_theme_constant_override("shadow_offset_y", 2)
	h.add_child(t)
	if badge != "":
		var g := Control.new(); g.custom_minimum_size.x = 6
		h.add_child(g)
		h.add_child(badge_label(badge))
	return h

static func badge_label(text: String) -> Control:   # 웹 .badge
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("#3a0f14")
	s.border_color = Color("#c4432b")
	s.set_border_width_all(1)
	s.content_margin_left = 5; s.content_margin_right = 5; s.content_margin_top = 0; s.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", s)
	p.add_child(lab(text, 12, Kit.TEXT, true))
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p

# 흐린 색(웹 filter: saturate, brightness). 카드 몸 아래 모두에 같이 걸어요
static var _sat_shader: Shader = null
static func sat_mat(sat: float, bri: float) -> ShaderMaterial:
	if _sat_shader == null:
		_sat_shader = Shader.new()
		_sat_shader.code = "shader_type canvas_item;\nuniform float sat = 1.0;\nuniform float bri = 1.0;\nvoid fragment() {\n\tfloat l = dot(COLOR.rgb, vec3(0.2126, 0.7152, 0.0722));\n\tCOLOR.rgb = mix(vec3(l), COLOR.rgb, sat) * bri;\n}\n"
	var m := ShaderMaterial.new()
	m.shader = _sat_shader
	m.set_shader_parameter("sat", sat)
	m.set_shader_parameter("bri", bri)
	return m

static func share_mat(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasItem: c.use_parent_material = true
		share_mat(c)

# ================= 도구 카드(웹 .tcard + toolCardFace) =================
# t: 도구(또는 소모품) 사전. name: 이름판 글. unk: 아직 안 가져 본 도구(이름판 흐리게).
# o: {rc, rt, ax, cnt(소모품 묶음 ×n), poor, sold, sel, hover(떠오르기), raise(겹친 카드 올리기), on_click, on_hover}
static func tool_card(m, t, name: String, unk: bool, o: Dictionary = {}) -> CardHit:
	var hit := CardHit.new()
	hit.size = CARD
	hit.custom_minimum_size = CARD
	hit.mouse_filter = Control.MOUSE_FILTER_STOP
	var clickable: bool = o.get("on_click", Callable()).is_valid()
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
	var body := CardBody.new()
	body.size = CARD
	var rar = t.get("rarity") if t != null else null
	body.rc = o.get("rc", RC.get(rar, RC["일반"]))
	body.rt = o.get("rt", RT.get(rar, RT["일반"]))
	body.unk = unk
	body.poor = J.t(o.get("poor"))
	hit.body = body
	hit.sel = J.t(o.get("sel"))
	hit.hover_on = o.get("hover", true) and not body.poor and not J.t(o.get("sold"))
	hit.on_click = o.get("on_click", Callable())
	hit.on_hover = o.get("on_hover", Callable())
	if J.t(o.get("raise")): hit.set_meta("raise", true)
	hit.add_child(body)
	if t == null:   # 빈 자리
		body.empty = true
		var el := lab("빈 자리", 14, Color("#5d5868"))
		el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		body.add_child(at(el, 0, 0, CARD.x, CARD.y))
		hit.hover_on = false
		return hit
	# 종류 띠
	var ax := PanelContainer.new()
	var axs := StyleBoxFlat.new()
	axs.bg_color = Color("#15121b")
	axs.border_color = INK
	axs.set_border_width_all(2)
	axs.content_margin_left = 6; axs.content_margin_right = 6; axs.content_margin_top = 1; axs.content_margin_bottom = 1
	ax.add_theme_stylebox_override("panel", axs)
	ax.add_child(lab(String(o.get("ax", Meta.axisName(m, t))), 12, Kit.SUB))
	ax.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ax.position = Vector2(12, 10)
	body.add_child(ax)
	# 그림(4배)
	var ic := icon("icons." + String(J.or2(t.get("icon"), "")), 64)
	body.add_child(at(ic, 56, 38))
	if o.get("cnt") != null:
		var cn: Label = px(lab("×" + J.str_(o.cnt), 12, Color("#fff4c2")))
		cn.add_theme_color_override("font_shadow_color", INK)
		cn.add_theme_constant_override("shadow_offset_x", 2)
		cn.add_theme_constant_override("shadow_offset_y", 2)
		cn.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		body.add_child(at(cn, 100, 82, 56, 18))
	# 이름판
	var pl := lab(name, 14, Color("#8f86a3") if body.poor else (Kit.MUTED if unk else Color("#fff4dc")), true)
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pl.clip_text = true
	body.add_child(at(pl, 8, 114, 160, 20))
	# 설명
	var ds := Kit.para(String(t.desc), 140, 12, Color("#8f86a3") if body.poor else Color("#e9dfc8"))
	ds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ds.add_theme_constant_override("line_spacing", -2)
	var dclip := Control.new()
	dclip.clip_contents = true
	dclip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	at(dclip, 18, 145, 140, 72)
	ds.size = Vector2(140, 72)
	dclip.add_child(ds)
	body.add_child(dclip)
	if body.poor:
		body.material = sat_mat(0.55, 1.0)
		share_mat(body)
	if J.t(o.get("sold")):
		var stamp := PanelContainer.new()
		var ss := StyleBoxFlat.new()
		ss.bg_color = Color(26 / 255.0, 22 / 255.0, 32 / 255.0, 0.85)
		ss.border_color = Kit.WARN
		ss.set_border_width_all(3)
		ss.content_margin_top = 4; ss.content_margin_bottom = 4
		stamp.add_theme_stylebox_override("panel", ss)
		var stl := lab("팔렸습니다", 18, Kit.WARN, true)
		stl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stamp.add_child(stl)
		stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		at(stamp, 24, 152, 128, 36)
		stamp.pivot_offset = Vector2(64, 18)
		stamp.rotation_degrees = -10
		body.add_child(stamp)
		body.material = sat_mat(0.3, 0.6)
		share_mat(body)
	return hit

# ================= 상점 =================
static func build(m) -> Control:
	var run = m.run
	var C = m.core
	var BI = C.backInfo(run)
	if J.t(BI.live) and m.ui.get("sub") == null:   # 평상 판이 진행 중인 채로 이어하면 그 판으로(R169)
		m.ui.sub = "back"
		return load("res://ui/screens/back_room.gd").build(m)
	return build_page(m, false)

# under: 도 씨 평상 창 아래 깔리는 그림(안내·첫 만남은 띄우지 않아요)
static func build_page(m, under: bool) -> Control:
	var run = m.run
	var C = m.core
	var T = C.TEXT
	var S = run.shop
	var np = C.nextPayment(run)
	var BI = C.backInfo(run)
	var eve: bool = np != null and J.eq(np.day, run.day + 1)
	var root := page_root()
	page_dim(root, Kit.BG)
	var frame := dlg_frame(DLG, Color("#c4432b") if eve else INK)
	root.add_child(frame)
	var v := Kit.vbox([], 0)
	v.position = Vector2(24, 16)
	v.size = Vector2(1032, DLG.size.y - 34)
	frame.add_child(v)
	var tabs = tabs_row(m, "shop")
	if tabs != null:
		v.position.y -= 4
		v.add_child(tabs)
	# 머리: 제목·목표 한 줄 | 금고
	var head_l := Kit.vbox([h2_row("지상 · 밤 · ", "상인 심 씨", "내일 도장 찍는 날" if eve else ""), goal_line(m)], 2)
	head_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(Kit.hbox([head_l, vault_box("금고", run.cash)], 8))
	# '처음' 안내(강제): 남은 도장 모두 찍기 → 흐름 → 합치기 → 다른 물건 가운데 처음 만난 하나
	var PO = C.payOffInfo(run)
	var tip = null
	var sc = null
	if not under:
		if PO != null and J.t(PO.get("ok")): tip = tip_note(m, "payoff")
		if tip == null: tip = tip_note(m, "flow")
		if tip == null and not J.or2(S.get("fuse"), []).is_empty(): tip = tip_note(m, "fuse")
		if tip == null and J.t(S.get("rerolls")): tip = tip_note(m, "reroll")
		# 첫 계약 강제 안내(R146, coach.gd): 곽 씨 상자를 제목 아래에, '처음' 한 줄은 띄우지 않아요(같은 말을 두 번 하지 않게)
		sc = Coach.screen_tut(m)
		if sc != null:
			m.ui.tipPending = null
			tip = null
			var cgap := Control.new(); cgap.custom_minimum_size.y = 6
			v.add_child(cgap)
			v.add_child(Coach.screen_box(m, sc))
	# 설명 칸(가진 도구·카드에 마우스를 올리면 바뀜). 아래에서 자리에 넣어요
	var desc := Kit.rich("", 356, 12)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var note = m.ui.get("shopNote")
	if note != null and Time.get_ticks_msec() - int(note.at) < 5000: desc.text = note.h
	else: desc.text = "[color=#a59fb3]가진 도구에 마우스를 올리면 설명이 보입니다.[/color]"
	# 가게 장면: 벽 그림(2배), 판매대 뒤 심 씨, 말풍선, 판매대 위 카드, 오른쪽 끝 평상
	var g8 := Control.new(); g8.custom_minimum_size.y = 8
	v.add_child(g8)
	var scene := Pix.new()
	scene.custom_minimum_size = Vector2(1032, 300)
	scene.mouse_filter = Control.MOUSE_FILTER_PASS
	scene.clip_contents = true
	scene.ops = [["tex", Spr.tex("shopWall"), Rect2(0, 0, 1032, 300)], ["ring", Rect2(0, 0, 1032, 300), 2, INK]]
	v.add_child(scene)
	var sim := Control.new()
	sim.clip_contents = true
	sim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	at(sim, 10, 104, 192, 144)
	sim.add_child(icon("merchant", 192))
	scene.add_child(sim)
	var bub := paper_bubble("심 씨", T.shopTalk[int(run.day) % T.shopTalk.size()], 216)
	bub.position = Vector2(198, 50)
	scene.add_child(bub)
	if J.t(BI.open): scene.add_child(pq_view(m, BI, sc))
	var stock: Array = S.stock
	var step: int = int(floor((954 - 418 - 176) / float(stock.size() - 1))) if stock.size() > 3 else 180
	for i in stock.size():
		var cd := shop_card(m, i, np, desc, sc)
		cd.position = Vector2(2 + 418 + i * step, 16)
		scene.add_child(cd)
	# 판매대 아래: 가진 것(왼쪽) | 설명·합치기·단추(오른쪽)
	var g22 := Control.new(); g22.custom_minimum_size.y = 22
	v.add_child(g22)
	var low := Kit.hbox([], 16)
	low.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(low)
	low.add_child(own_column(m, desc))
	var side := Kit.vbox([], 6)
	side.custom_minimum_size.x = 380
	low.add_child(side)
	var fl: Array = J.or2(S.get("fuse"), [])
	for fi in fl.size():   # 합치기: 재료 둘을 가진 밤. 곽 씨 말은 첫 칸에만
		side.add_child(fuse_panel(m, fl[fi], fi == 0, desc))
	var dp := PanelContainer.new()   # 웹 #shopDesc: 한 단 낮은 파인 칸
	backed(dp, [12, 10, 12, 10], func(z: Rect2): return [["r", z.grow(-2), Color("#17151d")], ["bev", z.grow(-2), 2, Color(0, 0, 0, 0.35), Color(0, 0, 0, 0)], ["cut", z, INK2]])
	dp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dp.custom_minimum_size.y = 60 if fl.is_empty() else 24   # 합치기 칸이 있는 밤은 설명 칸을 줄여 창 안에 들게
	dp.clip_contents = true
	dp.add_child(desc)
	side.add_child(dp)
	var btns := Kit.hbox([], 8)
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	var rp: int = C.rerollPrice(run)
	var rr := btn("다른 물건 %d" % rp, Coach.gate(m, "reroll", func(): m.act("reroll")), false, run.cash < rp)
	rr.name = "Reroll"
	if Coach.screen_marked(sc, "reroll"): coach_on(rr)
	btns.add_child(rr)
	var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btns.add_child(fill)
	if PO != null and J.t(PO.get("ok")):
		btns.add_child(btn("남은 도장 모두 찍기 −" + Kit.fmt(PO.total), Coach.gate(m, "payoff", func(): ask_payoff(m))))
	var day_b := btn("다음 날로", Coach.gate(m, "day", func(): go_next_day(m)), true, false, 16, Vector2(22, 10))
	day_b.name = "NextDay"
	if Coach.screen_marked(sc, "day"): coach_on(day_b)
	btns.add_child(day_b)
	side.add_child(btns)
	if under: return root
	if tip != null: frame.add_child(tip_overlay(m, tip, frame.size))
	elif pq_meet_on(m, BI, sc) and tabs != null: root.add_child(pq_meet_overlay(m, tabs.get_node("Tabs/TabPq")))
	return root

# ---------- 판매대 위 카드 ----------
static func shop_card(m, i: int, np, desc: RichTextLabel, coach = null) -> Control:
	var run = m.run
	var C = m.core
	var S = run.shop
	var id = S.stock[i]
	if id == null or String(id) == "":
		return tool_card(m, null, "", false)
	var t = C.TOOL_BY_ID[id]
	var sold: bool = S.get("sold") != null and J.t(S.sold.get(J.k(i)))   # 자리 번호 키는 글자(JS 객체 키와 같게)
	if sold:
		return tool_card(m, t, t_name(m, id), false, {"sold": true, "on_hover": func(): desc.text = tool_desc(m, id)})
	var pr: int = C.priceOf(run, id)
	var can: bool = run.cash >= pr
	var left: int = run.cash - pr
	var short: int = max(0, np.amount - left) if np != null else 0
	var warn: bool = np != null and J.eq(np.day, run.day + 1) and left < np.amount
	var unk: bool = t.kind == "passive" and not seen(m, id)
	var buy := Coach.gate(m, "buy", func(): buy_tool(m, i))
	var c := tool_card(m, t, t_name(m, id) if t.kind == "passive" else String(t.name), unk,
		{"poor": not can, "raise": true, "on_click": buy if can else Callable(), "on_hover": func(): desc.text = tool_desc(m, id)})
	if can and warn and short > 0:   # 사면 내일 도장 값이 모자라요
		var wn := Kit.para("사면 내일 도장 값이 " + Kit.fmt(short) + " 모자랍니다", 152, 12, WARN_T)
		wn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ws := StyleBoxFlat.new()
		ws.bg_color = Color("#2a1214")
		ws.content_margin_top = 2; ws.content_margin_bottom = 2
		wn.add_theme_stylebox_override("normal", ws)
		wn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wn.add_theme_constant_override("line_spacing", -2)
		c.body.add_child(wn)
		wn.position = Vector2(12, 196)
		wn.size = Vector2(152, 0)
		wn.resized.connect(func(): wn.position.y = 216 - wn.size.y)
	# 값표(웹 .tag): 동전 그림 + 값. 카드 아래로 반쯤 나와요
	var tag := btn(Kit.fmt(pr), buy, true, not can, 14, Vector2(10, 5), PAL_TAG)
	px(tag)
	tag.icon = Spr.tex("coins")
	tag.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tag.add_theme_constant_override("h_separation", 6)
	tag.name = "Buy%d" % i
	tag.tooltip_text = Kit.fmt(pr) + "에 사기"
	if can and Coach.screen_marked(coach, "buy"): coach_on(tag)
	c.body.add_child(tag)
	tag.resized.connect(func(): tag.position = Vector2(round((CARD.x - tag.size.x) / 2.0), CARD.y + 14 - tag.size.y))
	tag.mouse_entered.connect(func(): desc.text = tool_desc(m, id))
	return c

const PAL_TAG := {"bg": Color("#6b4a12"), "hi": Color("#c9a227"), "lo": Color("#3a2608"), "fg": Color("#fff4c2"),
	"bg_h": Color("#82591a"), "hi_h": Color("#f2c14e"), "lo_h": Color("#3a2608"), "fg_h": Color("#fff4c2"),
	"hi_p": Color("#3a2608"), "lo_p": Color("#a8781c"), "bg_d": Color("#1f1c26"), "hi_d": Color("#2e2938"), "fg_d": Color("#6f6880")}

# 평상 문(R171): 오른쪽 끝, 열린 가게 앞으로 보이는 등불 아래 평상과 도 씨. 누르면 평상 창
static func pq_view(m, BI, sc) -> Control:
	var T = m.core.TEXT.backRoom
	var shut: bool = J.t(BI.done)
	var pv := PqView.new()
	pv.shut = shut
	at(pv, 2 + 958, 2 + 62, 70, 190)
	pv.mouse_filter = Control.MOUSE_FILTER_STOP
	pv.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	pv.tooltip_text = T.door
	var sign := lab("평상", 12, Color("#efe7d6"), true)
	sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sign.set_meta("sign", true)
	pv.add_child(at(sign, 13, 0, 44, 20))
	# 열린 가게 앞: 밤하늘과 흙바닥, 나무 문틀 두 겹
	var out := Pix.new()
	at(out, 0, 26, 70, 164)
	out.clip_contents = true
	var oz := Rect2(0, 0, 70, 164)
	out.ops = [["r", Rect2(0, 0, 70, 115), Color("#141826")], ["r", Rect2(0, 115, 70, 49), Color("#1c1a16")]]
	pv.add_child(out)
	var glow := TextureRect.new()   # 등불 빛
	glow.texture = radial_tex([[0.0, Color(1, 196 / 255.0, 110 / 255.0, 0.32)], [0.45, Color(1, 170 / 255.0, 70 / 255.0, 0.12)], [0.72, Color(1, 170 / 255.0, 70 / 255.0, 0.0)]], Vector2(0.5, 0.08), Vector2(0.5, 1.15))
	glow.stretch_mode = TextureRect.STRETCH_SCALE
	glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	at(glow, 6, 22, 58, 120)
	glow.visible = not shut
	out.add_child(glow)
	pv.glow = glow
	var dz := icon("dossi", 48)   # 도 씨(웹 56 px: 점 그대로 보이게 2배로, 발끝을 맞춰요)
	at(dz, 11, 78)
	if shut: dz.modulate = Color(0.55, 0.55, 0.55)
	out.add_child(dz)
	var lamp := Pix.new()   # 매단 등잔: 줄, 갓, 불
	at(lamp, 29, 6, 12, 30)
	lamp.ops = [["r", Rect2(5, 0, 2, 12), Color("#3a2618")], ["r", Rect2(-1, 10, 14, 8), INK], ["r", Rect2(1, 12, 10, 4), Color("#5d5868")],
		["r", Rect2(1, 16, 10, 12), INK], ["r", Rect2(3, 18, 6, 8), Color("#5d5868") if shut else Color("#ffd25a")]]
	if not shut: lamp.ops.append_array([["r", Rect2(3, 24, 6, 2), Color("#ffb347")], ["r", Rect2(7, 18, 2, 8), Color("#ffb347")]])
	out.add_child(lamp)
	var bench := Pix.new()   # 평상 널빤지와 다리
	at(bench, 4, 118, 62, 34)
	bench.ops = [["r", Rect2(2, 12, 10, 18), INK], ["r", Rect2(4, 12, 6, 16), Color("#5a3d28")], ["r", Rect2(50, 12, 10, 18), INK], ["r", Rect2(52, 12, 6, 16), Color("#5a3d28")],
		["r", Rect2(0, 0, 62, 14), INK], ["r", Rect2(2, 2, 58, 10), Color("#8a5f38")], ["r", Rect2(2, 2, 58, 2), Color("#b07a48")]]
	out.add_child(bench)
	var frm := Pix.new()
	frm.ops = [["ring", oz, 2, INK], ["ring", oz.grow(-2), 4, Color("#5a3d28")], ["ring", oz.grow(-6), 2, Color("#3a2618")]]
	frm.size = oz.size
	out.add_child(frm)
	if shut:
		var sh := PanelContainer.new()
		var ss := StyleBoxFlat.new()
		ss.bg_color = PAPER
		ss.border_color = INK
		ss.set_border_width_all(2)
		ss.content_margin_top = 2; ss.content_margin_bottom = 2
		ss.shadow_color = SHADOW
		ss.shadow_offset = Vector2(3, 3)
		sh.add_theme_stylebox_override("panel", ss)
		var sl := lab(T.tabDone, 11, PAPER_INK, true)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sh.add_child(sl)
		sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pv.add_child(at(sh, 4, 150, 62, 0))
	pv.mouse_entered.connect(func(): pv.set_hov(true))
	pv.mouse_exited.connect(func(): pv.set_hov(false))
	var open_cb := Coach.gate(m, "tab", func(): open_back(m))
	pv.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			pv.accept_event()
			open_cb.call())
	return pv

# 둥근 빛(웹 radial-gradient). stops: [[자리, 색]…]
static func radial_tex(stops: Array, from: Vector2, to: Vector2) -> GradientTexture2D:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for s in stops:
		offs.append(s[0])
		cols.append(s[1])
	g.offsets = offs
	g.colors = cols
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = from
	tx.fill_to = to
	tx.width = 64
	tx.height = 64
	return tx

# ---------- 가진 도구·소모품·유물 ----------
static func own_column(m, desc: RichTextLabel) -> Control:
	var run = m.run
	var C = m.core
	var T = C.TEXT
	var F = C.CONFIG.features
	var col := Kit.vbox([], 5)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var used: int = C.slotsUsed(run)
	var can_sell: bool = (J.t(F.get("sellBack")) or J.t(F.get("toolSell"))) and (not J.t(run.get("tutorial")) or used >= C.slotsOf(run))   # 첫 판은 칸이 찼을 때만 팔기(reviews/16)
	var lbl := "가진 도구 %d/%d" % [used, C.slotsOf(run)]
	if can_sell and used > 0:
		if J.t(F.get("toolSell")): lbl += " · 심 씨는 상점 값 그대로 삽니다" if C.owns(run, "regular") else " · 심 씨는 상점 값의 절반에 삽니다"
		else: lbl += " · 되팔면 산 값의 절반입니다"
	col.add_child(lab(lbl, 12, Kit.MUTED, true))
	var sc := ScrollContainer.new()   # 넘치면 이 안에서만 스크롤해요
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 5)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(grid)
	col.add_child(sc)
	var owned: Array = run.owned
	for oi in owned.size():
		var id = owned[oi]
		var t = C.TOOL_BY_ID[id]
		var row := own_row("icons." + String(t.icon), String(t.name), RC.get(t.get("rarity"), RC["일반"]), false)
		if can_sell:
			var rm: bool = C.canRemove(run, id, false)
			var sb := btn(("팔기" if J.t(F.get("toolSell")) else "되팔기") + " +" + J.str_(C.sellPrice(run, id)), Coach.gate(m, "sell", func(): ask_sell(m, id)), false, not rm, 14, Vector2(10, 4))
			if not rm: sb.tooltip_text = "이 도구를 빼면 칸이 모자랍니다"
			row.get_meta("h").add_child(sb)
		row.mouse_entered.connect(func(): desc.text = tool_desc(m, id))
		var idx: int = oi
		var tn := String(t.name)
		row.mouse_default_cursor_shape = Control.CURSOR_DRAG
		row.set_drag_forwarding(func(_at): return _drag_data(row, idx, tn), func(_at, data): return data is Dictionary and data.has("oi"), func(_at, data): _drop(m, data, idx))   # 상점에서도 도구 자리를 끌어 바꿔요
		grid.add_child(row)
	for e in J.or2(run.get("consumables"), []):   # 소모품: 팔 수 없고 버릴 수만 있어요(돈 0)
		var k = C.CONS_BY_ID[e.id]
		var row := own_row("icons." + String(k.icon), String(k.name) + " ×" + J.str_(e.n), CONS_RC, true)
		var cid = e.id
		row.get_meta("h").add_child(btn(T.cons.drop, Coach.gate(m, "drop", func(): ask_drop(m, cid)), false, false, 14, Vector2(10, 4)))
		row.mouse_entered.connect(func(): desc.text = cons_desc(m, cid))
		grid.add_child(row)
	if owned.is_empty() and J.or2(run.get("consumables"), []).is_empty():
		grid.add_child(lab("아직 없습니다", 12, Kit.MUTED))
	var keeps: Array = J.or2(run.get("keeps"), [])
	if not keeps.is_empty():   # 유물: 도구를 고를 때 엮이는 것이 있어요
		var kh := lab(T.keep.row, 12, Kit.MUTED, true)
		col.add_child(kh)
		var kf := HFlowContainer.new()
		kf.add_theme_constant_override("h_separation", 12)
		kf.add_theme_constant_override("v_separation", 4)
		for kid in keeps:
			var kk = C.KEEP_BY_ID[kid]
			var kl := Kit.hbox([icon("icons." + String(kk.icon), 16), lab(String(kk.name), 12, Kit.TEXT)], 4)
			kl.mouse_filter = Control.MOUSE_FILTER_STOP
			kl.mouse_entered.connect(func(): desc.text = "[b][color=#ffd25a]" + esc(kk.name) + "[/color][/b] [color=#a59fb3]" + esc(T.keep.row) + "[/color]\n" + esc(kk.desc))
			kf.add_child(kl)
		col.add_child(kf)
	if J.t(C.CONFIG.shop.get("cons")):   # v2.1: 버튼으로 쓰는 것
		var probe: bool = J.t(F.get("probeBase")) or C.owns(run, "tapper")
		var parts: Array = []
		if probe: parts.append("두드려 보기")
		var cons: Array = J.or2(run.get("cons"), [])
		for a in cons: parts.append(String(C.TOOL_BY_ID[a.id].name) + " ×" + J.str_(a.n))
		var line := " · ".join(parts) + ("" if not cons.is_empty() else (" · " if probe else "") + "한 번 쓰는 물건은 없습니다")
		col.add_child(lab("버튼으로 쓰는 것", 12, Kit.MUTED, true))
		col.add_child(lab(line, 12, Kit.MUTED))
	return col

# 가진 것 한 줄(웹 .card.panel): 그림 칸 32, 이름, 단추. 테는 희귀도 색(소모품은 점선)
static func own_row(ic: String, text: String, line: Color, dotted: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	backed(p, [10, 4, 10, 4], func(z: Rect2): return [["r", z.grow(-2), Color("#1d1a24")], ["bev", z.grow(-2), 4, Color(1, 244 / 255.0, 220 / 255.0, 0.04), Color(0, 0, 0, 0)], ["dash", z, line] if dotted else ["cut", z, line]])
	var h := Kit.hbox([], 10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var box := Pix.new()   # 그림 칸(웹 .card .ic): 파인 홈
	box.custom_minimum_size = Vector2(32, 32)
	box.ops = [["r", Rect2(0, 0, 32, 32), Color("#2a2633")], ["bev", Rect2(0, 0, 32, 32), 2, Color(0, 0, 0, 0.45), Color(0, 0, 0, 0)]]
	box.add_child(icon(ic, 32))
	h.add_child(box)
	var n := lab(text, 12, Kit.TEXT, true)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	n.clip_text = true
	h.add_child(n)
	p.add_child(h)
	p.set_meta("h", h)
	return p

static func fuse_panel(m, fid, first: bool, desc: RichTextLabel) -> Control:
	var C = m.core
	var T = C.TEXT
	var ft = C.TOOL_BY_ID[fid]
	var a = C.TOOL_BY_ID[ft.fusion[0]]
	var b = C.TOOL_BY_ID[ft.fusion[1]]
	var p := PanelContainer.new()
	backed(p, [12, 10, 12, 10], func(z: Rect2): return [["r", z.grow(-2), Color("#1d1a24")], ["bev", z.grow(-2), 4, Color(1, 244 / 255.0, 220 / 255.0, 0.04), Color(0, 0, 0, 0)], ["cut", z, Color("#a8781c")]])
	var v := Kit.vbox([], 4)
	if first: v.add_child(Kit.para("구조꾼 곽 씨: \"" + T.fuse.talk + "\"", 352, 12, Kit.SUB))
	var nm := lab(t_name(m, fid), 14, Kit.TEXT if seen(m, fid) else Color("#8f86a3"), true)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fb := btn(T.fuse.button, Coach.gate(m, "fuse", func(): do_fuse(m, fid)), true)
	fb.mouse_entered.connect(func(): desc.text = tool_desc(m, fid))
	var row := Kit.hbox([icon("icons." + String(a.icon), 16), lab("+", 14, Kit.TEXT), icon("icons." + String(b.icon), 16), lab("→", 14, Kit.TEXT), icon("icons." + String(ft.icon), 32), nm, fb], 6)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	v.add_child(Kit.para(String(ft.desc), 352, 12, Kit.TEXT))
	p.add_child(v)
	return p

# ---------- 행동 ----------
static func buy_tool(m, i: int) -> void:
	var bid = m.run.shop.stock[i] if m.run.get("shop") != null else null
	var r = m.core.buy(m.run, i)
	if J.t(r.get("ok")) and bid != null and m.core.TOOL_BY_ID[bid].kind == "passive": reveal(m, [bid])
	m.after_action()

static func ask_sell(m, id) -> void:
	var C = m.core
	m.ask_confirm(C.josa(C.TOOL_BY_ID[id].name, "을", "를") + " 파시겠습니까? 금고 +" + J.str_(C.sellPrice(m.run, id)), "네",
		func(): _sell(m, id), "아니요")

static func ask_drop(m, cid) -> void:
	var C = m.core
	var T = C.TEXT
	var txt: String = J.replace1(J.replace1(T.cons.dropAsk, "{name}", C.CONS_BY_ID[cid].name), "{n}", J.str_(C.consumableCount(m.run, cid)))
	m.ask_confirm(txt, T.cons.drop, func(): _drop_cons(m, cid), "그만두기")

static func do_fuse(m, fid) -> void:
	var C = m.core
	var T = C.TEXT
	if J.t(C.fuse(m.run, fid).get("ok")):
		reveal(m, [fid])
		var ft = C.TOOL_BY_ID[fid]
		var fa = C.TOOL_BY_ID[ft.fusion[0]].name
		var fb = C.TOOL_BY_ID[ft.fusion[1]].name
		var done: String = J.replace1(J.replace1(J.replace1(T.fuse.done, "{a}", C.josa(fa, "과", "와")), "{b}", C.josa(fb, "을", "를")), "{name}", C.josa(ft.name, "을", "를"))
		m.ui.shopNote = {"h": "[color=#ffd25a]" + esc(done) + "[/color]\n" + esc(ft.desc), "at": Time.get_ticks_msec()}   # 합친 것은 상점 설명 칸에 바로 알려요
		pop(m, "slotPop", fid)
	m.after_action()

static func pop(m, k: String, id) -> void:   # 오른쪽 띠 칸이 한 번 튀어요(웹 ui.slotPop·keepPop)
	if m.ui.get(k) == null: m.ui[k] = {}
	m.ui[k][id] = Time.get_ticks_msec()

static func ask_payoff(m) -> void:
	var I = m.core.payOffInfo(m.run)
	if I == null or not J.t(I.get("ok")): return
	m.ask_confirm("남은 도장 " + J.str_(I.count) + "개 값 " + Kit.fmt(I.total) + "을 지금 모두 내고 계약을 끝내시겠습니까? 남은 " + J.str_(I.daysLeft) + "일은 캐지 않습니다.", "모두 찍기",
		func(): m.act("payOff"), "더 캐기")

static func go_next_day(m) -> void:   # JS goNextDay(+ 고를 주문이 없으면 beginDay)
	var run = m.run
	if not J.t(m.core.nextDay(run).get("ok")):
		m.refresh()
		return
	if J.t(run.get("tutorial")) and run.day > 3:
		m.settings.tutorialDone = true
		m.save_settings()
	m.ui.sub = null
	m.ui.shopNote = null
	m.ui.sel = 0
	if run.phase == "board" and J.or2(run.get("orders"), []).is_empty():   # 고를 주문이 없으면 아침 게시판은 건너뛰어요
		m.begin_day()
		return
	m.after_action()

static func _sell(m, id) -> void:
	m.core.sellBack(m.run, id)
	m.after_action()

static func _drop_cons(m, cid) -> void:
	m.core.discardConsumable(m.run, cid)
	m.after_action()

static func _drag_data(row: Control, idx: int, name: String):
	row.set_drag_preview(Kit.label(name, 12, Kit.ACC, true))
	return {"oi": idx}

static func _drop(m, data, to: int) -> void:
	if J.t(m.core.moveTool(m.run, int(data.oi), to).get("ok")): m.call_deferred("after_action")

static func _tip_ack(m, tip: Dictionary) -> void:
	if m.ui.get("tipAck") == null: m.ui.tipAck = {}
	m.ui.tipAck[tip.k] = tip.at
	m.ui.tipPending = null
	m.refresh()

# ---------- 설명 글(웹 shopDesc) ----------
static func axis_name(m, t) -> String:   # 화면에 '축'을 쓰지 않아요
	return Meta.axisName(m, t)

static func tool_desc(m, id) -> String:
	var t = m.core.TOOL_BY_ID[id]
	var nm: String = t_name(m, id) if t.kind == "passive" else String(t.name)
	return "[b][color=#ffd25a]" + esc(nm) + "[/color][/b] [color=#a59fb3]" + esc(axis_name(m, t)) + "[/color]\n" + esc(t.desc) + synergy_line(m, t) + (mimic_line(m, id) if J.has(m.run.owned, id) else "")

static func synergy_line(m, t) -> String:
	var C = m.core
	var T = C.TEXT
	var run = m.run
	var out := ""   # R152: 엮임(같은 갈래 도구) 표시는 뺐어요
	if J.t(C.CONFIG.features.get("fusion")) and not J.t(run.get("tutorial")):   # 합쳐지는 재료: 만들어 본 적이 있으면 짝과 결과를, 없으면 귀띔만
		for q in C.TOOLS:
			if q.get("fusion") != null and J.has(q.fusion, t.id):
				var mate = C.TOOL_BY_ID[q.fusion[1] if q.fusion[0] == t.id else q.fusion[0]]
				var line: String = J.replace1(J.replace1(T.fuse.recipe, "{mate}", C.josa(mate.name, "과", "와")), "{name}", q.name) if seen(m, q.id) else String(T.fuse.hint)
				out += "\n[color=#ffd25a]" + esc(line) + "[/color]"
				break
	if run.get("boxed") != null and J.t(run.boxed.get(t.id)) and J.has(run.owned, t.id):
		out += "\n[color=#a59fb3]" + esc(T.fuse.old) + "[/color]"
	return out

static func mimic_line(m, id) -> String:   # 본뜬 연장: 지금 무엇을 베끼는지 한 줄
	if id != "mimic" or m.run == null: return ""
	var mt = m.core.mimicTarget(m.run)
	var s: String = ("지금 베끼는 도구: " + String(m.core.TOOL_BY_ID[mt].name)) if mt != null else "오른쪽 칸에 도구가 없습니다"
	return "\n[color=#c9c3d6]" + esc(s + " · " + m.core.TEXT.vaultTools.moveHint) + "[/color]"

static func cons_desc(m, id) -> String:
	var C = m.core
	var k = C.CONS_BY_ID.get(id)
	if k == null: return ""
	return "[b][color=#ffd25a]" + esc(k.name) + "[/color][/b] [color=#a59fb3]" + esc(C.TEXT.cons.kind) + " · " + J.str_(C.consumableCount(m.run, id)) + "개[/color]\n" + esc(k.desc) + "\n[color=#a59fb3]" + esc(C.TEXT.cons.noSell) + "[/color]"

static func goal_line(m) -> RichTextLabel:   # 02 6.1: "다음 도장까지 120 · 3일째"
	var run = m.run
	var G = m.core.goalInfo(run)
	var s := ""
	var tip := ""
	if G != null:
		if J.eq(G.daysLeft, 0):
			s = ("[color=#e5484d]오늘 도장 찍는 날[/color] · [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] 모자랍니다") if G.left > 0 else "[color=#ffd25a]오늘 도장 찍는 날[/color] · 도장 값이 찼습니다"
		elif G.left <= 0:
			s = "[color=#ffd25a]도장 값이 찼습니다[/color] · " + J.str_(G.day) + "일째"
		else:
			s = "다음 도장까지 [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] · " + J.str_(G.day) + "일째"
			if run.get("loan") != null and J.eq(run.loan.get("day"), G.day): tip = "심 씨에게 갚을 돈(" + Kit.fmt(run.loan.amount) + ")을 더한 값입니다"
	var r := Kit.rich(s, 0, 14)
	r.add_theme_color_override("default_color", PAPER)
	r.tooltip_text = tip
	r.mouse_filter = Control.MOUSE_FILTER_STOP if tip != "" else Control.MOUSE_FILTER_IGNORE
	return r

# ---------- 같이 쓰는 것(도 씨 평상도 씀) ----------
static func page_root() -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return root

# 장면 바탕: 화면 전체를 덮되 날짜·달력·톱니 줄(808, 12, 432×48)만 비워요(웹 #stage.page)
static func page_dim(root: Control, color: Color) -> void:
	for r in [Rect2(0, 0, 1280, 12), Rect2(0, 12, 808, 48), Rect2(1240, 12, 40, 48), Rect2(0, 60, 1280, 660)]:
		var c := ColorRect.new()
		c.color = color
		c.position = r.position
		c.size = r.size
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		root.add_child(c)

# 상점 맨 위 탭 줄(R171): 심 씨 가게 | 도 씨 평상. 지금 보는 쪽이 켜져요(웹 .pqTabs)
static func tabs_row(m, on: String):
	var BI = m.core.backInfo(m.run)
	var T = m.core.TEXT.backRoom
	if not J.t(BI.open): return null
	var wrap := Control.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := ColorRect.new()   # 탭 아래 나무 선. 켜진 탭은 그 선을 덮어 이어져요
	line.color = Color("#5a3d28")
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(line)
	var h := Kit.hbox([], 4)
	h.name = "Tabs"
	var a := tab_button(T.tabShop, "", on == "shop", Coach.gate(m, "tab", func(): close_back(m)) if on == "pq" else Callable())
	if on == "pq" and J.t(BI.live):
		a.disabled = true
		a.modulate.a = 0.55
		a.tooltip_text = T.live
	var b := tab_button(T.tabPq, T.tabDone if J.t(BI.done) else "", on == "pq", Coach.gate(m, "tab", func(): open_back(m)) if on == "shop" else Callable())
	b.name = "TabPq"
	h.add_child(a)
	h.add_child(b)
	wrap.add_child(h)
	h.resized.connect(func():
		wrap.custom_minimum_size.y = h.size.y + 8
		line.position = Vector2(0, h.size.y - 2)
		line.size = Vector2(wrap.size.x, 2))
	wrap.resized.connect(func(): line.size.x = wrap.size.x)
	return wrap

class TabBg extends Pix:
	var b: Button = null
	var on := false
	func paint() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var hov: bool = b.is_hovered() and not b.disabled and not on
		var bg := Color("#3a2614") if on else (Color("#2e2216") if hov else Color("#241a12"))
		draw_rect(r, bg)
		draw_rect(Rect2(2, 2, r.size.x - 4, 2), Color("#c9a227") if on else Color("#3a2618"))
		ring(r, 2, Color("#0b0a10"))
		draw_rect(Rect2(0, r.size.y - 2, r.size.x, 2), Color("#3a2614") if on else Color("#5a3d28"))

static func tab_button(text: String, done: String, on: bool, cb: Callable) -> Button:
	var b := Button.new()   # 글은 단추 안 줄(이름 + '오늘은 끝' 작은 글)이 그려요. 단추 크기는 그 줄에 맞춰요
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var bg := TabBg.new()
	bg.b = b
	bg.on = on
	bg.show_behind_parent = true
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	b.add_child(bg)
	var fg := Color("#fff4c2") if on else Kit.MUTED
	var t := lab(text, 14, fg, true)
	var h := Kit.hbox([t], 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if done != "":   # 오늘 판을 끝냈으면 작은 글
		var d := lab(done, 11, Color("#8a8496"))
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(d)
	h.position = Vector2(20, 7)
	b.add_child(h)
	h.resized.connect(func(): b.custom_minimum_size = h.size + Vector2(40, 13))
	b.mouse_entered.connect(func():
		bg.queue_redraw()
		if not on and not b.disabled: t.add_theme_color_override("font_color", Kit.ACC))
	b.mouse_exited.connect(func():
		bg.queue_redraw()
		t.add_theme_color_override("font_color", fg))
	b.mouse_default_cursor_shape = Control.CURSOR_ARROW if on else Control.CURSOR_POINTING_HAND
	if cb.is_valid(): b.pressed.connect(cb)
	return b

static func open_back(m) -> void:
	if not J.t(m.core.backInfo(m.run).open): return
	mark_tip(m, "pqMeet")
	m.ui.evCur = null
	m.ui.backStake = 0
	m.ui.sub = "back"
	m.refresh()

static func close_back(m) -> void:
	if J.t(m.core.backInfo(m.run).live): return
	m.ui.sub = null
	m.refresh()

# ---------- '처음' 안내(R124, R148): 처음 만난 장면에서 창을 어둡게 하고 확인만 눌리게 ----------
static func tip_note(m, k: String):
	var run = m.run
	if J.t(run.get("skipTips")):   # 첫 판 안내를 건너뛴 판: 안내서에만 남겨요
		mark_tip(m, k)
		return null
	if m.ui.get("tipAck") == null: m.ui.tipAck = {}
	if m.ui.get("tipAt") == null: m.ui.tipAt = {}
	var at_ := "%s:%s:%s" % [run.phase, J.str_(run.day), J.str_(run.stamps)]
	if tip_seen(m, k) and m.ui.tipAt.get(k) != at_: return null
	if m.ui.tipAck.get(k) == at_: return null
	mark_tip(m, k)
	m.ui.tipAt[k] = at_
	m.ui.tipPending = {"k": k, "at": at_}
	return m.ui.tipPending

# 창 위에 겹쳐 뜨는 안내(웹 .tipNote.forced: 창 아래쪽, 창은 어둡게). size 는 창 크기
static func tip_overlay(m, tip: Dictionary, size: Vector2) -> Control:
	var T = m.core.TEXT
	var M = T.guide.meet[tip.k]
	var o := Control.new()
	o.position = Vector2.ZERO
	o.size = size
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var d := ColorRect.new()
	d.color = Color(11 / 255.0, 10 / 255.0, 16 / 255.0, 0.55)
	d.position = Vector2(2, 2)
	d.size = size - Vector2(4, 4)
	d.mouse_filter = Control.MOUSE_FILTER_STOP
	o.add_child(d)
	var w: float = size.x - 48
	var p := PanelContainer.new()
	backed(p, [16, 12, 16, 12], func(z: Rect2): return [["r", Rect2(z.position + Vector2(6, 6), z.size), SHADOW], ["r", z, Color("#2a2418")], ["ring", z.grow(-2), 2, Color("#2a1c12")], ["ring", z, 2, Kit.ACC]])
	p.resized.connect(func(): p.position.y = o.size.y - 2 - 58 - p.size.y)
	var ok := btn(T.coach.ok, func(): _tip_ack(m, tip), true, false, 14, Vector2(18, 6))
	ok.name = "TipOk"
	var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var txt := Kit.rich("[b][color=#ffd25a]" + esc(T.guide.note) + " · " + esc(M[0]) + "[/color][/b]  " + esc(M[1]), w - 32, 14)
	txt.add_theme_color_override("default_color", PAPER)
	p.add_child(Kit.vbox([txt, Kit.hbox([fill, ok])], 10))
	p.custom_minimum_size.x = w
	p.position = Vector2(24, size.y - 60 - 110)
	o.add_child(p)
	o.set_meta("dim", d)
	o.set_meta("box", p)
	return o

# 도 씨 평상 첫 만남(웹 pqMeetState): 이 기기에서 평상이 처음 열리는 밤, 상점을 어둡게 하고 '도 씨 평상' 탭만 밝혀 심 씨 한마디.
# 탭이나 확인만 눌려요. 상점의 '처음' 안내와 첫 계약 안내가 먼저예요
static func pq_meet_on(m, BI, sc) -> bool:
	var run = m.run
	if J.t(m.ui.get("title")) or m.ui.get("sub") != null or m.ui.get("look") != null or run.phase != "shop" or J.t(run.get("skipTips")): return false
	if sc != null or m.ui.get("tipPending") != null: return false
	return J.t(BI.open) and not tip_seen(m, "pqMeet")

class MeetHole extends Control:   # 탭 자리를 따라가며 둘레만 어둡게(웹 coachDim 넷 + coachFrame)
	var target: Control = null
	var dims: Array = []
	var frame: Pix = null
	var box: Control = null
	func _process(_d: float) -> void:
		if target == null or not is_instance_valid(target) or target.size.x <= 0: return
		visible = true
		var r := target.get_global_rect().grow(4)
		var parts := [Rect2(0, 0, 1280, r.position.y), Rect2(0, r.end.y, 1280, 720 - r.end.y), Rect2(0, r.position.y, r.position.x, r.size.y), Rect2(r.end.x, r.position.y, 1280 - r.end.x, r.size.y)]
		for i in 4:
			dims[i].position = parts[i].position
			dims[i].size = parts[i].size
		frame.position = r.position
		frame.size = r.size
		frame.ops = [["ring", Rect2(-3, -3, r.size.x + 6, r.size.y + 6), 3, Color(1, 210 / 255.0, 90 / 255.0, 0.25)], ["ring", Rect2(Vector2.ZERO, r.size), 2, Color("#ffd25a")]]
		frame.queue_redraw()
		box.position = Vector2(min(800.0, max(20.0, r.position.x)), min(600.0, r.end.y + 12))

static func pq_meet_overlay(m, tab: Control) -> Control:
	var T = m.core.TEXT.backRoom
	var o := MeetHole.new()
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.target = tab
	for i in 4:
		var d := ColorRect.new()
		d.color = Color(8 / 255.0, 6 / 255.0, 12 / 255.0, 0.72)
		d.mouse_filter = Control.MOUSE_FILTER_STOP
		o.add_child(d)
		o.dims.append(d)
	o.frame = Pix.new()
	o.add_child(o.frame)
	var p := PanelContainer.new()   # 웹 #coachBox.tour: 폭 460, 탭 아래
	backed(p, [16, 12, 16, 12], func(z: Rect2): return [["r", Rect2(z.position + Vector2(6, 6), z.size), SHADOW], ["r", z, Color("#2a2418")], ["ring", z.grow(-2), 2, Color("#3a2608")], ["ring", z, 2, Kit.ACC]])
	p.custom_minimum_size.x = 460
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var txt := Kit.rich("[b][color=#ffd25a]" + esc(T.meetWho) + "[/color]  " + esc(T.meet) + "[/b]", 428, 16)
	var ok := btn(m.core.TEXT.coach.ok, func():
		mark_tip(m, "pqMeet")
		m.refresh(), true, false, 14, Vector2(18, 6))
	var fill := Control.new(); fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_child(Kit.vbox([txt, Kit.hbox([fill, ok])], 10))
	o.box = p
	o.add_child(p)
	o.visible = false   # 탭 자리가 잡힐 때까지 숨겨요
	return o

# ---------- 판 밖 기록 ----------
static func seen(m, id) -> bool:
	var s = m.codex.get("seen")
	return s != null and J.t(s.get(id))

static func t_name(m, id) -> String:   # 안 가져 본 도구는 이름을 가려요(효과는 보여요)
	return Meta.tName(m, id)

static func tip_seen(m, k: String) -> bool:
	return Meta.tipSeen(m, k)

static func mark_tip(m, k: String) -> void:
	Meta.markTip(m, k)

# 처음 가진 도구는 이름이 열려요. 상점 설명 칸에도 띄워요
static func reveal(m, ids: Array) -> void:
	var now := Time.get_ticks_msec()
	if m.ui.get("revealAt") == null: m.ui.revealAt = {}
	for id in ids:
		if not seen(m, id): m.ui.revealAt[id] = now
	Meta.reveal(m, ids)

static func esc(s) -> String:   # BBCode 안에 넣는 글(대괄호를 글자로)
	return str(s).replace("[", "[lb]")

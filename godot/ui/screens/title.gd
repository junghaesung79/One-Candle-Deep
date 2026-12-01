# 타이틀(웹 titleHtml·titleNew·drawTitle, reviews/17). 켤 때 한 번 지나가요. 메뉴는 쓸 일이 생기면 하나씩 늘어요.
# 그림: 장마 앞 밤의 갱구와 촛불 하나(320×180 점을 4배로). 판을 하며 열린 사람들이 갱구 앞에 하나씩 늘어요.
# 별은 반짝이고, 불꽃은 90 ms마다 한 번 떨리고, 불티가 떠올라요. 왼쪽은 금빛 이름과 나무 간판(못 박은 널 단추).
# 아래쪽 Pix·Layer 는 오프닝 만화(opening.gd)도 같이 써요(웹 rc·pxCircle·pxEllipse).
extends RefCounted

const U = preload("res://ui/screens/settle.gd")

static func build(m) -> Control:
	Meta.initSettings(m)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim(Color("#0b0a10")))
	root.add_child(_art(m))
	var has_save := Meta.inProgress(m.run)
	var st: Dictionary = J.or2(m.settings.get("stats"), {})
	var fresh := not J.t(m.settings.get("tutorialDone")) and not has_save
	# 이름(웹 .tMenu top 92, .tName: 두 줄, 금빛에 아래로 쌓인 그림자)
	var menu := Control.new()
	menu.position = Vector2(104, 92)
	menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l1 := shadow_text("ONE CANDLE", 40, Color("#ffd25a"), [[6, 12, "#0b0a10"], [0, 8, "#3a2608"], [0, 4, "#a8781c"]])
	l1.position = Vector2(0, 0)
	menu.add_child(l1)
	var l2 := shadow_text("DEEP", 56, Color("#fff4c2"), [[6, 16, "#0b0a10"], [0, 12, "#3a2608"], [0, 8, "#6b4a12"], [0, 4, "#c9a227"]])
	l2.position = Vector2(0, 50)
	menu.add_child(l2)
	# 나무 간판(웹 .tBoard): 줄무늬 널, 먹선, 안쪽 나무 테, 아래로 기둥 둘
	var btns := Kit.vbox([], 10)
	btns.position = Vector2(20, 18)
	btns.custom_minimum_size.x = 360
	if has_save:
		btns.add_child(Plank.make("이어하기", Meta.saveLine(m, m.run), true, func(): m.resume()))
	btns.add_child(Plank.make("시작하기" if fresh else "새로 하기", "", not has_save, func(): _title_new(m)))
	if J.t(st.get("plays")) or J.or2(m.codex.get("seen"), {}).size(): btns.add_child(Plank.make("도감", "", false, func(): m.set_look("codex")))
	btns.add_child(Plank.make("안내서", "", false, func(): m.set_look("guide")))
	btns.add_child(Plank.make("설정", "", false, func(): m.set_look("settings")))
	var board := Board.new()
	board.position = Vector2(0, 146)
	board.add_child(btns)
	board.btns = btns
	menu.add_child(board)
	root.add_child(menu)
	if J.t(st.get("plays")):
		var sl := Kit.label("계약 %s번 · 한 계약에서 가장 많이 찍은 도장 %s개" % [J.str_(st.plays), J.str_(J.or2(st.get("maxStamps"), 0))], 12, Color("#6f6880"))
		sl.position = Vector2(104, 720 - 18 - 15)
		root.add_child(sl)
	root.add_child(U.keys(m, func(e: InputEventKey):   # Enter·Space: 이어하기(없으면 새로 하기)
		if e.echo or not (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER or e.keycode == KEY_SPACE): return false
		if has_save: m.resume()
		else: _title_new(m)
		return true))
	return root

static func _title_new(m) -> void:
	var go := func(): m.start_new_run(not J.t(m.settings.get("tutorialDone")))
	if Meta.inProgress(m.run):
		m.ask_confirm("이어하던 계약(%s일째)을 버리고 새로 하시겠습니까? 버린 계약은 진 계약으로 셉니다." % J.str_(m.run.day), "새로 하기", go, "그만두기")
	else:
		go.call()

# 글자 그림자를 여러 겹 쌓은 글(웹 text-shadow). shadows: [[dx, dy, "#색"], …] 뒤에 오는 것이 위
static func shadow_text(text: String, size: int, col: Color, shadows: Array) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for s in shadows:   # 웹 .tName 은 .px(Press Start 2P)
		var sh := U.px_label(text, size, Color(s[2]))
		sh.position = Vector2(s[0], s[1])
		c.add_child(sh)
	c.add_child(U.px_label(text, size, col))
	return c

# ---------- 나무 간판과 널 단추 ----------
class Board extends Control:
	var btns: Control
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void:
		if btns == null: return
		var s := Vector2(400, btns.size.y + 16 + 18 + 4)
		if s != size:
			size = s
			queue_redraw()
	func _draw() -> void:
		var w := size.x
		var h := size.y
		for x in [30.0, w - 30.0 - 16.0]:   # 기둥(간판 아래로 400)
			draw_rect(Rect2(x, h, 16, 402), Color("#0b0a10"))
			draw_rect(Rect2(x + 2, h, 12, 400), Color("#2a1c12"))
			draw_rect(Rect2(x + 2, h, 3, 400), Color("#3a2614"))
		draw_rect(Rect2(8, 8, w, h), Color(0.02, 0.016, 0.031, 0.6))
		draw_rect(Rect2(0, 0, w, h), Color("#0b0a10"))
		var y := 2.0
		while y < h - 2:   # 널 줄무늬: 22 px 널, 2 px 틈
			draw_rect(Rect2(2, y, w - 4, minf(22, h - 2 - y)), Color("#3a2614"))
			if y + 22 < h - 2: draw_rect(Rect2(2, y + 22, w - 4, minf(2, h - 2 - y - 22)), Color("#2e1e10"))
			y += 24
		draw_rect(Rect2(2, 2, w - 4, 4), Color(1, 0.91, 0.745, 0.06))
		draw_rect(Rect2(2, 6, 4, h - 8), Color(1, 0.91, 0.745, 0.06))
		U.Draw.ring_rect(self, Rect2(2, 2, w - 4, h - 4), 2, Color("#5a3d28"))

# 널 단추(웹 .tBtns button): 갈색 널에 양끝 못. 올리면 오른쪽으로 4 px 밀려요. 주 단추는 금빛 널
class Plank extends Button:
	var primary := false
	var hov := false
	var body: Control
	static func make(text: String, sub: String, is_primary: bool, cb: Callable) -> Plank:
		var p := Plank.new()
		p.primary = is_primary
		var big := is_primary or sub != ""
		var pad := 13 if big else 11
		var v := Kit.vbox([], 4)
		v.add_child(Kit.label(text, 21 if big else 17, Color("#fff4c2") if is_primary else Color("#fff4dc"), true))
		if sub != "": v.add_child(Kit.label(sub, 12, Color("#f6e7c0")))
		v.position = Vector2(2 + 34, 2 + pad)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.body = Control.new()
		p.body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.body.add_child(v)
		p.add_child(p.body)
		var lh := 25 if big else 20
		p.custom_minimum_size = Vector2(360, 4 + pad * 2 + lh + (18 if sub != "" else 0))
		p.pressed.connect(cb)
		return p
	func _init() -> void:
		focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]: add_theme_stylebox_override(st, StyleBoxEmpty.new())
		mouse_entered.connect(func():
			hov = true
			body.position.x = 4
			queue_redraw())
		mouse_exited.connect(func():
			hov = false
			body.position.x = 0
			queue_redraw())
	func _draw() -> void:
		var ox := 4.0 if hov else 0.0
		var w := size.x
		var h := size.y
		var bg: Color
		var top: Color
		var left: Color
		var bot := Color("#3a2608") if primary else Color("#2a1c12")
		if primary:
			bg = Color("#a8781c") if hov else Color("#8a6414")
			top = Color("#f2c14e"); left = Color("#c9a227")
		else:
			bg = Color("#6b4a30") if hov else Color("#5a3d28")
			top = Color("#a8784a") if hov else Color("#8a5a3a")
			left = Color("#8a5a3a") if hov else Color("#6b4a30")
		var dn := 0.0   # 웹: 간판 단추는 눌러도 올렸을 때 모습 그대로
		U.Draw.cut_rect(self, Rect2(ox, dn, w, h), Color("#0b0a10"))
		draw_rect(Rect2(ox + 2, dn + 2, w - 4, h - 4), bg)
		draw_rect(Rect2(ox + 2, dn + 2, 2, h - 4), left)
		draw_rect(Rect2(ox + 2, dn + h - 4, w - 4, 2), bot)
		draw_rect(Rect2(ox + 2, dn + 2, w - 4, 2), top)
		for nx in [ox + 14, ox + w - 2 - 12 - 4]:   # 못
			var ny := floorf(2 + (h - 4) / 2.0 - 2) + dn
			draw_rect(Rect2(nx, ny, 4, 4), Color("#8a7a62"))
			draw_rect(Rect2(nx + 1, ny + 1, 3, 3), Color("#1a120b"))

# ================= 그림: 장마 앞 밤의 갱구와 촛불(웹 drawTitle) =================
const SKY := ["#0b0a10", "#0e0c14", "#121018", "#17141e"]
# 덩이 크기와 사이가 제각각(몰린 곳, 빈 곳)
const CLOUDS := [[6, 7, 30, 6], [44, 9, 16, 4], [61, 5, 22, 5], [118, 8, 34, 6], [150, 4, 12, 3], [203, 9, 20, 5], [222, 6, 14, 4], [281, 7, 30, 6], [316, 4, 14, 4], [24, 17, 22, 4], [97, 14, 10, 3], [139, 16, 24, 4], [258, 15, 12, 3], [301, 18, 16, 4]]
# 줄을 맞춰 서지 않아요: 사이와 발 자리가 한두 점씩 달라요
const JIT := [[0, 0], [-2, 1], [1, 0], [-3, 1], [2, 0], [0, 1], [-1, 0], [3, 1], [-2, 0], [1, 1]]
static var _stars = null

static func _stars_list() -> Array:   # 웹 TITLE_STARS(JS 배정밀도 곱셈 그대로)
	if _stars != null: return _stars
	var a := []
	var q := 7
	for i in 46:
		q = Pix.lcg(q)
		var x := (q >> 8) % 320
		q = Pix.lcg(q)
		a.append([x, (q >> 8) % 92, i])
	_stars = a
	return a

static func _art(m) -> Control:
	var art := Control.new()
	art.position = Vector2.ZERO
	art.size = Vector2(320, 180)
	art.scale = Vector2(4, 4)
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chars := Meta.openChars(m)
	art.add_child(Layer.make(_sky, false))
	art.add_child(Layer.make(_star_layer, true))
	art.add_child(Layer.make(_land, false))
	art.add_child(Layer.make(_glow, true))
	art.add_child(Layer.make(func(g: Pix, _t: float): _front(g, chars), false))
	art.add_child(Layer.make(_flame, true))
	return art

static func _flick(now: float) -> float:   # 불꽃은 90 ms마다 한 번 떨려요
	var fl := floorf(now / 90.0)
	var n := sin(fl * 12.9898) * 43758.5453
	return n - floorf(n)

static func _sky(g: Pix, _now: float) -> void:
	for i in 4: g.rc(SKY[i], 0, i * 30, 320, 30)
	for i in range(1, 4):
		var x := i % 2
		while x < 320:
			g.rc(SKY[i], x, i * 30 - 1, 1, 1)
			x += 2

static func _star_layer(g: Pix, now: float) -> void:
	var t := now / 1000.0
	for st in _stars_list():
		var tw := sin(t * 0.7 + st[2] * 1.7) > 0.75
		g.rc("#a59fb3" if tw else ("#3a3542" if st[2] % 3 else "#5d5868"), st[0], st[1], 1, 1)

static func _land(g: Pix, _now: float) -> void:
	g.set_fill("#19161f")   # 장마 앞: 위쪽 하늘을 덮어 오는 낮은 구름(움직이지 않음)
	for c in CLOUDS: g.ellipse(c[0], c[1] + 1, c[2], c[3])
	g.set_fill("#121019")
	g.fr(0, 0, 320, 6)
	for c in CLOUDS: g.ellipse(c[0], c[1], c[2], c[3])
	for x in 320:   # 먼 산
		var y := 102 + J.round_(6 * sin(x / 23.0) + 3 * sin(x / 9.0 + 1))
		g.rc("#141119", x, y, 1, 132 - y)
	for x in range(150, 320):   # 갱구가 난 언덕
		var hy := J.round_(132 - (x - 150) * 0.72) if x < 236 else J.round_(70 + (x - 236) * 0.1)
		g.rc("#1f1b26", x, hy, 1, 132 - hy)
	for q in [[176, 118], [196, 104], [268, 92], [292, 110], [304, 84], [262, 120], [184, 126]]:
		g.rc("#29243a", q[0], q[1], 3, 1); g.rc("#17141e", q[0], q[1] + 1, 3, 1)
	g.rc("#1d1a24", 0, 132, 320, 48); g.rc("#2a2633", 0, 132, 320, 1)
	var sy := 136
	while sy < 180:   # 침목
		var l0 := J.round_(220 - (sy - 132) * 0.5)
		var r0 := J.round_(242 + (sy - 132) * 0.5)
		g.rc("#2a2018", l0 - 2, sy, r0 - l0 + 5, 2)
		sy += 7
	for yy in range(132, 180):   # 레일
		g.rc("#3a3542", J.round_(220 - (yy - 132) * 0.5), yy, 1, 1); g.rc("#3a3542", J.round_(242 + (yy - 132) * 0.5), yy, 1, 1)
	g.rc("#0b0a10", 213, 93, 36, 39)   # 갱구 안
	g.rc("#5a3d28", 208, 93, 5, 39); g.rc("#3d2a1c", 212, 93, 1, 39); g.rc("#5a3d28", 249, 93, 5, 39); g.rc("#3d2a1c", 253, 93, 1, 39)
	g.rc("#5a3d28", 204, 89, 26, 5); g.rc("#5a3d28", 230, 88, 28, 5); g.rc("#3d2a1c", 204, 93, 26, 1); g.rc("#3d2a1c", 230, 92, 28, 1); g.rc("#7a5538", 204, 89, 26, 1); g.rc("#7a5538", 230, 88, 28, 1)   # 왼쪽이 한 점 처진 문틀
	for i in 16: g.rc("#3d2a1c" if i % 5 == 2 else "#6b4a30", 214 + i * 2, 99 + int(floor(i * 0.6)), 2, 3)   # 입구를 막았다가 한쪽 못이 빠져 늘어진 판자
	g.rc("#a7adbc", 215, 100, 1, 1); g.rc("#2a2633", 245, 109, 1, 1)
	g.rc("#7a5538", 248, 104, 1, 28)   # 촛불 쪽 기둥 안쪽만 빛을 받아요

static func _glow(g: Pix, now: float) -> void:
	var R := 50 + J.round_(_flick(now) * 3 - 1)
	g.fill = Color(1, 0.745, 0.431, 0.026)   # 불꽃 둘레는 작게 몇 겹
	for k in [0.62, 0.44, 0.3, 0.19]: g.circle(228, 118, J.round_(R * k))
	g.fill = Color(1, 0.745, 0.431, 0.03)   # 빛은 땅에 낮고 길게 깔려요(레일을 따라 앞으로)
	for e in [[R + 22, 10], [R, 7], [R - 18, 5]]: g.ellipse(224, 134, e[0], e[1])

static func _front(g: Pix, chars: Array) -> void:   # 앞줄 다섯(갱구 쪽부터), 뒷줄 다섯(조금 높이, 사이사이)
	for k in chars.size():
		if k < 5: continue
		var tx := Spr.tex("minerBy." + String(chars[k]))
		if tx != null: g.spr(tx, 184 - (k - 5) * 24 + JIT[k][0], 127 - tx.get_height() + 2 - JIT[k][1])
	for k in chars.size():
		if k >= 5: continue
		var tx := Spr.tex("minerBy." + String(chars[k]))
		if tx != null: g.spr(tx, 194 - k * 24 + JIT[k][0], 133 - tx.get_height() + 2 + JIT[k][1])
	g.rc("#34303f", 222, 128, 12, 4); g.rc("#2a2633", 222, 131, 12, 1)   # 받침돌
	g.rc("#efe7d6", 227, 121, 3, 7); g.rc("#c9c3d6", 229, 121, 1, 7); g.rc("#1a120b", 228, 120, 1, 1)

static func _flame(g: Pix, now: float) -> void:
	var n := _flick(now)
	var t := now / 1000.0
	var hgt := 5 if n > 0.66 else (4 if n > 0.33 else 3)
	g.rc("#ff8a3d", 227, 120 - hgt, 3, hgt); g.rc("#ffd25a", 228, 119 - hgt, 1, hgt)
	if n > 0.5: g.rc("#ff8a3d", 228, 118 - hgt, 1, 1)
	for i in 6:   # 떠오르는 불티
		var ph := fmod(t * 0.12 + i * 0.167, 1.0)
		g.fill = Color(1, 0.824, 0.353, snappedf(0.7 * (1 - ph), 0.01))
		g.fr(228 + J.round_(sin(t * 0.8 + i * 2.1) * 5), J.round_(113 - ph * 46), 1, 1)

# ================= 점 그림 도우미(웹 rc·pxCircle·pxEllipse·opRain 의 난수) =================
class Pix:
	var g: CanvasItem
	var fill := Color.WHITE
	var clip = null   # Rect2 또는 null(웹 g.save(); g.rect(); g.clip())
	static var _cc := {}
	static func col(s: String) -> Color:   # "#rrggbb" 또는 "rgba(r,g,b,a)"
		if _cc.has(s): return _cc[s]
		var c: Color
		if s.begins_with("rgba("):
			var p := s.substr(5, s.length() - 6).split(",")
			c = Color(float(p[0]) / 255.0, float(p[1]) / 255.0, float(p[2]) / 255.0, float(p[3]))
		else:
			c = Color(s)
		_cc[s] = c
		return c
	# JS (q * 1103515245 + 12345) >>> 0: 곱이 2^53을 넘어 배정밀도로 반올림되는 것까지 같게
	static func lcg(q: int) -> int:
		var v := float(q) * 1103515245.0 + 12345.0
		var r := fmod(v, 4294967296.0)
		if r < 0: r += 4294967296.0
		return int(r)
	func set_fill(s: String) -> void:
		fill = col(s)
	func rc(s: String, x, y, w, h) -> void:
		fill = col(s)
		fr(x, y, w, h)
	func fr(x, y, w, h) -> void:
		var r := Rect2(x, y, w, h).abs()
		if clip != null:
			r = r.intersection(clip)
			if r.size.x <= 0 or r.size.y <= 0: return
		g.draw_rect(r, fill)
	func circle(cx, cy, r) -> void:   # 웹 pxCircle
		for dy in range(-r, r + 1):
			var w := int(floor(sqrt(r * r - dy * dy)))
			fr(cx - w, cy + dy, w * 2 + 1, 1)
	func ellipse(cx, cy, rx, ry) -> void:   # 웹 pxEllipse
		for dy in range(-ry, ry + 1):
			var w := int(floor(rx * sqrt(1.0 - float(dy * dy) / float(ry * ry))))
			fr(cx - w, cy + dy, w * 2 + 1, 1)
	func spr(tex: Texture2D, x, y, flip: bool = false) -> void:
		if tex == null: return
		if flip:
			g.draw_set_transform(Vector2(x + tex.get_width(), y), 0.0, Vector2(-1, 1))
			g.draw_texture(tex, Vector2.ZERO)
			g.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			g.draw_texture(tex, Vector2(x, y))

# 그림 한 겹: painter(Pix, 지금 ms)로 그려요. live 면 매 프레임 다시 그려요(움직이는 것만 따로 겹을 둬요)
class Layer extends Control:
	var painter: Callable
	var live := false
	var pix := Pix.new()
	static func make(fn: Callable, is_live: bool, sz: Vector2 = Vector2(320, 180)) -> Layer:
		var l := Layer.new()
		l.painter = fn
		l.live = is_live
		l.size = sz
		return l
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_dt: float) -> void:
		if live: queue_redraw()
	func _draw() -> void:
		pix.g = self
		pix.clip = null
		painter.call(pix, float(Time.get_ticks_msec()))

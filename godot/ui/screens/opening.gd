# 오프닝 3컷 만화(웹 openingHtml·drawOpening·openingNext·openingEnd, R52, 02 6.12). 시안 A 팔레트의 단순한 픽셀 그림.
# 컷마다 156×117 점을 2배로(캐릭터와 같은 점 크기): 1 비 오는 폐광 마을 골목의 헐값 전단, 2 비 오는 밤 달못 중개소의 권리증,
# 3 장마 구름 아래 갱구(02 3장, reviews/27 4장). 아직 안 넘긴 컷은 흐리게(0.12).
# 첫 판: 만화 뒤 곧장 지하 1층으로, 권리증은 첫 밤에(reviews/16).
extends RefCounted

const T = preload("res://ui/screens/title.gd")
const U = preload("res://ui/screens/settle.gd")

static func build(m) -> Control:
	var k := int(J.or2(m.ui.get("opening"), 0))
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(Kit.dim(Color("#0b0a10")))
	var ops: Array = m.core.TEXT.opening
	var x0 := 156.0   # 웹: 1010 폭 창 안에 312 폭 칸 셋(칸 그림은 테까지 318이라 조금 넘쳐요)
	var y0 := 178.0
	var arts := [_art1, _art2, _art3]
	for i in ops.size():
		var o = ops[i]
		var on := i <= k
		var col := Control.new()
		col.position = Vector2(x0 + i * (312 + 16), y0)
		col.size = Vector2(318, 320)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.modulate.a = 1.0 if on else 0.12
		var frame := ColorRect.new()   # 3 px 테 #34303f
		frame.color = Color("#34303f")
		frame.size = Vector2(318, 240)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(frame)
		var art := Control.new()
		art.position = Vector2(3, 3)
		art.size = Vector2(156, 117)
		art.scale = Vector2(2, 2)
		art.clip_contents = true
		art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i < arts.size(): art.add_child(T.Layer.make(arts[i], false, Vector2(156, 117)))
		col.add_child(art)
		if on:
			var txt: String
			if J.t(o.get("who")): txt = "[color=#ffd25a][b]%s[/b][/color]: \"%s\"" % [o.who, o.cap]
			else: txt = String(o.cap)
			var r := Kit.rich(txt, 312, 15)
			r.position = Vector2(0, 248)
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(r)
		root.add_child(col)
	var skip := Kit.button("건너뛰기", func(): opening_end(m))
	skip.position = Vector2(163, 508)
	root.add_child(skip)
	var nx := Kit.button("시작하기" if k >= 2 else "다음", func(): opening_next(m), true)
	nx.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	nx.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	nx.offset_right = -(1280 - 1117)
	nx.offset_top = 508
	root.add_child(nx)
	root.add_child(U.keys(m, func(e: InputEventKey):   # Enter·Space 다음, Esc 건너뛰기
		if e.echo: return false
		if e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER or e.keycode == KEY_SPACE:
			opening_next(m)
			return true
		if e.keycode == KEY_ESCAPE:
			opening_end(m)
			return true
		return false))
	return root

static func opening_next(m) -> void:
	if m.ui.get("opening") == null: return
	if int(m.ui.opening) >= 2: opening_end(m)
	else:
		m.ui.opening = int(m.ui.opening) + 1
		m.refresh()

static func opening_end(m) -> void:
	var first := not J.t(m.settings.get("openingSeen"))
	m.ui.opening = null
	if first:
		m.settings.openingSeen = true
		m.save_settings()
	var run = m.run
	if first and run != null and J.t(run.get("tutorial")) and run.phase == "deed" and J.eq(run.day, 1) and not m.ui.title:   # 첫 판은 만화 뒤 곧장 지하 1층. 권리증은 첫 밤에
		run.deedLater = true
		m.begin_day()
		return
	m.refresh()

# ================= 그림(웹 OPENING_ART, op* 도우미) =================
static func _glow(g, cx, cy, r, rgb: Color) -> void:   # 웹 opGlow: 세 겹 동그라미
	var ks := [1.0, 0.75, 0.5]
	for i in 3:
		g.fill = Color(rgb.r, rgb.g, rgb.b, 0.05 + i * 0.03)
		g.circle(cx, cy, J.round_(r * ks[i]))

# 납작한 덩이를 겹친 낮은 구름 [x, y, 가로 반지름, 세로 반지름]. edge가 있으면 아랫단에 한 줄 밝게(먼 번개가 비침)
static func _cloud(g, puffs: Array, col: String, edge: String = "") -> void:
	if edge != "":
		g.set_fill(edge)
		for p in puffs: g.ellipse(p[0], p[1] + 1, p[2], p[3])
	g.set_fill(col)
	for p in puffs: g.ellipse(p[0], p[1], p[2], p[3])

# 빗줄기(곧게 내리는 1점 줄, 길이가 조금씩 달라요. 자리는 늘 같음)
static func _rain(g, x0, y0, w, h, n, col: String, len_ := 4, seed_ := 11) -> void:
	var q := seed_
	g.set_fill(col)
	for i in n:
		q = T.Pix.lcg(q)
		var l: int = len_ - (1 if (q >> 4) % 3 == 0 else 0) + (1 if (q >> 6) % 5 == 0 else 0)
		g.fr(x0 + (q >> 8) % w, y0 + (q >> 18) % h, 1, l)

# 갓 아래로 떨어지는 빛: 두 점 줄마다 넓어지는 사다리꼴(lean만큼 옆으로 기울어요)
static func _cone(g, x, y0, y1, w0, w1, lean, col: String) -> void:
	g.set_fill(col)
	var y = y0
	while y < y1:
		var k := float(y - y0) / maxf(1.0, float(y1 - y0))
		var half := J.round_(w0 + (w1 - w0) * k)
		var cx: int = x + J.round_(lean * k)
		g.fr(cx - half, y, half * 2, 2)
		y += 2

# 조금 기운 물건: 따로 그린 [색, x, y, w, h] 들을 세로줄마다 step 점에 한 점씩 내려 붙여요(웹 opTilt)
static func _tilt(g, x, y, w, h, step, rects: Array) -> void:
	for r in rects:
		g.set_fill(r[0])
		for c in range(maxi(0, r[1]), mini(w, r[1] + r[3])):
			var top := maxi(0, r[2])
			var bot := mini(h, r[2] + r[4])
			if bot > top: g.fr(x + c, y + top + int(floor(float(c) / step)), 1, bot - top)

static func _spr(g, name: String, x, y, flip := false) -> void:
	g.spr(Spr.tex(name), x, y, flip)

# 1: 비 오는 밤 폐광 마을 골목. 게시판 전단 사이 한 장만 곡괭이 그림과 한 자리 값. 주인공이 그 앞에 섰다
static func _art1(g, _now: float) -> void:
	g.rc("#100e15", 0, 0, 156, 117)
	var y := 0
	while y < 92:   # 벽돌(몇 장은 빠지거나 색이 달라요)
		var x := -8 if (y / 8) % 2 else 0
		while x < 156:
			var bh := ((x + 8) * 7 + y * 3) % 23
			g.rc("#15121a" if bh == 4 else ("#1e1a24" if bh == 11 else "#1a1720"), x + 1, y + 1, 14, 6)
			if bh != 4: g.rc("#211d29", x + 1, y + 1, 14, 1)
			x += 16
		y += 8
	g.rc("#0d0b12", 97, 17, 4, 2); g.rc("#0d0b12", 99, 19, 2, 3); g.rc("#0d0b12", 100, 22, 3, 1)   # 벽돌 틈 금
	g.rc("#1d1a24", 0, 92, 156, 25); g.rc("#2a2633", 0, 92, 156, 2)   # 젖은 길
	g.rc("#16131c", 6, 100, 22, 2); g.rc("#16131c", 40, 108, 30, 2); g.rc("#16131c", 88, 103, 14, 1)   # 물웅덩이
	# 가로등: 갓 아래로만 빛이 떨어지고, 젖은 길에 길게 비쳐요
	_cone(g, 136, 22, 92, 3, 17, -4, "rgba(255,200,120,0.045)"); _cone(g, 136, 22, 92, 2, 8, -4, "rgba(255,200,120,0.04)")
	g.set_fill("rgba(255,200,120,0.08)"); g.ellipse(132, 95, 24, 2)
	for i in 11: g.rc("rgba(255,210,140,0.11)", 127 + ((i * 5) % 7) - 3, 96 + i * 2, 9 - (i % 4) * 2, 1)   # 물그림자(길게)
	g.rc("#3a3542", 136, 18, 2, 74); g.rc("#5d5868", 129, 16, 13, 3); g.rc("#5d5868", 130, 19, 2, 1); g.rc("#ffd25a", 133, 19, 6, 2); g.rc("#fff4c2", 135, 19, 2, 1)   # 가로등
	g.rc("#0b0a10", 14, 14, 82, 58); g.rc("#5a3d28", 16, 16, 78, 54); g.rc("#3d2a1c", 19, 19, 72, 48)   # 게시판
	g.rc("#2e2018", 40, 72, 2, 9); g.rc("#2e2018", 41, 81, 1, 6); g.rc("#2e2018", 68, 72, 1, 5)   # 게시판 아래 빗물 얼룩
	# 잿빛 전단들: 크기와 자리가 제각각, 한 장은 기울었고 한 장은 반쯤 찢겨 나갔어요
	for q in [[21, 22, "#8a8496", 14, 18], [37, 20, "#a59fb3", 15, 17], [72, 21, "#a59fb3", 13, 16], [21, 44, "#a59fb3", 15, 19], [71, 46, "#8a8496", 14, 12]]:
		g.rc(q[2], q[0], q[1], q[3], q[4])
		for k in int(floor(q[4] / 4.0)): g.rc("#5d5868", q[0] + 2, q[1] + 4 + k * 3, q[3] - 5 - (k % 2) * 3, 1)
		g.rc("#c4432b", q[0] + 6, q[1] - 1, 2, 2)
	_tilt(g, 55, 23, 14, 17, 7, [["#7c7889", 0, 0, 14, 15], ["#5d5868", 2, 4, 9, 1], ["#5d5868", 2, 8, 6, 1], ["#5d5868", 2, 11, 8, 1]])   # 기운 전단
	g.rc("#c4432b", 60, 22, 2, 2)
	g.rc("#3d2a1c", 71, 57, 3, 1); g.rc("#3d2a1c", 74, 56, 3, 2); g.rc("#3d2a1c", 79, 55, 6, 3)   # 찢겨 나간 아래쪽(들쭉날쭉)
	g.rc("#efe7d6", 39, 41, 17, 23); g.rc("#c9c0ad", 54, 41, 2, 23); g.rc("#c4432b", 41, 43, 13, 3)   # 헐값 전단(혼자 흰 종이)
	g.rc("#8a8496", 43, 49, 1, 1); g.rc("#5d5868", 44, 48, 1, 1); g.rc("#5d5868", 45, 47, 5, 1); g.rc("#5d5868", 50, 48, 1, 1); g.rc("#8a8496", 51, 49, 1, 1)   # 곡괭이 날
	g.rc("#3a3542", 46, 48, 3, 1); g.rc("#80583a", 47, 49, 1, 6)   # 곡괭이 자루
	g.rc("#5d5868", 41, 56, 13, 1); g.rc("#c4432b", 44, 59, 6, 3); g.rc("#efe7d6", 46, 59, 1, 3)   # 값 한 자리
	g.rc("#ffd25a", 46, 40, 2, 2)   # 압정
	g.rc("#6e6a7a", 60, 104, 12, 3); g.rc("#5d5868", 62, 105, 6, 1); g.rc("#4a4656", 70, 106, 3, 1); g.rc("#2a2633", 60, 107, 12, 1)   # 떨어져 젖은 전단 한 장
	_spr(g, "minerBy.miner", 96, 70)   # 주인공(뒤에서 비를 맞으며)
	_rain(g, 0, 0, 156, 100, 64, "rgba(165,159,179,0.42)", 4, 29)   # 비

# 2: 달못 중개소. 창밖 먹구름과 비, 책상 위 권리증(빈 도장 칸), 구 실장이 손바닥으로 권한다
static func _art2(g, _now: float) -> void:
	g.rc("#211812", 0, 0, 156, 117)
	var ys := [9, 18, 30, 39, 51, 61]
	for k in ys.size():   # 벽 판자(폭이 제각각)
		g.rc("#1b130e", 0, ys[k], 156, 1)
		if k % 2: g.rc("#1b130e", 40 + k * 13, ys[k] - 9, 1, 9)
	g.rc("#1a120d", 104, 46, 3, 12); g.rc("#1a120d", 105, 58, 2, 5); g.rc("#1a120d", 131, 46, 2, 7)   # 창 아래로 샌 빗물 얼룩
	g.rc("#0b0a10", 100, 8, 44, 36); g.rc("#121018", 102, 10, 40, 32)   # 창
	g.clip = Rect2(102, 10, 40, 32)
	g.rc("#17141e", 102, 30, 40, 12)   # 먼 하늘(구름 밑이 조금 밝음)
	g.rc("#24202d", 102, 10, 40, 4); _cloud(g, [[103, 14, 7, 3], [117, 15, 11, 4], [139, 13, 8, 3]], "#24202d")
	_cloud(g, [[101, 21, 10, 3], [113, 23, 6, 3], [129, 20, 11, 4], [144, 23, 6, 2]], "#34303f", "#4a4558")   # 먹구름(아랫단에 마을 불빛이 조금 비침)
	g.rc("#0e0c14", 102, 36, 40, 6)
	for r in [[102, 34, 5], [108, 35, 3], [112, 33, 6], [120, 35, 4], [126, 34, 7], [135, 36, 3], [139, 33, 3]]: g.rc("#0e0c14", r[0], r[1], r[2], 2)   # 건너편 지붕들
	_rain(g, 102, 24, 40, 18, 22, "rgba(165,159,179,0.5)", 3)   # 비
	g.clip = null
	g.rc("#5a3d28", 121, 10, 2, 32); g.rc("#5a3d28", 102, 25, 40, 2)   # 창살
	g.rc("rgba(165,159,179,0.55)", 108, 14, 1, 2); g.rc("rgba(165,159,179,0.55)", 130, 31, 1, 3); g.rc("rgba(165,159,179,0.55)", 137, 16, 1, 2)   # 유리에 맺힌 빗방울
	g.rc("#6b4426", 98, 44, 48, 2)   # 창턱
	_tilt(g, 10, 13, 30, 38, 11, [   # 벽 액자: 시세표(못 하나에 걸려 조금 기울었어요)
		["#3a3542", 0, 1, 30, 36], ["#efe7d6", 3, 4, 24, 2], ["#efe7d6", 3, 9, 20, 1], ["#efe7d6", 3, 13, 22, 1],
		["#c4432b", 3, 17, 4, 14], ["#c4432b", 9, 23, 4, 8], ["#f2c14e", 15, 20, 4, 11], ["#c4432b", 21, 27, 4, 4]])
	g.rc("#a7adbc", 24, 12, 1, 1)   # 못
	_spr(g, "broker", 62, 30)   # 구 실장
	# 책상 등: 초록 갓 아래로만 빛이 떨어져 책상 위에 밝은 자리를 만들어요
	_cone(g, 28, 57, 66, 6, 17, 2, "rgba(255,220,150,0.13)"); _cone(g, 28, 57, 66, 4, 9, 2, "rgba(255,220,150,0.12)")
	g.rc("#2a2633", 26, 56, 2, 10); g.rc("#2e6a3a", 20, 52, 16, 5); g.rc("#3f8a4a", 21, 52, 6, 1); g.rc("#ffd25a", 22, 57, 12, 1)
	g.rc("#0b0a10", 0, 64, 156, 2); g.rc("#8a5a3a", 0, 66, 156, 5); g.rc("#6b4426", 0, 71, 156, 46)
	for x in [0, 21, 58, 77, 112, 139]: g.rc("#5a3a22", x, 71, 1, 46)   # 책상(판자 폭이 제각각)
	g.rc("#a8784a", 11, 66, 36, 5); g.rc("#c9955e", 17, 66, 22, 2); g.rc("#7a5232", 11, 71, 36, 3)   # 등 아래 밝은 자리
	g.rc("#7a4e30", 3, 80, 6, 1); g.rc("#7a4e30", 128, 96, 7, 1); g.rc("#7a4e30", 26, 104, 4, 1); g.rc("#7a4e30", 30, 105, 3, 1)   # 긁힌 자국
	g.rc("#5a3a22", 136, 77, 6, 1); g.rc("#5a3a22", 135, 78, 1, 3); g.rc("#5a3a22", 142, 78, 1, 3); g.rc("#5a3a22", 136, 81, 6, 1)   # 찻잔 자국
	g.rc("#c9c0ad", 4, 88, 22, 14); g.rc("#e9dfc8", 6, 86, 22, 14); g.rc("#8a8496", 9, 89, 14, 1); g.rc("#8a8496", 9, 92, 10, 1)   # 비뚤게 쌓인 서류
	g.rc("#0b0a10", 38, 74, 80, 34); g.rc("#e9dfc8", 39, 75, 78, 32); g.rc("#3a3542", 45, 79, 40, 2); g.rc("#8a8496", 45, 84, 60, 1)   # 권리증
	g.rc("#6b4426", 114, 74, 4, 1); g.rc("#6b4426", 115, 75, 3, 1); g.rc("#6b4426", 116, 76, 2, 1); g.rc("#c9c0ad", 113, 75, 1, 1); g.rc("#c9c0ad", 113, 76, 2, 1); g.rc("#c9c0ad", 114, 77, 2, 1)   # 접힌 귀퉁이
	for k in 5:   # 빈 도장 칸 다섯
		var cx := 52 + k * 13
		g.set_fill("#b8322a"); g.circle(cx, 97, 5)
		g.set_fill("#e9dfc8"); g.circle(cx, 97, 4)
	g.rc("#f0c39a", 84, 66, 8, 4); g.rc("#c9936a", 84, 69, 8, 1)   # 권하는 손
	g.rc("#1a1420", 120, 86, 2, 18); g.rc("#c4432b", 119, 82, 4, 5)   # 도장

# 3: 장마 구름 아래 갱구. 멀리 빗줄기와 번개 한 줄기. 촛불 하나를 든 주인공이 들어가고, 옆에서 곽 씨가 손을 든다
static func _art3(g, _now: float) -> void:
	var sky := ["#0e0c14", "#121018", "#17141e", "#1d1a26"]
	g.rc(sky[3], 0, 0, 156, 117)
	for i in 4: g.rc(sky[i], 0, i * 16, 156, 16)
	_rain(g, 2, 30, 44, 34, 24, "rgba(110,104,128,0.35)", 5, 17)   # 먼 산 위로 벌써 내리는 비
	_glow(g, 128, 40, 14, Color8(201, 195, 214))
	var bolt := [[124, 30], [126, 33], [125, 36], [127, 38], [129, 41], [128, 44], [130, 47], [131, 50], [130, 53]]
	for k in bolt.size():   # 먼 번개 한 줄기
		var q = bolt[k]
		g.rc("#e9e4f5", q[0], q[1], 1, 3)
		if k == 4: g.rc("#a59fb3", q[0] + 1, q[1] + 1, 2, 1)
	g.rc("#15121c", 0, 0, 156, 8); _cloud(g, [[5, 9, 12, 4], [31, 10, 21, 6], [70, 8, 12, 4], [97, 10, 24, 6], [146, 9, 14, 5]], "#15121c")   # 낮게 깔린 장마 구름 세 겹(덩이 크기와 사이가 제각각)
	_cloud(g, [[-4, 20, 12, 5], [19, 22, 19, 6], [52, 19, 10, 4], [79, 22, 20, 6], [111, 21, 11, 4], [132, 20, 9, 4], [151, 22, 15, 5]], "#1d1a25", "#262230")
	_cloud(g, [[7, 30, 16, 4], [41, 32, 9, 3], [58, 29, 14, 4], [92, 31, 10, 3]], "#25212e", "#2f2b3a")
	_cloud(g, [[116, 31, 13, 4], [145, 32, 11, 3]], "#25212e", "#4a4558")   # 번개 쪽 아랫단은 밝게
	for x in 156:   # 산(구름 밑 하늘보다 어둡게)
		var y := 60 + J.round_(5 * sin(x / 17.0) + 3 * sin(x / 7.0 + 2))
		g.rc("#15121b", x, y, 1, 117 - y)
	g.rc("#211d29", 0, 92, 156, 25); g.rc("#2a2633", 0, 92, 156, 1)
	# 촛불 빛: 불꽃 둘레는 작게, 땅에는 앞으로 길게 깔려요
	g.set_fill("rgba(255,190,110,0.06)"); g.ellipse(74, 97, 32, 5); g.set_fill("rgba(255,190,110,0.05)"); g.ellipse(74, 96, 18, 3)
	var sl := [96, 101, 107, 111, 116]
	for k in sl.size():   # 침목(사이가 제각각, 하나는 부러짐)
		var y: int = sl[k]
		var l0 := J.round_(62 - (y - 92) * 0.4)
		var r0 := J.round_(80 + (y - 92) * 0.4)
		if k == 2:
			g.rc("#2a2018", l0 - 2, y, 8, 2); g.rc("#2a2018", l0 + 9, y + 1, r0 - l0 - 6, 2)
		else: g.rc("#2a2018", l0 - 2, y, r0 - l0 + 5, 2)
	for y in range(92, 117):   # 레일
		g.rc("#3a3542", J.round_(62 - (y - 92) * 0.4), y, 1, 1); g.rc("#3a3542", J.round_(80 + (y - 92) * 0.4), y, 1, 1)
	g.rc("#0b0a10", 50, 52, 42, 40); g.rc("#5a3d28", 44, 50, 6, 42); g.rc("#3d2a1c", 48, 50, 2, 42); g.rc("#5a3d28", 92, 50, 6, 42); g.rc("#3d2a1c", 96, 50, 2, 42)
	g.rc("#7a5538", 40, 47, 30, 5); g.rc("#7a5538", 70, 46, 32, 5); g.rc("#3d2a1c", 40, 51, 30, 1); g.rc("#3d2a1c", 70, 50, 32, 1); g.rc("#3d2a1c", 69, 47, 1, 4)   # 갱구(문틀 들보가 이어 붙인 두 토막)
	g.rc("#8a5f3a", 91, 58, 1, 34)   # 촛불 쪽 기둥 안쪽만 빛을 받아요
	for i in 12: g.rc("#3d2a1c" if i % 4 == 1 else "#6b4a30", 52 + i * 3, 56 + int(floor(i * 0.9)), 3, 2)   # 입구에 박았다가 한쪽이 늘어진 판자
	g.set_fill("rgba(255,190,110,0.05)"); g.circle(80, 72, 12); g.set_fill("rgba(255,190,110,0.06)"); g.circle(80, 72, 6)   # 불꽃 둘레(작게)
	_spr(g, "minerBy.miner", 58, 68)   # 주인공
	g.rc("#efe7d6", 80, 74, 2, 5); g.rc("#ff8a3d", 80, 71, 2, 3); g.rc("#ffd25a", 80, 70, 1, 2)   # 촛불 하나
	g.rc("#5a3d28", 118, 88, 18, 6); g.rc("#3d2a1c", 118, 93, 18, 1); g.rc("#3d2a1c", 126, 88, 1, 5); g.rc("#a7adbc", 120, 89, 1, 1); g.rc("#4a3020", 132, 88, 4, 1)   # 나무 궤짝(널 이음매, 못, 깨진 모서리)
	_spr(g, "kwak", 114, 66, true)   # 곽 씨(갱구 쪽을 본다)

# 정산(하루 끝): 오늘 주머니 → 금고. 웹 ui.js settleHtml / settleNext / settleTick / stampProgress 를 옮긴 것.
# 줄은 차례로 떠오르고(fadein 0.15초, 120 ms 간격), 주머니가 금고로 옮겨 가는 숫자 세기(600 ms)는 웹과 같은 때에 돌아요.
# 시작 시각은 m.ui.settleT0(웹 ui.settleT0). 화면을 다시 만들어도 같은 정산이면 처음부터 다시 돌지 않아요.
# 아래쪽 '같이 쓰는 조각'(창 틀, 줄, 키, 연출 노드, 플레이 기록)은 payment·final·box·title·setup·deed_late 도 preload 해서 써요.
extends RefCounted

static func build(m) -> Control:
	var run = m.run
	var core = m.core
	var S = run.settle
	record_day(m)   # 하루가 끝날 때 플레이 기록 한 줄(웹 recordDay)
	var title: String
	if S.reason == "collapse": title = "쓰러졌습니다 · 구조꾼 곽 씨가 업고 나왔습니다"
	elif S.reason == "return": title = "일찍 올라왔습니다" + ((" · 버린 촛불 " + n(run.d.candle)) if run.get("d") != null and run.d.candle > 0 else "")
	elif J.t(core.CONFIG.features.get("embers")): title = "불씨까지 다 쓰고 올라왔습니다"
	else: title = "촛불을 다 쓰고 올라왔습니다"
	var key := "%s:%s:%s" % [J.str_(run.seed), J.str_(S.day), J.str_(run.stamps)]
	if m.ui.get("settleKey") != key:   # 이 정산을 처음 그릴 때만 시계를 맞춰요
		m.ui.settleKey = key
		m.ui.settleT0 = now()
	var dl := scene_dialog(n(S.day) + "일째 끝" + h2sub(" · " + title), 640, true, DIM82)
	var c: VBoxContainer = dl.content
	var fades: Array = []   # [노드, 늦춤 ms]
	if J.t(S.get("quote")):
		var q := quote("구조꾼 곽 씨: \"" + str(S.quote) + "\"")
		c.add_child(q); fades.append([q, 0])
	c.add_child(h3("층별 수입"))
	var delay := 250
	var i := 0
	for fl in S.floors:
		if i >= 6: break
		i += 1
		var r := row("지하 " + n(fl.depth) + "층 (" + str(core.RULES[fl.rule].name) + ")", Kit.fmt(fl.value))
		c.add_child(r); fades.append([r, delay]); delay += 120
	var L = S.lines
	var extra: Array = []
	if J.t(L.get("gravel")): extra.append(row("그중 자갈" + ("(큰 와르르)" if core.CONFIG.features.get("gravel") == "chain" else ""), Kit.fmt(L.gravel), true))
	if J.t(L.get("sold")): extra.append(row("그중 곽 씨에게 판 도구", Kit.fmt(L.sold), true))
	if J.t(L.get("fee")): extra.append(row("그중 일꾼 일당", "−" + Kit.fmt(L.fee), true))
	if J.t(L.get("kwak")): extra.append(row(str(core.TEXT.vaultTools.kwakLine), Kit.fmt(L.kwak), true))
	if J.t(L.get("tooth")): extra.append(row(str(core.TEXT.vaultTools.toothLine), "−" + Kit.fmt(L.tooth), true))
	if J.t(L.get("drip")): extra.append(row("촛농 받이(남은 촛불)", Kit.fmt(L.drip)))
	for q in J.or2(S.get("vault"), []):   # 금고로 바로 들어간 돈(광차, 깊은 주머니, 이자 장부)
		extra.append(row(str(q.label) + " · " + str(core.TEXT.vaultTools.vaultNote), Kit.fmt(q.n)))
	if J.t(L.get("order")): extra.append(row("주문 보수", Kit.fmt(L.order)))
	for r in extra:
		c.add_child(r); fades.append([r, delay]); delay += 120
	m.ui.settleDur = delay + 1100
	# 오늘 주머니 ────▶ 금고: 주머니가 0으로 줄고 금고가 늘어요(웹 settleTick)
	var pocket := Kit.hbox([], 14)
	pocket.alignment = BoxContainer.ALIGNMENT_BEGIN
	pocket.add_child(gap(0, 14))
	pocket.add_child(icon("pouch", 32))
	var pl := Kit.label("오늘 주머니 ", 17)
	var pn := px_label(Kit.fmt(S.gross), 16)
	pn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pocket.add_child(Kit.hbox([pl, pn], 0))
	var lost_l: Label = null
	if J.t(S.get("lost")):
		lost_l = Kit.label("(절반은 곽 씨 수고비 -" + Kit.fmt(S.lost) + ")", 12, Kit.MUTED)
		lost_l.modulate.a = 0.0
		pocket.add_child(lost_l)
	pocket.add_child(Kit.label("────▶", 17, Kit.MUTED))
	pocket.add_child(icon("coins", 32))
	var vn := px_label(Kit.fmt(S.before), 24, Kit.ACC)
	vn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pocket.add_child(Kit.hbox([Kit.label("금고 " + Kit.fmt(S.before) + " → ", 17), vn], 0))
	c.add_child(Kit.vbox([gap(0, 6), pocket, gap(0, 6)], 0))
	if J.t(S.get("line")):
		var lq := quote("중개인 구 실장: \"" + str(S.line) + "\"")
		c.add_child(lq); fades.append([lq, delay + 800])
	var o = run.get("order")
	if o != null and core.ORDER_BY_ID.has(o.id):
		var def = core.ORDER_BY_ID[o.id]
		var ob := "주문 " + str(def.text) + ": " + ("[color=#ffd25a]이뤘습니다[/color]" if J.t(o.get("done")) else n(min(o.prog, def.goal)) + "/" + n(def.goal) + " · 못 이뤘습니다")
		var ol := Kit.rich("[color=#a59fb3]" + ob + "[/color]", 580, 14)
		c.add_child(ol); fades.append([ol, delay + 900])
	var np = core.nextPayment(run)
	if np != null and np.day <= run.day and not (J.t(S.get("line")) and str(S.line).contains("도장")):
		var gl := Kit.rich(goal_line(m), 580, 15)
		c.add_child(gl); fades.append([gl, delay + 900])
	if np != null and np.day > run.day:   # 구 실장 말에 이미 있으면 되풀이하지 않아요
		var sp := stamp_progress(m, np)
		c.add_child(sp); fades.append([sp, delay + 950])
	var go := Kit.button("도장 찍으러 가기" if J.t(S.get("payDay")) else "상점으로", func(): settle_next(m), true)
	var gr := right_row([go])
	c.add_child(gap(0, 6)); c.add_child(gr); fades.append([gr, delay + 1000])
	# 연출: 줄 떠오르기 + 숫자 세기. settleT0 가 아주 옛날(-1e9)이면 다 보인 채로(웹 .instant)
	var rows: int = S.floors.size()
	var gross = S.gross
	var lost = J.or2(S.get("lost"), 0)
	var before = S.before
	var gain = (S.after - S.before) if S.get("after") != null else S.net
	var tick := func(t: float):
		var k: float = t - float(m.ui.get("settleT0") if m.ui.get("settleT0") != null else -1e9)
		for f in fades:
			if is_instance_valid(f[0]): f[0].modulate.a = clampf((k - f[1]) / 150.0, 0.0, 1.0)
		var t_coin: float = 250 + mini(6, rows) * 120 + 250
		var pk: float = gross
		if J.t(lost):
			var p0 := clampf((k - (t_coin - 200)) / 400.0, 0.0, 1.0)
			pk = J.round_(gross - lost * p0)
			if p0 > 0 and lost_l != null: lost_l.modulate.a = 1.0
			t_coin += 400
		var p := clampf((k - t_coin - 230) / 600.0, 0.0, 1.0)
		pn.text = Kit.fmt(J.round_(pk * (1 - p)))
		vn.text = Kit.fmt(J.round_(before + gain * p))
	dl.root.add_child(anim(tick))
	dl.root.add_child(keys(m, func(e: InputEventKey):
		if e.echo or not (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER or e.keycode == KEY_SPACE): return false
		settle_next(m)
		return true))
	click_through(dl.root, func(): settle_next(m))   # 창이나 바탕을 눌러도(단추 말고) 넘어가요(웹 OV 클릭)
	return dl.root

# 웹 settleNext: 연출 중이면 한 번은 다 보이게만, 그다음에 넘어가요
static func settle_next(m) -> void:
	if m.run == null or m.run.phase != "settle" or m.ui.look != null or m.confirm_state() != null: return
	var t0 = m.ui.get("settleT0")
	if t0 != null and now() - float(t0) < float(J.or2(m.ui.get("settleDur"), 0)) and float(t0) > -1e8:
		m.ui.settleT0 = -1e9
		return
	m.act("afterSettle")

# 다음 도장까지 얼마나 모았는지: 도장 모양 칸이 금고만큼 차요(reviews/16)
static func stamp_progress(m, np) -> Control:
	var run = m.run
	var names: Array = m.core.stampNames(run)
	var idx: int = m.core.pays(run).find(np)
	var have = min(run.cash, np.amount)
	var k: float = float(have) / float(np.amount) if J.t(np.amount) else 1.0
	var h := Kit.hbox([], 10)
	var slot := Slot.new()
	slot.custom_minimum_size = Vector2(34, 34)
	slot.fill = k
	h.add_child(slot)
	var right := Kit.vbox([], 3)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar := Bar.new()
	bar.custom_minimum_size = Vector2(0, 8)
	bar.k = k
	right.add_child(bar)
	var nm = names[idx] if idx >= 0 and idx < names.size() else np.name
	right.add_child(note(J.replace1(J.replace1(J.replace1(m.core.TEXT.firstRun.progress, "{name}", str(nm)), "{amt}", Kit.fmt(np.amount)), "{have}", Kit.fmt(have))))
	h.add_child(right)
	return Kit.vbox([gap(0, 4), h], 0)

# 점선 동그라미 도장 칸(웹 .stampSlot). fill 은 아래부터 차오르는 몫(동그라미 안만)
class Slot extends Control:
	var fill := 0.0
	var dash := Color("#a59fb3")
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var r := size.x / 2.0
		var cc := size / 2.0
		if fill > 0:   # 동그라미 안쪽만: 줄마다 폭을 재요
			var top := size.y - size.y * fill
			for y in range(int(top), int(size.y)):
				var dy := (y + 0.5) - cc.y
				var w := sqrt(maxf(0.0, (r - 2) * (r - 2) - dy * dy))
				if w > 0: draw_rect(Rect2(cc.x - w, y, w * 2, 1), Color(0.769, 0.263, 0.169, 0.55))
		Draw.dashed_circle(self, cc, r - 1, dash, 2.0)

# 다음 도장까지 막대(웹 높이 8, 바탕 #2a2633, 테 #3a3542, 채움 #c4432b)
class Bar extends Control:
	var k := 0.0
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#3a3542"))
		draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color("#2a2633"))
		draw_rect(Rect2(1, 1, (size.x - 2) * k, size.y - 2), Color("#c4432b"))


# 그리기 도우미(안쪽 클래스에서도 Draw.xxx 로 불러요)
class Draw:
	# 네모 안쪽 둘레에 t 두께 테(웹 inset 0 0 0 t 그림자)
	static func ring_rect(ci: CanvasItem, r: Rect2, t: float, col: Color) -> void:
		ci.draw_rect(Rect2(r.position.x, r.position.y, r.size.x, t), col)
		ci.draw_rect(Rect2(r.position.x, r.end.y - t, r.size.x, t), col)
		ci.draw_rect(Rect2(r.position.x, r.position.y + t, t, r.size.y - t * 2), col)
		ci.draw_rect(Rect2(r.end.x - t, r.position.y + t, t, r.size.y - t * 2), col)
	# 웹 clip-path --cut: 모서리를 2 px 깎은 네모
	static func cut_rect(ci: CanvasItem, r: Rect2, col: Color) -> void:
		var x := r.position.x
		var y := r.position.y
		var w := r.size.x
		var h := r.size.y
		ci.draw_rect(Rect2(x + 2, y, w - 4, 1), col)
		ci.draw_rect(Rect2(x + 1, y + 1, w - 2, 1), col)
		ci.draw_rect(Rect2(x, y + 2, w, h - 4), col)
		ci.draw_rect(Rect2(x + 1, y + h - 2, w - 2, 1), col)
		ci.draw_rect(Rect2(x + 2, y + h - 1, w - 4, 1), col)
	# 점선 동그라미(웹 border dashed + border-radius 50%)
	static func dashed_circle(ci: CanvasItem, cc: Vector2, r: float, col: Color, w: float) -> void:
		var seg := maxi(8, int(TAU * r / 6.0))
		if seg % 2 == 1: seg += 1
		for i in seg:
			if i % 2 == 1: continue
			var a0 := TAU * i / seg
			ci.draw_arc(cc, r, a0, a0 + TAU / seg, 4, col, w)

# ================= 같이 쓰는 조각(payment·final·box·title·setup·deed_late 가 preload 해서 써요) =================

const DIM82 := Color(0.043, 0.039, 0.063, 0.82)   # 웹 .dim 바탕

static func now() -> float:   # 웹 performance.now()
	return float(Time.get_ticks_msec())

# 웹 .px 숫자 글꼴(Press Start 2P). 한글은 기본 글꼴(Galmuri11)
const PX_FONT := "res://assets/fonts/PressStart2P-Regular.ttf"
static var _px: Font = null

static func px_font() -> Font:
	if _px == null: _px = load(PX_FONT) if ResourceLoader.exists(PX_FONT) else Kit.px_font()
	return _px

static func px(t: String) -> String:   # BBCode 안의 .px 숫자
	return "[font=" + PX_FONT + "]" + t + "[/font]" if ResourceLoader.exists(PX_FONT) else t

static func px_label(t: String, size: int, col: Color = Kit.TEXT) -> Label:
	var l := Kit.label(t, size, col)
	l.add_theme_font_override("font", px_font())
	return l

static func n(x) -> String:   # 숫자를 글자로(정수인 float 은 정수로)
	return str(J.num(x))

# 제목 뒤 곁말(날짜, 까닭)은 한 단 낮게: 굵은 제목 안에서 굵기를 잠깐 풀어요
static func h2sub(t: String) -> String:
	return "[/b][font_size=16][color=#c9c3d6]" + t + "[/color][/font_size][b]"

static func gap(w: float, h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

# 작은 그림(웹 iconHtml(name, size)): 점 크기를 지키며 size 픽셀로
static func icon(name: String, px: float) -> TextureRect:
	var r := Spr.rect(name, 1.0)
	r.custom_minimum_size = Vector2(px, px)
	r.size = r.custom_minimum_size
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r

# 장면 창(웹 .dlg). page 면 위 72 px(날짜 줄)를 비우고 그 아래 가운데(웹 #stage.page: top 390), 아니면 화면 가운데.
# 창이 영역보다 길면 그 안에서 스크롤해요. 돌려주는 것: {root, content, frame}
static func scene_dialog(title_bb: String, width: float, page: bool, dim_color: Color, title_color: Color = Kit.ACC) -> Dictionary:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim(dim_color))
	var sc := ScrollContainer.new()
	sc.position = Vector2(0, 72 if page else 0)
	sc.size = Vector2(1280, 636 if page else 720)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.mouse_filter = Control.MOUSE_FILTER_PASS
	root.add_child(sc)
	var cc := CenterContainer.new()
	cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cc.mouse_filter = Control.MOUSE_FILTER_PASS
	sc.add_child(cc)
	Kit.style_scroll(sc)
	var frame := PanelContainer.new()   # 웹 .dlg: 먹선, 나무 테 두 겹, 위·왼쪽 빛, 딱 떨어지는 그림자(Kit.dlg_style)
	frame.add_theme_stylebox_override("panel", Kit.dlg_style("scene"))
	frame.custom_minimum_size.x = width
	cc.add_child(frame)
	var v := Kit.vbox([], 6)
	frame.add_child(v)
	if title_bb != "":
		var t := Kit.rich("[b]" + title_bb + "[/b]", width - 60, 21)
		t.add_theme_color_override("default_color", title_color)
		t.add_theme_color_override("font_shadow_color", Color("#3a2608"))
		t.add_theme_constant_override("shadow_offset_x", 2)
		t.add_theme_constant_override("shadow_offset_y", 2)
		v.add_child(t)
		v.add_child(gap(0, 4))
	return {"root": root, "content": v, "frame": frame}

static func quote(t: String, size: int = 15) -> Label:
	var l := Kit.para(t, 0, size, Kit.SUB)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func note(t: String, color: Color = Kit.MUTED) -> Label:
	var l := Kit.para(t, 0, 12, color)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func h3(t: String) -> Control:   # 웹 .dlg h3: 위 8, 아래 4
	return Kit.vbox([gap(0, 2), Kit.label(t, 14, Kit.MUTED, true)], 0)

static func row(left: String, right: String, muted: bool = false) -> HBoxContainer:   # 웹 .row: 왼쪽 글, 오른쪽 숫자(줄 높이 24)
	var size := 14 if muted else 15
	var col := Kit.MUTED if muted else Kit.TEXT
	var a := Kit.label(left, size, col)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.custom_minimum_size.y = 22
	a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var b := Kit.label(right, size, col)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return Kit.hbox([a, b], 16)

static func right_row(children: Array, gap_px: int = 10) -> HBoxContainer:   # 단추 줄(오른쪽 정렬)
	var h := Kit.hbox([], gap_px)
	h.alignment = BoxContainer.ALIGNMENT_END
	for ch in children: h.add_child(ch)
	return h

static func panel_box(children: Array, line: Color = Color("#0f0d14"), gap_px: int = 4) -> PanelContainer:   # 웹 .panel(안쪽 8·12)
	var p := PanelContainer.new()
	var st: StyleBox = Kit.panel_style() if line == Color("#0f0d14") else Kit.rar_style(line)
	st.content_margin_left = 14; st.content_margin_right = 14; st.content_margin_top = 10; st.content_margin_bottom = 10
	p.add_theme_stylebox_override("panel", st)
	var v := Kit.vbox(children, gap_px)
	p.add_child(v)
	return p


# 02 6.1: "다음 도장까지 120 · 3일째" (BBCode)
static func goal_line(m) -> String:
	var G = m.core.goalInfo(m.run)
	if G == null: return ""
	if G.daysLeft == 0:
		return ("[color=#e5484d]오늘 도장 찍는 날[/color] · [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] 모자랍니다") if G.left > 0 else "[color=#ffd25a]오늘 도장 찍는 날[/color] · 도장 값이 찼습니다"
	if G.left <= 0: return "[color=#ffd25a]도장 값이 찼습니다[/color] · " + n(G.day) + "일째"
	return "다음 도장까지 [b][color=#ffd25a]" + Kit.fmt(G.left) + "[/color][/b] · " + n(G.day) + "일째"

# ---------- 연출·키 노드 ----------
# 매 프레임 fn(지금 ms)을 불러요(웹 requestAnimationFrame 의 settleTick 등). 만들 때 한 번 불러 첫 그림부터 맞게
class Anim extends Control:
	var fn: Callable
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _ready() -> void:
		fn.call(float(Time.get_ticks_msec()))
	func _process(_dt: float) -> void:
		fn.call(float(Time.get_ticks_msec()))

static func anim(fn: Callable) -> Anim:
	var a := Anim.new()
	a.fn = fn
	fn.call(now())
	return a

# 장면 안 키(웹 keydown 의 장면별 갈래). on_key(e) 가 true 면 키를 먹어요. 보기 창·확인 창이 떠 있으면 듣지 않아요
class Keys extends Control:
	var m
	var on_key: Callable
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _unhandled_key_input(e: InputEvent) -> void:
		if not (e is InputEventKey and e.pressed): return
		if m.ui.look != null or m.confirm_state() != null: return
		if on_key.call(e): get_viewport().set_input_as_handled()

static func keys(m, on_key: Callable) -> Keys:
	var k := Keys.new()
	k.m = m
	k.on_key = on_key
	return k

# 단추가 아닌 곳을 누르면 cb(웹: 장면 층을 누르면 다음으로). 단추가 아닌 것은 누름을 위로 흘려보내요
static func click_through(root: Control, cb: Callable) -> void:
	_pass_down(root)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	root.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: cb.call())

static func _pass_down(n: Node) -> void:
	for ch in n.get_children():
		if ch is BaseButton or ch is LineEdit: continue
		if ch is Control and ch.mouse_filter != Control.MOUSE_FILTER_IGNORE: ch.mouse_filter = Control.MOUSE_FILTER_PASS
		_pass_down(ch)

# ================= 플레이 기록(웹 playlog*, 재미 보고서 1주차) =================
# 하루가 끝날 때 한 줄씩 쌓아요: 걸린 시간, 클릭 수, 결과를 모르고 고른 수, 하루가 끝난 이유.
# 웹은 브라우저 저장소에 두고 설정에서 내려받아요. Godot은 user:// 에 두고 '내려받기'는 같은 폴더에 JSON 파일로 써요.
# 하루 시작 시각 m.ui.dayT0(유닉스 ms)·클릭 수 m.ui.dayClicks 는 하루를 여는 쪽(main.begin_day·판 클릭)이 채워요.
const PLAYLOG_FILE := "user://ocd2_playlog.json"
const PLAYLOG_OUT := "user://one-candle-deep-playlog.json"
const PLAYLOG_MAX := 600

static func playlog_load() -> Array:
	if not FileAccess.file_exists(PLAYLOG_FILE): return []
	var v = JSON.parse_string(FileAccess.get_file_as_string(PLAYLOG_FILE))
	return v if v is Array else []

static func playlog_save(list: Array) -> void:
	var f := FileAccess.open(PLAYLOG_FILE, FileAccess.WRITE)
	if f != null: f.store_string(JSON.stringify(list.slice(maxi(0, list.size() - PLAYLOG_MAX))))

static func _uncertain(r) -> int:
	return 0 if r == null else int(J.or2(r.get("bet"), 0)) + int(J.or2(r.get("unknown"), 0)) + int(J.or2(r.get("blastBet"), 0))

static func record_day(m) -> void:
	var run = m.run
	if run == null or not J.t(m.ui.get("dayT0")) or J.t(m.ui.get("dayRecorded")) or run.history.is_empty(): return
	m.ui.dayRecorded = true
	var h = run.history[run.history.size() - 1]
	var list := playlog_load()
	list.append({"at": Time.get_datetime_string_from_system(true) + "Z", "seed": run.seed, "tutorial": J.t(run.get("tutorial")), "day": h.day,
		"ms": int(Time.get_unix_time_from_system() * 1000.0 - float(m.ui.dayT0)), "clicks": int(J.or2(m.ui.get("dayClicks"), 0)),
		"char": run.get("char"), "reason": h.get("reason"), "income": h.get("income"), "depth": h.get("depth"), "candleLeft": h.get("candleLeft"),
		"hpLeft": run.d.hp if run.get("d") != null else null, "stamps": run.stamps, "uncertain": _uncertain(h.get("rec")), "rec": h.get("rec")})
	playlog_save(list)

static func playlog_summary() -> String:
	var L := playlog_load()
	if L.is_empty(): return "아직 기록한 날이 없습니다"
	var ms: Array = L.map(func(x): return float(J.or2(x.get("ms"), 0)))
	ms.sort()
	var med: float = ms[ms.size() >> 1]
	var mins := 0.0
	var unc := 0.0
	for x in L:
		mins += float(J.or2(x.get("ms"), 0)) / 60000.0
		unc += float(J.or2(x.get("uncertain"), 0))
	return "기록한 날 %d일 · 하루에 보통 %d분 %d초 · 운에 맡긴 수 1분에 %s번" % [L.size(), int(floor(med / 60000.0)), J.round_(med / 1000.0) % 60, (J.toFixed(unc / mins, 1) if mins > 0 else "0")]

# 웹 playlogDownload: 기록을 파일로 써요. 돌려주는 것: 쓴 파일의 전체 경로(못 쓰면 "")
static func playlog_download() -> String:
	var f := FileAccess.open(PLAYLOG_OUT, FileAccess.WRITE)
	if f == null: return ""
	f.store_string(JSON.stringify(playlog_load(), " "))
	f.close()
	return ProjectSettings.globalize_path(PLAYLOG_OUT)

static func playlog_clear() -> void:
	playlog_save([])

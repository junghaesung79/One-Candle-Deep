# 판 밖 기록(통계·열림·도감 표시)과 여러 화면이 같이 쓰는 작은 셈. 웹 prototype/src/ui.js 의 같은 이름 함수를 옮긴 것.
# 모두 static 이고 첫 인자는 main(m). 저장은 m.settings(웹 ocd2_settings) + m.save_settings(), m.codex(웹 ocd2_codex) + m.save_codex().
# 웹이 HTML을 돌려주던 함수(dayHead 등)는 꾸밈 없는 글자를 돌려줘요(Label·RichTextLabel 어디에 넣어도 되게).
class_name Meta
extends RefCounted

const NUM_KO := ["", "한", "두", "세", "네", "다섯", "여섯"]

# 웹 settings 의 처음 값. 없는 키만 채워요(타이틀이 처음 그려질 때 한 번)
static func initSettings(m) -> void:
	var d := {"shake": true, "flash": true, "tutorialDone": false, "best": 0, "aim": false, "openingSeen": false, "gradeOpen": 1, "grade": 1, "bestBy": {}, "bubblesOnce": {}}
	for k in d.keys():
		if not m.settings.has(k): m.settings[k] = d[k]
	if not m.codex.has("seen"): m.codex["seen"] = {}

# 진행 중인 판(이어하기 대상): 끝나지 않았고 하루라도 시작했어요
static func inProgress(r) -> bool:
	return r != null and r.get("phase") != "final" and (r.get("d") != null or int(J.or2(r.get("day"), 1)) > 1)

# ---------- 통계(R91): 판 수, 완납, 연속 완납. 판이 끝나거나 진행 중인 판을 버리면 한 판 ----------
static func countRun(m, won: bool) -> void:
	var run = m.run
	if run == null or J.t(run.get("statDone")): return
	run.statDone = true
	var C = m.core
	if m.settings.get("stats") == null: m.settings["stats"] = {"plays": 0, "clears": 0, "streak": 0, "bestStreak": 0}
	var S: Dictionary = m.settings.stats
	var before := openChars(m)
	var st0 = C.poolStageFor(S.get("maxStamps"))
	S.plays = int(J.or2(S.get("plays"), 0)) + 1
	S.maxStamps = max(int(J.or2(S.get("maxStamps"), 0)), int(J.or2(run.get("stamps"), 0)))
	var st1 = C.poolStageFor(S.maxStamps)
	if J.t(C.CONFIG.features.get("toolStages")) and st1 > st0: run.newStage = {"from": st0, "to": st1}   # 판 끝 '이번 계약에서 열린 것'에 새 연장
	var R: Dictionary = J.or2(run.get("stats"), {})   # 새 캐릭터 열기에 쓰는 기록(판을 넘어 모아요)
	S.goblets = int(J.or2(S.get("goblets"), 0)) + int(J.or2(R.get("goblets"), 0))
	S.oFloorMax = max(int(J.or2(S.get("oFloorMax"), 0)), int(J.or2(R.get("oFloorMax"), 0)))
	S.collapses = int(J.or2(S.get("collapses"), 0)) + int(J.or2(R.get("collapses"), 0))
	S.blastMines = int(J.or2(S.get("blastMines"), 0)) + int(J.or2(R.get("blastMines"), 0))
	S.xFloor10 = int(J.or2(S.get("xFloor10"), 0)) + int(J.or2(R.get("xFloor10"), 0))
	if won:
		S.clears = int(J.or2(S.get("clears"), 0)) + 1
		S.streak = int(J.or2(S.get("streak"), 0)) + 1
		S.bestStreak = max(int(J.or2(S.get("bestStreak"), 0)), S.streak)
	else:
		S.streak = 0
	m.save_settings()
	run.newChars = openChars(m).filter(func(id): return not before.has(id))   # 판 끝 화면 '이번 계약에서 열린 것'

# 캐릭터 열기(01 15.6): 광부는 처음부터, 나머지는 조건을 채우면 열려요
static func charOpen(m, id) -> bool:
	var S: Dictionary = J.or2(m.settings.get("stats"), {})
	var B: Dictionary = J.or2(m.settings.get("bestBy"), {})
	match id:
		"miner": return true
		"surveyor": return int(J.or2(S.get("plays"), 0)) >= 1
		"defuser": return int(J.or2(S.get("clears"), 0)) >= 1
		"gambler": return int(J.or2(S.get("maxStamps"), 0)) >= 3
		"blaster": return int(J.or2(B.get("grade:2"), 0)) > 0 or gradeOpenMax(m) >= 3
		"jeweler": return int(J.or2(S.get("goblets"), 0)) >= 1
		"veiner": return int(J.or2(S.get("oFloorMax"), 0)) >= 5
		"foreman": return int(J.or2(S.get("collapses"), 0)) >= 1
		"carpenter": return int(J.or2(S.get("blastMines"), 0)) >= 100
		"powderman": return int(J.or2(S.get("xFloor10"), 0)) >= 1
	return true

static func openChars(m) -> Array:
	var out := []
	for c in m.core.CHARACTERS:
		if charOpen(m, c.id): out.append(c.id)
	return out

# 지금까지 찍어 본 가장 많은 도장 수 → 도구 풀 단계
static func poolStageNow(m):
	return m.core.poolStageFor(J.or2(m.settings.get("stats"), {}).get("maxStamps"))

# 다음 단계가 남았으면 '다음 연장: 두 번째 도장(6일째)을 찍으면 13종이 더 들어옵니다'
static func nextToolsLine(m) -> String:
	var C = m.core
	if not J.t(C.CONFIG.features.get("toolStages")): return ""
	var k := int(poolStageNow(m))
	var P: Array = J.or2(C.CONFIG.get("payments"), [])
	var names = C.stampNames(m.run)
	if k >= C.CONFIG.toolStages.size() - 1 or k >= P.size(): return ""
	var nm := String(names[k]) if k < names.size() else ""
	return String(C.TEXT.firstRun.nextTools).replace("{name}", nm).replace("{day}", str(J.num(P[k].day))).replace("{n}", str(C.stageCount(k + 1)))

# 갱 등급은 캐릭터마다 따로 열려요(R155). 예전 저장(모두 함께 쓰던 등급)은 그때 열려 있던 사람 모두에게 나눠 줘요
static func gradeOpenOf(m, id = null) -> int:
	var st: Dictionary = m.settings
	if st.get("gradeOpenBy") == null:
		st["gradeOpenBy"] = {}
		var legacy := int(J.or2(st.get("gradeOpen"), 1))
		if legacy > 1:
			if st.get("clearedBy") == null: st["clearedBy"] = {}
			for c in openChars(m):
				st.gradeOpenBy[c] = legacy
				st.clearedBy[c] = max(int(J.or2(st.clearedBy.get(c), 0)), legacy - 1)
		m.save_settings()
	return int(J.or2(st.gradeOpenBy.get(J.or2(id, "miner")), 1))

static func gradeOpenMax(m) -> int:   # 예전 저장의 등급도 함께 봐요
	var a := int(J.or2(m.settings.get("gradeOpen"), 1))
	var by: Dictionary = J.or2(m.settings.get("gradeOpenBy"), {})
	for c in m.core.CHARACTERS: a = max(a, int(J.or2(by.get(c.id), 1)))
	return a

static func clearedOf(m, id = null) -> int:   # 그 사람으로 완납한 가장 높은 등급
	return int(J.or2(J.or2(m.settings.get("clearedBy"), {}).get(J.or2(id, "miner")), 0))

static func withRo(w: String) -> String:   # 받침 없거나 ㄹ이면 '로'
	if w == "": return w + "로"
	var c := w.unicode_at(w.length() - 1) - 0xAC00
	if c < 0 or c > 11171: return w + "로"
	var j := c % 28
	return w + ("로" if j == 0 or j == 8 else "으로")

static func statsLine(m) -> String:
	var S = m.settings.get("stats")
	if S == null or not J.t(S.get("plays")): return "아직 끝낸 계약이 없습니다"
	var plays := int(S.plays)
	var clears := int(J.or2(S.get("clears"), 0))
	return "계약 %d번 · 완납 %d(%d%%) · 연속 완납 %d(최고 %d)" % [plays, clears, J.round_(float(clears) / plays * 100.0), int(J.or2(S.get("streak"), 0)), int(J.or2(S.get("bestStreak"), 0))]

static func bestLine(m) -> String:
	var B: Dictionary = J.or2(m.settings.get("bestBy"), {})
	var out := []
	for g in range(1, 4):
		var v = J.or2(B.get("grade:%d" % g), J.or2(m.settings.get("best"), 0) if g == 1 else 0)
		if J.t(v): out.append(gradeName(m, g) + " " + Kit.fmt(v))
	return "최고 점수 " + " · ".join(out) if out.size() else ""

# ---------- 도감과 처음 만남 ----------
static func codexMark(m, ids: Array) -> Array:
	if m.codex.get("seen") == null: m.codex["seen"] = {}
	var nw := []
	for id in ids:
		if J.t(id) and not m.codex.seen.has(id):
			m.codex.seen[id] = 1
			nw.append(id)
	if nw.size(): m.save_codex()
	return nw

# 처음 가진 도구는 이름이 열려요. 웹은 칸이 금빛으로 번지고 설명 칸에 이름을 띄워요.
# 여기서는 도감 표시 + run.newSeen + 설명 글(ui.desc, ui.shopNote.h: BBCode)만
static func reveal(m, ids: Array) -> void:
	var nw := codexMark(m, ids)
	if not nw.size(): return
	if m.run != null:
		if m.run.get("newSeen") == null: m.run.newSeen = []
		m.run.newSeen.append_array(nw)
	var C = m.core
	var last = nw[nw.size() - 1]
	var t = J.or2(C.TOOL_BY_ID.get(last), C.KEEP_BY_ID.get(last))
	if t == null: return
	var h := "[color=#ffd25a]%s[/color] [b]%s[/b]\n%s" % [C.TEXT.revealed, t.name, t.desc]
	m.ui.desc = h
	m.ui.shopNote = {"h": h, "at": Time.get_ticks_msec()}

# 안 가져 본 도구는 이름을 가려요(효과는 보여요). 도감과 같은 규칙
static func tName(m, id) -> String:
	return String(m.core.TOOL_BY_ID[id].name) if J.or2(m.codex.get("seen"), {}).has(id) else String(m.core.TEXT.unknownTool)

static func kName(m, id) -> String:
	return String(m.core.KEEP_BY_ID[id].name) if J.or2(m.codex.get("seen"), {}).has(id) else String(m.core.TEXT.unknownKeep)

static func axisName(m, t) -> String:   # 02 6.11: 화면에 '축'을 쓰지 않는다
	if t.get("kind") == "consumable": return "한 번 쓰는 물건"
	var A: Dictionary = m.core.TEXT.axisName
	return String(J.or2(A.get(J.or2(t.get("axis"), "")), A.get("")))

static func ruleSeen(m, r) -> void:
	if m.ui.get("rulesSeen") == null: m.ui["rulesSeen"] = {}
	m.ui.rulesSeen[r] = true
	if m.settings.get("rulesSeen") == null: m.settings["rulesSeen"] = {}
	if not m.settings.rulesSeen.has(r):
		m.settings.rulesSeen[r] = 1
		m.save_settings()

static func tipSeen(m, k) -> bool:
	var tips: Dictionary = J.or2(m.settings.get("tips"), {})
	var once: Dictionary = J.or2(m.settings.get("bubblesOnce"), {})
	return J.t(tips.get(k)) or J.t(once.get(k)) or (k == "chunk" and J.t(once.get("gold"))) or (k == "box" and J.t(once.get("boxHere")))

static func markTip(m, k) -> void:
	if m.settings.get("tips") == null: m.settings["tips"] = {}
	if J.t(m.settings.tips.get(k)): return
	m.settings.tips[k] = true
	m.save_settings()

# 장면 안 '처음' 안내(R148: 강제). 처음 만난 장면에서만 보이고, 그 장면에 머무는 동안은 그대로 남아요.
# 돌려주는 것: 화면 전체를 덮는 Control(어두운 막 + 안내 상자 + 확인) 또는 null. 화면 root 맨 위에 얹으면
# 확인을 누르기 전에는 그 장면의 다른 단추가 눌리지 않아요.
static func tipNote(m, k):
	var run = m.run
	var C = m.core
	if run != null and J.t(run.get("skipTips")):   # 첫 판 안내를 건너뛴 판: 안내서에만 남겨요
		markTip(m, k)
		return null
	if m.ui.get("tipAck") == null: m.ui["tipAck"] = {}
	if m.ui.get("tipAt") == null: m.ui["tipAt"] = {}
	var at: String
	if run != null and J.t(run.get("practice")):   # 임시 연습 판: 이 페이지에서 한 번 보여 주되 설정에는 남기지 않아요
		if m.ui.tipAck.get(k) == "practice": return null
		at = "practice"
	else:
		at = "%s:%s:%s" % [run.phase, J.str_(run.day), J.str_(run.stamps)]
		if tipSeen(m, k) and m.ui.tipAt.get(k) != at: return null
		if m.ui.tipAck.get(k) == at: return null
		markTip(m, k)
		m.ui.tipAt[k] = at
	m.ui.tipPending = {"k": k, "at": at}
	var M = C.TEXT.guide.meet[k]
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(Kit.dim(Color(0.043, 0.039, 0.063, 0.55)))
	var box := PanelContainer.new()
	var s := Kit.box(Color("#2a2418"), Kit.ACC)
	s.set_content_margin_all(14)
	box.add_theme_stylebox_override("panel", s)
	box.custom_minimum_size.x = 620
	box.position = Vector2((1280 - 620) / 2.0, 520)
	var v := Kit.vbox([], 8)
	v.add_child(Kit.rich("[color=#ffd25a][b]%s · %s[/b][/color]  %s" % [C.TEXT.guide.note, M[0], M[1]], 590, 14))
	var row := Kit.hbox([], 8)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sp)
	row.add_child(Kit.button(String(C.TEXT.coach.ok), func():
		m.ui.tipAck[k] = at
		m.ui.tipPending = null
		m.refresh(), true))
	v.add_child(row)
	box.add_child(v)
	root.add_child(box)
	return root

# ---------- 날짜·도장·등급 ----------
static func stampIdx(m, day) -> int:
	var P = m.core.pays(m.run)
	for i in P.size():
		if J.eq(P[i].day, day): return i
	return -1

static func stampNm(m, day) -> String:
	var i := stampIdx(m, day)
	return String(m.core.stampNames(m.run)[i]) if i >= 0 else ""

static func gradeName(m, g = 1) -> String:
	var N: Array = m.core.CONFIG.gradeNames
	var i := int(J.or2(g, 1)) - 1
	return String(N[i]) if i >= 0 and i < N.size() else String(N[0])

# 머리 줄 날짜: 15일 판은 "n일째 / 15", 끝없는 갱은 "n일째 · 끝없는 갱"
static func dayHead(m) -> String:
	var run = m.run
	return "%s일째 %s" % [J.str_(run.day), ("· " + String(m.core.TEXT.endless.tag)) if J.t(run.get("endless")) else ("/ " + J.str_(m.core.CONFIG.days))]

static func dayLeft(m) -> String:
	if not J.t(m.run.get("endless")): return ""
	var g = m.core.goalInfo(m.run)
	return "도장까지 %s일" % J.str_(g.daysLeft) if g != null else ""

static func seedLine(m) -> String:
	var C = m.core
	return "%s %s · %s%s" % [C.TEXT.seed.label, C.seedCode(m.run.seed), C.CONFIG.genVersion, (" · " + String(C.TEXT.seed.mark)) if J.t(m.run.get("seedSet")) else ""]

static func bestKey(m) -> String:
	return ("daily:" + String(m.run.daily)) if J.t(m.run.get("daily")) else ("grade:%d" % int(J.or2(m.run.get("grade"), 1)))

# ---------- 판 준비에서 쓰는 등급 셈 ----------
static func gradeMulOf(m, g: int):
	return J.or2(J.g(m.core.CONFIG.gradeMul, g - 1), 1)

static func gradePays(m, g: int) -> Array:   # 규칙 모듈의 등급 납부액과 같은 셈
	var gm = gradeMulOf(m, g)
	var out := []
	for p in m.core.CONFIG.payments:
		out.append({"day": p.day, "amount": p.amount if J.eq(gm, 1) else J.round_(p.amount * gm / 10.0) * 10})
	return out

static func gradeRulesLine(m, g: int) -> String:
	var C = m.core
	var out := []
	for r in J.or2(C.CONFIG.get("rulePool"), []):
		if r != "plain": out.append(String(C.RULES[r].name).replace(" 광맥", ""))
	if C.CONFIG.preset == "v22":
		for r in J.or2(C.CONFIG.gradeRules.get(J.k(g)), []): out.append(String(C.RULES[r].name).replace(" 광맥", ""))
	return " · ".join(out)

# 권리증의 불리한 조건 목록(R151): 등급마다 하나씩 쌓이고, 이 등급에서 새로 붙은 것을 표시해요. [{text, nw}]
static func gradePenList(m, g: int) -> Array:
	var C = m.core
	var P: Dictionary = J.or2(C.CONFIG.gradePenalty.get(J.k(g)), {})
	var prev: Dictionary = J.or2(C.CONFIG.gradePenalty.get(J.k(g - 1)), {})
	var T: Dictionary = C.TEXT.gradePenText
	var num := {"candle": C.CONFIG.candleMax + J.or2(P.get("candle"), 0), "capMinus": P.get("capMinus"), "mines": P.get("mines"), "stair": P.get("stair"), "shopMinus": P.get("shopMinus"), "hp": -J.or2(P.get("hp"), 0)}
	var out := []
	for k in C.CONFIG.gradePenOrder:
		if not J.t(P.get(k)): continue
		out.append({"text": String(T[k]).replace("{n}", J.str_(num.get(k))), "nw": not J.t(prev.get(k))})
	return out

static func gradePenLine(m, g: int) -> String:   # 등급이 오를수록 붙는 불리함(R132)
	var C = m.core
	var P: Dictionary = J.or2(C.CONFIG.gradePenalty.get(J.k(g)), {}) if C.CONFIG.preset == "v22" else {}
	var out := []
	if J.t(P.get("candle")): out.append("하루 촛불 " + J.str_(C.CONFIG.candleMax + P.candle))
	if J.t(P.get("capMinus")): out.append("콤보가 " + J.str_(P.capMinus) + "개 단계 덜 오릅니다")
	return " · ".join(out)

# ---------- 타이틀 이어하기 줄(웹 saveLine, goalLine 의 글자만) ----------
static func goalPlain(m, r) -> String:
	var G = m.core.goalInfo(r)
	if G == null: return ""
	if J.eq(G.daysLeft, 0):
		return "오늘 도장 찍는 날 · " + (Kit.fmt(G.left) + " 모자랍니다" if G.left > 0 else "도장 값이 찼습니다")
	if G.left <= 0: return "도장 값이 찼습니다 · %s일째" % J.str_(G.day)
	return "다음 도장까지 %s · %s일째" % [Kit.fmt(G.left), J.str_(G.day)]

static func saveLine(m, r) -> String:
	var fv = null
	var d = r.get("d")
	if d != null and d.get("floorsVisited") != null and d.floorsVisited.size(): fv = d.floorsVisited[d.floorsVisited.size() - 1]
	var ph = r.phase
	var where := ("지하 %s층" % J.str_(fv.depth) if fv != null else "갱 안") if (ph == "mine" or ph == "room") else ("밤" if (ph == "shop" or ph == "settle" or ph == "payment") else "아침")
	var goal := goalPlain(m, r)
	return ("첫 계약 · " if J.t(r.get("tutorial")) else "") + J.str_(r.day) + "일째 " + where + ((" · " + String(m.core.TEXT.endless.tag)) if J.t(r.get("endless")) else "") + ((" · " + goal) if goal != "" else "")

# ---------- 권리증(웹 deedHtml, 그림·연출 없이) ----------
# stampsShown: 찍힌 도장 수. focusFirst: 첫 판은 첫 도장만 또렷하게
static func deedCard(m, stampsShown: int, focusFirst: bool = false, width: float = 584.0) -> Control:
	var run = m.run
	var C = m.core
	var P = C.pays(run)
	var names = C.stampNames(run)
	var ink := Color("#3a3542")
	var card := PanelContainer.new()
	var s := Kit.box(Color("#e9dfc8"), ink, 3)
	s.content_margin_left = 18; s.content_margin_right = 18; s.content_margin_top = 14; s.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", s)
	card.custom_minimum_size.x = width
	var v := Kit.vbox([], 6)
	var ttl := gradeName(m, run.grade) + " 권리증 (가)" + ((" · " + String(C.TEXT.daily) + " " + String(run.daily)) if J.t(run.get("daily")) else "")
	v.add_child(Kit.label(ttl, 18, ink, true))
	var n_ko := String(NUM_KO[P.size()]) if P.size() < NUM_KO.size() else str(P.size())
	v.add_child(Kit.para("광산 값은 %s 번에 나눠 냅니다. 낼 때마다 도장을 하나 찍습니다." % n_ko, width - 40, 14, ink))
	for i in P.size():
		var p = P[i]
		var row := Kit.hbox([], 12)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(46, 46)
		var stamped: bool = i < stampsShown
		slot.add_theme_stylebox_override("panel", Kit.box(Color(0.72, 0.2, 0.16, 0.08) if stamped else Color(0, 0, 0, 0), Color("#b8322a") if stamped else Color("#a59fb3"), 2))
		if stamped:
			var st := Kit.label("도장", 14, Color("#b8322a"), true)
			st.position = Vector2(8, 13)
			slot.add_child(st)
		row.add_child(slot)
		var nm := Kit.label(String(names[i]) if i < names.size() else "", 16, ink, true)
		nm.custom_minimum_size.x = 110
		row.add_child(nm)
		var amt := Kit.label(Kit.fmt(p.amount), 15, ink)
		amt.custom_minimum_size.x = 80
		amt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(amt)
		row.add_child(Kit.label("  · %s일째" % J.str_(p.day), 16, ink))
		if focusFirst and i > 0: row.modulate.a = 0.3
		v.add_child(row)
	card.add_child(v)
	return card

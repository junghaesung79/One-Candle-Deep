# 자동 조립 파일(core_rules.gd)의 머리. 조립: python3 tools/build_core.py
# 규칙 모듈 prototype/src/core.js 를 한 줄씩 옮긴 것. 이름(함수·키)은 JS와 똑같이 둬요. 규칙은 godot/PORTING.md.
class_name CoreRules
extends RefCounted

# ---- 데이터(core/data_gen.gd 에서. v2.2 시험 프리셋 적용 값) ----
var CONFIG: Dictionary
var KEEPSAKES: Array
var CHARACTERS: Array
var RULES: Dictionary
var RULE_IDS: Array
var CHUNK_RULES: Array
var GANG: Array
var ORDERS: Array
var MUTATIONS: Dictionary
var MUTATION_IDS: Array
var TUTORIAL_MUT8
var TOOLS: Array
var CONSUMABLES: Array
var TEXT: Dictionary
var TUTORIAL: Dictionary
var TREASURE_NAMES: Dictionary

func _init() -> void:
	var D: Dictionary = DataGen.make()
	CONFIG = D.CONFIG; KEEPSAKES = D.KEEPSAKES; CHARACTERS = D.CHARACTERS; RULES = D.RULES; RULE_IDS = D.RULE_IDS
	CHUNK_RULES = D.CHUNK_RULES; GANG = D.GANG; ORDERS = D.ORDERS; MUTATIONS = D.MUTATIONS; MUTATION_IDS = D.MUTATION_IDS
	TUTORIAL_MUT8 = D.TUTORIAL_MUT8; TOOLS = D.TOOLS; CONSUMABLES = D.CONSUMABLES; TEXT = D.TEXT; TUTORIAL = D.TUTORIAL
	TREASURE_NAMES = D.TREASURE_NAMES
	_attachToolFns(_toolFnsA())
	_attachToolFns(_toolFnsB())
	_initC1()
	_initC2()
	_initC3()
	_initC4()

# 도구 목록(데이터)의 함수 자리(hooks, badge, use, left, iconNow, rowDone)에 손으로 옮긴 함수를 붙여요
func _attachToolFns(fns: Dictionary) -> void:
	for t in TOOLS:
		if not fns.has(t.id): continue
		var f: Dictionary = fns[t.id]
		for key in f.keys():
			if key == "hooks":
				if t.get("hooks") == null: t.hooks = {}
				for h in f.hooks.keys(): t.hooks[h] = f.hooks[h]
			else:
				t[key] = f[key]

# 도구 함수 부르기(JS: t.hooks[name].call(t, ctx, ev))
func callHook(t: Dictionary, name: String, ctx, ev):
	var hs = t.get("hooks")
	if hs == null or hs.get(name) == null: return null
	return hs[name].call(ctx, ev)

# ======== 10_tools_a.gd ========
# ---------- 도구 함수 A(core.js TOOLS 앞쪽 절반: 콤보·발파·열림, 쌓이는 도구) ----------
# 데이터(id, name, price, desc…)는 data_gen.gd 에 있어요. 여기는 hooks/badge 함수만 옮겨요.
# 훅은 늘 (ctx, ev) 두 인자로 불려요(00_header.gd callHook). JS에서 ev를 안 받는 훅은 _ev.

func _toolFnsA() -> Dictionary:
	return {
		# 콤보 축
		"gloves": {"hooks": {
			"on_day_start": _h_gloves_on_day_start,
			"on_streak_break": _h_gloves_on_streak_break,
		}},
		"lens": {"hooks": {
			"on_break": _h_lens_on_break,
		}},
		"amulet": {"hooks": {
			"on_day_start": _h_amulet_on_day_start,
			"on_mine": _h_amulet_on_mine,
		}},
		"betchalk": {"hooks": {
			"on_mark_hit": _h_betchalk_on_mark_hit,
		}},
		# 발파 축
		"refiner": {"hooks": {
			"on_blast_mine": _h_refiner_on_blast_mine,
		}},
		"sieve": {"hooks": {
			"on_blast": _h_sieve_on_blast,
		}},
		# 도구 80종의 처음 풀에서 새로 넣은 넷
		"firstdig": {"hooks": {
			"on_floor_enter": _h_firstdig_on_floor_enter,
			"on_treasure": _h_firstdig_on_treasure,
		}},
		"lonelamp": {"hooks": {
			"on_treasure": _h_lonelamp_on_treasure,
		}},
		"nuggetbag": {"hooks": {
			"on_treasure": _h_nuggetbag_on_treasure,
		}},
		"dripdish": {"hooks": {
			"on_day_end": _h_dripdish_on_day_end,
		}},
		# ==== 도구 목록 콤보·발파·열림 (reviews/23 3.1~3.3) ====
		"whetstone": {"hooks": {
			"on_treasure": _h_whetstone_on_treasure,
		}},
		"bignum": {"hooks": {
			"on_opened": _h_bignum_on_opened,
		}},
		"dusk": {"hooks": {
			"on_treasure": _h_dusk_on_treasure,
		}},
		"pick7": {
			"badge": _b_pick7,
			"hooks": {
				"on_treasure": _h_pick7_on_treasure,
			},
		},
		"tireless": {
			"badge": _b_tireless,
			"hooks": {
				"on_floor_leave": _h_tireless_on_floor_leave,
				"on_mine": _h_tireless_on_mine,
				"on_treasure": _h_tireless_on_treasure,
			},
		},
		# ==== 쌓이는 도구(R159, R161) ====
		# 판 내내(runState)
		"chalkcount": {
			"badge": _b_chalkcount,
			"hooks": {
				"on_mark_hit": _h_chalkcount_on_mark_hit,
				"on_treasure": _h_chalkcount_on_treasure,
			},
		},
		"blastbook": {
			"badge": _b_blastbook,
			"hooks": {
				"on_blast_mine": _h_blastbook_on_blast_mine,
				"on_blast_melt": _h_blastbook_on_blast_melt,
				"on_treasure": _h_blastbook_on_treasure,
			},
		},
		"safesign": {
			"badge": _b_safesign,
			"hooks": {
				"on_hurt": _h_safesign_on_hurt,
				"on_day_end": _h_safesign_on_day_end,
				"on_treasure": _h_safesign_on_treasure,
			},
		},
		"deepmap": {
			"badge": _b_deepmap,
			"hooks": {
				"on_floor_enter": _h_deepmap_on_floor_enter,
			},
		},
		"perfectlog": {
			"badge": _b_perfectlog,
			"hooks": {
				"on_floor_leave": _h_perfectlog_on_floor_leave,
				"on_treasure": _h_perfectlog_on_treasure,
			},
		},
		# 한 층·하루만(state: 날마다 비워져요)
		"hotpick": {
			"badge": _b_hotpick,
			"hooks": {
				"on_floor_enter": _h_hotpick_on_floor_enter,
				"on_break": _h_hotpick_on_break,
				"on_treasure": _h_hotpick_on_treasure,
			},
		},
		"wage": {
			"badge": _b_wage,
			"hooks": {
				"on_treasure": _h_wage_on_treasure,
				"on_day_end": _h_wage_on_day_end,
			},
		},
		"combobank": {
			"badge": _b_combobank,
			"hooks": {
				"on_streak_break": _h_combobank_on_streak_break,
				"on_treasure": _h_combobank_on_treasure,
			},
		},
		"sparkfan": {
			"badge": _b_sparkfan,
			"hooks": {
				"on_blast_mine": _h_sparkfan_on_blast_mine,
			},
		},
		"apron": {
			"badge": _b_apron,
			"hooks": {
				"on_opened": _h_apron_on_opened,
				"on_mine": _h_apron_on_mine,
			},
		},
		"horseshoe": {"hooks": {
			"on_treasure": _h_horseshoe_on_treasure,
		}},
		# 발파
		"flint": {"hooks": {
			"on_streak_break": _h_flint_on_streak_break,
		}},
		"firegloves": {"hooks": {
			"on_mine": _h_firegloves_on_mine,
		}},
		"fusebundle": {
			"badge": _b_fusebundle,
			"hooks": {
				"on_floor_enter": _h_fusebundle_on_floor_enter,
				"on_ignite": _h_fusebundle_on_ignite,
				"on_treasure": _h_fusebundle_on_treasure,
			},
		},
		"counterfire": {"hooks": {
			"on_blast": _h_counterfire_on_blast,
		}},
		"sparkbook": {"hooks": {
			"on_ignite": _h_sparkbook_on_ignite,
		}},
		"resthand": {"hooks": {
			"on_floor_enter": _h_resthand_on_floor_enter,
			"on_ignite": _h_resthand_on_ignite,
			"on_floor_leave": _h_resthand_on_floor_leave,
		}},
		# 열림
		"surveybook": {"hooks": {
			"on_chain_open": _h_surveybook_on_chain_open,
		}},
		"charmthread": {
			"badge": _b_charmthread,
			"hooks": {
				"on_chain_open": _h_charmthread_on_chain_open,
				"on_mine": _h_charmthread_on_mine,
			},
		},
		"fanshovel": {"hooks": {
			"on_break": _h_fanshovel_on_break,
		}},
		"matchtin": {"hooks": {
			"on_chain_open": _h_matchtin_on_chain_open,
		}},
		"quickhand": {"hooks": {
			"on_chord": _h_quickhand_on_chord,
		}},
		"bigtumble": {
			"badge": _b_bigtumble,
			"hooks": {
				"on_chain_open": _h_bigtumble_on_chain_open,
				"on_treasure": _h_bigtumble_on_treasure,
			},
		},
	}

# ---- gloves(배짱 장갑) ----
func _h_gloves_on_day_start(ctx, _ev) -> void:
	ctx.state.left = 2 if ctx.owns("toughcharm") else 1
	ctx.state.ready = true

func _h_gloves_on_streak_break(ctx, ev) -> void:
	# ev.held: 이미 막았으면 본뜬 연장의 몫은 남겨 둬요
	if not J.t(ev.get("held")) and (1 if ctx.state.get("left") == null else ctx.state.get("left")) > 0 and ev.from > 0:
		ev.to = ev.from - 1
		ev.held = true
		ctx.state.left = (1 if ctx.state.get("left") == null else ctx.state.get("left")) - 1
		ctx.state.ready = ctx.state.left > 0
		ctx.proc("콤보 한 단계만")

# ---- lens(감정 렌즈) ----
func _h_lens_on_break(ctx, ev) -> void:
	if not J.t(ev.direct) or ctx.mult() < CONFIG.lensMinMult: return
	var c = ctx.cell(ev.x, ev.y)
	if c != null and J.t(ctx.treasureNear(c)):
		c.lens = true
		ctx.proc("보석 점")

# ---- amulet(곽 씨 부적) ----
func _h_amulet_on_day_start(ctx, _ev) -> void:
	ctx.state.left = 2 if ctx.owns("toughcharm") else 1

func _h_amulet_on_mine(ctx, ev) -> void:
	var l = 1 if ctx.state.get("left") == null else ctx.state.get("left")
	if l > 0 and ctx.mult() >= 2 and ev.damage > 0:
		ev.damage = 0
		ctx.state.left = l - 1
		ctx.proc("체력 지킴")

# ---- betchalk(내기 분필) ----
func _h_betchalk_on_mark_hit(ctx, ev) -> void:
	if not J.eq(ev.mark, 2): return
	if J.eq(ev.content, "treasure"):
		ev.streakStep += 1
		ctx.proc("O 적중 콤보 +2")
	elif J.eq(ev.content, "mine"):
		ev.extraDamage += 1
		ctx.proc("O 빗나감 피해 +1")

# ---- refiner(사금 접시) ----
# 라벨 '연금 솥'은 화면에 안 뜨는 내부 표지. 큰 발파는 한 개부터, 콤보도 올라요
func _h_refiner_on_blast_mine(ctx, ev) -> void:
	var big = ctx.owns("bigblast")
	if ev.n >= (1 if J.t(big) else CONFIG.refinerMin):
		ctx.treasure(ev.x, ev.y, CONFIG.treasureValue[J.k(1)], "큰 발파" if J.t(big) else "사금 접시", {"noStreak": not (J.t(big) and J.t(CONFIG.relic.bigStreak))})

# ---- sieve(그을음 체) ----
func _h_sieve_on_blast(ctx, ev) -> void:
	if ev.mines >= 2 and J.t(ev.scorch):
		ev.scorch = false
		ctx.proc("그을음 없음")

# ---- firstdig(첫 삽) ----
func _h_firstdig_on_floor_enter(ctx, _ev) -> void:
	ctx.state.ready = true

func _h_firstdig_on_treasure(ctx, ev) -> void:
	if J.t(ev.chunk) or J.t(ev.tool) or J.t(ev.scorch) or J.eq(ctx.state.get("ready"), false): return
	ctx.state.ready = false
	ev.streakStep += 1
	ctx.proc("첫 보물 콤보 +2")

# ---- lonelamp(외톨이 등) ----
func _h_lonelamp_on_treasure(ctx, ev) -> void:
	var f = ctx.floor()
	if J.t(ev.chunk) or J.t(ev.tool) or J.t(ev.scorch) or f == null or not J.eq(f.rule, "lonely"): return
	ev.streakStep += 1
	ctx.proc("외톨이 콤보 +1")

# ---- nuggetbag(금 알갱이 주머니) ----
func _h_nuggetbag_on_treasure(_ctx, ev) -> void:
	if J.t(ev.chunk) or not J.eq(ev.tier, 1): return
	ev.base += CONFIG.nuggetBag

# ---- dripdish(촛농 받이) ----
func _h_dripdish_on_day_end(ctx, ev) -> void:
	var d = ctx.run.d
	if not J.eq(ev.reason, "return") or d == null or d.candle <= 0: return
	var n = J.num(min(CONFIG.dripMax, d.candle * CONFIG.dripPer))
	d.pocket += n
	d.pocketLines.drip = J.or2(d.pocketLines.get("drip"), 0) + n

# ---- whetstone(숫돌): 캐기 전 콤보가 그날 상한이면 ----
func _h_whetstone_on_treasure(ctx, ev) -> void:
	if J.t(ev.dig) and ctx.streak() >= ctx.streakCap(): ctx.addCandle(2, "")

# ---- bignum(큰 숫자 부적) ----
func _h_bignum_on_opened(ctx, ev) -> void:
	var n: int = ev.nums.filter(func(k): return k >= 5).size()
	if n: ctx.streakUp(n, "콤보 +" + J.str_(n))

# ---- dusk(저녁 교대) ----
func _h_dusk_on_treasure(ctx, ev) -> void:
	if not J.t(ev.dig) or J.t(ev.scorch) or ctx.run.d == null or ctx.run.d.candle > 10: return
	ev.streakStep += 1
	ctx.proc("콤보 +2")

# ---- pick7(일곱 번째 곡괭이) ----
func _b_pick7(ctx):
	return J.mod(J.or2(ctx.runState().get("n"), 0), 7)

func _h_pick7_on_treasure(ctx, ev) -> void:
	if not J.t(ev.dig): return
	var s = ctx.runState()
	s.n = J.or2(s.get("n"), 0) + 1
	if J.eq(J.mod(s.n, 7), 0):
		ev.mul *= 2
		ctx.proc("보물 값 ×2")

# ---- tireless(쉬지 않는 곡괭이) ----
func _b_tireless(ctx):
	var k = J.or2(ctx.runState().get("k"), 0)
	return k * 5 if J.t(k) else ""

func _h_tireless_on_floor_leave(ctx, ev) -> void:
	var f = ctx.floor()
	var s = ctx.runState()
	if J.eq(ev.reason, "collapse") or f == null or J.or2(f.get("mineHits"), 0) > 0: return
	if J.or2(s.get("k"), 0) < 8:
		s.k = J.or2(s.get("k"), 0) + 1
		ctx.proc("보물 값 +" + J.str_(s.k * 5) + "%")

func _h_tireless_on_mine(ctx, _ev) -> void:
	var s = ctx.runState()
	if J.t(s.get("k")):
		s.k = 0
		ctx.proc("보물 값 0%로")

func _h_tireless_on_treasure(ctx, ev) -> void:
	var k = J.or2(ctx.runState().get("k"), 0)
	if J.t(k) and not J.t(ev.chunk) and not J.t(ev.tool): ev.bonus += 0.05 * k

# ---- 쌓이는 도구 공통: 보물 값 +p% ----
func _ta_badgePct(p):   # JS: p ? '+' + p + '%' : ''
	return "+" + J.str_(p) + "%" if J.t(p) else ""

# ---- chalkcount(분필 주판) ----
func _b_chalkcount(ctx):
	var p = J.or2(ctx.runState().get("p"), 0)
	return _ta_badgePct(p)

func _h_chalkcount_on_mark_hit(ctx, ev) -> void:
	if not J.eq(ev.mark, 2) or not J.eq(ev.content, "treasure"): return
	var s = ctx.runState()
	s.p = J.or2(s.get("p"), 0) + 1
	ctx.proc("보물 값 +" + J.str_(s.p) + "%")

func _h_chalkcount_on_treasure(ctx, ev) -> void:
	var p = J.or2(ctx.runState().get("p"), 0)
	if J.t(p) and not J.t(ev.chunk) and not J.t(ev.tool): ev.bonus += J.div(p, 100)

# ---- blastbook(발파 장부) ----
func _b_blastbook(ctx):
	var p = J.or2(ctx.runState().get("p"), 0)
	return _ta_badgePct(p)

func _h_blastbook_on_blast_mine(ctx, _ev) -> void:
	var s = ctx.runState()
	s.p = J.or2(s.get("p"), 0) + 2

func _h_blastbook_on_blast_melt(ctx, _ev) -> void:
	var s = ctx.runState()
	if J.t(s.get("p")):
		s.p = max(0, s.p - 4)
		ctx.proc("보물 값 −4%")

func _h_blastbook_on_treasure(ctx, ev) -> void:
	var p = J.or2(ctx.runState().get("p"), 0)
	if J.t(p) and not J.t(ev.chunk) and not J.t(ev.tool): ev.bonus += J.div(p, 100)

# ---- safesign(무사고 표지판) ----
func _b_safesign(ctx):
	var p = J.or2(ctx.runState().get("p"), 0)
	return _ta_badgePct(p)

func _h_safesign_on_hurt(ctx, _ev) -> void:
	ctx.state.hurt = true
	var s = ctx.runState()
	if J.t(s.get("p")):
		s.p = 0
		ctx.proc("보물 값 0%로")

func _h_safesign_on_day_end(ctx, ev) -> void:
	if J.t(ctx.state.get("hurt")) or J.eq(ev.reason, "collapse"): return
	var s = ctx.runState()
	s.p = J.or2(s.get("p"), 0) + 6

func _h_safesign_on_treasure(ctx, ev) -> void:
	var p = J.or2(ctx.runState().get("p"), 0)
	if J.t(p) and not J.t(ev.chunk) and not J.t(ev.tool): ev.bonus += J.div(p, 100)

# ---- deepmap(깊은 갱 지도) ----
func _b_deepmap(ctx):
	var n = J.or2(ctx.runState().get("n"), 0)
	return "+" + J.str_(n * 2) if J.t(n) else ""

func _h_deepmap_on_floor_enter(ctx, ev) -> void:
	if not J.t(ev.newDeep) or ev.depth < 2: return
	var s = ctx.runState()
	var d = ctx.run.d
	s.n = J.or2(s.get("n"), 0) + 1
	if d != null:
		d.candleMax += 2
		d.candle += 2
	ctx.proc("하루 촛불 +2")

# ---- perfectlog(싹쓸이 장부) ----
func _b_perfectlog(ctx):
	var p = J.or2(ctx.runState().get("p"), 0)
	return _ta_badgePct(p)

func _h_perfectlog_on_floor_leave(ctx, ev) -> void:
	var f = ctx.floor()
	if f == null or J.eq(ev.reason, "collapse") or J.or2(f.get("mineHits"), 0) > 0: return
	if f.cells.any(func(c): return J.eq(c.haz, "treasure") and (not J.t(c.get("removed")) or J.t(c.get("melted")))): return
	var s = ctx.runState()
	s.p = J.or2(s.get("p"), 0) + 5
	ctx.proc("보물 값 +" + J.str_(s.p) + "%")

func _h_perfectlog_on_treasure(ctx, ev) -> void:
	var p = J.or2(ctx.runState().get("p"), 0)
	if J.t(p) and not J.t(ev.chunk) and not J.t(ev.tool): ev.bonus += J.div(p, 100)

# ---- hotpick(달아오른 곡괭이) ----
func _b_hotpick(ctx):
	var p = J.or2(ctx.state.get("p"), 0)
	return _ta_badgePct(p)

func _h_hotpick_on_floor_enter(ctx, _ev) -> void:
	ctx.state.p = 0

func _h_hotpick_on_break(ctx, ev) -> void:
	if J.t(ev.direct): ctx.state.p = J.or2(ctx.state.get("p"), 0) + 1

func _h_hotpick_on_treasure(ctx, ev) -> void:
	var p = J.or2(ctx.state.get("p"), 0)
	if J.t(p) and not J.t(ev.chunk) and not J.t(ev.tool): ev.bonus += J.div(p, 100)

# ---- wage(일당 봉투) ----
func _b_wage(ctx):
	var p = J.or2(ctx.state.get("p"), 0)
	return _ta_badgePct(p)

func _h_wage_on_treasure(ctx, ev) -> void:
	if J.t(ev.dig): ctx.state.p = min(40, J.or2(ctx.state.get("p"), 0) + 2)

func _h_wage_on_day_end(ctx, ev) -> void:
	var d = ctx.run.d
	var p = J.or2(ctx.state.get("p"), 0)
	if not J.eq(ev.reason, "return") or d == null or not J.t(p) or d.pocket <= 0: return
	var n: int = J.round_(J.div(d.pocket * p, 100))
	ctx.addPocket(n, "wage")
	ctx.proc("주머니 +" + J.str_(n))

# ---- combobank(콤보 저금통) ----
func _b_combobank(ctx):
	var p = J.or2(ctx.state.get("p"), 0)
	return _ta_badgePct(p)

func _h_combobank_on_streak_break(ctx, ev) -> void:
	var k = max(0, J.or2(ev.get("from"), 0) - max(0, J.or2(ev.get("to"), 0)))
	if J.t(k):
		ctx.state.p = min(100, J.or2(ctx.state.get("p"), 0) + 10 * k)
		ctx.proc("다음 보물 값 +" + J.str_(ctx.state.p) + "%")

func _h_combobank_on_treasure(ctx, ev) -> void:
	var p = J.or2(ctx.state.get("p"), 0)
	if not J.t(p) or J.t(ev.chunk) or J.t(ev.tool): return
	ev.bonus += J.div(p, 100)
	ctx.state.p = 0

# ---- sparkfan(불티 받이) ----
func _b_sparkfan(ctx):
	var d = ctx.run.d
	if d != null and J.t(d.get("wideNext")): return "5×5"
	return J.str_(ctx.state.get("n")) + "/3" if J.t(ctx.state.get("n")) else ""

func _h_sparkfan_on_blast_mine(ctx, _ev) -> void:
	var d = ctx.run.d
	if d == null: return
	ctx.state.n = J.or2(ctx.state.get("n"), 0) + 1
	if ctx.state.n >= 3:
		ctx.state.n = 0
		d.wideNext = true
		ctx.proc("다음 발파 5×5")

# ---- apron(장인 앞치마) ----
func _b_apron(ctx):
	return 1 if J.t(ctx.runState().get("armed")) else ""

func _h_apron_on_opened(ctx, ev) -> void:
	var s = ctx.runState()
	var d = ctx.run.d
	if J.t(s.get("armed")) or d == null or d.stats.mines > 0 or not ev.nums.any(func(k): return k >= 4): return
	s.armed = true
	ctx.proc("콤보 지킴 하나")

func _h_apron_on_mine(ctx, ev) -> void:
	# 콤보가 0단계면 아끼고 다음 지뢰까지 둬요
	var s = ctx.runState()
	if J.t(s.get("armed")) and not J.t(ev.get("keepStreak")) and ctx.streak() > 0:
		ev.keepStreak = true
		s.armed = false
		ctx.proc("콤보 지킴")

# ---- horseshoe(말발굽): 큰 덩이·도구가 만든 보물은 빼요 ----
func _h_horseshoe_on_treasure(ctx, ev) -> void:
	var d = ctx.run.d
	if J.t(ev.chunk) or J.t(ev.tool) or d == null or d.stats.mines > 0 or J.or2(d.stats.get("melted"), 0) > 0: return
	ev.bonus += 0.25

# ---- flint(곽 씨 부싯돌) ----
func _h_flint_on_streak_break(ctx, ev) -> void:
	if ev.from >= 4: ctx.addConsumable("matchstick", 1, "")

# ---- firegloves(화약 장갑): 다쳤는지는 행동이 끝날 때 봐요 ----
func _h_firegloves_on_mine(ctx, ev) -> void:
	var n := 0
	for c in neighbors(ctx.floor(), ev.x, ev.y):
		if not J.eq(c.cover, "open") and J.eq(c.mark, 1):
			ctx.queueBlast(c.x, c.y, ev)
			n += 1
	if n: ctx.proc("주변 X " + J.str_(n) + "칸 발파")

# ---- fusebundle(도화선 묶음) ----
func _b_fusebundle(ctx):
	return J.or2(ctx.runState().get("charges"), "")

func _h_fusebundle_on_floor_enter(ctx, _ev) -> void:
	ctx.state.n = 0

func _h_fusebundle_on_ignite(ctx, _ev) -> void:
	ctx.state.n = J.or2(ctx.state.get("n"), 0) + 1
	if J.eq(J.mod(ctx.state.n, 3), 0):
		var s = ctx.runState()
		s.charges = J.or2(s.get("charges"), 0) + 1
		ctx.proc("다음 보물 콤보 +2")

func _h_fusebundle_on_treasure(ctx, ev) -> void:
	var s = ctx.runState()
	if not J.t(ev.dig) or J.t(ev.scorch) or not J.t(s.get("charges")): return
	s.charges -= 1
	ev.streakStep += 1
	ctx.proc("콤보 +2")

# ---- counterfire(맞불) ----
func _h_counterfire_on_blast(ctx, ev) -> void:
	if ev.mines >= 2: ctx.streakUp(1, "콤보 +1")

# ---- sparkbook(불꽃 장부): 값은 igniteCost에서 줄여요 ----
func _h_sparkbook_on_ignite(ctx, ev) -> void:
	if J.eq(ev.cost, 2) and ctx.streak() >= 4: ctx.proc("발파 촛불 2")

# ---- resthand(쉬는 손) ----
func _h_resthand_on_floor_enter(ctx, _ev) -> void:
	ctx.state.blasted = false

func _h_resthand_on_ignite(ctx, _ev) -> void:
	ctx.state.blasted = true

func _h_resthand_on_floor_leave(ctx, ev) -> void:
	if not J.eq(ev.reason, "collapse") and not J.t(ctx.state.get("blasted")): ctx.addConsumable("matchstick", 1, "")

# ---- surveybook(측량 수첩) ----
func _h_surveybook_on_chain_open(ctx, ev) -> void:
	if J.t(ev.floorStart) or ev.count < 10: return
	var f = ctx.floor()
	var D = deduce(f, {"blur": mut(ctx.run, "blur")})
	var n := 0
	for c in f.cells:
		var i = idx(c)
		if not J.eq(c.cover, "open") and not J.t(c.mark) and not J.t(c.get("faded")) and J.eq(c.haz, "mine") and not J.t(c.removed) and J.eq(D.st[i], 2) and J.t(D.canM[i]) and not J.t(D.canT[i]):
			c.mark = 1
			c.givenX = true
			n += 1
	if n: ctx.proc("X " + J.str_(n) + "칸")

# ---- charmthread(부적 실) ----
func _b_charmthread(ctx):
	return 1 if J.t(ctx.runState().get("armed")) else ""

func _h_charmthread_on_chain_open(ctx, ev) -> void:
	var s = ctx.runState()
	if J.t(ev.floorStart) or ev.count < 20 or J.t(s.get("armed")): return
	s.armed = true
	ctx.proc("콤보 지킴 하나")

func _h_charmthread_on_mine(ctx, ev) -> void:
	var s = ctx.runState()
	if J.t(s.get("armed")) and not J.t(ev.get("keepStreak")) and ctx.streak() > 0:
		ev.keepStreak = true
		s.armed = false
		ctx.proc("콤보 지킴")

# ---- fanshovel(부채 삽): 주변 8칸 가운데 안전이 확실한 칸. 분필을 그은 칸은 그대로 ----
func _h_fanshovel_on_break(ctx, ev) -> void:
	if not J.eq(ev.content, "treasure") or not J.t(ev.direct) or ctx.run.get("act") == null: return
	var f = ctx.floor()
	var D = deduce(f, {"blur": mut(ctx.run, "blur")})
	var n := 0
	for c in neighbors(f, ev.x, ev.y):
		# JS: && 이 짧게 끊겨 ctx.open 은 앞 조건이 다 참일 때만 불려요
		if not J.eq(c.cover, "open") and not J.t(c.mark) and J.eq(D.st[idx(c)], 1) and J.t(ctx.open(c)):
			n += 1
	if n: ctx.proc("안전한 칸 " + J.str_(n) + "개")

# ---- matchtin(성냥 통) ----
func _h_matchtin_on_chain_open(ctx, ev) -> void:
	if not J.t(ev.floorStart) and ev.count >= 25: ctx.addConsumable("matchstick", 1, "")

# ---- quickhand(날랜 손) ----
func _h_quickhand_on_chord(ctx, ev) -> void:
	if ev.opened >= 8: ctx.addCandle(1, "")

# ---- bigtumble(큰 와르르) ----
func _b_bigtumble(ctx):
	return 1 if J.t(ctx.runState().get("armed")) else ""

func _h_bigtumble_on_chain_open(ctx, ev) -> void:
	var s = ctx.runState()
	if J.t(ev.floorStart) or ev.count < 30 or J.t(s.get("armed")): return
	s.armed = true
	ctx.proc("다음 보물 값 ×2")

func _h_bigtumble_on_treasure(ctx, ev) -> void:
	var s = ctx.runState()
	if not J.t(ev.dig) or not J.t(s.get("armed")): return
	s.armed = false
	ev.mul *= 2
	ctx.proc("보물 값 ×2")

# ======== 11_tools_b.gd ========
# core.js TOOLS 뒤쪽 절반(493~838줄)의 함수: 분필·정보·보물·광맥, 깊이·하루·금고·칸, 소모품 도구, 합친 도구, v2.1 되살린 도구.
# 데이터(이름, 값 등)는 data_gen.gd 에 있고 여기서는 hooks, badge, use, left, iconNow, rowDone 만 붙여요(_attachToolFns).
# JS 훅 안의 this(그 도구)는 TOOL_BY_ID["id"]. 훅은 늘 (ctx, ev)로 불려요(JS에서 ev를 안 받는 훅도).

func _toolFnsB() -> Dictionary:
	return {
		"fadebrush": {"hooks": {"on_mark_hit": _h_fadebrush_on_mark_hit}},
		"sootmap": {"hooks": {"on_floor_enter": _h_sootmap_on_floor_enter, "on_blast_mine": _h_sootmap_on_blast_mine}},
		"nervemark": {"hooks": {"on_hit": _h_nervemark_on_hit, "on_mark_hit": _h_nervemark_on_mark_hit}},
		"countlamp": {"iconNow": _u_countlamp_iconNow},
		"scale": {"left": _u_scale_left, "badge": _b_scale, "use": _u_scale_use},
		"dowse": {"left": _u_dowse_left, "badge": _b_dowse, "use": _u_dowse_use},
		"paireye": {"hooks": {"on_treasure": _h_paireye_on_treasure}},
		"borderline": {"hooks": {"on_treasure": _h_borderline_on_treasure}},
		"tallyrule": {"rowDone": _u_tallyrule_rowDone, "hooks": {"on_treasure": _h_tallyrule_on_treasure, "on_break": _h_tallyrule_on_break}},
		"minepairbook": {"hooks": {"on_blast_mine": _h_minepairbook_on_blast_mine}},
		"veincollector": {"badge": _b_veincollector, "hooks": {"on_floor_enter": _h_veincollector_on_floor_enter, "on_treasure": _h_veincollector_on_treasure}},
		"jewelglass": {"hooks": {"on_treasure": _h_jewelglass_on_treasure}},
		"gobletstand": {"hooks": {"on_treasure": _h_gobletstand_on_treasure}},
		"chunkchisel": {"hooks": {"on_treasure": _h_chunkchisel_on_treasure}},
		"plumbline": {"hooks": {"on_treasure": _h_plumbline_on_treasure}},
		"crosspick": {"hooks": {"on_floor_enter": _h_crosspick_on_floor_enter, "on_treasure": _h_crosspick_on_treasure}},
		"triosack": {"hooks": {"on_treasure": _h_triosack_on_treasure}},
		"bandcharm": {"hooks": {"on_treasure": _h_bandcharm_on_treasure}},
		"lonechest": {"hooks": {"on_treasure": _h_lonechest_on_treasure}},
		"colsledger": {"hooks": {"on_treasure": _h_colsledger_on_treasure}},
		"stairchart": {"badge": _b_stairchart, "hooks": {"on_descend_cost": _h_stairchart_on_descend_cost, "on_descend": _h_stairchart_on_descend}},
		"deeppocket": {"badge": _b_deeppocket, "hooks": {"on_descend": _h_deeppocket_on_descend}},
		"deeppick": {"hooks": {"on_treasure": _h_deeppick_on_treasure}},
		"minecart": {"hooks": {"on_treasure": _h_minecart_on_treasure}},
		"kwakmark": {"badge": _b_kwakmark, "hooks": {"on_night": _h_kwakmark_on_night, "on_floor_enter": _h_kwakmark_on_floor_enter}},
		"goldtooth": {"hooks": {"on_treasure": _h_goldtooth_on_treasure, "on_hurt": _h_goldtooth_on_hurt}},
		"interest": {"badge": _b_interest, "hooks": {"on_night": _h_interest_on_night}},
		"piggy": {"badge": _b_piggy, "hooks": {"on_night": _h_piggy_on_night}},
		"emptycharm": {"badge": _b_emptycharm, "hooks": {"on_treasure": _h_emptycharm_on_treasure}},
		"fullset": {"badge": _b_fullset, "hooks": {"on_treasure": _h_fullset_on_treasure}},
		"herbbag": {"hooks": {"on_day_end": _h_herbbag_on_day_end}},
		"wickshears": {"hooks": {"on_day_end": _h_wickshears_on_day_end}},
		"atlas": {"hooks": {"on_floor_enter": _h_atlas_on_floor_enter}},
		"matchbundle": {"hooks": {"on_consumable_use": _h_matchbundle_on_consumable_use}},
		"bundle": {"hooks": {"on_treasure": _h_bundle_on_treasure}},
		"busyhand": {"hooks": {"on_consumable_used": _h_busyhand_on_consumable_used}},
		"firstknot": {"hooks": {"on_consumable_check": _h_firstknot_on_consumable_check, "on_consumable_used": _h_firstknot_on_consumable_used}},
		"tornsleeve": {"hooks": {"on_mine": _h_tornsleeve_on_mine, "on_break": _h_tornsleeve_on_break}},
		"stubjar": {"hooks": {"on_floor_leave": _h_stubjar_on_floor_leave}},
		"goblinbag": {"hooks": {"on_shop_open": _h_goblinbag_on_shop_open}},
		"junkbox": {"hooks": {"on_treasure": _h_junkbox_on_treasure}},
		"windguard": {"hooks": {"on_consumable_use": _h_windguard_on_consumable_use}},
		"kwakbox": {"hooks": {"on_consumable_used": _h_kwakbox_on_consumable_used}},
		"fadedfuse": {"hooks": {"on_ignite_cost": _h_fadedfuse_on_ignite_cost}},
		"deadcrown": {"hooks": {"on_treasure": _h_deadcrown_on_treasure}},
		"ledger": {"hooks": {"on_chain_open": _h_ledger_on_chain_open}},
		"moonsieve": {"badge": _b_moonsieve, "hooks": {"on_day_start": _h_moonsieve_on_day_start, "on_chain_open": _h_moonsieve_on_chain_open, "on_treasure": _h_moonsieve_on_treasure}},
		"sheet": {"hooks": {"on_floor_leave": _h_sheet_on_floor_leave}},
	}

# ==== 분필·정보·보물·광맥 (reviews/23 3.4~3.6) ====

# 바랜 자국 솔
func _h_fadebrush_on_mark_hit(ctx, ev):
	if J.eq(ev.get("mark"), 2) and J.eq(ev.get("faded"), 2) and J.eq(ev.get("content"), "treasure"):
		ev.streakStep += 1; ctx.proc("바랜 O 콤보 +2")

# 검댕 지도
func _h_sootmap_on_floor_enter(ctx, _ev):
	ctx.state.done = false

func _h_sootmap_on_blast_mine(ctx, ev):   # 발파 범위(주변 8칸)는 이미 열렸어요. 터진 지뢰에서 두 걸음인 덮인 보물 칸 하나에 O
	var f = ctx.floor()
	if J.t(ctx.state.get("done")) or f == null: return
	var list: Array = f.cells.filter(func(c): return c.cover != "open" and J.eq(c.haz, "treasure") and not J.t(c.get("removed")) and not J.eq(c.get("mark"), 2) and not J.t(c.get("faded")) and J.eq(cheb(c.x, c.y, ev.x, ev.y), 2))
	if list.size() == 0: return
	var r: Callable = J.rngFrom(J.hashSeed([ctx.run.seed, ctx.run.day, f.depth, ev.y * CONFIG.W + ev.x, 0x534f4f54]))
	var c = list[floori(r.call() * list.size())]
	c.mark = 2; c.givenX = false; ctx.state.done = true
	ctx.run.fx.append({"t": "probe", "x": c.x, "y": c.y}); ctx.proc("보물 칸에 O")

# 배짱 표
func _h_nervemark_on_hit(ctx, _ev):   # 곡괭이를 대기 직전 판(sureCells: 안전등과 같은 셈)
	ctx.state.gut = sureCells(ctx.run).size() == 0

func _h_nervemark_on_mark_hit(ctx, ev):
	var g = ctx.state.get("gut"); ctx.state.gut = false
	if J.t(g) and J.eq(ev.get("content"), "treasure"):
		ev.streakStep += 1; ctx.proc("콤보 +2")

# 안전등
func _u_countlamp_iconNow(run):
	var d = run.get("d")
	return "lanternOff" if (d != null and d.get("floor") != null and J.eq(run.phase, "mine") and sureCells(run).size() == 0) else "lantern"

# 보물 저울
func _u_scale_left(run):
	var d = run.get("d")
	var s = run.toolState.get("scale")
	if d != null and d.get("floor") != null:
		return 0 if (s != null and J.eq(s.get("floor"), d.floorIdx)) else 1
	return null

func _b_scale(ctx):   # 판 위에서만 남은 횟수(0이면 숫자 없이 흐리게)
	var run = ctx.run
	return TOOL_BY_ID["scale"].left.call(run) if J.eq(run.phase, "mine") else ""

func _u_scale_use(ctx, c):
	var S = scaleSplit(ctx.floor(), c); c.scaled = true; ctx.state.floor = ctx.run.d.floorIdx
	return {"ok": true, "split": S, "label": "지뢰 " + J.str_(S.m) + " · 보물 " + J.str_(S.t),
		"msg": "보물 저울: 이 숫자는 지뢰 " + J.str_(S.m) + "개와 보물 " + J.str_(S.t) + "개입니다" + ((". 큰 덩이 " + J.str_(S.k) + "칸도 셉니다") if J.t(S.k) else "") + "."}

# 수맥 추
func _u_dowse_left(run):
	var s = run.toolState.get("dowse")
	var d = run.get("d")
	if d != null and d.get("floor") != null:
		return 0 if (s != null and J.t(s.get("used"))) else 1
	return null

func _b_dowse(ctx):   # 판 위에서만 남은 횟수
	var run = ctx.run
	return TOOL_BY_ID["dowse"].left.call(run) if J.eq(run.phase, "mine") else ""

func _u_dowse_use(ctx, c):
	var f = ctx.floor()
	var n = dowseCount(f, c.x, c.y)
	f.dowse = {"x": c.x, "y": c.y}; ctx.state.used = true
	return {"ok": true, "n": n, "label": "보물 " + J.str_(n) + "개", "msg": "수맥 추: 주변 5×5 안에 보물이 " + J.str_(n) + "개 묻혀 있습니다."}

# 짝 눈
func _h_paireye_on_treasure(ctx, ev):   # 짝 광맥: 짝은 하나뿐. 그 칸이 열릴 때까지 반짝여요
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or f == null or not J.eq(f.rule, "pair"): return
	var L: Array = orthN(f, ev.x, ev.y).filter(func(n): return J.eq(n.haz, "treasure") and not J.t(n.get("removed")) and n.cover != "open")
	var m = J.g(L, 0)
	if m == null: return
	m.glint = true; ctx.run.fx.append({"t": "probe", "x": m.x, "y": m.y}); ctx.proc("짝 자리")

# 테두리 금줄
func _h_borderline_on_treasure(ctx, ev):
	var f = ctx.floor()
	if J.t(ev.chunk) or J.t(ev.tool) or f == null or not J.eq(f.rule, "border"): return
	ev.base += ctx.tool.bonus; ctx.proc("테두리 +" + J.str_(ctx.tool.bonus))

# 눈금 자
func _u_tallyrule_rowDone(ctx, y):   # 그 줄에 남은 보물이 0이 되면 한 번(층마다 줄마다)
	var f = ctx.floor()
	if f == null or not J.eq(f.rule, "tally") or tallyRow(f, y) > 0: return
	var k: String = J.str_(ctx.run.d.floorIdx) + ":" + J.str_(y)
	if ctx.state.get("rows") == null: ctx.state.rows = {}
	if J.t(ctx.state.rows.get(k)): return
	ctx.state.rows[k] = 1; ctx.addCandle(ctx.tool.rowCandle, "한 줄 완성")

func _h_tallyrule_on_treasure(ctx, ev):
	if not J.t(ev.chunk) and not J.t(ev.tool): ctx.tool.rowDone.call(ctx, ev.y)

func _h_tallyrule_on_break(ctx, ev):   # 옛 연장함 칸도 보물로 쳐요
	if J.eq(ev.get("content"), "treasure"): ctx.tool.rowDone.call(ctx, ev.y)

# 지뢰 짝 장부
func _h_minepairbook_on_blast_mine(ctx, ev):   # 같은 발파에서 짝의 둘째가 터질 때 그 자리에 금 알갱이 하나(콤보 안 오름)
	var f = ctx.floor()
	if f == null or not J.eq(f.rule, "minepair"): return
	var b = ctx.run.d.stats.blasts
	if not J.eq(ctx.state.get("blast"), b):
		ctx.state.blast = b; ctx.state["set"] = {}   # JS와 달리: 키 "set"은 Dictionary.set 메서드와 겹쳐 [] 로
	ctx.state["set"][J.k(ev.y * CONFIG.W + ev.x)] = 1
	var st: Dictionary = ctx.state["set"]
	if orthN(f, ev.x, ev.y).any(func(n): return J.eq(n.haz, "mine") and J.t(st.get(J.k(idx(n))))):
		ctx.treasure(ev.x, ev.y, CONFIG.treasureValue[J.k(1)], "지뢰 짝", {"noStreak": true})

# 광맥 수집가
func _b_veincollector(ctx):   # 쌓기: 오늘 들어간 광맥 가짓수
	var run = ctx.run
	var s = run.toolState.get("veincollector")
	if J.eq(run.phase, "mine"):
		return s.rules.size() if (s != null and s.get("rules") != null) else 0
	return ""

func _h_veincollector_on_floor_enter(ctx, ev):
	var s = ctx.state
	if s.get("rules") == null: s.rules = []
	if J.indexOf(s.rules, ev.rule) >= 0: return
	s.rules.append(ev.rule)
	ctx.proc("광맥 " + J.str_(s.rules.size()) + "가지 · 보물 값 +" + J.str_(J.round_(s.rules.size() * ctx.tool.per * 100)) + "%")

func _h_veincollector_on_treasure(ctx, ev):   # 큰 덩이는 빼고(큰 덩이 정이 따로)
	var rules = ctx.state.get("rules")
	var n: int = rules.size() if rules != null else 0
	if J.t(ev.chunk) or J.t(ev.tool) or n == 0: return
	ev.bonus += n * ctx.tool.per

# 보석상 돋보기
func _h_jewelglass_on_treasure(ctx, ev):
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.scorch) or not J.eq(ev.tier, 2): return
	ev.streakStep += 1; ctx.proc("청록 보석 콤보 +1")

# 금잔 받침
func _h_gobletstand_on_treasure(ctx, ev):   # 오름은 그날 상한에서 멈춰요
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.scorch) or not J.eq(ev.tier, 3): return
	ev.streakStep += CONFIG.streakLadder.size(); ctx.proc("콤보 끝까지")

# 큰 덩이 정
func _h_chunkchisel_on_treasure(ctx, ev):
	if not J.t(ev.chunk): return
	ev.bonus += ctx.tool.bonus; ctx.proc("큰 덩이 +50%")

# 다림줄
func _h_plumbline_on_treasure(ctx, ev):   # 양옆 줄의 덮인 지뢰에 늘 맞는 X(바랜 X처럼 지워지지 않음). 이미 그은 X는 그대로
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or f == null or not J.eq(f.rule, "cols"): return
	var n := 0
	for x in [ev.x - 1, ev.x + 1]:   # JS forEach 대신 반복문(n을 바깥에서 셈)
		for y in range(CONFIG.H):
			var c = cellAt(f, x, y)
			if c == null or c.cover == "open" or not J.eq(c.haz, "mine") or J.t(c.get("removed")) or J.eq(c.get("mark"), 1): continue
			c.mark = 1; c.faded = 1; c.givenX = true; n += 1; ctx.run.fx.append({"t": "probe", "x": c.x, "y": c.y})
	if n != 0: ctx.proc("양옆 줄 X " + J.str_(n) + "개")

# 엇갈린 곡괭이
func _h_crosspick_on_floor_enter(ctx, _ev):
	ctx.state.last = -1

func _h_crosspick_on_treasure(ctx, ev):   # 바로 앞에 캔 보물이 이 보물의 대각선 짝이면(f.diagPairs)
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or f == null or not J.eq(f.rule, "diag"): return
	var me = ev.y * CONFIG.W + ev.x
	var last = ctx.state.get("last")
	ctx.state.last = me
	if last == null or last < 0 or J.t(ev.scorch): return
	var pairs = f.get("diagPairs")
	if pairs == null: pairs = []
	if pairs.any(func(p): return (J.eq(p[0], me) and J.eq(p[1], last)) or (J.eq(p[1], me) and J.eq(p[0], last))):
		ev.streakStep += 1; ctx.state.last = -1; ctx.proc("대각선 짝 콤보 +1")

# 무리 자루
func _h_triosack_on_treasure(ctx, ev):   # 무리 셋(f.groups)이 모두 캐졌으면(녹은 것은 빼고) 지금 것이 셋째
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or f == null or not J.eq(f.rule, "trio"): return
	var me = ev.y * CONFIG.W + ev.x
	var groups = f.get("groups")
	if groups == null: groups = []
	var g = J.g(groups.filter(func(G): return J.indexOf(G, me) >= 0), 0)
	if g == null: return
	var all := true   # JS g.every(...)
	for i in g:
		var c = f.cells[int(i)]
		if not (J.t(c.get("removed")) and not J.t(c.get("melted"))):
			all = false; break
	if all:
		ev.base += ctx.tool.bonus; ctx.proc("무리 셋째 +" + J.str_(ctx.tool.bonus))

# 띠 부적
func _h_bandcharm_on_treasure(ctx, ev):
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.tool) or J.t(ev.scorch) or f == null or not J.eq(f.rule, "band"): return
	ev.streakStep += 2; ctx.proc("금 띠 콤보 +2")

# 외톨이 보물함
func _h_lonechest_on_treasure(ctx, ev):
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.tool) or f == null or not J.eq(f.rule, "lonely"): return
	ev.mul = J.or2(ev.get("mul"), 1) * 2; ctx.proc("외톨이 ×2")

# 세로줄 장부
func _h_colsledger_on_treasure(ctx, ev):
	var f = ctx.floor()
	if not J.t(ev.dig) or J.t(ev.chunk) or J.t(ev.tool) or f == null or not J.eq(f.rule, "cols") or f.get("treasureCols") == null or J.indexOf(f.treasureCols, ev.x) < 0: return
	for y in range(CONFIG.H):   # 그 줄에 남은 보물이 없을 때
		var q = ctx.cell(ev.x, y)
		if q != null and J.eq(q.haz, "treasure") and not J.t(q.get("removed")) and not (J.eq(q.x, ev.x) and J.eq(q.y, ev.y)): return
	ev.mul = J.or2(ev.get("mul"), 1) * 3; ctx.proc("세로줄 완성 ×3")

# ==== 깊이·하루·금고·칸 (reviews/23 3.7~3.8) ====

# 계단 표
func _b_stairchart(ctx):   # 세 번째까지 남은 셈(0이면 안 붙음)
	var run = ctx.run
	var TR = run.get("toolRun")
	var s = TR.get("stairchart") if TR != null else null
	if s == null: return ""
	var n = s.get("n")
	if n == null: return ""   # JS: undefined % 3 은 NaN(거짓)
	return J.mod(n, 3) if J.t(J.mod(n, 3)) else ""

func _h_stairchart_on_descend_cost(ctx, ev):
	if J.mod(J.or2(ctx.keep.get("n"), 0) + 1, 3) == 0:
		ev.cost = 0
		if not J.t(ev.get("preview")): ctx.proc("세 번째 계단")

func _h_stairchart_on_descend(ctx, _ev):
	ctx.keep.n = J.or2(ctx.keep.get("n"), 0) + 1

# 깊은 주머니
func _b_deeppocket(ctx):
	var run = ctx.run
	var TR = run.get("toolRun")
	var s = TR.get("deeppocket") if TR != null else null
	return s.sum if (s != null and J.t(s.get("sum"))) else ""

func _h_deeppocket_on_descend(ctx, _ev):
	var n = CONFIG.deepPocket
	ctx.addVault(n, "깊은 주머니"); ctx.keep.sum = J.or2(ctx.keep.get("sum"), 0) + n; ctx.proc("금고 +" + J.str_(n))

# 심층 곡괭이
func _h_deeppick_on_treasure(ctx, ev):
	var f = ctx.floor()
	if J.t(ev.chunk) or J.t(ev.tool) or f == null or f.depth < 4: return
	ev.bonus += 0.25; ctx.proc("깊은 층 +25%")

# 광차
func _h_minecart_on_treasure(ctx, ev):
	var f = ctx.floor()
	if f == null or f.depth > 2 or J.t(ev.get("vault")): return
	ev.vault = CONFIG.cartRate; ctx.proc("바로 금고")

# 곽 씨 표식
func _b_kwakmark(ctx):
	var run = ctx.run
	var TR = run.get("toolRun")
	var s = TR.get("kwakmark") if TR != null else null
	if s != null and s.get("drop") != null and s.drop.day >= run.day: return "B" + J.str_(s.drop.depth)
	return ""

func _h_kwakmark_on_night(ctx, ev):
	if J.eq(ev.get("reason"), "collapse") and ev.lost > 0: ctx.keep.drop = {"day": ctx.run.day + 1, "depth": ev.depth, "n": ev.lost}

func _h_kwakmark_on_floor_enter(ctx, ev):
	var p = ctx.keep.get("drop")
	if p == null: return
	if p.day < ctx.run.day:
		ctx.keep.drop = null; return
	if not J.eq(p.day, ctx.run.day) or not J.eq(ev.depth, p.depth): return
	var n: int = floori(p.n * CONFIG.kwakMarkBack); ctx.keep.drop = null
	if n > 0:
		ctx.addPocket(n, "kwak"); ctx.proc("되찾은 돈 +" + J.str_(n)); ctx.log(J.replace1(TEXT.vaultTools.kwakBack, "{n}", fmt(n)), "good")

# 금 이빨
func _h_goldtooth_on_treasure(ctx, ev):
	if J.t(ev.chunk) or J.t(ev.tool) or not J.t(ev.tier): return
	ev.flat += CONFIG.goldTooth.add

func _h_goldtooth_on_hurt(ctx, _ev):
	var d = ctx.run.d
	var n: int = floori(d.pocket * CONFIG.goldTooth.loss + 1e-6)
	if n <= 0: return
	ctx.addPocket(-n, "tooth"); ctx.proc("주머니 -" + J.str_(n)); ctx.log(J.replace1(TEXT.vaultTools.toothLoss, "{n}", fmt(n)), "bad")

# 이자 장부
func _b_interest(ctx):
	var run = ctx.run
	return min(CONFIG.interest.max, floori(max(0, run.cash) / 100.0) * CONFIG.interest.per)

func _h_interest_on_night(ctx, _ev):
	var n = min(CONFIG.interest.max, floori(max(0, ctx.run.cash) / 100.0) * CONFIG.interest.per)
	if n > 0: ctx.addVault(n, "이자 장부")

# 저금 단지
func _b_piggy(ctx):
	var run = ctx.run
	var TR = run.get("toolRun")
	var s = TR.get("piggy") if TR != null else null
	return "+" + J.str_(s.grow) if (s != null and J.t(s.get("grow"))) else ""

func _h_piggy_on_night(ctx, _ev):   # 본뜬 연장이 베껴도 단지 하나의 값이 올라요
	var s = ctx.run.toolRun.get("piggy")
	if s == null:   # JS: ctx.run.toolRun.piggy || (ctx.run.toolRun.piggy = {}) — {}는 JS에서 참
		s = {}; ctx.run.toolRun["piggy"] = s
	s.grow = J.or2(s.get("grow"), 0) + CONFIG.piggyGrow

# 빈 칸 부적
func _b_emptycharm(ctx):
	var run = ctx.run
	return J.str_(emptySlots(run) * 15) + "%"

func _h_emptycharm_on_treasure(ctx, ev):
	if J.t(ev.chunk) or J.t(ev.tool): return
	var n = emptySlots(ctx.run)
	if n > 0:
		ev.bonus += n * CONFIG.emptyCharm; ctx.proc("빈 칸 " + J.str_(n) + " · +" + J.str_(J.round_(n * CONFIG.emptyCharm * 100)) + "%")

# 한 벌 연장
func _b_fullset(ctx):
	var run = ctx.run
	return J.str_(run.owned.size() * 4) + "%"

func _h_fullset_on_treasure(ctx, ev):
	if J.t(ev.chunk) or J.t(ev.tool): return
	var n: int = ctx.run.owned.size()
	ev.bonus += n * CONFIG.fullSet; ctx.proc("도구 " + J.str_(n) + " · +" + J.str_(J.round_(n * CONFIG.fullSet * 100)) + "%")

# ==== 소모품 도구 (reviews/23 3.10) ====

# 약초 주머니
func _h_herbbag_on_day_end(ctx, _ev):
	var d = ctx.run.get("d")
	if d != null and not J.t(d.stats.mines): ctx.addConsumable("bandage", 1, "지뢰 없는 하루")

# 심지 가위
func _h_wickshears_on_day_end(ctx, ev):
	var d = ctx.run.get("d")
	var n: int = floori(d.candle / 5.0) if d != null else 0
	if J.eq(ev.get("reason"), "return") and n > 0: ctx.addConsumable("stub", n, "남은 촛불 " + J.str_(d.candle))

# 옛 갱도 지도첩
func _h_atlas_on_floor_enter(ctx, ev):
	var d = ctx.run.get("d")
	if J.t(ev.get("newDeep")) and ev.depth >= 5 and d != null and not J.t(d.stats.mines): ctx.addConsumable("mapscrap", 1, "지하 " + J.str_(ev.depth) + "층 처음")

# 성냥 다발
func _h_matchbundle_on_consumable_use(ctx, ev):
	if not J.eq(ev.id, "matchstick") or ctx.consumableCount("matchstick") < 3: return
	var cid = J.or2(ctx.run.get("char"), "miner")
	var ch = J.g(CHARACTERS.filter(func(c): return J.eq(c.id, cid)), 0)
	if ch != null and J.t(ch.get("xSkill")): return   # 지뢰를 터뜨리지 않는 X 칸 동작(목수, 화약 장수)에는 넓힐 주변이 없어요
	ev.n = 3; ev.radius = 2; ctx.proc("성냥 셋 · 주변 5×5")

# 보따리
func _h_bundle_on_treasure(ctx, ev):
	var L = ctx.run.get("consumables")
	if L == null: L = []
	var n = 0
	for e in L: n = n + e.n
	if n > 0: ev.bonus += 0.02 * n

# 부지런한 손
func _h_busyhand_on_consumable_used(ctx, _ev):
	ctx.streakUpBy(1, "소모품 · 콤보 +1")

# 응급 매듭
func _h_firstknot_on_consumable_check(ctx, ev):   # 체력이 가득해도 붕대를 쓸 수 있어요
	var d = ctx.run.get("d")
	if J.eq(ev.id, "bandage") and d != null and d.hp >= d.hpMax: ev.refuse = ""

func _h_firstknot_on_consumable_used(ctx, ev):
	var res = ev.get("result")
	if J.eq(ev.id, "bandage") and res != null and J.eq(res.get("hp"), 0): ctx.streakUpBy(2, "체력 가득 · 콤보 +2")

# 찢은 소매
func _h_tornsleeve_on_mine(ctx, _ev):   # 피해 전 체력. 피해 뒤(on_break)에 1이 됐는지 봐요
	var d = ctx.run.get("d")
	ctx.state.hp0 = d.hp if d != null else null

func _h_tornsleeve_on_break(ctx, ev):
	if not J.eq(ev.get("content"), "mine") or ctx.state.get("hp0") == null: return
	var h0 = ctx.state.hp0; ctx.state.hp0 = null
	if not J.t(ctx.state.get("done")) and h0 > 1 and J.eq(ctx.run.d.hp, 1):
		ctx.state.done = true; ctx.addConsumable("bandage", 1, "체력 1")

# 초 동강 통
func _h_stubjar_on_floor_leave(ctx, _ev):   # 녹거나 묻힌 보물이 있으면 '모두 캔' 것이 아니에요. 옛 연장함·큰 덩이도 보물로 쳐요
	var d = ctx.run.get("d")
	var f = d.get("floor") if d != null else null
	if f == null: return
	var T: Array = f.cells.filter(func(c): return J.eq(c.haz, "treasure") or J.eq(c.haz, "chunk"))
	if T.size() > 0 and T.all(func(c): return J.t(c.get("removed")) and not J.t(c.get("melted"))): ctx.addConsumable("stub", 1, "보물 다 캔 층")

# 알뜰 주머니
func _h_goblinbag_on_shop_open(ctx, _ev):   # 수가 같으면 칸에서 앞에 있는 것
	var C = ctx.run.get("consumables")
	if C == null: C = []
	var L: Array = C.filter(func(e): return not J.eq(e.id, "mapscrap") and e.n > 0)
	if L.size() == 0: return
	var best = L[0]
	for e in L:
		if e.n > best.n: best = e
	ctx.addConsumable(best.id, 1, "밤")

# 잡동사니 상자
func _h_junkbox_on_treasure(ctx, ev):
	var C = ctx.run.get("consumables")
	if C == null: C = []
	if C.filter(func(e): return e.n > 0).size() >= 3: ev.bonus += 0.2

# 바람막이
func _h_windguard_on_consumable_use(ctx, ev):
	var d = ctx.run.get("d")
	if J.eq(ev.id, "stub") and d != null and d.candle <= 5:
		ev.candle = J.or2(ev.get("candle"), 0) * 2; ctx.proc("몽당초 촛불 두 배")

# 곽 씨 성냥갑
func _h_kwakbox_on_consumable_used(ctx, ev):
	var d = ctx.run.get("d")
	var res = ev.get("result")
	if not J.eq(ev.id, "matchstick") or d == null or res == null: return
	var mines = res.get("mines")
	if not (mines != null and mines >= 2) or J.eq(ctx.state.get("floor"), d.floorIdx): return   # JS: !(undefined >= 2) 는 참
	ctx.state.floor = d.floorIdx   # 이 층에서는 한 번 돌려받았어요
	ctx.addConsumable("matchstick", 1, "지뢰 둘 이상")

# 바랜 도화선
func _h_fadedfuse_on_ignite_cost(ctx, ev):
	if J.t(ev.faded) and ev.cost > 0:
		ev.cost = 0; ctx.proc("바랜 X · 촛불 0")

# ==== 합친 도구 ====

# 막장 왕관
func _h_deadcrown_on_treasure(ctx, ev):
	var d = ctx.run.get("d")
	if d != null and J.eq(d.hp, 1) and not J.t(ev.scorch): ctx.addCandle(1, "체력 1")

# ==== v2.1에서 되살린 도구 ====

# 연쇄 장부
func _h_ledger_on_chain_open(ctx, ev):
	if not J.t(ev.floorStart) and ev.count >= 15: ctx.addCandle(3, "한 번에 " + J.str_(ev.count) + "칸")

# 선광 체
func _b_moonsieve(ctx):
	var ch = ctx.state.get("charge")
	return ch * 10 if J.t(ch) else ""

func _h_moonsieve_on_day_start(ctx, _ev):
	ctx.state.charge = 0; ctx.state.acc = 0

func _h_moonsieve_on_chain_open(ctx, ev):
	if J.t(ev.floorStart): return
	var before: int = floori(J.or2(ctx.state.get("acc"), 0) / 10.0)
	ctx.state.acc = J.or2(ctx.state.get("acc"), 0) + ev.count
	var add: int = floori(ctx.state.acc / 10.0) - before
	if add > 0:
		ctx.state.charge = min(10, J.or2(ctx.state.get("charge"), 0) + add); ctx.proc("다음 보물 +" + J.str_(ctx.state.charge * 10) + "%")

func _h_moonsieve_on_treasure(ctx, ev):
	var ch = ctx.state.get("charge")
	if ch != null and ch > 0:   # JS: undefined > 0 은 거짓
		ev.bonus += ch * 0.1; ctx.state.charge = 0; ctx.proc("보물 값 +" + J.str_(J.round_(ev.bonus * 100)) + "%")

# 현장 검수표
func _h_sheet_on_floor_leave(ctx, ev):
	if J.eq(CONFIG.preset, "v22"):   # v2.2: 계단이나 올라가기로 떠날 때. 손으로 그은 X만(바랜 X, 도구가 그은 X는 빼요). 채점한 X(f.xjOk) + 아직 덮인 X
		if not J.eq(ev.get("reason"), "descend") and not J.eq(ev.get("reason"), "return"): return
		var g = ctx.floor()
		var gok = J.or2(g.get("xjOk"), 0)
		var gbad = J.or2(g.get("xjBad"), 0)
		for c in g.cells:
			if c.cover != "open" and J.eq(c.get("mark"), 1) and not J.t(c.get("givenX")):
				if J.eq(c.haz, "mine"): gok += 1
				else: gbad += 1
		if J.t(gok) and not J.t(gbad): ctx.addCandle(min(CONFIG.sheetCap, gok), "X " + J.str_(gok) + "개 모두 적중")
		elif J.t(gbad): ctx.proc("틀린 X " + J.str_(gbad) + "개")
		return
	if not J.eq(ev.get("reason"), "descend"): return
	var f = ctx.floor()
	var ok = J.or2(f.get("xOk"), 0)
	var bad = J.or2(f.get("xBad"), 0)
	for c in f.cells:
		if c.cover != "open" and J.eq(c.get("mark"), 1):
			if J.eq(c.haz, "mine"): ok += 1
			else: bad += 1
	if J.t(ok) and not J.t(bad): ctx.addCandle(min(CONFIG.sheetCap, ok), "X " + J.str_(ok) + "개 모두 적중")
	elif J.t(bad): ctx.proc("틀린 X " + J.str_(bad) + "개")

# ======== 20_c1_base_gen.gd ========
# ---- core.js 1222~1974: 모듈 변수, 기본 도우미, 캐릭터, 이벤트·도구, 콤보, 판 생성, 추리. JS를 한 줄씩 옮겼어요(godot/PORTING.md) ----
# 주의: 멤버 log 는 GDScript 내장 log()와 이름이 겹쳐요. 이 클래스 안에서는 꼭 self.log(run, ...)로 불러요.

const ToolCtxScript = preload("res://core/tool_ctx.gd")   # JS와 달리: class_name 캐시 없이도 되게 preload

var W: int = 0
var H: int = 0
var N: int = 0
var DIRS := [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]
var ORTH := [[0, -1], [-1, 0], [1, 0], [0, 1]]
var DIAG := [[-1, -1], [1, -1], [-1, 1], [1, 1]]
var TROMINO := [[[0, 0], [1, 0], [2, 0]], [[0, 0], [0, 1], [0, 2]], [[0, 0], [1, 0], [0, 1]], [[0, 0], [1, 0], [1, 1]], [[0, 0], [0, 1], [1, 1]], [[1, 0], [0, 1], [1, 1]]]   # 무리 광맥의 셋 묶음: 일자 둘, ㄱ자 넷
var TOOL_BY_ID := {}
var KEEP_BY_ID := {}
var CHAR_BY_ID := {}
var ORDER_BY_ID := {}
var GANG_BY_ID := {}
# 시드 코드: 헷갈리는 글자(0 O 1 I L U)를 뺀 30글자 6자리(30^6 = 7억 2,900만 가지)
var SEED_ABC := "23456789ABCDEFGHJKMNPQRSTVWXYZ"
var SEED_MAX := 729000000
var V21_ORDER := ["gloves", "lens", "lastcard", "fuse", "refiner", "sieve", "ledger", "moonsieve", "wedge", "betchalk", "sheet", "tongs", "powder", "match"]   # v2.1 목록 순서(상점 뽑기가 v2.1과 같게)
var _c1_fmtRe: RegEx
var _c1_seedCodeRe: RegEx
var _c1_seedDigitRe: RegEx
var _c1_seedStripRe: RegEx
# 빠르게(godot/PORTING.md '속도'): 칸 번호 → 이웃 칸 번호(DIRS·ORTH·DIAG 순서 그대로, 판 밖은 뺌), 칸 번호 → x, y. _initC1에서 채워요
var NB8: Array = []   # 칸마다 PackedInt32Array
var NB4O: Array = []
var NB4D: Array = []
var CX := PackedInt32Array()
var CY := PackedInt32Array()

func _initC1() -> void:
	W = CONFIG.W
	H = CONFIG.H
	N = W * H
	TOOL_BY_ID = {}
	for t in TOOLS: TOOL_BY_ID[t.id] = t
	KEEP_BY_ID = {}
	for k in KEEPSAKES: KEEP_BY_ID[k.id] = k
	CHAR_BY_ID = {}
	for c in CHARACTERS: CHAR_BY_ID[c.id] = c
	ORDER_BY_ID = {}
	for o in ORDERS: ORDER_BY_ID[o.id] = o
	GANG_BY_ID = {}
	for g in GANG: GANG_BY_ID[g.id] = g
	_c1_fmtRe = RegEx.create_from_string("\\B(?=(\\d{3})+(?!\\d))")
	_c1_seedCodeRe = RegEx.create_from_string("^[23456789ABCDEFGHJKMNPQRSTVWXYZ]{6,7}$")
	_c1_seedDigitRe = RegEx.create_from_string("^\\d{1,10}$")
	_c1_seedStripRe = RegEx.create_from_string("[-\\s]")
	NB8 = _c1_nbTable(DIRS)
	NB4O = _c1_nbTable(ORTH)
	NB4D = _c1_nbTable(DIAG)
	CX.resize(N)
	CY.resize(N)
	for i in N:
		CX[i] = i % W
		CY[i] = i / W

func _c1_nbTable(dirs: Array) -> Array:
	var out := []
	for y in H:
		for x in W:
			var p := PackedInt32Array()
			for d in dirs:
				var nx: int = x + d[0]
				var ny: int = y + d[1]
				if nx >= 0 and ny >= 0 and nx < W and ny < H: p.append(ny * W + nx)
			out.append(p)
	return out

# 유물 + 능력치를 바꾸는 도구(R129). 본뜬 연장은 오른쪽 도구의 수치를 한 번 더(칸 수는 자리 순서에 따라 바뀌지 않게 빼요)
func keepSum(run, key):
	var mt = mimicTarget(run) if key != "consSlotFree" else null
	var a = 0
	for id in J.or2(run.get("keeps"), []): a = a + J.or2(KEEP_BY_ID[id].get(key), 0)
	var b = 0
	for id in J.or2(run.get("owned"), []):
		var t = TOOL_BY_ID.get(id)
		b = b + J.or2(t.get(key) if t != null else null, 0)
	return a + b + (J.or2(TOOL_BY_ID[mt].get(key), 0) if mt != null else 0)

# 본뜬 연장: run.owned에서 바로 오른쪽 도구. 소모품 칸이나 빈 칸이면 없음
func mimicTarget(run):
	var o = J.or2(run.get("owned"), [])
	var k = o.find("mimic")
	var t = J.g(o, k + 1) if k >= 0 else null
	return t if J.t(t) and TOOL_BY_ID.has(t) else null

func mimicHas(run, id) -> bool:
	var mt = mimicTarget(run)
	if mt == null: return false
	return mt == id or J.indexOf(J.or2(TOOL_BY_ID[mt].get("fusion"), []), id) >= 0

func consHoard(run, stat):   # 모아 두는 도구: 가진 소모품 수를 능력치로 바꿔요
	var a = 0
	for id in J.or2(run.get("owned"), []):
		var tt = TOOL_BY_ID.get(id)
		var h = tt.get("hoard") if tt != null else null
		if J.t(h) and h.stat == stat: a = a + floori(consumableCount(run, h.cons) / float(h.per))
	return a

func keepWith(run, key):
	var id = null
	for k in J.or2(run.get("keeps"), []):
		if KEEP_BY_ID[k].get(key) != null:
			id = k
			break
	return KEEP_BY_ID[id] if J.t(id) else null

# ---------- 캐릭터와 스킬 ----------
func CHAR_IDS_OK(id):
	return id if J.t(id) and J.t(CHAR_BY_ID.get(id)) else null

func charOf(run):
	return J.or2(CHAR_BY_ID.get(J.or2(run.get("char") if J.t(run) else null, "miner")), CHAR_BY_ID.miner)

func innate(run):
	return J.or2(charOf(run).get("innate"), [])

func rngFrom(seed) -> Callable:
	return J.rngFrom(seed)

func hashSeed(args) -> int:   # JS와 달리: 가변 인자 대신 배열 하나(J.hashSeed와 같게)
	return J.hashSeed(args if typeof(args) == TYPE_ARRAY else [args])

func seedCode(n) -> String:
	var v := J.u32(n)
	var len_ := 6 if v < SEED_MAX else 7
	var s := ""
	for i in len_:
		s = SEED_ABC[v % 30] + s
		v = floori(v / 30.0)
	return s.substr(0, 3) + "-" + s.substr(3)

func parseSeed(text):   # 코드 꼴이면 풀고, 숫자면 그대로, 아니면 글을 해시해요. 비우면 null
	var t := J.str_("" if text == null else text).strip_edges()
	if t == "": return null
	var u := _c1_seedStripRe.sub(t.to_upper(), "", true)
	if _c1_seedCodeRe.search(u) != null:
		var v := 0
		for i in u.length(): v = v * 30 + SEED_ABC.find(u[i])
		if v <= 0xffffffff: return J.u32(v)
	if _c1_seedDigitRe.search(t) != null and t.to_int() <= 0xffffffff: return J.u32(t.to_int())
	var h := J.u32(2166136261)
	var buf := t.to_utf16_buffer()   # JS charCodeAt 은 UTF-16 단위
	var k := 0
	while k + 1 < buf.size():
		var code := buf[k] | (buf[k + 1] << 8)
		h = J.bxor(h, code)
		h = J.u32(J.imul(h, 16777619))
		k += 2
	return h % SEED_MAX

func randomSeed() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0) % SEED_MAX

func shuffle(a, rng: Callable):
	var i: int = a.size() - 1
	while i > 0:
		var j := floori(rng.call() * (i + 1))
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp
		i -= 1
	return a

func pick(a, rng: Callable):
	return J.g(a, floori(rng.call() * a.size()))

func weightedIdx(rng: Callable, arr) -> int:
	var tot = 0
	for i in arr.size(): tot += arr[i]
	var r = rng.call() * tot
	for i in arr.size():
		r -= arr[i]
		if r < 0: return i
	return 0

func inB(x, y) -> bool:
	return x >= 0 and y >= 0 and x < W and y < H

func cheb(ax, ay, bx, by):
	return max(abs(ax - bx), abs(ay - by))

func cellAt(f, x, y):
	return f.cells[y * W + x] if (x >= 0 and y >= 0 and x < W and y < H) else null

func idx(c) -> int:
	return c.y * W + c.x

# 이웃 칸(JS와 같은 순서). 판 안 칸이면 미리 만든 번호 표(NB8 등)로, 판 밖 좌표면 JS처럼 하나씩
func neighbors(f, x, y) -> Array:
	if x >= 0 and y >= 0 and x < W and y < H: return _c1_nbCells(f.cells, NB8[y * W + x])
	return _c1_nbSlow(f, x, y, DIRS)

func orthN(f, x, y) -> Array:
	if x >= 0 and y >= 0 and x < W and y < H: return _c1_nbCells(f.cells, NB4O[y * W + x])
	return _c1_nbSlow(f, x, y, ORTH)

func diagN(f, x, y) -> Array:
	if x >= 0 and y >= 0 and x < W and y < H: return _c1_nbCells(f.cells, NB4D[y * W + x])
	return _c1_nbSlow(f, x, y, DIAG)

func _c1_nbCells(cells: Array, nb: PackedInt32Array) -> Array:
	var out := []
	for j in nb: out.append(cells[j])
	return out

func _c1_nbSlow(f, x, y, dirs: Array) -> Array:
	var out := []
	for d in dirs:
		var c = cellAt(f, x + d[0], y + d[1])
		if c != null: out.append(c)
	return out

# 새 광맥의 보물 수 맞춤(01 9.4): 세로줄은 6개 이상, 대각선은 짝수, 무리는 3의 배수로 올림
func veinCount(rule, t):
	if rule == "cols": return max(6, t)
	if rule == "diag": return t + 1 if J.mod(t, 2) != 0 else t
	if rule == "trio": return max(3, ceili(t / 3.0) * 3)
	return t

func liveHaz(c) -> bool:
	return J.t(c.haz) and not J.t(c.removed)

func numAt(f, c) -> int:
	var x = c.x
	var y = c.y
	var cells: Array = f.cells
	if not (x >= 0 and y >= 0 and x < W and y < H):
		var n0 := 0
		for z in _c1_nbSlow(f, x, y, DIRS):
			if liveHaz(z): n0 += 1
		return n0
	var n := 0
	for j in NB8[y * W + x]:
		var z = cells[j]
		if z.haz and not z.removed: n += 1   # liveHaz. haz 는 null 이나 글자, removed 는 참거짓이라 J.t 없이
	return n

func _c1_numI(cells: Array, i: int) -> int:   # numAt 을 칸 번호로
	var n := 0
	for j in NB8[i]:
		var z = cells[j]
		if z.haz and not z.removed: n += 1
	return n

func covered(c) -> bool:
	return c.cover != "open"

func treasureNear(f, c) -> bool:
	for n in neighbors(f, c.x, c.y):
		if liveHaz(n) and n.haz == "treasure": return true
	return false

func josa(w, withB, noB):   # 받침에 맞는 조사(을/를, 과/와)
	var s := J.str_(w)
	var c := s.unicode_at(s.length() - 1) if s.length() > 0 else -1
	return s + (withB if (c >= 0xAC00 and c <= 0xD7A3 and (c - 0xAC00) % 28 != 0) else noB)

func fmt(n) -> String:
	return _c1_fmtRe.sub(J.str_(J.round_(n)), ",", true)

func isBorder(x, y) -> bool:
	return x < 2 or y < 2 or x >= W - 2 or y >= H - 2

func gang(run, id) -> bool:
	return J.t(run.get("gang")) and J.eq(run.gang.get("id"), id)

func mut(run, id) -> bool:
	var d = run.get("d")
	return J.t(d) and J.t(d.get("mutations")) and J.indexOf(d.mutations, id) >= 0

func twinDay(run) -> bool:
	return mut(run, "twin") or gang(run, "twin")

func owns(run, id) -> bool:   # 캐릭터가 몸에 지닌 도구, 합친 도구의 재료도 가진 것으로 쳐요
	if J.indexOf(run.owned, id) >= 0 or J.indexOf(innate(run), id) >= 0: return true
	for i in run.owned.size():
		var t = TOOL_BY_ID.get(run.owned[i])
		if t != null and J.t(t.get("fusion")) and J.indexOf(t.fusion, id) >= 0: return true
	return false

func slotsOf(run):   # 넓은 연장 띠: +2칸
	return CONFIG.shop.passiveSlots + (CONFIG.relic.beltSlots if owns(run, "belt") else 0)

func stage(run):
	var S = CONFIG.stages
	return S[mini(int(J.or2(run.get("stamps"), 0)), S.size() - 1)]

func feat(k):
	return CONFIG.features.get(k)

func pays(run):
	return J.or2(run.get("payments") if J.t(run) else null, CONFIG.payments)

func is5(run) -> bool:
	return pays(run).size() >= 5

func stampNames(run):
	if not is5(run): return TEXT.stampName
	var out = TEXT.stampName5.duplicate()
	for i in range(5, pays(run).size()): out.append(J.str_(TEXT.endless.name) + " " + J.str_(i - 4))
	return out

func payText(run, i):   # 끝없는 도장(6번째부터)은 따로
	if i > 5: return TEXT.endless
	return (TEXT.pay5 if is5(run) else TEXT.pay)[J.k(i)]   # JS와 달리: 숫자 키는 글자로

func cellRes(c):   # 자갈: 'cell' 칸마다 / 'chain' 큰 와르르만(endAct)
	return c.res if feat("gravel") == "cell" else 0

func toolPool(run = null):
	if CONFIG.toolSet == "21": return V21_ORDER.map(func(id): return TOOL_BY_ID.get(id))
	var lim = null   # 단계가 없거나 다 열린 판은 모두
	if J.t(run) and J.t(feat("toolStages")) and run.get("poolStage") != null and run.poolStage < CONFIG.toolStages.size() - 1: lim = run.poolStage
	# 합친 도구는 진열·선물·연장함에 안 나와요
	return TOOLS.filter(func(t): return (not J.t(t.get("sets")) or J.indexOf(t.sets, CONFIG.toolSet) >= 0) and not J.t(t.get("fusion")) and (lim == null or toolStageOf(t.id) <= lim))

func toolStageOf(id) -> int:   # 표에 없는 도구는 마지막 단계
	var S = J.or2(CONFIG.get("toolStages"), [])
	for i in S.size():
		if J.indexOf(S[i], id) >= 0: return i
	return maxi(0, S.size() - 1)

func poolStageFor(maxStamps):   # 찍어 본 가장 많은 도장 수 → 단계
	return J.num(max(0, min(J.or2(CONFIG.get("toolStages"), []).size() - 1, J.or2(maxStamps, 0))))

func stageCount(k) -> int:
	return toolPool().filter(func(t): return J.eq(toolStageOf(t.id), k)).size()

func gradeMulOf(run):
	return J.or2(J.g(CONFIG.gradeMul, max(0, J.or2(run.get("grade"), 1) - 1)), 1)

func minepairUp():   # 지뢰 짝 광맥이 보물 등급을 올리는 칸 수
	var t = CONFIG.ruleTune.get("minepair") if J.t(CONFIG.get("ruleTune")) else null
	return t.up if J.t(t) and t.get("up") != null else 1

func gradePen(run):
	var r = null
	if CONFIG.preset == "v22" and J.t(CONFIG.get("gradePenalty")): r = CONFIG.gradePenalty.get(J.k(J.or2(run.get("grade"), 1)))
	return J.or2(r, {})

func poolList(run):   # 이 판에 나오는 광맥(등급별로 늘어요)
	if not J.t(CONFIG.get("rulePool")): return null
	var extra = J.or2(CONFIG.gradeRules.get(J.k(J.or2(run.get("grade"), 1))) if CONFIG.preset == "v22" else null, [])
	return J.concat(CONFIG.rulePool, [extra.filter(func(r): return J.indexOf(CONFIG.rulePool, r) < 0)])

# ---------- 이벤트 / 도구 ----------
func log(run, text, kind = null) -> void:
	run.logSeq += 1
	run.log.append({"text": text, "id": run.logSeq, "kind": J.or2(kind, "")})
	if run.log.size() > 60: run.log.pop_front()

func fx(run, e) -> void:
	run.fx.append(e)
	if run.fx.size() > 400: run.fx.pop_front()

func toolCtx(run, tool, key = null):   # key: 본뜬 연장이 베낀 효과는 따로 센다('mimic:' + id)
	key = J.or2(key, tool.id)
	if not J.t(run.toolState.get(key)): run.toolState[key] = {}
	var TR = run.get("toolRun")
	if not J.t(TR):
		TR = {}
		run["toolRun"] = TR
	if not J.t(TR.get(key)): TR[key] = {}
	return ToolCtxScript.new(self, run, tool, key)

func toolBadge(run, id) -> String:   # 도구 그림에 붙는 숫자(쌓기 도구). 없으면 ''
	var t = TOOL_BY_ID.get(id)
	if t == null or t.get("badge") == null: return ""
	var v = t.badge.call(toolCtx(run, t))
	return J.str_(v) if J.t(v) else ""

func emit(run, name, ev):
	run.eventCounts[name] = J.or2(run.eventCounts.get(name), 0) + 1
	var ids := []   # 합친 도구는 재료의 효과도 함께 내요
	var add := func(id):
		if J.indexOf(ids, id) < 0: ids.append(id)
	for id in run.owned:
		var t = TOOL_BY_ID.get(id)
		if t != null and J.t(t.get("fusion")):
			for fid in t.fusion: add.call(fid)
		add.call(id)
	for id in innate(run): add.call(id)
	for i in ids.size():
		var t = TOOL_BY_ID[ids[i]]
		var hs = t.get("hooks")
		if hs != null and hs.get(name) != null: callHook(t, name, toolCtx(run, t), ev)
	var mt = mimicTarget(run)   # 본뜬 연장: 오른쪽 도구(합친 도구면 재료까지)의 훅을 한 번 더, 상태는 따로
	if mt != null:
		var list: Array = J.or2(TOOL_BY_ID[mt].get("fusion"), []).duplicate()
		list.append(mt)
		for cid in list:
			var ct = TOOL_BY_ID[cid]
			var chs = ct.get("hooks")
			if chs != null and chs.get(name) != null: callHook(ct, name, toolCtx(run, ct, "mimic:" + cid), ev)
	return ev

# 금고로 바로 들어가는 돈. 하루 끝 화면에 줄로 남겨요(d.vaultLines)
func vaultAdd(run, n, label) -> void:
	if not (n > 0): return
	run.cash += n
	run.stats.earned += n
	var d = run.get("d")
	if not J.t(d): return
	var L = d.get("vaultLines")
	if not J.t(L):
		L = []
		d["vaultLines"] = L
	var e = null
	for q in L:
		if J.eq(q.label, label):
			e = q
			break
	if e != null: e.n += n
	else: L.append({"label": label, "n": n})
	fx(run, {"t": "vault", "delta": n, "label": label})

# 빈 도구 칸 수(빈 칸 부적은 제 자리도 빈 칸으로 쳐요). 소모품은 칸을 차지해요
func emptySlots(run):
	return max(0, slotsOf(run) - slotsUsed(run)) + (1 if J.indexOf(run.owned, "emptycharm") >= 0 else 0)

# 도구 자리 바꾸기(본뜬 연장의 '오른쪽 칸'). to가 도구 수 이상이면 맨 뒤로
func moveTool(run, from_, to):
	var o = run.owned
	if from_ < 0 or from_ >= o.size() or to < 0 or from_ == to: return {"ok": false}
	if to >= o.size():
		o.append(J.splice(o, from_, 1)[0])
	else:
		var t = o[from_]
		o[from_] = o[to]
		o[to] = t
	primeMimic(run)
	return {"ok": true}

func primeMimic(run) -> void:   # 하루 도중 본뜬 연장이 새 도구를 베끼게 되면, 하루 한 번짜리도 바로 준비
	var mt = mimicTarget(run)
	if mt == null or not J.t(run.get("d")) or run.phase != "mine": return
	var list: Array = J.or2(TOOL_BY_ID[mt].get("fusion"), []).duplicate()
	list.append(mt)
	for cid in list:
		var ct = TOOL_BY_ID[cid]
		var key = "mimic:" + cid
		var hs = ct.get("hooks")
		if J.t(run.toolState.get(key)) or not (hs != null and hs.get("on_day_start") != null): continue
		callHook(ct, "on_day_start", toolCtx(run, ct, key), {})

func addCandle(run, n):
	var d = run.get("d")
	if not J.t(d) or n <= 0: return 0
	d.candle += n
	if J.t(d.get("embersOn")):   # 01 4.4: 남은 불씨는 그대로 보관
		d["embersOn"] = false
		self.log(run, J.replace1(TEXT.ember.relit, "{n}", d.embers))
		fx(run, {"t": "relit"})
	fx(run, {"t": "candle", "delta": n})
	return n

func emberTotal(run):
	return CONFIG.embers + (2 if gang(run, "ember") else 0)

func spendCandle(run, n):
	var d = run.d
	var s = min(d.candle, n)
	d.candle -= s
	if J.t(s): fx(run, {"t": "candle", "delta": -s})
	return s

# ---------- 콤보 ----------
func streakCapIdx(run):   # 상한 = 기본 상한 + 더하는 단계 수
	var d = run.get("d")
	var cap = CONFIG.streakCapIdx + (CONFIG.streakCapPlusHat if owns(run, "crown") else 0) + (CONFIG.streakCapPlusHat if mimicHas(run, "crown") else 0) + J.or2(charOf(run).get("capPlus"), 0) + keepSum(run, "capPlus") - J.or2(gradePen(run).get("capMinus"), 0) + consHoard(run, "cap")
	if J.t(d) and J.eq(d.get("hp"), 1) and owns(run, "lastcard"): cap += CONFIG.streakCapPlusLastCard * (2 if mimicHas(run, "lastcard") else 1)   # 본뜬 연장이 베끼면 한 번 더
	return J.num(min(cap, CONFIG.streakLadder.size() - 1))

func streakMult(run):
	var d = run.get("d")
	if not J.t(d): return 1
	return CONFIG.streakLadder[min(d.streak, streakCapIdx(run))]

func streakUp(run, steps) -> void:
	var d = run.d
	var cap = streakCapIdx(run)
	var before = d.streak
	d.streak = J.num(min(cap, d.streak + steps))
	if d.streak > d.stats.maxStreak: d.stats.maxStreak = d.streak
	if not J.eq(d.streak, before): fx(run, {"t": "streak", "from": before, "to": d.streak})
	orderEvent(run, "streak")

func streakBreak(run, x, y) -> void:
	var d = run.d
	if d.streak <= 0: return
	var ev = emit(run, "on_streak_break", {"from": d.streak, "to": 0})
	var from_ = d.streak
	d.streak = J.num(max(0, ev.to))
	fx(run, {"t": "streakBreak", "from": from_, "to": d.streak, "x": x, "y": y})
	self.log(run, ("콤보가 1개 단계만 내려갔습니다(" + J.str_(from_) + "단계 → " + J.str_(d.streak) + "단계)") if d.streak > 0 else ("콤보가 끊겼습니다(" + J.str_(from_) + "단계 → 0단계)"), "bad")

# ---------- 판 생성 ----------
func densityRow(depth, shift = null):
	var T = CONFIG.density
	var r = J.g(T, min(depth + J.or2(shift, 0), T.size()) - 1)
	return r.duplicate() if r != null else {}

func blankFloor(depth, rule, sx, sy):
	var cells := []
	for y in H:
		for x in W:
			cells.append({"x": x, "y": y, "haz": null, "removed": false, "tier": 0, "stair": false, "res": 0, "cover": "rock", "mark": 0, "probe": null, "scorch": false, "lens": false, "seen": false, "fizzle": false, "chunk": false})
	return {"cells": cells, "depth": depth, "rule": rule, "sx": sx, "sy": sy, "stair": null, "chunk": null, "awake": false, "graffiti": [],
			"forkOptions": null, "ok": false, "solvable": false, "attempts": 0, "treasuresDug": 0, "tutorial": false}

# spec: { depth, rule, sx, sy, seed, chunk, twin, gangId, tierUp }
func genFloor(spec):
	var rng := rngFrom(spec.seed)
	var best = null
	var bestSolv = null
	var mineRule: bool = J.indexOf(CONFIG.usefulMineRules, spec.rule) >= 0
	var needUse: bool = (J.indexOf(CONFIG.usefulRules, spec.rule) >= 0 or mineRule) and CONFIG.usefulMin > 0
	var useMin = CONFIG.usefulMineMin if mineRule else J.or2(CONFIG.usefulMinBy.get(spec.rule), CONFIG.usefulMin)
	for a in CONFIG.genRetries:
		var f = tryGen(rng, spec, a)
		f.attempts = a + 1
		if not f.ok: continue
		f.solvable = isSolvable(f)
		if f.solvable:
			# R30 쓸모 검사: 광맥 규칙으로 보물로 확정되는 칸이 2개 이상(맨땅 제외). 정해진 횟수 안에 안 되면 생략(01 10.4)
			if not needUse: return f
			f["usefulT"] = usefulCount(f)
			f["useful"] = f.usefulT >= useMin
			if f.useful: return f
			if bestSolv == null or f.usefulT > bestSolv.usefulT: bestSolv = f
			if a + 1 >= CONFIG.usefulTries: return bestSolv
			continue
		if best == null: best = f
	if bestSolv != null: return bestSolv
	if best != null: return best
	# 제약을 못 맞추면 지뢰를 줄여 반드시 끝나게 한다
	var f2 = null
	for k in range(1, 40):
		var s2 = spec.duplicate()
		s2["mineCut"] = k
		f2 = tryGen(rng, s2, 99)
		if f2.ok:
			f2.solvable = isSolvable(f2)
			f2.attempts = CONFIG.genRetries + k
			f2["relaxed"] = true
			return f2
	f2["relaxed"] = true
	return f2

func tryGen(rng: Callable, spec, attempt):
	var depth = spec.depth
	var rule = spec.rule
	var sx: int = int(spec.sx)
	var sy: int = int(spec.sy)
	var f = blankFloor(depth, rule, spec.sx, spec.sy)
	var cells: Array = f.cells
	var row = densityRow(depth, spec.get("rowShift"))
	var m = row.m
	var t = row.t
	if spec.get("gangId") == "smell":
		m += 2
		t += 2
	if spec.get("gangId") == "quiet":
		m -= 2
		t -= 1
	m += J.or2(spec.get("extraM"), 0)
	t += J.or2(spec.get("extraT"), 0)   # 갈림길 덤 '더 묻힌 층'
	var tune = CONFIG.ruleTune.get(rule) if J.t(CONFIG.get("ruleTune")) else null
	if J.t(tune):
		t += J.or2(tune.get("t"), 0)
		m += J.or2(tune.get("m"), 0)
	if J.t(spec.get("mineCut")): m = max(2, m - spec.mineCut)
	var pairT: bool = rule == "pair" or (J.t(spec.get("twin")) and J.t(CONFIG.twinBoth))
	var pairM: bool = rule == "minepair" or J.t(spec.get("twin"))
	if pairT and J.mod(t, 2) != 0: t += 1
	if pairM and J.mod(m, 2) != 0: m += 1
	t = veinCount(rule, t)
	var bandR: bool = rule == "band"   # 금 띠: 보물을 먼저 놓고 그 주변 8칸을 뺀 곳에 지뢰를 놓는다(01 9.4)
	# JS와 달리(빠르게): reserved 집합은 칸 번호 배열(resv). 안쪽 함수 free·nearChunk·freeM·allowT·nearMine·placeMines는
	# 멤버 함수(_c1_free 등)로 빼고 칸 번호로 불러요. 난수를 부르는 순서는 JS 그대로예요
	var resv := PackedByteArray()
	resv.resize(N)
	resv.fill(0)
	for y in range(sy - 1, sy + 2):
		for x in range(sx - 1, sx + 2):
			if inB(x, y): resv[y * W + x] = 1
	# 계단 1개
	var dists := [5, 4, 3]
	var k := 0
	while k < dists.size() and f.stair == null:
		var dk = dists[k]
		var cand := []
		for i in N:
			if resv[i] == 0 and maxi(absi(CX[i] - sx), absi(CY[i] - sy)) >= dk: cand.append(cells[i])
		if cand.size() > 0:
			var sc = pick(cand, rng)
			sc.stair = true
			f.stair = {"x": sc.x, "y": sc.y, "found": false}
		k += 1
	var stairC = cellAt(f, f.stair.x, f.stair.y)
	# 큰 덩이
	if J.t(spec.get("chunk")):
		var cw = spec.chunk.w
		var ch = spec.chunk.h
		var opts := []
		var cy := 0
		while cy + ch <= H:
			var cx := 0
			while cx + cw <= W:
				var okc := true
				var yy = cy
				while yy < cy + ch and okc:
					var xx = cx
					while xx < cx + cw:
						if not _c1_free(cells, resv, yy * W + xx) or cheb(xx, yy, sx, sy) < 3 or cheb(xx, yy, stairC.x, stairC.y) < 2:
							okc = false
							break
						xx += 1
					yy += 1
				if okc: opts.append([cx, cy])
				cx += 1
			cy += 1
		if opts.is_empty(): return f
		var p = pick(opts, rng)
		f.chunk = {"x": p[0], "y": p[1], "w": cw, "h": ch, "value": spec.chunk.value, "total": cw * ch, "dug": 0, "done": false}
		for yy2 in range(p[1], p[1] + ch):
			for xx2 in range(p[0], p[0] + cw):
				var kc = cellAt(f, xx2, yy2)
				kc.haz = "chunk"
				kc.chunk = true
	# 지뢰
	if not bandR and not _c1_placeMines(f, cells, resv, rng, m, pairM, bandR): return f
	# 보물
	var rowsSel = null
	if rule == "rows":   # 01 9.2: 세 줄은 위아래로 이웃하지 않는다
		var order = shuffle([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], rng)
		rowsSel = []
		for r in order:
			if rowsSel.size() < 3 and rowsSel.all(func(q): return abs(q - r) > 1): rowsSel.append(r)
		f["treasureRows"] = J.sort(rowsSel.duplicate(), func(p, q): return p - q)
	var colsSel = null
	var colCnt := {}
	var diagPairs := []
	var groups := []
	if rule == "cols":   # 01 9.2: 세로줄 15개 중 셋, 좌우로 이웃하지 않는다. 줄마다 보물 2개 이상
		var corder := []
		for cq in W: corder.append(cq)
		shuffle(corder, rng)
		colsSel = []
		for r in corder:
			if colsSel.size() < 3 and colsSel.all(func(q): return abs(q - r) > 1): colsSel.append(r)
		J.sort(colsSel, func(p, q): return p - q)
		for x in colsSel: colCnt[x] = 0
	var tPlaced := 0
	# 빠르게: 보물 후보 고르기(JS cells.filter(allowT))를 풀어 썼어요. hz: 칸의 haz(0 없음, 1 지뢰, 2 보물, 3 덩이). 보물을 놓을 때마다 고쳐요
	var hz := PackedByteArray()
	hz.resize(N)
	for i in N:
		var h = cells[i].haz
		hz[i] = 0 if h == null else (1 if h == "mine" else (2 if h == "treasure" else 3))
	var stairI: int = stairC.y * W + stairC.x
	var CK = f.chunk
	var hasCK: bool = CK != null
	var ck0: int = CK.x - 1 if hasCK else 0
	var ck1: int = CK.x + CK.w if hasCK else 0
	var ck2: int = CK.y - 1 if hasCK else 0
	var ck3: int = CK.y + CK.h if hasCK else 0
	var ruleB: bool = rule == "border"
	var ruleR: bool = rule == "rows"
	var ruleC: bool = rule == "cols"
	var ruleN8: bool = rule == "diag" or rule == "trio" or rule == "lonely"
	# okT[i]: 지금 JS allowT(cells[i])가 참인가. 보물을 놓으면 그 칸과 둘레 8칸만 다시 봐요(allowT는 제 칸과 둘레 칸의 haz만 봐요)
	var okT := PackedByteArray()
	okT.resize(N)
	for ci in N: okT[ci] = 1 if _c1_allowI(ci, resv, hz, stairI, hasCK, ck0, ck1, ck2, ck3, ruleB, ruleR, ruleC, ruleN8, pairT, rowsSel, colsSel) else 0
	var nearM := PackedByteArray()   # JS nearMine(c). 보물을 놓는 동안 지뢰는 그대로예요
	nearM.resize(N)
	for ci in N: nearM[ci] = 1 if _c1_nbHas(cells, NB8[ci], "mine") else 0
	for i in 400:
		if not (tPlaced < t): break
		var pool := []
		for ci in N:
			if okT[ci] != 0: pool.append(cells[ci])
		if colsSel != null:   # 세 줄에 2개씩 먼저
			var need = colsSel.filter(func(x): return colCnt[x] < 2)
			if need.size() > 0: pool = pool.filter(func(c): return J.indexOf(need, c.x) >= 0)
		if pool.is_empty(): break
		if rng.call() < CONFIG.treasureNearMine:
			var near := []
			for c in pool:
				if nearM[c.y * W + c.x] != 0: near.append(c)
			if near.size() > 0: pool = near
		var tc = pick(pool, rng)
		var tci: int = tc.y * W + tc.x
		var put := PackedInt32Array()   # 이번에 보물을 놓은 칸
		if pairT:
			var mates := []
			for j in NB4O[tci]:
				if okT[j] != 0: mates.append(cells[j])
			if mates.is_empty(): continue
			var mt = pick(mates, rng)
			tc.haz = "treasure"
			mt.haz = "treasure"
			put.append(tci)
			put.append(idx(mt))
			tPlaced += 2
		elif rule == "diag":   # 대각선 2칸 묶음
			var dms := []
			for j in NB4D[tci]:
				if okT[j] != 0: dms.append(cells[j])
			if dms.is_empty(): continue
			var dm = pick(dms, rng)
			tc.haz = "treasure"
			dm.haz = "treasure"
			put.append(tci)
			put.append(idx(dm))
			tPlaced += 2
			diagPairs.append([idx(tc), idx(dm)])
		elif rule == "trio":   # 일자나 ㄱ자 3칸 묶음: 둘째는 첫 칸 옆, 셋째는 둘 중 하나의 옆
			var b1 := []
			for j in NB4O[tci]:
				if okT[j] != 0: b1.append(cells[j])
			if b1.is_empty(): continue
			var tb = pick(b1, rng)
			var tbi: int = tb.y * W + tb.x
			var b2 := []
			for j in NB4O[tci]:
				if j != tci and j != tbi and okT[j] != 0: b2.append(cells[j])
			for j in NB4O[tbi]:
				if j != tci and j != tbi and okT[j] != 0: b2.append(cells[j])
			if b2.is_empty(): continue
			var t3 = pick(b2, rng)
			tc.haz = "treasure"
			tb.haz = "treasure"
			t3.haz = "treasure"
			put.append(tci)
			put.append(tbi)
			put.append(idx(t3))
			tPlaced += 3
			groups.append([idx(tc), idx(tb), idx(t3)])
		else:
			tc.haz = "treasure"
			put.append(tci)
			tPlaced += 1
			if colsSel != null: colCnt[tc.x] += 1
		for pi in put: hz[pi] = 2
		for pi in put:
			okT[pi] = 0
			for j in NB8[pi]:
				if okT[j] != 0 and not _c1_allowI(j, resv, hz, stairI, hasCK, ck0, ck1, ck2, ck3, ruleB, ruleR, ruleC, ruleN8, pairT, rowsSel, colsSel): okT[j] = 0
	if tPlaced < t: return f
	if bandR and not _c1_placeMines(f, cells, resv, rng, m, pairM, bandR): return f
	# 도구가 쓸 광맥 자료(reviews/23 3.6): 세로줄의 세 줄, 대각선 짝, 무리 묶음, 금 띠(보물 주변의 지뢰 없는 칸)
	if colsSel != null: f["treasureCols"] = colsSel
	if rule == "diag": f["diagPairs"] = diagPairs
	if rule == "trio": f["groups"] = groups
	if bandR:
		var bandSet := {}
		for c in cells:
			if c.haz == "treasure":
				for n in neighbors(f, c.x, c.y):
					if n.haz != "treasure": bandSet[idx(n)] = 1
		f["band"] = J.sort(bandSet.keys(), func(p, q): return p - q)
	f["twin"] = J.t(spec.get("twin"))
	var tierUp = minepairUp() if rule == "minepair" else 0
	var tiers = row.tiers.duplicate()
	for c in cells:
		if c.haz == "treasure": c.tier = min(3, 1 + weightedIdx(rng, tiers) + tierUp)
	for c in cells:
		if not J.t(c.haz) and not J.t(c.stair) and rng.call() < row.res: c.res = row.rv
	f.ok = checkFloor(f)
	return f

# JS allowT(c)를 칸 번호로(hz: 0 없음, 1 지뢰, 2 보물, 3 덩이). 조건 차례는 JS 그대로
func _c1_allowI(ci: int, resv: PackedByteArray, hz: PackedByteArray, stairI: int, hasCK: bool, ck0: int, ck1: int, ck2: int, ck3: int,
		ruleB: bool, ruleR: bool, ruleC: bool, ruleN8: bool, pairT: bool, rowsSel, colsSel) -> bool:
	if resv[ci] != 0 or hz[ci] != 0 or ci == stairI: return false   # free(c)
	var x: int = CX[ci]
	var y: int = CY[ci]
	if hasCK and x >= ck0 and x <= ck1 and y >= ck2 and y <= ck3: return false   # nearChunk(c)
	if ruleB and not (x < 2 or y < 2 or x >= W - 2 or y >= H - 2): return false
	if ruleR and not rowsSel.has(y): return false
	if ruleC and not colsSel.has(x): return false
	if ruleN8:
		for j in NB8[ci]:
			if hz[j] == 2: return false
	if pairT:
		for j in NB4O[ci]:
			if hz[j] == 2: return false
	return true

# tryGen 의 안쪽 함수들(JS free, freeM, placeMines). 칸 번호 i 로 불러요
# 생성 중인 새 판이라 haz 는 null 이거나 이름 글자, stair 는 참거짓이에요
func _c1_free(cells: Array, resv: PackedByteArray, i: int) -> bool:   # JS free(c)
	if resv[i] != 0: return false
	var c = cells[i]
	return not c.stair and not c.haz

func _c1_nbHas(cells: Array, nb: PackedInt32Array, haz: String) -> bool:   # 이웃 가운데 haz 가 있는가
	for j in nb:
		if cells[j].haz == haz: return true
	return false

func _c1_freeM(cells: Array, resv: PackedByteArray, i: int, bandR: bool) -> bool:
	return _c1_free(cells, resv, i) and not (bandR and _c1_nbHas(cells, NB8[i], "treasure"))

func _c1_placeMines(f, cells: Array, resv: PackedByteArray, rng: Callable, m, pairM: bool, bandR: bool) -> bool:
	if pairM:
		var placed := 0
		var guard := 0
		while placed < m:
			var g0 := guard
			guard += 1
			if not (g0 < 400): break
			var a = pick(cells, rng)
			var dir = pick(ORTH, rng)
			var b = cellAt(f, a.x + dir[0], a.y + dir[1])
			if b == null or not _c1_freeM(cells, resv, a.y * W + a.x, bandR) or not _c1_freeM(cells, resv, b.y * W + b.x, bandR): continue
			# 둘 다 다른 지뢰와 상하좌우로 닿지 않아야 정확히 '둘씩'
			var touch: bool = _c1_nbHas(cells, NB4O[a.y * W + a.x], "mine") or _c1_nbHas(cells, NB4O[b.y * W + b.x], "mine")
			if touch: continue
			a.haz = "mine"
			b.haz = "mine"
			placed += 2
		if placed < m: return false
	else:
		var fr := []
		for i in N:   # JS cells.filter(freeM)
			if resv[i] != 0: continue
			var c = cells[i]
			if c.stair or c.haz: continue
			if bandR and _c1_nbHas(cells, NB8[i], "treasure"): continue
			fr.append(c)
		shuffle(fr, rng)
		if bandR and fr.size() < m: return false
		var q := 0
		while q < m and q < fr.size():
			fr[q].haz = "mine"
			q += 1
	return true

func checkFloor(f) -> bool:
	var cap = CONFIG.numberCap + (1 if J.t(f.get("chunk")) else 0)
	var cells: Array = f.cells
	for i in N:   # 빠르게: numAt 을 칸 번호로(haz 는 null 이나 글자)
		if not cells[i].haz and _c1_numI(cells, i) > cap: return false
	var s = cellAt(f, f.stair.x, f.stair.y)
	if neighbors(f, s.x, s.y).filter(func(n): return not J.t(n.haz)).size() < 3: return false
	if startChainSize(f) < CONFIG.startChainMin: return false
	if not safePath(f, f.sx, f.sy, s.x, s.y): return false
	if not checkRule(f): return false
	return true

# 광맥 규칙 준수 검사(큰 덩이 칸은 규칙에서 뺀다). 쌍둥이 지뢰 변덕(f.twin)도 함께 본다
func checkRule(f, ruleOverride = null) -> bool:
	var rule = J.or2(ruleOverride, f.rule)
	var T = f.cells.filter(func(c): return c.haz == "treasure")
	var M = f.cells.filter(func(c): return c.haz == "mine")
	var twinF: bool = J.t(f.get("twin"))
	if rule == "pair" or (twinF and J.t(CONFIG.twinBoth)):
		for i in T.size():
			if orthN(f, T[i].x, T[i].y).filter(func(n): return n.haz == "treasure").size() != 1: return false
	if rule == "lonely":
		for i in T.size():
			if neighbors(f, T[i].x, T[i].y).any(func(n): return n.haz == "treasure"): return false
	if rule == "border":
		for i in T.size():
			if not isBorder(T[i].x, T[i].y): return false
	if rule == "rows":
		var rs := {}
		for c in T: rs[c.y] = 1
		var ks = rs.keys()
		if ks.size() > 3: return false
		if ks.any(func(a): return rs.has(a + 1)): return false
	if rule == "minepair" or twinF:
		for i in M.size():
			if orthN(f, M[i].x, M[i].y).filter(func(n): return n.haz == "mine").size() != 1: return false
	if rule == "cols":   # 세 줄 이하, 좌우로 이웃하지 않음, 줄마다 2개 이상
		var cs := {}
		for c in T: cs[c.x] = J.or2(cs.get(c.x), 0) + 1
		var ck = cs.keys()
		if ck.size() > 3 or ck.any(func(a): return cs.has(a + 1) or cs[a] < 2): return false
	if rule == "diag":   # 대각선에 정확히 하나, 위·아래·왼쪽·오른쪽에는 없음
		for i in T.size():
			if orthN(f, T[i].x, T[i].y).any(func(n): return n.haz == "treasure"): return false
			if diagN(f, T[i].x, T[i].y).filter(func(n): return n.haz == "treasure").size() != 1: return false
	if rule == "trio":   # 위·아래·왼쪽·오른쪽으로 이어진 셋씩, 묶음끼리는 주변 8칸으로도 닿지 않음
		var gseen := {}
		for i in T.size():
			if gseen.has(idx(T[i])): continue
			var comp := [T[i]]
			var gq := [T[i]]
			gseen[idx(T[i])] = 1
			while not gq.is_empty():
				var gp = gq.pop_back()
				for n in neighbors(f, gp.x, gp.y):
					if n.haz == "treasure" and not gseen.has(idx(n)):
						gseen[idx(n)] = 1
						comp.append(n)
						gq.append(n)
			if comp.size() != 3: return false   # 8칸으로 이어진 덩어리가 곧 한 무리
			var oc = comp.filter(func(a): return comp.any(func(b): return abs(a.x - b.x) + abs(a.y - b.y) == 1))
			var mid = comp.filter(func(a): return comp.filter(func(b): return abs(a.x - b.x) + abs(a.y - b.y) == 1).size() == 2)
			if oc.size() != 3 or mid.size() != 1: return false   # 셋이 한 줄로 이어짐(가운데 칸 하나)
	if rule == "band":
		for i in T.size():
			if neighbors(f, T[i].x, T[i].y).any(func(n): return n.haz == "mine"): return false
	if J.t(f.get("chunk")):   # 덩이 주변에는 보통 보물이 없다
		for i in T.size():
			var c = T[i]
			var C = f.chunk
			if c.x >= C.x - 1 and c.x <= C.x + C.w and c.y >= C.y - 1 and c.y <= C.y + C.h: return false
	return true

# 빠르게: 칸 번호로 넓게 찾기(차례는 JS와 같아요)
func startChainSize(f) -> int:
	var cells: Array = f.cells
	var seen := PackedByteArray()
	seen.resize(N)
	seen.fill(0)
	var s0: int = int(f.sy) * W + int(f.sx)
	var q := PackedInt32Array([s0])
	var qi := 0
	seen[s0] = 1
	while qi < q.size():
		var ci: int = q[qi]
		qi += 1
		if _c1_numI(cells, ci) != 0: continue
		for j in NB8[ci]:
			var nb = cells[j]
			if seen[j] == 0 and not nb.haz and not nb.stair:
				seen[j] = 1
				q.append(j)
	return qi

func safePath(f, ax, ay, bx, by) -> bool:
	var cells: Array = f.cells
	var seen := PackedByteArray()
	seen.resize(N)
	seen.fill(0)
	var s0: int = int(ay) * W + int(ax)
	var q := PackedInt32Array([s0])
	var qi := 0
	seen[s0] = 1
	while qi < q.size():
		var ci: int = q[qi]
		qi += 1
		if CX[ci] == bx and CY[ci] == by: return true
		for j in NB8[ci]:
			if seen[j] == 0 and not cells[j].haz:
				seen[j] = 1
				q.append(j)
	return false

# 층에 남은 보물·지뢰 수(countsShown일 때 화면에 보이는 값). 큰 덩이는 따로 세요
func remaining(f):
	var t := 0
	var m := 0
	for c in f.cells:
		if J.t(c.removed): continue
		if c.haz == "treasure": t += 1
		elif c.haz == "mine": m += 1
	return {"t": t, "m": m}

# 남은 보물 수(눈금 광맥 표시용, 화면에 보이는 값)
func tallyRow(f, y) -> int:
	var n := 0
	for x in W:
		var c = f.cells[y * W + x]
		if c.haz == "treasure" and not J.t(c.removed): n += 1
	return n

# ---------- 추리(플레이어가 볼 수 있는 정보만 쓴다) ----------
# 반환: st[i] 0 모름 / 1 안전(위험 없음) / 2 위험(지뢰·보물·덩이), canT/canM: 보물·지뢰일 수 있는가
# tre = 위험이면서 지뢰일 수 없음, mine = 위험이면서 보물일 수 없음
# JS와 달리: Int8Array 대신 Array. 빠르게(godot/PORTING.md '속도'): 추리하는 동안 칸은 바뀌지 않으니
# 열림(op)·캔 보물(dugT)·캔 지뢰(dugM)·살아 있는 위험(live)을 먼저 배열로 만들고, 칸 대신 칸 번호로 돌아요.
# JS의 안쪽 함수(setSt, noT, noM, defT, defM, isDugT, isDugM)는 그 자리에 풀어 썼어요. 계산 순서는 JS 그대로예요
func deduce(f, opt = null):
	if not J.t(opt): opt = {}
	assert(N <= 192)   # 포함 관계 비교의 64비트 셋 세 개(판 15 x 11 = 165칸)
	var cells: Array = f.cells
	var st := J.fill(N, 0)
	var canT := J.fill(N, 0)
	var canM := J.fill(N, 0)
	var hasChunk: bool = J.t(f.get("chunk"))
	var chunkShown: bool = hasChunk and not J.t(f.chunk.get("done")) and J.t(feat("chunkShown"))   # 덩이 자리가 보이면 덩이 칸은 '덩이'로 알고, 나머지는 보통 층처럼 푼다
	var chunkFloor: bool = hasChunk and not J.t(f.chunk.get("done")) and not chunkShown
	var isC := J.fill(N, 0)
	var twin: bool = f.rule == "minepair" or J.t(f.get("twin"))
	var op := PackedByteArray()
	var dugT := PackedByteArray()
	var dugM := PackedByteArray()
	var live := PackedByteArray()
	op.resize(N); op.fill(0)
	dugT.resize(N); dugT.fill(0)
	dugM.resize(N); dugM.fill(0)
	live.resize(N); live.fill(0)
	var k0 := -1
	for c in cells:   # 칸의 값(haz, removed, probe, faded, fizzle)은 null·참거짓·글자·정수라 J.t 대신 그대로 참거짓으로 봐요
		k0 += 1
		var haz = c.haz
		var rem: bool = true if c.removed else false
		if haz and not rem: live[k0] = 1
		if c.cover == "open":
			op[k0] = 1
			if rem:
				if haz == "treasure": dugT[k0] = 1
				elif haz == "mine": dugM[k0] = 1
			continue
		canT[k0] = 1
		canM[k0] = 1
		var probe = c.get("probe")
		var faded = c.get("faded")
		if probe == "mine" or (faded != null and faded == 1):
			st[k0] = 2
			canT[k0] = 0
		elif faded != null and faded == 2:
			st[k0] = 2
			canM[k0] = 0
		elif probe == "safe": canM[k0] = 0
		if c.get("fizzle"): canM[k0] = 0
	var si := shownStair(f)   # 보이는 계단 칸은 빈 칸이에요(지뢰도 보물도 아님)
	if si >= 0:
		canT[si] = 0
		canM[si] = 0
		st[si] = 1
	if chunkShown:
		for i in N:
			if op[i] == 0 and J.t(cells[i].get("chunk")):
				isC[i] = 1
				st[i] = 2
				canT[i] = 0
				canM[i] = 0
	# 숫자 제약: consN[k] 숫자, consU[k] 그 둘레의 덮인 칸 번호
	var blur: bool = J.t(opt.get("blur"))
	var consN := PackedInt32Array()
	var consU := []
	for i in N:
		if op[i] == 0: continue
		var U := PackedInt32Array()
		var nn := 0
		for j in NB8[i]:
			if op[j] == 0: U.append(j)
			if live[j] != 0: nn += 1
		if U.size() > 0 and not (blur and nn >= 4):   # 뭉개진 숫자: 4 이상은 정확한 값을 모른다(봇용 어림)
			consN.append(nn)
			consU.append(U)
	# 빠르게: 덮인 칸(covI), 덮인 칸 + 캔 보물(relT), 덮인 칸 + 캔 지뢰(relM) 번호 목록. 칸 번호 차례 그대로라 'for i in N' 대신 돌아도 결과가 같아요
	var covI := PackedInt32Array()
	var relT := PackedInt32Array()
	var relM := PackedInt32Array()
	for i in N:
		if op[i] == 0:
			covI.append(i)
			relT.append(i)
			relM.append(i)
		else:
			if dugT[i] != 0: relT.append(i)
			if dugM[i] != 0: relM.append(i)
	var rule = f.rule
	var pairOn: bool = rule == "pair" or (J.t(f.get("twin")) and J.t(CONFIG.twinBoth))
	var needTP: bool = pairOn or rule == "lonely" or rule == "rows" or rule == "cols" or rule == "diag" or rule == "band"   # TP를 쓰는 광맥만 모아요
	var tallyK := PackedInt32Array()   # 눈금: 줄마다 남은 보물 수(추리하는 동안 바뀌지 않아요)
	if rule == "tally":
		for y in H: tallyK.append(tallyRow(f, y))
	var changed := true
	var guard := 0
	while changed:
		var g0 := guard
		guard += 1
		if not (g0 < 60): break
		changed = false
		# 숫자 기본 + 포함 관계
		# 빠르게: 모르는 칸이 없어진 제약은 다시 볼 일이 없어(st는 0으로 돌아가지 않아요) 다음 바퀴의 목록에서 빼요.
		# 포함 관계는 칸 번호 묶음을 64비트 셋(redM0~2)으로 비교해요(N <= 192)
		var keepN := PackedInt32Array()
		var keepU := []
		var redR := PackedInt32Array()
		var redU := []
		var redS := PackedInt32Array()
		var redM0 := PackedInt64Array()
		var redM1 := PackedInt64Array()
		var redM2 := PackedInt64Array()
		for ci in consN.size():
			var U: PackedInt32Array = consU[ci]
			var u := PackedInt32Array()
			var h := 0
			for q in U:
				var sq: int = st[q]
				if sq == 2: h += 1
				elif sq == 0: u.append(q)
			if u.is_empty(): continue
			keepN.append(consN[ci])
			keepU.append(U)
			var r: int = consN[ci] - h
			if r == u.size():
				for x in u:
					if st[x] == 0:
						st[x] = 2
						changed = true
			elif r == 0:
				for x in u:
					if st[x] == 0:
						st[x] = 1
						changed = true
			else:
				redR.append(r)
				redU.append(u)
				redS.append(u.size())
				var m0 := 0
				var m1 := 0
				var m2 := 0
				for q in u:
					if q < 64: m0 |= 1 << q
					elif q < 128: m1 |= 1 << (q - 64)
					else: m2 |= 1 << (q - 128)
				redM0.append(m0)
				redM1.append(m1)
				redM2.append(m2)
		consN = keepN
		consU = keepU
		if not changed:
			var R := redR.size()
			var ri := 0
			while ri < R and not changed:
				var As: int = redS[ri]
				var Ar: int = redR[ri]
				var a0: int = redM0[ri]
				var a1: int = redM1[ri]
				var a2: int = redM2[ri]
				for rj in R:
					if ri == rj: continue
					if As >= redS[rj]: continue
					if ((a0 & ~redM0[rj]) | (a1 & ~redM1[rj]) | (a2 & ~redM2[rj])) != 0: continue   # A가 B에 다 들지 않음
					var diff := PackedInt32Array()
					for x in redU[rj]:
						var inA: int = (a0 >> x) & 1 if x < 64 else ((a1 >> (x - 64)) & 1 if x < 128 else (a2 >> (x - 128)) & 1)
						if inA == 0: diff.append(x)
					var dr: int = redR[rj] - Ar
					if dr == diff.size():
						for x in diff:
							if st[x] == 0:
								st[x] = 2
								changed = true
					elif dr == 0:
						for x in diff:
							if st[x] == 0:
								st[x] = 1
								changed = true
				ri += 1
		# 광맥 규칙
		var TP := PackedInt32Array()   # 보물로 확인된 자리(캔 것 + 확정)
		if needTP:
			for i in relT:
				if dugT[i] != 0 or (op[i] == 0 and st[i] == 2 and canM[i] == 0 and isC[i] == 0 and not chunkFloor): TP.append(i)
		if rule == "border":
			for i in covI:
				if op[i] == 0 and not isBorder(CX[i], CY[i]) and canT[i] != 0:
					canT[i] = 0
					changed = true
		if rule == "lonely":
			for p in TP:
				for n in NB8[p]:
					if op[n] == 0 and canT[n] != 0:
						canT[n] = 0
						changed = true
		if rule == "rows":
			var rs := {}
			for p in TP: rs[CY[p]] = 1
			# 01 9.3 가로줄 (1): 보물이 나온 줄의 바로 위·아래 줄에는 보물이 없다
			for i in covI:
				var y: int = CY[i]
				if op[i] == 0 and not rs.has(y) and (rs.has(y - 1) or rs.has(y + 1)) and canT[i] != 0:
					canT[i] = 0
					changed = true
			if rs.size() >= 3:
				for i in covI:
					if op[i] == 0 and not rs.has(CY[i]) and canT[i] != 0:
						canT[i] = 0
						changed = true
		if rule == "cols":   # 01 9.3 세로줄: 가로줄을 돌린 꼴
			var cs := {}
			for p in TP: cs[CX[p]] = 1
			for i in covI:
				var x: int = CX[i]
				if op[i] == 0 and not cs.has(x) and (cs.has(x - 1) or cs.has(x + 1)) and canT[i] != 0:
					canT[i] = 0
					changed = true
			if cs.size() >= 3:
				for i in covI:
					if op[i] == 0 and not cs.has(CX[i]) and canT[i] != 0:
						canT[i] = 0
						changed = true
		if rule == "diag":   # 01 9.3 대각선: 짝은 대각선 네 칸 중 하나, 위·아래·왼쪽·오른쪽에는 보물이 없다
			for p in TP:
				for n in NB4O[p]:
					if op[n] == 0 and canT[n] != 0:
						canT[n] = 0
						changed = true
				var dn: PackedInt32Array = NB4D[p]
				var known := PackedInt32Array()
				for n in dn:
					if dugT[n] != 0 or (op[n] == 0 and st[n] == 2 and canM[n] == 0 and isC[n] == 0): known.append(n)
				if known.size() > 0:
					for n in dn:
						if op[n] == 0 and not known.has(n) and canT[n] != 0:
							canT[n] = 0
							changed = true
				else:
					var cand := PackedInt32Array()
					for n in dn:
						if op[n] == 0 and canT[n] != 0 and st[n] != 1: cand.append(n)
					if cand.size() == 1:
						var c0: int = cand[0]
						if st[c0] == 0:
							st[c0] = 2
							changed = true
						if canM[c0] != 0:
							canM[c0] = 0
							changed = true
			for i in covI:   # 짝이 될 대각선 칸이 하나도 없으면 보물이 아니다(JS anyMate를 풀어 썼어요)
				if op[i] != 0 or canT[i] == 0: continue
				var mate := false
				for n in NB4D[i]:
					if dugT[n] != 0:
						var hit := true
						for z in NB4D[n]:
							if z != i and (dugT[z] != 0 or (op[z] == 0 and st[z] == 2 and canM[z] == 0 and isC[z] == 0)):
								hit = false
								break
						if hit:
							mate = true
							break
					elif op[n] == 0 and canT[n] != 0 and st[n] != 1:
						mate = true
						break
				if not mate:
					canT[i] = 0
					changed = true
		if rule == "trio":
			if _c1_trioDeduce(f, op, dugT, st, canT, canM, isC, chunkFloor): changed = true
		if rule == "band":   # 01 9.3 금 띠: 보물 주변에는 지뢰가 없고, 지뢰 주변에는 보물이 없다
			for p in TP:
				for n in NB8[p]:
					if op[n] == 0 and canM[n] != 0:
						canM[n] = 0
						changed = true
			for i in relM:
				if dugM[i] != 0 or (op[i] == 0 and st[i] == 2 and canT[i] == 0 and isC[i] == 0 and not chunkFloor):
					for n in NB8[i]:
						if op[n] == 0 and canT[n] != 0:
							canT[n] = 0
							changed = true
		if rule == "tally":
			for y in H:
				var kk: int = tallyK[y]
				var posT := PackedInt32Array()
				var defTn := 0
				for x in W:
					var ii: int = y * W + x
					if op[ii] != 0: continue
					if canT[ii] != 0 and st[ii] != 1: posT.append(ii)
					if st[ii] == 2 and canM[ii] == 0 and isC[ii] == 0: defTn += 1
				if kk == 0:
					for q in posT:
						if canT[q] != 0:
							canT[q] = 0
							changed = true
				elif posT.size() == kk:
					for q in posT:
						if st[q] == 0:
							st[q] = 2
							changed = true
						if canM[q] != 0:
							canM[q] = 0
							changed = true
				elif defTn == kk:
					for q in posT:
						if not (st[q] == 2 and canM[q] == 0 and isC[q] == 0) and canT[q] != 0:
							canT[q] = 0
							changed = true
		if pairOn:
			for p in TP:
				var on: PackedInt32Array = NB4O[p]
				var known := PackedInt32Array()
				for n in on:
					if dugT[n] != 0 or (op[n] == 0 and st[n] == 2 and canM[n] == 0 and isC[n] == 0): known.append(n)
				if known.size() > 0:
					for n in on:
						if op[n] == 0 and not known.has(n) and canT[n] != 0:
							canT[n] = 0
							changed = true
				else:
					var cand := PackedInt32Array()
					for n in on:
						if op[n] == 0 and canT[n] != 0 and st[n] != 1: cand.append(n)
					if cand.size() == 1:
						var c0: int = cand[0]
						if st[c0] == 0:
							st[c0] = 2
							changed = true
						if canM[c0] != 0:
							canM[c0] = 0
							changed = true
			for i in covI:   # JS anyMate를 풀어 썼어요
				if op[i] != 0 or canT[i] == 0: continue
				var mate := false
				for n in NB4O[i]:
					if dugT[n] != 0:
						var hit := true
						for z in NB4O[n]:
							if z != i and (dugT[z] != 0 or (op[z] == 0 and st[z] == 2 and canM[z] == 0 and isC[z] == 0)):
								hit = false
								break
						if hit:
							mate = true
							break
					elif op[n] == 0 and canT[n] != 0 and st[n] != 1:
						mate = true
						break
				if not mate:
					canT[i] = 0
					changed = true
		if twin:
			var MP := PackedInt32Array()
			for i in relM:
				if dugM[i] != 0 or (op[i] == 0 and st[i] == 2 and canT[i] == 0 and isC[i] == 0 and not chunkFloor): MP.append(i)
			for p in MP:
				var on: PackedInt32Array = NB4O[p]
				var known := PackedInt32Array()
				for n in on:
					if dugM[n] != 0 or (op[n] == 0 and st[n] == 2 and canT[n] == 0 and isC[n] == 0 and not chunkFloor): known.append(n)
				if known.size() > 0:
					for n in on:
						if op[n] == 0 and not known.has(n) and canM[n] != 0:
							canM[n] = 0
							changed = true
				else:
					var cand := PackedInt32Array()
					for n in on:
						if op[n] == 0 and canM[n] != 0 and st[n] != 1: cand.append(n)
					if cand.size() == 1:
						var c0: int = cand[0]
						if st[c0] == 0:
							st[c0] = 2
							changed = true
						if canT[c0] != 0:
							canT[c0] = 0
							changed = true
			for i in covI:   # JS anyMate(지뢰 짝)를 풀어 썼어요
				if op[i] != 0 or canM[i] == 0: continue
				var mate := false
				for n in NB4O[i]:
					if dugM[n] != 0:
						var hit := true
						for z in NB4O[n]:
							if z != i and (dugM[z] != 0 or (op[z] == 0 and st[z] == 2 and canT[z] == 0 and isC[z] == 0)):
								hit = false
								break
						if hit:
							mate = true
							break
					elif op[n] == 0 and canM[n] != 0 and st[n] != 1:
						mate = true
						break
				if not mate:
					canM[i] = 0
					changed = true
		# 보물도 지뢰도 될 수 없으면 빈 칸(덩이 층은 덩이일 수 있어 쓰지 않는다)
		# JS는 두 번 돌지만 칸마다 따로라 한 번에 돌아요(열린 칸은 st 0, canT·canM 0 그대로라 덮인 칸만)
		for i in covI:
			if not chunkFloor and op[i] == 0 and st[i] == 0 and canT[i] == 0 and canM[i] == 0:
				st[i] = 1
				changed = true
			if st[i] == 1:
				canT[i] = 0
				canM[i] = 0
	var out := {"st": st, "canT": canT, "canM": canM, "safe": [], "haz": [], "tre": [], "mine": [], "stairCand": [], "chunk": [], "isC": isC}
	var oSafe: Array = out.safe
	var oHaz: Array = out.haz
	var oTre: Array = out.tre
	var oMine: Array = out.mine
	for i in covI:
		if isC[i] != 0:
			out.chunk.append(i)
			continue
		if st[i] == 1:
			if i != si or stairReach(f): oSafe.append(i)
		elif st[i] == 2:
			oHaz.append(i)
			if canM[i] == 0: oTre.append(i)
			elif canT[i] == 0: oMine.append(i)
	out.stairCand = stairCandidates(f, st, opt.get("sleepy"))
	return out

# 무리 광맥(01 9.3): 보물로 확인된 칸 주변에 놓일 수 있는 셋 묶음을 모두 세어 본다. 바뀐 것이 있으면 true
# JS와 달리: deduce 안의 trioDeduce 를 멤버 함수로. setSt, noT, noM 은 풀어 썼어요
func _c1_trioDeduce(f, op: PackedByteArray, dugT: PackedByteArray, st: Array, canT: Array, canM: Array, isC: Array, chunkFloor: bool) -> bool:
	var changed := false
	var known := PackedByteArray()
	known.resize(N)
	known.fill(0)
	for q in N:
		if dugT[q] != 0 or (op[q] == 0 and st[q] == 2 and canM[q] == 0 and isC[q] == 0 and not chunkFloor): known[q] = 1
	var done := PackedByteArray()
	done.resize(N)
	done.fill(0)
	for q in N:
		if known[q] == 0 or done[q] != 0: continue
		# 8칸으로 이어진 확인된 보물은 같은 무리
		var comp := [q]
		var stack := [q]
		done[q] = 1
		while not stack.is_empty():
			var p: int = stack.pop_back()
			for j in NB8[p]:
				if known[j] != 0 and done[j] == 0:
					done[j] = 1
					comp.append(j)
					stack.append(j)
		if comp.size() > 3: continue
		var c0: int = comp[0]
		var Gs := []
		for G in _c1_trioShapes(op, known, st, canT, CX[c0], CY[c0], false):
			if comp.all(func(j): return G.has(j)): Gs.append(G)
		if Gs.is_empty(): continue
		# 모든 묶음에 드는 칸은 보물, 어느 묶음에도 들지 않는 주변 칸은 보물이 아니다
		var cnt := {}
		var inAny := {}
		for G in Gs:
			for j in G:
				cnt[j] = J.or2(cnt.get(j), 0) + 1
				inAny[j] = 1
		var ckeys = cnt.keys()
		ckeys.sort()   # JS Object.keys: 정수 키는 오름차순
		for j in ckeys:
			if cnt[j] == Gs.size() and known[j] == 0:
				if st[j] == 0:
					st[j] = 2
					changed = true
				if canM[j] != 0:
					canM[j] = 0
					changed = true
		var halo := {}
		for G in Gs:
			for j in G:
				for n in NB8[j]: halo[n] = 1
		var hkeys = halo.keys()
		hkeys.sort()
		for j in hkeys:
			if not inAny.has(j) and op[j] == 0:
				# 이 무리가 어떤 묶음이 되든 닿는 칸이면 보물이 아니다
				var gx: int = CX[j]
				var gy: int = CY[j]
				var all_ := true
				for G in Gs:
					var any_ := false
					for g in G:
						if maxi(absi(CX[g] - gx), absi(CY[g] - gy)) == 1:
							any_ = true
							break
					if not any_:
						all_ = false
						break
				if all_ and canT[j] != 0:
					canT[j] = 0
					changed = true
	# 아직 모르는 칸: 그 칸을 품는 셋 묶음이 하나도 안 되면 보물이 아니다
	for q in N:
		if op[q] != 0 or canT[q] == 0 or known[q] != 0: continue
		if not _c1_trioAny(op, known, st, canT, CX[q], CY[q]):
			canT[q] = 0
			changed = true
	return changed

# 빠르게: JS trioShapes(cx, cy, true).length > 0 을 배열을 만들지 않고(묶음 세 칸은 지역 변수로)
func _c1_trioAny(op: PackedByteArray, known: PackedByteArray, st: Array, canT: Array, cx: int, cy: int) -> bool:
	for s in TROMINO.size():
		var T: Array = TROMINO[s]
		for k in 3:
			var ox: int = cx - T[k][0]
			var oy: int = cy - T[k][1]
			var g0 := -1
			var g1 := -1
			var g2 := -1
			var ok := true
			for e in 3:
				var gx: int = ox + T[e][0]
				var gy: int = oy + T[e][1]
				if not (gx >= 0 and gy >= 0 and gx < W and gy < H):
					ok = false
					break
				var gj: int = gy * W + gx
				if known[gj] == 0 and not (op[gj] == 0 and canT[gj] != 0 and st[gj] != 1):   # JS trioMaybe
					ok = false
					break
				if e == 0: g0 = gj
				elif e == 1: g1 = gj
				else: g2 = gj
			if not ok: continue
			for gj in [g0, g1, g2]:
				for hj in NB8[gj]:
					if known[hj] != 0 and hj != g0 and hj != g1 and hj != g2:
						ok = false
						break
				if not ok: break
			if ok: return true
	return false

# (cx, cy)를 품는 셋 묶음 가운데 지금 정보와 어긋나지 않는 것(one이면 하나만 찾고 멈춤). 묶음은 칸 번호 배열
func _c1_trioShapes(op: PackedByteArray, known: PackedByteArray, st: Array, canT: Array, cx: int, cy: int, one: bool) -> Array:
	var out := []
	for s in TROMINO.size():
		var T: Array = TROMINO[s]
		for k in 3:
			var ox: int = cx - T[k][0]
			var oy: int = cy - T[k][1]
			var G := []
			var ok := true
			var e := 0
			while e < 3 and ok:
				var gx: int = ox + T[e][0]
				var gy: int = oy + T[e][1]
				if not (gx >= 0 and gy >= 0 and gx < W and gy < H): ok = false
				else:
					var gj: int = gy * W + gx
					if known[gj] == 0 and not (op[gj] == 0 and canT[gj] != 0 and st[gj] != 1): ok = false   # JS trioMaybe
					else: G.append(gj)
				e += 1
			if not ok: continue
			e = 0
			while e < 3 and ok:
				for hj in NB8[G[e]]:
					if known[hj] != 0 and not G.has(hj):
						ok = false
						break
				e += 1
			if ok:
				out.append(G)
				if one: return out
	return out

# 처음부터 보이는 계단(stairShown): 아직 안 연 계단 칸 번호, 없으면 -1. 첫 판 지하 3층의 막힌 계단은 보이지 않아요
func shownStair(f) -> int:
	if not J.t(CONFIG.get("stairShown")) or not J.t(f.get("stair")) or J.t(f.stair.get("blocked")): return -1
	var c = cellAt(f, f.stair.x, f.stair.y)
	return idx(c) if c != null and c.cover != "open" else -1

func stairReach(f) -> bool:
	return neighbors(f, f.stair.x, f.stair.y).any(func(n): return n.cover == "open")

# 밑줄 숫자로 계단 후보 좁히기(묻힌 계단이면 밑줄이 없다)
func stairCandidates(f, st, sleepy = null) -> Array:
	if not J.t(f.get("stair")) or J.t(f.stair.get("found")): return []
	if J.t(CONFIG.get("stairShown")):
		var si := shownStair(f)
		return [si] if si >= 0 and stairReach(f) else []
	var s = f.stair
	var hinted := []
	if not J.t(sleepy):
		for i in N:
			var c = f.cells[i]
			if c.cover == "open" and cheb(c.x, c.y, s.x, s.y) == 1: hinted.append(c)
	if hinted.is_empty(): return []
	var cands := []
	for q in neighbors(f, hinted[0].x, hinted[0].y):
		if q.cover == "open" or (st != null and st[idx(q)] == 2): continue
		if not hinted.all(func(h): return cheb(h.x, h.y, q.x, q.y) == 1): continue
		if neighbors(f, q.x, q.y).any(func(n): return n.cover == "open" and cheb(n.x, n.y, s.x, s.y) != 1): continue
		cands.append(idx(q))
	return cands

# 생성 직후 검사: 숫자·규칙·밑줄만으로(찍기, 발파, 두드려 보기 없이) 계단까지 갈 수 있는가
func isSolvable(f0) -> bool:
	var f = cloneFloor(f0)
	simOpen(f, cellAt(f, f.sx, f.sy))
	for it in 200:
		if cellAt(f, f.stair.x, f.stair.y).cover == "open": return true
		var D = deduce(f)
		var prog := false
		for i in D.safe:
			if f.cells[i].cover != "open":
				simOpen(f, f.cells[i])
				prog = true
		if not prog:
			for i in D.tre:
				var c = f.cells[i]
				if c.cover != "open":
					c.cover = "open"
					c.removed = true
					simChainAround(f, c)
					prog = true
		if not prog and D.stairCand.size() == 1:
			simOpen(f, f.cells[D.stairCand[0]])
			prog = true
		if not prog: return false
	return false

# 쓸모 검사용: 안전한 칸을 다 열고, 규칙으로 정체가 밝혀진 칸을 캐거나 없애기를 되풀이했을 때 '보물로 확정'된 칸 수.
# 규칙이 첫 보물을 캐야 열리는 층은 경계의 보물 하나를 먼저 캔 것으로 친다(그 칸은 세지 않는다)
func usefulCount(f0) -> int:
	var g = cloneFloor(f0)
	var n := 0
	var nm := 0
	var openers := 0
	var maxOpen := 3 if (g.rule == "pair" or g.rule == "diag" or g.rule == "trio") else (2 if g.rule == "lonely" else 1)
	simOpen(g, cellAt(g, g.sx, g.sy))
	for it in 200:
		var D = deduce(g)
		var prog := false
		for i in D.safe:
			var c = g.cells[i]
			if c.cover != "open":
				simOpen(g, c)
				prog = true
		if prog: continue
		for i in D.tre:
			var c = g.cells[i]
			if c.cover != "open" and c.haz == "treasure":
				n += 1
				c.cover = "open"
				c.removed = true
				simChainAround(g, c)
				prog = true
		for i in D.mine:
			var c = g.cells[i]
			if c.cover != "open" and c.haz == "mine":
				nm += 1
				c.cover = "open"
				c.removed = true
				simChainAround(g, c)
				prog = true
		if prog: continue
		if openers < maxOpen and ["pair", "lonely", "rows", "cols", "diag", "trio", "band"].has(g.rule):
			var t = null
			for c in g.cells:
				if c.cover != "open" and c.haz == "treasure" and neighbors(g, c.x, c.y).any(func(z): return z.cover == "open"):
					t = c
					break
			if t != null:
				openers += 1
				t.cover = "open"
				t.removed = true
				simChainAround(g, t)
				continue
		break
	return nm if J.indexOf(CONFIG.usefulMineRules, g.rule) >= 0 else n   # R35: 외톨이·가로줄·테두리는 지뢰로 확정되는 칸 수

func cloneFloor(f):
	var g = f.duplicate()
	g["cells"] = f.cells.map(func(c): return c.duplicate())
	g["stair"] = f.stair.duplicate() if J.t(f.get("stair")) else null
	g["chunk"] = f.chunk.duplicate() if J.t(f.get("chunk")) else null
	return g

func simOpen(f, c) -> void:
	c.cover = "open"
	if c.haz:
		c.removed = true
		simChainAround(f, c)
		return
	if _c1_numI(f.cells, c.y * W + c.x) == 0: simChain(f, c)

func simChainAround(f, c) -> void:
	var cells: Array = f.cells
	for j in NB8[c.y * W + c.x]:
		if cells[j].cover == "open" and _c1_numI(cells, j) == 0: simChain(f, cells[j])

# 빠르게: 칸 번호 줄(앞에서부터 꺼내는 차례는 JS q.shift() 그대로)
func simChain(f, src) -> void:
	var cells: Array = f.cells
	var q := PackedInt32Array([src.y * W + src.x])
	var qi := 0
	while qi < q.size():
		var ci: int = q[qi]
		qi += 1
		if _c1_numI(cells, ci) != 0: continue
		for j in NB8[ci]:
			var n = cells[j]
			if n.cover != "open" and not (n.haz and not n.removed) and not n.stair:
				n.cover = "open"
				q.append(j)

# ======== 21_c2_run_day.gd ========
# ---------- 판 / 하루 ---------- (core.js 1975~2596: newRun ~ endAct)

# 첫 판 Day 2·3의 정해진 층 시험(JS var TUT_TEST). _initC2 에서 채워요
var TUT_TEST := {}
# 보물 획득 기록(JS var lastGain)
var lastGain = null

func _initC2() -> void:
	# JS와 달리: 객체 안의 함수 셋을 멤버 함수로 빼고 Callable 로 담아요
	TUT_TEST = {"2-1": _tutTest_2_1, "2-2": _tutTest_2_2, "3-3": _tutTest_3_3}

func newRun(seed = null, opts = null):
	if not J.t(opts): opts = {}
	seed = J.u32(Time.get_ticks_msec() & 0x7fffffff) if seed == null else J.u32(seed)
	var run := {
		"seed": seed, "day": 1, "cash": 0, "paid": 0, "stamps": 0, "tutorial": J.t(opts.get("tutorial")), "record": J.t(opts.get("record")),
		"char": "miner" if J.t(opts.get("tutorial")) else J.or2(CHAR_IDS_OK(opts.get("char")), "miner"),
		"grade": J.num(max(1, min(CONFIG.gradeNames.size(), J.or2(opts.get("grade"), 1)))), "daily": J.or2(opts.get("daily"), null), "preset": CONFIG.preset,
		"poolStage": opts.poolStage if opts.get("poolStage") != null else null,   # 도구 풀 단계(R157). 없으면 모두
		"owned": [], "paidFor": {}, "cons": [], "consumables": [], "toolState": {}, "toolRun": {}, "phase": "deed" if J.t(opts.get("tutorial")) else "deed", "d": null, "room": null,
		"shop": null, "settle": null, "payment": null, "final": null, "gang": null, "orders": [], "order": null,
		"log": [], "logSeq": 0, "fx": [], "history": [], "eventCounts": {},
		"stats": {"deepest": 0, "treasures": 0, "collapses": 0, "mines": 0, "chainMax": 0, "earned": 0, "blasts": 0, "chords": 0, "boxes": 0, "sold": 0, "fused": 0},
		"boxOffer": null, "boxed": {}, "keeps": [], "loanUsed": false, "loan": null,
		"mutationPlan": {},
	}
	# 등급이 오르면 납부액에 배수(01 14.2). 판마다 납부 표를 따로 들고 있어요
	var gm = gradeMulOf(run) * (J.or2(CONFIG.firstRunDiscount, 1) if run.tutorial else 1)
	var pays_ := []
	for p in CONFIG.payments:
		pays_.append({"day": p.day, "name": p.name, "amount": p.amount if J.eq(gm, 1) else J.round_(p.amount * gm / 10.0) * 10})
	run.payments = pays_
	# 변덕은 판 시작에 정하고 앞 납부 때 알린다
	var pool = shuffle(MUTATION_IDS.filter(func(m): return not (J.t(CONFIG.stairShown) and m == "sleepy")), J.rngFrom(J.hashSeed([seed, 0x4d555441])))
	if run.tutorial: pool = J.concat([TUTORIAL_MUT8], [pool.filter(func(m): return m != TUTORIAL_MUT8)])
	if J.t(feat("mutations")):
		run.mutationPlan[J.k(8)] = [J.g(pool, 0)]
		run.mutationPlan[J.k(15)] = [J.g(pool, 1), J.g(pool, 2)]
	planRun(run)
	# 중개소 선물(R43): 일반 도구 셋. 첫 판은 고정
	var kit = J.rngFrom(J.hashSeed([seed, 0x4b4954]))
	if not J.t(feat("startGift")): run.giftOpts = []
	elif run.tutorial: run.giftOpts = CONFIG.gift.tutorial.duplicate()
	else:
		run.giftOpts = shuffle(toolPool(run).filter(func(t): return t.kind == "passive" and t.rarity == CONFIG.gift.rarity).map(func(t): return t.id), kit).slice(0, CONFIG.gift.n)
	run.giftDone = false; run.taught = {}
	prepareDay(run)
	return run

func paymentFor(day, run = null):
	var P = pays(run)
	for i in P.size():
		if J.eq(P[i].day, day): return P[i]
	return null

func nextPayment(run):
	var P = pays(run)
	for i in P.size():
		if P[i].day >= run.day and i >= run.stamps: return P[i]
	return null

func paymentIndex(p, run = null):
	return J.indexOf(pays(run), p) + 1

# 게시판 시세 한 줄(02 6.1). 도장마다 값이 오르거나 층이 깊어져요
func rateText(run):
	var S = CONFIG.stages
	var st = mini(run.stamps, S.size() - 1)
	var cur = S[st]
	var last = st >= pays(run).size() - 1
	var nx = S[st + 1] if (not last and st + 1 < S.size()) else null
	var vm = cur.valueMul
	var base = "도장 " + J.str_(st) + "개: 캔 값 ×" + J.str_(vm) + " · 금 알갱이 " + J.str_(floori(CONFIG.treasureValue["1"] * vm)) + " · 청록 보석 " + J.str_(floori(CONFIG.treasureValue["2"] * vm)) + " · 금잔 " + J.str_(floori(CONFIG.treasureValue["3"] * vm))
	if nx == null: return base + ". 장마까지 이 값입니다"
	if not J.eq(nx.valueMul, vm): return base + ". 도장 " + J.str_(st + 1) + "개면 ×" + J.str_(nx.valueMul) + "입니다"
	if nx.rowShift > cur.rowShift: return base + ". 도장 " + J.str_(st + 1) + "개면 갱이 한 층 깊어집니다"
	return base

func stageChangeText(run):   # 도장이 막 찍힌 뒤 무엇이 바뀌는지
	var S = CONFIG.stages
	var a = S[mini(run.stamps - 1, S.size() - 1)]
	var b = S[mini(run.stamps, S.size() - 1)]
	var out := []
	if not J.eq(b.valueMul, a.valueMul): out.append(J.replace1(TEXT.stageChange.mul, "{mul}", b.valueMul))
	if b.rowShift > a.rowShift: out.append(TEXT.stageChange.deep)
	return J.join(out, " · ") if out.size() else TEXT.stageChange.same

# 목표 표시(R16)
func goalInfo(run):
	var p = nextPayment(run)
	if p == null: return null
	var have = run.cash + (run.d.pocket if (run.d != null and (run.phase == "mine" or run.phase == "room")) else 0)
	return {"name": p.name, "amount": p.amount, "day": p.day, "left": max(0, p.amount - have), "have": have, "daysLeft": p.day - run.day}

# 광맥 하나 뽑기: 맨땅은 다른 규칙의 절반 확률(01 8.2)
func drawRules(pool, rng, n):
	var left: Array = pool.duplicate()
	var out := []
	while out.size() < n and left.size():
		var k = weightedIdx(rng, left.map(func(r): return 0.5 if r == "plain" else 1))
		out.append(left[k]); left.remove_at(k)
	return out

func rulePoolFor(run, depth, twin):
	var pool = ["plain", "pair", "lonely", "border", "tally", "cols", "diag", "trio", "band"] if depth <= 2 else RULE_IDS.duplicate()
	var PL = poolList(run)
	if PL != null:   # 등급별 광맥 풀(01 14.2)
		var inPool = pool.filter(func(r): return J.has(PL, r))
		pool = inPool if inPool.size() else PL.duplicate()
	if J.t(twin):   # 쌍둥이 지뢰 날
		var nt = pool.filter(func(r): return r != "minepair" and not (J.t(CONFIG.twinBoth) and r == "lonely"))
		pool = nt if nt.size() else ["plain"]
	return pool

# 판 계획(01 10.6 PLAN, 11.2·11.3): 15일 치 갱 상태, 주문 두 장, 첫 층 광맥을 판을 시작할 때 정한다
func planRun(run):
	var rng = J.rngFrom(J.hashSeed([run.seed, 0x504c414e]))
	var days = CONFIG.days
	var normal = GANG.filter(func(g): return not J.t(g.get("good")))
	var gangs := []
	var count := {}
	for day in range(1, days + 1):
		var gid = null
		if not J.t(feat("gang")): gid = null                                               # v22: 갱 상태 없음
		elif run.tutorial and day == 1: gid = null                                         # 첫 판 Day 1은 게시판이 없다
		elif run.tutorial and J.t(TUTORIAL.gang.get(J.k(day))): gid = TUTORIAL.gang[J.k(day)]
		else:
			var prev = J.g(gangs, gangs.size() - 1)
			var pool = normal.filter(func(g): return not J.eq(g.id, prev) and J.or2(count.get(g.id), 0) < 2 and not (run.tutorial and day <= 3 and g.id == "toss"))   # 이틀 연속 없음, 한 판 두 번까지
			gid = pick(pool, rng).id
		if J.t(gid): count[gid] = J.or2(count.get(gid), 0) + 1
		gangs.append(gid)
	# 쌍둥이 지뢰: 한 계약에 한 번, 납부일이 아닌 날(첫 판은 Day 4 이후)
	var cand := []
	for day in range(1, days + 1):
		if J.t(feat("gang")) and paymentFor(day, run) == null and not (run.tutorial and day < 4) and J.t(gangs[day - 1]): cand.append(day)
	if cand.size(): gangs[pick(cand, rng) - 1] = "twin"
	var orders := []
	var first := []
	for day in range(1, days + 1):
		if run.tutorial and day == 1:
			orders.append([]); first.append("plain"); continue
		var a = pick(ORDERS, rng)
		var b = pick(ORDERS.filter(func(o): return not J.eq(o.group, a.group)), rng)   # 서로 다른 묶음
		orders.append([a.id, b.id] if J.t(feat("orders")) else [])
		var twinD = gangs[day - 1] == "twin"
		var fr = null
		if run.tutorial and J.t(TUTORIAL.firstRule.get(J.k(day))): fr = TUTORIAL.firstRule[J.k(day)]
		else:
			fr = drawRules(rulePoolFor(run, 2 if gangs[day - 1] == "toss" else 1, twinD), rng, 1)[0]
		var tutFr = run.tutorial and J.t(TUTORIAL.firstRule.get(J.k(day)))
		first.append("plain" if ((day == 1 and not run.tutorial) or (not J.t(CONFIG.firstFloorRule) and not tutFr)) else fr)   # Day 1의 지하 1층은 맨땅(01 8.2)
	run.plan = {"gang": gangs, "orders": orders, "firstRule": first}

# 아침 게시판 준비(첫 판 Day 1은 권리증만)
func prepareDay(run):
	if not J.t(run.get("plan")): planRun(run)
	var P = run.plan
	var i = run.day - 1
	run.gang = GANG_BY_ID.get(J.g(P.gang, i)) if J.t(J.g(P.gang, i)) else null
	run.orders = J.or2(J.g(P.orders, i), []).map(func(id): return ORDER_BY_ID.get(id))
	run.firstRule = J.or2(J.g(P.firstRule, i), "plain")
	run.order = null
	run.phase = "deed" if run.day == 1 else "board"

func toGift(run):
	if run.phase == "deed" and not J.t(run.get("giftDone")) and run.get("giftOpts") != null and run.giftOpts.size():
		run.phase = "gift"; return true
	return false

# 선물 고르기: 판 시작 중개소 선물(v2.1) 또는 도장 선물(v22, i = -1이면 도구 대신 금고 돈)
func chooseGift(run, i):
	if (run.phase != "gift" and run.phase != "deed") or J.t(run.get("giftDone")): return {"ok": false}
	var cashTaken = 0
	var id = null
	if J.eq(i, -1) and J.t(run.get("giftCash")):
		cashTaken = run.giftCash; run.cash += cashTaken
	else:
		id = J.g(run.giftOpts, i)
		if not J.t(id): return {"ok": false}
		if slotsUsed(run) >= slotsOf(run): return {"ok": false, "full": true}
		addTool(run, id, 0)
	run.giftDone = true
	if run.get("giftNext") == "shop":
		run.giftNext = null; run.giftCash = 0; openShop(run)
	else: run.phase = "board" if run.orders.size() else "ready"
	return {"ok": true, "id": id, "cash": cashTaken}

# 도장 선물 후보 셋: 도장 수가 늘수록 고급·희귀가 잘 나와요. 첫 판 첫 도장은 고정
func rewardOpts(run):
	var R = CONFIG.stampReward
	var k = maxi(0, mini(R.rarity.size() - 1, run.stamps - 1))
	var rng = J.rngFrom(J.hashSeed([run.seed, run.day, 0x5245]))
	if run.tutorial and run.stamps == 1: return CONFIG.gift.tutorial.filter(func(id): return not owns(run, id))
	var avail = toolPool(run).filter(func(t): return t.kind == "passive" and not owns(run, t.id))
	var out := []
	var W_ := {"일반": R.rarity[k][0], "고급": R.rarity[k][1], "희귀": R.rarity[k][2]}   # JS 이름 W(멤버 W와 겹쳐 W_)
	while out.size() < R.n + keepSum(run, "giftPlus") and avail.size():
		var j = weightedIdx(rng, avail.map(func(t): return J.or2(W_.get(t.rarity), 1)))
		out.append(avail[j].id); avail.remove_at(j)
	return out

func chooseOrder(run, i):
	if run.phase != "board" and run.phase != "deed" and run.phase != "ready": return {"ok": false}
	var o = J.g(run.orders, i)
	run.order = {"id": o.id, "prog": 0, "done": false, "failed": false} if J.t(o) else null
	return {"ok": true}

func startDay(run):
	if run.phase != "board" and run.phase != "deed" and run.phase != "ready" and run.phase != "gift": return {"ok": false}
	if run.orders.size() and not J.t(run.order): chooseOrder(run, 0)
	var cm = CONFIG.candleMax + J.or2(gradePen(run).get("candle"), 0) + (10 if J.t(gang(run, "shallow")) else 0) - (10 if J.t(gang(run, "rough")) else 0) + J.or2(charOf(run).get("candleDelta"), 0) + keepSum(run, "candle") + consHoard(run, "candle") + (2 * J.or2(J.g(J.or2(J.g(J.or2(run.get("toolRun"), {}), "deepmap"), {}), "n"), 0) if J.t(owns(run, "deepmap")) else 0)
	var hm = max(1, CONFIG.hpMax + keepSum(run, "hp") + J.or2(gradePen(run).get("hp"), 0) + consHoard(run, "hp"))
	var pay = paymentFor(run.day, run)
	var chunkSrc = null
	if J.t(pay):
		chunkSrc = CONFIG.chunks.get(J.k(run.day))
		if not J.t(chunkSrc): chunkSrc = CONFIG.chunks.get(J.k(CONFIG.days)) if J.t(run.get("endless")) else null   # 끝없는 도장 날은 마지막 도장 날 덩이
	var chunkSpec = chunkSrc.duplicate() if J.t(chunkSrc) else null
	if chunkSpec != null: chunkSpec.value = J.round_(chunkSpec.value * gradeMulOf(run))   # 등급 배수는 큰 덩이 값에도(01 14.2)
	run.d = {
		"candle": cm, "candleMax": cm, "hp": hm, "hpMax": hm,
		"probes": 4 if J.t(gang(run, "thin")) else CONFIG.probesPerDay, "probesMax": 0,
		"floor": null, "floorIdx": 0, "px": CONFIG.START.x, "py": CONFIG.START.y, "face": {"dx": 0, "dy": 1},
		"pocket": 0, "pocketLines": {"treasure": 0, "treasureN": 0, "gravel": 0, "chunk": 0, "order": 0, "refine": 0, "sold": 0, "drip": 0},
		"streak": (1 if J.t(gang(run, "moon")) else 0) + keepSum(run, "streakStart"), "embersOn": false, "embers": 0, "endReason": null, "lowWarned": false,
		"forkCount": 0, "roomForks": {}, "mutations": J.or2(run.mutationPlan.get(J.k(run.day)), []).duplicate(),
		"chunkSpec": chunkSpec, "chunkDone": false, "chunkSeen": false,
		"embersGiven": false, "xOk": 0, "xBad": 0,
		"stats": {"dugT": 0, "breaks": 0, "hazDigs": 0, "safeDigs": 0, "treasures": 0, "mines": 0, "firstTreasureHit": 0, "hits": 0, "blasts": 0, "probes": 0,
			"maxStreak": 0, "blastMines": 0, "chainMax": 0, "depth": 0, "emberT": 0, "oT": 0, "gems": 0, "bigNumT": 0, "floorT": 0, "noProbeT": 0},
		"floorsVisited": [], "lastLeftChunk": false,
		# 기록 장치(run.record일 때만 센다)
		"rec": {"safe": 0, "knownT": 0, "knownM": 0, "bet": 0, "unknown": 0, "blastSure": 0, "blastBet": 0, "marks": 0, "probes": 0, "chords": 0},
	}
	if not J.t(feat("probeBase")): run.d.probes = 0   # v22: 두드려 보기는 청진 망치를 가졌을 때만
	if J.t(owns(run, "tapper")): run.d.probes += 2
	if J.t(mut(run, "noprobe")): run.d.probes = 0   # 마른 손
	run.d.probesMax = run.d.probes
	run.d.surveyMax = J.or2(charOf(run).get("surveyPerDay"), 0)   # 측량사: O 칸 청진 횟수
	run.d.survey = run.d.surveyMax
	# 갈림길 방: 하루 1~2번
	var rng = J.rngFrom(J.hashSeed([run.seed, run.day, 77]))
	if not (run.tutorial and run.day == 1) and J.t(feat("rooms")):
		var nRooms = 1 if rng.call() < CONFIG.roomsPerDay.one else 2
		var slots = shuffle([3, 4] if (run.tutorial and run.day <= 3) else [1, 2, 3, 4], rng).slice(0, nRooms)   # 첫 판 Day 2·3의 정해진 층 갈림길에는 방을 붙이지 않는다
		var kinds = shuffle(["spring", "merchant"], rng)
		for k in slots.size(): run.d.roomForks[J.k(slots[k])] = kinds[k % 2]
	run.toolState = {}
	emit(run, "on_day_start", {"day": run.day})
	run.phase = "mine"
	var startDepth = stage(run).startDepth + (1 if J.t(gang(run, "toss")) else 0)
	enterFloor(run, startDepth, J.or2(run.get("firstRule"), "plain"), CONFIG.START.x, CONFIG.START.y)   # 오늘 첫 층 광맥
	return {"ok": true}

func floorSpec(run, depth, rule, sx, sy):
	var d = run.d
	var chunk = d.chunkSpec if (J.t(d.chunkSpec) and J.eq(d.chunkSpec.depth, depth) and not J.t(d.chunkDone)) else null
	return {"depth": depth, "rule": rule, "sx": sx, "sy": sy, "seed": J.hashSeed([run.seed, run.day, depth, J.indexOf(RULE_IDS, rule) + 1]),   # 시드 열쇠: 날, 깊이, 광맥
		"chunk": chunk, "twin": twinDay(run), "gangId": (run.gang.id if run.gang != null else run.gang), "rowShift": stage(run).rowShift,
		"extraM": (CONFIG.forkBonus.moreMines if d.get("pendingBonus") == "more" else 0) + endlessMines(run) + J.or2(gradePen(run).get("mines"), 0),
		"extraT": CONFIG.forkBonus.moreTreasures if d.get("pendingBonus") == "more" else 0}

# 갈림길 카드의 "보물 n개쯤 · 지뢰 n개쯤"(층 생성 값)
func floorEstimate(run, depth, rule, bonus = null):
	var row = densityRow(depth, stage(run).rowShift)
	var m = row.m
	var t = row.t
	if J.t(gang(run, "smell")): m += 2; t += 2
	if J.t(gang(run, "quiet")): m -= 2; t -= 1
	if bonus == "more": m += CONFIG.forkBonus.moreMines; t += CONFIG.forkBonus.moreTreasures
	m += endlessMines(run)
	var tune = CONFIG.ruleTune.get(rule) if J.t(CONFIG.get("ruleTune")) else null
	if J.t(tune):
		t += J.or2(tune.get("t"), 0); m += J.or2(tune.get("m"), 0)
	if rule == "pair" and J.t(J.mod(t, 2)): t += 1
	if (rule == "minepair" or J.t(twinDay(run))) and J.t(J.mod(m, 2)): m += 1
	if rule == "rows": t = max(6, t)
	t = veinCount(rule, t)
	var tw: Array = row.tiers.duplicate()
	var tot = 0
	for w in tw: tot += w
	tot = J.or2(tot, 1)
	# 다 캐면 어림 값: 보물 수 × 등급 평균 값 × 시세 × 캐릭터 · 갈림길 덤. 콤보, 큰 덩이, 유물은 빼요
	var up = minepairUp() if rule == "minepair" else 0
	var avg = 0
	for i in tw.size(): avg += J.div(tw[i], tot) * CONFIG.treasureValue[J.k(mini(3, i + 1 + up))]
	var vm = stage(run).valueMul * J.or2(charOf(run).get("valueMul"), 1) * (CONFIG.forkBonus.valueMul if bonus == "value" else 1)
	return {"t": t, "m": m, "tiers": tw.map(func(x): return J.round_(J.div(100 * x, tot))), "tierUp": rule == "minepair",   # 보물 등급 확률
		"v": J.round_(t * avg * vm / 10.0) * 10}

func enterFloor(run, depth, rule, sx, sy, bonus = null):
	var d = run.d
	var f
	d.pendingBonus = J.or2(bonus, null)
	var later = TUTORIAL.later.get(J.str_(run.day) + "-" + J.str_(depth)) if run.tutorial else null
	if run.tutorial and run.day == 1 and depth <= 3: f = tutorialFloor(run, depth, rule, sx, sy)
	elif J.t(later): f = tutorialLaterFloor(run, depth, rule, sx, sy, later)
	else: f = genFloor(floorSpec(run, depth, rule, sx, sy))
	d.pendingBonus = null
	f.bonus = J.or2(bonus, null)
	if bonus == "value": f.valueMul = CONFIG.forkBonus.valueMul
	if J.t(twinDay(run)): f.twin = true
	if J.t(f.get("chunk")) and J.t(mut(run, "nap")):   # 들뜬 지반: 덩이 층은 도착하자마자 흔들린다
		f.awake = true; self.log(run, TEXT.chunk.napArrive, "bad")
	d.floorIdx += 1
	d.floor = f; d.px = sx; d.py = sy
	d.floorsVisited.append({"depth": depth, "rule": rule, "value": 0})
	d.stats.floorT = 0
	placeBox(run, f, depth)
	placeFaded(run, f)
	var newDeep = depth > run.stats.deepest   # 그 판에서 가장 깊은 층에 처음 왔어요(옛 갱도 지도첩)
	if depth > run.stats.deepest: run.stats.deepest = depth
	if depth > d.stats.depth: d.stats.depth = depth
	emit(run, "on_floor_enter", {"depth": depth, "rule": rule, "newDeep": newDeep})
	orderEvent(run, "depth", {"depth": depth})
	# 시작 칸은 열린 채 시작하고 와르르(R17)
	beginAct(run, sx, sy)
	var c = cellAt(f, sx, sy)
	openRaw(run, c, 0)
	run.act.gravel += cellRes(c)
	if numAt(f, c) == 0: chainFrom(run, c)
	var lampR = keepSum(run, "lamp")   # 큰 등잔: 도착 자리 주변 안전한 칸까지 열려요
	if J.t(lampR):
		for ly in range(sy - lampR, sy + lampR + 1):
			for lx in range(sx - lampR, sx + lampR + 1):
				var lc = cellAt(f, lx, ly)
				if lc == null or not covered(lc) or liveHaz(lc) or J.t(lc.stair): continue
				openRaw(run, lc, cheb(lx, ly, sx, sy)); run.act.chainCount += 1; run.act.gravel += cellRes(lc)
				if numAt(f, lc) == 0: chainFrom(run, lc)
	endAct(run, {"floorStart": true})
	if J.t(f.get("chunk")): self.log(run, TEXT.chunkShownFloor if J.t(feat("chunkShown")) else TEXT.chunk.floor)
	# 갈림길 덤(R42)
	if bonus == "candle":
		addCandle(run, CONFIG.forkBonus.candle); self.log(run, "덤: 촛불 +" + J.str_(CONFIG.forkBonus.candle) + ".", "good")
	if bonus == "streak":
		streakUp(run, CONFIG.forkBonus.streak); self.log(run, "덤: 콤보가 " + J.str_(CONFIG.forkBonus.streak) + "개 단계 오른 채로 시작합니다.", "good")
	if bonus == "value": self.log(run, "덤: 이 층 보물 값 ×" + J.str_(CONFIG.forkBonus.valueMul) + ".", "good")
	# R56·R60 계단 빛 번짐
	if J.t(f.stair) and not J.t(f.stair.get("blocked")) and not J.t(CONFIG.stairShown):
		var lr = J.rngFrom(J.hashSeed([run.seed, run.day, depth, 0x4c4954]))
		var lx_ = max(0, min(W - 1, f.stair.x + floori(lr.call() * 3) - 1))
		var ly_ = max(0, min(CONFIG.H - 1, f.stair.y + floori(lr.call() * 3) - 1))
		f.light = {"x": lx_, "y": ly_}
	if J.t(CONFIG.stairShown):   # 한 계약에 한 번
		if J.t(f.stair) and not J.t(f.stair.get("blocked")) and run.get("taught") != null and not J.t(run.taught.get("stairShown")):
			run.taught.stairShown = true; self.log(run, TEXT.stairShown)
	elif run.tutorial and depth == 1 and run.day == 1: self.log(run, TEXT.light.first)
	if not J.t(CONFIG.stairShown) and J.t(mut(run, "sleepy")) and depth == (2 if J.t(gang(run, "toss")) else 1): self.log(run, TEXT.light.none)

# 벽 낙서 자리: 시작 와르르로 열리는 0칸이 가로로 3칸 이상 이어진 곳 중 시작에 가까운 곳(이미 쓴 줄은 피함)
func graffitiSpot(f, near, minW, g = null):
	if g == null:
		g = cloneFloor(f); simOpen(g, cellAt(g, f.sx, f.sy))
	var best = null
	var bd = 1e9
	for y in CONFIG.H:   # JS H(= CONFIG.H)
		var used := false
		for q in f.graffiti:
			if abs(q.y - y) <= 1: used = true; break
		if used: continue
		var x = 0
		while x < W:
			var run0 = x
			while x < W:
				var c = cellAt(g, x, y)
				if c.cover == "open" and not J.t(c.haz) and not J.t(c.stair) and numAt(g, c) == 0 and not (x == f.sx and y == f.sy): x += 1
				else: break
			var w = x - run0
			if w >= J.or2(minW, 4):
				var dd = cheb(run0 + 1, y, near.x, near.y) - min(w, 7) * 0.5
				if dd < bd:
					bd = dd; best = {"x": run0, "y": y, "w": mini(w, 7)}
			x += 1
	return best

func placeGraffiti(f, text, near = null, extra = null, g = null):
	if not J.t(text): return   # 다른 곳에서 이미 가르치는 낙서는 비워 뒀어요
	var sp = graffitiSpot(f, near if J.t(near) else {"x": f.sx, "y": f.sy}, 3, g)
	if J.t(sp): f.graffiti.append(J.assign({"x": sp.x, "y": sp.y, "w": sp.w, "text": text}, [extra if J.t(extra) else {}]))

func tutorialFloor(run, depth, rule, sx, sy):
	var T = TUTORIAL.floors[J.k(depth)]
	var map_ = (J.or2(T.maps.get(rule), T.maps.get(T.rule)) if J.t(T.get("maps")) else T.get("map"))
	var f
	if J.t(map_) and (not J.t(T.get("start")) or (J.eq(T.start[0], sx) and J.eq(T.start[1], sy))): f = floorFromMap(map_, depth, rule, sx, sy, J.hashSeed([TUTORIAL.seed, depth]))
	else: f = genFloor({"depth": depth, "rule": rule, "sx": sx, "sy": sy, "seed": J.hashSeed([TUTORIAL.seed, depth, 5])})   # 정해진 자리에서 시작하지 않았을 때만
	f.rule = rule
	f.tutorial = true
	if J.t(T.get("graffiti")): f.graffiti = T.graffiti.filter(func(g): return not (J.t(g.get("stairHint")) and J.t(CONFIG.stairShown))).map(func(g): return g.duplicate())
	if J.t(T.get("glow")): f.glow = (T.glow if typeof(T.glow) == TYPE_ARRAY else J.or2(T.glow.get(rule), [])).duplicate()
	if J.t(T.get("coach")): f.coach = J.clone(T.coach)
	if depth == 2:   # 낙서 5(짝 광맥 판, 입구), 6(두 판 모두, 계단 가는 길, 첫 보물을 캐면 보인다)
		if J.t(T.graffitiRule.get(rule)): placeGraffiti(f, T.graffitiRule[rule])
		placeGraffiti(f, T.graffiti2, {"x": f.stair.x, "y": f.stair.y}, {"after": "treasure"}, propagated(f))
	if depth == 3: tutorialB3Setup(run, f)
	return f

# 숫자·규칙 풀이로 갈 수 있는 데까지 연 상태(발파·찍기 없이). 첫 판 층 고르기와 낙서 자리 찾기에 쓴다
func propagated(f0, opt = null):
	var g = cloneFloor(f0); simOpen(g, cellAt(g, g.sx, g.sy))
	for it in 200:
		var D = deduce(g)
		var prog := false
		for i in D.safe:
			var c = g.cells[i]
			if c.cover != "open":
				simOpen(g, c); prog = true
		if not prog and not (opt != null and J.t(opt.get("noDig"))):
			for i in D.tre:
				var c = g.cells[i]
				if c.cover != "open" and c.haz == "treasure":
					c.cover = "open"; c.removed = true; simChainAround(g, c); prog = true
		if not prog and D.stairCand.size() == 1:
			simOpen(g, g.cells[D.stairCand[0]]); prog = true
		if not prog: break
	return g

# 첫 판 Day 2·3의 정해진 층(01 16.2). 고정 시드를 차례로 훑어 가르칠 요소가 나오는 첫 배치를 쓴다
# Day 2 지하 1층(테두리): 숫자로 확실해지는 안쪽 위험 칸 셋 이상(전부 지뢰), 그중 둘 이상이 붙어 있어 X를 긋고 터뜨릴 자리
func _tutTest_2_1(f):
	# 안쪽의 확실한 지뢰 하나에 지뢰 둘을 덧붙여 '지뢰가 몰린 구역'을 만든다
	var g0 = propagated(f)
	var D0 = deduce(g0)
	var seeds = D0.mine.map(func(i): return f.cells[i]).filter(func(c): return not isBorder(c.x, c.y) and cheb(c.x, c.y, f.sx, f.sy) >= 3 and cheb(c.x, c.y, f.sx, f.sy) <= 5)
	for a in seeds.size():
		var m = seeds[a]
		var add = orthN(f, m.x, m.y).filter(func(n): return not J.t(n.haz) and not J.t(n.stair) and not isBorder(n.x, n.y) and cheb(n.x, n.y, f.sx, f.sy) >= 2)
		if add.size() < 2: continue
		var h = cloneFloor(f)
		for n in add.slice(0, 2):
			var hc = cellAt(h, n.x, n.y); hc.haz = "mine"; hc.res = 0
		if not J.t(checkFloor(h)) or not J.t(isSolvable(h)): continue
		var g = propagated(h)
		var D = deduce(g)
		var cl = J.concat([m], [add.slice(0, 2)]).map(func(c): return cellAt(g, c.x, c.y))
		if not cl.all(func(c): return J.indexOf(D.mine, idx(c)) >= 0): continue
		var blastOpens := {}
		for c in cl:
			for n in neighbors(g, c.x, c.y):
				if n.cover != "open" and not J.t(n.haz): blastOpens[J.k(idx(n))] = 1
		if blastOpens.keys().size() < 2: continue
		h.ok = true; h.solvable = true; h.cluster = cl.map(func(c): return [c.x, c.y])
		return {"floor": h, "near": m, "g": propagated(h)}
	return null

# Day 2 지하 2층(짝 / 외톨이): 숫자와 표지판으로는 못 가르는 위험 칸 둘이 붙어 있는 자리가 계단 가는 길에
func _tutTest_2_2(f):
	var g = propagated(f)
	var D = deduce(g)
	var s = f.stair
	var unk = D.haz.filter(func(i): return J.indexOf(D.tre, i) < 0 and J.indexOf(D.mine, i) < 0).map(func(i): return g.cells[i]) \
		.filter(func(c): return neighbors(g, c.x, c.y).any(func(n): return n.cover == "open"))
	var pair = null
	for a in unk:
		for b in unk:
			if pair == null and not is_same(a, b) and cheb(a.x, a.y, b.x, b.y) == 1 and max(cheb(a.x, a.y, s.x, s.y), cheb(b.x, b.y, s.x, s.y)) <= 5: pair = [a, b]
	if pair == null: return null
	return {"near": pair[0], "g": g, "watch": pair.map(func(c): return [c.x, c.y])}

# Day 3 지하 3층(큰 덩이): 시작 와르르 가장자리에서 두 칸 안, 덩이를 둘러싼 칸에 지뢰 1개
func _tutTest_3_3(f):
	if not J.t(f.get("chunk")) or not J.t(f.get("solvable")): return null
	var g = cloneFloor(f); simOpen(g, cellAt(g, g.sx, g.sy))
	var C = f.chunk
	var near = 9
	var ring = 0
	for y in range(C.y - 1, C.y + C.h + 1):
		for x in range(C.x - 1, C.x + C.w + 1):
			var c = cellAt(g, x, y)
			if c == null: continue
			var inC = x >= C.x and x < C.x + C.w and y >= C.y and y < C.y + C.h
			if not inC and c.haz == "mine": ring += 1
	for c in g.cells:
		if c.cover == "open":
			for yy in range(C.y, C.y + C.h):
				for xx in range(C.x, C.x + C.w): near = min(near, cheb(c.x, c.y, xx, yy))
	if near > 2 or ring != 1: return null
	return {"near": {"x": f.sx, "y": f.sy}}

func tutorialLaterFloor(run, depth, rule, sx, sy, L):
	var key = J.str_(run.day) + "-" + J.str_(depth)
	var test = TUT_TEST.get(key)
	var spec = floorSpec(run, depth, rule, sx, sy)
	var f = null
	var info = null
	var k0 = L.k.get(rule) if (L.get("k") != null and typeof(L.k) == TYPE_DICTIONARY) else L.get("k")
	var order := []
	if k0 != null: order.append(k0)
	for k in 160:
		if not J.eq(k, k0): order.append(k)
	var j = 0
	while j < order.size() and info == null:   # JS: !info ({}도 참이라 null 만 거짓)
		spec.seed = J.hashSeed([TUTORIAL.seed, run.day, depth, J.indexOf(RULE_IDS, rule) + 1, sx * 16 + sy, order[j]])
		f = genFloor(spec)
		info = test.call(f) if test != null else {}
		if info != null and info.get("floor") != null: f = info.floor
		if info != null: f.tutorialK = order[j]
		j += 1
	f.tutorial = true
	var lt = L.get("text") if J.t(feat("embers")) else ""   # R150: v2.2에서는 첫 판 뒤쪽 낙서를 쓰지 않아요
	if J.t(lt) and info != null: placeGraffiti(f, lt, info.get("near"), {"watch": info.watch} if J.t(info.get("watch")) else null, info.get("g"))
	if J.t(lt) and not f.graffiti.size(): placeGraffiti(f, lt)
	return f

func floorFromMap(map_, depth, rule, sx, sy, seed):
	var f = blankFloor(depth, rule, sx, sy)
	var rng = J.rngFrom(seed)
	var row = densityRow(depth)
	for y in CONFIG.H:   # JS H(= CONFIG.H)
		for x in W:
			var ch = map_[y][x]
			var c = cellAt(f, x, y)
			if ch == "m" or ch == "X":
				c.haz = "mine"
				if ch == "X": c.mark = 1
			elif ch == "g" or ch == "O":
				c.haz = "treasure"; c.tier = 1
				if ch == "O": c.mark = 2
			elif ch == "G":
				c.haz = "treasure"; c.tier = 2
			elif ch == "s":
				c.stair = true; f.stair = {"x": x, "y": y, "found": false}
	for c in f.cells:
		if not J.t(c.haz) and not J.t(c.stair):
			if rng.call() < row.res: c.res = row.rv
	f.ok = true; f.solvable = isSolvable(f)
	return f

# 지하 3층(첫 판): 미리 그어 둔 X 둘(지뢰)과 O 하나(금 알갱이). 낙서 7·8은 그 상황을 아직 못 겪었을 때만(R38). 계단 자리는 막힌 벽
func tutorialB3Setup(run, f):
	var xs = f.cells.filter(func(c): return J.eq(c.mark, 1))
	var o = J.g(f.cells.filter(func(c): return J.eq(c.mark, 2)), 0)
	for c in xs: c.givenX = true
	if xs.size() and not (run.get("taught") != null and J.t(run.taught.get("x"))): placeGraffiti(f, TUTORIAL.b3Graffiti.x, xs[0], {"icon": "ignite", "taught": "x"})
	if J.t(o) and J.t(feat("embers")) and not (run.get("taught") != null and J.t(run.taught.get("ember"))): placeGraffiti(f, TUTORIAL.b3Graffiti.o, o, {"taught": "ember"})
	if J.t(feat("embers")):   # 01 16.2: Day 1은 지하 3층이 끝. 불씨가 없는 v2.2는 막지 않아요(R150)
		f.stair.blocked = true
		f.graffiti.append({"x": f.stair.x, "y": f.stair.y, "w": 1, "text": TUTORIAL.b3Graffiti.stair, "stairWall": true})

func beginAct(run, x, y):
	run.act = {"ox": x, "oy": y, "opened": [], "chainCount": 0, "gravel": 0, "stop": 0, "chainEvents": []}

func openRaw(run, c, ring = null):
	if J.t(c.get("sealed")): return   # 목수의 기둥 칸은 열리지 않아요
	var was = c.cover
	if was != "open" and J.eq(c.mark, 1): judgeX(run, c)
	c.cover = "open"
	if not J.t(c.chunk): c.mark = 0
	run.act.opened.append({"x": c.x, "y": c.y, "ring": ring, "was": was})
	if J.t(c.stair) and J.t(run.d.floor.stair) and not J.t(run.d.floor.stair.found): foundStair(run, c)

func foundStair(run, c):
	var f = run.d.floor
	f.stair.found = true
	if J.t(f.stair.get("blocked")):
		self.log(run, "계단 자리가 막혀 있습니다. 벽에 \"" + TUTORIAL.b3Graffiti.stair + "\""); fx(run, {"t": "stair", "x": c.x, "y": c.y}); return
	f.forkOptions = forkOptions(run, f.depth + 1)
	self.log(run, "계단을 찾았습니다. 계단에 올라서서 한 번 더 누르면 내려갑니다.", "good")
	fx(run, {"t": "stair", "x": c.x, "y": c.y})

func chainFrom(run, src, radius2 = null):
	var f = run.d.floor
	var act = run.act
	var q := [src]
	var seen := {}
	seen[idx(src)] = 1
	while q.size():
		var c = q.pop_front()
		if numAt(f, c) != 0: continue
		var nb = neighbors(f, c.x, c.y)
		for i in nb.size():
			var n = nb[i]
			if not covered(n) or liveHaz(n) or J.t(n.stair): continue   # 와르르는 계단 칸을 열지 않는다
			openRaw(run, n, cheb(n.x, n.y, act.ox, act.oy))
			act.chainCount += 1
			act.gravel += cellRes(n)
			if not seen.has(idx(n)):
				seen[idx(n)] = 1; q.append(n)
	if J.t(radius2):   # 울림 쐐기: 주변 2칸 안전 칸
		for y in range(src.y - 2, src.y + 3):
			for x in range(src.x - 2, src.x + 3):
				var w = cellAt(f, x, y)
				if w == null or not covered(w) or liveHaz(w) or J.t(w.stair): continue
				openRaw(run, w, cheb(w.x, w.y, act.ox, act.oy)); act.chainCount += 1; act.gravel += cellRes(w)
				if numAt(f, w) == 0: chainFrom(run, w)

func hazardRemoved(run, c):
	var f = run.d.floor
	var wedge = owns(run, "wedge")
	var any_ := false
	for n in neighbors(f, c.x, c.y):
		if covered(n): continue
		fx(run, {"t": "numChange", "x": n.x, "y": n.y})
		if numAt(f, n) == 0:
			var before = run.act.chainCount
			chainFrom(run, n, wedge)
			if J.t(wedge) and run.act.chainCount > before: any_ = true
	if any_: fx(run, {"t": "proc", "id": "wedge", "icon": "wedge", "label": "주변 2칸"})

# 보물 획득(값 = 기본 × 콤보 배율 × (1 + 보너스)). 콤보는 캔 뒤에 오른다
func gainTreasure(run, x, y, base, o = null):
	if not J.t(o): o = {}
	var d = run.d
	var ev = emit(run, "on_treasure", {"x": x, "y": y, "chunk": J.t(o.get("chunk")), "tool": J.t(o.get("tool")), "dig": J.t(o.get("dig")), "mul": 1, "streakStep": 0, "base": base, "flat": 0, "vault": 0,
		"bonus": (0.2 if (J.t(gang(run, "rough")) and not J.t(o.get("chunk"))) else 0) + (keepSum(run, "treasureBonus") if (not J.t(o.get("chunk")) and not J.t(o.get("tool"))) else 0) + J.or2(o.get("bonus"), 0),
		"scorch": J.t(o.get("scorch")), "tier": 0 if J.t(o.get("powder")) else J.or2(o.get("tier"), 1)})   # 공기가 탁한 날: 큰 덩이는 빼고. 화약은 보물 등급이 없어요
	var mult = streakMult(run)
	var fv = 1   # 갈림길 덤 '이 층 보물 값'(큰 덩이는 빼고)
	if not J.t(o.get("chunk")) and run.d.floor != null and J.t(run.d.floor.get("valueMul")): fv = run.d.floor.valueMul
	var full = ev.base * stage(run).valueMul * fv * (1 if J.t(o.get("chunk")) else J.or2(charOf(run).get("valueMul"), 1))   # 측량사는 보물 값 ×0.9(큰 덩이는 빼고)
	var b = full * (CONFIG.scorchMul if J.t(o.get("scorch")) else 1)
	var total = J.num(floori(b * (1 + ev.bonus) * mult * J.or2(ev.get("mul"), 1) + 1e-6) + J.or2(ev.get("flat"), 0))   # 01 5.3: 기본값 → 시세 → 더하기 → 그을림 → 콤보 → 소수점 버림. ev.flat 은 끝에
	if ev.vault > 0:   # 광차: 주머니 대신 금고로 바로
		total = floori(total * ev.vault + 1e-6); vaultAdd(run, total, TEXT.vaultTools.cart)
	else:
		d.pocket += total
		if J.t(o.get("chunk")): d.pocketLines.chunk += total
		elif J.t(o.get("tool")): d.pocketLines.refine += total
		else:
			d.pocketLines.treasure += total; d.pocketLines.treasureN += 1
		curFloorRec(run).value += total
	lastGain = {"b": J.round_(b), "bonus": ev.bonus, "mul": J.or2(ev.get("mul"), 1), "flat": J.or2(ev.get("flat"), 0)}   # 기록 줄이 판 위 계산식과 같은 식을 쓰게
	fx(run, {"t": "gain", "x": x, "y": y, "base": J.round_(b), "full": J.round_(full), "mult": mult, "bonus": ev.bonus, "total": total, "vault": ev.vault > 0, "tier": J.or2(o.get("tier"), 1), "scorch": J.t(o.get("scorch")), "chunk": J.t(o.get("chunk")), "w": o.get("w"), "h": o.get("h"), "label": J.or2(o.get("label"), "")})
	d.stats.treasures += 1; run.stats.treasures += 1
	if J.eq(o.get("tier"), 3) and not J.t(o.get("chunk")) and not J.t(o.get("tool")): run.stats.goblets = J.or2(run.stats.get("goblets"), 0) + 1   # 금잔(세공사 열기)
	if not J.t(d.stats.firstTreasureHit): d.stats.firstTreasureHit = J.or2(d.stats.hits, 1)
	if not J.t(o.get("scorch")) and not J.t(o.get("noStreak")): streakUp(run, 1 + J.or2(o.get("extraStep"), 0) + ev.streakStep)   # 그을린 보물은 콤보를 올리지 않는다(01 6장)
	return total

func curFloorRec(run):
	return J.g(run.d.floorsVisited, run.d.floorsVisited.size() - 1)

func resolveBreak(run, c, how):
	# how: { direct, mark, ember }
	var d = run.d
	var f = d.floor
	var content = c.haz if J.t(c.haz) else ("stair" if J.t(c.stair) else "empty")
	var mev = emit(run, "on_mark_hit", {"mark": how.get("mark"), "content": content, "streakStep": 0, "extraDamage": 0, "faded": J.or2(c.get("faded"), 0)})   # faded: 바랜 자국(1 X, 2 O)
	if J.t(how.get("direct")) and content == "mine": mev.extraDamage += J.or2(charOf(run).get("digMineExtra"), 0) + J.or2(how.get("extraDamage"), 0)   # 폭파공: 곡괭이로 지뢰를 치면 피해 +1. 광맥꾼 이어 캐기도 +1
	openRaw(run, c, J.or2(how.get("ring"), 0))
	if J.t(c.haz):
		c.removed = true
		if c.haz == "mine":
			c.scorch = true
			if J.eq(how.get("mark"), 2): orderFail(run, "chalkO")   # O 칸에서 지뢰가 나오면 실패
			explodeMine(run, c, mev.extraDamage, how.get("ember"), how.get("judge"))
		elif c.haz == "treasure":
			var bigN = neighbors(f, c.x, c.y).any(func(n): return n.cover == "open" and not J.t(n.removed) and not J.t(n.haz) and (numAt(f, n) + 1) >= 4)
			if bigN:
				d.stats.bigNumT += 1; orderEvent(run, "bigNum")
			if J.eq(how.get("mark"), 2):   # 한 층에서 맞힌 O(광맥꾼 열기)
				d.stats.oT += 1; orderEvent(run, "chalkO"); f.oHit = J.or2(f.get("oHit"), 0) + 1; run.stats.oFloorMax = max(J.or2(run.stats.get("oFloorMax"), 0), f.oHit)
			if J.t(how.get("ember")):
				d.stats.emberT += 1; orderEvent(run, "emberT")
			if J.eq(c.tier, 2) and not J.t(c.get("box")):
				d.stats.gems += 1; orderEvent(run, "gem")
			d.stats.floorT += 1; d.stats.dugT += 1; orderEvent(run, "floorT")
			if not J.t(d.stats.probes):
				d.stats.noProbeT += 1; orderEvent(run, "noProbeT")
			f.treasuresDug += 1
			var m0 = streakMult(run)
			var fz = J.t(c.fizzle) and CONFIG.fizzle != "keep"
			if J.t(c.get("box")):
				gainBox(run, c, {"extraStep": mev.streakStep, "scorch": fz, "noStreak": J.t(how.get("crew"))}); hazardRemoved(run, c)
				if numAt(f, c) == 0: chainFrom(run, c)
				emit(run, "on_break", {"x": c.x, "y": c.y, "content": content, "direct": J.t(how.get("direct"))}); return
			var got = gainTreasure(run, c.x, c.y, CONFIG.treasureValue[J.k(c.tier)], {"tier": c.tier, "extraStep": mev.streakStep, "scorch": fz, "noStreak": J.t(how.get("crew")), "bonus": J.or2(how.get("bonus"), 0), "dig": true})   # dig: 곡괭이로 캔 보물
			var tb = J.round_(CONFIG.treasureValue[J.k(c.tier)] * stage(run).valueMul * (CONFIG.scorchMul if fz else 1))
			var G = lastGain if J.t(lastGain) else {"b": tb, "bonus": 0, "mul": 1, "flat": 0}   # 판 위에 뜨는 식과 같게
			self.log(run, TREASURE_NAMES[J.k(c.tier)] + " " + fmt(G.b) + ("(그을림)" if fz else "") + ((" ×" + J.str_(m0)) if m0 > 1 else "") + ((" +" + J.str_(J.round_(G.bonus * 100)) + "%") if J.t(G.bonus) else "") + ((" ×" + J.str_(G.mul)) if G.mul > 1 else "") + ((" +" + fmt(G.flat)) if J.t(G.flat) else "") + ((" = " + fmt(got)) if not J.eq(got, G.b) else "") + ". 다음 보물 ×" + J.str_(streakMult(run)) + ".", "good")
			run.act.stop = max(run.act.stop, CONFIG.fx.treasureStop)
		elif c.haz == "chunk":
			digChunk(run, c)
		hazardRemoved(run, c)
	else:
		run.act.gravel += cellRes(c)
	if numAt(f, c) == 0 and not (J.t(how.get("crew")) and content == "mine"): chainFrom(run, c)   # 일꾼이 치운 지뢰 자리는 주변을 열지 않아요
	emit(run, "on_break", {"x": c.x, "y": c.y, "content": content, "direct": J.t(how.get("direct"))})

func explodeMine(run, c, extraDamage = null, ember = null, judge = null):
	var d = run.d
	var f = d.floor
	var ev = emit(run, "on_mine", {"x": c.x, "y": c.y, "damage": CONFIG.mineDmg + J.or2(extraDamage, 0)})
	d.stats.mines += 1; run.stats.mines += 1; f.mineHits = J.or2(f.get("mineHits"), 0) + 1
	if J.t(run.order) and run.order.id == "noMine": run.order.failed = true
	fx(run, {"t": "mine", "x": c.x, "y": c.y, "dmg": ev.damage})
	# 숫자 강조: 이 지뢰를 세던 숫자들
	fx(run, {"t": "blame", "cells": neighbors(f, c.x, c.y).filter(func(n): return n.cover == "open").map(func(n): return {"x": n.x, "y": n.y})})
	if J.t(ember):
		d.hp = 0; self.log(run, TEXT.ember.mine, "bad"); emit(run, "on_hurt", {"damage": 1, "x": c.x, "y": c.y})
	else:
		d.hp = max(0, d.hp - ev.damage)
		if ev.damage > 0: emit(run, "on_hurt", {"damage": ev.damage, "x": c.x, "y": c.y})   # 다친 때(금 이빨)
		# 지뢰 판정 한 줄: 덩이 층은 '지뢰 또는 덩이'라 가르지 않아요
		var jk = null
		if J.t(judge) and not (J.t(f.chunk) and not J.t(f.chunk.get("done")) and not J.t(feat("chunkShown"))):
			jk = "known" if judge == "knownM" else ("bet" if judge == "bet" else "unknown")
		self.log(run, "펑. 체력 -" + J.str_(ev.damage) + ". " + ((TEXT.mineJudge[jk] + ".") if J.t(jk) else "주변 숫자가 이 지뢰를 세고 있었습니다."), "bad")
		if J.t(jk): fx(run, {"t": "judge", "x": c.x, "y": c.y, "kind": jk, "text": TEXT.mineJudge[jk]})
	if J.t(ev.get("keepStreak")) and d.streak > 0: self.log(run, "콤보가 끊기지 않았습니다(" + J.str_(d.streak) + "단계)", "good")   # 장인 앞치마·부적 실
	else: streakBreak(run, c.x, c.y)
	run.act.stop = max(run.act.stop, CONFIG.fx.mineStop)
	if J.t(mut(run, "quake")):   # 여진: 붙어 있는 지뢰도 터진다. 피해는 한 번
		var q := [c]
		var seen := {}
		seen[idx(c)] = 1
		var extra := []
		while q.size():
			var m = q.pop_front()
			for n in neighbors(f, m.x, m.y):
				if not seen.has(idx(n)) and n.haz == "mine" and not J.t(n.removed):
					seen[idx(n)] = 1; extra.append(n); q.append(n)
		for k in extra.size():
			var n = extra[k]
			openRaw(run, n, k + 1); n.removed = true; n.scorch = true; fx(run, {"t": "boom", "x": n.x, "y": n.y, "delay": 120 * (k + 1)})
		for n in extra: hazardRemoved(run, n)
		if extra.size(): self.log(run, "여진. 붙어 있던 지뢰 " + J.str_(extra.size()) + "개도 터졌습니다.", "bad")

func digChunk(run, c):
	var d = run.d
	var f = d.floor
	var C = f.chunk
	C.dug += 1
	if not J.t(f.awake) and J.t(feat("awake")):
		f.awake = true; self.log(run, TEXT.chunk.awake, "bad"); fx(run, {"t": "awake"})
	fx(run, {"t": "chunkPiece", "x": c.x, "y": c.y, "dug": C.dug, "total": C.total})
	if J.eq(C.dug, C.total - 1): self.log(run, TEXT.chunk.last)
	if C.dug >= C.total:
		C.done = true; d.chunkDone = true; run.stats.chunks = J.or2(run.stats.get("chunks"), 0) + 1
		gainTreasure(run, J.num(C.x + J.div(C.w - 1, 2)), J.num(C.y + J.div(C.h - 1, 2)), C.value, {"chunk": true, "tier": 3, "w": C.w, "h": C.h, "label": "큰 덩이"})
		self.log(run, TEXT.chunk.done, "good")

func endAct(run, opt = null):
	if not J.t(opt): opt = {}
	var act = run.act
	var d = run.d
	var gvLog = 0
	var floorStart = J.t(opt.get("floorStart"))
	if act.chainCount > 0:
		var ev = emit(run, "on_chain_open", {"count": act.chainCount, "floorStart": floorStart})
		if act.chainCount > run.stats.chainMax: run.stats.chainMax = act.chainCount
		if act.chainCount > d.stats.chainMax: d.stats.chainMax = act.chainCount
		if act.chainCount > 20 and not floorStart: orderEvent(run, "chain20")
		if not floorStart and act.chainCount >= 6: self.log(run, "와르르. " + J.str_(act.chainCount) + "칸이 열렸습니다.")
	if act.opened.size():   # 이번 행동으로 열린 칸에 보이는 숫자(큰 숫자 부적, 장인 앞치마)
		var nums := []
		for o in act.opened:
			var oc = cellAt(d.floor, o.x, o.y)
			if oc != null and oc.cover == "open" and not liveHaz(oc) and not J.t(oc.stair): nums.append(numAt(d.floor, oc))
		emit(run, "on_opened", {"nums": nums, "count": act.opened.size(), "floorStart": floorStart})
	if feat("gravel") == "chain" and not floorStart:   # 큰 와르르만 자갈
		var kw = keepWith(run, "gravelMin")
		if act.chainCount >= min(CONFIG.chainGravel.min, keepWith(run, "gravelMin").gravelMin if J.t(kw) else 99): act.gravel += act.chainCount * CONFIG.chainGravel.per
	if act.gravel > 0:
		var gv = J.round_(act.gravel * (2 if J.t(gang(run, "gravel")) else 1) * (2 if J.t(owns(run, "gravelbox")) else 1) * stage(run).valueMul)   # 자갈 상자: 자갈 값 두 배
		d.pocket += gv; d.pocketLines.gravel += gv; curFloorRec(run).value += gv; curFloorRec(run).gravel = J.or2(curFloorRec(run).get("gravel"), 0) + gv; gvLog = gv
		fx(run, {"t": "gravel", "x": act.ox, "y": act.oy, "total": gv, "floorStart": floorStart})
	if act.opened.size(): fx(run, {"t": "open", "ox": act.ox, "oy": act.oy, "cells": act.opened, "stop": act.stop, "floorStart": floorStart, "count": act.chainCount})
	if floorStart and act.opened.size(): self.log(run, "입구 주변이 무너져 " + J.str_(act.opened.size()) + "칸이 열렸습니다." + ((" 자갈 +" + J.str_(gvLog)) if J.t(gvLog) else ""))
	run.act = null
	if J.t(feat("lowLight")) and not J.t(d.lowWarned) and d.candle <= CONFIG.lowLight and d.candle > 0:
		d.lowWarned = true; self.log(run, TEXT.lowLight)
	if d.hp <= 0: return endDay(run, "collapse")
	if act.get("queued") != null and act.queued.size():   # 도구가 예약한 발파(화약 장갑): 이 행동이 끝난 뒤 촛불 없이 차례로 터뜨려요
		var Q: Array = act.queued
		var qn := Q.size()
		for qi in qn:
			var q = Q[qi]
			var qc = cellAt(d.floor, q.x, q.y) if (is_same(run.d, d) and run.phase == "mine") else null
			var evDmg = J.g(q.get("ev"), "damage")
			if qc != null and covered(qc) and J.eq(qc.mark, 1) and not (J.t(q.get("ev")) and evDmg != null and evDmg <= 0): ignite(run, q.x, q.y, true, true)
		if not is_same(run.d, d) or run.phase != "mine": return null
	if not J.t(feat("embers")) and d.candle <= 0 and run.phase == "mine":   # v22: 촛불이 다 타면 그 자리에서 하루 끝(불씨 없음)
		var co0 = emit(run, "on_candle_out", {"relight": 0})
		if co0.relight > 0:
			d.candle = co0.relight; return null
		self.log(run, TEXT.candleOut, "bad"); return endDay(run, "candle")
	if J.t(d.embersOn) and d.embers <= 0:
		self.log(run, TEXT.ember.out); return endDay(run, "candle")
	if d.candle <= 0 and not J.t(d.embersOn) and run.phase == "mine":
		var co = emit(run, "on_candle_out", {"relight": 0})
		if co.relight > 0:
			d.candle = co.relight; return null
		# 불씨는 하루에 다섯 개가 전부다(01 4.4)
		if not J.t(d.embersGiven):
			d.embersGiven = true; d.embers = emberTotal(run)
		elif d.embers <= 0:
			self.log(run, TEXT.ember.out); return endDay(run, "candle")
		d.embersOn = true
		self.log(run, J.replace1(TEXT.ember.start, "{n}", "다섯" if J.eq(d.embers, 5) else ("일곱" if J.eq(d.embers, 7) else d.embers)), "bad")
		fx(run, {"t": "embers", "resume": d.embers < emberTotal(run)})
	return null

# ======== 22_c3_actions.gd ========
# ---- core.js 2597~3230: 행동 / 주문 / 하루 끝·정산·납부 ----

func _initC3() -> void:
	pass   # 이 조각에는 모듈 수준 변수가 없어요

# ---------- 행동 ----------
func sgn(v) -> int:
	return 1 if v > 0 else (-1 if v < 0 else 0)

func canAct(run) -> bool:
	var d = run.d
	return run.phase == "mine" and not J.t(run.get("boxOffer")) and d.hp > 0 and (d.candle > 0 or (J.t(d.embersOn) and d.embers > 0))

func move(run, dx, dy):
	if not canAct(run): return {"ok": false}
	var d = run.d
	d.face = {"dx": dx, "dy": dy}
	var c = cellAt(d.floor, d.px + dx, d.py + dy)
	if c != null and walkable(d.floor, c):
		d.px += dx; d.py += dy
		return {"ok": true, "moved": true}
	return {"ok": true, "moved": false}

# 목수의 기둥 칸도 지나가요. 첫날 지하 3층의 막힌 계단 자리는 벽
func walkable(f, c) -> bool:
	return (c.cover == "open" or J.t(c.get("sealed"))) and not (J.t(c.get("stair")) and f.get("stair") != null and J.t(f.stair.get("blocked")))

# 칸 하나를 화면에 보이는 정보로 가르기: safe / knownT / knownM / bet / unknown
func classify(run, c):
	var D = deduce(run.d.floor, {"blur": mut(run, "blur")})
	var i = idx(c)
	if D.st[i] == 1: return "safe"
	if D.st[i] == 2: return "knownT" if not J.t(D.canM[i]) else ("knownM" if not J.t(D.canT[i]) else "bet")
	return "unknown"

func crewWage(run) -> int:   # 갱 반장 일당(시세가 붙어요)
	return J.round_(J.or2(charOf(run).get("crewWage"), 0) * stage(run).valueMul)

func tutorialHeal(run) -> void:   # 첫 판 첫 지뢰 강제 튜토리얼 뒤 체력을 되돌려요(R143)
	var d = run.d
	if not J.t(run.get("tutorial")) or d == null: return
	d.hp = d.hpMax

func hitCost(run):
	return CONFIG.awakeHitCost if J.t(run.d.floor.get("awake")) else CONFIG.hitCost

func oCost(run):   # O 칸을 누를 때 드는 촛불(갱 반장 0, 세공사 +2)
	var ch = charOf(run)
	if ch.get("oSkill") == "crew" and run.d != null and run.d.pocket >= crewWage(run): return 0
	return (hitCost(run) if (run.d != null and run.d.get("floor") != null) else CONFIG.hitCost) + (J.or2(ch.get("oExtra"), 0) if ch.get("oSkill") == "gentle" else 0)

func hit(run, x, y):
	if not canAct(run): return {"ok": false}
	var d = run.d
	var f = d.floor
	var c = cellAt(f, x, y)
	if c == null or cheb(d.px, d.py, x, y) != 1 or not covered(c): return {"ok": false}
	if J.t(c.get("sealed")):
		self.log(run, TEXT.skill.sealed); fx(run, {"t": "locked", "x": x, "y": y})
		return {"ok": false, "sealed": true}
	d.face = {"dx": sgn(x - d.px), "dy": sgn(y - d.py)}
	# R57: X를 그은 칸은 캐지지 않는다. X 칸을 누르면 화면이 발파(ignite)를 불러요(R92)
	if c.mark == 1:
		self.log(run, TEXT.ops.xCell); fx(run, {"t": "locked", "x": x, "y": y, "text": TEXT.ops.xCell})
		return {"ok": false, "locked": true, "xcell": true}
	var ember = J.t(d.embersOn)
	if c.mark == 2 and not J.t(c.get("faded")) and d.survey > 0 and not ember and d.candle >= CONFIG.probeCost + hitCost(run):   # 측량사 청진
		d.survey -= 1; d.stats.probes += 1
		spendCandle(run, CONFIG.probeCost)
		fx(run, {"t": "proc", "id": "survey", "icon": "tapper", "label": "청진"})
		if c.haz == "mine":
			beginAct(run, x, y)
			c.probe = "mine"; c.mark = 1; c.givenX = true
			fx(run, {"t": "probe", "x": x, "y": y, "result": "mine"})
			self.log(run, "청진: 통통. 지뢰입니다. X로 바꿔 두었습니다. 오늘 청진 " + J.str_(d.survey) + "번 남았습니다.", "good")
			endAct(run)
			return {"ok": true, "surveyed": "mine"}
		self.log(run, "청진: 둔탁합니다. 지뢰가 아니라 그대로 캡니다. 오늘 청진 " + J.str_(d.survey) + "번 남았습니다.")
	var ch = charOf(run)
	var osk = ch.get("oSkill") if (c.mark == 2 and not ember) else null   # 새 캐릭터의 O 칸 스킬(01 15.6)
	if osk == "vein": return veinDig(run, c)
	var wage = crewWage(run) if osk == "crew" else 0
	var paid = wage > 0 and d.pocket >= wage   # 갱 반장: 촛불 대신 일당(R141)
	var hc = 0 if paid else hitCost(run) + (J.or2(ch.get("oExtra"), 0) if osk == "gentle" else 0)   # 세공사 살살 캐기
	var rec = J.t(run.get("record"))
	var cls = classify(run, c) if (rec or (c.haz == "mine" and not ember)) else null   # 지뢰 판정 한 줄은 지뢰일 때만 계산해요
	if rec and cls != null: d.rec[cls] += 1
	beginAct(run, x, y)
	if ember:
		d.embers -= 1
		fx(run, {"t": "ember", "left": d.embers})
		if d.embers == 1: self.log(run, TEXT.ember.last)
	else:
		spendCandle(run, hc)
	if paid:
		d.pocket -= wage
		d.pocketLines.fee = J.or2(d.pocketLines.get("fee"), 0) + wage
		curFloorRec(run).value -= wage
		fx(run, {"t": "fee", "x": x, "y": y, "total": wage})
	d.stats.hits += 1; d.stats.breaks += 1
	if J.t(c.haz): d.stats.hazDigs += 1
	else: d.stats.safeDigs += 1
	var mark_ = c.mark   # JS와 달리: 지역 변수 mark는 멤버 함수 mark와 겹쳐 mark_
	run.act.stop = CONFIG.fx.breakStop
	fx(run, {"t": "break", "x": x, "y": y})
	emit(run, "on_hit", {"x": x, "y": y})   # 곡괭이를 대기 직전(칸은 아직 덮여 있어요)
	resolveBreak(run, c, {"direct": true, "mark": mark_, "ember": ember, "judge": cls, "bonus": (J.or2(ch.get("oBonus"), 0) if (osk == "gentle" and not J.t(c.get("chunk"))) else 0)})   # 큰 덩이 칸은 살살 캐도 값이 그대로예요
	endAct(run)
	return {"ok": true, "broke": true, "judge": cls, "content": c.haz if J.t(c.haz) else ("stair" if J.t(c.get("stair")) else "empty")}

# 광맥꾼 이어 캐기: 누른 O 칸과 8칸으로 이어진 덮인 O 칸을 가까운 것부터 잇달아 캐요. 촛불은 첫 칸만. 지뢰에서 멈추고 그 지뢰는 피해 +1
func veinDig(run, c):
	var d = run.d
	var f = d.floor
	var extra = J.or2(charOf(run).get("veinMineExtra"), 0)
	var list = [c]
	var seen = {}
	seen[idx(c)] = 1
	var i = 0
	while i < list.size():
		for nb_ in neighbors(f, list[i].x, list[i].y):
			if not seen.has(idx(nb_)) and covered(nb_) and nb_.mark == 2:
				seen[idx(nb_)] = 1; list.append(nb_)
		i += 1
	beginAct(run, c.x, c.y)
	spendCandle(run, hitCost(run))
	d.stats.hits += 1
	run.act.stop = CONFIG.fx.breakStop
	var n = 0
	var boom = false
	var k = 0
	while k < list.size():
		var q = list[k]
		if not covered(q):   # 앞 칸의 와르르로 이미 열린 칸
			k += 1
			continue
		var cls = classify(run, q) if (J.t(run.get("record")) or q.haz == "mine") else null
		if J.t(run.get("record")) and cls != null: d.rec[cls] += 1
		d.stats.breaks += 1
		if J.t(q.haz): d.stats.hazDigs += 1
		else: d.stats.safeDigs += 1
		fx(run, {"t": "break", "x": q.x, "y": q.y})
		boom = q.haz == "mine"
		resolveBreak(run, q, {"direct": true, "mark": 2, "judge": cls, "extraDamage": extra, "ring": n})
		n += 1
		if boom or d.hp <= 0 or J.t(run.get("boxOffer")): break   # 지뢰에서 멈춰요. 옛 연장함을 캐면 고르는 창부터
		k += 1
	if n > 1: self.log(run, J.replace1(TEXT.skill.vein, "{n}", n), "good")
	if boom and k < list.size() - 1: self.log(run, TEXT.skill.veinStop, "bad")
	endAct(run)
	return {"ok": true, "broke": true, "vein": n, "content": "mine" if boom else (c.haz if J.t(c.haz) else ("stair" if J.t(c.get("stair")) else "empty"))}

# 주변 한꺼번에 열기: 서 있는 숫자 칸의 주변에 그은 X·O 수가 숫자와 같으면, 나머지 덮인 칸을 촛불 한 번에 연다
func chordInfo(run, x, y) -> Variant:
	var d = run.d
	var f = d.floor
	var c = cellAt(f, x, y)
	if not J.t(feat("chord")) or c == null or c.cover != "open" or (J.t(c.haz) and not J.t(c.removed)): return null
	var n = numAt(f, c)
	if n == 0: return null
	var cov = neighbors(f, x, y).filter(func(q): return covered(q))
	var marked = cov.filter(func(q): return q.mark == 1 or q.mark == 2)
	var rest = cov.filter(func(q): return not J.t(q.mark) and not (J.t(q.get("stair")) and f.get("stair") != null and J.t(f.stair.get("blocked"))))
	return {"n": n, "marked": marked.size(), "rest": rest, "ready": marked.size() == n and rest.size() > 0}

func chord(run, x, y):
	if not canAct(run) or J.t(run.d.embersOn): return {"ok": false}
	var d = run.d
	var f = d.floor
	if d.px != x or d.py != y: return {"ok": false, "notHere": true}
	var I = chordInfo(run, x, y)
	if I == null: return {"ok": false}
	if I.marked != I.n:
		self.log(run, TEXT.chord.need)
		return {"ok": false, "need": true}
	if I.rest.size() == 0:
		self.log(run, TEXT.chord.none)
		return {"ok": false, "none": true}
	var cost = hitCost(run)
	if d.candle < cost: return {"ok": false, "short": true}
	var rec = J.t(run.get("record"))
	var cls = []
	for q in I.rest: cls.append(classify(run, q) if (rec or q.haz == "mine") else null)
	if rec:
		for k in cls:
			if k != null: d.rec[k] += 1
	beginAct(run, x, y)
	spendCandle(run, cost)
	d.stats.hits += 1
	d.stats.chords = J.or2(d.stats.get("chords"), 0) + 1
	run.stats.chords += 1
	if rec: d.rec.chords = J.or2(d.rec.get("chords"), 0) + 1
	run.act.stop = CONFIG.fx.breakStop
	var boom = false
	for k in I.rest.size():
		if boom: break
		var q = I.rest[k]
		if q.cover == "open" or J.t(q.get("sealed")): continue
		d.stats.breaks += 1
		if J.t(q.haz): d.stats.hazDigs += 1
		else: d.stats.safeDigs += 1
		fx(run, {"t": "break", "x": q.x, "y": q.y})
		if q.haz == "mine": boom = true
		resolveBreak(run, q, {"direct": true, "mark": 0, "judge": cls[k]})
	emit(run, "on_chord", {"opened": run.act.opened.size(), "boom": boom})   # 주변 한꺼번에 열기로 열린 칸 수(와르르 포함)
	endAct(run)
	return {"ok": true, "opened": I.rest.size(), "boom": boom}

func mark(run, x, y, to = null):
	if run.phase != "mine": return {"ok": false}
	var c = cellAt(run.d.floor, x, y)
	if c == null or not covered(c) or J.t(c.get("sealed")): return {"ok": false}
	if J.t(c.get("faded")):   # 바랜 자국은 그대로예요
		fx(run, {"t": "chalkDust", "x": x, "y": y})
		return {"ok": false, "faded": true}
	if c.mark == 1 and J.t(c.get("givenX")):   # 도구·스킬이 확실한 지뢰에 그어 준 X도 그대로예요(R154)
		fx(run, {"t": "chalkDust", "x": x, "y": y})
		return {"ok": false, "faded": true, "given": true}
	c.mark = to if to != null else (c.mark + 1) % 3
	c.givenX = false
	if J.t(run.get("record")) and run.d != null: run.d.rec.marks += 1
	fx(run, {"t": "chalk", "x": x, "y": y})
	return {"ok": true, "mark": c.mark}

func probe(run, x, y):
	var d = run.d
	if not canAct(run) or J.t(d.embersOn): return {"ok": false}
	var c = cellAt(d.floor, x, y)
	if c == null or cheb(d.px, d.py, x, y) != 1 or not covered(c):
		self.log(run, TEXT.ops.noPath)
		return {"ok": false}
	if d.probes <= 0:
		self.log(run, "오늘은 더 두드려 볼 수 없습니다.")
		return {"ok": false}
	if J.t(c.get("probe")):
		self.log(run, "이미 두드려 본 칸입니다.")
		return {"ok": false}
	if d.candle < CONFIG.probeCost:
		self.log(run, "촛불이 모자랍니다. 두드려 보기는 촛불 2.")
		return {"ok": false, "short": true}
	d.face = {"dx": sgn(x - d.px), "dy": sgn(y - d.py)}
	var preHaz = deduce(d.floor, {}).st[idx(c)] == 2
	if preHaz and c.haz != "mine": c.probeSure = true
	beginAct(run, x, y)
	d.probes -= 1; d.stats.probes += 1
	if J.t(run.get("record")): d.rec.probes += 1
	spendCandle(run, CONFIG.probeCost)
	c.probe = "mine" if c.haz == "mine" else "safe"
	if c.probe == "mine":   # 01 3.7: 지뢰면 X가 저절로 그어지고 '확인됨' 테두리
		c.mark = 1; c.givenX = true
	orderFail(run, "noProbe")
	fx(run, {"t": "probe", "x": x, "y": y, "result": c.probe})
	var sure = c.probe == "safe" and preHaz   # 숫자로 이미 '뭔가 있는 칸'이었으면 보물로 확정
	self.log(run, "두드려 보기: 통통. 지뢰입니다. X를 그어 두었습니다." if c.probe == "mine" else ("두드려 보기: 둔탁합니다. 지뢰가 아닙니다. 숫자가 세고 있던 칸이라 보물입니다." if sure else "두드려 보기: 둔탁합니다. 지뢰는 아닙니다. 숫자가 세고 있었다면 보물입니다."))
	endAct(run)
	return {"ok": true, "result": c.probe}

# 발파(R10): X 칸에 점화. 지뢰면 피해 없이 터져 주변 8칸이 열리고 범위 안 지뢰도 이어 터진다
func igniteCost(run):   # 불꽃 장부: 콤보 4단계 이상이면 촛불 2. 마른 갱: 1 덜 든다. 목수·화약 장수는 X 칸 스킬 값
	var ch = charOf(run)
	var c = ch.xCost if ch.get("xCost") != null else CONFIG.igniteCost - (1 if J.t(gang(run, "dry")) else 0) + J.or2(ch.get("igniteDelta"), 0)
	return min(c, 2) if (run.d != null and run.d.streak >= 4 and J.t(owns(run, "sparkbook"))) else c

# JS와 달리: 인자 free는 Object.free와 겹쳐 freeC
func ignite(run, x, y, freeC = null, byTool = null):   # byTool: 도구가 예약한 발파(화약 장갑). 옆 칸이 아니어도, 촛불이 0이어도 터져요
	var d = run.d
	var allowed = (run.phase == "mine" and d != null and d.hp > 0 and not J.t(run.get("boxOffer"))) if J.t(byTool) else canAct(run)
	if not allowed or J.t(d.embersOn):
		if d != null and J.t(d.embersOn): self.log(run, TEXT.ember.noFire)
		return {"ok": false}
	var f = d.floor
	var c = cellAt(f, x, y)
	if c == null or (not J.t(byTool) and cheb(d.px, d.py, x, y) != 1) or not covered(c):
		self.log(run, TEXT.ops.noPath)
		return {"ok": false}
	if c.mark != 1:
		self.log(run, TEXT.ops.needX)
		return {"ok": false, "noX": true}
	var xsk = null if J.t(freeC) else charOf(run).get("xSkill")   # 목수 버팀목, 화약 장수 화약 캐기(01 15.6). 화약 소모품은 그대로 발파
	var cost = 0 if (J.t(freeC) or J.t(d.get("freeX"))) else igniteCost(run)   # d.freeX: 성냥(소모품)을 켜 둔 X 칸 동작은 촛불이 안 들어요
	if cost > 0: cost = J.num(max(0, emit(run, "on_ignite_cost", {"x": x, "y": y, "faded": J.eq(c.get("faded"), 1), "cost": cost}).cost))   # 도구가 X 칸 동작 값을 바꿔요(바랜 도화선)
	var fr = d.get("freeX")
	var blastR = J.num(max(J.or2(fr.get("radius") if fr != null else null, 1), 2 if J.t(d.get("wideNext")) else 1))   # 터진 지뢰마다 열리는 주변(1이면 3×3, 2면 5×5)
	if d.candle < cost:
		self.log(run, "촛불이 모자랍니다. " + (josa(charOf(run).x.name, "은", "는") if J.t(xsk) else "발파는") + " 촛불 " + J.str_(cost))
		fx(run, {"t": "locked", "x": x, "y": y})
		return {"ok": false, "short": true}
	if not J.t(byTool): d.face = {"dx": sgn(x - d.px), "dy": sgn(y - d.py)}
	if J.t(xsk):   # 성냥은 캐릭터의 X 칸 동작에도 한 번 타요
		d.freeX = null
		return xSkill(run, c, cost, xsk)
	if J.t(run.get("record")):
		if classify(run, c) == "knownM": d.rec.blastSure += 1
		else: d.rec.blastBet += 1
	d.freeX = null   # 성냥은 이 한 번에 다 탔어요
	d.wideNext = false   # 불티 받이의 넓은 발파는 한 번
	beginAct(run, x, y)
	spendCandle(run, cost)
	d.stats.blasts += 1; run.stats.blasts += 1
	emit(run, "on_ignite", {"x": x, "y": y, "cost": cost, "byTool": J.t(byTool)})   # 발파 한 번(불발도 셉니다)
	# 점화 대상: 긴 도화선이면 맞닿은 X 묶음
	var seeds = [c]
	if J.t(owns(run, "fuse")):   # 긴 도화선: 두 걸음 안의 X 칸에 함께 불이 붙는다(이어서 번진다)
		var seen = {}
		seen[idx(c)] = 1
		var q = [c]
		while q.size() > 0:
			var p = q.pop_front()
			for n in f.cells:
				if not seen.has(idx(n)) and covered(n) and n.mark == 1 and cheb(n.x, n.y, p.x, p.y) <= 2:
					seen[idx(n)] = 1; seeds.append(n); q.append(n)
		if seeds.size() > 1: fx(run, {"t": "proc", "id": "fuse", "icon": "fuse", "label": "X " + J.str_(seeds.size()) + "칸 점화"})
	# 터지는 지뢰 집합(연쇄)
	var boom = []
	var bseen = {}
	var fizz = []
	var queue = []
	for s in seeds:
		if s.haz == "mine" and not J.t(s.removed):
			if not bseen.has(idx(s)):
				bseen[idx(s)] = 1; queue.append({"c": s, "k": 0})
		else:
			fizz.append(s)
	while queue.size() > 0:
		var e = queue.pop_front()
		boom.append(e)
		for n in neighbors(f, e.c.x, e.c.y):
			if n.haz == "mine" and not J.t(n.removed) and not J.t(n.get("sealed")) and not bseen.has(idx(n)):
				bseen[idx(n)] = 1; queue.append({"c": n, "k": e.k + 1})
	var tongs = J.t(owns(run, "tongs"))
	var moon = J.t(owns(run, "moontongs"))
	f.xOk = J.or2(f.get("xOk"), 0) + boom.filter(func(e): return e.c.mark == 1).size()
	f.xBad = J.or2(f.get("xBad"), 0) + fizz.size()
	for s in fizz:
		judgeX(run, s); s.mark = 0; s.fizzle = true
		var label = TEXT.chunk.fizzle if s.haz == "chunk" else (TEXT.fizzle.melt if (s.haz == "treasure" and CONFIG.fizzle == "melt" and not tongs) else ("" if s.haz == "treasure" else J.replace1(TEXT.fizzle.empty, "{n}", cost)))
		fx(run, {"t": "fizzle", "x": s.x, "y": s.y, "text": label})
	if CONFIG.fizzle == "melt" and not tongs:   # 불이 닿은 보물은 녹아 없어진다(칸이 열리고 주변 숫자가 준다)
		for s in fizz:
			if s.haz != "treasure": continue
			openRaw(run, s, 0); s.removed = true; s.melted = true
			d.stats.melted = J.or2(d.stats.get("melted"), 0) + 1
			emit(run, "on_blast_melt", {"x": s.x, "y": s.y})
			hazardRemoved(run, s)
			if numAt(f, s) == 0: chainFrom(run, s)
			if J.t(s.get("box")):
				f.box.state = "melted"; self.log(run, TEXT.box.melt, "bad"); fx(run, {"t": "boxMelt", "x": s.x, "y": s.y})
			else:
				self.log(run, J.replace1(TEXT.fizzle.meltName, "{name}", josa(TREASURE_NAMES[J.k(s.tier)], "이", "가")), "bad")
			if not J.t(run.get("meltSeen")):
				run.meltSeen = true; self.log(run, TEXT.fizzle.meltFirst)
	if tongs and fizz.size() > 0:   # 해체 집게: 불발 칸을 그냥 깬다(촛불 1, 점화 촛불은 돌려받음)
		if J.t(cost) and charOf(run).id != "defuser": addCandle(run, cost if (moon and boom.size() == 0) else max(0, cost - fizz.size()))   # 명인 집게: 다 불발이면 촛불이 안 들어요. 해체공은 돌려받지 않아요(R139)
		fx(run, {"t": "proc", "id": "moontongs" if moon else "tongs", "icon": "moontongs" if moon else "tongs", "label": "제값 그대로" if moon else "불발 칸 깨기"})
		for s in fizz:
			d.stats.breaks += 1
			if moon: s.fizzle = false
			resolveBreak(run, s, {"direct": true, "mark": 0})
			s.fizzle = false
	if fizz.size() > 0 and charOf(run).id == "blaster":   # 폭파공: 터뜨린 X 가운데 지뢰가 아닌 칸마다 촛불 4 더(R141)
		var bx = spendCandle(run, CONFIG.blasterMissCandle * fizz.size())
		self.log(run, J.replace1(J.replace1(TEXT.blasterMiss, "{k}", fizz.size()), "{n}", bx), "bad")
	if boom.size() == 0:
		if not tongs and not fizz.any(func(s): return J.t(s.get("melted"))):
			self.log(run, TEXT.chunk.fizzle if fizz.any(func(s): return s.haz == "chunk") else "지뢰가 아니었습니다. 촛불 " + J.str_(cost) + "만 탔습니다. 칸에 \"지뢰 아님\"이 남습니다.", "bad")
		endAct(run)
		return {"ok": true, "mines": 0}
	var bev = emit(run, "on_blast", {"mines": boom.size(), "scorch": true})
	var range_ = {}   # JS와 달리: range는 내장 함수라 range_
	var inRange = []
	for e in boom:
		var m = e.c
		judgeX(run, m); m.removed = true; m.scorch = true; m.mark = 0; openRaw(run, m, e.k)
		fx(run, {"t": "boom", "x": m.x, "y": m.y, "delay": 120 * e.k, "blast": true})
		var area = f.cells.filter(func(n): return not is_same(n, m) and cheb(n.x, n.y, m.x, m.y) <= blastR) if blastR > 1 else neighbors(f, m.x, m.y)
		for n in area:
			if not range_.has(idx(n)) and covered(n) and not bseen.has(idx(n)):
				range_[idx(n)] = 1; inRange.append({"c": n, "k": e.k})
	var scorched = 0
	for e in inRange:
		var n = e.c
		if n.mark == 1 and n.haz != "mine": f.xBad = J.or2(f.get("xBad"), 0) + 1
		if n.haz == "chunk" and not J.t(n.removed): continue   # 덩이는 단단해서 남는다
		if n.haz == "treasure" and not J.t(n.removed):
			openRaw(run, n, e.k + 1); n.removed = true
			if J.t(bev.scorch): scorched += 1
			d.stats.floorT += 1; f.treasuresDug += 1; orderEvent(run, "floorT")
			if J.t(n.get("box")):
				gainBox(run, n, {"scorch": bev.scorch})
				continue
			if n.tier == 2:
				d.stats.gems += 1; orderEvent(run, "gem")
			gainTreasure(run, n.x, n.y, CONFIG.treasureValue[J.k(n.tier)], {"tier": n.tier, "scorch": bev.scorch})
		elif not liveHaz(n):
			openRaw(run, n, e.k + 1); run.act.gravel += cellRes(n); run.act.chainCount += 1
	for e in boom:
		d.stats.blastMines += 1
		emit(run, "on_blast_mine", {"x": e.c.x, "y": e.c.y, "n": boom.size()})
		orderEvent(run, "blastMine")
	run.stats.blastMines = J.or2(run.stats.get("blastMines"), 0) + boom.size()   # 발파로 터뜨린 지뢰(목수 열기, 판을 넘어 모아요)
	if boom.size() >= 3: orderEvent(run, "blastChain")
	if scorched == 0: orderEvent(run, "cleanBlast")   # 그을린 발파는 세지 않을 뿐 실패는 아니다
	# 열린 칸과 지뢰 주변 숫자로 와르르
	for e in boom: hazardRemoved(run, e.c)
	for e in inRange:
		if e.c.cover == "open" and not J.t(e.c.haz) and numAt(f, e.c) == 0: chainFrom(run, e.c)
	self.log(run, "지뢰 " + J.str_(boom.size()) + "개를 터뜨렸습니다." + ((" 보물 " + J.str_(scorched) + "개가 그을려 반값이 됐습니다.") if scorched != 0 else "") + ((" 불발 " + J.str_(fizz.size()) + "칸.") if (fizz.size() > 0 and not tongs) else ""), "good")
	run.act.stop = CONFIG.fx.mineStop
	endAct(run)
	return {"ok": true, "mines": boom.size(), "scorched": scorched}

# 목수 버팀목(prop)과 화약 장수 화약 캐기(powder): X 칸 하나만 다뤄요. 지뢰면 터지지 않고 숫자에서 빠지며 주변은 열지 않아요(01 15.6)
func xSkill(run, c, cost, kind):
	var d = run.d
	var f = d.floor
	var ch = charOf(run)
	if J.t(run.get("record")):
		if classify(run, c) == "knownM": d.rec.blastSure += 1
		else: d.rec.blastBet += 1
	beginAct(run, c.x, c.y)
	spendCandle(run, cost)
	d.stats.hits += 1
	emit(run, "on_ignite", {"x": c.x, "y": c.y, "cost": cost, "skill": kind})   # 캐릭터의 X 칸 동작도 발파 한 번으로 셉니다
	run.act.stop = CONFIG.fx.breakStop
	fx(run, {"t": "break", "x": c.x, "y": c.y})
	if kind == "prop":   # 목수: 칸을 묻고 기둥을 세워요. 무엇이 있었는지 알리지 않아요(R141)
		c.mark = 0; c.sealed = true
		self.log(run, TEXT.skill.prop)
		endAct(run)
		return {"ok": true, "mines": 0, "skill": kind, "sealed": true}
	if c.haz == "mine" and not J.t(c.removed):
		f.xOk = J.or2(f.get("xOk"), 0) + 1
		openRaw(run, c, 0)   # 맞은 X로 채점돼요
		c.removed = true
		hazardRemoved(run, c)   # 숫자만 줄어요
		if kind == "powder":
			self.log(run, TEXT.skill.powder, "good")
			gainTreasure(run, c.x, c.y, J.or2(ch.get("powderValue"), 10), {"powder": true, "tier": 1, "label": "화약"})   # 시세·콤보는 보물처럼 붙고, 콤보도 올라요
			run.act.stop = max(run.act.stop, CONFIG.fx.treasureStop)
		else:
			self.log(run, TEXT.skill.prop, "good")
		endAct(run)
		return {"ok": true, "mines": 1, "skill": kind}
	f.xBad = J.or2(f.get("xBad"), 0) + 1
	if kind == "powder":   # 화약을 잘못 다뤄 다쳐요(터지지는 않아요). 콤보는 그대로
		d.hp = max(0, d.hp - 1)
		emit(run, "on_hurt", {"damage": 1, "x": c.x, "y": c.y})
		fx(run, {"t": "hurt", "x": c.x, "y": c.y})
		self.log(run, TEXT.skill.powderMiss, "bad")
	if c.haz == "chunk":   # 큰 덩이 칸은 단단해서 그대로예요. X만 지워요
		judgeX(run, c); c.mark = 0
		if kind == "prop": self.log(run, TEXT.skill.propChunk)
		endAct(run)
		return {"ok": true, "mines": 0, "skill": kind}
	var t = c.haz == "treasure" and not J.t(c.removed)
	openRaw(run, c, 0)   # 틀린 X로 채점돼요. 칸은 열려요
	if t:   # 그 칸의 보물은 묻히거나(목수) 녹아요(화약 장수)
		c.removed = true; c.melted = true
		d.stats.melted = J.or2(d.stats.get("melted"), 0) + 1
		var nm = "옛 연장함" if J.t(c.get("box")) else TREASURE_NAMES[J.k(c.tier)]
		if J.t(c.get("box")): f.box.state = "melted"
		fx(run, {"t": "boxMelt" if J.t(c.get("box")) else "fizzle", "x": c.x, "y": c.y})
		self.log(run, J.replace1(TEXT.skill.propBury if kind == "prop" else TEXT.skill.powderMelt, "{name}", josa(nm, "이", "가")), "bad")
		hazardRemoved(run, c)
	else:
		run.act.gravel += cellRes(c)
		if kind == "prop": self.log(run, TEXT.skill.propEmpty)
	if numAt(f, c) == 0: chainFrom(run, c)
	endAct(run)
	return {"ok": true, "mines": 0, "skill": kind}

func useCons(run, slot, tx = null, ty = null):
	var d = run.d
	if not canAct(run): return {"ok": false}
	var a = J.g(run.cons, slot)
	if a == null: return {"ok": false}
	var ok = false
	if a.id == "match":
		if not J.t(d.embersOn):
			self.log(run, "성냥은 촛불이 꺼진 뒤에만 켤 수 있습니다.")
			return {"ok": false}
		addCandle(run, CONFIG.matchCandle)
		self.log(run, "성냥 묶음. 촛불 +" + J.str_(CONFIG.matchCandle) + ". 다시 불이 붙었습니다.")
		ok = true
	elif a.id == "powder":
		var t = {"x": tx, "y": ty} if tx != null else {"x": d.px + d.face.dx, "y": d.py + d.face.dy}
		var r = ignite(run, t.x, t.y, true)
		ok = r.ok
	if J.t(ok):
		a.n -= 1
		if a.n <= 0: run.cons.remove_at(slot)
	return {"ok": ok}

# 빠르게(godot/PORTING.md '속도'): 넓게 찾기를 칸 번호 줄과 배열로(찾는 차례는 JS와 같아요). walkable 은 풀어 썼어요
func pathTo(run, tx, ty) -> Variant:
	var d = run.d
	var f = d.floor
	var cells: Array = f.cells
	var start = cellAt(f, d.px, d.py)
	var blocked: bool = f.get("stair") != null and J.t(f.stair.get("blocked"))
	var prev := PackedInt32Array()   # -2: 아직 안 봄
	prev.resize(N)
	prev.fill(-2)
	var s0: int = idx(start)
	var q := PackedInt32Array([s0])
	var qi := 0
	prev[s0] = -1
	while qi < q.size():
		var ci: int = q[qi]
		qi += 1
		if CX[ci] == tx and CY[ci] == ty:
			var p = []
			var k = ci
			while k != -1:
				p.push_front(k); k = prev[k]
			return p
		for j in NB8[ci]:
			if prev[j] != -2: continue
			var n = cells[j]
			if (n.cover == "open" or J.t(n.get("sealed"))) and not (J.t(n.get("stair")) and blocked):   # walkable(f, n)
				prev[j] = ci; q.append(j)
	return null

func travelTo(run, x, y):
	if not canAct(run): return {"ok": false}
	var p = pathTo(run, x, y)
	if p == null: return {"ok": false}
	var d = run.d
	if p.size() >= 2:
		var a = p[p.size() - 2]
		var b = p[p.size() - 1]
		d.face = {"dx": sgn(b % W - a % W), "dy": sgn(floori(J.div(b, W)) - floori(J.div(a, W)))}
	d.px = x; d.py = y
	return {"ok": true, "steps": p.size() - 1}

func approach(run, x, y):
	if not canAct(run): return {"ok": false}
	var d = run.d
	var f = d.floor
	if cheb(d.px, d.py, x, y) == 1:
		d.face = {"dx": sgn(x - d.px), "dy": sgn(y - d.py)}
		return {"ok": true, "steps": 0}
	var cells: Array = f.cells
	var start = cellAt(f, d.px, d.py)
	var blocked: bool = f.get("stair") != null and J.t(f.stair.get("blocked"))
	var seen := PackedByteArray()   # 빠르게: pathTo 와 같이 칸 번호로
	seen.resize(N)
	seen.fill(0)
	var s0: int = idx(start)
	var q := PackedInt32Array([s0])
	var qi := 0
	seen[s0] = 1
	while qi < q.size():
		var ci: int = q[qi]
		qi += 1
		var c = cells[ci]
		if cheb(c.x, c.y, x, y) == 1:
			d.px = c.x; d.py = c.y; d.face = {"dx": sgn(x - c.x), "dy": sgn(y - c.y)}
			return {"ok": true}
		for j in NB8[ci]:
			if seen[j] != 0: continue
			var n = cells[j]
			if (n.cover == "open" or J.t(n.get("sealed"))) and not (J.t(n.get("stair")) and blocked):   # walkable(f, n)
				seen[j] = 1; q.append(j)
	return {"ok": false}

func onStair(run) -> bool:
	var d = run.d
	if d == null or d.get("floor") == null or d.floor.get("stair") == null or J.t(d.floor.stair.get("blocked")): return false
	return d.px == d.floor.stair.x and d.py == d.floor.stair.y and J.t(d.floor.stair.found)

func travelCost(run, depth):
	return J.num(max(1, CONFIG.travelBase + depth - (1 if J.t(gang(run, "deep")) else 0) + keepSum(run, "travel") + J.or2(gradePen(run).get("stair"), 0)))

# 이번에 내려가면 드는 촛불(계단 표처럼 도구가 바꾼 값). preview라 도구 상태는 그대로예요
func descendCost(run, depth):
	var c = travelCost(run, depth)
	if run.d == null: return c
	return emit(run, "on_descend_cost", {"depth": depth, "cost": c, "preview": true}).cost

# 갈림길(R3): 다음 층 광맥 둘 중 하나. 가끔 샘·상인 방
func forkOptions(run, depth):
	var d = run.d
	var rng = J.rngFrom(J.hashSeed([run.seed, run.day, depth, 9]))
	d.forkCount += 1
	# JS: d.chunkSpec && d.chunkSpec.depth === depth && !d.chunkDone (값 그대로)
	var chunkHere
	if not J.t(d.get("chunkSpec")): chunkHere = d.get("chunkSpec")
	elif not J.eq(d.chunkSpec.depth, depth): chunkHere = false
	else: chunkHere = not J.t(d.chunkDone)
	var opts
	var tl = TUTORIAL.later.get(J.str_(run.day) + "-" + J.str_(depth)) if J.t(run.get("tutorial")) else null
	var tf = TUTORIAL.floors.get(J.k(depth))
	if J.t(run.get("tutorial")) and run.day == 1 and tf != null and tf.get("options") != null: opts = tf.options.duplicate()
	elif tl != null and tl.get("options") != null: opts = tl.options.duplicate()
	else:
		var PL = poolList(run)
		var pool = CHUNK_RULES.filter(func(r): return not J.t(PL) or J.has(PL, r)) if J.t(chunkHere) else rulePoolFor(run, depth, twinDay(run))
		if pool.size() == 0: pool = CHUNK_RULES.duplicate()   # 덩이 층에 맞는 광맥이 풀에 없으면 덩이 층 광맥 셋에서
		if J.t(chunkHere) and J.t(twinDay(run)): pool = pool.filter(func(r): return not (J.t(CONFIG.twinBoth) and r == "lonely"))
		opts = drawRules(pool, rng, 2)
	# 갈림길 덤(R42): 카드마다 하나. 그날 방이 붙는 갈림길이면 한 장의 덤이 샘·상인 방
	var room = d.roomForks.get(J.k(d.forkCount))
	var bpool = shuffle(CONFIG.forkBonus.pool.duplicate(), rng)
	var fixedB = tf.get("bonus") if (J.t(run.get("tutorial")) and run.day == 1 and tf != null) else null
	var list = []
	for i in opts.size():
		var r = opts[i]
		var b = null
		if not J.t(feat("forkBonus")): b = null
		elif J.t(fixedB): b = fixedB.get(r)
		else: b = J.g(bpool, i % bpool.size()) if bpool.size() > 0 else null
		list.append({"kind": "floor", "rule": r, "depth": depth, "chunk": chunkHere, "bonus": b})
	if J.t(room) and not J.t(chunkHere) and list.size() > 0: list[floori(rng.call() * list.size())].bonus = room
	for o in list: o.est = floorEstimate(run, depth, o.rule, o.bonus)
	return list

func descend(run, optIdx):
	if not canAct(run) or J.t(run.d.embersOn): return {"ok": false}
	var d = run.d
	var f = d.floor
	if not onStair(run): return {"ok": false}
	var o = J.g(f.get("forkOptions"), optIdx)
	if o == null: return {"ok": false}
	var cost = descendCost(run, o.depth)
	if d.candle < cost:
		self.log(run, "촛불이 모자랍니다. 지하 " + J.str_(o.depth) + "층까지 촛불 " + J.str_(cost) + ".")
		return {"ok": false, "short": true}
	if f.get("chunk") != null and not J.t(f.chunk.done) and f.chunk.dug > 0: d.lastLeftChunk = true
	cost = emit(run, "on_descend_cost", {"depth": o.depth, "cost": cost, "preview": false}).cost
	spendCandle(run, cost)
	emit(run, "on_descend", {"depth": o.depth, "cost": cost})   # 계단을 내려갔음(계단 표, 깊은 주머니)
	emit(run, "on_floor_leave", {"depth": f.depth, "reason": "descend"})
	judgeFloorX(run)
	var roomKind = o.kind if o.kind != "floor" else (o.bonus if (o.get("bonus") == "spring" or o.get("bonus") == "merchant") else null)
	if not J.t(roomKind):
		self.log(run, "지하 " + J.str_(o.depth) + "층 · " + RULES[o.rule].name + ".")
		enterFloor(run, o.depth, o.rule, d.px, d.py, o.bonus)
	else:   # 덤 '가는 길에 샘·상인 방': 방에 들렀다가 카드의 광맥 층으로(01 8.3)
		run.room = {"kind": roomKind, "next": o.depth, "rule": o.rule if o.kind == "floor" else "plain", "x": d.px, "y": d.py, "serviced": false}
		if roomKind == "merchant":
			run.room.stock = pickStock(run, 3, 1, true, J.rngFrom(J.hashSeed([run.seed, run.day, o.depth, 0x4d455243])))
			run.room.sold = {}
		run.phase = "room"
		self.log(run, "샘이 있는 방입니다." if roomKind == "spring" else "상인 방입니다. 상인 심 씨가 물건을 펼쳐 놓았습니다.")
	if d.candle <= 0 and run.phase == "mine":
		beginAct(run, d.px, d.py); endAct(run)
	return {"ok": true, "kind": J.or2(roomKind, "floor")}

func springChoose(run, kind):
	if run.phase != "room" or run.room.kind != "spring": return {"ok": false}
	var d = run.d
	if kind == "hp":
		if d.hp >= d.hpMax: return {"ok": false, "full": true}
		d.hp = min(d.hpMax, d.hp + CONFIG.spring.hp)
		self.log(run, "샘물을 마셨습니다. 체력 +1.")
	else:
		addCandle(run, CONFIG.spring.candle)
		self.log(run, "심지를 말렸습니다. 촛불 +" + J.str_(CONFIG.spring.candle) + ".")
	return leaveRoom(run)

func merchantService(run):
	var S = CONFIG.shop.merchantService
	if run.phase != "room" or run.room.kind != "merchant" or J.t(run.room.serviced) or run.cash < servicePrice(run): return {"ok": false}
	run.cash -= servicePrice(run); run.room.serviced = true; addCandle(run, S.candle)
	self.log(run, "촛불 손질. 촛불 +" + J.str_(S.candle) + ".")
	return {"ok": true}

func leaveRoom(run):
	if run.phase != "room": return {"ok": false}
	var r = run.room
	run.room = null; run.phase = "mine"
	self.log(run, "지하 " + J.str_(r.next) + "층 · " + RULES[J.or2(r.get("rule"), "plain")].name + ".")
	enterFloor(run, r.next, J.or2(r.get("rule"), "plain"), r.x, r.y)
	return {"ok": true}

func returnUp(run):
	if run.phase != "mine" and run.phase != "room": return {"ok": false}
	if run.phase == "room":
		run.room = null; run.phase = "mine"
	self.log(run, ("버린 촛불 " + J.str_(run.d.candle) + " · 금고 +" + fmt(run.d.pocket)) if run.d.candle > 0 else ("올라왔습니다. 금고 +" + fmt(run.d.pocket)))   # 02 6.8 (숫자 뒤 조사 없음)
	endDay(run, "return")
	return {"ok": true}

# ---------- 주문 ----------
func orderEvent(run, kind, data = null):
	var o = run.get("order")
	if o == null or J.t(o.get("done")) or J.t(o.get("failed")) or run.d == null: return
	var d = run.d
	var id = o.id
	var def = ORDER_BY_ID[id]
	var inc = 0
	var setTo = null
	if id == "blast4" and kind == "blastMine": inc = 1
	if id == "chain3" and kind == "blastChain": inc = 1
	if id == "clean3" and kind == "cleanBlast": inc = 1
	if id == "streak3" and kind == "streak":
		var lv = J.g(CONFIG.streakLadder, d.streak)   # JS: 범위 밖이면 undefined >= 3 → 거짓
		if lv != null and lv >= 3: inc = 1
	if id == "deepStreak" and kind == "depth" and data.depth >= 4 and streakMult(run) >= 2: inc = 1
	if id == "chalkO" and kind == "chalkO": inc = 1
	if id == "bigNum" and kind == "bigNum": inc = 1
	if id == "chain20" and kind == "chain20": inc = 1
	if id == "floor5" and kind == "floorT": setTo = d.stats.floorT
	if id == "xRight" and kind == "xJudge":
		if J.t(data.get("bad")):
			o.failed = true
			return
		inc = J.or2(data.get("ok"), 0)
	if id == "reach5" and kind == "depth" and data.depth >= 5: inc = 1
	if id == "noProbe" and kind == "noProbeT": setTo = d.stats.noProbeT
	if id == "emberT" and kind == "emberT": inc = 1
	if id == "gems2" and kind == "gem": inc = 1
	if id == "noMine" and kind == "dayEnd" and d.stats.dugT >= 4: inc = 1   # 치기로 지뢰를 안 터뜨리고 보물 4개 이상(쓰러지면 실패)
	if id == "keep20" and kind == "dayEnd" and data.reason == "return" and data.candle > 20 and data.depth >= 4: inc = 1
	if setTo != null: o.prog = max(o.prog, setTo)
	else: o.prog += inc
	if o.prog >= def.goal: completeOrder(run)

func orderPocket(run, v) -> int:   # 주문 주머니 보상에도 시세가 붙는다(01 11.3)
	return floori(v * stage(run).valueMul)

func orderFail(run, id) -> void:
	if run.get("order") != null and run.order.id == id and not J.t(run.order.get("done")): run.order.failed = true

# 분필 X 채점(01 3.6): 정체가 밝혀질 때. 두드려 보기가 그어 준 X, 첫 판에 미리 그어 둔 X는 '내가 그은 X'가 아니다
func judgeX(run, c) -> void:
	if c.mark != 1 or J.t(c.get("givenX")) or run.d == null: return
	var ok = c.haz == "mine"
	if ok: run.d.xOk += 1
	else: run.d.xBad += 1
	var f = run.d.get("floor")
	if f != null:   # 층마다 채점한 X(화약 장수 열기)
		if ok: f.xjOk = J.or2(f.get("xjOk"), 0) + 1
		else: f.xjBad = J.or2(f.get("xjBad"), 0) + 1
	orderEvent(run, "xJudge", {"ok": 1} if ok else {"bad": 1})

func judgeFloorX(run) -> void:
	var f = run.d.get("floor") if run.d != null else null
	if f == null: return
	for c in f.cells:
		if c.cover != "open" and c.mark == 1:
			judgeX(run, c); c.givenX = true
	if not J.t(f.get("xjDone")) and J.or2(f.get("xjOk"), 0) >= 10 and not J.t(f.get("xjBad")):   # 한 층에서 X 열 번을 모두 맞힘
		f.xjDone = true
		run.stats.xFloor10 = J.or2(run.stats.get("xFloor10"), 0) + 1

func completeOrder(run) -> void:
	var o = run.order
	var def = ORDER_BY_ID[o.id]
	var R = def.reward
	var d = run.d
	o.done = true; o.prog = def.goal
	var txt = ""
	if J.t(R.get("pocket")):
		var pk = orderPocket(run, R.pocket)
		d.pocket += pk; d.pocketLines.order += pk; txt = "주머니 +" + J.str_(pk)
		fx(run, {"t": "gain", "x": d.px, "y": d.py, "base": pk, "mult": 1, "bonus": 0, "total": pk, "label": "주문", "order": true})
	if J.t(R.get("candle")):
		addCandle(run, R.candle); txt = "촛불 +" + J.str_(R.candle)
	if J.t(R.get("cons")):
		var got = giveCons(run, R.cons, R.n)
		txt = TOOL_BY_ID[R.cons].name + " " + J.str_(got) + "개"
	self.log(run, "주문 달성: " + def.text + " → " + txt, "good")
	fx(run, {"t": "order", "text": txt})

func giveCons(run, id, n) -> int:
	var got = 0
	for k in n:
		var s = consSlotFor(run, id)
		if s < 0: break
		if s == run.cons.size(): run.cons.append({"id": id, "n": 0})
		run.cons[s].n += 1; got += 1
	return got

func consSlotFor(run, id) -> int:
	for i in run.cons.size():
		if run.cons[i].id == id and run.cons[i].n < CONFIG.shop.stack: return i
	return run.cons.size() if run.cons.size() < CONFIG.shop.consSlots else -1

# ---------- 하루 끝 / 정산 / 납부 ----------
func endDay(run, reason):
	var d = run.d
	if run.phase == "settle": return
	d.endReason = reason
	judgeFloorX(run)
	if reason != "collapse": orderEvent(run, "dayEnd", {"reason": reason, "candle": d.candle, "depth": d.floor.depth})
	emit(run, "on_floor_leave", {"depth": d.floor.depth, "reason": reason})
	emit(run, "on_day_end", {"reason": reason})
	var lossRate = 0
	if reason == "collapse":
		if J.t(gradePen(run).get("collapseAll")): lossRate = 1
		elif J.t(gang(run, "idle")): lossRate = 0.25
		elif keepWith(run, "collapseLoss") != null: lossRate = keepWith(run, "collapseLoss").collapseLoss
		else: lossRate = CONFIG.collapseLoss
	var lost = floori(d.pocket * lossRate)
	var gross = d.pocket
	var net = gross - lost
	if reason == "collapse": run.stats.collapses += 1
	var vl = d.get("vaultLines")
	if vl == null: vl = []
	var vaultDay = 0   # 낮에 금고로 바로 들어간 돈(광차, 깊은 주머니)
	for q in vl: vaultDay += q.n
	var before = run.cash - vaultDay
	run.cash += net; run.stats.earned += net
	emit(run, "on_night", {"reason": reason, "lost": lost, "net": net, "depth": d.floor.depth})   # 밤: 주머니가 금고로 들어간 뒤
	var pay = paymentFor(run.day, run)
	var quote = null
	# 처음 쓰러진 날에 '또 자네군', 잃은 게 없는데 '반만 받겠네'·'{n} 받았네'가 나오지 않게
	var colPool = []
	for i in TEXT.collapse.size():
		var keepIt = true
		if i == 0: keepIt = run.stats.collapses > 1 and J.eq(lossRate, CONFIG.collapseLoss) and lost > 0
		elif i == 2: keepIt = lost > 0
		if keepIt: colPool.append(TEXT.collapse[i])
	if reason == "collapse":
		var qsrc
		if J.t(d.embersOn): qsrc = TEXT.collapseEmber
		else: qsrc = pick(colPool, J.rngFrom(J.hashSeed([run.seed, run.day, 0x434f4c])))
		quote = J.replace1(qsrc, "{n}", fmt(lost))
	var np = nextPayment(run)
	var line = ""
	if np != null:
		var short = np.amount - run.cash
		if J.t(d.get("chunkSpec")) and not J.t(d.chunkDone) and (J.t(d.get("lastLeftChunk")) or (d.floor.get("chunk") != null and d.floor.chunk.dug > 0)): line = TEXT.dayEnd.chunkLeft
		elif d.stats.emberT > 0: line = J.replace1(TEXT.dayEnd.emberT, "{n}", d.stats.emberT)
		elif short <= 0: line = J.replace1(TEXT.dayEnd.over, "{pay}", np.name)
		elif np.day == run.day + 1: line = J.replace1(TEXT.dayEnd.eve, "{short}", fmt(short))
		else: line = J.replace1(J.replace1(J.replace1(TEXT.dayEnd.normal, "{n}", fmt(net)), "{pay}", np.name), "{short}", fmt(short))
		if np.day == run.day and pay != null: line = ""
	run.history.append({"day": run.day, "income": net, "gross": gross, "collapsed": reason == "collapse", "depth": d.stats.depth, "stats": d.stats, "reason": reason,
		"candleLeft": d.candle, "rec": J.assign({}, [d.rec]) if J.t(run.get("record")) else null})
	run.settle = {"day": run.day, "reason": reason, "lines": J.assign({}, [d.pocketLines]), "vault": vl.duplicate(), "gross": gross, "lost": lost, "net": net, "before": before, "after": run.cash,
		"quote": quote, "line": line, "floors": d.floorsVisited.duplicate(), "ember": d.embersOn, "chunkDone": d.chunkDone, "payDay": pay != null}
	run.phase = "settle"
	run.room = null

func afterSettle(run):
	if run.phase != "settle" or J.t(run.get("boxOffer")): return {"ok": false}
	var pay = paymentFor(run.day, run)
	if pay != null:
		var i = paymentIndex(pay, run)
		var ok = run.cash >= pay.amount
		var grace = 0
		if not ok and J.t(run.get("tutorial")) and i == 1 and not J.t(run.get("graceUsed")) and J.g(pays(run), 1) != null:   # 첫 판 첫 도장만: 모자란 돈을 두 번째 도장에 얹고 찍어 줘요(이자 없음)
			grace = pay.amount - run.cash; run.graceUsed = true; run.cash += grace; pays(run)[1].amount += grace; ok = true
		var P = {"idx": i, "name": pay.name, "amount": pay.amount, "ok": ok, "before": run.cash - grace, "short": max(0, pay.amount - run.cash), "grace": grace}
		run.payment = P
		run.phase = "payment"
		if ok: completePay(run)
		elif J.t(canRescue(run)):   # 오늘 밤 안에 도구를 팔거나 심 씨에게 빌려 채울 수 있어요
			P.pending = true; P.quote = J.replace1(TEXT.short.quote, "{short}", fmt(P.short))
		else: failPay(run)
		return {"ok": true, "payment": true}
	openShop(run)
	return {"ok": true}

# 도장 찍기(금고가 넉넉할 때). 모자랐다가 채운 경우에도 여기로 와요
func completePay(run):
	var P = run.payment
	var i = P.idx
	var pay = pays(run)[i - 1]
	var rng = J.rngFrom(J.hashSeed([run.seed, run.day, 3]))
	P.ok = true; P.pending = false; P.before = run.cash; P.short = 0
	run.cash -= pay.amount; run.paid += pay.amount; run.stamps += 1
	P.after = run.cash
	var mulNext = stage(run).valueMul   # 도장이 찍힌 뒤의 시세(내일부터)
	P.quote = J.replace1(J.replace1(J.replace1(pick(payText(run, i).ok, rng), "{amt}", fmt(pay.amount)), "{left}", fmt(run.cash)), "{mul}", mulNext)
	var np = J.g(pays(run), i)
	if np != null:
		var mp = run.mutationPlan.get(J.k(np.day))
		var muts = (mp if J.t(mp) else []).duplicate()
		P.next = {"name": np.name, "amount": np.amount, "day": np.day, "mutations": muts}
		var s1 = J.replace1(J.replace1(TEXT.payFixed.stamp2, "{n}", run.stamps), "{change}", stageChangeText(run)) if is5(run) else J.replace1(J.replace1(TEXT.payFixed.stamp, "{n}", run.stamps), "{mul}", mulNext)
		var tpl = TEXT.payFixed.next2 if muts.size() > 1 else (TEXT.payFixed.next1 if muts.size() > 0 else TEXT.payFixed.next0)
		var s2 = J.replace1(J.replace1(J.replace1(tpl, "{name}", stampNames(run)[i]), "{amt}", fmt(np.amount)), "{day}", np.day)
		P.fixed = [s1, s2]
		if J.t(P.get("loanTaken")): P.fixed.append(J.replace1(TEXT.short.loanLine, "{n}", fmt(P.loanTaken)))
		if J.t(P.get("grace")):
			P.fixed.append(J.replace1(TEXT.grace.line, "{n}", fmt(P.grace)))
			P.quote = J.replace1(TEXT.grace.quote, "{n}", fmt(P.grace))
	return {"ok": true}

func failPay(run) -> void:
	var P = run.payment
	var rng = J.rngFrom(J.hashSeed([run.seed, run.day, 3]))
	P.ok = false; P.pending = false; P.short = max(0, P.amount - run.cash); P.before = run.cash; P.after = run.cash
	P.quote = J.replace1(pick(payText(run, P.idx).fail, rng), "{short}", fmt(P.short))

# 심 씨 급전: 한 계약에 한 번, 마지막 도장은 안 돼요. 모자란 돈을 받고 다음 도장에 1.5배를 함께 내요
func loanInfo(run) -> Variant:
	var P = run.get("payment")
	if not J.t(feat("loan")) or P == null or not J.t(P.get("pending")): return null
	var short = max(0, P.amount - run.cash)
	return {"short": short, "repay": ceili(short * CONFIG.relic.loanMul / 10.0) * 10, "used": run.get("loanUsed"), "last": P.idx >= pays(run).size(),
		"ok": not J.t(run.get("loanUsed")) and P.idx < pays(run).size() and short > 0}

func canRescue(run) -> bool:
	var P = run.payment
	var sellable = J.t(feat("toolSell")) and run.owned.any(func(id): return J.t(canRemove(run, id, false)))
	var loan = J.t(feat("loan")) and not J.t(run.get("loanUsed")) and P.idx < pays(run).size()
	return sellable or loan

func takeLoan(run):
	var L = loanInfo(run)
	if L == null or not L.ok: return {"ok": false}
	var P = run.payment
	run.cash += L.short; run.loanUsed = true
	var np = pays(run)[P.idx]
	np.amount += L.repay
	run.loan = {"amount": L.repay, "day": np.day}; P.loanTaken = L.repay
	self.log(run, J.replace1(TEXT.short.loanLine, "{n}", fmt(L.repay)))
	completePay(run)
	return {"ok": true, "repay": L.repay}

func payNow(run):   # 도구를 팔아 금고가 찼으면 도장을 찍어요
	var P = run.get("payment")
	if run.phase != "payment" or P == null or not J.t(P.get("pending")) or run.cash < P.amount: return {"ok": false}
	return completePay(run)

func afterPayment(run):
	if run.phase != "payment": return {"ok": false}
	var P = run.payment
	if J.t(P.get("pending")):
		if run.cash >= P.amount: completePay(run)
		else:
			failPay(run)
			return finish(run, J.t(run.get("endless")))
	if not J.t(P.ok): return finish(run, true) if J.t(run.get("endless")) else finish(run, false)   # 끝없는 갱에서 못 내면 거기까지(이미 완납한 판)
	if J.t(run.get("endless")): addEndlessPay(run)
	elif run.day >= CONFIG.days or run.stamps >= pays(run).size(): return finish(run, true)
	if J.t(feat("stampReward")) and not J.t(gradePen(run).get("noGift")):   # 도장 선물: 셋 중 하나 또는 금고 돈(등급 8부터 없음)
		run.giftOpts = rewardOpts(run)
		var cashArr = CONFIG.stampReward.cash
		run.giftCash = J.or2(J.g(cashArr, mini(run.stamps, cashArr.size()) - 1), 0) * (CONFIG.giftWrapMul if J.t(owns(run, "giftwrap")) else 1)   # 선물 보자기: 금고 돈 두 배
		run.giftDone = false; run.giftNext = "shop"; run.giftKind = "stamp"; run.phase = "gift"
		return {"ok": true, "reward": true}
	openShop(run)
	return {"ok": true}

# ======== 23_c4_shop_misc.gd ========
# ---- core.js 3231~3776: 미리 다 갚기, 끝없는 갱, 상점, 도구 넣고 빼기, 판 위 옛 연장함, 소모품, 누르는 도구,
# 합친 도구, 도 씨 평상, 디버그. JS를 한 줄씩 옮겼어요(godot/PORTING.md) ----

# 모듈 수준 변수(JS 3472, 3557, 3642)
var CONS_BY_ID := {}
var sureCache := {"f": null, "key": "", "list": []}
const BACK := 0x4241434b

func _initC4() -> void:
	CONS_BY_ID = {}
	for k in CONSUMABLES: CONS_BY_ID[k.id] = k
	sureCache = {"f": null, "key": "", "list": []}

# ---------- 미리 다 갚기(R154) ----------
# 밤 상점에서, 금고가 남은 도장 값을 모두 덮을 때만. 남은 도장을 오늘 날짜로 한꺼번에 찍고 판을 끝내요(끝없는 갱으로 이어 갈 수 있음)
func payOffInfo(run):
	if run.phase != "shop" or J.t(run.get("endless")) or J.t(run.get("tutorial")): return null
	var rest: Array = pays(run).slice(run.stamps)
	if rest.size() == 0: return null
	var total = 0
	for p in rest: total += p.amount
	return {"total": total, "count": rest.size(), "ok": run.cash >= total, "daysLeft": max(0, CONFIG.days - run.day)}

func payOff(run):
	var I = payOffInfo(run)
	if I == null or not I.ok: return {"ok": false}
	var P: Array = pays(run)
	run.cash -= I.total
	for i in range(run.stamps, P.size()): P[i].day = run.day   # 오늘 찍은 것으로. 끝없는 도장은 오늘부터 3일마다
	run.stamps = P.size(); run.loan = null
	run.payment = {"ok": true, "pending": false, "idx": P.size(), "amount": I.total, "short": 0, "early": true}
	run.paidOff = {"day": run.day, "daysLeft": I.daysLeft, "total": I.total, "count": I.count}
	finish(run, true)
	run.final.early = run.paidOff
	return {"ok": true, "final": true, "total": I.total}

# ---------- 끝없는 갱 ----------
func addEndlessPay(run) -> void:   # 다음 끝없는 도장: 3일 뒤, 직전 도장의 1.5배
	var P: Array = pays(run)
	var last = P[P.size() - 1]
	var E = CONFIG.endless
	if last.day > run.day: return
	P.append({"day": last.day + E.every, "name": TEXT.endless.name, "amount": J.round_(last.amount * E.mul / float(E.round)) * E.round, "endless": true})

func continueEndless(run):   # 마지막 도장을 찍은 판만. 판 끝 화면에서 고르면 날이 이어져요
	if run.phase != "final" or run.get("final") == null or not J.t(run.final.success) or J.t(run.get("endless")) or J.t(run.get("tutorial")): return {"ok": false}
	run.endless = {"from": run.day}
	run.final = null; run.phase = "payment"
	addEndlessPay(run)
	self.log(run, TEXT.endless.begin, "good")
	return afterPayment(run)

func endlessMines(run):
	var E = CONFIG.endless
	return min(E.minesMax, max(0, run.stamps - 5) * E.minesPerStamp) if J.t(run.get("endless")) else 0

# 계약 해지 화면 비교 한 줄(02 6.2): 해지된 납부 구간의 수입과 그 납부를 낸 판의 평균
func voidCompare(run, P) -> String:
	var PP: Array = pays(run)
	var i = P.idx if (P != null and J.t(P.get("idx"))) else mini(PP.size(), run.stamps + 1)
	var from = 1 if J.eq(i, 1) else PP[i - 2].day + 1
	var to = PP[i - 1].day
	var inc = 0
	for h in run.history:
		if h.day >= from and h.day <= to: inc += h.income
	var name = stampNames(run)[i - 1]
	var avg = J.or2(CONFIG.voidCompare.get(J.k(i)), 0)
	var line: String = J.str_(from) + "~" + J.str_(to) + "일째 수입 " + fmt(inc) + " · " + J.str_(name) + "을 찍은 계약의 평균 " + fmt(avg)
	if i >= 2 and i < PP.size():
		var nPaid := 0
		for k in run.paidFor.keys():
			if run.paidFor[k] > 0: nPaid += 1
		line += " · 산 도구 " + J.str_(nPaid) + "개"
	if J.eq(i, PP.size()): line += " · 큰 덩이 " + J.str_(J.or2(run.stats.get("chunks"), 0)) + "개"
	return line

func finish(run, success):
	var rng = J.rngFrom(J.hashSeed([run.seed, 99]))   # JS에서도 쓰지 않아요(그대로 둠)
	var P = run.get("payment")
	var body = null
	if not success:
		var src := [TEXT.voidBody[0], TEXT.voidBody[1] if run.stamps > 0 else null, TEXT.voidBody[2]]
		body = []
		for s in src:
			if not J.t(s): continue
			body.append(J.replace1(J.replace1(J.replace1(J.replace1(s, "{day}", run.day), "{short}", fmt(P.short if P != null else 0)), "{n}", run.stamps), "{total}", pays(run).size()))
	run.final = {"success": success, "score": run.cash if success else 0, "cash": run.cash, "stamps": run.stamps, "day": run.day,
		"endless": {"day": run.day, "stamps": max(0, run.stamps - 5)} if J.t(run.get("endless")) else null,
		"short": P.short if P != null else 0,
		"compare": null if success else voidCompare(run, P),
		"body": body}
	run.phase = "final"
	return {"ok": true, "final": true}

# ---------- 상점 ----------
func pickStock(run, nTools, nCons, merchant, rng) -> Array:   # 상점 진열: (시드, 날, 다시 보기 횟수)로 따로 뽑아 내 플레이에 흔들리지 않아요
	var avail: Array = toolPool(run).filter(func(t): return t.kind == "passive" and not J.t(owns(run, t.id)))
	var tools := []   # 희귀도 가중치로 겹치지 않게 뽑는다(05 5.1)
	while tools.size() < nTools and avail.size() > 0:
		var k = weightedIdx(rng, avail.map(func(t): return J.or2(CONFIG.shop.rarityWeight.get(t.rarity), 1)))
		tools.append(avail[k].id); avail.remove_at(k)
	var cons: Array = shuffle(toolPool(run).filter(func(t): return t.kind == "consumable").map(func(t): return t.id), rng).slice(0, nCons)
	return J.concat(tools, [cons])

func openShop(run) -> void:
	var stock
	emit(run, "on_shop_open", {"day": run.day})   # 밤(상점이 열릴 때) 한 번. 하루 끝의 on_night와 다름
	if J.t(run.get("tutorial")) and run.day == 1: stock = CONFIG.tutorialShopDay1.duplicate()   # R50
	else: stock = pickStock(run, shopToolCount(run), CONFIG.shop.cons, false, J.rngFrom(J.hashSeed([run.seed, run.day, 0x53484f50, 0])))
	run.shop = {"stock": stock, "sold": {}, "rerolls": 0, "fuse": fusionsReady(run), "nTools": stock.size() if (J.t(run.get("tutorial")) and run.day == 1) else shopToolCount(run)}
	run.phase = "shop"

func priceOf(run, id, merchant = null) -> int:   # 도구 값은 판 내내 같다(시세가 붙지 않는다). 05 5.1
	var t = TOOL_BY_ID[id]
	return J.round_(t.price * ((1 - CONFIG.shop.merchantDiscount) if J.t(merchant) else 1) / 10.0) * 10

# 다른 물건(다시 보기): 밤마다 40에서 시작해 한 번 할 때마다 40씩 올라요(40, 80, 120 …). 다음 밤에 처음 값으로(R123, R129)
func rerollPrice(run):
	var S = CONFIG.shop
	var n = J.or2(run.shop.get("rerolls"), 0) if run.get("shop") != null else 0
	if J.t(owns(run, "haggle")): return CONFIG.haggle.start + CONFIG.haggle.up * n   # 흥정 수첩: 20, 40, 60 …
	return S.reroll + J.or2(S.get("rerollUp"), 0) * n

func shopToolCount(run):   # 진열대: 한 자리 더
	return max(1, CONFIG.shop.tools + (CONFIG.shelfPlus if J.t(owns(run, "shelf")) else 0) - J.or2(J.g(gradePen(run), "shopMinus"), 0))

func servicePrice(run):
	return CONFIG.shop.merchantService.price

func buy(run, slot):
	var merchant: bool = run.phase == "room" and run.get("room") != null and run.room.get("kind") == "merchant"
	if run.phase != "shop" and not merchant: return {"ok": false}
	var S = run.room if merchant else run.shop
	var id = J.g(S.stock, slot)
	if not J.t(id) or J.t(S.sold.get(J.k(slot))): return {"ok": false}
	var t = TOOL_BY_ID[id]
	var price = priceOf(run, id, merchant)
	if run.cash < price: return {"ok": false, "poor": true}
	if t.kind == "passive":
		if J.t(owns(run, id)): return {"ok": false}
		if slotsUsed(run) >= slotsOf(run):
			self.log(run, "도구 칸이 가득 찼습니다. 하나를 팔아 칸을 비우십시오." if (J.t(feat("sellBack")) or J.t(feat("toolSell"))) else "도구 칸이 가득 찼습니다.")
			return {"ok": false, "full": true}
	elif consSlotFor(run, id) < 0:
		self.log(run, "한 번 쓰는 물건을 더 넣을 칸이 없습니다.")
		return {"ok": false, "full": true}
	run.cash -= price
	S.sold[J.k(slot)] = true   # JS와 달리: 자리 번호 키를 글자로(JS 객체 키와 같게)
	if t.kind == "passive": addTool(run, id, price)
	else: giveCons(run, id, 1)
	return {"ok": true, "price": price}

# 팔 값: v2.1은 산 값의 절반(선물은 0). v22는 상점 값의 50%(곽 씨에게 판 위에서 넘기면 25%), 심 씨 단골 장부가 있으면 +25%
func toolValue(run, id, where):
	var R = CONFIG.relic
	var rate = (R.sellSite if where == "site" else R.sellShop) + (R.sellBonus if J.t(owns(run, "regular")) else 0)
	var grow = 0   # 저금 단지: 밤마다 오른 값은 그대로 얹어요
	if id == "piggy" and run.owned.has(id) and run.get("toolRun") != null and J.t(run.toolRun.get("piggy")):
		grow = J.or2(run.toolRun.piggy.get("grow"), 0)
	return floori(TOOL_BY_ID[id].price * rate / 10.0) * 10 + grow

func sellPrice(run, id):
	if J.t(feat("toolSell")): return toolValue(run, id, "shop")
	return floori((run.paidFor[id] if run.paidFor.get(id) != null else TOOL_BY_ID[id].price) * CONFIG.shop.sellBack / 10.0) * 10   # 선물로 받은 도구는 0

func sellBack(run, id):
	var payPending: bool = run.phase == "payment" and run.get("payment") != null and J.t(run.payment.get("pending"))
	var giftFull: bool = run.phase == "gift" and run.get("giftKind") == "stamp"   # 도장 선물 때도 칸을 비우려고 팔 수 있어요(R152)
	if (run.phase != "shop" and not payPending and not giftFull) or not run.owned.has(id) or not (J.t(feat("sellBack")) or J.t(feat("toolSell"))): return {"ok": false}
	if not canRemove(run, id, false): return {"ok": false, "belt": true}
	var v = sellPrice(run, id)
	run.cash += v; removeTool(run, id); run.stats.sold += 1
	if run.get("shop") != null: run.shop.fuse = fusionsReady(run)
	return {"ok": true, "cash": v}

# ---------- 도구 넣고 빼기 ----------
func addTool(run, id, paid) -> void:
	var t = TOOL_BY_ID[id]
	run.owned.append(id); run.paidFor[id] = J.or2(paid, 0)
	if run.get("d") != null:   # 오늘 하루 한 번짜리도 바로 준비
		var ks: Array = J.concat(J.or2(t.get("fusion"), []), [[id]])
		for k in ks:
			var q = TOOL_BY_ID[k]
			if q.get("hooks") != null and q.hooks.get("on_day_start") != null: callHook(q, "on_day_start", toolCtx(run, q), {})
	primeMimic(run)

func removeTool(run, id) -> void:   # 판 내내 남는 셈(저금 단지 값 등)은 손을 떠나면 사라져요
	var k: int = run.owned.find(id)
	if k >= 0: run.owned.remove_at(k)
	run.paidFor.erase(id)
	if run.get("boxed") != null: run.boxed.erase(id)
	if run.get("toolRun") != null:
		run.toolRun.erase(id); run.toolRun.erase("mimic:" + id)
	primeMimic(run)

func canRemove(run, id, adding) -> bool:   # 넓은 연장 띠를 빼면 칸이 줄어요. 남은 도구가 칸에 들어가야 해요
	if not run.owned.has(id): return false
	if id != "belt": return true
	return slotsUsed(run) - 1 + (1 if J.t(adding) else 0) <= CONFIG.shop.passiveSlots   # 소모품 칸도 함께 세요

# ---------- 판 위 옛 연장함 ----------
func placeBox(run, f, depth) -> void:
	var d = run.d
	var R = CONFIG.relic
	if not J.t(feat("relicBox")) or J.t(f.get("tutorial")) or (J.t(run.get("tutorial")) and run.stamps < 1) or J.or2(d.stats.get("boxes"), 0) > 0 or J.t(d.get("chunkSpec")) or depth < R.minDepth or run.day < R.minDay: return   # 하루에 하나 캘 때까지 층마다 확률로 묻혀요
	var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, depth, 0x424f58]))
	var pity: bool = run.day >= R.pityDay and not J.t(run.stats.get("boxes"))   # 둘째 도장 날까지 하나도 못 주웠으면 다음 층에 꼭
	if not pity and rng.call() >= R.chance: return
	var T: Array = f.cells.filter(func(c): return c.haz == "treasure" and not J.t(c.get("removed")) and covered(c) and not J.t(c.get("chunk")) and not J.t(c.get("mark")))
	if T.size() == 0: return
	var c = T[floori(rng.call() * T.size())]
	c.box = true; f.box = {"x": c.x, "y": c.y, "state": "buried"}
	self.log(run, TEXT.box.arrive, "good"); fx(run, {"t": "boxHere"})

# 바랜 분필 자국: 앞서 다녀간 광부가 남긴 X(지뢰)와 O(보물). 늘 맞고, 지우거나 바꿀 수 없어요
func placeFaded(run, f) -> void:
	if not J.t(feat("fadedChalk")) or J.t(f.get("tutorial")): return
	var d = run.d
	var P = keepWith(run, "faded").faded if keepWith(run, "faded") != null else CONFIG.fadedChalk
	var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, f.depth, 0x46414445]))
	var nO = P.o[floori(rng.call() * P.o.size())]
	var nX = P.x[floori(rng.call() * P.x.size())]
	var n := 0
	# JS와 달리: 안쪽 함수 pick(list, k, m)은 멤버 함수 _c4_fadedPick으로(고른 수를 돌려줘요)
	n += _c4_fadedPick(f.cells.filter(func(c): return c.haz == "treasure" and not J.t(c.get("removed")) and covered(c) and not J.t(c.get("chunk")) and not J.t(c.get("box")) and not J.t(c.get("mark"))), nO, 2, rng)
	n += _c4_fadedPick(f.cells.filter(func(c): return c.haz == "mine" and not J.t(c.get("removed")) and covered(c) and not J.t(c.get("mark"))), nX, 1, rng)
	if n and not J.t(run.get("fadedSeen")): run.fadedSeen = true   # 처음 본 자국은 '처음' 안내가 가르쳐요. 기록 줄에 판마다 되풀이하지 않아요

func _c4_fadedPick(list: Array, k, m, rng: Callable) -> int:
	var n := 0
	var i := 0
	while i < k and list.size() > 0:
		var j := floori(rng.call() * list.size())
		var c = list[j]; list.remove_at(j)
		c.mark = m; c.faded = m
		if m == 1: c.givenX = true
		n += 1
		i += 1
	return n

func boxOpts(run, n, rng) -> Array:
	var avail: Array = toolPool(run).filter(func(t): return t.kind == "passive" and not J.t(owns(run, t.id)))
	var out := []
	var W_ = CONFIG.relic.rarity
	while out.size() < n and avail.size() > 0:
		var j = weightedIdx(rng, avail.map(func(t): return J.or2(W_.get(t.rarity), 1)))
		out.append(avail[j].id); avail.remove_at(j)
	return out

func gainBox(run, c, o) -> void:
	var d = run.d
	var f = d.floor
	if f.get("box") != null: f.box.state = "dug"
	run.stats.boxes += 1; d.stats.boxes = J.or2(d.stats.get("boxes"), 0) + 1
	curFloorRec(run).box = true
	if not J.t(o.get("scorch")) and not J.t(o.get("noStreak")): streakUp(run, 1 + J.or2(o.get("extraStep"), 0))   # 보물처럼 콤보가 올라요(그을리면 안 올라요). 돈은 없어요
	var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, f.depth, 0x4f505453]))
	var keeps: Array = J.or2(run.get("keeps"), [])
	var kAvail: Array = KEEPSAKES.filter(func(k): return not keeps.has(k.id))
	if J.t(feat("keepsake")) and not J.t(o.get("scorch")) and kAvail.size() > 0 and rng.call() < CONFIG.keepsake.share:   # 가끔은 도구 대신 유물 하나
		run.boxOffer = {"keep": kAvail[floori(rng.call() * kAvail.size())].id, "opts": [], "scorch": false, "quote": TEXT.keep.kwak}
		fx(run, {"t": "box", "x": c.x, "y": c.y, "scorch": false, "keep": true})
		self.log(run, TEXT.keep.dug, "good")
		if run.get("act") != null: run.act.stop = max(run.act.stop, CONFIG.fx.boxStop)
		return
	var nOpt = 1 if J.t(o.get("scorch")) else CONFIG.relic.n + keepSum(run, "boxPlus")
	var bc = boxCons(run, f, nOpt)   # 소모품 묶음이 나오면 도구 하나 자리를 차지해요
	# JS 객체 글자 순서대로: opts(난수) 다음 quote(난수)
	var opts: Array = boxOpts(run, nOpt - (1 if bc != null else 0), rng)
	var scorch: bool = J.t(o.get("scorch"))
	var quote = TEXT.box.kwakScorch if J.t(o.get("scorch")) else pick(TEXT.box.kwak, rng)
	run.boxOffer = {"opts": opts, "scorch": scorch, "quote": quote}
	if bc != null: run.boxOffer.cons = bc
	fx(run, {"t": "box", "x": c.x, "y": c.y, "scorch": J.t(o.get("scorch"))})
	self.log(run, TEXT.box.scorched if J.t(o.get("scorch")) else TEXT.box.dug, "good")
	if run.get("act") != null: run.act.stop = max(run.act.stop, CONFIG.fx.boxStop)

func addMoney(run, v) -> void:   # 판 위에서 받은 돈은 오늘 주머니로(쓰러지면 절반을 잃어요). 하루가 끝난 뒤면 금고로
	if run.get("d") != null and (run.phase == "mine" or run.phase == "room"):
		run.d.pocket += v; run.d.pocketLines.sold += v; curFloorRec(run).value += v
	else: run.cash += v

func boxPassValue(run):
	var B = run.get("boxOffer")
	if B == null: return 0
	if B.opts.size() == 0: return CONFIG.relic.junk
	return J.maxOf(B.opts.map(func(id): return toolValue(run, id, "site")))

# 연장함 고르기: i = 고른 도구(-1이면 곽 씨에게 넘기기). 칸이 가득이면 dropId(내려놓을 도구)를 함께 줘요
func chooseBox(run, i, dropId = null):
	var B = run.get("boxOffer")
	if B == null: return {"ok": false}
	var money = 0
	var id = null
	if J.t(B.get("keep")):
		if J.eq(i, -1): self.log(run, TEXT.keep.left)
		else:
			id = B.keep; addKeep(run, id)
		run.boxOffer = null
		return {"ok": true, "id": id, "keep": true, "money": 0}
	if J.eq(i, -1):
		money = boxPassValue(run); addMoney(run, money); self.log(run, J.replace1(TEXT.box.passed, "{n}", fmt(money)), "good")
	elif B.get("cons") != null and J.eq(i, B.opts.size()):   # 소모품 묶음: 같은 것이 있으면 쌓이고, 없고 칸이 가득이면 하나를 내려놓아요
		if not consumableFits(run, B.cons.id):
			if not J.t(dropId): return {"ok": false, "full": true}
			if CONS_BY_ID.get(dropId) != null:
				if not J.t(discardConsumable(run, dropId).ok): return {"ok": false, "full": true}
			else:
				if not canRemove(run, dropId, true): return {"ok": false, "full": true}
				money = toolValue(run, dropId, "site"); removeTool(run, dropId); addMoney(run, money); run.stats.sold += 1
				self.log(run, J.replace1(J.replace1(TEXT.box.dropped, "{name}", josa(TOOL_BY_ID[dropId].name, "을", "를")), "{n}", fmt(money)))
			if not consumableFits(run, B.cons.id): return {"ok": false, "full": true}
		addConsumable(run, B.cons.id, B.cons.n, "box"); id = B.cons.id
		self.log(run, J.replace1(J.replace1(TEXT.cons.got, "{name}", CONS_BY_ID[id].name), "{n}", B.cons.n), "good")
	else:
		id = J.g(B.opts, i)
		if not J.t(id): return {"ok": false}
		if slotsUsed(run) >= slotsOf(run):
			if J.t(dropId) and CONS_BY_ID.get(dropId) != null:   # 소모품을 내려놓으면 돈은 없어요
				if not J.t(discardConsumable(run, dropId).ok): return {"ok": false, "full": true}
			elif not J.t(dropId) or not canRemove(run, dropId, true): return {"ok": false, "full": true}
			else:
				money = toolValue(run, dropId, "site"); removeTool(run, dropId); addMoney(run, money); run.stats.sold += 1
				self.log(run, J.replace1(J.replace1(TEXT.box.dropped, "{name}", josa(TOOL_BY_ID[dropId].name, "을", "를")), "{n}", fmt(money)))
		addTool(run, id, 0)
		if run.get("boxed") == null: run.boxed = {}
		run.boxed[id] = true   # 연장함에서 나온 옛 연장: 합치기 재료가 돼요
		self.log(run, J.replace1(TEXT.box.took, "{name}", josa(TOOL_BY_ID[id].name, "을", "를")), "good")
	run.boxOffer = null
	return {"ok": true, "id": id, "money": money, "drop": J.or2(dropId, null)}

# 유물 챙기기: 체력과 촛불은 바로 바뀌어요
func addKeep(run, id) -> void:
	var k = KEEP_BY_ID[id]
	if run.get("keeps") == null: run.keeps = []
	run.keeps.append(id); run.stats.keeps = J.or2(run.stats.get("keeps"), 0) + 1
	var d = run.get("d")
	if d != null and J.t(k.get("hp")):
		d.hpMax = max(1, d.hpMax + k.hp); d.hp = max(1, min(d.hpMax, d.hp + k.hp))
	if d != null and J.t(k.get("candle")):
		d.candleMax += k.candle; d.candle = max(1, d.candle + k.candle)
	self.log(run, J.replace1(TEXT.keep.took, "{name}", josa(k.name, "을", "를")), "good")

# ---------- 소모품(reviews/24, R128) ----------
# run.consumables = [{ id, n }]: 한 가지가 도구 칸 하나를 차지하고 개수 제한 없이 쌓여요. 다 쓰면 칸이 비어요.
# 칸 셈은 slotsUsed 한 곳에서 해요. 소모품 가지 수에서 consSlotFree(도구·유물에 적는 수, keepSum이 셈)만큼 빼요
# 도구 신호: on_consumable_gain {id, n, source}, on_consumable_check {id, refuse}, on_consumable_use {id, n, candle, hp, x, y},
#            on_consumable_used {id, n, result}. n은 한 번에 줄어드는 개수
func consList(run) -> Array:   # 옛 저장에는 칸이 없어요
	if run.get("consumables") == null: run.consumables = []
	return run.consumables

func consEntry(run, id):
	var L := consList(run)
	for i in L.size():
		if L[i].id == id: return L[i]
	return null

func consumableCount(run, id):
	var e = consEntry(run, id)
	return e.n if e != null else 0

func consumableTotal(run):
	var a = 0
	for e in consList(run): a += e.n
	return a

func consSlotsFor(run, kinds):
	return max(0, kinds - keepSum(run, "consSlotFree"))

func consSlotsUsed(run):
	return consSlotsFor(run, consList(run).size())

func slotsUsed(run):   # 도구 칸에 든 것: 도구 + 소모품
	return run.owned.size() + consSlotsUsed(run)

func consumableFits(run, id) -> bool:
	return consEntry(run, id) != null or run.owned.size() + consSlotsFor(run, consList(run).size() + 1) <= slotsOf(run)

# 넣기: 넣은 개수를 돌려줘요. 같은 것이 있으면 쌓이고, 없는데 칸이 가득이면 생기지 않아요(저절로 버리지 않아요)
func addConsumable(run, id, n, source = null):
	var k = CONS_BY_ID.get(id)
	n = floori(float(J.or2(n, 0)))
	if k == null or n <= 0: return 0
	if not consumableFits(run, id):
		self.log(run, J.replace1(TEXT.cons.noRoom, "{name}", josa(k.name, "을", "를")))
		return 0
	var e = consEntry(run, id)
	if e == null:
		e = {"id": id, "n": 0}; consList(run).append(e)
	e.n += n; run.stats.consGot = J.or2(run.stats.get("consGot"), 0) + n
	fx(run, {"t": "consGain", "id": id, "n": n})
	emit(run, "on_consumable_gain", {"id": id, "n": n, "source": J.or2(source, "")})
	return n

func takeConsumable(run, id, n):
	var e = consEntry(run, id)
	if e == null: return 0
	var k = min(e.n, max(0, n))
	e.n -= k
	if e.n <= 0:
		var L := consList(run)
		for j in L.size():   # JS indexOf(e): 같은 객체
			if is_same(L[j], e):
				L.remove_at(j)
				break
	return k

func discardConsumable(run, id):   # 버리기: 그 칸을 통째로 비워요. 돈은 없어요
	var e = consEntry(run, id)
	if e == null: return {"ok": false}
	var n = takeConsumable(run, id, e.n)
	self.log(run, J.replace1(TEXT.cons.dropped, "{name}", josa(CONS_BY_ID[id].name, "을", "를")))
	return {"ok": true, "n": n}

# 지도 조각이 그을 자리: 이 층의 지뢰 가운데 지금 보이는 정보로 지뢰라고 알 수 없는 것. 내가 X를 그어 둔 칸은 뒤로 미뤄요
func mapTargets(run) -> Array:
	var f = run.d.get("floor") if run.get("d") != null else null
	if f == null: return []
	var D = deduce(f, {"blur": mut(run, "blur")})
	var T: Array = f.cells.filter(func(c):
		var i = idx(c)
		return c.haz == "mine" and not J.t(c.get("removed")) and covered(c) and not J.t(c.get("faded")) and not (J.eq(D.st[i], 2) and not J.t(D.canT[i])))
	var fresh: Array = T.filter(func(c): return not J.eq(c.get("mark"), 1))
	return fresh if fresh.size() > 0 else T

# 쓰기: 성냥은 target {x, y}(X 칸)가 있어야 해요. 멀면 옆까지 걸어가요. { ok, refused?, ... }
func useConsumable(run, id, target = null):
	var d = run.get("d")
	var k = CONS_BY_ID.get(id)
	if k == null or consEntry(run, id) == null or d == null or not J.t(canAct(run)) or J.t(d.get("embersOn")): return {"ok": false}
	var ev := {"id": id, "n": 1, "refuse": ""}
	var spots = null
	var c = null
	if k.get("target") == "x":
		if target == null: return {"ok": false, "needTarget": true}
		c = cellAt(d.floor, target.x, target.y)
		if c == null or not covered(c) or not J.eq(c.get("mark"), 1):
			self.log(run, TEXT.ops.needX)
			return {"ok": false, "noX": true}
		ev.x = c.x; ev.y = c.y
	elif id == "bandage":
		ev.hp = CONFIG.consumables.bandage
		if d.hp >= d.hpMax: ev.refuse = TEXT.cons.hpFull
	elif id == "stub": ev.candle = CONFIG.consumables.stub
	elif id == "mapscrap":
		spots = mapTargets(run)
		if spots.size() == 0: ev.refuse = TEXT.cons.mapNone
	emit(run, "on_consumable_check", ev)
	if J.t(ev.get("refuse")):
		self.log(run, ev.refuse)
		return {"ok": false, "refused": true}
	if c != null and not J.t(approach(run, c.x, c.y).ok):
		self.log(run, TEXT.ops.noPath)
		return {"ok": false}
	emit(run, "on_consumable_use", ev)
	var res := {"ok": true, "id": id}
	if id == "matchstick":   # X 칸 동작(캐릭터 스킬)을 촛불 없이: d.freeX를 켜 두면 X 동작이 촛불 0으로 하고 끄고 가요
		d.freeX = {"id": id, "radius": J.or2(ev.get("radius"), 1)}   # ev.radius: 도구가 넓힌 주변(성냥 다발)
		var r = ignite(run, c.x, c.y)
		var lit: bool = not J.t(d.get("freeX"))
		d.freeX = null
		if not J.t(r.ok) or not lit: return {"ok": false}
		res.mines = J.or2(r.get("mines"), 0)
	elif id == "bandage":
		var h0 = d.hp
		d.hp = min(d.hpMax, d.hp + max(0, J.or2(ev.get("hp"), 0))); res.hp = d.hp - h0
		if J.t(res.hp): self.log(run, J.replace1(TEXT.cons.bandage, "{n}", res.hp), "good")   # 체력이 가득할 때 쓴 붕대(응급 매듭)는 도구가 알려요
	elif id == "stub":
		res.candle = addCandle(run, max(0, J.or2(ev.get("candle"), 0)))
		self.log(run, J.replace1(TEXT.cons.stub, "{n}", res.candle), "good")
	elif id == "mapscrap":
		var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, d.floor.depth, 0x4d415053, J.or2(run.stats.get("consUsed"), 0)]))
		c = spots[floori(rng.call() * spots.size())]
		c.mark = 1; c.faded = 1; c.givenX = true; res.x = c.x; res.y = c.y
		fx(run, {"t": "mapX", "x": c.x, "y": c.y})
		self.log(run, TEXT.cons.mapscrap, "good")
	res.n = takeConsumable(run, id, max(1, J.or2(ev.get("n"), 1)))
	run.stats.consUsed = J.or2(run.stats.get("consUsed"), 0) + 1
	fx(run, {"t": "consUse", "id": id})
	emit(run, "on_consumable_used", {"id": id, "n": res.n, "result": res})
	return res

# ---------- 누르는 도구와 정보 도구(reviews/23 3.5) ----------
# 숫자로 확실한 칸: 안전한 칸, 보물이 확실한 칸, X를 아직 안 그은 지뢰가 확실한 칸(덩이 칸과 보이는 계단은 빼요). 안전등과 배짱 표가 써요
func sureCells(run) -> Array:
	var d = run.get("d")
	var f = d.get("floor") if d != null else null
	if f == null: return []
	var parts := PackedStringArray()
	for c in f.cells:
		parts.append("o" if c.cover == "open" else J.str_(c.get("mark")) + ("p" if J.t(c.get("probe")) else "") + ("z" if J.t(c.get("fizzle")) else "") + ("f" if J.t(c.get("faded")) else ""))
	var key: String = J.join(J.or2(run.d.get("mutations"), []), ",") + "|" + "".join(parts)
	if is_same(sureCache.f, f) and sureCache.key == key: return sureCache.list
	var D = deduce(f, {"blur": mut(run, "blur")})
	var si = shownStair(f)
	var out := []
	for i in CONFIG.W * CONFIG.H:   # JS: N (= W * H)
		var c = f.cells[i]
		if c.cover == "open" or J.eq(i, si) or J.t(D.isC[i]): continue
		if J.eq(D.st[i], 1) or (J.eq(D.st[i], 2) and (not J.t(D.canM[i]) or (not J.t(D.canT[i]) and not J.eq(c.get("mark"), 1)))): out.append(i)
	sureCache = {"f": f, "key": key, "list": out}
	return out

# 숫자 하나를 나눠 보기(보물 저울): 주변 8칸의 남은 지뢰, 보물(옛 연장함 포함), 큰 덩이 칸
func scaleSplit(f, c) -> Dictionary:
	var S := {"m": 0, "t": 0, "k": 0}
	for n in neighbors(f, c.x, c.y):
		if not J.t(liveHaz(n)): continue
		if n.haz == "mine": S.m += 1
		elif n.haz == "treasure": S.t += 1
		elif n.haz == "chunk": S.k += 1
	return S

# 주변 5×5에 묻힌 보물 수(수맥 추). 큰 덩이는 빼요
func dowseCount(f, x, y) -> int:
	var n := 0
	for yy in range(y - 2, y + 3):
		for xx in range(x - 2, x + 3):
			var c = cellAt(f, xx, yy)
			if c != null and c.haz == "treasure" and not J.t(c.get("removed")): n += 1
	return n

# 누르는 도구 쓰기: 도구의 active(target 'number' 숫자 칸 / 'cell' 아무 칸, cost 촛불), left(남은 횟수), use(ctx, 칸) → { ok, msg, label }
func useTool(run, id, x, y):
	var t = TOOL_BY_ID.get(id)
	var d = run.get("d")
	if t == null or t.get("active") == null or t.get("use") == null or not J.t(owns(run, id)) or d == null or not J.t(canAct(run)) or J.t(d.get("embersOn")): return {"ok": false}
	var f = d.floor
	var c = cellAt(f, x, y)
	if c == null: return {"ok": false}
	if t.get("left") != null and t.left.call(run) <= 0:
		self.log(run, t.active.spent)
		return {"ok": false, "spent": true}
	if t.active.get("target") == "number" and not (c.cover == "open" and not J.t(liveHaz(c)) and not (J.t(c.get("chunk")) and f.get("chunk") != null and not J.t(f.chunk.get("done"))) and numAt(f, c) > 0):
		self.log(run, t.active.need)
		return {"ok": false, "bad": true}
	var cost = J.or2(t.active.get("cost"), 0)
	if d.candle < cost:
		self.log(run, "촛불이 모자랍니다. " + josa(t.name, "은", "는") + " 촛불 " + J.str_(cost))
		return {"ok": false, "short": true}
	if J.t(cost): spendCandle(run, cost)
	var r = J.or2(t.use.call(toolCtx(run, t), c), {"ok": true})
	if J.t(r.get("msg")): self.log(run, r.msg, "good")
	fx(run, {"t": "proc", "id": id, "icon": t.get("icon"), "label": J.or2(r.get("label"), t.get("short"))})
	fx(run, {"t": "probe", "x": x, "y": y})
	if d.candle <= 0 and run.phase == "mine":   # 촛불이 다 타면 하루 끝
		beginAct(run, d.px, d.py); endAct(run)
	return r

# 옛 연장함 소모품 묶음: 고를 거리가 둘 이상인 연장함에서 boxChance로 하나가 붕대 2·몽당초 2, 드물게 지도 조각 1로 바뀌어요
func boxCons(run, f, nOpt):
	var C = CONFIG.consumables
	if not J.t(feat("consumables")) or nOpt < 2: return null
	var rng: Callable = J.rngFrom(J.hashSeed([run.seed, run.day, f.depth, 0x434f4e53]))   # 도구 뽑기와 따로 굴려서 도구 후보는 그대로예요
	if rng.call() >= C.boxChance: return null
	var b = C.box[weightedIdx(rng, C.box.map(func(x): return x.w))]
	return {"id": b.id, "n": b.n}

# ---------- 합친 도구 ----------
func fusionsReady(run) -> Array:
	if not J.t(feat("fusion")) or J.t(run.get("tutorial")): return []   # 첫 판은 합치기 없음(reviews/16)
	if CONFIG.relic.fuseNight == "stamp":   # 곽 씨는 도장 찍은 밤에만 와요
		var P = run.get("payment")
		if not (P != null and J.t(P.get("ok")) and J.t(P.get("idx")) and J.eq(pays(run)[P.idx - 1].day, run.day)): return []
	if J.t(CONFIG.relic.get("fuseMax")) and run.stats.fused >= CONFIG.relic.fuseMax: return []
	return TOOLS.filter(func(t): return t.get("fusion") != null and (t.get("sets") == null or J.has(t.sets, CONFIG.toolSet)) and not run.owned.has(t.id) and t.fusion.all(func(p): return run.owned.has(p)) and fuseSourceOk(run, t)).map(func(t): return t.id)

# 재료 출처: 'box'면 재료 하나는 연장함에서 나온 옛 연장이어야 해요
func fuseSourceOk(run, t) -> bool:
	return CONFIG.relic.fuseFrom != "box" or t.fusion.any(func(p): return run.get("boxed") != null and J.t(run.boxed.get(p)))

func fuse(run, id):
	if run.phase != "shop" or run.get("shop") == null or J.indexOf(J.or2(run.shop.get("fuse"), []), id) < 0: return {"ok": false}
	var t = TOOL_BY_ID[id]
	var paid = 0
	for p in t.fusion: paid += J.or2(run.paidFor.get(p), 0)
	for p in t.fusion: removeTool(run, p)
	addTool(run, id, paid); run.stats.fused += 1
	self.log(run, J.replace1(J.replace1(J.replace1(TEXT.fuse.done, "{a}", josa(TOOL_BY_ID[t.fusion[0]].name, "과", "와")), "{b}", josa(TOOL_BY_ID[t.fusion[1]].name, "을", "를")), "{name}", josa(t.name, "을", "를")), "good")
	run.shop.fuse = fusionsReady(run)
	return {"ok": true}

func reroll(run):
	if run.phase != "shop" or run.cash < rerollPrice(run): return {"ok": false}
	run.cash -= rerollPrice(run); run.shop.rerolls += 1
	var oldN = J.or2(run.shop.get("nTools"), CONFIG.shop.tools)
	var n = shopToolCount(run)
	var S = run.shop
	var fresh: Array = pickStock(run, n, 0, false, J.rngFrom(J.hashSeed([run.seed, run.day, 0x53484f50, S.rerolls])))
	var rest: Array = S.stock.slice(oldN)   # 도구 자리 뒤의 물건(v2.1 소모품)은 그대로 두고 자리 번호만 옮겨요
	var sold := {}
	for k in rest.size():
		if J.t(S.sold.get(J.k(oldN + k))): sold[J.k(n + k)] = true
	S.stock = fresh.slice(0, n)
	while S.stock.size() < n: S.stock.append(null)
	S.stock = J.concat(S.stock, [rest]); S.sold = sold; S.nTools = n
	return {"ok": true}

func nextDay(run):
	if run.phase != "shop" or backLive(run): return {"ok": false}   # 평상 판이 진행 중이면 끝내고 가요(돈이 걸린 채 남지 않게)
	run.day += 1
	run.shop = null; run.d = null
	prepareDay(run)
	return {"ok": true}

# ---------- 도 씨 평상의 노름판(R167~R171, reviews/29) ----------
# 밤 상점에서 하룻밤 한 판. 놀이·사발 자리·부러진 성냥·놋쇠 패는 모두 시드 + 날 + 용도로 정해져서, 같은 시드면 같은 밤에 같은 결과예요.
# 판 상태는 run.backRoom(JSON)에 두어 이어하기가 그대로 돼요. day가 오늘이 아니면 지난밤 것이라 새 판으로 봐요
func backRng(run, k, n = 0) -> Callable:
	return J.rngFrom(J.hashSeed([run.seed, run.day, BACK, k, J.or2(n, 0)]))

func backToday(run):
	var B = run.get("backRoom")
	return B if (B != null and J.eq(B.get("day"), run.day)) else null

func backLive(run) -> bool:
	var B = backToday(run)
	return B != null and J.t(B.get("stake")) and not J.t(B.get("done"))

func backGame(run):
	var B = backToday(run)
	if B != null and J.t(B.get("game")): return B.game
	var G = CONFIG.backRoom.games
	return G[floori(backRng(run, 0).call() * G.size())]

func backOpen(run) -> bool:   # 첫 계약 안내 판에서는 닫아요. 도장 찍은 밤도 열려요. practice: 타이틀 임시 단추의 연습 판(저장하지 않음)
	return (J.t(feat("backRoom")) or J.t(run.get("practice"))) and run.phase == "shop" and not J.t(run.get("tutorial"))

func backInfo(run) -> Dictionary:
	var B = backToday(run)
	return {"open": backOpen(run), "game": backGame(run), "state": B if (B != null and J.t(B.get("stake"))) else null, "live": backLive(run), "done": B != null and J.t(B.get("done")), "sign": owns(run, "dosign")}

# 판돈 단추: 보통은 100·200·400 가운데 하나(금고가 모자라면 못 누름). 도 씨 단골 패가 있으면 누를 때마다 더하고 금고에서 멈춰요
func backStakeAdd(run, cur, add):
	if J.indexOf(CONFIG.backRoom.stakes, add) < 0: return J.or2(cur, 0)
	if J.t(owns(run, "dosign")): return min(max(0, run.cash), J.or2(cur, 0) + add)
	return add if add <= run.cash else J.or2(cur, 0)

func backStakeOk(run, stake) -> bool:
	stake = floori(float(J.or2(stake, 0)))
	if stake <= 0 or stake > run.cash: return false
	return J.t(owns(run, "dosign")) or J.has(CONFIG.backRoom.stakes, stake)

func backCard(run, k) -> int:
	return 1 + floori(backRng(run, 3, k).call() * CONFIG.backRoom.bj.top)

func bjSum(B):
	var a = 0
	for c in B.cards: a += c
	return a

func bjMult(sum):
	var Jb = CONFIG.backRoom.bj   # JS 이름 J(클래스 J와 겹쳐서 Jb)
	if sum > Jb.bust: return 0
	if Jb.pay.get(J.k(sum)) != null: return Jb.pay[J.k(sum)]
	return Jb.low if sum < 17 else 0

func backStart(run, stake):
	if not backOpen(run) or backLive(run) or (backToday(run) != null and J.t(backToday(run).get("done"))) or not backStakeOk(run, stake): return {"ok": false}
	var game = backGame(run)
	var B := {"day": run.day, "game": game, "stake": floori(float(stake)), "done": false, "mult": null, "payout": null, "talk": game, "step": 0}
	if game == "env":
		B.layout = shuffle(CONFIG.backRoom.env.duplicate(), backRng(run, 1)); B.pick = null
	if game == "match":   # burnt: 주먹 안 부러진 성냥 자리(이름은 이어하기 때문에 그대로), brokeAt: 손바닥에서 부러뜨린 자리(연출만)
		B.burnt = floori(backRng(run, 2).call() * CONFIG.backRoom.match.n); B.brokeAt = floori(backRng(run, 4).call() * CONFIG.backRoom.match.n); B.drawn = []
	if game == "bj":
		B.cards = []
		for i in CONFIG.backRoom.bj.start: B.cards.append(backCard(run, i))
	run.cash -= B.stake; run.backRoom = B
	return {"ok": true, "state": B}

func backFinish(run, B, mult, talk = null):
	B.mult = mult; B.payout = floori(B.stake * mult + 1e-6); B.done = true; B.step += 1
	var auto = "lose" if mult == 0 else ("part" if mult < 1 else ("even" if mult == 1 else ("big" if mult >= 3 else "win")))
	B.talk = J.or2(talk, auto)
	run.cash += B.payout
	if run.get("stats") == null: run.stats = {}
	var st = run.stats
	st.backPlays = J.or2(st.get("backPlays"), 0) + 1; st.backNet = J.or2(st.get("backNet"), 0) + B.payout - B.stake
	var L = TEXT.backRoom.log
	self.log(run, J.replace1(J.replace1(J.replace1(L.win if J.t(B.payout) else L.lose, "{s을}", numJosa(B.stake, "을", "를")), "{s}", fmt(B.stake)), "{n}", fmt(B.payout)), "good" if B.payout > B.stake else ("bad" if B.payout < B.stake else ""))
	return {"ok": true, "done": true, "mult": mult, "payout": B.payout, "state": B}

func backEnvPick(run, i):
	var B = backToday(run)
	if B == null or B.game != "env" or J.t(B.get("done")) or not J.t(B.get("stake")) or i == null or not (i >= 0 and i < B.layout.size()): return {"ok": false}
	B.pick = i
	var m = B.layout[i]
	return backFinish(run, B, m, "loseEnv" if m == 0 else null)

func backMatchDraw(run, i):
	var B = backToday(run)
	var M = CONFIG.backRoom.match
	if B == null or B.game != "match" or J.t(B.get("done")) or not J.t(B.get("stake")) or i == null or not (i >= 0 and i < M.n) or J.has(B.drawn, i): return {"ok": false}
	B.drawn.append(i); B.step += 1
	if J.eq(i, B.burnt): return backFinish(run, B, 0, "loseMatch")
	if B.drawn.size() >= M.ladder.size(): return backFinish(run, B, M.ladder[M.ladder.size() - 1])   # 넷째까지 성하면 끝
	B.talk = "safe"
	return {"ok": true, "done": false, "safe": true, "state": B}

func backMatchTake(run):
	var B = backToday(run)
	if B == null or B.game != "match" or J.t(B.get("done")) or not J.t(B.get("stake")) or B.drawn.size() == 0: return {"ok": false}
	var r = backFinish(run, B, CONFIG.backRoom.match.ladder[B.drawn.size() - 1])
	if B.mult < 3: B.talk = "take"
	return r

func backMatchMult(B):
	var L = CONFIG.backRoom.match.ladder
	return L[mini(L.size(), B.drawn.size()) - 1] if (B != null and B.get("drawn") != null and B.drawn.size() > 0) else 0

func backBjHit(run):
	var B = backToday(run)
	if B == null or B.game != "bj" or J.t(B.get("done")) or not J.t(B.get("stake")): return {"ok": false}
	B.cards.append(backCard(run, B.cards.size())); B.step += 1
	if bjSum(B) > CONFIG.backRoom.bj.bust: return backFinish(run, B, 0, "loseBj")
	if bjSum(B) == CONFIG.backRoom.bj.bust: return backFinish(run, B, bjMult(bjSum(B)))   # 21이면 더 받을 까닭이 없어 바로 멈춰요
	B.talk = "hit"
	return {"ok": true, "done": false, "state": B}

func backBjStand(run):
	var B = backToday(run)
	if B == null or B.game != "bj" or J.t(B.get("done")) or not J.t(B.get("stake")): return {"ok": false}
	return backFinish(run, B, bjMult(bjSum(B)))

# 도 씨 말 한 줄: 상황(talk) 가운데 하나를 시드·날·걸음으로 골라요. 노름꾼 계약이면 노름꾼 줄이 있는 상황은 그 줄로
func backLine(run, talk) -> String:
	var T = TEXT.backRoom
	var G = T.gambler if run.get("char") == "gambler" else null
	var lose: bool = String(talk).begins_with("lose")
	# JS: (G && (G[talk] || (lose && G.lose))) || T.talk[talk] || (lose && T.talk.lose)
	var pool = null
	if G != null:
		pool = G.get(talk)
		if not J.t(pool): pool = G.get("lose") if lose else false
	if not J.t(pool): pool = T.talk.get(talk)
	if not J.t(pool): pool = T.talk.get("lose") if lose else false
	if not J.t(pool) or pool.size() == 0: return ""
	var B = backToday(run)
	var k := 0
	for i in talk.length(): k = J.i32(k * 31 + talk.unicode_at(i))
	var step = J.or2(B.get("step") if B != null else null, 0)
	return pool[floori(backRng(run, 9, J.u32(J.bxor(k, step * 7919))).call() * pool.size())]

func numJosa(n, withB, noB) -> String:   # 숫자 끝소리에 맞는 조사(0은 십·백·천으로 읽어 받침)
	var d: int = absi(floori(n)) % 10
	return fmt(n) + (noB if [2, 4, 5, 9].has(d) else withB)

func backResultText(run) -> String:
	var B = backToday(run)
	if B == null or not J.t(B.get("done")): return ""
	var R = TEXT.backRoom.result
	var t
	if B.game == "env": t = R.envLose if B.mult == 0 else (R.envEven if B.mult == 1 else R.envWin)
	elif B.game == "match": t = R.matchLose if B.mult == 0 else (R.matchAll if B.drawn.size() >= CONFIG.backRoom.match.ladder.size() else R.matchTake)
	else: t = R.bjBust if B.mult == 0 else R.bjStand
	var face = J.g(TEXT.backRoom.games.env.faces, J.indexOf(CONFIG.backRoom.env, B.mult)) if B.game == "env" else ""
	t = J.replace1(t, "{face}", face)
	t = J.replace1(t, "{n이}", numJosa(B.payout, "이", "가"))
	t = J.replace1(t, "{s이}", numJosa(B.stake, "이", "가"))
	t = J.replace1(t, "{s을}", numJosa(B.stake, "을", "를"))
	t = J.replace1(t, "{k}", B.drawn.size() if B.get("drawn") != null else 0)
	t = J.replace1(t, "{sum}", bjSum(B) if B.get("cards") != null else 0)
	return t

# 디버그(개발 서버 화면 점검용): 오늘 놀이를 정해 새로 열어요
func debugBackGame(run, game) -> bool:
	if not CONFIG.backRoom.games.has(game): return false
	run.backRoom = {"day": run.day, "game": game}
	return true

# ---------- 디버그 ----------
func debugFillCandle(run) -> void:
	if run.get("d") != null:
		run.d.candle = run.d.candleMax; run.d.embersOn = false; run.d.embers = 0; run.d.embersGiven = false; run.d.lowWarned = false

func debugEndDay(run) -> void:
	if run.phase == "mine" or run.phase == "room":
		if run.phase == "room":
			run.room = null; run.phase = "mine"
		endDay(run, "return")

# 오늘을 바로 끝내고(주머니 그대로) 정산·납부까지 처리한 뒤 다음 날 게시판으로
func debugSkipDay(run):
	if (run.phase == "deed" or run.phase == "gift") and not J.t(run.get("giftDone")): chooseGift(run, 0)
	if run.phase == "deed" or run.phase == "board" or run.phase == "ready" or run.phase == "gift": startDay(run)
	if run.phase == "mine" or run.phase == "room": debugEndDay(run)
	if run.phase == "settle": afterSettle(run)
	if run.phase == "payment": afterPayment(run)
	if run.phase == "gift": chooseGift(run, -1)
	if run.phase == "shop": nextDay(run)
	return run.phase

# 공개 API의 이름 없는 함수(JS return 객체 안 dailySeed)
func dailySeed(dateStr) -> int:
	var p: Array = []
	for s in J.str_(dateStr).split("-"): p.append(_c4_jsNumber(s))
	return J.hashSeed([J.or2(J.g(p, 0), 0), J.or2(J.g(p, 1), 0), J.or2(J.g(p, 2), 0), 0xDA11]) % 729000000   # JS: SEED_MAX

func _c4_jsNumber(s: String):   # JS Number(글자). 숫자가 아니면 NaN 대신 0(dailySeed가 || 0 으로 받으니 같아요)
	var t := s.strip_edges()
	if t == "": return 0
	if t.is_valid_int(): return t.to_int()
	if t.is_valid_float(): return t.to_float()
	return 0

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

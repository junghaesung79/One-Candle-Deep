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

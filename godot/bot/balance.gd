# 밸런스 실험(prototype/bot/balance.ts를 옮긴 것, reviews/22): 변형 하나를 골라 정책별로 봇을 돌리고 숫자 몇 개를 JSON으로 찍어요.
# 실행: cd godot && godot --headless --script res://bot/balance.gd -- <변형> <판 수>   변형: base, mul, info, curve, mix …(아래 VARIANTS)
# 환경 변수: GRADE=3(등급), PAYS=300,1000,2400,4800,8000(곡선을 바로), POOL=pair,border(광맥 풀), TUNE / GPEN(JSON), GMUL=1,1.2,…
# 변형마다 규칙 모듈(CONFIG, 도구 값)을 고치므로 한 프로세스에 변형 하나만 돌려요.
extends SceneTree

const U = preload("res://bot/measure_util.gd")

# JS는 Core.startDay, Core.afterSettle 을 바꿔 끼워요. 여기서는 규칙 모듈을 이어 받아 같은 일을 해요
# (규칙 안에서 이 둘을 부르는 곳은 디버그 단추뿐이라 봇 판에서는 JS와 같아요)
class BalCore extends CoreRules:
	var tapperProbes = null   # JS globalThis.__tapperProbes
	var tense = null          # 남은 도장을 다 낼 만큼 모인 날
	var curRun = null

	# 청진 망치 횟수는 하루 시작에서 정해요. 변형에서 바꿨으면 하루를 열 때 고쳐 넣어요
	func startDay(run):
		var r = super.startDay(run)
		var n = tapperProbes
		if J.t(n) and J.t(run.get("d")) and owns(run, "tapper") and not J.t(CONFIG.features.get("probeBase")):
			run.d.probes = n
			run.d.probesMax = n
		return r

	# 밤마다 금고를 적어 둬요: 남은 도장을 다 낼 만큼 모인 날 = 긴장이 끝난 날
	func afterSettle(run):
		if not is_same(run, curRun):
			curRun = run
			tense = null
		var left = 0
		for p in pays(run).slice(run.stamps): left += p.amount
		if tense == null and run.cash >= left: tense = run.day
		return super.afterSettle(run)

var Core: BalCore
var CONFIG: Dictionary

func tool(id: String, f: Callable) -> void:
	f.call(Core.TOOL_BY_ID[id])

func setPays(a: Array) -> void:
	var out := []
	for i in CONFIG.payments.size():
		out.append(J.assign({}, [CONFIG.payments[i], {"amount": a[i] if i < a.size() else null}]))
	CONFIG.payments = out

# 변형: 1 곱 줄이기, 2 정보 도구 강화, 3 납부 곡선
func variant(name: String) -> bool:
	match name:
		"base": pass
		# 1. 곱 줄이기: 기본 ×3 위의 콤보 단계를 0.5 → 0.25로. 합친 큰 발파의 금 알갱이는 콤보를 올리지 않게, 정제기는 4개부터
		"mul":
			CONFIG.streakLadder = [1, 1.5, 2, 2.5, 3, 3.25, 3.5, 3.75, 4, 4.25, 4.5]
			CONFIG.relic = J.assign({}, [CONFIG.relic, {"bigStreak": false}])
			CONFIG.refinerMin = 4
		# 2. 정보 도구: 청진 망치 하루 3번, 감정 렌즈는 콤보와 상관없이, 둘 다 값 내림. 배수 도구 값 올림
		"info":
			CONFIG.lensMinMult = 0
			tool("tapper", func(t): t.price = 90)
			tool("lens", func(t): t.price = 140)
			tool("crown", func(t): t.price = 300)
			tool("lastcard", func(t): t.price = 300)
			tool("refiner", func(t): t.price = 420)
			Core.tapperProbes = 3
		# 3. 납부 곡선: 앞은 낮추고 뒤는 높게
		"curve": setPays([250, 700, 1700, 3800, 8000])
		"curve2": setPays([200, 600, 1600, 4000, 10000])
		"mix":
			variant("mul"); variant("info"); variant("curve")
		"mix2":
			variant("mul"); variant("info"); variant("curve2")
		"mulinfo":
			variant("mul"); variant("info")
		# R132 비교: 콤보 사다리만 옛것(한 단계 +0.5), 광맥 풀만 옛것(등급마다 하나씩, 불리함 없음), 둘 다 옛것
		"oldcombo":
			CONFIG.streakLadder = [1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5, 5.5, 6]
			CONFIG.streakCapIdx = 4
			CONFIG.streakCapPlusHat = 2
			CONFIG.streakCapPlusLastCard = 4
		"oldpool":
			CONFIG.rulePool = ["pair", "border", "lonely"]
			CONFIG.gradeRules = {"2": ["tally"], "3": ["tally", "minepair"]}   # JS 객체의 숫자 키는 글자
			CONFIG.gradePenalty = {}
		"old":
			variant("oldcombo"); variant("oldpool")
		_: return false
	return true

func _init() -> void:
	Core = BalCore.new()
	CONFIG = Core.CONFIG
	var name := U.arg(0, "base")
	var N := int(U.arg(1, "100"))
	var grade := int(U.env("GRADE")) if U.env("GRADE") != "" else 1
	if U.env("PAYS") != "":   # PAYS=300,1000,2400,4800,8000 처럼 곡선을 바로 줄 수 있어요(변형 이름 대신)
		setPays(Array(U.env("PAYS").split(",")).map(func(x): return J.num(float(x))))
	elif not variant(name):
		push_error("모르는 변형 " + name)   # JS: throw new Error
		quit(1)
		return
	if U.env("POOL") != "": CONFIG.rulePool = Array(U.env("POOL").split(","))   # 광맥 하나만 나오는 판(광맥별 수입 재기)
	if U.env("TUNE") != "": CONFIG.ruleTune = J.assign({}, [CONFIG.ruleTune, U.intify(JSON.parse_string(U.env("TUNE")))])
	if U.env("GPEN") != "": CONFIG.gradePenalty = U.intify(JSON.parse_string(U.env("GPEN")))
	if U.env("GMUL") != "": CONFIG.gradeMul = Array(U.env("GMUL").split(",")).map(func(x): return J.num(float(x)))
	var out := {"variant": name, "grade": grade, "pays": CONFIG.payments.map(func(p): return p.amount)}
	for pb in [["normal", 1000], ["cautious", 3000], ["greedy", 7000]]:
		var pol: String = pb[0]
		var R := []
		var tenseDays := []
		for s in range(1, N + 1):
			Core.tense = null
			Core.curRun = null
			var r: Dictionary = Bot.playRun(Core, pb[1] + s, {"policy": pol, "grade": grade})
			R.append(r)
			tenseDays.append(16 if Core.tense == null else Core.tense)
		var NP: int = CONFIG.payments.size()
		var lines := {}
		for r in R:
			for d in r.days:
				for k in d.lines.keys(): lines[k] = J.or2(lines.get(k), 0) + J.or2(d.lines[k], 0)
		for k in lines.keys(): lines[k] = J.round_(J.div(lines[k], R.size()))
		var scores := R.filter(func(r): return J.t(r.final.success)).map(func(r): return r.final.score)
		var passA := []
		for i in NP: passA.append(J.round_(100.0 * R.filter(func(r): return r.final.stamps > i).size() / R.size()))
		var inc15 := []
		var incAll := []
		var maxS := []
		for r in R:
			var tot = 0
			for d in r.days:
				if J.eq(d.day, 15): inc15.append(d.income)
				tot += d.income
				maxS.append(J.or2(d.stats.get("maxStreak"), 0))
			incAll.append(tot)
		out[pol] = {
			"pass": passA,
			"scoreAvg": J.round_(U.avg(scores)), "scoreMed": U.med(scores),
			"income15": J.round_(U.avg(inc15)),
			"incomeAll": J.round_(U.avg(incAll)),
			"maxStreak": U.fixedNum(U.avg(maxS), 2),
			"tenseEnd": U.fixedNum(U.avg(tenseDays), 1), "tenseEndMed": U.med(tenseDays),
			"lines": lines,
		}
	out["ratio"] = U.fixedNum(J.div(out.normal.incomeAll, maxi(1, out.cautious.incomeAll)), 2)
	print(U.json(out))
	quit(0)

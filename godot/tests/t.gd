# 시험 도우미: 검사 기록(Vitest의 expect.soft처럼 실패해도 다음 검사를 이어 가요)과 작은 공용 함수.
# run_all.gd 가 스위트마다 하나씩 만들어 넘겨요. 스위트는 tests/suite_*.gd.
extends RefCounted

var suite := ""       # 지금 스위트 이름
var case_ := ""       # 지금 사례 이름
var checks := 0       # 지금까지 본 검사 수
var fails: Array = []     # "스위트 > 사례: 메시지"
var skips: Array = []     # "스위트 > 사례: 이유"
var full := false     # FULL=1 이면 JS와 같은 반복 수로 돌려요(오래 걸려요)

func n(jsCount: int, small: int) -> int:   # 반복 수: 평소엔 줄인 수, FULL=1 이면 JS 수
	return jsCount if full else small

# ---------- 검사 ----------
func check(cond, msg) -> void:   # 조건이 거짓(JS 참거짓)이면 실패로 기록
	checks += 1
	if not J.t(cond): fails.append(suite + " > " + case_ + ": " + J.str_(msg))

func eq(a, b, msg) -> void:   # 값이 같아야 해요(숫자는 int/float 를 같게 봐요, 배열·사전은 내용으로)
	checks += 1
	if not same(a, b): fails.append(suite + " > " + case_ + ": " + J.str_(msg) + " (값 " + _show(a) + ", 기대 " + _show(b) + ")")

func fail(msg) -> void:
	checks += 1
	fails.append(suite + " > " + case_ + ": " + J.str_(msg))

func skip(name: String, why: String) -> void:
	skips.append(suite + " > " + name + ": " + why)

static func same(a, b) -> bool:
	var ta := typeof(a)
	var tb := typeof(b)
	if ta == TYPE_ARRAY and tb == TYPE_ARRAY:
		if a.size() != b.size(): return false
		for i in a.size():
			if not same(a[i], b[i]): return false
		return true
	if ta == TYPE_DICTIONARY and tb == TYPE_DICTIONARY:
		if a.size() != b.size(): return false
		for k in a.keys():
			if not b.has(k) or not same(a[k], b[k]): return false
		return true
	return J.eq(a, b)

static func _show(v) -> String:
	if typeof(v) == TYPE_ARRAY or typeof(v) == TYPE_DICTIONARY: return JSON.stringify(v)
	return J.str_(v)

# ---------- 작은 공용 함수(JS 배열 메서드 대신) ----------
static func first(arr, pred: Callable):   # arr.find(pred). 없으면 null
	if arr == null: return null
	for v in arr:
		if pred.call(v): return v
	return null

static func findIndex(arr: Array, pred: Callable) -> int:
	for i in arr.size():
		if pred.call(arr[i]): return i
	return -1

static func count(arr: Array, pred: Callable) -> int:
	var n := 0
	for v in arr:
		if pred.call(v): n += 1
	return n

static func kt(o, k: String) -> bool:   # JS: !!o.k (없는 키는 거짓)
	if o == null: return false
	return J.t(o.get(k))

static func num(o, k: String, def = 0):   # JS: o.k || 0
	if o == null: return def
	return J.or2(o.get(k), def)

static func flat(arrs: Array) -> Array:
	var r := []
	for a in arrs: r.append_array(a)
	return r

# JS와 똑같이 동작해야 하는 작은 도우미들. 규칙 모듈을 prototype/src/core.js 에서 옮길 때
# 같은 시드가 같은 광산을 내도록(기준 데이터 시험) JS의 숫자·문자열·배열 동작을 흉내 내요.
# 쓰는 법은 godot/PORTING.md.
class_name J
extends RefCounted

const U32 := 0xFFFFFFFF

# ---------- 32비트 정수(JS 비트 연산) ----------
# 빠르게: 정수가 들어오면 바로 계산해요(아래 함수들은 아주 자주 불려요)
static func u32(x) -> int:   # JS: x >>> 0
	if typeof(x) == TYPE_INT: return x & U32
	return i32(x) & U32

static func i32(x) -> int:   # JS: x | 0
	if typeof(x) == TYPE_INT:
		var w: int = x & U32
		return w - 0x100000000 if w >= 0x80000000 else w
	var v: int
	if typeof(x) == TYPE_FLOAT:
		if is_nan(x) or is_inf(x): return 0
		v = int(fmod(x, 4294967296.0))   # 0 쪽으로 자름
	elif x == null:
		return 0
	elif typeof(x) == TYPE_BOOL:
		return 1 if x else 0
	else:
		v = int(x)
	v = v & U32
	if v >= 0x80000000: v -= 0x100000000
	return v

static func urs(x, n: int) -> int:   # JS: x >>> n
	return u32(x) >> (n & 31)

static func imul(a, b) -> int:   # JS: Math.imul(a, b)
	return i32(_mulU(u32(a), u32(b)))

static func _mulU(x: int, y: int) -> int:   # 32비트 부호 없는 두 수의 곱의 아래 32비트(64비트 넘침 없이)
	return ((x * (y & 0xFFFF)) + (((x * (y >> 16)) & 0xFFFF) << 16)) & U32

static func bxor(a, b) -> int:   # JS: a ^ b (32비트 부호 있음)
	return i32(u32(a) ^ u32(b))

static func bor(a, b) -> int:   # JS: a | b
	return i32(u32(a) | u32(b))

static func band(a, b) -> int:   # JS: a & b
	return i32(u32(a) & u32(b))

# ---------- 난수와 해시(core.js rngFrom, hashSeed 그대로) ----------
# mulberry32. JS: a = (a + 0x6D2B79F5) | 0; t = imul(a ^ a >>> 15, 1 | a); t = t + imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 2^32
# 빠르게: 상태와 중간값을 늘 부호 없는 32비트(0 ~ 2^32-1)로 두고 도우미를 부르지 않고 풀어 썼어요(아래 32비트는 JS와 같아요)
static func rngFrom(seed) -> Callable:
	var st := {"a": u32(seed)}
	return func() -> float:
		var a: int = (st.a + 0x6D2B79F5) & 0xFFFFFFFF
		st.a = a
		var x: int = a ^ (a >> 15)
		var y: int = 1 | a
		var t: int = ((x * (y & 0xFFFF)) + (((x * (y >> 16)) & 0xFFFF) << 16)) & 0xFFFFFFFF
		x = t ^ (t >> 7)
		y = 61 | t
		var t2: int = ((x * (y & 0xFFFF)) + (((x * (y >> 16)) & 0xFFFF) << 16)) & 0xFFFFFFFF
		t = ((t + t2) & 0xFFFFFFFF) ^ t
		return float(t ^ (t >> 14)) / 4294967296.0

static func hashSeed(args: Array) -> int:   # 부호 없는 32비트로 계산(JS ^, imul, >>> 와 아래 32비트가 같아요)
	var h := 2166136261
	for v in args:
		h = h ^ u32(v)
		h = _mulU(h, 16777619)
		h = h ^ (h >> 13)
	return h

# ---------- 참·거짓과 값 ----------
static func t(v) -> bool:   # JS 참거짓: 빈 배열·빈 객체도 참, NaN은 거짓
	match typeof(v):
		TYPE_NIL: return false
		TYPE_BOOL: return v
		TYPE_INT: return v != 0
		TYPE_FLOAT: return v != 0.0 and not is_nan(v)
		TYPE_STRING, TYPE_STRING_NAME: return v != ""
		_: return true

static func or2(a, b):   # JS: a || b (둘 다 이미 계산된 값일 때만. 오른쪽에 부작용이 있으면 if로 풀어요)
	return a if t(a) else b

static func and2(a, b):   # JS: a && b
	return b if t(a) else a

static func k(n) -> String:   # 숫자로 객체를 찾을 때 JS는 키를 글자로 바꿔요: obj[3] == obj["3"]
	return str_(n)

static func num(x):   # 정수인 float 을 int 로(배열 찾기·사전 키·글자 출력 전에)
	if typeof(x) == TYPE_FLOAT and not is_nan(x) and not is_inf(x) and x == floor(x) and abs(x) < 9.0e15:
		return int(x)
	return x

static func eq(a, b) -> bool:   # JS ===. 숫자는 int/float 를 같게 봐요
	var ta := typeof(a)
	var tb := typeof(b)
	if (ta == TYPE_INT or ta == TYPE_FLOAT) and (tb == TYPE_INT or tb == TYPE_FLOAT): return a == b
	if (ta == TYPE_STRING or ta == TYPE_STRING_NAME) and (tb == TYPE_STRING or tb == TYPE_STRING_NAME): return String(a) == String(b)
	if ta != tb: return false
	if ta == TYPE_ARRAY or ta == TYPE_DICTIONARY: return is_same(a, b)
	return a == b

# ---------- 숫자 ----------
static func div(a, b) -> float:
	return float(a) / float(b)

static func round_(x) -> int:   # JS Math.round: .5 는 위로(-2.5 → -2)
	return floori(float(x) + 0.5)

static func floor_(x) -> int:
	return floori(x)

static func ceil_(x) -> int:
	return ceili(x)

static func trunc(x) -> int:
	return int(x)

static func mod(a, b):   # JS a % b: 부호는 a를 따름. 정수끼리는 int
	if typeof(a) == TYPE_INT and typeof(b) == TYPE_INT: return a % b
	return fmod(float(a), float(b))

static func maxOf(arr: Array):   # Math.max.apply(null, arr). 빈 배열이면 -INF
	var m = -INF
	for v in arr:
		if v > m: m = v
	return num(m) if typeof(m) == TYPE_FLOAT else m

static func minOf(arr: Array):
	var m = INF
	for v in arr:
		if v < m: m = v
	return num(m) if typeof(m) == TYPE_FLOAT else m

static func toFixed(x, n: int) -> String:
	return String.num(float(x), n).pad_decimals(n)

# ---------- 글자 ----------
static func str_(v) -> String:   # JS String(v)
	match typeof(v):
		TYPE_NIL: return "null"
		TYPE_BOOL: return "true" if v else "false"
		TYPE_INT: return str(v)
		TYPE_FLOAT:
			if is_nan(v): return "NaN"
			if is_inf(v): return "Infinity" if v > 0 else "-Infinity"
			if v == floor(v) and abs(v) < 1e21: return str(int(v))
			return str(v)   # 소수 자릿수가 아주 길면 JS와 끝자리가 다를 수 있어요(화면 글귀에는 안 나와요)
		TYPE_ARRAY: return join(v, ",")
		_: return str(v)

static func join(arr: Array, sep: String = ",") -> String:   # JS arr.join(sep). null 은 빈 글자
	var parts := PackedStringArray()
	for v in arr:
		parts.append("" if v == null else str_(v))
	return sep.join(parts)

static func replace1(s: String, what: String, with) -> String:   # JS s.replace('글자', x): 처음 하나만
	var i := s.find(what)
	if i < 0: return s
	return s.substr(0, i) + str_(with) + s.substr(i + what.length())

static func padStart(s, n: int, ch: String = " ") -> String:
	var r := str_(s)
	while r.length() < n: r = ch + r
	return r

# ---------- 배열 ----------
static func indexOf(arr: Array, v, from: int = 0) -> int:
	for i in range(max(from, 0), arr.size()):
		if eq(arr[i], v): return i
	return -1

static func has(arr: Array, v) -> bool:
	return indexOf(arr, v) >= 0

static func splice(arr: Array, start: int, delCount: int = -1, items: Array = []) -> Array:   # JS arr.splice. 지운 것을 돌려줘요
	var n := arr.size()
	if start < 0: start = max(n + start, 0)
	start = min(start, n)
	if delCount < 0: delCount = n - start
	delCount = clampi(delCount, 0, n - start)
	var removed := arr.slice(start, start + delCount)
	for i in delCount: arr.remove_at(start)
	for j in items.size(): arr.insert(start + j, items[j])
	return removed

static func concat(a: Array, rest: Array) -> Array:   # JS a.concat(x, y...): 배열이면 펼치고 아니면 하나로
	var r := a.duplicate()
	for x in rest:
		if typeof(x) == TYPE_ARRAY: r.append_array(x)
		else: r.append(x)
	return r

static func sort(arr: Array, cmp: Callable) -> Array:   # JS arr.sort(cmp): 안정 정렬(같은 값은 원래 순서), 제자리
	var n := arr.size()
	if n < 2: return arr
	var src := arr.duplicate()
	var dst := arr.duplicate()
	var width := 1
	while width < n:
		var i := 0
		while i < n:
			var mid := mini(i + width, n)
			var hi := mini(i + 2 * width, n)
			var l := i
			var r := mid
			var o := i
			while l < mid and r < hi:
				if float(cmp.call(src[r], src[l])) < 0.0:
					dst[o] = src[r]; r += 1
				else:
					dst[o] = src[l]; l += 1
				o += 1
			while l < mid:
				dst[o] = src[l]; l += 1; o += 1
			while r < hi:
				dst[o] = src[r]; r += 1; o += 1
			i += 2 * width
		var tmp := src
		src = dst
		dst = tmp
		width *= 2
	for j in n: arr[j] = src[j]
	return arr

static func fill(n: int, v) -> Array:   # new Array(n).fill(v)
	var a := []
	a.resize(n)
	a.fill(v)
	return a

# ---------- 객체 ----------
static func assign(target: Dictionary, sources: Array) -> Dictionary:   # Object.assign(target, a, b)
	for s in sources:
		if s == null: continue
		for key in s.keys(): target[key] = s[key]
	return target

static func clone(v):   # JSON.parse(JSON.stringify(v)) 대신. 함수·순환 참조는 없다고 봐요
	if typeof(v) == TYPE_DICTIONARY or typeof(v) == TYPE_ARRAY: return v.duplicate(true)
	return v

static func g(o, key, def = null):   # o.key 가 없을 수도 있을 때(JS undefined → null)
	if o == null: return def
	if typeof(o) == TYPE_DICTIONARY: return o.get(key, def)
	if typeof(o) == TYPE_ARRAY:
		var i := int(key)
		return o[i] if i >= 0 and i < o.size() else def
	return def

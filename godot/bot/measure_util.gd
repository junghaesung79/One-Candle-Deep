# 측정 도구(bot/cli.gd, balance.gd, onetool.gd)가 같이 쓰는 작은 도우미. JS 보고서(prototype/bot/*.ts)와 같은 글자가 나오게 해요.
# 쓰는 법: const U = preload("res://bot/measure_util.gd") 뒤 U.args(), U.json(v) …
extends RefCounted

# 명령 줄에서 '--' 뒤에 준 인자. 예: godot --headless --script res://bot/cli.gd -- 30 → ["30"]
static func args() -> PackedStringArray:
	return OS.get_cmdline_user_args()

static func arg(i: int, def: String = "") -> String:
	var a := args()
	return a[i] if i < a.size() and a[i] != "" else def

static func env(name: String) -> String:
	return OS.get_environment(name)

static func avg(a: Array) -> float:   # JS: a.reduce((x, y) => x + y, 0) / a.length (비면 0)
	if a.is_empty(): return 0.0
	var s = 0
	for x in a: s += x
	return float(s) / a.size()

static func sortNum(a: Array) -> Array:   # JS: a.sort((x, y) => x - y)
	return J.sort(a, func(x, y): return x - y)

static func med(a: Array):   # JS: 정렬한 복사본의 a[length >> 1] (비면 0)
	var b := sortNum(a.duplicate())
	return b[b.size() >> 1] if b.size() else 0

static func pct(a, b) -> String:   # JS: b ? (100 * a / b).toFixed(1) + '%' : '-'
	return J.toFixed(100.0 * a / b, 1) + "%" if J.t(b) else "-"

static func fixedNum(x, n: int):   # JS: +x.toFixed(n) (글자로 줄였다가 다시 수로)
	return J.num(float(J.toFixed(x, n)))

static func sum(a: Array):
	var s = 0
	for x in a: s += x
	return s

# JS JSON.stringify(v) 와 같은 모양(빈칸 없음, 정수인 실수는 정수로, 글자는 그대로)
static func json(v) -> String:
	match typeof(v):
		TYPE_NIL: return "null"
		TYPE_BOOL: return "true" if v else "false"
		TYPE_INT: return str(v)
		TYPE_FLOAT:
			if is_nan(v) or is_inf(v): return "null"
			return J.str_(v)
		TYPE_STRING, TYPE_STRING_NAME: return _quote(String(v))
		TYPE_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_FLOAT64_ARRAY, TYPE_PACKED_STRING_ARRAY:
			var parts := PackedStringArray()
			for x in v: parts.append(json(x))
			return "[" + ",".join(parts) + "]"
		TYPE_DICTIONARY:
			var parts := PackedStringArray()
			for k in v.keys():
				parts.append(_quote(J.str_(k)) + ":" + json(v[k]))
			return "{" + ",".join(parts) + "}"
	return _quote(J.str_(v))

static func _quote(s: String) -> String:
	var out := "\""
	for i in s.length():
		var c := s.unicode_at(i)
		if c == 34: out += "\\\""
		elif c == 92: out += "\\\\"
		elif c == 10: out += "\\n"
		elif c == 13: out += "\\r"
		elif c == 9: out += "\\t"
		elif c < 32: out += "\\u%04x" % c
		else: out += String.chr(c)
	return out + "\""

# JSON.parse_string 은 수를 모두 실수로 줘요. JS처럼 정수는 정수로 되돌려요(사전 키·배열 찾기에서 int/float가 갈리지 않게)
static func intify(v):
	match typeof(v):
		TYPE_FLOAT: return J.num(v)
		TYPE_ARRAY:
			var a := []
			for x in v: a.append(intify(x))
			return a
		TYPE_DICTIONARY:
			var d := {}
			for k in v.keys(): d[k] = intify(v[k])
			return d
	return v

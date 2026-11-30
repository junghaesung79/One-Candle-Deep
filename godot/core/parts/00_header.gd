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

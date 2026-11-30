# 규칙 모듈 옮기기 규칙 (prototype/src/core.js → godot/core)

목표: 같은 시드, 같은 선택이면 JS와 **똑같은** 광산·상점·결과가 나와야 해요. 기준 데이터(prototype/tests/golden/seeds.json)로 맞춰 봐요.
그래서 지금은 고쳐 쓰지 않고 **한 줄씩 옮겨요.** 더 나은 구조로 바꾸는 일은 같은 결과가 확인된 뒤에 해요.

## 파일

| 파일 | 내용 |
|---|---|
| `core/data_gen.gd` | 자동 생성. CONFIG, TOOLS, TEXT 같은 데이터(v2.2 시험 프리셋 적용 값). 고치지 말고 `cd prototype && npx tsx scripts/export_godot_data.ts` |
| `core/js.gd` (`J`) | JS와 똑같이 동작하는 도우미: 32비트 비트 연산, 난수(rngFrom), 해시(hashSeed), 참거짓, 정렬, splice 등 |
| `core/parts/00_header.gd` | 조립 파일의 머리: 데이터 멤버, `_init`, 도구 함수 붙이기 |
| `core/parts/NN_*.gd` | 옮긴 코드 조각. 클래스 머리 없이 멤버(var/func)만 써요 |
| `core/core_rules.gd` | 자동 조립(`python3 tools/build_core.py`). `class_name CoreRules`. 고치지 말고 조각을 고쳐요 |
| `core/tool_ctx.gd` | 도구 훅이 받는 ctx(JS `toolCtx`가 돌려주는 객체)를 클래스로 |

조각 하나만 문법 검사: `python3 tools/build_core.py --check 20_c1_base_gen.gd` (다른 조각의 함수는 빈 함수로 채워요). 마지막 줄에 `CHECK_OK`가 나와야 해요.

## 구조

- JS의 `var Core = (function () { ... })()` 안 전부가 **클래스 하나(CoreRules)의 멤버**예요. 함수는 멤버 함수, 모듈 수준 변수는 멤버 변수.
- **이름은 JS 그대로**(camelCase): 함수 이름, 지역 변수, 객체 키 전부. 나중에 JS와 나란히 놓고 비교하기 쉽게요.
  - 예외: `free`(genFloor 안의 함수)는 GDScript의 `Object.free`와 겹쳐서 `freeC`로.
  - GDScript 예약어와 겹치는 지역 변수(`match`, `class`, `func`, `signal`, `in`, `is`, `as`, `not`, `and`, `or`, `self`, `pass`, `await`, `const`, `enum`, `static`, `var`, `extends`, `tool`, `breakpoint`, `preload`)는 뒤에 `_`를 붙여요(`match_`).
- 모듈 수준 변수 가운데 데이터로 계산하는 것(예: `TOOL_BY_ID`, `W`, `H`)은 `var TOOL_BY_ID := {}`처럼 비워 선언하고, 조각마다 하나씩 있는 `_initC1()`…`_initC4()` 안에서 채워요. 상수(`DIRS` 등)는 선언에서 바로 써도 돼요.
- 공개 API는 JS의 `return { ... }`에 있는 이름 그대로 멤버 함수로 부르면 돼요(`core.newRun(seed)`).
- 가변 인자 `hashSeed(a, b, c)` → `J.hashSeed([a, b, c])`. `rngFrom(seed)` → `J.rngFrom(seed)`가 Callable을 돌려줘요: `rng.call()`.
- JS 쪽 `rngFrom`, `hashSeed` 멤버는 `J`로 넘기는 얇은 함수로만 남겨요(`func rngFrom(seed): return J.rngFrom(seed)`).

## 도구 함수(TOOLS의 hooks, badge, use, left, iconNow, rowDone)

`core/parts/10_tools_a.gd`는 `func _toolFnsA() -> Dictionary`, `11_tools_b.gd`는 `_toolFnsB()` 하나를 둬요. 도구 id → 함수 사전:

```gdscript
func _toolFnsA() -> Dictionary:
	return {
		"whetstone": {"hooks": {
			"on_treasure": func(ctx, ev):
				if ev.dig and ctx.streak() >= ctx.streakCap(): ctx.addCandle(2, ""),
		}},
		"pick7": {
			"badge": func(ctx): return J.mod(J.or2(ctx.runState().get("n"), 0), 7),
			"hooks": {"on_treasure": func(ctx, ev): ...},
		},
	}
```

- 훅 모양은 `func(ctx, ev)`, badge는 `func(ctx)`, 나머지(use, left 등)는 JS 인자 그대로.
- ctx는 `ToolCtx` 객체예요. JS와 같은 이름으로 불러요: `ctx.streakUp(1, "콤보 +1")`, `ctx.run`, `ctx.state`, `ctx.keep`, `ctx.tool`.
- JS 훅 안의 `this`(그 도구)는 `TOOL_BY_ID["그 id"]`로.
- 여러 줄 람다는 들여쓰기로 써요. 람다 끝의 쉼표 위치는 Godot 4 문법(람다 본문 다음 줄에 `,`)을 지켜요. 헷갈리면 람다 대신 멤버 함수 `func _h_whetstone_on_treasure(ctx, ev)`를 만들고 `Callable(self, "_h_whetstone_on_treasure")` 또는 `_h_whetstone_on_treasure`(메서드 참조)로 넣어도 돼요. **이쪽을 권해요**(읽기 쉽고 오류 줄이 정확해요).

## JS → GDScript 바꾸기(반드시)

### 값과 참거짓
- 객체 → `Dictionary`(키는 늘 String), 배열 → `Array`. `undefined` → `null`.
- **참거짓**: GDScript에서는 빈 배열·빈 사전이 거짓이에요(JS는 참). 배열·사전이 "있는지"는 `!= null`로 봐요. 그 밖에 값이 무엇인지 모를 때는 `J.t(v)`.
- **`a || b`, `a && b`는 값을 돌려줘요**(GDScript `or`/`and`는 bool). 값이 필요하면 `J.or2(a, b)` / `J.and2(a, b)`. 오른쪽에 부작용·비싼 계산이 있으면 `if`로 풀어요. 조건문 안의 `||`, `&&`는 `or`, `and`로 써도 되지만 피연산자가 배열·사전이면 `!= null`로.
- 없는 키 읽기: JS `o.k`가 undefined일 수 있으면 `o.get("k")`(또는 `J.g(o, "k")`). 늘 있는 키는 `o.k`.
- `delete o.k` → `o.erase("k")`. `k in o` / `o.hasOwnProperty(k)` → `o.has(k)`.
- `===`/`==` 비교에 숫자와 글자가 섞이거나 int/float가 섞일 수 있으면 `J.eq(a, b)`.

### 숫자(가장 위험)
- JS 숫자는 다 float, GDScript는 int와 float가 달라요. **int와 float는 사전 키·`has`·`find`에서 서로 다른 값**이에요(`[1].has(1.0) == false`).
- 나눗셈: JS `a / b`는 늘 실수 → `J.div(a, b)` 또는 `a / float(b)`. 정수끼리 `/`를 그대로 쓰면 버림이 돼요.
- `Math.floor` → `floori`, `Math.ceil` → `ceili`, `Math.round` → `J.round_`(.5는 위로, GDScript `round`와 달라요), `Math.trunc`/`x | 0`(작은 값) → `int(x)` 또는 `J.i32`.
- `%` → 정수끼리면 `%`, 실수가 섞이면 `J.mod`.
- 비트 연산(`>>>`, `|`, `^`, `&`, `Math.imul`)은 전부 `J.u32`, `J.i32`, `J.urs`, `J.bxor`, `J.bor`, `J.band`, `J.imul`로. GDScript 정수는 64비트라 그대로 쓰면 값이 달라요.
- 돈, 개수, 좌표, 칸 번호, 깊이, 날짜, 콤보 단계처럼 정수인 값은 **int로 저장**해요. 실수 계산 뒤 정수로 쓰는 값은 `floori`/`J.round_`로 int로 만들어요. 그래도 float가 될 수 있는 값을 배열에서 찾거나, 사전 키로 쓰거나, 글자로 찍기 전에는 `J.num(x)`.
- 숫자로 객체를 찾으면 JS는 키를 글자로 바꿔요: `CONFIG.treasureValue[tier]` → `CONFIG.treasureValue[J.k(tier)]`. 데이터의 숫자 키는 전부 String이에요.
- `Math.max(a, b)`/`Math.min` → `max`/`min`(정수끼리면 `maxi`/`mini`로 int 유지). `Math.max.apply(null, arr)` → `J.maxOf(arr)`.
- `Math.random()`과 `Date.now()`는 규칙 결과에 쓰이면 안 돼요. JS에서 시드가 없을 때만 쓰는 자리는 `randi()`/`Time.get_ticks_msec()`로.

### 글자
- `String(x)`, `'' + x`, 글자와 숫자 `+` → `J.str_(x)`(정수 float는 `3`, JS처럼). GDScript `str(3.0)`은 `"3.0"`이라 안 돼요.
- `s.replace('{n}', x)` → `J.replace1(s, "{n}", x)`(JS는 **처음 하나만** 바꿔요. GDScript `replace`는 전부). 정규식 replace는 `RegEx`로.
- `s.length` → `s.length()`, `charCodeAt(i)` → `unicode_at(i)`, `padStart` → `J.padStart`, `toFixed(n)` → `J.toFixed(x, n)`, `arr.join(sep)` → `J.join(arr, sep)`.

### 배열
- `forEach` → `for` 반복문. `map`/`filter` → `.map(func(x): ...)`/`.filter(...)`(람다 안에서 바깥 지역 변수를 바꾸지 않을 때만). `some` → `.any(...)`, `every` → `.all(...)`, `reduce` → 반복문 또는 `.reduce(func(acc, x): ..., init)`.
- `indexOf`, `includes` → `J.indexOf`, `J.has`(int/float 섞임 대비). 글자 배열이면 `.find`/`.has`도 괜찮아요.
- `sort(cmp)` → `J.sort(arr, cmp)`(**안정 정렬**. GDScript `sort_custom`은 안정 정렬이 아니라 결과가 달라져요). cmp는 JS처럼 음수/0/양수를 돌려줘요.
- `splice` → `J.splice(arr, start, n, [넣을 것])`, `slice` → `.slice(a, b)`(b가 음수면 `arr.size() + b`), `concat` → `J.concat(a, [b, c])`, `push` → `append`, `pop` → `pop_back`, `shift` → `pop_front`, `unshift` → `push_front`, `Object.keys` → `.keys()`, `Object.assign(a, b)` → `J.assign(a, [b])`, `JSON.parse(JSON.stringify(x))` → `J.clone(x)`, `new Array(n).fill(v)` → `J.fill(n, v)`.
- 배열 길이 `arr.length` → `arr.size()`. 범위를 넘는 `arr[i]`는 JS에서 undefined지만 GDScript는 오류예요 → `J.g(arr, i)`.

### 함수 안의 함수(클로저) — 꼭 확인
- GDScript에는 함수 안에 이름 있는 함수를 둘 수 없어요. JS 안쪽 함수는 **람다**(`var freeC = func(c): ...`, 부를 때 `freeC.call(c)`)나 **멤버 함수**(필요한 값을 인자로 넘김)로 바꿔요.
- **람다는 바깥 지역 변수를 만들 때의 값으로 복사해 가져가요.** 바깥의 숫자·글자 변수를 람다 안에서 바꾸거나, 람다를 만든 뒤 바깥에서 바뀐 값을 람다가 읽어야 하면 그 값들을 사전 하나에 넣어요(`var L := {"count": 0}` → `L.count += 1`). 배열·사전은 같은 것을 가리키니 괜찮아요.
- JS 안쪽 함수가 자기 자신을 부르면(재귀) 멤버 함수로 빼요.

### 흐름
- `switch` → `match`(JS의 아래로 흘러내림이 있으면 if로). `for (var k in o)` → `for k in o.keys()`. `try/catch` → 대개 필요 없음. 쓰던 이유를 주석으로.
- 삼항 `a ? b : c` → `b if a else c`.
- 함수 기본값·`arguments`는 인자 기본값으로.

## 범위

- v2.2 시험 프리셋만 옮겨요(데이터가 이미 v2.2 값). `feat('gang')`처럼 v2.2에서 꺼진 장치 분기도 **지우지 말고 그대로 옮겨요**(한 줄씩 비교하기 쉽게). `applyPreset`, `PRESETS`는 옮기지 않아요.
- 화면 문구(TEXT의 글귀)는 데이터에 있어요. 코드 안에 직접 쓴 한국어 문구는 그대로 옮겨요.
- 주석은 JS 주석을 짧게 옮겨요. 바꾼 곳(예: 클로저를 사전으로)은 `# JS와 달리:` 주석으로 남겨요.

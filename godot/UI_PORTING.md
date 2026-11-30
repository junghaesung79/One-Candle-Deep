# 화면 옮기기 약속(회색 상자 단계)

목표: 웹 프로토타입(prototype/src/ui.js, prototype/index.html)의 화면을 Godot에서 **같은 정보, 같은 순서, 같은 문구, 같은 흐름**으로 돌게 해요. 그림·연출·소리는 아직 넣지 않아요(사각형과 글자). 손맛은 다음 단계에서 Godot으로 맞춰요.

## 뼈대(이미 있음)

| 파일 | 내용 |
|---|---|
| `ui/main.tscn`, `ui/main.gd` | 1280×720. `core`(CoreRules), `run`(판 Dictionary), `ui`(화면 상태), `settings`, `codex`. 장면 고르기(`scene_name`), 보기 창(`look_name`), 행동 래퍼(`act`), 저장, 키(Esc·Tab·R·디버그 F키) |
| `ui/kit.gd` (`Kit`) | 색(웹 CSS 값), `panel`, `label`, `para`, `rich`(BBCode), `button`, `hbox`, `vbox`, `dim`, `dialog`, `clear`, `fmt` |
| `core/core_rules.gd` (`CoreRules`) | 규칙. 함수 이름은 JS `Core.*`와 같아요(`m.core.priceOf(run, id)`) |

## 화면 조각 만드는 법

- 장면·보기 창 하나 = `ui/screens/<이름>.gd` 하나. 안에 `static func build(m) -> Control`(m은 main). 돌려준 Control을 main이 화면에 얹어요. 화면은 상태가 바뀔 때마다 **통째로 다시 만들어요**(웹처럼). 그래서 조각은 상태를 들고 있지 않아요. 잠깐 쓰는 화면 상태는 `m.ui`에 넣어요(예: `m.ui.shopSel`).
- 장면 이름(main.scene_name): `title`, `opening`, `setup`(deed 단계 = 판 준비·권리증), `deed_late`, `gift`, `box`, `settle`, `payment`, `shop`, `back_room`, `final`.
- 보기 창 이름(main.look_name, `m.set_look("cal")`로 열고 `m.set_look(null)`로 닫음): `pause`, `settings`, `guide`, `codex`, `cal`, `bag`, `confirm`.
- 행동: `m.act("buy", [slot])`는 `core.buy(run, slot)`를 부르고 저장·다시 그리기까지 해요. 돌려준 값으로 결과(`ok`, 문구)를 봐요. run이 아닌 첫 인자를 받는 규칙 함수는 `m.core.xxx(...)` 뒤에 `m.after_action()`.
- 확인 창: `m.ask_confirm("문구", "확인 단추", func(): ...)`. 브라우저 confirm 같은 시스템 창은 쓰지 않아요.
- 좌표는 웹과 같은 1280×720 픽셀. 웹 CSS의 left/top/width/height를 그대로 옮기면 돼요. 판(board_view)은 (44, 64) 720×528, 오른쪽 띠는 (808, 12) 432×692, 머리 줄은 (40, 8) 728×48.
- 판 안 장면(정산·도장·상점 등)은 날짜·달력·톱니 줄(오른쪽 띠 맨 위 runBar)을 가리지 않아요(웹 `#stage.page`: 장면은 위 72 px를 비움). hud.gd가 `set_scene(name)`을 받아 그 줄을 장면 위에 남겨요.

## 문구

- 화면 문구는 웹 ui.js / core TEXT 의 글귀를 **글자 하나 다르지 않게** 옮겨요(합니다체, 인물 대사는 인물 말투). 숫자는 `Kit.fmt`(세 자리 쉼표) 또는 core의 `fmt`.
- 내부 코드(R12, 함수 이름), 이모지, 키 안내를 화면에 쓰지 않아요(설정 창 한 줄만 예외).
- 화면에서 '판' 대신 '계약', 계약금·중도금·잔금 대신 '도장', 날 수는 '3일'.

## 그림 없이 그리기

- 칸·도구·보물·인물은 색 사각형 + 짧은 글자(도구는 `short` 이름, 희귀도 테두리 색 `Kit.RARITY`). 지뢰·보물·계단·X·O 같은 판 위 표시는 board_view가 도형과 글자로.
- 픽셀 그림(sprites.js)은 옮기지 않아요. 자리와 크기만 맞춰요.
- 연출(날아가는 숫자, 흔들림, 계산 연출, 답 공개 쓸기)은 넣지 않아요. 결과 글귀(기록 줄)는 보여 줘요.

## 같이 쓰는 것

- 판 밖 기록(통계·열림·도감 표시): `ui/meta.gd`(`class_name Meta`, static 함수, 첫 인자 m). JS ui.js의 같은 이름 함수를 옮긴 것: `countRun`, `charOpen`, `openChars`, `gradeOpenOf`, `gradeOpenMax`, `clearedOf`, `poolStageNow`, `nextToolsLine`, `statsLine`, `bestLine`, `codexMark`, `ruleSeen`, `tipSeen`, `markTip`, `stampIdx`, `stampNm`, `gradeName`, `dayHead`, `dayLeft`, `seedLine`. 저장은 `m.settings`(통계·열림·설정)와 `m.codex`(도감). 이 파일은 타이틀·판 준비를 맡은 쪽이 만들어요. 다른 쪽은 이 이름으로 불러요(아직 없으면 그 자리만 임시로 두고 보고에 적어요).
- main.gd는 타이틀·판 준비 쪽만 고쳐요(`start_new_run`, `resume`, `go_title`, `give_up`을 JS startNewRun 등에 맞게). 다른 쪽이 main.gd에 필요한 것이 있으면 보고에 적어요.

## 확인

- 문법: `cd godot && godot --headless --import` 뒤 오류가 없어야 해요(다른 사람이 동시에 돌려도 괜찮아요).
- 흐름: `tools/` 아래 임시 스크립트로 main.tscn을 띄우고 규칙 함수로 그 장면까지 몰아간 뒤(예: `m.start_new_run(false)`, `m.core.debugEndDay(m.run)` …) `m.refresh()`가 오류 없이 도는지 봐요. `SceneTree`의 `_initialize`/`_process`를 쓰고(이 문서 옆 `tools/smoke_example.gd`), 다 쓰면 지워요.
- 화면을 눈으로 보는 확인은 마지막에 한꺼번에 해요(창을 띄워야 해서).

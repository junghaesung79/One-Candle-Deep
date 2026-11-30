import { Core, CONFIG, TEXT, RULES, MUTATIONS, TUTORIAL, TREASURE_NAMES, CHARACTERS, TOOLS } from './core.js';
import { SPR, iconHtml, sprUrl, mkSprite } from './sprites.js';

// ================= 화면, 입력, 연출 (배치·시간: 03_art_ui.md v0.3 3.6, 6장) =================
var run = null;
var settings = { shake: true, flash: true, tutorialDone: false, best: 0, aim: false, openingSeen: false, gradeOpen: 1, grade: 1, bestBy: {}, bubblesOnce: {} };   // R92: 조준(기본 꺼짐, 끄면 옆 칸은 한 번에 캐고 X는 한 번에 터뜨려요). R87: 키보드 단축키·범례·말풍선은 늘 켜짐
try { var sv = JSON.parse(localStorage.getItem('ocd2_settings') || 'null'); if (sv) settings = Object.assign(settings, sv); } catch (e) {}
// 주소 뒤에 ?preset=v21 을 붙이면 2차 기획 v2.1 규칙으로 해 볼 수 있어요(플레이테스트 비교용)
try { var qpreset = new URLSearchParams(location.search).get('preset'); if (qpreset) Core.applyPreset(qpreset); } catch (e) {}
function saveSettings() { try { localStorage.setItem('ocd2_settings', JSON.stringify(settings)); } catch (e) {} }
// 도감(Balatro처럼 처음엔 이름이 가려져 있고, 얻을 때마다 열려요). 이 브라우저에 남아요
var CODEX_KEY = 'ocd2_codex';
var codex = (function () { try { return JSON.parse(localStorage.getItem(CODEX_KEY) || '{}') || {}; } catch (e) { return {}; } })();
if (!codex.seen) codex.seen = {};
function codexMark(ids) { var nw = []; ids.forEach(function (id) { if (id && !codex.seen[id]) { codex.seen[id] = 1; nw.push(id); } }); if (nw.length) { try { localStorage.setItem(CODEX_KEY, JSON.stringify(codex)); } catch (e) {} } return nw; }
// 처음 가진 도구는 이름이 열려요: 칸이 금빛으로 번지고 설명 칸에 이름을 띄워요
function reveal(ids) {
  var nw = codexMark(ids); if (!nw.length || typeof ui === 'undefined') return;
  var now = performance.now();
  nw.forEach(function (id) { ui.revealAt[id] = now; });
  if (run) (run.newSeen = run.newSeen || []).push.apply(run.newSeen, nw);
  var t = Core.TOOL_BY_ID[nw[nw.length - 1]] || Core.KEEP_BY_ID[nw[nw.length - 1]];
  ui.desc = '<span class="acc">' + TEXT.revealed + '</span> <b>' + esc(t.name) + '</b><br>' + esc(t.desc); ui.hudDirty = true;
  ui.shopNote = { h: ui.desc, at: now };   // 상점에서는 판 위 설명 칸이 안 보여서, 상점 설명 칸에도 띄워요
}
// 안 가져 본 도구는 이름을 가려요(효과는 보여요). 도감과 같은 규칙
function tName(id) { return codex.seen[id] ? Core.TOOL_BY_ID[id].name : TEXT.unknownTool; }
function kName(id) { return codex.seen[id] ? Core.KEEP_BY_ID[id].name : TEXT.unknownKeep; }

var T = 48, BW = CONFIG.W, BH = CONFIG.H, BOX = 44, BOY = 64;   // 판 왼쪽 위(무대 좌표)
var ui = { sub: null, sel: 0, debugReveal: false, hover: null, shownAt: 0, rHold: null, hudDirty: true, desc: null,
           bubbleQ: [], bubble: null, bubblesSeen: {}, tipAt: {}, pairHints: 0, flys: [], pocketPending: 0, logFrom: 0, seenMine: false,
           rulesSeen: {}, settleT0: 0, payT0: 0, lastCandle: null, shopSel: -1, slotPop: {}, keepPop: {}, revealAt: {}, toolIcon: {}, streakFx: null, pendingBreak: null };
var anim = { pend: {}, shake: [], flashUntil: 0, pops: [], stopUntil: 0, numBlink: {}, blame: null, pairHint: null, emberT: 0, floorT: 0 };
var sched = [];
var stage = document.getElementById('stage'), board = document.getElementById('board'), bctx = board.getContext('2d');
bctx.imageSmoothingEnabled = false;
var $ = function (id) { return document.getElementById(id); };
var NUMC = { 1: '#8fd3ff', 2: '#9be37a', 3: '#ffd25a', 4: '#ff9a4d', 5: '#ff6b6b', 6: '#d58cff', 7: '#f1ece2', 8: '#a59fb3' };
var fmt = Core.fmt;
// 숫자 폰트: Press Start 2P를 불러오면 판 숫자에도 쓰고, 못 불러오면 시스템 고정폭 글꼴로 그린다
var NUMFONT = 'Consolas, Menlo, "Courier New", monospace', psReady = false;
if (document.fonts && document.fonts.load) document.fonts.load('20px "Press Start 2P"').then(function (faces) { psReady = !!(faces && faces.length); ui.hudDirty = true; }, function () {});   // 글꼴을 못 받았으면(인터넷 없음 등) check()가 참이어도 굵은 고정폭 글꼴로 그려요
if (document.fonts && document.fonts.load) document.fonts.load('bold 12px Galmuri11').then(function () { ui.hudDirty = true; }, function () {});   // 판 위 글씨(갈무리11)가 늦게 오면 다시 그려요
function numFont(px) { return psReady ? Math.round(px * 0.8) + 'px "Press Start 2P", ' + NUMFONT : 'bold ' + px + 'px ' + NUMFONT; }
function esc(s) { return String(s).replace(/[&<>"]/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;' }[c]; }); }

function fitStage() {
  var s = Math.min(window.innerWidth / 1280, window.innerHeight / 720);
  if (s >= 1) s = Math.floor(s);
  stage.style.transform = 'scale(' + s + ')';
  stage.style.left = Math.max(0, (window.innerWidth - 1280 * s) / 2) + 'px';
  stage.style.top = Math.max(0, (window.innerHeight - 720 * s) / 2) + 'px';
}
window.addEventListener('resize', fitStage);

// ---------- 예약 실행(계산 연출, 팝업). 아무 입력이나 받으면 남은 단계를 즉시 놓는다(6.0) ----------
function after(ms, fn) { sched.push({ t: performance.now() + ms, fn: fn }); }
function runSched(now) {
  if (!sched.length) return;
  var due = sched.filter(function (s) { return s.t <= now; });
  if (!due.length) return;
  sched = sched.filter(function (s) { return s.t > now; });
  due.sort(function (a, b) { return a.t - b.t; }).forEach(function (s) { s.fn(); });
}
function flushAll() {
  var guard = 0;
  while (sched.length && guard++ < 50) { var list = sched; sched = []; list.sort(function (a, b) { return a.t - b.t; }).forEach(function (s) { s.fn(); }); }
  ui.flys.slice().forEach(function (f) { finishFly(f); });
  anim.pend = {};
  anim.stopUntil = 0;
  ui.hudDirty = true;
}

// ---------- 새 판 ----------
function todayStr() { var t = new Date(); return t.getFullYear() + '-' + String(t.getMonth() + 1).padStart(2, '0') + '-' + String(t.getDate()).padStart(2, '0'); }
// ---------- 통계(R91): 판 수, 완납, 연속 완납. 판이 끝나거나 진행 중인 판을 버리면 한 판 ----------
function countRun(won) {
  if (!run || run.statDone) return;
  run.statDone = true;
  var S = settings.stats || (settings.stats = { plays: 0, clears: 0, streak: 0, bestStreak: 0 });
  var before = openChars(), st0 = Core.poolStageFor(S.maxStamps);
  S.plays++; S.maxStamps = Math.max(S.maxStamps || 0, run.stamps || 0);
  var st1 = Core.poolStageFor(S.maxStamps); if (CONFIG.features.toolStages && st1 > st0) run.newStage = { from: st0, to: st1 };   // 판 끝 '이번 계약에서 열린 것'에 새 연장
  var R = run.stats || {};   // 새 캐릭터 열기에 쓰는 기록(판을 넘어 모아요)
  S.goblets = (S.goblets || 0) + (R.goblets || 0); S.oFloorMax = Math.max(S.oFloorMax || 0, R.oFloorMax || 0); S.collapses = (S.collapses || 0) + (R.collapses || 0);
  S.blastMines = (S.blastMines || 0) + (R.blastMines || 0); S.xFloor10 = (S.xFloor10 || 0) + (R.xFloor10 || 0);
  if (won) { S.clears++; S.streak++; S.bestStreak = Math.max(S.bestStreak, S.streak); } else S.streak = 0;
  saveSettings();
  run.newChars = openChars().filter(function (id) { return before.indexOf(id) < 0; });   // 판 끝 화면 '이번 계약에서 열린 것'
}
// 캐릭터 열기(01 15.6): 광부는 처음부터, 나머지는 조건을 채우면 열려요. 잠긴 사람은 실루엣과 조건만
function charOpen(id) {
  var S = settings.stats || {}, B = settings.bestBy || {};
  if (id === 'miner') return true;
  if (id === 'surveyor') return (S.plays || 0) >= 1;
  if (id === 'defuser') return (S.clears || 0) >= 1;
  if (id === 'gambler') return (S.maxStamps || 0) >= 3;
  if (id === 'blaster') return (B['grade:2'] || 0) > 0 || gradeOpenMax() >= 3;
  if (id === 'jeweler') return (S.goblets || 0) >= 1;
  if (id === 'veiner') return (S.oFloorMax || 0) >= 5;
  if (id === 'foreman') return (S.collapses || 0) >= 1;
  if (id === 'carpenter') return (S.blastMines || 0) >= 100;
  if (id === 'powderman') return (S.xFloor10 || 0) >= 1;
  return true;
}
function poolStageNow() { return Core.poolStageFor((settings.stats || {}).maxStamps); }   // 지금까지 찍어 본 가장 많은 도장 수 → 도구 풀 단계
function nextToolsLine() {   // 다음 단계가 남았으면 '다음 연장: 두 번째 도장(6일째)을 찍으면 13종이 더 들어옵니다'
  if (!CONFIG.features.toolStages) return '';
  var k = poolStageNow(), P = CONFIG.payments || [], names = Core.stampNames(run);
  if (k >= CONFIG.toolStages.length - 1 || !P[k]) return '';
  return TEXT.firstRun.nextTools.replace('{name}', names[k] || '').replace('{day}', P[k].day).replace('{n}', Core.stageCount(k + 1));
}
function openChars() { return CHARACTERS.filter(function (c) { return charOpen(c.id); }).map(function (c) { return c.id; }); }
// 갱 등급은 캐릭터마다 따로 열려요(R155). 예전 저장(모두 함께 쓰던 등급)은 그때 열려 있던 사람 모두에게 나눠 줘요
function gradeOpenOf(id) {
  if (!settings.gradeOpenBy) { settings.gradeOpenBy = {}; var legacy = settings.gradeOpen || 1; if (legacy > 1) { if (!settings.clearedBy) settings.clearedBy = {}; openChars().forEach(function (c) { settings.gradeOpenBy[c] = legacy; settings.clearedBy[c] = Math.max(settings.clearedBy[c] || 0, legacy - 1); }); } saveSettings(); }
  return settings.gradeOpenBy[id || 'miner'] || 1;
}
function gradeOpenMax() { return CHARACTERS.reduce(function (a, c) { return Math.max(a, (settings.gradeOpenBy || {})[c.id] || 1); }, settings.gradeOpen || 1); }   // 예전 저장의 등급도 함께 봐요
function clearedOf(id) { return (settings.clearedBy || {})[id || 'miner'] || 0; }   // 그 사람으로 완납한 가장 높은 등급
function withRo(w) { var c = w.charCodeAt(w.length - 1) - 0xac00; if (c < 0 || c > 11171) return w + '로'; var j = c % 28; return w + (j === 0 || j === 8 ? '로' : '으로'); }   // 받침 없거나 ㄹ이면 '로'
function statsLine() {
  var S = settings.stats; if (!S || !S.plays) return '아직 끝낸 계약이 없습니다';
  return '계약 ' + S.plays + '번' + ' · 완납 ' + S.clears + '(' + Math.round(S.clears / S.plays * 100) + '%) · 연속 완납 ' + S.streak + '(최고 ' + S.bestStreak + ')';
}
function bestLine() {
  var B = settings.bestBy || {}, out = [];
  for (var g = 1; g <= 3; g++) { var v = B['grade:' + g] || (g === 1 ? settings.best || 0 : 0); if (v) out.push(gradeName(g) + ' ' + fmt(v)); }
  return out.length ? '최고 점수 ' + out.join(' · ') : '';
}
function startNewRun(tutorial, o) {
  o = o || {};
  if (inProgress(run)) countRun(false);   // 진행 중인 판을 버리면 진 판으로 세요
  clearSave(); ui.title = false;
  var who = charOpen(settings.char || 'miner') ? settings.char || 'miner' : 'miner';
  var grade = tutorial ? 1 : Math.max(1, Math.min(gradeOpenOf(who), o.grade || settings.grade || 1));
  var daily = !tutorial && o.daily ? todayStr() : null;
  var seedSet = !tutorial && !daily && o.seed != null;   // 시드를 넣은 판
  var seed = tutorial ? TUTORIAL.seed : daily ? Core.dailySeed(daily) : seedSet ? o.seed : Core.randomSeed();
  var poolStage = daily || seedSet ? null : poolStageNow();   // 도구 풀 단계(R157). 오늘의 광산과 시드 판은 모두가 같은 판을 받게 모든 연장
  run = Core.newRun(seed, { tutorial: tutorial, record: true, grade: daily ? 1 : grade, daily: daily, char: who, poolStage: poolStage });   // 기록 장치: 하루마다 플레이 기록을 남겨요. 오늘의 광산은 모두 같은 씨앗, 등급 1
  run.seedSet = seedSet;
  resetView(); ui.peekChar = null; ui.peekGrade = null;
  ui.opening = tutorial && !settings.openingSeen ? 0 : null;   // R52: 첫 판만 자동
  if (tutorial && ui.opening == null) { run.deedLater = true; beginDay(); return; }   // 첫 판 안내는 판 준비 없이 곧장 지하 1층(권리증은 첫 밤에)
  renderOverlay(); ui.hudDirty = true;
}
function ruleSeen(r) { ui.rulesSeen[r] = true; if (!settings.rulesSeen) settings.rulesSeen = {}; if (!settings.rulesSeen[r]) { settings.rulesSeen[r] = 1; saveSettings(); } }
function resetView() {
  sched = []; ui.flys.forEach(function (f) { if (f.el.parentNode) f.el.remove(); }); ui.flys = []; ui.pocketPending = 0;
  ui.sub = null; ui.sel = 0; ui.bubblesSeen = {}; ui.pairHints = 0; ui.seenMine = false; ui.firstBreakDone = false; ui.rulesSeen = {}; ui.bubbleQ = []; hideBubble(); ui.noteQ = []; ui.note = null; ui.evQ = []; ui.evCur = null; ui.coachPrev = null; ui.coachDoneAt = 0; ui.coachKey = null;
  ui.shownAt = performance.now(); ui.mode = null; ui.aim = null; ui.judge = null;
  anim.pend = {}; anim.pops = [];
}

// ---------- 판 저장과 이어하기(01 18장) ----------
// 판 상태는 함수 없는 자료라서 통째로 적어요. 판이 끝나면 지워요. 규칙 판본이나 프리셋이 다르면 이어하지 않아요
var RUN_KEY = 'ocd2_run', SAVE_V = 1;
var UI_KEEP = ['logFrom', 'dayClicks', 'dayRecorded', 'giftLine', 'bubblesSeen', 'rulesSeen', 'seenMine', 'firstBreakDone', 'pairHints'];
function inProgress(r) { return !!r && r.phase !== 'final' && !!(r.d || r.day > 1); }
function clearSave() { try { localStorage.removeItem(RUN_KEY); } catch (e) {} }
function saveRun() {
  if (!run || run.practice) return;   // 임시 연습 판(타이틀 임시 단추)은 저장하지 않아요
  if (run.phase === 'final') { clearSave(); return; }
  if (!inProgress(run)) return;
  var u = {}; UI_KEEP.forEach(function (k) { u[k] = ui[k]; }); u.dayMs = ui.dayT0 ? Date.now() - ui.dayT0 : 0;
  var fx = run.fx; run.fx = [];
  try { localStorage.setItem(RUN_KEY, JSON.stringify({ v: SAVE_V, gen: CONFIG.genVersion, preset: CONFIG.preset, at: Date.now(), run: run, ui: u })); } catch (e) {}
  run.fx = fx;
}
function loadSave() {
  try {
    var s = JSON.parse(localStorage.getItem(RUN_KEY) || 'null');
    if (s && s.v === SAVE_V && s.gen === CONFIG.genVersion && s.preset === CONFIG.preset && inProgress(s.run)) return s;
  } catch (e) {}
  return null;
}
function resumeRun(s) {
  run = s.run; run.fx = []; ui.title = false; ui.save = null;
  resetView();
  UI_KEEP.forEach(function (k) { if (s.ui && k in s.ui) ui[k] = s.ui[k]; });
  ui.dayT0 = s.ui && s.ui.dayMs ? Date.now() - s.ui.dayMs : 0;
  ui.lastCandle = run.d ? run.d.candle : null; ui.opening = null;
  afterAction.lastPhase = run.phase;
  renderOverlay(); ui.hudDirty = true;
}
window.addEventListener('pagehide', saveRun);
document.addEventListener('visibilitychange', function () { if (document.hidden) saveRun(); });
function beginDay() {
  if (run.orders.length && !run.order) Core.chooseOrder(run, ui.sel || 0);
  var before = run.logSeq;
  Core.startDay(run);
  ui.logFrom = before;   // 하루 시작 때 로그를 비움(그날 로그만)
  if (ui.giftLine) { run.log.push({ text: ui.giftLine, id: ++run.logSeq }); ui.giftLine = null; }
  ui.lastCandle = run.d.candle; ui.pocketPending = 0;
  ui.dayT0 = Date.now(); ui.dayClicks = 0; ui.dayRecorded = false; ui.judge = null;
  ui.sub = null;
  drainFx(); renderOverlay(); ui.hudDirty = true;
}

// ---------- 날아가는 팝업 ----------
function stageXY(cx, cy) { return { x: BOX + cx * T + T / 2, y: BOY + cy * T + T / 2 }; }
var POCKET_XY = { x: 1200, y: 36 }, CANDLE_XY = { x: 930, y: 140 };
function addFly(o) {
  var el = document.createElement('div'); el.className = 'pop'; el.style.display = 'none';
  el.style.fontSize = (o.size || 16) + 'px'; el.style.color = o.color || '#ffd25a';
  $('fxLayer').appendChild(el);
  var f = Object.assign({ el: el, born: performance.now(), showAt: 0, flyAt: 660, flyDur: 350, rise: 24, steps: [], tx: POCKET_XY.x, ty: POCKET_XY.y, total: 0 }, o);
  ui.flys.push(f);
  return f;
}
function finishFly(f) {
  if (f.done) return;
  f.done = true;
  if (f.el.parentNode) f.el.remove();
  ui.flys.splice(ui.flys.indexOf(f), 1);
  if (f.pocket) { ui.pocketPending = Math.max(0, ui.pocketPending - f.pocket); blinkEl('pocketBox', 'blink', 200); }
  if (f.onArrive) f.onArrive();
  ui.hudDirty = true;
}
function updateFlys(now) {
  ui.flys.slice().forEach(function (f) {
    var k = now - f.born;
    if (k < f.showAt) { f.el.style.display = 'none'; return; }
    f.el.style.display = 'block';
    var html = '';
    for (var i = 0; i < f.steps.length; i++) if (k >= f.steps[i].t) html = f.steps[i].h;
    if (!f.clamped && f.steps.length) {   // 판 가장자리에서 캔 값 글씨가 판 밖(오른쪽 칸)으로 넘치지 않게, 가장 긴 마지막 글로 재서 한 번만 옮겨요
      f.clamped = true;
      if (f.x >= BOX && f.x <= BOX + BW * T) {   // 촛불 칸 옆처럼 판 밖에서 뜨는 글씨는 그대로
        f.el.innerHTML = f.steps[f.steps.length - 1].h;
        var hw = f.el.offsetWidth / 2, lo = BOX + hw + 4, hi = BOX + BW * T - hw - 4;
        if (hi > lo) f.x = Math.max(lo, Math.min(hi, f.x));
        f.el._h = null;
      }
    }
    if (f.el._h !== html) { f.el.innerHTML = html; f.el._h = html; }
    var x = f.x, y = f.y - Math.min(1, (k - f.showAt) / 200) * f.rise, op = 1, sc = 1;
    if (f.flyAt != null && k >= f.flyAt) {
      var p = Math.min(1, (k - f.flyAt) / f.flyDur), e = p * p;
      x = x + (f.tx - x) * e; y = y + (f.ty - y) * e; sc = 1 - 0.4 * p;
      if (p >= 1) { finishFly(f); return; }
    } else if (f.fadeAt != null && k >= f.fadeAt) {
      op = Math.max(0, 1 - (k - f.fadeAt) / 300); if (op <= 0) { finishFly(f); return; }
    }
    f.el.style.left = x + 'px'; f.el.style.top = y + 'px'; f.el.style.opacity = op;
    f.el.style.transform = 'translate(-50%,-50%) scale(' + sc + ')';
  });
}
function multTxt(m) { return '×' + (Math.round(m * 100) / 100); }   // 콤보 한 단계 +0.25(R132)라 소수 둘째 자리까지
function blinkEl(id, cls, ms) { var e = $(id); if (!e) return; e.classList.add(cls); clearTimeout(e['_t' + cls]); e['_t' + cls] = setTimeout(function () { e.classList.remove(cls); }, ms); }

// ---------- 연출 큐 ----------
function addShake(px, ms, exp) { if (!settings.shake) return; anim.shake.push({ a: px, ms: ms, t0: performance.now(), exp: !!exp }); }
function drainFx() {
  if (!run) return;
  if (!run.d) { run.fx = []; return; }
  var now = performance.now(), list = run.fx; run.fx = [];
  var procs = [], gainIdx = 0, hadGain = false, gainAnchor = null;
  list.forEach(function (e) {
    switch (e.t) {
      case 'candle': candleFloat(e.delta); break;
      case 'break': ui.firstBreakDone = true; addShake(2, 120); anim.stopUntil = Math.max(anim.stopUntil, now + 70); break;
      case 'open': {
        var start, total = CONFIG.fx.chainMaxMs;
        if (e.floorStart) { start = now + 350; anim.floorT = now; ruleSeen(run.d.floor.rule); }
        else start = now + (e.stop || 0);
        var maxRing = 0; e.cells.forEach(function (c) { if (c.ring > maxRing) maxRing = c.ring; });
        var gap = maxRing ? Math.max(CONFIG.fx.ringMinMs, Math.min(CONFIG.fx.ringMs, total / maxRing)) : 0;
        e.cells.forEach(function (c) { anim.pend[c.y * BW + c.x] = { t: start + c.ring * gap, was: c.was }; });
        var fk = run.d.floor.chunk;
        if (e.floorStart && fk && !fk.done && !tipSeen('chunk')) { markTip('chunk'); (ui.evQ || (ui.evQ = [])).push({ key: 'chunk', text: TEXT.guide.meet.chunk[1], who: TEXT.coach.tipWho, anchor: { cell: { x: fk.x, y: fk.y, w: fk.w, h: fk.h } } }); }   // 큰 덩이를 처음 만난 층(R150)
        if (e.floorStart) { var fc = run.d.floor.cells.filter(function (q) { return q.faded && q.cover !== 'open'; })[0]; if (fc) after(2100, function () { bubble('faded', TEXT.firstRun.fadedBubble, { cell: { x: fc.x, y: fc.y } }); }); }   // 바랜 분필 자국: 처음 본 자리에서 한 번
        break;
      }
      case 'gravel': {
        var p = stageXY(e.x, e.y), t0 = e.floorStart ? 950 : 300;
        ui.pocketPending += e.total;
        addFly({ x: p.x, y: p.y - 10, showAt: t0, flyAt: t0 + 300, size: 15, color: '#c9c3d6', pocket: e.total,
                 steps: [{ t: t0, h: iconHtml('pebble', 24) + '자갈 +' + e.total }] });
        if (run.tutorial) after(e.floorStart ? 1800 : 600, function () { bubble('gravel', TEXT.bubbles.gravel, { el: 'pocketBox', below: true }); });   // 첫 판에서 처음 자갈이 나온 때(R148)
        break;
      }
      case 'gain': {
        var q = stageXY(e.x, e.y), d0 = gainIdx * 120; gainIdx++; hadGain = true;
        var toPocket = e.vault ? 0 : e.total;   // 광차: 금고로 바로 가서 주머니에 쌓이지 않아요
        ui.pocketPending += toPocket;
        var base = e.scorch ? fmt(e.full || e.base * 2) + ' 반값' : '' + fmt(e.base);   // 01 7.2 "20 반값 ×2 = 20"
        var small = e.scorch || e.label === '사금 접시' || e.label === '화약';   // 화약 장수가 지뢰에서 캔 화약도 작게
        var plainT = !e.order && !e.chunk && !small;   // 바로 캔 보물: 무엇을 캤는지 크게 보여 준다
        var ic = e.order ? '' : iconHtml(e.chunk ? 'chunk' : e.label === '사금 접시' ? 'nugget' : e.label === '화약' ? 'icons.powder' : 'tier.' + (e.tier || 1), e.chunk ? 48 : plainT ? 48 : 24);
        if (plainT) anim.pops.push({ x: e.x, y: e.y, t0: now + gainIdx * 120 - 120, kind: 'lift', tier: e.tier || 1 });
        var s1 = ic + (plainT ? '<span class="tname t' + (e.tier || 1) + '">' + TREASURE_NAMES[e.tier || 1] + '</span> ' : '') + base, s2 = s1 + (e.mult > 1 ? ' ' + multTxt(e.mult) : '') + (e.bonus ? ' +' + Math.round(e.bonus * 100) + '%' : '');
        var s3 = s2 + ((e.mult > 1 || e.bonus || e.scorch || e.vault) ? ' = ' + fmt(e.total) : '') + (e.vault ? ' ' + esc(TEXT.vaultTools.vaultNote) : '');
        if (e.order) { s1 = s2 = s3 = '주문 +' + fmt(e.total); }
        var gi = gainIdx - 1;
        if (small) {   // 발파로 얻은 값: 그 칸 위에 작게, 바로 주머니로(판을 오래 가리지 않게. 03 6.0)
          addFly({ x: Math.max(80, Math.min(730, q.x)), y: q.y - 6, showAt: 200 + gi * 60, flyAt: 650 + gi * 60, flyDur: 300, size: 13, pocket: toPocket, rise: 10,
                   steps: [{ t: 200 + gi * 60, h: s3 }] });
          break;
        }
        if (!gainAnchor) { gainAnchor = { x: Math.max(110, Math.min(700, q.x)), y: q.y - 16, down: q.y - 16 - 3 * 24 < 84, n: 0 }; }
        var gn = gainAnchor.n++;
        var gx = gainAnchor.x, gy = gainAnchor.down ? gainAnchor.y + 60 + (gn % 6) * 40 : gainAnchor.y - 14 - (gn % 6) * 40;
        addFly({ x: gx, y: gy, showAt: 120 + d0, flyAt: (e.chunk ? 1300 : 900) + d0, flyDur: e.chunk ? 500 : 350, size: e.chunk ? 22 : 17, pocket: toPocket, rise: e.chunk ? 40 : 24,
                 steps: [{ t: 120 + d0, h: s1 }, { t: 240 + d0, h: s2 }, { t: 360 + d0, h: s3 }] });
        if (e.chunk) { addShake(4, 300); }
        if (run.tutorial && run.d.floor.rule === 'pair' && !e.chunk && !e.order && e.label !== '사금 접시' && ui.pairHints < 3) {
          ui.pairHints++;
          anim.pairHint = { cells: Core.orthN(run.d.floor, e.x, e.y).filter(function (c) { return c.cover !== 'open'; }).map(function (c) { return { x: c.x, y: c.y }; }), t0: now };
        }
        break;
      }
      case 'streak':
        ui.streakFx = { t0: now + 1250, kind: 'up' };   // 보물 팝업이 주머니에 닿는 때(900 + 350)
        break;
      case 'streakBreak':
        ui.streakFx = { t0: now + 350, kind: 'break', from: e.from, to: e.to };
        anim.pops.push({ x: run.d.px, y: run.d.py, t0: now + 350, kind: 'smoke' });
        break;
      case 'mine':
        if (settings.flash) anim.flashUntil = now + 150 + 33;
        addShake(6, 300, true); anim.stopUntil = Math.max(anim.stopUntil, now + 150);
        anim.pops.push({ x: e.x, y: e.y, t0: now + 150, kind: 'boom' });
        anim.hurtT = now + 150;
        ui.seenMine = true;
        break;
      case 'hurt':   // 화약 장수가 틀린 X에서 다침(터지지 않아요)
        addShake(4, 220, true); anim.hurtT = now + 60;
        anim.pops.push({ x: e.x, y: e.y, t0: now + 60, kind: 'fizzle' });
        break;
      case 'fee': {   // 갱 반장 일꾼 일당: 주머니에서 빠져요
        var fq = stageXY(e.x, e.y);
        addFly({ x: Math.max(80, Math.min(730, fq.x)), y: fq.y - 6, showAt: 150, flyAt: null, fadeAt: 1300, size: 14, rise: 10, color: '#ff9a4d', steps: [{ t: 150, h: '일당 −' + fmt(e.total) }] });
        break;
      }
      case 'blame': anim.blame = { cells: e.cells, t0: now + 200 }; break;
      case 'judge': {   // 지뢰 판정 한 줄(재미 보고서 1주차): 숫자를 가리지 않게 판 아래 범례 자리에 4초
        var jk = { text: e.text, kind: e.kind };
        after(650, function () { ui.judge = jk; ui.hudDirty = true; });
        after(4650, function () { if (ui.judge === jk) { ui.judge = null; ui.hudDirty = true; } });
        break;
      }
      case 'boom': anim.pops.push({ x: e.x, y: e.y, t0: now + 80 + (e.delay || 0), kind: e.blast ? 'dust' : 'boom' }); after(80 + (e.delay || 0), function () { addShake(4, 250); if (settings.flash && !e.delay) anim.flashUntil = performance.now() + 33; }); break;
      case 'fizzle': {
        anim.pops.push({ x: e.x, y: e.y, t0: now + 150, kind: 'fizzle' });
        if (e.text) { var fp = stageXY(e.x, e.y); addFly({ x: Math.max(120, Math.min(690, fp.x)), y: fp.y - 30, showAt: 150, flyAt: null, fadeAt: 1300, size: 14, rise: 10, color: '#c9c3d6', steps: [{ t: 150, h: esc(e.text) }] }); }
        break;
      }
      case 'relit': ui.hudDirty = true; break;
      case 'probe': anim.pops.push({ x: e.x, y: e.y, t0: now + 180, kind: 'probe' }); break;
      case 'box': {   // 옛 연장함: 멈춤, 빛기둥, 칸 위 글자. 솟는 걸 본 뒤 고르는 창
        anim.stopUntil = Math.max(anim.stopUntil, now + CONFIG.fx.boxStop); addShake(3, 220);
        anim.pops.push({ x: e.x, y: e.y, t0: now + 60, kind: 'boxLift', scorch: e.scorch });
        var bq = stageXY(e.x, e.y);
        addFly({ x: Math.max(110, Math.min(700, bq.x)), y: bq.y - 40, showAt: 120, flyAt: 900, size: 18, color: '#ffd25a', steps: [{ t: 120, h: iconHtml('icons.box', 32) + '<span class="tname t3">옛 연장함</span>' }] });
        after(700, function () { if (run.boxOffer) { ui.shownAt = performance.now(); renderOverlay(); } });
        break;
      }
      case 'boxHere': blinkEl('candleBox', 'flick', 900); after(700, function () { bubble('boxHere', TEXT.firstRun.boxBubble, { el: 'candleBox', below: true }); }); break;
      case 'boxMelt': anim.pops.push({ x: e.x, y: e.y, t0: now + 150, kind: 'fizzle' }); break;
      case 'stair': anim.pops.push({ x: e.x, y: e.y, t0: now, kind: 'stair' }); break;
      case 'locked': anim.pops.push({ x: e.x, y: e.y, t0: now, kind: 'locked' }); break;
      case 'chalkDust': anim.pops.push({ x: e.x, y: e.y, t0: now, kind: 'chalkDust' }); break;
      case 'numChange': anim.numBlink[e.y * BW + e.x] = now + 360; break;
      case 'awake': addShake(3, 600); anim.stopUntil = Math.max(anim.stopUntil, now + 200); break;
      case 'chunkPiece': break;
      case 'embers':
        anim.emberT = now;
        if (run.tutorial || !ui.bubblesSeen.ember) after(1500, function () { bubble('ember', TEXT.bubbles.ember, { el: 'candleBox', below: true }); });
        if (run.tutorial && run.day <= 3 && CONFIG.features.embers) teachHere('ember', TUTORIAL.b3Graffiti.o, { x: run.d.px, y: run.d.py });
        break;
      case 'proc': procs.push(e); break;
      case 'order': blinkEl('orderLine', 'acc', 1200); break;
    }
  });
  // 계산 연출: 도구 아이콘이 순서대로 튄다(6.7). 원인 연출 포함 1.2초 안
  if (procs.length) {
    var baseT = hadGain ? 450 : 200, gap = Math.max(60, Math.min(150, (1200 - baseT) / procs.length));
    if (gap === 60 && procs.length * 60 + baseT > 1200) procs = mergeProcs(procs);
    procs.forEach(function (pr, i) {
      after(baseT + i * gap, function () {
        ui.slotPop[pr.id] = performance.now();
        var m = run.d ? stageXY(run.d.px, run.d.py) : { x: 400, y: 300 };
        addFly({ x: m.x + 22 + i * 10, y: m.y - 22, showAt: 0, flyAt: null, fadeAt: 300, size: 13, rise: 14,
                 steps: [{ t: 0, h: iconHtml('icons.' + pr.icon, 32) }] });
        ui.hudDirty = true;
      });
    });
    // 연출이 끝난 뒤 로그 한 줄로 요약(6.7)
    var summary = procs.map(function (pr) { return Core.TOOL_BY_ID[pr.id] ? Core.TOOL_BY_ID[pr.id].short + ' ' + pr.label : pr.label; }).join(' · ');
    after(baseT + procs.length * gap + 50, function () { if (run.d) { run.log.push({ text: summary, id: ++run.logSeq, kind: 'good' }); ui.hudDirty = true; } });
  }
  ui.hudDirty = true;
}
function mergeProcs(ps) { var out = [], by = {}; ps.forEach(function (p) { if (by[p.id]) { by[p.id].n++; by[p.id].label = by[p.id].base + ' ×' + by[p.id].n; } else { by[p.id] = Object.assign({}, p, { n: 1, base: p.label }); out.push(by[p.id]); } }); return out; }
function candleFloat(delta) {
  var big = Math.abs(delta) >= 4 && delta < 0;
  var awake = delta === -2 && run.d && run.d.floor && run.d.floor.awake;
  addFly({ x: CANDLE_XY.x + 30 + Math.random() * 6, y: CANDLE_XY.y + (delta > 0 ? 18 : 0), showAt: 0, flyAt: null, fadeAt: big ? 300 : 100, rise: delta > 0 ? -12 : 12, size: big ? 24 : 16,
           color: delta > 0 ? '#9be37a' : awake ? '#f1ece2' : '#ff9a4d', steps: [{ t: 0, h: (delta > 0 ? '+' : '') + delta }] });
}

// ---------- 강조 말풍선(6개, 첫 판) ----------
// 처음 만남 풀이(R124): 한 번 만난 것은 안내서에 남고 다시 띄우지 않아요(19 기준 3)
var TIP_OF_BUBBLE = { gold: 'chunk', faded: 'faded', boxHere: 'box' };
function tipSeen(k) { return !!((settings.tips || {})[k] || (settings.bubblesOnce || {})[k] || (k === 'chunk' && (settings.bubblesOnce || {}).gold) || (k === 'box' && (settings.bubblesOnce || {}).boxHere)); }
function markTip(k) { if (!settings.tips) settings.tips = {}; if (settings.tips[k]) return; settings.tips[k] = true; saveSettings(); }
// 장면 안 '처음' 한 줄: 처음 만난 장면에서만 보이고, 그 장면에 머무는 동안은 그대로 남아요
function tipNote(k) {   // R148: 처음 만나는 장면 안내는 강제(확인을 눌러야 그 장면의 다른 단추가 눌려요)
  if (run && run.skipTips) { markTip(k); return ''; }   // 첫 판 안내를 건너뛴 판: 안내서에만 남겨요
  if (run && run.practice) {   // 임시 연습 판: 이 페이지에서 한 번 보여 주되 설정에는 남기지 않아요
    if ((ui.tipAck || {})[k] === 'practice') return '';
    ui.tipPending = { k: k, at: 'practice' }; var PM = TEXT.guide.meet[k];
    return '<div class="tipNote forced"><b>' + esc(TEXT.guide.note) + ' · ' + esc(PM[0]) + '</b>' + esc(PM[1]) + '<div class="coachNext"><span></span><button id="tipOk" class="primary">' + esc(TEXT.coach.ok) + '</button></div></div>';
  }
  var at = run.phase + ':' + run.day + ':' + run.stamps;
  if (tipSeen(k) && ui.tipAt[k] !== at) return '';
  if (!ui.tipAck) ui.tipAck = {};
  if (ui.tipAck[k] === at) return '';
  markTip(k); ui.tipAt[k] = at; ui.tipPending = { k: k, at: at };
  var M = TEXT.guide.meet[k];
  return '<div class="tipNote forced"><b>' + esc(TEXT.guide.note) + ' · ' + esc(M[0]) + '</b>' + esc(M[1]) + '<div class="coachNext"><span></span><button id="tipOk" class="primary">' + esc(TEXT.coach.ok) + '</button></div></div>';
}
function bubble(key, text, anchor) {
  if (ui.bubblesSeen[key]) return;
  var anyRun = ['ember', 'gold', 'faded', 'boxHere', 'probe'].indexOf(key) >= 0;
  if (TIP_OF_BUBBLE[key]) markTip(TIP_OF_BUBBLE[key]);   // 첫 판 밖에서도 나오는 말풍선은 브라우저에 한 번만(R87)
  if (!anyRun && !(run && run.tutorial)) return;
  if (anyRun && !run.tutorial) { if (!settings.bubblesOnce) settings.bubblesOnce = {}; if (settings.bubblesOnce[key]) return; settings.bubblesOnce[key] = true; saveSettings(); }
  ui.bubblesSeen[key] = true;
  (ui.evQ || (ui.evQ = [])).push({ key: key, text: text, anchor: anchor });   // R148: 말풍선 대신 강제 튜토리얼(밝히고 확인)
}
function nextBubble() {
  if (coachState()) return;   // 강제 튜토리얼 동안은 말풍선을 미뤄요
  var b = ui.bubbleQ.shift();
  while (b && performance.now() - b.at > 8000) b = ui.bubbleQ.shift();   // 오래 기다린 말풍선은 그 순간이 지났으므로 버린다
  if (!b) return;
  var el = document.createElement('div'); el.className = 'bubble'; el.innerHTML = esc(b.text);
  stage.appendChild(el);
  var x = 400, y = 300, w = el.offsetWidth, h = el.offsetHeight, a = b.anchor;
  anim.bubbleCell = null;
  if (a.cell || a.el === 'legend' || a.el === 'sign') {   // 판 위 숫자를 가리지 않게: 판 아래 기록 칸 자리에 띄우고, 가리키는 칸은 판 위에 테두리로
    var ax0 = a.cell ? stageXY(a.cell.x, a.cell.y).x - 20 : a.el === 'sign' ? 150 : 140;
    x = Math.max(44, Math.min(768 - w, ax0)); y = 652 + Math.max(0, (52 - h) / 2); el.classList.add('tt');
    if (a.cell) anim.bubbleCell = { x: a.cell.x, y: a.cell.y };
  } else if (a.el) {
    var t = $(a.el), L = t.offsetLeft, Tp = t.offsetTop;
    if (a.above) { x = L + (a.el === 'legend' ? 140 : 10); y = Tp - h - 12; el.classList.add('tb'); }
    else { x = L + 10; y = Tp + t.offsetHeight + 12; el.classList.add('tt'); }
  } else if (a.cell) {
    var p = stageXY(a.cell.x, a.cell.y); x = p.x - 20; y = p.y - 24 - h - 12; el.classList.add('tb');
    if (y < 64) { y = p.y + 30; el.classList.remove('tb'); el.classList.add('tt'); }
  }
  x = Math.max(8, Math.min(1272 - w, x));
  el.style.left = x + 'px'; el.style.top = y + 'px';
  ui.bubble = { el: el, t0: performance.now(), key: b.key };
}
function hideBubble() { anim.bubbleCell = null; if (ui.bubble) { var e = ui.bubble.el; e.style.transition = 'opacity 0.2s'; e.style.opacity = 0; setTimeout(function () { e.remove(); }, 200); ui.bubble = null; setTimeout(nextBubble, 220); } }
function bubbleOnAction() { if (ui.bubble && performance.now() - ui.bubble.t0 >= 1500) hideBubble(); }
function clearBubbles() { anim.bubbleCell = null; ui.bubbleQ = []; if (ui.bubble) { ui.bubble.el.remove(); ui.bubble = null; } }

// ---------- 판 그리기 ----------
function cellVisual(c, now) {
  var p = anim.pend[c.y * BW + c.x];
  if (p) {
    if (now < p.t) return { covered: true, fade: 0 };
    var k = (now - p.t) / CONFIG.fx.openAnimMs;
    if (k >= 1) { delete anim.pend[c.y * BW + c.x]; return { covered: false, fade: 1, numT: 1 }; }
    return { covered: false, fade: k, numT: Math.max(0, (now - p.t - 60) / 90) };
  }
  return { covered: c.cover !== 'open', fade: 1, numT: 1 };
}
function stairHinted(f, x, y) {
  if (CONFIG.stairShown || !f.stair || f.stair.found || Core.mut(run, 'sleepy')) return false;   // 계단이 보이면 밑줄을 쓰지 않아요
  return Core.cheb(f.stair.x, f.stair.y, x, y) === 1;
}
// ---------- 첫 판 강제 튜토리얼(R142, R143) ----------
// 첫 판 Day 1 지하 1층: 보물 → 지뢰 → 계단 → 갈림길(더 파기) 차례로, 화면을 어둡게 하고 할 칸만 남겨요. 이동은 돼요
function coachCellAt(f, q) { return q ? Core.cellAt(f, q[0], q[1]) : null; }
function coachAdvance(step, doneText) {
  run.coachStep = step; ui.coachPrev = doneText || null; ui.coachKey = null;
  if (doneText) { run.log.push({ text: doneText, id: ++run.logSeq, kind: 'good' }); ui.hudDirty = true; }
}
// 게임 시스템은 강제 튜토리얼로(R148): 첫 판의 정해진 단계 → 처음 만나는 장면(말풍선 자리) → 주변 한꺼번에 열기 차례
function coachState() {
  var pq = pqMeetState(); if (pq) return pq;
  if (!run || run.phase !== 'mine' || !run.d) return null;
  var t = coachTutState(); if (t) return t;
  if (run.skipTips) { ui.evQ = []; ui.evCur = null; }
  if (!ui.evCur && ui.evQ && ui.evQ.length) ui.evCur = ui.evQ.shift();
  if (ui.evCur) return { step: 'event', ev: ui.evCur };
  return coachChord();
}
// 도 씨 평상 첫 만남(R171): 이 브라우저에서 평상이 처음 열리는 밤, 상점을 어둡게 하고 '도 씨 평상' 탭만 밝혀 심 씨 한마디. 탭이나 확인만 눌려요
function pqMeetState() {
  if (!run || run.practice || ui.title || ui.sub || run.phase !== 'shop' || tipSeen('pqMeet') || run.skipTips) return null;
  if (!Core.backInfo(run).open || !$('oTabPq') || OV.querySelector('#tipOk') || screenTutCoach()) return null;   // 상점 '처음' 안내가 먼저
  return { step: 'event', ev: { key: 'pqMeet', who: TEXT.backRoom.meetWho, text: TEXT.backRoom.meet, anchor: { el: 'oTabPq' }, overOv: true, onOk: function () { markTip('pqMeet'); } } };
}
function coachTutState() {
  if (!run.tutorial || run.day !== 1) return null;
  var f = run.d.floor; if (!f || f.depth !== 1 || !f.coach) return null;
  var st = run.coachStep || 'tour0';
  if (st.indexOf('tour') === 0) { var ti = +st.slice(4); if (ti < TEXT.coach.tour.length) return { step: 'tour', i: ti }; run.coachStep = st = 'treasure'; }
  if (st === 'treasure') { var t = coachCellAt(f, f.coach.treasure); if (!t || t.cover === 'open') { coachAdvance('mine', TEXT.coach.treasureDone); st = 'mine'; } }
  if (st === 'mine') { var m = coachCellAt(f, f.coach.mine); if (!m || m.cover === 'open') { Core.tutorialHeal(run); ui.hudDirty = true; coachAdvance('markO', TEXT.coach.mineDone); st = 'markO'; } }
  if (st === 'markO') { var oc = coachCellAt(f, f.coach.oCell); if (!oc || oc.cover === 'open') st = run.coachStep = 'mark'; else if (oc.mark === 2) { coachAdvance('digO', null); st = 'digO'; } }
  if (st === 'digO') { var od = coachCellAt(f, f.coach.oCell); if (!od || od.cover === 'open') { coachAdvance('mark', null); st = 'mark'; } }
  if (st === 'mark') { var mk = coachCellAt(f, f.coach.blast); if (!mk || mk.cover === 'open') st = 'stair'; else if (mk.mark === 1) { coachAdvance('blast', null); st = 'blast'; } }
  if (st === 'blast') { var bl = coachCellAt(f, f.coach.blast); if (!bl || bl.cover === 'open') { coachAdvance('stair', TEXT.coach.blastDone); st = 'stair'; } }
  if (st === 'stair' && ui.sub === 'fork') { coachAdvance('fork', null); st = 'fork'; }
  if (st === 'fork' && ui.sub !== 'fork') { coachAdvance('done', TEXT.coach.forkDone); ui.coachDoneAt = performance.now(); st = 'done'; }
  if (st === 'done') return null;
  if (st === 'fork') return { step: 'fork' };
  var q = st === 'treasure' ? f.coach.treasure : st === 'mine' ? f.coach.mine : st === 'markO' || st === 'digO' ? f.coach.oCell : st === 'mark' || st === 'blast' ? f.coach.blast : f.stair ? [f.stair.x, f.stair.y] : null;
  return q ? { step: st, cell: Core.cellAt(f, q[0], q[1]) } : null;
}
function coachCell() { var s = coachState(); return s && s.cell ? s.cell : null; }
// 주변 한꺼번에 열기(R146): 처음 그럴 수 있는 숫자 위에 섰을 때 한 번. 첫 판에서 못 만났으면 다음 판에서(R156)
function coachChord() {
  if (!run.d || (run.taught && run.taught.chord) || tipSeen('chord')) return null;
  var d = run.d, ci = Core.chordInfo(run, d.px, d.py);
  if (!ci || !ci.ready) return null;
  return { step: 'chord', cell: Core.cellAt(d.floor, d.px, d.py) };
}
// 밤 화면 강제 튜토리얼(R146): 첫 판에서 처음 여는 상점·도장 날·도장 선물. 곽 씨 안내를 붙이고 누를 단추만 남겨요
function screenCoach() {
  var t = screenTutCoach(); if (t) { ui.tipPending = null; return t; }
  if (ui.tipPending && OV.querySelector('#tipOk')) return { key: null, allow: '#tipOk', mark: '', tip: true };
  return null;
}
function screenTutCoach() {
  if (!run || !run.tutorial || ui.title || ui.sub) return null;
  var T = run.taught || (run.taught = {}), p = run.phase;
  if (p === 'shop' && !(run.deedLater && !run.deedHanded)) {
    var canBuy = (run.shop.stock || []).some(function (id, i) { return id && !run.shop.sold[i] && run.cash >= Core.priceOf(run, id, false); });
    if (!T.shop) {   // 첫 상점: 상점 보기 → 다른 물건 → 다음 날
      var st = run.coachShop;
      if (!st) { st = run.coachShop = canBuy ? 'buy' : 'look'; run.coachShopBase = run.owned.length + Core.consumableTotal(run); }
      if (st === 'buy' && run.owned.length + Core.consumableTotal(run) > run.coachShopBase) { st = run.coachShop = 'reroll'; T.shopBuy = true; }
      if (st === 'buy') return { key: 'shopBuy', allow: '[data-buyb],[data-buy]', mark: '[data-buyb]:not([disabled])' };
      if (st === 'look') return { key: 'shopLook', allow: '#coachNextS', mark: '', next: 'reroll' };
      if (st === 'reroll') return { key: 'shopReroll', allow: '#coachNextS', mark: '#oReroll', next: 'day' };
      return { key: 'shopDay', allow: '#oDay', mark: '#oDay', done: 'shop' };
    }
    if (!T.shopBuy && canBuy) {   // 첫 상점에서 못 샀으면, 처음 살 수 있는 밤에 한 번 사 보게
      if (run.coachShopBase == null || run.coachShopDay !== run.day) { run.coachShopDay = run.day; run.coachShopBase = run.owned.length + Core.consumableTotal(run); }
      if (run.owned.length + Core.consumableTotal(run) > run.coachShopBase) { T.shopBuy = true; return null; }
      return { key: 'shopBuy', allow: '[data-buyb],[data-buy]', mark: '[data-buyb]:not([disabled])' };
    }
  }
  if (p === 'payment' && !T.pay) return { key: 'pay', allow: '#oPay,#oPayNow,[data-psell],#oLoan', mark: '#oPay,#oPayNow', done: 'pay' };
  if (p === 'gift' && !T.gift) return { key: 'gift', allow: '[data-gift],#oGift,#oGiftCash,[data-psell],[data-gdrop]', mark: '', done: 'gift' };
  return null;
}
function screenCoachDecorate() {
  var sc = screenCoach(); if (!sc || sc.tip) return;
  var dlg = OV.querySelectorAll('.dlg'); dlg = dlg[dlg.length - 1]; if (!dlg) return;
  var box = document.createElement('div'); box.id = 'screenCoach'; box.className = 'forkCoach';
  box.innerHTML = '<b>' + esc(TEXT.coach.who) + '</b><span class="ct">' + esc(TEXT.coach[sc.key]) + '</span>' + (sc.next ? '<div class="coachNext"><span></span><button id="coachNextS" class="primary">' + esc(TEXT.coach.next) + '</button></div>' : '');
  var h2 = dlg.querySelector('h2'), row = h2; while (row && row.parentNode !== dlg) row = row.parentNode;   // 제목 줄(제목을 품은 dlg 바로 아래 칸) 다음에
  if (row) dlg.insertBefore(box, row.nextSibling); else dlg.insertBefore(box, dlg.firstChild);
  dlg.querySelectorAll('.tipNote').forEach(function (n) { n.style.display = 'none'; });   // '처음' 한 줄과 같은 말을 두 번 하지 않게
  if (sc.mark) OV.querySelectorAll(sc.mark).forEach(function (el) { el.classList.add('coachOn'); });
}
function screenCoachClick(e) {   // 밤 화면 강제 튜토리얼: 허락한 것만 눌러져요
  var sc = screenCoach(); if (!sc) return;
  var t = e.target.closest('button,[data-buy],[data-gift],[data-tool],[data-fork]'); if (!t) return;
  if (t.id === 'coachNextS') { e.stopPropagation(); run.coachShop = sc.next; renderOverlay(); return; }
  if (t.id === 'tipOk') { e.stopPropagation(); if (!ui.tipAck) ui.tipAck = {}; ui.tipAck[ui.tipPending.k] = ui.tipPending.at; ui.tipPending = null; OV._key = ''; renderOverlay(); return; }
  if (!t.matches(sc.allow)) { e.stopPropagation(); e.preventDefault(); var b = $('screenCoach') || OV.querySelector('.tipNote.forced'); if (b && b.querySelector('.ct')) b.querySelector('.ct').textContent = TEXT.coach.screenNudge; if (b) { b.classList.remove('shake'); void b.offsetWidth; b.classList.add('shake'); } return; }
  if (sc.done && !t.matches('[data-psell],[data-gdrop],[data-buy],[data-gift],[data-buyb]')) run.taught[sc.done] = true;   // 넘어가는 단추를 누르면 끝
}
function lookTipClick(e) {   // 보기 창(도 씨 평상)의 '처음' 안내: 확인만 눌려요
  if (!ui.tipPending || !LOOK.querySelector('#tipOk')) return;
  var t = e.target.closest('button,[data-env],[data-match],[data-stake]'); if (!t) return;
  e.stopPropagation(); e.preventDefault();
  if (t.id === 'tipOk') { if (!ui.tipAck) ui.tipAck = {}; ui.tipAck[ui.tipPending.k] = ui.tipPending.at; ui.tipPending = null; renderOverlay(); return; }
  var b = LOOK.querySelector('.tipNote.forced'); if (b) { b.classList.remove('shake'); void b.offsetWidth; b.classList.add('shake'); }
}
function coachTourPlace(box, el) {   // 화면 요소 둘러보기: 그 요소만 밝게 남기고 주변 넷을 어둡게, 안내 상자는 옆에
  var sr = stage.getBoundingClientRect(), k = sr.width / 1280, r = el.getBoundingClientRect();
  var L = (r.left - sr.left) / k - 4, Tp = (r.top - sr.top) / k - 4, R = (r.right - sr.left) / k + 4, B = (r.bottom - sr.top) / k + 4;
  var set = function (id, x, y, w, h) { var d = $(id); d.style.left = x + 'px'; d.style.top = y + 'px'; d.style.width = Math.max(0, w) + 'px'; d.style.height = Math.max(0, h) + 'px'; d.style.right = 'auto'; d.style.bottom = 'auto'; };
  set('coachDimT', 0, 0, 1280, Tp); set('coachDimB', 0, B, 1280, 720 - B); set('coachDimL', 0, Tp, L, B - Tp); set('coachDimR', R, Tp, 1280 - R, B - Tp);
  box.style.width = '460px';
  if ((L + R) / 2 > 640) { box.style.left = Math.max(20, L - 476) + 'px'; box.style.top = Math.min(600, Math.max(20, Tp)) + 'px'; }
  else { box.style.left = Math.min(800, Math.max(20, L)) + 'px'; box.style.top = Math.min(600, B + 12) + 'px'; }
  var fr = $('coachFrame'); fr.style.display = 'block'; fr.style.left = L + 'px'; fr.style.top = Tp + 'px'; fr.style.width = (R - L) + 'px'; fr.style.height = (B - Tp) + 'px';
}
function coachTourNext() { var s = coachState(); if (!s || s.step !== 'tour') return; run.coachStep = 'tour' + (s.i + 1); ui.coachKey = null; }
function coachSync() {
  var s = coachState(), on = !!(s && s.cell), tour = !!(s && s.step === 'tour'), box = $('coachBox');
  stage.classList.toggle('dimOverOv', !!(s && s.step === 'event' && s.ev.overOv));   // 평상 첫 만남: 어둠을 상점 창 위로
  if (!box) {
    box = document.createElement('div'); box.id = 'coachBox'; stage.appendChild(box);
    ['coachDimR', 'coachDimB', 'coachDimT', 'coachDimL'].forEach(function (id) { var d = document.createElement('div'); d.id = id; d.className = 'coachDim'; stage.appendChild(d); });
    var fr = document.createElement('div'); fr.id = 'coachFrame'; stage.appendChild(fr);
  }
  if (s && s.step === 'event') {   // 처음 만나는 장면(옛 말풍선): 그 요소나 칸만 밝히고 확인을 눌러야 넘어가요
    var ev = s.ev;
    if (ev.paper) {   // 곽 씨의 낙서: 화면 가운데 쪽지, 닫으면 끝
      if ('ev:' + ev.key !== ui.coachKey) {
        ui.coachKey = 'ev:' + ev.key;
        box.innerHTML = '<div class="pnWho">' + esc(ev.who) + '</div><div class="pnText">' + esc(ev.text) + '</div><div class="coachNext"><span></span><button id="coachNextB">' + esc(TEXT.coach.close) + '</button></div>';
        $('coachNextB').onclick = function () { if (ev.onOk) ev.onOk(); ui.evCur = null; ui.coachKey = null; };
      }
      box.style.display = 'block'; box.classList.remove('done', 'note', 'tour'); box.classList.add('paperNote');
      ['coachDimR', 'coachDimB', 'coachDimT', 'coachDimL'].forEach(function (id) { var dm = $(id); dm.style.display = 'block'; dm.style.left = '0px'; dm.style.top = '0px'; dm.style.width = '0px'; dm.style.height = '0px'; dm.style.right = 'auto'; dm.style.bottom = 'auto'; });
      var dT = $('coachDimT'); dT.style.width = '1280px'; dT.style.height = '720px';
      $('coachFrame').style.display = 'none';
      ui.coachWas = true; return;
    }
    if (box.classList.contains('paperNote')) box.classList.remove('paperNote');
    var eel = ev.anchor && ev.anchor.el ? $(ev.anchor.el) : null;
    if (!eel && ev.anchor && ev.anchor.cell) { eel = $('coachCellMark'); if (!eel) { eel = document.createElement('div'); eel.id = 'coachCellMark'; eel.style.position = 'absolute'; eel.style.pointerEvents = 'none'; stage.appendChild(eel); } eel.style.left = (BOX + ev.anchor.cell.x * T) + 'px'; eel.style.top = (BOY + ev.anchor.cell.y * T) + 'px'; eel.style.width = (T * (ev.anchor.cell.w || 1)) + 'px'; eel.style.height = (T * (ev.anchor.cell.h || 1)) + 'px'; }
    if (!eel) eel = $('boardWrap');
    if ('ev:' + ev.key !== ui.coachKey) {
      ui.coachKey = 'ev:' + ev.key;
      box.innerHTML = '<b>' + esc(ev.who || TEXT.coach.tipWho) + '</b>' + esc(ev.text) + '<div class="coachNext"><span></span><button id="coachNextB" class="primary">' + esc(TEXT.coach.ok) + '</button></div>';
      $('coachNextB').onclick = function () { if (ev.onOk) ev.onOk(); ui.evCur = null; ui.coachKey = null; };
    }
    box.style.display = 'block'; box.classList.remove('done', 'note'); box.classList.add('tour');
    ['coachDimR', 'coachDimB', 'coachDimT', 'coachDimL'].forEach(function (id) { $(id).style.display = 'block'; });
    coachTourPlace(box, eel);
    ui.coachWas = true; return;
  }
  if (tour) {
    var el = $(TEXT.coach.tour[s.i][0]), N = TEXT.coach.tour.length;
    if ('tour' + s.i !== ui.coachKey) {
      ui.coachKey = 'tour' + s.i;
      box.innerHTML = '<b>' + esc(TEXT.coach.who) + '</b>' + esc(TEXT.coach.tour[s.i][1]) + '<div class="coachNext"><span class="note">' + (s.i + 1) + ' / ' + N + ' <button class="link coachSkip" id="coachSkipB">' + esc(TEXT.coach.skip) + '</button></span><button id="coachNextB" class="primary">' + esc(s.i + 1 < N ? TEXT.coach.next : TEXT.coach.last) + '</button></div>';
      $('coachNextB').onclick = coachTourNext; $('coachSkipB').onclick = coachSkip;
    }
    box.style.display = 'block'; box.classList.remove('done', 'note'); box.classList.add('tour');
    ['coachDimR', 'coachDimB', 'coachDimT', 'coachDimL'].forEach(function (id) { $(id).style.display = 'block'; });
    if (el) coachTourPlace(box, el);
    ui.coachWas = true; return;
  }
  if (box.classList.contains('paperNote')) { box.classList.remove('paperNote'); box.classList.add('tour'); }   // 쪽지가 닫히면 자리와 어둠을 되돌려요
  if (box.classList.contains('tour')) {   // 둘러보기가 끝나면 원래 자리로
    box.classList.remove('tour'); box.style.left = ''; box.style.top = ''; box.style.width = ''; $('coachFrame').style.display = 'none';
    ['coachDimR', 'coachDimB', 'coachDimT', 'coachDimL'].forEach(function (id) { var d = $(id); ['left', 'top', 'width', 'height', 'right', 'bottom'].forEach(function (k) { d.style[k] = ''; }); });
  }
  var now = performance.now();
  if (!on && !(ui.coachDoneAt && now - ui.coachDoneAt < 3200) && !(ui.note && now - ui.note.t0 < 6000) && ui.noteQ && ui.noteQ.length) ui.note = { text: ui.noteQ.shift(), t0: now };   // 첫 판 낙서: 강제 안내가 없을 때 하나씩 6초
  var noteOn = !on && ui.note && now - ui.note.t0 < 6000;
  var key = on ? s.step : (ui.coachDoneAt && now - ui.coachDoneAt < 3200 ? 'done' : noteOn ? 'note:' + ui.note.t0 : '');
  if (key !== ui.coachKey) {
    ui.coachKey = key;
    if (key === 'done') box.innerHTML = esc(TEXT.coach.forkDone);
    else if (noteOn && key) box.innerHTML = '<b>' + esc(TEXT.coach.note) + '</b>' + esc(ui.note.text);
    else if (on) { box.innerHTML = (ui.coachPrev && s.step !== 'chord' ? '<div class="prev">' + esc(ui.coachPrev) + '</div>' : '') + '<b>' + esc(TEXT.coach.who) + '</b>' + esc(TEXT.coach[s.step]) + (run.tutorial && s.step !== 'chord' ? '<button class="link coachSkip" id="coachSkipB">' + esc(TEXT.coach.skip) + '</button>' : ''); if ($('coachSkipB')) $('coachSkipB').onclick = coachSkip; }
  }
  box.style.display = key ? 'block' : 'none'; box.classList.toggle('done', key === 'done'); box.classList.toggle('note', !!noteOn);
  ['coachDimR', 'coachDimB', 'coachDimT', 'coachDimL'].forEach(function (id) { $(id).style.display = on ? 'block' : 'none'; });
  if (ui.coachWas && !on && !ui.bubble) nextBubble();
  ui.coachWas = on;
}
function coachNudge(step) {
  var fork = step === true, box = fork ? $('forkCoach') : $('coachBox'); if (!box) return;
  var t = fork ? TEXT.coach.forkNudge : step === 'chord' ? TEXT.coach.chordNudge : step === 'markO' ? TEXT.coach.markONudge : step === 'digO' ? TEXT.coach.digONudge : step === 'mark' ? TEXT.coach.markNudge : step === 'blast' ? TEXT.coach.blastNudge : TEXT.coach.nudge;
  box.innerHTML = '<b>' + esc(TEXT.coach.who) + '</b>' + esc(t);
  box.classList.remove('shake'); void box.offsetWidth; box.classList.add('shake');
}
function drawCoach(g, f, now) {
  var c = coachCell(); if (!c) return;
  var d = run.d;
  g.fillStyle = 'rgba(8,6,12,0.72)';   // 할 칸과 그 주변 8칸(숫자가 보여야 해요), 광부 자리만 밝게 남겨요
  for (var y = 0; y < BH; y++) for (var x = 0; x < BW; x++) {
    if (Core.cheb(x, y, c.x, c.y) <= 1 || (x === d.px && y === d.py)) continue;
    g.fillRect(x * T, y * T, T, T);
  }
  var gl = 0.6 + 0.4 * Math.sin(now / 200);
  g.strokeStyle = 'rgba(255,210,90,' + gl.toFixed(2) + ')'; g.lineWidth = 3; g.strokeRect(c.x * T + 1.5, c.y * T + 1.5, T - 3, T - 3);
}
function drawBoard(now) {
  var g = bctx, d = run.d, f = d && d.floor;
  g.setTransform(1, 0, 0, 1, 0, 0);
  g.fillStyle = '#0b0a10'; g.fillRect(0, 0, 720, 528);
  if (!f) return;
  var sx = 0, sy = 0, sum = 0;
  anim.shake = anim.shake.filter(function (s) { return now - s.t0 < s.ms; });
  anim.shake.forEach(function (s) { var k = (now - s.t0) / s.ms; sum += s.exp ? s.a * Math.pow(0.02, k) : s.a * (1 - k); });
  sum = Math.min(6, sum);
  if (sum > 0) { sx = (Math.random() * 2 - 1) * sum; sy = (Math.random() * 2 - 1) * sum; }
  g.translate(Math.round(sx), Math.round(sy));
  var embers = d.embersOn && run.phase === 'mine';
  var low = CONFIG.features.lowLight && !embers && d.candle <= CONFIG.lowLight && run.phase === 'mine';
  var blur = Core.mut(run, 'blur'), goldSeen = false;
  var x, y, c, X, Y, v, vi;
  // 1) 바닥·바위
  for (y = 0; y < BH; y++) for (x = 0; x < BW; x++) {
    c = f.cells[y * BW + x]; X = x * T; Y = y * T; v = cellVisual(c, now); vi = (x + y * 7) & 3;
    if (!v.covered) {
      g.drawImage(SPR.ground[vi], X, Y, T, T);
      var up = Core.cellAt(f, x, y - 1), lf = Core.cellAt(f, x - 1, y);
      if (up && up.cover !== 'open') g.drawImage(SPR.shTop, X, Y, T, T);
      if (lf && lf.cover !== 'open') g.drawImage(SPR.shLeft, X, Y, T, T);
      if (c.scorch) g.drawImage(c.haz === 'mine' && c.removed ? SPR.scorch : SPR.scorchDust, X, Y, T, T);
      if (c.stair && !(f.stair && f.stair.blocked)) g.drawImage(SPR.stair, X, Y, T, T);
      else if (c.stair) { g.drawImage(SPR.rock[vi], X, Y, T, T); g.fillStyle = 'rgba(29,20,14,0.55)'; g.fillRect(X, Y, T, T); }   // 첫날 지하 3층: 막힌 계단 자리
      if (c.chunk && c.removed && f.chunk && !f.chunk.done) g.drawImage(SPR.chunk, X, Y, T, T);
      if (v.fade < 1) { g.globalAlpha = 1 - v.fade; g.drawImage(SPR.rock[vi], X, Y, T, T); g.globalAlpha = 1; }
    } else {
      // R40·R49: 열린 땅에 닿은 계단 바위는 틈새 빛 + 지그재그 계단 단면. 묻힌 계단 날과 막힌 계단은 그리지 않는다(검수 4번)
      // 재미 보고서 1주차: 계단은 층에 도착할 때부터 보여요(stairShown)
      var stairLit = c.stair && !(f.stair && f.stair.blocked) && (CONFIG.stairShown || (!Core.mut(run, 'sleepy') && Core.neighbors(f, x, y).some(function (n) { return n.cover === 'open' && !anim.pend[n.y * BW + n.x]; })));
      if (c.sealed) { g.drawImage(SPR.ground[vi], X, Y, T, T); g.drawImage(SPR.pillar, X, Y, T, T); }   // 목수의 기둥: 땅처럼 지나가요
      else if (stairLit) { drawStairRock(g, X, Y, vi, now); if (!CONFIG.stairShown && run.tutorial && run.day <= 3) teachRock(f, x, y); }
      else g.drawImage(SPR.rock[vi], X, Y, T, T);
      if (f.glow && f.glow.some(function (q) { return q[0] === x && q[1] === y; })) {
        var gl = 0.6 + 0.4 * Math.sin(now / 200);
        g.strokeStyle = 'rgba(255,210,90,' + gl.toFixed(2) + ')'; g.lineWidth = 3; g.strokeRect(X + 3, Y + 3, T - 6, T - 6);
      }
    }
  }
  // 1b) 계단 빛 번짐(R56·R60): 중심은 계단에서 0~1칸 어긋난 칸, 주변 2칸. 층 도착 때부터, 묻힌 계단 날·막힌 계단은 없음. 숫자보다 먼저 그려 숫자를 가리지 않는다
  if (f.light && f.stair && !f.stair.blocked && !Core.mut(run, 'sleepy')) {
    var LX = f.light.x, LY = f.light.y, fl = 0.92 + 0.08 * Math.sin(now / 700);
    for (y = Math.max(0, LY - 2); y <= Math.min(BH - 1, LY + 2); y++) for (x = Math.max(0, LX - 2); x <= Math.min(BW - 1, LX + 2); x++) {
      var ld = Math.max(Math.abs(x - LX), Math.abs(y - LY)), le = Math.sqrt((x - LX) * (x - LX) + (y - LY) * (y - LY));
      var la = (ld === 0 ? 0.22 : ld === 1 ? 0.16 : 0.08) * fl * (le > 2.5 ? 0.6 : 1);
      g.fillStyle = 'rgba(255,200,120,' + la.toFixed(3) + ')'; g.fillRect(x * T, y * T, T, T);
    }
  }
  // 1c) 큰 덩이 자리(v22: 층 도착 때부터 금빛 점선 테두리)
  if (CONFIG.features.chunkShown && f.chunk && !f.chunk.done) {
    var CK = f.chunk, ga = 0.8 + 0.2 * Math.sin(now / 400);
    g.save(); g.setLineDash([6, 4]); g.lineWidth = 3; g.strokeStyle = 'rgba(255,210,90,' + ga.toFixed(2) + ')';
    g.strokeRect(CK.x * T + 2, CK.y * T + 2, CK.w * T - 4, CK.h * T - 4); g.restore();
  }
  // 2) 벽 낙서
  f.graffiti.forEach(function (gr) {   // 낙서는 바닥에 쓰지 않고, 보일 때가 되면 기록 줄에 한 번 남겨요
    if (gr.logged || !graffitiVisible(f, gr, d, now)) return;
    gr.logged = true;
    if (!gr.text) return;
    (ui.evQ || (ui.evQ = [])).push({ key: 'gr:' + f.depth + ':' + gr.x + ',' + gr.y, text: gr.text, who: TEXT.coach.note, paper: true });   // 낙서는 보면 화면을 채우는 쪽지로, 닫으면 사라져요(R150)
  });
  // 3) 숫자(평소 전체, 좁은 빛 바깥은 흐리게, 불씨는 전부 가림)
  for (y = 0; y < BH; y++) for (x = 0; x < BW; x++) {
    c = f.cells[y * BW + x]; v = cellVisual(c, now);
    if (v.covered || c.haz && !c.removed) continue;
    if (c.chunk && f.chunk && !f.chunk.done) continue;
    var n = Core.numAt(f, c);
    var dist = Math.sqrt((x - d.px) * (x - d.px) + (y - d.py) * (y - d.py));
    var inside = !low || dist <= CONFIG.lowLightRadius;
    if (inside && !embers) c.seen = true;
    if (n <= 0 || embers || (x === d.px && y === d.py) || v.numT <= 0) continue;
    if (!inside && !c.seen) continue;
    X = x * T; Y = y * T;
    var dy = Math.round((1 - Math.min(1, v.numT)) * -6);
    var txt = blur && n >= 4 ? '4+' : String(n);
    var blink = anim.numBlink[y * BW + x];
    if (blink && now < blink && now > blink - 360 && Math.floor((blink - now) / 80) % 2 === 0) continue;
    g.font = numFont(txt.length > 1 ? 20 : 24); g.textAlign = 'center'; g.textBaseline = 'middle';
    if (inside) { g.fillStyle = '#1a120b'; g.fillText(txt, X + 27, Y + 28 + dy); g.fillStyle = NUMC[Math.min(n, 8)]; g.fillText(txt, X + 24, Y + 25 + dy); }
    if (stairHinted(f, x, y) && (inside || c.seen)) drawStairHint(g, X, Y);
    if (!CONFIG.features.chunkShown && f.chunk && !f.chunk.done && (inside || c.seen) && Core.neighbors(f, x, y).some(function (q) { return q.haz === 'chunk' && !q.removed; })) {   // 큰 덩이에 닿은 숫자 옆 금빛 점(v2.1만. v2.2는 덩이 자리가 테두리로 보여 뺌)
      g.fillStyle = '#1a120b'; g.fillRect(X + 4, Y + 4, 9, 9); g.fillStyle = '#ffd25a'; g.fillRect(X + 5, Y + 5, 7, 7); goldSeen = true;
    }
    if (c.lens && Core.neighbors(f, x, y).some(function (q) { return Core.liveHaz(q) && q.haz === 'treasure'; })) { g.fillStyle = '#0f4a52'; g.fillRect(X + 35, Y + 5, 9, 9); g.fillStyle = '#5fe0e8'; g.fillRect(X + 37, Y + 7, 5, 5); }
  }
  if (goldSeen && !ui.bubblesSeen.gold) bubble('gold', TEXT.bubbles.gold, { el: 'sign' });
  // 4) 어둠
  if (embers) { g.fillStyle = 'rgba(11,10,16,0.55)'; g.fillRect(0, 0, 720, 528); }
  else if (low) {
    for (y = 0; y < BH; y++) for (x = 0; x < BW; x++) {
      var dd = Math.sqrt((x - d.px) * (x - d.px) + (y - d.py) * (y - d.py));
      if (dd <= CONFIG.lowLightRadius) continue;
      g.fillStyle = dd <= 3.5 ? 'rgba(11,10,16,0.45)' : 'rgba(11,10,16,0.75)'; g.fillRect(x * T, y * T, T, T);
      c = f.cells[y * BW + x];
      if (c.cover === 'open' && c.seen && !(c.haz && !c.removed)) {   // 흐린 숫자(현재 값, R25)
        var nn = Core.numAt(f, c);
        if (nn > 0 && !(x === d.px && y === d.py)) {
          var tx2 = blur && nn >= 4 ? '4+' : String(nn);
          g.globalAlpha = 0.6; g.font = numFont(tx2.length > 1 ? 20 : 24); g.textAlign = 'center'; g.textBaseline = 'middle';
          g.fillStyle = NUMC[Math.min(nn, 8)]; g.fillText(tx2, x * T + 24, y * T + 25); g.globalAlpha = 1;
        }
      }
    }
  }
  // 5) 분필·두드려 보기·덩이 표시(어둠 위에 원래 밝기)
  for (y = 0; y < BH; y++) for (x = 0; x < BW; x++) {
    c = f.cells[y * BW + x]; X = x * T; Y = y * T; v = cellVisual(c, now);
    if (v.covered) {
      if (c.mark === 1) g.drawImage(c.faded ? SPR.chalkXFaded : SPR.chalkX, X, Y, T, T); else if (c.mark === 2) g.drawImage(c.faded ? SPR.chalkOFaded : SPR.chalkO, X, Y, T, T);   // 바랜 자국은 흐리고 군데군데 지워진 분필
      if (c.probe === 'mine' && c.mark === 1) { g.strokeStyle = '#e5484d'; g.lineWidth = 2; g.strokeRect(X + 2, Y + 2, T - 4, T - 4); }   // 두드려 보기로 확인된 X
      if (c.probe) drawProbe(g, X, Y, c.probe);
      else if (c.fizzle) drawProbe(g, X, Y, 'safe');
      if (ui.debugReveal) drawDebug(g, X, Y, c);
    } else if (c.chunk && c.removed && f.chunk && !f.chunk.done) {
      g.font = 'bold 12px Galmuri11, Consolas, monospace'; g.textAlign = 'center'; g.textBaseline = 'top';
      g.fillStyle = '#1a120b'; g.fillRect(X + 8, Y + 2, 32, 13); g.fillStyle = '#ffd25a'; g.fillText(f.chunk.dug + '/' + f.chunk.total, X + 24, Y + 3);
    }
  }
  drawToolMarks(g, f, now);
  if (anim.pairHint && now - anim.pairHint.t0 < 3500) anim.pairHint.cells.forEach(function (q) { var cc = Core.cellAt(f, q.x, q.y); if (cc.cover !== 'open') dashRect(g, q.x * T + 4, q.y * T + 4, T - 8, T - 8, 'rgba(230,225,214,0.7)'); });
  if (anim.bubbleCell) { var bc = anim.bubbleCell, on2 = Math.floor(now / 300) % 2 === 0; g.strokeStyle = on2 ? '#ffd25a' : 'rgba(255,210,90,0.4)'; g.lineWidth = 3; g.strokeRect(bc.x * T + 2, bc.y * T + 2, T - 4, T - 4); }
  if (anim.blame && now > anim.blame.t0 && now - anim.blame.t0 < 1000) {
    var on = Math.floor((now - anim.blame.t0) / 250) % 2 === 0;
    if (on) anim.blame.cells.forEach(function (q) { g.strokeStyle = '#f1ece2'; g.lineWidth = 3; g.strokeRect(q.x * T + 3, q.y * T + 3, T - 6, T - 6); });
  }
  drawSweep(g, f, now);
  // 조준 꺾쇠(R54: 클릭으로 조준한 바위에만)와 마우스 테두리, 고르기 상태의 대상 칸(R53)
  var keyLabels = [];
  if (run.phase === 'mine' && !ui.sub) {
    if (ui.mode) {
      var mk = ui.mode.kind, pulse = 0.55 + 0.35 * Math.sin(now / 220);
      var tdef = mk === 'tuse' ? Core.TOOL_BY_ID[ui.mode.id] : null;
      if (mk !== 'probe' && !tdef) f.cells.forEach(function (q) { if (q.cover !== 'open' && q.mark === 1) { g.strokeStyle = 'rgba(255,210,90,' + pulse.toFixed(2) + ')'; g.lineWidth = 3; g.strokeRect(q.x * T + 2, q.y * T + 2, T - 4, T - 4); } });
      if (ui.hover) {
        var mh = Core.cellAt(f, ui.hover.x, ui.hover.y), okT = tdef ? !!mh && (tdef.active.target !== 'number' || (mh.cover === 'open' && !(mh.haz && !mh.removed) && Core.numAt(f, mh) > 0)) : mh && mh.cover !== 'open' && (mk === 'probe' || mh.mark === 1);
        if (tdef && tdef.id === 'dowse' && mh) dashRect(g, (ui.hover.x - 2) * T + 2, (ui.hover.y - 2) * T + 2, 5 * T - 4, 5 * T - 4, 'rgba(143,224,232,0.7)');   // 수맥 추: 볼 5×5
        g.strokeStyle = okT ? '#ffd25a' : 'rgba(165,159,179,0.5)'; g.lineWidth = 2; g.strokeRect(ui.hover.x * T + 1, ui.hover.y * T + 1, T - 2, T - 2);
        if (okT) drawBrackets(g, ui.hover.x * T, ui.hover.y * T, '#ffd25a');
      }
    } else {
      if (ui.aim) {
        var ac = Core.cellAt(f, ui.aim.x, ui.aim.y);
        if (ac && ac.cover !== 'open') { drawBrackets(g, ui.aim.x * T, ui.aim.y * T, ac.mark === 1 ? '#ff8a3d' : '#f1ece2'); if (run.tutorial && run.day === 1 && !ui.firstBreakDone) keyLabels.push([ui.aim.x, ui.aim.y, '한 번 더 누르기']); }
      }
      if (ui.hover && !(ui.aim && ui.aim.x === ui.hover.x && ui.aim.y === ui.hover.y)) {
        var hc = Core.cellAt(f, ui.hover.x, ui.hover.y);
        if (hc) { g.strokeStyle = hc.mark === 1 && hc.cover !== 'open' ? 'rgba(229,72,77,0.7)' : 'rgba(241,236,226,0.55)'; g.lineWidth = 1; g.strokeRect(hc.x * T + 1.5, hc.y * T + 1.5, T - 3, T - 3); }
      }
    }
  }
  // 광부 + 곡괭이 불꽃(콤보 단계)
  var hurt = anim.hurtT && now > anim.hurtT && now - anim.hurtT < 600;
  if (!(hurt && Math.floor(now / 80) % 2)) g.drawImage(SPR.minerBy[run.char] || SPR.miner, d.px * T, d.py * T, T, T);
  drawPickFlame(g, d.px * T + 34, d.py * T + 2, Math.round((Core.streakMult(run) - 1) * 2), now);   // 불꽃 크기는 배수로(×1.5마다 한 칸)
  keyLabels.forEach(function (k) { drawCellLabel(g, f, k[0], k[1], k[2]); });
  // 튀어 오르는 것들
  anim.pops = anim.pops.filter(function (p) { return now - p.t0 < 1000; });   // 옛 연장함 빛기둥(950 ms)도 이 안에 끝나요
  anim.pops.forEach(function (p) {
    var k = now - p.t0; if (k < 0) return;
    var PX = p.x * T, PY = p.y * T;
    if (p.kind === 'boom') {   // 밟은 지뢰: 날카로운 별
      if (k < 360) { var r = 10 + k / 360 * 30; g.globalAlpha = 1 - k / 360; g.fillStyle = k < 120 ? '#fff4c2' : k < 240 ? '#ffb347' : '#c4432b'; star(g, PX + 24, PY + 24, r, r * 0.45, 8); g.globalAlpha = 1; }
    } else if (p.kind === 'dust') {   // 발파: 둥근 흙먼지
      if (k < 300) { var r2 = 12 + k / 300 * 30; g.globalAlpha = 1 - k / 300; g.fillStyle = k < 80 ? '#fff4c2' : k < 160 ? '#f2c14e' : '#80583a'; g.beginPath(); g.arc(PX + 24, PY + 24, r2, 0, 7); g.fill(); g.fillStyle = '#4a3222'; g.beginPath(); g.arc(PX + 24 - r2 / 3, PY + 24 + r2 / 4, r2 / 2, 0, 7); g.fill(); g.globalAlpha = 1; }
    } else if (p.kind === 'fizzle') {
      if (k < 240) { g.globalAlpha = 1 - k / 240; g.fillStyle = '#a59fb3'; g.beginPath(); g.arc(PX + 24, PY + 16 - k / 20, 6 + k / 40, 0, 7); g.fill(); g.globalAlpha = 1; }
    } else if (p.kind === 'smoke') {
      var m = run.d; if (k < 240) { g.globalAlpha = 1 - k / 240; g.fillStyle = '#5d5868'; g.beginPath(); g.arc(m.px * T + 38, m.py * T + 4 - k / 12, 4 + k / 30, 0, 7); g.fill(); g.globalAlpha = 1; }
    } else if (p.kind === 'stair') {
      if (k < 280) { g.strokeStyle = '#fff4c2'; g.globalAlpha = 1 - k / 280; g.lineWidth = 3; g.strokeRect(PX - k / 20, PY - k / 20, T + k / 10, T + k / 10); g.globalAlpha = 1; }
    } else if (p.kind === 'probe') {
      if (k < 200) { g.strokeStyle = '#e6e1d6'; g.globalAlpha = 1 - k / 200; g.lineWidth = 2; g.beginPath(); g.arc(PX + 24, PY + 24, 8 + k / 8, 0, 7); g.stroke(); g.globalAlpha = 1; }
    } else if (p.kind === 'nope') {   // 숫자 칸이 좌우로 흔들림
      if (k < 260) { var dx = [3, -3, 2, -2, 1, 0][Math.floor(k / 45)] || 0; g.strokeStyle = 'rgba(241,236,226,0.8)'; g.lineWidth = 2; g.strokeRect(PX + 3 + dx, PY + 3, T - 6, T - 6); }
    } else if (p.kind === 'lift') {   // 캔 보물이 칸에서 크게 솟아올라 무엇을 캤는지 보여 준다
      if (k < 850) {
        var up = Math.min(1, k / 160), sz = 48 + 24 * up, cy = PY + 24 - 18 * up, al = k < 650 ? 1 : 1 - (k - 650) / 200;
        g.globalAlpha = al * 0.35; g.fillStyle = p.tier === 2 ? '#5fe0e8' : '#ffd25a'; g.beginPath(); g.arc(PX + 24, cy, sz * 0.42, 0, 7); g.fill();
        g.globalAlpha = al; g.drawImage(SPR.tier[p.tier], PX + 24 - sz / 2, cy - sz / 2, sz, sz); g.globalAlpha = 1;
      }
    } else if (p.kind === 'boxLift') {   // 옛 연장함: 칸에서 위로 빛기둥, 상자가 솟아요
      if (k < 950) {
        var al2 = k < 700 ? 1 : 1 - (k - 700) / 250, hgt = Math.min(1, k / 180) * PY + T;
        var grd = g.createLinearGradient(0, PY + T, 0, PY + T - hgt); grd.addColorStop(0, p.scorch ? 'rgba(165,159,179,0.55)' : 'rgba(255,210,90,0.6)'); grd.addColorStop(1, 'rgba(255,210,90,0)');
        g.globalAlpha = al2; g.fillStyle = grd; g.fillRect(PX + 8, PY + T - hgt, T - 16, hgt);
        var up2 = Math.min(1, k / 200), sz2 = 32 + 32 * up2; g.drawImage(SPR.icons.box, PX + 24 - sz2 / 2, PY + 24 - 22 * up2 - sz2 / 2, sz2, sz2); g.globalAlpha = 1;
      }
    } else if (p.kind === 'chalkDust') {   // 바랜 자국을 문지르면 분필 가루만 날려요
      if (k < 500) { var da = 1 - k / 500; g.fillStyle = 'rgba(200,192,176,' + (0.8 * da).toFixed(2) + ')'; for (var di = 0; di < 7; di++) { var dx = ((di * 37) % 13) - 6, dy = -k / 40 - ((di * 23) % 7); g.fillRect(PX + T / 2 + dx * (1 + k / 250), PY + T / 2 + dy, 2, 2); } }
    } else if (p.kind === 'locked') {
      if (k < 120) { g.strokeStyle = '#e5484d'; g.lineWidth = 2; g.strokeRect(PX + 2 + (Math.floor(k / 30) % 2 ? 2 : -2), PY + 2, T - 4, T - 4); }
    }
  });
  if (now < anim.flashUntil && now > anim.flashUntil - 33) { g.fillStyle = 'rgba(241,236,226,0.85)'; g.fillRect(-10, -10, 740, 548); }
  drawCoach(g, f, now);
  // 지반 흔들림(v2.1, 옛 이름 광산 깨어남): 판 테두리 맥동(명도만, 1,200 ms 주기)
  var bw = $('boardWrap');
  var col = f.awake && !(f.chunk && f.chunk.done) ? (Math.sin(now / 1200 * Math.PI * 2) > 0 ? '#c4432b' : '#3a0f14') : embers ? '#3a3542' : '#2a2633';
  if (bw._c !== col) { bw.style.borderColor = col; bw._c = col; }
}
// 정보 도구가 판에 남기는 것: 짝 눈 반짝임(덮인 칸), 보물 저울(숫자 아래 지뢰·보물 수), 수맥 추(5×5 점선과 보물 수)
function drawToolMarks(g, f, now) {
  var x, y, c, X, Y, tw = 0.55 + 0.45 * Math.sin(now / 260);
  for (y = 0; y < BH; y++) for (x = 0; x < BW; x++) {
    c = f.cells[y * BW + x]; X = x * T; Y = y * T;
    if (c.glint && c.cover !== 'open') {
      g.globalAlpha = tw; g.fillStyle = '#fff4c2'; g.fillRect(X + 36, Y + 5, 2, 8); g.fillRect(X + 33, Y + 8, 8, 2); g.fillStyle = '#ffd25a'; g.fillRect(X + 36, Y + 8, 2, 2); g.globalAlpha = 1;
    }
    if (c.scaled && c.cover === 'open' && Core.numAt(f, c) > 0 && !(x === run.d.px && y === run.d.py)) {
      var S = Core.scaleSplit(f, c);
      g.font = 'bold 12px Galmuri11, Consolas, monospace'; g.textBaseline = 'middle';
      g.fillStyle = '#1a120b'; g.fillRect(X + 2, Y + 36, 14, 11); g.fillRect(X + T - 16, Y + 36, 14, 11);
      g.textAlign = 'center'; g.fillStyle = '#ff7a6b'; g.fillText(String(S.m), X + 9, Y + 42); g.fillStyle = '#ffd25a'; g.fillText(String(S.t + S.k), X + T - 9, Y + 42);
    }
  }
  if (f.dowse) {
    var D = f.dowse, n = Core.dowseCount(f, D.x, D.y);
    dashRect(g, Math.max(0, D.x - 2) * T + 2, Math.max(0, D.y - 2) * T + 2, (Math.min(BW - 1, D.x + 2) - Math.max(0, D.x - 2) + 1) * T - 4, (Math.min(BH - 1, D.y + 2) - Math.max(0, D.y - 2) + 1) * T - 4, 'rgba(143,224,232,0.45)');
    X = D.x * T; Y = D.y * T;
    g.font = 'bold 12px Galmuri11, Consolas, monospace'; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.fillStyle = '#0f2e33'; g.fillRect(X + T - 18, Y + 2, 16, 14); g.fillStyle = '#8fe0e8'; g.fillText(String(n), X + T - 10, Y + 9);
  }
}
function drawStairRock(g, X, Y, vi, now) {
  g.drawImage(SPR.rock[vi], X, Y, T, T);
  var a = 0.55 + 0.25 * Math.sin(now / 420);
  // 바위 네 모서리 틈으로 새는 빛
  g.fillStyle = 'rgba(255,214,140,' + a.toFixed(2) + ')';
  g.fillRect(X + 2, Y + 2, 7, 2); g.fillRect(X + 2, Y + 2, 2, 7); g.fillRect(X + T - 9, Y + 2, 7, 2); g.fillRect(X + T - 4, Y + 2, 2, 7);
  g.fillRect(X + 2, Y + T - 4, 7, 2); g.fillRect(X + 2, Y + T - 9, 2, 7); g.fillRect(X + T - 9, Y + T - 4, 7, 2); g.fillRect(X + T - 4, Y + T - 9, 2, 7);
  // 지그재그 계단 단면(어두운 틈 + 디딤 끝에 빛)
  g.fillStyle = 'rgba(18,12,8,0.9)';
  g.fillRect(X + 11, Y + 12, 9, 26); g.fillRect(X + 20, Y + 19, 8, 19); g.fillRect(X + 28, Y + 26, 9, 12);
  g.fillStyle = 'rgba(255,214,140,' + (a + 0.15).toFixed(2) + ')';
  g.fillRect(X + 11, Y + 12, 9, 2); g.fillRect(X + 20, Y + 19, 8, 2); g.fillRect(X + 28, Y + 26, 9, 2);
}
// 계단 바위를 처음 볼 때 낙서(R40)
function teachRock(f, x, y) { if (!run.taught) run.taught = {}; if (run.taught.rock) return; run.taught.rock = true; Core.placeGraffiti(f, TEXT.light.rock, { x: x, y: y }, { taught: 'rock', w: 3 }, f); }
function star(g, cx, cy, r1, r2, n) { g.beginPath(); for (var i = 0; i < n * 2; i++) { var r = i % 2 ? r2 : r1, a = i / (n * 2) * Math.PI * 2; g.lineTo(cx + Math.cos(a) * r, cy + Math.sin(a) * r); } g.closePath(); g.fill(); }
function dashRect(g, x, y, w, h, col) { g.save(); g.strokeStyle = col; g.lineWidth = 2; g.setLineDash([6, 4]); g.strokeRect(x, y, w, h); g.restore(); }
function drawBrackets(g, X, Y, col) {
  g.fillStyle = col; var L = 10, w = 3;
  g.fillRect(X + 1, Y + 1, L, w); g.fillRect(X + 1, Y + 1, w, L);
  g.fillRect(X + T - 1 - L, Y + 1, L, w); g.fillRect(X + T - 1 - w, Y + 1, w, L);
  g.fillRect(X + 1, Y + T - 1 - w, L, w); g.fillRect(X + 1, Y + T - 1 - L, w, L);
  g.fillRect(X + T - 1 - L, Y + T - 1 - w, L, w); g.fillRect(X + T - 1 - w, Y + T - 1 - L, w, L);
}
function drawKey(g, cx, y, label) {
  g.font = 'bold 12px Galmuri11, Consolas, monospace'; var w = g.measureText(label).width + 10;
  var x = Math.max(2, Math.min(718 - w, cx - w / 2)); if (y > 510) y -= T + 20;
  g.fillStyle = '#2a2633'; g.fillRect(x, y, w, 17); g.strokeStyle = '#a59fb3'; g.lineWidth = 1; g.strokeRect(x + 0.5, y + 0.5, w - 1, 16);
  g.fillStyle = '#f1ece2'; g.textAlign = 'left'; g.textBaseline = 'middle'; g.fillText(label, x + 5, y + 9);
}
// 칸 이름표: 아래 칸이 정보(숫자·분필)를 가리면 위에 둔다
function drawCellLabel(g, f, x, y, label) {
  function busy(cx, cy) { var c = Core.cellAt(f, cx, cy); if (!c) return cy < 0 || cy >= BH; if (cx === run.d.px && cy === run.d.py) return false; if (c.cover !== 'open') return c.mark || c.probe; return Core.numAt(f, c) > 0; }
  function rowBusy(cy) { return busy(x - 1, cy) || busy(x, cy) || busy(x + 1, cy); }   // 이름표는 세 칸 너비
  var below = !rowBusy(y + 1) || rowBusy(y - 1);
  drawKey(g, x * T + 24, below ? y * T + T + 2 : y * T - 19, label);
}
function drawStairHint(g, X, Y) {   // 숫자 아래 밑줄 + 칸 왼쪽 아래 작은 계단 그림
  g.fillStyle = '#c9b49c';
  g.fillRect(X + 15, Y + 38, 18, 3);
  g.fillRect(X + 3, Y + 42, 3, 3); g.fillRect(X + 3, Y + 39, 6, 3); g.fillRect(X + 3, Y + 36, 9, 3);
}
function drawProbe(g, X, Y, r) {
  if (r === 'mine') { g.fillStyle = '#3a0f14'; g.fillRect(X + 10, Y + 34, 28, 10); g.fillStyle = '#e5484d'; [14, 21, 28].forEach(function (dx) { g.fillRect(X + dx + 1, Y + 36, 6, 6); }); }
  else { g.strokeStyle = '#f2c14e'; g.lineWidth = 3; g.beginPath(); g.arc(X + 24, Y + 24, 11, 0, 7); g.stroke(); }
}
// ---------- 층을 떠날 때 답 공개(R90): 왼쪽 줄부터 오른쪽으로 한 줄씩 ----------
var SWEEP = { col: 55, hold: 350 };   // 줄마다 55 ms(16줄이면 약 0.9초) + 다 열린 뒤 0.35초
function startSweep(then, delay) {
  var f = run.d && run.d.floor;
  if (!f || !f.cells.some(function (c) { return c.cover !== 'open' && (c.haz || c.mark); })) { then(); return; }
  ui.sweep = { t0: performance.now() + (delay || 0), f: f, then: then };
  ui.mode = null; ui.aim = null; ui.hudDirty = true;
}
function sweepTotal() { return BW * SWEEP.col + SWEEP.hold; }
function endSweep() { var s = ui.sweep; if (!s) return; ui.sweep = null; s.then(); }
function drawSweep(g, f, now) {
  var s = ui.sweep; if (!s || s.f !== f) return;
  var col = Math.floor((now - s.t0) / SWEEP.col);
  if (col < 0) return;
  for (var y = 0; y < BH; y++) for (var x = 0; x <= Math.min(col, BW - 1); x++) {
    var c = f.cells[y * BW + x], X = x * T, Y = y * T;
    if (c.cover === 'open') continue;
    if (c.haz === 'mine' || c.haz === 'treasure' || c.haz === 'chunk') drawDebug(g, X, Y, c);
    var wrong = (c.mark === 1 && c.haz !== 'mine') || (c.mark === 2 && c.haz !== 'treasure' && c.haz !== 'chunk');
    if (wrong) { g.strokeStyle = '#e5484d'; g.lineWidth = 3; g.strokeRect(X + 3, Y + 3, T - 6, T - 6); }
  }
  if (col < BW) { g.fillStyle = 'rgba(255,210,90,0.22)'; g.fillRect(col * T, 0, T, BH * T); }
}
function drawDebug(g, X, Y, c) {
  g.globalAlpha = 0.85;
  if (c.haz === 'mine') g.drawImage(SPR.mine, X + 12, Y + 12, 24, 24);   // 판 그림은 24 px라 24로 그대로(픽셀이 뭉개지지 않게)
  else if (c.haz === 'treasure') g.drawImage(SPR.tier[c.tier], X + 12, Y + 12, 24, 24);
  else if (c.haz === 'chunk') g.drawImage(SPR.chunk, X + 12, Y + 12, 24, 24);
  else if (c.stair) g.drawImage(SPR.stair, X + 12, Y + 12, 24, 24);
  else if (c.res) g.drawImage(SPR.pebble, X + 12, Y + 12, 24, 24);
  g.globalAlpha = 1;
}
var FLAME_COL = [null, '#f2c14e', '#ffb347', '#ff8a3d', '#ff8a3d', '#ff8a3d', '#ff6b6b', '#ff6b6b', '#ff6b6b'];
function drawPickFlame(g, X, Y, lvl, now) {
  if (!lvl) return;
  var s = 3, h = Math.min(5, 1 + lvl), w = Math.min(3, 1 + (lvl >> 1)), fl = Math.floor(now / 140) % 2;
  g.fillStyle = FLAME_COL[Math.min(lvl, 8)];
  for (var i = 0; i < h; i++) { var ww = Math.max(1, w - (i > h - 2 ? 1 : 0)); g.fillRect(X + (3 - ww) * s / 2 + (i === h - 1 && fl ? s : 0), Y + (5 - i) * s, ww * s, s); }
  if (lvl >= 4) { g.fillStyle = '#fff4c2'; g.fillRect(X + s, Y + 4 * s, s, s); }
}
function wrapText(g, text, maxW) {
  var out = [], line = '';
  for (var i = 0; i < text.length; i++) { var t2 = line + text[i]; if (g.measureText(t2).width > maxW && line) { out.push(line); line = text[i] === ' ' ? '' : text[i]; } else line = t2; }
  if (line) out.push(line);
  return out;
}
// 낙서가 보이는 조건(01 16.3)
function graffitiVisible(f, gr, d, now) {
  if (gr.after === 'mine' && (gr.mine ? Core.cellAt(f, gr.mine[0], gr.mine[1]).cover !== 'open' : !ui.seenMine)) return false;   // 06 장면 4: 지뢰가 터진 뒤에만
  if (gr.after === 'treasure' && !f.treasuresDug) return false;
  if (gr.watch && !gr.watch.every(function (q) { return Core.neighbors(f, q[0], q[1]).some(function (n) { return n.cover === 'open' && !anim.pend[n.y * BW + n.x]; }); })) return false;
  if (gr.stairWall && !(f.stair && (f.stair.found || CONFIG.stairShown))) return false;   // 계단이 처음부터 보이면 막힌 계단 낙서도 도착할 때
  var p = anim.pend[gr.y * BW + gr.x]; if (p && now < p.t) return false;   // 연쇄가 그 자리에 닿은 뒤에 보인다
  return true;
}
function drawTally() {
  var cv = $('tally'), g = cv.getContext('2d'), f = run && run.d && run.d.floor;
  g.clearRect(0, 0, 16, 528);
  cv.style.display = f && f.rule === 'tally' && run.phase !== 'deed' ? 'block' : 'none';
  if (!f || f.rule !== 'tally') return;
  for (var y = 0; y < BH; y++) {
    var k = Core.tallyRow(f, y);
    g.fillStyle = '#3d2a1c'; g.fillRect(0, y * T + 2, 16, T - 4);
    g.fillStyle = k ? '#e6e1d6' : '#5d5868';
    for (var i = 0; i < Math.min(k, 6); i++) g.fillRect(3 + (i % 2) * 6, y * T + 6 + Math.floor(i / 2) * 9, 4, 6);
    if (!k) g.fillRect(4, y * T + 22, 8, 3);
  }
}

// ---------- 촛불 그림(1차 그대로) ----------
var cctx = $('candleCv').getContext('2d');
function drawCandle(now) {
  var g = cctx, d = run.d; g.clearRect(0, 0, 24, 24);
  if (!d) return;
  var ratio = Math.max(0, Math.min(1, d.candle / d.candleMax));
  function px(x, y, c) { g.fillStyle = c; g.fillRect(x, y, 1, 1); }
  for (var x = 6; x <= 17; x++) { px(x, 22, '#3a3542'); px(x, 21, '#9aa0b0'); }
  var h = d.candle > 0 ? Math.max(1, Math.round(ratio * 14)) : 0, top = 20 - h + 1;
  for (var y = top; y <= 20; y++) { px(8, y, '#3a3542'); for (x = 9; x <= 13; x++) px(x, y, '#efe7d6'); px(14, y, '#c9c0ad'); px(15, y, '#3a3542'); }
  var wy = top - 1;
  if (d.candle > 0) {
    px(11, wy, '#1a120b');
    var period = ratio > 0.4 ? 160 : 110, fr = Math.floor(now / period) % 3, small = d.candle <= CONFIG.lowLight;
    px(11, wy - 1, '#ffd25a'); px(11, wy - 2, '#fff4c2');
    if (!small) { px(10, wy - 2, '#ffd25a'); px(12, wy - 2, '#ffd25a'); px(11, wy - 3, '#fff4c2'); px(11 + (fr === 1 ? -1 : fr === 2 ? 1 : 0), wy - 4, '#ffd25a'); }
  } else {
    var s = Math.floor(now / 300) % 3;
    px(11, 19, '#e8743a'); px(11 + (s - 1), 17, '#5d5868'); px(12, 15 - s % 2, '#5d5868');
  }
}

// ---------- HUD ----------
(function initHud() {
  $('pouchIc').innerHTML = iconHtml('pouch', 16);
  $('coinsIc').innerHTML = iconHtml('coins', 16);
  $('bCal').innerHTML = iconHtml('ui.cal', 32); $('bCal').title = '달력';
  $('bGear').innerHTML = iconHtml('ui.gear', 32); $('bGear').title = '설정';
  $('bCal').onclick = function () { if (lookable() && !ui.sub) { ui.mode = null; ui.sub = 'cal'; renderOverlay(); } };
  $('bGear').onclick = function () { if (lookable() && !ui.sub) { ui.mode = null; ui.sub = 'pause'; renderOverlay(); } };
  $('bReturn').onclick = function () { askReturn(); };   // R53: 버튼 → 확인 창
  $('sign').addEventListener('click', function () { var f = run && run.d && run.d.floor; if (f) setDesc('<b>' + RULES[f.rule].name + '</b><br>' + esc(RULES[f.rule].sign) + '<br><span class="muted">' + esc(RULES[f.rule].help) + '</span><br>' + veinDiagram(f.rule)); });
})();
// 광맥 그림(5×5): g 보물, m 지뢰, o 보물이 나올 수 있는 칸, x 보물이 없는 칸, 숫자는 눈금
var VEIN_PAT = {
  plain: ['..g..', 'm....', '...m.', '.g...', '....m'],
  pair: ['.....', '.gg..', '.....', '...g.', '...g.'],
  border: ['ooooo', 'oxxxo', 'oxmxo', 'oxxxo', 'ogooo'],
  lonely: ['.....', '.xxx.', '.xgx.', '.xxx.', '.....'],
  rows: ['xxxxx', 'oogoo', 'xxxxx', 'xxxxx', 'ooogo'],
  tally: ['1g...', '0xxxx', '2.g.g', '0xxxx', '1...g'],
  minepair: ['.....', '.mm..', '.....', '...m.', '...m.'],
  cols: ['xgxox', 'xoxox', 'xoxgx', 'xgxox', 'xoxgx'],
  diag: ['.....', '.g...', '..g..', '....g', '...g.'],
  trio: ['.....', '.ggg.', '.....', '...g.', '..gg.'],
  band: ['m...m', '.ooo.', '.ogo.', '.ooo.', 'm..m.']
};
function veinDiagram(rule) {
  var P = VEIN_PAT[rule]; if (!P) return '';
  var h = '<span class="vein" aria-hidden="true">';
  P.forEach(function (row) { for (var i = 0; i < 5; i++) { var ch = row[i]; h += /[0-9]/.test(ch) ? '<i>' + ch + '</i>' : '<i class="' + (ch === '.' ? '' : ch) + '">' + (ch === 'x' ? '×' : '') + '</i>'; } });
  return h + '</span>';
}
// 용어 설명 말풍선: data-term이 붙은 말에 마우스를 올리면 뜬다(판 위 숫자는 가리지 않게 그 말 아래에)
(function termTips() {
  var tip = $('termTip'), stageEl = $('stage');
  stageEl.addEventListener('mouseover', function (e) {
    var el = e.target && e.target.closest ? e.target.closest('[data-term]') : null;
    var def = el && TEXT.terms[el.getAttribute('data-term')];
    if (!def) { tip.style.display = 'none'; return; }
    tip.innerHTML = '<b>' + esc(el.getAttribute('data-term')) + '</b><br>' + esc(def);
    var sr = stageEl.getBoundingClientRect(), k = sr.width / 1280, r = el.getBoundingClientRect();
    tip.style.display = 'block';
    var x = (r.left - sr.left) / k, y = (r.bottom - sr.top) / k + 6, w = tip.offsetWidth, hh = tip.offsetHeight;
    if (x + w > 1270) x = 1270 - w; if (y + hh > 712) y = (r.top - sr.top) / k - hh - 6;
    tip.style.left = Math.max(4, x) + 'px'; tip.style.top = Math.max(4, y) + 'px';
  });
  stageEl.addEventListener('mouseleave', function () { tip.style.display = 'none'; });
})();
function setDesc(h) { ui.desc = h; ui.descAt = performance.now(); ui.hudDirty = true; }
function goalLine(run) {   // 02 6.1: "다음 도장까지 120 · 3일째"
  var G = Core.goalInfo(run); if (!G) return '';
  if (G.daysLeft === 0) return G.left > 0 ? '<span class="warnTxt">오늘 도장 찍는 날</span> · <b class="acc">' + fmt(G.left) + '</b> 모자랍니다' : '<span class="acc">오늘 도장 찍는 날</span> · 도장 값이 찼습니다';
  if (G.left <= 0) return '<span class="acc">도장 값이 찼습니다</span> · ' + G.day + '일째';
  return '<span' + (run.loan && run.loan.day === G.day ? ' title="심 씨에게 갚을 돈(' + fmt(run.loan.amount) + ')을 더한 값입니다"' : '') + '>다음 도장까지 <b class="acc">' + fmt(G.left) + '</b> · ' + G.day + '일째</span>';
}
function updateHUD() {
  var d = run.d, f = d && d.floor;
  var inMine = d && (run.phase === 'mine' || run.phase === 'room');
  // 머리
  if (f) {
    $('floorName').innerHTML = '지하 <span class="px">' + f.depth + '</span>층';
    var R = RULES[f.rule];
    $('signIc').innerHTML = iconHtml('rules.' + f.rule, 32);
    $('signName').innerHTML = esc(R.name) + (f.chunk && !f.chunk.done ? ' <span class="badge gold">' + (CONFIG.features.chunkShown ? '큰 덩이' : '이 층 어딘가에 큰 덩이가 있습니다') + '</span>' : '') + (f.chunk && f.chunk.done ? ' <span class="badge gold">큰 덩이를 캤습니다</span>' : '');
    $('signText').textContent = R.sign;
    var rem = CONFIG.countsShown ? Core.remaining(f) : null;   // 재미 보고서 1주차: 이 층에 남은 보물·지뢰 수
    var boxH = f.box && f.box.state === 'buried' ? '<span data-term="옛 연장함" class="boxGlyph" style="display:inline-flex;align-items:center;gap:4px;margin-right:10px;font-size:12px;color:#ffd25a">' + iconHtml('icons.box', 16) + '연장함</span>' : '';   // 이 층에 옛 연장함이 묻혀 있어요(어느 칸인지는 안 보여요)
    $('stairSt').innerHTML = (rem ? '<span data-term="남은 보물·지뢰" style="display:inline-flex;align-items:center;gap:2px;margin-right:10px;font-size:14px">' + (SPR.ui && SPR.ui.treasure ? iconHtml('ui.treasure', 16) : iconHtml('gem', 24)) + '<b class="px">' + rem.t + '</b><span style="width:8px"></span>' + iconHtml('mine', 24) + '<b class="px">' + rem.m + '</b></span>' : '') + boxH + (CONFIG.stairShown ? '' : f.stair && f.stair.found ? iconHtml('icons.stairs', 32) + '<span style="font-size:12px;color:#c9b49c"> 계단을 찾았습니다</span>' : iconHtml('icons.stairsDim', 32) + '<span style="font-size:12px;color:#a59fb3"> 계단을 아직 못 찾았습니다</span>');   // 계단이 처음부터 보이면(v22) 계단 표시는 모두 뺐어요(R143, R149). 막힌 까닭은 도착할 때 낙서 안내와 계단을 누를 때 말해요   // 그림만으로는 뜻을 알 수 없어 늘 글자를 붙여요
  } else { $('floorName').textContent = '지상'; $('signIc').innerHTML = ''; $('signName').textContent = ''; $('signText').textContent = ''; $('stairSt').innerHTML = ''; }
  $('mutIcons').innerHTML = (d && d.mutations || []).map(function (m) { return '<span title="' + esc(MUTATIONS[m].name + ': ' + MUTATIONS[m].today) + '">' + iconHtml('muts.' + m, 32) + '</span>'; }).join('');
  // 판: 날짜(달력·설정 단추는 같은 줄)
  $('runDay').innerHTML = dayHead();
  $('runLeft').textContent = dayLeft();
  var hintH = hintText();   // 마우스를 올린 칸에서 할 일. 촛불 막대의 미리 보기(ui.preCost)도 여기서 정해요
  // 오늘 주머니 / 금고
  var pocketShow = d && inMine ? Math.max(0, Math.round(d.pocket - ui.pocketPending)) : 0;   // 밤에는 이미 금고로 들어갔어요
  $('pocketVal').textContent = fmt(pocketShow);
  var danger = d && inMine && ((d.hp === 1 && !(run.tutorial && run.day === 1)) || d.embersOn);   // R38: 첫 판 Day 1은 체력 1이어도 붉게 강조하지 않는다
  $('pocketBox').classList.toggle('danger', !!danger);
  $('pocketNote').innerHTML = danger ? '<span class="badge">쓰러지면 절반을 잃습니다</span>' : '';   // 자리는 늘 비워 둬요
  $('goalTxt').innerHTML = goalLine(run);
  $('vaultTxt').innerHTML = '금고 <b class="px" style="font-size:16px">' + fmt(run.cash) + '</b>';
  // 촛불
  if (d) {
    $('candleVal').textContent = d.embersOn ? '0' : d.candle;
    $('candleVal').style.color = d.candle <= CONFIG.lowLight ? '#ff9a4d' : '#ffd25a';
    var cmax = Math.max(d.candleMax, d.candle), cb = $('candleBar');
    cb.firstChild.style.width = (d.candle / cmax * 100) + '%';
    cb.lastChild.style.left = (CONFIG.lowLight / cmax * 100) + '%';
    var pc = Math.min(ui.preCost || 0, d.candle), pre = cb.children[1];   // 누르면 탈 촛불을 막대 끝에 미리 보여 줘요
    pre.style.display = pc > 0 ? 'block' : 'none';
    if (pc > 0) { pre.style.left = ((d.candle - pc) / cmax * 100) + '%'; pre.style.width = (pc / cmax * 100) + '%'; }
    cb.lastChild.style.display = CONFIG.features.lowLight ? 'block' : 'none';
    var er = $('embersRow');
    if (d.embersOn) {
      cb.style.display = 'none'; er.style.display = 'flex';
      var tot = CONFIG.embers + (Core.gang(run, 'ember') ? 2 : 0), h = '';
      for (var i = 0; i < tot; i++) h += iconHtml(i < d.embers ? 'emberOn' : 'emberOff', 16);
      er.innerHTML = h + ' <span style="font-size:12px;margin-left:4px">불씨 ' + d.embers + ' · ' + TEXT.ember.bar + '</span>';
      $('candleCost').textContent = '캐기와 이동만 할 수 있습니다';
    } else {
      cb.style.display = 'block'; er.style.display = 'none';
      var emLeft = d.embersGiven ? (d.embers > 0 ? '<span class="acc">남은 불씨 ' + d.embers + '</span>' : '<span class="warnTxt">불씨가 없습니다</span>') : '';
      $('candleCost').innerHTML = emLeft;   // 캐기·계단·발파 값은 칸에 마우스를 올리면 막대와 아래 줄에 나와요
    }
    $('awakeBadge').innerHTML = f && f.awake && !(f.chunk && f.chunk.done) ? '<span class="badge" style="margin-left:8px">지반 흔들림</span>' : '';
  }
  // 콤보
  if (d) {
    var cap = Core.streakCapIdx(run), mul = Core.streakMult(run);
    var fxs = ui.streakFx, now = performance.now();
    if (fxs && fxs.kind === 'break' && now < fxs.t0 + 480 && now >= fxs.t0) { $('streakVal').textContent = multTxt(CONFIG.streakLadder[fxs.from]) + ' → ' + multTxt(mul); $('streakBox').classList.add('broke'); }
    else { $('streakVal').textContent = multTxt(mul); $('streakBox').classList.remove('broke'); }
    $('streakBox').classList.toggle('max', d.streak >= cap && cap > 0);
    var st = '', n = Math.max(cap, 1); for (var j = 0; j < n; j++) st += '<i class="' + (j < d.streak ? 'on' : '') + '" style="width:' + Math.floor(110 / n) + 'px"></i>';   // 켜진 칸 수 = 단계(0단계면 다 꺼짐), 칸 수 = 상한
    $('streakSteps').innerHTML = st;
    if (!$('comboIc')._s) { $('comboIc').innerHTML = iconHtml('ui.combo', 16); $('comboIc')._s = 1; }   // 촛불처럼 보이던 불꽃 대신 사슬 그림
    var hs = ''; for (var k = 0; k < d.hpMax; k++) hs += iconHtml(k < d.hp ? 'heart' : 'heartE', 32);
    $('hearts').innerHTML = hs;
  }
  // 캐릭터 칸: 지금 캐릭터와 X·O 스킬(마우스를 올리면 설명 칸에 자세히)
  var chc = Core.charOf(run), ckey = chc.id + '|' + (d ? d.survey + '/' + d.surveyMax + '|' + Core.igniteCost(run) : '');
  if ($('charBox')._k !== ckey) {
    $('charBox')._k = ckey;
    var xExtra = '촛불 ' + (d ? Core.igniteCost(run) : CONFIG.igniteCost + (chc.igniteDelta || 0));
    var oExtra = chc.id === 'surveyor' ? (d ? '오늘 ' + d.survey + '/' + d.surveyMax + '번' : '하루 ' + chc.surveyPerDay + '번') : chc.oSkill === 'crew' ? '일당 ' + (d ? Core.crewWage(run) : chc.crewWage) : chc.oSkill === 'gentle' ? '촛불 ' + (d ? Core.oCost(run) : CONFIG.hitCost + chc.oExtra) : '';
    var plainO = chc.o.name === '캐기';   // O가 그냥 캐기면 보일 것이 없어요
    $('charBox').innerHTML = '<div class="prow" title="' + esc(chc.weak ? '약점: ' + chc.weak : chc.perk || '') + '">' + iconHtml('minerBy.' + chc.id, 24) + '<b style="font-size:15px">' + esc(chc.name) + '</b>' +
      '<span class="prow" style="gap:14px;margin-left:auto"><span data-skill="x">' + skillRow('x', chc.x, xExtra) + '</span>' + (plainO ? '' : '<span data-skill="o">' + skillRow('o', chc.o, oExtra) + '</span>') + '</span></div>';
    $('charBox').querySelectorAll('[data-skill]').forEach(function (el) {
      el.onmouseenter = function () { var k = el.getAttribute('data-skill'), sk = Core.charOf(run)[k]; ui.desc = '<b>' + (k === 'x' ? 'X 칸' : 'O 칸') + ' · ' + esc(sk.name) + '</b><br>' + esc(sk.desc); ui.hudDirty = true; };
      el.onmouseleave = function () { ui.desc = null; ui.hudDirty = true; };
    });
  }
  // 도구 칸
  reveal(run.owned.concat(Core.innate(run)).concat(run.keeps || []));
  var cl = run.consumables || [], nSl = Math.max(Core.slotsOf(run), run.owned.length + cl.length), slW = Math.min(48, Math.floor((408 - 4 * (nSl - 1)) / nSl)), slSt = ' style="width:' + slW + 'px;height:' + slW + 'px"';   // 칸이 늘면 작아져요(한 줄). 소모품은 도구 뒤 칸에
  $('ownLbl').textContent = '가진 도구 ' + Core.slotsUsed(run) + '/' + Core.slotsOf(run);
  var os = '', mdc = ui.mode || {};
  for (var s = 0; s < nSl; s++) {
    var id = run.owned[s], ce = s >= run.owned.length ? cl[s - run.owned.length] : null;
    if (ce) { var ck = Core.CONS_BY_ID[ce.id], cpop = ui.slotPop['c:' + ce.id] && performance.now() - ui.slotPop['c:' + ce.id] < 150; os += '<div class="slot cons' + (mdc.kind === 'cuse' && mdc.id === ce.id ? ' on' : '') + (cpop ? ' bump' : '') + '" data-cons="' + ce.id + '" data-oi="' + s + '"' + slSt + '>' + iconHtml('icons.' + ck.icon, slW >= 44 ? 32 : 16) + '<span class="cnt px">' + ce.n + '</span></div>'; }   // 소모품: 점선 테두리, 오른쪽 아래 개수, 누르면 씀
    else if (id) { var t = Core.TOOL_BY_ID[id]; var popd = ui.slotPop[id] && performance.now() - ui.slotPop[id] < 150, rv = ui.revealAt[id] && performance.now() - ui.revealAt[id] < 1200;
      var live = inMine && run.phase === 'mine', tIc = live && t.iconNow ? t.iconNow(run) : t.icon, tL = live && t.left ? t.left(run) : null;   // 판 위에서만: 그림 바뀜(셈 등불), 다 쓴 누르는 도구는 흐리게
      if (live && t.iconNow) { var wasIc = ui.toolIcon[id]; ui.toolIcon[id] = tIc; if (wasIc && wasIc !== tIc && tIc !== t.icon) ui.slotPop[id] = performance.now(); }   // 등불이 꺼지는 순간 칸이 들썩여요
      os += '<div class="slot' + (popd ? ' bump' : '') + (rv ? ' reveal' : '') + (Core.mimicTarget(run) === id && run.owned[s - 1] === 'mimic' ? ' copied' : '') + (t.active ? ' act' : '') + (t.active && mdc.kind === 'tuse' && mdc.id === id ? ' on' : '') + (tL === 0 ? ' spent' : '') + '" data-tool="' + id + '" data-oi="' + s + '" draggable="true"' + rarAttr(id) + slSt + '>' + iconHtml('icons.' + tIc, slW >= 44 ? 32 : 16) + toolBadge(t) + '</div>'; }
    else os += '<div class="slot empty" data-oi="' + s + '"' + slSt + '></div>';
  }
  if ($('ownSlots')._h !== os) { $('ownSlots').innerHTML = os; $('ownSlots')._h = os; $('ownSlots').style.gap = '4px'; bindSlotEvents(); }
  // 유물 줄: 도구 칸 아래 작은 그림. 마우스를 올리면 설명
  var ks = (run.keeps || []).map(function (id) { var k = Core.KEEP_BY_ID[id], rv = ui.revealAt[id] && performance.now() - ui.revealAt[id] < 1200; return '<span class="keep' + (rv ? ' reveal' : '') + '" data-keep="' + id + '">' + iconHtml('icons.' + k.icon, 16) + '</span>'; }).join('');
  var kr = $('keepRow');
  if (kr._h !== ks) { kr._h = ks; kr.innerHTML = ks ? '<span class="lbl" style="margin:0 4px 0 0">' + esc(TEXT.keep.row) + '</span>' + ks : '';
    var ke = kr.querySelectorAll('[data-keep]'); for (var ki = 0; ki < ke.length; ki++) ke[ki].onmouseenter = function () { var k = Core.KEEP_BY_ID[this.dataset.keep]; ui.desc = '<b>' + esc(k.name) + '</b> <span class="muted">유물</span><br>' + esc(k.desc); ui.hudDirty = true; }; }
  // 버튼: 두드려 보기·소모품(v2.1만) → 고르기 상태. 발파는 X 칸을 누르면 돼서 버튼이 없어요(R94)
  var md = ui.mode || {};
  var us = d && !d.probesMax && !CONFIG.features.probeBase ? '' :   // v22: 두드려 보기는 청진 망치가 있을 때만
    '<div class="uslot' + (modeOk('probe') ? '' : ' off') + (md.kind === 'probe' ? ' on' : '') + '" data-use="probe" data-tip="probe"><span>두드려 보기<br>' + (d ? d.probes + '/' + d.probesMax : '') + ' · −2</span></div>';
  for (var u = 0; u < CONFIG.shop.consSlots; u++) {
    var a = run.cons[u];
    us += a ? '<div class="uslot' + (md.kind === 'cons' && md.slot === u ? ' on' : '') + '" data-use="' + u + '" data-tool="' + a.id + '">' + iconHtml('icons.' + Core.TOOL_BY_ID[a.id].icon, 16) + '<span>' + Core.TOOL_BY_ID[a.id].short + '<br>×' + a.n + '</span></div>' : '<div class="uslot off"><span class="muted">빈 칸</span></div>';
  }
  if ($('useSlots')._h !== us) { $('useSlots').innerHTML = us; $('useSlots')._h = us; bindSlotEvents(); }
  // 버튼으로 쓸 것이 하나도 없으면 줄째 숨겨요(빈 칸만 늘어놓지 않아요)
  var anyUse = (d && (d.probesMax || CONFIG.features.probeBase)) || run.cons.some(function (a) { return a; });
  var useRow = CONFIG.shop.consSlots > 0 || CONFIG.features.probeBase;   // 이 줄이 생길 수 있는 규칙 묶음(v2.1)에서만 자리를 잡아요. v2.2에는 버튼으로 쓰는 것이 없어서 줄째 빼요
  $('useWrap').style.display = useRow || anyUse ? 'block' : 'none';
  $('useWrap').style.visibility = anyUse ? 'visible' : 'hidden';   // 줄 자리는 늘 남겨 둬서 아래 칸이 움직이지 않아요

  // 설명 칸
  if (ui.descCons) { ui.desc = Core.consumableCount(run, ui.descCons) ? consDesc(ui.descCons) : null; if (!ui.desc) ui.descCons = null; }   // 쓰고 나면 개수가 바로 바뀌어요
  var dh = ui.desc;
  if (!dh) {
    dh = '';
    if (run.gang) dh += '<b>오늘 갱 상태</b> ' + esc(run.gang.name) + ' · ' + esc(run.gang.desc) + '<br>';
    if (d && d.mutations.length) dh += d.mutations.map(function (m) { return '<span class="warnTxt">오늘 변덕: ' + esc(MUTATIONS[m].name) + '</span> · ' + esc(MUTATIONS[m].today); }).join('<br>') + '<br>';
  }
  $('descBody').innerHTML = dh;
  $('hint').innerHTML = hintH;
  // 올라가기 버튼
  $('bReturn').classList.toggle('hot', !!danger);
  $('bReturn').disabled = !inMine;
  var rl = $('bReturn').lastChild; if (rl._t !== 'r') { rl.innerHTML = '올라가기'; rl._t = 'r'; }
  board.style.cursor = ui.mode ? 'crosshair' : 'pointer';
  // 범례·주문·로그
  var lg = $('legend');
  if (ui.mode) lg.innerHTML = '<span class="acc" style="font-weight:700">' + esc(ui.mode.kind === 'probe' ? TEXT.ops.probe : ui.mode.kind === 'cuse' ? TEXT.cons.armed : ui.mode.kind === 'tuse' ? Core.TOOL_BY_ID[ui.mode.id].active.aim : TEXT.ops.powder) + '</span>';   // 고르기 상태 안내(화면 아래 한 줄)
  else if (ui.judge && d && run.phase === 'mine') lg.innerHTML = iconHtml('mine', 24) + ' <b class="' + (ui.judge.kind === 'known' ? 'warnTxt' : 'acc') + '">' + esc(ui.judge.text) + '</b>';
  else if (d && d.embersOn) lg.innerHTML = '<span class="warnTxt" style="font-weight:700">촛불이 꺼지고 불씨만 남았습니다. 지뢰를 터뜨리면 바로 쓰러집니다</span><span class="sep">|</span><span class="muted">' + TEXT.ember.bar + '</span>';
  else lg.innerHTML = '';   // R148: 숫자 뜻과 분필 조작은 강제 튜토리얼이 가르쳐서 이 줄은 뺐어요   // 첫 판에서 배웠으면 줄만 남겨요
  var o = run.order, ol = '';
  if (o) { var def = Core.ORDER_BY_ID[o.id]; ol = '주문: ' + esc(def.text) + ' (' + Math.min(o.prog, def.goal) + '/' + def.goal + ')' + (o.done ? ' <span class="acc">이뤘습니다</span>' : o.failed ? ' <span class="muted">못 이뤘습니다</span>' : ''); }
  $('orderLine').innerHTML = ol;
  $('orderLine').style.display = ol ? 'block' : 'none';
  var tall = !ol; if ($('log')._tall !== tall) { $('log')._tall = tall; $('log').classList.toggle('tall', tall); $('log')._k = null; }
  renderLog();
}
// 도구 그림 오른쪽 아래 숫자(쌓기·셈 도구). 도구 표의 badge(run)가 빈 값이면 안 붙여요
function toolBadge(t) { var b = Core.toolBadge(run, t.id); return b === '' || b == null ? '' : '<span class="cnt px">' + esc(String(b)) + '</span>'; }
// 도구 자리 바꾸기: 도구를 끌어 다른 칸(도구·소모품·빈 칸)에 놓아요. 본뜬 연장은 바로 오른쪽 도구를 베껴요
function bindReorder(nodes, done) {
  for (var i = 0; i < nodes.length; i++) {
    var el = nodes[i];
    if (el.getAttribute('draggable') === 'true') {
      el.ondragstart = function (e) { ui.dragFrom = +this.dataset.oi; this.classList.add('drag'); try { e.dataTransfer.setData('text/plain', String(ui.dragFrom)); e.dataTransfer.effectAllowed = 'move'; } catch (er) {} };
      el.ondragend = function () { this.classList.remove('drag'); ui.dragFrom = null; ui.hudDirty = true; };
    }
    el.ondragover = function (e) { if (ui.dragFrom != null) { e.preventDefault(); this.classList.add('dropOn'); } };
    el.ondragleave = function () { this.classList.remove('dropOn'); };
    el.ondrop = function (e) {
      e.preventDefault(); this.classList.remove('dropOn');
      var from = ui.dragFrom, to = +this.dataset.oi; ui.dragFrom = null;
      if (from == null || isNaN(to)) return;
      var id = run.owned[from];
      if (Core.moveTool(run, from, to).ok) { ui.slotPop[id] = performance.now(); ui.hudDirty = true; if (done) done(); }
    };
  }
}
function bindSlotEvents() {
  bindReorder($('ownSlots').querySelectorAll('[data-oi]'));
  var els = $('toolsBox').querySelectorAll('[data-tool]');
  for (var i = 0; i < els.length; i++) {
    els[i].onmouseenter = function () { var t = Core.TOOL_BY_ID[this.dataset.tool]; ui.desc = '<b>' + esc(t.name) + '</b>' + ' <span class="muted">' + axisName(t) + '</span>' + '<br>' + esc(t.desc) + mimicLine(t.id); ui.hudDirty = true; };
    els[i].onmouseleave = function () { ui.desc = null; ui.hudDirty = true; };
    if (els[i].classList.contains('act')) els[i].onclick = function () { toolClick(this.dataset.tool); };   // 누르는 도구(보물 저울, 수맥 추)
  }
  var cs = $('toolsBox').querySelectorAll('[data-cons]');
  for (i = 0; i < cs.length; i++) {
    cs[i].onmouseenter = function () { ui.descCons = this.dataset.cons; ui.desc = consDesc(ui.descCons); ui.hudDirty = true; };
    cs[i].onmouseleave = function () { ui.descCons = null; ui.desc = null; ui.hudDirty = true; };
    cs[i].onclick = function () { consClick(this.dataset.cons); };
  }
  var us = $('toolsBox').querySelectorAll('[data-use]');
  for (i = 0; i < us.length; i++) {
    us[i].onclick = function () { var u = this.dataset.use; if (u === 'probe') toggleMode(u); else toggleMode('cons', +u); };
    if (us[i].dataset.tip) { us[i].onmouseenter = function () { ui.desc = '<b>두드려 보기</b><br>고른 칸 하나가 지뢰인지 아닌지 알려 줍니다. 촛불이 2 듭니다'; ui.hudDirty = true; }; us[i].onmouseleave = function () { ui.desc = null; ui.hudDirty = true; }; }
  }
}
// 버튼 줄 아래 한 줄: 마우스를 올린 칸 설명(01 2.5)
function hintText() {
  ui.preCost = 0;
  var d = run.d; if (!d || run.phase !== 'mine') return '';
  if (ui.mode && ui.mode.kind === 'cuse') { var hc = ui.hover && Core.cellAt(d.floor, ui.hover.x, ui.hover.y); return esc(hc && hc.cover !== 'open' && hc.mark === 1 ? TEXT.cons.xHint : TEXT.cons.cancel); }
  if (ui.mode && ui.mode.kind === 'tuse') return '오른쪽 클릭이나 도구를 다시 누르면 그만둡니다';
  if (ui.mode) return '오른쪽 클릭이나 버튼을 다시 누르면 그만둡니다';
  var h = ui.hover;
  var X_VERB = { defuser: '해체합니다', blaster: '크게 터뜨립니다', carpenter: '버팀목을 댑니다', powderman: '화약을 캐냅니다' };
  var O_VERB = { gambler: '걸고 캡니다', jeweler: '살살 캡니다', veiner: '이어 캡니다', foreman: '일꾼에게 맡깁니다' };
  var oc = function (q) { return q.mark === 2 && !d.embersOn ? Core.oCost(run) : Core.hitCost(run); };   // 갱 반장 0, 세공사 +2
  var aimTxt = function (q) { ui.preCost = q.mark === 1 ? Core.igniteCost(run) : oc(q); return q.mark === 1 ? '한 번 더 누르면 ' + (X_VERB[Core.charOf(run).id] || '터뜨립니다') + ' · 촛불 −' + Core.igniteCost(run) : TEXT.ops.aimed.replace('{n}', oc(q)); };
  if (!h) { var ac0 = ui.aim && Core.cellAt(d.floor, ui.aim.x, ui.aim.y); return ac0 ? esc(aimTxt(ac0)) : ''; }
  var c = Core.cellAt(d.floor, h.x, h.y);
  if (c.cover !== 'open') {
    var ch = Core.charOf(run), isX = c.mark === 1, survey = c.mark === 2 && d.survey > 0;
    var verb = isX ? (X_VERB[ch.id] || '터뜨립니다') : survey ? '청진하고 캡니다' : (c.mark === 2 && O_VERB[ch.id]) || '캡니다';
    var cost = isX ? Core.igniteCost(run) : survey ? Core.hitCost(run) + CONFIG.probeCost : oc(c);
    if (!settings.aim) ui.preCost = cost;
    if (ui.aim && ui.aim.x === h.x && ui.aim.y === h.y) return esc(aimTxt(c));
    if (!settings.aim) return (Core.cheb(d.px, d.py, h.x, h.y) === 1 ? '누르면 ' : '누르면 걸어가서 ') + verb + ' · 촛불 −' + cost;
    return '누르면 옆으로 갑니다. 한 번 더 누르면 ' + verb;
  }
  if (h.x === d.px && h.y === d.py && Core.onStair(run)) return esc(TEXT.ops.stair);
  if (c.scaled && Core.numAt(d.floor, c) > 0) { var sS = Core.scaleSplit(d.floor, c); return '보물 저울: 지뢰 ' + sS.m + ' · 보물 ' + sS.t + (sS.k ? ' · 큰 덩이 ' + sS.k : ''); }
  var ci = Core.chordInfo(run, h.x, h.y);   // 주변 한꺼번에 열기
  if (ci && ci.ready && (!settings.aim || (h.x === d.px && h.y === d.py))) ui.preCost = Core.hitCost(run);
  if (ci && ci.ready) return h.x === d.px && h.y === d.py ? esc(TEXT.chord.hint.replace('{n}', Core.hitCost(run))) : !settings.aim ? '누르면 걸어가서 주변 칸을 한꺼번에 엽니다 · 촛불 −' + Core.hitCost(run) : '누르면 그 숫자로 걸어갑니다. 한 번 더 누르면 주변 칸을 한꺼번에 엽니다';
  var fs0 = d.floor.stair;
  if (fs0 && fs0.found && fs0.x === h.x && fs0.y === h.y && !settings.aim) return '누르면 걸어가서 내려갈 층을 고릅니다';
  if (h.x === d.px && h.y === d.py && ci && ci.marked > 0) return esc(TEXT.chord.need);
  return '누르면 그 칸으로 걸어갑니다';
}
function renderLog() {
  var el = $('log'), L = run.log.filter(function (m) { return m.id > ui.logFrom; }).slice(el._tall ? -3 : -2);
  var key = L.map(function (m) { return m.id; }).join(',');
  if (el._k === key) return; el._k = key;
  el.innerHTML = L.map(function (m, i) { return '<div style="color:' + (m.kind === 'note' ? '#d8cfa8' : i === L.length - 1 ? (m.kind === 'bad' ? '#ff9a4d' : '#f1ece2') : '#a59fb3') + '">' + esc(m.text) + '</div>'; }).join('');
}

// ---------- 오버레이 화면 ----------
var OV = $('ov'), LOOK = $('look');   // LOOK: 장면 위에 얹는 보기 창(달력·일시 정지·설정·도감) 층(reviews/21)
function stampIdx(day) { var P = Core.payments(run); for (var i = 0; i < P.length; i++) if (P[i].day === day) return i; return -1; }
function stampNm(day) { var i = stampIdx(day); return i >= 0 ? Core.stampNames(run)[i] : ''; }
var NUM_KO = ['', '한', '두', '세', '네', '다섯', '여섯'];
function gradeName(g) { return CONFIG.gradeNames[(g || 1) - 1] || CONFIG.gradeNames[0]; }
// 머리 줄 날짜: 15일 판은 "n일째 / 15", 끝없는 갱은 "n일째 · 끝없는 갱"
function dayHead() { return '<span class="px">' + run.day + '</span>일째 <span class="muted" style="font-weight:400">' + (run.endless ? '· ' + esc(TEXT.endless.tag) : '/ ' + CONFIG.days) + '</span>'; }
function dayLeft() { if (!run.endless) return ''; var g = Core.goalInfo(run); return g ? '도장까지 ' + g.daysLeft + '일' : ''; }
function seedLine() { return esc(TEXT.seed.label) + ' ' + Core.seedCode(run.seed) + ' · ' + CONFIG.genVersion + (run.seedSet ? ' · ' + esc(TEXT.seed.mark) : ''); }
function copySeed(btn) {   // 클립보드가 막혀 있으면 글자를 골라 둬요
  var code = Core.seedCode(run.seed), done = function () { if (btn) btn.textContent = TEXT.seed.copied; };
  try { if (navigator.clipboard && navigator.clipboard.writeText) { navigator.clipboard.writeText(code).then(done, function () {}); return; } } catch (e) {}
  done();
}
function bestKey() { return run.daily ? 'daily:' + run.daily : 'grade:' + (run.grade || 1); }
// 캐릭터 고르기(권리증 화면 오른쪽). 첫 판은 광부로만 해요
function skillRow(k, sk, extra) { return '<div class="skRow"><span class="mk ' + k + '">' + (k === 'x' ? 'X' : 'O') + '</span><b>' + esc(sk.name) + '</b>' + (extra ? ' <span class="muted">' + extra + '</span>' : '') + '</div>'; }
// ---------- 판 준비(reviews/18): 누구로(가장 크게) → 어느 광산(권리증) → 시드(접어 둠). 도감은 타이틀, 첫 판 안내는 설정에 ----------
function gradeMulOf(g) { return CONFIG.gradeMul[g - 1] || 1; }
function gradePays(g) { var gm = gradeMulOf(g); return CONFIG.payments.map(function (p) { return { day: p.day, amount: gm === 1 ? p.amount : Math.round(p.amount * gm / 10) * 10 }; }); }   // 규칙 모듈의 등급 납부액과 같은 셈
function gradeRulesLine(g) {
  var base = (CONFIG.rulePool || []).filter(function (r) { return r !== 'plain'; }), extra = (CONFIG.preset === 'v22' && CONFIG.gradeRules[g]) || [];
  return base.concat(extra).map(function (r) { return RULES[r].name.replace(' 광맥', ''); }).join(' · ');
}
function gradePenList(g) {   // 권리증의 불리한 조건 목록(R151): 등급마다 하나씩 쌓이고, 이 등급에서 새로 붙은 것을 표시해요
  var P = CONFIG.gradePenalty[g] || {}, prev = CONFIG.gradePenalty[g - 1] || {}, T = TEXT.gradePenText;
  var num = { candle: CONFIG.candleMax + (P.candle || 0), capMinus: P.capMinus, mines: P.mines, stair: P.stair, shopMinus: P.shopMinus, hp: -(P.hp || 0) };
  var items = CONFIG.gradePenOrder.filter(function (k) { return P[k]; }).map(function (k) {
    var nw = !prev[k];
    return '<div class="suPenI' + (nw ? ' nw' : '') + '">' + esc(T[k].replace('{n}', num[k])) + (nw ? ' <span class="nwTag">' + esc(T.added) + '</span>' : '') + '</div>';
  });
  return '<div class="suPen">' + (items.length ? items.join('') : '<div class="suPenI none">' + esc(T.none) + '</div>') + '</div>';
}
function gradePenLine(g) {   // 등급이 오를수록 붙는 불리함(R132)
  var P = (CONFIG.preset === 'v22' && CONFIG.gradePenalty && CONFIG.gradePenalty[g]) || {}, out = [];
  if (P.candle) out.push('하루 촛불 ' + (CONFIG.candleMax + P.candle));
  if (P.capMinus) out.push('콤보가 ' + P.capMinus + '개 단계 덜 오릅니다');
  return out.join(' · ');
}
function setupGradeShown() { return run.daily ? 1 : ui.peekGrade || run.grade || 1; }
function setupOpen() { return run.daily ? 1 : gradeOpenOf(run.char); }
function setupCan() { return !ui.peekChar && setupGradeShown() <= setupOpen(); }
function setupGrade(dir) {
  var g = setupGradeShown() + dir; if (g < 1 || g > CONFIG.gradeNames.length) return;
  if (g > setupOpen()) { ui.peekGrade = g; renderOverlay(); return; }   // 잠긴 광산은 보기만
  settings.grade = g; saveSettings(); startNewRun(false, { grade: g, seed: run.seedSet ? run.seed : undefined });
}
function setupHtml() {
  var daily = !!run.daily, cur = Core.charOf(run), peek = ui.peekChar, g = setupGradeShown(), gLock = g > setupOpen();
  var names = Core.stampNames(run), best = (settings.bestBy || {})[daily ? bestKey() : 'grade:' + g] || 0, nOpen = openChars().length;
  var h = '<div class="dim" style="background:#14121a"></div><div class="setup"><div class="suTop"><button id="suBack">타이틀로</button></div>';
  // 왼쪽: 사람
  h += '<div class="suLeft"><div class="suH"><span>누구로 캘지 고르십시오</span><span class="note">고를 수 있는 사람 ' + nOpen + ' / ' + CHARACTERS.length + '</span></div><div class="suHero">';
  if (peek) h += '<div class="suPort locked">' + iconHtml('minerBy.' + peek, 168) + '</div><div class="suInfo"><div class="suName">???</div><div class="suLine">' + esc(TEXT.charLock[peek] || '') + '</div></div>';
  else h += '<div class="suPort">' + iconHtml('minerBy.' + cur.id, 168) + '</div><div class="suInfo"><div class="suName">' + esc(cur.name) + '</div><div class="suLine">' + esc(cur.line) + '</div>' +
    (clearedOf(cur.id) ? '<div class="note" style="margin-bottom:6px">완납한 가장 높은 광산 ' + gradeName(clearedOf(cur.id)) + '</div>' : '') +
    '<div class="suSkill x">' + skillRow('x', cur.x) + '<div class="skDesc">' + esc(cur.x.desc) + '</div></div><div class="suSkill o">' + skillRow('o', cur.o) + '<div class="skDesc">' + esc(cur.o.desc) + '</div></div>' +
    (cur.perk ? '<div class="acc" style="margin-top:8px">' + esc(cur.perk) + '</div>' : '') + (cur.weak ? '<div class="warnTxt" style="margin-top:4px">약점: ' + esc(cur.weak) + '</div>' : '') + '</div>';
  h += '</div><div class="suStrip">';
  CHARACTERS.forEach(function (c) { var lk = !charOpen(c.id), sel = peek ? c.id === peek : c.id === cur.id; var cl = lk ? 0 : clearedOf(c.id); h += '<div class="suChip' + (lk ? ' locked' : '') + (sel ? ' sel' : '') + '" data-char="' + c.id + '"' + (cl ? ' title="' + gradeName(cl) + ' 완납"' : '') + '>' + (cl ? '<span class="gr">' + cl + '호</span>' : '') + '<div class="sp">' + iconHtml('minerBy.' + c.id, 72) + '</div><div class="nm">' + (lk ? '???' : esc(c.name)) + '</div></div>'; });
  h += '</div></div>';
  // 오른쪽: 광산(권리증)
  h += '<div class="suRight"><div class="suH">어느 광산을 사시겠습니까?</div><div class="deedCard suDeed' + (gLock ? ' locked' : '') + '"><div class="suGrade">' +
    (daily ? '' : '<button class="suArrow" id="suPrev"' + (g <= 1 ? ' disabled' : '') + '>◀</button>') + '<div class="ttl">' + (daily ? esc(TEXT.daily) + ' · ' + run.daily : gradeName(g) + ' 권리증') + '</div>' +
    (daily ? '' : '<button class="suArrow" id="suNext"' + (g >= CONFIG.gradeNames.length ? ' disabled' : '') + '>▶</button>') + '</div>';
  h += (gLock ? '<div class="suLock">' + esc(withRo(cur.name)) + ' ' + gradeName(g - 1) + '을 완납하면 열립니다</div>' : '') + (CONFIG.preset === 'v22' ? gradePenList(g) : gLock ? '' : '<div class="suMeta">광맥 ' + esc(gradeRulesLine(g)) + (gradeMulOf(g) !== 1 ? ' · 도장 값 ×' + gradeMulOf(g) : '') + '</div>');   // v2.2는 광맥이 등급과 상관없이 모두라 불리한 조건만 보여요(R151)
  gradePays(g).forEach(function (p, i) { h += '<div class="suPay"><span>' + names[i] + '</span><span class="px">' + fmt(p.amount) + '</span><span class="d">' + p.day + '일째</span></div>'; });
  h += '</div>';
  {   // 오늘의 광산은 뺐어요(R158). 같은 판을 겨루려면 시드를 나눠요
    h += '<div class="suBelow"><div class="note" style="min-height:18px">' + (best && !gLock ? '이 광산 최고 점수 ' + fmt(best) : '') + '</div>';   // 자리는 늘 남겨요. 권리증 높이가 등급마다 달라도 이 줄은 제자리
    h += ui.seedOpen || run.seedSet
      ? '<div class="suSeed"><span class="note">' + esc(TEXT.seed.label) + '</span><input id="seedIn" spellcheck="false" autocomplete="off" placeholder="' + esc(TEXT.seed.hint) + '" style="width:130px" value="' + (run.seedSet ? Core.seedCode(run.seed) : '') + '"><button id="oSeed">' + esc(TEXT.seed.apply) + '</button></div>'
      : '<div class="suSeed"><button class="link" id="suSeedOpen">시드 넣기</button></div>';   // 지금 시드는 판 중에 설정에서 봐요
    h += '</div>';
  }
  h += '</div><div class="suGo"><button class="primary" id="oGoDeed"' + (setupCan() ? '' : ' disabled') + '>' + (setupCan() ? '계약하기' : '아직 잠겨 있습니다') + '</button></div></div>';
  return h;
}
function deedHtml(stampsShown, anim, focusFirst) {   // focusFirst: 첫 판은 첫 도장만 또렷하게
  var P = Core.payments(run);
  var h = '<div class="deedCard worn"><i class="dEar" style="background-image:url(' + sprUrl('dogEar', SPR.dogEar) + ')"></i><i class="dStain" style="background-image:url(' + sprUrl('deedStain', SPR.deedStain) + ')"></i><div class="ttl">' + gradeName(run.grade) + ' 권리증 (가)' + (run.daily ? ' · ' + TEXT.daily + ' ' + run.daily : '') + '</div><div style="font-size:14px;margin-bottom:6px">광산 값은 ' + NUM_KO[P.length] + ' 번에 나눠 냅니다. 낼 때마다 도장을 하나 찍습니다.</div>';
  P.forEach(function (p, i) {
    var stamped = i < stampsShown, fall = anim && i === stampsShown - 1;
    h += '<div class="stampRow"' + (focusFirst && i > 0 ? ' style="opacity:0.3"' : '') + '><div class="stampSlot">' + (stamped ? '<div class="stamp' + (fall ? ' fall' : '') + '" style="' + (fall ? 'opacity:0;animation-delay:1400ms' : '') + '">도장</div>' : '') + '</div><b style="width:110px">' + Core.stampNames(run)[i] + '</b>' + iconHtml('coins', 16) + '<span class="px" style="font-size:15px;width:80px;text-align:right">' + fmt(p.amount) + '</span><span style="margin-left:14px">· ' + p.day + '일째</span>' + iconHtml('', 0) + '</div>';
  });
  return h + '</div>';
}
// ---------- 기록 장치(재미 보고서 1주차) ----------
// 하루가 끝날 때 한 줄씩 브라우저에 쌓아요: 걸린 시간, 클릭 수, 결과를 모르고 고른 수, 하루가 끝난 이유. 설정에서 내려받아요
var PLAYLOG_KEY = 'ocd2_playlog', PLAYLOG_MAX = 600;
function playlogLoad() { try { return JSON.parse(localStorage.getItem(PLAYLOG_KEY) || '[]') || []; } catch (e) { return []; } }
function playlogSave(list) { try { localStorage.setItem(PLAYLOG_KEY, JSON.stringify(list.slice(-PLAYLOG_MAX))); } catch (e) {} }
function uncertainOf(r) { return r ? r.bet + r.unknown + r.blastBet : 0; }
function recordDay() {
  if (!ui.dayT0 || ui.dayRecorded || !run.history.length) return;
  ui.dayRecorded = true;
  var h = run.history[run.history.length - 1];
  var list = playlogLoad();
  list.push({ at: new Date().toISOString(), seed: run.seed, tutorial: !!run.tutorial, day: h.day, ms: Date.now() - ui.dayT0, clicks: ui.dayClicks || 0,
              char: run.char, reason: h.reason, income: h.income, depth: h.depth, candleLeft: h.candleLeft, hpLeft: run.d ? run.d.hp : null, stamps: run.stamps,
              uncertain: uncertainOf(h.rec), rec: h.rec });
  playlogSave(list);
}
function playlogSummary() {
  var L = playlogLoad(); if (!L.length) return '아직 기록한 날이 없습니다';
  var ms = L.map(function (x) { return x.ms; }).sort(function (a, b) { return a - b; }), med = ms[ms.length >> 1];
  var mins = L.reduce(function (a, x) { return a + x.ms; }, 0) / 60000, unc = L.reduce(function (a, x) { return a + (x.uncertain || 0); }, 0);
  return '기록한 날 ' + L.length + '일 · 하루에 보통 ' + Math.floor(med / 60000) + '분 ' + Math.round(med / 1000) % 60 + '초 · 운에 맡긴 수 1분에 ' + (mins ? (unc / mins).toFixed(1) : '0') + '번';
}
function playlogDownload() {
  try {
    var blob = new Blob([JSON.stringify(playlogLoad(), null, 1)], { type: 'application/json' });
    var a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = 'one-candle-deep-playlog.json';
    document.body.appendChild(a); a.click(); setTimeout(function () { URL.revokeObjectURL(a.href); a.remove(); }, 500);
  } catch (e) {}
}
// 달력·일시 정지(설정·도감)를 열 수 있는 화면: 판과, 판 안의 장면(정산, 도장 찍는 날, 도장 선물, 상점)(reviews/21)
function lookable() {
  if (!run || ui.title || ui.opening != null || run.boxOffer) return false;
  var p = run.phase;
  return p === 'mine' ? (!ui.sub || ui.sub === 'cal' || ui.sub === 'pause') : p === 'shop' || p === 'gift' || p === 'settle' || p === 'payment' || (p === 'room' && run.room && run.room.kind === 'merchant');
}
function lookHtml() { return ui.sub === 'back' ? backRoomHtml() : ui.sub === 'cal' ? calHtml() : ui.sub === 'pause' ? pauseHtml() : ui.sub === 'codex' ? codexHtml() : ui.sub === 'guide' ? guideHtml() : ui.sub === 'settings' ? settingsHtml() : ''; }
function pageHtml(p) { return p === 'gift' ? giftHtml() : p === 'room' ? shopHtml(true) : p === 'settle' ? settleHtml() : p === 'payment' ? paymentHtml() : run.deedLater && !run.deedHanded ? deedLateHtml() : shopHtml(false); }
function renderOverlay() {
  var wasLook = LOOK.className === 'show';
  LOOK.innerHTML = ''; LOOK.className = '';
  $('stage').classList.remove('barUp', 'page');
  if (ui.opening != null) { OV.innerHTML = openingHtml(); OV.className = 'show'; clearBubbles(); bindOverlay(); drawOpening(); return; }
  if (ui.title) { OV.innerHTML = titleHtml() + (ui.sub === 'codex' ? codexHtml() : ui.sub === 'settings' ? settingsHtml() : ui.sub === 'guide' ? guideHtml() : ''); OV.className = 'show'; bindOverlay(); return; }
  if (run && run.practice) { OV.innerHTML = '<div class="dim" style="background:#0b0a10"></div>'; OV.className = 'show'; OV._key = ''; LOOK.innerHTML = backRoomHtml(); LOOK.className = 'show'; bindOverlay(); return; }   // 임시 연습 판: 상점 없이 어두운 바탕 위에 평상 창만(저장하지 않음)
  if (run.phase === 'settle') recordDay();
  var p = run.phase, h = '';
  if (p === 'shop' && !ui.sub && Core.backInfo(run).live) ui.sub = 'back';   // 평상 판이 진행 중인 채로 이어하면 그 판으로(R169)
  if (ui.sub === 'back' && !(p === 'shop' && Core.backInfo(run).open)) ui.sub = null;
  if (p !== 'mine' && lookable()) {   // 판 안의 장면: 날짜 줄은 같은 자리, 보기 창은 따로 얹어요
    var lk = lookHtml(), key = p + ':' + run.day + ':' + run.stamps;
    // 창만 열고 닫을 때는 아래 장면을 다시 그리지 않아요(정산 숫자 세기, 도장 연출이 처음부터 다시 돌지 않게)
    if (!((lk || wasLook) && OV._key === key && OV.className === 'show')) { OV.innerHTML = pageHtml(p); OV.className = 'show'; OV._key = key; clearBubbles(); }
    $('stage').classList.add('page');
    if (lk) { LOOK.innerHTML = lk; LOOK.className = 'show'; } else $('stage').classList.add('barUp');
    bindOverlay(); saveRun(); return;
  }
  OV._key = '';
  if (run.boxOffer) h = boxHtml();   // 옛 연장함 고르기가 먼저예요(하루가 같은 순간에 끝나도)
  else if (ui.sub === 'codex') h = codexHtml();
  else if (ui.sub === 'guide') h = guideHtml();
  else if (ui.sub === 'settings') h = settingsHtml();
  else if (p === 'deed') h = setupHtml();
  else if (p === 'gift') h = giftHtml();
  else if (p === 'board') h = boardHtml();
  else if (p === 'mine' && ui.sub === 'fork') h = forkHtml();
  else if (p === 'room') h = run.room.kind === 'spring' ? springHtml() : shopHtml(true);
  else if (p === 'settle') h = settleHtml();
  else if (p === 'payment') h = paymentHtml();
  else if (p === 'shop') h = run.deedLater && !run.deedHanded ? deedLateHtml() : shopHtml(false);
  else if (p === 'final') h = finalHtml();
  else if (ui.sub === 'pause') h = pauseHtml();
  else if (ui.sub === 'bag') h = bagHtml();
  else if (ui.sub === 'cal') h = calHtml();
  OV.innerHTML = h;
  OV.className = h ? 'show' : '';
  if (h && p !== 'mine') clearBubbles();
  bindOverlay();
  saveRun();
}
function boardHtml() {
  var np = Core.nextPayment(run), pay = Core.paymentFor(run.day), G = Core.goalInfo(run);
  var futMut = np ? (run.mutationPlan[np.day] || []) : [];
  var sparse = !run.gang && !run.orders.length && !(run.mutationPlan[run.day] || []).length;   // 갱 상태·주문·변덕이 없으면 쪽지 하나뿐이라 좁게
  var h = '<div class="dim" style="background:#14121a"></div><div class="dlg" style="width:' + (sparse ? 480 : 1040) + 'px;background:#2a2018;border:3px solid #5a3d28;padding:16px 20px">';
  var colW = sparse ? '' : 'width:360px;';
  h += '<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:12px"><h2 style="margin:0">' + run.day + '일째 아침 · 갱 입구 게시판</h2><span class="muted">' + (CONFIG.days - run.day + 1) + '일 남았습니다</span></div>';
  h += '<div style="display:flex;gap:16px' + (sparse ? ';flex-direction:column' : '') + '">';   // 쪽지가 하나뿐이면 권리증 아래로 한 줄로 쌓아요
  // 왼쪽: 권리증 칸
  h += '<div class="panel" style="' + colW + 'padding:12px 14px;' + (pay ? 'border-color:#c4432b' : '') + '">';
  h += '<div class="lbl" style="font-size:14px;color:' + (pay ? '#e5484d' : '#a59fb3') + '">' + (pay ? '오늘 도장 찍는 날 · ' + stampNm(run.day) : '권리증') + '</div>';
  h = h.replace(/<div class="lbl" style="font-size:14px;color:([^"]*)">([^<]*)<\/div>$/, '<div class="lbl" style="font-size:14px;color:$1" data-term="도장">$2</div>');
  var stamps = ''; for (var i = 0; i < Core.payments(run).length; i++) stamps += '<div class="stampSlot" style="width:34px;height:34px;border-color:#5d5868">' + (i < run.stamps ? '<div class="stamp" style="width:32px;height:32px;font-size:11px">도장</div>' : '') + '</div>';
  h += '<div style="display:flex;gap:8px;margin:8px 0">' + stamps + '</div>';
  if (G) {
    h += '<div style="font-size:17px;font-weight:700">' + stampNm(G.day) + ' ' + fmt(G.amount) + ' · ' + G.day + '일째 <span class="muted" style="font-size:14px">(' + (G.daysLeft === 0 ? '오늘 밤' : G.daysLeft + '일 뒤') + ')</span></div>';
    h += '<div style="margin:6px 0">' + iconHtml('coins', 16) + ' 금고 <b>' + fmt(run.cash) + '</b></div>';
    h += '<div>' + (G.left > 0 ? '다음 도장까지 <b class="acc">' + fmt(G.left) + '</b>' : '<span class="acc">도장 값이 찼습니다</span>') + '</div>';
    h += '<div id="payBar" style="position:relative;height:10px;background:#1d1a24;border:1px solid #34303f;margin-top:6px"><i style="position:absolute;left:0;top:0;bottom:0;width:' + Math.min(100, run.cash / G.amount * 100) + '%;background:#b87333"></i></div>';
  }
  // 시세(01 5.4, 02 6.1 게시판 시세 표기)
  h += '<div style="margin-top:10px;font-size:14px;line-height:21px" data-term="시세">' + esc(Core.rateText(run)) + '</div>';
  if (futMut.length) h += '<div style="margin-top:12px;font-size:14px">' + np.day + '일째 광산 변덕:<br>' + futMut.map(function (m) { return iconHtml('muts.' + m, 16) + ' ' + MUTATIONS[m].name; }).join('<br>') + '</div>';
  h += '</div>';
  // 오른쪽
  h += '<div style="flex:1;display:flex;flex-direction:column;gap:10px">';
  var dm = run.mutationPlan[run.day] || [];
  if (dm.length) h += dm.map(function (m) { return '<div class="panel" style="padding:6px 12px;border-color:#c4432b;font-size:15px"><span class="warnTxt" style="font-weight:700">오늘 변덕: ' + MUTATIONS[m].name + '</span> · ' + esc(MUTATIONS[m].today) + '</div>'; }).join('');
  if (pay && CONFIG.chunks[run.day]) { var ch = CONFIG.chunks[run.day]; h += '<div class="panel" style="padding:6px 12px;border-color:#a8781c;font-size:15px">' + iconHtml('chunk', 24) + ' ' + esc((ch.w * ch.h === 4 ? TEXT.chunk.morning4 : TEXT.chunk.morning6).replace('{n}', ch.depth)) + '</div>'; }
  var gg = run.gang;
  h += '<div style="display:flex;gap:10px">';
  if (gg) h += '<div class="paper" style="cursor:default;flex:1.4"><span class="pinI">' + iconHtml('pin', 16) + '</span><div style="font-size:12px;color:#5a3d28;font-weight:700">오늘 갱 상태' + (gg.good ? ' · 좋은 날' : '') + '</div><div style="font-size:18px;font-weight:700">' + esc(gg.name) + '</div><div style="font-size:15px">' + esc(gg.desc) + '</div></div>';
  var fr = run.firstRule || 'plain', fd = Core.gang(run, 'toss') ? 2 : 1;
  h += '<div class="paper" style="cursor:default;flex:1"><span class="pinI">' + iconHtml('pin', 16) + '</span><div style="font-size:12px;color:#5a3d28;font-weight:700">오늘 첫 층 · 지하 ' + fd + '층</div><div style="font-size:17px;font-weight:700;display:flex;align-items:center;gap:6px">' + iconHtml('rules.' + fr, 16) + esc(RULES[fr].name) + '</div><div style="font-size:14px">' + esc(RULES[fr].sign) + '</div></div>';
  h += '</div>';
  if (run.orders.length) h += '<div class="lbl" style="font-size:14px">주문 하나 고르기 <span class="muted" style="font-weight:400">상인 심 씨: "' + esc(TEXT.boardTalk) + '"</span></div>';
  h += '<div style="display:flex;gap:14px">';
  run.orders.forEach(function (o, k) {
    var R = o.reward, rt = R.pocket ? '주머니 +' + fmt(Core.orderPocket(run, R.pocket)) : R.candle ? '촛불 +' + R.candle : Core.TOOL_BY_ID[R.cons].name + ' ' + R.n + '개';
    var room = R.cons ? consRoom(R.cons) : 99, lack = R.cons && room < R.n ? ' <span class="badge">받을 칸이 ' + (R.n - room) + '개 모자랍니다</span>' : '';
    h += '<div class="paper' + (ui.sel === k ? ' sel' : '') + '" data-order="' + k + '" style="flex:1"><span class="pinI">' + iconHtml('pin', 16) + '</span><div style="font-size:12px;color:#5a3d28;font-weight:700"> 주문서</div><div style="font-size:16px;font-weight:700;margin:4px 0">' + esc(o.text) + '</div><div style="font-size:15px">→ <b>' + rt + '</b>' + lack + '</div></div>';
  });
  h += '</div></div></div>';
  h += '<div style="display:flex;justify-content:space-between;align-items:center;margin-top:14px"><span class="note">' + (run.orders.length ? '주문서를 눌러 고릅니다' : '') + '</span><button class="primary" id="oGoBoard">' + (run.orders.length ? '이 주문으로 내려가기' : '내려가기') + '</button></div></div>';
  return h;
}
function rateLine(run) {   // 02 6.1 게시판 시세 표기: "도장 1개: 캔 값 ×1.5 · 금 알갱이 30 …"
  var st = Math.min(run.stamps, CONFIG.stages.length - 1), vm = CONFIG.stages[st].valueMul, nvm = st + 1 < CONFIG.stages.length ? CONFIG.stages[st + 1].valueMul : '';
  return esc(TEXT.rate[Math.min(st, 2)].replace('{mul}', vm).replace('{g}', Math.floor(CONFIG.treasureValue[1] * vm)).replace('{b}', Math.floor(CONFIG.treasureValue[2] * vm)).replace('{r}', Math.floor(CONFIG.treasureValue[3] * vm)).replace('{next}', nvm));
}
function consRoom(id) {   // 소모품을 더 받을 수 있는 개수
  var n = 0; run.cons.forEach(function (a) { if (a.id === id) n += CONFIG.shop.stack - a.n; });
  return n + (CONFIG.shop.consSlots - run.cons.length) * CONFIG.shop.stack;
}
function forkHtml() {   // 고를 때 다른 것만 보여요. 지금 콤보·체력·주머니는 오른쪽에 늘 있고, 보물 등급 비율은 두 장이 같아서 뺐어요
  var d = run.d, f = d.floor, opts = f.forkOptions, cost = Core.descendCost(run, f.depth + 1);
  var h = '<div class="dim" style="background:rgba(11,10,16,0.6)"></div><div class="dlg" style="width:760px"><h2>지하 ' + (f.depth + 1) + '층으로 내려갑니다</h2>';
  h += '<div style="font-size:16px;margin-bottom:14px">촛불 <b class="acc">−' + cost + '</b> <span class="muted">(' + d.candle + ' → ' + Math.max(0, d.candle - cost) + ')</span>' + (d.candle < cost ? ' <span class="badge">촛불이 모자랍니다</span>' : '') + '</div>';
  h += '<div style="display:flex;gap:14px;align-items:stretch">';
  opts.forEach(function (o, i) {
    h += '<div class="fork panel' + (ui.sel === i ? ' sel' : '') + '" data-fork="' + i + '">';
    if (o.kind === 'floor') {
      var R = RULES[o.rule], fresh = !(settings.rulesSeen || {})[o.rule];   // 이 브라우저에서 처음 보는 광맥에만 풀이 한 줄(표시는 따로 달지 않아요)
      h += iconHtml('rules.' + o.rule, 48) + '<div class="nm">' + R.name + '</div><div class="tx">' + esc(R.sign) + '</div>' + veinDiagram(o.rule) + '<div class="hp2">' + (fresh ? esc(R.help) : '') + '</div>';   // 처음 보는 광맥만 풀이를 붙여요(자리는 늘 같아요)
      if (o.est) h += '<div class="tx forkNum">' + (CONFIG.countsShown ? '보물 ' + o.est.t + ' · 지뢰 ' + o.est.m : '보물 ' + o.est.t + '쯤 · 지뢰 ' + o.est.m + '쯤') + (o.est.tierUp ? ' · 보물 등급 +1' : '') + (o.est.v ? ' · 다 캐면 약 <b class="acc">' + o.est.v + '</b>' : '') + '</div>';
      h += '<div class="forkExtra">' + (o.bonus ? '<div class="acc" style="font-weight:700">' + esc(bonusText(o.bonus)) + '</div>' : '') + (o.chunk ? '<span class="badge gold">큰 덩이 ' + d.chunkSpec.w + '×' + d.chunkSpec.h + '</span>' : '') + '</div>';
    } else if (o.kind === 'spring') {
      h += iconHtml('icons.spring', 48) + '<div class="nm">샘</div><div class="tx">체력 +1이나 촛불 +' + CONFIG.spring.candle + ' 중 하나를 고릅니다</div><div class="hp2">그다음 지하 ' + o.depth + '층(맨땅)</div>';
    } else {
      h += iconHtml('icons.merchant', 48) + '<div class="nm">상인 방</div><div class="tx">도구 3개와 한 번 쓰는 물건 1개를 금고 돈으로 삽니다</div><div class="hp2">그다음 지하 ' + o.depth + '층(맨땅)</div>';
    }
    h += '</div>';
  });
  var fc = run.coachStep === 'fork';   // 첫 판 강제 튜토리얼: 내려가기를 막고 더 파기를 누르게 해요(R143)
  h += '</div>';   // 카드 줄 끝
  if (fc) h += '<div id="forkCoach" class="forkCoach"><b>' + esc(TEXT.coach.who) + '</b>' + esc(TEXT.coach.fork) + '</div>';
  h += '<div style="display:flex;justify-content:flex-end;gap:8px;margin-top:14px"><button id="oStay"' + (fc ? ' class="coachOn"' : '') + '>더 파기</button><button class="primary" id="oGo"' + (fc ? ' style="opacity:0.35"' : '') + '>내려가기</button></div></div>';
  return h;
}
function bonusText(b) {
  var B = CONFIG.forkBonus;
  return { value: '덤: 이 층 보물 값 ×' + B.valueMul, candle: '덤: 도착하면 촛불 +' + B.candle, streak: '덤: 콤보가 한 단계 오른 채로 시작합니다',
           more: '덤: 더 묻힌 층 · 지뢰 +' + B.moreMines + ', 보물 +' + B.moreTreasures, merchant: '덤: 가는 길에 상인 방', spring: '덤: 가는 길에 샘' }[b] || '';
}
function springHtml() {
  var d = run.d, full = d.hp >= d.hpMax;
  return '<div class="dim"></div><div class="dlg" style="width:560px"><h2>샘</h2><div class="sub">물소리가 납니다. 하나만 고르십시오. 나가면 지하 ' + run.room.next + '층(' + RULES[run.room.rule || 'plain'].name + ').</div>' +
    '<div style="display:flex;gap:12px;margin-top:14px"><button class="primary" id="oHp" style="flex:1;padding:12px" ' + (full ? 'disabled' : '') + '> 체력 +1 ' + (full ? '(가득)' : '(지금 ' + d.hp + '/' + d.hpMax + ')') + '</button>' +
    '<button class="primary" id="oCd" style="flex:1;padding:12px"> 촛불 +' + CONFIG.spring.candle + ' (지금 ' + d.candle + ')</button></div></div>';
}
function settleHtml() {
  var S = run.settle;
  var title = S.reason === 'collapse' ? '쓰러졌습니다 · 구조꾼 곽 씨가 업고 나왔습니다' : S.reason === 'return' ? '일찍 올라왔습니다' + (run.d.candle > 0 ? ' · 버린 촛불 ' + run.d.candle : '') : CONFIG.features.embers ? '불씨까지 다 쓰고 올라왔습니다' : '촛불을 다 쓰고 올라왔습니다';
  var h = '<div class="dim"></div><div class="dlg" id="settleDlg" style="width:640px"><h2>' + S.day + '일째 끝 <span class="h2sub">· ' + title + '</span></h2>';   // 제목은 하루가 끝났다는 것, 까닭은 한 단 낮게
  if (S.quote) h += '<div class="quote fadein">구조꾼 곽 씨: "' + esc(S.quote) + '"</div>';
  h += '<h3>층별 수입</h3>';
  var delay = 250;
  S.floors.forEach(function (fl, i) {
    if (i >= 6) return;
    h += '<div class="row fadein" style="animation-delay:' + delay + 'ms"><span>지하 ' + fl.depth + '층 (' + RULES[fl.rule].name + ')'+'</span><span>' + fmt(fl.value) + '</span></div>'; delay += 120;
  });
  if (S.lines.gravel) { h += '<div class="row fadein muted" style="animation-delay:' + delay + 'ms;font-size:14px"><span>그중 자갈' + (CONFIG.features.gravel === 'chain' ? '(큰 와르르)' : '') + '</span><span>' + fmt(S.lines.gravel) + '</span></div>'; delay += 120; }
  if (S.lines.sold) { h += '<div class="row fadein muted" style="animation-delay:' + delay + 'ms;font-size:14px"><span>그중 곽 씨에게 판 도구</span><span>' + fmt(S.lines.sold) + '</span></div>'; delay += 120; }
  if (S.lines.fee) { h += '<div class="row fadein muted" style="animation-delay:' + delay + 'ms;font-size:14px"><span>그중 일꾼 일당</span><span>−' + fmt(S.lines.fee) + '</span></div>'; delay += 120; }
  if (S.lines.kwak) { h += '<div class="row fadein muted" style="animation-delay:' + delay + 'ms;font-size:14px"><span>' + esc(TEXT.vaultTools.kwakLine) + '</span><span>' + fmt(S.lines.kwak) + '</span></div>'; delay += 120; }
  if (S.lines.tooth) { h += '<div class="row fadein muted" style="animation-delay:' + delay + 'ms;font-size:14px"><span>' + esc(TEXT.vaultTools.toothLine) + '</span><span>−' + fmt(S.lines.tooth) + '</span></div>'; delay += 120; }
  if (S.lines.drip) { h += '<div class="row fadein" style="animation-delay:' + delay + 'ms"><span>촛농 받이(남은 촛불)</span><span>' + fmt(S.lines.drip) + '</span></div>'; delay += 120; }
  (S.vault || []).forEach(function (q) { h += '<div class="row fadein" style="animation-delay:' + delay + 'ms"><span>' + esc(q.label) + ' · ' + esc(TEXT.vaultTools.vaultNote) + '</span><span>' + fmt(q.n) + '</span></div>'; delay += 120; });   // 금고로 바로 들어간 돈(광차, 깊은 주머니, 이자 장부)
  if (S.lines.order) { h += '<div class="row fadein" style="animation-delay:' + delay + 'ms"><span>주문 보수</span><span>' + fmt(S.lines.order) + '</span></div>'; delay += 120; }
  ui.settleT0 = performance.now(); ui.settleDur = delay + 1100;
  h += '<div style="display:flex;align-items:center;gap:14px;margin:14px 0;font-size:17px">' + iconHtml('pouch', 32) + '<span>오늘 주머니 <b class="px" id="sPocket" style="font-size:16px">' + fmt(S.gross) + '</b></span>' +
       (S.lost ? '<span class="note" id="sLost" style="visibility:hidden">(절반은 곽 씨 수고비 -' + fmt(S.lost) + ')</span>' : '') +
       '<span style="color:#a59fb3">────▶</span>' + iconHtml('coins', 32) + '<span>금고 ' + fmt(S.before) + ' → <b class="px acc" id="sVault" style="font-size:24px">' + fmt(S.before) + '</b></span></div>';
  if (S.line) h += '<div class="quote fadein" style="animation-delay:' + (delay + 800) + 'ms">중개인 구 실장: "' + esc(S.line) + '"</div>';
  var o = run.order;
  if (o) { var def = Core.ORDER_BY_ID[o.id]; h += '<div class="fadein note" style="animation-delay:' + (delay + 900) + 'ms;font-size:14px">주문 ' + esc(def.text) + ': ' + (o.done ? '<span class="acc">이뤘습니다</span>' : Math.min(o.prog, def.goal) + '/' + def.goal + ' · 못 이뤘습니다') + '</div>'; }
  var np = Core.nextPayment(run);
  if (np && np.day <= run.day && !(S.line && /도장/.test(S.line))) h += '<div class="fadein" style="animation-delay:' + (delay + 900) + 'ms;margin-top:8px;font-size:15px">' + goalLine(run) + '</div>';
  if (np && np.day > run.day) h += stampProgress(np, delay + 950);   // 구 실장 말에 이미 있으면 되풀이하지 않아요
  h += '<div class="fadein" style="animation-delay:' + (delay + 1000) + 'ms;margin-top:14px;text-align:right"><button class="primary" id="oNext">' + (S.payDay ? '도장 찍으러 가기' : '상점으로') + '</button></div></div>';
  return h;
}
// 다음 도장까지 얼마나 모았는지: 도장 모양 칸이 금고만큼 차요(reviews/16)
// 판 끝 '이번 계약에서 열린 것': 도감에 새로 열린 도구·유물, 새로 열린 사람, 다음에 열릴 사람 하나(reviews/16)
function unlockBlock() {
  var items = (run.newSeen || []).filter(function (id, i, a) { return a.indexOf(id) === i; }).map(function (id) { var t = Core.TOOL_BY_ID[id] || Core.KEEP_BY_ID[id]; return t ? iconHtml('icons.' + t.icon, 16) + ' ' + esc(t.name) : ''; }).filter(Boolean);
  (run.newChars || []).forEach(function (id) { var c = Core.CHAR_BY_ID[id]; items.push(iconHtml('minerBy.' + id, 24) + ' <b class="acc">' + esc(TEXT.firstRun.newChar) + '</b> ' + esc(c.name)); });
  if (run.newStage) { var nT = 0; for (var k = run.newStage.from + 1; k <= run.newStage.to; k++) nT += Core.stageCount(k); items.unshift(iconHtml('icons.box', 16) + ' <b class="acc">' + esc(TEXT.firstRun.newTools) + '</b> ' + esc(TEXT.firstRun.newToolsLine.replace('{n}', nT))); }
  var next = CHARACTERS.filter(function (c) { return !charOpen(c.id); })[0];
  return '<div class="panel" style="padding:8px 12px;margin-top:10px"><div class="note">' + esc(TEXT.firstRun.unlocked) + '</div><div style="display:flex;flex-wrap:wrap;gap:6px 14px;margin-top:4px;align-items:center;font-size:14px">' +
    (items.length ? items.map(function (x) { return '<span style="display:inline-flex;align-items:center;gap:4px">' + x + '</span>'; }).join('') : '<span class="muted">' + esc(TEXT.firstRun.none) + '</span>') + '</div>' +
    (next ? '<div class="note" style="margin-top:4px">' + esc(TEXT.firstRun.nextUnlock.replace('{name}', '???').replace('{cond}', TEXT.charLock[next.id] || '')) + '</div>' : '') +
    (nextToolsLine() ? '<div class="note" style="margin-top:2px">' + esc(nextToolsLine()) + '</div>' : '') + '</div>';
}
function stampProgress(np, delayMs) {
  var names = Core.stampNames(run), idx = Core.payments(run).indexOf(np), have = Math.min(run.cash, np.amount), k = np.amount ? have / np.amount : 1;
  return '<div class="fadein" style="animation-delay:' + delayMs + 'ms;display:flex;align-items:center;gap:10px;margin-top:8px"><div class="stampSlot" style="width:34px;height:34px;flex:none;position:relative;overflow:hidden"><div style="position:absolute;left:0;right:0;bottom:0;height:' + Math.round(k * 100) + '%;background:rgba(196,67,43,0.55)"></div></div>' +
    '<div style="flex:1"><div style="height:8px;background:#2a2633;border:1px solid #3a3542"><div style="height:100%;width:' + Math.round(k * 100) + '%;background:#c4432b"></div></div><div class="note" style="margin-top:3px">' + esc(TEXT.firstRun.progress.replace('{name}', names[idx] || np.name).replace('{amt}', fmt(np.amount)).replace('{have}', fmt(have))) + '</div></div></div>';
}
function settleTick(now) {
  if (run.phase !== 'settle') return;
  var S = run.settle, k = now - ui.settleT0, rows = S.floors.length;
  var tCoin = 250 + Math.min(6, rows) * 120 + 250, el = $('sPocket'), ev = $('sVault');
  if (!el) return;
  var pocket = S.gross;
  if (S.lost) { var p0 = Math.min(1, Math.max(0, (k - (tCoin - 200)) / 400)); pocket = Math.round(S.gross - S.lost * p0); if (p0 > 0 && $('sLost')) $('sLost').style.visibility = 'visible'; tCoin += 400; }
  var p = Math.min(1, Math.max(0, (k - tCoin - 230) / 600));
  el.textContent = fmt(Math.round(pocket * (1 - p)));
  ev.textContent = fmt(Math.round(S.before + ((S.after != null ? S.after - S.before : S.net)) * p));
}
function paymentHtml() {
  var P = run.payment;
  ui.payT0 = performance.now();
  var h = '<div class="dim" style="background:#14121a"></div><div class="dlg" style="width:680px"><h2><span class="h2sub">' + run.day + '일째 밤 · </span>' + stampNm(run.day) + ' 찍는 날</h2>';
  h += '<div class="quote">중개인 구 실장: "' + esc(P.quote) + '"</div>';
  if (P.pending) {   // 오늘 밤 안에 채우면 도장을 찍어요: 도구를 팔거나 심 씨에게 빌려요
    var shortNow = Math.max(0, P.amount - run.cash), L = Core.loanInfo(run);
    h += '<div style="font-size:20px;margin:12px 0">' + iconHtml('coins', 32) + ' <span class="px">' + fmt(run.cash) + '</span> / ' + stampNm(run.day) + ' ' + fmt(P.amount) + ' · ' + (shortNow > 0 ? '<span style="font-size:26px;font-weight:700;color:#e5484d">' + fmt(shortNow) + ' 모자랍니다</span>' : '<b class="acc">채웠습니다</b>') + '</div>';
    if (CONFIG.features.toolSell && run.owned.length) {
      h += '<h3>' + esc(TEXT.short.sell) + ' <span class="note">' + (Core.owns(run, 'regular') ? '심 씨가 상점 값 그대로 삽니다' : '심 씨가 상점 값의 절반에 삽니다') + '</span></h3><div style="display:flex;gap:6px;flex-wrap:wrap">';
      run.owned.forEach(function (id) { var t = Core.TOOL_BY_ID[id], rm = Core.canRemove(run, id, false); h += '<button data-psell="' + id + '"' + (rm ? '' : ' disabled') + ' style="display:flex;align-items:center;gap:4px;padding:4px 8px">' + iconHtml('icons.' + t.icon, 16) + esc(t.short) + ' <span class="note">+' + fmt(Core.sellPrice(run, id)) + '</span></button>'; });
      h += '</div>';
    }
    if (L && L.ok) h += tipNote('loan');
    if (L && (L.ok || L.last || L.used)) h += '<div class="panel" style="padding:8px 12px;margin-top:12px">' + (L.ok ? '<div class="sub">상인 심 씨: "' + esc(TEXT.short.loanAsk.replace('{short}', fmt(L.short)).replace('{repay}', fmt(L.repay))) + '"</div><div style="text-align:right;margin-top:6px"><button id="oLoan">' + esc(TEXT.short.loan.replace('{short}', fmt(L.short)).replace('{repay}', fmt(L.repay))) + '</button></div>' : '<span class="note">' + esc(L.last ? TEXT.short.lastNo : L.used ? TEXT.short.loanUsed : '') + '</span>') + '</div>';
    h += '<div style="margin-top:14px;display:flex;justify-content:flex-end;gap:10px"><button id="oPay">' + TEXT.short.giveUp + '</button><button class="primary" id="oPayNow"' + (shortNow > 0 ? ' disabled' : '') + '>' + TEXT.short.payNow + '</button></div></div>';
    return h;
  }
  if (P.ok) h += '<div style="font-size:20px;margin:12px 0;display:flex;align-items:center;gap:10px">' + iconHtml('coins', 32) + ' <span class="px" id="pVault">' + fmt(P.before) + '</span> − ' + stampNm(run.day) + ' ' + fmt(P.amount) + ' = <b class="px acc">' + fmt(P.after) + '</b></div>';
  else h += '<div style="font-size:20px;margin:12px 0">' + iconHtml('coins', 32) + ' <span class="px">' + fmt(P.before) + '</span> / ' + stampNm(run.day) + ' ' + fmt(P.amount) + ' · <span id="pShort" style="font-size:28px;font-weight:700;color:#e5484d">' + fmt(P.short) + ' 모자랍니다</span></div>';
  h += '<div class="payDeed" style="position:relative">' + deedHtml(run.stamps, P.ok) + (P.ok ? '' : '<div class="voidLine" style="top:39%;animation-delay:1100ms"></div><div class="voidLine" style="top:62%;animation-delay:1250ms"></div><div class="voidLine" style="top:85%;animation-delay:1400ms"></div>') + '</div>';
  if (P.ok && P.next) {
    h += '<div class="fadein" style="animation-delay:2100ms;margin-top:12px;font-size:16px;line-height:24px"><b class="acc">' + esc(P.fixed[0]) + '</b><br>' + esc(P.fixed[1]) + ' <span class="muted">(' + (P.next.day - run.day) + '일 뒤)</span>' + (P.fixed[2] ? '<br><span class="warnTxt">' + esc(P.fixed[2]) + '</span>' : '') + '</div>';
    if (P.next.mutations.length) {
      h += '<div class="fadein" style="animation-delay:2300ms;font-size:14px;margin-top:6px">' + P.next.day + '일째 광산 변덕 ' + (P.next.mutations.length === 1 ? '하나' : '두 가지') + '</div>';
      P.next.mutations.forEach(function (m, i) { h += '<div class="panel fadein" style="animation-delay:' + (2400 + i * 200) + 'ms;padding:6px 10px;margin-top:4px;font-size:14px">' + iconHtml('muts.' + m, 16) + ' <b>' + MUTATIONS[m].name + '</b> · <span class="muted">구 실장:</span> "' + esc(MUTATIONS[m].warn) + '"</div>'; });
    }
  }
  h += '<div style="margin-top:14px;text-align:right"><button class="primary" id="oPay">' + (P.ok ? (!run.endless && run.day >= CONFIG.days ? '권리증 받기' : CONFIG.features.stampReward ? '도장 선물 고르기' : '상점으로') : '다음') + '</button></div></div>';
  return h;
}
// 판 끝 '이번 계약 기록': 그래프·숫자·시드는 접어 두고 눌러서 펼쳐요(점수가 가장 크게 보이게)
function recordFold(chart, st, extra) {
  return '<details class="recFold"><summary>이번 계약 기록</summary>' + chart + '<div style="margin-top:6px;font-size:14px">' + st + '</div>' + extra +
    '<div class="note" style="margin-top:8px">' + seedLine() + ' <button id="oSeedCopy">' + esc(TEXT.seed.copy) + '</button></div></details>';
}
function finalHtml() {
  var F = run.final, h;
  countRun(!!F.success);
  var hist = run.history, mx = Math.max.apply(null, hist.map(function (x) { return x.income; }).concat([1]));
  var chart = '<div class="chart">';
  for (var i = 0; i < Math.max(CONFIG.days, hist.length); i++) { var hi = hist[i], pay = !!Core.paymentFor(i + 1); chart += hi ? '<i class="' + (hi.collapsed ? 'col ' : '') + (pay ? 'pay' : '') + '" title="' + hi.day + '일째: ' + hi.income + '" style="height:' + Math.max(4, hi.income / mx * 86) + 'px"></i>' : '<i style="background:transparent' + (pay ? ';outline:1px dashed #5d5868' : '') + '"></i>'; }
  chart += '</div><div class="note">날마다 번 돈 · 테두리는 도장 찍는 날, 빗금은 쓰러진 날</div>';
  var st = '가장 깊이 내려간 층 지하 ' + run.stats.deepest + '층 · 캔 보물 ' + run.stats.treasures + ' · 발파 ' + run.stats.blasts + '번 · 쓰러진 날 ' + run.stats.collapses + '일';
  if (F.success) {
    if (!settings.bestBy) settings.bestBy = {};
    var bk = F.endless ? 'endless:' + (run.grade || 1) : bestKey(), fv = F.endless ? F.endless.day : F.score;   // 끝없는 갱은 버틴 날로 따로 겨뤄요
    if (!F.view) {   // 처음 그릴 때 한 번만 재요. 다시 그려도('처음' 안내 확인 등) 새 기록·열린 갱 표시가 그대로 남게
      var b0 = settings.bestBy[bk] || (bk === 'grade:1' ? settings.best || 0 : 0), g0 = gradeOpenOf(run.char);
      F.view = { best: b0, isNew: fv > b0, unlocked: !run.daily && !run.tutorial && (run.grade || 1) < CONFIG.gradeNames.length && g0 <= (run.grade || 1) };
      if (fv > b0) { settings.bestBy[bk] = fv; if (bk === 'grade:1') settings.best = fv; }
    }
    var best = F.view.best, isNew = F.view.isNew;
    var gOpen = gradeOpenOf(run.char), unlocked = F.view.unlocked;
    if (!run.daily) { if (!settings.clearedBy) settings.clearedBy = {}; settings.clearedBy[run.char || 'miner'] = Math.max(clearedOf(run.char), run.grade || 1); }
    if (!run.daily && (run.grade || 1) >= gOpen && (run.grade || 1) < CONFIG.gradeNames.length) { settings.gradeOpenBy[run.char || 'miner'] = (run.grade || 1) + 1; }
    saveSettings();
    var EN = F.endless;
    h = '<div class="dim" style="background:#14121a"></div><div class="dlg" style="width:800px"><h2>' + (EN ? esc(TEXT.endless.title.replace('{day}', EN.day)) : F.early ? '<span class="h2sub">' + F.early.day + '일째 · </span>남은 도장을 미리 모두 찍었습니다. ' + gradeName(run.grade) + '은 이제 내 것입니다' : '<span class="h2sub">' + CONFIG.days + '일째 · </span>마지막 도장을 찍었습니다. ' + gradeName(run.grade) + '은 이제 내 것입니다') + '</h2>' + (EN ? '<div class="sub">' + esc(TEXT.endless.sub.replace('{n}', EN.stamps)) + '</div>' : F.early ? '<div class="sub">' + F.early.daysLeft + '일 앞당겨 다 갚았습니다</div>' : '') +
      (EN ? '<div style="font-size:20px;margin:14px 0">버틴 날 <b class="px acc" style="font-size:32px">' + EN.day + '</b>일째 <span class="sub" style="font-size:14px">남긴 돈 ' + fmt(F.score) + '</span></div>' : '<div style="font-size:20px;margin:14px 0">남긴 돈 (이번 계약 점수) <b class="px acc" style="font-size:32px">' + fmt(F.score) + '</b></div>') +
      '<div class="sub">' + (run.daily ? TEXT.daily + ' ' + run.daily + ' · ' : '') + (best ? (EN ? '이 광산 끝없는 갱 최고 ' + best + '일째' : '이 광산 최고 점수 ' + fmt(best)) + (isNew ? ' → <span class="acc">새 기록</span>' : '') : '이 광산 첫 기록') + '</div>' +
      (unlocked ? '<div class="panel" style="padding:6px 12px;margin-top:8px;border-color:#a8781c">' + esc(Core.charOf(run).name) + '의 <b class="acc">' + gradeName((run.grade || 1) + 1) + '</b>이 열렸습니다. 불리한 조건이 하나 더 붙습니다</div>' : '') +
      unlockBlock() + recordFold(chart, st, '<div class="note" style="margin-top:8px">권리증 뒷면, 작은 글씨</div><div>' + esc(TEXT.deedBack) + '</div><div class="sub" style="margin-top:4px">중개인 구 실장: "' + esc(TEXT.deedNext) + '"</div>') +
      (!EN && !run.tutorial ? '<div class="quote" style="margin-top:10px">중개인 구 실장: "' + esc(TEXT.endless.ask) + '"</div>' : '') +
      (!EN && !run.tutorial ? tipNote('endless') : '') + '<div style="margin-top:14px;display:flex;justify-content:flex-end;gap:10px">' + (!EN && !run.tutorial ? '<button id="oEndless">' + esc(TEXT.endless.button) + '</button>' : '') + (unlocked ? '<button id="oAgain">같은 광산 다시</button><button class="primary" id="oNextGrade">' + esc(withRo(gradeName((run.grade || 1) + 1))) + '</button>' : '<button class="primary" id="oAgain">같은 광산 다시</button>') + '</div></div>';   // 갱이 막 열렸으면 그 갱 판 준비로 바로
  } else {
    var paid = Core.payments(run).slice(0, run.stamps).map(function (p, i) { return Core.stampNames(run)[i] + ' ' + fmt(p.amount); }).join(', ') || '없습니다';
    h = '<div class="dim" style="background:#0b0a10"></div><div class="dlg" style="width:720px"><h2 style="color:#e5484d">계약 해지</h2>' +
      F.body.slice(1).map(function (b) { return '<div class="quote">' + esc(b) + '</div>'; }).join('') +   // 첫 줄의 모자란 돈은 아래 큰 글씨가 말해요
      '<div style="font-size:24px;font-weight:700;color:#e5484d;margin:10px 0">' + fmt(F.short) + ' 모자랐습니다</div>' +
      (F.compare ? '<div style="font-size:15px;margin-bottom:6px">' + esc(F.compare) + '</div>' : '') +
      unlockBlock() + recordFold(chart, '낸 돈: ' + paid + '<br>' + st, '') +
      '<div style="margin-top:14px;text-align:right"><button class="primary" id="oAgain">다시 계약하기</button></div></div>';
  }
  ui.finalAt = performance.now();
  return h;
}
// 도구 카드 앞면(어두운 돌 카드): 종류 띠, 희귀도 보석, 희귀도 빛이 도는 그림 창(4배), 나무 이름판, 파인 설명 칸
function toolCardFace(t, name, unk) {
  return '<div class="ax">' + axisName(t) + '</div><div class="gem" title="' + esc(t.rarity || '') + '"></div>' +
    '<div class="art">' + iconHtml('icons.' + t.icon, 64) + '</div>' +
    '<div class="plate' + (unk ? ' unknown' : '') + '">' + esc(name) + '</div>' +
    '<div class="ds">' + esc(t.desc) + '</div>';
}
function shopHtml(merchant) {   // 상점: 판매대 뒤 심 씨, 판매대 위에 세운 도구 카드. 카드를 누르거나 아래 값표를 누르면 삽니다
  var S = merchant ? run.room : run.shop, np = Core.nextPayment(run), G = Core.goalInfo(run);
  var eve = !merchant && np && np.day === run.day + 1;
  var h = '<div class="dim" style="' + (merchant ? '' : 'background:#14121a') + '"></div><div class="dlg shopDlg"' + (eve ? ' style="border-color:#c4432b"' : '') + '>';
  if (!merchant) h += pqTabsHtml('shop');
  h += '<div class="shopHead"><div><h2>' + (merchant ? '상인 방 <span class="h2sub">· 광산 안</span>' : '<span class="h2sub">지상 · 밤 · </span>상인 심 씨') + (eve ? ' <span class="badge">내일 도장 찍는 날</span>' : '') + '</h2><div class="shopGoal">' + goalLine(run) + '</div></div>' +
    '<div class="shopVault">' + iconHtml('coins', 32) + '<span>금고</span><b class="px">' + fmt(run.cash) + '</b></div></div>';
  var PO = !merchant && Core.payOffInfo(run);
  if (!merchant) h += (PO && PO.ok ? tipNote('payoff') : '') || tipNote('flow') || (S.fuse && S.fuse.length ? tipNote('fuse') : '') || (S.rerolls ? tipNote('reroll') : '');
  // 가게 장면
  h += '<div class="shopScene" style="background-image:url(' + sprUrl('shopWall', SPR.shopWall) + ')">';
  h += '<div class="shopSim">' + iconHtml('merchant', 192) + '</div>';
  h += '<div class="shopBub"><b>심 씨</b>' + esc(merchant ? '금고 돈으로만 받아. 산 도구는 지금부터 효과가 나.' : TEXT.shopTalk[run.day % TEXT.shopTalk.length]) + '</div>';
  var RN = { '일반': 1, '고급': 2, '희귀': 3, '합침': 4 };
  var BI = !merchant && Core.backInfo(run);   // 도 씨 평상(R171): 오른쪽 끝, 열린 가게 앞으로 보이는 등불 아래 평상과 도 씨. 누르면 평상 창. 카드는 그 앞에서 멈추고, 넷이면 겹쳐 세워요
  if (BI && BI.open) h += '<button class="pqView' + (BI.done ? ' shut' : '') + '" id="oBackDoor" aria-label="' + esc(TEXT.backRoom.door) + '"><span class="pqSign">평상</span><span class="pqOut"><span class="pqLamp"><i></i><i></i><i></i></span><span class="pqGlow"></span><span class="pqDo">' + iconHtml('dossi', 56) + '</span><span class="pqBench"></span></span>' +
    (BI.done ? '<span class="pqShut">' + esc(TEXT.backRoom.tabDone) + '</span>' : '') + '</button>';
  var cardStep = S.stock.length > 3 ? Math.floor((954 - 418 - 176) / (S.stock.length - 1)) : 180;
  S.stock.forEach(function (id, i) {
    var pos = ' style="left:' + (418 + i * cardStep) + 'px"';
    if (!id) { h += '<div class="tcard scard empty"' + pos + '><div class="emp">빈 자리</div></div>'; return; }
    var t = Core.TOOL_BY_ID[id];
    if (S.sold[i]) { h += '<div class="tcard scard sold"' + pos + rarAttr(id) + '>' + toolCardFace(t, tName(id), false) + '<div class="soldStamp">팔렸습니다</div></div>'; return; }
    var pr = Core.priceOf(run, id, merchant), can = run.cash >= pr, left = run.cash - pr;
    var short = np ? Math.max(0, np.amount - left) : 0;
    var warn = np && np.day === run.day + (merchant ? 0 : 1) && left < np.amount;
    var unk = t.kind === 'passive' && !codex.seen[id];
    h += '<div class="tcard scard' + (can ? '' : ' poor') + '" data-buy="' + i + '" data-tool="' + id + '"' + rarAttr(id) + pos + '>' +
      toolCardFace(t, t.kind === 'passive' ? tName(id) : t.name, unk) +
      (can && warn && short > 0 ? '<div class="wn">사면 ' + (merchant ? '오늘' : '내일') + ' 도장 값이 ' + fmt(short) + ' 모자랍니다</div>' : '') +
      '<button class="tag" ' + (can ? '' : 'disabled ') + 'data-buyb="' + i + '" aria-label="' + fmt(pr) + '에 사기">' + iconHtml('coins', 16) + '<span class="px">' + fmt(pr) + '</span></button></div>';
  });
  h += '</div>';
  // 판매대 아래: 가진 것(왼쪽) | 설명·합치기·단추(오른쪽)
  var canSell = !merchant && (CONFIG.features.sellBack || CONFIG.features.toolSell) && (!run.tutorial || Core.slotsUsed(run) >= Core.slotsOf(run));   // 첫 판은 칸이 찼을 때만 팔기(reviews/16)
  h += '<div class="shopLow"><div class="shopOwn"><div class="lbl" data-term="가진 도구">가진 도구 ' + Core.slotsUsed(run) + '/' + Core.slotsOf(run) + (!canSell || !Core.slotsUsed(run) ? '' : CONFIG.features.toolSell ? (Core.owns(run, 'regular') ? ' · 심 씨는 상점 값 그대로 삽니다' : ' · 심 씨는 상점 값의 절반에 삽니다') : ' · 되팔면 산 값의 절반입니다') + '</div>';
  h += '<div class="ownList">';   // 가진 도구·소모품·유물: 넘치면 이 안에서만 스크롤해요(줄이 눌려 겹치지 않게)
  run.owned.forEach(function (id) {
    var t = Core.TOOL_BY_ID[id], rm = Core.canRemove(run, id, false);
    h += '<div class="card panel" style="padding:2px 8px;cursor:grab;min-height:0;align-items:center" data-tool="' + id + '" data-oi="' + run.owned.indexOf(id) + '" draggable="true"' + rarAttr(id) + '><div class="ic" style="width:32px;height:32px;position:relative">' + iconHtml('icons.' + t.icon, 32) + '</div><div class="t"><div class="n" style="font-size:12px">' + t.name + '</div></div>' +   // 효과는 마우스를 올리면 오른쪽 설명 칸에
      (!canSell ? '' : '<button data-sell="' + id + '"' + (rm ? '' : ' disabled title="이 도구를 빼면 칸이 모자랍니다"') + '>' + (CONFIG.features.toolSell ? '팔기' : '되팔기') + ' +' + Core.sellPrice(run, id) + '</button>') + '</div>';
  });
  (run.consumables || []).forEach(function (e) {   // 소모품: 팔 수 없고 버릴 수만 있어요(돈 0)
    var k = Core.CONS_BY_ID[e.id];
    h += '<div class="card panel consRow" style="padding:2px 8px;cursor:default;min-height:0;align-items:center" data-cons="' + e.id + '"><div class="ic" style="width:32px;height:32px">' + iconHtml('icons.' + k.icon, 32) + '</div><div class="t"><div class="n" style="font-size:12px">' + esc(k.name) + ' <span class="px">×' + e.n + '</span></div></div>' +
      (merchant ? '' : '<button data-cdrop="' + e.id + '">' + esc(TEXT.cons.drop) + '</button>') + '</div>';
  });
  if (!run.owned.length && !(run.consumables || []).length) h += '<div class="note">아직 없습니다</div>';
  h += '</div>';
  if ((run.keeps || []).length) {   // 유물: 도구를 고를 때 엮이는 것이 있어요
    h += '<div class="lbl" style="margin-top:6px">' + esc(TEXT.keep.row) + '</div><div style="display:flex;flex-wrap:wrap;gap:4px 12px">';
    run.keeps.forEach(function (id) { var k = Core.KEEP_BY_ID[id]; h += '<span data-keep="' + id + '" style="display:inline-flex;align-items:center;gap:4px;font-size:12px">' + iconHtml('icons.' + k.icon, 16) + esc(k.name) + '</span>'; });
    h += '</div>';
  }
  var probe = CONFIG.features.probeBase || Core.owns(run, 'tapper');
  if (CONFIG.shop.cons) h += '<div class="lbl" style="margin-top:6px" data-term="버튼으로 쓰는 것">버튼으로 쓰는 것</div><div class="note">' + [(probe ? '두드려 보기' : '')].concat(run.cons.map(function (a) { return Core.TOOL_BY_ID[a.id].name + ' ×' + a.n; })).filter(Boolean).join(' · ') + (run.cons.length ? '' : (probe ? ' · ' : '') + '한 번 쓰는 물건은 없습니다') + '</div>';
  h += '</div><div class="shopSide">';
  if (!merchant && S.fuse && S.fuse.length) S.fuse.forEach(function (fid, fi) {   // 합치기: 재료 둘을 가진 밤. 곽 씨 말은 첫 칸에만
    var ft = Core.TOOL_BY_ID[fid], a = Core.TOOL_BY_ID[ft.fusion[0]], b = Core.TOOL_BY_ID[ft.fusion[1]];
    h += '<div class="panel" style="padding:8px 10px;border-color:#a8781c;flex:none">' + (fi ? '' : '<div class="sub" style="font-size:12px">구조꾼 곽 씨: "' + esc(TEXT.fuse.talk) + '"</div>') + '<div style="display:flex;align-items:center;gap:6px;margin-top:' + (fi ? 0 : 4) + 'px">' + iconHtml('icons.' + a.icon, 16) + '+' + iconHtml('icons.' + b.icon, 16) + '→' + iconHtml('icons.' + ft.icon, 32) +
      '<b style="flex:1"' + (codex.seen[fid] ? '' : ' class="unknown"') + '>' + esc(tName(fid)) + '</b><button class="primary" data-fuse="' + fid + '" data-tool="' + fid + '">' + TEXT.fuse.button + '</button></div><div class="d" style="font-size:12px;margin-top:2px">' + esc(ft.desc) + '</div></div>';
  });
  h += '<div class="panel" id="shopDesc">' + (ui.shopNote && performance.now() - ui.shopNote.at < 5000 ? ui.shopNote.h : '<span class="muted">가진 도구에 마우스를 올리면 설명이 보입니다.</span>') + '</div>';   // 방금 사거나 합친 것은 잠깐 설명 칸에
  h += '<div class="shopBtns">' + (!merchant ? '<button id="oReroll" ' + (run.cash >= Core.rerollPrice(run) ? '' : 'disabled') + '>다른 물건 ' + Core.rerollPrice(run) + '</button>' :
    '<button id="oService" ' + (!run.room.serviced && run.cash >= Core.servicePrice(run) ? '' : 'disabled') + '>촛불 손질 ' + Core.servicePrice(run) + ': 촛불 +' + CONFIG.shop.merchantService.candle + (run.room.serviced ? ' (했습니다)' : '') + '</button>') +
    '<span style="flex:1"></span>' + (PO && PO.ok ? '<button id="oPayOff">남은 도장 모두 찍기 −' + fmt(PO.total) + '</button>' : '') +
    (merchant ? '<button class="primary" id="oLeave">나가기: 지하 ' + run.room.next + '층(' + RULES[run.room.rule || 'plain'].name + ')</button>' : '<button class="primary" id="oDay">다음 날로</button>') + '</div>';
  h += '</div></div></div>';
  return h;
}
// ---------- 도 씨 평상(R169~R171, reviews/29): 상점 위에 뜨는 보기 창. 하룻밤 한 판, 건 판은 끝까지 ----------
var BACK_SLOT = [36, 214, 392], BACK_ENV_MS = { show: 800, flip: 200, shuffle: 1000 };
function backEnvAnimLeft() { var A = ui.backAnim; if (!A || A.day !== run.day || (A.game && A.game !== 'env')) return 0; var tot = BACK_ENV_MS.show + BACK_ENV_MS.flip + BACK_ENV_MS.shuffle; return Math.max(0, tot - (performance.now() - A.t0)); }
function backFresh(step) { var F = ui.backFx; return !!F && F.day === run.day && F.step === step && performance.now() - F.t0 < 600; }   // 방금 생긴 것만 짧게 움직여요(다시 그려도 되풀이하지 않게)
function backTalkKey(BI) {
  if (BI.state) return BI.state.talk;
  var poor = BI.sign ? run.cash <= 0 : run.cash < CONFIG.backRoom.stakes[0];
  return poor ? 'poor' : run.char !== 'gambler' && BI.sign ? 'openSign' : 'open';
}
function envKeyframes(B) {   // 사발 셋: 아래 놓인 것을 0.8초 보여 줌 → 사발을 덮음 → 1초 동안 빠르게 자리 바꾸기 → 정해진 자리(B.layout)
  var faces = CONFIG.backRoom.env, rng = Core.rngFrom(Core.hashSeed(run.seed, run.day, 0x53485546)), K = 7, perms = [[0, 1, 2]];
  for (var k = 1; k < K; k++) { var p = perms[k - 1].slice(), a = Math.floor(rng() * 3), b = (a + 1 + Math.floor(rng() * 2)) % 3, t = p[a]; p[a] = p[b]; p[b] = t; perms.push(p); }
  perms.push(faces.map(function (m) { return B.layout.indexOf(m); }));
  var tot = BACK_ENV_MS.show + BACK_ENV_MS.flip + BACK_ENV_MS.shuffle, pc = function (ms) { return (ms / tot * 100).toFixed(2) + '%'; }, css = '';
  faces.forEach(function (m, vi) {
    var x = function (k) { return BACK_SLOT[perms[k][vi]] - BACK_SLOT[vi]; }, f = '';
    f += '0%{transform:translate(0,0)}' + pc(BACK_ENV_MS.show + BACK_ENV_MS.flip) + '{transform:translate(0,0)}';
    for (var k = 1; k <= K; k++) {
      var t0 = BACK_ENV_MS.show + BACK_ENV_MS.flip + BACK_ENV_MS.shuffle * (k - 1) / K, t1 = BACK_ENV_MS.show + BACK_ENV_MS.flip + BACK_ENV_MS.shuffle * k / K;
      var dy = x(k) > x(k - 1) ? -14 : x(k) < x(k - 1) ? 14 : 0;
      f += pc((t0 + t1) / 2) + '{transform:translate(' + ((x(k - 1) + x(k)) / 2) + 'px,' + dy + 'px)}' + pc(t1) + '{transform:translate(' + x(k) + 'px,0)}';
    }
    css += '@keyframes envMv' + vi + '{' + f + '}';
  });
  css += '@keyframes envBack{0%{transform:translateY(-64px)}' + pc(BACK_ENV_MS.show) + '{transform:translateY(-64px)}' + pc(BACK_ENV_MS.show + BACK_ENV_MS.flip) + '{transform:none}100%{transform:none}}';   // 사발이 내려와 덮어요
  return { css: css, tot: tot };
}
function envBoard(B) {
  var E = TEXT.backRoom.games.env, faces = CONFIG.backRoom.env, h = '', left = B ? backEnvAnimLeft() : 0, anim = !!B && !B.done && left > 0, KF = null, lag = 0;
  var face = function (m) { var k = faces.indexOf(m); return '<span class="envFace m' + m + '"><img class="pix" width="80" height="28" src="' + sprUrl('bowlUnder' + m, SPR.bowlUnder[m]) + '" alt=""><span class="envTag"><b>' + esc(E.labels[k]) + '</b><span class="px">×' + m + '</span></span></span>'; };
  var bowl = function (st, cls) { return '<img class="envBack pix' + (cls ? ' ' + cls : '') + '" width="120" height="76" src="' + sprUrl('bowl', SPR.bowl) + '" alt=""' + (st ? ' style="' + st + '"' : '') + '>'; };
  if (anim) { KF = envKeyframes(B); lag = -(KF.tot - left); h += '<style>' + KF.css + '</style>'; }
  faces.forEach(function (m, vi) {
    var slot, st = '', cls = 'env';
    if (!B) slot = vi;                                   // 걸기 전: 무엇이 들었는지 앞면으로
    else if (anim) { slot = vi; st = 'animation:envMv' + vi + ' ' + KF.tot + 'ms linear ' + lag + 'ms both;'; }
    else slot = B.layout.indexOf(m);
    var picked = B && B.done && B.layout[B.pick] === m;
    if (B && B.done) cls += picked ? ' picked' : ' other';
    var inner = face(m) + (!B ? bowl('', 'up') : B.done ? bowl('', 'up' + (backFresh(B.step) ? ' lift' : '')) : bowl(anim ? 'animation:envBack ' + KF.tot + 'ms linear ' + lag + 'ms both' : ''));   // 걸기 전·끝난 뒤에는 사발을 들어 올려 둬요
    var tag = B && !B.done && !anim ? 'button' : 'div';
    h += '<' + tag + ' class="' + cls + '" style="left:' + BACK_SLOT[slot] + 'px;' + st + '"' + (tag === 'button' ? ' data-env="' + slot + '" aria-label="사발 ' + (slot + 1) + '"' : '') + '>' + inner + '</' + tag + '>';
  });
  return { h: '<div class="brEnv">' + h + '</div>', anim: anim, left: left };
}
// 성냥개비 뽑기(R170, 그림 R173): 평상 바닥에 성냥 다섯을 나란히 눕힘(머리가 도 씨 쪽 위, 꼬리가 내 쪽 아래) → 걸면 하나의 머리 끝만 '똑'
// → 도 씨가 손을 턱 얹어 머리와 조금 아래를 덮고 비벼 섞음(꼬리 다섯만 같은 길이로 보임) → 꼬리를 눌러 하나씩 아래로 뽑음 → 끝나면 손을 치워요
var MATCH_MS = { show: 450, snap: 800, close: 300, shake: 1000 }, MATCH_LEN = { whole: 176, broke: 156 }, MATCH_OPEN_MS = 1100;
var M_HEAD = 64, M_PULL = 112;   // 성한 성냥의 머리 윗끝(.mHand 안 y), 뽑으면 아래로 내려오는 거리. 손과 성냥은 4px 점이라 자리도 4의 배수
var M_HAND = { x: 0, y: 20 };   // 덮는 손 그림의 왼쪽 위(.mHand 안). 손가락이 성냥 위를 지나요
function mSlotX(i) { return 52 + i * 20; }   // 바닥에 나란히(4px 격자)
function mTop(kind) { return M_HEAD + MATCH_LEN.whole - MATCH_LEN[kind]; }   // 꼬리 끝을 맞춰 두니 부러진 것은 윗끝이 내려와요
function matchAnimTot() { return MATCH_MS.show + MATCH_MS.snap + MATCH_MS.close + MATCH_MS.shake; }
function matchAnimLeft(B) {   // 걸고 나서 부러뜨리고 덮어 섞는 동안(남은 ms). 다시 불러온 판은 곧장 덮은 손부터
  var A = ui.backAnim; if (!A || A.day !== run.day || A.game !== 'match' || !B || B.done || B.drawn.length) return 0;
  return Math.max(0, matchAnimTot() - (performance.now() - A.t0));
}
function matchOpenLeft(B) {   // 마지막으로 뽑은 것이 판을 끝냈으면, 뽑힌 길이를 잠깐 보여 준 뒤 손을 치워요
  var F = ui.backFx; if (!B || !B.done || !F || F.day !== run.day || F.step !== B.step || F.kind !== 'draw') return 0;
  return Math.max(0, MATCH_OPEN_MS - (performance.now() - F.t0));
}
function mStick(kind, x, top, o) {   // 바닥에 누운 성냥 한 개(머리가 위). kind: whole(머리까지 성함) | broke(머리 끝이 부러짐) | head(부러져 나간 머리 토막). o: { tag, cls, st, attrs, len }
  o = o || {}; var tag = o.tag || 'div', L = o.len || MATCH_LEN[kind] || 20;
  return '<' + tag + ' class="mt ' + kind + (o.cls ? ' ' + o.cls : '') + '" style="left:' + (x - 8) + 'px;top:' + top + 'px;height:' + L + 'px;' + (o.st || '') + '"' + (o.attrs || '') + '><i class="mw"></i>' + (kind === 'broke' ? '<i class="mj"></i>' : '<i class="mh"></i>') + '</' + tag + '>';
}
function mCoverHtml(cls, st) {   // 덮는 손(위에서 본 손등) + 왼쪽 놀이판 끝까지 이어진 팔(도 씨 옷: 셔츠 소매와 토시)
  var cv = SPR.handFlat, wr = cv.wrist;
  var arm = SPR.handArm, am = Math.round(((wr[0] + wr[1]) / 2 - arm.height / 2) * 4);   // 팔 가운데를 손목 가운데에 맞춰요
  return '<span class="mCover' + (cls ? ' ' + cls : '') + '"' + (st ? ' style="' + st + '"' : '') + '><img class="mArm pix" src="' + sprUrl('handArm', arm) + '" alt="" style="left:' + (M_HAND.x + 12 - arm.width * 4) + 'px;top:' + (M_HAND.y + am) + 'px;width:' + arm.width * 4 + 'px;height:' + arm.height * 4 + 'px">' +
    '<img class="mHandImg pix" src="' + sprUrl('handFlat', cv) + '" alt="" style="left:' + M_HAND.x + 'px;top:' + M_HAND.y + 'px;width:' + cv.width * 4 + 'px;height:' + cv.height * 4 + 'px"></span>';
}
function matchShakeCss(B) {   // 섞기: 손 밑에서 성냥들이 자리를 몇 번 바꿔요. 부러뜨린 자리(brokeAt)에서 시작해 정해진 자리(burnt)로 끝나요
  var n = CONFIG.backRoom.match.n, rng = Core.rngFrom(Core.hashSeed(run.seed, run.day, 0x4d415443)), K = 14, pre = [], k, i;   // 열네 번 바꿔 눈으로는 못 따라가요(순수한 운)
  for (i = 0; i < n; i++) pre.push(i);
  var at = B.brokeAt != null ? B.brokeAt : B.burnt, j = pre.indexOf(at), t = pre[B.burnt]; pre[B.burnt] = at; pre[j] = t;
  var perms = [pre];
  for (k = 1; k < K; k++) { var p = perms[k - 1].slice(), a = Math.floor(rng() * n), b = (a + 1 + Math.floor(rng() * (n - 1))) % n, u = p[a]; p[a] = p[b]; p[b] = u; perms.push(p); }
  perms.push(pre.map(function (_, s) { return s; }));
  var css = '';
  for (i = 0; i < n; i++) {
    var f = '';
    for (k = 0; k <= K; k++) { var dx = mSlotX(perms[k][i]) - mSlotX(i), pc = (k / K * 100).toFixed(1); f += pc + '%{transform:translate(' + dx + 'px,0)}'; }
    css += '@keyframes mSw' + i + '{' + f + '}';
  }
  return css;
}
function matchBoard(B) {
  var M = CONFIG.backRoom.match, n = M.n, G = TEXT.backRoom.games.match, now = performance.now();
  var left = matchAnimLeft(B), e = matchAnimTot() - left, openLeft = matchOpenLeft(B);
  var phase = !B ? 'palm' : left > 0 ? (e < MATCH_MS.show ? 'palm' : e < MATCH_MS.show + MATCH_MS.snap ? 'snap' : e < MATCH_MS.show + MATCH_MS.snap + MATCH_MS.close ? 'close' : 'shake') : B.done && !openLeft ? 'open' : 'fist';
  var h = '<div class="brMatch">', hand = '', i;
  var drawn = B ? B.drawn : [], lost = !!B && B.done && B.mult === 0;
  var kindOf = function (i) { return B && i === B.burnt ? 'broke' : 'whole'; };
  // 남은 성냥 줄(확률 숫자는 쓰지 않아요)
  var cnt = !B || phase === 'palm' || phase === 'snap' ? G.countPre.replace('{n}', n) : G.count.replace('{n}', n - drawn.length).replace('{b}', drawn.indexOf(B.burnt) >= 0 ? 0 : 1);
  h += '<div class="mCount">' + esc(cnt) + '</div>';
  if (phase === 'palm' || phase === 'snap') {   // 바닥에 나란히 누운 다섯
    for (i = 0; i < n; i++) {
      if (phase === 'snap' && i === B.brokeAt) {   // 똑: 머리 끝 토막이 옆으로 튀어 나가고, 남은 것은 그 자리에
        var off = 'animation-delay:' + -(e - MATCH_MS.show) + 'ms;';
        hand += mStick('broke', mSlotX(i), mTop('broke'));
        hand += mStick('head', mSlotX(i), M_HEAD, { cls: 'snapHead', st: off, len: MATCH_LEN.whole - MATCH_LEN.broke });
        hand += '<span class="mSnapTxt" style="left:' + (mSlotX(i) + 12) + 'px;' + off + '">똑</span>';
      } else hand += mStick('whole', mSlotX(i), M_HEAD);
    }
  } else if (phase === 'close' || phase === 'shake') {   // 손을 턱 얹어 덮고 비벼요. 손 밑으로 꼬리 다섯이 같은 길이로 보여요
    var so = e - MATCH_MS.show - MATCH_MS.snap - MATCH_MS.close;
    if (phase === 'shake') h += '<style>' + matchShakeCss(B) + '</style>';
    for (i = 0; i < n; i++) { var kk = (phase === 'shake' ? i === B.burnt : i === B.brokeAt) ? 'broke' : 'whole';   // 섞는 동안 부러진 것은 brokeAt 자리에서 시작해 burnt 자리로 가는 그 성냥(i === burnt)
      hand += mStick(kk, mSlotX(i), mTop(kk), phase === 'shake' ? { st: 'animation:mSw' + i + ' ' + MATCH_MS.shake + 'ms steps(28) ' + -so + 'ms both;' } : null); }
    hand += mCoverHtml(phase === 'close' ? 'closing' : 'rubbing', 'animation-delay:' + -(phase === 'close' ? e - MATCH_MS.show - MATCH_MS.snap : so) + 'ms');
  } else if (phase === 'fist') {   // 꼬리를 눌러 뽑아요. 뽑은 것은 아래로 끌려 나와 길이가 드러나요
    var last = drawn[drawn.length - 1], fresh = ui.backFx && ui.backFx.day === run.day && ui.backFx.step === B.step && now - ui.backFx.t0 < 400;
    for (i = 0; i < n; i++) {
      var isD = drawn.indexOf(i) >= 0, kd0 = kindOf(i);
      if (isD) hand += mStick(kd0, mSlotX(i), mTop(kd0), { cls: 'pulled' + (kd0 === 'broke' ? ' bad' : '') + (i === last && fresh ? ' fresh' : '') });
      else if (!B.done) hand += mStick(kd0, mSlotX(i), mTop(kd0), { tag: 'button', cls: 'tail', attrs: ' data-match="' + i + '" aria-label="성냥 꼬리 ' + (i + 1) + '"' });
      else hand += mStick(kd0, mSlotX(i), mTop(kd0));
    }
    hand += mCoverHtml();
  } else {   // 손을 치움: 남은 것(부러진 것은 머리가 없음), 뽑은 것은 왼쪽 자리에 눕혀요
    hand += mCoverHtml('lifting');
    for (i = 0; i < n; i++) {
      if (drawn.indexOf(i) >= 0) continue;
      var kd = kindOf(i);
      hand += mStick(kd, mSlotX(i), mTop(kd), { cls: 'rest' });
      if (kd === 'broke') hand += '<span class="mTag" style="left:' + (mSlotX(i) - 36) + 'px;top:' + (mTop('broke') - 32) + 'px">' + esc(G.burnt) + '</span>';   // 꼬리표는 부러진 끝 바로 위에
    }
    var tray = '<div class="mTray"><div class="mTrayH">뽑은 성냥</div>';
    drawn.forEach(function (d) { var kd = kindOf(d); tray += '<div class="mLay ' + kd + '"><span class="lw" style="width:' + Math.round(MATCH_LEN[kd] * 0.5 / 4) * 4 + 'px"></span>' + (kd === 'whole' ? '<span class="lh"></span>' : '<span class="lt">' + esc(G.burnt) + '</span>') + '</div>'; });
    h += tray + '</div>';
  }
  h += '<div class="mHand">' + hand + '</div>';
  // 받을 돈 사다리: 주먹 옆에 세로로(위가 넷). 판돈 × 배수 = 실제 금액
  var stake = B ? B.stake : (ui.backStake || 0), lad = '<div class="mLad"><div class="tH">' + esc(G.ladderH) + '</div>';
  for (var k = M.ladder.length - 1; k >= 0; k--) {
    var m = M.ladder[k], st = '';
    if (B && !lost && drawn.length === k + 1) st = ' on';
    else if (B && !B.done && phase === 'fist' && drawn.length === k) st = ' next';
    else if (lost || (B && drawn.length > k + 1)) st = ' past';
    lad += '<div class="lR' + st + '"><span class="k">' + esc(G.unit.replace('{k}', k + 1)) + '</span><b class="px">' + (stake ? fmt(Math.floor(stake * m + 1e-6)) : '-') + '</b><span class="x px">×' + m + '</span></div>';
  }
  h += lad + '</div></div>';
  var nextAt = 0;
  if (B && left > 0) { var bounds = [MATCH_MS.show, MATCH_MS.show + MATCH_MS.snap, MATCH_MS.show + MATCH_MS.snap + MATCH_MS.close, matchAnimTot()]; for (i = 0; i < bounds.length; i++) if (bounds[i] > e) { nextAt = bounds[i] - e; break; } }
  else if (openLeft) nextAt = openLeft;
  return { h: h, anim: B ? left > 0 : false, nextAt: nextAt };
}
function bjBoard(B) {
  var J = CONFIG.backRoom.bj, cards = B ? B.cards : [], sum = B ? Core.bjSum(B) : 0, h = '<div class="brBj"><div class="bjLeft"><div class="bjRow' + (cards.length > 6 ? ' tight' : '') + '">';
  cards.forEach(function (c, k) { h += '<span class="tile' + (k === cards.length - 1 && k >= J.start && backFresh(B.step) ? ' fresh' : '') + '"><b class="px">' + c + '</b></span>'; });
  if (!cards.length) for (var k = 0; k < J.start; k++) h += '<span class="tile empty"></span>';
  h += '</div><div class="bjSum"><span>' + esc(TEXT.backRoom.games.bj.sumH) + '</span><b class="px' + (sum > J.bust ? ' over' : '') + '">' + (B ? sum : '-') + '</b></div></div>';
  var rows = [21, 20, 19, 18, 17, 'low', 'over'], G = TEXT.backRoom.games.bj, t = '<div class="brTable"><div class="tH">' + esc(G.tableH) + '</div>';
  rows.forEach(function (k) {
    var m = k === 'low' ? J.low : k === 'over' ? 0 : J.pay[k], on = !!B && (k === 'low' ? sum < 17 : k === 'over' ? sum > J.bust : sum === k);
    t += '<div class="tR' + (on ? ' on' : '') + '"><span>' + esc(k === 'low' ? G.low : k === 'over' ? G.over : String(k)) + '</span><b class="px">×' + m + '</b></div>';
  });
  return h + t + '</div></div>';
}
// 상점 맨 위 탭 줄(R171): 심 씨 가게 | 도 씨 평상. 상점과 평상 창에 같은 줄이 있고, 지금 보는 쪽이 켜져요
function pqTabsHtml(on) {
  var BI = Core.backInfo(run), T = TEXT.backRoom; if (!BI.open || run.practice) return '';
  return '<div class="pqTabs"><button data-pqtab="shop" class="pqTab' + (on === 'shop' ? ' on' : '') + '"' + (on === 'pq' && BI.live ? ' disabled title="' + esc(T.live) + '"' : '') + '>' + esc(T.tabShop) + '</button>' +
    '<button data-pqtab="pq"' + (on === 'shop' ? ' id="oTabPq"' : '') + ' class="pqTab' + (on === 'pq' ? ' on' : '') + '">' + esc(T.tabPq) + (BI.done ? '<span class="pqDone">' + esc(T.tabDone) + '</span>' : '') + '</button></div>';
}
function backRoomHtml() {
  var BI = Core.backInfo(run), T = TEXT.backRoom, G = T.games[BI.game], B = BI.state, h = '';
  var stake = ui.backStake || 0, S = CONFIG.backRoom.stakes;
  h += '<div class="dim" style="background:rgba(11,10,16,' + (run.practice ? '0' : '0.72') + ')"></div><div class="dlg backDlg' + (run.practice ? ' practice' : '') + '">';
  h += pqTabsHtml('pq');
  h += '<div class="shopHead"><div><h2>' + esc(T.title) + ' <span class="h2sub">· ' + esc(T.who) + ' · ' + esc(G.name) + '</span>' + (run.practice ? ' <span class="badge">임시 연습</span>' : '') + '</h2><div class="brRule">' + esc(G.rule) + '</div></div>' +
    '<div class="shopVault">' + iconHtml('coins', 32) + '<span>' + esc(T.vault) + '</span><b class="px">' + fmt(run.cash) + '</b></div></div>';
  h += tipNote('backroom') || (BI.game === 'match' ? tipNote('backmatch') : '');
  h += '<div class="brBody"><div class="brLeft"><span class="brLamp"><i></i><i></i><i></i><i></i></span><div class="brBub"><b>' + esc(T.who) + '</b>' + esc(Core.backLine(run, backTalkKey(BI))) + '</div><div class="brDo">' + iconHtml('dossi', 120) + '</div></div><div class="brRight">';
  // 판돈 줄: 걸기 전에는 단추, 건 뒤에는 건 돈만(줄 높이는 그대로)
  h += '<div class="brStake"><span class="lbl">' + esc(T.stakeH) + '</span>';
  if (!B) {
    S.forEach(function (v) {
      var can = BI.sign ? run.cash > stake : v <= run.cash, on = !BI.sign && stake === v;
      h += '<button data-stake="' + v + '"' + (can ? '' : ' disabled') + (on ? ' class="on"' : '') + '>' + (BI.sign ? '+' : '') + '<span class="px">' + v + '</span></button>';
    });
    if (BI.sign) h += '<button id="oBackReset"' + (stake ? '' : ' disabled') + '>' + esc(T.reset) + '</button>';
    h += '<b class="px brAmt">' + (stake ? fmt(stake) : '') + '</b><span style="flex:1"></span><button class="primary" id="oBackBet"' + (Core.backStakeOk(run, stake) ? '' : ' disabled') + '>' + esc(T.bet) + '</button>';
  } else h += '<b class="px brAmt">' + fmt(B.stake) + '</b>';
  h += '</div>';
  var board = BI.game === 'env' ? envBoard(B) : BI.game === 'match' ? matchBoard(B) : null;
  h += '<div class="brBoard">' + (board ? board.h : bjBoard(B)) + '</div>';
  var GM = TEXT.backRoom.games.match, mAnim = BI.game === 'match' && board && board.anim;
  var note = !B ? (BI.sign ? (run.cash > 0 ? T.stakeNone : T.poor) : run.cash < S[0] ? T.poor : T.stakeNone)
    : B.done ? (BI.game === 'match' && board.nextAt ? '' : Core.backResultText(run)) : BI.game === 'env' ? (board && board.anim ? G.watch : G.pick) : BI.game === 'match' ? (mAnim ? G.watch : G.pick) : '';
  h += '<div class="brResult' + (B && B.done && note ? (B.payout > B.stake ? ' good' : B.payout < B.stake ? ' bad' : '') : '') + '">' + esc(note) + '</div>';
  h += '<div class="brBtns">';
  if (B && !B.done && BI.game === 'match') {
    var mm = Core.backMatchMult(B), L = CONFIG.backRoom.match.ladder, nd = B.drawn.length;
    h += '<button class="primary" id="oBackTake"' + (mm && !mAnim ? '' : ' disabled') + '>' + esc(mm ? G.take.replace('{n}', fmt(Math.floor(B.stake * mm + 1e-6))) : G.takeNone) + '</button>';
    if (nd < L.length) h += '<span class="brNext">' + esc((nd ? GM.next : GM.first).replace('{n}', fmt(Math.floor(B.stake * L[nd] + 1e-6)))) + '</span>';
  }
  if (B && !B.done && BI.game === 'bj') h += '<button id="oBackHit">' + esc(G.hit) + '</button><button class="primary" id="oBackStand">' + esc(G.stand) + ' +' + fmt(Math.floor(B.stake * Core.bjMult(Core.bjSum(B)) + 1e-6)) + '</button>';
  h += '<span style="flex:1"></span>';
  if (run.practice && B && B.done) h += '<button class="primary" id="oBackAgain">' + esc(T.again) + '</button>';   // 임시 연습 판: 한 판 더(나중에 뺌)
  h += '<button id="oBackLeave"' + (BI.live ? ' disabled title="' + esc(T.live) + '"' : B && B.done && !run.practice ? ' class="primary"' : '') + '>' + esc(T.leave) + '</button></div>';
  h += '</div></div></div>';
  var wake = board && board.anim ? (BI.game === 'env' ? board.left : board.nextAt) : board && board.nextAt ? board.nextAt : 0;
  if (wake) { clearTimeout(ui.backTimer); ui.backTimer = setTimeout(function () { if (ui.sub === 'back') renderOverlay(); }, wake + 30); }
  return h;
}
function openBack() { if (!Core.backInfo(run).open) return; markTip('pqMeet'); ui.evCur = null; ui.backStake = 0; ui.sub = 'back'; renderOverlay(); }
function closeBack() {
  if (Core.backInfo(run).live) return;
  if (run.practice) { clearTimeout(ui.backTimer); showTitle(); return; }   // 임시 연습 판: 닫으면 타이틀로(저장된 판은 그대로)
  ui.sub = null; OV._key = ''; renderOverlay(); ui.hudDirty = true;   // 닫으면 상점을 다시 그려 금고·살 수 있는 카드를 맞춰요
}
function backAct(r, kind) { if (!r || !r.ok) return; ui.backFx = { day: run.day, step: r.state ? r.state.step : 0, t0: performance.now(), kind: kind || '' }; ui.hudDirty = true; renderOverlay(); }
// ---------- 임시 단추(나중에 뺌): 타이틀에서 평상 놀이를 바로 해 보는 연습 판 ----------
// 메모리에만 있는 판(run.practice). 저장하지 않고(saveRun), 통계·도감·설정에 남기지 않아요. 닫으면 타이틀로, 이어하던 판은 그대로
var TEMP_GAMBLE_BUTTONS = !!(import.meta.env && import.meta.env.DEV) || /[?&]debug\b/.test(location.search);   // 개발 서버나 주소 뒤 ?debug 에서만. 배포한 판(플레이테스트)에서는 꺼져요
function startPractice(game) {
  var r = Core.newRun(Core.randomSeed(), { grade: 1, char: 'miner' });
  r.practice = true; r.phase = 'shop'; r.cash = 1000; r.record = false;
  run = r; ui.title = false; ui.save = null; resetView();
  Core.debugBackGame(run, game);
  ui.backStake = 0; ui.backAnim = null; ui.backFx = null; ui.sub = 'back';
  renderOverlay();
}
function practiceAgain() {
  if (!run || !run.practice) return;
  var game = run.backRoom && run.backRoom.game;
  run.seed = (run.seed + 7919) % 1000000007;   // 같은 밤이라도 판마다 다르게
  if (run.cash < CONFIG.backRoom.stakes[0]) run.cash = 1000;
  Core.debugBackGame(run, game);
  ui.backStake = 0; ui.backAnim = null; ui.backFx = null;
  renderOverlay();
}
// 안내서(R124): 목적과 흐름, 기본, 만난 것. 만나지 않은 것은 ???로
function guideHtml() {
  var G = TEXT.guide, seen = 0, keys = Object.keys(G.meet);
  var row = function (a, b) { return '<div class="gRow"><b>' + esc(a) + '</b><span>' + esc(b) + '</span></div>'; };
  var h = '<div class="dim" style="background:rgba(11,10,16,0.85)"></div><div class="dlg" style="width:820px;height:620px;display:flex;flex-direction:column"><h2>' + esc(G.title) + '</h2><div style="flex:1;overflow:auto;padding-right:6px">';
  h += '<h3>' + esc(G.goalH) + '</h3><div style="font-size:15px;line-height:22px;margin-bottom:10px">' + esc(G.goal) + '</div>';
  h += '<h3>' + esc(G.flowH) + '</h3>' + G.flow.map(function (f) { return row(f[0], f[1]); }).join('');
  h += '<h3 style="margin-top:12px">' + esc(G.basicH) + '</h3>' + G.basic.map(function (f) { return row(f[0], f[1]); }).join('');
  var meet = keys.map(function (k) { var M = G.meet[k], ok = tipSeen(k); if (ok) seen++; return ok ? row(M[0], M[1]) : '<div class="gRow unseen"><b>???</b><span>' + esc(G.unmet) + '</span></div>'; }).join('');
  h += '<h3 style="margin-top:12px">' + esc(G.meetH) + ' <span class="muted">' + seen + ' / ' + keys.length + '</span></h3>' + meet;
  h += '</div><div style="text-align:right;margin-top:12px"><button class="primary" id="oGuideClose">닫기</button></div></div>';
  return h;
}
function pauseHtml() {   // 일시 정지: 할 일만. 고르는 값은 모두 설정 창에
  return '<div class="dim"></div><div class="dlg pauseDlg"><h2>일시 정지</h2><div class="pauseBtns">' +
    '<button class="primary" id="oClose">계속하기</button><button id="oSettings">설정</button><button id="oGuide">안내서</button><button id="oCodex">도감</button><button id="oGiveUp">계약 포기</button><button id="oTitle">타이틀로</button></div></div>';
}
// ---------- 설정 창: 탭 다섯 개, 창 높이는 늘 같아요 ----------
var SET_TABS = [['game', '게임'], ['view', '화면'], ['sound', '소리'], ['ctrl', '조작'], ['rec', '기록']];
function volOf(k) { var v = settings.vol || {}; return v[k] == null ? ({ all: 80, music: 70, sfx: 80 })[k] : v[k]; }
var actx = null;
function blip(k) {   // 음량을 바꾸면 짧게 한 번 울려 들려줘요
  try {
    var gain = volOf('all') / 100 * volOf(k === 'music' ? 'music' : 'sfx') / 100; if (gain <= 0) return;
    actx = actx || new (window.AudioContext || window.webkitAudioContext)();
    var o = actx.createOscillator(), g = actx.createGain(), t = actx.currentTime;
    o.type = 'square'; o.frequency.value = k === 'music' ? 392 : 660;
    g.gain.setValueAtTime(0.06 * gain, t); g.gain.exponentialRampToValueAtTime(0.0001, t + 0.12);
    o.connect(g); g.connect(actx.destination); o.start(t); o.stop(t + 0.13);
  } catch (e) {}
}
function setRow(label, note, ctrl) { return '<div class="setRow"><div><div>' + label + '</div>' + (note ? '<div class="note">' + note + '</div>' : '') + '</div><div class="setCtl">' + ctrl + '</div></div>'; }
function setTg(id, on) { return '<button id="' + id + '" class="setTg' + (on ? ' on' : '') + '">' + (on ? '켬' : '끔') + '</button>'; }
function setVol(k) { return '<input type="range" min="0" max="100" step="10" data-vol="' + k + '" value="' + volOf(k) + '"><span class="px setNum">' + volOf(k) + '</span>'; }
function settingsHtml() {
  var tab = ui.setTab || 'game', b = '';
  if (tab === 'game') {
    b += run && run.tutorial && !settings.tutorialDone ? setRow('첫 계약 안내 건너뛰기', '정해진 층 대신 보통 계약으로 새로 시작합니다', '<button id="oSkipTut">건너뛰기</button>')
      : setRow('첫 계약 안내 다시 하기', '정해진 층으로 처음부터 배웁니다', '<button id="oRestartTut">다시 하기</button>');
    if (run) b += '<h3>이번 계약</h3>' + setRow(esc(Core.charOf(run).name) + ' · ' + seedLine(), '규칙 ' + (CONFIG.preset === 'v21' ? '2차 기획 v2.1' : 'v2.2 시험') + (run.daily ? ' · ' + TEXT.daily + ' ' + run.daily : ''), '<button id="oSeedCopy">' + esc(TEXT.seed.copy) + '</button>');
  } else if (tab === 'view') {
    b += setRow('화면 흔들림', '', setTg('oShake', settings.shake)) + setRow('지뢰 플래시', '지뢰가 터질 때 화면이 번쩍입니다', setTg('oFlash', settings.flash)) +
      setRow('전체 화면', '', setTg('oFull', !!document.fullscreenElement));
  } else if (tab === 'sound') {
    // 소리는 아직 없어서 자리만 보여 주고 막아 둬요(누르면 오해하니까)
    b += '<div class="soon"><div class="soonBody" inert aria-hidden="true">' +
      setRow('전체 음량', '', setVol('all')) + setRow('음악', '', setVol('music')) + setRow('효과음', '', setVol('sfx')) +
      setRow('창이 뒤에 있으면 소리 끄기', '', setTg('oBgMute', settings.bgMute !== false)) +
      '</div><div class="soonVeil"><div>소리는 아직 없습니다</div><div class="note">음악과 효과음은 나중에 들어갑니다</div></div></div>';
  } else if (tab === 'ctrl') {
    b += setRow('조준', '켜면 한 번 눌러 고르고, 한 번 더 눌러 캐거나 터뜨립니다. 끄면 한 번만 눌러도 걸어가서 캐거나 터뜨립니다', setTg('oAim', settings.aim)) +
      '<h3>키보드</h3><div class="keyGrid"><span>Esc</span><span>일시 정지, 창 닫기</span>' + (CONFIG.preset === 'v21' ? '<span>Tab</span><span>가방</span>' : '') + '<span>R</span><span>올라가기</span><span>Enter · Space</span><span>다음 화면</span><span>숫자 키</span><span>카드 고르기</span></div>';
  } else {
    b += '<div class="note" style="line-height:20px;margin-bottom:8px">' + esc(statsLine()) + (bestLine() ? '<br>' + esc(bestLine()) : '') + '<br>' + esc(playlogSummary()) + '</div>' +
      setRow('플레이 기록', '하루가 끝날 때마다 이 브라우저에 쌓입니다', '<button id="oLogGet">내려받기</button><button id="oLogClear">지우기</button>') +
      setRow('오프닝 만화', '', '<button id="oOpening">다시 보기</button>');
  }
  return '<div class="dim"></div><div class="dlg setDlg"><h2>설정</h2><div class="setTabs">' +
    SET_TABS.map(function (t) { return '<button data-settab="' + t[0] + '"' + (t[0] === tab ? ' class="on"' : '') + '>' + t[1] + '</button>'; }).join('') +
    '</div><div class="setBody">' + b + '</div><div style="text-align:right;margin-top:14px"><button class="primary" id="oSetClose">닫기</button></div></div>';
}
function closeSettings() { ui.sub = run && !ui.title && (run.phase === 'mine' || lookable()) ? 'pause' : null; renderOverlay(); }
// ---------- 타이틀(reviews/17): 켤 때 한 번 지나가요. 메뉴는 쓸 일이 생기면 하나씩 늘어요 ----------
function coachHide() {   // 판 밖(타이틀 등)으로 나가면 안내 상자·어둠·테를 걷어요. 판으로 돌아오면 coachSync가 다시 그려요
  ['coachBox', 'coachDimR', 'coachDimB', 'coachDimT', 'coachDimL', 'coachFrame', 'coachCellMark'].forEach(function (id) { var e = $(id); if (e) e.style.display = 'none'; });
  ui.coachKey = null; ui.coachWas = false;
}
function coachSkip() {   // 첫 계약 안내 건너뛰기: 첫 층 따라 하기와 이번 판의 '처음' 안내를 끝내요. 내용은 안내서에 있어요
  askConfirm(TEXT.coach.skipAsk, function () {
    run.coachStep = 'done'; run.skipTips = true; ui.evCur = null; ui.evQ = []; ui.coachKey = null; ui.coachDoneAt = 0; ui.coachPrev = null;
    if (run.taught) run.taught.chord = true;
    ui.hudDirty = true; renderOverlay();
  }, { yes: TEXT.coach.skipYes, no: TEXT.coach.skipNo });
}
function showTitle() {
  if (run) saveRun();
  coachHide();
  run = null; ui.title = true; ui.save = loadSave(); ui.sub = null; ui.opening = null;
  resetView(); clearBubbles();
  renderOverlay();
}
function saveLine(sv) {
  var r = sv.run, fv = r.d && r.d.floorsVisited && r.d.floorsVisited[r.d.floorsVisited.length - 1];
  var where = r.phase === 'mine' || r.phase === 'room' ? (fv ? '지하 ' + fv.depth + '층' : '갱 안') : r.phase === 'shop' || r.phase === 'settle' || r.phase === 'payment' ? '밤' : '아침';
  var goal = goalLine(r).replace(/<[^>]+>/g, '');
  return (r.tutorial ? '첫 계약 · ' : '') + r.day + '일째 ' + where + (r.endless ? ' · ' + TEXT.endless.tag : '') + (goal ? ' · ' + goal : '');
}
function titleHtml() {
  var sv = ui.save, st = settings.stats || {}, fresh = !settings.tutorialDone && !sv;
  var h = '<div class="title"><canvas id="titleCv" width="320" height="180"></canvas><div class="tMenu"><div class="tName px"><span class="l1">ONE CANDLE</span><span class="l2">DEEP</span></div><div class="tBoard"><i class="post l"></i><i class="post r"></i><div class="tBtns">';
  if (sv) h += '<button class="primary tBig" id="tCont">이어하기<span class="tSub">' + esc(saveLine(sv)) + '</span></button>';
  h += '<button id="tNew"' + (sv ? '' : ' class="primary tBig"') + '>' + (fresh ? '시작하기' : '새로 하기') + '</button>';
  if (st.plays || Object.keys(codex.seen).length) h += '<button id="tCodex">도감</button>';
  h += '<button id="tGuide">안내서</button><button id="tSettings">설정</button>';
  h += '</div></div></div>';
  if (TEMP_GAMBLE_BUTTONS) h += '<div class="tTemp">' + [['env', '임시: 사발 야바위'], ['match', '임시: 성냥'], ['bj', '임시: 스물하나']].map(function (g) { return '<button data-tempgame="' + g[0] + '">' + esc(g[1]) + '</button>'; }).join('') + '</div>';   // 임시 단추, 나중에 뺌(TEMP_GAMBLE_BUTTONS): 저장된 판을 건드리지 않는 평상 연습
  h += (st.plays ? '<div class="tStats">계약 ' + st.plays + '번 · 한 계약에서 가장 많이 찍은 도장 ' + (st.maxStamps || 0) + '개</div>' : '') + '</div>';
  return h;
}
function titleNew() {
  var sv = ui.save;
  function go() { if (sv) run = sv.run; startNewRun(!settings.tutorialDone); }
  if (sv) askConfirm('이어하던 계약(' + sv.run.day + '일째)을 버리고 새로 하시겠습니까? 버린 계약은 진 계약으로 셉니다.', go, { yes: '새로 하기', no: '그만두기' });
  else go();
}
// 그림: 장마 앞 밤의 갱구와 촛불 하나. 판을 하며 열린 사람들이 갱구 앞에 하나씩 늘어요
var TITLE_STARS = (function () { var a = [], q = 7; for (var i = 0; i < 46; i++) { q = (q * 1103515245 + 12345) >>> 0; var x = (q >>> 8) % 320; q = (q * 1103515245 + 12345) >>> 0; a.push([x, (q >>> 8) % 92, i]); } return a; })();
var TITLE_CLOUDS = [[6, 7, 30, 6], [44, 9, 16, 4], [61, 5, 22, 5], [118, 8, 34, 6], [150, 4, 12, 3], [203, 9, 20, 5], [222, 6, 14, 4], [281, 7, 30, 6], [316, 4, 14, 4], [24, 17, 22, 4], [97, 14, 10, 3], [139, 16, 24, 4], [258, 15, 12, 3], [301, 18, 16, 4]];   // 덩이 크기와 사이가 제각각(몰린 곳, 빈 곳)
function pxCircle(g, cx, cy, r) { for (var dy = -r; dy <= r; dy++) { var w = Math.floor(Math.sqrt(r * r - dy * dy)); g.fillRect(cx - w, cy + dy, w * 2 + 1, 1); } }
function drawTitle(now) {
  var cv = $('titleCv'); if (!cv) return;
  var g = cv.getContext('2d'), t = now / 1000, x, y, i;
  var SKY = ['#0b0a10', '#0e0c14', '#121018', '#17141e'];
  for (i = 0; i < 4; i++) rc(g, SKY[i], 0, i * 30, 320, 30);
  for (i = 1; i < 4; i++) for (x = i % 2; x < 320; x += 2) rc(g, SKY[i], x, i * 30 - 1, 1, 1);
  TITLE_STARS.forEach(function (st) { var tw = Math.sin(t * 0.7 + st[2] * 1.7) > 0.75; rc(g, tw ? '#a59fb3' : st[2] % 3 ? '#3a3542' : '#5d5868', st[0], st[1], 1, 1); });
  g.fillStyle = '#19161f'; TITLE_CLOUDS.forEach(function (c) { pxEllipse(g, c[0], c[1] + 1, c[2], c[3]); }); g.fillStyle = '#121019'; g.fillRect(0, 0, 320, 6); TITLE_CLOUDS.forEach(function (c) { pxEllipse(g, c[0], c[1], c[2], c[3]); });   // 장마 앞: 위쪽 하늘을 덮어 오는 낮은 구름(움직이지 않음)
  for (x = 0; x < 320; x++) { y = 102 + Math.round(6 * Math.sin(x / 23) + 3 * Math.sin(x / 9 + 1)); rc(g, '#141119', x, y, 1, 132 - y); }   // 먼 산
  for (x = 150; x < 320; x++) { y = x < 236 ? Math.round(132 - (x - 150) * 0.72) : Math.round(70 + (x - 236) * 0.1); rc(g, '#1f1b26', x, y, 1, 132 - y); }   // 갱구가 난 언덕
  [[176, 118], [196, 104], [268, 92], [292, 110], [304, 84], [262, 120], [184, 126]].forEach(function (q) { rc(g, '#29243a', q[0], q[1], 3, 1); rc(g, '#17141e', q[0], q[1] + 1, 3, 1); });
  rc(g, '#1d1a24', 0, 132, 320, 48); rc(g, '#2a2633', 0, 132, 320, 1);
  for (y = 136; y < 180; y += 7) { var l0 = Math.round(220 - (y - 132) * 0.5), r0 = Math.round(242 + (y - 132) * 0.5); rc(g, '#2a2018', l0 - 2, y, r0 - l0 + 5, 2); }   // 침목
  for (y = 132; y < 180; y++) { rc(g, '#3a3542', Math.round(220 - (y - 132) * 0.5), y, 1, 1); rc(g, '#3a3542', Math.round(242 + (y - 132) * 0.5), y, 1, 1); }   // 레일
  rc(g, '#0b0a10', 213, 93, 36, 39);   // 갱구 안
  rc(g, '#5a3d28', 208, 93, 5, 39); rc(g, '#3d2a1c', 212, 93, 1, 39); rc(g, '#5a3d28', 249, 93, 5, 39); rc(g, '#3d2a1c', 253, 93, 1, 39);
  rc(g, '#5a3d28', 204, 89, 26, 5); rc(g, '#5a3d28', 230, 88, 28, 5); rc(g, '#3d2a1c', 204, 93, 26, 1); rc(g, '#3d2a1c', 230, 92, 28, 1); rc(g, '#7a5538', 204, 89, 26, 1); rc(g, '#7a5538', 230, 88, 28, 1);   // 왼쪽이 한 점 처진 문틀
  for (i = 0; i < 16; i++) rc(g, i % 5 === 2 ? '#3d2a1c' : '#6b4a30', 214 + i * 2, 99 + Math.floor(i * 0.6), 2, 3);   // 입구를 막았다가 한쪽 못이 빠져 늘어진 판자
  rc(g, '#a7adbc', 215, 100, 1, 1); rc(g, '#2a2633', 245, 109, 1, 1);
  rc(g, '#7a5538', 248, 104, 1, 28);   // 촛불 쪽 기둥 안쪽만 빛을 받아요
  var fl = Math.floor(now / 90), n = Math.sin(fl * 12.9898) * 43758.5453; n -= Math.floor(n);   // 불꽃은 90 ms마다 한 번 떨려요
  var R = 50 + Math.round(n * 3 - 1);
  g.fillStyle = 'rgba(255,190,110,0.026)'; [0.62, 0.44, 0.3, 0.19].forEach(function (k) { pxCircle(g, 228, 118, Math.round(R * k)); });   // 불꽃 둘레는 작게 몇 겹
  g.fillStyle = 'rgba(255,190,110,0.03)'; [[R + 22, 10], [R, 7], [R - 18, 5]].forEach(function (e) { pxEllipse(g, 224, 134, e[0], e[1]); });   // 빛은 땅에 낮고 길게 깔려요(레일을 따라 앞으로)
  var oc = openChars();   // 앞줄 다섯(갱구 쪽부터), 뒷줄 다섯(조금 높이, 사이사이)
  var JIT = [[0, 0], [-2, 1], [1, 0], [-3, 1], [2, 0], [0, 1], [-1, 0], [3, 1], [-2, 0], [1, 1]];   // 줄을 맞춰 서지 않아요: 사이와 발 자리가 한두 점씩 달라요
  oc.forEach(function (id, k) { if (k < 5) return; var sp = SPR.minerBy[id]; if (sp) g.drawImage(sp, 184 - (k - 5) * 24 + JIT[k][0], 127 - sp.height + 2 - JIT[k][1]); });
  oc.forEach(function (id, k) { if (k >= 5) return; var sp = SPR.minerBy[id]; if (sp) g.drawImage(sp, 194 - k * 24 + JIT[k][0], 133 - sp.height + 2 + JIT[k][1]); });
  rc(g, '#34303f', 222, 128, 12, 4); rc(g, '#2a2633', 222, 131, 12, 1);   // 받침돌
  rc(g, '#efe7d6', 227, 121, 3, 7); rc(g, '#c9c3d6', 229, 121, 1, 7); rc(g, '#1a120b', 228, 120, 1, 1);
  var hgt = n > 0.66 ? 5 : n > 0.33 ? 4 : 3;
  rc(g, '#ff8a3d', 227, 120 - hgt, 3, hgt); rc(g, '#ffd25a', 228, 119 - hgt, 1, hgt); if (n > 0.5) rc(g, '#ff8a3d', 228, 118 - hgt, 1, 1);
  for (i = 0; i < 6; i++) { var ph = (t * 0.12 + i * 0.167) % 1; rc(g, 'rgba(255,210,90,' + (0.7 * (1 - ph)).toFixed(2) + ')', 228 + Math.round(Math.sin(t * 0.8 + i * 2.1) * 5), Math.round(113 - ph * 46), 1, 1); }   // 떠오르는 불티
}
// ---------- 오프닝 3컷 만화(R52, 02 6.12). 시안 A 팔레트의 단순한 픽셀 그림 ----------
function openingHtml() {
  var k = ui.opening, h = '<div class="dim" style="background:#0b0a10"></div><div class="dlg" style="width:1010px;border:none;background:transparent"><div style="display:flex;gap:16px;justify-content:center">';
  TEXT.opening.forEach(function (o, i) {
    var on = i <= k;
    h += '<div style="width:312px;opacity:' + (on ? 1 : 0.12) + ';transition:opacity 0.4s"><canvas class="opCv" data-i="' + i + '" width="156" height="117" style="width:312px;height:234px;image-rendering:pixelated;border:3px solid #34303f;display:block"></canvas>' +
      '<div style="min-height:72px;margin-top:8px;font-size:15px;line-height:22px;color:#f1ece2">' + (on ? (o.who ? '<b class="acc">' + esc(o.who) + '</b>: "' + esc(o.cap) + '"' : esc(o.cap)) : '') + '</div></div>';
  });
  h += '</div><div style="display:flex;justify-content:space-between;margin-top:10px"><span style="display:flex;gap:8px"><button id="oOpSkip">건너뛰기</button>' + '' + '</span><button class="primary" id="oOpNext">' + (k >= 2 ? '시작하기' : '다음') + '</button></div></div>';
  return h;
}
function drawOpening() {
  var cs = OV.querySelectorAll('.opCv');
  for (var i = 0; i < cs.length; i++) { var g = cs[i].getContext('2d'); g.imageSmoothingEnabled = false; OPENING_ART[i](g); }
}
function rc(g, c, x, y, w, h) { g.fillStyle = c; g.fillRect(x, y, w, h); }
function opPerson(g, x, y, coat, hat) {   // 작은 사람(머리 4, 몸 6×9)
  rc(g, '#e8c9a0', x + 1, y, 4, 4); if (hat) rc(g, hat, x, y - 1, 6, 2);
  rc(g, coat, x, y + 4, 6, 9); rc(g, '#1d1a24', x + 1, y + 13, 2, 4); rc(g, '#1d1a24', x + 4, y + 13, 2, 4);
}
// 오프닝 3컷(156×117, 화면에 2배): 캐릭터와 같은 점 크기. 1 비 오는 폐광 마을 골목의 헐값 전단, 2 비 오는 밤 달못 중개소의 권리증, 3 장마 구름 아래 갱구(02 3장, reviews/27 4장)
function opGlow(g, cx, cy, r, col) { [1, 0.75, 0.5].forEach(function (k, i) { g.fillStyle = col.replace('A', (0.05 + i * 0.03).toFixed(2)); pxCircle(g, cx, cy, Math.round(r * k)); }); }
function pxEllipse(g, cx, cy, rx, ry) { for (var dy = -ry; dy <= ry; dy++) { var w = Math.floor(rx * Math.sqrt(1 - (dy * dy) / (ry * ry))); g.fillRect(cx - w, cy + dy, w * 2 + 1, 1); } }
function opCloud(g, puffs, col, edge) {   // 납작한 덩이를 겹친 낮은 구름 [x, y, 가로 반지름, 세로 반지름]. edge가 있으면 아랫단에 한 줄 밝게(먼 번개가 비침)
  if (edge) { g.fillStyle = edge; puffs.forEach(function (p) { pxEllipse(g, p[0], p[1] + 1, p[2], p[3]); }); }
  g.fillStyle = col; puffs.forEach(function (p) { pxEllipse(g, p[0], p[1], p[2], p[3]); });
}
function opRain(g, x0, y0, w, h, n, col, len, seed) { var q = seed || 11; g.fillStyle = col; for (var i = 0; i < n; i++) { q = (q * 1103515245 + 12345) >>> 0; var l = (len || 4) - ((q >>> 4) % 3 === 0 ? 1 : 0) + ((q >>> 6) % 5 === 0 ? 1 : 0); g.fillRect(x0 + (q >>> 8) % w, y0 + (q >>> 18) % h, 1, l); } }   // 빗줄기(곧게 내리는 1점 줄, 길이가 조금씩 달라요. 자리는 늘 같음)
function opSpr(g, sp, x, y, flip) { if (!sp) return; if (flip) { g.save(); g.translate(x + sp.width, y); g.scale(-1, 1); g.drawImage(sp, 0, 0); g.restore(); } else g.drawImage(sp, x, y); }
function opCone(g, x, y0, y1, w0, w1, lean, col) {   // 갓 아래로 떨어지는 빛: 두 점 줄마다 넓어지는 사다리꼴(lean만큼 옆으로 기울어요)
  g.fillStyle = col;
  for (var y = y0; y < y1; y += 2) { var k = (y - y0) / Math.max(1, y1 - y0), half = Math.round(w0 + (w1 - w0) * k), cx = x + Math.round(lean * k); g.fillRect(cx - half, y, half * 2, 2); }
}
function opTilt(g, x, y, w, h, step, draw) {   // 조금 기운 물건: 따로 그린 뒤 세로줄마다 step 점에 한 점씩 내려 붙여요
  var cv = document.createElement('canvas'); cv.width = w; cv.height = h; draw(cv.getContext('2d'));
  for (var c = 0; c < w; c++) g.drawImage(cv, c, 0, 1, h, x + c, y + Math.floor(c / step), 1, h);
}
var OPENING_ART = [
  function (g) {   // 1: 비 오는 밤 폐광 마을 골목. 게시판 전단 사이 한 장만 곡괭이 그림과 한 자리 값. 주인공이 그 앞에 섰다
    rc(g, '#100e15', 0, 0, 156, 117);
    for (var y = 0; y < 92; y += 8) for (var x = (y / 8) % 2 ? -8 : 0; x < 156; x += 16) { var bh = ((x + 8) * 7 + y * 3) % 23; rc(g, bh === 4 ? '#15121a' : bh === 11 ? '#1e1a24' : '#1a1720', x + 1, y + 1, 14, 6); if (bh !== 4) rc(g, '#211d29', x + 1, y + 1, 14, 1); }   // 벽돌(몇 장은 빠지거나 색이 달라요)
    rc(g, '#0d0b12', 97, 17, 4, 2); rc(g, '#0d0b12', 99, 19, 2, 3); rc(g, '#0d0b12', 100, 22, 3, 1);   // 벽돌 틈 금
    rc(g, '#1d1a24', 0, 92, 156, 25); rc(g, '#2a2633', 0, 92, 156, 2);   // 젖은 길
    rc(g, '#16131c', 6, 100, 22, 2); rc(g, '#16131c', 40, 108, 30, 2); rc(g, '#16131c', 88, 103, 14, 1);   // 물웅덩이
    // 가로등: 갓 아래로만 빛이 떨어지고, 젖은 길에 길게 비쳐요
    opCone(g, 136, 22, 92, 3, 17, -4, 'rgba(255,200,120,0.045)'); opCone(g, 136, 22, 92, 2, 8, -4, 'rgba(255,200,120,0.04)');
    g.fillStyle = 'rgba(255,200,120,0.08)'; pxEllipse(g, 132, 95, 24, 2);
    for (var i = 0; i < 11; i++) rc(g, 'rgba(255,210,140,0.11)', 127 + ((i * 5) % 7) - 3, 96 + i * 2, 9 - (i % 4) * 2, 1);   // 물그림자(길게)
    rc(g, '#3a3542', 136, 18, 2, 74); rc(g, '#5d5868', 129, 16, 13, 3); rc(g, '#5d5868', 130, 19, 2, 1); rc(g, '#ffd25a', 133, 19, 6, 2); rc(g, '#fff4c2', 135, 19, 2, 1);   // 가로등
    rc(g, '#0b0a10', 14, 14, 82, 58); rc(g, '#5a3d28', 16, 16, 78, 54); rc(g, '#3d2a1c', 19, 19, 72, 48);   // 게시판
    rc(g, '#2e2018', 40, 72, 2, 9); rc(g, '#2e2018', 41, 81, 1, 6); rc(g, '#2e2018', 68, 72, 1, 5);   // 게시판 아래 빗물 얼룩
    // 잿빛 전단들: 크기와 자리가 제각각, 한 장은 기울었고 한 장은 반쯤 찢겨 나갔어요
    [[21, 22, '#8a8496', 14, 18], [37, 20, '#a59fb3', 15, 17], [72, 21, '#a59fb3', 13, 16], [21, 44, '#a59fb3', 15, 19], [71, 46, '#8a8496', 14, 12]].forEach(function (q) { rc(g, q[2], q[0], q[1], q[3], q[4]); for (var k = 0; k < Math.floor(q[4] / 4); k++) rc(g, '#5d5868', q[0] + 2, q[1] + 4 + k * 3, q[3] - 5 - (k % 2) * 3, 1); rc(g, '#c4432b', q[0] + 6, q[1] - 1, 2, 2); });
    opTilt(g, 55, 23, 14, 17, 7, function (t) { rc(t, '#7c7889', 0, 0, 14, 15); rc(t, '#5d5868', 2, 4, 9, 1); rc(t, '#5d5868', 2, 8, 6, 1); rc(t, '#5d5868', 2, 11, 8, 1); });   // 기운 전단
    rc(g, '#c4432b', 60, 22, 2, 2);
    rc(g, '#3d2a1c', 71, 57, 3, 1); rc(g, '#3d2a1c', 74, 56, 3, 2); rc(g, '#3d2a1c', 79, 55, 6, 3);   // 찢겨 나간 아래쪽(들쭉날쭉)
    rc(g, '#efe7d6', 39, 41, 17, 23); rc(g, '#c9c0ad', 54, 41, 2, 23); rc(g, '#c4432b', 41, 43, 13, 3);   // 헐값 전단(혼자 흰 종이)
    rc(g, '#8a8496', 43, 49, 1, 1); rc(g, '#5d5868', 44, 48, 1, 1); rc(g, '#5d5868', 45, 47, 5, 1); rc(g, '#5d5868', 50, 48, 1, 1); rc(g, '#8a8496', 51, 49, 1, 1);   // 곡괭이 날
    rc(g, '#3a3542', 46, 48, 3, 1); rc(g, '#80583a', 47, 49, 1, 6);   // 곡괭이 자루
    rc(g, '#5d5868', 41, 56, 13, 1); rc(g, '#c4432b', 44, 59, 6, 3); rc(g, '#efe7d6', 46, 59, 1, 3);   // 값 한 자리
    rc(g, '#ffd25a', 46, 40, 2, 2);   // 압정
    rc(g, '#6e6a7a', 60, 104, 12, 3); rc(g, '#5d5868', 62, 105, 6, 1); rc(g, '#4a4656', 70, 106, 3, 1); rc(g, '#2a2633', 60, 107, 12, 1);   // 떨어져 젖은 전단 한 장
    opSpr(g, SPR.minerBy.miner, 96, 70);   // 주인공(뒤에서 비를 맞으며)
    opRain(g, 0, 0, 156, 100, 64, 'rgba(165,159,179,0.42)', 4, 29);   // 비
  },
  function (g) {   // 2: 달못 중개소. 창밖 먹구름과 비, 책상 위 권리증(빈 도장 칸), 구 실장이 손바닥으로 권한다
    rc(g, '#211812', 0, 0, 156, 117);
    [9, 18, 30, 39, 51, 61].forEach(function (y, k) { rc(g, '#1b130e', 0, y, 156, 1); if (k % 2) rc(g, '#1b130e', 40 + k * 13, y - 9, 1, 9); });   // 벽 판자(폭이 제각각)
    rc(g, '#1a120d', 104, 46, 3, 12); rc(g, '#1a120d', 105, 58, 2, 5); rc(g, '#1a120d', 131, 46, 2, 7);   // 창 아래로 샌 빗물 얼룩
    rc(g, '#0b0a10', 100, 8, 44, 36); rc(g, '#121018', 102, 10, 40, 32);   // 창
    g.save(); g.beginPath(); g.rect(102, 10, 40, 32); g.clip();
    rc(g, '#17141e', 102, 30, 40, 12);   // 먼 하늘(구름 밑이 조금 밝음)
    rc(g, '#24202d', 102, 10, 40, 4); opCloud(g, [[103, 14, 7, 3], [117, 15, 11, 4], [139, 13, 8, 3]], '#24202d');
    opCloud(g, [[101, 21, 10, 3], [113, 23, 6, 3], [129, 20, 11, 4], [144, 23, 6, 2]], '#34303f', '#4a4558');   // 먹구름(아랫단에 마을 불빛이 조금 비침)
    rc(g, '#0e0c14', 102, 36, 40, 6); [[102, 34, 5], [108, 35, 3], [112, 33, 6], [120, 35, 4], [126, 34, 7], [135, 36, 3], [139, 33, 3]].forEach(function (r) { rc(g, '#0e0c14', r[0], r[1], r[2], 2); });   // 건너편 지붕들
    opRain(g, 102, 24, 40, 18, 22, 'rgba(165,159,179,0.5)', 3);   // 비
    g.restore();
    rc(g, '#5a3d28', 121, 10, 2, 32); rc(g, '#5a3d28', 102, 25, 40, 2);   // 창살
    rc(g, 'rgba(165,159,179,0.55)', 108, 14, 1, 2); rc(g, 'rgba(165,159,179,0.55)', 130, 31, 1, 3); rc(g, 'rgba(165,159,179,0.55)', 137, 16, 1, 2);   // 유리에 맺힌 빗방울
    rc(g, '#6b4426', 98, 44, 48, 2);   // 창턱
    opTilt(g, 10, 13, 30, 38, 11, function (t) {   // 벽 액자: 시세표(못 하나에 걸려 조금 기울었어요)
      rc(t, '#3a3542', 0, 1, 30, 36); rc(t, '#efe7d6', 3, 4, 24, 2); rc(t, '#efe7d6', 3, 9, 20, 1); rc(t, '#efe7d6', 3, 13, 22, 1);
      rc(t, '#c4432b', 3, 17, 4, 14); rc(t, '#c4432b', 9, 23, 4, 8); rc(t, '#f2c14e', 15, 20, 4, 11); rc(t, '#c4432b', 21, 27, 4, 4);
    });
    rc(g, '#a7adbc', 24, 12, 1, 1);   // 못
    opSpr(g, SPR.broker, 62, 30);   // 구 실장
    // 책상 등: 초록 갓 아래로만 빛이 떨어져 책상 위에 밝은 자리를 만들어요
    opCone(g, 28, 57, 66, 6, 17, 2, 'rgba(255,220,150,0.13)'); opCone(g, 28, 57, 66, 4, 9, 2, 'rgba(255,220,150,0.12)');
    rc(g, '#2a2633', 26, 56, 2, 10); rc(g, '#2e6a3a', 20, 52, 16, 5); rc(g, '#3f8a4a', 21, 52, 6, 1); rc(g, '#ffd25a', 22, 57, 12, 1);
    rc(g, '#0b0a10', 0, 64, 156, 2); rc(g, '#8a5a3a', 0, 66, 156, 5); rc(g, '#6b4426', 0, 71, 156, 46); [0, 21, 58, 77, 112, 139].forEach(function (x) { rc(g, '#5a3a22', x, 71, 1, 46); });   // 책상(판자 폭이 제각각)
    rc(g, '#a8784a', 11, 66, 36, 5); rc(g, '#c9955e', 17, 66, 22, 2); rc(g, '#7a5232', 11, 71, 36, 3);   // 등 아래 밝은 자리
    rc(g, '#7a4e30', 3, 80, 6, 1); rc(g, '#7a4e30', 128, 96, 7, 1); rc(g, '#7a4e30', 26, 104, 4, 1); rc(g, '#7a4e30', 30, 105, 3, 1);   // 긁힌 자국
    rc(g, '#5a3a22', 136, 77, 6, 1); rc(g, '#5a3a22', 135, 78, 1, 3); rc(g, '#5a3a22', 142, 78, 1, 3); rc(g, '#5a3a22', 136, 81, 6, 1);   // 찻잔 자국
    rc(g, '#c9c0ad', 4, 88, 22, 14); rc(g, '#e9dfc8', 6, 86, 22, 14); rc(g, '#8a8496', 9, 89, 14, 1); rc(g, '#8a8496', 9, 92, 10, 1);   // 비뚤게 쌓인 서류
    rc(g, '#0b0a10', 38, 74, 80, 34); rc(g, '#e9dfc8', 39, 75, 78, 32); rc(g, '#3a3542', 45, 79, 40, 2); rc(g, '#8a8496', 45, 84, 60, 1);   // 권리증
    rc(g, '#6b4426', 114, 74, 4, 1); rc(g, '#6b4426', 115, 75, 3, 1); rc(g, '#6b4426', 116, 76, 2, 1); rc(g, '#c9c0ad', 113, 75, 1, 1); rc(g, '#c9c0ad', 113, 76, 2, 1); rc(g, '#c9c0ad', 114, 77, 2, 1);   // 접힌 귀퉁이
    for (var k = 0; k < 5; k++) { var cx = 52 + k * 13; g.fillStyle = '#b8322a'; pxCircle(g, cx, 97, 5); g.fillStyle = '#e9dfc8'; pxCircle(g, cx, 97, 4); }   // 빈 도장 칸 다섯
    rc(g, '#f0c39a', 84, 66, 8, 4); rc(g, '#c9936a', 84, 69, 8, 1);   // 권하는 손
    rc(g, '#1a1420', 120, 86, 2, 18); rc(g, '#c4432b', 119, 82, 4, 5);   // 도장
  },
  function (g) {   // 3: 장마 구름 아래 갱구. 멀리 빗줄기와 번개 한 줄기. 촛불 하나를 든 주인공이 들어가고, 옆에서 곽 씨가 손을 든다
    var SKY = ['#0e0c14', '#121018', '#17141e', '#1d1a26'];
    rc(g, SKY[3], 0, 0, 156, 117); for (var i = 0; i < 4; i++) rc(g, SKY[i], 0, i * 16, 156, 16);
    opRain(g, 2, 30, 44, 34, 24, 'rgba(110,104,128,0.35)', 5, 17);   // 먼 산 위로 벌써 내리는 비
    opGlow(g, 128, 40, 14, 'rgba(201,195,214,A)');
    [[124, 30], [126, 33], [125, 36], [127, 38], [129, 41], [128, 44], [130, 47], [131, 50], [130, 53]].forEach(function (q, k) { rc(g, '#e9e4f5', q[0], q[1], 1, 3); if (k === 4) rc(g, '#a59fb3', q[0] + 1, q[1] + 1, 2, 1); });   // 먼 번개 한 줄기
    rc(g, '#15121c', 0, 0, 156, 8); opCloud(g, [[5, 9, 12, 4], [31, 10, 21, 6], [70, 8, 12, 4], [97, 10, 24, 6], [146, 9, 14, 5]], '#15121c');   // 낮게 깔린 장마 구름 세 겹(덩이 크기와 사이가 제각각)
    opCloud(g, [[-4, 20, 12, 5], [19, 22, 19, 6], [52, 19, 10, 4], [79, 22, 20, 6], [111, 21, 11, 4], [132, 20, 9, 4], [151, 22, 15, 5]], '#1d1a25', '#262230');
    opCloud(g, [[7, 30, 16, 4], [41, 32, 9, 3], [58, 29, 14, 4], [92, 31, 10, 3]], '#25212e', '#2f2b3a');
    opCloud(g, [[116, 31, 13, 4], [145, 32, 11, 3]], '#25212e', '#4a4558');   // 번개 쪽 아랫단은 밝게
    for (var x = 0; x < 156; x++) { var y = 60 + Math.round(5 * Math.sin(x / 17) + 3 * Math.sin(x / 7 + 2)); rc(g, '#15121b', x, y, 1, 117 - y); }   // 산(구름 밑 하늘보다 어둡게)
    rc(g, '#211d29', 0, 92, 156, 25); rc(g, '#2a2633', 0, 92, 156, 1);
    // 촛불 빛: 불꽃 둘레는 작게, 땅에는 앞으로 길게 깔려요
    g.fillStyle = 'rgba(255,190,110,0.06)'; pxEllipse(g, 74, 97, 32, 5); g.fillStyle = 'rgba(255,190,110,0.05)'; pxEllipse(g, 74, 96, 18, 3);
    [96, 101, 107, 111, 116].forEach(function (y, k) { var l0 = Math.round(62 - (y - 92) * 0.4), r0 = Math.round(80 + (y - 92) * 0.4); if (k === 2) { rc(g, '#2a2018', l0 - 2, y, 8, 2); rc(g, '#2a2018', l0 + 9, y + 1, r0 - l0 - 6, 2); } else rc(g, '#2a2018', l0 - 2, y, r0 - l0 + 5, 2); });   // 침목(사이가 제각각, 하나는 부러짐)
    for (y = 92; y < 117; y++) { rc(g, '#3a3542', Math.round(62 - (y - 92) * 0.4), y, 1, 1); rc(g, '#3a3542', Math.round(80 + (y - 92) * 0.4), y, 1, 1); }   // 레일
    rc(g, '#0b0a10', 50, 52, 42, 40); rc(g, '#5a3d28', 44, 50, 6, 42); rc(g, '#3d2a1c', 48, 50, 2, 42); rc(g, '#5a3d28', 92, 50, 6, 42); rc(g, '#3d2a1c', 96, 50, 2, 42);
    rc(g, '#7a5538', 40, 47, 30, 5); rc(g, '#7a5538', 70, 46, 32, 5); rc(g, '#3d2a1c', 40, 51, 30, 1); rc(g, '#3d2a1c', 70, 50, 32, 1); rc(g, '#3d2a1c', 69, 47, 1, 4);   // 갱구(문틀 들보가 이어 붙인 두 토막)
    rc(g, '#8a5f3a', 91, 58, 1, 34);   // 촛불 쪽 기둥 안쪽만 빛을 받아요
    for (i = 0; i < 12; i++) rc(g, i % 4 === 1 ? '#3d2a1c' : '#6b4a30', 52 + i * 3, 56 + Math.floor(i * 0.9), 3, 2);   // 입구에 박았다가 한쪽이 늘어진 판자
    g.fillStyle = 'rgba(255,190,110,0.05)'; pxCircle(g, 80, 72, 12); g.fillStyle = 'rgba(255,190,110,0.06)'; pxCircle(g, 80, 72, 6);   // 불꽃 둘레(작게)
    opSpr(g, SPR.minerBy.miner, 58, 68);   // 주인공
    rc(g, '#efe7d6', 80, 74, 2, 5); rc(g, '#ff8a3d', 80, 71, 2, 3); rc(g, '#ffd25a', 80, 70, 1, 2);   // 촛불 하나
    rc(g, '#5a3d28', 118, 88, 18, 6); rc(g, '#3d2a1c', 118, 93, 18, 1); rc(g, '#3d2a1c', 126, 88, 1, 5); rc(g, '#a7adbc', 120, 89, 1, 1); rc(g, '#4a3020', 132, 88, 4, 1);   // 나무 궤짝(널 이음매, 못, 깨진 모서리)
    opSpr(g, SPR.kwak, 114, 66, true);   // 곽 씨(갱구 쪽을 본다)
  }
];
// 첫 판: 만화 뒤 곧장 판으로 들어갔으니, 첫 밤 정산 뒤 구 실장이 권리증을 건네요. 첫 도장만 또렷하게
function deedLateHtml() {
  return '<div class="dim" style="background:#14121a"></div><div class="dlg" style="width:640px"><div class="quote">중개인 구 실장: "' + esc(TEXT.firstRun.deedHand) + '"</div>' + deedHtml(0, false, true) +
    '<div class="note" style="margin-top:8px">' + esc(TEXT.firstRun.more) + '</div><div style="text-align:right;margin-top:12px"><button class="primary" id="oDeedTake">' + esc(TEXT.firstRun.deedTake) + '</button></div></div>';
}
function deedTake() { if (!run.deedLater || run.deedHanded) return; run.deedHanded = true; ui.shownAt = performance.now(); renderOverlay(); ui.hudDirty = true; }
function openingNext() { if (ui.opening == null) return; if (ui.opening >= 2) openingEnd(); else { ui.opening++; renderOverlay(); } }
function openingEnd() { var first = !settings.openingSeen; ui.opening = null; if (first) { settings.openingSeen = true; saveSettings(); } ui.shownAt = performance.now() - 2000;
  if (first && run.tutorial && run.phase === 'deed' && run.day === 1) { run.deedLater = true; beginDay(); return; }   // 첫 판은 만화 뒤 곧장 지하 1층. 권리증은 첫 밤에(reviews/16)
  renderOverlay(); ui.hudDirty = true; }
// 달력: 한 줄이 도장 하나까지의 날들이에요. 지난날은 번 돈, 오늘은 금빛, 도장 날은 동그라미(찍으면 붉은 도장)
var RAIN_CV = null;   // 달력의 장마 날 표시: 작은 비구름(7×6, 2배)
function rainMark() {
  if (!RAIN_CV) RAIN_CV = mkSprite(['..cc...', '.cCCcc.', 'cCcccc.', '.ccccc.', '.d.d.d.', 'd.d.d..'], { c: '#8a8496', C: '#a59fb3', d: '#6f8fb0' });
  return '<img class="pix rain" width="14" height="12" src="' + sprUrl('ui.rainMark', RAIN_CV) + '" alt="장마">';
}
function calHtml() {
  var P = Core.payments(run), S = CONFIG.stages, names = Core.stampNames(run), G = Core.goalInfo(run), start = 1, rows = '';
  var rainDay = CONFIG.payments[CONFIG.payments.length - 1].day;   // 마지막 도장 날 = 장마가 오는 날(끝없는 갱의 도장은 그 뒤)
  var incOf = {}; run.history.forEach(function (x) { incOf[x.day] = x; });
  P.forEach(function (p, i) {
    var cells = '';
    for (var day = start; day <= p.day; day++) {
      var past = day < run.day, today = day === run.day, sd = day === p.day, done = sd && i < run.stamps, hx = incOf[day];
      var cls = 'cday' + (past ? ' past' : '') + (today ? ' today' : '') + (sd ? ' stampDay' : '') + (done ? ' stamped' : '');
      var inner = '<span class="n px">' + day + '</span>' + (day === rainDay ? rainMark() : '');   // 칸 구석에 겹쳐 그려 칸 크기는 그대로
      if (hx) inner += hx.collapsed ? '<span class="inc bad">쓰러짐</span>' : '<span class="inc">+' + fmt(hx.income) + '</span>';
      else if (today) inner += '<span class="inc" style="color:#ffd25a">오늘</span>';
      cells += '<div class="' + cls + '">' + inner + '</div>';
    }
    var a = S[Math.min(i, S.length - 1)], b = S[Math.min(i + 1, S.length - 1)], fx = [], isNext = i === run.stamps;   // 풀이는 다음 도장 줄에만(줄마다 같은 말을 되풀이하지 않아요)
    if (i === P.length - 1) fx.push('금고에 남은 돈이 이번 계약 점수입니다');
    else {
      if (b.valueMul !== a.valueMul) fx.push('다음 날부터 캔 값이 ×' + b.valueMul + '로 오릅니다');
      if (b.rowShift > a.rowShift) fx.push('다음 날부터 갱이 한 층 깊어집니다');
      if (CONFIG.features.stampReward) fx.push('도장 선물을 하나 고릅니다');
    }
    var ck = CONFIG.chunks && CONFIG.chunks[p.day];
    if (ck) fx.push('그날 지하 ' + ck.depth + '층에 큰 덩이가 묻힙니다');
    var st = i < run.stamps ? '<span class="muted">찍었습니다</span>'   // 지난 일은 흐리게. 빨강은 '모자랍니다' 경고에만
      : (G && G.day === p.day ? (G.left > 0 ? '<span class="warnTxt">' + fmt(G.left) + ' 모자랍니다</span>' : '<span class="acc">채웠습니다</span>') : '');
    rows += '<div class="calRow">' + cells + '<div class="calSide"><span class="amt">' + esc(names[i] || ('도장 ' + (i + 1))) + ' ' + fmt(p.amount) + '</span> · ' + p.day + '일째' + (st ? ' · ' + st : '') +
      '<div class="note">' + (isNext ? esc(fx.join(' · ')) : '') + '</div></div></div>';
    start = p.day + 1;
  });
  return '<div class="dim" id="oCalDim"></div><div class="dlg" style="width:760px"><div style="display:flex;align-items:baseline;gap:12px"><h2>달력</h2></div>' +
    '<div class="note" style="margin-bottom:4px">동그라미 날 밤에 금고에서 도장 값을 냅니다.</div>' + rows +
    '<div style="text-align:right;margin-top:12px"><button class="primary" id="oClose">닫기</button></div></div>';
}
function bagHtml() {
  var d = run.d, f = d && d.floor;
  var h = '<div class="dim" style="background:rgba(11,10,16,0.75)"></div><div class="dlg" style="width:620px"><h2>가방</h2>';
  if (f) h += '<h3>표지판</h3><div><b>' + RULES[f.rule].name + '</b> · ' + esc(RULES[f.rule].sign) + '<br><span class="note">' + esc(RULES[f.rule].help) + '</span></div>';
  if (run.gang) h += '<h3>오늘 갱 상태</h3><div>' + esc(run.gang.name) + ' · ' + esc(run.gang.desc) + '</div>';
  if (d && d.mutations.length) h += '<h3>오늘 광산 변덕</h3>' + d.mutations.map(function (m) { return '<div>' + MUTATIONS[m].name + ' · ' + MUTATIONS[m].today + '</div>'; }).join('');
  if (run.order) h += '<h3>주문</h3><div>' + esc(Core.ORDER_BY_ID[run.order.id].text) + ' (' + Math.min(run.order.prog, Core.ORDER_BY_ID[run.order.id].goal) + '/' + Core.ORDER_BY_ID[run.order.id].goal + ')</div>';
  h += '<h3>가진 도구</h3>' + (run.owned.length ? run.owned.map(function (id) { var t = Core.TOOL_BY_ID[id]; return '<div style="font-size:14px;margin:3px 0"><b>' + t.name + '</b> <span class="note">' + esc(t.desc) + '</span></div>'; }).join('') : '<div class="note">없습니다</div>');
  return h + '<div style="text-align:right;margin-top:12px"><button class="primary" id="oClose">닫기</button></div></div>';
}
function ovAll(sel) { return document.querySelectorAll('#ov ' + sel + ', #look ' + sel); }   // 장면 층과 보기 창 층을 함께
function bindOverlay() {
  if (!OV._coachBound) { OV._coachBound = true; OV.addEventListener('click', screenCoachClick, true); }
  try { screenCoachDecorate(); } catch (err) { console.error(err); }   // 안내가 잘못돼도 단추는 묶여야 해요
  function on(id, fn) { var e = document.getElementById(id); if (e) e.onclick = function (ev) { ev.stopPropagation(); fn(); }; }
  on('oGoDeed', function () { if (setupCan()) deedGo(); }); on('oSkipTut', function () { settings.tutorialDone = true; saveSettings(); startNewRun(false); });
  on('oGoBoard', boardGo);
  on('oGo', function () { forkGo(ui.sel); }); on('oStay', function () { ui.sub = null; renderOverlay(); });
  on('oHp', function () { Core.springChoose(run, 'hp'); afterAction(); }); on('oCd', function () { Core.springChoose(run, 'candle'); afterAction(); });
  on('oNext', settleNext); on('oPay', payNext);
  on('oReroll', function () { Core.reroll(run); renderOverlay(); ui.hudDirty = true; });
  on('oPayOff', function () { var I = Core.payOffInfo(run); if (!I || !I.ok) return; askConfirm('남은 도장 ' + I.count + '개 값 ' + fmt(I.total) + '을 지금 모두 내고 계약을 끝내시겠습니까? 남은 ' + I.daysLeft + '일은 캐지 않습니다.', function () { if (Core.payOff(run).ok) { ui.shownAt = performance.now(); ui.hudDirty = true; renderOverlay(); } }, { yes: '모두 찍기', no: '더 캐기' }); });
  on('oDay', goNextDay); on('oBackDoor', openBack); on('oBackLeave', closeBack); on('oBackAgain', practiceAgain);
  ovAll('[data-pqtab]').forEach(function (b) { b.onclick = function (e) { e.stopPropagation(); if (b.getAttribute('data-pqtab') === 'pq') { if (ui.sub !== 'back') openBack(); } else if (ui.sub === 'back') closeBack(); }; });   // 상점 탭 줄(R171)
  ovAll('[data-stake]').forEach(function (b) { b.onclick = function (e) { e.stopPropagation(); ui.backStake = Core.backStakeAdd(run, ui.backStake || 0, +b.getAttribute('data-stake')); renderOverlay(); }; });
  on('oBackReset', function () { ui.backStake = 0; renderOverlay(); });
  on('oBackBet', function () { var r = Core.backStart(run, ui.backStake || 0); if (!r.ok) return; ui.backStake = 0; ui.backAnim = { day: run.day, t0: performance.now(), game: r.state.game }; backAct(r); });
  ovAll('[data-env]').forEach(function (b) { b.onclick = function (e) { e.stopPropagation(); if (backEnvAnimLeft() > 0) return; backAct(Core.backEnvPick(run, +b.getAttribute('data-env'))); }; });
  ovAll('[data-match]').forEach(function (b) { b.onclick = function (e) { e.stopPropagation(); if (matchAnimLeft(run.backRoom) > 0) return; backAct(Core.backMatchDraw(run, +b.getAttribute('data-match')), 'draw'); }; });
  on('oBackTake', function () { backAct(Core.backMatchTake(run), 'take'); });
  on('oBackHit', function () { backAct(Core.backBjHit(run)); }); on('oBackStand', function () { backAct(Core.backBjStand(run)); });
  if (!LOOK._tipBound) { LOOK._tipBound = true; LOOK.addEventListener('click', lookTipClick, true); }
  on('oLeave', function () { Core.leaveRoom(run); afterAction(); });
  on('oService', function () { Core.merchantService(run); drainFx(); renderOverlay(); });
  on('oAgain', function () { startNewRun(false, { grade: run.grade, daily: !!run.daily }); });
  on('oNextGrade', function () { startNewRun(false, { grade: (run.grade || 1) + 1 }); });
  on('oEndless', function () { if (Core.continueEndless(run).ok) { ui.shownAt = performance.now(); renderOverlay(); ui.hudDirty = true; } });
  on('oSeedCopy', function () { copySeed(this); });
  on('oSeed', function () { var sv = Core.parseSeed(($('seedIn') || {}).value); startNewRun(false, { seed: sv, grade: run.grade }); });
  on('oGiftCash', function () { giftGo(-1); });
  ovAll('[data-char]').forEach(function (b) { b.onclick = function (e) { e.stopPropagation(); if (!run || run.phase !== 'deed' || run.d) return; var id = b.getAttribute('data-char');
    if (!charOpen(id)) { ui.peekChar = id; renderOverlay(); return; }   // 잠긴 사람은 여는 조건만 보여 줘요
    ui.peekChar = null; ui.peekGrade = null; run.char = id; settings.char = id; saveSettings();
    if (!run.daily && (run.grade || 1) > gradeOpenOf(id)) { startNewRun(false, { grade: gradeOpenOf(id), seed: run.seedSet ? run.seed : undefined }); return; }   // 그 사람에게 아직 안 열린 광산이면 열린 가장 높은 광산으로
    renderOverlay(); ui.hudDirty = true; }; });
  on('suPrev', function () { setupGrade(-1); }); on('suNext', function () { setupGrade(1); });
  on('suBack', showTitle);
  on('suSeedOpen', function () { ui.seedOpen = true; renderOverlay(); var si = $('seedIn'); if (si) si.focus(); });
  on('oAim', function () { settings.aim = !settings.aim; ui.aim = null; saveSettings(); renderOverlay(); });
  on('oOpening', function () { ui.sub = null; ui.opening = 0; renderOverlay(); });
  on('oLogGet', playlogDownload);
  on('oLogClear', function () { askConfirm('기록한 날 ' + playlogLoad().length + '일을 지우시겠습니까? 되돌릴 수 없습니다.', function () { playlogSave([]); renderOverlay(); }, { yes: '지우기', no: '그대로 두기' }); });
  on('oDeedTake', deedTake);
  on('oOpSkip', function () { openingEnd(); }); on('oOpNext', function () { openingNext(); });
  on('oShake', function () { settings.shake = !settings.shake; saveSettings(); renderOverlay(); });
  on('oFlash', function () { settings.flash = !settings.flash; saveSettings(); renderOverlay(); });
  on('oRestartTut', function () { askConfirm(run && inProgress(run) ? '지금 계약을 버리고 첫 계약 안내로 새로 시작하시겠습니까? 버린 계약은 진 계약으로 셉니다.' : '첫 계약 안내(정해진 층)로 시작하시겠습니까?', function () { if (ui.title && ui.save) run = ui.save.run; startNewRun(true); }); });
  on('oGiveUp', function () { askConfirm('계약을 포기하시겠습니까? 계약이 해지됩니다.', function () { ui.sub = null; run.payment = { short: Math.max(0, (Core.nextPayment(run) || { amount: 0 }).amount - run.cash) }; run.final = { success: false, score: 0, stamps: run.stamps, day: run.day, short: run.payment.short, body: ['계약을 포기했습니다. 낸 도장 값은 돌려받지 못합니다.'] }; run.phase = 'final'; renderOverlay(); }); });
  on('oClose', function () { ui.sub = null; renderOverlay(); });
  on('oTitle', showTitle);
  on('tCont', function () { var sv = loadSave(); if (sv) resumeRun(sv); else { ui.save = null; renderOverlay(); } });
  on('tNew', titleNew);
  ovAll('[data-tempgame]').forEach(function (b) { b.onclick = function (e) { e.stopPropagation(); startPractice(b.getAttribute('data-tempgame')); }; });   // 임시 단추, 나중에 뺌
  on('tCodex', function () { ui.sub = 'codex'; renderOverlay(); });
  on('tSettings', function () { ui.sub = 'settings'; renderOverlay(); });
  on('oSettings', function () { ui.sub = 'settings'; renderOverlay(); });
  on('oSetClose', closeSettings);
  on('oFull', function () { try { if (document.fullscreenElement) document.exitFullscreen(); else document.documentElement.requestFullscreen(); } catch (e) {} setTimeout(renderOverlay, 200); });
  on('oBgMute', function () { settings.bgMute = settings.bgMute === false; saveSettings(); renderOverlay(); });
  ovAll('[data-settab]').forEach(function (b) { b.onclick = function (e) { e.stopPropagation(); ui.setTab = b.getAttribute('data-settab'); renderOverlay(); }; });
  ovAll('[data-vol]').forEach(function (r) {
    r.oninput = function () { var k = r.getAttribute('data-vol'); settings.vol = settings.vol || {}; settings.vol[k] = +r.value; r.nextSibling.textContent = r.value; };
    r.onchange = function () { saveSettings(); blip(r.getAttribute('data-vol')); };
  });
  on('oCalDim', function () { ui.sub = null; renderOverlay(); });
  var q = ovAll('[data-order]');
  for (var i = 0; i < q.length; i++) q[i].onclick = function () { ui.sel = +this.dataset.order; renderOverlay(); };
  on('oGift', function () { giftGo(); });
  q = ovAll('[data-gift]');
  for (i = 0; i < q.length; i++) q[i].onclick = function () { ui.sel = +this.dataset.gift; renderOverlay(); };
  q = ovAll('[data-fork]');
  for (i = 0; i < q.length; i++) q[i].onclick = function () { ui.sel = +this.dataset.fork; renderOverlay(); };   // 카드는 고르기만, 내려가기 단추로 정해요(선물·연장함과 같게)
  q = ovAll('[data-buyb]');
  for (i = 0; i < q.length; i++) q[i].onclick = function (ev) { ev.stopPropagation(); buyTool(+this.dataset.buyb); };
  q = ovAll('[data-buy]');
  for (i = 0; i < q.length; i++) q[i].onclick = function () { buyTool(+this.dataset.buy); };
  q = ovAll('[data-sell]');
  for (i = 0; i < q.length; i++) q[i].onclick = function (ev) { ev.stopPropagation(); var sid = this.dataset.sell; askConfirm(Core.josa(Core.TOOL_BY_ID[sid].name, '을', '를') + ' 파시겠습니까? 금고 +' + Core.sellPrice(run, sid), function () { Core.sellBack(run, sid); ui.hudDirty = true; renderOverlay(); }); };
  if (run && run.phase === 'shop') bindReorder(ovAll('[data-oi]'), renderOverlay);   // 상점에서도 도구 자리를 끌어 바꿔요
  q = ovAll('[data-cdrop]');   // 소모품 버리기: 화면 안 확인 창
  for (i = 0; i < q.length; i++) q[i].onclick = function (ev) { ev.stopPropagation(); var cid = this.dataset.cdrop, ck = Core.CONS_BY_ID[cid]; askConfirm(TEXT.cons.dropAsk.replace('{name}', ck.name).replace('{n}', Core.consumableCount(run, cid)), function () { Core.discardConsumable(run, cid); ui.hudDirty = true; renderOverlay(); }, { yes: TEXT.cons.drop, no: '그만두기' }); };
  q = ovAll('[data-fuse]');
  for (i = 0; i < q.length; i++) q[i].onclick = function (ev) { ev.stopPropagation(); var fid = this.dataset.fuse; if (Core.fuse(run, fid).ok) { reveal([fid]); var ft = Core.TOOL_BY_ID[fid], fa = Core.TOOL_BY_ID[ft.fusion[0]].name, fb = Core.TOOL_BY_ID[ft.fusion[1]].name;
      ui.shopNote = { h: '<span class="acc">' + esc(TEXT.fuse.done.replace('{a}', Core.josa(fa, '과', '와')).replace('{b}', Core.josa(fb, '을', '를')).replace('{name}', Core.josa(ft.name, '을', '를'))) + '</span><br>' + esc(ft.desc), at: performance.now() };   // 합친 것은 상점 설명 칸에 바로 알려요
      ui.slotPop[fid] = performance.now(); } ui.hudDirty = true; renderOverlay(); };
  q = ovAll('[data-boxpick]');
  for (i = 0; i < q.length; i++) q[i].onclick = function (ev) { ev.stopPropagation(); ui.boxSel = +this.dataset.boxpick; renderOverlay(); };
  q = ovAll('[data-boxdrop]');
  for (i = 0; i < q.length; i++) q[i].onclick = function (ev) { ev.stopPropagation(); ui.boxDrop = this.dataset.boxdrop; renderOverlay(); };
  on('oBoxTake', function () { boxGo(ui.boxSel || 0); }); on('oBoxPass', function () { boxGo(-1); });
  on('oGuide', function () { ui.sub = 'guide'; renderOverlay(); }); on('tGuide', function () { ui.sub = 'guide'; renderOverlay(); }); on('oGuideClose', function () { ui.sub = null; renderOverlay(); });
  on('oCodex', function () { ui.sub = 'codex'; renderOverlay(); }); on('oCodexClose', function () { ui.sub = null; renderOverlay(); });
  q = ovAll('[data-gdrop]');   // 도장 선물: 칸이 가득이면 소모품을 버려 비워요(R152)
  for (i = 0; i < q.length; i++) q[i].onclick = function (ev) { ev.stopPropagation(); var cid = this.dataset.gdrop; askConfirm(Core.josa(Core.CONS_BY_ID[cid].name, '을', '를') + ' 버리시겠습니까? 받는 돈은 없습니다.', function () { Core.discardConsumable(run, cid); ui.hudDirty = true; renderOverlay(); }, { yes: '버리기', no: '그대로 두기' }); };
  q = ovAll('[data-psell]');   // 도장 날 모자랄 때, 도장 선물 칸이 가득일 때 도구를 팔아 채우기
  for (i = 0; i < q.length; i++) q[i].onclick = function (ev) { ev.stopPropagation(); var sid = this.dataset.psell; askConfirm(Core.josa(Core.TOOL_BY_ID[sid].name, '을', '를') + ' 파시겠습니까? 금고 +' + Core.sellPrice(run, sid), function () { Core.sellBack(run, sid); ui.hudDirty = true; renderOverlay(); }); };
  on('oLoan', function () { if (Core.takeLoan(run).ok) { ui.payT0 = performance.now(); renderOverlay(); ui.hudDirty = true; } });
  on('oPayNow', function () { if (Core.payNow(run).ok) { renderOverlay(); ui.hudDirty = true; } });
  q = ovAll('[data-tool]');
  var kq = ovAll('[data-keep]');
  var cq = ovAll('[data-cons]');
  for (i = 0; i < cq.length; i++) cq[i].onmouseenter = function () { var sd = $('shopDesc'); if (!sd) return; sd.innerHTML = consDesc(this.dataset.cons).replace('<b>', '<b class="acc">') + '<br><span class="note">' + esc(TEXT.cons.noSell) + '</span>'; };
  for (i = 0; i < kq.length; i++) if (kq[i].dataset.keep) kq[i].onmouseenter = function () { var sd = $('shopDesc'); if (!sd) return; var k = Core.KEEP_BY_ID[this.dataset.keep]; sd.innerHTML = '<b class="acc">' + esc(k.name) + '</b> <span class="muted">' + esc(TEXT.keep.row) + '</span><br>' + esc(k.desc); };
  for (i = 0; i < q.length; i++) q[i].onmouseenter = function () { var sd = $('shopDesc'); if (!sd) return; var t = Core.TOOL_BY_ID[this.dataset.tool]; sd.innerHTML = '<b class="acc">' + esc(t.kind === 'passive' ? tName(t.id) : t.name) + '</b> ' + '<span class="muted">' + axisName(t) + '</span>' + '<br>' + esc(t.desc) + synergyLine(t) + (run.owned.indexOf(t.id) >= 0 ? mimicLine(t.id) : ''); };
}
function rarAttr(id) { var t = Core.TOOL_BY_ID[id]; var n = t ? { '일반': 1, '고급': 2, '희귀': 3, '합침': 4 }[t.rarity] : Core.KEEP_BY_ID[id] ? 5 : 0; return n ? ' data-rar="' + n + '"' : ''; }   // 테두리 색(R125): 일반 회색, 고급 녹색, 희귀 청색, 합침 보라, 유물 금색
// 본뜬 연장: 지금 무엇을 베끼는지 한 줄(자리 바꾸기 안내는 여기 한 곳에만)
function mimicLine(id) {
  if (id !== 'mimic' || !run) return '';
  var mt = Core.mimicTarget(run);
  return '<br><span class="sub">' + esc(mt ? '지금 베끼는 도구: ' + Core.TOOL_BY_ID[mt].name : '오른쪽 칸에 도구가 없습니다') + ' · ' + esc(TEXT.vaultTools.moveHint) + '</span>';
}
function axisName(t) { return t.kind === 'consumable' ? '한 번 쓰는 물건' : TEXT.axisName[t.axis || ''] || TEXT.axisName['']; }   // 02 6.11: 화면에 '축'을 쓰지 않는다
function synergyLine(t) {
  var same = run.owned.filter(function (id) { var o = Core.TOOL_BY_ID[id]; return o.axis && o.axis === t.axis && id !== t.id; });
  var out = '';   // R152: 엮임(같은 갈래 도구) 표시는 뺐어요. 엮는 것은 플레이어가 찾아요
  if (CONFIG.features.fusion && !run.tutorial) {   // 합쳐지는 재료: 만들어 본 적이 있으면 짝과 결과를, 없으면 귀띔만
    var fu = TOOLS.filter(function (q) { return q.fusion && q.fusion.indexOf(t.id) >= 0; })[0];
    if (fu) { var mate = Core.TOOL_BY_ID[fu.fusion[0] === t.id ? fu.fusion[1] : fu.fusion[0]]; out += '<br><span class="acc">' + esc(codex.seen[fu.id] ? TEXT.fuse.recipe.replace('{mate}', Core.josa(mate.name, '과', '와')).replace('{name}', fu.name) : TEXT.fuse.hint) + '</span>'; }
  }
  if (run.boxed && run.boxed[t.id] && run.owned.indexOf(t.id) >= 0) out += '<br><span class="note">' + esc(TEXT.fuse.old) + '</span>';
  return out;
}
// 옛 연장함: 캔 자리에서 둘 중 하나를 골라요. 칸이 가득이면 하나를 내려놓고(곽 씨가 4분의 1 값에 받아 감), 싫으면 통째로 곽 씨에게 넘겨요
function boxHtml() {
  if (run.boxOffer.keep) return keepHtml();
  var B = run.boxOffer, nPick = B.opts.length + (B.cons ? 1 : 0), pv = Core.boxPassValue(run);
  if (ui.boxSel == null || ui.boxSel >= nPick) ui.boxSel = 0;
  var selCons = !!B.cons && ui.boxSel === B.opts.length, full = selCons ? !Core.consumableFits(run, B.cons.id) : Core.slotsUsed(run) >= Core.slotsOf(run);   // 소모품 묶음은 같은 것이 있으면 칸이 가득이어도 쌓여요
  if (ui.boxDrop && run.owned.indexOf(ui.boxDrop) < 0 && !Core.consumableCount(run, ui.boxDrop)) ui.boxDrop = null;
  var h = '<div class="dim" style="background:rgba(11,10,16,0.78)"></div><div class="dlg" style="width:860px"><h2 style="display:flex;align-items:center;gap:8px">' + iconHtml('icons.box', 32) + esc(TEXT.box.title) + (B.scorch ? ' <span class="badge">그을림</span>' : '') + '</h2>';
  h += (tipNote('box') || (B.cons ? tipNote('cons') : '')) + '<div class="quote">구조꾼 곽 씨: "' + esc(B.quote) + '"</div>';
  if (nPick) {
    h += '<div class="cardRow">';
    B.opts.forEach(function (id, i) {
      var t = Core.TOOL_BY_ID[id];
      h += '<div class="cardCol"><div class="tcard' + (ui.boxSel === i ? ' sel' : '') + '" data-boxpick="' + i + '" data-tool="' + id + '"' + rarAttr(id) + '>' + toolCardFace(t, tName(id), !codex.seen[id]) + '</div>' +
        (CONFIG.features.fusion && !run.tutorial && isPart(id) ? '<div class="hint">' + esc(TEXT.fuse.boxHint) + '</div>' : '') + '</div>';
    });
    if (B.cons) { var bk = Core.CONS_BY_ID[B.cons.id], have = Core.consumableCount(run, B.cons.id);   // 소모품 묶음 카드: 흙빛 테두리
      h += '<div class="cardCol"><div class="tcard cons' + (selCons ? ' sel' : '') + '" data-boxpick="' + B.opts.length + '" data-cons="' + B.cons.id + '">' +
        '<div class="ax">' + esc(TEXT.cons.boxNote) + '</div><div class="art">' + iconHtml('icons.' + bk.icon, 64) + '</div><div class="cnt px">×' + B.cons.n + '</div><div class="plate">' + esc(bk.name) + '</div><div class="ds">' + esc(bk.desc) + '</div></div>' +
        (have ? '<div class="hint" style="color:#c9c3d6">' + esc(TEXT.cons.have.replace('{n}', have)) + '</div>' : '') + '</div>'; }
    h += '</div>';
  } else h += '<div class="note" style="margin-top:10px">쓸 만한 도구는 이미 다 가졌습니다</div>';
  if (full && nPick) {
    h += '<div class="note warnTxt" style="margin-top:12px">' + esc(TEXT.box.full) + '</div><div style="display:flex;gap:6px;flex-wrap:wrap;margin-top:6px">';
    run.owned.forEach(function (id) {
      var t = Core.TOOL_BY_ID[id], ok = Core.canRemove(run, id, true);
      h += '<button data-boxdrop="' + id + '" data-tool="' + id + '"' + (ok ? '' : ' disabled title="이 도구를 빼면 칸이 모자랍니다"') + ' class="' + (ui.boxDrop === id ? 'primary' : '') + '" style="display:flex;align-items:center;gap:4px;padding:4px 8px">' + iconHtml('icons.' + t.icon, 16) + esc(t.short) + ' <span class="note">+' + fmt(Core.toolValue(run, id, 'site')) + '</span></button>';
    });
    (run.consumables || []).forEach(function (e) {   // 소모품을 내려놓으면 돈은 없어요
      var k = Core.CONS_BY_ID[e.id];
      h += '<button data-boxdrop="' + e.id + '" data-cons="' + e.id + '" class="' + (ui.boxDrop === e.id ? 'primary' : '') + '" style="display:flex;align-items:center;gap:4px;padding:4px 8px;border-style:dotted">' + iconHtml('icons.' + k.icon, 16) + esc(k.name) + ' ×' + e.n + ' <span class="note">+0</span></button>';
    });
    h += '</div>';
  }
  h += '<div style="display:flex;justify-content:space-between;align-items:center;margin-top:14px"><span></span><span style="display:flex;gap:10px">' +
    '<button id="oBoxPass" title="두고 가면 돈은 오늘 주머니로 들어갑니다">' + esc((nPick ? TEXT.box.pass : TEXT.box.passEmpty).replace('{n}', fmt(pv))) + '</button>' +
    (nPick ? '<button class="primary" id="oBoxTake"' + (full && !ui.boxDrop ? ' disabled' : '') + '>' + (full ? '바꿔서 가져가기' : '가져가기') + '</button>' : '') + '</span></div></div>';
  return h;
}
function isPart(id) { return TOOLS.some(function (q) { return q.fusion && q.fusion.indexOf(id) >= 0; }); }
// 유물: 하나뿐이라 챙기거나 두고 가요
function keepHtml() {
  var B = run.boxOffer, k = Core.KEEP_BY_ID[B.keep];
  markTip('relic');   // 풀이는 아래 줄(유물 설명)이 늘 하고 있어서 안내서에만 남겨요
  var h = '<div class="dim" style="background:rgba(11,10,16,0.78)"></div><div class="dlg" style="width:560px"><h2 style="display:flex;align-items:center;gap:8px">' + iconHtml('icons.box', 32) + esc(TEXT.keep.title) + '</h2>';
  h += '<div class="quote">구조꾼 곽 씨: "' + esc(B.quote) + '"</div>';
  h += '<div class="fork panel"' + rarAttr(k.id) + ' style="min-height:150px;margin-top:10px;cursor:default">' + iconHtml('icons.' + k.icon, 48) + '<div class="nm' + (codex.seen[k.id] ? '' : ' unknown') + '">' + esc(kName(k.id)) + '</div><div class="tx">' + esc(k.desc) + '</div></div>';
  h += '<div class="note" style="margin-top:8px">' + esc(TEXT.keep.note) + '</div>';
  h += '<div style="display:flex;justify-content:flex-end;gap:10px;margin-top:14px"><button id="oBoxPass">' + esc(TEXT.keep.leave) + '</button><button class="primary" id="oBoxTake">' + esc(TEXT.keep.take) + '</button></div></div>';
  return h;
}
function boxGo(i) {
  if (performance.now() - ui.shownAt < 400) return;
  var id = i >= 0 ? (run.boxOffer.keep || run.boxOffer.opts[i]) : null, isKeep = !!run.boxOffer.keep;
  var r = Core.chooseBox(run, i, ui.boxDrop);
  if (!r.ok) { blinkEl('ov', 'x', 1); return; }
  ui.boxSel = 0; ui.boxDrop = null;
  if (id) { if (isKeep) ui.keepPop[id] = performance.now(); else ui.slotPop[id] = performance.now(); reveal([id]); }
  else if (r.id && Core.CONS_BY_ID[r.id]) ui.slotPop['c:' + r.id] = performance.now();
  ui.shownAt = performance.now();
  afterAction(); renderOverlay(); ui.hudDirty = true;
}
// 도감: 처음엔 이름이 가려져 있고 얻으면 열려요. 합친 도구도 처음 만들 때 열려요
function codexToolHint(id) {   // 아직 가게에 들어오지 않은 도구는 몇 번째 도장을 찍으면 들어오는지
  var k = Core.toolStageOf(id);
  if (!CONFIG.features.toolStages || k <= poolStageNow()) return '상점, 옛 연장함, 도장 선물에서 얻습니다';
  var names = run ? Core.stampNames(run) : ['첫 도장', '두 번째 도장', '세 번째 도장', '네 번째 도장', '마지막 도장'];
  return TEXT.firstRun.toolLocked.replace('{name}', names[k - 1] || '');
}
function codexHtml() {   // 못 얻은 칸은 실루엣과 ???만. 얻는 법은 머리에 한 줄, 칸마다 되풀이하지 않아요
  var all = TOOLS.filter(function (t) { return t.kind === 'passive' && (!t.sets || t.sets.indexOf(CONFIG.toolSet) >= 0); }), KS = Core.KEEPSAKES;
  function cnt(list) { return list.filter(function (x) { return codex.seen[x.id]; }).length; }
  function cell(x, sub, desc, hint) {
    var seen = !!codex.seen[x.id];
    return '<div class="panel codexCell' + (seen ? '' : ' unseen') + '"' + (seen ? rarAttr(x.id) : '') + (seen ? '' : ' title="' + esc(hint) + '"') + '>' + iconHtml('icons.' + x.icon, 32) + '<div style="min-width:0"><div class="n">' + (seen ? esc(x.name) : '???') + '</div><div class="note">' + sub + '</div>' + (seen ? '<div class="d">' + esc(desc) + '</div>' : '') + '</div></div>';
  }
  var h = '<div class="dim" style="background:rgba(11,10,16,0.85)"></div><div class="dlg" style="width:1000px;height:640px;display:flex;flex-direction:column"><h2>도감</h2>' +
    '<div class="note" style="margin-bottom:12px">한 번 얻으면 이름과 효과가 열립니다. 상점, 옛 연장함, 도장 선물에서 얻습니다</div><div style="flex:1;overflow:auto">';
  h += '<h3>도구 <span class="muted">' + cnt(all) + ' / ' + all.length + '</span></h3><div class="codexGrid">';
  all.forEach(function (t) { h += cell(t, t.fusion ? '합친 도구' : axisName(t) + ' · ' + t.rarity, t.desc, t.fusion ? '두 도구를 합치면 나옵니다. 하나는 연장함에서 나온 것이어야 합니다' : codexToolHint(t.id)); });
  h += '</div><h3 style="margin-top:16px">유물 <span class="muted">' + cnt(KS) + ' / ' + KS.length + '</span></h3><div class="codexGrid">';
  KS.forEach(function (k) { h += cell(k, '유물', k.desc, '옛 연장함에서 가끔 나옵니다'); });
  h += '</div></div><div style="text-align:right;margin-top:12px"><button class="primary" id="oCodexClose">닫기</button></div></div>';
  return h;
}
function giftHtml() {
  var stampR = run.giftKind === 'stamp', full = Core.slotsUsed(run) >= Core.slotsOf(run);
  var h = '<div class="dim" style="background:#14121a"></div><div class="dlg" style="width:900px"><h2>' + (stampR ? esc(Core.stampNames(run)[run.stamps - 1] ? Core.stampNames(run)[run.stamps - 1] + ' 선물' : TEXT.reward.title) : TEXT.gift.title) + '</h2>';
  var q = stampR ? TEXT.reward.enter : run.tutorial ? TEXT.gift.enter : TEXT.gift.enter + ' ' + TEXT.gift.enter2;
  if (stampR) h += tipNote('gift');
  h += '<div class="quote">중개인 구 실장: "' + esc(q) + '"</div>' + (stampR && full ? '<div class="note" style="margin-top:6px">' + esc(TEXT.reward.full) + '</div><div style="display:flex;gap:6px;flex-wrap:wrap;margin-top:6px">' +
      run.owned.map(function (id) { var t = Core.TOOL_BY_ID[id], rm = Core.canRemove(run, id, false); return '<button data-psell="' + id + '"' + (rm ? '' : ' disabled') + ' style="display:flex;align-items:center;gap:4px;padding:4px 8px">' + iconHtml('icons.' + t.icon, 16) + esc(t.name) + ' 팔기 +' + fmt(Core.sellPrice(run, id)) + '</button>'; }).join('') +
      (run.consumables || []).map(function (e) { var k = Core.CONS_BY_ID[e.id]; return '<button data-gdrop="' + e.id + '" style="display:flex;align-items:center;gap:4px;padding:4px 8px">' + iconHtml('icons.' + k.icon, 16) + esc(k.name) + ' ×' + e.n + ' 버리기</button>'; }).join('') + '</div>' : '') + '<div class="cardRow"' + (stampR && full ? ' style="opacity:0.45"' : '') + '>';
  run.giftOpts.forEach(function (id, i) {
    var t = Core.TOOL_BY_ID[id];
    h += '<div class="tcard' + (ui.sel === i ? ' sel' : '') + '" data-gift="' + i + '"' + rarAttr(id) + '>' + toolCardFace(t, tName(id), !codex.seen[id]) + '</div>';
  });
  var ownRow = stampR && full ? '' : '<span class="giftOwn"><span class="lbl">가진 도구 ' + Core.slotsUsed(run) + '/' + Core.slotsOf(run) + '</span>' + run.owned.map(function (id) { return '<span class="slot"' + rarAttr(id) + ' title="' + esc(tName(id)) + '">' + iconHtml('icons.' + Core.TOOL_BY_ID[id].icon, 16) + '</span>'; }).join('') + (run.consumables || []).map(function (e) { var k = Core.CONS_BY_ID[e.id]; return '<span class="slot cons" style="cursor:default" title="' + esc(k.name) + ' ×' + e.n + '">' + iconHtml('icons.' + k.icon, 16) + '</span>'; }).join('') + '</span>';   // 엮이는 도구를 고르려면 지금 가진 것이 보여야 해요(reviews/21 5). 칸이 차서 팔기 줄이 있으면 그 줄이 대신해요
  h += '</div><div style="display:flex;justify-content:space-between;align-items:center;margin-top:14px">' + ownRow + '<span style="display:flex;gap:10px;margin-left:auto">' +
    (stampR ? '<button id="oGiftCash"' + (full ? ' class="primary"' : '') + '>' + esc(TEXT.reward.cash.replace('{cash}', fmt(run.giftCash))) + '</button>' : '') +
    (stampR && full ? '' : '<button class="primary" id="oGift">' + TEXT.gift.button + '</button>') + '</span></div></div>';
  return h;
}
function giftGo(i) {
  if (performance.now() - ui.shownAt < 500) return;
  var r = Core.chooseGift(run, i == null ? ui.sel : i);
  if (!r.ok) return;
  if (r.id) reveal([r.id]);
  ui.sel = 0; ui.shownAt = performance.now();
  if (run.phase === 'shop') { renderOverlay(); ui.hudDirty = true; return; }   // 도장 선물 → 상점
  ui.giftLine = '중개인 구 실장: "' + TEXT.gift.after + '" · 받은 도구: ' + Core.TOOL_BY_ID[r.id].name;
  if (run.phase === 'board') { renderOverlay(); ui.hudDirty = true; } else beginDay();
}
function deedGo() {
  if (performance.now() - ui.shownAt < 1200) return;
  if (Core.toGift(run)) { ui.sel = 0; ui.shownAt = performance.now(); renderOverlay(); return; }
  if (run.orders.length) { run.phase = 'board'; ui.sel = 0; ui.shownAt = performance.now(); renderOverlay(); }
  else beginDay();
}
function boardGo() { if (performance.now() - ui.shownAt < 800) return; Core.chooseOrder(run, ui.sel); beginDay(); }
function forkGo(i) {
  if (run.coachStep === 'fork') { coachNudge(true); return; }   // 첫 판 강제 튜토리얼: 아직 내려가지 않아요
  var d = run.d, f = d.floor, o = f.forkOptions[i];
  if (!o) return;
  ui.sel = i;
  var go = function () {
    var r = Core.descend(run, i);
    if (r.ok) { ui.sub = null; anim.pend = {}; if (o.kind === 'floor') ruleSeen(o.rule); }
    afterAction(); renderOverlay();
  };
  var leave = function () {   // 촛불이 모자라면 공개 없이 안내만
    if (d.candle < Core.descendCost(run, o.depth)) { go(); return; }
    ui.sub = null; renderOverlay(); startSweep(go);
  };
  if (f.chunk && !f.chunk.done && f.chunk.dug > 0) askConfirm(TEXT.chunk.leave.replace('{n}', f.chunk.total - f.chunk.dug), leave);
  else leave();
}
function buyTool(i) { var bid = run.shop && run.shop.stock[i]; var r = Core.buy(run, i); if (r.ok) { ui.hudDirty = true; if (bid && Core.TOOL_BY_ID[bid].kind === 'passive') reveal([bid]); } else if (r.poor) blinkEl('ov', 'x', 1); renderOverlay(); }
function settleNext() {
  var dlg = $('settleDlg');
  if (performance.now() - ui.settleT0 < ui.settleDur && dlg && !dlg.classList.contains('instant')) { dlg.classList.add('instant'); ui.settleT0 = -1e9; return; }
  Core.afterSettle(run); ui.shownAt = performance.now(); renderOverlay(); ui.hudDirty = true;
}
function payNext() {
  if (performance.now() - ui.payT0 < (run.payment && !run.payment.ok ? 600 : 300)) return;
  Core.afterPayment(run); ui.shownAt = performance.now();
  if (run.phase === 'final' && run.tutorial) { settings.tutorialDone = true; saveSettings(); }
  renderOverlay(); ui.hudDirty = true;
}
function goNextDay() {
  Core.nextDay(run);
  if (run.tutorial && run.day > 3) { settings.tutorialDone = true; saveSettings(); }
  ui.shownAt = performance.now(); ui.sel = 0; anim.pend = {}; anim.pops = []; ui.desc = null;
  if (run.phase === 'board' && !run.orders.length) { beginDay(); return; }   // 고를 주문이 없으면 아침 게시판은 오른쪽 칸과 달력의 되풀이라 건너뛰어요
  renderOverlay(); ui.hudDirty = true;
}

// ---------- 화면 안 확인 창(브라우저 confirm 대신) ----------
var cmodalYes = null;
function askConfirm(msg, onYes, lab) { lab = lab || {}; $('cmodalMsg').textContent = msg; $('cmodalOk').textContent = lab.yes || '네'; $('cmodalNo').textContent = lab.no || '아니요'; cmodalYes = onYes; $('cmodal').style.display = 'flex'; }
function closeConfirm(ok) { $('cmodal').style.display = 'none'; var f = cmodalYes; cmodalYes = null; if (ok && f) f(); }
function confirmOpen() { return $('cmodal').style.display === 'flex'; }
$('cmodalNo').onclick = function (e) { e.stopPropagation(); closeConfirm(false); };
$('cmodalOk').onclick = function (e) { e.stopPropagation(); closeConfirm(true); };

// ---------- 행동 래퍼 ----------
function afterAction() {
  drainFx();
  saveRun();
  var ph = run.phase;
  if (ph !== 'mine') { ui.sub = null; ui.mode = null; }
  if (afterAction.lastPhase === 'mine' && ph === 'settle' && run.d && run.d.endReason !== 'return' && !ui.sweep) {   // 촛불이 다 타거나 쓰러짐: 공개 뒤에 정산 창
    afterAction.lastPhase = ph; ui.hudDirty = true;
    startSweep(function () { ui.shownAt = performance.now(); renderOverlay(); }, 300);
    if (ui.sweep) return;
  }
  if (ph !== afterAction.lastPhase || ph !== 'mine' || ui.sub) { if (ph === 'settle' || ph === 'room') ui.shownAt = performance.now(); renderOverlay(); }
  afterAction.lastPhase = ph;
  if (ph === 'mine' && run.tutorial) {   // 숫자·지뢰·콤보·표지판·X 칸 말풍선은 강제 튜토리얼이 대신해서 뺐어요(R147)
    var d = run.d;
    if (run.day <= 3 && d.candle <= 20 && d.candle > 0 && CONFIG.features.embers) teachHere('ember', TUTORIAL.b3Graffiti.o, { x: d.px, y: d.py });   // 낙서 8: 촛불이 처음 20 이하가 된 자리
  }
  if (ui.aim && run.d && Core.cellAt(run.d.floor, ui.aim.x, ui.aim.y).cover === 'open') ui.aim = null;
  ui.hudDirty = true;
}
// 처음 그 상황이 온 층에 낙서를 그린다(R38). 이미 그 낙서가 있는 층이면 그대로
function teachHere(key, text, near, extra) {
  if (!run.taught) run.taught = {};
  if (run.taught[key]) return;
  run.taught[key] = true;
  var f = run.d.floor;
  if (f.graffiti.some(function (g) { return g.taught === key; })) return;
  Core.placeGraffiti(f, text, near, Object.assign({ taught: key }, extra || {}), f);
}
function say(text, p) {   // 칸 위 짧은 안내 + 기록 창
  run.log.push({ text: text, id: ++run.logSeq });
  if (p) { var q = stageXY(p.x, p.y); addFly({ x: Math.max(160, Math.min(650, q.x)), y: q.y - 30, showAt: 0, flyAt: null, fadeAt: 1600, size: 13, rise: 8, color: '#f1ece2', steps: [{ t: 0, h: esc(text) }] }); anim.pops.push({ x: p.x, y: p.y, t0: performance.now(), kind: 'locked' }); }
  ui.hudDirty = true;
}
function noPath(p) { say(TEXT.ops.noPath, p); }
function openFork() {
  if (run.phase !== 'mine' || ui.sweep) return;
  var fs = run.d.floor.stair;
  if (fs && fs.blocked && fs.found) { say('계단이 막혀 있어 오늘은 더 내려갈 수 없습니다.'); return; }
  if (!Core.onStair(run)) { say('계단 위에 올라서서 계단을 한 번 더 누르십시오.'); return; }
  if (run.d.embersOn) { say('불씨로는 계단을 내려갈 수 없습니다.'); return; }
  ui.mode = null; ui.sub = 'fork'; ui.sel = 0; coachState(); renderOverlay();   // 첫 판이면 갈림길 안내 단계로 먼저 넘겨요(안 그러면 첫 화면에 안내가 빠져요)
}
// 올라가기(R53): 버튼 → 확인 창
function askReturn() {
  if (ui.sweep || !run || (run.phase !== 'mine' && run.phase !== 'room')) return;
  var d = run.d;
  var msg = d.embersOn ? '버리는 불씨 ' + d.embers + ' · 금고로 가는 주머니 ' + fmt(d.pocket) : TEXT.ops.returnAsk.replace('{c}', d.candle).replace('{p}', fmt(d.pocket));
  askConfirm(msg, function () { var up = function () { if (run.phase === 'mine' || run.phase === 'room') { Core.returnUp(run); afterAction(); } }; if (run.phase === 'mine') startSweep(up); else up(); }, { yes: '올라가기', no: '계속 파기' });
}
// 소모품 칸(reviews/24): 누르면 씀. 성냥은 켜 두고 X 칸을 고르는 상태로(다시 누르거나 Esc·오른쪽 클릭이면 그만둠)
function consDesc(id) { var k = Core.CONS_BY_ID[id]; return k ? '<b>' + esc(k.name) + '</b> <span class="muted">' + esc(TEXT.cons.kind) + ' · ' + Core.consumableCount(run, id) + '개</span><br>' + esc(k.desc) : ''; }
function consClick(id) {
  if (!run || run.phase !== 'mine' || ui.sub || ui.sweep || !run.d) return;
  var k = Core.CONS_BY_ID[id]; if (!k || !Core.consumableCount(run, id)) return;
  if (ui.mode && ui.mode.kind === 'cuse' && ui.mode.id === id) { ui.mode = null; ui.hudDirty = true; return; }
  if (!Core.canAct(run)) return;
  if (k.target === 'x') {
    if (!run.d.floor.cells.some(function (c) { return c.cover !== 'open' && c.mark === 1; })) { say(TEXT.ops.noX); return; }
    ui.mode = { kind: 'cuse', id: id }; ui.aim = null; ui.hudDirty = true; return;
  }
  ui.mode = null;
  var r = Core.useConsumable(run, id);
  if (r.ok) { ui.slotPop['c:' + id] = performance.now(); if (id === 'mapscrap' && r.x != null) anim.pops.push({ x: r.x, y: r.y, t0: performance.now(), kind: 'probe' }); }
  afterAction();
}
// 누르는 도구(reviews/23 3.5): 도구 칸을 누르면 고르기 상태, 다시 누르거나 Esc·오른쪽 클릭이면 그만둠
function toolClick(id) {
  if (!run || run.phase !== 'mine' || ui.sub || ui.sweep || !run.d) return;
  var t = Core.TOOL_BY_ID[id]; if (!t || !t.active) return;
  if (ui.mode && ui.mode.kind === 'tuse' && ui.mode.id === id) { ui.mode = null; ui.hudDirty = true; return; }
  if (!Core.canAct(run)) return;
  if (t.left && t.left(run) <= 0) { say(t.active.spent); return; }
  if (t.active.cost && run.d.candle < t.active.cost) { say(Core.josa(t.name, '을', '를') + ' 쓰려면 촛불이 ' + t.active.cost + ' 있어야 합니다.'); return; }
  ui.mode = { kind: 'tuse', id: id }; ui.aim = null; ui.hudDirty = true;
}
// 고르기 상태(R53): 두드려 보기·소모품
function modeOk(kind) {
  var d = run.d; if (!d || run.phase !== 'mine') return false;
  if (kind === 'probe') return d.probes > 0 && d.candle >= CONFIG.probeCost && !d.embersOn;
  return true;
}
function toggleMode(kind, slot) {
  if (!run || run.phase !== 'mine' || ui.sub || ui.sweep) return;
  if (ui.mode && ui.mode.kind === kind && ui.mode.slot === slot) { ui.mode = null; ui.hudDirty = true; return; }
  var d = run.d;
  if (kind === 'cons') {
    var a = run.cons[slot]; if (!a) return;
    if (a.id === 'match') { Core.useCons(run, slot); afterAction(); return; }   // 성냥은 칸 없이 바로
    if (d.embersOn) { say(TEXT.ember.noFire); return; }
  } else if (!modeOk(kind)) { say(d.embersOn ? '불씨로는 두드려 볼 수 없습니다.' : d.probes <= 0 ? '오늘은 더 두드려 볼 수 없습니다.' : '두드려 보려면 촛불이 2 있어야 합니다.'); return; }
  if (kind === 'cons' && !d.floor.cells.some(function (c) { return c.cover !== 'open' && c.mark === 1; })) { say(TEXT.ops.noX); return; }
  ui.mode = { kind: kind, slot: slot }; ui.aim = null; ui.hudDirty = true;
}
function modeClick(p) {
  var d = run.d, f = d.floor, c = Core.cellAt(f, p.x, p.y), m = ui.mode;
  if (m.kind === 'tuse') {   // 누르는 도구: 고른 칸에 바로 써요(걸어가지 않아요)
    var tr = Core.useTool(run, m.id, p.x, p.y);
    if (tr.ok) { ui.mode = null; ui.slotPop[m.id] = performance.now(); }
    else if (tr.bad) say(Core.TOOL_BY_ID[m.id].active.need, p);
    else ui.mode = null;
    afterAction(); return;
  }
  if (m.kind === 'cuse') {   // 성냥을 켠 채 X 칸을 누름: 멀면 옆까지 걸어가서 촛불 없이
    if (c.cover === 'open' || c.mark !== 1) { say(TEXT.ops.needX, p); return; }
    var rc = Core.useConsumable(run, m.id, { x: p.x, y: p.y });
    if (rc.ok || !Core.consumableCount(run, m.id)) ui.mode = null;
    if (!rc.ok && !rc.refused && !rc.noX) noPath(p);
    afterAction(); return;
  }
  if (c.cover === 'open') { say(m.kind === 'probe' ? '덮인 칸을 누르십시오.' : TEXT.ops.needX, p); return; }
  if (m.kind !== 'probe' && c.mark !== 1) { say(TEXT.ops.needX, p); return; }
  if (Core.cheb(d.px, d.py, p.x, p.y) !== 1) { var ra = Core.approach(run, p.x, p.y); if (!ra.ok) { noPath(p); return; } }   // 떨어진 칸이면 옆까지 걸어가서 쓴다(01 2.4)
  var r = m.kind === 'probe' ? Core.probe(run, p.x, p.y) : Core.useCons(run, m.slot, p.x, p.y);
  if (r.ok) ui.mode = null;
  afterAction();
}
// 왼쪽 클릭(R92): 떨어진 바위·X → 옆으로 가서 조준, 옆 칸 → 바위는 캐기, X는 발파. 설정 '조준'을 켜면 옆 칸도 한 번은 조준
function clickCell(p) {
  var d = run.d, f = d.floor, c = Core.cellAt(f, p.x, p.y);
  if (ui.mode) { modeClick(p); return; }
  if (c.stair && f.stair && f.stair.blocked) { say(TEXT.ops.stairBlocked, p); return; }   // 막힌 계단: '가는 길이 없습니다' 대신 까닭을 말해요
  if (c.cover !== 'open') {
    var adj = Core.cheb(d.px, d.py, p.x, p.y) === 1, aimedHere = ui.aim && ui.aim.x === p.x && ui.aim.y === p.y;
    if (!adj && !settings.aim) { var ra0 = Core.approach(run, p.x, p.y); if (!ra0.ok) { noPath(p); return; } adj = true; }   // R93: 조준이 꺼져 있으면 떨어진 칸도 걸어가서 바로
    if (adj && (aimedHere || !settings.aim)) {   // R92: 바위는 캐고, X 칸은 터뜨려요
      d.face = { dx: p.x - d.px, dy: p.y - d.py };
      var r = c.mark === 1 ? Core.ignite(run, p.x, p.y) : Core.hit(run, p.x, p.y); if (r.ok) ui.aim = null; afterAction(); return;
    }
    if (!adj) { var ra = Core.approach(run, p.x, p.y); if (!ra.ok) { noPath(p); return; } }
    else d.face = { dx: p.x - d.px, dy: p.y - d.py };
    ui.aim = { x: p.x, y: p.y }; afterAction(); return;
  }
  ui.aim = null;
  if (p.x === d.px && p.y === d.py) {
    if (f.stair && f.stair.found && f.stair.x === p.x && f.stair.y === p.y) { openFork(); return; }
    var ci = Core.chordInfo(run, p.x, p.y);
    if (ci) { if (ci.ready) { Core.chord(run, p.x, p.y); afterAction(); } else anim.pops.push({ x: p.x, y: p.y, t0: performance.now(), kind: 'nope' }); }   // 안 열리면 글 없이 칸만 흔들려요(R89)
    return;
  }
  if (!Core.walkable(f, c)) { noPath(p); return; }
  var isStair = f.stair && f.stair.found && f.stair.x === p.x && f.stair.y === p.y, ci2 = Core.chordInfo(run, p.x, p.y);
  var rt = Core.travelTo(run, p.x, p.y); if (!rt.ok) { noPath(p); return; }
  if (!settings.aim && d.px === p.x && d.py === p.y) {   // R94: 조준이 꺼져 있으면 걸어간 김에 바로
    if (isStair) { afterAction(); openFork(); return; }
    if (ci2 && ci2.ready) { Core.chord(run, p.x, p.y); afterAction(); return; }
  }
  afterAction();
}

// ---------- 입력 ----------
// 키보드(R93): 판 위 조작(이동·캐기·분필·발파)은 마우스로만. 키는 창 넘기기·고르기와 Esc·Tab·R만 남긴다
var DEBUG_KEYS = !!(import.meta.env && import.meta.env.DEV) || /[?&]debug\b/.test(location.search);
document.addEventListener('keydown', function (e) {
  var tg = e.target && e.target.tagName; if ((tg === 'INPUT' && e.target.type !== 'range') || tg === 'TEXTAREA') { if (e.key === 'Enter' && e.target.id === 'seedIn') { e.preventDefault(); var sb = $('oSeed'); if (sb) sb.click(); } return; }   // 시드 칸에 글을 쓰는 동안은 단축키를 쓰지 않아요
  if (ui.sweep) { e.preventDefault(); if (!e.repeat) endSweep(); return; }
  if (confirmOpen()) { if (e.key === 'Escape') { e.preventDefault(); closeConfirm(false); } else if (e.key === 'Enter') { e.preventDefault(); closeConfirm(true); } return; }
  var code = e.code;
  if (['F2', 'F3', 'F4', 'F8', 'F9', 'Tab', 'Space', 'ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Enter'].indexOf(code) >= 0) e.preventDefault();
  if (ui.title && !run) {   // 타이틀: Enter·Space는 맨 위 단추, Esc는 도감·만화를 닫아요
    if (ui.opening != null) { if (code === 'Enter' || code === 'Space') openingNext(); else if (code === 'Escape') openingEnd(); return; }
    if (ui.sub === 'codex' || ui.sub === 'settings' || ui.sub === 'guide') { if (code === 'Escape') { ui.sub = null; renderOverlay(); } return; }
    if ((code === 'Enter' || code === 'Space') && !e.repeat) { var tb = $(ui.save ? 'tCont' : 'tNew'); if (tb) tb.click(); }
    return;
  }
  if (!run) return;
  if (['ShiftLeft', 'ShiftRight', 'ControlLeft', 'AltLeft', 'MetaLeft'].indexOf(code) < 0 && !e.repeat) flushAll();   // 연출 건너뛰기
  // 디버그(개발 서버, 또는 주소 뒤 ?debug). 배포한 판에서는 꺼져 있어요
  if (DEBUG_KEYS && code === 'F2') { ui.debugReveal = !ui.debugReveal; return; }
  if (DEBUG_KEYS && code === 'F3') { Core.debugFillCandle(run); ui.hudDirty = true; return; }
  if (DEBUG_KEYS && code === 'F4') { run.cash += 500; ui.hudDirty = true; if (run.phase === 'shop' || run.phase === 'room' || run.phase === 'board') renderOverlay(); return; }
  if (DEBUG_KEYS && code === 'F8') { Core.debugEndDay(run); afterAction(); return; }
  if (DEBUG_KEYS && code === 'F9') { Core.debugSkipDay(run); ui.sub = null; ui.opening = null; ui.shownAt = 0; run.fx = []; hideBubble(); renderOverlay(); ui.hudDirty = true; return; }
  var p = run.phase;
  if (ui.sub === 'back') { if (code === 'Escape' && !Core.backInfo(run).live && !LOOK.querySelector('#tipOk')) closeBack(); return; }   // 평상: 건 판은 끝까지(Esc로 닫지 않음)
  if (code === 'Escape') {   // 설정은 Esc로 연다
    if (ui.mode) { ui.mode = null; ui.hudDirty = true; return; }
    if (ui.sub === 'settings') { closeSettings(); return; }
    if (ui.sub === 'codex' || ui.sub === 'guide') { ui.sub = null; renderOverlay(); return; }
    if (ui.sub === 'fork' || ui.sub === 'pause' || ui.sub === 'bag' || ui.sub === 'cal') { ui.sub = null; renderOverlay(); return; }
    if (p === 'mine' || lookable()) { ui.mode = null; ui.sub = 'pause'; renderOverlay(); }
    else if (p === 'deed' && !run.d) showTitle();   // 판 준비에서 Esc는 타이틀로
    return;
  }
  if (ui.opening != null) { if (code === 'Enter' || code === 'Space') openingNext(); return; }
  if (p !== 'mine' && (ui.sub === 'cal' || ui.sub === 'pause' || ui.sub === 'codex' || ui.sub === 'settings' || ui.sub === 'guide')) return;   // 상점 위에 창이 열려 있으면 아래 화면의 키는 듣지 않아요
  if (p === 'deed') { if ((code === 'Enter' || code === 'Space') && setupCan()) deedGo(); return; }
  if (p === 'gift') {
    var gm = /^Digit([1-3])$/.exec(code);
    if (gm) { ui.sel = +gm[1] - 1; renderOverlay(); }
    if (code === 'ArrowLeft' || code === 'KeyA') { ui.sel = Math.max(0, ui.sel - 1); renderOverlay(); }
    if (code === 'ArrowRight' || code === 'KeyD') { ui.sel = Math.min(run.giftOpts.length - 1, ui.sel + 1); renderOverlay(); }
    if (code === 'Enter' || code === 'Space') giftGo();
    return;
  }
  if (p === 'board') {
    if (code === 'ArrowLeft' || code === 'Digit1' || code === 'KeyA') { ui.sel = 0; renderOverlay(); }
    if (code === 'ArrowRight' || code === 'Digit2' || code === 'KeyD') { ui.sel = Math.min(run.orders.length - 1, 1); renderOverlay(); }
    if (code === 'Enter' || code === 'Space') boardGo();
    return;
  }
  if (screenCoach() && (code === 'Enter' || code === 'Space' || /^Digit/.test(code))) return;   // 밤 화면 강제 튜토리얼 동안은 단추로만
  if (p === 'settle') { if (!e.repeat && (code === 'Enter' || code === 'Space')) settleNext(); return; }
  if (p === 'payment') { if (!e.repeat && (code === 'Enter' || code === 'Space')) payNext(); return; }
  if (p === 'final') { if ((code === 'Enter') && performance.now() - ui.finalAt > 600) startNewRun(false); return; }
  if (p === 'shop' || (p === 'room' && run.room.kind === 'merchant')) {
    if (code === 'Enter') { if (p === 'shop' && run.deedLater && !run.deedHanded) deedTake(); else if (p === 'shop') goNextDay(); else { Core.leaveRoom(run); afterAction(); } }
    var m = /^Digit([1-9])$/.exec(code);
    if (m) buyTool(+m[1] - 1);
    return;
  }
  if (p === 'room') { if (code === 'Digit1') { Core.springChoose(run, 'hp'); afterAction(); } if (code === 'Digit2') { Core.springChoose(run, 'candle'); afterAction(); } return; }
  if (ui.sub === 'fork') {
    if (code === 'ArrowLeft' || code === 'KeyA') { ui.sel = 0; renderOverlay(); }
    else if (code === 'ArrowRight' || code === 'KeyD') { ui.sel = 1; renderOverlay(); }
    else if (code === 'Digit1') forkGo(0); else if (code === 'Digit2') forkGo(1);
    else if (code === 'Enter') forkGo(ui.sel);
    return;
  }
  if (ui.sub === 'bag') { if (code === 'Tab') { ui.sub = null; renderOverlay(); } return; }
  if (ui.sub) return;
  if (code === 'Tab') { if (CONFIG.preset === 'v21') { ui.sub = 'bag'; renderOverlay(); } return; }   // v22: 가방에 보일 것은 머리 표지판과 도구 칸에 이미 있어요
  if (code === 'KeyR' && !e.repeat && !coachState()) askReturn();
});
OV.addEventListener('click', function (e) {
  if (ui.sweep) { endSweep(); return; }
  if (!run && ui.opening != null && !e.target.closest('button')) { openingNext(); return; }
  if (!run || e.target.closest('button') || e.target.closest('[data-order]') || e.target.closest('[data-fork]') || e.target.closest('[data-buy]') || e.target.closest('[data-gift]')) return;
  flushAll();
  if (ui.opening != null) { openingNext(); return; }
  if (run.phase === 'settle') settleNext();
  else if (run.phase === 'payment') payNext();
});
function boardCell(e) {
  var r = board.getBoundingClientRect();
  var x = Math.floor((e.clientX - r.left) / r.width * BW), y = Math.floor((e.clientY - r.top) / r.height * BH);
  return x >= 0 && y >= 0 && x < BW && y < BH ? { x: x, y: y } : null;
}
board.addEventListener('mousemove', function (e) { var h = boardCell(e); if (!ui.hover || !h || h.x !== ui.hover.x || h.y !== ui.hover.y) ui.hudDirty = true; ui.hover = h; });
board.addEventListener('mouseleave', function () { ui.hover = null; ui.hudDirty = true; });
board.addEventListener('contextmenu', function (e) { e.preventDefault(); });
board.addEventListener('mousedown', function (e) {
  if (ui.sweep) { endSweep(); return; }   // 답 공개 중: 누르면 건너뛰어요
  if (!run || run.phase !== 'mine' || ui.sub || ui.opening != null) return;
  flushAll(); bubbleOnAction();
  var p = boardCell(e); if (!p) return;
  var cs = coachState();
  if (cs && (cs.step === 'tour' || cs.step === 'event')) return;   // 화면 둘러보기·처음 만나는 장면 동안 판은 쉬어요
  var cc = cs && cs.cell;
  if (cc) {   // 강제 튜토리얼: 할 칸에 할 일(캐기·X 긋기·발파)과 걸어가는 것만 돼요
    var tc = Core.cellAt(run.d.floor, p.x, p.y), onT = p.x === cc.x && p.y === cc.y;
    var okClick = cs.step === 'mark' || cs.step === 'markO' ? (e.button === 2 ? onT : tc.cover === 'open') : cs.step === 'chord' ? (e.button === 0 && onT) : (e.button === 0 && (tc.cover === 'open' || onT));
    if (!okClick) { coachNudge(cs.step); return; }
    if (cs.step === 'chord') { if (!run.taught) run.taught = {}; run.taught.chord = true; markTip('chord'); }
  }
  if (e.button === 2) {   // 오른쪽 클릭: 고르기 상태면 취소, 아니면 분필 순환(거리 제한 없음)
    if (ui.mode) { ui.mode = null; ui.hudDirty = true; return; }
    ui.dayClicks = (ui.dayClicks || 0) + 1;
    var c = Core.cellAt(run.d.floor, p.x, p.y); if (c.cover !== 'open') { var mk = Core.mark(run, p.x, p.y); if (mk.faded) { var fq = stageXY(p.x, p.y); addFly({ x: Math.max(160, Math.min(650, fq.x)), y: fq.y - 30, showAt: 0, flyAt: null, fadeAt: 1400, size: 13, rise: 8, color: '#c8c0b0', steps: [{ t: 0, h: esc(mk.given ? TEXT.faded.lockedGiven : TEXT.faded.locked) }] }); } else ui.chalkHintDone = true; } afterAction(); return;
  }
  if (e.button !== 0) return;
  ui.dayClicks = (ui.dayClicks || 0) + 1;
  clickCell(p);
});

// ---------- 루프 ----------
function frame(now) {
  if (ui.title && !run) drawTitle(now);
  if (run) {
    runSched(now);
    if (ui.sweep && now - ui.sweep.t0 > sweepTotal()) endSweep();
    if (run.fx.length) drainFx();
    if (ui.bubble && now - ui.bubble.t0 > 7000) hideBubble();
    if (ui.hudDirty || ui.flys.length || (ui.streakFx && now - ui.streakFx.t0 < 600) || Object.keys(ui.slotPop).some(function (k) { return now - ui.slotPop[k] < 200; })) { ui.hudDirty = false; if (run.d || run.phase === 'deed' || run.phase === 'board') updateHUDSafe(); }
    if (run.d) { drawBoard(now); drawCandle(now); }
    coachSync();
    drawTally();
    updateFlys(now);
    settleTick(now);
  }
  requestAnimationFrame(frame);
}
function updateHUDSafe() {
  if (!run.d) { // 아침 화면: 머리만
    $('runDay').innerHTML = dayHead(); $('runLeft').textContent = dayLeft();
    $('vaultTxt').innerHTML = '금고 <b class="px" style="font-size:16px">' + fmt(run.cash) + '</b>'; $('goalTxt').innerHTML = goalLine(run);
    return;
  }
  updateHUD();
}
fitStage();
showTitle();   // 켤 때는 타이틀부터(reviews/17)
// 개발 서버에서만: 화면 점검 스크립트가 상태를 읽는 손잡이(빌드에는 빠져요)
if (import.meta.env && import.meta.env.DEV) window.__ocd = { get run() { return run; }, Core: Core, afterAction: afterAction, ui: ui, renderOverlay: renderOverlay };
requestAnimationFrame(frame);

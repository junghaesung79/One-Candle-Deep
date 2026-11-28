import { Core, CONFIG, CHARACTERS } from './core.js';

// ================= 스프라이트 (문자열 + 팔레트). 판 위 그림은 24×24를 칸 48에 2배로, 화면 위 작은 그림은 16×16 =================
var SPR = {};
function mkSprite(rows, pal, w, h) {
  w = w || rows[0].length; h = h || rows.length;
  var cv = document.createElement('canvas'); cv.width = w; cv.height = h;
  var g = cv.getContext('2d');
  for (var y = 0; y < h; y++) { var r = rows[y] || ''; for (var x = 0; x < w; x++) { var ch = r[x]; if (ch && ch !== '.' && pal[ch]) { g.fillStyle = pal[ch]; g.fillRect(x, y, 1, 1); } } }
  return cv;
}
var SPR_URL = {};
function sprUrl(name, cv) { if (!SPR_URL[name]) SPR_URL[name] = cv.toDataURL(); return SPR_URL[name]; }
function iconHtml(name, size, cls) {
  var cv = name.split('.').reduce(function (o, k) { return o && o[k]; }, SPR);
  if (!cv) return '';
  return '<img class="pix ' + (cls || '') + '" width="' + size + '" height="' + size + '" style="width:' + size + 'px;height:' + size + 'px" src="' + sprUrl(name, cv) + '" alt="">';
}

(function buildSprites() {
  // 판·캐릭터·작은 그림은 따로 감싸서, 아래 도구 그림의 도우미 이름과 겹쳐도 서로 덮지 않아요
  (function boardSprites() {
  // 판 위 그림은 24×24(칸 48에 꼭 2배), 화면 위 작은 그림·광맥·변덕은 16×16. 채운 꼴 둘레에 테두리를 저절로 둘러요
  var N = 24;
  function blank(ch, w, h) { w = w || N; h = h || w; var g = []; for (var i = 0; i < h; i++) { g.push([]); for (var j = 0; j < w; j++) g[i].push(ch || '.'); } return g; }
  function rows(g) { return g.map(function (r) { return r.join(''); }); }
  function put(g, x, y, ch) { if (y >= 0 && y < g.length && x >= 0 && x < g[0].length) g[y][x] = ch; }
  function hl(g, y, x0, x1, ch) { for (var x = x0; x <= x1; x++) put(g, x, y, ch); }
  function ov(g, x0, y0, lines) { lines.forEach(function (l, j) { for (var i = 0; i < l.length; i++) { var c = l[i]; if (c !== ' ') put(g, x0 + i, y0 + j, c); } }); return g; }
  function outline(g, ch, diag) {
    ch = ch || 'o'; var h = g.length, w = g[0].length, add = [], D = diag ? [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, 1], [1, -1], [-1, -1]] : [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (var y = 0; y < h; y++) for (var x = 0; x < w; x++) { if (g[y][x] !== '.') continue; if (D.some(function (d) { var v = g[y + d[1]] && g[y + d[1]][x + d[0]]; return v && v !== '.' && v !== ch; })) add.push([x, y]); }
    add.forEach(function (p) { g[p[1]][p[0]] = ch; }); return g;
  }
  function disc(g, cx, cy, r, ch) { for (var y = 0; y < g.length; y++) for (var x = 0; x < g[0].length; x++) if ((x - cx) * (x - cx) + (y - cy) * (y - cy) <= r * r) g[y][x] = ch; return g; }
  // 왼쪽 위에서 빛: 한 글자로 채운 꼴을 밝은·보통·어두운 셋으로(t는 -1 왼위 ~ 1 오른아래)
  function shade(g, from, cx, cy, r, hi, mid, lo, a, b) { for (var y = 0; y < g.length; y++) for (var x = 0; x < g[0].length; x++) if (g[y][x] === from) { var t = ((x - cx) + (y - cy)) / (r * 1.42); g[y][x] = t < (a == null ? -0.35 : a) ? hi : t > (b == null ? 0.3 : b) ? lo : mid; } return g; }
  function hash(x, y, s) { var n = Math.sin(x * 12.9898 + y * 78.233 + (s || 0) * 37.719) * 43758.5453; return n - Math.floor(n); }

  // ---------- 바위·땅 ----------
  var ROCK_PAL = { e: '#a7adbc', t: '#8a90a0', u: '#767b8c', b: '#656a7a', k: '#565a6a', s: '#474b58', d: '#393c47', c: '#26282f', l: '#c9b49c', L: '#fff4c2' };
  var GROUND_PAL = { g: '#664630', a: '#5a3d29', A: '#4f3524', b: '#7a5538', z: '#4a3222', y: '#3d2a1c', p: '#86603f' };
  function rockRows(seed, light) {
    var r = Core.rngFrom(seed * 9973 + 11), g = blank('b'), i, x, y;
    function ri(a, b) { return a + Math.floor(r() * (b - a + 1)); }
    // 울퉁불퉁한 덩어리: 덩어리마다 왼위는 밝고 오른아래는 그늘
    for (i = 0; i < 6; i++) {
      var cx = ri(3, 20), cy = ri(3, 20), rr = 2.2 + r() * 2.6;
      for (y = 2; y < 21; y++) for (x = 2; x < 21; x++) { var dx = x - cx, dy = y - cy, q = dx * dx + dy * dy; if (q <= rr * rr) { var t = (dx + dy) / (rr * 1.42); g[y][x] = t < -0.45 ? 't' : t > 0.45 ? 'k' : 'u'; } else if (q <= (rr + 1) * (rr + 1) && dx + dy > 0 && g[y][x] === 'b') g[y][x] = 's'; }
    }
    // 금 하나: 어두운 줄 아래로 밝은 가장자리
    var px = ri(6, 17), py = ri(4, 8), n = ri(6, 10), dir = r() < 0.5 ? -1 : 1;
    for (i = 0; i < n && py < 20; i++) { g[py][px] = 'c'; if (g[py + 1][px] !== 'c') g[py + 1][px] = 't'; if (r() < 0.65) px = Math.max(3, Math.min(20, px + dir)); py++; }
    for (i = 0; i < 7; i++) { x = ri(3, 20); y = ri(3, 20); if (g[y][x] === 'b' || g[y][x] === 'u') g[y][x] = r() < 0.5 ? 's' : 'k'; }
    for (i = 0; i < 3; i++) { x = ri(3, 20); y = ri(3, 20); if (g[y][x] === 't') g[y][x] = 'e'; }
    // 모서리 깎기: 위·왼쪽은 빛, 아래·오른쪽은 그늘
    for (i = 0; i < N; i++) { g[0][i] = 'e'; g[1][i] = 't'; g[i][0] = 'e'; if (i > 0) g[i][1] = g[i][1] === 'c' ? 'c' : 't'; }
    for (i = 1; i < N; i++) { g[N - 3][i] = i > 1 ? 's' : g[N - 3][i]; g[i][N - 3] = i > 1 ? 's' : g[i][N - 3]; }
    for (i = 0; i < N; i++) { g[N - 2][i] = 'd'; g[i][N - 2] = 'd'; g[N - 1][i] = 'c'; g[i][N - 1] = 'c'; }
    g[0][N - 1] = 's'; g[0][N - 2] = 't'; g[N - 1][0] = 's'; g[N - 2][0] = 't'; g[1][N - 2] = 's'; g[N - 2][1] = 's';
    if (light) {   // 계단 위 바위: 틈으로 빛이 새요
      [[6, 5], [7, 6], [7, 7], [8, 8], [9, 9], [10, 9], [11, 10], [12, 11], [12, 12], [13, 13], [14, 14], [15, 14], [16, 15], [17, 16], [17, 17], [11, 9], [12, 8], [13, 8], [9, 10], [8, 11], [15, 15]].forEach(function (p) { g[p[1]][p[0]] = 'l'; });
      [[9, 9], [11, 10], [12, 11], [13, 13], [14, 14]].forEach(function (p) { g[p[1]][p[0]] = 'L'; });
    }
    return rows(g);
  }
  function groundRows(seed) {
    var r = Core.rngFrom(seed * 7919 + 100), g = blank('g'), i, x, y;
    function ri(a, b) { return a + Math.floor(r() * (b - a + 1)); }
    // 고르게 어두운 흙: 옅은 얼룩과 작은 자갈 몇 개만(숫자가 잘 읽히게)
    for (i = 0; i < 16; i++) { x = ri(1, 21); y = ri(1, 21); g[y][x] = 'a'; if (r() < 0.6) g[y][x + 1] = 'a'; if (r() < 0.3) g[y + 1][x] = 'a'; }
    for (i = 0; i < 5; i++) { x = ri(1, 22); y = ri(1, 22); g[y][x] = 'A'; }
    for (i = 0; i < 4; i++) { x = ri(2, 20); y = ri(2, 20); g[y][x] = 'b'; g[y][x + 1] = 'b'; g[y + 1][x] = 'A'; g[y + 1][x + 1] = 'A'; }
    for (i = 0; i < 4; i++) { x = ri(1, 22); y = ri(1, 22); g[y][x] = 'b'; }
    return rows(g);
  }
  SPR.rock = []; SPR.ground = [];
  for (var s = 0; s < 4; s++) { SPR.rock.push(mkSprite(rockRows(s), ROCK_PAL)); SPR.ground.push(mkSprite(groundRows(s), GROUND_PAL)); }
  SPR.stairRock = mkSprite(rockRows(2, true), ROCK_PAL);
  // 바위 옆 땅에 지는 그늘(위·왼쪽): 짙게 두 줄, 옅게 한 줄, 성기게 한 줄
  var top = blank(), left = blank();
  for (var i = 0; i < N; i++) { top[0][i] = top[1][i] = 'y'; top[2][i] = 'z'; if (i % 2 === 0) top[3][i] = 'z'; left[i][0] = left[i][1] = 'y'; left[i][2] = 'z'; if (i % 2 === 1) left[i][3] = 'z'; }
  SPR.shTop = mkSprite(rows(top), GROUND_PAL); SPR.shLeft = mkSprite(rows(left), GROUND_PAL);

  // ---------- 캐릭터(24×24). 몸은 같은 틀에, 모자·연장·옷 색으로 누군지 알아봐요 ----------
  var BODY_PAL = { o: '#1a1420', f: '#f0c39a', F: '#c9936a', e: '#1a1420', m: '#a86a4a', h: '#4a3020', n: '#3a2a20', N: '#c9a227', b: '#4a3426', B: '#2a1c14' };
  function body() {
    var g = blank(), y;
    hl(g, 4, 9, 14, 'h'); hl(g, 5, 8, 15, 'h');
    hl(g, 6, 8, 15, 'f'); put(g, 8, 6, 'h'); put(g, 15, 6, 'h');
    hl(g, 7, 8, 15, 'f'); hl(g, 8, 8, 15, 'f'); put(g, 10, 8, 'e'); put(g, 13, 8, 'e');
    hl(g, 9, 8, 15, 'f'); put(g, 15, 9, 'F'); hl(g, 10, 8, 15, 'f'); put(g, 11, 10, 'm'); put(g, 12, 10, 'm'); put(g, 15, 10, 'F');
    hl(g, 11, 9, 14, 'F');
    hl(g, 12, 7, 16, 'r'); put(g, 11, 12, 'F'); put(g, 12, 12, 'F'); put(g, 16, 12, 'R');
    hl(g, 13, 5, 18, 'r'); put(g, 18, 13, 'R'); put(g, 15, 13, 'R');
    for (y = 14; y <= 17; y++) { put(g, 5, y, 'r'); put(g, 6, y, 'R'); put(g, 7, y, 'o'); hl(g, y, 8, 15, 'r'); put(g, 15, y, 'R'); put(g, 16, y, 'o'); put(g, 17, y, 'r'); put(g, 18, y, 'R'); }
    put(g, 5, 17, 'f'); put(g, 6, 17, 'F'); put(g, 17, 17, 'f'); put(g, 18, 17, 'F');
    hl(g, 18, 7, 16, 'n'); put(g, 11, 18, 'N'); put(g, 12, 18, 'N');
    hl(g, 19, 8, 15, 'd'); put(g, 15, 19, 'D');
    hl(g, 20, 8, 10, 'd'); hl(g, 20, 13, 15, 'd'); put(g, 10, 20, 'D'); put(g, 15, 20, 'D');
    hl(g, 21, 7, 10, 'b'); hl(g, 21, 13, 16, 'b'); hl(g, 22, 7, 10, 'B'); hl(g, 22, 13, 16, 'B');
    return g;
  }
  function chr(fn, pal) { var g = body(); fn(g); outline(g); return mkSprite(rows(g), Object.assign({}, BODY_PAL, pal)); }
  var CHAR_DRAW = {
    // 광부: 노란 안전모와 전등, 곡괭이
    miner: [function (g) {
      ov(g, 6, 1, ['    yyyy    ', '  ylyyyyyY  ', ' ylygLLgyyY ', ' yyygLLgyyY ', 'YYYYYYYYYYYY']);
      ov(g, 0, 6, [' lppp ', 'pPPPPp', 'P    P']);
      for (var y = 8; y <= 20; y++) put(g, 2 + (y > 14 ? 1 : 0), y, y % 3 ? 'w' : 'W');
      put(g, 4, 17, 'f');
    }, { y: '#f2c14e', Y: '#b8862a', l: '#fff4c2', L: '#fffbe6', g: '#8a6a20', r: '#c4432b', R: '#8e2f20', d: '#3e5f8a', D: '#2c4466', p: '#a7adbc', P: '#6c7182', w: '#9a6a42', W: '#7a5232' }],
    // 해체공: 짙은 초록 모자, 보안경, 반사띠 조끼, 집게
    defuser: [function (g) {
      ov(g, 6, 1, ['    cccc    ', '  cCCccccv  ', ' cCcccccccv ', ' ccccccccvv ', 'vvvvvvvvvvvv']);
      ov(g, 7, 7, ['kgGGkkgGGk', 'kGGGkkGGGk']);
      hl(g, 15, 8, 15, 'y'); put(g, 15, 15, 'Y');
      ov(g, 1, 10, ['k k', 'k k', ' K ', ' K ', 'q q', 'q q', 'q q']); put(g, 4, 16, 'f'); put(g, 4, 17, 'f');
    }, { c: '#3a6a40', C: '#5f9a5a', v: '#22422a', d: '#5a4030', k: '#8a8fa0', K: '#5d6270', g: '#e8fbff', G: '#7fc8d8', r: '#4f8a4a', R: '#356438', y: '#e8d24a', Y: '#b8a030', q: '#c4432b', D: '#43302a', h: '#3a2a1a' }],
    // 노름꾼: 보라 헌팅캡에 꽂은 패, 조끼와 나비넥타이, 손에 쥔 패
    gambler: [function (g) {
      ov(g, 7, 1, ['  ww      ', '  wp      ', ' cwpcccc  ', 'cccccccccC', 'CCCCCCCCCCCC']);
      ov(g, 8, 12, ['   ww   ']); for (var y = 13; y <= 17; y++) { put(g, 11, y, 'w'); put(g, 12, y, 'w'); }
      put(g, 11, 13, 'p'); put(g, 12, 13, 'p'); put(g, 10, 13, 'p'); put(g, 13, 13, 'p');
      ov(g, 18, 13, [' wW', 'wwpW', 'wpwW', 'wwwW']); put(g, 17, 17, 'f');
      put(g, 13, 8, 'F');   // 한쪽 눈을 찡긋
    }, { c: '#6a3a7a', C: '#4a2458', w: '#efe7d6', W: '#b8b0a0', p: '#c4432b', r: '#8e4fa8', R: '#6a3580', d: '#2a2633', D: '#1d1a24', h: '#2a1a14' }],
    // 측량사: 챙 넓은 모자, 빨강·하양 측량 막대, 둘둘 만 도면
    surveyor: [function (g) {
      ov(g, 4, 2, ['     cccc     ', '    cccccc    ', '    BBBBBB    ', 'CCCCCCCCCCCCCCC']);
      for (var y = 0; y <= 22; y++) put(g, 21, y, Math.floor(y / 3) % 2 ? 'w' : 's');
      put(g, 19, 13, 'f'); put(g, 20, 13, 'f');   // 막대를 쥔 손
      ov(g, 1, 14, ['www', 'wWw', 'www', 'WWW']); put(g, 4, 16, 'f');
      ov(g, 9, 7, ['GG  GG']);
    }, { c: '#2f6a6a', C: '#214c4c', B: '#c9a46a', s: '#c4432b', w: '#efe7d6', W: '#b8b0a0', r: '#3e8a8a', R: '#2a6464', d: '#5a4a3a', D: '#43372b', G: '#2a2633', h: '#5a3a20' }],
    // 폭파공: 빨간 머리띠와 휘날리는 끝, 그을린 얼굴, 맨팔에 민소매, 다발 화약
    blaster: [function (g) {
      ov(g, 6, 2, ['   h hh h ', '  hhhhhhhh ', ' QQQQQQQQQQ', '  hhhhhhhh   ']);
      ov(g, 17, 3, [' QQ', 'QQ ', ' Q ']);
      put(g, 9, 9, 'k'); put(g, 14, 10, 'k'); put(g, 12, 7, 'k');
      for (var y = 13; y <= 16; y++) { put(g, 5, y, 'f'); put(g, 6, y, 'F'); put(g, 17, y, 'f'); put(g, 18, y, 'F'); }
      ov(g, 0, 9, ['  y ', '  Y ', ' xT ', 'TTTT', 'TtTt', 'TtTt', 'TtTt', 'aaaa', 'TtTt']); put(g, 4, 17, 'f');
    }, { h: '#2a1a14', Q: '#d0342c', k: '#8a6a5a', r: '#e0782b', R: '#a8521c', T: '#c4432b', t: '#8e2f20', a: '#e8d24a', x: '#4a3a2a', y: '#fff4c2', Y: '#ffb347', d: '#4a3a2a', D: '#3a2c1e' }],
    // 세공사: 회색 머리, 한쪽 눈에 확대경, 금빛 조끼, 손바닥 위 보석
    jeweler: [function (g) {
      ov(g, 8, 3, ['  gggg  ', ' gggggg ', 'gGGGGGGg', 'g      g']);
      ov(g, 12, 6, [' kkk', 'kLLlk', 'kLlLk', ' kkk']);
      for (var y = 13; y <= 17; y++) { put(g, 11, y, 'w'); put(g, 12, y, 'w'); }
      put(g, 9, 14, 'N'); put(g, 9, 16, 'N');
      ov(g, 18, 13, [' tT', 'tttT', ' tT']); put(g, 17, 16, 'f'); put(g, 18, 16, 'f');
    }, { g: '#a59fb3', G: '#d0cadb', k: '#6a6070', L: '#9fd8e0', l: '#ffffff', w: '#efe7d6', r: '#c9a227', R: '#8a6a14', d: '#5a4a3a', D: '#43372b', t: '#5fe0e8', T: '#2a8f99' }],
    // 광맥꾼: 자주색 안전모, 가방끈을 비스듬히 메고 허리에 망태
    veiner: [function (g) {
      ov(g, 6, 1, ['    cccc    ', '  cCcccccC  ', ' cCcgLgccC  ', ' ccccccccCC ', 'CCCCCCCCCCCC']);
      for (var i = 0; i < 6; i++) put(g, 8 + i, 12 + i, 'w');
      ov(g, 14, 16, ['  wwww', ' wWWWW', ' WWWWW', '  WWW ']);
    }, { c: '#b84f7a', C: '#7a2f52', g: '#8a6a20', L: '#fff4c2', r: '#9a4466', R: '#6e2e48', w: '#c9a46a', W: '#8a6a3a', d: '#3e5f8a', D: '#2c4466', h: '#3a2014' }],
    // 갱 반장: 흰 안전모에 빨간 줄, 콧수염, 호루라기, 작업 일지
    foreman: [function (g) {
      ov(g, 6, 1, ['    wqqw    ', '  wwwqqwwW  ', ' wwwwqqwwwW ', ' wwwwqqwwwW ', 'WWWWWWWWWWWW']);
      ov(g, 9, 9, [' hhhh ', 'h hh h']); put(g, 11, 10, 'h'); put(g, 12, 10, 'h');
      put(g, 13, 13, 'y'); put(g, 13, 14, 'y'); put(g, 14, 14, 'y');
      ov(g, 0, 12, [' bbbb', 'bpppb', 'bplpb', 'bpppb', 'bplpb', 'bbbbb']); put(g, 5, 17, 'f');
    }, { w: '#efe7d6', W: '#b8b0a0', q: '#c4432b', h: '#4a3020', r: '#3d6fb8', R: '#2a4f8a', d: '#2a2633', D: '#1d1a24', y: '#ffd25a', b: '#7a5232', p: '#e9dfc8', l: '#8a8496' }],
    // 목수: 갈색 두건과 귀에 꽂은 연필, 어깨에 멘 버팀목, 앞치마, 망치
    carpenter: [function (g) {
      ov(g, 7, 2, ['  hhhhhh  ', ' hhhhhhhH ', 'HHHHHHHHHHH']); put(g, 16, 5, 'H'); put(g, 17, 6, 'H');
      put(g, 16, 6, 'y'); put(g, 16, 7, 'y');
      for (var y = 1; y <= 20; y++) { put(g, 19, y, 'b'); put(g, 20, y, y % 4 ? 'B' : 'k'); }
      put(g, 18, 13, 'f');
      for (y = 14; y <= 18; y++) hl(g, y, 9, 14, y === 14 ? 'A' : 'a');
      ov(g, 0, 12, ['KKKK', 'KKKK', '  w ', '  w ', '  w ', '  w ']); put(g, 4, 17, 'f');
    }, { h: '#8a5a3a', H: '#6b4426', y: '#e8d24a', b: '#c9894a', B: '#9a6532', k: '#6b4426', a: '#c9a46a', A: '#a8864a', r: '#7a6a4a', R: '#5a4a32', d: '#4a3a2a', D: '#3a2c1e', K: '#8a8fa0', w: '#9a6a42' }],
    // 화약 장수: 챙 넓은 잿빛 모자, 빨간 목도리, 긴 외투, 허리춤의 화약통
    powderman: [function (g) {
      ov(g, 5, 2, ['    hhhhhh    ', '    hhhhhh    ', '   kkkkkkkk   ', 'HHHHHHHHHHHHHH']);
      hl(g, 12, 7, 16, 'S'); put(g, 9, 13, 'S'); put(g, 9, 14, 'S'); put(g, 8, 14, 's');
      hl(g, 19, 7, 16, 'r'); put(g, 16, 19, 'R'); hl(g, 20, 7, 10, 'r'); hl(g, 20, 13, 16, 'r'); put(g, 16, 20, 'R');
      ov(g, 18, 14, ['  y ', ' Y  ', 'KKKKK', 'KkKkK', 'xxxxx', 'KkKkK', 'KKKKK']); put(g, 17, 17, 'f');
    }, { h: '#5d6270', H: '#3a3d48', k: '#2a2633', S: '#c4432b', s: '#8e2f20', r: '#6a7080', R: '#4a4f5c', d: '#3a3542', D: '#2a2633', K: '#9a6532', x: '#3a2a20', y: '#fff4c2', Y: '#ffb347' }]
  };
  var MINER_KEEP = CHAR_DRAW.miner;
  SPR.miner = chr(MINER_KEEP[0], MINER_KEEP[1]);
  SPR.minerBy = {}; CHARACTERS.forEach(function (c) { var d = CHAR_DRAW[c.id]; SPR.minerBy[c.id] = d ? chr(d[0], d[1]) : chr(MINER_KEEP[0], Object.assign({}, MINER_KEEP[1], { r: c.color })); });
  // 목수가 세운 기둥(R141): 위아래 가로대와 굵은 기둥, 나뭇결과 못
  var PIL = blank();
  for (var y0 = 2; y0 <= 5; y0++) hl(PIL, y0, 2, 21, y0 === 2 ? 'B' : y0 === 5 ? 'd' : 'b');
  for (y0 = 6; y0 <= 17; y0++) { hl(PIL, y0, 8, 15, 'b'); put(PIL, 8, y0, 'B'); put(PIL, 9, y0, 'B'); put(PIL, 15, y0, 'd'); if (y0 % 4 === 1) put(PIL, 11, y0, 'd'); if (y0 % 5 === 2) put(PIL, 13, y0, 'd'); }
  for (y0 = 18; y0 <= 21; y0++) hl(PIL, y0, 2, 21, y0 === 18 ? 'B' : y0 === 21 ? 'd' : 'b');
  [[4, 3], [19, 3], [4, 19], [19, 19]].forEach(function (p) { put(PIL, p[0], p[1], 'n'); });
  hl(PIL, 4, 6, 9, 'd'); hl(PIL, 20, 13, 17, 'd'); put(PIL, 12, 4, 'd'); put(PIL, 7, 19, 'd');
  SPR.pillar = mkSprite(rows(outline(PIL)), { o: '#2a1c12', b: '#9a6532', B: '#c9894a', d: '#6b4426', n: '#a7adbc' });

  // ---------- 분필 자국 ----------
  function chalkLine(g, x0, y0, x1, y1, bow) {
    for (var k = 0; k <= 80; k++) {
      var t = k / 80, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, b = Math.sin(t * Math.PI) * bow;
      x += b * 0.7; y -= b * 0.7;
      var w = t < 0.06 || t > 0.94 ? 0 : 1;
      for (var dx = 0; dx <= w; dx++) for (var dy = 0; dy <= w; dy++) put(g, Math.round(x) + dx, Math.round(y) + dy, 'w');
    }
  }
  function chalkTex(g) { for (var y = 0; y < g.length; y++) for (var x = 0; x < g[0].length; x++) if (g[y][x] === 'w') { var h = hash(x, y, 3); g[y][x] = h < 0.08 ? '.' : h < 0.3 ? 'W' : 'w'; } return g; }
  var CX = blank(); chalkLine(CX, 5, 4, 18, 18, 0.8); chalkLine(CX, 18, 5, 5, 18, -0.6); chalkTex(CX);
  var CHALK = rows(CX), CHALK_PAL = { w: '#ece6da', W: '#bdb5a5' };
  SPR.chalkX = mkSprite(CHALK, CHALK_PAL);
  var CO = blank();
  for (var yy = 0; yy < N; yy++) for (var xx = 0; xx < N; xx++) { var dd = Math.sqrt((xx - 11.5) * (xx - 11.5) + (yy - 11.8) * (yy - 11.8)), ang = Math.atan2(yy - 11.8, xx - 11.5); var rr0 = 7.4 + (ang > -1.6 && ang < -0.9 ? 0.6 : 0); if (dd >= rr0 - 1.2 && dd <= rr0 + 1.1) CO[yy][xx] = 'w'; }
  put(CO, 13, 3, 'w'); put(CO, 14, 3, 'w'); put(CO, 15, 4, 'w'); chalkTex(CO);
  SPR.chalkO = mkSprite(rows(CO), CHALK_PAL);
  // 바랜 분필 자국: 같은 꼴을 흐린 색으로, 군데군데 지워지게
  function faded(r) { return r.map(function (line, y) { return line.split('').map(function (ch, x) { if (ch !== 'w' && ch !== 'W') return ch; var h = hash(x, y, 9); return h < 0.3 ? '.' : (h < 0.6 || ch === 'W') ? 'v' : 'u'; }).join(''); }); }
  var FADE_PAL = { u: '#a39b8a', v: '#7c7568' };
  SPR.chalkXFaded = mkSprite(faded(CHALK), FADE_PAL); SPR.chalkOFaded = mkSprite(faded(rows(CO)), FADE_PAL);

  // ---------- 계단: 돌 테두리 안으로 계단이 멀어질수록 어두워져요 ----------
  var ST = blank('r');
  for (var q = 0; q < N; q++) { ST[0][q] = ST[N - 1][q] = ST[q][0] = ST[q][N - 1] = 'o'; }
  for (q = 1; q < N - 1; q++) { ST[1][q] = 'R'; ST[q][1] = 'R'; ST[N - 2][q] = 'D'; ST[q][N - 2] = 'D'; }
  for (yy = 3; yy <= 20; yy++) for (xx = 3; xx <= 20; xx++) ST[yy][xx] = 'x';
  hl(ST, 2, 3, 20, 'D'); for (yy = 3; yy <= 20; yy++) put(ST, 2, yy, 'D');
  var NOSE = ['1', '2', '3', '4', '5', '6'], TREAD = ['a', 'b', 'c', 'd', 'e', 'f'];
  for (var k = 0; k < 6; k++) { var y1 = 20 - k * 3, inset = Math.floor(k * 0.7); hl(ST, y1 - 2, 3 + inset, 20 - inset, NOSE[k]); hl(ST, y1 - 1, 3 + inset, 20 - inset, TREAD[k]); hl(ST, y1, 3 + inset, 20 - inset, TREAD[k]); put(ST, 3 + inset, y1 - 1, 'x'); put(ST, 20 - inset, y1, 'x'); }
  SPR.stair = mkSprite(rows(ST), { o: '#1f1710', r: '#7d6a55', R: '#a8927a', D: '#4a3c2e', x: '#0b0806', '1': '#d8c4a8', '2': '#a8927a', '3': '#7d6a55', '4': '#584a3a', '5': '#3a3026', '6': '#262018', a: '#a8927a', b: '#86735c', c: '#5f5040', d: '#42382c', e: '#2c241c', f: '#1a1510' });

  // ---------- 그을음(발파 자리) ----------
  function scorchRows(embers) {
    var g = blank(), x, y;
    for (y = 0; y < N; y++) for (x = 0; x < N; x++) {
      var dx = x - 11.5, dy = y - 12, d = Math.sqrt(dx * dx + dy * dy), a = Math.atan2(dy, dx), R = 7.2 + 1.4 * Math.sin(a * 3 + 1) + 0.9 * Math.sin(a * 5 + 2);
      if (d < R * 0.55) g[y][x] = 'x'; else if (d < R * 0.8) g[y][x] = hash(x, y, 1) < 0.25 ? 'y' : 'X'; else if (d < R) g[y][x] = 'y'; else if (d < R + 2.5 && hash(x, y, 2) < 0.25) g[y][x] = 'y';
    }
    [[0.4, 10], [2.1, 10.5], [3.6, 9.8], [5.0, 10.2]].forEach(function (p) { for (var t = 7; t < p[1]; t += 1) put(g, Math.round(11.5 + Math.cos(p[0]) * t), Math.round(12 + Math.sin(p[0]) * t), 'y'); });
    if (embers) [[10, 11, 'r'], [11, 11, 'o'], [12, 12, 'r'], [13, 11, 'r'], [10, 13, 'r'], [12, 10, 'O'], [14, 13, 'r'], [9, 12, 'o']].forEach(function (p) { put(g, p[0], p[1], p[2]); });
    return rows(g);
  }
  SPR.scorch = mkSprite(scorchRows(true), { y: '#3b2a1e', X: '#2c2a2e', x: '#1e1f26', r: '#c4432b', o: '#ff8a3d', O: '#ffd25a' });
  SPR.scorchDust = mkSprite(scorchRows(false), { y: '#4a3222', X: '#33282a', x: '#26242a' });

  // ---------- 보물: 1단계 금 알갱이(R24), 2단계 청록 보석, 3단계 금잔 ----------
  var NG = blank(); disc(NG, 11.5, 13, 4.3, 'y'); disc(NG, 8, 11.5, 2.8, 'y'); disc(NG, 15.2, 14.6, 2.9, 'y'); disc(NG, 13.8, 9.6, 2.6, 'y'); disc(NG, 8.6, 15.8, 2.3, 'y');
  shade(NG, 'y', 11.5, 12.5, 5.5, 'h', 'y', 'd', -0.45, 0.35); [[12, 13], [10, 14], [14, 12]].forEach(function (p) { put(NG, p[0], p[1], 'd'); put(NG, p[0] - 1, p[1] - 1, 'h'); });
  put(NG, 7, 10, 'w'); put(NG, 8, 10, 'w'); put(NG, 7, 11, 'w'); put(NG, 13, 8, 'w');
  outline(NG); ov(NG, 18, 3, [' s ', 'sws', ' s ']);
  SPR.nugget = mkSprite(rows(NG), { o: '#4a2e08', h: '#ffe48a', y: '#f2c14e', d: '#b8862a', w: '#fffbe6', s: '#fff1b8' });
  var GM = blank(), gem = [[6, 9, 14], [7, 8, 15], [8, 7, 16], [9, 5, 18], [10, 6, 17], [11, 7, 16], [12, 8, 15], [13, 9, 14], [14, 10, 13], [15, 11, 12]];
  gem.forEach(function (r) { var y = r[0] + 1; for (var x = r[1]; x <= r[2]; x++) { var c; if (r[0] <= 8) c = x < 10 ? 'h' : x > 14 ? 'd' : 'c'; else if (r[0] === 9) c = x < 9 ? 'c' : x > 15 ? 'D' : 'C'; else c = x === 11 ? 'h' : x < 12 ? 'c' : 'd'; GM[y][x] = c; } });
  hl(GM, 7, 10, 13, 'w'); put(GM, 9, 7, 'w'); put(GM, 8, 8, 'h'); put(GM, 14, 12, 'D'); put(GM, 15, 12, 'D');
  outline(GM); ov(GM, 18, 4, [' s ', 'sws', ' s ']);
  SPR.gem = mkSprite(rows(GM), { o: '#0a3a40', h: '#c8fdff', c: '#5fe0e8', C: '#3fc4cf', d: '#2a8f99', D: '#1d6b73', w: '#ffffff', s: '#c8fdff' });
  var RL = blank();
  hl(RL, 4, 6, 17, 'h'); hl(RL, 5, 6, 17, 'h'); hl(RL, 5, 7, 16, 'i'); hl(RL, 6, 6, 17, 'y');
  [[7, 6, 17], [8, 7, 16], [9, 7, 16], [10, 8, 15], [11, 9, 14], [12, 10, 13]].forEach(function (r) { hl(RL, r[0], r[1], r[2], 'y'); put(RL, r[1], r[0], 'h'); put(RL, r[1] + 1, r[0], 'h'); put(RL, r[2], r[0], 'd'); if (r[2] - r[1] > 5) put(RL, r[2] - 1, r[0], 'd'); });
  hl(RL, 6, 6, 17, 'y'); put(RL, 6, 6, 'h'); put(RL, 17, 6, 'd');
  hl(RL, 13, 11, 12, 'd'); hl(RL, 14, 10, 13, 'y'); put(RL, 13, 14, 'd'); put(RL, 10, 14, 'h'); hl(RL, 15, 11, 12, 'y'); put(RL, 12, 15, 'd'); hl(RL, 16, 11, 12, 'y'); put(RL, 12, 16, 'd');
  hl(RL, 17, 9, 14, 'y'); put(RL, 9, 17, 'h'); put(RL, 14, 17, 'd'); hl(RL, 18, 8, 15, 'd'); put(RL, 8, 18, 'y'); put(RL, 9, 18, 'y');
  ov(RL, 10, 8, [' rr ', 'rRrr', ' rr ']); put(RL, 11, 8, 'R');
  outline(RL); ov(RL, 18, 1, [' s ', 'sws', ' s ']);
  SPR.relic = mkSprite(rows(RL), { o: '#4a2e08', h: '#ffe48a', y: '#f2c14e', d: '#b8862a', i: '#7a5212', r: '#c4432b', R: '#ff9a8a', w: '#fffbe6', s: '#fff1b8' });
  SPR.tier = { 1: SPR.nugget, 2: SPR.gem, 3: SPR.relic };
  // 지뢰: 가시 돋친 붉은 공
  var MN = blank();
  for (var sp = 2; sp <= 5; sp++) { var tip = sp === 2 ? 'K' : 'k'; put(MN, 11, sp, tip); put(MN, 12, sp, tip); put(MN, 11, 23 - sp, tip); put(MN, 12, 23 - sp, tip); put(MN, sp, 11, tip); put(MN, sp, 12, tip); put(MN, 23 - sp, 11, tip); put(MN, 23 - sp, 12, tip); }
  for (sp = 4; sp <= 6; sp++) { var tp = sp === 4 ? 'K' : 'k'; put(MN, sp, sp, tp); put(MN, 23 - sp, sp, tp); put(MN, sp, 23 - sp, tp); put(MN, 23 - sp, 23 - sp, tp); }
  disc(MN, 11.5, 11.5, 5.6, 'r'); shade(MN, 'r', 11.5, 11.5, 5.6, 'h', 'r', 'R', -0.45, 0.3); put(MN, 9, 9, 'w'); put(MN, 10, 9, 'h'); put(MN, 9, 8, 'h');
  outline(MN);
  SPR.mine = mkSprite(rows(MN), { o: '#2a0a0e', r: '#c4432b', R: '#7a1f1a', h: '#ff8a5a', w: '#ffd0b0', k: '#6c7182', K: '#a7adbc' });
  // 큰 덩이 단면: 칸을 가득 채운 금빛 원석
  var CK = blank('y'), cr = Core.rngFrom(4242);
  for (var ci = 0; ci < 14; ci++) { var fx = 3 + Math.floor(cr() * 18), fy = 3 + Math.floor(cr() * 18), fr = 1.5 + cr() * 2.2; for (yy = 2; yy < 22; yy++) for (xx = 2; xx < 22; xx++) { var ex = xx - fx, ey = yy - fy; if (ex * ex + ey * ey <= fr * fr) CK[yy][xx] = ex + ey < -fr * 0.5 ? 'h' : ex + ey > fr * 0.6 ? 'd' : 'y'; else if (ex * ex + ey * ey <= (fr + 1) * (fr + 1) && ex + ey > 0 && CK[yy][xx] === 'y') CK[yy][xx] = 'D'; } }
  for (ci = 0; ci < 6; ci++) put(CK, 3 + Math.floor(cr() * 18), 3 + Math.floor(cr() * 18), 'w');
  for (q = 0; q < N; q++) { CK[0][q] = CK[N - 1][q] = CK[q][0] = CK[q][N - 1] = 'b'; }
  for (q = 1; q < N - 1; q++) { CK[1][q] = 'H'; CK[q][1] = 'H'; CK[N - 2][q] = 'g'; CK[q][N - 2] = 'g'; }
  SPR.chunk = mkSprite(rows(CK), { b: '#6a440c', g: '#a8781c', H: '#ffe48a', y: '#f2c14e', h: '#ffd970', d: '#c9962e', D: '#a8781c', w: '#fffbe6' });
  // 자갈: 작은 돌 셋
  var PB = blank(); disc(PB, 9, 13, 3.2, 'c'); disc(PB, 15, 12, 2.6, 'C'); disc(PB, 12.5, 16, 2.4, 'c');
  shade(PB, 'c', 10, 13, 3.5, 'h', 'c', 's'); shade(PB, 'C', 15, 12, 2.6, 'h', 'c', 's');
  outline(PB);
  SPR.pebble = mkSprite(rows(PB), { o: '#26282f', h: '#a7adbc', c: '#767b8c', s: '#4a4e5b' });

  // ---------- 화면 위 작은 그림(16×16) ----------
  function sm(lines) { var g = blank('.', 16); ov(g, 0, 0, lines.map(function (l) { return l.replace(/\./g, ' '); })); return g; }
  var HEART = sm(['', '', '..RRRR....RRRR', '.RhhRRRR..RRRRRR', '.RhRRRRRRRRRRRDR', '.RRRRRRRRRRRRRDR', '.RRRRRRRRRRRRRDR', '..RRRRRRRRRRRDR', '...RRRRRRRRRDR', '....RRRRRRRDR', '.....RRRRRDR', '......RRRDR', '.......RR']);
  HEART = rows(outline(HEART));
  SPR.heart = mkSprite(HEART, { o: '#3a0f14', R: '#e5484d', h: '#ffc2c4', D: '#b02a32' });
  SPR.heartE = mkSprite(HEART.map(function (r) { return r.replace(/[RhD]/g, 'e'); }), { o: '#4a4556', e: '#25212d' });
  // 금고: 동전 꾸러미(은·구리를 번갈아 쌓음)
  var CN = blank('.', 16);
  function coin(cx, top, face, hi, edge, dark) { hl(CN, top, cx - 3, cx + 3, hi); hl(CN, top + 1, cx - 4, cx + 4, face); hl(CN, top + 2, cx - 3, cx + 3, face); put(CN, cx - 2, top + 1, hi); put(CN, cx - 1, top + 1, hi); hl(CN, top + 3, cx - 4, cx + 4, edge); for (var x = cx - 4; x <= cx + 4; x += 2) put(CN, x, top + 3, dark); hl(CN, top + 4, cx - 3, cx + 3, dark); }
  coin(8, 9, 'c', 'C', 'c', 'k'); coin(7, 7, 's', 'S', 's', 'z'); coin(8, 5, 'c', 'C', 'c', 'k'); coin(7, 2, 's', 'S', 's', 'z');
  SPR.coins = mkSprite(rows(outline(CN)), { o: '#3a240e', c: '#c07a3a', C: '#f0a868', k: '#7a4a1e', s: '#d9d2c3', S: '#ffffff', z: '#8a8496' });
  var PO = sm(['', '...yy....yy', '....yyyyyy', '......BB', '.....bBBb', '....bbbbbb', '...bhbbbbbb', '..bhbbbbbbbB', '..bhbbbbbbbB', '..bbbbbbbbbB', '..bbbbbbbbBB', '...bbbbbbBB', '....BBBBBB']);
  ov(PO, 0, 0, ['', '', '', '', '', '', '', '', '', '      y', '     yYy', '      y']);
  SPR.pouch = mkSprite(rows(outline(PO)), { o: '#2a1c12', b: '#9a6532', h: '#c9894a', B: '#6b4426', y: '#e8d24a', Y: '#a8781c' });
  var DE = sm(['', '...pppppppP', '...pllllppPP', '...ppppppppp', '...pllllllpp', '...ppppppppp', '...plllllppp', '...ppppppppp', '...pllllpppp', '...ppppppppp', '...pppppprrp', '...ppppprRrr', '...ppppprrrr', '...pppppprrp', '...pppppppp']);
  SPR.deed = mkSprite(rows(outline(DE)), { o: '#3a3542', p: '#e9dfc8', P: '#b8ad94', l: '#a59fb3', r: '#b8322a', R: '#ff7a6a' });
  var EM = sm(['', '', '......y', '.....yhy', '.....yhy.y', '....yhhhyy', '....yhwhy', '.....hhh', '...rrhhhrr', '..rrhhyhhrr', '..rhyyyyyhr', '..rrhhyhhRr', '...rRRRRRr', '....rrrrr']);
  SPR.emberOn = mkSprite(rows(outline(EM)), { o: '#3a0f0c', r: '#8a2f22', R: '#5a1c14', h: '#e8743a', y: '#ffb347', w: '#fff4c2' });
  var EO = sm(['', '', '', '', '.......k', '......k', '.......k', '', '...ddddddd', '..ddkddddd', '..dkkdddddd', '..ddddddkdd', '...dkkkkkd', '....ddddd']);
  SPR.emberOff = mkSprite(rows(outline(EO)), { o: '#1d1a24', d: '#3a3542', k: '#4f4a5c' });
  var CA = sm(['.......y', '......yhy', '......yhy', '......yWy', '.......k', '.....wwwwW', '.....wwwwW', '.....wwwwW', '.....wwwwW', '.....wwwwW', '.....wwwwW', '.....wwwwW', '...ppppppppp', '...PPPPPPPPP']);
  put(CA, 5, 6, 'W'); put(CA, 5, 7, 'W'); put(CA, 6, 5, 'v');
  SPR.candleIc = mkSprite(rows(outline(CA)), { o: '#2a2633', y: '#ff9a3d', h: '#ffd25a', W: '#c9c0ad', k: '#1a120b', w: '#efe7d6', v: '#ffffff', p: '#9aa0b0', P: '#6c7182' });
  var PI = blank('.', 16); disc(PI, 8, 5, 3.6, 'R'); shade(PI, 'R', 8, 5, 3.6, 'h', 'R', 'r'); put(PI, 6, 3, 'w');
  for (var py0 = 9; py0 <= 14; py0++) put(PI, 8, py0, py0 < 10 ? 'r' : 'k'); outline(PI);
  SPR.pin = mkSprite(rows(PI), { o: '#3a0f0c', R: '#c4432b', r: '#7a2f28', h: '#ff7a6a', w: '#ffd0c8', k: '#c9c3d6' });

  // ---------- 광맥 표지판 기호(16×16): 5×5 칸 그림. y 보물, r 지뢰, g 빈칸 ----------
  var RP = { o: '#4a4556', k: '#1d1a24', y: '#f2c14e', h: '#fff1b8', Y: '#b8862a', r: '#c4432b', R: '#ff8a5a', g: '#3a3542', w: '#e6e1d6', l: '#c9a227' };
  function rule(cells, extra) {
    var g = blank('k', 16);
    for (var q = 0; q < 16; q++) { g[0][q] = g[15][q] = g[q][0] = g[q][15] = 'o'; }
    cells.forEach(function (line, j) { for (var i = 0; i < 5; i++) { var c = line[i], x = 1 + i * 3, y = 1 + j * 3; if (c === 'y') { g[y][x] = 'h'; g[y][x + 1] = 'y'; g[y + 1][x] = 'y'; g[y + 1][x + 1] = 'Y'; } else if (c === 'r') { g[y][x] = 'R'; g[y][x + 1] = 'r'; g[y + 1][x] = 'r'; g[y + 1][x + 1] = 'r'; } else if (c === 'g') { g[y][x] = 'g'; g[y][x + 1] = 'g'; g[y + 1][x] = 'g'; g[y + 1][x + 1] = 'g'; } } });
    if (extra) extra(g);
    return mkSprite(rows(g), RP);
  }
  function ring(g, x0, y0, x1, y1, ch) { for (var x = x0; x <= x1; x++) { g[y0][x] = ch; g[y1][x] = ch; } for (var y = y0; y <= y1; y++) { g[y][x0] = ch; g[y][x1] = ch; } }
  SPR.rules = {
    plain: rule(['ggggg', 'ggggg', 'ggggg', 'ggggg', 'ggggg']),
    pair: rule(['.....', '.yy..', '.....', '...y.', '...y.']),
    lonely: rule(['y...y', '.....', '..y..', '.....', 'y...y'], function (g) { ring(g, 6, 6, 9, 9, 'g'); ring(g, 4, 4, 11, 11, 'g'); }),
    rows: rule(['yyyyy', '.....', 'yyyyy', '.....', 'yyyyy']),
    tally: rule(['...y.', '.....', '..y.y', '.....', '.....'], function (g) { put(g, 2, 1, 'w'); put(g, 2, 2, 'w'); put(g, 2, 7, 'w'); put(g, 2, 8, 'w'); put(g, 4, 7, 'w'); put(g, 4, 8, 'w'); put(g, 2, 13, 'g'); put(g, 3, 13, 'g'); put(g, 4, 13, 'g'); }),
    minepair: rule(['.....', '.rr..', '.....', '...r.', 'y..r.']),
    border: rule(['yyyyy', 'y...y', 'y...y', 'y...y', 'yyyyy'], function (g) { ring(g, 5, 5, 10, 10, 'g'); }),
    cols: rule(['y.y.y', 'y.y.y', 'y.y.y', 'y.y.y', 'y.y.y']),
    diag: rule(['.....', '.y...', '..y..', '....y', '...y.']),
    trio: rule(['.....', 'yy...', '.y...', '...y.', '..yy.']),
    band: rule(['r...r', '.....', '..y..', '.....', 'r...r'], function (g) { ring(g, 4, 4, 11, 11, 'l'); })
  };
  // 광산 변덕 기호(16×16)
  function mut(lines, pal) { var g = sm(lines); return mkSprite(rows(outline(g, 'o', true)), Object.assign({ o: '#1d1a24' }, pal)); }
  SPR.muts = {
    blur: mut(['', '', '...ww...ww', '...ww...ww', '...ww...ww', '...wwwwwwwa', '....awwwwwwa', '........ww....a', '........ww...aaa', '........ww....a', '........ww', '.........a', '..a', '.aaa......a', '..a'], { w: '#ff9a4d', a: '#a8642a' }),
    twin: mut(['', '', '', '...k......k', '..kRk....kRk', '.kRRRk..kRRRk', '..kRk....kRk', '...k......k', '', '', '', '', '', '', ''].map(function (l) { return l; }), { k: '#6c7182', R: '#c4432b' }),
    sleepy: mut(['.........zzzz', '...........z', '..........z', '.........zzzz', '', '.......hhhhh', '.......ppppp', '....hhhPPPPP', '....pppPPPPP', '.hhhPPPPPPPP', '.pppPPPPPPPP', '.PPPPPPPPPPP'], { z: '#c9c3d6', h: '#c9b49c', p: '#a8927a', P: '#7d6a55' }),
    noprobe: mut(['', '..ss', '.ssss', '..ssss', '...ssss', '....ss', '.....s.....r...r', '......s.....r.r', '.......s.....r', '............r.r', '...........r...r'], { s: '#c9b49c', r: '#e5484d' }),
    nap: mut(['.........zzzz', '...........z', '..........z', '.........zzzz', '', '..yyyyyyy', '.yhhhhhhhy', '.yhyyyyydy', '.yhyyyyydy', '.yhyyyyydy', '.yddddddddy', '..yyyyyyy'], { z: '#c9c3d6', y: '#a8781c', h: '#ffd970', d: '#c9962e' }),
    quake: mut(['', '...r', '..r.r.......r', '.r...r.....r.r', 'r.....r...r...r', '.......r.r', '........r', '', '', '....r', '...r.r....r', '..r...r..r.r', '.r.....rr...r'], { r: '#e5484d' })
  };
  })();
  // 도구·유물 아이콘(10×10). 비슷한 것끼리 모양이 겹치지 않게: 명함(가로, 겹친 두 장)과 마지막 패(세로, 스페이드), 무쇠 투구(단단)와 금 간 투구(쪼개짐), 굵은 초(뭉툭, 촛농)와 화면의 초
  SPR.icons = {
    // 유물 아이콘
    kCandle: mkSprite(["....y.....", "...yhy....", "...yhy....", "....k.....", ".LLLLLLLL.", "LLLlLLlLwL", "LlLllLllw.", ".lLlllllw.", ".lllllllw.", "oooooooooo"], { y: '#ffd25a', h: '#fff4c2', k: '#1a120b', L: '#fbf4e4', l: '#d9ccb2', w: '#a8927a', o: '#3d2a1c' }),
    kHelm: mkSprite(["...oooo...", "..oGGggo..", ".oGGgggdo.", ".oGggggdo.", ".oGggggdo.", ".odrddrdo.", "oggggggggo", "oddddddddo", ".oooooooo.", ".........."], { o: '#454956', g: '#9aa0b0', G: '#d9dde6', d: '#6c7182', r: '#2a2633' }),
    kCrack: mkSprite(["...oo...gg", "..oGGk...g", ".oGGgk....", ".oGgggkoo.", ".oGggkgdo.", ".odrdkddo.", "ogggggkggo", "oddddddkdo", ".oooooooo.", ".........."], { o: '#454956', g: '#7a7680', G: '#a09ca6', d: '#4d4a56', r: '#a0603a', k: '#e5484d' }),
    kWick: mkSprite(["....y.....", "...yhy....", "...yhy....", "....y.....", "....k.....", "..wwwwww..", "..wllllw..", ".oooooooo.", "..........", ".........."], { y: '#ffd25a', h: '#fff4c2', k: '#3d2a1c', w: '#c9b49c', l: '#efe7d6', o: '#3d2a1c' }),
    kBoots: mkSprite(["..........", "..oooo....", "..obbo....", "w.obbo....", "..obbo....", "w.obbboo..", "..obbbbbo.", "w.obBbbbbo", "..kkkkkkkk", ".........."], { o: '#3d2a1c', b: '#9a6532', B: '#c9894a', k: '#2a1c12', w: '#c9c3d6' }),
    kBook: mkSprite([".oooooooo.", ".okbbbbbo.", ".okxbbxbo.", ".okbxxbbo.", ".okbxxbbo.", ".okxbbxbo.", ".okbbbbbo.", ".okbbbbbo.", ".owwwwwwo.", ".oooooooo."], { o: '#2a1c12', k: '#4a3222', b: '#80583a', x: '#e6e1d6', w: '#e9dfc8' }),
    kLamp: mkSprite(["....y.....", "...yhy....", "....y.....", "...oko....", "..oggggo..", ".oggggggo.", ".oggggggo.", "..oggggo..", "...oooo...", ".........."], { y: '#ffd25a', h: '#fff4c2', o: '#3d2a1c', k: '#3d2a1c', g: '#a8781c' }),
    kNet: mkSprite(["..o....o..", "..o....o..", "oooooooooo", "o.w.w.w.wo", ".ow.w.w.o.", ".ochcwhco.", "..ocwcho..", "..ohcwco..", "...oooo...", ".........."], { o: '#5a4a3a', w: '#c9b49c', c: '#6c7182', h: '#9aa0b0' }),
    kPurse: mkSprite(["....rr....", "...r..r...", "..oooooo..", ".obbbbbbo.", "obbbbbbbbo", "obbbybbbbo", "obbbbbbbbo", ".obbbbbbo.", "..oooooo..", ".........."], { r: '#c4432b', o: '#3d2a1c', b: '#8a5a3a', y: '#ffd25a' }),
    kCard: mkSprite(["..........", "..oooooooo", "..oDDDDDDo", "ooooooooDo", "oyywkkwoDo", "oyywwwwoDo", "owwlllwooo", "owwwwwwo..", "oooooooo..", ".........."], { o: '#3a3542', w: '#efe7d6', D: '#b8b0a0', y: '#c4432b', k: '#3a3542', l: '#a59fb3' }),
    kKey: mkSprite(["..........", ".ooo......", "o...o.....", "o...ooooo.", "o...o.o.o.", ".ooo..o...", "..........", "..........", "..........", ".........."], { o: '#b0703a' }),
    kPrayer: mkSprite(["...yYyY...", "..Y....y..", ".y......Y.", ".Y......y.", ".y......Y.", "..Y....y..", "...yY.Yy..", "....hh....", "....rr....", "...rrrr..."], { y: '#c9a35a', Y: '#8a5a3a', h: '#ffd25a', r: '#c4432b' }),
    ledger: mkSprite(["..........", "oooo..oooo", "owwwoowwwo", "owllkkllwo", "owwwkkwwwo", "owllkkllwo", "owwwkkwrwo", "owllkkrrwo", "oooooooooo", ".........."], { o: '#3d2a1c', w: '#efe7d6', l: '#a59fb3', k: '#c9c0ad', r: '#c4432b' }),
    sheet: mkSprite(["...kkkk...", ".bbkkkkbb.", ".bjjjjjjb.", ".bjxjlljb.", ".bjjjjjjb.", ".bjxjlljb.", ".bjjjjjjb.", ".bjxjlljb.", ".bjjjjjjb.", ".bbbbbbbb."], { b: '#8a5a3a', j: '#efe7d6', k: '#9aa0b0', x: '#c4432b', l: '#a59fb3' }),
    powder: mkSprite(["....y.....", "...k......", "...k......", "..oooo....", ".obbbbo...", "obbbbbbo..", "obbbbbbo..", "obbbbbbo..", ".obbbbo...", "..oooo...."], { o: '#1a1420', b: '#5d6270', k: '#9a6532', y: '#ffd25a' }),
    match: mkSprite(["r.r.r.....", "w.w.w.....", "w.w.w.....", "w.w.w.....", "w.w.w.....", "w.w.w.....", "w.w.w.....", "oooooo....", "obbbbo....", "oooooo...."], { r: '#c4432b', w: '#c9894a', o: '#3d2a1c', b: '#80583a' }),
    lens: mkSprite(["..oooo....", ".o....o...", "o.hh...o..", "o.h....o..", "o......o..", "o......o..", ".o....o...", "..oooooww.", "........ww", ".........w"], { o: '#b8c1d6', h: '#e8f4ff', w: '#9a6532' }),
    gloves: mkSprite(["..........", "..g.g.g...", ".ggggggg..", ".gGgGgGg..", ".gggggggg.", ".ggggggggg", ".gggggggg.", "..gggggg..", "..cccccc..", "..cccccc.."], { g: '#9a6532', G: '#c9894a', c: '#6b4a30' }),
    card: mkSprite([".ooooooooo", ".orwwwwwwo", ".owwwkwwwo", ".owwkkkwwo", ".owkkkkkwo", ".owkkkkkwo", ".owwwkwwwo", ".owwkkkwwo", ".owwwwwwro", ".ooooooooo"], { o: '#3a3542', w: '#efe7d6', k: '#1a1420', r: '#c4432b' }),
    fuse: mkSprite(["........y.", ".......yhy", "..ccccccy.", ".cddddc...", "cdccccdc..", "cdcddcdc..", "cdcddcdc..", "cdccccdc..", ".cddddc...", "..cccc...."], { c: '#c9894a', d: '#6b4a2a', y: '#ffd25a', h: '#fff4c2' }),
    refiner: mkSprite(["oooooooooo", ".occcccco.", "..occcco..", "...occo...", "....oo....", "....oo....", "...yyyy...", "..yhyyyy..", "..yyyyyy..", "...yyyy..."], { o: '#454956', c: '#9aa0b0', y: '#f2c14e', h: '#fff1b8' }),
    sieve: mkSprite(["..........", ".oooooooo.", "o.w.w.w.wo", "ow.w.w.w.o", "o.w.w.w.wo", "ow.w.w.w.o", ".oooooooo.", "....kk....", "....kk....", ".........."], { o: '#6b4a30', w: '#454956', k: '#22242c' }),
    moonsieve: mkSprite(["......ww..", ".......ww.", "........w.", ".......ww.", ".oooooooo.", "o.s.s.s.so", "os.s.s.s.o", "o.s.s.s.so", ".oooooooo.", ".........."], { o: '#6b4a30', s: '#c9c3d6', w: '#f1ece2' }),
    wedge: mkSprite([".oooooooo.", ".oGGgggdo.", "..oGggdo..", "y.oGggdo.y", "y..oGdo..y", ".y.oGdo.y.", "ssssoossss", "sSssSSssSs", "ssSssssSss", "ssssssssss"], { o: '#454956', G: '#d9dde6', g: '#9aa0b0', d: '#6c7182', y: '#ffd25a', s: '#5d6270', S: '#2a2633' }),
    betchalk: mkSprite(["..wwww....", ".w....w...", ".w....w...", ".w....w...", "..wwww....", "......ccc.", ".....cccc.", "....cccc..", "...cccc...", "...ccc...."], { w: '#e6e1d6', c: '#c9c3d6' }),
    tongs: mkSprite(["....gg....", "...gGGg...", "...gG.g...", "....kk....", "...gkkg...", "..gg..gg..", "..rr..rr..", ".rr....rr.", ".rr....rr.", "rr......rr"], { g: '#9aa0b0', G: '#c3c7d2', k: '#454956', r: '#c4432b' }),
    probe: mkSprite([".i..i..i..", ".i..i..i..", ".i..i..i..", ".i..i..i..", ".i..i..i..", ".i..i..i..", "wwwwwwwwww", ".i..i..i..", ".h..h..h..", ".........."], { i: '#c3c7d2', w: '#c4432b', h: '#9aa0b0' }),
    stairs: mkSprite(["......oooo", "......ohhh", "......oppp", "...oooopPP", "...ohhhPPP", "...opppPPP", "ooooPPPPPP", "ohhhPPPPPP", "opppPPPPPP", "oPPPPPPPPP"], { o: '#2a2018', h: '#c9b49c', p: '#a8927a', P: '#7d6a55' }),
    stairsDim: mkSprite(["......oooo", "......ohhh", "......oppp", "...oooopPP", "...ohhhPPP", "...opppPPP", "ooooPPPPPP", "ohhhPPPPPP", "opppPPPPPP", "oPPPPPPPPP"], { o: '#25212d', h: '#3a3542', p: '#34303f', P: '#2a2633' }),
    spring: mkSprite(["..........", "....b.....", "...bwb....", "...bwb....", "..bwwwb...", "..bwbwb...", "..bwwwb...", "...bbb....", "oooooooooo", "..........".replace(/\./g, '.')], { b: '#4f7590', w: '#c8e6f0', o: '#2f4a60' }),
    merchant: mkSprite(["....oo....", "...o..o...", "..oooooo..", ".offfffo..", ".ofyyyfo..", ".ofyhyfo..", ".ofyyyfo..", ".offfffo..", "..oooooo..", ".........."], { o: '#6b5a3f', f: '#c9a35a', y: '#ffd25a', h: '#fff4c2' })
  };
  // 소모품 넷(reviews/24): 성냥 한 개비, 감은 붕대, 접시에 선 몽당초, 찢긴 지도
  SPR.icons.cMatch = mkSprite(["......rr..", ".....rRRr.", ".....rRRr.", "......rw..", ".....ww...", "....ww....", "...ww.....", "..ww......", ".ww.......", "ww........"], { r: '#7a2f28', R: '#e0603a', w: '#c9894a' });
  SPR.icons.cBandage = mkSprite(["..oooooo..", ".owwwwwwo.", "owwllllwwo", "owlkkkklwo", "owlk..klwo", "owlkkkklwo", "owwllllwwo", ".owwwwwwww", "..oooooowW", "........WW"], { o: '#6c6476', w: '#efe7d6', l: '#c9c0ad', k: '#8a8296', W: '#d9ccb2' });
  SPR.icons.cStub = mkSprite(["....y.....", "...yhy....", "...yhy....", "....k.....", "...LLL....", "...LlL....", "..lllll...", "oooooooo..", ".oggggoooo", "..oooo...."], { y: '#ffd25a', h: '#fff4c2', k: '#1a120b', L: '#fbf4e4', l: '#d9ccb2', o: '#5a4a3a', g: '#b0703a' });
  SPR.icons.cMap = mkSprite(["pppppp.pp.", "pkpppppppp", "pppkpppppp", "pppppppppp", "ppppkppppp", "pppppkpppp", "pppppprprp", "ppppppprpp", "pppppprprp", ".pp.ppp.p."], { p: '#e9dfc8', k: '#8a5a3a', r: '#c4432b' });
  // 재미 보고서 도구 셋(늙은 광부 모자, 곽 씨 부적, 청진 망치)
  SPR.icons.crown = mkSprite(["..........", "...yyyy...", "..yhhhhy..", ".yhkllkhy.", ".yhkllkhy.", "oooooooooo", ".o......o.", "..........", "..........", ".........."], { o: '#6b4a2a', y: '#b8862e', h: '#ffd25a', k: '#3a3542', l: '#fff4c2' });
  SPR.icons.amulet = mkSprite(["....oo....", "...o..o...", "..o....o..", ".wwwwwwww.", ".wrrrrrrw.", ".wwwrrwww.", ".wwrwwrww.", ".wwwrrwww.", ".wwwwwwww.", ".........."], { o: '#9a6532', w: '#efe7d6', r: '#c4432b' });
  SPR.icons.tapper = mkSprite(["..gggggg..", "..gGGGGg..", "..gggggg..", "....ww....", "....ww....", "....ww....", "....ww....", "....ww....", "...wwww...", ".........."], { g: '#7c8292', G: '#b8c1d6', w: '#9a6532' });
  SPR.icons.nugget = SPR.nugget; SPR.icons.gem = SPR.gem;
  // 도구 경험 정리: 옛 연장함, 넓은 연장 띠, 심 씨 단골 장부, 합친 도구 셋
  SPR.icons.box = mkSprite(["..........", "...oooo...", "..o....o..", "oooooooooo", "obbbbbbbbo", "obBBByBBbo", "obbbyybbbo", "obbbbbbbbo", "oooooooooo", ".........."], { o: '#3d2a1c', b: '#80583a', B: '#9a6532', y: '#ffd25a' });
  SPR.icons.belt = mkSprite(["..........", "..........", "kkkkkkkkkk", "bbbobbobbb", "bbobyobbbb", "bbbobbobbb", "kkkkkkkkkk", "..o..o..o.", "..o..o..o.", ".........."], { k: '#3d2a1c', b: '#9a6532', o: '#454956', y: '#f2c14e' });
  SPR.icons.regular = mkSprite([".ooooooo..", ".oBbbbbo..", ".oBwwwbo..", ".oBbbbbo..", ".oBbbbbo..", ".oBbbbbcc.", ".oBbbbcyhc", ".oBbbbcyyc", ".oooooocc.", ".........."], { o: '#2a1c12', B: '#2f5a36', b: '#4f8a4a', w: '#efe7d6', c: '#7a5212', y: '#f2c14e', h: '#fff1b8' });
  SPR.icons.toughcharm = mkSprite(["...oooo...", "..o....o..", ".o.oooo.o.", "yyyyyyyyyy", "ywrrrrrrwy", "ywwrrrrwwy", "ywrwrrwrwy", "ywwrrrrwwy", "ywwwwwwwwy", "yyyyyyyyyy"], { o: '#9a6532', w: '#efe7d6', r: '#c4432b', y: '#9b6fd6' });   // 질긴 부적(R135)
  SPR.icons.lonechest = mkSprite(["..........", ".oooooooo.", ".obbbbbbo.", ".oooyyooo.", ".obbyybbo.", ".obbbbbbo.", ".obbbbbbo.", ".oooooooo.", "..........", ".........."], { o: '#3d2a1c', b: '#9a6532', y: '#5fe0e8' });   // 외톨이 보물함(R141)
  SPR.icons.colsledger = mkSprite(["..........", "oooooooooo", "owywwwywwo", "owywwwywwo", "owywwwywwo", "owywwwywwo", "owywwwywwo", "owywwwywwo", "oooooooooo", ".........."], { o: '#6b4a30', w: '#efe7d6', y: '#f2c14e' });   // 세로줄 장부(R141)
  SPR.icons.bigblast = mkSprite(["y...y...y.", ".k..k..k..", "..k.k.k...", "...kkk....", "rrrrrrrrr.", "rRRRRRRRr.", "rRyyRRRRr.", "rRRRRyyRr.", "rrrrrrrrr.", ".........."], { r: '#7a2f28', R: '#c4432b', k: '#3a3542', y: '#ffd25a' });
  SPR.icons.moontongs = mkSprite(["....yy....", "..wyhhyw..", "..wwyyww..", "...wwww...", "....kk....", "...wkkw...", "..ww..ww..", "..mm..mm..", ".mm....mm.", "mm......mm"], { w: '#c9c3d6', k: '#6f6880', y: '#5fe0e8', h: '#e8f4ff', m: '#8e7fb0' });
  // 처음 풀에 새로 넣은 넷(reviews/23)
  SPR.icons.firstdig = mkSprite(["........bb", ".......bb.", "......bb..", ".....bb...", "....bb....", "..gGg.....", ".gGGGg....", ".gGGGg....", "..ggg.....", "...g......"], { b: '#9a6532', g: '#7c8292', G: '#c3c7d2' });
  SPR.icons.lonelamp = mkSprite(["....k.....", "....k.....", "...kkk....", "..kyyyk...", "..kyhyk...", "..kyyyk...", "...kkk....", "....y.....", "...y.y....", ".........."], { k: '#454956', y: '#ffd25a', h: '#fff4c2' });
  SPR.icons.nuggetbag = mkSprite(["...o..o...", "....oo....", "...bbbb...", "..bbbbbb..", ".bbbyybbb.", ".bbyhyybb.", ".bbbyybbb.", "..bbbbbb..", "..........", ".........."], { o: '#3d2a1c', b: '#9a6532', y: '#f2c14e', h: '#fff1b8' });
  SPR.icons.dripdish = mkSprite(["....y.....", "...yhy....", "....k.....", "...www....", "...www....", "..wwwww...", "bbwbbbwbbb", ".bbbbbbbb.", "..........", ".........."], { y: '#ffd25a', h: '#fff4c2', k: '#3a3542', w: '#efe7d6', b: '#b8862e' });
  SPR.icons.deadcrown = mkSprite(["y..y..y...", "yy.yy.yy..", "yhyyhyyhy.", "yyyyyyyyy.", "oooooooooo", ".orrrrrro.", ".orwrrwro.", ".orrrrrro.", "..oooooo..", ".........."], { o: '#6b4a2a', y: '#b8862e', h: '#ffd25a', r: '#c4432b', w: '#efe7d6' });
  // 소모품 도구 그림(reviews/23 3.10)
  SPR.icons.csHerb = mkSprite(["...o..o...", "....oo....", "...bbbb...", "..bbbbbb..", ".bbbyybbb.", ".bbyhyybb.", ".bbbyybbb.", "..bbbbbb..", "..........", ".........."], {b: '#7a6a3a', h: '#a8e07a', o: '#3d2a1c', y: '#5fa04a'});
  SPR.icons.csAtlas = mkSprite(["..........", ".wwwwwwww.", ".wkkwwwww.", ".wkkkwwrw.", ".wwkwwrwr.", ".wwwwwwrw.", ".wwkkwwww.", ".wwwkkkww.", ".wwwwwwww.", ".........."], {k: '#3a3542', r: '#c4432b', w: '#c9b49c'});
  SPR.icons.csSack = mkSprite(["..o..o....", "...oo.....", "..bbbb....", ".bbbbbb...", ".bbbbbb...", ".bbBbbb...", ".bbbbbb...", ".bbbbbby..", "..bbbbyyy.", "......y.y."], {B: '#80583a', b: '#5a3d28', o: '#3d2a1c', y: '#f2c14e'});
  SPR.icons.csHand = mkSprite(["..........", "...c.c.c..", "...c.c.c..", "...c.c.c.c", "...ccccccc", ".c.ccccccc", ".ccccccccc", "..cccccc..", "...ccccc..", ".........."], {c: '#d9a070'});
  SPR.icons.csKnot = mkSprite(["..........", ".oooooo...", "..rrrr....", "..rRrr....", "..rrRr....", "..rrrr....", ".oooooo...", ".....r....", "......r..y", ".......ryy"], {R: '#e06a52', o: '#6b4a30', r: '#c4432b', y: '#f2c14e'});
  SPR.icons.csJar = mkSprite(["...oooo...", "..wwwwww..", ".w......w.", ".w.y..t.w.", ".w..p...w.", ".w.t..y.w.", ".w..y.p.w.", ".wwwwwwww.", "..........", ".........."], {o: '#6b4a30', p: '#efe7d6', t: '#efe7d6', w: '#a8c4d0', y: '#ffd25a'});
  SPR.icons.csStubPack = mkSprite(["..y..y..y.", "..k..k..k.", ".LLLLLLLL.", ".LlLLlLLl.", "bbbbbbbbbb", "bBbbbbbbBb", "bbbbbbbbbb", "bbbbBBbbbb", "bbbbbbbbbb", ".........."], { y: '#ffd25a', k: '#1a120b', L: '#fbf4e4', l: '#d9ccb2', b: '#7a5536', B: '#9a6e48' });
  SPR.icons.csBandBox = mkSprite(["..........", "oooooooooo", "owwwwwwwwo", "owwwrrwwwo", "owwrrrrwwo", "owwwrrwwwo", "owwwwwwwwo", "oooooooooo", "o........o", "oooooooooo"], { o: '#6c4a30', w: '#efe7d6', r: '#c4432b' });
  SPR.icons.csMatchChest = mkSprite(["..r.r.r...", "..R.R.R...", "..w.w.w...", ".bbbbbbbb.", "bBBBBBBBBb", "bbbbyybbbb", "bbbbyybbbb", "bbbbbbbbbb", "bbbbbbbbbb", ".b......b."], { r: '#7a2f28', R: '#e0603a', w: '#c9894a', b: '#5a3d28', B: '#80583a', y: '#f2c14e' });
  SPR.icons.csJunk = mkSprite(["g.......g.", "gg.....gg.", ".gg...gg..", "..gg.gg...", "...ggg....", "...ggg....", "..bb.bb...", ".bb...bb..", "bb.....bb.", "b.......b."], {b: '#9a6532', g: '#9aa0b0'});
  SPR.icons.csLantern = mkSprite(["...oooo...", "...o..o...", "..oooooo..", "..oyyyyo..", "..oyhhyo..", "..oyhhyo..", "..oyyyyo..", "..oooooo..", "...oooo...", ".........."], {h: '#fff4c2', o: '#454956', y: '#ffd25a'});
  SPR.icons.csMatchbox = mkSprite(["..y..y....", "..r..r....", "..w..w....", "..w..w....", ".bbbbbbbb.", ".bkkkkkkb.", ".bkrrrrkb.", ".bkkkkkkb.", ".bbbbbbbb.", ".........."], {b: '#9a6532', k: '#6b4a30', r: '#c4432b', w: '#efe7d6', y: '#f2c14e'});
  SPR.icons.csFadedFuse = mkSprite(["........y.", ".......yhy", "..ccccccy.", ".cddddc...", "cdccccdc..", "cdcddcdc..", "cdcddcdc..", "cdccccdc..", ".cddddc...", "..cccc...."], {c: '#bdb5a6', d: '#7a7468', h: '#fff4c2', y: '#ffd25a'});
  SPR.icons.csShears = mkSprite(["g.......g.", ".g.....g..", "..g...g...", "...g.g....", "....G.....", "...g.g....", ".rr...rr..", "r..r.r..r.", "r..r.r..r.", ".rr...rr.."], {G: '#c3c7d2', g: '#9aa0b0', r: '#c4432b'});
  SPR.icons.csBundle = mkSprite([".rr.rr.rr.", ".RR.RR.RR.", "..w..w..w.", "..w..w..w.", ".bbbbbbbb.", "..w..w..w.", "..w..w..w.", "..w..w..w.", "..w..w..w.", ".........."], {R: '#e0603a', b: '#c4432b', r: '#7a2f28', w: '#c9894a'});
  SPR.icons.csSleeve = mkSprite(["..........", ".cccccc...", ".cCcccCc..", ".cccccccc.", ".cCcccccCc", "..cccccccc", "...cc.cc.c", "....c..c..", "..........", ".........."], {C: '#8fa8c8', c: '#5f7fa8'});
  SPR.icons.csGoblin = mkSprite(["...o..o...", "....oo....", "...pppp...", "..pppppp..", ".ppyppypp.", ".pppppppp.", ".pppkkppp.", "..pppppp..", "...pppp...", ".........."], {k: '#3a2a4a', o: '#3d2a1c', p: '#7a4fa8', y: '#ffd25a'});
  SPR.icons.csWaist = mkSprite(["..........", "kkkkkkkkkk", "bbobbbbbbb", "bboybbbbbb", "kkkkkkkkkk", ".....cccc.", ".....cCCc.", ".....cccc.", ".....cccc.", ".........."], {C: '#e0b070', b: '#5a3d28', c: '#c9894a', k: '#3d2a1c', o: '#454956', y: '#f2c14e'});
  // 깊이·하루·금고·칸 도구(reviews/23 3.7~3.8). 도구 목록 그림에서 옮김
  SPR.icons.stairchart = mkSprite(["......kkkk", "......k...", "....kkk...", "....k.....", "..kkk.....", "..k.......", "kkk.......", "..........", "yyyykyyyyy", ".........."], { k: '#9aa0b0', y: '#f2c14e' });
  SPR.icons.sack = mkSprite(["..o..o....", "...oo.....", "..bbbb....", ".bbbbbb...", ".bbbbbb...", ".bbBbbb...", ".bbbbbb...", ".bbbbbby..", "..bbbbyyy.", "......y.y."], { B: '#80583a', b: '#5a3d28', o: '#3d2a1c', y: '#f2c14e' });
  SPR.icons.pickdeep = mkSprite(["..tttttt..", ".t..bb..t.", "t...bb...t", "....bb....", "....bb....", "....bb....", "....bb....", "....bb....", "..kkkkkk..", "kkkkkkkkkk"], { b: '#6b4a30', k: '#22242c', t: '#3f8fa0' });
  SPR.icons.cart = mkSprite(["..........", "..........", ".y.yy.y...", "oooooooooo", ".obbbbbbo.", ".obbbbbbo.", "..oooooo..", "..kk..kk..", "..kk..kk..", "ssssssssss"], { b: '#7c8292', k: '#22242c', o: '#454956', s: '#80583a', y: '#f2c14e' });
  SPR.icons.flag = mkSprite([".r........", ".rrrr.....", ".rrrrrr...", ".rrrr.....", ".r........", ".b........", ".b........", ".b...yy...", ".b..yyyy..", "ssssssssss"], { b: '#6b4a30', r: '#c4432b', s: '#5d6270', y: '#f2c14e' });
  SPR.icons.tooth = mkSprite(["..........", "..........", ".yyyyyyyy.", "yhyyyyyyyy", "yhyyyyyyyy", "yyyyyyyyyy", ".yyy..yyy.", ".yyy..yyy.", "..yy..yy..", ".........."], { h: '#fff1b8', y: '#f2c14e' });
  SPR.icons.interest = mkSprite(["........g.", ".......ggg", "........g.", "..yyyy....", ".yhhhhy...", "..yyyy....", ".yhhhhy...", "..yyyy....", ".yhhhhy...", "..yyyy...."], { g: '#7fd17f', h: '#f2c14e', y: '#b8862e' });
  SPR.icons.bank = mkSprite(["....kk....", "..oooooo..", ".obbbbbbo.", "obbbbbbbbo", "obbyybbbbo", "obbyybbbbo", "obbbbbbbbo", ".obbbbbbo.", "..oooooo..", ".........."], { b: '#c9894a', k: '#3a3542', o: '#5a3d28', y: '#f2c14e' });
  SPR.icons.haggle = mkSprite(["..........", ".oooooooo.", ".owwwwwwo.", ".owgwwrwo.", ".oggwwrro.", ".owgwwrwo.", ".owgwwrwo.", ".owwwwwwo.", ".oooooooo.", ".........."], { g: '#4f8a4a', o: '#3d6a8a', r: '#c4432b', w: '#efe7d6' });
  SPR.icons.shelf = mkSprite(["..........", "bbbbbbbbbb", ".y..t..r..", "yyy.tt.rr.", "bbbbbbbbbb", ".g..y..t..", "ggg.yy.tt.", "bbbbbbbbbb", "b........b", "b........b"], { b: '#6b4a30', g: '#9aa0b0', r: '#c4432b', t: '#5fe0e8', y: '#f2c14e' });
  SPR.icons.giftwrap = mkSprite(["....rr....", "...r..r...", "..rrrrrr..", ".ppprrppp.", "pppppppppp", "pppprrpppp", "pppprrpppp", "pppppppppp", ".pppppppp.", ".........."], { p: '#8e3f6a', r: '#f2c14e' });
  SPR.icons.emptyslot = mkSprite(["..........", ".ww.ww.ww.", ".w......w.", "..........", ".w......w.", ".w......w.", "..........", ".w......w.", ".ww.ww.ww.", ".........."], { w: '#c9c3d6' });
  SPR.icons.toolset = mkSprite(["g.......g.", "gg.....gg.", ".gg...gg..", "..gg.gg...", "...ggg....", "...ggg....", "..bb.bb...", ".bb...bb..", "bb.....bb.", "b.......b."], { b: '#9a6532', g: '#9aa0b0' });
  SPR.icons.mirror = mkSprite(["...oooo...", "..oTTTTo..", ".oTttttTo.", ".oTttttTo.", ".oTttttTo.", "..oTTTTo..", "...oooo...", "....bb....", "....bb....", "...bbbb..."], { T: '#e8f4ff', b: '#6b4a30', o: '#b8862e', t: '#a8c4d0' });
  // 콤보·발파·열림 도구 그림(reviews/23 3.1~3.3, 도감 그림 그대로). 다른 갈래가 같은 그림을 먼저 넣었으면 그대로 둬요
  (function () {
    var B = { o: '#3d2a1c', w: '#efe7d6', y: '#f2c14e', h: '#fff1b8', r: '#c4432b', g: '#9aa0b0', G: '#c3c7d2', k: '#3a3542', b: '#9a6532', c: '#c9894a', s: '#5d6270', t: '#5fe0e8' };
    var A = {
      whet: [["..........", ".......y..", "......yhy.", ".......y..", "..........", ".gggggggg.", "gGGGGGGGgs", "gggggggggs", ".ssssssss.", ".........."], { G: '#c3c7d2', s: '#5d6270', y: '#ffd25a', h: '#fff4c2' }],
      tag5: [["...oo.....", "..o..o....", ".wwwwwwww.", ".wwkkkkww.", ".wwkwwwww.", ".wwkkkkww.", ".wwwwwkww.", ".wwkkkkww.", ".wwwwwwww.", ".........."], { o: '#9a6532', k: '#c4432b' }],
      dusk: [["....y...m.", "...yhy.mm.", "....y...m.", "...www....", "..wwwww...", "..wwwww...", ".bbbbbbb..", ".bcccccb..", "..bbbbb...", ".........."], { m: '#c9c3d6', b: '#6b4a2a', c: '#9a6532' }],
      pick7: [["..gggggg..", ".g..bb..g.", "g...bb...g", "....bb....", "....bb..yy", "....bb...y", "....bb...y", "....bb..y.", "....bb..y.", ".........."], {}],
      pickgold: [["..yyyyyy..", ".y..bb..y.", "y...bb...y", "....bb....", "....bb..e.", "....bb.eee", "....bb..e.", "....bb....", "....bb....", ".........."], { e: '#7fd17f' }],
      apron: [["..b....b..", "...b..b...", "..wwwwww..", "..wwwwww..", ".wwwwwwww.", ".wwccccww.", ".wwcwwcww.", ".wwccccww.", ".wwwwwwww.", "..wwwwww.."], { w: '#c9b49c', b: '#6b4a30', c: '#8a5a3a' }],
      shoe: [["..........", ".gg....gg.", ".gG....Gg.", ".gG....Gg.", ".gG....Gg.", ".gG....Gg.", ".ggG..Ggg.", "..ggGGgg..", "...gggg...", ".........."], { g: '#7c8292', G: '#d9dde6' }],
      flint: [["......y...", ".....yhy..", "......y.y.", "...ss...y.", "..sSSs....", ".sSSSSs...", ".sSSSSs...", "..ssss....", "bbbbbbbb..", "bggggggb.."], { s: '#454956', S: '#6c7182', b: '#6b4a30' }],
      fireglove: [[".......y.y", "..g.g.g...", ".ggggggg..", ".gGgGgGg..", ".gggggggg.", ".ggggggggg", ".gggggggg.", "..gggggg..", "..cccccc..", "..cccccc.."], { g: '#7a2f28', G: '#c4432b', c: '#3a3542' }],
      bundle: [[".y..y..y..", ".c..c..c..", ".c..c..c..", "..c.c.c...", "...ccc....", "..rrrrr...", "...ccc....", "..c.c.c...", ".c..c..c..", ".........."], {}],
      twofire: [["..........", ".y......y.", ".yy....yy.", "yhy....yhy", "yrhy..yhry", "yrry..yrry", ".yry..yry.", "..yy..yy..", "...k..k...", ".........."], {}],
      firebook: [["....y.....", "...yry....", "...yry....", "oooooooooo", "owwwwowwwo", "owkkwowkko", "owwwwowwwo", "owkkwowkko", "oooooooooo", ".........."], { o: '#7a2f28', k: '#a59fb3' }],
      hand: [["..........", "...c.c.c..", "...c.c.c..", "...c.c.c.c", "...ccccccc", ".c.ccccccc", ".ccccccccc", "..cccccc..", "...ccccc..", ".........."], { c: '#d9a070' }],
      xbook: [["..........", "oooooooooo", "owwwwwwwwo", "owrwwwrwwo", "owwrwrwwwo", "owwwrwwwwo", "owwrwrwwwo", "owrwwwrwwo", "oooooooooo", ".........."], { o: '#2f5a36' }],
      spool: [["..........", ".oooooo...", "..rrrr....", "..rRrr....", "..rrRr....", "..rrrr....", ".oooooo...", ".....r....", "......r..y", ".......ryy"], { o: '#6b4a30', R: '#e06a52' }],
      fan: [["g.g.g.g.g.", ".gGgGgGg..", "..gGGGg...", "...gGg....", "....b.....", "....b.....", "....b.....", "....b.....", "...bbb....", ".........."], { g: '#7c8292' }],
      matchbox: [["..y..y....", "..r..r....", "..w..w....", "..w..w....", ".bbbbbbbb.", ".bkkkkkkb.", ".bkrrrrkb.", ".bkkkkkkb.", ".bbbbbbbb.", ".........."], { b: '#9a6532', k: '#6b4a30' }],
      quick: [["..........", "....c.c.c.", "....c.c.c.", "w...ccccc.", "...cccccc.", "ww.cccccc.", "...ccccc..", "w...cccc..", "..........", ".........."], { c: '#d9a070' }],
      tumble: [["s.........", ".s..ss....", "...sSSs...", "..sSSSSs..", ".sSSssSSs.", "sSSs..sSSs", "sSs.yy.sSs", ".s..yy..s.", "..........", ".........."], { s: '#454956', S: '#7d8394' }],
      crate: [["..s.S.s...", ".sSsSsSs..", "oooooooooo", "obbbbbbbbo", "oooooooooo", "obbbbbbbbo", "obbbbbbbbo", "oooooooooo", "..........", ".........."], { S: '#9aa0b0' }]
    };
    Object.keys(A).forEach(function (k) { if (!SPR.icons[k]) SPR.icons[k] = mkSprite(A[k][0], Object.assign({}, B, A[k][1])); });
  })();
})();

// 도구 그림 분필·정보·보물·광맥(reviews/23 3.4~3.6). 도감 그림을 옮김: 줄은 '/'로 나누고, 기본 색 P에 도구마다 덧칠
(function () {
  var P = { o: '#3d2a1c', w: '#efe7d6', y: '#f2c14e', h: '#fff1b8', r: '#c4432b', g: '#9aa0b0', G: '#c3c7d2', k: '#3a3542', b: '#9a6532', c: '#c9894a', s: '#5d6270', t: '#5fe0e8' };
  var I = {
    brush: ['.......bb./......bb../.....bb.../....bb..../...oo...../..wwww..../.wwwwww.../.w.w.w.w../....p.p.../...p...p..', { o: '#6b4a30', w: '#e6e1d6', p: '#a59fb3' }],
    sootmap: ['........../.wwwwwwww./.wkkwwwww./.wkkkwwrw./.wwkwwrwr./.wwwwwwrw./.wwkkwwww./.wwwkkkww./.wwwwwwww./..........', { w: '#c9b49c' }],
    ticket: ['........../........../yyyyyyyyyy/.ykykykyk./yyyyyyyyyy/.yhhhhhhy./yyyyyyyyyy/........../........../..........', { k: '#c4432b' }],
    lantern: ['...oooo.../...o..o.../..oooooo../..oyyyyo../..oyhhyo../..oyhhyo../..oyyyyo../..oooooo../...oooo.../..........', { o: '#454956', y: '#ffd25a', h: '#fff4c2' }],
    lanternOff: ['...oooo.../...o..o.../..oooooo../..oyyyyo../..oyhhyo../..oyhhyo../..oyyyyo../..oooooo../...oooo.../..........', { o: '#454956', y: '#25212d', h: '#3a3542' }],   // 셈 등불이 꺼진 그림
    scale: ['....kk..../.kkkkkkkk./.k..kk..k./k.k.kk.k.k/yyy.kk.rrr/....kk..../....kk..../..kkkkkk../........../..........', { k: '#9aa0b0', y: '#ffd25a' }],
    pendulum: ['....k...../....k...../....k...../....k...../...ttt..../..tTtt..../..tttt..../...tt...../....t...../..........', { k: '#a59fb3', t: '#3f8fa0', T: '#8fe0e8' }],
    eyes: ['........../........../.ww....ww./wtkw..wtkw/wkkw..wkkw/.ww....ww./........../........../........../..........', { k: '#1a1420' }],
    frame: ['yyyyyyyyyy/y........y/y.ssssss.y/y.s....s.y/y.s.hh.s.y/y.s.hh.s.y/y.s....s.y/y.ssssss.y/y........y/yyyyyyyyyy', { s: '#454956' }],
    ruler: ['........../........../yyyyyyyyyy/ykyyykyyyk/ykykykykyk/yyyyyyyyyy/........../........../........../..........', { y: '#c9894a', k: '#3d2a1c' }],
    twomine: ['..k......./.kkk....../kkwkk...../.kkk....../..k..r..../.....r.k../......kkk./.....kkwkk/......kkk./.......k..', { k: '#1a1420', w: '#c9c3d6' }],
    jar: ['...oooo.../..wwwwww../.w......w./.w.y..t.w./.w..p...w./.w.t..y.w./.w..y.p.w./.wwwwwwww./........../..........', { o: '#6b4a30', w: '#a8c4d0', p: '#c24fd0' }],
    loupe: ['..oooo..../.o.tt.o.../o.tTTt.o../o.tttt.o../o..tt..o../.o....o.../..oooooww./........ww/.........w/..........', { o: '#b8c1d6', t: '#2aa8b8', T: '#8fe0e8', w: '#9a6532' }],
    cup: ['........../.yyyyyyyy./.yhyyyyyy./..yyyyyy../...yyyy.../....yy..../....yy..../..yyyyyy../bbbbbbbbbb/.bbbbbbbb.', { b: '#6b4a30' }],
    chisel: ['..g......./..gg....../...gg...../....bb..../.....bb.../...yyyyy../..yyhyyyy./..yyyyyyy./...yyyyy../..........', { g: '#c3c7d2', b: '#6b4a30' }],
    thread: ['........../.y......y./..r....r../...r..r.../....rr..../...r..r.../..r....r../.y......y./........../..........', { y: '#ffd25a' }],
    tape: ['........../.yyyyy..../yyyyyyy.../yykkkyy.../yykkkyy.../yyyyyyywww/.yyyyy.kwk/........../........../..........', {}],
    coins: ['........g./.......ggg/........g./..yyyy..../.yhhhhy.../..yyyy..../.yhhhhy.../..yyyy..../.yhhhhy.../..yyyy....', { g: '#7fd17f', y: '#b8862e', h: '#f2c14e' }],
    insure: ['.wwwwwww../.wkkkkkw../.wwwwwww../.wkkkkkw../.wwwwwww../.wkkkwrr../.wwwwrRRr./.wwwwrRRr./......rr../..........', { k: '#a59fb3', r: '#7a2f28', R: '#c4432b' }]
  };
  Object.keys(I).forEach(function (k) { if (!SPR.icons[k]) SPR.icons[k] = mkSprite(I[k][0].split('/'), Object.assign({}, P, I[k][1])); });
})();

// 오른쪽 패널 단추 그림(12×12): 달력, 설정. 화면 위 표시(10×10): 남은 보물, 콤보
SPR.ui = {
  cal: mkSprite(["..k.....k...", ".rkrrrrrkrr.", ".rrrrrrrrrr.", ".wwwwwwwwww.", ".wdwwdwwdww.", ".wwwwwwwwww.", ".wdwwdwwyyw.", ".wwwwwwwyyw.", ".wdwwdwwwww.", ".wwwwwwwwww.", ".ssssssssss.", "............"],
    { k: '#c9c3d6', r: '#c4432b', w: '#e9dfc8', d: '#8a8496', y: '#e0a526', s: '#8a8496' }),
  gear: mkSprite([".....gg.....", "..g.gggg.g..", ".gggggggggg.", "..gggddggg..", ".gggd..dggg.", "gggd....dggg", "gggd....dggg", ".gggd..dggg.", "..gggddggg..", ".gggggggggg.", "..g.gggg.g..", ".....gg....."],
    { g: '#c9c3d6', d: '#6f6880' }),
  // 남은 보물(등급 없이): 흙 더미 위 반짝임. 금 알갱이·보석·금잔 어느 하나로 보이지 않게(10×10)
  treasure: mkSprite(["...w......", "...w....w.", "..wyw..www", "wwyhyww.w.", "..wyw.....", "...w......", "...w......", "..dddddd..", ".ddgdddcd.", "dddddgdddd"],
    { w: '#fff4c2', y: '#ffd25a', h: '#ffffff', d: '#80583a', g: '#f2c14e', c: '#5fe0e8' }),
  // 콤보: 맞물린 사슬 고리 둘(보물을 잇달아 캔다는 뜻). 불꽃·초와 헷갈리지 않게(10×10)
  combo: mkSprite(["..........", "......YY..", ".....Y..Y.", "....Y...Y.", "...Yyy.Y..", "...Y..y...", "..y.YYy...", ".y...y....", ".y..y.....", "..yy......"],
    { y: '#f2c14e', Y: '#b8862a' })
};

export { SPR, mkSprite, sprUrl, iconHtml };

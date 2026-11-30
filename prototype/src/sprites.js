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

  // ---------- 캐릭터(24×24, 바위와 같은 2배 점). 한 칸 안에 들어가는 굵은 몸에 모자·연장·옷 색을 바꾸고, 셋은 체형·자세가 달라요(작고 통통한 갱 반장, 마르고 키 큰 화약 장수, 다리를 벌린 폭파공) ----------
  // 틀: 모자 3~7, 얼굴 8~11(눈은 한 점), 턱 12, 어깨 13, 팔 14~15, 손 16, 멜빵바지 14~17, 다리 18~20. 테두리까지 칸 안, 발밑에 옅은 그늘
  var BODY_PAL = { o: '#1a1420', f: '#f0c39a', F: '#c9936a', e: '#1a1420', z: 'rgba(20,12,8,0.45)' };
  function rect(g, x0, y0, x1, y1, ch) { for (var y = y0; y <= y1; y++) hl(g, y, x0, x1, ch); }
  function body(o) {
    var g = blank();
    rect(g, 8, 8, 17, 11, 'f'); rect(g, 17, 8, 17, 11, 'F'); put(g, 10, 9, 'e'); put(g, 15, 9, 'e');
    rect(g, 9, 12, 16, 12, 'F');
    rect(g, 7, 13, 18, 13, 'r'); rect(g, 6, 14, 8, 15, o.bare ? 'f' : 'r'); rect(g, 17, 14, 19, 15, o.bare ? 'f' : 'r'); put(g, 19, 14, o.bare ? 'F' : 'R'); put(g, 19, 15, o.bare ? 'F' : 'R');
    rect(g, 6, 16, 7, 16, 'f'); rect(g, 18, 16, 19, 16, 'f');
    rect(g, 9, 14, 16, 17, 'd'); rect(g, 16, 14, 16, 17, 'D');
    if (o.stance) {   // 다리를 벌리고 선 자세(폭파공): 엉덩이에서 바깥으로 한 점씩
      rect(g, 8, 18, 10, 18, 'd'); rect(g, 15, 18, 17, 18, 'd'); rect(g, 7, 19, 9, 20, 'd'); rect(g, 16, 19, 18, 20, 'd');
      put(g, 10, 18, 'D'); rect(g, 9, 19, 9, 20, 'D'); put(g, 17, 18, 'D'); rect(g, 18, 19, 18, 20, 'D');
    } else { rect(g, 9, 18, 11, 20, 'd'); rect(g, 14, 18, 16, 20, 'd'); rect(g, 11, 18, 11, 20, 'D'); rect(g, 16, 18, 16, 20, 'D'); }
    return g;
  }
  // 작고 통통한 몸(갱 반장): 머리가 두 줄 낮고, 어깨와 배가 넓고, 다리는 한 줄
  function bodyStout() {
    var g = blank();
    rect(g, 8, 10, 17, 13, 'f'); rect(g, 17, 10, 17, 13, 'F'); put(g, 10, 11, 'e'); put(g, 15, 11, 'e');
    rect(g, 9, 14, 16, 14, 'F');
    rect(g, 6, 15, 19, 15, 'r'); rect(g, 4, 16, 6, 17, 'r'); rect(g, 19, 16, 21, 17, 'r'); put(g, 21, 16, 'R'); put(g, 21, 17, 'R');
    rect(g, 4, 18, 5, 18, 'f'); rect(g, 20, 18, 21, 18, 'f');
    rect(g, 7, 16, 18, 19, 'd'); rect(g, 18, 16, 18, 19, 'D'); put(g, 6, 18, 'd'); put(g, 19, 18, 'D');
    rect(g, 8, 20, 11, 20, 'd'); rect(g, 14, 20, 17, 20, 'd'); put(g, 11, 20, 'D'); put(g, 17, 20, 'D');
    return g;
  }
  // 마르고 키 큰 몸(화약 장수): 얼굴과 몸통이 한 칸씩 좁고, 머리가 두 줄 높고, 긴 외투 아래 가는 다리
  function bodyTall() {
    var g = blank();
    rect(g, 9, 6, 16, 9, 'f'); rect(g, 16, 6, 16, 9, 'F'); put(g, 11, 7, 'e'); put(g, 14, 7, 'e');
    rect(g, 10, 10, 15, 10, 'F');
    rect(g, 8, 11, 17, 11, 'r'); rect(g, 7, 12, 8, 15, 'r'); rect(g, 17, 12, 18, 15, 'r'); rect(g, 18, 12, 18, 15, 'R');
    rect(g, 7, 16, 8, 16, 'f'); rect(g, 17, 16, 18, 16, 'f');
    rect(g, 9, 12, 16, 18, 'd'); rect(g, 16, 12, 16, 18, 'D'); put(g, 8, 18, 'd'); put(g, 17, 18, 'D');
    rect(g, 10, 19, 11, 20, 'L'); rect(g, 14, 19, 15, 20, 'L');
    return g;
  }
  function helmet(g, dy) { dy = dy || 0; rect(g, 10, 3 + dy, 15, 3 + dy, 'y'); rect(g, 8, 4 + dy, 17, 6 + dy, 'y'); rect(g, 17, 5 + dy, 17, 6 + dy, 'Y'); rect(g, 6, 7 + dy, 19, 7 + dy, 'Y'); }
  function grounded(g) {   // 테두리를 두르고 발밑에 그늘
    outline(g);
    for (var x = 6; x <= 20; x++) if (g[21][x] === '.') g[21][x] = 'z';
    for (x = 8; x <= 18; x++) if (g[22][x] === '.') g[22][x] = 'z';
    return g;
  }
  function chr(fn, pal, o) { o = o || {}; var g = o.build === 'stout' ? bodyStout() : o.build === 'tall' ? bodyTall() : body(o); fn(g); return mkSprite(rows(grounded(g)), Object.assign({}, BODY_PAL, pal)); }
  var CHAR_DRAW = {
    // 광부: 노란 안전모와 전등, 왼손에 세운 곡괭이
    miner: [function (g) {
      helmet(g); rect(g, 12, 5, 13, 6, 'l');
      rect(g, 2, 6, 6, 6, 'p'); put(g, 2, 7, 'P'); put(g, 6, 7, 'P');
      for (var y = 7; y <= 17; y++) { put(g, 4, y, 'w'); put(g, 5, y, 'W'); }
    }, { y: '#f2c14e', Y: '#b8862a', l: '#fff4c2', r: '#c4432b', R: '#8e2f20', d: '#3e5f8a', D: '#2c4466', p: '#a7adbc', P: '#6c7182', w: '#9a6a42', W: '#6b4426' }],
    // 해체공: 짙은 초록 모자에 올려 쓴 보안경, 반사띠 조끼, 오른손 집게
    defuser: [function (g) {
      rect(g, 10, 3, 15, 3, 'c'); rect(g, 8, 4, 17, 6, 'c'); rect(g, 17, 4, 17, 6, 'C'); rect(g, 7, 7, 18, 7, 'C');
      rect(g, 8, 5, 17, 5, 'k'); rect(g, 9, 4, 11, 6, 'k'); rect(g, 14, 4, 16, 6, 'k'); put(g, 10, 5, 'G'); put(g, 15, 5, 'G');
      rect(g, 9, 16, 16, 16, 'v'); rect(g, 9, 14, 9, 17, 'v'); rect(g, 15, 14, 15, 17, 'v');
      rect(g, 20, 11, 20, 15, 'k'); rect(g, 21, 11, 21, 13, 'k'); put(g, 21, 10, 'K'); put(g, 20, 10, 'K');
    }, { c: '#3a6a40', C: '#22422a', k: '#8a8fa0', K: '#5d6270', G: '#bff0f8', r: '#4f8a4a', R: '#356438', d: '#43302a', D: '#2e211c', v: '#e8d24a' }],
    // 노름꾼: 보라 헌팅캡에 꽂은 패, 흰 셔츠에 보라 조끼와 빨간 나비넥타이, 찡긋한 눈, 손에 쥔 패
    gambler: [function (g) {
      rect(g, 9, 4, 16, 4, 'c'); rect(g, 8, 5, 17, 6, 'c'); rect(g, 7, 7, 19, 7, 'C'); rect(g, 17, 5, 17, 6, 'C');
      rect(g, 15, 1, 16, 4, 'w'); put(g, 16, 2, 'p');
      put(g, 15, 9, 'f'); rect(g, 14, 9, 16, 9, 'e'); put(g, 15, 9, 'e'); put(g, 14, 10, 'f');
      rect(g, 12, 13, 13, 13, 'p'); put(g, 11, 13, 'p'); put(g, 14, 13, 'p');
      rect(g, 12, 14, 13, 17, 'w');
      rect(g, 19, 12, 20, 15, 'w'); rect(g, 21, 13, 21, 15, 'W'); put(g, 20, 13, 'p'); put(g, 19, 14, 'p');
    }, { c: '#6a3a7a', C: '#4a2458', w: '#efe7d6', W: '#b8b0a0', p: '#c4432b', r: '#efe7d6', R: '#b8b0a0', d: '#8e4fa8', D: '#6a3580' }],
    // 측량사: 챙 넓은 청록 모자, 검은 안경, 오른쪽에 세운 빨강·하양 측량 막대
    surveyor: [function (g) {
      rect(g, 10, 3, 15, 6, 'c'); rect(g, 15, 3, 15, 6, 'C'); rect(g, 10, 6, 15, 6, 'B'); rect(g, 4, 7, 19, 7, 'C');
      rect(g, 9, 9, 16, 9, 'k');
      for (var y = 3; y <= 20; y++) { var ch = Math.floor(y / 3) % 2 ? 'w' : 's'; put(g, 20, y, ch); put(g, 21, y, ch === 'w' ? 'W' : 'S'); }
      rect(g, 2, 13, 4, 17, 'w'); rect(g, 2, 13, 4, 13, 'W'); rect(g, 2, 17, 4, 17, 'W'); put(g, 5, 16, 'f');
    }, { c: '#2f6a6a', C: '#214c4c', B: '#c9a46a', k: '#2a2633', s: '#c4432b', S: '#8e2f20', w: '#efe7d6', W: '#b8b0a0', r: '#3e8a8a', R: '#2a6464', d: '#5a4a3a', D: '#43372b' }],
    // 폭파공: 검은 머리에 빨간 머리띠와 휘날리는 끝, 그을린 뺨, 맨팔 민소매, 왼손 다발 화약
    blaster: [function (g) {
      rect(g, 10, 3, 15, 3, 'h'); rect(g, 8, 4, 17, 7, 'h'); put(g, 8, 8, 'h'); put(g, 17, 8, 'h');
      rect(g, 8, 6, 17, 6, 'Q'); rect(g, 18, 5, 19, 5, 'Q'); rect(g, 19, 6, 20, 6, 'Q'); put(g, 20, 7, 'q');
      put(g, 9, 11, 'k'); put(g, 16, 10, 'k');
      rect(g, 2, 12, 5, 17, 'T'); put(g, 3, 12, 't'); put(g, 5, 12, 't'); rect(g, 2, 14, 5, 14, 'a'); rect(g, 3, 13, 3, 17, 't'); rect(g, 5, 13, 5, 17, 't'); rect(g, 2, 14, 5, 14, 'a');
      put(g, 4, 11, 'x'); put(g, 4, 10, 'x'); put(g, 5, 9, 'Y'); put(g, 5, 8, 'y');
    }, { h: '#2a1a14', Q: '#d0342c', q: '#8e2f20', k: '#a07a62', r: '#e0782b', R: '#a8521c', d: '#4a3a2a', D: '#3a2c1e', T: '#c4432b', t: '#8e2f20', a: '#e8d24a', x: '#4a3a2a', y: '#fff4c2', Y: '#ffb347' }, { bare: true, stance: true }],
    // 세공사: 잿빛 머리, 오른눈의 확대경, 금빛 조끼, 손바닥 위 보석
    jeweler: [function (g) {
      rect(g, 10, 3, 15, 3, 'g'); rect(g, 8, 4, 17, 7, 'g'); rect(g, 9, 4, 16, 4, 'G'); put(g, 8, 8, 'g'); put(g, 17, 8, 'g'); put(g, 8, 9, 'g'); put(g, 17, 9, 'g');
      rect(g, 13, 8, 17, 11, 'k'); rect(g, 14, 9, 16, 10, 'L'); put(g, 15, 9, 'l');
      rect(g, 12, 14, 13, 17, 'w');
      rect(g, 19, 13, 21, 14, 't'); put(g, 20, 12, 't'); put(g, 21, 14, 'T'); put(g, 20, 15, 'T');
    }, { g: '#a59fb3', G: '#d0cadb', k: '#6a6070', L: '#9fd8e0', l: '#ffffff', w: '#efe7d6', r: '#efe7d6', R: '#b8b0a0', d: '#c9a227', D: '#8a6a14', t: '#5fe0e8', T: '#2a8f99' }],
    // 광맥꾼: 자주 안전모, 비스듬히 멘 가방끈, 오른 허리의 망태
    veiner: [function (g) {
      rect(g, 10, 3, 15, 3, 'c'); rect(g, 8, 4, 17, 6, 'c'); rect(g, 17, 5, 17, 6, 'C'); rect(g, 6, 7, 19, 7, 'C'); rect(g, 12, 5, 13, 6, 'g');
      for (var i = 0; i < 6; i++) { put(g, 9 + i, 13 + i, 'w'); put(g, 10 + i, 13 + i, 'w'); }
      rect(g, 17, 15, 21, 19, 'W'); rect(g, 17, 15, 21, 15, 'w'); put(g, 18, 17, 'n'); put(g, 20, 17, 'n'); put(g, 19, 16, 'n'); put(g, 19, 18, 'n');
    }, { c: '#b84f7a', C: '#7a2f52', g: '#f6d6e4', r: '#9a4466', R: '#6e2e48', w: '#c9a46a', W: '#8a6a3a', n: '#5a4426', d: '#3e5f8a', D: '#2c4466' }],
    // 갱 반장: 작고 통통한 몸. 흰 안전모에 빨간 줄, 콧수염, 호루라기, 왼손 작업 일지
    foreman: [function (g) {
      helmet(g, 2); rect(g, 12, 5, 13, 8, 'q');
      rect(g, 10, 13, 15, 13, 'h'); put(g, 9, 14, 'h'); put(g, 16, 14, 'h');
      put(g, 14, 16, 'y'); put(g, 14, 17, 'y'); put(g, 13, 16, 'k');
      rect(g, 1, 14, 4, 19, 'b'); rect(g, 2, 15, 4, 18, 'p'); put(g, 3, 16, 'k'); put(g, 3, 17, 'k');
    }, { y: '#efe7d6', Y: '#b8b0a0', q: '#c4432b', h: '#4a3020', r: '#3d6fb8', R: '#2a4f8a', d: '#2a2633', D: '#1d1a24', b: '#7a5232', p: '#e9dfc8', k: '#8a8496' }, { build: 'stout' }],
    // 목수: 갈색 두건과 귀에 꽂은 연필, 어깨에 멘 버팀목, 앞치마, 왼손 망치
    carpenter: [function (g) {
      rect(g, 10, 3, 15, 3, 'h'); rect(g, 8, 4, 17, 7, 'h'); rect(g, 8, 7, 17, 7, 'H'); rect(g, 17, 4, 17, 6, 'H'); put(g, 18, 7, 'H'); put(g, 19, 8, 'H');
      put(g, 18, 9, 'y'); put(g, 18, 10, 'y');
      for (var y = 3; y <= 20; y++) { put(g, 20, y, 'b'); put(g, 21, y, y % 4 ? 'B' : 'k'); }
      rect(g, 1, 12, 5, 13, 'K'); rect(g, 3, 14, 3, 17, 'w'); put(g, 5, 13, 'k');
    }, { h: '#8a5a3a', H: '#6b4426', y: '#e8d24a', b: '#c9894a', B: '#9a6532', k: '#6b4426', K: '#8a8fa0', w: '#9a6a42', r: '#7a6a4a', R: '#5a4a32', d: '#c9a46a', D: '#a8864a' }],
    // 화약 장수: 마르고 키 큰 몸. 챙 넓은 잿빛 모자, 빨간 목도리, 긴 외투, 오른 허리의 화약통
    powderman: [function (g) {
      rect(g, 10, 2, 15, 4, 'h'); rect(g, 15, 2, 15, 4, 'k'); rect(g, 10, 4, 15, 4, 'k'); rect(g, 5, 5, 20, 5, 'H');
      rect(g, 9, 10, 16, 10, 'S'); rect(g, 10, 11, 11, 13, 'S'); put(g, 11, 13, 's');
      rect(g, 18, 14, 21, 19, 'K'); rect(g, 18, 15, 21, 15, 'x'); rect(g, 18, 18, 21, 18, 'x'); put(g, 21, 16, 'k'); put(g, 21, 17, 'k');
      put(g, 20, 13, 'x'); put(g, 20, 12, 'Y'); put(g, 21, 11, 'y');
    }, { h: '#5d6270', H: '#3a3d48', k: '#2a2633', S: '#c4432b', s: '#8e2f20', r: '#6a7080', R: '#4a4f5c', d: '#6a7080', D: '#4a4f5c', L: '#2a2633', K: '#9a6532', x: '#3a2a20', y: '#fff4c2', Y: '#ffb347' }, { build: 'tall' }]
  };
  var MINER_KEEP = CHAR_DRAW.miner;
  SPR.miner = chr(MINER_KEEP[0], MINER_KEEP[1]);
  SPR.minerBy = {}; CHARACTERS.forEach(function (c) { var d = CHAR_DRAW[c.id]; SPR.minerBy[c.id] = d ? chr(d[0], d[1], d[2]) : chr(MINER_KEEP[0], Object.assign({}, MINER_KEEP[1], { r: c.color })); });
  // 상인 심 씨(상점 판매대 뒤): 같은 굵은 틀. 납작한 헌팅캡, 동그란 안경, 수염 자국, 흰 셔츠에 쑥색 조끼, 가죽 앞치마, 목에 건 동전 주머니
  (function () {
    var g = blank();
    rect(g, 8, 8, 17, 11, 'f'); rect(g, 17, 8, 17, 11, 'F'); rect(g, 9, 12, 16, 12, 'F');
    rect(g, 9, 4, 16, 5, 'c'); rect(g, 8, 6, 17, 6, 'c'); rect(g, 6, 7, 18, 7, 'C'); rect(g, 15, 4, 16, 6, 'C'); put(g, 12, 4, 'b');
    rect(g, 9, 9, 11, 9, 'k'); rect(g, 14, 9, 16, 9, 'k'); put(g, 12, 9, 'k'); put(g, 13, 9, 'k'); put(g, 10, 9, 'G'); put(g, 15, 9, 'G');
    put(g, 9, 11, 's'); put(g, 11, 11, 's'); put(g, 14, 11, 's'); put(g, 16, 11, 's'); rect(g, 12, 11, 13, 11, 'm');
    rect(g, 7, 13, 18, 13, 'w'); rect(g, 6, 14, 8, 15, 'w'); rect(g, 17, 14, 19, 15, 'w'); rect(g, 6, 16, 7, 16, 'f'); rect(g, 18, 16, 19, 16, 'f');
    rect(g, 9, 13, 10, 17, 'v'); rect(g, 15, 13, 16, 17, 'v'); rect(g, 11, 14, 14, 17, 'a'); rect(g, 11, 14, 14, 14, 'A');
    rect(g, 12, 15, 13, 16, 'y'); put(g, 13, 16, 'Y');
    rect(g, 9, 18, 11, 20, 'd'); rect(g, 14, 18, 16, 20, 'd');
    SPR.merchant = mkSprite(rows(outline(g)), { o: '#1a1420', f: '#f0c39a', F: '#c9936a', c: '#5a4a3a', C: '#3a2f24', b: '#8a7a62', k: '#2a2633', G: '#bfe7ef', s: '#a07a62', m: '#7a4a3a', w: '#e9dfc8', v: '#4f6a4a', a: '#8a5a3a', A: '#6b4426', y: '#c9a227', Y: '#8a6a14', d: '#3a3542' });
  })();
  // 오프닝 만화 인물(같은 굵은 틀): 중개인 구 실장(포마드 머리, 동그란 안경, 잿빛 양복, 붉은 넥타이), 구조꾼 곽 씨(낡은 주황 구조모, 흰 수염, 갈색 작업복)
  SPR.broker = chr(function (g) {
    rect(g, 10, 3, 15, 3, 'h'); rect(g, 8, 4, 17, 7, 'h'); rect(g, 9, 4, 12, 4, 'H'); put(g, 8, 8, 'h'); put(g, 17, 8, 'h');
    rect(g, 9, 9, 11, 9, 'k'); rect(g, 14, 9, 16, 9, 'k'); rect(g, 12, 9, 13, 9, 'k'); put(g, 10, 9, 'G'); put(g, 15, 9, 'G');
    put(g, 11, 13, 'w'); put(g, 14, 13, 'w'); rect(g, 12, 13, 13, 17, 'q'); put(g, 13, 17, 'Q');
  }, { h: '#1d1a24', H: '#4a4458', k: '#1a1420', G: '#bfe7ef', w: '#efe7d6', q: '#c4432b', Q: '#8e2f20', r: '#5d6270', R: '#3a3d48', d: '#4a4f5c', D: '#3a3d48' });
  SPR.kwak = chr(function (g) {
    helmet(g); rect(g, 12, 5, 13, 6, 'l');
    rect(g, 9, 11, 16, 12, 'g'); rect(g, 10, 10, 15, 10, 'g'); put(g, 12, 11, 'G'); put(g, 13, 11, 'G'); put(g, 9, 13, 'g'); put(g, 16, 13, 'g');
    rect(g, 2, 13, 5, 16, 'c'); rect(g, 3, 14, 4, 15, 'C');
  }, { y: '#d07a2a', Y: '#8e4a18', l: '#fff4c2', g: '#d9d3c6', G: '#a8a296', r: '#7a5538', R: '#5a3d28', d: '#5a4a3a', D: '#43372b', c: '#c9a46a', C: '#8a6a3a' });
  // 도 씨 평상의 도 씨(같은 굵은 틀): 비스듬히 얹은 납작모, 실눈, 팔자 콧수염에 이쑤시개, 크림 셔츠에 팔 토시와 자줏빛 조끼, 시곗줄, 왼손에 쥔 나무 패
  SPR.dossi = chr(function (g) {
    rect(g, 10, 4, 16, 4, 'c'); rect(g, 9, 5, 17, 5, 'c'); rect(g, 8, 6, 18, 6, 'c'); rect(g, 16, 5, 17, 6, 'C'); put(g, 18, 6, 'C'); put(g, 11, 4, 'h'); put(g, 12, 4, 'h');
    rect(g, 8, 7, 12, 7, 'C'); rect(g, 13, 7, 21, 7, 'B'); put(g, 20, 6, 'B');
    put(g, 10, 9, 'e'); put(g, 15, 9, 'e'); put(g, 9, 8, 'm'); put(g, 10, 8, 'm'); put(g, 11, 8, 'F'); put(g, 14, 8, 'F'); put(g, 15, 8, 'F'); put(g, 16, 8, 'm');   // 실눈과 한쪽만 내린 눈썹
    rect(g, 10, 11, 11, 11, 'm'); rect(g, 14, 11, 15, 11, 'm'); put(g, 9, 10, 'm'); put(g, 16, 10, 'm'); put(g, 12, 11, 'm'); put(g, 13, 11, 'm'); put(g, 12, 10, 'F');   // 끝이 말려 올라간 팔자 콧수염
    put(g, 15, 12, 't'); put(g, 16, 12, 't'); put(g, 17, 12, 't'); put(g, 18, 11, 't');   // 입꼬리에 문 이쑤시개
    rect(g, 6, 15, 8, 15, 'k'); rect(g, 17, 15, 19, 15, 'k');
    rect(g, 9, 13, 11, 17, 'v'); rect(g, 14, 13, 16, 17, 'v'); rect(g, 16, 13, 16, 17, 'V'); rect(g, 12, 13, 13, 17, 'w'); put(g, 12, 13, 'q'); put(g, 13, 13, 'q'); put(g, 12, 14, 'q');
    put(g, 11, 14, 'y'); put(g, 11, 16, 'y'); rect(g, 14, 15, 15, 15, 'y'); put(g, 16, 16, 'y');
    rect(g, 2, 13, 4, 17, 'b'); rect(g, 2, 13, 4, 13, 'n'); put(g, 3, 15, 'n'); put(g, 3, 16, 'n'); rect(g, 5, 16, 6, 16, 'f');
  }, { c: '#6b5a3a', C: '#4a3d28', B: '#2e261a', h: '#8f7a55', m: '#3a2418', t: '#e9cf9a', q: '#c4432b', r: '#e9dfc8', R: '#b8ab92', w: '#efe7d6', v: '#7a2f3a', V: '#52202a', y: '#f2c14e', k: '#2a2633', b: '#c9894a', n: '#6b4a30', d: '#3a3542', D: '#24212b' });
  // 상점 뒷벽(516×150, 화면에 2배): 판자 벽, 선반 둘과 물건, 걸린 등잔에서 아래로 떨어지는 빛, 판매대, 바닥.
  // 오래 쓴 가게라서 판자 이음매가 제각각이고, 못 자국·옹이·금 간 판자·떼어 낸 액자 자국·핀 하나에 매달린 전단·처진 선반·쓰러진 병·먼지·판매대 위 컵 자국과 닳은 자리가 있어요
  (function () {
    var W = 516, H = 150, cv = document.createElement('canvas'); cv.width = W; cv.height = H;
    var g = cv.getContext('2d'), x, y, i;
    function R(x, y, w, h, c) { g.fillStyle = c; g.fillRect(x, y, w, h); }
    function P(x, y, c) { R(x, y, 1, 1, c); }
    R(0, 0, W, H, '#1e150f');
    // 판자 벽: 줄마다 이음매 자리가 다르고(길이 제각각), 몇 장은 새로 갈았거나 젖어서 색이 달라요
    for (y = 0, i = 0; y < 124; y += 12, i++) {
      R(0, y, W, 12, i % 2 ? '#221812' : '#1e150f'); R(0, y + 11, W, 1, '#140d08');
      for (x = Math.floor(hash(i, 1, 5) * 40) + 6; x < W; x += 34 + Math.floor(hash(x, i, 6) * 52)) {
        var tone = hash(x, i, 7);
        if (tone < 0.12) R(x + 1, y, Math.min(40, W - x - 1), 11, '#261b14');   // 새로 간 판자
        else if (tone > 0.9) R(x + 1, y, Math.min(34, W - x - 1), 11, '#1a120c');   // 젖어 어두운 판자
        R(x, y, 1, 11, '#140d08');
        if (hash(x, i, 8) < 0.35) { P(x - 2, y + 2, '#3a3036'); P(x + 2, y + 8, '#3a3036'); }   // 이음매 양쪽 못
      }
    }
    [[92, 41], [140, 89], [250, 17], [180, 63], [372, 30], [470, 101], [18, 97]].forEach(function (k) { R(k[0], k[1], 2, 1, '#140d08'); P(k[0], k[1] + 1, '#2a1d15'); });   // 옹이
    for (i = 0; i < 9; i++) P(118 + i * 2 + (i > 4 ? 1 : 0), 94 + Math.floor(i / 2), '#0f0905');   // 금 간 판자 한 줄(아래 가장자리가 조금 밝아요)
    for (i = 0; i < 9; i++) P(118 + i * 2 + (i > 4 ? 1 : 0), 95 + Math.floor(i / 2), '#2c2018');
    // 거미줄과 먼지(왼쪽 위 구석)
    for (i = 0; i < 7; i++) { P(i, 6 - i, '#3a3436'); } for (i = 0; i < 4; i++) { P(i, 3 - i + 0, '#2e2a2c'); } P(2, 2, '#4a4446'); P(1, 5, '#2e2a2c'); P(4, 1, '#2e2a2c');
    // 떼어 낸 액자 자국: 그 자리만 덜 그을린 사각 테두리와 빈 못
    R(122, 79, 24, 1, '#2a1f17'); R(122, 99, 24, 1, '#2a1f17'); R(122, 79, 1, 21, '#2a1f17'); R(145, 79, 1, 21, '#2a1f17'); R(123, 80, 22, 19, '#231913');
    P(133, 76, '#5d5868'); P(133, 77, '#2a2633'); P(134, 77, '#140d08');
    // 핀 하나에 매달려 기운 전단(한쪽 귀퉁이가 말렸어요)
    var FL = [[0, 0, 13], [1, 0, 13], [2, 1, 13], [3, 1, 13], [4, 1, 13], [5, 2, 13], [6, 2, 13], [7, 2, 13], [8, 3, 13], [9, 3, 13], [10, 3, 13], [11, 4, 13], [12, 4, 13], [13, 4, 12], [14, 5, 11], [15, 5, 10]];
    FL.forEach(function (r) { R(164 + r[1], 84 + r[0], r[2], 1, r[0] > 13 ? '#a39b8a' : '#c9c0ad'); });
    R(167, 87, 8, 1, '#7c7568'); R(168, 90, 9, 1, '#8a8496'); R(169, 93, 6, 1, '#8a8496'); R(170, 96, 9, 1, '#8a8496'); R(172, 92, 4, 3, '#a8473a');
    R(174, 99, 3, 1, '#efe7d6'); P(177, 98, '#efe7d6'); R(165, 84, 1, 1, '#c4432b'); P(165, 83, '#ff7a6a');
    // 선반 둘: 아래 선반은 가운데가 한 점 처졌어요
    R(22, 30, 128, 4, '#5a3d28'); R(22, 34, 128, 2, '#2a1c12');
    R(22, 74, 46, 4, '#5a3d28'); R(68, 75, 52, 4, '#5a3d28'); R(120, 74, 30, 4, '#5a3d28'); R(22, 78, 46, 2, '#2a1c12'); R(68, 79, 52, 2, '#2a1c12'); R(120, 78, 30, 2, '#2a1c12');
    [[24, 36], [146, 36], [24, 80], [146, 80]].forEach(function (b) { R(b[0], b[1], 2, 4, '#3a2a1c'); P(b[0], b[1] + 4, '#3a2a1c'); });   // 받침쇠
    function item(x0, base, w, h, c) { R(x0, base - h, w, h, c); R(x0, base - h, w, 1, 'rgba(255,240,200,0.14)'); }
    // 윗선반: 간격이 제각각, 병 하나는 옆 병에 기대 기울었어요
    item(29, 30, 10, 16, '#3a3542'); item(40, 30, 7, 12, '#4f6a4a'); item(55, 30, 11, 18, '#6b4426'); item(103, 30, 14, 15, '#3a3542'); item(128, 30, 9, 11, '#8a5a3a');
    for (i = 0; i < 14; i++) { var bx = 69 - Math.floor(i / 4), neck = i >= 9; R(bx + (neck ? 2 : 0), 29 - i, neck ? 2 : 6, 1, i === 13 ? '#9a6532' : neck ? '#3f7a5a' : '#2f6a4a'); if (!neck) P(bx + 1, 29 - i, '#5a9a72'); }   // 왼쪽 상자에 기댄 병(코르크 마개)
    for (x = 23; x < 150; x++) if (hash(x, 30, 11) < 0.22) P(x, 30, '#6e5038');   // 선반 위 먼지
    // 아랫선반: 쓰러진 병 하나(옆으로 누움), 접은 천 더미
    item(31, 74, 15, 15, '#6b4426'); item(50, 74, 9, 19, '#5d6270');
    R(70, 71, 14, 4, '#3a3542'); R(84, 72, 2, 2, '#2a2633'); R(70, 71, 14, 1, 'rgba(255,240,200,0.14)');   // 쓰러진 병
    item(111, 75, 12, 13, '#c9a227'); item(127, 74, 15, 16, '#4f6a4a');
    R(92, 72, 12, 3, '#7a6a5a'); R(93, 70, 10, 2, '#8a7a68'); P(97, 70, '#6a5a4a');   // 접은 천
    // 걸린 등잔: 갓 아래로만 빛이 떨어져요(왼쪽으로 조금 기운 원뿔이 판매대에 닿아요)
    var lx = 196;
    for (y = 19; y < 124; y += 2) {
      var k = (y - 19) / 105, cx = lx - Math.round(k * 10), half = 5 + Math.round(k * 40);
      g.fillStyle = 'rgba(255,190,110,0.05)'; g.fillRect(cx - half, y, half * 2, 2);
      var inner = Math.round(half * 0.55); g.fillStyle = 'rgba(255,200,120,0.04)'; g.fillRect(cx - inner, y, inner * 2, 2);
    }
    R(lx, 0, 1, 8, '#2a2633'); R(lx - 4, 8, 9, 2, '#3a3542'); R(lx - 3, 10, 7, 7, '#ffd25a'); R(lx - 2, 11, 5, 5, '#fff4c2'); R(lx - 6, 17, 13, 2, '#3a3542'); P(lx - 6, 16, '#3a3542'); P(lx + 6, 16, '#3a3542');
    // 판매대: 윗면은 심 씨 앞이 닳아 밝고, 긁힌 자국과 컵 자국. 앞판은 이음매가 제각각이고 한 장은 금 가서 덧댄 판자를 박았어요
    R(0, 124, W, 1, '#0b0a10'); R(0, 125, W, 4, '#a8784a'); R(0, 129, W, 12, '#7a5232'); R(0, 141, W, 3, '#4a3020'); R(0, 144, W, 1, '#0b0a10'); R(0, 145, W, 5, '#121017');
    R(38, 126, 60, 2, '#b88a5a'); R(46, 125, 40, 1, '#b88a5a');   // 손이 닿아 닳은 자리
    R(150, 125, 30, 4, 'rgba(255,200,120,0.10)');   // 등잔 빛이 닿은 자리
    [[20, 126, 4], [112, 127, 5], [196, 126, 3], [300, 127, 6], [416, 126, 4]].forEach(function (sc) { for (var j = 0; j < sc[2]; j++) P(sc[0] + j, sc[1] + (j % 2), '#8a5f38'); });   // 긁힌 자국
    R(128, 125, 5, 1, '#7a5232'); R(127, 126, 1, 2, '#7a5232'); R(133, 126, 1, 2, '#7a5232'); R(128, 128, 5, 1, '#7a5232');   // 컵 자국
    // 판매대 위에 떨어진 전단 한 장(모서리가 앞으로 늘어졌어요)
    R(156, 124, 18, 5, '#e9dfc8'); R(156, 124, 18, 1, '#efe7d6'); R(158, 125, 10, 1, '#c4432b'); R(158, 127, 12, 1, '#a39b8a'); R(169, 129, 5, 2, '#c9c0ad'); R(170, 131, 4, 2, '#a39b8a'); P(173, 133, '#8a8496');
    [0, 52, 118, 166, 214, 280, 331, 398, 455].forEach(function (sx) { R(sx, 129, 1, 12, '#5a3a22'); });
    R(186, 131, 1, 1, '#3a2414'); R(187, 132, 2, 1, '#3a2414'); R(189, 133, 2, 1, '#3a2414'); R(191, 134, 3, 1, '#3a2414'); R(194, 135, 2, 1, '#3a2414');   // 금
    R(196, 130, 14, 9, '#8a5f3a'); R(196, 130, 14, 1, '#9a6c44'); R(196, 138, 14, 1, '#5a3a22'); [[197, 131], [208, 131], [197, 137], [208, 137]].forEach(function (n) { P(n[0], n[1], '#a7adbc'); });   // 덧댄 판자와 못 넷
    [[12, 140, 7], [70, 141, 5], [250, 140, 8], [360, 141, 6]].forEach(function (k) { R(k[0], k[1], k[2], 1, '#3a2414'); });   // 발에 차인 자국
    for (x = 0; x < 30; x++) if (hash(x, 146, 12) < 0.5 - x / 60) P(x, 145 + Math.floor(hash(x, 147, 13) * 2), '#1e1b22');   // 바닥 구석 먼지
    SPR.shopWall = cv;
  })();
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
  // 권리증 종이의 흔적: 찻잔 자국(군데군데 끊긴 고리, 24×24)과 접힌 귀퉁이(12×12). 둘 다 화면에 2배
  var CR = blank('.', 24);
  for (var cy0 = 0; cy0 < 24; cy0++) for (var cx0 = 0; cx0 < 24; cx0++) { var cd = Math.sqrt((cx0 - 11.5) * (cx0 - 11.5) + (cy0 - 11.8) * (cy0 - 11.8)); if (cd >= 8.4 && cd <= 9.9) { var ca = Math.atan2(cy0 - 11.8, cx0 - 11.5); if (!(ca > 0.4 && ca < 1.2) && !(ca > -2.6 && ca < -2.2)) CR[cy0][cx0] = hash(cx0, cy0, 21) < 0.3 ? 'b' : 'a'; } }
  put(CR, 19, 19, 'b'); put(CR, 20, 20, 'a'); put(CR, 21, 20, 'b');
  SPR.deedStain = mkSprite(rows(CR), { a: 'rgba(138,98,52,0.32)', b: 'rgba(138,98,52,0.18)' });
  var DG = blank('.', 12);
  for (var dy0 = 0; dy0 < 12; dy0++) for (var dx0 = 0; dx0 < 12; dx0++) { if (dx0 < dy0) DG[dy0][dx0] = dx0 === 0 || dy0 === 11 ? 'P' : 'p'; if (dx0 === dy0) DG[dy0][dx0] = 'o'; }
  hl(DG, 11, 0, 11, 'o');
  SPR.dogEar = mkSprite(rows(DG), { p: '#d8cdb2', P: '#b8ad94', o: '#3a3542' });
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
  // 도구·유물 아이콘(16×16, 2026-11-29에 다시 그림). 비슷한 것끼리 모양이 겹치지 않게: 명함(가로, 겹친 두 장)과 마지막 패(세로, 스페이드), 무쇠 투구(단단)와 금 간 투구(쪼개짐), 굵은 초(뭉툭, 촛농)와 화면의 초
  // 도구·유물·소모품 그림(16×16, 32·48로 보면 칸이 또렷해요). 줄은 '/'로 나누고, 기본 색 IP에 그림마다 덧칠
  // o 테두리, w·W 종이, y·Y·h 금, f·F 불꽃, r·R·e 빨강, g·G·s·d·D 쇠, b·B·c 나무·가죽, t·T·u 청록, n·N·m 풀, k·K 살, L·l 밀랍, p·P·q 자주
  var IP = {o: '#1a120b', O: '#3d2a1c', w: '#efe7d6', W: '#c9c0ad', v: '#fffaf0', y: '#f2c14e', Y: '#b8862e', h: '#fff1b8', f: '#ffd25a', F: '#e0603a', r: '#c4432b', R: '#7a2f28', e: '#e8826a', g: '#9aa0b0', G: '#d9dde6', s: '#5d6270', d: '#3a3542', D: '#24212b', b: '#9a6532', B: '#6b4a30', c: '#c9894a', t: '#5fe0e8', T: '#2a8a96', u: '#d4fafc', n: '#6aa84f', N: '#3a6a32', m: '#a8e07a', k: '#e0b080', K: '#b07850', L: '#fbf4e4', l: '#d9ccb2', p: '#9a4a7a', P: '#5e2a4c', q: '#c87aa8'};
  var IC = {
    kCandle: ['.......o......../......ofo......./......ofo......./.....ofhfo....../.....ofhfo....../.....oFfFo....../......oOo......./..oooooooooooo../..oLLlLLLlLLlo../..ovLlLLLlLLlo../..ovLlLLLLLLlo../..oLLLLLLLLLlo../..oLLLLLLLLLlo../..olllllllllWo../..oooooooooooo../................'],
    kHelm: ['................/................/................/.....oooooo...../....oGGggggo..../...oGGgggggso.../..oGgggggggsso../..oGgggggggsso../..oggggggggsso../..osGssGssGsso../.oooooooooooooo./oGGggggggggggsso/osssssssssssssdo/.oooooooooooooo./................/................'],
    kCrack: ['................/............gG../...........g..../.....oooo.o...../....oGGgDogo..../...oGGggDggso.../..oGgggggDgsso../..oGggggDggsso../..oggggDgggsso../..osGssGDsGsso../.oooooooooooooo./oGGgggggDggggsso/osssssssDsssssdo/.oooooooooooooo./................/................', {g: '#858190', G: '#b0acb8', s: '#55525e', D: '#120c08'}],
    kWick: ['....o.........../...ofo........../...ofo........../..ofhfo........./..oFfFo........./...oOo........../..ooooo........./..oLLlo........./..ovLlo...oooo../..oLLlo..oyyyyo./..oLLlo.oyhyyYyo/..oLLlo.oyhyyYyo/..oLLlo.oyyyyYYo/..olllo..oYYYYo./..ooooo...oooo../................'],
    kBoots: ['................/................/.....ooooooo..../.....oBBBBBo..../.....obbbcbo..../ww...obbbcbo..../.....obbbcbo..../www..obbbcbo..../.....obbbbcooo../ww...obbbbbbcco./.....obbbbbbbbco/.....oBBBBBBBBBo/.....oDDDDDDDDDo/.....ooooooooooo/................/................'],
    kBook: ['................/...ooooooooooo../...oBcccccccwo../...oBbWbbbWbwo../...oBbbWbWbbwo../...oBbbbWbbbwo../...oBbbWbWbbwo../...oBbWbbbWbwo../...oBbbbbbbbwo../...oBbbWWWbbwo../...oBbWbbbWbwo../...oBbbWWWbbwo../...oBbbbbbbbwo../...oBBBBBBBBwo../...ooooooooooo../................'],
    kLamp: ['...f...o...f..../......ofo......./.f....ofo.....f./.....ofhfo....../.....oFfFo....../..ooooooooooo.../..oyhyyyyyyYo.../...oYYYYYYYo..../.....ooooo....../......oyo......./......oYo......./......oyo......./....ooooooo...../...oyhyyyyYo..../...ooooooooo..../................'],
    kNet: ['................/................/.....ooo...ooo../....oGgso.oGgso./....ogsso.ogsso./.oooooooooooooo./.obcbbbbbbbbbbo./..oWdWdWdWdWdo../..odWdWdWdWdWo../...oWdWdWdWdo.../...odWdWdWdWo.../....oooooooo..../.....s..s..s..../......s..s....../.....s....s...../................', {W: '#c9c0ad', d: '#2a2633'}],
    kPurse: ['................/....RR....RR..../...R..R..R..R.../...R...RR...R.../....RrrrrrrR..../....oBrrrrBo..../...oobbbbbboo.../..obbcbbbbbbBo../.obcbbbbbbbbbBo./.obcbbbbbbbbbBo./.obbbbbbbbbbbBo./.oBbbbbbbbbbBBo./..oBBbbbbbbBBo../...oooooooooo.../................/................'],
    kCard: ['................/................/....oooooooooooo/....oWWWWWWWWWWo/.oooooooooooooWo/.owwwwwwwwwwwoWo/.owddddddwrrwoWo/.owwwwwwwwrrwoWo/.owwwwwwwwwwwoWo/.owggggwwwwwwoWo/.owggggggwwwwoWo/.owwwwwwwwwwwooo/.oWWWWWWWWWWWo../.ooooooooooooo../................/................', {d: '#3a3542'}],
    kKey: ['................/................/................/................/..ooo.........../.obcbo........../obbobboooooooooo/obo.obbbcRbbcRbo/obbobboooooboobo/.obbbo....oboobo/..ooo.....oooobo/.............ooo/................/................/................/................', {b: '#9a5a2a', c: '#c98048', R: '#5a2a14'}],
    kPrayer: ['................/..oooooooooooo../..oBccccccccBo../..oooooooooooo../...owwfwwfwwo.../...ofwwrrwwfo.../...owwrrrrwwo.../...oddddddddo.../...owwwwwwwwo.../...owBBBBBBwo.../...owwwwwwwwo.../...owBBBBwwwo.../..oooooooooooo../..oBccccccccBo../..oooooooooooo../................'],
    cMatch: ['............o.../...........ofo../...........ofo../..........ofhfo./..........oFfFo./..........oero../.........oRrRo../.........cb...../........cb....../.......cb......./......cb......../.....cb........./....cb........../...cb.........../..BB............/................'],
    cBandage: ['................/................/......oooo....../....oowwwwoo..../...owwwwwwwwo.../..owwWWWWWWwwo../..owWwwwwwwWwo../..owWwWWWWwWwo../..owWwWooWwWwo../..owWwWWWwwWwo../..owWwwwwwWWwo../...owWWWWWwwoooo/....oowwwwwwwwwo/......oooowwwWWo/...........owWo./............oo..'],
    cStub: ['................/................/.......o......../......ofo......./......ofo......./.....ofhfo....../.....oFfFo....../......oOo......./....oooooooo..../....oLvLLLlo..../....oLvLLLlo..../..ooLLLLLLLloo../.oLLllllllllLo../..oooooooooooo../................/................'],
    cMap: ['................/..ooo..oooooo.../.owwwoowwwwwwo../.owwwwwwwwwwwwo./.owBwwwwwwwwwwo./.owwwBwwwwwwwwo./.owwwwwBwwwwwwo./.owwwwwwwBwwwwo./.owwwwwwwwrwrwo./.owwwwwwwwwrwwo./.owwwwwwwwrwrwo./.owwwwwwwwwwwwo./.oWwWwwWWwwwwWo./..ooooo.oooo.oo./................/................', {B: '#8a5a3a'}],
    stairs: ['................/............oooo/............ohhh/............oppp/........oooopPPP/........ohhhPPPP/........opppPPPP/....oooopPPPPPPP/....ohhhPPPPPPPP/....opppPPPPPPPP/oooopPPPPPPPPPPP/ohhhPPPPPPPPPPPP/opppPPPPPPPPPPPP/oPPPPPPPPPPPPPPP/oPPPPPPPPPPPPPPP/oooooooooooooooo', {o: '#2a2018', h: '#c9b49c', p: '#a8927a', P: '#7d6a55'}],
    stairsDim: ['................/............oooo/............ohhh/............oppp/........oooopPPP/........ohhhPPPP/........opppPPPP/....oooopPPPPPPP/....ohhhPPPPPPPP/....opppPPPPPPPP/oooopPPPPPPPPPPP/ohhhPPPPPPPPPPPP/opppPPPPPPPPPPPP/oPPPPPPPPPPPPPPP/oPPPPPPPPPPPPPPP/oooooooooooooooo', {o: '#25212d', h: '#3a3542', p: '#34303f', P: '#2a2633'}],
    spring: ['................/.......o......../......oto......./......oto......./.....ottto....../.....outto....../....ouuttto...../...outttttTo..../...outttttTo..../...ottttttTo..../....otttTTo...../.....ooooo....../...oooooooooo.../.ootttuuutttToo./...oooooooooo.../................', {T: '#2f4a60', t: '#4f8ab0', u: '#c8e6f0'}],
    merchant: ['................/.oooooooooooooo./.orrwwrrwwrrwwo./.orrwwrrwwrrwwo./.oRRWWRRWWRRWWo./..B..........B../..B..........B../..B.oyo..oto.B../..B.yhY..tuT.B../oooooooooooooooo/obcbbbbbbbbbbbBo/obbbbbbbbbbbbbBo/oBBBBBBBBBBBBBBo/oooooooooooooooo/................/................'],
    gloves: ['................/......oo......../...oookkooo...../..okkokkokkooo../..okkokkokkokko./..okkokkokkokko./..okkokkokkokko./oookkkkkkkkkkko./okKkkkkkkkkkkko./.okkkkkkkkkkkko./..okkkkkkkkkkKo./...okkkkkkkkKo../...oooooooooooo./...oBWBWBWBWBWo./...oooooooooooo./................'],
    fireglove: ['.f....F....f..../....f..o.f....../...oooFkooo.F.../..okkokkokkooo../f.okkokkokkokko./..okkokkokkokko./..okkokkokkokkoF/oookkkkkkkkkkko./okKkkkkkkkkkkko./.okkkkkkkkkkkko./..okkkkkkkkkkKo./...okkkkkkkkKo../...oooooooooooo./...oBWBWBWBWBWo./...oooooooooooo./................', {k: '#5d6270', K: '#3a3542', B: '#7a2f28', W: '#e0603a'}],
    hand: ['...........WWW../............W.../...........WWW../................/....oooooooo..../ooookkkkkkkkooo./wwwokkkkkkkkkkko/wwwokkkkkkkKKKKo/wwwokkkkkkkkkkko/wwwokkkkkkkKKKKo/wwwokkkkkkkkkkko/ooooKKkkkkkooooo/....oooooooo..../BBBBBBBBBBBBBBBB/................/................'],
    csHand: ['.......f......../......fhf......./......oro......./.......c......../W......c......W./.W.oooocoooo.W../W.okkkkKkkkko..W/..okKKKKKKKko.../.W.okkkkkkkKo.W./..okKKKKKKKko.../..okkkkkkkkKo.../...okkkkkkKo..../....owwwwwwo..../....oooooooo..../................/................'],
    quick: ['................/...W.....W....../....W...W......./.......oo......./..W...okKo...W../......okko....../......okko....../......okkoooo.../...oooookkokoo../..okkokkkkkkkko./..okkkkkkkkkkko./...okkkkkkkkKo../....okkkkkkKo.../....owwwwwwwo.../....ooooooooo.../................'],
    card: ['................/...oooooooooo.../...owwwwwwwwo.../...orwwwwwwwo.../...owwwwwwwwo.../...owwrrwrrwo.../...owrerrrrro.../...owrrrrrrRo.../...owwrrrrRwo.../...owwwrrRwwo.../...owwwwRwwwo.../...owwwwwwwwo.../...owwwwwwwro.../...oWWWWWWWWo.../...oooooooooo.../................'],
    crown: ['................/...f...f...f..../....f..f..f...../......oooo....../....ooohfooo..../...obbohfobbo.../..obcboooobbBo../..obcbbbbbbbBo../..obcbbbbbbbBo../..obbbbbbbbbBo../.oBBBBBBBBBBBBo./obbbbbbbbbbbbbBo/.oooooooooooooo./................/................/................'],
    amulet: ['......B..B....../.......BB......./...oooooooooo.../...owwwwwwwwo.../...owrrrrrrwo.../...owwwrrwwwo.../...owrwrrwrwo.../...owrrrrrrwo.../...owwwrrwwwo.../...owwrwwrwwo.../...owrwwwwrwo.../...owwwwwwwwo.../...oWwWwWwWWo.../...oooooooooo.../................/................', {w: '#f0d77a', W: '#c9a84a'}],
    toughcharm: ['................/.....oooooooooo./.....oWWWWWWWWo./.ooooooooooWWWo./.owwwwwwwwoWrWo./.owrrrrrrwoWrWo./.owwwrrwwwoWWWo./.owrwrrwrwoWrWo./obbbbbbccbbbbbbo/oBBBBBBccBBBBBBo/.owwwrrwwwoWWWo./.owwrwwrwwooooo./.owrwwwwrwo...../.owwwwwwwwo...../.oooooooooo...../................', {w: '#f0d77a', W: '#c9a84a'}],
    tag5: ['.......BB......./......B..B....../....oooooooo..../...owwwddwwwo.../...owwwwwwwwo.../...owrrrrrrwo.../...owrrwwwwwo.../...owrrwwwwwo.../...owrrrrrwwo.../...owwwwwrrwo.../...owwwwwrrwo.../...owwwwwrrwo.../...owrrrrrwwo.../...oWWWWWWWWo.../...oooooooooo.../................'],
    insure: ['......B..B....../.......BB......./...oooooooooo.../...owwwwwwwwo.../...owwrrrrwwo.../...owwwrrwwwo.../...oyyyyyyyyo.../...oyhyyyyhyo.../...oYYYYYYYYo.../...owwwrrwwwo.../...owwrwwrwwo.../...owwwwwwwwo.../...oWWWWWWWWo.../...oooooooooo.../................/................'],
    emptyslot: ['......B..B....../.......BB......./...oooooooooo.../...owwwwwwwwo.../...owddddddwo.../...owdWWWWdwo.../...owdWWWWdwo.../...owdWWWWdwo.../...owdWWWWdwo.../...owddddddwo.../...owwwwwwwwo.../...owwwwwwrro.../...owwwwwwrro.../...oWWWWWWWWo.../...oooooooooo.../................'],
    deadcrown: ['................/..h....h....h.../.oyo..oyo..oyo../.oyyooyhyooyyo../.oyhyyyyyyyhyo../.oyyyyyyyyyyyo../.oYyyyyyyyyyYo../.ooooooooooooo../.oyRryyRryyRryo./.oyrryyrryyrryo./.oYYYYYYYYYYYYo./.oooooooooooooo./................/................/................/................'],
    whet: ['................/.f.h............/f..f............/.h.oooooooooooo./..oGGGGGGGGobbo./..oooooooooooo../..oGGGGGGGGGGo../..oggggggggggo../..oggggggggsso../..ossssssssssso./.oooooooooooooo./.obcccccccccbBo./.oBBBBBBBBBBBBo./.oo..........oo./................/................'],
    dusk: ['................/..vv......h...../.vW............./.vW......h....h./..vv............/................/......oooo....../....ooffffoo..../...offhhhhffo.../..offhhhhhhffo../..oFffffffffFo../oooooooooooooooo/BBBBBBBBBBBBBBBB/OBBBOBBBBOBBBOBB/OOOOOOOOOOOOOOOO/................'],
    pick7: ['....oooooooo..../..ooGGggggssoo../.oGgoooooooosgo./.oGo..ocbo..oso./.oo...ocbo...oo./......ocbo....../......ocbo....../......ocbo.yyyy./......ocbo....y./......ocbo...y../......ocbo...y../......ocbo..y.../......ocbo..y.../......ocbo....../......oooo....../................'],
    pickgold: ['....oooooooo..../..ooGGggggssoo../.oGgoooooooosgo./.oGo..ocbo..oso./.oo...ocbo...oo./......ocbo...h../......ocbo..hhh./......ocbo.h.h.h/......ocbo...h../......ocbo...h../......ocbo...h../......ocbo....../......ocbo....../......ocbo....../......oooo....../................', {G: '#fff1b8', g: '#f2c14e', s: '#b8862e'}],
    pickdeep: ['....oooooooo..../..ooGGggggssoo../.oGgoooooooosgo./.oGo..ocbo..oso./.oo...ocbo...oo./......ocbo...y../......ocbo...y../......ocbo...y../......ocbo...y../......ocbo.y.y.y/......ocbo..yyy./......ocbo...y../......ocbo....../......ocbo....../......oooo....../................', {G: '#8fe0e8', g: '#3f8fa0', s: '#24606c'}],
    tape: ['......GssG....../.....Gs..sG...../....Gs....sG..../...Gs......sG.../..Gsc......csG../.Gs.bc....cb.sG./Gs...bc..cb...sG/......bccb....../.......cc......./......cbbc....../.....cb..bc...../....cb....bc..../...cb......bc.../..cb........bc../.cb..........bc./B..............B'],
    firstdig: ['.....oooooo...../.....oc..co...../.....oooooo...../.......cb...h.../.......cb..hvh../.......cb...h.../.......cb......./......osso....../...oooooooooo.../...oGGggggsso.../...oGgggggsso.../...oGgggggsso.../....oGgggsso..../.....oggsso...../......oooo....../....B.b..b.B....'],
    fan: ['....oooooooo..../..ooGgGgGgGgoo../.oGgGgGgGgGgGgo./.oGgGgGgGgGgGgo./..ogGgGgGgGgGo../...oGgGgGgGgo.../....ogGgGgGo..../.....oGgGgo...../......osso....../.......cb......./.......cb......./.......cb......./.......cb......./......ocbo....../......oooo....../................'],
    apron: ['....o......o..../....o......o..../....oo....oo..../....oooooooo..../....obccccBo..../....obcbbbBo..../BB..obcbbbBo..BB/.BBoooooooooooBB/...obcGbbsbBo.../...obBBBBBBBo.../...obBbbbbBBo.../...obBbbbbBBo.../...obBBBBBBBo.../...obcbbbbbBo.../...oooooooooo.../................'],
    shoe: ['................/..oooo..h.oooo../..oGgo.hvhogso../.oGgdo..h.odgso./.oGggo....oggso./.oGgdo....odgso./.oGggo....oggso./.oGggoo..ooggso./.oGgggoooogggso./..oGgdgggggdso../..oGgggggggsso../...oggggggsso.../....oooooooo..../................/................/................'],
    flint: ['................/................/......oooooooo../..f..oGgggggsso./f...hogoooooogo./..F..ogo....ogo./.f.f.oGo....oso./...f..o......o../...ooooo......../..oxxXXXo......./.oxxXXXXXo....../.oxXXXXXdo....../.oXXXXXddo....../..ooooooo......./................/................', {x: '#6c7182', X: '#454956'}],
    twofire: ['................/................/.....o....o...../....ofo..ofo..../...ofFo..oFfo.../..ofhfo..ofhfo../.ofhhfo..ofhhfo./.ofhhFohhoFhhfo./.oFhfFo..oFfhFo./..oFFo....oFFo../...oo......oo.../................/................/................/................/................'],
    firebook: ['................/...ooooooooooo../...oReeeeeeewo../...oRrrrfrrrwo../...oRrrfhfrrwo../...oRrrfhfrrwo../...oRrfhhhfrwo../...oRrfhhhfrwo../...oRrFfffFrwo../...oRrrFFFrrwo../...oRrrrrrrrwo../...oRrrrrrrrwo../...oRRRRRRRRwo../...ooooooooooo../................/................'],
    hotpick: ['..........FF..../.........FfF..../..oooooooofF..../.oFFrrrrrroo..../.oFfrRRRRRro..../..oo..obbo.oo.../......obbo....../......obbo....../......obbo....../......obbo....../......obbo....../......obbo....../......obbo....../......obbo....../......oooo....../................'],
    wage: ['................/................/..oooooooooooo../..olllllllllLo../..oLllllllllLo../..oLLlllllllLo../..oLLLllllllLo../..oLLLLyyyLLLo../..oLLLyfhfyLLo../..oLLLyffYyLLo../..oLLLLyyyLLLo../..oLLLLLLLLLLo../..oooooooooooo../................/................/................'],
    combobank: ['................/.....oooooo...../....ogGGGGgo..../...ogo....ogo.../...oo......oo.../..oooooooooooo../..obbbbbbbbbbo../..obBBBBBBBBbo../..obBffffffBbo../..obBfhyyYfBbo../..obBffffffBbo../..obBBBBBBBBbo../..obbbbbbbbbbo../..oooooooooooo../................/................'],
    sparkfan: ['.f.....h.....f../..f..........f../....f..f..f...../................/.....oooooo...../....oBBBBBBo..../...oBbbbbbbBo.../...oBbbbbbbBo.../...oBbbbbbbBo.../....oBBBBBBo..../.....oo..oo...../......oggo....../......oggo....../......oggo....../......oooo....../................'],
    chalkcount: ['................/................/.oooooooooooooo./.obbbbbbbbbbbbo./.obDDDDDDDDDDbo./.obDDwwwDDDDDbo./.obDwDDDwDwDwbo./.obDwDDDwDwDwbo./.obDwDDDwDwDwbo./.obDDwwwDDwDwbo./.obDDDDDDDDDDbo./.obbbbbbbbbbbbo./.oooooooooooooo./.........oooo.../.........owWo.../.........oooo...'],
    blastbook: ['................/..oooooooooooo../..orrrrrrrrrRo../..orFrrrrrFrRo../..orrFrrrFrrRo../..orrrFrFrrrRo../..orrrrFrrrrRo../..orrrFrFrrrRo../..orrFrrrFrrRo../..orFrrrrrFrRo../..orrrrrrrrrRo../..oWWWWWWWWWWo../..oooooooooooo../................/................/................'],
    safesign: ['................/.oooooooooooooo./.onnnnnnnnnnnno./.onnnnnwwnnnnno./.onnnnnwwnnnnno./.onnnwwwwwwnnno./.onnnwwwwwwnnno./.onnnnnwwnnnnno./.onnnnnwwnnnnno./.oNNNNNNNNNNNNo./.oooooooooooooo./......obBo....../......obBo....../......obBo....../.....oooooo...../................'],
    deepmap: ['................/.oooooooooooooo./.oLLLLLLLLLLLLo./.ossLLLLLLLLLlo./.ossLLLLLLLLLlo./.oLLsLLLLLLLLlo./.oLLLLsLLLLLLlo./.oLLLLLsLLLLLlo./.oLLLLLLLsLLLlo./.oLLLLLLLLLLLlo./.oLLLLLLLLrLrlo./.oLLLLLLLLLrLlo./.oLLLLLLLLrLrlo./.ollllllllllllo./.oooooooooooooo./................'],
    perfectlog: ['................/..oooooooooooo../..onnnnnnnnnNo../..onnnnnnnnnNo../..onnnnnnnfnNo../..onnnnnnffnNo../..onffnnffnnNo../..onnffffnnnNo../..onnnffnnnnNo../..onnnnnnnnnNo../..onnnnnnnnnNo../..oWWWWWWWWWWo../..oooooooooooo../................/................/................'],
    ledger: ['................/................/................/..ooooo..ooooo../.owwwwwWWwwwwwo./.owgwgwWWwwfwwo./.owwwwwWWwfhfwo./.owgwgwWWwfhfwo./.owwwwwWWwFfFwo./.owgwgwWWwwBwwo./.owwwwwWWwBBBwo./.owwwwwWWwwwwwo./.oooooooooooooo./obbbbbbbbbbbbbbo/oooooooooooooooo/................'],
    colsledger: ['................/................/................/..ooooo..ooooo../.owwwwwWWwwwwwo./.oBwwBwWWByyBwo./.oBwwBwWWByyBwo./.oBwwBwWWByyBwo./.oBwwBwWWByyBwo./.oBwwBwWWByyBwo./.oBwwBwWWBhhBwo./.owwwwwWWwwwwwo./.oooooooooooooo./oYYYYYYYYYYYYYYo/oooooooooooooooo/................'],
    sheet: ['......oooo....../..ooooGggGoooo../..obboooooobbo../..obwwwwwwwwbo../..obrwrwwwwwbo../..obwrwwBBBwbo../..obrwrwwwwwbo../..obwwwwwwwwbo../..obrwrwwwwwbo../..obwrwwBBBwbo../..obrwrwwwwwbo../..obwwwwwwwwbo../..obbbbbbbbbbo../..oooooooooooo../................/................'],
    regular: ['................/..oooooooooooo../..oReeeeeeeewo../..oRrrrrrrrrwo../..oRrwwwwwrrwo../..oRrwBBBwrrwo../..oRrwwwwwrrwo../..oRrrrrrrrrwo../..oRrrrrrrrooo../..oRrrrrrroyyyo./..oRrrrrroyhyyYo/..oRrrrrroyhyyYo/..oRrrrrroyyyYYo/..ooooooo.oYYYo./...........ooo../................'],
    xbook: ['...g.g.g.g.g..../..ogogogogogo.../..owwwwwwwwwo.../..oWWWWWWWWWo.../..orwrWwwwWwo.../..owrwWwwwWwo.../..orwrWwwwWwo.../..oWWWWWWWWWo.../..owwwWrwrWwo.../..owwwWwrwWwo.../..owwwWrwrWwo.../..oWWWWWWWWWo.../..owwwWwwwWwo.../..ooooooooooo.../................/................'],
    dosign: ['................/......rrrr....../.....rR..Rr...../...ooooRRoooo.../...obbbDDbbBo.../...obccccccBo.../...obcrccrcBo.../...obccccccBo.../...oBBBBBBBBo.../...obcrccrcBo.../...obccccccBo.../...obcrccrcBo.../...obccccccBo.../...obccccccBo.../...oooooooooo.../................'],   // 도 씨 단골 패: 붉은 끈을 꿴 나무 패(점 여섯)
    interest: ['................/................/...h.......oooo./..hhh......ohyo./...h.......oYYo./...........ohyo./......oooo.oYYo./......ohyo.ohyo./......oYYo.oYYo./......ohyo.ohyo./.oooo.oYYo.oYYo./.ohyo.ohyo.ohyo./.oYYo.oYYo.oYYo./.ohyo.ohyo.ohyo./.oYYo.oYYo.oYYo./.oooo.oooo.oooo.'],
    haggle: ['................/................/................/.....oooooooooo./....owwwwrrwwwo./B..owwwwwrrwwwo./.Bowwwwwwrrwwwo./.owdwwwwwrrwwwo./..owwwwrrrrrrwo./...owwwwrrrrwwo./....owwwwrrwwwo./.....oooooooooo./................/................/................/................', {w: '#f5e3b0', W: '#c9a84a'}],
    stairchart: ['................/.oooooooooooooo./.owwwwwwwwwwwwo./.oBBBwwwwwwwwwo./.owwBwwwwwwwwwo./.owwBBBBwwwwwwo./.owwwwwBwwwwwwo./.owwwwwYYYYwwwo./.owwwwwwwwYwwwo./.owwwwwwwwBBBBo./.owwwwwwwwwwwBo./.owwwwwwwwwwwBo./.oWWWWWWWWWWWWo./.oooooooooooooo./................/................'],
    twomine: ['................/.oooooooooooooo./.owwwwwwwwwwwwo./.owDwDwDwwyhywo./.owwDDDwwwYyYwo./.owDDGDDwwwwwwo./.owwDDDwwwwwwwo./.owDwDwDwwwwwwo./.owwwwwwDwDwDwo./.owwwwwwwDDDwwo./.owwwwwwDDGDDwo./.owwwwwwwDDDwwo./.owwwwwwDwDwDwo./.oWWWWWWWWWWWWo./.oooooooooooooo./................'],
    sootmap: ['................/.oooooooooooooo./.owwwwwwwwwwwwo./.owwDdwwwwwwwwo./.owDDDdwwrrrwwo./.owDDDDwrwwwrwo./.oDDDDdwrwwwrwo./.owDDdwwrwwwrwo./.owwDwwwwrrrwwo./.owwBwBwBwwwwwo./.owwwwwwwwwwwwo./.oWWWWWWWWWWWWo./.oooooooooooooo./................/................/................'],
    csAtlas: ['................/..oooooooooooo../..oOyyyyyyyyyo../..oObbbbbbbbbo../..oObwwwwwwbbo../..oObwBwwrwbbo../..oObwwBwwwbbo../..oObwwwBBwbbo../..oObwrwwwBbbo../..oObwwwwwwbbo../..oObbbbbbbbbo../..oOyyyyyyyyyo../..oOwwwwwwwwwo../..oOWWWWWWWWWo../..oooooooooooo../................', {b: '#5a4a3a'}],
    ticket: ['................/................/................/................/oooooooooooooooo/owwrrwwwwwwWwwwo/owrwwrwwwwwwwwwo/.owwwrwwwwwWyyo./.owwrwwwwwwwyyo./owwwwwwwwwwWwwwo/owwwrwwwwwwwwwwo/oooooooooooooooo/................/................/................/................', {w: '#f5e3b0', W: '#c9a84a'}],
    lantern: ['......oooo....../.....o....o...../....oooooooo..../....oddddddo..../....ogyyyygo..../....ogyhhygo..../....ogyhhygo..../....ogyffygo..../....ogyyyygo..../....oddddddo..../...oooooooooo.../...odWdWdWdWo.../...odWdWdWdWo.../...oooooooooo.../................/................'],
    lanternOff: ['......oooo....../.....o....o...../....oooooooo..../....oddddddo..../....ogyyyygo..../....ogyhhygo..../....ogyhhygo..../....ogyffygo..../....ogyyyygo..../....oddddddo..../...oooooooooo.../...odWdWdWdWo.../...odWdWdWdWo.../...oooooooooo.../................/................', {y: '#25212d', h: '#3a3542', f: '#2e2a38'}],
    scale: ['.......oo......./......oyyo....../.oooooooooooooo./.sGGGGGGGGGGGGs./.s....ogso....s./s.s...ogso...s.s/uttT..ogso..DdD./oyyyyooggooyyyyo/.oYYo.ogso.oYYo./......ogso....../......ogso....../....oooooooo..../....oYYYYYYo..../....oooooooo..../................/................'],
    pendulum: ['.......g......../.......g......../.......g......../.......g......../.......g......../......ooo......./.....oyhyo....../....ouuttTo...../....outttTo...../.....otTTo....../......oTo......./.......o......../..W.........W.../...WW.....WW..../.....WWWWW....../................'],
    eyes: ['................/................/................/................/..oooo....oooo../.owwwwo..owwwwo./owtvTtwoowtvTtwo/owtDDtwoowtDDtwo/.owwwwo..owwwwo./..oooo....oooo../................/................/................/................/................/................'],
    frame: ['................/.oooooooooooooo./.oyYyYyYyYyYyYo./.oYyYyYyYyYyYyo./.oyYooooooooYyo./.oYyoDDDDDDoyYo./.oyYoDDDDDDoYyo./.oYyoDDDDDDoyYo./.oyYoDDDDDDoYyo./.oYyoDDDDDDoyYo./.oyYoDDDDDDoYyo./.oYyooooooooyYo./.oyYyYyYyYyYyYo./.oYyYyYyYyYyYyo./.oooooooooooooo./................'],
    ruler: ['................/................/................/.h...h...h...h../oyo.oyo.oyo.oyo./................/oooooooooooooooo/oOcOcOcOcOcOcOco/oOcccOcccOcccOco/occcccccccccccco/obbbbbbbbbbbbbbo/oooooooooooooooo/................/................/................/................'],
    jar: ['................/................/ooooooooooooooo./obbbbbbbbbbbbbo./obdydbdtdbdrdbo./obyhybtuTbrerbo./obdYdbdTdbdRdbo./obbbbbbbbbbbbbo./obdgdbdndbdwdbo./obgGgbnmnbwvwbo./obdsdbdNdbdWdbo./obbbbbbbbbbbbbo./ooooooooooooooo./................/................/................', {d: '#2a2633'}],
    loupe: ['..oooo........../.oyyyYo........./oyuutyYo......../oyuttyYo......../oyttTyYo......../oyyyyYYo..v...../.oYYYYo..vhv..../..oooo....v...../........ooooooo./.......ouuttttTo/.......otutttTTo/........otttTTo./.........otTTo../..........oTo.../...........o..../................'],
    cup: ['................/..oooooooooooo../..ohyyyyyyyyYo../..ohyyyyyyyyYo../...ohyyyyyyYo.../....ohyyyyYo..../.....oyyyYo...../......oyYo....../......oyYo....../.....ohyyYo...../....oyyyyyYo..../..oooooooooooo../.orrrrrrrrrrrRo./.yRRRRRRRRRRRRy./..oooooooooooo../................'],
    chisel: ['................/.cb............./..cb............/...cb.........../....cb........../.....gs........./......Gg......../.......Gg..f..../........Gooooo../......f.ohhyyyo./.......ohyyyyyYo/.......ohyyyyYYo/.......oyyyyyYYo/.......oyyyYYYYo/........oYYYYYo./.........ooooo..'],
    thread: ['....oooooooo..../....obccccBo..../....oooooooo..../.......W......../.......W......../.r.r...W...r.r../..r....W....r.../.r.r...W...r.r../.......W......../......ooo......./.....ohyyo....../.....oyyYo....../......oyo......./.......o......../................/................'],
    coins: ['................/......o..o....../.......oo......./......oBBo....../.....oBccBo...../....obcbbbbo..../...obcbbbbbbo.../..obcbbyybbbBo../.obcbbbhybbbbBo./.obcbbbbbbbbbBo./.obcbyybbyybbBo./.obcbhybbhybbBo./.obbbbbbbbbbbBo./..oBBBBBBBBBBo../...oooooooooo.../................'],
    sack: ['......o..o....../.......oo......./......oBBo....../.....obccbo...../....obcbbbBo..../....obcbbbBo..../....obcyybBo..../....obcyybBo..../....obcyybBo..../....oyyyyyyo..../....obyyyyBo..../....obcyybBo..../....obcbbbBo..../....oBBBBBBo..../.....oooooo...../................'],
    nuggetbag: ['................/................/......oo.oo...../.....ohyoyho..../....ohyyYyyYo.../...occccccccco../...oBBBBBBBBo.../..obcbbbbbbbBo../.obcbbbbbbbbbBo./.obcbbbbbbbbbBo./.obbbbbbbbbbbBo./.oBbbbbbbbbbBBo./..oBBbbbbbbBBo../...oooooooooo.../................/................', {c: '#d9b47a', b: '#a8845a', B: '#6b5030'}],
    csHerb: ['....nn....nn..../...nmmn..nmmn.../....nnN..Nnn..../......N..N....../.......NN......./.....oooooo...../.....oBBBBo...../....obcbbbbo..../...obcbbbbbBo.../...obcbnbbbBo.../...obcnmnbbBo.../...obbbnbbbBo.../....oBBBBBBo..../.....oooooo...../................/................'],
    bank: ['.......oo......./......oyYo....../......ohYo....../......oyYo....../....oooddooo..../....obbbbbbo..../..oobccccccboo../.obcccccccccbBo./.oyyyyyyyyyyyYo./obccccccccccbbBo/obcccccccccbbbBo/.obcccccccbbbBo./..oBbbbbbbbBBo../...oooooooooo.../................/................', {c: '#d0a070', b: '#a87848', B: '#6e4a2e'}],
    powder: ['................/...........f..../..........fhf.../...........F..../..........c...../....ooooocoo..../...oDsDDsDDDo.../...ogggggggso.../..obcbbbbbbbBo../..obcbbbbbbbBo../..ogGgggggggso../..obcbbbbbbbBo../...obcbbbbbBo.../...ogggggggso.../....oooooooo..../................'],
    match: ['.......oo......./..oo..oeRo..oo../.oeRo.oRRo.oeRo./.oRRo..cb..oRRo./..oco..cb..ocbo./...cb..cb..cb.../...cb..cb..cb.../....cb.cb.cb..../....cb.cb.cb..../..oooooooooooo../..owwwwwwwwwWo../..oooooooooooo../.....cb.cb.cb.../.....cb.cb.cb.../.....BB.BB.BB.../................'],
    lens: ['................/....oooo......../..oogggGoo....../.oggtuuttgo...../ogttuuttttgo..../ogtuttttttgo..../ogtutttttTgo..../ogttttttTTgo..../ogttttttTTgo..../.ogTTTTTTgo...../..oogggsooBc..../....oooo...Bc.../............Bc../.............Bc./..............BB/................'],
    fuse: ['............f.../...........fhf../............F.../...........c..../...cccccccc...../..cBBBBBBBc...../.cBcccccccBc..../.cBcBBBBBcBc..../.cBcBcccBcBc..../.cBcBcBcBcBc..../.cBcBcccBcBc..../.cBcBBBBBcBc..../.cBcccccccBc..../..cBBBBBBBc...../...ccccccc....../................'],
    csFadedFuse: ['...........f..../..........fhf.../...........F..../..........l...../.........l....../........l......./.oooooooloooo.../.oxxxxxlxxxXo.../.oxWxxlxxWxXo.../.oxxWlxxWxxXo.../.oxxxWWWxxxXo.../.oxxWxxxWxxXo.../.oxWxxxxxWxXo.../.oXXXXXXXXXXo.../.oooooooooooo.../................', {x: '#7d8394', X: '#5d6270'}],
    bundle: ['.f....f....f..../fhf..fhf..fhf.../.F....F....F..../.c....c....c..../.c....c....c..../..c...c...c...../...c..c..c....../....c.c.c......./....oooooo....../....orrrro....../....oooooo....../....c.c.c......./...c..c..c....../..c...c...c...../.c....c....c..../................'],
    csBundle: ['...oo.oo.oo.oo../..oeRoeRoeRoeRo./..oRRoRRoRRoRRo./...cb.cb.cb.cb../...cb.cb.cb.cb../...cb.cb.cb.cb../..oooooooooooo../..orrrrrrrrrro../..oRRRRRRRRRRo../..oooooooooooo../...cb.cb.cb.cb../...cb.cb.cb.cb../..cb..cb.cb..cb./..cb..cb.cb..cb./..BB..BB.BB..BB./................'],
    matchbox: ['................/...ee.ee.ee.ee../...rR.rR.rR.rR../...c..c..c..c.../..oooooooooooo../..oGgggggggsso../..oooooooooooo../..oGwwwwwwwwso../..oGwrrrrrrwso../..oGwwwwwwwwso../..oooooooooooo../..oGgggggggsso../..oGgggggggsso../..oooooooooooo../................/................'],
    csMatchbox: ['................/................/...oooooooooo.../...oeReReReRo.../...ocbcbcbcbo.../.oooooooooooooo./.orrrrrrrrrrrRo./.owwwwwwwwwwwWo./.owwwyyyyywwwWo./.owwwwwwwwwwwWo./.orrrrrrrrrrrRo./.oBbBbBbBbBbBbo./.oooooooooooooo./................/................/................'],
    csMatchChest: ['................/..oooooooooooo../..oBBBBBBBBBBo../..obbbbbbbbbbo../..oooooooooooo../..oeReReReReRo../..ocbcbcbcbcbo../.oooooooooooooo./.obcbbbbbbbbbBo./.obcbbbyybbbbBo./.obcbbbYYbbbbBo./.obcbbbbbbbbbBo./.oBBBBBBBBBBBBo./.oo..........oo./................/................'],
    refiner: ['................/................/................/..........h...../.........hfh..../................/..oooooooooooo../.oGgggggggggggo./oGsttttttttttsgo/oGsttfttttfttsgo/.ogstttfftttsgo./..ogsssssssssgo./...ooooooooooo../................/................/................'],
    sieve: ['......s...s...../.......s.s....../................/....oooooooo..../..oocccccccboo../.ocbDsDsDsDsbBo./.obsDsyyDsDsbBo./.obDsyhyyDsDbBo./.obsDyyYDsDsbBo./.ocbDsDsDsDsbBo./..ooBbbbbbbBoo../..obbbbbbbbbbo../...oBBBBBBBBo.../....oooooooo..../................/................'],
    moonsieve: ['................/................/................/....oooooooo..../..oobbbbbbbboo../.obgdgdgdgdgdbo./obdgdgdgdgdgdgbo/obgdgdgdgdgdgdbo/obdgdgdfdgdgdgbo/.obgdgdgdgdgdbo./..oobbbbbbbboo../....oooooooo..../................/................/................/................'],
    wedge: ['................/...oooooooooo.../...oGGggggsso.../....oGgggsso..../.W..oGgggsso..W./W....oGggso....W/W....oGgsso....W/.W....oGso....W./oooooooGsooooooo/oxXxxxXDDxXxxXXo/oxxxXxDXxDXxxxXo/oxXxDxXxXxDxXxXo/oXXXXXXXXXXXXXXo/oooooooooooooooo/................/................', {x: '#7d8394', X: '#5d6270'}],
    betchalk: ['................/...www........../..w...w........./.w.....w......../.w.....w......../.w.....w......../..w...w........./...www........../........oo....../.......owwo...../........owWo..../.........owWo.../..........owWo../...........oWWo./............ooo./................'],
    tongs: ['................/......o..o....../.....oGooGo...../.....oGooGo...../......oGGo....../......ogso....../.....osddso...../......ogso....../.....oro.oro..../....oro...oro.../....oro...oro.../...oro.....oro../...oro.....oro../..oRo.......oRo./..ooo.......ooo./................'],
    moontongs: ['.....ooo......../....ouTo......../....oooo......../.....oGooGo...../.....oGooGo...../......oGGo....../......ogso....../.....osddso...../......ogso....../.....ogo.ogo..../....ogo...ogo.../....oGo...oGo.../...ogo.....ogo../...oGo.....oGo../..ooo.......ooo./................'],
    probe: ['................/............oo../...........oGo../..........oGo.../.........oGo..../........oGo...../.......oGo....../......oGo......./.....ogo......../....obbo......../...obco........./..obco........../..ooo.........../................/................/................'],
    tapper: ['................/................/.oooooooooo...../.oGGggggsso..W../.oggggsssso...W./.oooooooooo...W./.....ocbo....W../.....ocbo......./.....ocbo..W..../.....ocbo...W.../.....ocbo...W.../.....ocbo..W..../.....ocbo......./.....oooo......./................/................'],
    bigblast: ['.......r......../.r.....F.....r../..F....F....F.../...F..FfF..F..../....FFfffFF...../...FffhhhffF..../.rFFfhhhhhfFFr../rrFffhhvhhffFrr./.rFFfhhhhhfFFr../...FffhhhffF..../....FFfffFF...../...F..FfF..F..../..F....F....F.../.y.....F.....y../.......r......../................'],
    box: ['................/.....oooooo...../.....og..go...../.....og..go...../.oooooooooooooo./.obccccccccccBo./.oBBBBBBBBBBBBo./.ooooooyyoooooo./.ogbbbbyYbbbbgo./.obcbbbbbbbbbBo./.obcbbbbbbbbbBo./.ogggggggggggso./.obcbbbbbbbbbBo./.ogBBBBBBBBBBgo./.oooooooooooooo./................'],
    lonechest: ['.......u......../......ooo......./.....otuto....../.....oTtTo....../......oTo......./...oooooooooo.../..obcccccccbbo../..obbbbbbbbbBo../..ogggggyggggo../..obbbbyYbbbBo../..obcbbbbbbbBo../..obcbbbbbbbBo../..ogBBBBBBBBgo../..oooooooooooo../................/................'],
    belt: ['.oooooo.....o.../.oGggso....oGo../.oooooo....oGo../...cb......orro./oooooooooooooooo/obcbbboyhyobbbbo/obbbbboyoyobbbbo/oBBBBBoyyyoBBBBo/oooooooooooooooo/.obcbbo..obcbbo./.oBBBBo..oBBBBo./.obbbbo..obbbbo./.obbbbo..obbbbo./.oBBBBo..oBBBBo./..oooo....oooo../................'],
    csWaist: ['................/................/................/................/....oooooooo..../..oobccccccboo../.obbyyyyyyyybbo./BBobcbbbbbbbbBog/BBobcbBBBBBbbBog/..obcbBbbbBbbBo./..obcbBbybBbbBo./..oBbbBBBBBbBBo./...ooooooooooo../................/................/................'],
    csSack: ['................/..........oo.oo./..........oroRo./.........ooooooo/........orerrrRo/.......oreerrrRo/.......orrrwrrRo/.......orwrrrrRo/.......orrrrwrRo/......cboRrrrRo./.....cb..ooooo../....cb........../...cb.........../..cb............/.cb............./B...............', {e: '#e8826a'}],
    giftwrap: ['................/...oo......oo.../..oqpo....opqo../...oqpo..opqo.../....oppPPppo..../..oooopPPpoooo../.oqppppppppppPo./.oqpyppppypppPo./.oqppppppppppPo./.oqppyppppppyPo./.oqppppppppppPo./..oPPPPPPPPPPo../...oooooooooo.../................/................/................', {p: '#c25a6e', P: '#7e3044', q: '#e08a98'}],
    csGoblin: ['................/................/.....oooooo...../......oyyo....../.....oBBBBo...../....obbbbbbo..../...obbcbbbbbo.../..obbbbbbbbbbo../..obbbbbbbbcbo../..obbcbbbbbbbo../..obbbbbbbbbBo../...obbbbbbbBo.../....oooooooo..../................/................/................'],
    spool: ['................/..oooooooo....../..obccccBo....../..oooooooo....../...oerrRo......./...orRrRo......./...oerrRor....../...orRrRo.r...../...oerrRo..r..../...orRrRo..ooooo/..oooooooo.owwwo/..obccccBo.owrwo/..oooooooo.orrro/...........owrwo/...........ooooo/................', {w: '#f0d77a'}],
    csKnot: ['................/................/................/.ooooo....ooooo./owwwwWo..oWwwwwo/owwoowWooWwoowwo/owwoowwrrwwoowwo/owwwwWorroWwwwwo/.oooooowwoooooo./.....owwwwo...../....owwooWwo..../...owwo..oWwo.../...oWo....oWo.../...oo......oo.../................/................'],
    csSleeve: ['................/................/................/.ooooooooooo.o../owwoeeeeeeeeoro./owworrrrrrrrrrro/owgorrrrrrrrrRo./owworrrrrrrrRRo./owwoRRRRRRRRRoro/.ooooooooooooo.o/............W.../...........W..../......owwwwwwo../......oWWWWWo.../.......ooooo..../................', {r: '#6a7a94', R: '#46526a', e: '#8e9cb6'}],
    csStubPack: ['..B....B....B.../.oooo.oooo.oooo./.oLlo.oLlo.oLlo./.oLlo.oLlo.oLlo./oooooooooooooooo/owwwwwwwwwwwwwWo/orrrrrrrrrrrrrRo/owwwwwwwwwwwwwWo/oWWWWWWWWWWWWWWo/oooooooooooooooo/.oLlo.oLlo.oLlo./.oLlo.oLlo.oLlo./.oooo.oooo.oooo./................/................/................'],
    csBandBox: ['................/.....oooooo...../.....o....o...../.oooooooooooooo./.owwwwwwwwwwwWo./.oWWWWWWWWWWWWo./.owwwwwrrwwwwWo./.owwwwwrrwwwwWo./.owwwrrrrrrwwWo./.owwwrrrrrrwwWo./.owwwwwrrwwwwWo./.owwwwwrrwwwwWo./.oWWWWWWWWWWWWo./.oooooooooooooo./................/................'],
    csJar: ['................/....oooooooo..../....obccccBo..../....oooooooo..../...oGxxxxxxso.../..oGxxxxxxxxso../..oGxBxxxxxxso../..oGoLoxxxxxso../..oGoLoxxBxxso../..oGoLoxoLoxso../..oGoLoxoLoxso../..oGGGGGGGGGso../...oooooooooo.../................/................/................', {G: '#c8dce6', s: '#7a96a6', x: '#3e4a58'}],
    csJunk: ['................/...f......e...../..oLo....oRo.o../..oLo.....c.oGo./..oLo....c.oGgGo/..oLo...c...oGo./.ooooooooooooo../.obbbbbbbbbbbo../oooooooooooooooo/obcbbbbbbbbbbbBo/obbbbbbbbbbbbbBo/obbbbbbbbbbbbbBo/oBBBBBBBBBBBBBBo/oooooooooooooooo/................/................'],
    csShears: ['.......f......../.Gg....B.....gG./..Gg...B....gG../...Gg......gG.../....Gg....gG..../.....Gg..gG...../......GggG....../.......od......./......sGgs....../.....s....s...../..rrrr....rrrr../.r....r..r....r./.r....r..r....r./..RRRR....RRRR../................/................'],
    csLantern: ['................/......oooo....../......oGgo....../.....oG..go...../WW..oG.ff.go..../...oG.fhhf.go.../WW.oG.fhhf.go.../...oG..FF..go.../WW..oG.BB.go..../...oooooooooo.../...obcbbbbbBo.../..oooooooooooo../................/................/................/................'],
    lonelamp: ['.....oooooo...../....oddddddo..../..f..oyyyyo..f../.....oyhhyo...../.f...oyhhyo...f./.....oyyyyo...../..f.oddddddo.f../.......gs......./.......gs......./.......gs......./.......gs......./.......gs......./.......gs......./.....osssso...../....oooooooo..../................'],
    dripdish: ['......o........./.....ofo......../.....ofo......../....ofhfo......./....oFfFo......./.....oOo......../....ooooo......./....oLLlo......./....oLLlo......./...LoLLlo..ooo../...LoLLlo.oyhyo./...lLLLll.oyYYo./oooooooooooooooo/oyhyyyyyyyyyyyYo/.oYYYYYYYYYYYYo./..oooooooooooo..'],
    tumble: ['................/..W.......ooo.../.W..oooo.oxXo.../...oxxXXo.oXo.../W.oxxXXXXo....../..oxXXXXXo....../.W.oXXXXo.oooo../....oooo.oxxXXo./........oxxXXXXo/..W....oxxXXhXXo/.......oxXXXyXdo/.W.....oXXXXXddo/........oXXXddo./.........oooooo./................/................', {x: '#9aa0b0', X: '#6c7182'}],
    crate: ['................/................/.....oo...oo..../...ooxXo.oxXoo../..oxXXXooxXXXo../.oooooooooooooo./.ogccccccccccgo./.oBbbbbbbbbbbBo./.oooooooooooooo./.ogccccccccccgo./.oBbbbbbbbbbbBo./.oooooooooooooo./.ogccccccccccgo./.oBbbbbbbbbbbBo./.oooooooooooooo./................', {x: '#a8adb8', X: '#6c7182'}],
    brush: ['.............cbB/............cbB./...........cbB../..........cbB.../.........cbB..../........Ggs...../.......Ggs....../......wwW......./.....wwwW......./....wwwW......../..WWwwW........./.W...W........../W.....W........./W.....W........./.W...W........../..WWW...........'],
    shelf: ['................/................/oooooooooooooooo/B..oo..oo..oo..B/B.oyhootuooreo.B/B.oYYooTToorRo.B/oooooooooooooooo/obbbbbbbbbbbbbbo/oooooooooooooooo/B..f...oo..W.W.B/B.oLo.ogGo.....B/B.oLo.osso.W.WB./oooooooooooooooo/obbbbbbbbbbbbbbo/oooooooooooooooo/................'],
    toolset: ['................/oooooooooooooooo/oGGgsOOggOOOGOOo/ogggsOgOOgOOGgOo/oOcbOOOggOOOGgOo/oOcbOOOgsOOOGgOo/occcccccccccccco/obbbbbbbbbbbbbbo/oOcbOOOgsOOOrrOo/oOcbOOOgsOOOrrOo/oOcbOOOgsOOOrROo/oOcbOOOgsOOOrROo/oOOOOOOOOOOOOOOo/oooooooooooooooo/................/................'],
    mirror: ['.....oooo......./...ooyyyyoo...../..oyuuGGGGyo..../..oyuGGGGGyo..../..oyGssssGyo..../..oyGsGGsGyo..y./..oyGGssGGyoyyyy/..oyGGssGGyo..y./...oyyyyyyo...../.....oooo......./.....obco......./.....obco......./.....obco......./.....obco......./.....oooo......./................'],
    cart: ['................/................/................/......ooooo...../...ooyhyyyhyoo../.oooooooooooooo./.ogGgggggggggso./..osssssssssso../..osgggggggsso../...osssssssso.../...oDDooooDDo.../..oDgDo..oDgDo../...oDo....oDo.../gggggggggggggggg/.B...B...B...B../................'],
    flag: ['...y............/..bcooooooooo.../..bcoerrrrrro.../..bcorrrrrrro.../..bcorrrrrRo..../..bcorrrrrrRo.../..bcooooooooo.../..bc............/..bc............/..bc............/..bc............/..bc....oooo..../..bc...oyhyyo.../BbbcbbboyyyYobbB/BBBBBBBBBBBBBBBB/................'],
    tooth: ['..............h./.............hvh/...oooo..oooo.h./..ohhyyoohyyyo../..ohyyyyyyyyYo../..ohyyyyyyyyYo../..oyyyyyyyyyYo../..oyyyyyyyyYYo../...oyyyyyyyYo.../...oyyYooyyYo.../...oyyo..oyYo.../...oyYo..oyYo.../....oo....oo..../................/................/................']
  };
  SPR.icons = {};
  Object.keys(IC).forEach(function (k) { SPR.icons[k] = mkSprite(IC[k][0].split('/'), Object.assign({}, IP, IC[k][1])); });
  SPR.icons.nugget = SPR.nugget; SPR.icons.gem = SPR.gem;
})();

// 오른쪽 패널 단추 그림과 화면 위 표시(16×16): 달력, 설정, 남은 보물, 콤보. 32·16으로 정수배 표시
SPR.ui = {
  cal: mkSprite([
    "...kk....kk.....",
    "..okko..okko....",
    ".orrrrrrrrrrro..",
    ".oRRRRRRRRRRRo..",
    ".orrrrrrrrrrro..",
    ".owwwwwwwwwwwo..",
    ".owdwwdwwdwwdo..",
    ".owwwwwwwwwwwo..",
    ".owdwwdwwdwwdo..",
    ".owwwwwwwwwwwo..",
    ".owdwwdwwyyywo..",
    ".owwwwwwwyyywo..",
    ".owdwwdwwyyywo..",
    ".owwwwwwwwwwwo..",
    ".ossssssssssso..",
    "..ooooooooooo..."],
    { k: '#c9c3d6', o: '#1a120b', r: '#c4432b', R: '#e0604a', w: '#e9dfc8', d: '#8a8496', y: '#e0a526', s: '#b8ab92' }),
  gear: mkSprite([
    "......oooo......",
    "...oo.oggo.oo...",
    "..oggoogGgoggo..",
    "..ogGggggggggo..",
    "...oggggggggo...",
    ".oogggddddgggoo.",
    ".oGggdo..odgggo.",
    ".oggdo....odggo.",
    ".oggdo....odggo.",
    ".ogggdo..odgggo.",
    ".oogggddddgggoo.",
    "...oggggggggo...",
    "..oggggggggggo..",
    "..oggoogggoggo..",
    "...oo.oggo.oo...",
    "......oooo......"],
    { o: '#1a120b', g: '#c9c3d6', G: '#eeeaf4', d: '#6f6880' }),
  // 남은 보물(등급 없이): 흙 더미 위 반짝임. 금 알갱이·보석·금잔 어느 하나로 보이지 않게
  treasure: mkSprite([
    "....w...........",
    "....w......w....",
    "...wyw....www...",
    "wwwyhywww..w....",
    "...wyw..........",
    "....w...........",
    "....w...........",
    "................",
    ".....oooooo.....",
    "...ooddddddoo...",
    "..oddgddddcddo..",
    ".oddgGddddddddo.",
    ".oddddddcdgdddo.",
    "oddddddddgGddddo",
    "oDDDDDDDDDDDDDDo",
    ".oooooooooooooo."],
    { w: '#fff4c2', y: '#ffd25a', h: '#ffffff', o: '#1a120b', d: '#80583a', D: '#5a3d28', g: '#f2c14e', G: '#fff1b8', c: '#5fe0e8' }),
  // 콤보: 맞물린 사슬 고리 둘(보물을 잇달아 캔다는 뜻). 불꽃·초와 헷갈리지 않게
  combo: mkSprite([
    "................",
    ".........oooo...",
    "........oYYYYo..",
    ".......oYo..oYo.",
    "......oYo....Yo.",
    "......oYo...oYo.",
    "....ooooYo.oYo..",
    "...oyyyyoYoYo...",
    "..oyo..oYYYo....",
    ".oyo....oo......",
    ".oyo...oyo......",
    ".oyo..oyo.......",
    "..oyoyyo........",
    "...oyyo.........",
    "....oo..........",
    "................"],
    { o: '#1a120b', y: '#f2c14e', Y: '#b8862a' })
};


// 도 씨 평상 사발 야바위(R172): 엎어 둔 막걸리 사발과 그 아래 놓인 것. 60×38 점을 화면에서 2배로(판 그림과 같은 점 크기)
SPR.bowl = (function () {
  var W = 60, H = 38, cv = document.createElement('canvas'); cv.width = W; cv.height = H;
  var g = cv.getContext('2d'), O = '#1a1420', cx = 30;
  function row(y, hw, cols) {   // cols: [왼쪽 빛, 몸, 오른쪽 그늘]
    var l = Math.round(cx - hw), r = Math.round(cx + hw);
    g.fillStyle = cols[1]; g.fillRect(l, y, r - l, 1);
    g.fillStyle = cols[0]; g.fillRect(l, y, Math.max(2, Math.round(hw * 0.28)), 1);
    g.fillStyle = cols[2]; g.fillRect(r - Math.max(3, Math.round(hw * 0.34)), y, Math.max(3, Math.round(hw * 0.34)), 1);
    g.fillStyle = O; g.fillRect(l - 1, y, 1, 1); g.fillRect(r, y, 1, 1);
  }
  var BODY = ['#fffaf0', '#efe7d6', '#c9bfa8'], FOOT = ['#e9dfc8', '#d9ccb2', '#a89c84'], RIM = ['#d9ccb2', '#c9bfa8', '#8a7e68'];
  g.fillStyle = O; g.fillRect(cx - 10, 0, 20, 1);
  for (var y = 1; y < 5; y++) row(y, 10, FOOT);                      // 굽(위로 엎었으니 맨 위)
  g.fillStyle = O; g.fillRect(cx - 18, 5, 36, 1);
  for (y = 6; y < 34; y++) { var t = (y - 6) / 27; row(y, 18 + 11 * Math.sin(t * Math.PI / 2), BODY); }
  g.fillStyle = '#b8ab92'; g.fillRect(cx - 26, 15, 52, 1); g.fillRect(cx - 28, 17, 56, 1);   // 빙 둘린 띠
  g.fillStyle = '#d9ccb2'; g.fillRect(cx - 26, 16, 52, 1);
  for (y = 34; y < 37; y++) row(y, 29, RIM);                          // 입술(바닥에 닿는 쪽)
  g.fillStyle = O; g.fillRect(cx - 30, 37, 60, 1);
  g.fillStyle = '#fffaf0'; g.fillRect(cx - 21, 9, 2, 6); g.fillRect(cx - 23, 19, 2, 8);      // 유약 반짝
  return cv;
})();
SPR.bowlUnder = (function () {   // 사발 아래: 0 빈 자리(흙 자국), 1 동전 하나, 3 금 알갱이 셋. 40×14
  function mk(fn) { var cv = document.createElement('canvas'); cv.width = 40; cv.height = 14; fn(cv.getContext('2d')); return cv; }
  function R(g, x, y, w, h, c) { g.fillStyle = c; g.fillRect(x, y, w, h); }
  var O = '#1a1420';
  return {
    0: mk(function (g) { R(g, 12, 9, 16, 2, 'rgba(26,20,32,0.35)'); R(g, 15, 8, 4, 1, 'rgba(26,20,32,0.25)'); R(g, 23, 11, 3, 1, 'rgba(26,20,32,0.25)'); }),
    1: mk(function (g) { R(g, 14, 4, 12, 1, O); R(g, 13, 5, 1, 6, O); R(g, 26, 5, 1, 6, O); R(g, 14, 11, 12, 1, O);
      R(g, 14, 5, 12, 6, '#c9a227'); R(g, 14, 5, 12, 2, '#ffd25a'); R(g, 15, 5, 3, 1, '#fff4c2'); R(g, 14, 9, 12, 2, '#8a6a14'); R(g, 18, 7, 4, 2, '#8a6a14'); R(g, 19, 7, 2, 1, '#c9a227'); }),
    3: mk(function (g) { [[4, 6], [16, 3], [27, 7]].forEach(function (p) { var x = p[0], y = p[1];
      R(g, x + 1, y, 7, 1, O); R(g, x, y + 1, 1, 5, O); R(g, x + 8, y + 1, 1, 5, O); R(g, x + 1, y + 6, 7, 1, O);
      R(g, x + 1, y + 1, 7, 5, '#f2c14e'); R(g, x + 1, y + 1, 4, 2, '#fff1b8'); R(g, x + 5, y + 4, 3, 2, '#b8862a'); R(g, x + 6, y + 2, 1, 1, '#b8862a'); }); })
  };
})();




// 도 씨 평상 성냥 뽑기의 손(R172 뒤 손 다시 그림): 편 손바닥(비스듬히, 중지·약지·새끼 살짝 굽힘)과 성냥을 세로로 쥔 주먹. 화면에서 2배, 손목 아래는 판 밖으로 잘려요
SPR.handOpen = mkSprite(["...............................................aaaaaa........................................................",
  "..............................................abbbbbba.......................................................",
  ".............................................abcccccdba......................................................",
  "............................................abcccccccdba.....................................................",
  "...........................................abcccccccccdba....................................................",
  "...........................................abcccccccccdea................aaa.................................",
  "...........................................abcccccccccdea..............aabbbaa...............................",
  "..........................................abcccccccccccdba............abbcccbbaa.............................",
  "..........................................abccccccccccdea............abcccccccbba............................",
  "..........................................abcccbccccccdea...........abccccccccdea............................",
  "..........................................abccccccccccdea..........abccccccccccdba...........................",
  "..........................................abccccccccccdea..........abccccccccccdea...........................",
  "..........................................abccccccccccdea.........abcccccccccccdea...........................",
  ".........................................abcccccccccccdea.........abcccccccccccdea...........................",
  ".........................................abcccccccccccdea.........abcccccccccccdea...........................",
  ".........................................abcccccccccccdea........abcccccbccccccdea...........................",
  ".........................................abcccccccccccdea........abccccccccccccdea...........................",
  ".........................................abccccccccccdea........abccccccccccccdea............................",
  ".........................................abccccccccccdea........abccccccccccccdea............................",
  "........................................abcccccccccccdea........abcccccccccccdea.............................",
  "........................................abcccccccccccdea.......abccccccccccccdea.............................",
  "........................................abcccccccccccdea.......abccccccccccccdea.............................",
  "........................................abcccccccccccdea......abccccccccccccdea..............................",
  "........................................abcccccccccccdea......abccccccccccccdea..........aaaaaaa.............",
  "........................................abcccccccccccdea.....abcccccccccccccdea.........abbbbbbba............",
  ".......................................abcccccccccccdea......abccccccccccccdea.........abccccccdba...........",
  ".......................................abcccccccccccdea......abccccccccccccdea........abccccccccdba..........",
  ".......................................abcccccccccccdea.....abcccccccccccccdea.......abcccccccccdea..........",
  ".......................................abcccccccccccdea.....abccccccccccccdea........abccccccccccdba.........",
  ".......................................abcccccccccccdea....abcccccccccccccdea.......abcccccccccccdea.........",
  ".......................................abcccccccccccdea....abcccccccccccccdea......abccccccccccccdea.........",
  "......................................abccccccccccccdea....abccccccccccccdea.......abccccccccccccdea.........",
  "......................................abccccccccccccdea...abcccccccccccccdea......abcccccbccccccdea..........",
  "......................................abccccccccccccdea...abccccdccccccccdea.....abcccccccccccccdea..........",
  "......................................abccccdccdcccdea....abcccccccdccccdea.....abcccccccccccccdea...........",
  "......................................abcccccccccccdea...abcccccccccccccdea.....abcccccccccccccdea...........",
  "......................................abcccccccccccdea...abccccccccccccdea.....abcccccccccccccdea............",
  ".....................................abccccccccccccdea...abccccccccccccdea....abccccccccccccccdea............",
  ".....................................abccccccccccccdea..abcccccccccccccdea....abcccccccccccccdea.............",
  ".....................................abccccccccccccdea..abcccccccccccccdea...abcccccccccccccdea..............",
  ".....................................abccccccccccccdea..abccccccccccccdea...abccccccccccccccdea..............",
  ".....................................abccccccccccccdef.fbcccccccccccccdea...abcccccccccccccdea...............",
  ".....................................abcccccccccccdea..fbcccccccccccccdea..abccccccccccccccdea...............",
  ".....................................abcccccccccccdea..abcccccccccccccdef..abcccccccccccccdea................",
  "....................................abccccccccccccdea..abccccccccccccdea..abccccccccccccccdea................",
  "....................................abccccccccccccdea.fbcccccccccccccdea..abccccdccccccccdea.................",
  "....................................abccccccccccccdef.fbcccccccccccccdef.fbccccccccdccccdea..................",
  "....................................abccccccccccccdef.abccccccccccccdea..abcccccccccccccdea..................",
  "....................................abccccccccccccdeffbcccccccccccccdef.fbcccccccccccccdea...........aaa.....",
  ".......aaaaaaa......................abccccccccccccdeffbcccccccccccccdef.abcccccccccccccdea.........aabbbaa...",
  ".....aabbbbbbdaa...................abccccccccccccdea.fbcccccccccccccdef.abccccccccccccdea........aabbcccbba..",
  "....abbcccccccbda..................abccccccccccccdef.fbccccccccccccdef.fbcccccccccccccdea.......abbccccccdba.",
  "...abccccccccccdda.................abccccccccccccdeffbcccccccccccccdef.abcccccccccccccdea......abccccccccdea.",
  "..abccccccccccccdda................abccccccccccccdeffbcccccccccccccdeffbcccccccccccccdea......abccccccccccdba",
  ".abcccccccccccccdda................abccccccccccccdeafbccccccccccccdef.fbcccccccccccccdea.....abcccccccccccdea",
  ".abccccccccccccccdda...............abccccccccccccdeabcccccccccccccdeffbcccccccccccccdea.....abccccccccccccdea",
  "abcccccccccccccccdda...............abccccccccccccdeabcccccccccccccdeffbcccccccccccccdea....abcccccccccccccdea",
  "abcccccccccccccccdda..............abcccccccccccccdeabccccccccccccdef.fbccccccccccccdea....abcccccccbcccccdea.",
  "abccccccccccccccccdda.............abccccccccccccdeabcccccccccccccdeffbcccccccccccccdea...abccccccccccccccdea.",
  "abccccccccccccccccdda.............abccccccccccccdeabcccccccccccccdeffbcccccccccccccdef..abccccccccccccccdea..",
  "abccccccccccccccccdda.............abccccccccccccccbccccccccccccccdeabcccccccccccccdea..abccccccccccccccdea...",
  "abcccccccccccccccccdda...........abccccccccccccccccccccccccccccccdeabcccccccccccccdef.fbccccccccccccccdea....",
  ".abccccccccccccccccdda...........abcccccccccccccccccccccccccccccdeabcccccccccccccdef..abccccccccccccccdea....",
  ".abccccccccccccccccdda..........abccccccccccccccccccccccccccccccdeabcccccccccccccdef.abccccccccccccccdea.....",
  ".abcccccccccccccccccdda.........abccccccccccccccccccccccccccccccccbcccccccccccccdef..abccccdccccccccdea......",
  ".abcccccccccccccccccdda.........abccccccccccccccccccccccccccccccccccccccccccccccdef.abccccccccdccccdea.......",
  "..abccccccccccccccccdda........abccccdccccccccccccccccccccccccccccccccccccccccccdeffbcccccccccccccdea........",
  "..abcccccccccccccccccdda.......abccccccdcdcccccccccccccccccccccccccccccccccccccdea.abccccccccccccdea.........",
  "..abcccccccccccccccccdda.......abccccccccggdgggggggccccccccccccccccccccccccccccdeaabcccccccccccccdea.........",
  "..abcccccccccccccccccdda......abcccccccccgggggggdggggggccccccccccccccccccccccccdeaabccccccccccccdea..........",
  "...abcccccccccccccccccdda.....abccccccccccggggggggdgdgggggcccccccccccccccccccccdeabccccccccccccdea...........",
  "...abcccccccccccccccccdda.....abcccccccccccgggggggggggdgdggggccccccccccccccccccccbcccccccccccccdea...........",
  "...abccccccccccccccccccdda....abcccccccccccecgggggggggggggdgggggccccccccccccccccccccccccccccccdea............",
  "...abccccccccccccccccccdda...abccccccccccccccccggggggggggggggggdgggcccccccccccccccccccccccccccdea............",
  "....abccccccccccccccccccdda..abccccccccccccccccccggggggggggggggggdgggccccccccccccccccccccccccdea.............",
  "....abccccccccdccccccccccddaaabccccccccccccceccccccggggggggggggggggdgggccccccccccccccccccccccdea.............",
  "....abcccccccccccccccccccddabbccccccccccccccccccccccccgggggggggggggggdgdccccccccccccccccccccdea..............",
  "....abccccccccccdccccccccdcbcccccccccccccccceccccccccccccggggggggggggggggdccccccccccccccccccdea..............",
  ".....abccccccccccccccccdccccccccccccccccccccccccccccccccccccgggggggggggggggccccccccccccccccdea...............",
  ".....abcccccccccccccccdcccccccccccccccccccccccccccccccccccccccccgggggggggggccdccccccccccccdea................",
  ".....abdccccccccccccdccccccccccccccccccccccccedccccccccccccccccccccccggggggcccccdcccccccccdea................",
  "......abcccccccccccdcccccccccccccccccccccccccccccdcdccccccccccccccccccccccccccccccdcdccccdea.................",
  ".......abcccccccccdccccccccccccccccccccccccccecccccccdccccccccccccccccccccccccccccccccdccdea.................",
  ".......abcccccccccdccccccccccccccccccccccccccccccccccccdcccccccccccccccccccccccccccccccccdea.................",
  "........abcccccccdccccccccccccccccccccccccccceccccccccchhdhhccccccccccccccccccccccccccccdea..................",
  "........abdcccccdccccccccccccccccgggggcccccccccccccchhhhhhhdhhhcccccccccccccccccccccccccdea..................",
  ".........abcccccdccccccccccccccgggggggggcccccccccchhhhhhhhhhhdhhhcccccccccccccccccccccccdea..................",
  "..........abcccdccccccccccccccgggggggggggcccceccchhhhhhhhhhhhhhdhhhcccccccccccccccccccccdea..................",
  "..........abcccdcccccccccccccgggggggggggggcccccchhhhhhhhhhhhhhhhhdhhcccccccccccccccccccdea...................",
  "...........abccdccccccccccccgggggggggggggggccecchhhhhhhhhhhhhhhhhhhdhccccccccccccccccccdea...................",
  "...........abddccccccccccccggggggggggggggggcccchhhhhhhhhhhhhhhhhhhhhhdcccccccccccccccccdea...................",
  "............abdccccccccccccggggggggggggggggccechhhhhhhhhhhhhhhhhhhhhhhcdccccccccccccccdea....................",
  ".............adcccccccccccggggggggggggggggggccchhhhhhhhhhhhhhhhhhhhhhhcccdccccccccccccdea....................",
  ".............adcccccccccccggggggggggggggggggecchhhhhhhhhhhhhhhhhhhhhhhhccccdccccccccccdea....................",
  ".............abcccccccccccggggggggggggggggggccchhhhhhhhhhhhhhhhhhhhhhhhccccccdccccccccdea....................",
  ".............abcccccccccccggggggggggggggggggecchhhhhhhhhhhhhhhhhhhhhhhhcccccccccccccccdea....................",
  ".............abccccccccccgggggggggggggggggggccchhhhhhhhhhhhhhhhhhhhhhhhcccccccccccccccdea....................",
  ".............abccccccccccggggggggggggggggggecccchhhhhhhhhhhhhhhhhhhhhhhcccccccccccccccdea....................",
  ".............abccccccccccggggggggggggggggggccccchhhhhhhhhhhhhhhhhhhhhhhcccccccccccccccdea....................",
  ".............abcccccccccccgggggggggggggggegcccccchhhhhhhhhhhhhhhhhhhhhccccccccccccccccdea....................",
  "..............abccccccccccggggggggggggggeggccccccchhhhhhhhhhhhhhhhhhhhcccccccccccccccdea.....................",
  "..............abccccccccccggggggggggggggggccccccccchhhhhhhhhhhhhhhhhhccccccccccccccccdea.....................",
  "..............abccccccccccggggggggggggeggccccccccccchhhhhhhhhhhhhhhhcccccccccccccccccdea.....................",
  "..............abcccccccccccggggggggggggggccccccccccccchhhhhhhhhhhhcccccccccccccccccccdea.....................",
  "...............abcccccccccccgggggggggeggccccccccccccccccchhhhhhhccccccccccccccccccccdea......................",
  "...............abccccccccccccggggggegggcccccccccccccccccccccccccccccccccccccccccccccdea......................",
  "................abccccccccccccgggggggcccccccccccccccccccccccccccccccccccccccccccccccdea......................",
  "................abdccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea.......................",
  ".................abdcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea.......................",
  "..................abdccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea.......................",
  "...................abdccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea........................",
  "....................abdcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea........................",
  ".....................abddccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea.........................",
  "......................abedcccccccccccccccccccccccccccccccccccccccccccccccccccccccdea.........................",
  ".......................aabdcccccccccccccccccccccccccccccccccccccccccccccccccccccdea..........................",
  ".......................ababdccccccccccccccccccccccccccccccccccccccccccccccccccccdea..........................",
  "......................abcdabdccccccccccccccccccccccccccccccccccccccccccccccccccdea...........................",
  "......................abccdabddcccccccccccccccccccccccccccccccccccccccccccccccdea............................",
  "......................abcccdabeddccccccccccccccccccccccccccccccccccccccccccccdea.............................",
  ".....................abccccccaabeddccccccccccccccccccccccccccccccccccccccccccdea.............................",
  ".....................abccccccccaabeddcccccccccccccccccccccccccccccccccddccddddea.............................",
  ".....................abccccccccccaabeddccccccccccccccccccccccccccccccdeeddeeeea..............................",
  "....................abcccccccccccccaabedddccccccccccccccccccccccccccdeaabeaaaa...............................",
  "....................abcccccccccccccccaabeedddcccccccccccccccccccccddea..aa...................................",
  "....................abcccccccccccccccccaaabeedddddcccccccccccccdddeea........................................",
  "...................abcccccccccccccccccccccaaabeeeedddddddddddddeeeaaa........................................",
  "...................abccccccccccccccccccccccccaaaaabeeeeeeeeeeeeaaaea.........................................",
  "...................abcccccccccccccccccccccccccccccaaaaaaaaaaaaaccdea.........................................",
  "..................abcccccccccccccccccccccccccccccccccccccccccccccdea.........................................",
  "..................abccccccccccccccccccccccccccccccccccccccccccccdea..........................................",
  "..................abccccccccccccccccccccccccccccccccccccccccccccdea..........................................",
  ".................abcccccccccccccccccccccccccccccccccccccccccccccdea..........................................",
  ".................abdddddddddddddddddddddddddddddddddddddddddddddea...........................................",
  ".................abeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeea..........................................."],
  {"a":"#24140c","b":"#f8d6b2","c":"#e8b48a","d":"#d8a078","e":"#bf835e","f":"#6a3c24","g":"#f0c49c","h":"#e0a87f"});
SPR.handOpen.anchor = [54,100];   // 성냥 머리 가운데가 오는 점
SPR.handFist = mkSprite(["...................................................aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa....................",
  "...............................................aaaabbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbaa..................",
  "..............................................abbbbccccccccccccccccccccccccccccccccbbaa................",
  ".............................................abccccccccccccccccccccccccccccccccccccccbba...............",
  "............................................abccccccccccccccccccccccccccccccccccccccccdba..............",
  "...........................................abccccccccccccccccccccccccccccccccccccccccccdba.............",
  "..........................................abcccccccccccccccccccccccccccccccccccccccccccdea.............",
  ".........................................abccccccccccccccccccccccccccccccccccccbccccccccdba............",
  "........................................abccccccccccccccccccccccccccccccccccccccccccccccdea............",
  "........................................abccccccccccccccccccccccccccccccccccccccccccccccdea............",
  ".......................................abccccccccccccccccccccccccccccccccccccccccccccccccdba...........",
  "......................................abcccccccccccccccccccccccccccccccccccccccccccccccccdea...........",
  "......................................abccccccccccccccccccccccccccccccccccccccccccccccccdeaaa..........",
  ".....................................abcccccccccccccccccccccccccccccccccccccccccccccccccdeabbaa........",
  "....................................abccccccccccccccccccccccccccccccccccccccccccccccccccdeaccbba.......",
  "...................................abccccccccccccccccccccccccccccccccccccccccccccccccccdeaccccdba......",
  "...................................abccccccccccccccccccccccccccccccccccccccccccccccccccdeaccccdea......",
  "..................................abccccccccccccccccccccccccccccccccccccccccccccccccccdeaccccccdba.....",
  ".................................abccccccccccccccccccccccccccccccccccccccccccccccccdddeacccccccdea.....",
  ".................................abcccccccccccccccccccccccccccccccccccccccccdddddddeeeacccccccccdba....",
  "................................abccccccccccccccccccccccccccccccccccddddddddeeeeeeeaaaccccccccccdea....",
  "...............................abcccccccccccccccccccccccccccddddddddeeeeeeeeaaaaaaacccccccccccccdea....",
  "..............................adbccccccccccccccccccccccccccdeeeeeeeeddddddaaccccccccccccccccccccdea....",
  "..............................abccccccccccccccccccccccccccdeddddddddccccccccccccccccccccccccccccdea....",
  ".............................abccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccdea....",
  "............................abccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccdea.....",
  "............................abcccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccdea.....",
  "...........................abccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccdea......",
  "..........................abccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccddea......",
  "..........................abccccccccccccccccccccccccccdedccccffffffffffccccccccccccccccccccddeea.......",
  ".........................abccccccccccccccccccccccccccdedcccccccccccccccfffffffffccccccccccdeeaa........",
  "........................abccccccccccccccccccccccccccdedcccccccccccccccccccccccccffffffffffeaa..........",
  ".......................abcccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccdeaaaaa........",
  ".......................abccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccbbbbbaa......",
  "......................abcccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccbba.....",
  ".....................abcccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccdba....",
  ".....................abccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccdba...",
  "....................abcccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccbcccccccccdba..",
  "...................abcccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccccccccccccccdba.",
  "..................abccccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccccccccccccccdea.",
  "..................abcccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccccccdea.",
  ".................abcccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccccccccdba",
  "................abccccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccccccccdea",
  "................abcccccccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccccccccccccccccccdea",
  "................abccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccccccccccdea",
  "...............abcccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccccccccccdea",
  "...............abccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccccccccccdea.",
  "...............abccccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccccccccccdea.",
  "...............abcccccccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccccccccccdea..",
  "...............abccccccccccccccccccccccccdedccccccccccccccccccffffccccccccccccccccccccccccccccccccdea..",
  "...............abccccccccccccccccccccccccdedcccccccccccccccccccccffffffffffcccccccccccccccccccccddea...",
  "...............abcccccccccccccccccccccccdedccccccccccccccccccccccccccccccccffffffffffccccddcddddeea....",
  "................abccccccccccccccccccccccdedccccccccccccccccccccccccccccccccccccccccccfffffffffeeaa.....",
  "................abcccccccccccccccccccccdedcccccccccccccccccccccccccccccccccccccccccccccdeaabaaaa.......",
  ".................abcccccccccccccccccccdedccccccccccccccccccccccccccccccccccccccccccccccccbbea..........",
  "................aabdccccccccccccccccccdedccccccccccccccccccccccccccccccccccccccccccccccccccdba.........",
  "................ababdccccccccccccccccdedccccccccccccccccccccccccccccccccccccccccccccccccccccdba........",
  "...............abccabdccccccccccccccdedccccccccccccccccccccccccccccccccccccccccccccbcccccccccdba.......",
  "..............abccccabddcccccccccdddedcccccccccccccccccccccccccccccccccccccccccccccccccccccccdea.......",
  ".............abccccccabedddddddddeeedcccccccccccccccccccccccccccccccccccccccccccccccccccccccccdba......",
  ".............abcccccccaabeeeeeeeedddccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea......",
  "............abccccccccdadddddddddcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea......",
  "............abcccccccccdabccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea......",
  "...........abccccccccccdabccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea......",
  "...........abccccccccccdabccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea......",
  "..........abcccccccccccdabccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea......",
  "..........abccccccccccccdabcccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea......",
  ".........abcccccccccccccdabccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccdea.......",
  ".........abcccccccccccccdabcccccccccccccccccccccccccfffffffffccccccccccccccccccccccccccccccccdea.......",
  "........abcccccccccccccccdabcccccccccccccccccccccccccccccccccffffffffffccccdcccccccccccccccddea........",
  "........abcccccccccccccccdabcccccccccccccccccccccccccccccccccccccccccccfffffffffddddcccccddeea.........",
  ".......abcccccccccccccccccdabccccccccccccccccccccccccccccccccccccccccccccdeabcccffffdddddeeaa..........",
  ".......abcccccccccccccccccdabccccccccccccccccccccccccccccccccccccccccccccccbccdeaaaabeeeeaa............",
  "......abcccccccccccccccccccdabcccccccccccccccccccccccccccccccccccccccccccccccccdbaa.aaaaa..............",
  "......abcccccccccccccccccccdabdccccccccccccccccccccccccccccccccccccccccccbcccccccbba...................",
  ".....abcccccccccccccccccccccdabdcccccccccccccccccccccccccccccccccccccccccccccccccdea...................",
  ".....abccccccccccccccccccccccdabccccccccccccccccccccccccccccccccccccccccccccccccccdba..................",
  "....abccccccccccccccccccccccccdabcccccccccccccccccccccccccccccccccccccccccccccccccdea..................",
  "....abccccccccccccccccccccccccdabdcccccccccccccccccccccccccccccccccccccccccccccccccdba.................",
  "...abccccccccccccccccccccccccccdabddcccccccccccccccccccccccccccccccccccccccccccccccdea.................",
  "...abcccccccccccccccccccccccccccdabedccccccccccccccccccccccccccccccccccccccccccccccdea.................",
  "..abccccccccccccccccccccccccccccccaabddccccccccccccccccccccccccccccccccccccccccccccdea.................",
  "..abcccccccccccccccccccccccccccccccdabeddccccccccccccccccccccccccccccccccccccccccccdea.................",
  ".abccccccccccccccccccccccccccccccccccaabeddddddcccccccccccccccccccccccccccccccccccdea..................",
  ".abccccccccccccccccccccccccccccccccccccaabeeeeeddddddddcccccccccccccccccccccccccccdea..................",
  "abcccccccccccccccccccccccccccccccccccccccaaaaaabeeeeeeeddddddddccccccccccccccccccdea...................",
  "abcccccccccccccccccccccccccccccccccccccccccccccaaaaaaaabeeeeeeeddddddddccccccccddea....................",
  "bcccccccccccccccccccccccccccccccccccccccccccccccccccdeaaaaaaaaabeeeeeeeddddddddeea.....................",
  "bccccccccccccccccccccccccccccccccccccccccccccccccccdea.........aaaaaaaabeeeeeeeaa......................",
  "bccccccccccccccccccccccccccccccccccccccccccccccccccdea.................aaaaaaaa........................",
  "bcccccccccccccccccccccccccccccccccccccccccccccccccdea..................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccccccccdea..................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccccccccdea..................................................",
  "bccccccccccccccccccccccccccccccccccccccccccccccccdea...................................................",
  "bccccccccccccccccccccccccccccccccccccccccccccccccdea...................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccccccdea....................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccccccdea....................................................",
  "bccccccccccccccccccccccccccccccccccccccccccccccdea.....................................................",
  "bccccccccccccccccccccccccccccccccccccccccccccccdea.....................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccccdea......................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccccdea......................................................",
  "bccccccccccccccccccccccccccccccccccccccccccccdea.......................................................",
  "bccccccccccccccccccccccccccccccccccccccccccccdea.......................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccdea........................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccdea........................................................",
  "bcccccccccccccccccccccccccccccccccccccccccccdea........................................................",
  "bccccccccccccccccccccccccccccccccccccccccccdea.........................................................",
  "bccccccccccccccccccccccccccccccccccccccccccdea.........................................................",
  "bcccccccccccccccccccccccccccccccccccccccccdea..........................................................",
  "bcccccccccccccccccccccccccccccccccccccccccdea..........................................................",
  "bccccccccccccccccccccccccccccccccccccccccdea...........................................................",
  "bccccccccccccccccccccccccccccccccccccccccdea...........................................................",
  "bcccccccccccccccccccccccccccccccccccccccdea............................................................",
  "bcccccccccccccccccccccccccccccccccccccccdea............................................................",
  "bccccccccccccccccccccccccccccccccccccccdea.............................................................",
  "bdddddddddddddddddddddddddddddddddddddddea.............................................................",
  "beeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeea.............................................................."],
  {"a":"#24140c","b":"#f8d6b2","c":"#e8b48a","d":"#d8a078","e":"#bf835e","f":"#6a3c24"});
SPR.handFist.anchor = [69,8];   // 성냥 다발 위쪽 가운데(검지 윗선)가 오는 점

export { SPR, mkSprite, sprUrl, iconHtml };

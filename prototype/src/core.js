// 순수 로직. DOM을 쓰지 않는다. 화면(ui.js), 봇(bot/), 테스트(tests/)가 같은 모듈을 import 한다.
// 규칙 기준: 00d_round2_decisions.md(R1~R23), 11_fun_redesign.md 3장. 문구: 02_narrative.md 2차본 6~7장.
// 경제 수치(납부액, 보물 값, 도구 가격, 주문 보상)는 전부 임시값이다. 경제 담당이 CONFIG만 바꾸면 되게 모았다.
var CONFIG = {
  W: 15, H: 11,
  START: { x: 7, y: 5 },
  days: 15,
  payments: [
    { day: 3, name: '계약금', amount: 300 },     // 05 v0.3 3장. 등급 1. 등급 배수는 CONFIG.gradeMul
    { day: 8, name: '중도금', amount: 2400 },     // 덤·선물 반영 뒤 재측정(05 3.2)
    { day: 15, name: '잔금', amount: 11000 }      // 덤·선물 반영 뒤 재측정(05 3.2)
  ],
  // 촛불(R2)
  candleMax: 80, hitCost: 1, awakeHitCost: 2, travelBase: 2, probeCost: 2, probesPerDay: 2, igniteCost: 4,   // R27 점화 촛불 4
  lowLight: 15, lowLightRadius: 2.5,         // R19: 촛불 15 이하만 반경 2.5, 이미 본 숫자는 흐리게
  embers: 5,                                 // R4 불씨 다섯 번
  hpMax: 3, mineDmg: 1, blasterMissCandle: 4, collapseLoss: 0.5,   // R5 쓰러지면 주머니 절반
  // 콤보(R8)
  streakLadder: [1, 1.5, 2, 2.5, 3, 3.5, 4, 4.5, 5, 5.5, 6], streakCapIdx: 4, streakCapPlusHat: 2, streakCapPlusLastCard: 4,   // v2.1 사다리(한 단계 +0.5). v2.2는 프리셋에서 한 단계 +0.25(R132). 상한에 더하는 단계: 늙은 광부 모자, 마지막 패(체력 1). 막장 왕관은 둘을 함께 가져 체력 1이면 ×6
  // 판
  numberCap: 5, startChainMin: 12, genRetries: 60,
  density: [ // 깊이 1~9: 지뢰 m, 보물 t, 보물 등급 가중치(금 알갱이/청록 보석/금잔), 자갈 출현율 res, 자갈 값 rv
    { m: 13, t: 8,  tiers: [90, 10, 0],  res: 0.25, rv: 1 },
    { m: 14, t: 8,  tiers: [80, 20, 0],  res: 0.25, rv: 1 },
    { m: 15, t: 9,  tiers: [70, 28, 2],  res: 0.25, rv: 1 },
    { m: 16, t: 9,  tiers: [55, 38, 7],  res: 0.25, rv: 1 },
    { m: 17, t: 10, tiers: [45, 43, 12], res: 0.25, rv: 1 },
    { m: 18, t: 10, tiers: [35, 47, 18], res: 0.25, rv: 1 },
    { m: 19, t: 11, tiers: [28, 50, 22], res: 0.25, rv: 1 },
    { m: 20, t: 11, tiers: [22, 50, 28], res: 0.25, rv: 1 },
    { m: 21, t: 12, tiers: [18, 50, 32], res: 0.25, rv: 1 }
  ],
  treasureNearMine: 0.5,
  treasureValue: { 1: 20, 2: 50, 3: 120 },    // 금 알갱이 / 청록 보석 / 금잔(시세 ×1 기준). 05 2.2
  scorchMul: 0.5,
  // 납부일 큰 덩이(R7). depth = 묻히는 층
  chunks: { 3: { depth: 3, w: 2, h: 2, value: 60 }, 8: { depth: 5, w: 2, h: 2, value: 160 }, 15: { depth: 5, w: 3, h: 2, value: 260 } },   // R31 Day 15 덩이 지하 5층   // 값에 시세가 붙는다(실제 60 / 240 / 780)
  mutationCount: { 8: 1, 15: 2 },
  roomsPerDay: { one: 0.5 },                 // 하루 1번(50%) 또는 2번(50%)
  shop: { tools: 3, cons: 2, reroll: 20, sellBack: 0.5, passiveSlots: 5, consSlots: 3, stack: 3,   // 값은 판 내내 고정(시세가 붙지 않는다)
          merchantDiscount: 0, merchantService: { price: 50, candle: 10 },
          rarityWeight: { '일반': 50, '고급': 35, '희귀': 15 } },
  spring: { hp: 1, candle: 15 },
  // 도장 수(0·1·2)에 따라 바뀌는 것. startDepth: 하루를 시작하는 층(통행 촛불 없음), rowShift: 층 표를 몇 층 깊게 쓰는가, valueMul: 보물 값 배수
  stages: [{ startDepth: 1, rowShift: 0, valueMul: 1 }, { startDepth: 1, rowShift: 0, valueMul: 1.5 }, { startDepth: 1, rowShift: 0, valueMul: 3 }],   // 시세(05 2.3)
  rulePool: ['plain', 'border', 'pair', 'lonely'],   // 갈림길에 나오는 광맥. 등급 1 = 01 14.2의 4종. null이면 프로토타입 기본(지하 2층까지 5종, 3층부터 7종)
  gradeMul: [1, 1.2, 1.9, 2, 2.2, 2.4, 2.6],  // 광산 등급 1~7 납부액 배수(05 3.3). 프로토타입은 등급 1만 쓴다
  twinBoth: false,                           // 쌍둥이 지뢰 변덕 날 보물도 둘씩 붙는다(05 확인 필요)
  fizzle: 'melt',                            // 불발한 칸이 보물일 때: keep 그대로 남음 / scorch 그을림(반값, 콤보 안 오름) / melt 녹아서 없어짐
  usefulMin: 2, usefulTries: 25,
  usefulRules: ['pair', 'tally', 'minepair', 'diag', 'trio', 'band'],   // R35: 광맥 규칙으로 보물로 확정되는 칸 usefulMin개 이상. 대각선·무리·금 띠는 규칙으로 보물을 확정하는 광맥
  usefulMinBy: { band: 1 },   // 광맥마다 다른 하한. 금 띠는 보물이 흩어져 '주변은 전부 보물'이 첫 보물 뒤에야 쓰여 1칸(2칸이면 넷에 하나가 25번 안에 못 맞춤)
  usefulMineRules: ['lonely', 'rows', 'border', 'cols'], usefulMineMin: 3,   // R35: 이 셋은 지뢰로 확정되는 칸 3개 이상             // R30 쓸모 검사: 규칙으로 보물로 확정되는 칸 하한, 이 횟수 안에 못 맞추면 생략
  sheetCap: 6,                               // 현장 검수표: 층마다 받는 촛불 상한
  matchCandle: 10,
  refinerMin: 3,                             // 사금 접시: 불 한 번에 이만큼 터져야 금 알갱이
  // ---- 2차 검수 뒤 새 장치(R42, R43, R50, 02 6.2). 수치는 경제 담당이 이어서 잰다 ----
  forkBonus: { pool: ['value', 'candle', 'streak', 'more'], valueMul: 1.2, candle: 4, streak: 1, moreMines: 3, moreTreasures: 2 },   // 05 4.9: 값 ×1.3→1.2, 촛불 +6→+4   // 갈림길 덤(R42). 샘·상인 방도 덤으로 붙는다
  gift: { n: 3, rarity: '일반', tutorial: ['betchalk', 'ledger', 'fuse'] },   // 판 시작 중개소 선물(R43): 일반 도구 셋 중 하나 무료
  tutorialShopDay1: ['gloves', 'sheet', 'moonsieve', 'powder', 'match'],        // R50 첫 판 Day 1 상점(05 5.1 확정): 선물 3종과 겹치지 않는 콤보·분필·와르르 1종씩, 180 이하
  voidCompare: { 1: 1000, 2: 4500, 3: 15600 },  // 계약 해지 화면 비교 한 줄: 그 납부를 낸 판의 그 구간 수입 평균(05 3.4, 세 정책 600판에서 낸 판만)
  firstFloorRule: true,                      // 01 8.2: Day 2부터 지하 1층 광맥도 뽑아 게시판에 알림(false면 지하 1층은 늘 맨땅. 05 측정 당시 조건)
  // ---- 재미 보고서 1주차(결정 기록 62~65번) ----
  stairShown: true,                          // 계단을 처음부터 보여 줘요. 밑줄, 빛 번짐, 묻힌 계단 변덕을 쓰지 않아요(false면 v2.1 방식)
  countsShown: true,                         // 층에 남은 보물·지뢰 수를 화면에 정확히 보여 줘요
  // 재미 보고서 2~4주차: 시스템 스위치. 여기 적힌 값은 v2.1이고, 파일 끝의 v22 프리셋이 덮어써요(applyPreset)
  features: { gang: true, orders: true, mutations: true, awake: true, forkBonus: true, rooms: true, embers: true, lowLight: true,
              sellBack: true, probeBase: true, gravel: 'cell', startGift: true, stampReward: false, chord: false, chunkShown: false,
              relicBox: false, toolSell: false, fusion: false, loan: false, fadedChalk: false, keepsake: false, consumables: false, toolStages: false, backRoom: false },
  // 도구 경험(reviews/14 15장): 판 위 옛 연장함, 팔기, 합친 도구, 심 씨 돈 급전. v22 프리셋에서 켜요
  relic: { chance: 0.25, fuseNight: 'stamp', fuseFrom: 'box', fuseMax: 0, bigStreak: true, minDepth: 2, minDay: 2, pityDay: 7, n: 2, rarity: { '일반': 30, '고급': 45, '희귀': 25 }, junk: 40,
           sellSite: 0.25, sellShop: 0.5, sellBonus: 0.5, beltSlots: 2, loanMul: 1.5 },
  // 도구 풀 단계(R157): 처음엔 0단계 묶음만 나오고, 지금까지 찍어 본 가장 많은 도장 수만큼 단계가 열려요(도장 1개 → 1단계 … 마지막 도장 → 5단계).
  // 쉬운 것(수만 바꾸는 중심 도구) → 조건이 붙는 것 → 개수를 세거나 판 규칙을 비트는 것. 짝(만드는 도구와 쓰는 도구)은 같은 단계나 쓰는 쪽을 뒤에
  toolStages: [
    ['gloves', 'crown', 'firstdig', 'amulet', 'nuggetbag', 'horseshoe', 'borderline', 'sieve', 'ledger', 'deeppick', 'deeppocket', 'interest', 'giftwrap', 'countlamp', 'herbbag', 'sheet', 'dripdish', 'belt'],
    ['flint', 'resthand', 'matchtin', 'quickhand', 'refiner', 'wedge', 'sparkbook', 'tireless', 'pick7', 'stubjar', 'regular', 'chalkcount', 'perfectlog', 'hotpick', 'wage'],
    ['lonelamp', 'paireye', 'plumbline', 'triosack', 'lonechest', 'bignum', 'dusk', 'crackedhelm', 'tornsleeve', 'firstknot', 'windguard', 'stairchart', 'fanshovel', 'blastbook', 'safesign', 'deepmap', 'combobank', 'sparkfan'],
    ['charmthread', 'surveybook', 'gravelbox', 'moonsieve', 'bigtumble', 'fusebundle', 'firegloves', 'counterfire', 'sootmap', 'chunkchisel', 'jewelglass', 'tallyrule', 'bandcharm', 'piggy', 'shelf'],
    ['wickshears', 'busyhand', 'kwakbox', 'stubpack', 'bandbox', 'junkbox', 'fadedfuse', 'minepairbook', 'crosspick', 'colsledger', 'gobletstand', 'veincollector', 'apron', 'whetstone', 'fadebrush', 'nervemark', 'dosign'],
    ['shortwick', 'emptycharm', 'fullset', 'mimic', 'haggle', 'lastcard', 'scale', 'dowse', 'atlas', 'matchbundle', 'bundle', 'goblinbag', 'matchchest', 'waistpouch', 'minecart', 'kwakmark', 'goldtooth']
  ],
  // 도 씨 평상의 노름판(R167, R168, R170, R171, reviews/29): 밤 상점에서 하룻밤 한 판. 판돈은 금고에서, 받는 돈은 판돈 × 배수(소수는 버림)
  backRoom: { stakes: [100, 200, 400], games: ['env', 'match', 'bj'], env: [0, 1, 3], match: { n: 5, ladder: [1.2, 1.6, 2.4, 5] },
              bj: { top: 10, start: 2, bust: 21, pay: { 21: 3, 20: 1.8, 19: 1.3, 18: 1, 17: 0.7 }, low: 0.4 } },
  chainGravel: { min: 8, per: 1 },
  fadedChalk: { o: [0, 0, 1], x: [0, 1, 2] },
  keepsake: { share: 0.25 },
  // 소모품(reviews/24): 몽당초 촛불, 붕대 체력. 옛 연장함은 boxChance로 고를 거리 하나를 소모품 묶음으로 바꿔요(w: 가중치)
  consumables: { stub: 3, bandage: 1, boxChance: 0.35, box: [{ id: 'bandage', n: 2, w: 45 }, { id: 'stub', n: 2, w: 45 }, { id: 'mapscrap', n: 1, w: 10 }] },
  endless: { every: 3, mul: 1.5, round: 100, minesPerStamp: 1, minesMax: 8 },   // 끝없는 갱: 마지막 도장 뒤 3일마다, 직전 도장의 1.5배. 끝없는 도장마다 층 지뢰 +1(최대 8)
  genVersion: '2.2.2',                           // 시드 판본: 같은 시드라도 판본이 다르면 광산이 다를 수 있어요                  // 옛 연장함 가운데 이만큼은 도구 둘 대신 유물 하나   // 바랜 분필 자국: 층마다 제비에서 하나씩 뽑아요(O는 0·0·1, X는 0·1·2). 늘 맞아요
  ruleTune: {},
  firstRunDiscount: 1,                       // 첫 판(안내 판) 납부액 배수. 1이면 할인 없음. 의뢰인 결정 대기(처음 하는 사람 보정)                              // 광맥별 보물·지뢰 수 더하기 { pair: { t: -2, m: 0 } }. 광맥끼리 수입을 맞추는 손잡이(v22)           // gravel 'chain': 층 도착 때가 아닌 와르르로 min칸 이상 열리면 칸마다 per(시세 붙음)
  stampReward: { n: 3, cash: [60, 150, 300, 500], rarity: [[60, 35, 5], [45, 40, 15], [30, 45, 25], [20, 45, 35]] },   // 도장 선물: 도장 k개째 [일반, 고급, 희귀] 가중치, 대신 받는 금고 돈
  toolSet: '21',                             // 상점·선물에 나오는 도구 묶음('21' 12종 / '22' 12종)
  gradeRules: {},   // 등급별로 더 나오는 광맥. R132부터 광맥은 등급과 상관없이 모두 나와 비워 둠
  gradePenalty: {   // 등급이 오를수록 하나씩 붙는 불리함(R132, R151, 쌓임). v22만
    2: { candle: -10 },
    3: { candle: -10, capMinus: 4 },
    4: { candle: -10, capMinus: 4, mines: 2 },
    5: { candle: -10, capMinus: 4, mines: 2, stair: 2 },
    6: { candle: -10, capMinus: 4, mines: 2, stair: 2, shopMinus: 1 },
    7: { candle: -10, capMinus: 4, mines: 2, stair: 2, shopMinus: 1, collapseAll: 1 },
    8: { candle: -10, capMinus: 4, mines: 2, stair: 2, shopMinus: 1, collapseAll: 1, noGift: 1 },
    9: { candle: -10, capMinus: 4, mines: 2, stair: 2, shopMinus: 1, collapseAll: 1, noGift: 1, hp: -1 } },
  gradePenOrder: ['candle', 'capMinus', 'mines', 'stair', 'shopMinus', 'collapseAll', 'noGift', 'hp'],
  gradeNames: ['달못 1호 갱', '달못 4호 갱', '달못 9호 갱'],
  nuggetBag: 3, dripPer: 4, dripMax: 120,     // 금 알갱이 주머니, 촛농 받이(reviews/23)
  // 깊이·하루·금고·칸 도구(reviews/23 3.7~3.8): 깊은 주머니, 광차, 곽 씨 표식, 금 이빨, 이자 장부, 저금 단지, 흥정 수첩, 진열대, 선물 보자기, 빈 칸 부적, 한 벌 연장
  deepPocket: 10, cartRate: 0.85, kwakMarkBack: 0.5, goldTooth: { add: 10, loss: 0.1 }, interest: { per: 10, max: 100 }, piggyGrow: 40,
  haggle: { start: 20, up: 20 }, shelfPlus: 1, giftWrapMul: 2, emptyCharm: 0.15, fullSet: 0.04,
  lensMinMult: 1.5,                          // 감정 렌즈가 켜지는 콤보 배율                           // 성냥 묶음: 불씨일 때 켜면 촛불 +10
  fx: { breakStop: 60, treasureStop: 110, boxStop: 120, mineStop: 140, ringMs: 35, ringMinMs: 12, chainMaxMs: 600, openAnimMs: 120, startChainMs: 600 }
};

// 캐릭터(시험). 캐릭터는 X 칸이나 O 칸을 누를 때 하는 일 하나만 바꿔요. 좋고 나쁜 점은 그 행동 안에 담고, 따로 붙는 약점·장점·능력치는 없어요(R135)
var CHARACTERS = [   // 판 준비 화면의 순서 그대로예요
  { id: 'miner', name: '광부', line: '달못 탄광이 문 닫던 날까지 막장에 있었습니다', color: '#c4432b',
    x: { name: '발파', desc: 'X 칸을 누르면 촛불 4를 써서 터뜨립니다. 지뢰면 주변이 열리고, 보물이면 녹아 없어집니다' },
    o: { name: '캐기', desc: 'O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다' },
    weak: '' },
  { id: 'surveyor', name: '측량사', line: '구 실장은 이 사람이 그린 도면만 믿습니다', color: '#3e8a8a', surveyPerDay: 2,
    x: { name: '발파', desc: 'X 칸을 누르면 촛불 4를 써서 터뜨립니다' },
    o: { name: '청진', desc: 'O 칸을 누르면 캐기 전에 촛불 2를 써서 먼저 두드려 봅니다. 지뢰면 터뜨리지 않고 X로 바꿔 두고, 지뢰가 아니면 그대로 캡니다. 하루 2번까지 쓸 수 있습니다' },
    weak: '' },
  { id: 'foreman', name: '갱 반장', line: '옛 일꾼들이 아직도 반장님이라고 부릅니다', color: '#3d6fb8', oSkill: 'crew', crewWage: 10,
    x: { name: '발파', desc: 'X 칸을 누르면 촛불 4를 써서 터뜨립니다' },
    o: { name: '맡기기', desc: 'O 칸은 일꾼에게 맡기고, 촛불 대신 오늘 주머니에서 일당 10을 냅니다. 캔 값이 오르면 일당도 오릅니다. 주머니가 모자라면 촛불을 써서 직접 캡니다. 지뢰면 평소처럼 다칩니다' },
    weak: '' },
  { id: 'veiner', name: '광맥꾼', line: '한번 잡은 광맥은 끝까지 따라가는 사람입니다', color: '#b84f7a', oSkill: 'vein', veinMineExtra: 1,
    x: { name: '발파', desc: 'X 칸을 누르면 촛불 4를 써서 터뜨립니다' },
    o: { name: '이어 캐기', desc: 'O 칸을 누르면 그 칸과 이어 붙은 O 칸을 차례로 모두 캡니다. 촛불은 첫 칸에만 1이 듭니다. 지뢰를 만나면 거기서 멈추고, 그 지뢰에는 체력이 1 더 줄어듭니다' },
    weak: '' },
  { id: 'gambler', name: '노름꾼', line: '숫자가 맞다 싶으면 크게 겁니다. 심 씨 가게에 외상이 있습니다', color: '#8e4fa8', innate: ['betchalk'],
    x: { name: '발파', desc: 'X 칸을 누르면 촛불 4를 써서 터뜨립니다' },
    o: { name: '걸기', desc: 'O 칸을 캐서 보물이면 콤보가 한 번에 2개 단계 오릅니다. 지뢰면 체력이 1 더 줄어듭니다' },
    weak: '' },
  { id: 'defuser', name: '해체공', line: '곽 씨 밑에서 가스 빼는 일을 배웠습니다. 손가락이 아홉 개입니다', color: '#4f8a4a', innate: ['tongs'], igniteDelta: 1,
    x: { name: '해체', desc: 'X 칸을 누르면 촛불 5를 써서 조심스럽게 해체합니다. 지뢰면 터뜨리고, 지뢰가 아니면 녹이지 않고 꺼냅니다. 꺼낸 보물은 그을려 값이 절반이고, 쓴 촛불은 돌아오지 않습니다' },
    o: { name: '캐기', desc: 'O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다' },
    weak: '' },
  { id: 'jeweler', name: '세공사', line: '시내 금은방에서 원석을 다듬었습니다', color: '#c9a227', oSkill: 'gentle', oExtra: 2, oBonus: 0.5,
    x: { name: '발파', desc: 'X 칸을 누르면 촛불 4를 써서 터뜨립니다' },
    o: { name: '살살 캐기', desc: 'O 칸은 살살 캐서 촛불이 2 더 듭니다. 보물이면 값이 50% 높습니다. 지뢰면 평소처럼 다칩니다' },
    weak: '' },
  { id: 'powderman', name: '화약 장수', line: '곽 씨는 이 사람과 한 갱에 들어가지 않습니다', color: '#6a7080', xSkill: 'powder', xCost: 3, powderValue: 10,
    x: { name: '화약 캐기', desc: 'X 칸을 누르면 촛불 3을 써서 터뜨리지 않고 캐냅니다. 지뢰면 화약으로 팔아 10을 받고, 보물을 캔 것처럼 콤보도 오릅니다. 주변 칸은 열리지 않습니다. 지뢰가 아니면 화약을 잘못 다뤄 체력이 1 줄고, 그 칸에 보물이 있었으면 녹습니다' },
    o: { name: '캐기', desc: 'O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다' },
    weak: '' },
  { id: 'carpenter', name: '목수', line: '달못 갱도 버팀목의 절반은 이 사람이 깎았습니다', color: '#9a6532', xSkill: 'prop', xCost: 1,
    x: { name: '버팀목', desc: 'X 칸을 누르면 촛불 1로 그 칸을 흙으로 메우고 기둥을 세웁니다. 그 칸에 무엇이 있었는지는 끝내 알 수 없습니다. 기둥 칸은 열린 칸처럼 지나다닐 수 있습니다' },
    o: { name: '캐기', desc: 'O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다' },
    weak: '' },
  { id: 'blaster', name: '폭파공', line: '귀가 조금 어둡습니다', color: '#e0782b', innate: ['fuse'],
    x: { name: '큰 발파', desc: 'X 칸을 누르면 촛불 4로 두 걸음 안에 있는 X 칸까지 한꺼번에 터뜨립니다. 함께 터진 X 가운데 지뢰가 아닌 칸이 있으면 그 칸마다 촛불이 4 더 듭니다' },
    o: { name: '캐기', desc: 'O는 생각을 적어 둔 표시일 뿐입니다. 누르면 평소처럼 캡니다' },
    weak: '' }
];

// 광맥 규칙(R9, 02 6.5 표지판 문구 그대로, R21 가로줄 광맥)
var RULES = {   // 02 6.5(해요체)
  plain:    { name: '맨땅', sign: '규칙이 없습니다. 숫자만 보면 됩니다', help: '보물과 지뢰가 아무 데나 묻혀 있습니다', icon: 'rPlain' },
  pair:     { name: '짝 광맥', sign: '보물 바로 옆에 보물이 하나 더 있습니다', help: '위·아래·왼쪽·오른쪽 중 한 칸입니다. 대각선은 아닙니다', icon: 'rPair' },
  lonely:   { name: '외톨이 광맥', sign: '보물 주변 8칸에는 다른 보물이 없습니다', help: '보물을 캤다면 그 주변에 묻힌 것은 전부 지뢰입니다', icon: 'rLonely' },
  rows:     { name: '가로줄 광맥', sign: '보물은 가로 세 줄에만 있습니다', help: '세 줄은 서로 붙어 있지 않습니다. 그 밖의 줄에 묻힌 것은 전부 지뢰입니다', icon: 'rRows' },
  tally:    { name: '눈금 광맥', sign: '왼쪽 벽 눈금이 그 줄에 남은 보물 수입니다', help: '눈금이 0인 줄에 묻힌 것은 전부 지뢰입니다', icon: 'rTally' },
  minepair: { name: '지뢰 짝 광맥', sign: '지뢰가 둘씩 붙어 있습니다. 보물 값은 한 등급 높습니다', help: '위·아래·왼쪽·오른쪽으로 붙습니다. 대각선은 아닙니다. 혼자 떨어져 묻힌 것은 보물입니다', icon: 'rMinePair' },
  border:   { name: '테두리 광맥', sign: '보물은 바깥 두 줄에만 있습니다', help: '안쪽에 묻힌 것은 전부 지뢰입니다', icon: 'rBorder' },
  // 새 광맥 넷(01 9.2, 02 6.5)
  cols:     { name: '세로줄 광맥', sign: '보물은 세로 세 줄에만 있습니다', help: '세 줄은 서로 붙어 있지 않습니다. 그 밖의 줄에 묻힌 것은 전부 지뢰입니다', icon: 'rCols' },
  diag:     { name: '대각선 광맥', sign: '보물 바로 대각선 칸에 보물이 하나 더 있습니다', help: '대각선 네 칸 중 한 칸입니다. 위·아래·왼쪽·오른쪽에는 보물이 없습니다', icon: 'rDiag' },
  trio:     { name: '무리 광맥', sign: '보물은 셋씩 모여 있습니다', help: '위·아래·왼쪽·오른쪽으로 이어진 셋입니다. 무리끼리는 닿지 않습니다', icon: 'rTrio' },
  band:     { name: '금 띠 광맥', sign: '보물 주변에는 지뢰가 없습니다', help: '보물을 캤다면 그 주변에 묻힌 것은 전부 보물입니다', icon: 'rBand' }
};
var RULE_IDS = ['plain', 'pair', 'lonely', 'rows', 'tally', 'minepair', 'border', 'cols', 'diag', 'trio', 'band'];   // 순서가 층 시드 열쇠(광맥 번호)라 새 광맥은 뒤에 붙여요
var CHUNK_RULES = ['plain', 'lonely', 'border'];   // 덩이 층은 덩이와 헷갈리지 않는 규칙만

// 갱 상태 13종(01 11.2, 02 6.3 게시판 문구). 1~12번 평소, 13번 쌍둥이 지뢰는 한 판 한 번 오는 '좋은 날'(납부일 제외)
var GANG = [   // 02 6.3(R59 "~ 날" 이름)
  { id: 'smell', name: '냄새가 진한 날', desc: '모든 층에 지뢰가 2개, 보물이 2개 더 묻혀 있습니다' },
  { id: 'quiet', name: '조용한 날', desc: '모든 층에 지뢰가 2개, 보물이 1개 덜 묻혀 있습니다' },
  { id: 'shallow', name: '바람이 잘 드는 날', desc: '촛불 80이 아니라 90으로 시작합니다' },
  { id: 'rough', name: '공기가 탁한 날', desc: '촛불 70으로 시작합니다. 대신 자갈과 큰 덩이를 뺀 보물 값이 20% 오릅니다' },
  { id: 'deep', name: '사다리가 튼튼한 날', desc: '계단을 내려갈 때 촛불이 평소보다 1 덜 듭니다' },
  { id: 'dry', name: '마른 갱', desc: '발파에 촛불이 4가 아니라 3만 듭니다' },
  { id: 'moon', name: '손이 잘 풀린 날', desc: '콤보가 1단계에서 시작합니다. 끊기면 0단계로 돌아갑니다' },
  { id: 'ember', name: '불씨가 오래가는 날', desc: '촛불이 꺼진 뒤 불씨가 두 번 더, 일곱 번입니다' },
  { id: 'gravel', name: '자갈이 굵은 날', desc: '자갈 값이 두 배입니다' },
  { id: 'thin', name: '벽이 얇은 날', desc: '두드려 보기를 2번 더, 모두 4번 쓸 수 있습니다. 촛불은 그대로 2씩 듭니다' },
  { id: 'idle', name: '곽 씨가 한가한 날', desc: '쓰러져도 주머니의 4분의 1만 잃습니다' },
  { id: 'toss', name: '밤새 바닥이 꺼진 날', desc: '지하 2층에서 시작합니다. 내려가는 촛불은 안 듭니다' },
  { id: 'twin', name: '쌍둥이 지뢰', desc: '모든 층에서 지뢰가 위아래나 옆으로 둘씩 붙어 있습니다. 하나를 찾으면 짝이 바로 옆입니다', good: true }
];

// 주문 16종(01 11.3 조건, 02 6.4 문구). 보상 수치는 시세 ×1 기준(05 8.9). 하루 두 장은 서로 다른 묶음(group)에서 뽑는다
var ORDERS = [
  { id: 'blast4',   group: '발파', text: '발파로 지뢰 4개를 터뜨려 주십시오', goal: 4, reward: { cons: 'powder', n: 2 } },
  { id: 'chain3',   group: '발파', text: '발파 한 번에 지뢰 3개 이상을 터뜨려 주십시오', goal: 1, reward: { pocket: 60 } },
  { id: 'clean3',   group: '발파', text: '지뢰를 터뜨리는 발파를 3번, 보물을 그을리지 않고 해 주십시오', goal: 3, reward: { cons: 'powder', n: 2 } },
  { id: 'streak3',  group: '콤보',   text: '콤보 ×3을 한 번 찍어 주십시오', goal: 1, reward: { candle: 8 } },
  { id: 'deepStreak', group: '콤보', text: '콤보 ×2 이상인 채로 지하 4층에 도착해 주십시오', goal: 1, reward: { pocket: 80 } },
  { id: 'noMine',   group: '콤보',   text: '지뢰를 한 번도 터뜨리지 않고 보물 4개 이상을 캐서 하루를 마쳐 주십시오', goal: 1, reward: { pocket: 100 }, atEnd: true },
  { id: 'xRight',   group: '분필', text: '직접 그은 X 6칸을 맞혀 주십시오. 틀린 X가 나오면 실패입니다', goal: 6, reward: { candle: 6 } },
  { id: 'chalkO',   group: '분필', text: 'O를 그은 칸에서 보물 5개를 캐 주십시오. O 칸에서 지뢰가 나오면 실패입니다', goal: 5, reward: { pocket: 50 } },
  { id: 'bigNum',   group: '분필', text: '4 이상인 숫자와 닿은 칸에서 보물 3개를 캐 주십시오', goal: 3, reward: { pocket: 80 } },
  { id: 'chain20',  group: '깊이', text: '층에 도착할 때 말고, 한 번에 21칸 이상을 열어 주십시오', goal: 1, reward: { candle: 5 } },
  { id: 'floor5',   group: '깊이', text: '한 층에서 보물 5개를 캐 주십시오', goal: 5, reward: { candle: 6 } },
  { id: 'reach5',   group: '깊이', text: '지하 5층에 도착해 주십시오', goal: 1, reward: { pocket: 60 } },
  { id: 'noProbe',  group: '분필', text: '두드려 보기를 한 번도 쓰지 않고 보물 8개를 캐 주십시오', goal: 8, reward: { pocket: 60 } },
  { id: 'emberT',   group: '분필', text: '불씨로 보물 2개를 캐 주십시오', goal: 2, reward: { pocket: 80 } },
  { id: 'keep20',   group: '깊이', text: '지하 4층이나 그보다 깊은 층에서 촛불 21 이상을 남기고 올라가 주십시오', goal: 1, reward: { pocket: 50 }, atEnd: true },
  { id: 'gems2',    group: '콤보',   text: '청록 보석 2개를 캐 주십시오', goal: 2, reward: { pocket: 80 } }
];

// 광산 변덕(02 6.6 예고·당일 문구). 등급 1 풀은 넷, 여진은 등급 4부터
var MUTATIONS = {   // 02 6.6: 예고는 구 실장 대사, 당일은 해요체
  blur:    { name: '뭉개진 숫자', warn: '그날은 큰 숫자가 뭉개집니다. 4와 5가 똑같이 "4+"로 보입니다.', today: '4와 5가 모두 4+로 보입니다' },
  sleepy:  { name: '묻힌 계단', warn: '그날은 계단 틈이 흙으로 막혀 빛이 새지 않습니다. 0 옆에 혼자 남은 바위를 찾으십시오.', today: '밑줄도 새는 빛도 없습니다. 계단은 0 옆에 남은 바위 밑에 있습니다' },
  noprobe: { name: '마른 손', warn: '그날은 벽을 두드려도 소리가 안 납니다. 두드려 보기는 못 쓰십니다.', today: '두드려 보기를 쓸 수 없습니다' },
  nap:     { name: '들뜬 지반', warn: '그날은 덩이 근처 지반이 처음부터 흔들립니다. 촛불을 넉넉히 남겨 가십시오.', today: '큰 덩이 층에서는 도착하자마자 한 번 캘 때마다 촛불이 2 듭니다' },
  twin:    { name: '쌍둥이 지뢰', warn: '그날은 지뢰가 둘씩 붙어 있습니다.', today: '모든 층에서 지뢰가 둘씩 붙어 있습니다' },   // 측정용(봇 opts.mutations). 지금은 갱 상태
  quake:   { name: '여진', warn: '그날은 지뢰 하나가 터지면 닿아 있는 지뢰도 터집니다. 다치는 건 한 번입니다.', today: '지뢰를 터뜨리면 주변 8칸으로 닿은 지뢰도 터집니다. 체력은 1만 줄어듭니다' }
};
var MUTATION_IDS = ['blur', 'sleepy', 'noprobe', 'nap'];   // R29 등급 1 변덕 풀. 쌍둥이 지뢰는 갱 상태로, 여진은 등급 4 이상. 계단이 보이면(stairShown) 묻힌 계단은 뺀다
var TUTORIAL_MUT8 = 'blur';                                // R29 첫 판 Day 8 고정

// 도구: 데이터 + 이벤트 훅. 05 문서 v0.3 4장 32종 가운데 프로토타입에 넣은 12종 + 소모품 2종(효과·가격은 05 4장과 같다)
// 훅 이름: on_day_start, on_floor_enter, on_floor_leave, on_treasure(ev.base/ev.bonus 수정), on_streak_break(ev.to),
//          on_mine(ev.damage), on_blast(ev: mines, scorch), on_blast_mine(ev.n: 이번 점화에서 터진 지뢰 수), on_chain_open(ev.count), on_break, on_mark_hit
//          on_ignite_cost(ev.cost, ev.faded: X 칸 동작의 촛불 값), on_blast_melt(발파로 보물이 녹음), on_shop_open(상점이 열리는 밤), on_floor_enter의 ev.newDeep(그 판에서 가장 깊은 층에 처음)
//          on_ignite(발파 한 번, 불발·캐릭터 X 동작 포함), on_opened(ev.nums: 이번 행동으로 열린 칸의 숫자), on_chord(ev.opened), on_treasure의 ev.mul(값 배수)·ev.dig(곡괭이로 캠), on_mine의 ev.keepStreak(콤보 안 끊김)
//          badge(ctx): 도구 그림 오른쪽 아래에 붙는 숫자(쌓기 도구). ''이나 0이면 안 붙어요
// ctx.proc(라벨)은 계산 연출에 아이콘을 띄운다. 값 변화는 ctx.gain / ctx.addCandle / ctx.streakUp으로만.
// sets: 이 도구가 나오는 묶음('21' v2.1 12종, '22' 재미 보고서 12종). CONFIG.toolSet이 고른다
var TOOLS = [
  // 콤보 축
  { id: 'gloves', axis: '콤보', rarity: '일반', name: '배짱 장갑', short: '장갑', price: 120, kind: 'passive', icon: 'gloves', sets: ['21', '22'],
    desc: '하루 한 번, 콤보가 끊겨도 0단계로 떨어지지 않고 1개 단계만 내려갑니다',
    hooks: {
      on_day_start: function (ctx) { ctx.state.left = ctx.owns('toughcharm') ? 2 : 1; ctx.state.ready = true; },
      on_streak_break: function (ctx, ev) { if (!ev.held && (ctx.state.left == null ? 1 : ctx.state.left) > 0 && ev.from > 0) { ev.to = ev.from - 1; ev.held = true; ctx.state.left = (ctx.state.left == null ? 1 : ctx.state.left) - 1; ctx.state.ready = ctx.state.left > 0; ctx.proc('콤보 한 단계만'); } }   // ev.held: 이미 막았으면 본뜬 연장의 몫은 남겨 둬요
    } },
  { id: 'lens', axis: '콤보', rarity: '고급', name: '감정 렌즈', short: '렌즈', price: 180, kind: 'passive', icon: 'lens', sets: ['21'],
    desc: '콤보가 1단계 이상일 때 깬 칸 주변에 보물이 있으면, 그 칸 숫자 옆에 보석 점이 찍힙니다',
    hooks: {
      on_break: function (ctx, ev) {
        if (!ev.direct || ctx.mult() < CONFIG.lensMinMult) return;
        var c = ctx.cell(ev.x, ev.y);
        if (c && ctx.treasureNear(c)) { c.lens = true; ctx.proc('보석 점'); }
      }
    } },
  { id: 'lastcard', axis: '콤보', rarity: '희귀', name: '마지막 패', short: '패', price: 250, kind: 'passive', icon: 'card', sets: ['21', '22'],
    desc: '체력이 1 남으면 콤보가 8개 단계 더 높이까지 오릅니다' },
  { id: 'crown', axis: '콤보', rarity: '고급', name: '늙은 광부 모자', short: '모자', price: 240, kind: 'passive', icon: 'crown', sets: ['22'],
    desc: '콤보가 4개 단계 더 높이까지 오릅니다' },
  { id: 'amulet', axis: '콤보', rarity: '고급', name: '곽 씨 부적', short: '부적', price: 200, kind: 'passive', icon: 'amulet', sets: ['22'],
    desc: '하루 한 번, 콤보가 4단계 이상일 때 지뢰를 쳐도 체력이 줄지 않습니다. 콤보는 끊깁니다',
    hooks: {
      on_day_start: function (ctx) { ctx.state.left = ctx.owns('toughcharm') ? 2 : 1; },
      on_mine: function (ctx, ev) { var l = ctx.state.left == null ? 1 : ctx.state.left; if (l > 0 && ctx.mult() >= 2 && ev.damage > 0) { ev.damage = 0; ctx.state.left = l - 1; ctx.proc('체력 지킴'); } }
    } },
  { id: 'betchalk', axis: '콤보', rarity: '일반', name: '내기 분필', short: '내기 분필', price: 110, kind: 'passive', icon: 'betchalk', sets: ['21'],   // v2.2는 노름꾼만(R135)
   
    desc: 'O를 그은 칸이 보물이면 콤보가 2개 단계 오릅니다. 지뢰면 피해가 1 더 큽니다',
    hooks: {
      on_mark_hit: function (ctx, ev) {
        if (ev.mark !== 2) return;
        if (ev.content === 'treasure') { ev.streakStep += 1; ctx.proc('O 적중 콤보 +2'); }
        else if (ev.content === 'mine') { ev.extraDamage += 1; ctx.proc('O 빗나감 피해 +1'); }
      }
    } },
  // 발파 축
  { id: 'fuse', axis: '발파', rarity: '일반', name: '긴 도화선', short: '도화선', price: 130, kind: 'passive', icon: 'fuse', sets: ['21'],   // v2.2는 폭파공만(R135)
   
    desc: 'X 칸을 발파하면 두 걸음 안의 다른 X 칸도 함께 터집니다. 촛불은 한 번만 듭니다' },
  { id: 'refiner', axis: '발파', rarity: '희귀', name: '사금 접시', short: '사금 접시', price: 360, kind: 'passive', icon: 'refiner', sets: ['21', '22'],
    desc: '발파 한 번에 지뢰가 3개 이상 터지면 터진 자리마다 금 알갱이가 남습니다. 이 금 알갱이로는 콤보가 오르지 않습니다',
    hooks: { on_blast_mine: function (ctx, ev) { var big = ctx.owns('bigblast'); if (ev.n >= (big ? 1 : CONFIG.refinerMin)) ctx.treasure(ev.x, ev.y, CONFIG.treasureValue[1], big ? '큰 발파' : '사금 접시', { noStreak: !(big && CONFIG.relic.bigStreak) }); } } },   // 라벨 '연금 솥'은 화면에 안 뜨는 내부 표지(ui.js가 금 알갱이 그림을 작게 고를 때 비교해요). 도구 이름은 사금 접시. R33. 큰 발파는 한 개부터, 콤보도 올라요
  { id: 'sieve', axis: '발파', rarity: '고급', name: '그을음 체', short: '그을음 체', price: 240, kind: 'passive', icon: 'sieve', sets: ['21', '22'],
    desc: '발파 한 번에 지뢰가 2개 이상 터지면 휩쓸린 보물이 그을리지 않습니다. 제값을 받고 콤보도 오릅니다',
    hooks: { on_blast: function (ctx, ev) { if (ev.mines >= 2 && ev.scorch) { ev.scorch = false; ctx.proc('그을음 없음'); } } } },
  { id: 'tongs', axis: '발파', rarity: '희귀', name: '해체 집게', short: '집게', price: 310, kind: 'passive', icon: 'tongs', sets: ['21'],   // v2.2는 해체공만(R135)
   
    desc: '발파한 X 칸이 지뢰가 아니면 녹이지 않고 꺼냅니다. 이때 촛불은 1이 들고, 보물은 그을려 반값이 됩니다' },
  { id: 'wedge', axis: '발파', rarity: '고급', name: '울림 쐐기', short: '쐐기', price: 220, kind: 'passive', icon: 'wedge', sets: ['21', '22'],
    desc: '보물이나 지뢰를 없애 옆 숫자가 0이 되면, 그 숫자 칸에서 두 칸 안의 안전한 칸이 함께 열립니다' },
  { id: 'tapper', axis: '발파', rarity: '일반', name: '청진 망치', short: '망치', price: 120, kind: 'passive', icon: 'tapper', sets: [],
    desc: '하루 두 번, 촛불 2를 써서 칸을 두드려 지뢰인지 알아봅니다' },
  // 두루 쓰는 도구(도구 경험 정리, v22)
  { id: 'belt', axis: '', rarity: '희귀', name: '넓은 연장 띠', short: '연장 띠', price: 260, kind: 'passive', icon: 'belt', sets: ['22'],
    desc: '도구 칸이 두 칸 늘어납니다' },
  { id: 'regular', axis: '', rarity: '일반', name: '심 씨 단골 장부', short: '단골 장부', price: 110, kind: 'passive', icon: 'regular', sets: ['22'],
    desc: '도구를 팔 때 상점에서는 제값을 다 받고, 갱에서 곽 씨에게 넘기면 4분의 3을 받습니다' },
  // 맞바꿈(단점이 있는 것)은 팔 수 있는 도구로(유물에서 옮김, R129). candle·hp·treasureBonus·capPlus는 유물과 같은 칸 이름이라 keepSum이 함께 세요
  { id: 'shortwick', axis: '', rarity: '고급', name: '짧은 심지', short: '짧은 심지', price: 180, kind: 'passive', icon: 'kWick', sets: ['22'],
    desc: '하루 촛불이 15 줄어듭니다. 대신 큰 덩이를 뺀 보물 값이 25% 높습니다', candle: -15, treasureBonus: 0.25 },
  { id: 'crackedhelm', axis: '콤보', rarity: '일반', name: '금 간 투구', short: '금 간 투구', price: 130, kind: 'passive', icon: 'kCrack', sets: ['22'],
    desc: '체력이 1 줄어듭니다. 대신 콤보가 2개 단계 더 높이까지 오릅니다', hp: -1, capPlus: 2 },
  // 도구 80종의 처음 풀에서 새로 넣은 넷(reviews/23, R121)
  { id: 'firstdig', axis: '콤보', rarity: '고급', name: '첫 삽', short: '첫 삽', price: 180, kind: 'passive', icon: 'firstdig', sets: ['22'],
    desc: '층마다 처음 캔 보물은 콤보가 2개 단계 오릅니다',
    hooks: {
      on_floor_enter: function (ctx) { ctx.state.ready = true; },
      on_treasure: function (ctx, ev) { if (ev.chunk || ev.tool || ev.scorch || ctx.state.ready === false) return; ctx.state.ready = false; ev.streakStep += 1; ctx.proc('첫 보물 콤보 +2'); }
    } },
  { id: 'lonelamp', axis: '보물', rarity: '일반', name: '외톨이 등', short: '외톨이 등', price: 120, kind: 'passive', icon: 'lonelamp', sets: ['22'],
    desc: '외톨이 광맥 층에서 보물을 캐면 콤보가 1개 단계 더 오릅니다',
    hooks: {
      on_treasure: function (ctx, ev) { var f = ctx.floor(); if (ev.chunk || ev.tool || ev.scorch || !f || f.rule !== 'lonely') return; ev.streakStep += 1; ctx.proc('외톨이 콤보 +1'); }
    } },
  { id: 'nuggetbag', axis: '보물', rarity: '일반', name: '금 알갱이 주머니', short: '알갱이 주머니', price: 110, kind: 'passive', icon: 'nuggetbag', sets: ['22'],
    desc: '금 알갱이 값이 3 높습니다',
    hooks: {
      on_treasure: function (ctx, ev) { if (ev.chunk || ev.tier !== 1) return; ev.base += CONFIG.nuggetBag; }
    } },
  { id: 'dripdish', axis: '', rarity: '일반', name: '촛농 받이', short: '촛농 받이', price: 110, kind: 'passive', icon: 'dripdish', sets: ['22'],
    desc: '올라가기로 하루를 끝내면 남은 촛불 1당 4씩, 120까지 금고에 들어옵니다',
    hooks: {
      on_day_end: function (ctx, ev) { var d = ctx.run.d; if (ev.reason !== 'return' || !d || d.candle <= 0) return; var n = Math.min(CONFIG.dripMax, d.candle * CONFIG.dripPer); d.pocket += n; d.pocketLines.drip = (d.pocketLines.drip || 0) + n; }
    } },
  // ==== 도구 목록 콤보·발파·열림 (reviews/23 3.1~3.3) ====
  // 콤보. '2개 단계 오릅니다'는 보물 한 개에 오르는 1개 단계에 하나를 더 얹어요(첫 삽과 같음). 판 끝까지 이어지는 셈은 ctx.runState()에 둬요
  { id: 'whetstone', axis: '콤보', rarity: '고급', name: '숫돌', short: '숫돌', price: 200, kind: 'passive', icon: 'whet', sets: ['22'],
    desc: '콤보가 끝까지 올랐을 때 보물을 캐면 촛불 2를 얻습니다',
    hooks: { on_treasure: function (ctx, ev) { if (ev.dig && ctx.streak() >= ctx.streakCap()) ctx.addCandle(2, ''); } } },   // 캐기 전 콤보가 그날 상한이면
  { id: 'bignum', axis: '콤보', rarity: '고급', name: '큰 숫자 부적', short: '큰 숫자', price: 180, kind: 'passive', icon: 'tag5', sets: ['22'],
    desc: '5 이상인 숫자 칸이 열릴 때마다 콤보가 1개 단계 오릅니다',
    hooks: { on_opened: function (ctx, ev) { var n = ev.nums.filter(function (k) { return k >= 5; }).length; if (n) ctx.streakUp(n, '콤보 +' + n); } } },
  { id: 'dusk', axis: '콤보', rarity: '고급', name: '저녁 교대', short: '저녁 교대', price: 190, kind: 'passive', icon: 'dusk', sets: ['22'],
    desc: '촛불이 10 이하로 남았을 때 캔 보물은 콤보가 2개 단계 오릅니다',
    hooks: { on_treasure: function (ctx, ev) { if (!ev.dig || ev.scorch || !ctx.run.d || ctx.run.d.candle > 10) return; ev.streakStep += 1; ctx.proc('콤보 +2'); } } },
  { id: 'pick7', axis: '콤보', rarity: '일반', name: '일곱 번째 곡괭이', short: '일곱째', price: 120, kind: 'passive', icon: 'pick7', sets: ['22'],
    desc: '캔 보물을 날이 바뀌어도 이어서 셉니다. 일곱 번째 보물마다 값이 두 배입니다',
    badge: function (ctx) { return (ctx.runState().n || 0) % 7; },
    hooks: { on_treasure: function (ctx, ev) { if (!ev.dig) return; var s = ctx.runState(); s.n = (s.n || 0) + 1; if (s.n % 7 === 0) { ev.mul *= 2; ctx.proc('보물 값 ×2'); } } } },
  { id: 'tireless', axis: '콤보', rarity: '고급', name: '쉬지 않는 곡괭이', short: '쉬지 않는', price: 200, kind: 'passive', icon: 'pickgold', sets: ['22'],
    desc: '지뢰를 한 번도 치지 않고 층을 떠날 때마다 보물 값이 5%씩, 40%까지 오릅니다. 지뢰를 치면 0%로 돌아갑니다',
    badge: function (ctx) { var k = ctx.runState().k || 0; return k ? k * 5 : ''; },
    hooks: {
      on_floor_leave: function (ctx, ev) { var f = ctx.floor(), s = ctx.runState(); if (ev.reason === 'collapse' || !f || f.mineHits > 0) return; if ((s.k || 0) < 8) { s.k = (s.k || 0) + 1; ctx.proc('보물 값 +' + s.k * 5 + '%'); } },
      on_mine: function (ctx) { var s = ctx.runState(); if (s.k) { s.k = 0; ctx.proc('보물 값 0%로'); } },
      on_treasure: function (ctx, ev) { var k = ctx.runState().k || 0; if (k && !ev.chunk && !ev.tool) ev.bonus += 0.05 * k; }
    } },
  // ==== 쌓이는 도구(R159, R161): 조건마다 보물 값이 몇 %씩 오르는 식으로 적고, 도구 그림 오른쪽 아래에 지금 오른 만큼(+7%)을 띄워요. 사서 올리는 레벨업은 없어요 ====
  // 판 내내(runState)
  { id: 'chalkcount', axis: '분필', rarity: '고급', name: '분필 주판', short: '주판', price: 190, kind: 'passive', icon: 'chalkcount', sets: ['22'],
    desc: 'O를 그은 칸에서 보물이 나올 때마다 보물 값이 1%씩 오릅니다',
    badge: function (ctx) { var p = ctx.runState().p || 0; return p ? '+' + p + '%' : ''; },
    hooks: {
      on_mark_hit: function (ctx, ev) { if (ev.mark !== 2 || ev.content !== 'treasure') return; var s = ctx.runState(); s.p = (s.p || 0) + 1; ctx.proc('보물 값 +' + s.p + '%'); },
      on_treasure: function (ctx, ev) { var p = ctx.runState().p || 0; if (p && !ev.chunk && !ev.tool) ev.bonus += p / 100; }
    } },
  { id: 'blastbook', axis: '발파', rarity: '고급', name: '발파 장부', short: '발파 장부', price: 200, kind: 'passive', icon: 'blastbook', sets: ['22'],
    desc: '발파로 지뢰가 하나 터질 때마다 보물 값이 2%씩 오릅니다. 발파로 보물이 녹으면 4% 내려갑니다',
    badge: function (ctx) { var p = ctx.runState().p || 0; return p ? '+' + p + '%' : ''; },
    hooks: {
      on_blast_mine: function (ctx) { var s = ctx.runState(); s.p = (s.p || 0) + 2; },
      on_blast_melt: function (ctx) { var s = ctx.runState(); if (s.p) { s.p = Math.max(0, s.p - 4); ctx.proc('보물 값 −4%'); } },
      on_treasure: function (ctx, ev) { var p = ctx.runState().p || 0; if (p && !ev.chunk && !ev.tool) ev.bonus += p / 100; }
    } },
  { id: 'safesign', axis: '보물', rarity: '고급', name: '무사고 표지판', short: '무사고', price: 200, kind: 'passive', icon: 'safesign', sets: ['22'],
    desc: '다치지 않고 하루를 마칠 때마다 보물 값이 6%씩 오릅니다. 다치면 0%로 돌아갑니다',
    badge: function (ctx) { var p = ctx.runState().p || 0; return p ? '+' + p + '%' : ''; },
    hooks: {
      on_hurt: function (ctx) { ctx.state.hurt = true; var s = ctx.runState(); if (s.p) { s.p = 0; ctx.proc('보물 값 0%로'); } },
      on_day_end: function (ctx, ev) { if (ctx.state.hurt || ev.reason === 'collapse') return; var s = ctx.runState(); s.p = (s.p || 0) + 6; },
      on_treasure: function (ctx, ev) { var p = ctx.runState().p || 0; if (p && !ev.chunk && !ev.tool) ev.bonus += p / 100; }
    } },
  { id: 'deepmap', axis: '깊이', rarity: '고급', name: '깊은 갱 지도', short: '깊은 지도', price: 190, kind: 'passive', icon: 'deepmap', sets: ['22'],
    desc: '지하 2층부터, 이번 계약에서 처음 닿는 깊이까지 내려갈 때마다 하루 촛불이 2씩 늘어납니다',
    badge: function (ctx) { var n = ctx.runState().n || 0; return n ? '+' + n * 2 : ''; },
    hooks: {
      on_floor_enter: function (ctx, ev) { if (!ev.newDeep || ev.depth < 2) return; var s = ctx.runState(), d = ctx.run.d; s.n = (s.n || 0) + 1; if (d) { d.candleMax += 2; d.candle += 2; } ctx.proc('하루 촛불 +2'); }
    } },
  { id: 'perfectlog', axis: '보물', rarity: '고급', name: '싹쓸이 장부', short: '싹쓸이', price: 200, kind: 'passive', icon: 'perfectlog', sets: ['22'],
    desc: '층의 보물을 모두 캐고 지뢰를 한 번도 치지 않은 채 그 층을 떠날 때마다 보물 값이 5%씩 오릅니다',
    badge: function (ctx) { var p = ctx.runState().p || 0; return p ? '+' + p + '%' : ''; },
    hooks: {
      on_floor_leave: function (ctx, ev) { var f = ctx.floor(); if (!f || ev.reason === 'collapse' || f.mineHits > 0) return; if (f.cells.some(function (c) { return c.haz === 'treasure' && (!c.removed || c.melted); })) return; var s = ctx.runState(); s.p = (s.p || 0) + 5; ctx.proc('보물 값 +' + s.p + '%'); },
      on_treasure: function (ctx, ev) { var p = ctx.runState().p || 0; if (p && !ev.chunk && !ev.tool) ev.bonus += p / 100; }
    } },
  // 한 층·하루만(state: 날마다 비워져요)
  { id: 'hotpick', axis: '보물', rarity: '고급', name: '달아오른 곡괭이', short: '달아오른', price: 180, kind: 'passive', icon: 'hotpick', sets: ['22'],
    desc: '곡괭이로 바위를 깰 때마다 이 층의 보물 값이 1%씩 오릅니다. 층을 떠나면 0%로 돌아갑니다',
    badge: function (ctx) { var p = ctx.state.p || 0; return p ? '+' + p + '%' : ''; },
    hooks: {
      on_floor_enter: function (ctx) { ctx.state.p = 0; },
      on_break: function (ctx, ev) { if (ev.direct) ctx.state.p = (ctx.state.p || 0) + 1; },
      on_treasure: function (ctx, ev) { var p = ctx.state.p || 0; if (p && !ev.chunk && !ev.tool) ev.bonus += p / 100; }
    } },
  { id: 'wage', axis: '금고', rarity: '고급', name: '일당 봉투', short: '일당 봉투', price: 180, kind: 'passive', icon: 'wage', sets: ['22'],
    desc: '오늘 보물을 캘 때마다 일당이 2%씩, 40%까지 오릅니다. 올라가기로 하루를 끝내면 오늘 주머니에 그 비율만큼 일당이 더 붙습니다. 쓰러지면 받지 못합니다',
    badge: function (ctx) { var p = ctx.state.p || 0; return p ? '+' + p + '%' : ''; },
    hooks: {
      on_treasure: function (ctx, ev) { if (ev.dig) ctx.state.p = Math.min(40, (ctx.state.p || 0) + 2); },
      on_day_end: function (ctx, ev) { var d = ctx.run.d, p = ctx.state.p || 0; if (ev.reason !== 'return' || !d || !p || d.pocket <= 0) return; var n = Math.round(d.pocket * p / 100); ctx.addPocket(n, 'wage'); ctx.proc('주머니 +' + n); }
    } },
  { id: 'combobank', axis: '콤보', rarity: '고급', name: '콤보 저금통', short: '저금통', price: 170, kind: 'passive', icon: 'combobank', sets: ['22'],
    desc: '콤보가 끊길 때 잃은 단계 하나마다 다음 보물 값이 10%씩, 두 배까지 오릅니다. 그 보물을 캐면 0%로 돌아갑니다',
    badge: function (ctx) { var p = ctx.state.p || 0; return p ? '+' + p + '%' : ''; },
    hooks: {
      on_streak_break: function (ctx, ev) { var k = Math.max(0, (ev.from || 0) - Math.max(0, ev.to || 0)); if (k) { ctx.state.p = Math.min(100, (ctx.state.p || 0) + 10 * k); ctx.proc('다음 보물 값 +' + ctx.state.p + '%'); } },
      on_treasure: function (ctx, ev) { var p = ctx.state.p || 0; if (!p || ev.chunk || ev.tool) return; ev.bonus += p / 100; ctx.state.p = 0; }
    } },
  { id: 'sparkfan', axis: '발파', rarity: '고급', name: '불티 받이', short: '불티 받이', price: 180, kind: 'passive', icon: 'sparkfan', sets: ['22'],
    desc: '오늘 발파로 지뢰를 3개 터뜨릴 때마다, 다음 발파 한 번은 터진 지뢰마다 주변 5×5가 열립니다',
    badge: function (ctx) { var d = ctx.run.d; return d && d.wideNext ? '5×5' : (ctx.state.n ? ctx.state.n + '/3' : ''); },
    hooks: {
      on_blast_mine: function (ctx) { var d = ctx.run.d; if (!d) return; ctx.state.n = (ctx.state.n || 0) + 1; if (ctx.state.n >= 3) { ctx.state.n = 0; d.wideNext = true; ctx.proc('다음 발파 5×5'); } }
    } },
  { id: 'apron', axis: '콤보', rarity: '고급', name: '장인 앞치마', short: '앞치마', price: 200, kind: 'passive', icon: 'apron', sets: ['22'],
    desc: '오늘 아직 지뢰를 치지 않았을 때 4 이상인 숫자를 열면, 다음에 지뢰를 쳐도 한 번은 콤보가 끊기지 않습니다',
    badge: function (ctx) { return ctx.runState().armed ? 1 : ''; },
    hooks: {
      on_opened: function (ctx, ev) { var s = ctx.runState(), d = ctx.run.d; if (s.armed || !d || d.stats.mines > 0 || !ev.nums.some(function (k) { return k >= 4; })) return; s.armed = true; ctx.proc('콤보 지킴 하나'); },
      on_mine: function (ctx, ev) { var s = ctx.runState(); if (s.armed && !ev.keepStreak && ctx.streak() > 0) { ev.keepStreak = true; s.armed = false; ctx.proc('콤보 지킴'); } }   // 콤보가 0단계면 아끼고 다음 지뢰까지 둬요
    } },
  { id: 'horseshoe', axis: '콤보', rarity: '고급', name: '말발굽', short: '말발굽', price: 210, kind: 'passive', icon: 'shoe', sets: ['22'],
    desc: '오늘 지뢰를 치거나 발파로 보물을 녹이기 전까지 보물 값이 25% 높습니다',
    hooks: { on_treasure: function (ctx, ev) { var d = ctx.run.d; if (ev.chunk || ev.tool || !d || d.stats.mines > 0 || d.stats.melted > 0) return; ev.bonus += 0.25; } } },   // 큰 덩이·도구가 만든 보물은 빼요(짧은 심지와 같게)
  // 발파. 발파 도구는 X 칸을 누른 발파에만 반응해요. 캐릭터의 X 칸 동작도 발파 한 번(on_ignite)
  { id: 'flint', axis: '발파', rarity: '일반', name: '곽 씨 부싯돌', short: '부싯돌', price: 120, kind: 'passive', icon: 'flint', sets: ['22'],
    desc: '콤보가 4단계 이상에서 끊기면 성냥이 하나 생깁니다',
    hooks: { on_streak_break: function (ctx, ev) { if (ev.from >= 4) ctx.addConsumable('matchstick', 1, ''); } } },
  { id: 'firegloves', axis: '발파', rarity: '고급', name: '화약 장갑', short: '화약 장갑', price: 200, kind: 'passive', icon: 'fireglove', sets: ['22'],
    desc: '곡괭이로 지뢰를 쳐서 다치면 그 지뢰 주변의 X 칸이 촛불 없이 함께 터집니다',
    hooks: { on_mine: function (ctx, ev) {   // 다쳤는지는 행동이 끝날 때 봐요(곽 씨 부적이 피해를 막으면 터지지 않아요)
      var n = 0; Core.neighbors(ctx.floor(), ev.x, ev.y).forEach(function (c) { if (c.cover !== 'open' && c.mark === 1) { ctx.queueBlast(c.x, c.y, ev); n++; } });
      if (n) ctx.proc('주변 X ' + n + '칸 발파');
    } } },
  { id: 'fusebundle', axis: '발파', rarity: '일반', name: '도화선 묶음', short: '도화선 묶음', price: 120, kind: 'passive', icon: 'bundle', sets: ['22'],
    desc: '한 층에서 발파를 세 번 할 때마다, 다음에 캔 보물 하나는 콤보가 2개 단계 오릅니다',
    badge: function (ctx) { return ctx.runState().charges || ''; },
    hooks: {
      on_floor_enter: function (ctx) { ctx.state.n = 0; },
      on_ignite: function (ctx) { ctx.state.n = (ctx.state.n || 0) + 1; if (ctx.state.n % 3 === 0) { var s = ctx.runState(); s.charges = (s.charges || 0) + 1; ctx.proc('다음 보물 콤보 +2'); } },
      on_treasure: function (ctx, ev) { var s = ctx.runState(); if (!ev.dig || ev.scorch || !s.charges) return; s.charges--; ev.streakStep += 1; ctx.proc('콤보 +2'); }
    } },
  { id: 'counterfire', axis: '발파', rarity: '희귀', name: '맞불', short: '맞불', price: 280, kind: 'passive', icon: 'twofire', sets: ['22'],
    desc: '발파 한 번에 지뢰를 2개 이상 터뜨리면 콤보가 1개 단계 오릅니다',
    hooks: { on_blast: function (ctx, ev) { if (ev.mines >= 2) ctx.streakUp(1, '콤보 +1'); } } },
  { id: 'sparkbook', axis: '발파', rarity: '고급', name: '불꽃 장부', short: '불꽃 장부', price: 230, kind: 'passive', icon: 'firebook', sets: ['22'],
    desc: '콤보가 4단계 이상일 때 발파하면 드는 촛불이 2로 줄어듭니다',   // 값은 igniteCost에서 줄여요
    hooks: { on_ignite: function (ctx, ev) { if (ev.cost === 2 && ctx.streak() >= 4) ctx.proc('발파 촛불 2'); } } },
  { id: 'resthand', axis: '발파', rarity: '일반', name: '쉬는 손', short: '쉬는 손', price: 110, kind: 'passive', icon: 'hand', sets: ['22'],
    desc: '한 번도 발파하지 않고 층을 떠나면 성냥이 하나 생깁니다',
    hooks: {
      on_floor_enter: function (ctx) { ctx.state.blasted = false; },
      on_ignite: function (ctx) { ctx.state.blasted = true; },
      on_floor_leave: function (ctx, ev) { if (ev.reason !== 'collapse' && !ctx.state.blasted) ctx.addConsumable('matchstick', 1, ''); }
    } },
  // 열림. '한 번에 n칸'은 층에 도착할 때 열리는 것을 세지 않아요(연쇄 장부·주문과 같게)
  { id: 'surveybook', axis: '열림', rarity: '고급', name: '측량 수첩', short: '측량 수첩', price: 200, kind: 'passive', icon: 'xbook', sets: ['22'],
    desc: '한 번에 10칸 이상 열리면, 숫자로 보아 지뢰가 확실한 칸에 X가 저절로 그어집니다',
    hooks: { on_chain_open: function (ctx, ev) {
      if (ev.floorStart || ev.count < 10) return;
      var f = ctx.floor(), D = Core.deduce(f, { blur: Core.mut(ctx.run, 'blur') }), n = 0;
      f.cells.forEach(function (c) { var i = Core.idx(c); if (c.cover !== 'open' && !c.mark && !c.faded && c.haz === 'mine' && !c.removed && D.st[i] === 2 && D.canM[i] && !D.canT[i]) { c.mark = 1; c.givenX = true; n++; } });
      if (n) ctx.proc('X ' + n + '칸');
    } } },
  { id: 'charmthread', axis: '열림', rarity: '일반', name: '부적 실', short: '부적 실', price: 130, kind: 'passive', icon: 'spool', sets: ['22'],
    desc: '한 번에 20칸 이상 열리면, 다음에 지뢰를 쳐도 한 번은 콤보가 끊기지 않습니다',
    badge: function (ctx) { return ctx.runState().armed ? 1 : ''; },
    hooks: {
      on_chain_open: function (ctx, ev) { var s = ctx.runState(); if (ev.floorStart || ev.count < 20 || s.armed) return; s.armed = true; ctx.proc('콤보 지킴 하나'); },
      on_mine: function (ctx, ev) { var s = ctx.runState(); if (s.armed && !ev.keepStreak && ctx.streak() > 0) { ev.keepStreak = true; s.armed = false; ctx.proc('콤보 지킴'); } }
    } },
  { id: 'fanshovel', axis: '열림', rarity: '희귀', name: '부채 삽', short: '부채 삽', price: 300, kind: 'passive', icon: 'fan', sets: ['22'],
    desc: '보물을 캐면 그 주변에서 숫자로 보아 안전한 칸이 함께 열립니다',
    hooks: { on_break: function (ctx, ev) {   // 주변 8칸 가운데 숫자와 표지판으로 안전이 확실한 칸. 분필을 그은 칸은 그대로 둬요
      if (ev.content !== 'treasure' || !ev.direct || !ctx.run.act) return;
      var f = ctx.floor(), D = Core.deduce(f, { blur: Core.mut(ctx.run, 'blur') }), n = 0;
      Core.neighbors(f, ev.x, ev.y).forEach(function (c) { if (c.cover !== 'open' && !c.mark && D.st[Core.idx(c)] === 1 && ctx.open(c)) n++; });
      if (n) ctx.proc('안전한 칸 ' + n + '개');
    } } },
  { id: 'matchtin', axis: '열림', rarity: '일반', name: '성냥 통', short: '성냥 통', price: 110, kind: 'passive', icon: 'matchbox', sets: ['22'],
    desc: '한 번에 25칸 이상 열리면 성냥이 하나 생깁니다',
    hooks: { on_chain_open: function (ctx, ev) { if (!ev.floorStart && ev.count >= 25) ctx.addConsumable('matchstick', 1, ''); } } },
  { id: 'quickhand', axis: '열림', rarity: '일반', name: '날랜 손', short: '날랜 손', price: 110, kind: 'passive', icon: 'quick', sets: ['22'],
    desc: '주변 한꺼번에 열기로 8칸 이상 열리면 촛불 1을 돌려받습니다',
    hooks: { on_chord: function (ctx, ev) { if (ev.opened >= 8) ctx.addCandle(1, ''); } } },
  { id: 'bigtumble', axis: '열림', rarity: '희귀', name: '큰 와르르', short: '큰 와르르', price: 260, kind: 'passive', icon: 'tumble', sets: ['22'],
    desc: '한 번에 30칸 이상 열리면 다음에 캔 보물은 값이 두 배입니다',
    badge: function (ctx) { return ctx.runState().armed ? 1 : ''; },
    hooks: {
      on_chain_open: function (ctx, ev) { var s = ctx.runState(); if (ev.floorStart || ev.count < 30 || s.armed) return; s.armed = true; ctx.proc('다음 보물 값 ×2'); },
      on_treasure: function (ctx, ev) { var s = ctx.runState(); if (!ev.dig || !s.armed) return; s.armed = false; ev.mul *= 2; ctx.proc('보물 값 ×2'); }
    } },
  { id: 'gravelbox', axis: '열림', rarity: '일반', name: '자갈 상자', short: '자갈 상자', price: 110, kind: 'passive', icon: 'crate', sets: ['22'],
    desc: '자갈 값이 두 배입니다' },   // 값은 endAct의 자갈 계산에서 두 배로
  // ==== /콤보·발파·열림 ====
  // ==== 도구 목록 분필·정보·보물·광맥 (reviews/23 3.4~3.6) ====
  // 분필과 찍기(3.4). 현장 검수표는 v2.1 도구(sheet)를 v2.2에도 내요(아래 v2.1 칸)
  { id: 'fadebrush', axis: '분필', rarity: '일반', name: '바랜 자국 솔', short: '자국 솔', price: 120, kind: 'passive', icon: 'brush', sets: ['22'],
    desc: '바랜 O 칸을 캐면 콤보가 2개 단계 오릅니다',
    hooks: { on_mark_hit: function (ctx, ev) { if (ev.mark === 2 && ev.faded === 2 && ev.content === 'treasure') { ev.streakStep += 1; ctx.proc('바랜 O 콤보 +2'); } } } },
  { id: 'sootmap', axis: '분필', rarity: '고급', name: '검댕 지도', short: '검댕 지도', price: 200, kind: 'passive', icon: 'sootmap', sets: ['22'],
    desc: '층마다 한 번, 발파로 지뢰가 터진 자리에서 두 걸음 떨어진 보물 한 칸에 O가 그어집니다',
    hooks: {
      on_floor_enter: function (ctx) { ctx.state.done = false; },
      on_blast_mine: function (ctx, ev) {   // 발파 범위(주변 8칸)는 이미 열렸어요. 터진 지뢰에서 두 걸음인 덮인 보물 칸 하나에 O(한 발파에 여럿 터지면 앞 지뢰부터 찾아요)
        var f = ctx.floor(); if (ctx.state.done || !f) return;
        var list = f.cells.filter(function (c) { return c.cover !== 'open' && c.haz === 'treasure' && !c.removed && c.mark !== 2 && !c.faded && Core.cheb(c.x, c.y, ev.x, ev.y) === 2; });
        if (!list.length) return;
        var r = Core.rngFrom(Core.hashSeed(ctx.run.seed, ctx.run.day, f.depth, ev.y * CONFIG.W + ev.x, 0x534f4f54)), c = list[Math.floor(r() * list.length)];
        c.mark = 2; c.givenX = false; ctx.state.done = true;
        ctx.run.fx.push({ t: 'probe', x: c.x, y: c.y }); ctx.proc('보물 칸에 O');
      }
    } },
  { id: 'nervemark', axis: '분필', rarity: '일반', name: '배짱 표', short: '배짱 표', price: 130, kind: 'passive', icon: 'ticket', sets: ['22'],
    desc: '숫자로 확실히 알 수 있는 칸이 하나도 없을 때 캔 칸이 보물이면 콤보가 2개 단계 오릅니다',
    hooks: {
      on_hit: function (ctx) { ctx.state.gut = Core.sureCells(ctx.run).length === 0; },   // 곡괭이를 대기 직전 판(Core.sureCells: 안전등과 같은 셈)
      on_mark_hit: function (ctx, ev) { var g = ctx.state.gut; ctx.state.gut = false; if (g && ev.content === 'treasure') { ev.streakStep += 1; ctx.proc('콤보 +2'); } }
    } },
  // 정보(3.5). 누르는 도구는 active(고를 칸, 촛불)와 left(남은 횟수), use(효과)를 가져요. 화면은 도구 칸을 누른 뒤 칸을 고르고 Core.useTool을 불러요
  { id: 'countlamp', axis: '정보', rarity: '일반', name: '안전등', short: '안전등', price: 110, kind: 'passive', icon: 'lantern', sets: ['22'],
    desc: '숫자로 확실히 알 수 있는 칸이 없으면 등불이 꺼져 알려 줍니다',
    iconNow: function (run) { return run.d && run.d.floor && run.phase === 'mine' && !Core.sureCells(run).length ? 'lanternOff' : 'lantern'; } },
  { id: 'scale', axis: '정보', rarity: '희귀', name: '보물 저울', short: '저울', price: 300, kind: 'passive', icon: 'scale', sets: ['22'],
    desc: '층마다 한 번, 촛불 3을 써서 숫자 하나를 지뢰 몇 개와 보물 몇 개로 나눠 보여 줍니다',
    active: { target: 'number', cost: 3, aim: '나눠 볼 숫자 칸을 누르십시오. 촛불이 3 듭니다. 오른쪽 클릭하면 그만둡니다',
              need: '숫자가 보이는 칸을 고르십시오', spent: '보물 저울은 이 층에서 이미 썼습니다' },
    left: function (run) { var d = run.d, s = run.toolState.scale; return d && d.floor ? (s && s.floor === d.floorIdx ? 0 : 1) : null; },
    badge: function (ctx) { var run = ctx.run; return run.phase === 'mine' ? this.left(run) : ''; },   // 판 위에서만 남은 횟수(0이면 숫자 없이 흐리게)
    use: function (ctx, c) {
      var S = Core.scaleSplit(ctx.floor(), c); c.scaled = true; ctx.state.floor = ctx.run.d.floorIdx;
      return { ok: true, split: S, label: '지뢰 ' + S.m + ' · 보물 ' + S.t, msg: '보물 저울: 이 숫자는 지뢰 ' + S.m + '개와 보물 ' + S.t + '개입니다' + (S.k ? '. 큰 덩이 ' + S.k + '칸도 셉니다' : '') + '.' };
    } },
  { id: 'dowse', axis: '정보', rarity: '고급', name: '수맥 추', short: '수맥 추', price: 190, kind: 'passive', icon: 'pendulum', sets: ['22'],
    desc: '하루 한 번, 고른 칸 주변 5×5 안에 보물이 몇 개인지 알려 줍니다',
    active: { target: 'cell', aim: '추를 드리울 칸을 누르십시오. 그 칸 주변 5×5에 묻힌 보물을 셉니다. 오른쪽 클릭하면 그만둡니다', spent: '수맥 추는 오늘 이미 썼습니다' },
    left: function (run) { var s = run.toolState.dowse; return run.d && run.d.floor ? (s && s.used ? 0 : 1) : null; },
    badge: function (ctx) { var run = ctx.run; return run.phase === 'mine' ? this.left(run) : ''; },   // 판 위에서만 남은 횟수(0이면 숫자 없이 흐리게)
    use: function (ctx, c) {
      var f = ctx.floor(), n = Core.dowseCount(f, c.x, c.y); f.dowse = { x: c.x, y: c.y }; ctx.state.used = true;
      return { ok: true, n: n, label: '보물 ' + n + '개', msg: '수맥 추: 주변 5×5 안에 보물이 ' + n + '개 묻혀 있습니다.' };
    } },
  // 보물과 광맥(3.6). 외톨이 등, 금 알갱이 주머니는 위 처음 풀 칸에 있어요. '캐면'은 곡괭이로 캔 보물(ev.dig)만
  { id: 'paireye', axis: '보물', rarity: '일반', name: '짝 눈', short: '짝 눈', price: 110, kind: 'passive', icon: 'eyes', sets: ['22'],
    desc: '짝 광맥 층에서 보물을 캐면 그 보물의 짝이 묻힌 칸이 반짝입니다',
    hooks: {
      on_treasure: function (ctx, ev) {   // 짝 광맥: 보물은 위·아래·왼쪽·오른쪽으로 둘씩이라 짝은 하나뿐이에요. 그 칸이 열릴 때까지 반짝여요
        var f = ctx.floor(); if (!ev.dig || ev.chunk || !f || f.rule !== 'pair') return;
        var m = Core.orthN(f, ev.x, ev.y).filter(function (n) { return n.haz === 'treasure' && !n.removed && n.cover !== 'open'; })[0];
        if (!m) return;
        m.glint = true; ctx.run.fx.push({ t: 'probe', x: m.x, y: m.y }); ctx.proc('짝이 반짝');
      }
    } },
  { id: 'borderline', axis: '보물', rarity: '일반', name: '테두리 금줄', short: '금줄', price: 120, kind: 'passive', icon: 'frame', sets: ['22'], bonus: 60,   // R141: 20 → 60(약한 광맥에 큰 보상)
    desc: '테두리 광맥 층의 보물은 값이 60 높습니다',
    hooks: { on_treasure: function (ctx, ev) { var f = ctx.floor(); if (ev.chunk || ev.tool || !f || f.rule !== 'border') return; ev.base += ctx.tool.bonus; ctx.proc('테두리 +' + ctx.tool.bonus); } } },
  { id: 'tallyrule', axis: '보물', rarity: '고급', name: '눈금 자', short: '눈금 자', price: 190, kind: 'passive', icon: 'ruler', sets: ['22'], rowCandle: 3,
    desc: '눈금 광맥 층에서 한 줄의 보물을 다 캐면 촛불 3을 얻습니다',
    rowDone: function (ctx, y) {   // 그 줄에 남은 보물이 0이 되면 한 번(층마다 줄마다)
      var f = ctx.floor(); if (!f || f.rule !== 'tally' || Core.tallyRow(f, y) > 0) return;
      var k = ctx.run.d.floorIdx + ':' + y; ctx.state.rows = ctx.state.rows || {}; if (ctx.state.rows[k]) return;
      ctx.state.rows[k] = 1; ctx.addCandle(ctx.tool.rowCandle, '한 줄 완성');
    },
    hooks: {
      on_treasure: function (ctx, ev) { if (!ev.chunk && !ev.tool) ctx.tool.rowDone(ctx, ev.y); },
      on_break: function (ctx, ev) { if (ev.content === 'treasure') ctx.tool.rowDone(ctx, ev.y); }   // 옛 연장함 칸도 보물로 쳐요
    } },
  { id: 'minepairbook', axis: '보물', rarity: '고급', name: '지뢰 짝 장부', short: '짝 장부', price: 200, kind: 'passive', icon: 'twomine', sets: ['22'],
    desc: '지뢰 짝 광맥 층에서 짝을 이룬 지뢰 둘이 한 번의 발파로 함께 터지면 그 자리에 금 알갱이가 남습니다',
    hooks: {
      on_blast_mine: function (ctx, ev) {   // 같은 발파에서 짝의 둘째가 터질 때 그 자리에 금 알갱이 하나. 사금 접시처럼 이 금 알갱이로는 콤보가 오르지 않아요
        var f = ctx.floor(); if (!f || f.rule !== 'minepair') return;
        var b = ctx.run.d.stats.blasts; if (ctx.state.blast !== b) { ctx.state.blast = b; ctx.state.set = {}; }
        ctx.state.set[ev.y * CONFIG.W + ev.x] = 1;
        if (Core.orthN(f, ev.x, ev.y).some(function (n) { return n.haz === 'mine' && ctx.state.set[Core.idx(n)]; })) ctx.treasure(ev.x, ev.y, CONFIG.treasureValue[1], '지뢰 짝', { noStreak: true });
      }
    } },
  { id: 'veincollector', axis: '보물', rarity: '희귀', name: '광맥 수집가', short: '광맥 수집가', price: 280, kind: 'passive', icon: 'jar', sets: ['22'], per: 0.1,
    desc: '오늘 아직 들어가지 않은 광맥의 층에 들어갈 때마다 그날 보물 값이 10%씩 오릅니다',
    badge: function (ctx) { var run = ctx.run, s = run.toolState.veincollector; return run.phase === 'mine' ? (s && s.rules ? s.rules.length : 0) : ''; },   // 쌓기: 오늘 들어간 광맥 가짓수
    hooks: {
      on_floor_enter: function (ctx, ev) { var s = ctx.state; s.rules = s.rules || []; if (s.rules.indexOf(ev.rule) >= 0) return; s.rules.push(ev.rule); ctx.proc('광맥 ' + s.rules.length + '가지 · 보물 값 +' + Math.round(s.rules.length * ctx.tool.per * 100) + '%'); },
      on_treasure: function (ctx, ev) { var n = (ctx.state.rules || []).length; if (ev.chunk || ev.tool || !n) return; ev.bonus += n * ctx.tool.per; }   // 큰 덩이는 빼고(큰 덩이 정이 따로)
    } },
  { id: 'jewelglass', axis: '보물', rarity: '고급', name: '보석상 돋보기', short: '돋보기', price: 190, kind: 'passive', icon: 'loupe', sets: ['22'],
    desc: '청록 보석을 캐면 콤보가 1개 단계 더 오릅니다',
    hooks: { on_treasure: function (ctx, ev) { if (!ev.dig || ev.chunk || ev.scorch || ev.tier !== 2) return; ev.streakStep += 1; ctx.proc('청록 보석 콤보 +1'); } } },
  { id: 'gobletstand', axis: '보물', rarity: '희귀', name: '금잔 받침', short: '금잔 받침', price: 260, kind: 'passive', icon: 'cup', sets: ['22'],
    desc: '금잔을 캐면 콤보가 끝까지 오릅니다',
    hooks: { on_treasure: function (ctx, ev) { if (!ev.dig || ev.chunk || ev.scorch || ev.tier !== 3) return; ev.streakStep += CONFIG.streakLadder.length; ctx.proc('콤보 끝까지'); } } },   // 오름은 그날 상한에서 멈춰요
  { id: 'chunkchisel', axis: '보물', rarity: '고급', name: '큰 덩이 정', short: '덩이 정', price: 210, kind: 'passive', icon: 'chisel', sets: ['22'], bonus: 0.5,
    desc: '큰 덩이 값이 50% 높습니다',
    hooks: { on_treasure: function (ctx, ev) { if (!ev.chunk) return; ev.bonus += ctx.tool.bonus; ctx.proc('큰 덩이 +50%'); } } },
  { id: 'plumbline', axis: '보물', rarity: '일반', name: '다림줄', short: '다림줄', price: 120, kind: 'passive', icon: 'thread', sets: ['22'],
    desc: '세로줄 광맥 층에서 보물을 캐면 그 세로줄 바로 양옆 줄에 묻힌 지뢰에 X가 그어집니다',
    hooks: {
      on_treasure: function (ctx, ev) {   // 양옆 줄에는 보물이 없어요. 덮인 칸 가운데 지뢰에 늘 맞는 X(바랜 X처럼 지워지지 않음). 이미 그은 X는 그대로
        var f = ctx.floor(); if (!ev.dig || ev.chunk || !f || f.rule !== 'cols') return;
        var n = 0;
        [ev.x - 1, ev.x + 1].forEach(function (x) {
          for (var y = 0; y < CONFIG.H; y++) { var c = Core.cellAt(f, x, y); if (!c || c.cover === 'open' || c.haz !== 'mine' || c.removed || c.mark === 1) continue; c.mark = 1; c.faded = 1; c.givenX = true; n++; ctx.run.fx.push({ t: 'probe', x: c.x, y: c.y }); }
        });
        if (n) ctx.proc('양옆 줄 X ' + n + '개');
      }
    } },
  { id: 'crosspick', axis: '보물', rarity: '고급', name: '엇갈린 곡괭이', short: '엇갈린 곡괭이', price: 190, kind: 'passive', icon: 'tape', sets: ['22'],
    desc: '대각선 광맥 층에서 대각선으로 붙은 두 보물을 잇달아 캐면 콤보가 1개 단계 더 오릅니다',
    hooks: {
      on_floor_enter: function (ctx) { ctx.state.last = -1; },
      on_treasure: function (ctx, ev) {   // 바로 앞에 캔 보물이 이 보물의 대각선 짝이면(f.diagPairs)
        var f = ctx.floor(); if (!ev.dig || ev.chunk || !f || f.rule !== 'diag') return;
        var me = ev.y * CONFIG.W + ev.x, last = ctx.state.last; ctx.state.last = me;
        if (last == null || last < 0 || ev.scorch) return;
        if ((f.diagPairs || []).some(function (p) { return (p[0] === me && p[1] === last) || (p[1] === me && p[0] === last); })) { ev.streakStep += 1; ctx.state.last = -1; ctx.proc('대각선 짝 콤보 +1'); }
      }
    } },
  { id: 'triosack', axis: '보물', rarity: '고급', name: '무리 자루', short: '무리 자루', price: 200, kind: 'passive', icon: 'coins', sets: ['22'], bonus: 40,
    desc: '무리 광맥 층에서 한 무리의 셋째 보물을 캐면 그 보물 값이 40 높습니다',
    hooks: {
      on_treasure: function (ctx, ev) {   // 무리 셋(f.groups)이 모두 캐졌으면(녹은 것은 빼고) 지금 것이 셋째
        var f = ctx.floor(); if (!ev.dig || ev.chunk || !f || f.rule !== 'trio') return;
        var me = ev.y * CONFIG.W + ev.x, g = (f.groups || []).filter(function (G) { return G.indexOf(me) >= 0; })[0];
        if (g && g.every(function (i) { var c = f.cells[i]; return c.removed && !c.melted; })) { ev.base += ctx.tool.bonus; ctx.proc('무리 셋째 +' + ctx.tool.bonus); }
      }
    } },
  { id: 'bandcharm', axis: '보물', rarity: '고급', name: '띠 부적', short: '띠 부적', price: 190, kind: 'passive', icon: 'insure', sets: ['22'],   // R141: 첫 지뢰 막기 → 콤보(약한 광맥에 큰 보상)
    desc: '금 띠 광맥 층에서 보물을 캐면 콤보가 2개 단계 더 오릅니다',
    hooks: { on_treasure: function (ctx, ev) { var f = ctx.floor(); if (!ev.dig || ev.chunk || ev.tool || ev.scorch || !f || f.rule !== 'band') return; ev.streakStep += 2; ctx.proc('금 띠 콤보 +2'); } } },
  // 약한 광맥에 큰 보상(R141): 그 도구를 들면 약한 광맥이 가장 좋은 갈림길이 돼요
  { id: 'lonechest', axis: '보물', rarity: '희귀', name: '외톨이 보물함', short: '보물함', price: 280, kind: 'passive', icon: 'lonechest', sets: ['22'],
    desc: '외톨이 광맥 층에서 캔 보물은 값이 두 배입니다',
    hooks: { on_treasure: function (ctx, ev) { var f = ctx.floor(); if (!ev.dig || ev.chunk || ev.tool || !f || f.rule !== 'lonely') return; ev.mul = (ev.mul || 1) * 2; ctx.proc('외톨이 ×2'); } } },
  { id: 'colsledger', axis: '보물', rarity: '고급', name: '세로줄 장부', short: '세로줄 장부', price: 200, kind: 'passive', icon: 'colsledger', sets: ['22'],
    desc: '세로줄 광맥 층에서 한 세로줄의 마지막 보물을 캐면 그 보물 값이 세 배입니다',
    hooks: { on_treasure: function (ctx, ev) {
      var f = ctx.floor(); if (!ev.dig || ev.chunk || ev.tool || !f || f.rule !== 'cols' || !f.treasureCols || f.treasureCols.indexOf(ev.x) < 0) return;
      for (var y = 0; y < CONFIG.H; y++) { var q = ctx.cell(ev.x, y); if (q && q.haz === 'treasure' && !q.removed && !(q.x === ev.x && q.y === ev.y)) return; }   // 그 줄에 남은 보물이 없을 때
      ev.mul = (ev.mul || 1) * 3; ctx.proc('세로줄 완성 ×3');
    } } },
  // ==== /분필·정보·보물·광맥 ====
  // ==== 도구 목록 깊이·하루·금고·칸 (reviews/23 3.7~3.8) ====
  // ctx.keep: 판 내내 남는 도구 상태(run.toolRun). ctx.state는 날마다 비워져요. badge: 도구 그림 오른쪽 아래 숫자(빈 값이면 안 붙어요)
  { id: 'stairchart', axis: '깊이', rarity: '일반', name: '계단 표', short: '계단 표', price: 120, kind: 'passive', icon: 'stairchart', sets: ['22'],
    desc: '계단을 내려갈 때 세 번에 한 번은 촛불이 들지 않습니다',
    badge: function (ctx) { var run = ctx.run; var s = run.toolRun && run.toolRun.stairchart; return s && s.n % 3 ? s.n % 3 : ''; },   // 세 번째까지 남은 셈(0이면 안 붙음)
    hooks: {
      on_descend_cost: function (ctx, ev) { if (((ctx.keep.n || 0) + 1) % 3 === 0) { ev.cost = 0; if (!ev.preview) ctx.proc('세 번째 계단'); } },
      on_descend: function (ctx) { ctx.keep.n = (ctx.keep.n || 0) + 1; }
    } },
  { id: 'deeppocket', axis: '깊이', rarity: '일반', name: '깊은 주머니', short: '깊은 주머니', price: 110, kind: 'passive', icon: 'sack', sets: ['22'],
    desc: '계단을 내려갈 때마다 금고에 10이 들어옵니다',
    badge: function (ctx) { var run = ctx.run; var s = run.toolRun && run.toolRun.deeppocket; return s && s.sum ? s.sum : ''; },
    hooks: { on_descend: function (ctx) { var n = CONFIG.deepPocket; ctx.addVault(n, '깊은 주머니'); ctx.keep.sum = (ctx.keep.sum || 0) + n; ctx.proc('금고 +' + n); } } },
  { id: 'deeppick', axis: '깊이', rarity: '고급', name: '심층 곡괭이', short: '심층 곡괭이', price: 200, kind: 'passive', icon: 'pickdeep', sets: ['22'],
    desc: '지하 4층부터 캔 보물은 값이 25% 높습니다',
    hooks: { on_treasure: function (ctx, ev) { var f = ctx.floor(); if (ev.chunk || ev.tool || !f || f.depth < 4) return; ev.bonus += 0.25; ctx.proc('깊은 층 +25%'); } } },
  { id: 'minecart', axis: '깊이', rarity: '일반', name: '광차', short: '광차', price: 130, kind: 'passive', icon: 'cart', sets: ['22'],
    desc: '지하 1~2층에서 캔 보물은 바로 금고로 들어갑니다. 쓰러져도 잃지 않지만 값은 85%만 받습니다',
    hooks: { on_treasure: function (ctx, ev) { var f = ctx.floor(); if (!f || f.depth > 2 || ev.vault) return; ev.vault = CONFIG.cartRate; ctx.proc('바로 금고'); } } },
  { id: 'kwakmark', axis: '깊이', rarity: '고급', name: '곽 씨 표식', short: '곽 씨 표식', price: 200, kind: 'passive', icon: 'flag', sets: ['22'],
    desc: '쓰러져 잃은 돈이 그 층에 떨어집니다. 다음 날 그 깊이에 가면 절반을 되찾습니다',
    badge: function (ctx) { var run = ctx.run; var s = run.toolRun && run.toolRun.kwakmark; return s && s.drop && s.drop.day >= run.day ? 'B' + s.drop.depth : ''; },
    hooks: {
      on_night: function (ctx, ev) { if (ev.reason === 'collapse' && ev.lost > 0) ctx.keep.drop = { day: ctx.run.day + 1, depth: ev.depth, n: ev.lost }; },
      on_floor_enter: function (ctx, ev) {
        var p = ctx.keep.drop; if (!p) return;
        if (p.day < ctx.run.day) { ctx.keep.drop = null; return; }
        if (p.day !== ctx.run.day || ev.depth !== p.depth) return;
        var n = Math.floor(p.n * CONFIG.kwakMarkBack); ctx.keep.drop = null;
        if (n > 0) { ctx.addPocket(n, 'kwak'); ctx.proc('되찾은 돈 +' + n); ctx.log(TEXT.vaultTools.kwakBack.replace('{n}', Core.fmt(n)), 'good'); }
      }
    } },
  { id: 'goldtooth', axis: '깊이', rarity: '일반', name: '금 이빨', short: '금 이빨', price: 120, kind: 'passive', icon: 'tooth', sets: ['22'],
    desc: '보물을 캘 때마다 10을 더 받습니다. 대신 다칠 때마다 오늘 주머니의 10%를 잃습니다',
    hooks: {
      on_treasure: function (ctx, ev) { if (ev.chunk || ev.tool || !ev.tier) return; ev.flat += CONFIG.goldTooth.add; },
      on_hurt: function (ctx) { var d = ctx.run.d, n = Math.floor(d.pocket * CONFIG.goldTooth.loss + 1e-6); if (n <= 0) return; ctx.addPocket(-n, 'tooth'); ctx.proc('주머니 -' + n); ctx.log(TEXT.vaultTools.toothLoss.replace('{n}', Core.fmt(n)), 'bad'); }
    } },
  { id: 'interest', axis: '금고', rarity: '고급', name: '이자 장부', short: '이자 장부', price: 200, kind: 'passive', icon: 'interest', sets: ['22'],
    desc: '밤마다 금고 100당 이자 10이 붙습니다. 하룻밤에 100까지입니다',
    badge: function (ctx) { var run = ctx.run; return Math.min(CONFIG.interest.max, Math.floor(Math.max(0, run.cash) / 100) * CONFIG.interest.per); },
    hooks: { on_night: function (ctx) { var n = Math.min(CONFIG.interest.max, Math.floor(Math.max(0, ctx.run.cash) / 100) * CONFIG.interest.per); if (n > 0) ctx.addVault(n, '이자 장부'); } } },
  { id: 'piggy', axis: '금고', rarity: '일반', name: '저금 단지', short: '저금 단지', price: 110, kind: 'passive', icon: 'bank', sets: ['22'],
    desc: '밤마다 이 단지를 팔 때 받는 값이 40씩 오릅니다',
    badge: function (ctx) { var run = ctx.run; var s = run.toolRun && run.toolRun.piggy; return s && s.grow ? '+' + s.grow : ''; },
    hooks: { on_night: function (ctx) { var s = ctx.run.toolRun.piggy || (ctx.run.toolRun.piggy = {}); s.grow = (s.grow || 0) + CONFIG.piggyGrow; } } },   // 본뜬 연장이 베껴도 단지 하나의 값이 올라요
  { id: 'dosign', axis: '금고', rarity: '희귀', name: '도 씨 단골 패', short: '단골 패', price: 160, kind: 'passive', icon: 'dosign', sets: ['22'],
    desc: '도 씨 평상에서 판돈에 상한이 없습니다. 100·200·400 단추를 누를 때마다 판돈이 그만큼 더 오릅니다' },   // backStakeAdd. 놀이 배수는 그대로(reviews/29 3장)
  { id: 'haggle', axis: '금고', rarity: '고급', name: '흥정 수첩', short: '흥정 수첩', price: 190, kind: 'passive', icon: 'haggle', sets: ['22'],
    desc: '상점의 \'다른 물건\' 값이 40이 아니라 20부터 시작해 20씩 오릅니다' },   // rerollPrice
  { id: 'shelf', axis: '금고', rarity: '고급', name: '진열대', short: '진열대', price: 220, kind: 'passive', icon: 'shelf', sets: ['22'],
    desc: '상점 진열이 한 자리 늘어납니다' },   // shopToolCount. 산 밤에는 다른 물건을 볼 때부터
  { id: 'giftwrap', axis: '금고', rarity: '일반', name: '선물 보자기', short: '선물 보자기', price: 120, kind: 'passive', icon: 'giftwrap', sets: ['22'],
    desc: '도장 선물로 금고 돈을 고르면 두 배를 받습니다' },   // afterPayment의 giftCash
  { id: 'emptycharm', axis: '금고', rarity: '희귀', name: '빈 칸 부적', short: '빈 칸 부적', price: 280, kind: 'passive', icon: 'emptyslot', sets: ['22'],
    desc: '빈 도구 칸 하나마다 보물 값이 15% 높습니다. 이 부적이 든 칸도 빈 칸으로 칩니다',
    badge: function (ctx) { var run = ctx.run; return Core.emptySlots(run) * 15 + '%'; },
    hooks: { on_treasure: function (ctx, ev) { if (ev.chunk || ev.tool) return; var n = Core.emptySlots(ctx.run); if (n > 0) { ev.bonus += n * CONFIG.emptyCharm; ctx.proc('빈 칸 ' + n + ' · +' + Math.round(n * CONFIG.emptyCharm * 100) + '%'); } } } },
  { id: 'fullset', axis: '금고', rarity: '고급', name: '한 벌 연장', short: '한 벌 연장', price: 200, kind: 'passive', icon: 'toolset', sets: ['22'],
    desc: '가진 도구 하나마다 보물 값이 4% 높습니다',
    badge: function (ctx) { var run = ctx.run; return run.owned.length * 4 + '%'; },
    hooks: { on_treasure: function (ctx, ev) { if (ev.chunk || ev.tool) return; var n = ctx.run.owned.length; ev.bonus += n * CONFIG.fullSet; ctx.proc('도구 ' + n + ' · +' + Math.round(n * CONFIG.fullSet * 100) + '%'); } } },
  { id: 'mimic', axis: '금고', rarity: '희귀', name: '본뜬 연장', short: '본뜬 연장', price: 320, kind: 'passive', icon: 'mirror', sets: ['22'],
    desc: '바로 오른쪽 칸에 있는 도구의 효과를 한 번 더 냅니다' },   // emit·keepSum·streakCapIdx가 run.owned에서 바로 오른쪽 도구를 한 번 더 셈(mimicTarget)
  // ==== /깊이·하루·금고·칸 ====
  // ==== 도구 목록 소모품 도구 (reviews/23 3.10) ====
  // 소모품을 만들거나(약초 주머니 …), 그 수를 세거나(보따리, 잡동사니 상자), 쓰는 순간에 반응해요(부지런한 손 …). 칸을 덜 쓰는 것은 consSlotFree(허리 주머니)
  { id: 'herbbag', axis: '소모품', rarity: '일반', name: '약초 주머니', short: '약초 주머니', price: 120, kind: 'passive', icon: 'csHerb', sets: ['22'],
    desc: '지뢰를 한 번도 치지 않고 하루를 마치면 붕대가 하나 생깁니다',
    hooks: { on_day_end: function (ctx) { var d = ctx.run.d; if (d && !d.stats.mines) ctx.addConsumable('bandage', 1, '지뢰 없는 하루'); } } },
  { id: 'wickshears', axis: '소모품', rarity: '고급', name: '심지 가위', short: '심지 가위', price: 180, kind: 'passive', icon: 'csShears', sets: ['22'],
    desc: '올라가기로 하루를 끝내면 남은 촛불 5당 몽당초가 하나씩 생깁니다',
    hooks: { on_day_end: function (ctx, ev) { var d = ctx.run.d, n = d ? Math.floor(d.candle / 5) : 0; if (ev.reason === 'return' && n > 0) ctx.addConsumable('stub', n, '남은 촛불 ' + d.candle); } } },
  { id: 'atlas', axis: '소모품', rarity: '희귀', name: '옛 갱도 지도첩', short: '지도첩', price: 280, kind: 'passive', icon: 'csAtlas', sets: ['22'],
    desc: '지하 5층부터, 그날 지뢰를 한 번도 치지 않은 채 이번 계약에서 처음 닿는 깊이까지 내려가면 지도 조각이 하나 생깁니다',
    hooks: { on_floor_enter: function (ctx, ev) { var d = ctx.run.d; if (ev.newDeep && ev.depth >= 5 && d && !d.stats.mines) ctx.addConsumable('mapscrap', 1, '지하 ' + ev.depth + '층 처음'); } } },
  { id: 'matchbundle', axis: '소모품', rarity: '희귀', name: '성냥 다발', short: '성냥 다발', price: 260, kind: 'passive', icon: 'csBundle', sets: ['22'],
    desc: '성냥이 셋 이상일 때 성냥을 쓰면 셋을 한꺼번에 쓰고, 터진 지뢰마다 주변 5×5가 열립니다',
    hooks: { on_consumable_use: function (ctx, ev) {
      if (ev.id !== 'matchstick' || ctx.consumableCount('matchstick') < 3) return;
      var ch = CHARACTERS.filter(function (c) { return c.id === (ctx.run.char || 'miner'); })[0];
      if (ch && ch.xSkill) return;   // 지뢰를 터뜨리지 않는 X 칸 동작(목수, 화약 장수)에는 넓힐 주변이 없어요
      ev.n = 3; ev.radius = 2; ctx.proc('성냥 셋 · 주변 5×5');
    } } },
  { id: 'bundle', axis: '소모품', rarity: '고급', name: '보따리', short: '보따리', price: 200, kind: 'passive', icon: 'csSack', sets: ['22'],
    desc: '가진 소모품 하나마다 보물 값이 2% 높습니다',   // 상한 없음(reviews/24 4장): 봇으로 판 끝 소모품 수를 같이 봐요
    hooks: { on_treasure: function (ctx, ev) { var n = (ctx.run.consumables || []).reduce(function (a, e) { return a + e.n; }, 0); if (n > 0) ev.bonus += 0.02 * n; } } },
  { id: 'busyhand', axis: '소모품', rarity: '고급', name: '부지런한 손', short: '부지런한 손', price: 190, kind: 'passive', icon: 'csHand', sets: ['22'],
    desc: '소모품을 쓸 때마다 콤보가 1개 단계 오릅니다',
    hooks: { on_consumable_used: function (ctx) { ctx.streakUpBy(1, '소모품 · 콤보 +1'); } } },
  { id: 'firstknot', axis: '소모품', rarity: '일반', name: '응급 매듭', short: '응급 매듭', price: 120, kind: 'passive', icon: 'csKnot', sets: ['22'],
    desc: '체력이 가득할 때 붕대를 쓰면 콤보가 2개 단계 오릅니다',
    hooks: {
      on_consumable_check: function (ctx, ev) { var d = ctx.run.d; if (ev.id === 'bandage' && d && d.hp >= d.hpMax) ev.refuse = ''; },   // 체력이 가득해도 붕대를 쓸 수 있어요
      on_consumable_used: function (ctx, ev) { if (ev.id === 'bandage' && ev.result && ev.result.hp === 0) ctx.streakUpBy(2, '체력 가득 · 콤보 +2'); }
    } },
  { id: 'tornsleeve', axis: '소모품', rarity: '일반', name: '찢은 소매', short: '찢은 소매', price: 120, kind: 'passive', icon: 'csSleeve', sets: ['22'],
    desc: '하루 한 번, 곡괭이로 지뢰를 쳐서 체력이 1 남으면 붕대가 하나 생깁니다',
    hooks: {
      on_mine: function (ctx) { ctx.state.hp0 = ctx.run.d ? ctx.run.d.hp : null; },   // 피해 전 체력. 피해 뒤(on_break)에 1이 됐는지 봐요
      on_break: function (ctx, ev) {
        if (ev.content !== 'mine' || ctx.state.hp0 == null) return;
        var h0 = ctx.state.hp0; ctx.state.hp0 = null;
        if (!ctx.state.done && h0 > 1 && ctx.run.d.hp === 1) { ctx.state.done = true; ctx.addConsumable('bandage', 1, '체력 1'); }
      }
    } },
  { id: 'stubjar', axis: '소모품', rarity: '일반', name: '초 동강 통', short: '초 동강 통', price: 120, kind: 'passive', icon: 'csJar', sets: ['22'],
    desc: '층의 보물을 모두 캐고 떠나면 몽당초가 하나 생깁니다',
    hooks: { on_floor_leave: function (ctx) {   // 녹거나 묻힌 보물이 있으면 '모두 캔' 것이 아니에요. 옛 연장함·큰 덩이도 보물로 쳐요
      var f = ctx.run.d && ctx.run.d.floor; if (!f) return;
      var T = f.cells.filter(function (c) { return c.haz === 'treasure' || c.haz === 'chunk'; });
      if (T.length && T.every(function (c) { return c.removed && !c.melted; })) ctx.addConsumable('stub', 1, '보물을 모두 캠');
    } } },
  { id: 'goblinbag', axis: '소모품', rarity: '희귀', name: '알뜰 주머니', short: '알뜰 주머니', price: 300, kind: 'passive', icon: 'csGoblin', sets: ['22'],
    desc: '밤마다 지도 조각을 뺀 소모품 가운데 가장 많이 가진 것이 하나 더 생깁니다',
    hooks: { on_shop_open: function (ctx) {   // 수가 같으면 칸에서 앞에 있는 것
      var L = (ctx.run.consumables || []).filter(function (e) { return e.id !== 'mapscrap' && e.n > 0; }); if (!L.length) return;
      var best = L[0]; L.forEach(function (e) { if (e.n > best.n) best = e; });
      ctx.addConsumable(best.id, 1, '밤');
    } } },
  { id: 'junkbox', axis: '소모품', rarity: '고급', name: '잡동사니 상자', short: '잡동사니 상자', price: 210, kind: 'passive', icon: 'csJunk', sets: ['22'],
    desc: '서로 다른 소모품을 세 가지 이상 가지고 있으면 보물 값이 20% 높습니다',
    hooks: { on_treasure: function (ctx, ev) { if ((ctx.run.consumables || []).filter(function (e) { return e.n > 0; }).length >= 3) ev.bonus += 0.2; } } },
  // 모아 두는 도구(R152): 소모품을 쓰지 않고 쥐고 있을수록 세져요. 셈은 consHoard 한 곳에서
  { id: 'stubpack', axis: '소모품', rarity: '고급', name: '몽당초 꾸러미', short: '몽당초 꾸러미', price: 180, kind: 'passive', icon: 'csStubPack', sets: ['22'],
    desc: '하루를 시작할 때 가진 몽당초 하나마다 그날 촛불이 1 많습니다', hoard: { cons: 'stub', per: 1, stat: 'candle' } },
  { id: 'bandbox', axis: '소모품', rarity: '고급', name: '붕대 상자', short: '붕대 상자', price: 190, kind: 'passive', icon: 'csBandBox', sets: ['22'],
    desc: '하루를 시작할 때 가진 붕대 셋마다 그날 체력이 1 많습니다', hoard: { cons: 'bandage', per: 3, stat: 'hp' } },
  { id: 'matchchest', axis: '소모품', rarity: '희귀', name: '성냥 궤', short: '성냥 궤', price: 240, kind: 'passive', icon: 'csMatchChest', sets: ['22'],
    desc: '가진 성냥 넷마다 콤보가 1개 단계 더 높이까지 오릅니다', hoard: { cons: 'matchstick', per: 4, stat: 'cap' } },
  { id: 'windguard', axis: '소모품', rarity: '일반', name: '바람막이', short: '바람막이', price: 110, kind: 'passive', icon: 'csLantern', sets: ['22'],
    desc: '촛불이 5 이하일 때 몽당초를 켜면 촛불이 3이 아니라 6 늘어납니다',
    hooks: { on_consumable_use: function (ctx, ev) { var d = ctx.run.d; if (ev.id === 'stub' && d && d.candle <= 5) { ev.candle = (ev.candle || 0) * 2; ctx.proc('몽당초 촛불 두 배'); } } } },
  { id: 'kwakbox', axis: '소모품', rarity: '고급', name: '곽 씨 성냥갑', short: '성냥갑', price: 200, kind: 'passive', icon: 'csMatchbox', sets: ['22'],
    desc: '층마다 한 번, 성냥으로 지뢰를 2개 이상 터뜨리면 성냥이 하나 돌아옵니다',
    hooks: { on_consumable_used: function (ctx, ev) {
      var d = ctx.run.d; if (ev.id !== 'matchstick' || !d || !ev.result || !(ev.result.mines >= 2) || ctx.state.floor === d.floorIdx) return;
      ctx.state.floor = d.floorIdx;   // 이 층에서는 한 번 돌려받았어요
      ctx.addConsumable('matchstick', 1, '성냥이 돌아옴');
    } } },
  { id: 'fadedfuse', axis: '소모품', rarity: '일반', name: '바랜 도화선', short: '바랜 도화선', price: 130, kind: 'passive', icon: 'csFadedFuse', sets: ['22'],
    desc: '바랜 X 칸을 발파하면 촛불이 들지 않습니다',   // 층마다 있는 바랜 X와 지도 조각이 그은 바랜 X 둘 다. 캐릭터의 X 칸 동작도 발파로 쳐요
    hooks: { on_ignite_cost: function (ctx, ev) { if (ev.faded && ev.cost > 0) { ev.cost = 0; ctx.proc('바랜 X · 촛불 0'); } } } },
  { id: 'waistpouch', axis: '소모품', rarity: '고급', name: '허리 주머니', short: '허리 주머니', price: 180, kind: 'passive', icon: 'csWaist', sets: ['22'], consSlotFree: 1,
    desc: '가장 많이 가진 소모품 한 가지는 도구 칸을 차지하지 않습니다' },
  // ==== /소모품 도구 ====
  // 합친 도구: 재료 둘을 가진 밤에 곽 씨가 합쳐 줘요. 상점·선물·연장함에는 나오지 않아요. 재료의 효과를 다 가지고 하나가 더 세져요
  { id: 'bigblast', axis: '발파', rarity: '합침', name: '곽 씨의 큰 발파', short: '큰 발파', price: 490, kind: 'passive', icon: 'bigblast', sets: ['22'], fusion: ['refiner', 'sieve'],   // R135: 긴 도화선이 폭파공만의 것이 되어 재료를 바꿈
    desc: '발파로 터진 지뢰 자리마다 금 알갱이가 남고, 이 금 알갱이로도 콤보가 오릅니다. 발파 한 번에 지뢰가 2개 이상 터지면 휩쓸린 보물이 그을리지 않습니다' },
  { id: 'moontongs', axis: '발파', rarity: '합침', name: '명인 집게', short: '명인 집게', price: 550, kind: 'passive', icon: 'moontongs', sets: [], fusion: ['tongs', 'sieve'],   // R135에서 뺌(해체는 해체공만)
    desc: '발파한 X 칸이 지뢰가 아니면 제값으로 꺼냅니다. X 칸이 모두 지뢰가 아니었으면 촛불도 들지 않습니다. 발파 한 번에 지뢰가 2개 이상 터지면 휩쓸린 보물이 그을리지 않습니다' },
  { id: 'toughcharm', axis: '콤보', rarity: '합침', name: '질긴 부적', short: '질긴 부적', price: 400, kind: 'passive', icon: 'toughcharm', sets: ['22'], fusion: ['gloves', 'amulet'],   // R135
    desc: '배짱 장갑과 곽 씨 부적의 효과를 함께 내고, 둘 다 하루에 두 번씩 쓰입니다' },
  { id: 'deadcrown', axis: '콤보', rarity: '합침', name: '막장 왕관', short: '막장 왕관', price: 490, kind: 'passive', icon: 'deadcrown', sets: ['22'], fusion: ['lastcard', 'crown'],
    desc: '콤보가 4개 단계 더 높이까지 오르고, 체력이 1 남으면 12개 단계 더 높이까지 오릅니다. 보물을 캘 때마다 촛불 1을 얻습니다',
    hooks: { on_treasure: function (ctx, ev) { if (ctx.run.d && ctx.run.d.hp === 1 && !ev.scorch) ctx.addCandle(1, '체력 1'); } } },
  // v2.1에만 있는 도구(수치만 올리는 도구라 재미 보고서에서 뺐어요)
  { id: 'ledger', axis: '열림', rarity: '고급', name: '연쇄 장부', short: '장부', price: 230, kind: 'passive', icon: 'ledger', sets: ['21', '22'],   // v2.2에도 되살림(reviews/23 3.3). 효과는 v2.1 그대로
    desc: '한 번에 15칸 이상 열리면 촛불 3을 얻습니다. 층에 도착하며 열리는 칸은 세지 않습니다',
    hooks: { on_chain_open: function (ctx, ev) { if (!ev.floorStart && ev.count >= 15) ctx.addCandle(3, '한 번에 ' + ev.count + '칸'); } } },
  { id: 'moonsieve', axis: '열림', rarity: '고급', name: '선광 체', short: '선광 체', price: 180, kind: 'passive', icon: 'moonsieve', sets: ['21', '22'],   // v2.2에도 되살림(reviews/23 3.3). 효과는 v2.1 그대로(층에 도착할 때 열린 칸은 세지 않아요)
    desc: '칸이 10개 열릴 때마다 다음 보물 값이 10%씩, 두 배까지 오릅니다. 보물을 캐면 0%로 돌아갑니다',
    badge: function (ctx) { return ctx.state.charge ? ctx.state.charge * 10 : ''; },
    hooks: {
      on_day_start: function (ctx) { ctx.state.charge = 0; ctx.state.acc = 0; },
      on_chain_open: function (ctx, ev) {
        if (ev.floorStart) return;
        var before = Math.floor((ctx.state.acc || 0) / 10);
        ctx.state.acc = (ctx.state.acc || 0) + ev.count;
        var add = Math.floor(ctx.state.acc / 10) - before;
        if (add > 0) { ctx.state.charge = Math.min(10, (ctx.state.charge || 0) + add); ctx.proc('다음 보물 +' + ctx.state.charge * 10 + '%'); }
      },
      on_treasure: function (ctx, ev) { if (ctx.state.charge > 0) { ev.bonus += ctx.state.charge * 0.1; ctx.state.charge = 0; ctx.proc('보물 값 +' + Math.round(ev.bonus * 100) + '%'); } }
    } },
  { id: 'sheet', axis: '분필', rarity: '일반', name: '현장 검수표', short: '검수표', price: 140, kind: 'passive', icon: 'sheet', sets: ['21', '22'],   // v2.2에도 냄(reviews/23 3.4)
    desc: '층을 떠날 때 그은 X가 모두 지뢰였으면 X 하나마다 촛불 1을 얻습니다. 한 층에 6까지입니다',
    hooks: {
      on_floor_leave: function (ctx, ev) {
        if (CONFIG.preset === 'v22') {   // v2.2: 계단이나 올라가기로 떠날 때. 손으로 그은 X만 셉니다(바랜 X, 도구가 그은 X는 빼요). 채점한 X(f.xjOk) + 아직 덮인 X
          if (ev.reason !== 'descend' && ev.reason !== 'return') return;
          var g = ctx.floor(), gok = g.xjOk || 0, gbad = g.xjBad || 0;
          g.cells.forEach(function (c) { if (c.cover !== 'open' && c.mark === 1 && !c.givenX) { if (c.haz === 'mine') gok++; else gbad++; } });
          if (gok && !gbad) ctx.addCandle(Math.min(CONFIG.sheetCap, gok), 'X ' + gok + '개 전부 맞음');
          else if (gbad) ctx.proc('틀린 X ' + gbad + '개');
          return;
        }
        if (ev.reason !== 'descend') return;
        var f = ctx.floor(), ok = f.xOk || 0, bad = f.xBad || 0;
        f.cells.forEach(function (c) { if (c.cover !== 'open' && c.mark === 1) { if (c.haz === 'mine') ok++; else bad++; } });
        if (ok && !bad) ctx.addCandle(Math.min(CONFIG.sheetCap, ok), 'X ' + ok + '개 전부 맞음');
        else if (bad) ctx.proc('틀린 X ' + bad + '개');
      }
    } },
  // 소모품
  { id: 'powder', rarity: '소모품', name: '화약', short: '화약', price: 40, kind: 'consumable', icon: 'powder', sets: ['21'],   // v2.2에는 소모품이 없어요(촛불 4를 사는 것과 같아 유물만 촛불을 바꾼다는 규칙과 어긋남)
    desc: '고른 X 칸을 촛불 없이 발파합니다' },
  { id: 'match', rarity: '소모품', name: '성냥 묶음', short: '성냥', price: 50, kind: 'consumable', icon: 'match', sets: ['21'],
    desc: '촛불이 꺼진 뒤에만 켤 수 있습니다. 켜면 촛불이 10 늘어나 다시 불이 붙습니다' }
];

// 유물: 옛 연장함에서 가끔 나오는 사람 물건. 도구 칸을 쓰지 않고, 팔 수 없고, 그 판 끝까지 남아요(01 15.9)
var KEEPSAKES = [
  { id: 'thickcandle', name: '굵은 초', icon: 'kCandle', desc: '하루 촛불이 10 늘어납니다', candle: 10 },
  { id: 'ironhelm', name: '무쇠 투구', icon: 'kHelm', desc: '체력이 1 늘어납니다', hp: 1 },
  { id: 'boots', name: '가벼운 장화', icon: 'kBoots', desc: '계단을 오갈 때 촛불이 1 덜 듭니다', travel: -1 },
  { id: 'notebook', name: '옛 광부 수첩', icon: 'kBook', desc: '층마다 바랜 X가 하나 더 있고, 바랜 O가 자주 보입니다', faded: { o: [0, 1, 1], x: [1, 2, 3] } },
  { id: 'lamp', name: '큰 등잔', icon: 'kLamp', desc: '층에 도착할 때 주변이 더 넓게 열립니다', lamp: 2 },
  { id: 'gravelnet', name: '자갈 거름망', icon: 'kNet', desc: '자갈이 8칸이 아니라 5칸만 열려도 나옵니다', gravelMin: 5 },
  { id: 'pursestring', name: '질긴 주머니 끈', icon: 'kPurse', desc: '쓰러져도 오늘 주머니를 3분의 1만 잃습니다', collapseLoss: 1 / 3 },
  { id: 'koocard', name: '구 실장 명함', icon: 'kCard', desc: '도장 선물을 넷 중에서 고릅니다', giftPlus: 1 },
  { id: 'rustykey', name: '녹슨 열쇠', icon: 'kKey', desc: '옛 연장함에서 도구를 셋 중에서 고릅니다', boxPlus: 1 },
  { id: 'prayer', name: '아침 기도문', icon: 'kPrayer', desc: '하루를 콤보 2단계에서 시작합니다', streakStart: 2 }
];

var TEXT = {   // 화면 문구: 02 최신본(R55 해요체, R51 '도장' 표기). 인물 대사(구 실장·곽 씨·심 씨)만 인물 말투
  deedTitle: '광산 계약서',
  stampName: ['첫 도장', '두 번째 도장', '마지막 도장'],
  stampName5: ['첫 도장', '두 번째 도장', '세 번째 도장', '네 번째 도장', '마지막 도장'],
  endless: { ask: '광산은 이제 손님 겁니다. 장마가 늦어지는 동안 더 파시겠다면 특약 9번대로 3일마다 관리비를 받겠습니다.', button: '끝없는 갱으로', name: '끝없는 도장', tag: '끝없는 갱',
             ok: ['끝없는 도장 하나 더 찍습니다. 남은 금고 {left}.', '받았습니다. 더 파시겠다면 말리지 않겠습니다.'], fail: ['여기까지입니다. {short} 모자라셨습니다.', '오늘은 받을 수 없겠습니다. 끝없는 갱은 여기서 닫겠습니다.'],
             begin: '끝없는 갱에 들어섰습니다. 3일마다 도장을 찍고, 도장마다 층에 지뢰가 하나씩 늘어납니다', title: '끝없는 갱 {day}일째에서 멈췄습니다', sub: '끝없는 도장 {n}개' },
  firstRun: { deedHand: '아, 이걸 깜빡했습니다. 광산 권리증입니다. 첫 도장은 3일째 밤, 300입니다.', deedTake: '받기', more: '나머지 도장은 권리증과 달력에서 볼 수 있습니다',
              unlocked: '이번 계약에서 열린 것', none: '새로 열린 것이 없습니다', nextUnlock: '다음에 열릴 사람: {name} · {cond}', newChar: '새 사람', newTools: '새 연장', newToolsLine: '심 씨 가게에 {n}종이 들어왔습니다', nextTools: '다음 연장: {name}({day}일째)을 찍으면 {n}종이 더 들어옵니다', toolLocked: '{name}을 한 번이라도 찍으면 심 씨 가게에 들어옵니다',
              fadedBubble: '곽 씨: "바랜 자국이네. 앞사람이 그은 거라 늘 맞네."', boxBubble: '곽 씨: "불이 흔들리는군. 연장함이 묻혀 있네, 이 층 어딘가."',
              progress: '{name}까지 {amt} 중 {have}' },
  charLock: { surveyor: '첫 계약 안내를 마치면 열립니다', defuser: '처음 완납하면 열립니다', gambler: '한 계약에서 도장 셋을 찍으면 열립니다', blaster: '달못 2호 갱을 완납하면 열립니다',
              jeweler: '금잔을 처음 캐면 열립니다', veiner: '한 층에서 O를 다섯 번 맞히면 열립니다', foreman: '처음 쓰러지면 열립니다',
              carpenter: '발파로 터뜨린 지뢰가 모두 합쳐 100개가 되면 열립니다', powderman: '한 층에서 X를 열 칸 긋고 모두 맞히면 열립니다' },
  // 새 캐릭터 다섯의 스킬 한 줄(판 위 기록)
  skill: { gentle: '살살 캐기: 값 +50%',
           vein: '이어 캐기: O 칸 {n}개를 잇달아 캤습니다', veinStop: '이어 캐기가 지뢰에서 멈췄습니다',
           prop: '버팀목: 칸을 묻고 기둥을 세웠습니다. 무엇이 있었는지는 알 수 없습니다', sealed: '기둥을 세운 칸입니다', propBury: '버팀목: 지뢰가 아니었습니다. {name} 묻혀 사라졌습니다', propEmpty: '버팀목: 지뢰가 아니었습니다',
           powder: '화약 캐기: 지뢰에서 화약을 캐냈습니다', powderMiss: '화약 캐기: 지뢰가 아니었습니다. 화약을 잘못 다뤄 체력 -1', powderMelt: '{name} 녹아 버렸습니다',
           propChunk: '버팀목: 큰 덩이 자리라 막을 것이 없습니다' },
  grace: { quote: '첫 도장은 기다려 드리겠습니다. 모자란 {n}, 두 번째 도장 값에 얹어 두겠습니다.', line: '두 번째 도장 값에 {n} 더 얹었습니다. 첫 계약에만 이렇게 기다려 드리고, 이자는 붙지 않습니다' },
  seed: { label: '시드', hint: '비우면 무작위', apply: '이 시드로', copy: '복사', copied: '복사했습니다', other: '다른 판본의 시드라 광산이 다를 수 있습니다', mark: '시드 계약' },
  collapse: ['또 자네군. 주머니는 반만 받겠네.', '숨은 붙어 있군. 그럼 됐네.', '끌어낸 값으로 {n} 받았네. 나머지는 금고에 넣어 두었네.', '내일 보세. 내일이 도장 날은 아니지…'],
  collapseEmber: '불 꺼진 데서 더 쳤군. 다음엔 그냥 나오게.',
  dayEnd: { normal: '오늘 금고에 {n} 넣으셨습니다. 다음 도장까지 {short} 남았습니다.', over: '다음 도장 값은 이미 찼습니다. 남는 돈은 손님 몫입니다.',
            eve: '내일이 도장 찍는 날입니다. {short} 모자랍니다.', chunkLeft: '덩이를 그대로 두고 오셨습니다. 밤사이 무너지면 흙 밑입니다.', emberT: '불이 꺼진 뒤에도 {n}개를 더 캐셨습니다. 장부에 따로 적어 두겠습니다.' },
  // 02 6.1 도장 찍는 날 밤(구 실장 대사). {mul}은 내일부터의 시세
  pay: {
    1: { ok: ['{amt} 받았습니다. 첫 도장 찍습니다.', '오늘부터 이 갱은 손님 앞으로 잡아 둡니다. 내일부터 캐 오시는 것은 시세 ×{mul} 값으로 받겠습니다.', '금고에 {left} 남았습니다. 두 번째 도장 날 조건은 아래에 적어 두었습니다.'],
         fail: ['{short} 모자랍니다. 계약은 여기까지입니다.', '3일은 짧습니다. 다들 그렇게 말씀하십니다.', '도장은 다음에 찍겠습니다. 장마가 걷히면 이 갱은 다른 손님에게 다시 나갑니다.'] },
    2: { ok: ['두 번째 돈, 중도금 {amt} 받았습니다. 도장 둘입니다.', '여기까지 오는 분이 절반입니다. 내일부터 시세는 ×{mul}입니다.', '{left} 남았습니다. 영수증은 권리증 뒷면으로 갈음합니다.'],
         fail: ['{short} 모자랍니다. 특약 5번에 따라 계약을 해지합니다.', '먼저 내신 도장 값은 돌려드리지 않습니다. 계약서 첫 장에 있습니다.', '시세 ×3은 도장 둘부터입니다. 하나로는 안 됩니다.'] },
    3: { ok: ['마지막 돈, 잔금 {amt} 받았습니다. 도장 셋입니다. 이제 손님 광산입니다.', '권리증 드립니다. 장마가 와도 이제 손님 갱입니다.', '금고에 {left} 남기셨습니다. 장부에 적어 두겠습니다.'],
         fail: ['{short} 모자랍니다. 도장 둘에서 해지하는 건 저도 아깝습니다.', '장마가 옵니다. 갱이 물에 잠기면 저도 못 엽니다.', '낸 돈은 돌려드리지 않습니다. 장마가 걷히면 같은 갱이 같은 값으로 다른 손님에게 나갑니다.'] }
  },
  pay5: {   // 도장 다섯 번(v22). 구 실장 대사
    1: { ok: ['{amt} 받았습니다. 첫 도장 찍습니다.', '오늘부터 이 갱은 손님 앞으로 잡아 둡니다.', '금고에 {left} 남았습니다. 다음 도장도 3일 뒤입니다.'],
         fail: ['{short} 모자랍니다. 계약은 여기까지입니다.', '3일은 짧습니다. 다들 그렇게 말씀하십니다.', '도장은 다음에 찍겠습니다. 장마가 걷히면 이 갱은 다른 손님에게 다시 나갑니다.'] },
    2: { ok: ['1차 중도금 {amt} 받았습니다. 도장 둘입니다.', '손이 빨라지셨습니다. 9일째 밤에 또 뵙겠습니다.', '금고에 {left} 남았습니다.'],
         fail: ['{short} 모자랍니다. 도장은 하나에서 멈춥니다.', '먼저 내신 도장 값은 돌려드리지 않습니다. 특약 2번입니다.', '장마가 걷히면 이 갱은 다른 손님에게 다시 나갑니다.'] },
    3: { ok: ['2차 중도금 {amt} 받았습니다. 도장 셋, 절반을 넘으셨습니다.', '다음 3차 중도금은 이번 값의 두 배입니다.', '{left} 남았습니다.'],
         fail: ['{short} 모자랍니다. 특약 5번에 따라 계약을 해지합니다.', '여기까지 오는 분이 절반입니다.', '낸 돈은 돌려드리지 않습니다.'] },
    4: { ok: ['3차 중도금 {amt} 받았습니다. 도장 넷입니다.', '장마까지 3일입니다. 잔금은 15일째 밤에 받습니다.', '{left} 남았습니다.'],
         fail: ['{short} 모자랍니다. 특약 5번에 따라 도장 셋에서 해지합니다.', '이번 철에 네 번째 도장에서 멈추신 분이 손님까지 일곱입니다.', '장마가 걷히면 같은 갱이 같은 값으로 다른 손님에게 나갑니다.'] },
    5: { ok: ['잔금 {amt} 받았습니다. 도장 다섯입니다. 이제 손님 광산입니다.', '권리증 드립니다. 장마가 와도 이제 손님 갱입니다.', '금고에 {left} 남기셨습니다. 장부에 적어 두겠습니다.'],
         fail: ['{short} 모자랍니다. 도장 넷에서 해지하는 건 저도 아깝습니다.', '장마가 옵니다. 갱이 물에 잠기면 저도 못 엽니다.', '낸 돈은 돌려드리지 않습니다. 장마가 걷히면 같은 갱이 같은 값으로 다른 손님에게 나갑니다.'] }
  },
  payFixed: { stamp: '도장 {n}개: 내일부터 캔 값 ×{mul}', stamp2: '도장 {n}개: {change}', next0: '다음은 {name} {amt} · {day}일째', next1: '다음은 {name} {amt} · {day}일째. 그날 변덕은 아래에 있습니다', next2: '다음은 {name} {amt} · {day}일째. 그날 변덕 둘은 아래에 있습니다' },
  // 02 6.1 게시판 시세 표기
  rate: { 0: '도장 0개: 캔 값 ×{mul} · 금 알갱이 {g} · 청록 보석 {b} · 금잔 {r}. 도장 1개면 ×{next}입니다',
          1: '도장 1개: 캔 값 ×{mul} · 금 알갱이 {g} · 청록 보석 {b} · 금잔 {r}. 도장 2개면 ×{next}입니다',
          2: '도장 2개: 캔 값 ×{mul} · 금 알갱이 {g} · 청록 보석 {b} · 금잔 {r}. 장마까지 이 값입니다' },
  // 02 6.2
  voidBody: ['{day}일째 밤, {short} 모자랐습니다. 갱구는 잠겼고, 장마가 걷히면 다른 손님에게 다시 나옵니다', '권리증에 도장 {n}개를 찍었습니다. {total}개를 다 찍어야 광산이 넘어옵니다', '도구는 갱 안에 두고 나왔습니다. 다음 계약은 1일째, 첫 도장부터입니다'],
  deedBack: '특약 7번: 장마로 갱이 잠긴 동안 생긴 일은 매수인이 책임집니다.',   // 권리증 뒷면 작은 글씨(문서 속 글, 02 5.3). 예전 반전 문구는 R164로 뺐어요
  deedNext: '번호가 큰 갱도 장부에 있습니다. 값은 같고, 특약이 한 줄씩 늘어납니다.',
  // 02 6.7
  chunk: { morning4: '오늘 지하 {n}층에 큰 덩이가 묻혀 있습니다. 네 칸이 네모로 붙어 있습니다', morning6: '오늘 지하 {n}층에 큰 덩이가 묻혀 있습니다. 가로 세 칸, 세로 두 칸, 여섯 칸짜리입니다',
           where: '이 층 어딘가에 큰 덩이가 있습니다',
           floor: '큰 덩이 층 · 숫자는 덩이를 칸마다 따로 셉니다', awake: '벽이 울립니다. 덩이 둘레 지반이 흔들리기 시작했습니다', awakeBar: '지반 흔들림 · 이 층에서는 한 번 캘 때 촛불이 2 듭니다',
           napArrive: '벽이 이미 울리고 있습니다. 덩이 둘레 지반이 들떠 있습니다',
           last: '한 칸 남았습니다. 천장에서 흙이 떨어집니다', done: '덩이가 빠졌습니다. 지반은 아직 흔들립니다', leave: '큰 덩이가 {n}칸 남았습니다. 다 캐지 않으면 값을 받지 못합니다. 그래도 떠나시겠습니까?',
           fizzle: '불발 · 큰 덩이는 발파로 안 열립니다' },
  fizzle: { empty: '불발 · 촛불 -{n}', melt: '불발 · 보물이 녹아 없어졌습니다', meltName: '불이 닿은 {name} 녹아 버렸습니다', meltFirst: '보물도 불이 닿으면 녹습니다. X는 지뢰가 확실한 칸에만 그으십시오' },
  // 02 6.8 불씨와 올라가기
  ember: { start: '촛불이 꺼졌습니다. 불씨가 {n} 번 남았습니다', bar: '숫자는 안 보입니다. 분필 표시는 보입니다', last: '마지막 불씨입니다', mine: '어둠 속에서 지뢰가 터졌습니다. 쓰러졌습니다', out: '불씨가 다했습니다. 벽을 더듬어 갱 밖으로 나왔습니다',
           relit: '불이 다시 붙었습니다. 남은 불씨 {n}개는 그대로입니다', noFire: '불씨로는 발파를 할 수 없습니다' },
  lowLight: '촛불이 15 남았습니다. 멀리 있는 숫자는 흐리게 보입니다',   // 01 4.3
  shopTalk: ['도장 값 모으는 중이면 구경만 해. 사라고 조르는 집 아니야.', '저 끝 게 제일 좋은 거야. 아니, 제일 비싼 거지.', '진열은 그대로 둘게. 산 자리는 비워 두고.'],
  boardTalk: '주문서 두 장 붙여 놨어. 한 장만 떼 가.',
  // 02 6.9 강조 말풍선 7개(키 이름 없음)
  bubbles: {
    gravel: '부서진 바위에서 자갈이 나옵니다. 조금이지만 쌓입니다',
    ember: '불씨일 때 지뢰를 터뜨리면 체력이 남아 있어도 쓰러집니다',
    gold: '금빛 점이 찍힌 숫자는 큰 덩이에 닿아 있습니다'
  },
  // 02 6.9 조작 안내(마우스 동작으로만)
  ops: { chalk: '오른쪽 클릭으로 분필을 긋습니다. X, O, 지움 순서입니다',
         probe: '알아볼 칸을 누르십시오. 촛불이 2 듭니다. 그만두려면 오른쪽 클릭을 하십시오',
         powder: '화약으로 터뜨릴 X 칸을 누르십시오. 그만두려면 오른쪽 클릭이나 버튼을 다시 누르십시오',
         needX: 'X를 그은 칸에만 쓸 수 있습니다', noX: '먼저 오른쪽 클릭으로 X를 그으십시오', xCell: 'X 칸입니다. 캐려면 오른쪽 클릭으로 X를 지우고, 터뜨리려면 발파를 쓰십시오',
         aimed: '한 번 더 누르면 캡니다 · 촛불 −{n}', stair: '계단을 한 번 더 누르면 내려갑니다', stairBlocked: '계단이 막혀 있어 오늘은 더 내려갈 수 없습니다',
         noPath: '가는 길이 없습니다', returnAsk: '오늘은 여기서 올라가시겠습니까? 버리는 촛불 {c} · 금고로 가는 주머니 {p}' },
  stairShown: '계단 자리는 처음부터 보입니다. 숫자를 읽어 그곳까지 갈 길을 찾으십시오',
  candleOut: '촛불이 다 탔습니다. 오늘은 여기까지입니다',
  chord: { need: '주변에 그은 X·O 수가 숫자와 같을 때 한꺼번에 열 수 있습니다', none: '주변에 열 칸이 없습니다', hint: '한 번 더 누르면 주변 칸을 한꺼번에 엽니다 · 촛불 −{n}' },
  reward: { title: '도장 선물', enter: '도장 기념입니다. 하나 고르십시오.', cashEnter: '도구가 싫으시면 금고에 {cash} 넣어 드리겠습니다.', button: '이걸로 받기', cash: '금고에 {cash} 받기', full: '도구 칸이 가득 찼습니다. 도구를 팔거나 소모품을 버려 칸을 비우면 고를 수 있습니다' },
  // 판 위 옛 연장함(곽 씨 대사는 하게체)
  box: { arrive: '촛불이 크게 흔들립니다. 이 층 어딘가에 옛 연장함이 묻혀 있습니다', dug: '옛 연장함을 캤습니다. 안에 든 도구 가운데 하나를 고릅니다', scorched: '그을린 연장함입니다. 쓸 만한 건 하나뿐입니다',
         melt: '불이 닿은 옛 연장함이 녹아 버렸습니다', title: '옛 연장함', kwak: ['형님들 쓰던 거로군. 하나 골라 가게.', '녹은 털었네. 고르게.', '이런 게 아직 묻혀 있었구먼.'],
         kwakScorch: '그을려서 하나밖에 못 건졌네.', full: '도구 칸이 가득 찼습니다. 내려놓을 도구를 고르면 곽 씨가 값의 4분의 1에 사 갑니다', pass: '곽 씨에게 넘기기 +{n}', passEmpty: '곽 씨에게 넘기기 +{n} (고물값)',
         passed: '곽 씨가 연장함을 받아 갔습니다. 주머니 +{n}', dropped: '{name} 곽 씨에게 넘겼습니다. 주머니 +{n}', took: '{name} 챙겼습니다' },
  // 도장 날 금고가 모자랄 때(구 실장은 합니다체, 심 씨는 반말)
  short: { quote: '오늘 밤 안에 채우시면 도장 찍습니다.', sell: '도구를 팔아 채우기', loanAsk: '모자란 {short}, 내가 빌려줄게. 다음 도장 날 도장 값이랑 같이 {repay} 갚아.', loan: '심 씨에게 빌리기: 지금 {short} 받고, 다음 도장 날 {repay} 더 내기',
           loanUsed: '심 씨 급전은 한 계약에 한 번입니다', lastNo: '마지막 도장은 빌릴 수 없습니다', giveUp: '계약 해지', payNow: '도장 찍기', loanLine: '심 씨 빚 {n} · 다음 도장 날 도장 값과 함께 냅니다' },
  keep: { dug: '옛 연장함을 캤습니다. 안에 유물이 하나 들어 있습니다', title: '옛 연장함 · 유물', kwak: '사람 물건이로군. 챙기든 두고 가든 자네 뜻이네.', take: '챙기기', leave: '두고 가기',
          took: '{name} 챙겼습니다. 이번 계약이 끝날 때까지 남습니다', left: '유물을 두고 왔습니다', note: '유물은 도구 칸을 쓰지 않고, 팔 수 없고, 이번 계약이 끝날 때까지 남습니다', row: '유물' },
  faded: { locked: '오래된 자국이라 지워지지 않습니다', lockedGiven: '확실한 지뢰라 지워지지 않습니다' },
  unknownTool: '이름 모를 연장', unknownKeep: '이름 모를 유물', revealed: '이름이 열렸습니다',
  // 첫 판 첫 보물 강제 튜토리얼(R142): 화면을 어둡게 하고 빛나는 칸만 남겨 캐게 해요. 곽 씨 하게체, 끝 줄은 합니다체
  coach: { skip: '안내 건너뛰기', skipAsk: '첫 계약 안내를 건너뛰겠습니까? 이번 계약에서는 처음 만나는 장면 안내도 띄우지 않습니다. 내용은 모두 안내서에 있습니다.', skipYes: '건너뛰기', skipNo: '계속 배우기', treasure: '여기 숫자는 지뢰찾기와 다르네. 주변 8칸의 지뢰와 보물을 함께 세지. 빛나는 칸을 캐 보게.', treasureDone: '숫자 1이 센 것은 이 보물이었습니다.',
           mine: '이번엔 빛나는 이 칸을 캐 보게. 무엇이 나와도 괜찮네.', mineDone: '지뢰였네. 다치면 체력이 줄고, 셋을 다 잃으면 쓰러지네. 처음이니 붕대를 감아 주지.',
           markO: '분필도 써 보세. 오른쪽 클릭을 할 때마다 X, O, 지움 차례로 바뀌네. 보물이 있을 것 같은 이 칸을 오른쪽 클릭으로 두 번 눌러 O를 그어 보게.', markONudge: '빛나는 칸에 오른쪽 클릭을 두 번 해서 O를 긋게.',
           digO: 'O는 보물이라고 적어 둔 메모일세. 누르면 그냥 캐지. 캐 보게.', digONudge: '빛나는 O 칸을 눌러 캐게.',
           mark: '이번엔 지뢰 같은 칸이네. 오른쪽 클릭 한 번으로 X를 그어 보게. X는 여기 지뢰가 있다는 표시일세.', markNudge: '빛나는 칸에 오른쪽 클릭으로 X를 긋게.',
           blast: 'X 칸을 누르면 발파하네. 촛불 4가 들고, 지뢰면 주변이 한꺼번에 열리지. 지뢰가 아니면 그 칸 보물이 녹으니 조심하게.', blastDone: '발파로 지뢰를 지우고 주변을 열었습니다.', blastNudge: '빛나는 X 칸을 눌러 발파하게.',
           tour: [['candleBox', '촛불. 바위를 캘 때마다 하나씩 타고, 다 타면 그날은 끝이네. 오른쪽 하트가 체력일세.'],
                  ['sign', '표지판일세. 층마다 보물 묻히는 법이 다르니, 들어서면 이것부터 읽게.'],
                  ['stairSt', '아직 묻혀 있는 보물하고 지뢰 수.'],
                  ['streakBox', '보물을 잇달아 캐면 콤보가 올라 값이 커지지. 지뢰를 치면 끊기네.'],
                  ['pocketBox', '오늘 캔 돈은 주머니에 들어가네. 쓰러지면 절반을 잃으니, 넉넉하면 올라가기로 금고에 넣게.'],
                  ['vaultBox', '금고 돈으로 3일마다 도장을 찍네. 다음 도장까지 얼마 남았는지 여기 있지.'],
                  ['toolsBox', '도구 칸. 밤에 심 씨한테 산 게 여기 들어가네.'],
                  ['charBox', '자네가 누군지 적힌 칸이네. X 칸이나 O 칸을 누르면 무엇을 하는지 나와 있지.'],
                  ['descBox', '마우스를 올린 칸이 무엇인지, 누르면 어떻게 되는지는 여기 나오네.'],
                  ['runBar', '날짜, 달력, 설정. 도장 날은 달력에 있네.']], next: '다음', last: '시작하기',
           shopBuy: '밤마다 심 씨 상점이 열리네. 금고 돈으로 도구를 사면 내일부터 도구 칸에서 힘을 쓰지. 하나 골라 사기를 눌러 보게.',
           shopLook: '밤마다 심 씨 상점이 열리네. 금고 돈으로 도구를 사면 내일부터 도구 칸에서 힘을 쓰지. 오늘은 돈이 모자라니 구경만 하게.',
           shopReroll: '다른 물건을 누르면 진열이 바뀌네. 누를 때마다 값이 오르고, 다음 밤엔 다시 40부터일세.',
           shopDay: '다 됐으면 다음 날로 가게. 내일은 오늘 산 도구를 들고 내려가지.',
           pay: '3일마다 도장 날이네. 그날 밤 금고 돈으로 값을 내면 도장이 찍히고, 다섯이면 광산은 자네 것일세. 모자라면 계약은 거기서 끝이네.',
           gift: '도장을 찍으면 구 실장이 선물을 주네. 도구 셋 가운데 하나를 고르거나 금고 돈을 받게.',
           chord: '이 숫자 주변에 그은 표시 수가 숫자와 같아졌네. 서 있는 숫자를 한 번 더 누르면 나머지를 한꺼번에 여네. 촛불은 1일세.', chordNudge: '서 있는 숫자를 한 번 더 누르게.',
           screenNudge: '빛나는 단추를 누르게.',
           stair: '저기 계단 보이지? 바위를 다 깰 건 없네. 계단 바위를 캐고, 올라서서 한 번 더 누르게.', fork: '여기서 다음 층을 고르네. 내려가면 촛불이 들고 이 층으로는 돌아올 수 없네. 아직 캘 게 남아 보이니 오늘은 더 파기를 누르게.',
           forkDone: '계단은 언제든 다시 누르면 됩니다. 이제 마음껏 캐십시오.', nudge: '거기 말고 빛나는 데를 누르게.', forkNudge: '아직 내려가지 말고 더 파기를 누르게.', who: '곽 씨', note: '곽 씨의 낙서', ok: '확인', close: '닫기', tipWho: '처음' },
  gradePenText: { candle: '하루 촛불이 {n}입니다', capMinus: '콤보가 끝까지 올라도 {n}개 단계 낮은 데서 멈춥니다', mines: '층마다 지뢰가 {n}개 더 묻힙니다', stair: '계단을 내려갈 때 촛불이 {n} 더 듭니다', shopMinus: '상점 진열이 {n}개 줄어듭니다', collapseAll: '쓰러지면 오늘 주머니를 모두 잃습니다', noGift: '도장 선물이 없습니다', hp: '최대 체력이 {n} 줄어듭니다', none: '불리한 조건이 없습니다', added: '새로' },
  blasterMiss: '지뢰가 아닌 X가 {k}칸 섞여 있었습니다. 촛불 -{n}.',
  fuse: { talk: '이 둘, 합쳐지겠네. 품삯은 안 받네.', hint: '곽 씨: "이건 연장함에서 나온 옛 연장과 짝이 맞으면 합칠 수 있겠네."', boxHint: '곽 씨: "옛 연장이군. 이건 뭔가하고 합쳐지는데…"', recipe: '합치기: {mate} 합치면 {name} · 둘 가운데 하나는 연장함에서 나온 것이어야 합니다', old: '연장함에서 나온 옛 연장', button: '합치기', done: '곽 씨가 {a} {b} 합쳐 {name} 만들었습니다' },
  chunkShownFloor: '큰 덩이 층 · 금빛 테두리가 덩이 자리입니다. 숫자는 덩이를 칸마다 따로 셉니다',
  stageChange: { mul: '내일부터 캔 값 ×{mul}', deep: '내일부터 갱이 한 층 깊어져 지뢰도 보물도 늘어납니다', same: '캔 값은 그대로입니다' },
  daily: '오늘의 광산',
  deeper: '깊을수록 보물이 많고 비싼 보물이 잘 나옵니다. 지뢰도 늘고, 내려가는 촛불도 늘어납니다',
  // 용어 설명(화면에서 마우스를 올리면 떠요). 07 용어집과 같은 뜻, 해요체 한두 줄
  terms: {
    '콤보': '지뢰를 치지 않고 보물을 연달아 캐면 콤보가 1개 단계씩 오르고, 8단계까지 오르면 보물 값이 세 배입니다. 지뢰를 치면 0단계로 돌아갑니다',
    '오늘 주머니': '오늘 캔 돈입니다. 올라가면 금고로 옮깁니다. 쓰러지면 절반을 잃습니다',
    '금고': '모아 둔 돈입니다. 도장 값을 내고 도구를 삽니다. 쓰러져도 줄지 않습니다',
    '도장': '광산 값을 나눠 낼 때마다 권리증에 도장을 찍습니다. 도장 찍는 날 밤에 금고가 모자라면 계약이 끝납니다',
    '촛불': '하루 동안 일할 수 있는 양입니다. 바위를 캐면 1, 발파하면 4, 계단을 내려가면 2 + 도착하는 층 번호만큼 탑니다. 다 타면 그날은 끝납니다',
    '체력': '지뢰를 치면 1 줄어듭니다. 0이 되면 쓰러져서 오늘 주머니의 절반을 잃습니다. 다음 날 다시 찹니다',
    '광맥': '그 층에 보물이 묻힌 규칙입니다. 규칙을 알면 숫자만으로는 모르는 칸이 보물인지 지뢰인지 가릴 수 있습니다',
    '발파': '촛불 4를 써서 X를 그은 칸에 불을 붙입니다. 지뢰면 다치지 않고 터져서 주변이 열립니다. 보물이면 녹아 없어집니다',
    '두드려 보기': '고른 칸 하나가 지뢰인지 아닌지 알려 줍니다. 촛불이 2 듭니다',
    '가진 도구': '갖고만 있어도 효과가 나는 도구입니다. 칸이 가득 차면 하나를 팔거나 바꿔서 자리를 만듭니다',
    '옛 연장함': '지하 2층부터 가끔 보물 자리에 묻혀 있습니다. 숫자에는 보물로 셉니다. 캐면 도구 하나를 고르거나 유물을 챙기고, 불에 닿으면 녹습니다',
    '버튼으로 쓰는 것': '버튼을 누르고 갱에서 칸을 골라 씁니다',
    '남은 보물·지뢰': '이 층에 아직 묻혀 있는 보물과 지뢰의 수입니다. 다 세면 마지막 칸도 알 수 있습니다',
    '큰 덩이': '도장 찍는 날 묻히는 큰 보물입니다. 금빛 테두리 안 칸을 다 캐야 값을 받습니다',
    '지하 층': '깊을수록 보물이 많고 비싼 보물이 잘 나옵니다. 지뢰도 늘고, 내려가는 촛불도 늘어납니다',
    '시세': '도장을 찍으면 다음 날부터 캔 값이 오르거나 갱이 깊어집니다'
  },
  // 지뢰를 밟았을 때 알 수 있던 칸이었는지 한 줄(재미 보고서 1주차)
  mineJudge: { known: '피할 수 있었던 칸입니다. 숫자와 표지판만으로 지뢰임을 알 수 있었습니다', bet: '보물 아니면 지뢰인 칸이었습니다. 이번에는 지뢰였습니다', unknown: '숫자만으로는 가리기 어려운 칸이었습니다' },
  // R56 계단 빛 번짐(02 6.9 기록 창)
  light: { first: '저쪽 바닥에 빛이 번져 있습니다. 계단이 가까이 있습니다', none: '오늘은 어디에도 빛이 안 샙니다',
           graffiti: '빛이 새는 쪽에 계단이 있습니다.', rock: '빛이 새는 바위 밑이 계단입니다.' },
  // 02 6.11 중개소 선물
  gift: { title: '중개소 선물', enter: '계약 기념입니다. 셋 가운데 하나 가져가십시오.', enter2: '고르신 건 장마까지 손님 겁니다. 그 뒤엔 갱에 두고 나오셔야 합니다.', button: '이걸로 받기', after: '나머지 둘은 심 씨 가게에 나올 수도 있습니다. 그땐 제값입니다.' },
  // 02 6.12 오프닝 3컷
  opening: [
    { cap: '헐값에 나온 폐광이 하나 있었습니다. 헐값에는 늘 까닭이 있습니다.' },
    { who: '구 실장', cap: '장마가 오면 갱은 물에 잠깁니다. 그 전 15일 동안 세 번에 나눠 받겠습니다.' },
    { cap: '가진 것은 촛불 하나와 곡괭이 한 자루뿐입니다. 갱구 옆에서 구조꾼 곽 씨가 손을 들었습니다.' }],
  // 안내서와 처음 만남 풀이(R124). flow는 목적과 흐름, basic은 늘 열린 항목, meet는 처음 만나면 열리는 항목
  guide: {
    title: '안내서', goalH: '목적', flowH: '하루와 계약의 흐름', basicH: '기본', meetH: '만난 것', unmet: '아직 만나지 않았습니다', note: '처음',
    goal: '장마가 오기 전 15일 동안 광산 값을 다섯 번에 나눠 냅니다. 3일마다 밤에 도장을 찍고, 다섯 번째 도장을 찍으면 광산은 손님 것입니다. 도장 찍는 날 금고가 모자라면 계약이 끝납니다.',
    flow: [['낮', '촛불을 들고 갱에 내려가 숫자를 읽으며 바위를 깨고 보물을 캡니다. 촛불이 다 타거나 올라가기를 누르면 하루가 끝납니다.'],
           ['층', '계단으로 내려갈수록 보물이 많고 비쌉니다. 갈림길에서 다음 층의 광맥을 고릅니다.'],
           ['밤', '오늘 주머니가 금고로 들어갑니다. 상점에서 도구를 사거나 팝니다.'],
           ['도장 찍는 날', '3일마다 밤에 금고에서 도장 값을 냅니다. 도장마다 선물을 하나 고르고, 그 뒤로 캔 값이 오르거나 갱이 깊어집니다.'],
           ['계약 끝', '마지막 도장을 찍고 금고에 남은 돈이 점수입니다. 마지막 도장 뒤에는 끝없는 갱에서 더 버틸 수 있습니다.']],
    basic: [['숫자', '숫자는 주변 8칸의 아직 안 깨진 지뢰와 보물을 합친 수입니다.'],
            ['콤보', '보물을 연달아 캐면 콤보가 1개 단계씩 오르고, 8단계까지 오르면 보물 값이 세 배입니다. 지뢰를 치면 0단계로 돌아갑니다.'],
            ['체력', '지뢰를 치면 1 줄어듭니다. 0이 되면 쓰러져서 오늘 주머니의 절반을 잃습니다.'],
            ['광맥', '층마다 보물이 묻힌 규칙이 하나 있고, 화면 위 표지판에 적혀 있습니다. 규칙을 알면 숫자만으로는 모르는 칸도 가릴 수 있습니다.'],
            ['분필', '오른쪽 클릭할 때마다 X, O, 지움 순서로 바뀝니다. 지뢰나 보물이라고 생각한 칸에 적어 두는 표시입니다.'],
            ['발파', 'X를 그은 칸을 누르면 촛불 4를 써서 불을 붙입니다. 지뢰면 다치지 않고 터지고, 보물이면 녹아 없어집니다.'],
            ['주변 한꺼번에 열기', '숫자만큼 주변에 X나 O를 그었으면, 그 숫자를 한 번 더 눌러 나머지 덮인 칸을 한꺼번에 엽니다. 촛불은 1만 듭니다.']],
    meet: {
      flow: ['밤과 도장', '하루는 갱에서 캐고 밤에는 상점에 들릅니다. 3일마다 밤에 도장을 찍고, 다섯 번째 도장이면 광산은 손님 것입니다. 흐름은 일시 정지의 안내서에 늘 있습니다.'],
      gift: ['도장 선물', '도장을 찍은 밤마다 도구 셋 가운데 하나를 고르거나 금고 돈을 받습니다. 마지막 도장에는 없습니다.'],
      box: ['옛 연장함', '지하 2층부터 가끔 보물 자리에 묻혀 있습니다. 숫자에는 보물로 셉니다. 캐면 그 자리에서 도구 하나를 고릅니다.'],
      relic: ['유물', '옛 연장함에 가끔 사람 물건이 들어 있습니다. 도구 칸을 쓰지 않고, 팔 수 없고, 이번 계약이 끝날 때까지 남습니다.'],
      fuse: ['도구 합치기', '도장을 찍은 밤, 짝이 맞는 도구 둘을 가지고 있으면 곽 씨가 하나로 합쳐 줍니다. 둘 가운데 하나는 옛 연장함에서 나온 것이어야 합니다.'],
      reroll: ['다른 물건', '상점 진열을 새 물건으로 바꿉니다. 한 밤에 누를 때마다 값이 40씩 오르고, 다음 밤에 40으로 돌아갑니다.'],
      chunk: ['큰 덩이', '도장 찍는 날마다 큰 보물이 묻힙니다. 금빛 테두리 안 칸을 다 캐야 값을 받고, 숫자는 덩이를 칸마다 따로 셉니다.'],
      faded: ['바랜 분필 자국', '앞서 다녀간 광부가 그은 X와 O입니다. 늘 맞고, 오른쪽 클릭으로도 바뀌지 않습니다.'],
      loan: ['심 씨 급전', '도장 값이 모자란 밤, 한 계약에 한 번 심 씨에게 모자란 만큼 빌릴 수 있습니다. 다음 도장 날 도장 값에 얹어 더 갚습니다.'],
      endless: ['끝없는 갱', '장마가 늦어지면 마지막 도장 뒤에도 3일마다 관리비로 1.5배 도장을 찍으며 버틸 수 있습니다. 버틴 날이 기록이 됩니다.'],
      payoff: ['남은 도장 모두 찍기', '금고가 남은 도장 값을 모두 덮었습니다. 지금 한꺼번에 내고 계약을 끝낼 수 있습니다. 끝낸 뒤 끝없는 갱으로 이어 갈 수도 있습니다. 더 캐서 남길 돈을 늘리려면 그대로 다음 날로 가면 됩니다.']
    }
  },
  axisName: { '콤보': '콤보 도구', '발파': '발파 도구', '와르르': '와르르 도구', '분필': '분필 도구', '정보': '정보 도구', '열림': '열림 도구', '보물': '보물 도구', '깊이': '깊이·하루 도구', '금고': '금고·칸 도구', '소모품': '소모품 도구', '': '두루 쓰는 도구' },
  // 깊이·하루·금고·칸 도구가 남기는 기록과 하루 끝 화면 줄
  vaultTools: { kwakBack: '곽 씨 표식: 어제 떨어뜨린 돈의 절반 {n}을 되찾았습니다', toothLoss: '금 이빨: 다쳐서 오늘 주머니 {n}을 잃었습니다',
                kwakLine: '그중 곽 씨 표식으로 되찾은 돈', toothLine: '그중 금 이빨로 잃은 돈', vaultNote: '금고로 바로', moved: '{name} 자리를 옮겼습니다',
                cart: '광차', moveHint: '도구를 끌어 다른 칸에 놓으면 자리가 바뀝니다' }
};


// 소모품(reviews/24, R128): 상점에서 팔지 않고 도구·옛 연장함에서 얻어요. 도구 칸 하나에 같은 것이 개수 제한 없이 쌓이고, 칸을 눌러서 써요.
// 팔 수 없고 버릴 수 있어요(0). id는 도구·유물 id와 겹치지 않게 지어요(v2.1 도구 '성냥 묶음'이 match라서 성냥은 matchstick)
var CONSUMABLES = [
  { id: 'matchstick', name: '성냥', icon: 'cMatch', target: 'x', desc: '성냥을 누른 뒤 X 칸을 누르면 촛불 없이 발파합니다' },
  { id: 'bandage', name: '붕대', icon: 'cBandage', desc: '누르면 체력 1을 되찾습니다' },
  { id: 'stub', name: '몽당초', icon: 'cStub', desc: '누르면 촛불이 3 늘어납니다' },
  { id: 'mapscrap', name: '지도 조각', icon: 'cMap', desc: '누르면 이 층에서 아직 숫자로 알 수 없는 지뢰 하나에 바랜 X가 그어집니다' }
];
TEXT.cons = {
  kind: '소모품', got: '{name} {n}개를 챙겼습니다', noRoom: '도구 칸이 가득 차서 {name} 챙기지 못했습니다', dropped: '{name} 버렸습니다',
  armed: '성냥을 켰습니다. 촛불 없이 발파할 X 칸을 누르십시오', cancel: '오른쪽 클릭이나 성냥을 다시 누르면 그만둡니다', xHint: '누르면 촛불 없이 터뜨립니다', have: '지금 {n}개',
  hpFull: '체력이 가득합니다. 붕대는 그대로 둡니다', mapNone: '이 층에는 숫자로 모르는 지뢰가 남아 있지 않습니다. 지도 조각은 그대로 둡니다',
  bandage: '붕대를 감았습니다. 체력이 {n} 늘었습니다', stub: '몽당초를 켰습니다. 촛불이 {n} 늘었습니다', mapscrap: '지도 조각을 펼쳤습니다. 지뢰 하나에 바랜 X가 그어졌습니다',
  noSell: '팔 수 없습니다. 버리면 돈을 받지 않습니다', dropAsk: '{name} {n}개를 버리시겠습니까? 돈은 받지 않습니다', drop: '버리기', boxNote: '소모품 · 같은 것끼리 한 칸에 쌓입니다'
};
TEXT.guide.meet.cons = ['소모품', '도구 칸에 들어가는 한 번 쓰는 물건입니다. 같은 것은 한 칸에 쌓이고, 칸을 눌러서 씁니다. 다 쓰면 칸이 빕니다. 팔 수 없고, 버릴 수는 있습니다.'];
// 도 씨 평상(R167, R168, R170, R171, reviews/29): 저녁마다 심 씨 가게 앞 평상에서 대놓고 여는 판. 설명은 합니다체, 도 씨 말은 능청스러운 반말(문장 둘까지, 느낌표 없음). 화면에 확률은 쓰지 않아요(02 2장)
TEXT.backRoom = {
  door: '도 씨 평상', title: '도 씨 평상', tabShop: '심 씨 가게', tabPq: '도 씨 평상', tabDone: '오늘은 끝', who: '도 씨', again: '한 판 더',
  meetWho: '심 씨', meet: '저녁마다 도 씨가 우리 가게 앞 평상에서 판을 벌여. 구경은 공짜고, 돈 거는 건 자네 맘이야.',   // 첫 만남 강제 안내(심 씨 한마디)
  stakeH: '판돈', vault: '금고', reset: '다시', bet: '걸기', leave: '나가기',
  stakeNone: '판돈 단추를 누르십시오', stakeSum: '판돈 {n}', poor: '금고에 100이 없어 판에 앉을 수 없습니다', live: '판이 끝나야 나갈 수 있습니다',
  games: {
    env: { name: '봉투 야바위', rule: '빈 봉투, 본전 봉투, 세 배 봉투를 엎어 섞습니다. 하나를 고르면 그 봉투만큼 받습니다.',
           faces: ['빈 봉투', '본전 봉투', '세 배 봉투'], labels: ['빈 봉투', '본전', '세 배'], pick: '봉투 하나를 누르십시오', watch: '도 씨가 봉투를 섞습니다' },
    match: { name: '성냥개비 뽑기', rule: '도 씨가 성냥 다섯 개 가운데 하나를 부러뜨려 주먹에 섞어 쥡니다. 꼬리를 하나씩 뽑아 성한 것이 나올 때마다 받을 돈이 오르고, 언제든 챙길 수 있습니다.',
             pick: '꼬리 하나를 누르면 그 성냥을 뽑습니다', watch: '도 씨가 하나를 부러뜨려 섞습니다', take: '챙기기 {n}', takeNone: '챙기기', burnt: '부러진 성냥', ladderH: '뽑은 개수 · 받을 돈',
             count: '남은 성냥 {n}개 · 부러진 것 {b}개', countPre: '성냥 {n}개 · 걸면 도 씨가 하나를 부러뜨립니다', next: '한 개 더 성하면 {n}', first: '한 개 성하면 {n}', unit: '{k}개' },
    bj: { name: '스물하나', rule: '1부터 10까지의 나무 패를 받습니다. 멈춘 합만큼 받고, 21을 넘으면 판돈을 잃습니다.',
          hit: '한 장 더', stand: '멈추기', sumH: '합', tableH: '멈추면', low: '16 이하', over: '22 이상' }
  },
  result: {
    envWin: '{face}입니다. 금고에 {n이} 들어왔습니다.', envEven: '본전 봉투입니다. 판돈 {s이} 그대로 돌아왔습니다.', envLose: '빈 봉투입니다. 판돈 {s을} 잃었습니다.',
    matchTake: '성냥 {k}개에서 멈췄습니다. 금고에 {n이} 들어왔습니다.', matchAll: '넷 다 성했습니다. 금고에 {n이} 들어왔습니다.', matchLose: '부러진 성냥입니다. 판돈 {s을} 잃었습니다.',
    bjStand: '{sum}에서 멈췄습니다. 금고에 {n이} 들어왔습니다.', bjBust: '{sum}, 21을 넘었습니다. 판돈 {s을} 잃었습니다.'
  },
  log: { win: '도 씨 평상: 판돈 {s}, 받은 돈 {n}', lose: '도 씨 평상: 판돈 {s을} 잃었습니다' },
  // 도 씨 말. 상황마다 몇 줄 가운데 하나(시드·날로 고름). gambler는 노름꾼 계약일 때 그 상황의 말을 바꿔요
  talk: {
    open: ['어서 와. 평상 끝자리는 늘 비워 둬.', '앉아. 등불 밑이 제일 잘 보여.', '오늘은 파리만 날렸어. 마침 잘 왔네.', '갱에서 막 올라온 얼굴이구먼. 앉아서 숨 좀 돌려.', '갱이 하나씩 닫히니 평상에 사람이 늘어. 웃을 일은 아니지.'],
    openSign: ['그 패를 들고 왔네. 오늘은 얼마든 받아 줄게.', '단골 패 손님이시구먼. 판돈은 자네가 정해.'],
    poor: ['빈 주머니로는 못 앉아. 구경만 하고 가.', '금고부터 채워 와. 평상 자리는 비워 둘게.'],
    env: ['잘 봐 둬. 봐도 소용은 없겠지만.', '봉투 셋 가운데 하나는 비었어. 눈 깜빡이지 마.'],
    match: ['부러진 놈은 하나뿐이야. 골라 봐.', '꼬리만 보면 다 똑같지. 그게 재미야.'],
    bj: ['두 장 받았지. 더 받을지는 자네 맘이야.', '스물하나까지는 괜찮아. 한 끗이라도 넘으면 내 거고.'],
    safe: ['아직 성하네. 한 번 더 갈 거야?', '손이 안 떨리는구먼.', '여기서 챙겨도 아무도 뭐라 안 해.'],
    hit: ['음, 나쁘지 않은 숫자네.', '한 장 더 받을 거야? 말리진 않아.', '패가 자네 편인지 아직 모르겠어.'],
    win: ['아까운 돈이 나가는구먼. 가져가.', '오늘은 자네 날이네. 내일은 모르지.', '운이 붙었어. 다음엔 내가 받을 차례야.'],
    big: ['허, 이건 나도 오랜만에 보는 판이네.', '장부를 새로 사야겠어. 가져가.'],
    even: ['본전이야. 서로 잃은 건 없네.', '오늘은 비긴 걸로 하자. 그냥 돌려줄게.'],
    part: ['반쯤은 돌려줄게. 다 잃은 것보단 낫잖아.', '조금 덜 잃었네. 그것도 재주야.'],
    lose: ['고마워. 이 돈은 잘 쓸게.', '오늘은 내 날이었나 봐. 또 와.'],
    loseEnv: ['봉투가 비었네. 내가 뺀 건 아니야.'], loseMatch: ['부러진 놈을 뽑았구먼. 아까 그 똑 소리 들었지.'], loseBj: ['욕심이 한 장 많았네. 다들 거기서 넘어.'],
    take: ['거기서 멈추는 사람은 드물어. 셈이 빠르네.', '챙길 때 챙기는 게 광부 버릇이지.']
  },
  gambler: {
    open: ['또 왔네. 지난번 외상은 장마 전에 갚는 거지.', '노름꾼이 폐광을 샀다며. 동네에 소문 다 났어.', '자네 손버릇은 내가 제일 잘 알아. 앉아.'],
    env: ['자네한텐 설명 안 해도 되지. 시작해.'], match: ['자네한텐 설명 안 해도 되지. 시작해.'], bj: ['자네한텐 설명 안 해도 되지. 패 받아.'],
    win: ['손은 안 녹슬었네. 그래도 외상 장부는 안 지워.', '이 돈으로 갱도 값부터 내. 또 여기 붓지 말고.'],
    big: ['예전 그 손 그대로구먼. 동네에 말하지 마.'],
    lose: ['자네는 늘 한 장이 많아. 예전부터 그랬지.', '외상에 얹어 둘까. 농담이야, 이미 받았잖아.']
  }
};
TEXT.guide.meet.backroom = ['도 씨 평상', '상점 맨 위의 \'심 씨 가게\', \'도 씨 평상\' 탭으로 오갑니다. 하룻밤 한 판입니다. 놀이는 밤마다 바뀌고, 금고에서 100·200·400 가운데 하나를 겁니다. 한 번 건 판은 끝까지 해야 나갈 수 있습니다.'];
TEXT.guide.meet.backmatch = ['성냥개비 뽑기', '도 씨가 성냥 다섯 개 가운데 하나를 부러뜨려 주먹에 섞어 쥐면, 꼬리를 하나씩 뽑아 성한 것이 나올 때마다 받을 돈이 오르고 부러진 것을 뽑기 전에는 언제든 챙길 수 있습니다.'];

// 첫 판 고정 층(01 16.2). 기호: . 빈칸  m 지뢰  g 금 알갱이  G 청록 보석  s 계단  X 분필 X가 그어진 지뢰  O 분필 O가 그어진 금 알갱이
// 자갈은 고정 시드로 뿌린다. 낙서 문구와 번호는 02 6.9, 놓는 자리와 보이는 조건은 01 16.3.
// Day 2·3의 정해진 층은 고정 시드에서 '가르칠 요소'가 확실히 나오는 첫 배치를 찾아 쓴다(k = 미리 찾아 둔 시드 번호. 맞지 않으면 다시 찾는다)
var TUTORIAL = {
  seed: 20261120,
  // R45: Day 1 지하 1~3층은 손으로 배치한 데이터(06 장면 2~6). 지하 2층은 고른 광맥마다 한 장, 계단 자리는 같다
  floors: {
    1: { rule: 'plain', start: [7, 5], map: [
      '..............m',
      'g..m..g..m..G..',
      '...............',
      '.m...g.......g.',
      '...............',
      '.......@...m.s.',
      '.g.............',
      '.............m.',
      '...............',
      'm..g..m..g..m..',
      '..m....m...m..m'],
      graffiti: [
        { x: 9, y: 7, w: 3, text: '밑줄 그어진 숫자 옆에 계단이 있습니다.', stairHint: true },   // 계단이 보이면(stairShown) 빼요
        { x: 9, y: 0, w: 5, text: '빛이 새는 쪽에 계단이 있습니다.', stairHint: true }],
      glow: [[5, 3]], coach: { treasure: [5, 3], mine: [11, 5], oCell: [13, 3], blast: [13, 7] } },   // 첫 보물·첫 지뢰 강제 튜토리얼 자리(R142, R143)
    2: { rule: 'pair', options: ['plain', 'pair'], bonus: { plain: 'candle', pair: 'streak' }, start: [13, 5],
         maps: {
           pair: ['...............', '...............', 'm..m..m........', '...........g...', '......m...mg...', 'g......m..m..@.',
                  'gm..m.....m....', '..m.........g..', '.........mg.g..', '....s.....G....', '......m......m.'],
           plain: ['...............', '...............', '.......mm......', '..m.m....g..mm.', '...gm..........', '....g....g...@.',
                   '..m............', '.m...gm.m.gm...', '.m.......G..G..', '....s..........', '......m........'] },
         glow: { plain: [[12, 8]] },
         graffitiRule: {}, graffiti2: '' },   // 표지판과 콤보 말풍선이 같은 말을 해서 뺐어요
    3: { rule: 'border', options: ['border', 'lonely'], bonus: { border: 'value', lonely: 'candle' }, start: [4, 9],
         map: ['mG..m....g.....', '......g..m.g...', '.....m.......G.', '...............', '.....m.........', '...............',
               '.m....X.m....m.', '.m.....X...m...', '.O..........m..', '....@......gs.m', '..g.....gm.....'] }
  },
  // Day 2 지하 1층(테두리), Day 2 지하 2층(짝 / 외톨이), Day 3 지하 3층(테두리 / 외톨이, 큰 덩이)
  later: {
    '2-1': { rule: 'border', k: 1, text: '쓰러지면 제가 끌어냅니다. 수고비로 주머니 절반, 금고는 안 건드립니다. (옆 갱 곽)' },
    '2-2': { options: ['pair', 'lonely'], k: { pair: 0, lonely: 0 }, text: '모르겠으면 두드려 보십시오. 하루 두 번이고, 안 쓰면 그날로 없어집니다.' },
    '3-3': { options: ['border', 'lonely'], text: '큰 덩이는 네모로 묻혀 있습니다. 건드리면 촛불이 두 배로 타니 콤보를 살려서 오십시오.' }
  },
  gang: { 2: 'thin', 3: 'moon' },          // 01 11.2 첫 판 고정 갱 상태
  firstRule: { 2: 'border' },             // 01 16.2 Day 2 게시판 "오늘 첫 층: 테두리 광맥"
  b3Graffiti: { x: '', o: '불이 꺼져도 O는 보입니다. 미리 그어 두십시오.', stair: '오늘은 이 층까지입니다. 계단이 무너져 막혔으니 남은 보물을 캐고 올라가기를 눌러 하루를 마치십시오. 이 밑은 내일 가십시오.' }
};

var TREASURE_NAMES = { 1: '금 알갱이', 2: '청록 보석', 3: '금잔' };

// ---------- 프리셋: v21(2차 기획 v2.1 그대로) / v22(재미 보고서 2~4주차, 기본) ----------
// 봇이 두 방식을 같은 씨앗으로 비교할 수 있게 v2.1 값을 그대로 남겨 둬요. applyPreset('v21')이면 v2.1과 같은 판이 나와요
var PRESET_KEYS = ['gradeNames', 'streakLadder', 'streakCapIdx', 'streakCapPlusHat', 'streakCapPlusLastCard', 'ruleTune', 'payments', 'stages', 'chunks', 'rulePool', 'stairShown', 'countsShown', 'features', 'toolSet', 'voidCompare', 'gift', 'tutorialShopDay1', 'gradeMul', 'shop'];
function cloneJ(o) { return JSON.parse(JSON.stringify(o)); }
var PRESETS = { v21: { config: {}, text: { opening1: TEXT.opening[1].cap, later22: TUTORIAL.later['2-2'].text, later33: TUTORIAL.later['3-3'].text, gravel: TEXT.bubbles.gravel } } };
PRESET_KEYS.forEach(function (k) { PRESETS.v21.config[k] = cloneJ(CONFIG[k]); });
PRESETS.v21.config.stairShown = false; PRESETS.v21.config.countsShown = false;   // v2.1은 계단을 숨겨요(1주차 이전)
PRESETS.v22 = {
  config: {
    // 콤보 8단계(R132): ×1에서 ×3까지 한 단계 +0.25로 잘게. 상한 도구가 올리는 배수는 그대로(모자 ×4, 마지막 패 ×5, 둘 다 ×6)
    streakLadder: [1, 1.25, 1.5, 1.75, 2, 2.25, 2.5, 2.75, 3, 3.25, 3.5, 3.75, 4, 4.25, 4.5, 4.75, 5, 5.25, 5.5, 5.75, 6],
    streakCapIdx: 8, streakCapPlusHat: 4, streakCapPlusLastCard: 8,
    // 봇 측정으로 맞춘 금액. 도구 경험(칸 8, 연장함) 뒤 다시 올림: 마지막 도장 보통 76%, 신중 31%, 욕심 65%(05 8.15)
    payments: [{ day: 3, name: '계약금', amount: 300 }, { day: 6, name: '1차 중도금', amount: 1000 }, { day: 9, name: '2차 중도금', amount: 2400 },
               { day: 12, name: '3차 중도금', amount: 4800 }, { day: 15, name: '잔금', amount: 8000 }],
    // 도장 수(0~5)에 따른 시세와 깊어짐: 값은 ×1.5에서 멈추고, 도장을 찍을수록 층 표를 한 칸씩 깊게 써요
    stages: [{ startDepth: 1, rowShift: 0, valueMul: 1 }, { startDepth: 1, rowShift: 0, valueMul: 1.5 }, { startDepth: 1, rowShift: 1, valueMul: 1.5 },
             { startDepth: 1, rowShift: 2, valueMul: 1.5 }, { startDepth: 1, rowShift: 3, valueMul: 1.5 }, { startDepth: 1, rowShift: 3, valueMul: 1.5 }],
    chunks: { 3: { depth: 3, w: 2, h: 2, value: 60 }, 6: { depth: 4, w: 2, h: 2, value: 100 }, 9: { depth: 5, w: 2, h: 2, value: 160 },
              12: { depth: 5, w: 3, h: 2, value: 220 }, 15: { depth: 5, w: 3, h: 2, value: 260 } },
    rulePool: ['pair', 'border', 'lonely', 'tally', 'minepair', 'cols', 'diag', 'trio', 'band'],   // 맨땅은 첫날 첫 층만. 광맥은 등급과 상관없이 모두(R132). 세로줄·대각선·무리·금 띠(R131)
    // 새 광맥 넷(R131)의 보물 수: 짝과 수입이 비슷하게 어림으로 정함(보통 봇 10판씩 한 번 재 봄, 짝 -2가 기준).
    // 대각선은 짝을 돌린 꼴이라 짝과 같은 -2, 무리는 셋씩 이어 캐 콤보가 길고 3의 배수로 올려 -3,
    // 세로줄은 가로줄처럼 지뢰만 가려 외톨이와 같은 +4, 금 띠는 보물이 흩어져 있어 '주변은 전부 보물'이 드물게 쓰여 +4(0이면 짝의 절반쯤)
    ruleTune: { pair: { t: -2 }, border: { t: 2 }, lonely: { t: 4 }, tally: { t: -7 }, minepair: { t: -6, up: 0 }, cols: { t: 4 }, diag: { t: -2 }, trio: { t: -3 }, band: { t: 4 } },   // 광맥별 수입을 맞춤(봇 60~80판씩). 눈금·지뢰 짝은 R132에서 모든 등급에 나오며 줄임: 지뢰 짝은 보물 등급을 올리지 않음
    stairShown: true, countsShown: true,
    features: { gang: false, orders: false, mutations: false, awake: false, forkBonus: false, rooms: false, embers: false, lowLight: false,
                sellBack: false, probeBase: false, gravel: 'chain', startGift: false, stampReward: true, chord: true, chunkShown: true,
                relicBox: true, toolSell: true, fusion: true, loan: true, fadedChalk: true, keepsake: true, consumables: true, toolStages: true, backRoom: true },
    shop: { tools: 3, cons: 0, reroll: 40, rerollUp: 40, sellBack: 0.5, passiveSlots: 8, consSlots: 0, stack: 3, merchantDiscount: 0, merchantService: { price: 50, candle: 10 },
            rarityWeight: { '일반': 50, '고급': 35, '희귀': 15 } },   // 도구 칸 8(도구 경험 정리)
    toolSet: '22',
    voidCompare: { 1: 1110, 2: 2420, 3: 3130, 4: 4350, 5: 5250 },   // 그 도장을 찍은 판의 그 구간 수입 평균(세 정책 400판, 05 8.12)
    gift: { n: 3, rarity: '일반', tutorial: ['gloves', 'lonelamp', 'dripdish'] },   // R135: 내기 분필·긴 도화선은 캐릭터만
    tutorialShopDay1: ['firstdig', 'amulet', 'nuggetbag'],   // 청진 망치·감정 렌즈를 뺀 뒤(R129)
    gradeNames: ['달못 1호 갱', '달못 2호 갱', '달못 3호 갱', '달못 4호 갱', '달못 5호 갱', '달못 6호 갱', '달못 7호 갱', '달못 8호 갱', '달못 9호 갱'],   // R151: 아홉 등급, 번호 = 등급
    gradeMul: [1, 1, 1, 1, 1, 1, 1, 1, 1]   // R132: 등급 차이는 불리함(gradePenalty)만. 도장 값은 등급과 상관없이 같음(05 8.18)
  },
  text: { opening1: '장마가 오면 갱은 물에 잠깁니다. 그 전 15일 동안 다섯 번에 나눠 받겠습니다.',
          later22: '숫자로는 못 가르는 두 칸입니다. 저라면 다른 쪽부터 풉니다.',
          later33: '큰 덩이 둘레의 숫자부터 푸십시오. 콤보를 이어 가며 덩이를 캐면 값이 커집니다.',   // v22에는 지반 흔들림(옛 광산 깨어남)이 없어요
          gravel: '한 번에 많이 열리면 자갈이 나옵니다. 조금이지만 쌓입니다' }
};
function applyPreset(name) {
  var P = PRESETS[name]; if (!P) return false;
  Object.keys(P.config).forEach(function (k) { CONFIG[k] = cloneJ(P.config[k]); });
  TEXT.opening[1].cap = P.text.opening1; TUTORIAL.later['2-2'].text = P.text.later22; TUTORIAL.later['3-3'].text = P.text.later33; TEXT.bubbles.gravel = P.text.gravel;
  CONFIG.preset = name;
  var mt = CONFIG.ruleTune && CONFIG.ruleTune.minepair;   // 지뢰 짝이 보물 등급을 올리지 않으면 표지판에서도 그 말을 뺌(R132)
  RULES.minepair.sign = mt && mt.up === 0 ? '지뢰가 둘씩 붙어 있습니다' : '지뢰가 둘씩 붙어 있습니다. 보물 값은 한 등급 높습니다';
  return true;
}
applyPreset('v22');

var Core = (function () {
  var W = CONFIG.W, H = CONFIG.H, N = W * H;
  var DIRS = [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]];
  var ORTH = [[0, -1], [-1, 0], [1, 0], [0, 1]];
  var DIAG = [[-1, -1], [1, -1], [-1, 1], [1, 1]];
  var TROMINO = [[[0, 0], [1, 0], [2, 0]], [[0, 0], [0, 1], [0, 2]], [[0, 0], [1, 0], [0, 1]], [[0, 0], [1, 0], [1, 1]], [[0, 0], [0, 1], [1, 1]], [[1, 0], [0, 1], [1, 1]]];   // 무리 광맥의 셋 묶음: 일자 둘, ㄱ자 넷
  var TOOL_BY_ID = {}; TOOLS.forEach(function (t) { TOOL_BY_ID[t.id] = t; });
  var KEEP_BY_ID = {}; KEEPSAKES.forEach(function (k) { KEEP_BY_ID[k.id] = k; });
  function keepSum(run, key) { var mt = key !== 'consSlotFree' && mimicTarget(run); return (run.keeps || []).reduce(function (a, id) { return a + (KEEP_BY_ID[id][key] || 0); }, 0) + (run.owned || []).reduce(function (a, id) { var t = TOOL_BY_ID[id]; return a + ((t && t[key]) || 0); }, 0) + (mt ? TOOL_BY_ID[mt][key] || 0 : 0); }   // 유물 + 능력치를 바꾸는 도구(R129). 본뜬 연장은 오른쪽 도구의 수치를 한 번 더(칸 수는 자리 순서에 따라 바뀌지 않게 빼요)
  // 본뜬 연장: run.owned에서 바로 오른쪽 도구. 소모품 칸이나 빈 칸이면 없음. 본뜬 연장은 하나만 가질 수 있어요
  function mimicTarget(run) { var o = run.owned || [], k = o.indexOf('mimic'); var t = k >= 0 ? o[k + 1] : null; return t && TOOL_BY_ID[t] ? t : null; }
  function mimicHas(run, id) { var mt = mimicTarget(run); if (!mt) return false; return mt === id || (TOOL_BY_ID[mt].fusion || []).indexOf(id) >= 0; }
  function consHoard(run, stat) {   // 모아 두는 도구: 가진 소모품 수를 능력치로 바꿔요(몽당초 꾸러미, 붕대 상자, 성냥 궤)
    return (run.owned || []).reduce(function (a, id) { var h = TOOL_BY_ID[id] && TOOL_BY_ID[id].hoard; return h && h.stat === stat ? a + Math.floor(consumableCount(run, h.cons) / h.per) : a; }, 0);
  }
  function keepWith(run, key) { var id = (run.keeps || []).filter(function (k) { return KEEP_BY_ID[k][key] != null; })[0]; return id ? KEEP_BY_ID[id] : null; }
  // ---------- 캐릭터와 스킬 ----------
  // 캐릭터는 '숫자로 확정할 수 없는 칸을 다루는 방식'이 서로 달라요. 스킬은 X 칸·O 칸을 누를 때만 움직여요(새 버튼 없음).
  // innate: 몸에 지닌 도구(칸을 차지하지 않고, 상점·선물에 나오지 않아요). 나머지는 수치 손잡이예요.
  var CHAR_BY_ID = {}; CHARACTERS.forEach(function (c) { CHAR_BY_ID[c.id] = c; });
  function CHAR_IDS_OK(id) { return id && CHAR_BY_ID[id] ? id : null; }
  function charOf(run) { return CHAR_BY_ID[(run && run.char) || 'miner'] || CHAR_BY_ID.miner; }
  function innate(run) { return charOf(run).innate || []; }
  var ORDER_BY_ID = {}; ORDERS.forEach(function (o) { ORDER_BY_ID[o.id] = o; });
  var GANG_BY_ID = {}; GANG.forEach(function (g) { GANG_BY_ID[g.id] = g; });

  function rngFrom(seed) {
    var a = seed >>> 0;
    return function () {
      a = (a + 0x6D2B79F5) | 0;
      var t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }
  function hashSeed() {
    var h = 2166136261 >>> 0;
    for (var i = 0; i < arguments.length; i++) { h ^= (arguments[i] | 0); h = Math.imul(h, 16777619) >>> 0; h ^= h >>> 13; }
    return h >>> 0;
  }
  // 시드 코드: 헷갈리는 글자(0 O 1 I L U)를 뺀 30글자 6자리(30^6 = 7억 2,900만 가지). 무작위·오늘의 광산·글 시드는 이 범위에서 만들어 늘 6자리로 보여요(reviews/15 3장)
  var SEED_ABC = '23456789ABCDEFGHJKMNPQRSTVWXYZ', SEED_MAX = 729000000;
  function seedCode(n) { n = n >>> 0; var len = n < SEED_MAX ? 6 : 7, s = ''; for (var i = 0; i < len; i++) { s = SEED_ABC[n % 30] + s; n = Math.floor(n / 30); } return s.slice(0, 3) + '-' + s.slice(3); }
  function parseSeed(text) {   // 코드 꼴이면 풀고, 숫자면 그대로, 아니면 글을 해시해요. 비우면 null
    var t = String(text == null ? '' : text).trim(); if (!t) return null;
    var u = t.toUpperCase().replace(/[-\s]/g, '');
    if (/^[23456789ABCDEFGHJKMNPQRSTVWXYZ]{6,7}$/.test(u)) { var v = 0; for (var i = 0; i < u.length; i++) v = v * 30 + SEED_ABC.indexOf(u[i]); if (v <= 0xffffffff) return v >>> 0; }
    if (/^\d{1,10}$/.test(t) && +t <= 0xffffffff) return (+t) >>> 0;
    var h = 2166136261 >>> 0; for (var k = 0; k < t.length; k++) { h ^= t.charCodeAt(k); h = Math.imul(h, 16777619) >>> 0; } return h % SEED_MAX;
  }
  function randomSeed() { return Date.now() % SEED_MAX; }
  function shuffle(a, rng) { for (var i = a.length - 1; i > 0; i--) { var j = Math.floor(rng() * (i + 1)); var t = a[i]; a[i] = a[j]; a[j] = t; } return a; }
  function pick(a, rng) { return a[Math.floor(rng() * a.length)]; }
  function weightedIdx(rng, arr) { var tot = 0, i; for (i = 0; i < arr.length; i++) tot += arr[i]; var r = rng() * tot; for (i = 0; i < arr.length; i++) { r -= arr[i]; if (r < 0) return i; } return 0; }
  function inB(x, y) { return x >= 0 && y >= 0 && x < W && y < H; }
  function cheb(ax, ay, bx, by) { return Math.max(Math.abs(ax - bx), Math.abs(ay - by)); }
  function cellAt(f, x, y) { return inB(x, y) ? f.cells[y * W + x] : null; }
  function idx(c) { return c.y * W + c.x; }
  function neighbors(f, x, y) { var out = []; for (var i = 0; i < 8; i++) { var c = cellAt(f, x + DIRS[i][0], y + DIRS[i][1]); if (c) out.push(c); } return out; }
  function orthN(f, x, y) { var out = []; for (var i = 0; i < 4; i++) { var c = cellAt(f, x + ORTH[i][0], y + ORTH[i][1]); if (c) out.push(c); } return out; }
  function diagN(f, x, y) { var out = []; for (var i = 0; i < 4; i++) { var c = cellAt(f, x + DIAG[i][0], y + DIAG[i][1]); if (c) out.push(c); } return out; }
  // 새 광맥의 보물 수 맞춤(01 9.4): 세로줄은 6개 이상, 대각선은 짝수, 무리는 3의 배수로 올림
  function veinCount(rule, t) {
    if (rule === 'cols') return Math.max(6, t);
    if (rule === 'diag') return t % 2 ? t + 1 : t;
    if (rule === 'trio') return Math.max(3, Math.ceil(t / 3) * 3);
    return t;
  }
  function liveHaz(c) { return !!c.haz && !c.removed; }
  function numAt(f, c) { var n = 0, nb = neighbors(f, c.x, c.y); for (var i = 0; i < nb.length; i++) if (liveHaz(nb[i])) n++; return n; }
  function covered(c) { return c.cover !== 'open'; }
  function treasureNear(f, c) { return neighbors(f, c.x, c.y).some(function (n) { return liveHaz(n) && n.haz === 'treasure'; }); }
  function josa(w, withB, noB) { var c = String(w).charCodeAt(String(w).length - 1); return w + (c >= 0xAC00 && c <= 0xD7A3 && (c - 0xAC00) % 28 ? withB : noB); }   // 받침에 맞는 조사(을/를, 과/와)
  function fmt(n) { return String(Math.round(n)).replace(/\B(?=(\d{3})+(?!\d))/g, ','); }
  function isBorder(x, y) { return x < 2 || y < 2 || x >= W - 2 || y >= H - 2; }
  function gang(run, id) { return run.gang && run.gang.id === id; }
  function mut(run, id) { return run.d && run.d.mutations && run.d.mutations.indexOf(id) >= 0; }
  function twinDay(run) { return mut(run, 'twin') || gang(run, 'twin'); }
  function owns(run, id) {   // 캐릭터가 몸에 지닌 도구, 합친 도구의 재료도 가진 것으로 쳐요
    if (run.owned.indexOf(id) >= 0 || innate(run).indexOf(id) >= 0) return true;
    for (var i = 0; i < run.owned.length; i++) { var t = TOOL_BY_ID[run.owned[i]]; if (t && t.fusion && t.fusion.indexOf(id) >= 0) return true; }
    return false;
  }
  function slotsOf(run) { return CONFIG.shop.passiveSlots + (owns(run, 'belt') ? CONFIG.relic.beltSlots : 0); }   // 넓은 연장 띠: +2칸
  function stage(run) { var S = CONFIG.stages; return S[Math.min(run.stamps || 0, S.length - 1)]; }
  function feat(k) { return CONFIG.features[k]; }
  function pays(run) { return (run && run.payments) || CONFIG.payments; }
  function is5(run) { return pays(run).length >= 5; }
  function stampNames(run) { if (!is5(run)) return TEXT.stampName; var out = TEXT.stampName5.slice(); for (var i = 5; i < pays(run).length; i++) out.push(TEXT.endless.name + ' ' + (i - 4)); return out; }
  function payText(run, i) { return i > 5 ? TEXT.endless : (is5(run) ? TEXT.pay5 : TEXT.pay)[i]; }   // 끝없는 도장(6번째부터)은 따로
  function cellRes(c) { return feat('gravel') === 'cell' ? c.res : 0; }   // 자갈: 'cell' 칸마다 / 'chain' 큰 와르르만(endAct)
  var V21_ORDER = ['gloves', 'lens', 'lastcard', 'fuse', 'refiner', 'sieve', 'ledger', 'moonsieve', 'wedge', 'betchalk', 'sheet', 'tongs', 'powder', 'match'];   // v2.1 목록 순서(상점 뽑기가 v2.1과 같게)
  function toolPool(run) {
    if (CONFIG.toolSet === '21') return V21_ORDER.map(function (id) { return TOOL_BY_ID[id]; });
    var lim = run && feat('toolStages') && run.poolStage != null && run.poolStage < CONFIG.toolStages.length - 1 ? run.poolStage : null;   // 단계가 없거나 다 열린 판은 모두
    return TOOLS.filter(function (t) { return (!t.sets || t.sets.indexOf(CONFIG.toolSet) >= 0) && !t.fusion && (lim == null || toolStageOf(t.id) <= lim); });   // 합친 도구는 진열·선물·연장함에 안 나와요
  }
  function toolStageOf(id) {   // 표에 없는 도구는 마지막 단계(새로 만든 도구가 저절로 처음부터 나오지 않게)
    var S = CONFIG.toolStages || [];
    for (var i = 0; i < S.length; i++) if (S[i].indexOf(id) >= 0) return i;
    return Math.max(0, S.length - 1);
  }
  function poolStageFor(maxStamps) { return Math.max(0, Math.min((CONFIG.toolStages || []).length - 1, maxStamps || 0)); }   // 찍어 본 가장 많은 도장 수 → 단계
  function stageCount(k) { return toolPool().filter(function (t) { return toolStageOf(t.id) === k; }).length; }
  function gradeMulOf(run) { return CONFIG.gradeMul[Math.max(0, (run.grade || 1) - 1)] || 1; }
  function minepairUp() { var t = CONFIG.ruleTune && CONFIG.ruleTune.minepair; return t && t.up != null ? t.up : 1; }   // 지뢰 짝 광맥이 보물 등급을 올리는 칸 수
  function gradePen(run) { return (CONFIG.preset === 'v22' && CONFIG.gradePenalty && CONFIG.gradePenalty[run.grade || 1]) || {}; }
  function poolList(run) {   // 이 판에 나오는 광맥(등급별로 늘어요)
    if (!CONFIG.rulePool) return null;
    var extra = (CONFIG.preset === 'v22' && CONFIG.gradeRules[run.grade || 1]) || [];
    return CONFIG.rulePool.concat(extra.filter(function (r) { return CONFIG.rulePool.indexOf(r) < 0; }));
  }

  // ---------- 이벤트 / 도구 ----------
  function log(run, text, kind) { run.log.push({ text: text, id: ++run.logSeq, kind: kind || '' }); if (run.log.length > 60) run.log.shift(); }
  function fx(run, e) { run.fx.push(e); if (run.fx.length > 400) run.fx.shift(); }
  function toolCtx(run, tool, key) {   // key: 본뜬 연장이 베낀 효과는 따로 센다('mimic:' + id)
    key = key || tool.id;
    if (!run.toolState[key]) run.toolState[key] = {};
    var TR = run.toolRun || (run.toolRun = {});
    if (!TR[key]) TR[key] = {};
    return {
      run: run, state: run.toolState[key], keep: TR[key], tool: tool, copy: key !== tool.id,
      addVault: function (n, label) { vaultAdd(run, n, label); },   // 금고로 바로(쓰러져도 안 잃어요)
      addPocket: function (n, line) { var d = run.d; if (!d) return; d.pocket = Math.max(0, d.pocket + n); d.pocketLines[line] = (d.pocketLines[line] || 0) + Math.abs(n); if (d.floorsVisited.length) curFloorRec(run).value += n; },
      log: function (text, kind) { log(run, text, kind); },
      proc: function (label) { fx(run, { t: 'proc', id: tool.id, icon: tool.icon, label: label }); },
      addCandle: function (n, label) { if (!run.d) return 0; var g = addCandle(run, n); fx(run, { t: 'proc', id: tool.id, icon: tool.icon, label: (label ? label + ' · ' : '') + '촛불 +' + g }); return g; },
      treasure: function (x, y, base, label, opt) { gainTreasure(run, x, y, base, Object.assign({ label: label, tool: tool }, opt || {})); },
      mult: function () { return streakMult(run); },
      cell: function (x, y) { return cellAt(run.d.floor, x, y); },
      floor: function () { return run.d.floor; },
      treasureNear: function (c) { return treasureNear(run.d.floor, c); },
      owns: function (id) { return owns(run, id); },
      addConsumable: function (id, n, label) { var g = addConsumable(run, id, n, 'tool:' + tool.id); if (g) fx(run, { t: 'proc', id: tool.id, icon: tool.icon, label: (label ? label + ' · ' : '') + CONS_BY_ID[id].name + ' +' + g }); return g; },   // 소모품을 만드는 도구용
      consumableCount: function (id) { return consumableCount(run, id); },
      streakUpBy: function (n, label) { if (!run.d || n <= 0) return; streakUp(run, n); fx(run, { t: 'proc', id: tool.id, icon: tool.icon, label: label || ('콤보 +' + n) }); },   // 보물을 캐지 않고 콤보를 올리는 도구용(소모품 도구)
      // 콤보·발파·열림 도구용(reviews/23 3.1~3.3): 판 끝까지 남는 셈(toolState는 날마다 비워져요), 콤보 올리기, 칸 열기, 발파 예약
      runState: function () { var R = run.toolRun || (run.toolRun = {}); return R[tool.id] || (R[tool.id] = {}); },
      streak: function () { return run.d ? run.d.streak : 0; },
      streakCap: function () { return streakCapIdx(run); },
      streakUp: function (n, label) { if (!run.d) return; var b = run.d.streak; streakUp(run, n); if (run.d.streak > b) fx(run, { t: 'proc', id: tool.id, icon: tool.icon, label: label || ('콤보 +' + (run.d.streak - b)) }); },
      open: function (c) { if (!run.act || !covered(c) || liveHaz(c) || c.stair) return false; openRaw(run, c, 1); run.act.chainCount++; run.act.gravel += cellRes(c); if (numAt(run.d.floor, c) === 0) chainFrom(run, c); return true; },
      queueBlast: function (x, y, ev) { if (run.act) (run.act.queued || (run.act.queued = [])).push({ x: x, y: y, ev: ev || null }); }
    };
  }
  function toolBadge(run, id) {   // 도구 그림에 붙는 숫자(쌓기 도구). 없으면 ''
    var t = TOOL_BY_ID[id]; if (!t || !t.badge) return '';
    var v = t.badge(toolCtx(run, t)); return v ? String(v) : '';
  }
  function emit(run, name, ev) {
    run.eventCounts[name] = (run.eventCounts[name] || 0) + 1;
    var ids = [];   // 합친 도구는 재료의 효과도 함께 내요
    var add = function (id) { if (ids.indexOf(id) < 0) ids.push(id); };
    run.owned.forEach(function (id) { var t = TOOL_BY_ID[id]; if (t && t.fusion) t.fusion.forEach(add); add(id); });
    innate(run).forEach(add);
    for (var i = 0; i < ids.length; i++) {
      var t = TOOL_BY_ID[ids[i]];
      if (t.hooks && t.hooks[name]) t.hooks[name].call(t, toolCtx(run, t), ev);
    }
    var mt = mimicTarget(run);   // 본뜬 연장: 오른쪽 도구(합친 도구면 재료까지)의 훅을 한 번 더, 상태는 따로
    if (mt) (TOOL_BY_ID[mt].fusion || []).concat([mt]).forEach(function (cid) { var ct = TOOL_BY_ID[cid]; if (ct.hooks && ct.hooks[name]) ct.hooks[name].call(ct, toolCtx(run, ct, 'mimic:' + cid), ev); });
    return ev;
  }
  // 금고로 바로 들어가는 돈. 하루 끝 화면에 줄로 남겨요(d.vaultLines)
  function vaultAdd(run, n, label) {
    if (!(n > 0)) return;
    run.cash += n; run.stats.earned += n;
    var d = run.d; if (!d) return;
    var L = d.vaultLines || (d.vaultLines = []), e = L.filter(function (q) { return q.label === label; })[0];
    if (e) e.n += n; else L.push({ label: label, n: n });
    fx(run, { t: 'vault', delta: n, label: label });
  }
  // 빈 도구 칸 수(빈 칸 부적은 제 자리도 빈 칸으로 쳐요). 소모품은 칸을 차지해요
  function emptySlots(run) { return Math.max(0, slotsOf(run) - slotsUsed(run)) + (run.owned.indexOf('emptycharm') >= 0 ? 1 : 0); }
  // 도구 자리 바꾸기(본뜬 연장의 '오른쪽 칸'). to가 도구 수 이상이면 맨 뒤로
  function moveTool(run, from, to) {
    var o = run.owned; if (from < 0 || from >= o.length || to < 0 || from === to) return { ok: false };
    if (to >= o.length) { o.push(o.splice(from, 1)[0]); }
    else { var t = o[from]; o[from] = o[to]; o[to] = t; }
    primeMimic(run);
    return { ok: true };
  }
  function primeMimic(run) {   // 하루 도중 본뜬 연장이 새 도구를 베끼게 되면, 하루 한 번짜리도 바로 준비
    var mt = mimicTarget(run); if (!mt || !run.d || run.phase !== 'mine') return;
    (TOOL_BY_ID[mt].fusion || []).concat([mt]).forEach(function (cid) { var ct = TOOL_BY_ID[cid], key = 'mimic:' + cid; if (run.toolState[key] || !(ct.hooks && ct.hooks.on_day_start)) return; ct.hooks.on_day_start.call(ct, toolCtx(run, ct, key), {}); });
  }
  function addCandle(run, n) {
    var d = run.d; if (!d || n <= 0) return 0;
    d.candle += n;
    if (d.embersOn) { d.embersOn = false; log(run, TEXT.ember.relit.replace('{n}', d.embers)); fx(run, { t: 'relit' }); }   // 01 4.4: 남은 불씨는 그대로 보관
    fx(run, { t: 'candle', delta: n });
    return n;
  }
  function emberTotal(run) { return CONFIG.embers + (gang(run, 'ember') ? 2 : 0); }
  function spendCandle(run, n) { var d = run.d; var s = Math.min(d.candle, n); d.candle -= s; if (s) fx(run, { t: 'candle', delta: -s }); return s; }

  // ---------- 콤보 ----------
  function streakCapIdx(run) {   // 상한 = 기본 상한 + 더하는 단계 수. 도구 문장은 늘 'n개 단계 더 높이까지'로 적는다(0단계부터 세므로 자리 숫자는 헷갈림)
    var d = run.d, cap = CONFIG.streakCapIdx + (owns(run, 'crown') ? CONFIG.streakCapPlusHat : 0) + (mimicHas(run, 'crown') ? CONFIG.streakCapPlusHat : 0) + (charOf(run).capPlus || 0) + keepSum(run, 'capPlus') - (gradePen(run).capMinus || 0) + consHoard(run, 'cap');
    if (d && d.hp === 1 && owns(run, 'lastcard')) cap += CONFIG.streakCapPlusLastCard * (mimicHas(run, 'lastcard') ? 2 : 1);   // 합친 도구는 재료도 가진 것으로 쳐요. 본뜬 연장이 베끼면 한 번 더
    return Math.min(cap, CONFIG.streakLadder.length - 1);
  }
  function streakMult(run) { var d = run.d; if (!d) return 1; return CONFIG.streakLadder[Math.min(d.streak, streakCapIdx(run))]; }
  function streakUp(run, steps) {
    var d = run.d, cap = streakCapIdx(run), before = d.streak;
    d.streak = Math.min(cap, d.streak + steps);
    if (d.streak > d.stats.maxStreak) d.stats.maxStreak = d.streak;
    if (d.streak !== before) fx(run, { t: 'streak', from: before, to: d.streak });
    orderEvent(run, 'streak');
  }
  function streakBreak(run, x, y) {
    var d = run.d; if (d.streak <= 0) return;
    var ev = emit(run, 'on_streak_break', { from: d.streak, to: 0 });
    var from = d.streak; d.streak = Math.max(0, ev.to);
    fx(run, { t: 'streakBreak', from: from, to: d.streak, x: x, y: y });
    log(run, d.streak > 0 ? '콤보가 1개 단계만 내려갔습니다(' + from + '단계 → ' + d.streak + '단계)' : '콤보가 끊겼습니다(' + from + '단계 → 0단계)', 'bad');
  }

  // ---------- 판 생성 ----------
  function densityRow(depth, shift) { var T = CONFIG.density; return Object.assign({}, T[Math.min(depth + (shift || 0), T.length) - 1]); }
  function blankFloor(depth, rule, sx, sy) {
    var cells = [];
    for (var y = 0; y < H; y++) for (var x = 0; x < W; x++)
      cells.push({ x: x, y: y, haz: null, removed: false, tier: 0, stair: false, res: 0, cover: 'rock', mark: 0, probe: null, scorch: false, lens: false, seen: false, fizzle: false, chunk: false });
    return { cells: cells, depth: depth, rule: rule, sx: sx, sy: sy, stair: null, chunk: null, awake: false, graffiti: [],
             forkOptions: null, ok: false, solvable: false, attempts: 0, treasuresDug: 0, tutorial: false };
  }
  // spec: { depth, rule, sx, sy, seed, chunk, twin, gangId, tierUp }
  function genFloor(spec) {
    var rng = rngFrom(spec.seed), best = null, bestSolv = null;
    var mineRule = CONFIG.usefulMineRules.indexOf(spec.rule) >= 0;
    var needUse = (CONFIG.usefulRules.indexOf(spec.rule) >= 0 || mineRule) && CONFIG.usefulMin > 0;
    var useMin = mineRule ? CONFIG.usefulMineMin : (CONFIG.usefulMinBy[spec.rule] || CONFIG.usefulMin);
    for (var a = 0; a < CONFIG.genRetries; a++) {
      var f = tryGen(rng, spec, a);
      f.attempts = a + 1;
      if (!f.ok) continue;
      f.solvable = isSolvable(f);
      if (f.solvable) {
        // R30 쓸모 검사: 광맥 규칙으로 보물로 확정되는 칸이 2개 이상(맨땅 제외). 정해진 횟수 안에 안 되면 생략(01 10.4)
        if (!needUse) return f;
        f.usefulT = usefulCount(f);
        f.useful = f.usefulT >= useMin;
        if (f.useful) return f;
        if (!bestSolv || f.usefulT > bestSolv.usefulT) bestSolv = f;
        if (a + 1 >= CONFIG.usefulTries) return bestSolv;
        continue;
      }
      if (!best) best = f;
    }
    if (bestSolv) return bestSolv;
    if (best) return best;
    // 제약을 못 맞추면 지뢰를 줄여 반드시 끝나게 한다
    for (var k = 1; k < 40; k++) {
      var s2 = Object.assign({}, spec, { mineCut: k });
      var f2 = tryGen(rng, s2, 99);
      if (f2.ok) { f2.solvable = isSolvable(f2); f2.attempts = CONFIG.genRetries + k; f2.relaxed = true; return f2; }
    }
    f2.relaxed = true; return f2;
  }
  function tryGen(rng, spec, attempt) {
    var depth = spec.depth, rule = spec.rule, sx = spec.sx, sy = spec.sy;
    var f = blankFloor(depth, rule, sx, sy), cells = f.cells, i;
    var row = densityRow(depth, spec.rowShift);
    var m = row.m, t = row.t;
    if (spec.gangId === 'smell') { m += 2; t += 2; }
    if (spec.gangId === 'quiet') { m -= 2; t -= 1; }
    m += spec.extraM || 0; t += spec.extraT || 0;   // 갈림길 덤 '더 묻힌 층'
    var tune = CONFIG.ruleTune && CONFIG.ruleTune[rule]; if (tune) { t += tune.t || 0; m += tune.m || 0; }
    if (spec.mineCut) m = Math.max(2, m - spec.mineCut);
    var pairT = rule === 'pair' || (spec.twin && CONFIG.twinBoth), pairM = rule === 'minepair' || spec.twin;
    if (pairT && t % 2) t++;
    if (pairM && m % 2) m++;
    t = veinCount(rule, t);
    var bandR = rule === 'band';   // 금 띠: 보물을 먼저 놓고 그 주변 8칸을 뺀 곳에 지뢰를 놓는다(01 9.4)
    var reserved = {};
    for (var y = sy - 1; y <= sy + 1; y++) for (var x = sx - 1; x <= sx + 1; x++) if (inB(x, y)) reserved[y * W + x] = 1;
    // 계단 1개
    var dists = [5, 4, 3];
    for (var k = 0; k < dists.length && !f.stair; k++) {
      var cand = cells.filter(function (c) { return !reserved[idx(c)] && cheb(c.x, c.y, sx, sy) >= dists[k]; });
      if (cand.length) { var sc = pick(cand, rng); sc.stair = true; f.stair = { x: sc.x, y: sc.y, found: false }; }
    }
    var stairC = cellAt(f, f.stair.x, f.stair.y);
    function free(c) { return !reserved[idx(c)] && !c.stair && !c.haz; }
    // 큰 덩이
    if (spec.chunk) {
      var cw = spec.chunk.w, ch = spec.chunk.h, opts = [];
      for (var cy = 0; cy + ch <= H; cy++) for (var cx = 0; cx + cw <= W; cx++) {
        var okc = true;
        for (var yy = cy; yy < cy + ch && okc; yy++) for (var xx = cx; xx < cx + cw; xx++) {
          var cc = cellAt(f, xx, yy);
          if (!free(cc) || cheb(xx, yy, sx, sy) < 3 || cheb(xx, yy, stairC.x, stairC.y) < 2) { okc = false; break; }
        }
        if (okc) opts.push([cx, cy]);
      }
      if (!opts.length) return f;
      var p = pick(opts, rng);
      f.chunk = { x: p[0], y: p[1], w: cw, h: ch, value: spec.chunk.value, total: cw * ch, dug: 0, done: false };
      for (yy = p[1]; yy < p[1] + ch; yy++) for (xx = p[0]; xx < p[0] + cw; xx++) { var kc = cellAt(f, xx, yy); kc.haz = 'chunk'; kc.chunk = true; }
    }
    function nearChunk(c) { if (!f.chunk) return false; var C = f.chunk; return c.x >= C.x - 1 && c.x <= C.x + C.w && c.y >= C.y - 1 && c.y <= C.y + C.h; }
    // 지뢰
    function freeM(c) { return free(c) && !(bandR && neighbors(f, c.x, c.y).some(function (n) { return n.haz === 'treasure'; })); }
    function placeMines() {
      if (pairM) {
        var placed = 0, guard = 0;
        while (placed < m && guard++ < 400) {
          var a = pick(cells, rng), dir = pick(ORTH, rng), b = cellAt(f, a.x + dir[0], a.y + dir[1]);
          if (!b || !freeM(a) || !freeM(b)) continue;
          // 둘 다 다른 지뢰와 상하좌우로 닿지 않아야 정확히 '둘씩'
          var touch = orthN(f, a.x, a.y).concat(orthN(f, b.x, b.y)).some(function (n) { return n.haz === 'mine'; });
          if (touch) continue;
          a.haz = 'mine'; b.haz = 'mine'; placed += 2;
        }
        if (placed < m) return false;
      } else {
        var fr = shuffle(cells.filter(freeM), rng);
        if (bandR && fr.length < m) return false;
        for (var q = 0; q < m && q < fr.length; q++) fr[q].haz = 'mine';
      }
      return true;
    }
    if (!bandR && !placeMines()) return f;
    // 보물
    var rowsSel = null;
    if (rule === 'rows') {   // 01 9.2: 세 줄은 위아래로 이웃하지 않는다
      var order = shuffle([0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], rng); rowsSel = [];
      order.forEach(function (r) { if (rowsSel.length < 3 && rowsSel.every(function (q) { return Math.abs(q - r) > 1; })) rowsSel.push(r); }); f.treasureRows = rowsSel.slice().sort(function (p, q) { return p - q; }); }
    var colsSel = null, colCnt = {}, diagPairs = [], groups = [];
    if (rule === 'cols') {   // 01 9.2: 세로줄 15개 중 셋, 좌우로 이웃하지 않는다. 줄마다 보물 2개 이상
      var corder = [], cq; for (cq = 0; cq < W; cq++) corder.push(cq);
      shuffle(corder, rng); colsSel = [];
      corder.forEach(function (r) { if (colsSel.length < 3 && colsSel.every(function (q) { return Math.abs(q - r) > 1; })) colsSel.push(r); });
      colsSel.sort(function (p, q) { return p - q; }); colsSel.forEach(function (x) { colCnt[x] = 0; });
    }
    function allowT(c) {
      if (!free(c) || nearChunk(c)) return false;
      if (rule === 'border' && !isBorder(c.x, c.y)) return false;
      if (rule === 'rows' && rowsSel.indexOf(c.y) < 0) return false;
      if (rule === 'cols' && colsSel.indexOf(c.x) < 0) return false;
      if ((rule === 'diag' || rule === 'trio') && neighbors(f, c.x, c.y).some(function (n) { return n.haz === 'treasure'; })) return false;   // 묶음 주변 8칸에는 다른 묶음을 놓지 않는다
      if (rule === 'lonely' && neighbors(f, c.x, c.y).some(function (n) { return n.haz === 'treasure'; })) return false;
      if (pairT && orthN(f, c.x, c.y).some(function (n) { return n.haz === 'treasure'; })) return false;
      return true;
    }
    function nearMine(c) { return neighbors(f, c.x, c.y).some(function (n) { return n.haz === 'mine'; }); }
    var tPlaced = 0;
    for (i = 0; tPlaced < t && i < 400; i++) {
      var pool = cells.filter(allowT);
      if (colsSel) { var need = colsSel.filter(function (x) { return colCnt[x] < 2; }); if (need.length) pool = pool.filter(function (c) { return need.indexOf(c.x) >= 0; }); }   // 세 줄에 2개씩 먼저
      if (!pool.length) break;
      if (rng() < CONFIG.treasureNearMine) { var near = pool.filter(nearMine); if (near.length) pool = near; }
      var tc = pick(pool, rng);
      if (pairT) {
        var mates = orthN(f, tc.x, tc.y).filter(function (n) {
          if (!allowT(n)) return false;
          // 짝 칸이 tc 말고 다른 보물과 상하좌우로 닿으면 안 됨 (tc는 아직 빈칸이라 allowT가 통과)
          return true;
        });
        if (!mates.length) continue;
        var mt = pick(mates, rng);
        tc.haz = 'treasure'; mt.haz = 'treasure'; tPlaced += 2;
      } else if (rule === 'diag') {   // 대각선 2칸 묶음
        var dms = diagN(f, tc.x, tc.y).filter(allowT);
        if (!dms.length) continue;
        var dm = pick(dms, rng);
        tc.haz = 'treasure'; dm.haz = 'treasure'; tPlaced += 2; diagPairs.push([idx(tc), idx(dm)]);
      } else if (rule === 'trio') {   // 일자나 ㄱ자 3칸 묶음: 둘째는 첫 칸 옆, 셋째는 둘 중 하나의 옆
        var b1 = orthN(f, tc.x, tc.y).filter(allowT);
        if (!b1.length) continue;
        var tb = pick(b1, rng);
        var b2 = orthN(f, tc.x, tc.y).concat(orthN(f, tb.x, tb.y)).filter(function (n) { return n !== tc && n !== tb && allowT(n); });
        if (!b2.length) continue;
        var t3 = pick(b2, rng);
        tc.haz = 'treasure'; tb.haz = 'treasure'; t3.haz = 'treasure'; tPlaced += 3; groups.push([idx(tc), idx(tb), idx(t3)]);
      } else { tc.haz = 'treasure'; tPlaced++; if (colsSel) colCnt[tc.x]++; }
    }
    if (tPlaced < t) return f;
    if (bandR && !placeMines()) return f;
    // 도구가 쓸 광맥 자료(reviews/23 3.6): 세로줄의 세 줄, 대각선 짝, 무리 묶음, 금 띠(보물 주변의 지뢰 없는 칸)
    if (colsSel) f.treasureCols = colsSel;
    if (rule === 'diag') f.diagPairs = diagPairs;
    if (rule === 'trio') f.groups = groups;
    if (bandR) { var bandSet = {}; cells.forEach(function (c) { if (c.haz === 'treasure') neighbors(f, c.x, c.y).forEach(function (n) { if (n.haz !== 'treasure') bandSet[idx(n)] = 1; }); }); f.band = Object.keys(bandSet).map(Number).sort(function (p, q) { return p - q; }); }
    f.twin = !!spec.twin;
    var tierUp = (rule === 'minepair' ? minepairUp() : 0);
    var tiers = row.tiers.slice();
    cells.forEach(function (c) { if (c.haz === 'treasure') c.tier = Math.min(3, 1 + weightedIdx(rng, tiers) + tierUp); });
    cells.forEach(function (c) { if (!c.haz && !c.stair && rng() < row.res) c.res = row.rv; });
    f.ok = checkFloor(f);
    return f;
  }
  function checkFloor(f) {
    var i, c;
    var cap = CONFIG.numberCap + (f.chunk ? 1 : 0);
    for (i = 0; i < N; i++) { c = f.cells[i]; if (!c.haz && numAt(f, c) > cap) return false; }
    var s = cellAt(f, f.stair.x, f.stair.y);
    if (neighbors(f, s.x, s.y).filter(function (n) { return !n.haz; }).length < 3) return false;
    if (startChainSize(f) < CONFIG.startChainMin) return false;
    if (!safePath(f, f.sx, f.sy, s.x, s.y)) return false;
    if (!checkRule(f)) return false;
    return true;
  }
  // 광맥 규칙 준수 검사(큰 덩이 칸은 규칙에서 뺀다). 쌍둥이 지뢰 변덕(f.twin)도 함께 본다
  function checkRule(f, ruleOverride) {
    var rule = ruleOverride || f.rule, i, c;
    var T = f.cells.filter(function (c) { return c.haz === 'treasure'; });
    var M = f.cells.filter(function (c) { return c.haz === 'mine'; });
    if (rule === 'pair' || (f.twin && CONFIG.twinBoth)) for (i = 0; i < T.length; i++) { if (orthN(f, T[i].x, T[i].y).filter(function (n) { return n.haz === 'treasure'; }).length !== 1) return false; }
    if (rule === 'lonely') for (i = 0; i < T.length; i++) { if (neighbors(f, T[i].x, T[i].y).some(function (n) { return n.haz === 'treasure'; })) return false; }
    if (rule === 'border') for (i = 0; i < T.length; i++) { if (!isBorder(T[i].x, T[i].y)) return false; }
    if (rule === 'rows') { var rs = {}; T.forEach(function (c) { rs[c.y] = 1; }); var ks = Object.keys(rs).map(Number); if (ks.length > 3) return false; if (ks.some(function (a) { return rs[a + 1]; })) return false; }
    if (rule === 'minepair' || f.twin) for (i = 0; i < M.length; i++) { if (orthN(f, M[i].x, M[i].y).filter(function (n) { return n.haz === 'mine'; }).length !== 1) return false; }
    if (rule === 'cols') {   // 세 줄 이하, 좌우로 이웃하지 않음, 줄마다 2개 이상
      var cs = {}; T.forEach(function (c) { cs[c.x] = (cs[c.x] || 0) + 1; }); var ck = Object.keys(cs).map(Number);
      if (ck.length > 3 || ck.some(function (a) { return cs[a + 1] || cs[a] < 2; })) return false;
    }
    if (rule === 'diag') for (i = 0; i < T.length; i++) {   // 대각선에 정확히 하나, 위·아래·왼쪽·오른쪽에는 없음
      if (orthN(f, T[i].x, T[i].y).some(function (n) { return n.haz === 'treasure'; })) return false;
      if (diagN(f, T[i].x, T[i].y).filter(function (n) { return n.haz === 'treasure'; }).length !== 1) return false;
    }
    if (rule === 'trio') {   // 위·아래·왼쪽·오른쪽으로 이어진 셋씩, 묶음끼리는 주변 8칸으로도 닿지 않음
      var gseen = {};
      for (i = 0; i < T.length; i++) {
        if (gseen[idx(T[i])]) continue;
        var comp = [T[i]], gq = [T[i]]; gseen[idx(T[i])] = 1;
        while (gq.length) { var gp = gq.pop(); neighbors(f, gp.x, gp.y).forEach(function (n) { if (n.haz === 'treasure' && !gseen[idx(n)]) { gseen[idx(n)] = 1; comp.push(n); gq.push(n); } }); }
        if (comp.length !== 3) return false;   // 8칸으로 이어진 덩어리가 곧 한 무리
        var oc = comp.filter(function (a) { return comp.some(function (b) { return Math.abs(a.x - b.x) + Math.abs(a.y - b.y) === 1; }); });
        var mid = comp.filter(function (a) { return comp.filter(function (b) { return Math.abs(a.x - b.x) + Math.abs(a.y - b.y) === 1; }).length === 2; });
        if (oc.length !== 3 || mid.length !== 1) return false;   // 셋이 위·아래·왼쪽·오른쪽으로 한 줄로 이어짐(가운데 칸 하나)
      }
    }
    if (rule === 'band') for (i = 0; i < T.length; i++) { if (neighbors(f, T[i].x, T[i].y).some(function (n) { return n.haz === 'mine'; })) return false; }
    if (f.chunk) {   // 덩이 주변에는 보통 보물이 없다
      for (i = 0; i < T.length; i++) { c = T[i]; var C = f.chunk; if (c.x >= C.x - 1 && c.x <= C.x + C.w && c.y >= C.y - 1 && c.y <= C.y + C.h) return false; }
    }
    return true;
  }
  function startChainSize(f) {
    var start = cellAt(f, f.sx, f.sy), seen = {}, q = [start], n = 0;
    seen[idx(start)] = 1;
    while (q.length) {
      var c = q.shift(); n++;
      if (numAt(f, c) !== 0) continue;
      neighbors(f, c.x, c.y).forEach(function (nb) { if (!seen[idx(nb)] && !nb.haz && !nb.stair) { seen[idx(nb)] = 1; q.push(nb); } });
    }
    return n;
  }
  function safePath(f, ax, ay, bx, by) {
    var seen = {}, q = [cellAt(f, ax, ay)]; seen[idx(q[0])] = 1;
    while (q.length) {
      var c = q.shift(); if (c.x === bx && c.y === by) return true;
      neighbors(f, c.x, c.y).forEach(function (nb) { if (!seen[idx(nb)] && !nb.haz) { seen[idx(nb)] = 1; q.push(nb); } });
    }
    return false;
  }
  // 층에 남은 보물·지뢰 수(countsShown일 때 화면에 보이는 값). 큰 덩이는 따로 세요
  function remaining(f) { var t = 0, m = 0; f.cells.forEach(function (c) { if (c.removed) return; if (c.haz === 'treasure') t++; else if (c.haz === 'mine') m++; }); return { t: t, m: m }; }
  // 남은 보물 수(눈금 광맥 표시용, 화면에 보이는 값)
  function tallyRow(f, y) { var n = 0; for (var x = 0; x < W; x++) { var c = f.cells[y * W + x]; if (c.haz === 'treasure' && !c.removed) n++; } return n; }

  // ---------- 추리(플레이어가 볼 수 있는 정보만 쓴다) ----------
  // 반환: st[i] 0 모름 / 1 안전(위험 없음) / 2 위험(지뢰·보물·덩이), canT/canM: 보물·지뢰일 수 있는가
  // tre = 위험이면서 지뢰일 수 없음(보물. 덩이 층에서는 '보물 또는 덩이'), mine = 위험이면서 보물일 수 없음(덩이 층에서는 '지뢰 또는 덩이')
  function deduce(f, opt) {
    opt = opt || {};
    var st = new Int8Array(N), canT = new Int8Array(N), canM = new Int8Array(N), i, c;
    var chunkShown = !!f.chunk && !f.chunk.done && feat('chunkShown');   // 덩이 자리가 보이면 덩이 칸은 '덩이'로 알고, 나머지는 보통 층처럼 푼다
    var chunkFloor = !!f.chunk && !f.chunk.done && !chunkShown;
    var isC = new Int8Array(N);
    var twin = f.rule === 'minepair' || f.twin;
    var cons = [];
    for (i = 0; i < N; i++) {
      c = f.cells[i];
      if (c.cover === 'open') continue;
      canT[i] = 1; canM[i] = 1;
      if (c.probe === 'mine' || c.faded === 1) { st[i] = 2; canT[i] = 0; }
      else if (c.faded === 2) { st[i] = 2; canM[i] = 0; }
      else if (c.probe === 'safe') canM[i] = 0;
      if (c.fizzle) canM[i] = 0;
    }
    var si = shownStair(f);   // 보이는 계단 칸은 빈 칸이에요(지뢰도 보물도 아님)
    if (si >= 0) { canT[si] = 0; canM[si] = 0; st[si] = 1; }
    if (chunkShown) for (i = 0; i < N; i++) { c = f.cells[i]; if (c.chunk && c.cover !== 'open') { isC[i] = 1; st[i] = 2; canT[i] = 0; canM[i] = 0; } }
    for (i = 0; i < N; i++) {
      c = f.cells[i];
      if (c.cover !== 'open') continue;
      var U = [], nb = neighbors(f, c.x, c.y);
      for (var k = 0; k < nb.length; k++) if (nb[k].cover !== 'open') U.push(idx(nb[k]));
      var nn = numAt(f, c);
      if (U.length && !(opt.blur && nn >= 4)) cons.push({ n: nn, U: U });   // 뭉개진 숫자: 4 이상은 정확한 값을 모른다(봇용 어림)
    }
    function isDugT(c) { return c.cover === 'open' && c.removed && c.haz === 'treasure'; }
    function isDugM(c) { return c.cover === 'open' && c.removed && c.haz === 'mine'; }
    function defT(i) { return st[i] === 2 && !canM[i] && !isC[i]; }
    function defM(i) { return st[i] === 2 && !canT[i] && !isC[i]; }
    // 무리 광맥(01 9.3): 보물로 확인된 칸 주변에 놓일 수 있는 셋 묶음을 모두 세어 본다.
    // 묶음은 위·아래·왼쪽·오른쪽으로 이어진 셋(일자·ㄱ자)이고, 묶음 주변 8칸에는 다른 보물이 없다
    function trioDeduce() {
      var known = new Int8Array(N), q, p;
      for (q = 0; q < N; q++) { var kc = f.cells[q]; if (isDugT(kc) || (kc.cover !== 'open' && defT(q) && !chunkFloor)) known[q] = 1; }
      function maybe(j) { var z = f.cells[j]; return z.cover !== 'open' && canT[j] && st[j] !== 1; }
      function shapes(cx, cy, one) {   // (cx, cy)를 품는 셋 묶음 가운데 지금 정보와 어긋나지 않는 것(one이면 하나만 찾고 멈춤)
        var out = [];
        for (var s = 0; s < TROMINO.length; s++) for (var k = 0; k < 3; k++) {
          var ox = cx - TROMINO[s][k][0], oy = cy - TROMINO[s][k][1], G = [], ok = true;
          for (var e = 0; e < 3 && ok; e++) { var gx = ox + TROMINO[s][e][0], gy = oy + TROMINO[s][e][1]; if (!inB(gx, gy)) ok = false; else { var gj = gy * W + gx; if (!known[gj] && !maybe(gj)) ok = false; else G.push(gj); } }
          if (!ok) continue;
          for (e = 0; e < 3 && ok; e++) { var gc = f.cells[G[e]]; var nb = neighbors(f, gc.x, gc.y); for (var h = 0; h < nb.length; h++) { var hj = idx(nb[h]); if (known[hj] && G.indexOf(hj) < 0) { ok = false; break; } } }
          if (ok) { out.push(G); if (one) return out; }
        }
        return out;
      }
      var done = new Int8Array(N);
      for (q = 0; q < N; q++) {
        if (!known[q] || done[q]) continue;
        // 8칸으로 이어진 확인된 보물은 같은 무리
        var comp = [q], stack = [q]; done[q] = 1;
        while (stack.length) { p = f.cells[stack.pop()]; neighbors(f, p.x, p.y).forEach(function (n) { var j = idx(n); if (known[j] && !done[j]) { done[j] = 1; comp.push(j); stack.push(j); } }); }
        if (comp.length > 3) continue;
        var c0 = f.cells[comp[0]];
        var Gs = shapes(c0.x, c0.y).filter(function (G) { return comp.every(function (j) { return G.indexOf(j) >= 0; }); });
        if (!Gs.length) continue;
        // 모든 묶음에 드는 칸은 보물, 어느 묶음에도 들지 않는 주변 칸은 보물이 아니다
        var cnt = {}, inAny = {};
        Gs.forEach(function (G) { G.forEach(function (j) { cnt[j] = (cnt[j] || 0) + 1; inAny[j] = 1; }); });
        Object.keys(cnt).forEach(function (k) { var j = +k; if (cnt[j] === Gs.length && !known[j]) { setSt(j, 2); noM(j); } });
        var halo = {};
        Gs.forEach(function (G) { G.forEach(function (j) { var gc = f.cells[j]; neighbors(f, gc.x, gc.y).forEach(function (n) { halo[idx(n)] = 1; }); }); });
        Object.keys(halo).forEach(function (k) { var j = +k; if (!inAny[j] && f.cells[j].cover !== 'open') {
          // 이 무리가 어떤 묶음이 되든 닿는 칸이면 보물이 아니다
          var gx = f.cells[j].x, gy = f.cells[j].y;
          if (Gs.every(function (G) { return G.some(function (g) { return cheb(f.cells[g].x, f.cells[g].y, gx, gy) === 1; }); })) noT(j);
        } });
      }
      // 아직 모르는 칸: 그 칸을 품는 셋 묶음이 하나도 안 되면 보물이 아니다
      for (q = 0; q < N; q++) { var uc = f.cells[q]; if (uc.cover === 'open' || !canT[q] || known[q]) continue; if (!shapes(uc.x, uc.y, true).length) noT(q); }
    }
    var changed = true, guard = 0;
    function setSt(i, v) { if (st[i] !== v) { if (st[i] === 0) { st[i] = v; changed = true; } } }
    function noT(i) { if (canT[i]) { canT[i] = 0; changed = true; } }
    function noM(i) { if (canM[i]) { canM[i] = 0; changed = true; } }
    while (changed && guard++ < 60) {
      changed = false;
      // 숫자 기본 + 포함 관계
      var red = [];
      for (i = 0; i < cons.length; i++) {
        var K = cons[i], u = [], h = 0;
        for (var j = 0; j < K.U.length; j++) { var q = K.U[j]; if (st[q] === 2) h++; else if (st[q] === 0) u.push(q); }
        if (!u.length) continue;
        var r = K.n - h;
        if (r === u.length) u.forEach(function (x) { setSt(x, 2); });
        else if (r === 0) u.forEach(function (x) { setSt(x, 1); });
        else red.push({ r: r, u: u });
      }
      if (!changed) {
        for (i = 0; i < red.length && !changed; i++) for (j = 0; j < red.length; j++) {
          if (i === j) continue;
          var A = red[i], B = red[j];
          if (A.u.length >= B.u.length) continue;
          var sub = true; for (k = 0; k < A.u.length; k++) if (B.u.indexOf(A.u[k]) < 0) { sub = false; break; }
          if (!sub) continue;
          var diff = B.u.filter(function (x) { return A.u.indexOf(x) < 0; }), dr = B.r - A.r;
          if (dr === diff.length) diff.forEach(function (x) { setSt(x, 2); });
          else if (dr === 0) diff.forEach(function (x) { setSt(x, 1); });
        }
      }
      // 광맥 규칙
      var rule = f.rule;
      var TP = [];   // 보물로 확인된 자리(캔 것 + 확정)
      for (i = 0; i < N; i++) { c = f.cells[i]; if (isDugT(c) || (c.cover !== 'open' && defT(i) && !chunkFloor)) TP.push(c); }
      if (rule === 'border') for (i = 0; i < N; i++) { c = f.cells[i]; if (c.cover !== 'open' && !isBorder(c.x, c.y)) noT(i); }
      if (rule === 'lonely') TP.forEach(function (p) { neighbors(f, p.x, p.y).forEach(function (n) { if (n.cover !== 'open') noT(idx(n)); }); });
      if (rule === 'rows') {
        var rs = {}; TP.forEach(function (p) { rs[p.y] = 1; });
        // 01 9.3 가로줄 (1): 보물이 나온 줄의 바로 위·아래 줄에는 보물이 없다(세 줄은 서로 붙지 않는다)
        for (i = 0; i < N; i++) { c = f.cells[i]; if (c.cover !== 'open' && !rs[c.y] && (rs[c.y - 1] || rs[c.y + 1])) noT(i); }
        if (Object.keys(rs).length >= 3) for (i = 0; i < N; i++) { c = f.cells[i]; if (c.cover !== 'open' && !rs[c.y]) noT(i); }
      }
      if (rule === 'cols') {   // 01 9.3 세로줄: 가로줄을 돌린 꼴
        var cs = {}; TP.forEach(function (p) { cs[p.x] = 1; });
        for (i = 0; i < N; i++) { c = f.cells[i]; if (c.cover !== 'open' && !cs[c.x] && (cs[c.x - 1] || cs[c.x + 1])) noT(i); }
        if (Object.keys(cs).length >= 3) for (i = 0; i < N; i++) { c = f.cells[i]; if (c.cover !== 'open' && !cs[c.x]) noT(i); }
      }
      if (rule === 'diag') {   // 01 9.3 대각선: 짝은 대각선 네 칸 중 하나, 위·아래·왼쪽·오른쪽에는 보물이 없다
        TP.forEach(function (p) {
          orthN(f, p.x, p.y).forEach(function (n) { if (n.cover !== 'open') noT(idx(n)); });
          var dn = diagN(f, p.x, p.y);
          var known = dn.filter(function (n) { return isDugT(n) || (n.cover !== 'open' && defT(idx(n))); });
          if (known.length) dn.forEach(function (n) { if (n.cover !== 'open' && known.indexOf(n) < 0) noT(idx(n)); });
          else {
            var cand = dn.filter(function (n) { return n.cover !== 'open' && canT[idx(n)] && st[idx(n)] !== 1; });
            if (cand.length === 1) { setSt(idx(cand[0]), 2); noM(idx(cand[0])); }
          }
        });
        for (i = 0; i < N; i++) {   // 짝이 될 대각선 칸이 하나도 없으면 보물이 아니다
          c = f.cells[i]; if (c.cover === 'open' || !canT[i]) continue;
          var anyD = diagN(f, c.x, c.y).some(function (n) {
            if (isDugT(n)) return !diagN(f, n.x, n.y).some(function (z) { return z !== c && (isDugT(z) || (z.cover !== 'open' && defT(idx(z)))); });
            return n.cover !== 'open' && canT[idx(n)] && st[idx(n)] !== 1;
          });
          if (!anyD) noT(i);
        }
      }
      if (rule === 'trio') trioDeduce();
      if (rule === 'band') {   // 01 9.3 금 띠: 보물 주변에는 지뢰가 없고, 지뢰 주변에는 보물이 없다
        TP.forEach(function (p) { neighbors(f, p.x, p.y).forEach(function (n) { if (n.cover !== 'open') noM(idx(n)); }); });
        for (i = 0; i < N; i++) { c = f.cells[i]; if (isDugM(c) || (c.cover !== 'open' && defM(i) && !chunkFloor)) neighbors(f, c.x, c.y).forEach(function (n) { if (n.cover !== 'open') noT(idx(n)); }); }
      }
      if (rule === 'tally') {
        for (var y = 0; y < H; y++) {
          var kk = tallyRow(f, y), posT = [], defTn = 0;
          for (var x = 0; x < W; x++) { var ii = y * W + x; if (f.cells[ii].cover === 'open') continue; if (canT[ii] && st[ii] !== 1) posT.push(ii); if (defT(ii)) defTn++; }
          if (kk === 0) posT.forEach(noT);
          else if (posT.length === kk) posT.forEach(function (q) { setSt(q, 2); noM(q); });
          else if (defTn === kk) posT.forEach(function (q) { if (!defT(q)) noT(q); });
        }
      }
      if (rule === 'pair' || (f.twin && CONFIG.twinBoth)) {
        TP.forEach(function (p) {
          var on = orthN(f, p.x, p.y);
          var known = on.filter(function (n) { return isDugT(n) || (n.cover !== 'open' && defT(idx(n))); });
          if (known.length) on.forEach(function (n) { if (n.cover !== 'open' && known.indexOf(n) < 0) noT(idx(n)); });
          else {
            var cand = on.filter(function (n) { return n.cover !== 'open' && canT[idx(n)] && st[idx(n)] !== 1; });
            if (cand.length === 1) { setSt(idx(cand[0]), 2); noM(idx(cand[0])); }
          }
        });
        for (i = 0; i < N; i++) {
          c = f.cells[i]; if (c.cover === 'open' || !canT[i]) continue;
          var any = orthN(f, c.x, c.y).some(function (n) {
            if (isDugT(n)) return !orthN(f, n.x, n.y).some(function (z) { return z !== c && (isDugT(z) || (z.cover !== 'open' && defT(idx(z)))); });
            return n.cover !== 'open' && canT[idx(n)] && st[idx(n)] !== 1;
          });
          if (!any) noT(i);
        }
      }
      if (twin) {
        var MP = [];
        for (i = 0; i < N; i++) { c = f.cells[i]; if (isDugM(c) || (c.cover !== 'open' && defM(i) && !chunkFloor)) MP.push(c); }
        MP.forEach(function (p) {
          var on = orthN(f, p.x, p.y);
          var known = on.filter(function (n) { return isDugM(n) || (n.cover !== 'open' && defM(idx(n)) && !chunkFloor); });
          if (known.length) on.forEach(function (n) { if (n.cover !== 'open' && known.indexOf(n) < 0) noM(idx(n)); });
          else {
            var cand = on.filter(function (n) { return n.cover !== 'open' && canM[idx(n)] && st[idx(n)] !== 1; });
            if (cand.length === 1) { setSt(idx(cand[0]), 2); noT(idx(cand[0])); }
          }
        });
        for (i = 0; i < N; i++) {
          c = f.cells[i]; if (c.cover === 'open' || !canM[i]) continue;
          var anyM = orthN(f, c.x, c.y).some(function (n) {
            if (isDugM(n)) return !orthN(f, n.x, n.y).some(function (z) { return z !== c && (isDugM(z) || (z.cover !== 'open' && defM(idx(z)))); });
            return n.cover !== 'open' && canM[idx(n)] && st[idx(n)] !== 1;
          });
          if (!anyM) noM(i);
        }
      }
      // 보물도 지뢰도 될 수 없으면 빈 칸(덩이 층은 덩이일 수 있어 쓰지 않는다)
      if (!chunkFloor) for (i = 0; i < N; i++) if (f.cells[i].cover !== 'open' && st[i] === 0 && !canT[i] && !canM[i]) setSt(i, 1);
      for (i = 0; i < N; i++) if (st[i] === 1) { canT[i] = 0; canM[i] = 0; }
    }
    var out = { st: st, canT: canT, canM: canM, safe: [], haz: [], tre: [], mine: [], stairCand: [], chunk: [], isC: isC };
    for (i = 0; i < N; i++) {
      c = f.cells[i]; if (c.cover === 'open') continue;
      if (isC[i]) { out.chunk.push(i); continue; }
      if (st[i] === 1) { if (i !== si || stairReach(f)) out.safe.push(i); }
      else if (st[i] === 2) { out.haz.push(i); if (!canM[i]) out.tre.push(i); else if (!canT[i]) out.mine.push(i); }
    }
    out.stairCand = stairCandidates(f, st, opt.sleepy);
    return out;
  }
  // 처음부터 보이는 계단(stairShown): 아직 안 연 계단 칸 번호, 없으면 -1. 첫 판 지하 3층의 막힌 계단은 보이지 않아요
  function shownStair(f) {
    if (!CONFIG.stairShown || !f.stair || f.stair.blocked) return -1;
    var c = cellAt(f, f.stair.x, f.stair.y);
    return c && c.cover !== 'open' ? idx(c) : -1;
  }
  function stairReach(f) { return neighbors(f, f.stair.x, f.stair.y).some(function (n) { return n.cover === 'open'; }); }
  // 밑줄 숫자로 계단 후보 좁히기(묻힌 계단이면 밑줄이 없다)
  function stairCandidates(f, st, sleepy) {
    if (!f.stair || f.stair.found) return [];
    if (CONFIG.stairShown) { var si = shownStair(f); return si >= 0 && stairReach(f) ? [si] : []; }
    var s = f.stair, hinted = [];
    if (!sleepy) for (var i = 0; i < N; i++) { var c = f.cells[i]; if (c.cover === 'open' && cheb(c.x, c.y, s.x, s.y) === 1) hinted.push(c); }
    if (!hinted.length) return [];
    var cands = [];
    neighbors(f, hinted[0].x, hinted[0].y).forEach(function (q) {
      if (q.cover === 'open' || (st && st[idx(q)] === 2)) return;
      if (!hinted.every(function (h) { return cheb(h.x, h.y, q.x, q.y) === 1; })) return;
      if (neighbors(f, q.x, q.y).some(function (n) { return n.cover === 'open' && cheb(n.x, n.y, s.x, s.y) !== 1; })) return;
      cands.push(idx(q));
    });
    return cands;
  }
  // 생성 직후 검사: 숫자·규칙·밑줄만으로(찍기, 발파, 두드려 보기 없이) 계단까지 갈 수 있는가
  function isSolvable(f0) {
    var f = cloneFloor(f0);
    simOpen(f, cellAt(f, f.sx, f.sy));
    for (var it = 0; it < 200; it++) {
      if (cellAt(f, f.stair.x, f.stair.y).cover === 'open') return true;
      var D = deduce(f), prog = false;
      D.safe.forEach(function (i) { if (f.cells[i].cover !== 'open') { simOpen(f, f.cells[i]); prog = true; } });
      if (!prog) D.tre.forEach(function (i) { var c = f.cells[i]; if (c.cover !== 'open') { c.cover = 'open'; c.removed = true; simChainAround(f, c); prog = true; } });
      if (!prog && D.stairCand.length === 1) { simOpen(f, f.cells[D.stairCand[0]]); prog = true; }
      if (!prog) return false;
    }
    return false;
  }
  // 쓸모 검사용: 안전한 칸을 다 열고, 규칙으로 정체가 밝혀진 칸을 캐거나 없애기를 되풀이했을 때 '보물로 확정'된 칸 수.
  // 규칙이 첫 보물을 캐야 열리는 층(짝·외톨이·가로줄·세로줄·대각선·무리·금 띠)은 경계의 보물 하나를 먼저 캔 것으로 친다(그 칸은 세지 않는다)
  function usefulCount(f0) {
    var g = cloneFloor(f0), n = 0, nm = 0, openers = 0, maxOpen = g.rule === 'pair' || g.rule === 'diag' || g.rule === 'trio' ? 3 : g.rule === 'lonely' ? 2 : 1;
    simOpen(g, cellAt(g, g.sx, g.sy));
    for (var it = 0; it < 200; it++) {
      var D = deduce(g), prog = false;
      D.safe.forEach(function (i) { var c = g.cells[i]; if (c.cover !== 'open') { simOpen(g, c); prog = true; } });
      if (prog) continue;
      D.tre.forEach(function (i) { var c = g.cells[i]; if (c.cover !== 'open' && c.haz === 'treasure') { n++; c.cover = 'open'; c.removed = true; simChainAround(g, c); prog = true; } });
      D.mine.forEach(function (i) { var c = g.cells[i]; if (c.cover !== 'open' && c.haz === 'mine') { nm++; c.cover = 'open'; c.removed = true; simChainAround(g, c); prog = true; } });
      if (prog) continue;
      if (openers < maxOpen && ['pair', 'lonely', 'rows', 'cols', 'diag', 'trio', 'band'].indexOf(g.rule) >= 0) {
        var t = g.cells.filter(function (c) { return c.cover !== 'open' && c.haz === 'treasure' && neighbors(g, c.x, c.y).some(function (z) { return z.cover === 'open'; }); })[0];
        if (t) { openers++; t.cover = 'open'; t.removed = true; simChainAround(g, t); continue; }
      }
      break;
    }
    return CONFIG.usefulMineRules.indexOf(g.rule) >= 0 ? nm : n;   // R35: 외톨이·가로줄·테두리는 지뢰로 확정되는 칸 수
  }
  function cloneFloor(f) {
    var g = Object.assign({}, f);
    g.cells = f.cells.map(function (c) { return Object.assign({}, c); });
    g.stair = f.stair ? Object.assign({}, f.stair) : null;
    g.chunk = f.chunk ? Object.assign({}, f.chunk) : null;
    return g;
  }
  function simOpen(f, c) {
    c.cover = 'open';
    if (c.haz) { c.removed = true; simChainAround(f, c); return; }
    if (numAt(f, c) === 0) simChain(f, c);
  }
  function simChainAround(f, c) { neighbors(f, c.x, c.y).forEach(function (n) { if (n.cover === 'open' && numAt(f, n) === 0) simChain(f, n); }); }
  function simChain(f, src) {
    var q = [src];
    while (q.length) {
      var c = q.shift(); if (numAt(f, c) !== 0) continue;
      neighbors(f, c.x, c.y).forEach(function (n) { if (n.cover !== 'open' && !liveHaz(n) && !n.stair) { n.cover = 'open'; q.push(n); } });
    }
  }

  // ---------- 판 / 하루 ----------
  function newRun(seed, opts) {
    opts = opts || {};
    seed = (seed == null ? (Date.now() & 0x7fffffff) : seed) >>> 0;
    var run = {
      seed: seed, day: 1, cash: 0, paid: 0, stamps: 0, tutorial: !!opts.tutorial, record: !!opts.record, char: opts.tutorial ? 'miner' : (CHAR_IDS_OK(opts.char) || 'miner'),
      grade: Math.max(1, Math.min(CONFIG.gradeNames.length, opts.grade || 1)), daily: opts.daily || null, preset: CONFIG.preset, poolStage: opts.poolStage != null ? opts.poolStage : null,   // 도구 풀 단계(R157). 없으면 모두(봇·테스트·오늘의 광산·시드 판)
      owned: [], paidFor: {}, cons: [], consumables: [], toolState: {}, toolRun: {}, phase: opts.tutorial ? 'deed' : 'deed', d: null, room: null,
      shop: null, settle: null, payment: null, final: null, gang: null, orders: [], order: null,
      log: [], logSeq: 0, fx: [], history: [], eventCounts: {},
      stats: { deepest: 0, treasures: 0, collapses: 0, mines: 0, chainMax: 0, earned: 0, blasts: 0, chords: 0, boxes: 0, sold: 0, fused: 0 },
      boxOffer: null, boxed: {}, keeps: [], loanUsed: false, loan: null,
      mutationPlan: {}
    };
    // 등급이 오르면 납부액에 배수(01 14.2). 판마다 납부 표를 따로 들고 있어요
    var gm = gradeMulOf(run) * (run.tutorial ? CONFIG.firstRunDiscount || 1 : 1);
    run.payments = CONFIG.payments.map(function (p) { return { day: p.day, name: p.name, amount: gm === 1 ? p.amount : Math.round(p.amount * gm / 10) * 10 }; });
    // 변덕은 판 시작에 정하고 앞 납부 때 알린다
    var pool = shuffle(MUTATION_IDS.filter(function (m) { return !(CONFIG.stairShown && m === 'sleepy'); }), rngFrom(hashSeed(seed, 0x4d555441)));
    if (run.tutorial) pool = [TUTORIAL_MUT8].concat(pool.filter(function (m) { return m !== TUTORIAL_MUT8; }));
    if (feat('mutations')) { run.mutationPlan[8] = [pool[0]]; run.mutationPlan[15] = [pool[1], pool[2]]; }
    planRun(run);
    // 중개소 선물(R43): 일반 도구 셋. 첫 판은 고정
    var kit = rngFrom(hashSeed(seed, 0x4b4954));
    run.giftOpts = !feat('startGift') ? [] : run.tutorial ? CONFIG.gift.tutorial.slice() : shuffle(toolPool(run).filter(function (t) { return t.kind === 'passive' && t.rarity === CONFIG.gift.rarity; }).map(function (t) { return t.id; }), kit).slice(0, CONFIG.gift.n);
    run.giftDone = false; run.taught = {};
    prepareDay(run);
    return run;
  }
  function paymentFor(day, run) { var P = pays(run); for (var i = 0; i < P.length; i++) if (P[i].day === day) return P[i]; return null; }
  function nextPayment(run) { var P = pays(run); for (var i = 0; i < P.length; i++) if (P[i].day >= run.day && i >= run.stamps) return P[i]; return null; }
  function paymentIndex(p, run) { return pays(run).indexOf(p) + 1; }
  // 게시판 시세 한 줄(02 6.1). 도장마다 값이 오르거나 층이 깊어져요
  function rateText(run) {
    var S = CONFIG.stages, st = Math.min(run.stamps, S.length - 1), cur = S[st], last = st >= pays(run).length - 1, nx = !last && st + 1 < S.length ? S[st + 1] : null, vm = cur.valueMul;
    var base = '도장 ' + st + '개: 캔 값 ×' + vm + ' · 금 알갱이 ' + Math.floor(CONFIG.treasureValue[1] * vm) + ' · 청록 보석 ' + Math.floor(CONFIG.treasureValue[2] * vm) + ' · 금잔 ' + Math.floor(CONFIG.treasureValue[3] * vm);
    if (!nx) return base + '. 장마까지 이 값입니다';
    if (nx.valueMul !== vm) return base + '. 도장 ' + (st + 1) + '개면 ×' + nx.valueMul + '입니다';
    if (nx.rowShift > cur.rowShift) return base + '. 도장 ' + (st + 1) + '개면 갱이 한 층 깊어집니다';
    return base;
  }
  function stageChangeText(run) {   // 도장이 막 찍힌 뒤 무엇이 바뀌는지
    var S = CONFIG.stages, a = S[Math.min(run.stamps - 1, S.length - 1)], b = S[Math.min(run.stamps, S.length - 1)], out = [];
    if (b.valueMul !== a.valueMul) out.push(TEXT.stageChange.mul.replace('{mul}', b.valueMul));
    if (b.rowShift > a.rowShift) out.push(TEXT.stageChange.deep);
    return out.length ? out.join(' · ') : TEXT.stageChange.same;
  }
  // 목표 표시(R16): "계약금 600까지 120 남음 · Day 3"
  function goalInfo(run) {
    var p = nextPayment(run); if (!p) return null;
    var have = run.cash + (run.d && (run.phase === 'mine' || run.phase === 'room') ? run.d.pocket : 0);
    return { name: p.name, amount: p.amount, day: p.day, left: Math.max(0, p.amount - have), have: have, daysLeft: p.day - run.day };
  }

  // 광맥 하나 뽑기: 맨땅은 다른 규칙의 절반 확률(01 8.2)
  function drawRules(pool, rng, n) {
    var left = pool.slice(), out = [];
    while (out.length < n && left.length) {
      var k = weightedIdx(rng, left.map(function (r) { return r === 'plain' ? 0.5 : 1; }));
      out.push(left[k]); left.splice(k, 1);
    }
    return out;
  }
  function rulePoolFor(run, depth, twin) {
    var pool = depth <= 2 ? ['plain', 'pair', 'lonely', 'border', 'tally', 'cols', 'diag', 'trio', 'band'] : RULE_IDS.slice();
    var PL = poolList(run);
    if (PL) {   // 등급별 광맥 풀(01 14.2). 얕은 층에 나올 광맥이 풀에 없으면 깊이 제한 없이 풀 그대로
      var inPool = pool.filter(function (r) { return PL.indexOf(r) >= 0; });
      pool = inPool.length ? inPool : PL.slice();
    }
    if (twin) {   // 쌍둥이 지뢰 날
      var nt = pool.filter(function (r) { return r !== 'minepair' && !(CONFIG.twinBoth && r === 'lonely'); });
      pool = nt.length ? nt : ['plain'];
    }
    return pool;
  }
  // 판 계획(01 10.6 PLAN, 11.2·11.3): 15일 치 갱 상태, 주문 두 장, 첫 층 광맥을 판을 시작할 때 정한다
  function planRun(run) {
    var rng = rngFrom(hashSeed(run.seed, 0x504c414e)), days = CONFIG.days, day;
    var normal = GANG.filter(function (g) { return !g.good; }), gangs = [], count = {};
    for (day = 1; day <= days; day++) {
      var gid = null;
      if (!feat('gang')) gid = null;                                               // v22: 갱 상태 없음
      else if (run.tutorial && day === 1) gid = null;                              // 첫 판 Day 1은 게시판이 없다
      else if (run.tutorial && TUTORIAL.gang[day]) gid = TUTORIAL.gang[day];        // 첫 판 Day 2 벽이 얇은 날, Day 3 손이 잘 풀린 날
      else {
        var prev = gangs[gangs.length - 1];
        var pool = normal.filter(function (g) { return g.id !== prev && (count[g.id] || 0) < 2 && !(run.tutorial && day <= 3 && g.id === 'toss'); });   // 이틀 연속 없음, 한 판 두 번까지
        gid = pick(pool, rng).id;
      }
      if (gid) count[gid] = (count[gid] || 0) + 1;
      gangs.push(gid);
    }
    // 쌍둥이 지뢰: 한 계약에 한 번, 납부일이 아닌 날(첫 판은 Day 4 이후)
    var cand = []; for (day = 1; day <= days; day++) if (feat('gang') && !paymentFor(day, run) && !(run.tutorial && day < 4) && gangs[day - 1]) cand.push(day);
    if (cand.length) gangs[pick(cand, rng) - 1] = 'twin';
    var orders = [], first = [];
    for (day = 1; day <= days; day++) {
      if (run.tutorial && day === 1) { orders.push([]); first.push('plain'); continue; }
      var a = pick(ORDERS, rng), b = pick(ORDERS.filter(function (o) { return o.group !== a.group; }), rng);   // 서로 다른 묶음
      orders.push(feat('orders') ? [a.id, b.id] : []);
      var twinD = gangs[day - 1] === 'twin';
      var fr = (run.tutorial && TUTORIAL.firstRule[day]) || drawRules(rulePoolFor(run, gangs[day - 1] === 'toss' ? 2 : 1, twinD), rng, 1)[0];
      first.push((day === 1 && !run.tutorial) || (!CONFIG.firstFloorRule && !(run.tutorial && TUTORIAL.firstRule[day])) ? 'plain' : fr);   // Day 1의 지하 1층은 맨땅(01 8.2)
    }
    run.plan = { gang: gangs, orders: orders, firstRule: first };
  }
  // 아침 게시판 준비(첫 판 Day 1은 권리증만)
  function prepareDay(run) {
    if (!run.plan) planRun(run);
    var P = run.plan, i = run.day - 1;
    run.gang = P.gang[i] ? GANG_BY_ID[P.gang[i]] : null;
    run.orders = (P.orders[i] || []).map(function (id) { return ORDER_BY_ID[id]; });
    run.firstRule = P.firstRule[i] || 'plain';
    run.order = null;
    run.phase = (run.day === 1) ? 'deed' : 'board';
  }
  function toGift(run) { if (run.phase === 'deed' && !run.giftDone && run.giftOpts && run.giftOpts.length) { run.phase = 'gift'; return true; } return false; }
  // 선물 고르기: 판 시작 중개소 선물(v2.1) 또는 도장 선물(v22, i = -1이면 도구 대신 금고 돈)
  function chooseGift(run, i) {
    if ((run.phase !== 'gift' && run.phase !== 'deed') || run.giftDone) return { ok: false };
    var cashTaken = 0, id = null;
    if (i === -1 && run.giftCash) { cashTaken = run.giftCash; run.cash += cashTaken; }
    else {
      id = run.giftOpts[i]; if (!id) return { ok: false };
      if (slotsUsed(run) >= slotsOf(run)) return { ok: false, full: true };
      addTool(run, id, 0);
    }
    run.giftDone = true;
    if (run.giftNext === 'shop') { run.giftNext = null; run.giftCash = 0; openShop(run); }
    else run.phase = run.orders.length ? 'board' : 'ready';
    return { ok: true, id: id, cash: cashTaken };
  }
  // 도장 선물 후보 셋: 도장 수가 늘수록 고급·희귀가 잘 나와요. 첫 판 첫 도장은 고정
  function rewardOpts(run) {
    var R = CONFIG.stampReward, k = Math.max(0, Math.min(R.rarity.length - 1, run.stamps - 1)), rng = rngFrom(hashSeed(run.seed, run.day, 0x5245));
    if (run.tutorial && run.stamps === 1) return CONFIG.gift.tutorial.filter(function (id) { return !owns(run, id); });
    var avail = toolPool(run).filter(function (t) { return t.kind === 'passive' && !owns(run, t.id); }), out = [], W = { '일반': R.rarity[k][0], '고급': R.rarity[k][1], '희귀': R.rarity[k][2] };
    while (out.length < R.n + keepSum(run, 'giftPlus') && avail.length) { var j = weightedIdx(rng, avail.map(function (t) { return W[t.rarity] || 1; })); out.push(avail[j].id); avail.splice(j, 1); }
    return out;
  }
  function chooseOrder(run, i) {
    if (run.phase !== 'board' && run.phase !== 'deed' && run.phase !== 'ready') return { ok: false };
    var o = run.orders[i];
    run.order = o ? { id: o.id, prog: 0, done: false, failed: false } : null;
    return { ok: true };
  }
  function startDay(run) {
    if (run.phase !== 'board' && run.phase !== 'deed' && run.phase !== 'ready' && run.phase !== 'gift') return { ok: false };
    if (run.orders.length && !run.order) chooseOrder(run, 0);
    var cm = CONFIG.candleMax + (gradePen(run).candle || 0) + (gang(run, 'shallow') ? 10 : 0) - (gang(run, 'rough') ? 10 : 0) + (charOf(run).candleDelta || 0) + keepSum(run, 'candle') + consHoard(run, 'candle') + (owns(run, 'deepmap') ? 2 * (((run.toolRun || {}).deepmap || {}).n || 0) : 0);
    var hm = Math.max(1, CONFIG.hpMax + keepSum(run, 'hp') + (gradePen(run).hp || 0) + consHoard(run, 'hp'));
    var pay = paymentFor(run.day, run);
    var chunkSrc = pay && (CONFIG.chunks[run.day] || (run.endless ? CONFIG.chunks[CONFIG.days] : null)), chunkSpec = chunkSrc ? Object.assign({}, chunkSrc) : null;   // 끝없는 도장 날은 마지막 도장 날 덩이
    if (chunkSpec) chunkSpec.value = Math.round(chunkSpec.value * gradeMulOf(run));   // 등급 배수는 큰 덩이 값에도(01 14.2)
    run.d = {
      candle: cm, candleMax: cm, hp: hm, hpMax: hm,
      probes: gang(run, 'thin') ? 4 : CONFIG.probesPerDay, probesMax: 0,
      floor: null, floorIdx: 0, px: CONFIG.START.x, py: CONFIG.START.y, face: { dx: 0, dy: 1 },
      pocket: 0, pocketLines: { treasure: 0, treasureN: 0, gravel: 0, chunk: 0, order: 0, refine: 0, sold: 0, drip: 0 },
      streak: (gang(run, 'moon') ? 1 : 0) + keepSum(run, 'streakStart'), embersOn: false, embers: 0, endReason: null, lowWarned: false,
      forkCount: 0, roomForks: {}, mutations: (run.mutationPlan[run.day] || []).slice(),
      chunkSpec: chunkSpec, chunkDone: false, chunkSeen: false,
      embersGiven: false, xOk: 0, xBad: 0,
      stats: { dugT: 0, breaks: 0, hazDigs: 0, safeDigs: 0, treasures: 0, mines: 0, firstTreasureHit: 0, hits: 0, blasts: 0, probes: 0,
               maxStreak: 0, blastMines: 0, chainMax: 0, depth: 0, emberT: 0, oT: 0, gems: 0, bigNumT: 0, floorT: 0, noProbeT: 0 },
      floorsVisited: [], lastLeftChunk: false,
      // 기록 장치(run.record일 때만 센다): 치기·발파 직전 칸을 화면에 보이는 정보로 가른 결과
      rec: { safe: 0, knownT: 0, knownM: 0, bet: 0, unknown: 0, blastSure: 0, blastBet: 0, marks: 0, probes: 0, chords: 0 }
    };
    if (!feat('probeBase')) run.d.probes = 0;   // v22: 두드려 보기는 청진 망치를 가졌을 때만
    if (owns(run, 'tapper')) run.d.probes += 2;
    if (mut(run, 'noprobe')) run.d.probes = 0;   // 마른 손
    run.d.probesMax = run.d.probes;
    run.d.survey = run.d.surveyMax = charOf(run).surveyPerDay || 0;   // 측량사: O 칸 청진 횟수
    // 갈림길 방: 하루 1~2번
    var rng = rngFrom(hashSeed(run.seed, run.day, 77));
    if (!(run.tutorial && run.day === 1) && feat('rooms')) {
      var nRooms = rng() < CONFIG.roomsPerDay.one ? 1 : 2;
      var slots = shuffle(run.tutorial && run.day <= 3 ? [3, 4] : [1, 2, 3, 4], rng).slice(0, nRooms);   // 첫 판 Day 2·3의 정해진 층 갈림길에는 방을 붙이지 않는다
      var kinds = shuffle(['spring', 'merchant'], rng);
      slots.forEach(function (s, k) { run.d.roomForks[s] = kinds[k % 2]; });
    }
    run.toolState = {};
    emit(run, 'on_day_start', { day: run.day });
    run.phase = 'mine';
    var startDepth = stage(run).startDepth + (gang(run, 'toss') ? 1 : 0);
    enterFloor(run, startDepth, run.firstRule || 'plain', CONFIG.START.x, CONFIG.START.y);   // 오늘 첫 층 광맥(게시판에 알림)
    return { ok: true };
  }

  function floorSpec(run, depth, rule, sx, sy) {
    var d = run.d;
    var chunk = (d.chunkSpec && d.chunkSpec.depth === depth && !d.chunkDone) ? d.chunkSpec : null;
    return { depth: depth, rule: rule, sx: sx, sy: sy, seed: hashSeed(run.seed, run.day, depth, RULE_IDS.indexOf(rule) + 1),   // 시드 열쇠: 날, 깊이, 광맥. 같은 시드에 같은 길이면 같은 층(reviews/15 4장)
             chunk: chunk, twin: twinDay(run), gangId: run.gang && run.gang.id, rowShift: stage(run).rowShift,
             extraM: (d.pendingBonus === 'more' ? CONFIG.forkBonus.moreMines : 0) + endlessMines(run) + (gradePen(run).mines || 0), extraT: d.pendingBonus === 'more' ? CONFIG.forkBonus.moreTreasures : 0 };
  }
  // 갈림길 카드의 "보물 n개쯤 · 지뢰 n개쯤"(층 생성 값)
  function floorEstimate(run, depth, rule, bonus) {
    var row = densityRow(depth, stage(run).rowShift), m = row.m, t = row.t;
    if (gang(run, 'smell')) { m += 2; t += 2; }
    if (gang(run, 'quiet')) { m -= 2; t -= 1; }
    if (bonus === 'more') { m += CONFIG.forkBonus.moreMines; t += CONFIG.forkBonus.moreTreasures; }
    m += endlessMines(run);
    var tune = CONFIG.ruleTune && CONFIG.ruleTune[rule]; if (tune) { t += tune.t || 0; m += tune.m || 0; }
    if (rule === 'pair' && t % 2) t++;
    if ((rule === 'minepair' || twinDay(run)) && m % 2) m++;
    if (rule === 'rows') t = Math.max(6, t);
    t = veinCount(rule, t);
    var tw = row.tiers.slice(), tot = tw.reduce(function (a, b) { return a + b; }, 0) || 1;
    // 다 캐면 어림 값: 보물 수 × 등급 평균 값 × 시세 × 캐릭터 · 갈림길 덤. 콤보, 큰 덩이, 유물은 빼요
    var up = rule === 'minepair' ? minepairUp() : 0, avg = 0;
    tw.forEach(function (w, i) { avg += (w / tot) * CONFIG.treasureValue[Math.min(3, i + 1 + up)]; });
    var vm = stage(run).valueMul * (charOf(run).valueMul || 1) * (bonus === 'value' ? CONFIG.forkBonus.valueMul : 1);
    return { t: t, m: m, tiers: tw.map(function (x) { return Math.round(100 * x / tot); }), tierUp: rule === 'minepair',   // 보물 등급 확률(금 알갱이, 청록 보석, 금잔)
             v: Math.round(t * avg * vm / 10) * 10 };
  }
  function enterFloor(run, depth, rule, sx, sy, bonus) {
    var gr;
    var d = run.d, f;
    d.pendingBonus = bonus || null;
    var later = run.tutorial ? TUTORIAL.later[run.day + '-' + depth] : null;
    if (run.tutorial && run.day === 1 && depth <= 3) f = tutorialFloor(run, depth, rule, sx, sy);
    else if (later) f = tutorialLaterFloor(run, depth, rule, sx, sy, later);
    else f = genFloor(floorSpec(run, depth, rule, sx, sy));
    d.pendingBonus = null;
    f.bonus = bonus || null;
    if (bonus === 'value') f.valueMul = CONFIG.forkBonus.valueMul;
    if (twinDay(run)) f.twin = true;
    if (f.chunk && mut(run, 'nap')) { f.awake = true; log(run, TEXT.chunk.napArrive, 'bad'); }   // 들뜬 지반: 덩이 층은 도착하자마자 흔들린다
    d.floorIdx++;
    d.floor = f; d.px = sx; d.py = sy;
    d.floorsVisited.push({ depth: depth, rule: rule, value: 0 });
    d.stats.floorT = 0;
    placeBox(run, f, depth);
    placeFaded(run, f);
    var newDeep = depth > run.stats.deepest;   // 그 판에서 가장 깊은 층에 처음 왔어요(옛 갱도 지도첩)
    if (depth > run.stats.deepest) run.stats.deepest = depth;
    if (depth > d.stats.depth) d.stats.depth = depth;
    emit(run, 'on_floor_enter', { depth: depth, rule: rule, newDeep: newDeep });
    orderEvent(run, 'depth', { depth: depth });
    // 일반 벽 낙서(둘째 판부터)는 뺐어요(R153). 규칙과 무관한 쪽지가 판을 끊었어요. 첫 판 안내 낙서만 남아요
    // 시작 칸은 열린 채 시작하고 와르르(R17)
    beginAct(run, sx, sy);
    var c = cellAt(f, sx, sy);
    openRaw(run, c, 0);
    run.act.gravel += cellRes(c);
    if (numAt(f, c) === 0) chainFrom(run, c);
    var lampR = keepSum(run, 'lamp');   // 큰 등잔: 도착 자리 주변 안전한 칸까지 열려요
    if (lampR) for (var ly = sy - lampR; ly <= sy + lampR; ly++) for (var lx = sx - lampR; lx <= sx + lampR; lx++) {
      var lc = cellAt(f, lx, ly); if (!lc || !covered(lc) || liveHaz(lc) || lc.stair) continue;
      openRaw(run, lc, cheb(lx, ly, sx, sy)); run.act.chainCount++; run.act.gravel += cellRes(lc);
      if (numAt(f, lc) === 0) chainFrom(run, lc);
    }
    endAct(run, { floorStart: true });
    // 튜토리얼 X/O 표시는 열린 뒤에도 유지
    if (f.chunk) log(run, feat('chunkShown') ? TEXT.chunkShownFloor : TEXT.chunk.floor);
    // 갈림길 덤(R42)
    if (bonus === 'candle') { addCandle(run, CONFIG.forkBonus.candle); log(run, '덤: 촛불 +' + CONFIG.forkBonus.candle + '.', 'good'); }
    if (bonus === 'streak') { streakUp(run, CONFIG.forkBonus.streak); log(run, '덤: 콤보가 ' + CONFIG.forkBonus.streak + '개 단계 오른 채로 시작합니다.', 'good'); }
    if (bonus === 'value') log(run, '덤: 이 층 보물 값 ×' + CONFIG.forkBonus.valueMul + '.', 'good');
    // 계단 바람(R39): 첫 판 지하 1층 도착 때 한 번 알린다
    // R56·R60 계단 빛 번짐: 중심은 계단에서 가로·세로 0~1칸 어긋난 칸(층 시드로 고정). 반경 2칸 안에 계단이 늘 들어온다
    if (f.stair && !f.stair.blocked && !CONFIG.stairShown) {
      var lr = rngFrom(hashSeed(run.seed, run.day, depth, 0x4c4954));
      f.light = { x: Math.max(0, Math.min(W - 1, f.stair.x + Math.floor(lr() * 3) - 1)), y: Math.max(0, Math.min(H - 1, f.stair.y + Math.floor(lr() * 3) - 1)) };
    }
    if (CONFIG.stairShown) { if (f.stair && !f.stair.blocked && run.taught && !run.taught.stairShown) { run.taught.stairShown = true; log(run, TEXT.stairShown); } }   // 한 계약에 한 번
    else if (run.tutorial && depth === 1 && run.day === 1) log(run, TEXT.light.first);
    if (!CONFIG.stairShown && mut(run, 'sleepy') && depth === (gang(run, 'toss') ? 2 : 1)) log(run, TEXT.light.none);
  }
  // 벽 낙서 자리: 시작 와르르로 열리는 0칸이 가로로 3칸 이상 이어진 곳 중 시작에 가까운 곳(이미 쓴 줄은 피함)
  function graffitiSpot(f, near, minW, g) {
    if (!g) { g = cloneFloor(f); simOpen(g, cellAt(g, f.sx, f.sy)); }
    var best = null, bd = 1e9;
    for (var y = 0; y < H; y++) {
      if (f.graffiti.some(function (q) { return Math.abs(q.y - y) <= 1; })) continue;
      var x = 0;
      while (x < W) {
        var run0 = x;
        while (x < W) { var c = cellAt(g, x, y); if (c.cover === 'open' && !c.haz && !c.stair && numAt(g, c) === 0 && !(x === f.sx && y === f.sy)) x++; else break; }
        var w = x - run0;
        if (w >= (minW || 4)) { var dd = cheb(run0 + 1, y, near.x, near.y) - Math.min(w, 7) * 0.5; if (dd < bd) { bd = dd; best = { x: run0, y: y, w: Math.min(w, 7) }; } }
        x++;
      }
    }
    return best;
  }
  function placeGraffiti(f, text, near, extra, g) {
    if (!text) return;   // 다른 곳에서 이미 가르치는 낙서는 비워 뒀어요
    var sp = graffitiSpot(f, near || { x: f.sx, y: f.sy }, 3, g);
    if (sp) f.graffiti.push(Object.assign({ x: sp.x, y: sp.y, w: sp.w, text: text }, extra || {}));
  }
  function tutorialFloor(run, depth, rule, sx, sy) {
    var T = TUTORIAL.floors[depth], map = T.maps ? (T.maps[rule] || T.maps[T.rule]) : T.map, f;
    if (map && (!T.start || (T.start[0] === sx && T.start[1] === sy))) f = floorFromMap(map, depth, rule, sx, sy, hashSeed(TUTORIAL.seed, depth));
    else f = genFloor({ depth: depth, rule: rule, sx: sx, sy: sy, seed: hashSeed(TUTORIAL.seed, depth, 5) });   // 정해진 자리에서 시작하지 않았을 때만
    f.rule = rule;
    f.tutorial = true;
    if (T.graffiti) f.graffiti = T.graffiti.filter(function (g) { return !(g.stairHint && CONFIG.stairShown); }).map(function (g) { return Object.assign({}, g); });
    if (T.glow) f.glow = (T.glow.slice ? T.glow : (T.glow[rule] || [])).slice();
    if (T.coach) f.coach = JSON.parse(JSON.stringify(T.coach));
    if (depth === 2) {   // 낙서 5(짝 광맥 판, 입구), 6(두 판 모두, 계단 가는 길, 첫 보물을 캐면 보인다)
      if (T.graffitiRule[rule]) placeGraffiti(f, T.graffitiRule[rule]);
      placeGraffiti(f, T.graffiti2, { x: f.stair.x, y: f.stair.y }, { after: 'treasure' }, propagated(f));
    }
    if (depth === 3) tutorialB3Setup(run, f);
    return f;
  }
  // 숫자·규칙 풀이로 갈 수 있는 데까지 연 상태(발파·찍기 없이). 첫 판 층 고르기와 낙서 자리 찾기에 쓴다
  function propagated(f0, opt) {
    var g = cloneFloor(f0); simOpen(g, cellAt(g, g.sx, g.sy));
    for (var it = 0; it < 200; it++) {
      var D = deduce(g), prog = false;
      D.safe.forEach(function (i) { var c = g.cells[i]; if (c.cover !== 'open') { simOpen(g, c); prog = true; } });
      if (!prog && !(opt && opt.noDig)) D.tre.forEach(function (i) { var c = g.cells[i]; if (c.cover !== 'open' && c.haz === 'treasure') { c.cover = 'open'; c.removed = true; simChainAround(g, c); prog = true; } });
      if (!prog && D.stairCand.length === 1) { simOpen(g, g.cells[D.stairCand[0]]); prog = true; }
      if (!prog) break;
    }
    return g;
  }
  // 첫 판 Day 2·3의 정해진 층(01 16.2). 고정 시드를 차례로 훑어 가르칠 요소가 나오는 첫 배치를 쓴다
  var TUT_TEST = {
    // Day 2 지하 1층(테두리): 숫자로 확실해지는 안쪽 위험 칸 셋 이상(전부 지뢰), 그중 둘 이상이 붙어 있어 X를 긋고 터뜨릴 자리
    '2-1': function (f) {
      // 안쪽의 확실한 지뢰 하나에 지뢰 둘을 덧붙여 '지뢰가 몰린 구역'을 만든다(테두리 규칙은 보물만 묶으므로 그대로 성립)
      var g0 = propagated(f), D0 = deduce(g0);
      var seeds = D0.mine.map(function (i) { return f.cells[i]; }).filter(function (c) { return !isBorder(c.x, c.y) && cheb(c.x, c.y, f.sx, f.sy) >= 3 && cheb(c.x, c.y, f.sx, f.sy) <= 5; });
      for (var a = 0; a < seeds.length; a++) {
        var m = seeds[a];
        var add = orthN(f, m.x, m.y).filter(function (n) { return !n.haz && !n.stair && !isBorder(n.x, n.y) && cheb(n.x, n.y, f.sx, f.sy) >= 2; });
        if (add.length < 2) continue;
        var h = cloneFloor(f); add.slice(0, 2).forEach(function (n) { var hc = cellAt(h, n.x, n.y); hc.haz = 'mine'; hc.res = 0; });
        if (!checkFloor(h) || !isSolvable(h)) continue;
        var g = propagated(h), D = deduce(g);
        var cl = [m].concat(add.slice(0, 2)).map(function (c) { return cellAt(g, c.x, c.y); });
        if (!cl.every(function (c) { return D.mine.indexOf(idx(c)) >= 0; })) continue;
        var blastOpens = {}; cl.forEach(function (c) { neighbors(g, c.x, c.y).forEach(function (n) { if (n.cover !== 'open' && !n.haz) blastOpens[idx(n)] = 1; }); });
        if (Object.keys(blastOpens).length < 2) continue;
        h.ok = true; h.solvable = true; h.cluster = cl.map(function (c) { return [c.x, c.y]; });
        return { floor: h, near: m, g: propagated(h) };
      }
      return null;
    },
    // Day 2 지하 2층(짝 / 외톨이): 숫자와 표지판으로는 못 가르는 위험 칸 둘이 붙어 있는 자리가 계단 가는 길에
    '2-2': function (f) {
      var g = propagated(f), D = deduce(g), s = f.stair;
      var unk = D.haz.filter(function (i) { return D.tre.indexOf(i) < 0 && D.mine.indexOf(i) < 0; }).map(function (i) { return g.cells[i]; })
        .filter(function (c) { return neighbors(g, c.x, c.y).some(function (n) { return n.cover === 'open'; }); });
      var pair = null;
      unk.forEach(function (a) { unk.forEach(function (b) { if (!pair && a !== b && cheb(a.x, a.y, b.x, b.y) === 1 && Math.max(cheb(a.x, a.y, s.x, s.y), cheb(b.x, b.y, s.x, s.y)) <= 5) pair = [a, b]; }); });
      if (!pair) return null;
      return { near: pair[0], g: g, watch: pair.map(function (c) { return [c.x, c.y]; }) };
    },
    // Day 3 지하 3층(큰 덩이): 시작 와르르 가장자리에서 두 칸 안, 덩이를 둘러싼 칸에 지뢰 1개
    '3-3': function (f) {
      if (!f.chunk || !f.solvable) return null;
      var g = cloneFloor(f); simOpen(g, cellAt(g, g.sx, g.sy));
      var C = f.chunk, near = 9, ring = 0;
      for (var y = C.y - 1; y <= C.y + C.h; y++) for (var x = C.x - 1; x <= C.x + C.w; x++) {
        var c = cellAt(g, x, y); if (!c) continue;
        var inC = x >= C.x && x < C.x + C.w && y >= C.y && y < C.y + C.h;
        if (!inC && c.haz === 'mine') ring++;
      }
      g.cells.forEach(function (c) { if (c.cover === 'open') for (var yy = C.y; yy < C.y + C.h; yy++) for (var xx = C.x; xx < C.x + C.w; xx++) near = Math.min(near, cheb(c.x, c.y, xx, yy)); });
      if (near > 2 || ring !== 1) return null;
      return { near: { x: f.sx, y: f.sy } };
    }
  };
  function tutorialLaterFloor(run, depth, rule, sx, sy, L) {
    var key = run.day + '-' + depth, test = TUT_TEST[key], spec = floorSpec(run, depth, rule, sx, sy), f = null, info = null;
    var k0 = L.k != null && typeof L.k === 'object' ? L.k[rule] : L.k, order = [];
    if (k0 != null) order.push(k0);
    for (var k = 0; k < 160; k++) if (k !== k0) order.push(k);
    for (var j = 0; j < order.length && !info; j++) {
      spec.seed = hashSeed(TUTORIAL.seed, run.day, depth, RULE_IDS.indexOf(rule) + 1, sx * 16 + sy, order[j]);
      f = genFloor(spec);
      info = test ? test(f) : {};
      if (info && info.floor) f = info.floor;
      if (info) f.tutorialK = order[j];
    }
    f.tutorial = true;
    var lt = feat('embers') ? L.text : '';   // R150: v2.2에서는 첫 판 뒤쪽 낙서(쓰러짐, 두드려 보기, 큰 덩이 지반 흔들림)을 쓰지 않아요. 튜토리얼과 겹치거나 v2.2에 없는 장치라서
    if (lt && info) placeGraffiti(f, lt, info.near, info.watch ? { watch: info.watch } : null, info.g);
    if (lt && !f.graffiti.length) placeGraffiti(f, lt);
    return f;
  }
  function floorFromMap(map, depth, rule, sx, sy, seed) {
    var f = blankFloor(depth, rule, sx, sy), rng = rngFrom(seed);
    var row = densityRow(depth);
    for (var y = 0; y < H; y++) for (var x = 0; x < W; x++) {
      var ch = map[y][x], c = cellAt(f, x, y);
      if (ch === 'm' || ch === 'X') { c.haz = 'mine'; if (ch === 'X') c.mark = 1; }
      else if (ch === 'g' || ch === 'O') { c.haz = 'treasure'; c.tier = 1; if (ch === 'O') c.mark = 2; }
      else if (ch === 'G') { c.haz = 'treasure'; c.tier = 2; }
      else if (ch === 's') { c.stair = true; f.stair = { x: x, y: y, found: false }; }
    }
    f.cells.forEach(function (c) { if (!c.haz && !c.stair && rng() < row.res) c.res = row.rv; });
    f.ok = true; f.solvable = isSolvable(f);
    return f;
  }
  // 지하 3층(첫 판): 미리 그어 둔 X 둘(지뢰)과 O 하나(금 알갱이). 낙서 7·8은 그 상황을 아직 못 겪었을 때만(R38). 계단 자리는 막힌 벽
  function tutorialB3Setup(run, f) {
    var xs = f.cells.filter(function (c) { return c.mark === 1; }), o = f.cells.filter(function (c) { return c.mark === 2; })[0];
    xs.forEach(function (c) { c.givenX = true; });
    if (xs.length && !(run.taught && run.taught.x)) placeGraffiti(f, TUTORIAL.b3Graffiti.x, xs[0], { icon: 'ignite', taught: 'x' });
    if (o && feat('embers') && !(run.taught && run.taught.ember)) placeGraffiti(f, TUTORIAL.b3Graffiti.o, o, { taught: 'ember' });
    if (feat('embers')) {   // 01 16.2: Day 1은 지하 3층이 끝(불씨를 겪게 하려고). 불씨가 없는 v2.2는 막지 않아요(R150)
      f.stair.blocked = true;
      f.graffiti.push({ x: f.stair.x, y: f.stair.y, w: 1, text: TUTORIAL.b3Graffiti.stair, stairWall: true });
    }
  }
  function beginAct(run, x, y) { run.act = { ox: x, oy: y, opened: [], chainCount: 0, gravel: 0, stop: 0, chainEvents: [] }; }
  function openRaw(run, c, ring) {
    if (c.sealed) return;   // 목수의 기둥 칸은 열리지 않아요
    var was = c.cover;
    if (was !== 'open' && c.mark === 1) judgeX(run, c);
    c.cover = 'open'; if (!c.chunk) c.mark = 0;
    run.act.opened.push({ x: c.x, y: c.y, ring: ring, was: was });
    if (c.stair && run.d.floor.stair && !run.d.floor.stair.found) foundStair(run, c);
  }
  function foundStair(run, c) {
    var f = run.d.floor; f.stair.found = true;
    if (f.stair.blocked) { log(run, '계단 자리가 막혀 있습니다. 벽에 "' + TUTORIAL.b3Graffiti.stair + '"'); fx(run, { t: 'stair', x: c.x, y: c.y }); return; }
    f.forkOptions = forkOptions(run, f.depth + 1);
    log(run, '계단을 찾았습니다. 계단에 올라서서 한 번 더 누르면 내려갑니다.', 'good');
    fx(run, { t: 'stair', x: c.x, y: c.y });
  }
  function chainFrom(run, src, radius2) {
    var f = run.d.floor, act = run.act, q = [src], seen = {};
    seen[idx(src)] = 1;
    while (q.length) {
      var c = q.shift();
      if (numAt(f, c) !== 0) continue;
      var nb = neighbors(f, c.x, c.y);
      for (var i = 0; i < nb.length; i++) {
        var n = nb[i];
        if (!covered(n) || liveHaz(n) || n.stair) continue;   // 와르르는 계단 칸을 열지 않는다
        openRaw(run, n, cheb(n.x, n.y, act.ox, act.oy));
        act.chainCount++;
        act.gravel += cellRes(n);
        if (!seen[idx(n)]) { seen[idx(n)] = 1; q.push(n); }
      }
    }
    if (radius2) {   // 울림 쐐기: 주변 2칸 안전 칸
      for (var y = src.y - 2; y <= src.y + 2; y++) for (var x = src.x - 2; x <= src.x + 2; x++) {
        var w = cellAt(f, x, y); if (!w || !covered(w) || liveHaz(w) || w.stair) continue;
        openRaw(run, w, cheb(w.x, w.y, act.ox, act.oy)); act.chainCount++; act.gravel += cellRes(w);
        if (numAt(f, w) === 0) chainFrom(run, w);
      }
    }
  }
  function hazardRemoved(run, c) {
    var f = run.d.floor, wedge = owns(run, 'wedge'), any = false;
    neighbors(f, c.x, c.y).forEach(function (n) {
      if (covered(n)) return;
      fx(run, { t: 'numChange', x: n.x, y: n.y });
      if (numAt(f, n) === 0) { var before = run.act.chainCount; chainFrom(run, n, wedge); if (wedge && run.act.chainCount > before) any = true; }
    });
    if (any) fx(run, { t: 'proc', id: 'wedge', icon: 'wedge', label: '주변 2칸' });
  }

  // 보물 획득(값 = 기본 × 콤보 배율 × (1 + 보너스)). 콤보는 캔 뒤에 오른다
  var lastGain = null;
  function gainTreasure(run, x, y, base, o) {
    o = o || {};
    var d = run.d;
    var ev = emit(run, 'on_treasure', { x: x, y: y, chunk: !!o.chunk, tool: !!o.tool, dig: !!o.dig, mul: 1, streakStep: 0, base: base, flat: 0, vault: 0, bonus: (gang(run, 'rough') && !o.chunk ? 0.2 : 0) + (!o.chunk && !o.tool ? keepSum(run, 'treasureBonus') : 0) + (o.bonus || 0), scorch: !!o.scorch, tier: o.powder ? 0 : o.tier || 1 });   // 공기가 탁한 날: 큰 덩이는 빼고. o.bonus: 세공사 살살 캐기. 화약은 보물 등급이 없어요
    var mult = streakMult(run);
    var fv = (!o.chunk && run.d.floor && run.d.floor.valueMul) || 1;   // 갈림길 덤 '이 층 보물 값 ×1.3'(큰 덩이는 빼고)
    var full = ev.base * stage(run).valueMul * fv * (o.chunk ? 1 : (charOf(run).valueMul || 1));   // 측량사는 보물 값 ×0.9(큰 덩이는 빼고)                       // 시세(도장 수)는 주머니에 들어가는 값 전부에 붙는다
    var b = full * (o.scorch ? CONFIG.scorchMul : 1);
    var total = Math.floor(b * (1 + ev.bonus) * mult * (ev.mul || 1) + 1e-6) + (ev.flat || 0);   // ev.mul: 값 두 배 도구(일곱 번째 곡괭이, 큰 와르르)
            // 01 5.3: 기본값 → 시세 → 더하기 → 그을림 → 콤보 → 소수점 버림. ev.flat(금 이빨)은 끝에 그대로
    if (ev.vault > 0) { total = Math.floor(total * ev.vault + 1e-6); vaultAdd(run, total, TEXT.vaultTools.cart); }   // 광차: 주머니 대신 금고로 바로(값은 ev.vault만큼)
    else {
      d.pocket += total;
      if (o.chunk) d.pocketLines.chunk += total; else if (o.tool) d.pocketLines.refine += total; else { d.pocketLines.treasure += total; d.pocketLines.treasureN++; }
      curFloorRec(run).value += total;
    }
    lastGain = { b: Math.round(b), bonus: ev.bonus, mul: ev.mul || 1, flat: ev.flat || 0 };   // 기록 줄이 판 위 계산식과 같은 식을 쓰게
    fx(run, { t: 'gain', x: x, y: y, base: Math.round(b), full: Math.round(full), mult: mult, bonus: ev.bonus, total: total, vault: ev.vault > 0, tier: o.tier || 1, scorch: !!o.scorch, chunk: !!o.chunk, w: o.w, h: o.h, label: o.label || '' });
    d.stats.treasures++; run.stats.treasures++;
    if (o.tier === 3 && !o.chunk && !o.tool) run.stats.goblets = (run.stats.goblets || 0) + 1;   // 금잔(세공사 열기)
    if (!d.stats.firstTreasureHit) d.stats.firstTreasureHit = d.stats.hits || 1;
    if (!o.scorch && !o.noStreak) streakUp(run, 1 + (o.extraStep || 0) + ev.streakStep);   // 그을린 보물은 콤보를 올리지 않는다(01 6장)
    return total;
  }
  function curFloorRec(run) { return run.d.floorsVisited[run.d.floorsVisited.length - 1]; }

  function resolveBreak(run, c, how) {
    // how: { direct, mark, ember }
    var d = run.d, f = d.floor;
    var content = c.haz || (c.stair ? 'stair' : 'empty');
    var mev = emit(run, 'on_mark_hit', { mark: how.mark, content: content, streakStep: 0, extraDamage: 0, faded: c.faded || 0 });   // faded: 바랜 자국(1 X, 2 O)
    if (how.direct && content === 'mine') mev.extraDamage += (charOf(run).digMineExtra || 0) + (how.extraDamage || 0);   // 폭파공: 곡괭이로 지뢰를 치면 피해 +1. 광맥꾼 이어 캐기도 +1
    openRaw(run, c, how.ring || 0);
    if (c.haz) {
      c.removed = true;
      if (c.haz === 'mine') {
        c.scorch = true;
        if (how.mark === 2) orderFail(run, 'chalkO');   // O 칸에서 지뢰가 나오면 실패
        explodeMine(run, c, mev.extraDamage, how.ember, how.judge);
      } else if (c.haz === 'treasure') {
        var bigN = neighbors(f, c.x, c.y).some(function (n) { return n.cover === 'open' && !n.removed && !n.haz && (numAt(f, n) + 1) >= 4; });
        if (bigN) { d.stats.bigNumT++; orderEvent(run, 'bigNum'); }
        if (how.mark === 2) { d.stats.oT++; orderEvent(run, 'chalkO'); f.oHit = (f.oHit || 0) + 1; run.stats.oFloorMax = Math.max(run.stats.oFloorMax || 0, f.oHit); }   // 한 층에서 맞힌 O(광맥꾼 열기)
        if (how.ember) { d.stats.emberT++; orderEvent(run, 'emberT'); }
        if (c.tier === 2 && !c.box) { d.stats.gems++; orderEvent(run, 'gem'); }
        d.stats.floorT++; d.stats.dugT++; orderEvent(run, 'floorT');
        if (!d.stats.probes) { d.stats.noProbeT++; orderEvent(run, 'noProbeT'); }
        f.treasuresDug++;
        var m0 = streakMult(run);
        var fz = c.fizzle && CONFIG.fizzle !== 'keep';
        if (c.box) { gainBox(run, c, { extraStep: mev.streakStep, scorch: fz, noStreak: !!how.crew }); hazardRemoved(run, c); if (numAt(f, c) === 0) chainFrom(run, c); emit(run, 'on_break', { x: c.x, y: c.y, content: content, direct: !!how.direct }); return; }
        var got = gainTreasure(run, c.x, c.y, CONFIG.treasureValue[c.tier], { tier: c.tier, extraStep: mev.streakStep, scorch: fz, noStreak: !!how.crew, bonus: how.bonus || 0, dig: true });   // dig: 곡괭이로 캔 보물(발파에 휩쓸린 것과 가려요)
        var tb = Math.round(CONFIG.treasureValue[c.tier] * stage(run).valueMul * (fz ? CONFIG.scorchMul : 1));
        var G = lastGain || { b: tb, bonus: 0, mul: 1, flat: 0 };   // 판 위에 뜨는 식과 같게: 도구가 더한 값은 앞 숫자에, 퍼센트는 퍼센트로
        log(run, TREASURE_NAMES[c.tier] + ' ' + fmt(G.b) + (fz ? '(그을림)' : '') + (m0 > 1 ? ' ×' + m0 : '') + (G.bonus ? ' +' + Math.round(G.bonus * 100) + '%' : '') + (G.mul > 1 ? ' ×' + G.mul : '') + (G.flat ? ' +' + fmt(G.flat) : '') + (got !== G.b ? ' = ' + fmt(got) : '') + '. 다음 보물 ×' + streakMult(run) + '.', 'good');
        run.act.stop = Math.max(run.act.stop, CONFIG.fx.treasureStop);
      } else if (c.haz === 'chunk') {
        digChunk(run, c);
      }
      hazardRemoved(run, c);
    } else {
      run.act.gravel += cellRes(c);
    }
    if (numAt(f, c) === 0 && !(how.crew && content === 'mine')) chainFrom(run, c);   // 일꾼이 치운 지뢰 자리는 주변을 열지 않아요
    emit(run, 'on_break', { x: c.x, y: c.y, content: content, direct: !!how.direct });
  }
  function explodeMine(run, c, extraDamage, ember, judge) {
    var d = run.d, f = d.floor;
    var ev = emit(run, 'on_mine', { x: c.x, y: c.y, damage: CONFIG.mineDmg + (extraDamage || 0) });
    d.stats.mines++; run.stats.mines++; f.mineHits = (f.mineHits || 0) + 1;
    if (run.order && run.order.id === 'noMine') run.order.failed = true;
    fx(run, { t: 'mine', x: c.x, y: c.y, dmg: ev.damage });
    // 숫자 강조: 이 지뢰를 세던 숫자들
    fx(run, { t: 'blame', cells: neighbors(f, c.x, c.y).filter(function (n) { return n.cover === 'open'; }).map(function (n) { return { x: n.x, y: n.y }; }) });
    if (ember) { d.hp = 0; log(run, TEXT.ember.mine, 'bad'); emit(run, 'on_hurt', { damage: 1, x: c.x, y: c.y }); }
    else {
      d.hp = Math.max(0, d.hp - ev.damage);
      if (ev.damage > 0) emit(run, 'on_hurt', { damage: ev.damage, x: c.x, y: c.y });   // 다친 때(금 이빨)
      // 지뢰 판정 한 줄: 덩이 층은 '지뢰 또는 덩이'라 가르지 않아요
      var jk = judge && !(f.chunk && !f.chunk.done && !feat('chunkShown')) ? (judge === 'knownM' ? 'known' : judge === 'bet' ? 'bet' : 'unknown') : null;
      log(run, '펑. 체력 -' + ev.damage + '. ' + (jk ? TEXT.mineJudge[jk] + '.' : '주변 숫자가 이 지뢰를 세고 있었습니다.'), 'bad');
      if (jk) fx(run, { t: 'judge', x: c.x, y: c.y, kind: jk, text: TEXT.mineJudge[jk] });
    }
    if (ev.keepStreak && d.streak > 0) log(run, '콤보가 끊기지 않았습니다(' + d.streak + '단계)', 'good');   // 장인 앞치마·부적 실
    else streakBreak(run, c.x, c.y);
    run.act.stop = Math.max(run.act.stop, CONFIG.fx.mineStop);
    if (mut(run, 'quake')) {   // 여진: 붙어 있는 지뢰도 터진다. 피해는 한 번
      var q = [c], seen = {}; seen[idx(c)] = 1; var extra = [];
      while (q.length) {
        var m = q.shift();
        neighbors(f, m.x, m.y).forEach(function (n) { if (!seen[idx(n)] && n.haz === 'mine' && !n.removed) { seen[idx(n)] = 1; extra.push(n); q.push(n); } });
      }
      extra.forEach(function (n, k) { openRaw(run, n, k + 1); n.removed = true; n.scorch = true; fx(run, { t: 'boom', x: n.x, y: n.y, delay: 120 * (k + 1) }); });
      extra.forEach(function (n) { hazardRemoved(run, n); });
      if (extra.length) log(run, '여진. 붙어 있던 지뢰 ' + extra.length + '개도 터졌습니다.', 'bad');
    }
  }
  function digChunk(run, c) {
    var d = run.d, f = d.floor, C = f.chunk;
    C.dug++;
    if (!f.awake && feat('awake')) { f.awake = true; log(run, TEXT.chunk.awake, 'bad'); fx(run, { t: 'awake' }); }
    fx(run, { t: 'chunkPiece', x: c.x, y: c.y, dug: C.dug, total: C.total });
    if (C.dug === C.total - 1) log(run, TEXT.chunk.last);
    if (C.dug >= C.total) {
      C.done = true; d.chunkDone = true; run.stats.chunks = (run.stats.chunks || 0) + 1;
      gainTreasure(run, C.x + (C.w - 1) / 2, C.y + (C.h - 1) / 2, C.value, { chunk: true, tier: 3, w: C.w, h: C.h, label: '큰 덩이' });
      log(run, TEXT.chunk.done, 'good');
    }
  }

  function endAct(run, opt) {
    opt = opt || {};
    var act = run.act, d = run.d, gvLog = 0;
    if (act.chainCount > 0) {
      var ev = emit(run, 'on_chain_open', { count: act.chainCount, floorStart: !!opt.floorStart });
      if (act.chainCount > run.stats.chainMax) run.stats.chainMax = act.chainCount;
      if (act.chainCount > d.stats.chainMax) d.stats.chainMax = act.chainCount;
      if (act.chainCount > 20 && !opt.floorStart) orderEvent(run, 'chain20');
      if (!opt.floorStart && act.chainCount >= 6) log(run, '와르르. ' + act.chainCount + '칸이 열렸습니다.');
    }
    if (act.opened.length) {   // 이번 행동으로 열린 칸에 보이는 숫자(큰 숫자 부적, 장인 앞치마)
      var nums = []; act.opened.forEach(function (o) { var oc = cellAt(d.floor, o.x, o.y); if (oc && oc.cover === 'open' && !liveHaz(oc) && !oc.stair) nums.push(numAt(d.floor, oc)); });
      emit(run, 'on_opened', { nums: nums, count: act.opened.length, floorStart: !!opt.floorStart });
    }
    if (feat('gravel') === 'chain' && !opt.floorStart && act.chainCount >= Math.min(CONFIG.chainGravel.min, keepWith(run, 'gravelMin') ? keepWith(run, 'gravelMin').gravelMin : 99)) act.gravel += act.chainCount * CONFIG.chainGravel.per;   // 큰 와르르만 자갈
    if (act.gravel > 0) {
      var gv = Math.round(act.gravel * (gang(run, 'gravel') ? 2 : 1) * (owns(run, 'gravelbox') ? 2 : 1) * stage(run).valueMul);   // 자갈 상자: 자갈 값 두 배
      d.pocket += gv; d.pocketLines.gravel += gv; curFloorRec(run).value += gv; curFloorRec(run).gravel = (curFloorRec(run).gravel || 0) + gv; gvLog = gv;
      fx(run, { t: 'gravel', x: act.ox, y: act.oy, total: gv, floorStart: !!opt.floorStart });
    }
    if (act.opened.length) fx(run, { t: 'open', ox: act.ox, oy: act.oy, cells: act.opened, stop: act.stop, floorStart: !!opt.floorStart, count: act.chainCount });
    if (opt.floorStart && act.opened.length) log(run, '입구 주변이 무너져 ' + act.opened.length + '칸이 열렸습니다.' + (gvLog ? ' 자갈 +' + gvLog : ''));
    run.act = null;
    if (feat('lowLight') && !d.lowWarned && d.candle <= CONFIG.lowLight && d.candle > 0) { d.lowWarned = true; log(run, TEXT.lowLight); }
    if (d.hp <= 0) return endDay(run, 'collapse');
    if (act.queued && act.queued.length) {   // 도구가 예약한 발파(화약 장갑): 이 행동이 끝난 뒤 촛불 없이 차례로 터뜨려요
      act.queued.forEach(function (q) { var qc = run.d === d && run.phase === 'mine' ? cellAt(d.floor, q.x, q.y) : null; if (qc && covered(qc) && qc.mark === 1 && !(q.ev && q.ev.damage <= 0)) ignite(run, q.x, q.y, true, true); });
      if (run.d !== d || run.phase !== 'mine') return;
    }
    if (!feat('embers') && d.candle <= 0 && run.phase === 'mine') {   // v22: 촛불이 다 타면 그 자리에서 하루 끝(불씨 없음)
      var co0 = emit(run, 'on_candle_out', { relight: 0 });
      if (co0.relight > 0) { d.candle = co0.relight; return; }
      log(run, TEXT.candleOut, 'bad'); return endDay(run, 'candle');
    }
    if (d.embersOn && d.embers <= 0) { log(run, TEXT.ember.out); return endDay(run, 'candle'); }
    if (d.candle <= 0 && !d.embersOn && run.phase === 'mine') {
      var co = emit(run, 'on_candle_out', { relight: 0 });
      if (co.relight > 0) { d.candle = co.relight; return; }
      // 불씨는 하루에 다섯 개가 전부다. 불이 다시 붙었다가 또 꺼지면 남은 불씨를 이어 쓰고, 없으면 그 자리에서 하루가 끝난다(01 4.4)
      if (!d.embersGiven) { d.embersGiven = true; d.embers = emberTotal(run); }
      else if (d.embers <= 0) { log(run, TEXT.ember.out); return endDay(run, 'candle'); }
      d.embersOn = true;
      log(run, TEXT.ember.start.replace('{n}', d.embers === 5 ? '다섯' : d.embers === 7 ? '일곱' : d.embers), 'bad');
      fx(run, { t: 'embers', resume: d.embers < emberTotal(run) });
    }
  }

  // ---------- 행동 ----------
  function sgn(v) { return v > 0 ? 1 : v < 0 ? -1 : 0; }
  function canAct(run) { var d = run.d; return run.phase === 'mine' && !run.boxOffer && d.hp > 0 && (d.candle > 0 || (d.embersOn && d.embers > 0)); }
  function move(run, dx, dy) {
    if (!canAct(run)) return { ok: false };
    var d = run.d; d.face = { dx: dx, dy: dy };
    var c = cellAt(d.floor, d.px + dx, d.py + dy);
    if (c && walkable(d.floor, c)) { d.px += dx; d.py += dy; return { ok: true, moved: true }; }
    return { ok: true, moved: false };
  }
  function walkable(f, c) { return (c.cover === 'open' || c.sealed) && !(c.stair && f.stair && f.stair.blocked); }   // 목수의 기둥 칸도 지나가요   // 첫날 지하 3층의 막힌 계단 자리는 벽
  // 칸 하나를 화면에 보이는 정보(숫자, 표지판, 분필 아닌 확인 표시)로 가르기: safe 안전 / knownT 보물 확실 / knownM 지뢰 확실 / bet 보물 아니면 지뢰 / unknown 모름
  function classify(run, c) {
    var D = deduce(run.d.floor, { blur: mut(run, 'blur') }), i = idx(c);
    if (D.st[i] === 1) return 'safe';
    if (D.st[i] === 2) return !D.canM[i] ? 'knownT' : !D.canT[i] ? 'knownM' : 'bet';
    return 'unknown';
  }
  function crewWage(run) { return Math.round((charOf(run).crewWage || 0) * stage(run).valueMul); }   // 갱 반장 일당(시세가 붙어요)
  function tutorialHeal(run) { var d = run.d; if (!run.tutorial || !d) return; d.hp = d.hpMax; }   // 첫 판 첫 지뢰 강제 튜토리얼 뒤 체력을 되돌려요(R143)
  function hitCost(run) { return run.d.floor.awake ? CONFIG.awakeHitCost : CONFIG.hitCost; }
  function oCost(run) { var ch = charOf(run); return ch.oSkill === 'crew' && run.d && run.d.pocket >= crewWage(run) ? 0 : (run.d && run.d.floor ? hitCost(run) : CONFIG.hitCost) + (ch.oSkill === 'gentle' ? ch.oExtra || 0 : 0); }   // O 칸을 누를 때 드는 촛불(갱 반장 0, 세공사 +2)
  function hit(run, x, y) {
    if (!canAct(run)) return { ok: false };
    var d = run.d, f = d.floor, c = cellAt(f, x, y);
    if (!c || cheb(d.px, d.py, x, y) !== 1 || !covered(c)) return { ok: false };
    if (c.sealed) { log(run, TEXT.skill.sealed); fx(run, { t: 'locked', x: x, y: y }); return { ok: false, sealed: true }; }
    d.face = { dx: sgn(x - d.px), dy: sgn(y - d.py) };
    // R57: X를 그은 칸은 캐지지 않는다. X 칸을 누르면 화면이 발파(ignite)를 불러요(R92)
    if (c.mark === 1) { log(run, TEXT.ops.xCell); fx(run, { t: 'locked', x: x, y: y, text: TEXT.ops.xCell }); return { ok: false, locked: true, xcell: true }; }
    var ember = d.embersOn;
    if (c.mark === 2 && !c.faded && d.survey > 0 && !ember && d.candle >= CONFIG.probeCost + hitCost(run)) {   // 측량사 청진
      d.survey--; d.stats.probes++;
      spendCandle(run, CONFIG.probeCost);
      fx(run, { t: 'proc', id: 'survey', icon: 'tapper', label: '청진' });
      if (c.haz === 'mine') {
        beginAct(run, x, y);
        c.probe = 'mine'; c.mark = 1; c.givenX = true;
        fx(run, { t: 'probe', x: x, y: y, result: 'mine' });
        log(run, '청진: 통통. 지뢰입니다. X로 바꿔 두었습니다. 오늘 청진 ' + d.survey + '번 남았습니다.', 'good');
        endAct(run);
        return { ok: true, surveyed: 'mine' };
      }
      log(run, '청진: 둔탁합니다. 지뢰가 아니라 그대로 캡니다. 오늘 청진 ' + d.survey + '번 남았습니다.');
    }
    var ch = charOf(run), osk = c.mark === 2 && !ember ? ch.oSkill : null;   // 새 캐릭터의 O 칸 스킬(01 15.6)
    if (osk === 'vein') return veinDig(run, c);
    var wage = osk === 'crew' ? crewWage(run) : 0, paid = wage > 0 && d.pocket >= wage;   // 갱 반장: 촛불 대신 일당(R141)
    var hc = paid ? 0 : hitCost(run) + (osk === 'gentle' ? ch.oExtra || 0 : 0);   // 세공사 살살 캐기: 촛불 2 더(모자라면 남은 만큼만 들고 0에서 멈춰요, R141)
    var cls = (run.record || (c.haz === 'mine' && !ember)) ? classify(run, c) : null;   // 지뢰 판정 한 줄은 지뢰일 때만 계산해요
    if (run.record && cls) d.rec[cls]++;
    beginAct(run, x, y);
    if (ember) { d.embers--; fx(run, { t: 'ember', left: d.embers }); if (d.embers === 1) log(run, TEXT.ember.last); }
    else spendCandle(run, hc);
    if (paid) { d.pocket -= wage; d.pocketLines.fee = (d.pocketLines.fee || 0) + wage; curFloorRec(run).value -= wage; fx(run, { t: 'fee', x: x, y: y, total: wage }); }
    d.stats.hits++; d.stats.breaks++;
    if (c.haz) d.stats.hazDigs++; else d.stats.safeDigs++;
    var mark = c.mark;
    run.act.stop = CONFIG.fx.breakStop;
    fx(run, { t: 'break', x: x, y: y });
    emit(run, 'on_hit', { x: x, y: y });   // 곡괭이를 대기 직전(칸은 아직 덮여 있어요)
    resolveBreak(run, c, { direct: true, mark: mark, ember: ember, judge: cls, bonus: osk === 'gentle' && !c.chunk ? ch.oBonus || 0 : 0 });   // 큰 덩이 칸은 살살 캐도 값이 그대로예요
    endAct(run);
    return { ok: true, broke: true, judge: cls, content: c.haz || (c.stair ? 'stair' : 'empty') };
  }
  // 광맥꾼 이어 캐기: 누른 O 칸과 8칸으로 이어진 덮인 O 칸을 가까운 것부터 잇달아 캐요. 촛불은 첫 칸만. 지뢰에서 멈추고 그 지뢰는 피해 +1
  function veinDig(run, c) {
    var d = run.d, f = d.floor, extra = charOf(run).veinMineExtra || 0;
    var list = [c], seen = {}; seen[idx(c)] = 1;
    for (var i = 0; i < list.length; i++) neighbors(f, list[i].x, list[i].y).forEach(function (n) { if (!seen[idx(n)] && covered(n) && n.mark === 2) { seen[idx(n)] = 1; list.push(n); } });
    beginAct(run, c.x, c.y);
    spendCandle(run, hitCost(run));
    d.stats.hits++;
    run.act.stop = CONFIG.fx.breakStop;
    var n = 0, boom = false;
    for (var k = 0; k < list.length; k++) {
      var q = list[k]; if (!covered(q)) continue;   // 앞 칸의 와르르로 이미 열린 칸
      var cls = (run.record || q.haz === 'mine') ? classify(run, q) : null;
      if (run.record && cls) d.rec[cls]++;
      d.stats.breaks++; if (q.haz) d.stats.hazDigs++; else d.stats.safeDigs++;
      fx(run, { t: 'break', x: q.x, y: q.y });
      boom = q.haz === 'mine';
      resolveBreak(run, q, { direct: true, mark: 2, judge: cls, extraDamage: extra, ring: n });
      n++;
      if (boom || d.hp <= 0 || run.boxOffer) break;   // 지뢰에서 멈춰요. 옛 연장함을 캐면 고르는 창부터
    }
    if (n > 1) log(run, TEXT.skill.vein.replace('{n}', n), 'good');
    if (boom && k < list.length - 1) log(run, TEXT.skill.veinStop, 'bad');
    endAct(run);
    return { ok: true, broke: true, vein: n, content: boom ? 'mine' : (c.haz || (c.stair ? 'stair' : 'empty')) };
  }
  // 주변 한꺼번에 열기(재미 보고서 4.1): 서 있는 숫자 칸의 주변에 그은 X·O 수가 숫자와 같으면, 나머지 덮인 칸을 촛불 한 번에 연다. 표시가 틀렸으면 지뢰가 터진다
  function chordInfo(run, x, y) {
    var d = run.d, f = d.floor, c = cellAt(f, x, y);
    if (!feat('chord') || !c || c.cover !== 'open' || (c.haz && !c.removed)) return null;
    var n = numAt(f, c); if (!n) return null;
    var cov = neighbors(f, x, y).filter(covered), marked = cov.filter(function (q) { return q.mark === 1 || q.mark === 2; });
    var rest = cov.filter(function (q) { return !q.mark && !(q.stair && f.stair && f.stair.blocked); });
    return { n: n, marked: marked.length, rest: rest, ready: marked.length === n && rest.length > 0 };
  }
  function chord(run, x, y) {
    if (!canAct(run) || run.d.embersOn) return { ok: false };
    var d = run.d, f = d.floor;
    if (d.px !== x || d.py !== y) return { ok: false, notHere: true };
    var I = chordInfo(run, x, y); if (!I) return { ok: false };
    if (I.marked !== I.n) { log(run, TEXT.chord.need); return { ok: false, need: true }; }
    if (!I.rest.length) { log(run, TEXT.chord.none); return { ok: false, none: true }; }
    var cost = hitCost(run);
    if (d.candle < cost) return { ok: false, short: true };
    var cls = I.rest.map(function (q) { return (run.record || (q.haz === 'mine')) ? classify(run, q) : null; });
    if (run.record) cls.forEach(function (k) { if (k) d.rec[k]++; });
    beginAct(run, x, y);
    spendCandle(run, cost);
    d.stats.hits++; d.stats.chords = (d.stats.chords || 0) + 1; run.stats.chords++;
    if (run.record) d.rec.chords = (d.rec.chords || 0) + 1;
    run.act.stop = CONFIG.fx.breakStop;
    var boom = false;
    for (var k = 0; k < I.rest.length && !boom; k++) {
      var q = I.rest[k]; if (q.cover === 'open' || q.sealed) continue;
      d.stats.breaks++; if (q.haz) d.stats.hazDigs++; else d.stats.safeDigs++;
      fx(run, { t: 'break', x: q.x, y: q.y });
      if (q.haz === 'mine') boom = true;
      resolveBreak(run, q, { direct: true, mark: 0, judge: cls[k] });
    }
    emit(run, 'on_chord', { opened: run.act.opened.length, boom: boom });   // 주변 한꺼번에 열기로 열린 칸 수(와르르 포함)
    endAct(run);
    return { ok: true, opened: I.rest.length, boom: boom };
  }
  function mark(run, x, y, to) {
    if (run.phase !== 'mine') return { ok: false };
    var c = cellAt(run.d.floor, x, y);
    if (!c || !covered(c) || c.sealed) return { ok: false };
    if (c.faded) { fx(run, { t: 'chalkDust', x: x, y: y }); return { ok: false, faded: true }; }   // 바랜 자국은 그대로예요
    if (c.mark === 1 && c.givenX) { fx(run, { t: 'chalkDust', x: x, y: y }); return { ok: false, faded: true, given: true }; }   // 도구·스킬이 확실한 지뢰에 그어 준 X도 그대로예요(R154)
    c.mark = to != null ? to : (c.mark + 1) % 3;
    c.givenX = false;
    if (run.record && run.d) run.d.rec.marks++;
    fx(run, { t: 'chalk', x: x, y: y });
    return { ok: true, mark: c.mark };
  }
  function probe(run, x, y) {
    var d = run.d;
    if (!canAct(run) || d.embersOn) return { ok: false };
    var c = cellAt(d.floor, x, y);
    if (!c || cheb(d.px, d.py, x, y) !== 1 || !covered(c)) { log(run, TEXT.ops.noPath); return { ok: false }; }
    if (d.probes <= 0) { log(run, '오늘은 더 두드려 볼 수 없습니다.'); return { ok: false }; }
    if (c.probe) { log(run, '이미 두드려 본 칸입니다.'); return { ok: false }; }
    if (d.candle < CONFIG.probeCost) { log(run, '촛불이 모자랍니다. 두드려 보기는 촛불 2.'); return { ok: false, short: true }; }
    d.face = { dx: sgn(x - d.px), dy: sgn(y - d.py) };
    var preHaz = deduce(d.floor).st[idx(c)] === 2;
    if (preHaz && c.haz !== 'mine') c.probeSure = true;
    beginAct(run, x, y);
    d.probes--; d.stats.probes++; if (run.record) d.rec.probes++;
    spendCandle(run, CONFIG.probeCost);
    c.probe = c.haz === 'mine' ? 'mine' : 'safe';
    if (c.probe === 'mine') { c.mark = 1; c.givenX = true; }   // 01 3.7: 지뢰면 X가 저절로 그어지고 '확인됨' 테두리
    orderFail(run, 'noProbe');
    fx(run, { t: 'probe', x: x, y: y, result: c.probe });
    var sure = c.probe === 'safe' && preHaz;   // 숫자로 이미 '뭔가 있는 칸'이었으면 보물로 확정(검수 13번)
    log(run, c.probe === 'mine' ? '두드려 보기: 통통. 지뢰입니다. X를 그어 두었습니다.' : sure ? '두드려 보기: 둔탁합니다. 지뢰가 아닙니다. 숫자가 세고 있던 칸이라 보물입니다.' : '두드려 보기: 둔탁합니다. 지뢰는 아닙니다. 숫자가 세고 있었다면 보물입니다.');
    endAct(run);
    return { ok: true, result: c.probe };
  }
  // 발파(R10): X 칸에 점화. 지뢰면 피해 없이 터져 주변 8칸이 열리고 범위 안 지뢰도 이어 터진다
  function igniteCost(run) { var ch = charOf(run), c = ch.xCost != null ? ch.xCost : CONFIG.igniteCost - (gang(run, 'dry') ? 1 : 0) + (ch.igniteDelta || 0); return run.d && run.d.streak >= 4 && owns(run, 'sparkbook') ? Math.min(c, 2) : c; }   // 불꽃 장부: 콤보 4단계 이상이면 촛불 2   // 마른 갱: 1 덜 든다. 목수·화약 장수는 X 칸 스킬 값
  function ignite(run, x, y, free, byTool) {   // byTool: 도구가 예약한 발파(화약 장갑). 옆 칸이 아니어도, 촛불이 0이어도 터져요
    var d = run.d;
    if (!(byTool ? run.phase === 'mine' && d && d.hp > 0 && !run.boxOffer : canAct(run)) || d.embersOn) { if (d && d.embersOn) log(run, TEXT.ember.noFire); return { ok: false }; }
    var f = d.floor, c = cellAt(f, x, y);
    if (!c || (!byTool && cheb(d.px, d.py, x, y) !== 1) || !covered(c)) { log(run, TEXT.ops.noPath); return { ok: false }; }
    if (c.mark !== 1) { log(run, TEXT.ops.needX); return { ok: false, noX: true }; }
    var xsk = !free && charOf(run).xSkill;   // 목수 버팀목, 화약 장수 화약 캐기(01 15.6). 화약 소모품은 그대로 발파
    var cost = free || d.freeX ? 0 : igniteCost(run);   // d.freeX: 성냥(소모품)을 켜 둔 X 칸 동작은 촛불이 안 들어요
    if (cost > 0) cost = Math.max(0, emit(run, 'on_ignite_cost', { x: x, y: y, faded: c.faded === 1, cost: cost }).cost);   // 도구가 X 칸 동작 값을 바꿔요(바랜 도화선)
    var blastR = Math.max((d.freeX && d.freeX.radius) || 1, d.wideNext ? 2 : 1);   // 터진 지뢰마다 열리는 주변(1이면 3×3, 2면 5×5: 성냥 다발, 불티 받이)
    if (d.candle < cost) { log(run, '촛불이 모자랍니다. ' + (xsk ? josa(charOf(run).x.name, '은', '는') : '발파는') + ' 촛불 ' + cost); fx(run, { t: 'locked', x: x, y: y }); return { ok: false, short: true }; }
    if (!byTool) d.face = { dx: sgn(x - d.px), dy: sgn(y - d.py) };
    if (xsk) { d.freeX = null; return xSkill(run, c, cost, xsk); }   // 성냥은 캐릭터의 X 칸 동작에도 한 번 타요
    if (run.record) { if (classify(run, c) === 'knownM') d.rec.blastSure++; else d.rec.blastBet++; }
    d.freeX = null;   // 성냥은 이 한 번에 다 탔어요(useConsumable이 비었는지 보고 성냥을 줄여요)
    d.wideNext = false;   // 불티 받이의 넓은 발파는 한 번
    beginAct(run, x, y);
    spendCandle(run, cost);
    d.stats.blasts++; run.stats.blasts++;
    emit(run, 'on_ignite', { x: x, y: y, cost: cost, byTool: !!byTool });   // 발파 한 번(불발도 셉니다. 캐릭터의 X 칸 동작은 xSkill에서)
    // 점화 대상: 긴 도화선이면 맞닿은 X 묶음
    var seeds = [c];
    if (owns(run, 'fuse')) {   // 긴 도화선: 두 걸음 안의 X 칸에 함께 불이 붙는다(이어서 번진다)
      var seen = {}; seen[idx(c)] = 1; var q = [c];
      while (q.length) { var p = q.shift(); f.cells.forEach(function (n) { if (!seen[idx(n)] && covered(n) && n.mark === 1 && cheb(n.x, n.y, p.x, p.y) <= 2) { seen[idx(n)] = 1; seeds.push(n); q.push(n); } }); }
      if (seeds.length > 1) fx(run, { t: 'proc', id: 'fuse', icon: 'fuse', label: 'X ' + seeds.length + '칸 점화' });
    }
    // 터지는 지뢰 집합(연쇄)
    var boom = [], bseen = {}, fizz = [];
    var queue = [];
    seeds.forEach(function (s) { if (s.haz === 'mine' && !s.removed) { if (!bseen[idx(s)]) { bseen[idx(s)] = 1; queue.push({ c: s, k: 0 }); } } else fizz.push(s); });
    while (queue.length) {
      var e = queue.shift(); boom.push(e);
      neighbors(f, e.c.x, e.c.y).forEach(function (n) { if (n.haz === 'mine' && !n.removed && !n.sealed && !bseen[idx(n)]) { bseen[idx(n)] = 1; queue.push({ c: n, k: e.k + 1 }); } });
    }
    var tongs = owns(run, 'tongs'), moon = owns(run, 'moontongs');
    f.xOk = (f.xOk || 0) + boom.filter(function (e) { return e.c.mark === 1; }).length;
    f.xBad = (f.xBad || 0) + fizz.length;
    fizz.forEach(function (s) {
      judgeX(run, s); s.mark = 0; s.fizzle = true;
      var label = s.haz === 'chunk' ? TEXT.chunk.fizzle : (s.haz === 'treasure' && CONFIG.fizzle === 'melt' && !tongs) ? TEXT.fizzle.melt : s.haz === 'treasure' ? '' : TEXT.fizzle.empty.replace('{n}', cost);
      fx(run, { t: 'fizzle', x: s.x, y: s.y, text: label });
    });
    if (CONFIG.fizzle === 'melt' && !tongs) {   // 불이 닿은 보물은 녹아 없어진다(칸이 열리고 주변 숫자가 준다)
      fizz.forEach(function (s) {
        if (s.haz !== 'treasure') return;
        openRaw(run, s, 0); s.removed = true; s.melted = true; d.stats.melted = (d.stats.melted || 0) + 1; emit(run, 'on_blast_melt', { x: s.x, y: s.y });
        hazardRemoved(run, s); if (numAt(f, s) === 0) chainFrom(run, s);
        if (s.box) { f.box.state = 'melted'; log(run, TEXT.box.melt, 'bad'); fx(run, { t: 'boxMelt', x: s.x, y: s.y }); }
        else log(run, TEXT.fizzle.meltName.replace('{name}', josa(TREASURE_NAMES[s.tier], '이', '가')), 'bad');
        if (!run.meltSeen) { run.meltSeen = true; log(run, TEXT.fizzle.meltFirst); }
      });
    }
    if (tongs && fizz.length) {   // 해체 집게: 불발 칸을 그냥 깬다(촛불 1, 점화 촛불은 돌려받음)
      if (cost && charOf(run).id !== 'defuser') addCandle(run, moon && !boom.length ? cost : Math.max(0, cost - fizz.length));   // 명인 집게: 다 불발이면 촛불이 안 들어요. 해체공은 돌려받지 않아요(R139)
      fx(run, { t: 'proc', id: moon ? 'moontongs' : 'tongs', icon: moon ? 'moontongs' : 'tongs', label: moon ? '제값으로 꺼냄' : '불발 칸 깨기' });
      fizz.forEach(function (s) { d.stats.breaks++; if (moon) s.fizzle = false; resolveBreak(run, s, { direct: true, mark: 0 }); s.fizzle = false; });
    }
    if (fizz.length && charOf(run).id === 'blaster') {   // 폭파공: 터뜨린 X 가운데 지뢰가 아닌 칸마다 촛불 4 더(R141). 효과는 다 나고 촛불은 0에서 멈춰요
      var bx = spendCandle(run, CONFIG.blasterMissCandle * fizz.length);
      log(run, TEXT.blasterMiss.replace('{k}', fizz.length).replace('{n}', bx), 'bad');
    }
    if (!boom.length) {
      if (!tongs && !fizz.some(function (s) { return s.melted; })) log(run, fizz.some(function (s) { return s.haz === 'chunk'; }) ? TEXT.chunk.fizzle : '지뢰가 아니었습니다(불발). 촛불 ' + cost + '만 탔습니다. 칸에 "지뢰 아님"이 남습니다.', 'bad');
      endAct(run); return { ok: true, mines: 0 };
    }
    var bev = emit(run, 'on_blast', { mines: boom.length, scorch: true });
    var range = {}, inRange = [];
    boom.forEach(function (e) {
      var m = e.c; judgeX(run, m); m.removed = true; m.scorch = true; m.mark = 0; openRaw(run, m, e.k);
      fx(run, { t: 'boom', x: m.x, y: m.y, delay: 120 * e.k, blast: true });
      (blastR > 1 ? f.cells.filter(function (n) { return n !== m && cheb(n.x, n.y, m.x, m.y) <= blastR; }) : neighbors(f, m.x, m.y)).forEach(function (n) { if (!range[idx(n)] && covered(n) && !bseen[idx(n)]) { range[idx(n)] = 1; inRange.push({ c: n, k: e.k }); } });
    });
    var scorched = 0;
    inRange.forEach(function (e) {
      var n = e.c;
      if (n.mark === 1 && n.haz !== 'mine') f.xBad = (f.xBad || 0) + 1;
      if (n.haz === 'chunk' && !n.removed) return;   // 덩이는 단단해서 남는다
      if (n.haz === 'treasure' && !n.removed) {
        openRaw(run, n, e.k + 1); n.removed = true;
        if (bev.scorch) scorched++;
        d.stats.floorT++; f.treasuresDug++; orderEvent(run, 'floorT');
        if (n.box) { gainBox(run, n, { scorch: bev.scorch }); return; }
        if (n.tier === 2) { d.stats.gems++; orderEvent(run, 'gem'); }
        gainTreasure(run, n.x, n.y, CONFIG.treasureValue[n.tier], { tier: n.tier, scorch: bev.scorch });
      } else if (!liveHaz(n)) {
        openRaw(run, n, e.k + 1); run.act.gravel += cellRes(n); run.act.chainCount++;
      }
    });
    boom.forEach(function (e) { d.stats.blastMines++; emit(run, 'on_blast_mine', { x: e.c.x, y: e.c.y, n: boom.length }); orderEvent(run, 'blastMine'); });
    run.stats.blastMines = (run.stats.blastMines || 0) + boom.length;   // 발파로 터뜨린 지뢰(목수 열기, 판을 넘어 모아요)
    if (boom.length >= 3) orderEvent(run, 'blastChain');
    if (!scorched) orderEvent(run, 'cleanBlast');   // 그을린 발파는 세지 않을 뿐 실패는 아니다
    // 열린 칸과 지뢰 주변 숫자로 와르르
    boom.forEach(function (e) { hazardRemoved(run, e.c); });
    inRange.forEach(function (e) { if (e.c.cover === 'open' && !e.c.haz && numAt(f, e.c) === 0) chainFrom(run, e.c); });
    log(run, '지뢰 ' + boom.length + '개를 터뜨렸습니다.' + (scorched ? ' 보물 ' + scorched + '개가 그을렸습니다(반값).' : '') + (fizz.length && !tongs ? ' 불발 ' + fizz.length + '칸.' : ''), 'good');
    run.act.stop = CONFIG.fx.mineStop;
    endAct(run);
    return { ok: true, mines: boom.length, scorched: scorched };
  }
  // 목수 버팀목(prop)과 화약 장수 화약 캐기(powder): X 칸 하나만 다뤄요. 지뢰면 터지지 않고 숫자에서 빠지며 주변은 열지 않아요(01 15.6)
  function xSkill(run, c, cost, kind) {
    var d = run.d, f = d.floor, ch = charOf(run);
    if (run.record) { if (classify(run, c) === 'knownM') d.rec.blastSure++; else d.rec.blastBet++; }
    beginAct(run, c.x, c.y);
    spendCandle(run, cost);
    d.stats.hits++;
    emit(run, 'on_ignite', { x: c.x, y: c.y, cost: cost, skill: kind });   // 캐릭터의 X 칸 동작도 발파 한 번으로 셉니다(reviews/23 2.1)
    run.act.stop = CONFIG.fx.breakStop;
    fx(run, { t: 'break', x: c.x, y: c.y });
    if (kind === 'prop') {   // 목수: 칸을 묻고 기둥을 세워요. 무엇이 있었는지 알리지 않아요(숫자·남은 수·X 판정 그대로, R141)
      c.mark = 0; c.sealed = true;
      log(run, TEXT.skill.prop);
      endAct(run);
      return { ok: true, mines: 0, skill: kind, sealed: true };
    }
    if (c.haz === 'mine' && !c.removed) {
      f.xOk = (f.xOk || 0) + 1;
      openRaw(run, c, 0);   // 맞은 X로 채점돼요
      c.removed = true;
      hazardRemoved(run, c);   // 숫자만 줄어요
      if (kind === 'powder') {
        log(run, TEXT.skill.powder, 'good');
        gainTreasure(run, c.x, c.y, ch.powderValue || 10, { powder: true, tier: 1, label: '화약' });   // 시세·콤보는 보물처럼 붙고, 콤보도 올라요
        run.act.stop = Math.max(run.act.stop, CONFIG.fx.treasureStop);
      } else log(run, TEXT.skill.prop, 'good');
      endAct(run);
      return { ok: true, mines: 1, skill: kind };
    }
    f.xBad = (f.xBad || 0) + 1;
    if (kind === 'powder') {   // 화약을 잘못 다뤄 다쳐요(터지지는 않아요). 콤보는 그대로
      d.hp = Math.max(0, d.hp - 1);
      emit(run, 'on_hurt', { damage: 1, x: c.x, y: c.y });
      fx(run, { t: 'hurt', x: c.x, y: c.y });
      log(run, TEXT.skill.powderMiss, 'bad');
    }
    if (c.haz === 'chunk') {   // 큰 덩이 칸은 단단해서 그대로예요. X만 지워요
      judgeX(run, c); c.mark = 0;
      if (kind === 'prop') log(run, TEXT.skill.propChunk);
      endAct(run);
      return { ok: true, mines: 0, skill: kind };
    }
    var t = c.haz === 'treasure' && !c.removed;
    openRaw(run, c, 0);   // 틀린 X로 채점돼요. 칸은 열려요
    if (t) {   // 그 칸의 보물은 묻히거나(목수) 녹아요(화약 장수)
      c.removed = true; c.melted = true; d.stats.melted = (d.stats.melted || 0) + 1;
      var nm = c.box ? '옛 연장함' : TREASURE_NAMES[c.tier];
      if (c.box) f.box.state = 'melted';
      fx(run, { t: c.box ? 'boxMelt' : 'fizzle', x: c.x, y: c.y });
      log(run, (kind === 'prop' ? TEXT.skill.propBury : TEXT.skill.powderMelt).replace('{name}', josa(nm, '이', '가')), 'bad');
      hazardRemoved(run, c);
    } else {
      run.act.gravel += cellRes(c);
      if (kind === 'prop') log(run, TEXT.skill.propEmpty);
    }
    if (numAt(f, c) === 0) chainFrom(run, c);
    endAct(run);
    return { ok: true, mines: 0, skill: kind };
  }
  function useCons(run, slot, tx, ty) {
    var d = run.d;
    if (!canAct(run)) return { ok: false };
    var a = run.cons[slot]; if (!a) return { ok: false };
    var ok = false;
    if (a.id === 'match') { if (!d.embersOn) { log(run, '성냥은 촛불이 꺼진 뒤에만 켤 수 있습니다.'); return { ok: false }; } addCandle(run, CONFIG.matchCandle); log(run, '성냥 묶음. 촛불 +' + CONFIG.matchCandle + '. 다시 불이 붙었습니다.'); ok = true; }
    else if (a.id === 'powder') { var t = tx != null ? { x: tx, y: ty } : { x: d.px + d.face.dx, y: d.py + d.face.dy }; var r = ignite(run, t.x, t.y, true); ok = r.ok; }
    if (ok) { a.n--; if (a.n <= 0) run.cons.splice(slot, 1); }
    return { ok: ok };
  }
  function pathTo(run, tx, ty) {
    var d = run.d, f = d.floor, start = cellAt(f, d.px, d.py), prev = {}, q = [start];
    prev[idx(start)] = -1;
    while (q.length) {
      var c = q.shift();
      if (c.x === tx && c.y === ty) { var p = [], k = idx(c); while (k !== -1) { p.unshift(k); k = prev[k]; } return p; }
      var nb = neighbors(f, c.x, c.y);
      for (var i = 0; i < nb.length; i++) if (!(idx(nb[i]) in prev) && walkable(f, nb[i])) { prev[idx(nb[i])] = idx(c); q.push(nb[i]); }
    }
    return null;
  }
  function travelTo(run, x, y) {
    if (!canAct(run)) return { ok: false };
    var p = pathTo(run, x, y); if (!p) return { ok: false };
    var d = run.d;
    if (p.length >= 2) { var a = p[p.length - 2], b = p[p.length - 1]; d.face = { dx: sgn(b % W - a % W), dy: sgn(Math.floor(b / W) - Math.floor(a / W)) }; }
    d.px = x; d.py = y;
    return { ok: true, steps: p.length - 1 };
  }
  function approach(run, x, y) {
    if (!canAct(run)) return { ok: false };
    var d = run.d, f = d.floor;
    if (cheb(d.px, d.py, x, y) === 1) { d.face = { dx: sgn(x - d.px), dy: sgn(y - d.py) }; return { ok: true, steps: 0 }; }
    var start = cellAt(f, d.px, d.py), seen = {}, q = [start]; seen[idx(start)] = 1;
    while (q.length) {
      var c = q.shift();
      if (cheb(c.x, c.y, x, y) === 1) { d.px = c.x; d.py = c.y; d.face = { dx: sgn(x - c.x), dy: sgn(y - c.y) }; return { ok: true }; }
      var nb = neighbors(f, c.x, c.y);
      for (var i = 0; i < nb.length; i++) if (!seen[idx(nb[i])] && walkable(f, nb[i])) { seen[idx(nb[i])] = 1; q.push(nb[i]); }
    }
    return { ok: false };
  }
  function onStair(run) { var d = run.d; if (!d || !d.floor || !d.floor.stair || d.floor.stair.blocked) return false; return d.px === d.floor.stair.x && d.py === d.floor.stair.y && d.floor.stair.found; }
  function travelCost(run, depth) { return Math.max(1, CONFIG.travelBase + depth - (gang(run, 'deep') ? 1 : 0) + keepSum(run, 'travel') + (gradePen(run).stair || 0)); }
  // 이번에 내려가면 드는 촛불(계단 표처럼 도구가 바꾼 값). preview라 도구 상태는 그대로예요
  function descendCost(run, depth) { var c = travelCost(run, depth); if (!run.d) return c; return emit(run, 'on_descend_cost', { depth: depth, cost: c, preview: true }).cost; }

  // 갈림길(R3): 다음 층 광맥 둘 중 하나. 가끔 샘·상인 방
  function forkOptions(run, depth) {
    var d = run.d, rng = rngFrom(hashSeed(run.seed, run.day, depth, 9));
    d.forkCount++;
    var chunkHere = d.chunkSpec && d.chunkSpec.depth === depth && !d.chunkDone;
    var opts;
    var tl = run.tutorial && TUTORIAL.later[run.day + '-' + depth];
    if (run.tutorial && run.day === 1 && TUTORIAL.floors[depth] && TUTORIAL.floors[depth].options) opts = TUTORIAL.floors[depth].options.slice();
    else if (tl && tl.options) opts = tl.options.slice();
    else {
      var PL = poolList(run);
      var pool = chunkHere ? CHUNK_RULES.filter(function (r) { return !PL || PL.indexOf(r) >= 0; }) : rulePoolFor(run, depth, twinDay(run));
      if (!pool.length) pool = CHUNK_RULES.slice();   // 덩이 층에 맞는 광맥이 풀에 없으면 덩이 층 광맥 셋에서
      if (chunkHere && twinDay(run)) pool = pool.filter(function (r) { return !(CONFIG.twinBoth && r === 'lonely'); });
      opts = drawRules(pool, rng, 2);
    }
    // 갈림길 덤(R42): 카드마다 하나. 그날 방이 붙는 갈림길이면 한 장의 덤이 샘·상인 방
    var room = d.roomForks[d.forkCount];
    var bpool = shuffle(CONFIG.forkBonus.pool.slice(), rng), fixedB = run.tutorial && run.day === 1 && TUTORIAL.floors[depth] && TUTORIAL.floors[depth].bonus;
    var list = opts.map(function (r, i) { var b = !feat('forkBonus') ? null : fixedB ? fixedB[r] : bpool[i % bpool.length]; return { kind: 'floor', rule: r, depth: depth, chunk: chunkHere, bonus: b }; });
    if (room && !chunkHere && list.length) list[Math.floor(rng() * list.length)].bonus = room;
    list.forEach(function (o) { o.est = floorEstimate(run, depth, o.rule, o.bonus); });
    return list;
  }
  function descend(run, optIdx) {
    if (!canAct(run) || run.d.embersOn) return { ok: false };
    var d = run.d, f = d.floor;
    if (!onStair(run)) return { ok: false };
    var o = f.forkOptions[optIdx]; if (!o) return { ok: false };
    var cost = descendCost(run, o.depth);
    if (d.candle < cost) { log(run, '촛불이 모자랍니다. 지하 ' + o.depth + '층까지 촛불 ' + cost + '.'); return { ok: false, short: true }; }
    if (f.chunk && !f.chunk.done && f.chunk.dug > 0) d.lastLeftChunk = true;
    cost = emit(run, 'on_descend_cost', { depth: o.depth, cost: cost, preview: false }).cost;
    spendCandle(run, cost);
    emit(run, 'on_descend', { depth: o.depth, cost: cost });   // 계단을 내려갔음(계단 표, 깊은 주머니)
    emit(run, 'on_floor_leave', { depth: f.depth, reason: 'descend' });
    judgeFloorX(run);
    var roomKind = o.kind !== 'floor' ? o.kind : (o.bonus === 'spring' || o.bonus === 'merchant') ? o.bonus : null;
    if (!roomKind) { log(run, '지하 ' + o.depth + '층 · ' + RULES[o.rule].name + '.'); enterFloor(run, o.depth, o.rule, d.px, d.py, o.bonus); }
    else {   // 덤 '가는 길에 샘·상인 방': 방에 들렀다가 카드의 광맥 층으로(01 8.3)
      run.room = { kind: roomKind, next: o.depth, rule: o.kind === 'floor' ? o.rule : 'plain', x: d.px, y: d.py, serviced: false };
      if (roomKind === 'merchant') { run.room.stock = pickStock(run, 3, 1, true, rngFrom(hashSeed(run.seed, run.day, o.depth, 0x4d455243))); run.room.sold = {}; }
      run.phase = 'room';
      log(run, roomKind === 'spring' ? '샘이 있는 방입니다.' : '상인 방입니다. 상인 심 씨가 물건을 펼쳐 놓았습니다.');
    }
    if (d.candle <= 0 && run.phase === 'mine') { beginAct(run, d.px, d.py); endAct(run); }
    return { ok: true, kind: roomKind || 'floor' };
  }
  function springChoose(run, kind) {
    if (run.phase !== 'room' || run.room.kind !== 'spring') return { ok: false };
    var d = run.d;
    if (kind === 'hp') { if (d.hp >= d.hpMax) return { ok: false, full: true }; d.hp = Math.min(d.hpMax, d.hp + CONFIG.spring.hp); log(run, '샘물을 마셨습니다. 체력 +1.'); }
    else { addCandle(run, CONFIG.spring.candle); log(run, '심지를 말렸습니다. 촛불 +' + CONFIG.spring.candle + '.'); }
    return leaveRoom(run);
  }
  function merchantService(run) {
    var S = CONFIG.shop.merchantService;
    if (run.phase !== 'room' || run.room.kind !== 'merchant' || run.room.serviced || run.cash < servicePrice(run)) return { ok: false };
    run.cash -= servicePrice(run); run.room.serviced = true; addCandle(run, S.candle);
    log(run, '촛불 손질. 촛불 +' + S.candle + '.');
    return { ok: true };
  }
  function leaveRoom(run) {
    if (run.phase !== 'room') return { ok: false };
    var r = run.room; run.room = null; run.phase = 'mine';
    log(run, '지하 ' + r.next + '층 · ' + RULES[r.rule || 'plain'].name + '.');
    enterFloor(run, r.next, r.rule || 'plain', r.x, r.y);
    return { ok: true };
  }
  function returnUp(run) {
    if (run.phase !== 'mine' && run.phase !== 'room') return { ok: false };
    if (run.phase === 'room') { run.room = null; run.phase = 'mine'; }
    log(run, run.d.candle > 0 ? '버린 촛불 ' + run.d.candle + ' · 금고 +' + fmt(run.d.pocket) : '올라왔습니다. 금고 +' + fmt(run.d.pocket));   // 02 6.8 (숫자 뒤 조사 없음)
    endDay(run, 'return');
    return { ok: true };
  }

  // ---------- 주문 ----------
  function orderEvent(run, kind, data) {
    var o = run.order; if (!o || o.done || o.failed || !run.d) return;
    var d = run.d, id = o.id, def = ORDER_BY_ID[id];
    var inc = 0, setTo = null;
    if (id === 'blast4' && kind === 'blastMine') inc = 1;
    if (id === 'chain3' && kind === 'blastChain') inc = 1;
    if (id === 'clean3' && kind === 'cleanBlast') inc = 1;
    if (id === 'streak3' && kind === 'streak' && CONFIG.streakLadder[d.streak] >= 3) inc = 1;
    if (id === 'deepStreak' && kind === 'depth' && data.depth >= 4 && streakMult(run) >= 2) inc = 1;
    if (id === 'chalkO' && kind === 'chalkO') inc = 1;
    if (id === 'bigNum' && kind === 'bigNum') inc = 1;
    if (id === 'chain20' && kind === 'chain20') inc = 1;
    if (id === 'floor5' && kind === 'floorT') setTo = d.stats.floorT;
    if (id === 'xRight' && kind === 'xJudge') { if (data.bad) { o.failed = true; return; } inc = data.ok || 0; }
    if (id === 'reach5' && kind === 'depth' && data.depth >= 5) inc = 1;
    if (id === 'noProbe' && kind === 'noProbeT') setTo = d.stats.noProbeT;
    if (id === 'emberT' && kind === 'emberT') inc = 1;
    if (id === 'gems2' && kind === 'gem') inc = 1;
    if (id === 'noMine' && kind === 'dayEnd' && d.stats.dugT >= 4) inc = 1;   // 치기로 지뢰를 안 터뜨리고 보물 4개 이상(쓰러지면 실패)
    if (id === 'keep20' && kind === 'dayEnd' && data.reason === 'return' && data.candle > 20 && data.depth >= 4) inc = 1;
    if (setTo != null) o.prog = Math.max(o.prog, setTo); else o.prog += inc;
    if (o.prog >= def.goal) completeOrder(run);
  }
  function orderPocket(run, v) { return Math.floor(v * stage(run).valueMul); }   // 주문 주머니 보상에도 시세가 붙는다(01 11.3)
  function orderFail(run, id) { if (run.order && run.order.id === id && !run.order.done) run.order.failed = true; }
  // 분필 X 채점(01 3.6): 정체가 밝혀질 때. 두드려 보기가 그어 준 X, 첫 판에 미리 그어 둔 X는 '내가 그은 X'가 아니다
  function judgeX(run, c) {
    if (c.mark !== 1 || c.givenX || !run.d) return;
    var ok = c.haz === 'mine';
    if (ok) run.d.xOk++; else run.d.xBad++;
    var f = run.d.floor; if (f) { if (ok) f.xjOk = (f.xjOk || 0) + 1; else f.xjBad = (f.xjBad || 0) + 1; }   // 층마다 채점한 X(화약 장수 열기)
    orderEvent(run, 'xJudge', ok ? { ok: 1 } : { bad: 1 });
  }
  function judgeFloorX(run) {
    var f = run.d && run.d.floor; if (!f) return;
    f.cells.forEach(function (c) { if (c.cover !== 'open' && c.mark === 1) { judgeX(run, c); c.givenX = true; } });
    if (!f.xjDone && (f.xjOk || 0) >= 10 && !f.xjBad) { f.xjDone = true; run.stats.xFloor10 = (run.stats.xFloor10 || 0) + 1; }   // 한 층에서 X 열 번을 모두 맞힘
  }
  function completeOrder(run) {
    var o = run.order, def = ORDER_BY_ID[o.id], R = def.reward, d = run.d;
    o.done = true; o.prog = def.goal;
    var txt = '';
    if (R.pocket) { var pk = orderPocket(run, R.pocket); d.pocket += pk; d.pocketLines.order += pk; txt = '주머니 +' + pk; fx(run, { t: 'gain', x: d.px, y: d.py, base: pk, mult: 1, bonus: 0, total: pk, label: '주문', order: true }); }
    if (R.candle) { addCandle(run, R.candle); txt = '촛불 +' + R.candle; }
    if (R.cons) { var got = giveCons(run, R.cons, R.n); txt = TOOL_BY_ID[R.cons].name + ' ' + got + '개'; }
    log(run, '주문 달성: ' + def.text + ' → ' + txt, 'good');
    fx(run, { t: 'order', text: txt });
  }
  function giveCons(run, id, n) {
    var got = 0;
    for (var k = 0; k < n; k++) {
      var s = consSlotFor(run, id); if (s < 0) break;
      if (s === run.cons.length) run.cons.push({ id: id, n: 0 });
      run.cons[s].n++; got++;
    }
    return got;
  }
  function consSlotFor(run, id) {
    for (var i = 0; i < run.cons.length; i++) if (run.cons[i].id === id && run.cons[i].n < CONFIG.shop.stack) return i;
    return run.cons.length < CONFIG.shop.consSlots ? run.cons.length : -1;
  }

  // ---------- 하루 끝 / 정산 / 납부 ----------
  function endDay(run, reason) {
    var d = run.d;
    if (run.phase === 'settle') return;
    d.endReason = reason;
    judgeFloorX(run);
    if (reason !== 'collapse') orderEvent(run, 'dayEnd', { reason: reason, candle: d.candle, depth: d.floor.depth });
    emit(run, 'on_floor_leave', { depth: d.floor.depth, reason: reason });
    emit(run, 'on_day_end', { reason: reason });
    var lossRate = reason === 'collapse' ? (gradePen(run).collapseAll ? 1 : gang(run, 'idle') ? 0.25 : keepWith(run, 'collapseLoss') ? keepWith(run, 'collapseLoss').collapseLoss : CONFIG.collapseLoss) : 0;
    var lost = Math.floor(d.pocket * lossRate);
    var gross = d.pocket, net = gross - lost;
    if (reason === 'collapse') run.stats.collapses++;
    var vaultDay = (d.vaultLines || []).reduce(function (a, q) { return a + q.n; }, 0);   // 낮에 금고로 바로 들어간 돈(광차, 깊은 주머니)
    var before = run.cash - vaultDay;
    run.cash += net; run.stats.earned += net;
    emit(run, 'on_night', { reason: reason, lost: lost, net: net, depth: d.floor.depth });   // 밤: 주머니가 금고로 들어간 뒤(이자 장부, 저금 단지, 곽 씨 표식)
    var pay = paymentFor(run.day, run);
    var quote = null;
    var colPool = TEXT.collapse.filter(function (q, i) { return i === 0 ? run.stats.collapses > 1 && lossRate === CONFIG.collapseLoss && lost > 0 : i === 2 ? lost > 0 : true; });   // 처음 쓰러진 날에 '또 자네군', 잃은 게 없는데 '반만 받겠네'·'{n} 받았네'가 나오지 않게
    if (reason === 'collapse') quote = (d.embersOn ? TEXT.collapseEmber : pick(colPool, rngFrom(hashSeed(run.seed, run.day, 0x434f4c)))).replace('{n}', fmt(lost));
    var np = nextPayment(run), line = '';
    if (np) {
      var short = np.amount - run.cash;
      if (d.chunkSpec && !d.chunkDone && (d.lastLeftChunk || (d.floor.chunk && d.floor.chunk.dug > 0))) line = TEXT.dayEnd.chunkLeft;
      else if (d.stats.emberT > 0) line = TEXT.dayEnd.emberT.replace('{n}', d.stats.emberT);
      else if (short <= 0) line = TEXT.dayEnd.over.replace('{pay}', np.name);
      else if (np.day === run.day + 1) line = TEXT.dayEnd.eve.replace('{short}', fmt(short));
      else line = TEXT.dayEnd.normal.replace('{n}', fmt(net)).replace('{pay}', np.name).replace('{short}', fmt(short));
      if (np.day === run.day && pay) line = '';
    }
    run.history.push({ day: run.day, income: net, gross: gross, collapsed: reason === 'collapse', depth: d.stats.depth, stats: d.stats, reason: reason,
                      candleLeft: d.candle, rec: run.record ? Object.assign({}, d.rec) : null });
    run.settle = { day: run.day, reason: reason, lines: Object.assign({}, d.pocketLines), vault: (d.vaultLines || []).slice(), gross: gross, lost: lost, net: net, before: before, after: run.cash,
                   quote: quote, line: line, floors: d.floorsVisited.slice(), ember: d.embersOn, chunkDone: d.chunkDone, payDay: !!pay };
    run.phase = 'settle';
    run.room = null;
  }
  function afterSettle(run) {
    if (run.phase !== 'settle' || run.boxOffer) return { ok: false };
    var pay = paymentFor(run.day, run);
    if (pay) {
      var i = paymentIndex(pay, run), ok = run.cash >= pay.amount, grace = 0;
      if (!ok && run.tutorial && i === 1 && !run.graceUsed && pays(run)[1]) {   // 첫 판 첫 도장만: 모자란 돈을 두 번째 도장에 얹고 찍어 줘요(이자 없음)
        grace = pay.amount - run.cash; run.graceUsed = true; run.cash += grace; pays(run)[1].amount += grace; ok = true;
      }
      var P = { idx: i, name: pay.name, amount: pay.amount, ok: ok, before: run.cash - grace, short: Math.max(0, pay.amount - run.cash), grace: grace };
      run.payment = P;
      run.phase = 'payment';
      if (ok) completePay(run);
      else if (canRescue(run)) { P.pending = true; P.quote = TEXT.short.quote.replace('{short}', fmt(P.short)); }   // 오늘 밤 안에 도구를 팔거나 심 씨에게 빌려 채울 수 있어요
      else failPay(run);
      return { ok: true, payment: true };
    }
    openShop(run);
    return { ok: true };
  }
  // 도장 찍기(금고가 넉넉할 때). 모자랐다가 채운 경우에도 여기로 와요
  function completePay(run) {
    var P = run.payment, i = P.idx, pay = pays(run)[i - 1], rng = rngFrom(hashSeed(run.seed, run.day, 3));
    P.ok = true; P.pending = false; P.before = run.cash; P.short = 0;
    run.cash -= pay.amount; run.paid += pay.amount; run.stamps++;
    P.after = run.cash;
    var mulNext = stage(run).valueMul;   // 도장이 찍힌 뒤의 시세(내일부터)
    P.quote = pick(payText(run, i).ok, rng).replace('{amt}', fmt(pay.amount)).replace('{left}', fmt(run.cash)).replace('{mul}', mulNext);
    var np = pays(run)[i];
    if (np) {
      var muts = (run.mutationPlan[np.day] || []).slice();
      P.next = { name: np.name, amount: np.amount, day: np.day, mutations: muts };
      P.fixed = [is5(run) ? TEXT.payFixed.stamp2.replace('{n}', run.stamps).replace('{change}', stageChangeText(run)) : TEXT.payFixed.stamp.replace('{n}', run.stamps).replace('{mul}', mulNext),
                 (muts.length > 1 ? TEXT.payFixed.next2 : muts.length ? TEXT.payFixed.next1 : TEXT.payFixed.next0).replace('{name}', stampNames(run)[i]).replace('{amt}', fmt(np.amount)).replace('{day}', np.day)];
      if (P.loanTaken) P.fixed.push(TEXT.short.loanLine.replace('{n}', fmt(P.loanTaken)));
      if (P.grace) { P.fixed.push(TEXT.grace.line.replace('{n}', fmt(P.grace))); P.quote = TEXT.grace.quote.replace('{n}', fmt(P.grace)); }
    }
    return { ok: true };
  }
  function failPay(run) {
    var P = run.payment, rng = rngFrom(hashSeed(run.seed, run.day, 3));
    P.ok = false; P.pending = false; P.short = Math.max(0, P.amount - run.cash); P.before = run.cash; P.after = run.cash;
    P.quote = pick(payText(run, P.idx).fail, rng).replace('{short}', fmt(P.short));
  }
  function loanInfo(run) {   // 심 씨 급전: 한 계약에 한 번, 마지막 도장은 안 돼요. 모자란 돈을 받고 다음 도장에 1.5배를 함께 내요
    var P = run.payment;
    if (!feat('loan') || !P || !P.pending) return null;
    var short = Math.max(0, P.amount - run.cash);
    return { short: short, repay: Math.ceil(short * CONFIG.relic.loanMul / 10) * 10, used: run.loanUsed, last: P.idx >= pays(run).length,
             ok: !run.loanUsed && P.idx < pays(run).length && short > 0 };
  }
  function canRescue(run) {
    var P = run.payment, sellable = feat('toolSell') && run.owned.some(function (id) { return canRemove(run, id, false); });
    var loan = feat('loan') && !run.loanUsed && P.idx < pays(run).length;
    return sellable || loan;
  }
  function takeLoan(run) {
    var L = loanInfo(run); if (!L || !L.ok) return { ok: false };
    var P = run.payment;
    run.cash += L.short; run.loanUsed = true;
    var np = pays(run)[P.idx]; np.amount += L.repay;
    run.loan = { amount: L.repay, day: np.day }; P.loanTaken = L.repay;
    log(run, TEXT.short.loanLine.replace('{n}', fmt(L.repay)));
    completePay(run);
    return { ok: true, repay: L.repay };
  }
  function payNow(run) {   // 도구를 팔아 금고가 찼으면 도장을 찍어요
    var P = run.payment; if (run.phase !== 'payment' || !P || !P.pending || run.cash < P.amount) return { ok: false };
    return completePay(run);
  }
  function afterPayment(run) {
    if (run.phase !== 'payment') return { ok: false };
    var P = run.payment;
    if (P.pending) { if (run.cash >= P.amount) completePay(run); else { failPay(run); return finish(run, !!run.endless); } }
    if (!P.ok) return run.endless ? finish(run, true) : finish(run, false);   // 끝없는 갱에서 못 내면 거기까지(이미 완납한 판)
    if (run.endless) addEndlessPay(run);
    else if (run.day >= CONFIG.days || run.stamps >= pays(run).length) return finish(run, true);
    if (feat('stampReward') && !gradePen(run).noGift) {   // 도장 선물: 셋 중 하나 또는 금고 돈(등급 8부터 없음)
      run.giftOpts = rewardOpts(run); run.giftCash = (CONFIG.stampReward.cash[Math.min(run.stamps, CONFIG.stampReward.cash.length) - 1] || 0) * (owns(run, 'giftwrap') ? CONFIG.giftWrapMul : 1);   // 선물 보자기: 금고 돈 두 배
      run.giftDone = false; run.giftNext = 'shop'; run.giftKind = 'stamp'; run.phase = 'gift';
      return { ok: true, reward: true };
    }
    openShop(run);
    return { ok: true };
  }
  // ---------- 미리 다 갚기(R154) ----------
  // 밤 상점에서, 금고가 남은 도장 값을 모두 덮을 때만. 남은 도장을 오늘 날짜로 한꺼번에 찍고 판을 끝내요(끝없는 갱으로 이어 갈 수 있음)
  function payOffInfo(run) {
    if (run.phase !== 'shop' || run.endless || run.tutorial) return null;
    var rest = pays(run).slice(run.stamps);
    if (!rest.length) return null;
    var total = rest.reduce(function (a, p) { return a + p.amount; }, 0);
    return { total: total, count: rest.length, ok: run.cash >= total, daysLeft: Math.max(0, CONFIG.days - run.day) };
  }
  function payOff(run) {
    var I = payOffInfo(run); if (!I || !I.ok) return { ok: false };
    var P = pays(run);
    run.cash -= I.total;
    for (var i = run.stamps; i < P.length; i++) P[i].day = run.day;   // 오늘 찍은 것으로. 끝없는 도장은 오늘부터 3일마다
    run.stamps = P.length; run.loan = null;
    run.payment = { ok: true, pending: false, idx: P.length, amount: I.total, short: 0, early: true };
    run.paidOff = { day: run.day, daysLeft: I.daysLeft, total: I.total, count: I.count };
    finish(run, true);
    run.final.early = run.paidOff;
    return { ok: true, final: true, total: I.total };
  }
  // ---------- 끝없는 갱 ----------
  function addEndlessPay(run) {   // 다음 끝없는 도장: 3일 뒤, 직전 도장의 1.5배
    var P = pays(run), last = P[P.length - 1], E = CONFIG.endless;
    if (last.day > run.day) return;
    P.push({ day: last.day + E.every, name: TEXT.endless.name, amount: Math.round(last.amount * E.mul / E.round) * E.round, endless: true });
  }
  function continueEndless(run) {   // 마지막 도장을 찍은 판만. 판 끝 화면에서 고르면 날이 이어져요
    if (run.phase !== 'final' || !run.final || !run.final.success || run.endless || run.tutorial) return { ok: false };
    run.endless = { from: run.day };
    run.final = null; run.phase = 'payment';
    addEndlessPay(run);
    log(run, TEXT.endless.begin, 'good');
    return afterPayment(run);
  }
  function endlessMines(run) { var E = CONFIG.endless; return run.endless ? Math.min(E.minesMax, Math.max(0, run.stamps - 5) * E.minesPerStamp) : 0; }
  // 계약 해지 화면 비교 한 줄(02 6.2): 해지된 납부 구간의 수입과 그 납부를 낸 판의 평균
  function voidCompare(run, P) {
    var PP = pays(run), i = P && P.idx ? P.idx : Math.min(PP.length, run.stamps + 1), from = i === 1 ? 1 : PP[i - 2].day + 1, to = PP[i - 1].day;
    var inc = run.history.filter(function (h) { return h.day >= from && h.day <= to; }).reduce(function (a, h) { return a + h.income; }, 0);
    var name = stampNames(run)[i - 1], avg = CONFIG.voidCompare[i] || 0;
    var line = from + '~' + to + '일째 수입 ' + fmt(inc) + ' · ' + name + '을 찍은 계약의 평균 ' + fmt(avg);
    if (i >= 2 && i < PP.length) line += ' · 산 도구 ' + Object.keys(run.paidFor).filter(function (k) { return run.paidFor[k] > 0; }).length + '개';
    if (i === PP.length) line += ' · 큰 덩이 ' + (run.stats.chunks || 0) + '개';
    return line;
  }
  function finish(run, success) {
    var rng = rngFrom(hashSeed(run.seed, 99));
    var P = run.payment;
    run.final = { success: success, score: success ? run.cash : 0, cash: run.cash, stamps: run.stamps, day: run.day, endless: run.endless ? { day: run.day, stamps: Math.max(0, run.stamps - 5) } : null,
                  short: P ? P.short : 0,
                  compare: success ? null : voidCompare(run, P),
                  body: success ? null : [TEXT.voidBody[0], run.stamps > 0 ? TEXT.voidBody[1] : null, TEXT.voidBody[2]].filter(Boolean).map(function (s) { return s.replace('{day}', run.day).replace('{short}', fmt(P ? P.short : 0)).replace('{n}', run.stamps).replace('{total}', pays(run).length); }) };
    run.phase = 'final';
    return { ok: true, final: true };
  }

  // ---------- 상점 ----------
  function pickStock(run, nTools, nCons, merchant, rng) {   // 상점 진열: (시드, 날, 다시 보기 횟수)로 따로 뽑아 내 플레이에 흔들리지 않아요
    var avail = toolPool(run).filter(function (t) { return t.kind === 'passive' && !owns(run, t.id); });
    var tools = [];   // 희귀도 가중치로 겹치지 않게 뽑는다(05 5.1)
    while (tools.length < nTools && avail.length) {
      var k = weightedIdx(rng, avail.map(function (t) { return CONFIG.shop.rarityWeight[t.rarity] || 1; }));
      tools.push(avail[k].id); avail.splice(k, 1);
    }
    var cons = shuffle(toolPool(run).filter(function (t) { return t.kind === 'consumable'; }).map(function (t) { return t.id; }), rng).slice(0, nCons);
    return tools.concat(cons);
  }
  function openShop(run) {
    var stock;
    emit(run, 'on_shop_open', { day: run.day });   // 밤(상점이 열릴 때) 한 번. 하루 끝의 on_night와 다름
    if (run.tutorial && run.day === 1) stock = CONFIG.tutorialShopDay1.slice();   // R50
    else stock = pickStock(run, shopToolCount(run), CONFIG.shop.cons, false, rngFrom(hashSeed(run.seed, run.day, 0x53484f50, 0)));
    run.shop = { stock: stock, sold: {}, rerolls: 0, fuse: fusionsReady(run), nTools: run.tutorial && run.day === 1 ? stock.length : shopToolCount(run) };
    run.phase = 'shop';
  }
  function priceOf(run, id, merchant) {   // 도구 값은 판 내내 같다(시세가 붙지 않는다). 05 5.1
    var t = TOOL_BY_ID[id];
    return Math.round(t.price * (merchant ? 1 - CONFIG.shop.merchantDiscount : 1) / 10) * 10;
  }
  // 다른 물건(다시 보기): 밤마다 40에서 시작해 한 번 할 때마다 40씩 올라요(40, 80, 120 …). 다음 밤에 처음 값으로(R123, R129)
  function rerollPrice(run) {
    var S = CONFIG.shop, n = run.shop ? run.shop.rerolls || 0 : 0;
    if (owns(run, 'haggle')) return CONFIG.haggle.start + CONFIG.haggle.up * n;   // 흥정 수첩: 20, 40, 60 …
    return S.reroll + (S.rerollUp || 0) * n;
  }
  function shopToolCount(run) { return Math.max(1, CONFIG.shop.tools + (owns(run, 'shelf') ? CONFIG.shelfPlus : 0) - (gradePen(run).shopMinus || 0)); }   // 진열대: 한 자리 더
  function servicePrice(run) { return CONFIG.shop.merchantService.price; }
  function buy(run, slot) {
    var merchant = run.phase === 'room' && run.room && run.room.kind === 'merchant';
    if (run.phase !== 'shop' && !merchant) return { ok: false };
    var S = merchant ? run.room : run.shop, id = S.stock[slot];
    if (!id || S.sold[slot]) return { ok: false };
    var t = TOOL_BY_ID[id], price = priceOf(run, id, merchant);
    if (run.cash < price) return { ok: false, poor: true };
    if (t.kind === 'passive') {
      if (owns(run, id)) return { ok: false };
      if (slotsUsed(run) >= slotsOf(run)) { log(run, feat('sellBack') || feat('toolSell') ? '도구 칸이 가득 찼습니다. 하나를 팔아 칸을 비우십시오.' : '도구 칸이 가득 찼습니다.'); return { ok: false, full: true }; }
    } else if (consSlotFor(run, id) < 0) { log(run, '한 번 쓰는 물건을 더 넣을 칸이 없습니다.'); return { ok: false, full: true }; }
    run.cash -= price;
    S.sold[slot] = true;
    if (t.kind === 'passive') addTool(run, id, price);
    else giveCons(run, id, 1);
    return { ok: true, price: price };
  }
  // 팔 값: v2.1은 산 값의 절반(선물은 0). v22는 상점 값의 50%(곽 씨에게 판 위에서 넘기면 25%), 심 씨 단골 장부가 있으면 +25%
  function toolValue(run, id, where) {
    var R = CONFIG.relic, rate = (where === 'site' ? R.sellSite : R.sellShop) + (owns(run, 'regular') ? R.sellBonus : 0);
    var grow = id === 'piggy' && run.owned.indexOf(id) >= 0 && run.toolRun && run.toolRun.piggy ? run.toolRun.piggy.grow || 0 : 0;   // 저금 단지: 밤마다 오른 값은 그대로 얹어요
    return Math.floor(TOOL_BY_ID[id].price * rate / 10) * 10 + grow;
  }
  function sellPrice(run, id) {
    if (feat('toolSell')) return toolValue(run, id, 'shop');
    return Math.floor((run.paidFor[id] != null ? run.paidFor[id] : TOOL_BY_ID[id].price) * CONFIG.shop.sellBack / 10) * 10;   // 선물로 받은 도구는 0
  }
  function sellBack(run, id) {
    var payPending = run.phase === 'payment' && run.payment && run.payment.pending, giftFull = run.phase === 'gift' && run.giftKind === 'stamp';   // 도장 선물 때도 칸을 비우려고 팔 수 있어요(R152)
    if ((run.phase !== 'shop' && !payPending && !giftFull) || run.owned.indexOf(id) < 0 || !(feat('sellBack') || feat('toolSell'))) return { ok: false };
    if (!canRemove(run, id, false)) return { ok: false, belt: true };
    var v = sellPrice(run, id);
    run.cash += v; removeTool(run, id); run.stats.sold++;
    if (run.shop) run.shop.fuse = fusionsReady(run);
    return { ok: true, cash: v };
  }
  // ---------- 도구 넣고 빼기 ----------
  function addTool(run, id, paid) {
    var t = TOOL_BY_ID[id];
    run.owned.push(id); run.paidFor[id] = paid || 0;
    if (run.d) (t.fusion || []).concat([id]).forEach(function (k) { var q = TOOL_BY_ID[k]; if (q.hooks && q.hooks.on_day_start) q.hooks.on_day_start.call(q, toolCtx(run, q), {}); });   // 오늘 하루 한 번짜리도 바로 준비
    primeMimic(run);
  }
  function removeTool(run, id) { var k = run.owned.indexOf(id); if (k >= 0) run.owned.splice(k, 1); delete run.paidFor[id]; if (run.boxed) delete run.boxed[id]; if (run.toolRun) { delete run.toolRun[id]; delete run.toolRun['mimic:' + id]; } primeMimic(run); }   // 판 내내 남는 셈(저금 단지 값 등)은 손을 떠나면 사라져요
  function canRemove(run, id, adding) {   // 넓은 연장 띠를 빼면 칸이 줄어요. 남은 도구가 칸에 들어가야 해요
    if (run.owned.indexOf(id) < 0) return false;
    if (id !== 'belt') return true;
    return slotsUsed(run) - 1 + (adding ? 1 : 0) <= CONFIG.shop.passiveSlots;   // 소모품 칸도 함께 세요
  }
  // ---------- 판 위 옛 연장함 ----------
  function placeBox(run, f, depth) {
    var d = run.d, R = CONFIG.relic;
    if (!feat('relicBox') || f.tutorial || (run.tutorial && run.stamps < 1) || (d.stats.boxes || 0) > 0 || d.chunkSpec || depth < R.minDepth || run.day < R.minDay) return;   // 하루에 하나 캘 때까지 층마다 확률로 묻혀요
    var rng = rngFrom(hashSeed(run.seed, run.day, depth, 0x424f58));
    var pity = run.day >= R.pityDay && !run.stats.boxes;   // 둘째 도장 날까지 하나도 못 주웠으면 다음 층에 꼭
    if (!pity && rng() >= R.chance) return;
    var T = f.cells.filter(function (c) { return c.haz === 'treasure' && !c.removed && covered(c) && !c.chunk && !c.mark; });
    if (!T.length) return;
    var c = T[Math.floor(rng() * T.length)];
    c.box = true; f.box = { x: c.x, y: c.y, state: 'buried' };
    log(run, TEXT.box.arrive, 'good'); fx(run, { t: 'boxHere' });
  }
  // 바랜 분필 자국: 앞서 다녀간 광부가 남긴 X(지뢰)와 O(보물). 늘 맞고, 지우거나 바꿀 수 없어요
  function placeFaded(run, f) {
    if (!feat('fadedChalk') || f.tutorial) return;
    var d = run.d, P = keepWith(run, 'faded') ? keepWith(run, 'faded').faded : CONFIG.fadedChalk, rng = rngFrom(hashSeed(run.seed, run.day, f.depth, 0x46414445));
    var nO = P.o[Math.floor(rng() * P.o.length)], nX = P.x[Math.floor(rng() * P.x.length)], n = 0;
    function pick(list, k, m) {
      for (var i = 0; i < k && list.length; i++) { var j = Math.floor(rng() * list.length), c = list.splice(j, 1)[0]; c.mark = m; c.faded = m; if (m === 1) c.givenX = true; n++; }
    }
    pick(f.cells.filter(function (c) { return c.haz === 'treasure' && !c.removed && covered(c) && !c.chunk && !c.box && !c.mark; }), nO, 2);
    pick(f.cells.filter(function (c) { return c.haz === 'mine' && !c.removed && covered(c) && !c.mark; }), nX, 1);
    if (n && !run.fadedSeen) run.fadedSeen = true;   // 처음 본 자국은 '처음' 안내가 가르쳐요. 기록 줄에 판마다 되풀이하지 않아요
  }
  function boxOpts(run, n, rng) {
    var avail = toolPool(run).filter(function (t) { return t.kind === 'passive' && !owns(run, t.id); }), out = [], W = CONFIG.relic.rarity;
    while (out.length < n && avail.length) { var j = weightedIdx(rng, avail.map(function (t) { return W[t.rarity] || 1; })); out.push(avail[j].id); avail.splice(j, 1); }
    return out;
  }
  function gainBox(run, c, o) {
    var d = run.d, f = d.floor;
    if (f.box) f.box.state = 'dug';
    run.stats.boxes++; d.stats.boxes = (d.stats.boxes || 0) + 1;
    curFloorRec(run).box = true;
    if (!o.scorch && !o.noStreak) streakUp(run, 1 + (o.extraStep || 0));   // 보물처럼 콤보가 올라요(그을리면 안 올라요). 돈은 없어요
    var rng = rngFrom(hashSeed(run.seed, run.day, f.depth, 0x4f505453));
    var kAvail = KEEPSAKES.filter(function (k) { return (run.keeps || []).indexOf(k.id) < 0; });
    if (feat('keepsake') && !o.scorch && kAvail.length && rng() < CONFIG.keepsake.share) {   // 가끔은 도구 대신 유물 하나
      run.boxOffer = { keep: kAvail[Math.floor(rng() * kAvail.length)].id, opts: [], scorch: false, quote: TEXT.keep.kwak };
      fx(run, { t: 'box', x: c.x, y: c.y, scorch: false, keep: true });
      log(run, TEXT.keep.dug, 'good');
      if (run.act) run.act.stop = Math.max(run.act.stop, CONFIG.fx.boxStop);
      return;
    }
    var nOpt = o.scorch ? 1 : CONFIG.relic.n + keepSum(run, 'boxPlus'), bc = boxCons(run, f, nOpt);   // 소모품 묶음이 나오면 도구 하나 자리를 차지해요
    run.boxOffer = { opts: boxOpts(run, nOpt - (bc ? 1 : 0), rng), scorch: !!o.scorch, quote: o.scorch ? TEXT.box.kwakScorch : pick(TEXT.box.kwak, rng) };
    if (bc) run.boxOffer.cons = bc;
    fx(run, { t: 'box', x: c.x, y: c.y, scorch: !!o.scorch });
    log(run, o.scorch ? TEXT.box.scorched : TEXT.box.dug, 'good');
    if (run.act) run.act.stop = Math.max(run.act.stop, CONFIG.fx.boxStop);
  }
  function addMoney(run, v) {   // 판 위에서 받은 돈은 오늘 주머니로(쓰러지면 절반을 잃어요). 하루가 끝난 뒤면 금고로
    if (run.d && (run.phase === 'mine' || run.phase === 'room')) { run.d.pocket += v; run.d.pocketLines.sold += v; curFloorRec(run).value += v; }
    else run.cash += v;
  }
  function boxPassValue(run) {
    var B = run.boxOffer; if (!B) return 0;
    if (!B.opts.length) return CONFIG.relic.junk;
    return Math.max.apply(null, B.opts.map(function (id) { return toolValue(run, id, 'site'); }));
  }
  // 연장함 고르기: i = 고른 도구(-1이면 곽 씨에게 넘기기). 칸이 가득이면 dropId(내려놓을 도구)를 함께 줘요
  function chooseBox(run, i, dropId) {
    var B = run.boxOffer; if (!B) return { ok: false };
    var money = 0, id = null;
    if (B.keep) { if (i === -1) log(run, TEXT.keep.left); else { id = B.keep; addKeep(run, id); } run.boxOffer = null; return { ok: true, id: id, keep: true, money: 0 }; }
    if (i === -1) { money = boxPassValue(run); addMoney(run, money); log(run, TEXT.box.passed.replace('{n}', fmt(money)), 'good'); }
    else if (B.cons && i === B.opts.length) {   // 소모품 묶음: 같은 것이 있으면 쌓이고, 없고 칸이 가득이면 하나를 내려놓아요
      if (!consumableFits(run, B.cons.id)) {
        if (!dropId) return { ok: false, full: true };
        if (CONS_BY_ID[dropId]) { if (!discardConsumable(run, dropId).ok) return { ok: false, full: true }; }
        else { if (!canRemove(run, dropId, true)) return { ok: false, full: true }; money = toolValue(run, dropId, 'site'); removeTool(run, dropId); addMoney(run, money); run.stats.sold++; log(run, TEXT.box.dropped.replace('{name}', josa(TOOL_BY_ID[dropId].name, '을', '를')).replace('{n}', fmt(money))); }
        if (!consumableFits(run, B.cons.id)) return { ok: false, full: true };
      }
      addConsumable(run, B.cons.id, B.cons.n, 'box'); id = B.cons.id;
      log(run, TEXT.cons.got.replace('{name}', CONS_BY_ID[id].name).replace('{n}', B.cons.n), 'good');
    }
    else {
      id = B.opts[i]; if (!id) return { ok: false };
      if (slotsUsed(run) >= slotsOf(run)) {
        if (dropId && CONS_BY_ID[dropId]) { if (!discardConsumable(run, dropId).ok) return { ok: false, full: true }; }   // 소모품을 내려놓으면 돈은 없어요
        else if (!dropId || !canRemove(run, dropId, true)) return { ok: false, full: true };
        else { money = toolValue(run, dropId, 'site'); removeTool(run, dropId); addMoney(run, money); run.stats.sold++;
        log(run, TEXT.box.dropped.replace('{name}', josa(TOOL_BY_ID[dropId].name, '을', '를')).replace('{n}', fmt(money))); }
      }
      addTool(run, id, 0); (run.boxed = run.boxed || {})[id] = true;   // 연장함에서 나온 옛 연장: 합치기 재료가 돼요
      log(run, TEXT.box.took.replace('{name}', josa(TOOL_BY_ID[id].name, '을', '를')), 'good');
    }
    run.boxOffer = null;
    return { ok: true, id: id, money: money, drop: dropId || null };
  }
  // 유물 챙기기: 체력과 촛불은 바로 바뀌어요
  function addKeep(run, id) {
    var k = KEEP_BY_ID[id]; (run.keeps = run.keeps || []).push(id); run.stats.keeps = (run.stats.keeps || 0) + 1;
    var d = run.d;
    if (d && k.hp) { d.hpMax = Math.max(1, d.hpMax + k.hp); d.hp = Math.max(1, Math.min(d.hpMax, d.hp + k.hp)); }
    if (d && k.candle) { d.candleMax += k.candle; d.candle = Math.max(1, d.candle + k.candle); }
    log(run, TEXT.keep.took.replace('{name}', josa(k.name, '을', '를')), 'good');
  }
  // ---------- 소모품(reviews/24, R128) ----------
  // run.consumables = [{ id, n }]: 한 가지가 도구 칸 하나를 차지하고 개수 제한 없이 쌓여요. 다 쓰면 칸이 비어요.
  // 칸 셈은 slotsUsed 한 곳에서 해요. 소모품 가지 수에서 consSlotFree(도구·유물에 적는 수, keepSum이 셈)만큼 빼요: '소모품 한 가지는 칸을 차지하지 않는' 도구는 consSlotFree: 1
  // 도구 신호: on_consumable_gain {id, n, source}, on_consumable_check {id, refuse}(refuse를 비우면 쓰게 해요), on_consumable_use {id, n, candle, hp, x, y}(효과 전에 고칠 수 있어요),
  //            on_consumable_used {id, n, result}(효과 뒤). n은 한 번에 줄어드는 개수
  var CONS_BY_ID = {}; CONSUMABLES.forEach(function (k) { CONS_BY_ID[k.id] = k; });
  function consList(run) { return run.consumables || (run.consumables = []); }   // 옛 저장에는 칸이 없어요
  function consEntry(run, id) { var L = consList(run); for (var i = 0; i < L.length; i++) if (L[i].id === id) return L[i]; return null; }
  function consumableCount(run, id) { var e = consEntry(run, id); return e ? e.n : 0; }
  function consumableTotal(run) { return consList(run).reduce(function (a, e) { return a + e.n; }, 0); }
  function consSlotsFor(run, kinds) { return Math.max(0, kinds - keepSum(run, 'consSlotFree')); }
  function consSlotsUsed(run) { return consSlotsFor(run, consList(run).length); }
  function slotsUsed(run) { return run.owned.length + consSlotsUsed(run); }   // 도구 칸에 든 것: 도구 + 소모품
  function consumableFits(run, id) { return !!consEntry(run, id) || run.owned.length + consSlotsFor(run, consList(run).length + 1) <= slotsOf(run); }
  // 넣기: 넣은 개수를 돌려줘요. 같은 것이 있으면 쌓이고, 없는데 칸이 가득이면 생기지 않아요(저절로 버리지 않아요)
  function addConsumable(run, id, n, source) {
    var k = CONS_BY_ID[id]; n = Math.floor(n || 0);
    if (!k || n <= 0) return 0;
    if (!consumableFits(run, id)) { log(run, TEXT.cons.noRoom.replace('{name}', josa(k.name, '을', '를'))); return 0; }
    var e = consEntry(run, id); if (!e) { e = { id: id, n: 0 }; consList(run).push(e); }
    e.n += n; run.stats.consGot = (run.stats.consGot || 0) + n;
    fx(run, { t: 'consGain', id: id, n: n });
    emit(run, 'on_consumable_gain', { id: id, n: n, source: source || '' });
    return n;
  }
  function takeConsumable(run, id, n) {
    var e = consEntry(run, id); if (!e) return 0;
    var k = Math.min(e.n, Math.max(0, n)); e.n -= k;
    if (e.n <= 0) consList(run).splice(consList(run).indexOf(e), 1);
    return k;
  }
  function discardConsumable(run, id) {   // 버리기: 그 칸을 통째로 비워요. 돈은 없어요
    var e = consEntry(run, id); if (!e) return { ok: false };
    var n = takeConsumable(run, id, e.n);
    log(run, TEXT.cons.dropped.replace('{name}', josa(CONS_BY_ID[id].name, '을', '를')));
    return { ok: true, n: n };
  }
  // 지도 조각이 그을 자리: 이 층의 지뢰 가운데 지금 보이는 정보로 지뢰라고 알 수 없는 것. 내가 X를 그어 둔 칸은 뒤로 미뤄요
  function mapTargets(run) {
    var f = run.d && run.d.floor; if (!f) return [];
    var D = deduce(f, { blur: mut(run, 'blur') });
    var T = f.cells.filter(function (c) { var i = idx(c); return c.haz === 'mine' && !c.removed && covered(c) && !c.faded && !(D.st[i] === 2 && !D.canT[i]); });
    var fresh = T.filter(function (c) { return c.mark !== 1; });
    return fresh.length ? fresh : T;
  }
  // 쓰기: 성냥은 target {x, y}(X 칸)가 있어야 해요. 멀면 옆까지 걸어가요. { ok, refused?, ... }
  function useConsumable(run, id, target) {
    var d = run.d, k = CONS_BY_ID[id];
    if (!k || !consEntry(run, id) || !d || !canAct(run) || d.embersOn) return { ok: false };
    var ev = { id: id, n: 1, refuse: '' }, spots = null, c = null;
    if (k.target === 'x') {
      if (!target) return { ok: false, needTarget: true };
      c = cellAt(d.floor, target.x, target.y);
      if (!c || !covered(c) || c.mark !== 1) { log(run, TEXT.ops.needX); return { ok: false, noX: true }; }
      ev.x = c.x; ev.y = c.y;
    } else if (id === 'bandage') { ev.hp = CONFIG.consumables.bandage; if (d.hp >= d.hpMax) ev.refuse = TEXT.cons.hpFull; }
    else if (id === 'stub') ev.candle = CONFIG.consumables.stub;
    else if (id === 'mapscrap') { spots = mapTargets(run); if (!spots.length) ev.refuse = TEXT.cons.mapNone; }
    emit(run, 'on_consumable_check', ev);
    if (ev.refuse) { log(run, ev.refuse); return { ok: false, refused: true }; }
    if (c && !approach(run, c.x, c.y).ok) { log(run, TEXT.ops.noPath); return { ok: false }; }
    emit(run, 'on_consumable_use', ev);
    var res = { ok: true, id: id };
    if (id === 'matchstick') {   // X 칸 동작(캐릭터 스킬)을 촛불 없이: d.freeX를 켜 두면 X 동작이 촛불 0으로 하고 끄고 가요
      d.freeX = { id: id, radius: ev.radius || 1 };   // ev.radius: 도구가 넓힌 주변(성냥 다발)
      var r = ignite(run, c.x, c.y), lit = !d.freeX;
      d.freeX = null;
      if (!r.ok || !lit) return { ok: false };
      res.mines = r.mines || 0;
    } else if (id === 'bandage') {
      var h0 = d.hp; d.hp = Math.min(d.hpMax, d.hp + Math.max(0, ev.hp || 0)); res.hp = d.hp - h0;
      if (res.hp) log(run, TEXT.cons.bandage.replace('{n}', res.hp), 'good');   // 체력이 가득할 때 쓴 붕대(응급 매듭)는 도구가 알려요
    } else if (id === 'stub') {
      res.candle = addCandle(run, Math.max(0, ev.candle || 0));
      log(run, TEXT.cons.stub.replace('{n}', res.candle), 'good');
    } else if (id === 'mapscrap') {
      var rng = rngFrom(hashSeed(run.seed, run.day, d.floor.depth, 0x4d415053, run.stats.consUsed || 0));
      c = spots[Math.floor(rng() * spots.length)];
      c.mark = 1; c.faded = 1; c.givenX = true; res.x = c.x; res.y = c.y;
      fx(run, { t: 'mapX', x: c.x, y: c.y });
      log(run, TEXT.cons.mapscrap, 'good');
    }
    res.n = takeConsumable(run, id, Math.max(1, ev.n || 1));
    run.stats.consUsed = (run.stats.consUsed || 0) + 1;
    fx(run, { t: 'consUse', id: id });
    emit(run, 'on_consumable_used', { id: id, n: res.n, result: res });
    return res;
  }
  // ---------- 누르는 도구와 정보 도구(reviews/23 3.5) ----------
  // 숫자로 확실한 칸: 안전한 칸, 보물이 확실한 칸, X를 아직 안 그은 지뢰가 확실한 칸(덩이 칸과 보이는 계단은 빼요). 안전등과 배짱 표가 써요
  var sureCache = { f: null, key: '', list: [] };
  function sureCells(run) {
    var d = run.d, f = d && d.floor; if (!f) return [];
    var key = (run.d.mutations || []).join(',') + '|' + f.cells.map(function (c) { return c.cover === 'open' ? 'o' : c.mark + (c.probe ? 'p' : '') + (c.fizzle ? 'z' : '') + (c.faded ? 'f' : ''); }).join('');
    if (sureCache.f === f && sureCache.key === key) return sureCache.list;
    var D = deduce(f, { blur: mut(run, 'blur') }), si = shownStair(f), out = [];
    for (var i = 0; i < N; i++) {
      var c = f.cells[i]; if (c.cover === 'open' || i === si || D.isC[i]) continue;
      if (D.st[i] === 1 || (D.st[i] === 2 && (!D.canM[i] || (!D.canT[i] && c.mark !== 1)))) out.push(i);
    }
    sureCache = { f: f, key: key, list: out };
    return out;
  }
  // 숫자 하나를 나눠 보기(보물 저울): 주변 8칸의 남은 지뢰, 보물(옛 연장함 포함), 큰 덩이 칸
  function scaleSplit(f, c) { var S = { m: 0, t: 0, k: 0 }; neighbors(f, c.x, c.y).forEach(function (n) { if (!liveHaz(n)) return; if (n.haz === 'mine') S.m++; else if (n.haz === 'treasure') S.t++; else if (n.haz === 'chunk') S.k++; }); return S; }
  // 주변 5×5에 묻힌 보물 수(수맥 추). 큰 덩이는 빼요
  function dowseCount(f, x, y) { var n = 0; for (var yy = y - 2; yy <= y + 2; yy++) for (var xx = x - 2; xx <= x + 2; xx++) { var c = cellAt(f, xx, yy); if (c && c.haz === 'treasure' && !c.removed) n++; } return n; }
  // 누르는 도구 쓰기: 도구의 active(target 'number' 숫자 칸 / 'cell' 아무 칸, cost 촛불), left(남은 횟수), use(ctx, 칸) → { ok, msg, label }
  function useTool(run, id, x, y) {
    var t = TOOL_BY_ID[id], d = run.d;
    if (!t || !t.active || !t.use || !owns(run, id) || !d || !canAct(run) || d.embersOn) return { ok: false };
    var f = d.floor, c = cellAt(f, x, y); if (!c) return { ok: false };
    if (t.left && t.left(run) <= 0) { log(run, t.active.spent); return { ok: false, spent: true }; }
    if (t.active.target === 'number' && !(c.cover === 'open' && !liveHaz(c) && !(c.chunk && f.chunk && !f.chunk.done) && numAt(f, c) > 0)) { log(run, t.active.need); return { ok: false, bad: true }; }
    var cost = t.active.cost || 0;
    if (d.candle < cost) { log(run, '촛불이 모자랍니다. ' + josa(t.name, '은', '는') + ' 촛불 ' + cost); return { ok: false, short: true }; }
    if (cost) spendCandle(run, cost);
    var r = t.use.call(t, toolCtx(run, t), c) || { ok: true };
    if (r.msg) log(run, r.msg, 'good');
    fx(run, { t: 'proc', id: id, icon: t.icon, label: r.label || t.short });
    fx(run, { t: 'probe', x: x, y: y });
    if (d.candle <= 0 && run.phase === 'mine') { beginAct(run, d.px, d.py); endAct(run); }   // 촛불이 다 타면 하루 끝
    return r;
  }
  // 옛 연장함 소모품 묶음: 고를 거리가 둘 이상인 연장함에서 boxChance로 하나가 붕대 2·몽당초 2, 드물게 지도 조각 1로 바뀌어요
  function boxCons(run, f, nOpt) {
    var C = CONFIG.consumables;
    if (!feat('consumables') || nOpt < 2) return null;
    var rng = rngFrom(hashSeed(run.seed, run.day, f.depth, 0x434f4e53));   // 도구 뽑기와 따로 굴려서 도구 후보는 그대로예요
    if (rng() >= C.boxChance) return null;
    var b = C.box[weightedIdx(rng, C.box.map(function (x) { return x.w; }))];
    return { id: b.id, n: b.n };
  }
  // ---------- 합친 도구 ----------
  function fusionsReady(run) {
    if (!feat('fusion') || run.tutorial) return [];   // 첫 판은 합치기 없음(reviews/16)
    if (CONFIG.relic.fuseNight === 'stamp' && !(run.payment && run.payment.ok && run.payment.idx && pays(run)[run.payment.idx - 1].day === run.day)) return [];   // 곽 씨는 도장 찍은 밤에만 와요
    if (CONFIG.relic.fuseMax && run.stats.fused >= CONFIG.relic.fuseMax) return [];
    return TOOLS.filter(function (t) { return t.fusion && (!t.sets || t.sets.indexOf(CONFIG.toolSet) >= 0) && run.owned.indexOf(t.id) < 0 && t.fusion.every(function (p) { return run.owned.indexOf(p) >= 0; }) && fuseSourceOk(run, t); }).map(function (t) { return t.id; });
  }
  // 재료 출처: 'box'면 재료 하나는 연장함에서 나온 옛 연장이어야 해요
  function fuseSourceOk(run, t) {
    return CONFIG.relic.fuseFrom !== 'box' || t.fusion.some(function (p) { return run.boxed && run.boxed[p]; });
  }
  function fuse(run, id) {
    if (run.phase !== 'shop' || !run.shop || (run.shop.fuse || []).indexOf(id) < 0) return { ok: false };
    var t = TOOL_BY_ID[id], paid = t.fusion.reduce(function (a, p) { return a + (run.paidFor[p] || 0); }, 0);
    t.fusion.forEach(function (p) { removeTool(run, p); });
    addTool(run, id, paid); run.stats.fused++;
    log(run, TEXT.fuse.done.replace('{a}', josa(TOOL_BY_ID[t.fusion[0]].name, '과', '와')).replace('{b}', josa(TOOL_BY_ID[t.fusion[1]].name, '을', '를')).replace('{name}', josa(t.name, '을', '를')), 'good');
    run.shop.fuse = fusionsReady(run);
    return { ok: true };
  }
  function reroll(run) {
    if (run.phase !== 'shop' || run.cash < rerollPrice(run)) return { ok: false };
    run.cash -= rerollPrice(run); run.shop.rerolls++;
    var oldN = run.shop.nTools || CONFIG.shop.tools, n = shopToolCount(run), S = run.shop;
    var fresh = pickStock(run, n, 0, false, rngFrom(hashSeed(run.seed, run.day, 0x53484f50, S.rerolls)));
    var rest = S.stock.slice(oldN), sold = {};   // 도구 자리 뒤의 물건(v2.1 소모품)은 그대로 두고 자리 번호만 옮겨요
    rest.forEach(function (id, k) { if (S.sold[oldN + k]) sold[n + k] = true; });
    S.stock = fresh.slice(0, n); while (S.stock.length < n) S.stock.push(null);
    S.stock = S.stock.concat(rest); S.sold = sold; S.nTools = n;
    return { ok: true };
  }
  function nextDay(run) {
    if (run.phase !== 'shop' || backLive(run)) return { ok: false };   // 평상 판이 진행 중이면 끝내고 가요(돈이 걸린 채 남지 않게)
    run.day++;
    run.shop = null; run.d = null;
    prepareDay(run);
    return { ok: true };
  }

  // ---------- 도 씨 평상의 노름판(R167~R171, reviews/29) ----------
  // 밤 상점에서 하룻밤 한 판. 놀이·봉투 자리·부러진 성냥·나무 패는 모두 시드 + 날 + 용도로 정해져서, 같은 시드면 같은 밤에 같은 결과예요.
  // 판 상태는 run.backRoom(JSON)에 두어 이어하기가 그대로 돼요. day가 오늘이 아니면 지난밤 것이라 새 판으로 봐요
  var BACK = 0x4241434b;
  function backRng(run, k, n) { return rngFrom(hashSeed(run.seed, run.day, BACK, k, n || 0)); }
  function backToday(run) { var B = run.backRoom; return B && B.day === run.day ? B : null; }
  function backLive(run) { var B = backToday(run); return !!(B && B.stake && !B.done); }
  function backGame(run) {
    var B = backToday(run); if (B && B.game) return B.game;
    var G = CONFIG.backRoom.games; return G[Math.floor(backRng(run, 0)() * G.length)];
  }
  function backOpen(run) { return !!((feat('backRoom') || run.practice) && run.phase === 'shop' && !run.tutorial); }   // 첫 계약 안내 판에서는 닫아요. 도장 찍은 밤도 열려요. practice: 타이틀 임시 단추의 연습 판(저장하지 않음)
  function backInfo(run) {
    var B = backToday(run);
    return { open: backOpen(run), game: backGame(run), state: B && B.stake ? B : null, live: backLive(run), done: !!(B && B.done), sign: owns(run, 'dosign') };
  }
  // 판돈 단추: 보통은 100·200·400 가운데 하나(금고가 모자라면 못 누름). 도 씨 단골 패가 있으면 누를 때마다 더하고 금고에서 멈춰요
  function backStakeAdd(run, cur, add) {
    if (CONFIG.backRoom.stakes.indexOf(add) < 0) return cur || 0;
    if (owns(run, 'dosign')) return Math.min(Math.max(0, run.cash), (cur || 0) + add);
    return add <= run.cash ? add : cur || 0;
  }
  function backStakeOk(run, stake) {
    stake = Math.floor(stake || 0);
    if (stake <= 0 || stake > run.cash) return false;
    return owns(run, 'dosign') || CONFIG.backRoom.stakes.indexOf(stake) >= 0;
  }
  function backCard(run, k) { return 1 + Math.floor(backRng(run, 3, k)() * CONFIG.backRoom.bj.top); }
  function bjSum(B) { return B.cards.reduce(function (a, c) { return a + c; }, 0); }
  function bjMult(sum) { var J = CONFIG.backRoom.bj; return sum > J.bust ? 0 : J.pay[sum] != null ? J.pay[sum] : sum < 17 ? J.low : 0; }
  function backStart(run, stake) {
    if (!backOpen(run) || backLive(run) || (backToday(run) && backToday(run).done) || !backStakeOk(run, stake)) return { ok: false };
    var game = backGame(run), B = { day: run.day, game: game, stake: Math.floor(stake), done: false, mult: null, payout: null, talk: game, step: 0 };
    if (game === 'env') { B.layout = shuffle(CONFIG.backRoom.env.slice(), backRng(run, 1)); B.pick = null; }
    if (game === 'match') { B.burnt = Math.floor(backRng(run, 2)() * CONFIG.backRoom.match.n); B.brokeAt = Math.floor(backRng(run, 4)() * CONFIG.backRoom.match.n); B.drawn = []; }   // burnt: 주먹 안 부러진 성냥 자리(이름은 이어하기 때문에 그대로), brokeAt: 손바닥에서 부러뜨린 자리(연출만)
    if (game === 'bj') { B.cards = []; for (var i = 0; i < CONFIG.backRoom.bj.start; i++) B.cards.push(backCard(run, i)); }
    run.cash -= B.stake; run.backRoom = B;
    return { ok: true, state: B };
  }
  function backFinish(run, B, mult, talk) {
    B.mult = mult; B.payout = Math.floor(B.stake * mult + 1e-6); B.done = true; B.step++;
    B.talk = talk || (mult === 0 ? 'lose' : mult < 1 ? 'part' : mult === 1 ? 'even' : mult >= 3 ? 'big' : 'win');
    run.cash += B.payout;
    var st = run.stats || (run.stats = {}); st.backPlays = (st.backPlays || 0) + 1; st.backNet = (st.backNet || 0) + B.payout - B.stake;
    var L = TEXT.backRoom.log;
    log(run, (B.payout ? L.win : L.lose).replace('{s을}', numJosa(B.stake, '을', '를')).replace('{s}', fmt(B.stake)).replace('{n}', fmt(B.payout)), B.payout > B.stake ? 'good' : B.payout < B.stake ? 'bad' : '');
    return { ok: true, done: true, mult: mult, payout: B.payout, state: B };
  }
  function backEnvPick(run, i) {
    var B = backToday(run); if (!B || B.game !== 'env' || B.done || !B.stake || !(i >= 0 && i < B.layout.length)) return { ok: false };
    B.pick = i; var m = B.layout[i];
    return backFinish(run, B, m, m === 0 ? 'loseEnv' : null);
  }
  function backMatchDraw(run, i) {
    var B = backToday(run), M = CONFIG.backRoom.match;
    if (!B || B.game !== 'match' || B.done || !B.stake || !(i >= 0 && i < M.n) || B.drawn.indexOf(i) >= 0) return { ok: false };
    B.drawn.push(i); B.step++;
    if (i === B.burnt) return backFinish(run, B, 0, 'loseMatch');
    if (B.drawn.length >= M.ladder.length) return backFinish(run, B, M.ladder[M.ladder.length - 1]);   // 넷째까지 성하면 끝
    B.talk = 'safe';
    return { ok: true, done: false, safe: true, state: B };
  }
  function backMatchTake(run) {
    var B = backToday(run); if (!B || B.game !== 'match' || B.done || !B.stake || !B.drawn.length) return { ok: false };
    var r = backFinish(run, B, CONFIG.backRoom.match.ladder[B.drawn.length - 1]);
    if (B.mult < 3) B.talk = 'take';
    return r;
  }
  function backMatchMult(B) { var L = CONFIG.backRoom.match.ladder; return B && B.drawn && B.drawn.length ? L[Math.min(L.length, B.drawn.length) - 1] : 0; }
  function backBjHit(run) {
    var B = backToday(run); if (!B || B.game !== 'bj' || B.done || !B.stake) return { ok: false };
    B.cards.push(backCard(run, B.cards.length)); B.step++;
    if (bjSum(B) > CONFIG.backRoom.bj.bust) return backFinish(run, B, 0, 'loseBj');
    if (bjSum(B) === CONFIG.backRoom.bj.bust) return backFinish(run, B, bjMult(bjSum(B)));   // 21이면 더 받을 까닭이 없어 바로 멈춰요
    B.talk = 'hit';
    return { ok: true, done: false, state: B };
  }
  function backBjStand(run) {
    var B = backToday(run); if (!B || B.game !== 'bj' || B.done || !B.stake) return { ok: false };
    return backFinish(run, B, bjMult(bjSum(B)));
  }
  // 도 씨 말 한 줄: 상황(talk) 가운데 하나를 시드·날·걸음으로 골라요. 노름꾼 계약이면 노름꾼 줄이 있는 상황은 그 줄로
  function backLine(run, talk) {
    var T = TEXT.backRoom, G = run.char === 'gambler' ? T.gambler : null, lose = /^lose/.test(talk);
    var pool = (G && (G[talk] || (lose && G.lose))) || T.talk[talk] || (lose && T.talk.lose);
    if (!pool || !pool.length) return '';
    var B = backToday(run), k = 0; for (var i = 0; i < talk.length; i++) k = (k * 31 + talk.charCodeAt(i)) | 0;
    return pool[Math.floor(backRng(run, 9, (k ^ ((B && B.step) || 0) * 7919) >>> 0)() * pool.length)];
  }
  function numJosa(n, withB, noB) { var d = Math.abs(Math.floor(n)) % 10; return fmt(n) + ([2, 4, 5, 9].indexOf(d) >= 0 ? noB : withB); }   // 숫자 끝소리에 맞는 조사(0은 십·백·천으로 읽어 받침)
  function backResultText(run) {
    var B = backToday(run); if (!B || !B.done) return '';
    var R = TEXT.backRoom.result, t;
    if (B.game === 'env') t = B.mult === 0 ? R.envLose : B.mult === 1 ? R.envEven : R.envWin;
    else if (B.game === 'match') t = B.mult === 0 ? R.matchLose : B.drawn.length >= CONFIG.backRoom.match.ladder.length ? R.matchAll : R.matchTake;
    else t = B.mult === 0 ? R.bjBust : R.bjStand;
    var face = B.game === 'env' ? TEXT.backRoom.games.env.faces[CONFIG.backRoom.env.indexOf(B.mult)] : '';
    return t.replace('{face}', face).replace('{n이}', numJosa(B.payout, '이', '가')).replace('{s이}', numJosa(B.stake, '이', '가')).replace('{s을}', numJosa(B.stake, '을', '를'))
      .replace('{k}', B.drawn ? B.drawn.length : 0).replace('{sum}', B.cards ? bjSum(B) : 0);
  }
  // 디버그(개발 서버 화면 점검용): 오늘 놀이를 정해 새로 열어요
  function debugBackGame(run, game) { if (CONFIG.backRoom.games.indexOf(game) < 0) return false; run.backRoom = { day: run.day, game: game }; return true; }

  // ---------- 디버그 ----------
  function debugFillCandle(run) { if (run.d) { run.d.candle = run.d.candleMax; run.d.embersOn = false; run.d.embers = 0; run.d.embersGiven = false; run.d.lowWarned = false; } }
  function debugEndDay(run) { if (run.phase === 'mine' || run.phase === 'room') { if (run.phase === 'room') { run.room = null; run.phase = 'mine'; } endDay(run, 'return'); } }
  // 오늘을 바로 끝내고(주머니 그대로) 정산·납부까지 처리한 뒤 다음 날 게시판으로
  function debugSkipDay(run) {
    if ((run.phase === 'deed' || run.phase === 'gift') && !run.giftDone) chooseGift(run, 0);
    if (run.phase === 'deed' || run.phase === 'board' || run.phase === 'ready' || run.phase === 'gift') startDay(run);
    if (run.phase === 'mine' || run.phase === 'room') debugEndDay(run);
    if (run.phase === 'settle') afterSettle(run);
    if (run.phase === 'payment') afterPayment(run);
    if (run.phase === 'gift') chooseGift(run, -1);
    if (run.phase === 'shop') nextDay(run);
    return run.phase;
  }

  return {
    W: W, H: H, newRun: newRun, prepareDay: prepareDay, chooseOrder: chooseOrder, startDay: startDay,
    move: move, hit: hit, mark: mark, chord: chord, chordInfo: chordInfo, rateText: rateText, stampNames: stampNames, payments: pays, applyPreset: applyPreset, poolList: poolList, toolPool: toolPool, toolStageOf: toolStageOf, poolStageFor: poolStageFor, stageCount: stageCount,
    dailySeed: function (dateStr) { var p = String(dateStr).split('-').map(Number); return hashSeed(p[0] || 0, p[1] || 0, p[2] || 0, 0xDA11) % SEED_MAX; }, probe: probe, ignite: ignite, useCons: useCons, travelTo: travelTo, approach: approach,
    onStair: onStair, descend: descend, travelCost: travelCost, shopToolCount: shopToolCount, descendCost: descendCost, moveTool: moveTool, mimicTarget: mimicTarget, emptySlots: emptySlots, shopToolCount: shopToolCount, springChoose: springChoose, merchantService: merchantService, leaveRoom: leaveRoom,
    returnUp: returnUp, afterSettle: afterSettle, afterPayment: afterPayment, buy: buy, sellBack: sellBack, sellPrice: sellPrice, reroll: reroll,
    slotsOf: slotsOf, slotsUsed: slotsUsed, CONS_BY_ID: CONS_BY_ID, CONSUMABLES: CONSUMABLES, addConsumable: addConsumable, consumableCount: consumableCount, consumableTotal: consumableTotal,
    consumableFits: consumableFits, useConsumable: useConsumable, useTool: useTool, sureCells: sureCells, scaleSplit: scaleSplit, dowseCount: dowseCount, discardConsumable: discardConsumable, mapTargets: mapTargets, toolValue: toolValue, canRemove: canRemove, chooseBox: chooseBox, boxPassValue: boxPassValue, fuse: fuse, fusionsReady: fusionsReady,
    loanInfo: loanInfo, takeLoan: takeLoan, payNow: payNow,
    nextDay: nextDay, priceOf: priceOf, rerollPrice: rerollPrice, servicePrice: servicePrice, stage: stage, orderPocket: orderPocket, goalInfo: goalInfo, nextPayment: nextPayment, paymentFor: paymentFor,
    deduce: deduce, numAt: numAt, cellAt: cellAt, neighbors: neighbors, orthN: orthN, diagN: diagN, cheb: cheb, liveHaz: liveHaz, idx: idx,
    genFloor: genFloor, usefulCount: usefulCount, checkRule: checkRule, checkFloor: checkFloor, isSolvable: isSolvable, startChainSize: startChainSize, tallyRow: tallyRow, remaining: remaining, shownStair: shownStair, forkOptions: forkOptions,
    gradePen: gradePen, consHoard: consHoard, hashSeed: hashSeed, rngFrom: rngFrom, fmt: fmt, josa: josa, streakMult: streakMult, streakCapIdx: streakCapIdx, hitCost: hitCost, oCost: oCost, crewWage: crewWage, tutorialHeal: tutorialHeal, igniteCost: igniteCost,
    isBorder: isBorder, owns: owns, mut: mut, gang: gang, canAct: canAct,
    propagated: propagated, toGift: toGift, chooseGift: chooseGift, floorEstimate: floorEstimate, placeGraffiti: placeGraffiti, floorFromMap: floorFromMap, tutorialFloor: tutorialFloor, walkable: walkable, TUT_TEST: TUT_TEST, planRun: planRun,
    TOOL_BY_ID: TOOL_BY_ID, KEEP_BY_ID: KEEP_BY_ID, seedCode: seedCode, parseSeed: parseSeed, randomSeed: randomSeed, continueEndless: continueEndless, payOffInfo: payOffInfo, payOff: payOff, endlessMines: endlessMines, KEEPSAKES: KEEPSAKES, keepSum: keepSum, ORDER_BY_ID: ORDER_BY_ID, CHAR_BY_ID: CHAR_BY_ID, charOf: charOf, innate: innate, debugFillCandle: debugFillCandle, debugEndDay: debugEndDay, debugSkipDay: debugSkipDay,
    toolBadge: toolBadge,
    backInfo: backInfo, backStakeAdd: backStakeAdd, backStakeOk: backStakeOk, backStart: backStart, backEnvPick: backEnvPick, backMatchDraw: backMatchDraw, backMatchTake: backMatchTake, backMatchMult: backMatchMult,
    backBjHit: backBjHit, backBjStand: backBjStand, bjSum: bjSum, bjMult: bjMult, backLine: backLine, backResultText: backResultText, numJosa: numJosa, debugBackGame: debugBackGame
  };
})();

export { PRESETS, Core, CONFIG, TOOLS, CONSUMABLES, CHARACTERS, RULES, RULE_IDS, CHUNK_RULES, GANG, ORDERS, MUTATIONS, MUTATION_IDS, TUTORIAL_MUT8, TEXT, TUTORIAL, TREASURE_NAMES };

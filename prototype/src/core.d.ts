// 규칙 모듈(core.js)의 타입 선언이에요.
// 지금은 자주 쓰는 모양(칸, 층, 하루, 한 판)과 바깥에서 부르는 함수만 적었고, 나머지 필드는 느슨하게 열어 뒀어요.
// 여기를 하나씩 좁혀 가면 TypeScript 쪽(봇, 테스트, 앞으로의 코드)이 그만큼 검사를 받아요.

export type RuleId = 'plain' | 'pair' | 'lonely' | 'rows' | 'tally' | 'minepair' | 'border' | 'cols' | 'diag' | 'trio' | 'band';
export type Phase = 'deed' | 'gift' | 'board' | 'ready' | 'mine' | 'room' | 'settle' | 'payment' | 'shop' | 'final';

/** 판의 한 칸 */
export interface Cell {
  x: number;
  y: number;
  /** 'mine' | 'treasure' | 빈 값. 봇은 행동 결정에 이 값을 읽지 않아요 */
  haz?: 'mine' | 'treasure' | null | '' | false;
  cover?: string;
  stair?: boolean;
  /** 분필 표시: 0 없음, 1 X, 2 O */
  mark?: number;
  tier?: number;
  [k: string]: any;
}

/** 한 층 */
export interface Floor {
  depth: number;
  rule: RuleId;
  cells: Cell[];
  stair: (Cell & { blocked?: boolean }) | null;
  /** 세로줄 광맥: 보물이 있는 세로줄 셋(왼쪽부터, 0부터 센 열 번호) */
  treasureCols?: number[];
  /** 대각선 광맥: 대각선으로 붙은 보물 짝(칸 번호 y*W+x 둘씩) */
  diagPairs?: [number, number][];
  /** 무리 광맥: 셋 묶음(칸 번호 셋씩) */
  groups?: [number, number, number][];
  /** 금 띠 광맥: 보물 주변 8칸 가운데 보물이 아닌 칸(지뢰가 없는 띠, 칸 번호) */
  band?: number[];
  [k: string]: any;
}

/** 오늘(광산 안에 있는 동안)의 상태 */
export interface DayState {
  floor: Floor;
  candle: number;
  candleMax: number;
  hp: number;
  pocket: number;
  streak: number;
  embers: number;
  embersOn: boolean;
  probes: number;
  px: number;
  py: number;
  [k: string]: any;
}

/** 한 판(15일) */
export interface Run {
  seed: number;
  day: number;
  phase: Phase;
  cash: number;
  stamps: number;
  tutorial?: boolean;
  d: DayState;
  owned: string[];
  /** 소모품(옛 저장에는 없을 수 있어요) */
  consumables?: ConsumableStack[];
  giftOpts: string[];
  mutationPlan: Record<number, string[]>;
  plan: { gang: (string | null)[]; orders: string[][]; firstRule: (string | null)[]; [k: string]: any };
  order: { id: string; prog: number; done: boolean; failed: boolean; [k: string]: any } | null;
  history: DayHistory[];
  record?: boolean;
  /** 판 내내 남는 도구 상태(ctx.keep). run.toolState는 날마다 비워져요 */
  toolRun?: Record<string, Record<string, any>>;
  /** 도 씨 평상의 판(밤 상점, 하룻밤 한 판) */
  backRoom?: BackRoomState | { day: number; game: BackGame; [k: string]: any } | null;
  [k: string]: any;
}

export interface ActResult { ok: boolean; [k: string]: any }

/** 소모품 id(reviews/24). 도구·유물 id와 겹치지 않아요 */
export type ConsumableId = 'matchstick' | 'bandage' | 'stub' | 'mapscrap';
/** 소모품 표 한 줄. target 'x'면 쓸 때 X 칸을 골라요 */
export interface ConsumableDef { id: ConsumableId; name: string; desc: string; icon: string; target?: 'x' }
/** 가진 소모품 한 칸(run.consumables). 한 가지가 도구 칸 하나, 개수 제한 없음 */
export interface ConsumableStack { id: ConsumableId | string; n: number }
/** useConsumable 결과. refused: 쓸 수 없어서 그대로 둠(체력 가득, 모르는 지뢰 없음 등) */
export interface ConsumableUseResult {
  ok: boolean; id?: string; n?: number; refused?: boolean; needTarget?: boolean; noX?: boolean;
  mines?: number; hp?: number; candle?: number; x?: number; y?: number;
}
/** 도구 신호에 오는 값(도구 hooks에서 고쳐 효과를 바꿔요) */
export interface ConsumableEvent { id: string; n: number; refuse?: string; candle?: number; hp?: number; x?: number; y?: number; source?: string; result?: ConsumableUseResult }

/** 기록 장치(newRun의 record)가 하루에 세는 것. 치기·발파 직전 칸을 화면에 보이는 정보로 가른 결과예요 */
export interface DayRecord {
  safe: number; knownT: number; knownM: number; bet: number; unknown: number;
  blastSure: number; blastBet: number; marks: number; probes: number; chords: number;
}

/** 하루를 마친 기록 한 줄 */
export interface DayHistory {
  day: number; income: number; gross: number; collapsed: boolean; depth: number;
  reason: 'return' | 'collapse' | 'candle' | string; candleLeft: number;
  rec: DayRecord | null;
  [k: string]: any;
}

export interface CoreApi {
  W: number;
  H: number;
  newRun(seed: number, opts?: { tutorial?: boolean; record?: boolean; grade?: number; daily?: string | null; char?: string; poolStage?: number | null }): Run;   // poolStage: 도구 풀 단계(R157). 없으면 모두
  startDay(run: Run): void;
  genFloor(spec: { depth: number; rule: RuleId | string; sx: number; sy: number; seed: number; twin?: boolean; chunk?: unknown }): Floor;
  cellAt(f: Floor, x: number, y: number): Cell;
  neighbors(f: Floor, x: number, y: number): Cell[];
  diagN(f: Floor, x: number, y: number): Cell[];
  numAt(f: Floor, c: Cell): number;
  deduce(f: Floor, opt?: unknown): { safe: number[]; [k: string]: any };
  /** 층에 남은(없어지지 않은) 보물·지뢰 수 */
  remaining(f: Floor): { t: number; m: number };
  /** 프리셋 바꾸기: 'v21'(2차 기획 v2.1) / 'v22'(재미 보고서, 기본) */
  applyPreset(name: 'v21' | 'v22' | string): boolean;
  /** 주변 한꺼번에 열기: 서 있는 숫자 칸에서 */
  chord(run: Run, x: number, y: number): ActResult;
  /** 처음부터 보이는 계단 칸 번호, 없으면 -1 */
  shownStair(f: Floor): number;
  hashSeed(...parts: number[]): number;
  hit(run: Run, x: number, y: number): ActResult;
  mark(run: Run, x: number, y: number, to?: number): { ok: boolean; mark?: number; faded?: boolean; given?: boolean };
  probe(run: Run, x: number, y: number): unknown;
  /** byTool: 도구가 예약한 발파(화약 장갑). 옆 칸이 아니어도, 촛불이 0이어도 터져요 */
  ignite(run: Run, x: number, y: number, free?: boolean, byTool?: boolean): ActResult;
  /** 도구 그림 오른쪽 아래 숫자(쌓기 도구). 없으면 '' */
  toolBadge(run: Run, id: string): string;
  /** 도구 칸 수(넓은 연장 띠 포함) */
  slotsOf(run: Run): number;
  /** 도구 칸에 든 것: 도구 + 소모품 칸(소모품 칸 셈은 여기 한 곳) */
  slotsUsed(run: Run): number;
  CONSUMABLES: ConsumableDef[];
  CONS_BY_ID: Record<string, ConsumableDef>;
  /** 소모품 넣기. 넣은 개수를 돌려줘요(같은 것이 없고 칸이 가득이면 0) */
  addConsumable(run: Run, id: ConsumableId | string, n: number, source?: string): number;
  consumableCount(run: Run, id: ConsumableId | string): number;
  consumableTotal(run: Run): number;
  /** 이 소모품을 하나 더 받을 자리가 있는지(같은 것이 있으면 늘 있음) */
  consumableFits(run: Run, id: ConsumableId | string): boolean;
  /** 소모품 쓰기. 성냥은 target(X 칸)이 있어야 해요 */
  useConsumable(run: Run, id: ConsumableId | string, target?: { x: number; y: number }): ConsumableUseResult;
  /** 소모품 한 칸을 통째로 버려요(돈 없음) */
  discardConsumable(run: Run, id: ConsumableId | string): { ok: boolean; n?: number };
  /** 지도 조각이 바랜 X를 그을 수 있는 지뢰 칸 */
  mapTargets(run: Run): Cell[];
  /** 이번에 계단으로 depth층에 내려가면 드는 촛불(계단 표처럼 도구가 바꾼 값, 상태는 그대로) */
  descendCost(run: Run, depth: number): number;
  /** 도구 자리 바꾸기(run.owned 순서). to가 도구 수 이상이면 맨 뒤로 */
  moveTool(run: Run, from: number, to: number): ActResult;
  /** 본뜬 연장이 베끼는 도구(바로 오른쪽 칸), 없으면 null */
  mimicTarget(run: Run): string | null;
  /** 빈 도구 칸 수(빈 칸 부적은 제 자리도 셈). 소모품은 칸을 차지해요 */
  emptySlots(run: Run): number;
  /** 오늘 밤 상점 도구 진열 수(진열대 +1) */
  shopToolCount(run: Run): number;
  /** 누르는 도구(보물 저울, 수맥 추) 쓰기. bad: 고를 수 없는 칸, spent: 남은 횟수 없음, short: 촛불 모자람 */
  useTool(run: Run, id: string, x: number, y: number): { ok: boolean; msg?: string; label?: string; bad?: boolean; spent?: boolean; short?: boolean; [k: string]: any };
  /** 숫자로 확실한 칸 번호(안전, 보물 확실, X 없는 지뢰 확실). 안전등과 배짱 표 */
  sureCells(run: Run): number[];
  /** 숫자 하나의 주변: 남은 지뢰 m, 보물 t, 큰 덩이 칸 k */
  scaleSplit(f: Floor, c: Cell): { m: number; t: number; k: number };
  /** 주변 5×5에 묻힌 보물 수 */
  dowseCount(f: Floor, x: number, y: number): number;
  /** 도 씨 평상(밤 상점): 열렸는지, 오늘 놀이, 오늘 판 상태(건 판만), 진행 중인지, 오늘 끝났는지, 도 씨 단골 패가 있는지 */
  backInfo(run: Run): { open: boolean; game: BackGame; state: BackRoomState | null; live: boolean; done: boolean; sign: boolean };
  /** 판돈 단추를 눌렀을 때의 새 판돈. 보통은 그 값 하나, 단골 패가 있으면 더하고 금고에서 멈춰요 */
  backStakeAdd(run: Run, cur: number, add: number): number;
  backStakeOk(run: Run, stake: number): boolean;
  /** 판돈을 금고에서 빼고 오늘 놀이를 시작해요(스물하나는 두 장을 받아 둠) */
  backStart(run: Run, stake: number): BackResult;
  backEnvPick(run: Run, i: number): BackResult;
  backMatchDraw(run: Run, i: number): BackResult;
  backMatchTake(run: Run): BackResult;
  /** 지금 챙기면 받는 배수(아직 안 뽑았으면 0) */
  backMatchMult(state: BackRoomState | null): number;
  backBjHit(run: Run): BackResult;
  backBjStand(run: Run): BackResult;
  bjSum(state: BackRoomState): number;
  /** 멈춘 합의 배수(22 이상 0) */
  bjMult(sum: number): number;
  /** 도 씨 말 한 줄(상황 이름: open, poor, env, safe, win, lose …) */
  backLine(run: Run, talk: string): string;
  /** 끝난 판의 결과 한 줄(합니다체), 끝나지 않았으면 '' */
  backResultText(run: Run): string;
  /** 숫자 + 끝소리에 맞는 조사 */
  numJosa(n: number, withB: string, noB: string): string;
  /** 디버그: 오늘 놀이를 정해 새로 열기 */
  debugBackGame(run: Run, game: BackGame): boolean;
  [k: string]: any;
}

/** 도 씨 평상 놀이: 봉투 야바위, 성냥개비 뽑기, 스물하나 */
export type BackGame = 'env' | 'match' | 'bj';
/** 도 씨 평상 한 판(run.backRoom). day가 오늘이 아니면 지난밤 판이에요 */
export interface BackRoomState {
  day: number; game: BackGame; stake: number; done: boolean;
  /** 끝난 판의 배수와 받은 돈(소수는 버림) */
  mult: number | null; payout: number | null;
  /** 도 씨가 할 말의 상황 이름, 걸음 수(말 고르기에 씀) */
  talk: string; step: number;
  /** 봉투 야바위: 자리마다 배수(0, 1, 3), 고른 자리 */
  layout?: number[]; pick?: number | null;
  /** 성냥개비 뽑기: 주먹 안 부러진 성냥 자리(burnt), 손바닥에서 부러뜨린 자리(연출만, 옛 저장에는 없음), 뽑은 자리 차례 */
  burnt?: number; brokeAt?: number; drawn?: number[];
  /** 스물하나: 받은 나무 패 */
  cards?: number[];
}
export interface BackResult { ok: boolean; done?: boolean; safe?: boolean; mult?: number; payout?: number; state?: BackRoomState }

export declare const Core: CoreApi;
export declare const PRESETS: Record<string, { config: Record<string, any>; text: Record<string, string> }>;
export declare const CONFIG: any;
export declare const TOOLS: any[];
export declare const CONSUMABLES: ConsumableDef[];
export declare const RULES: Record<string, any>;
export declare const RULE_IDS: RuleId[];
export declare const CHUNK_RULES: RuleId[];
export declare const GANG: any[];
export declare const ORDERS: any[];
export declare const MUTATIONS: Record<string, any>;
export declare const MUTATION_IDS: string[];
export declare const TUTORIAL_MUT8: string;
export declare const TEXT: any;
export declare const TUTORIAL: any;
export declare const TREASURE_NAMES: Record<number, string>;
export declare const CHARACTERS: any[];

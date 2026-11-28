import { describe, it, expect } from 'vitest';
import { load } from '../bot/bot.js';

const env = load();
const { Core, CONFIG } = env;
function check(cond: unknown, msg: string) { expect.soft(!!cond, msg).toBe(true); }

// 도구 풀 단계(R157): 찍어 본 가장 많은 도장 수만큼 단계가 열리고, 판 안의 진열·도장 선물·연장함은 열린 단계에서만 나와요
describe('도구 풀 단계', () => {
  it('단계 표가 풀을 빠짐없이 한 번씩 나눠요', () => {
    Core.applyPreset('v22');
    const pool = Core.toolPool().map((t: any) => t.id), all = CONFIG.toolStages.flat();
    check(all.length === pool.length, 'every tool has exactly one stage: ' + all.length + ' vs ' + pool.length);
    check(pool.every((id: string) => all.includes(id)), 'no tool left out');
    check(new Set(all).size === all.length, 'no duplicates');
    check(CONFIG.toolStages.length === 6, 'start + five stamps');
    check([0, 1, 2, 3, 4, 5, 9].map((n) => Core.poolStageFor(n)).join() === '0,1,2,3,4,5,5', 'stamps to stage');
  });
  it('0단계 판은 진열에 0단계 도구만, 단계가 없는 판은 모두', () => {
    Core.applyPreset('v22');
    const seen = new Set<string>();
    for (let s = 0; s < 30; s++) {
      const r: any = Core.newRun(7100 + s, { poolStage: 0 });
      check(Core.toolPool(r).length === CONFIG.toolStages[0].length, 'stage 0 pool size');
      Core.startDay(r); Core.debugEndDay(r); Core.afterSettle(r);
      for (let k = 0; k < 3 && r.shop; k++) { r.shop.stock.forEach((id: string) => id && seen.add(id)); r.cash = 1e5; Core.reroll(r); }
    }
    check(seen.size > 5, 'shops were opened: ' + seen.size);
    check([...seen].every((id) => Core.toolStageOf(id) === 0), 'only stage-0 tools in stage-0 shops: ' + [...seen].filter((id) => Core.toolStageOf(id) > 0).join());
    const full: any = Core.newRun(7200);
    check(full.poolStage == null && Core.toolPool(full).length === Core.toolPool().length, 'no stage means the whole pool');
    const mid: any = Core.newRun(7201, { poolStage: 2 });
    check(Core.toolPool(mid).length === CONFIG.toolStages.slice(0, 3).flat().length, 'stage 2 pool = first three groups');
  });
});

import { describe, it, expect } from 'vitest';
import { load } from '../bot/bot.js';

const env = load();
const { Core, CONFIG } = env;
function check(cond: unknown, msg: string) { expect.soft(!!cond, msg).toBe(true); }

describe('미리 다 갚기와 잠긴 X', () => {
  it('금고가 남은 도장 값을 모두 덮을 때만 밤에 한꺼번에 찍고 끝내요', () => {
    Core.applyPreset('v22');
    const r: any = Core.newRun(9201);
    Core.startDay(r);
    r.phase = 'shop'; r.day = 9; r.stamps = 3;
    const rest = Core.payments(r).slice(3).reduce((a: number, p: any) => a + p.amount, 0);
    r.cash = rest - 1;
    let I = Core.payOffInfo(r);
    check(I && !I.ok && I.total === rest && I.count === 2 && I.daysLeft === CONFIG.days - 9, 'short by one: shown as not ready');
    check(!Core.payOff(r).ok && r.phase === 'shop', 'cannot pay off when short');
    r.cash = rest + 500;
    check(Core.payOff(r).ok, 'pay off');
    check(r.phase === 'final' && r.final.success && r.final.score === 500 && r.final.early.daysLeft === CONFIG.days - 9, 'run ends as a win, leftover is the score');
    check(r.stamps === Core.payments(r).length && Core.payments(r).every((p: any) => p.day <= 9), 'every stamp counted as paid today');
    check(Core.continueEndless(r).ok, 'can go on into the endless mine');
    const P = Core.payments(r);
    check(P[P.length - 1].endless && P[P.length - 1].day === 9 + CONFIG.endless.every, 'first endless stamp three days from today');
  });
  it('끝없는 갱, 낮, 첫 판에는 없어요', () => {
    Core.applyPreset('v22');
    const r = Core.newRun(9202); Core.startDay(r); r.cash = 1e6;
    check(Core.payOffInfo(r) === null, 'not during the day');
    r.phase = 'shop'; r.endless = { from: 15 };
    check(Core.payOffInfo(r) === null, 'not in the endless mine');
  });
  it('도구·스킬이 그어 준 X는 오른쪽 클릭으로 바뀌지 않아요', () => {
    Core.applyPreset('v22');
    const r: any = Core.newRun(9203); Core.startDay(r);
    const f = r.d.floor, cs = f.cells.filter((c: any) => c.cover !== 'open' && !c.faded && !c.mark);
    const a = cs[0], b = cs[1];
    a.mark = 1; a.givenX = true;
    const ra: any = Core.mark(r, a.x, a.y);
    check(!ra.ok && ra.given && a.mark === 1, 'given X stays');
    const rb = Core.mark(r, b.x, b.y);
    check(rb.ok && b.mark === 1, 'own chalk marks');
    check(Core.mark(r, b.x, b.y).ok && (b as any).mark === 2, 'own chalk still cycles');
  });
});

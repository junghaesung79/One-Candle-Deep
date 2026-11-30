// 봇이 한 판을 두는 동안 단계마다 상태 한 줄을 남겨요. Godot으로 옮긴 규칙·봇이 같은 줄을 내는지 맞춰 봐요(godot/tests/trace_test.gd).
// 실행: cd prototype && npx tsx scripts/bot_trace.ts   → tests/golden/bot_trace.json
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { load, playRun } from '../bot/bot.js';

const env: any = load();
const SEEDS = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10];
const POLICIES = ['cautious', 'normal', 'greedy'];
export function traceLine(run: any): string {
  const d = run.d;
  const dd = d ? [d.pocket, d.candle, d.hp, d.streak, d.floor ? d.floor.depth : '-'].join(',') : '-';
  return [run.phase, run.day, run.cash, dd, run.owned.join('+'), (run.keeps || []).join('+')].join('|');
}
const out: any = { version: env.CONFIG.genVersion, runs: {} };
for (const pol of POLICIES) for (const s of SEEDS) {
  const lines: string[] = [];
  const r = playRun(env, s, { policy: pol, trace: (run: any) => lines.push(traceLine(run)) });
  lines.push('END|' + JSON.stringify({ success: r.final && r.final.success, stamps: r.final && r.final.stamps, cash: r.run.cash }));
  out.runs[pol + ':' + s] = lines;
}
const FILE = fileURLToPath(new URL('../tests/golden/bot_trace.json', import.meta.url));
writeFileSync(FILE, JSON.stringify(out) + '\n');
console.log('wrote', FILE, Object.keys(out.runs).length, 'runs', Object.values(out.runs).reduce((a: number, l: any) => a + l.length, 0), 'lines');

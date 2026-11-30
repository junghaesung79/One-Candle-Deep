// 규칙 모듈의 데이터(설정, 문구, 도구 목록 등)를 Godot용 GDScript 리터럴로 내보내요.
// v2.2 시험 프리셋이 적용된 값 그대로 내보내요. 함수(도구 훅 등)는 빼고, 어디에 함수가 있었는지 목록만 남겨요(손으로 옮긴 곳: godot/core/parts).
// 실행: cd prototype && npx tsx scripts/export_godot_data.ts
import { writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import * as M from '../src/core.js';

const OUT = fileURLToPath(new URL('../../godot/core/data_gen.gd', import.meta.url));
const NAMES = ['CONFIG', 'KEEPSAKES', 'CHARACTERS', 'RULES', 'RULE_IDS', 'CHUNK_RULES', 'GANG', 'ORDERS', 'MUTATIONS', 'MUTATION_IDS', 'TUTORIAL_MUT8', 'TOOLS', 'CONSUMABLES', 'TEXT', 'TUTORIAL', 'TREASURE_NAMES'] as const;
const fnList: string[] = [];

function key(k: string) { return JSON.stringify(k); }
function lit(v: any, path: string, ind: string): string {
  if (v === null || v === undefined) return 'null';
  if (typeof v === 'function') { fnList.push(path); return 'null'; }
  if (typeof v === 'boolean') return v ? 'true' : 'false';
  if (typeof v === 'number') {
    if (Number.isNaN(v)) return 'NAN';
    if (!Number.isFinite(v)) return v > 0 ? 'INF' : '-INF';
    return Number.isInteger(v) ? String(v) : (String(v).includes('e') ? v.toExponential() : String(v));
  }
  if (typeof v === 'string') return JSON.stringify(v);
  const n = ind + '\t';
  if (Array.isArray(v)) {
    if (!v.length) return '[]';
    const simple = v.every((x) => x === null || typeof x !== 'object');
    if (simple) return '[' + v.map((x, i) => lit(x, path + '[' + i + ']', n)).join(', ') + ']';
    return '[\n' + v.map((x, i) => n + lit(x, path + '[' + i + ']', n)).join(',\n') + '\n' + ind + ']';
  }
  const ks = Object.keys(v);
  if (!ks.length) return '{}';
  return '{\n' + ks.map((k) => n + key(k) + ': ' + lit(v[k], path + '.' + k, n)).join(',\n') + '\n' + ind + '}';
}

let out = '# 자동 생성 파일. 고치지 말고 prototype/scripts/export_godot_data.ts 를 다시 돌려요.\n';
out += '# 규칙 모듈(prototype/src/core.js)의 데이터를 v2.2 시험 프리셋을 적용한 값으로 옮겼어요.\n';
out += '# 함수였던 자리는 null 이고, 손으로 옮긴 코드(godot/core/parts)가 채워요. 목록은 맨 아래 FUNCTION_SLOTS.\n';
out += '# 숫자: JS에서 정수인 값은 int, 아닌 값은 float 로 적었어요. 객체 키는 모두 String 이에요.\n';
out += 'class_name DataGen\nextends RefCounted\n\n';
out += 'static func make() -> Dictionary:\n\treturn {\n';
out += NAMES.map((nm) => '\t\t' + key(nm) + ': ' + lit((M as any)[nm], nm, '\t\t')).join(',\n') + '\n\t}\n\n';
out += 'const FUNCTION_SLOTS = ' + lit(fnList, 'x', '') + '\n';
writeFileSync(OUT, out);
console.log('wrote', OUT, (out.length / 1024).toFixed(0) + 'KB,', fnList.length, 'function slots');

// sprites.js 가 코드로 점을 찍어 만드는 그림을 PNG로 뽑아 Godot 에 넣어요(godot/assets/sprites).
// 브라우저 없이 돌도록 canvas 를 흉내 내요: sprites.js 는 fillStyle·fillRect 만 써요.
// 실행: cd prototype && npx tsx scripts/export_sprites.ts
// 결과: godot/assets/sprites/<이름>.png 와 목록 godot/assets/sprites/sprites.json({이름: [폭, 높이, 덧붙은 값]})
import { writeFileSync, mkdirSync, rmSync } from 'node:fs';
import { deflateSync } from 'node:zlib';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';

type RGBA = [number, number, number, number];
function parseColor(s: string): RGBA {
  s = String(s).trim();
  let m = /^#([0-9a-f]{3})$/i.exec(s);
  if (m) return [0, 1, 2].map(i => parseInt(m![1][i] + m![1][i], 16)).concat(255) as RGBA;
  m = /^#([0-9a-f]{6})$/i.exec(s);
  if (m) return [0, 2, 4].map(i => parseInt(m![1].slice(i, i + 2), 16)).concat(255) as RGBA;
  m = /^rgba?\(([^)]+)\)$/i.exec(s);
  if (m) { const p = m[1].split(',').map(x => parseFloat(x)); return [p[0], p[1], p[2], Math.round((p.length > 3 ? p[3] : 1) * 255)]; }
  throw new Error('모르는 색: ' + s);
}

class Ctx {
  fillStyle = '#000';
  globalAlpha = 1;
  constructor(public cv: Canvas) {}
  fillRect(x: number, y: number, w: number, h: number) {
    const [r, g, b, a0] = parseColor(this.fillStyle);
    const a = (a0 / 255) * this.globalAlpha;
    const x0 = Math.max(0, Math.round(x)), y0 = Math.max(0, Math.round(y));
    const x1 = Math.min(this.cv.width, Math.round(x + w)), y1 = Math.min(this.cv.height, Math.round(y + h));
    const d = this.cv.data, W = this.cv.width;
    for (let yy = y0; yy < y1; yy++) for (let xx = x0; xx < x1; xx++) {
      const i = (yy * W + xx) * 4, da = d[i + 3] / 255, oa = a + da * (1 - a);   // 덮어 칠하기(source-over)
      if (oa <= 0) continue;
      d[i] = Math.round((r * a + d[i] * da * (1 - a)) / oa);
      d[i + 1] = Math.round((g * a + d[i + 1] * da * (1 - a)) / oa);
      d[i + 2] = Math.round((b * a + d[i + 2] * da * (1 - a)) / oa);
      d[i + 3] = Math.round(oa * 255);
    }
  }
}
class Canvas {
  _w = 0; _h = 0; data = new Uint8ClampedArray(0); ctx = new Ctx(this);
  get width() { return this._w; } set width(v) { this._w = v; this.data = new Uint8ClampedArray(v * this._h * 4); }
  get height() { return this._h; } set height(v) { this._h = v; this.data = new Uint8ClampedArray(this._w * v * 4); }
  getContext() { return this.ctx; }
  toDataURL() { return ''; }
}
(globalThis as any).document = { createElement: () => new Canvas() };

const CRC = new Uint32Array(256).map((_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
function crc32(b: Buffer) { let c = 0xffffffff; for (const x of b) c = CRC[(c ^ x) & 255] ^ (c >>> 8); return (c ^ 0xffffffff) >>> 0; }
function chunk(type: string, data: Buffer) {
  const len = Buffer.alloc(4); len.writeUInt32BE(data.length);
  const td = Buffer.concat([Buffer.from(type, 'ascii'), data]);
  const crc = Buffer.alloc(4); crc.writeUInt32BE(crc32(td));
  return Buffer.concat([len, td, crc]);
}
function png(cv: Canvas) {
  const W = cv.width, H = cv.height, raw = Buffer.alloc((W * 4 + 1) * H);
  for (let y = 0; y < H; y++) { raw[y * (W * 4 + 1)] = 0; Buffer.from(cv.data.buffer, y * W * 4, W * 4).copy(raw, y * (W * 4 + 1) + 1); }
  const ihdr = Buffer.alloc(13); ihdr.writeUInt32BE(W, 0); ihdr.writeUInt32BE(H, 4); ihdr[8] = 8; ihdr[9] = 6;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', deflateSync(raw, { level: 9 })), chunk('IEND', Buffer.alloc(0))]);
}

const { SPR } = await import('../src/sprites.js');
const here = dirname(fileURLToPath(import.meta.url));
const out = join(here, '../../godot/assets/sprites');
rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
const list: Record<string, [number, number, Record<string, unknown>?]> = {};
const seen = new Map<Canvas, string>();
function walk(o: any, name: string) {
  if (o instanceof Canvas) {
    if (seen.has(o)) { list[name] = [o.width, o.height, { same: seen.get(o) }]; return; }   // 같은 그림을 다른 이름으로도 부르는 것(SPR.tier 등)
    seen.set(o, name);
    writeFileSync(join(out, name + '.png'), png(o));
    const extra: Record<string, unknown> = {};
    for (const k of Object.keys(o)) if (!['_w', '_h', 'data', 'ctx'].includes(k)) extra[k] = (o as any)[k];
    list[name] = Object.keys(extra).length ? [o.width, o.height, extra] : [o.width, o.height];
    return;
  }
  if (o && typeof o === 'object') for (const k of Object.keys(o)) walk(o[k], name ? name + '.' + k : k);
}
walk(SPR, '');
writeFileSync(join(out, 'sprites.json'), JSON.stringify(list, null, 1) + '\n');
console.log('그림 ' + seen.size + '장, 이름 ' + Object.keys(list).length + '개 → ' + out);

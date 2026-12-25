// 「세」의 장소에 함께 쓰는 도구: 구멍 뚫린 벽, 낡은 겉면 무늬, 글씨, 등
import * as THREE from 'three';
import { canvasTex, M, MP, Mglow, TEX, ps1 } from '../ps1.js';
import { lathe, add, bx, rb, cyl, tube, crease, slab } from '../kit.js';

export const PI = Math.PI;
export const F = { pen: 'Pen', gaegu: 'Gaegu', sign: 'DoHyeon', bold: 'BlackHan', sans: '"WenQuanYi Zen Hei"' };
export const basic = (o) => ps1(new THREE.MeshBasicMaterial(o));
export const rng = (seed) => { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); };
export const grp = (p, pos = [0, 0, 0], ry = 0, name = '') => { const g = new THREE.Group(); g.position.set(...pos); g.rotation.y = ry; g.name = name; p?.add(g); return g; };
export const named = (o, n) => { o.name = n; return o; };

// ---------- 겉면 무늬 ----------
// 같은 무늬는 한 장만 만든다 (장면마다 그림과 그리는 횟수가 크게 준다)
const _tx = new Map(), one = (id, f) => (...a) => { const k = id + JSON.stringify(a); if (!_tx.has(k)) _tx.set(k, f(...a)); return _tx.get(k); };
const img = (g, w, h, f) => { const d = g.createImageData(w, h); for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const c = f(x, y), i = (y * w + x) * 4; d.data[i] = c[0]; d.data[i + 1] = c[1]; d.data[i + 2] = c[2]; d.data[i + 3] = 255; } g.putImageData(d, 0, 0); };
const grey = (b, k) => [b[0] + k, b[1] + k, b[2] + k];
export function smudge(g, n, r, col, count, a, sz) { const c = new THREE.Color(col).multiplyScalar(255), rgb = `${c.r | 0},${c.g | 0},${c.b | 0}`; for (let i = 0; i < count; i++) { const R = sz[0] + r() * (sz[1] - sz[0]), A = a * (0.8 + r() * 1.4); g.save(); g.translate(r() * n, r() * n); g.rotate(r() * 3); g.scale(1, 0.45 + r() * 0.5); const q = g.createRadialGradient(0, 0, 0, 0, 0, R * 1.35); q.addColorStop(0, `rgba(${rgb},${A})`); q.addColorStop(0.55, `rgba(${rgb},${A * 0.7})`); q.addColorStop(1, `rgba(${rgb},0)`); g.fillStyle = q; g.fillRect(-R * 1.4, -R * 1.4, R * 2.8, R * 2.8); g.restore(); } }
export function crack(g, n, r, col, a, len = 9) { g.save(); g.globalAlpha = a; g.strokeStyle = col; let x = r() * n, y = r() * n * 0.4; g.beginPath(); g.moveTo(x, y); for (let k = 0; k < len; k++) { x += (r() - 0.5) * n * 0.16; y += r() * n * 0.10; g.lineTo(x, y); if (r() < 0.3) { g.lineTo(x + (r() - 0.5) * 14, y + r() * 9); g.moveTo(x, y); } } g.stroke(); g.restore(); }
// 페인트 벽, 콘크리트
export const paint = one('paint', (base, seed = 1, { n = 128, amp = 6, stains = 7, cracks = 2, drip = 0, dark = '#2a2418' } = {}) => canvasTex(n, (g, w, r) => {
  const low = Array.from({ length: 81 }, () => r() - 0.5), L = (x, y) => { const fx = x / w * 8, fy = y / w * 8, i = fx | 0, j = fy | 0, u = fx - i, v = fy - j, q = (a, b) => low[((b % 8) * 8 + (a % 8))]; return (q(i, j) * (1 - u) + q(i + 1, j) * u) * (1 - v) + (q(i, j + 1) * (1 - u) + q(i + 1, j + 1) * u) * v; };
  img(g, w, w, (x, y) => grey(base, (r() - 0.5) * amp + L(x, y) * amp * 2.4)); smudge(g, w, r, dark, stains, 0.05, [w * 0.05, w * 0.16]);
  for (let i = 0; i < cracks; i++) crack(g, w, r, dark, 0.28);
  for (let i = 0; i < drip; i++) { const x = r() * w, y = r() * w * 0.5, l = w * (0.2 + r() * 0.4), gr = g.createLinearGradient(0, y, 0, y + l); gr.addColorStop(0, 'rgba(50,40,24,0)'); gr.addColorStop(0.25, 'rgba(50,40,24,.20)'); gr.addColorStop(1, 'rgba(50,40,24,0)'); g.fillStyle = gr; for (let k = 0; k < 5; k++) g.fillRect(x + (r() - 0.5) * 5, y + r() * l * 0.2, 1, l * (0.4 + r() * 0.6)); }
}, { seed }));
export const brick = one('brick', (base, seed = 1, mortar = [128, 120, 110]) => canvasTex(128, (g, w, r) => {      // 한 장 = 가로 4 × 세로 12단
  img(g, w, w, () => grey(mortar, (r() - 0.5) * 14)); const bw = 32, bh = w / 12;
  for (let j = 0; j < 12; j++) for (let i = -1; i < 4; i++) { const k = (r() - 0.5) * 34, x0 = i * bw + (j % 2) * 16; for (let y = 1; y < bh - 0.5; y++) for (let x = 1; x < bw - 1; x += 2) { const t = (r() - 0.5) * 16 + k; g.fillStyle = `rgb(${base[0] + t | 0},${base[1] + t * 0.8 | 0},${base[2] + t * 0.7 | 0})`; g.fillRect(x0 + x, j * bh + y, 2, 1); } }
  smudge(g, w, r, '#1a1410', 5, 0.08, [8, 26]);
}, { seed }));
export const terrazzo = one('terrazzo', (seed = 401, b0 = 122) => canvasTex(128, (g, w, r) => { img(g, w, w, () => { const v = r(), b = v < 0.10 ? b0 - 46 : v < 0.2 ? b0 + 42 : b0 + (r() - 0.5) * 16; return [b, b, b - 6]; }); g.fillStyle = '#8a7a4a'; g.fillRect(0, 0, w, 1); g.fillRect(0, 0, 1, w); smudge(g, w, r, '#20180c', 4, 0.05, [10, 30]); }, { seed }));
export const tiles = one('tiles', (nx, ny, base, seed = 5, grout = '#6a665e', amp = 10) => canvasTex(128, (g, w, r) => { const tw = w / nx, th = w / ny; for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) { const k = (r() - 0.5) * amp; for (let y = 0; y < th; y += 2) for (let x = 0; x < tw; x += 2) { const q = k + (r() - 0.5) * 5; g.fillStyle = `rgb(${base[0] + q | 0},${base[1] + q | 0},${base[2] + q | 0})`; g.fillRect(i * tw + x, j * th + y, 2, 2); } } g.fillStyle = grout; for (let i = 0; i < nx; i++) g.fillRect(i * tw, 0, 1.5, w); for (let j = 0; j < ny; j++) g.fillRect(0, j * th, w, 1.5); smudge(g, w, r, '#2a2010', 5, 0.05, [8, 24]); }, { seed }));
export const speck = one('speck', (base, amp, seed = 7, n = 64) => canvasTex(n, (g, w, r) => { img(g, w, w, () => grey(base, (r() - 0.5) * amp)); smudge(g, w, r, '#000', 4, 0.06, [6, 16]); }, { seed }));
export const cloth = one('cloth', (col, seed = 3, amp = 10, stripe) => canvasTex(64, (g, w, r) => { img(g, w, w, (x, y) => grey(stripe && ((x / 8 | 0) % 2) ? stripe : col, (r() - 0.5) * amp + ((x + y) % 2) * 3)); }, { seed }));
// 글씨를 쓰거나 그림을 그린 판
export const board = (w, h, draw, seed = 9) => canvasTex(w, (g, n, r, hh) => draw(g, n, hh, r), { h, seed });
export const words = (w, h, bg, list, seed) => board(w, h, (g) => { if (bg) { g.fillStyle = bg; g.fillRect(0, 0, w, h); } for (const [t, x, y, px, font, col, al = 'center', rot = 0] of list) { g.save(); g.translate(x, y); g.rotate(rot); g.font = `${px}px ${font}`; g.fillStyle = col; g.textAlign = al; g.textBaseline = 'middle'; g.fillText(t, 0, 0); g.restore(); } }, seed);
export const alphaBoard = (w, h, draw, opt = {}) => ps1(new THREE.MeshLambertMaterial({ map: canvasTex(w, (g, n, r, hh) => { g.clearRect(0, 0, n, hh); draw(g, n, hh, r); }, { h, seed: opt.seed || 9 }), transparent: true, opacity: opt.opacity ?? 1, depthWrite: false, polygonOffset: true, polygonOffsetFactor: -2, polygonOffsetUnits: -2, side: opt.side ?? THREE.FrontSide }));
const IM = {}; export async function images() { for (const n of ['photo1', 'photo2', 'photo3', 'dad', 'morning']) { try { const t = await new THREE.TextureLoader().loadAsync(`/art/scene/se/img/${n}.jpg`); const c = document.createElement('canvas'); c.width = t.image.width; c.height = t.image.height; c.getContext('2d').drawImage(t.image, 0, 0); IM[n] = new THREE.CanvasTexture(c); IM[n].colorSpace = THREE.SRGBColorSpace; IM[n].wrapS = IM[n].wrapT = THREE.RepeatWrapping; } catch (e) { /* 아직 없는 그림 */ } } }
export const pic = (n) => IM[n] || TEX.photo();
// 판의 무늬가 한 번만 펼쳐지게 (ExtrudeGeometry는 무늬를 1m마다 되풀이한다)
export const fit = (m, w, h) => { const p = m.geometry.attributes.position, u = m.geometry.attributes.uv; for (let i = 0; i < p.count; i++) u.setXY(i, p.getX(i) / w + 0.5, p.getY(i) / h + 0.5); return m; };
const _memo = new Map(); export const once = (k, f) => { if (!_memo.has(k)) _memo.set(k, f()); return _memo.get(k); };
export const label = (g, tex, w, h, pos, rot = [0, 0, 0], glow = 0, side) => add(g, new THREE.PlaneGeometry(w, h), glow ? ps1(new THREE.MeshLambertMaterial({ color: 0x000000, emissive: 0xffffff, emissiveMap: tex, emissiveIntensity: glow, side })) : M({ map: tex, side }), pos, rot, { cast: false });

// ---------- 벽: a에서 b로 걸을 때 왼쪽... 앞면은 (−dz, dx) 쪽. 방 안쪽은 (x0,z0)→(x1,z0)→(x1,z1)→(x0,z1) 차례로 돈다 ----------
export function pane(p, o, u, v, mat, tile = [1, 1], uv0 = [0, 0], opt) { if (mat && !mat.name && !mat.transparent && !mat.isMeshBasicMaterial) mat.name = 'WALL';   // 때는 벽과 바닥에 가장 많이 낀다 (ps1.gd)
        // o에서 u(가로), v(세로)로 펼친 판. 앞면 = u×v
  const U = new THREE.Vector3(...u), V = new THREE.Vector3(...v), N = U.clone().cross(V).normalize(), w = U.length(), h = V.length(), g = new THREE.BufferGeometry(), q = (a, b) => [o[0] + u[0] * a + v[0] * b, o[1] + u[1] * a + v[1] * b, o[2] + u[2] * a + v[2] * b];
  g.setAttribute('position', new THREE.Float32BufferAttribute([...q(0, 0), ...q(1, 0), ...q(1, 1), ...q(0, 1)], 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute([...N, ...N, ...N, ...N], 3));
  const a = uv0[0] / tile[0], b = uv0[1] / tile[1], c = a + w / tile[0], d = b + h / tile[1]; g.setAttribute('uv', new THREE.Float32BufferAttribute([a, b, c, b, c, d, a, d], 2)); g.setIndex([0, 1, 2, 0, 2, 3]); return add(p, g, mat, [0, 0, 0], [0, 0, 0], { cast: false, ...opt });
}
// bands: [[아래, 위, 재질, 무늬 크기]], holes: [[시작, 끝, 아래, 위]] (a에서 잰 거리), depth: 뚫린 자리의 두께
export function wall(p, a, b, bands, holes = [], { depth = 0, reveal, cast = false } = {}) {
  const dx = b[0] - a[0], dz = b[1] - a[1], L = Math.hypot(dx, dz), ux = dx / L, uz = dz / L, n = [-uz, ux], at = (s, y) => [a[0] + ux * s, y, a[1] + uz * s];
  const cs = [...new Set([0, L, ...holes.flatMap(h => [h[0], h[1]])])].filter(s => s >= 0 && s <= L).sort((x, y) => x - y);
  for (let i = 0; i < cs.length - 1; i++) { const s0 = cs[i], s1 = cs[i + 1]; if (s1 - s0 < 1e-4) continue; const hs = holes.filter(h => h[0] < (s0 + s1) / 2 && h[1] > (s0 + s1) / 2);
    for (const [y0, y1, m, t = [2, 2]] of bands) { let seg = [[y0, y1]]; for (const h of hs) seg = seg.flatMap(([c, d]) => [[c, Math.min(d, h[2])], [Math.max(c, h[3]), d]].filter(q => q[1] - q[0] > 1e-4)); for (const [c, d] of seg) pane(p, at(s0, c), [ux * (s1 - s0), 0, uz * (s1 - s0)], [0, d - c, 0], m, t, [s0, c], { cast }); } }
  if (depth) for (const h of holes) { const m = reveal || bands[0][2], k = [-n[0] * depth, 0, -n[1] * depth], H = h[3] - h[2], W = h[1] - h[0]; pane(p, at(h[0], h[2]), k, [0, H, 0], m); const e = at(h[1], h[2]); pane(p, [e[0] + k[0], e[1], e[2] + k[2]], [-k[0], 0, -k[2]], [0, H, 0], m); const t = at(h[0], h[3]); pane(p, t, k, [ux * W, 0, uz * W], m); const q = at(h[0], h[2]); pane(p, q, [ux * W, 0, uz * W], k, m); }
}
// 네모난 방 껍데기. walls: {n, e, s, w: {bands, holes, depth}} (n = z0 쪽)
export function shell(p, [x0, x1, z0, z1, y0, y1], { floor, ft = [1.2, 1.2], ceil, ct = [2, 2], bands, holes = {}, depth = 0.1, reveal, skip = '', base, shade = 0.45 }) {
  if (floor) pane(p, [x0, y0, z1], [x1 - x0, 0, 0], [0, 0, z0 - z1], floor, ft); if (ceil) pane(p, [x0, y1, z0], [x1 - x0, 0, 0], [0, 0, z1 - z0], ceil, ct);
  const C = { n: [[x0, z0], [x1, z0]], e: [[x1, z0], [x1, z1]], s: [[x1, z1], [x0, z1]], w: [[x0, z1], [x0, z0]] };
  for (const k of 'nesw') if (!skip.includes(k)) { wall(p, ...C[k], bands[k] || bands, holes[k] || [], { depth, reveal }); if (base) { const [a, b] = C[k], L = Math.hypot(b[0] - a[0], b[1] - a[1]), ux = (b[0] - a[0]) / L, uz = (b[1] - a[1]) / L; const cut = (holes[k] || []).filter(h => h[2] < y0 + 0.1).sort((q, w) => q[0] - w[0]); let s = 0; for (const h of [...cut, [L, L]]) { if (h[0] - s > 0.02) pane(p, [a[0] + ux * s - uz * 0.012, y0, a[1] + uz * s + ux * 0.012], [ux * (h[0] - s), 0, uz * (h[0] - s)], [0, 0.09, 0], base); s = h[1]; } } }
  if (shade) { const f = [0, 1, 0], c = [0, -1, 0], D = { n: [0, 0, 1], e: [-1, 0, 0], s: [0, 0, -1], w: [1, 0, 0] }; for (const k of 'nesw') if (!skip.includes(k)) { const [a, b] = C[k]; crease(p, [a[0], y0, a[1]], [b[0], y0, b[1]], 0.22, D[k], f, shade); if (ceil) crease(p, [a[0], y1, a[1]], [b[0], y1, b[1]], 0.35, D[k], c, shade * 0.7); } }
}
// ---------- 등 ----------
export function lamp(p, kind, pos, { color = 0xffe2b0, power = 6, dist = 8, decay = 1.8, tag = '', shadow = false, target, angle = 1.0, pen = 0.6 } = {}) {
  let l; if (kind === 'spot') { l = new THREE.SpotLight(color, power, dist, angle, pen, decay); l.target.position.set(...(target || [pos[0], pos[1] - 3, pos[2]])); p.add(l.target); } else if (kind === 'dir') { l = new THREE.DirectionalLight(color, power); l.target.position.set(...target); p.add(l.target); } else if (kind === 'hemi') { l = new THREE.HemisphereLight(color, target, power); } else l = new THREE.PointLight(color, power, dist, decay);
  l.position.set(...pos); l.castShadow = shadow; l.userData.tag = tag; p.add(l); return l;
}
export const glow = (c, k, name) => { const m = Mglow(c, k); if (name) m.name = name; return m; };
export function tubeLight(p, a, len, axis = 'x', name = '', k = 1.5) { const g = grp(p, a, axis === 'z' ? PI / 2 : 0); bx(g, [-len / 2, 0, -0.05], [len / 2, 0.05, 0.05], MP({ color: 0xd8d6cc })); cyl(g, 0.014, 0.014, len - 0.06, 8, glow(0xf0f6ff, k, name && 'GLOW_' + name), [0, -0.018, 0], [0, 0, PI / 2], { cast: false }); for (const s of [-1, 1]) bx(g, [s * (len / 2 - 0.02) - 0.02, -0.035, -0.02], [s * (len / 2 - 0.02) + 0.02, 0, 0.02], M({ color: 0xe8e6de })); return g; }
export function bulb(p, pos, drop = 0.35, name = '', k = 2.2) { const g = grp(p, pos); cyl(g, 0.004, 0.004, drop, 5, M({ color: 0x161616 }), [0, -drop / 2, 0]); cyl(g, 0.018, 0.022, 0.05, 10, M({ color: 0x1a1a1a }), [0, -drop, 0]); add(g, new THREE.SphereGeometry(0.034, 10, 8), glow(0xffc070, k, name && 'GLOW_' + name), [0, -drop - 0.052, 0], [0, 0, 0], { cast: false, scale: [1, 1.2, 1] }); return g; }
export function roundLight(r, name, k = 1.15) { const g = grp(null); cyl(g, r, r, 0.03, 28, MP({ color: 0xe4e0d6, shininess: 40 }), [0, -0.015, 0]); lathe(g, [[0, -0.062], [r * 0.6, -0.058], [r * 0.9, -0.044], [r * 0.95, -0.028]], 28, glow(0xfff2dc, k, name && 'GLOW_' + name), [0, 0, 0], [0, 0, 0], { cast: false }); return g; }
export { THREE, M, MP, Mglow, TEX, canvasTex, ps1 };

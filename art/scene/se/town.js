// 골목을 둘러싼 동네: 큰길 양 끝, 뒤쪽 언덕, 무상빌라 옆과 뒤의 집들, 먼 아파트와 산.
// 골목에서 어디를 봐도, 무상빌라의 어느 창이나 옥상에서 내려다봐도 빈 곳이 없게 채운다. 좌표는 골목(alley.js)과 같다
import { THREE, PI, F, M, MP, TEX, canvasTex, grp, rng, paint, brick, tiles, speck, wall, pane, words, board, label, lamp, glow, smudge, basic, once } from './kit2.js';
import { add, bx, rb, cyl, tube } from '../kit.js';
import * as Y from './yard.js';

// 창이 그려진 벽 한 칸 = 한 층(2.8) × 4.6. 가까이 갈 수 없는 집에만 쓴다
const COL = [[142, 66, 48], [112, 58, 46], [170, 128, 92], [176, 168, 146], [138, 150, 146]];
const face = (k, night) => once(`tw${k}${night}`, () => M({ map: board(184, 112, (g, n, h, r) => {
  const c = COL[k]; for (let y = 0; y < h; y += 2) for (let x = 0; x < n; x += 2) { const e = (r() - 0.5) * 13; g.fillStyle = `rgb(${c[0] + e | 0},${c[1] + e | 0},${c[2] + e | 0})`; g.fillRect(x, y, 2, 2); }
  if (k < 3) { g.fillStyle = 'rgba(200,190,176,.16)'; for (let y = 0; y < h; y += 5) g.fillRect(0, y, n, 1); }
  g.fillStyle = 'rgba(210,206,192,.75)'; g.fillRect(0, h - 6, n, 6); smudge(g, n, r, '#18140e', 9, 0.07, [12, 46]);
  for (let i = 0; i < 2; i++) { const x = 20 + i * 92, y = 28, w = 50, H = 46; g.fillStyle = '#a8a89e'; g.fillRect(x - 3, y - 3, w + 6, H + 6); const q = g.createLinearGradient(x, y, x + w, y + H); for (const [o, t] of night ? [[0, '#0c1018'], [1, '#151a24']] : [[0, '#7c929e'], [0.5, '#3c4a54'], [1, '#5c7080']]) q.addColorStop(o, t); g.fillStyle = q; g.fillRect(x, y, w, H); g.fillStyle = '#a8a89e'; g.fillRect(x + w / 2 - 1, y, 3, H); g.fillStyle = 'rgba(0,0,0,.35)'; g.fillRect(x - 3, y + H + 3, w + 6, 3); if ((i + k) % 2) { g.fillStyle = '#c0bcae'; g.fillRect(x + 8, y + H + 8, 26, 17); g.fillStyle = '#3a3c3c'; g.beginPath(); g.arc(x + 18, y + H + 16, 6, 0, 7); g.fill(); } }
}, 1200 + k) }));
const deck = (i) => once('twr' + i, () => M({ map: paint([[92, 116, 100], [118, 112, 104], [84, 108, 116]][i], 1206 + i, { stains: 9 }) }));
const cap = () => once('twc', () => M({ map: speck([150, 146, 134], 14, 1035) }));
// 집 한 채. 앞면이 +z, x 0~w, z -d~0
export function block(p, pos, ry, w, d, floors, k, seed, night) {
  const g = grp(p, pos, ry), h = floors * 2.8 + 0.2, r = rng(seed * 17 + 3), m = face(k, night), T = [4.6, 2.8]; g.userData.chunk = 'tw' + (pos[0] > 9 ? 'R' : pos[0] < -9 ? 'L' : 'C') + (pos[2] > 10 ? 'S' : 'N');
  wall(g, [0, 0], [w, 0], [[-2, 0, m, T], [0, h, m, T]]); wall(g, [w, 0], [w, -d], [[-2, h, m, T]]); wall(g, [w, -d], [0, -d], [[-2, h, m, T]]); wall(g, [0, -d], [0, 0], [[-2, h, m, T]]);
  pane(g, [0, h, 0], [w, 0, 0], [0, 0, -d], deck(seed % 3), [3, 3]); const c = cap(); bx(g, [-0.08, h - 0.02, -0.12], [w + 0.08, h + 0.55, 0.08], c, { cast: false }); bx(g, [-0.08, h - 0.02, -d - 0.08], [w + 0.08, h + 0.55, -d + 0.12], c, { cast: false }); bx(g, [-0.081, h - 0.021, -d], [0.12, h + 0.551, 0], c, { cast: false }); bx(g, [w - 0.12, h - 0.021, -d], [w + 0.081, h + 0.551, 0], c, { cast: false });
  if (r() < 0.65) { const x = w * (0.25 + r() * 0.5), z = -d * (0.35 + r() * 0.3); cyl(g, 0.62, 0.68, 1.25, 10, M({ color: [0x3a6a9a, 0xb8963a, 0x3a6a9a][seed % 3] }), [x, h + 1.0, z], [0, 0, 0], { cast: false }); bx(g, [x - 0.55, h, z - 0.55], [x + 0.55, h + 0.4, z + 0.55], M({ color: 0x4a4a46 }), { cast: false }); }
  if (r() < 0.55) { const s = r() < 0.5 ? 0.5 : w - 2.9; bx(g, [s, h, -d + 0.5], [s + 2.4, h + 2.2, -d + 2.7], c, { cast: false }); bx(g, [s + 0.8, h, -d + 2.7], [s + 1.6, h + 1.95, -d + 2.73], M({ color: 0x5a4a3c }), { cast: false }); }
  if (night) for (let f = 0; f < floors; f++) for (let i = 0; i < Math.floor(w / 2.3); i++) for (const s of [0, 1]) if (r() < 0.2) { const x = 0.5 + i * 2.3, y = f * 2.8 + 0.95; bx(g, s ? [x, y, 0.01] : [x, y, -d - 0.02], s ? [x + 1.2, y + 1.12, 0.02] : [x + 1.2, y + 1.12, -d - 0.01], glow([0xe0a860, 0xd8c8a0, 0xa8c0c8][r() * 3 | 0], 0.75, 'GLOW_TOWN'), { cast: false }); }
  return g;
}
// 먼 아파트: 뿌연 공기에 묻힌 겉모습
const apt = (t, s) => once('apt' + t + s, () => Object.assign(basic({ map: board(128, 256, (g, n, h, r) => {
  const P = { day: [[152, 158, 154], [186, 188, 178]], morning: [[150, 144, 134], [196, 180, 152]], night: [[13, 15, 21], [30, 27, 28]] }[t], q = g.createLinearGradient(0, 0, 0, h); P.forEach((c, i) => q.addColorStop(i, `rgb(${c.join()})`)); g.fillStyle = q; g.fillRect(0, 0, n, h);
  for (let y = 5; y < h - 6; y += 8) for (let x = 4; x < n - 6; x += 10) { const on = t === 'night' && r() < 0.16; g.fillStyle = on ? `rgba(${r() < 0.7 ? '232,186,112' : '190,206,214'},${0.45 + r() * 0.45})` : t === 'night' ? 'rgba(0,0,0,.35)' : 'rgba(40,52,58,.20)'; g.fillRect(x, y, 7, 4); } g.fillStyle = t === 'night' ? 'rgba(0,0,0,.3)' : 'rgba(90,96,94,.25)'; for (const x of [0, n / 2 - 1, n - 2]) g.fillRect(x, 0, 2, h);
}, 1210 + s), fog: false }), { name: 'FAR' }));
function tower(p, x, z, w, h, t, s) { const a = Math.atan2(-x, -(z - 0)), g = grp(p, [x, -6, z], a); g.userData.chunk = 'apt'; const m = apt(t, s % 3); for (const [o, u] of [[[-w / 2, 0, 5], [w, 0, 0]], [[w / 2, 0, 5], [0, 0, -10]], [[-w / 2, 0, -5], [0, 0, 10]]]) pane(g, o, u, [0, h, 0], m, [w, h]); bx(g, [-1.6, h, -2], [1.6, h + 2.4, 2], once('aptc' + t, () => Object.assign(basic({ color: { day: 0x8f9692, morning: 0x968e82, night: 0x0e1016 }[t], fog: false }), { name: 'FAR' })), { cast: false }); if (t === 'night') bx(g, [-0.15, h + 2.5, -0.15], [0.15, h + 2.8, 0.15], glow(0xff3020, 1.6, 'GLOW_TOWN'), { cast: false }); }
// 산: 둘레를 한 바퀴 도는 능선
function ridge(p, R, y0, amp, col, seed) { const n = 120, g = new THREE.BufferGeometry(), P = [], I = []; for (let i = 0; i <= n; i++) { const a = i / n * PI * 2, h = amp * (0.55 + 0.30 * Math.sin(a * 3 + seed) + 0.20 * Math.sin(a * 7 + seed * 2) + 0.10 * Math.sin(a * 17 + seed * 3) + 0.05 * Math.sin(a * 41 + seed)); P.push(Math.cos(a) * R, y0, Math.sin(a) * R, Math.cos(a) * R, Math.max(y0 + 1, h), Math.sin(a) * R); if (i < n) { const k = i * 2; I.push(k, k + 1, k + 2, k + 1, k + 3, k + 2); } } g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setIndex(I); g.computeVertexNormals(); add(p, g, once('rg' + col, () => Object.assign(basic({ color: col, side: THREE.DoubleSide, fog: false }), { name: 'FAR' })), [0, 0, 0], [0, 0, 0], { cast: false }); }
// 길가 난간
function fence(p, x0, x1, z) { const m = MP({ color: 0x6a7a74, shininess: 30 }), n = Math.max(1, Math.round((x1 - x0) / 2)); for (let i = 0; i <= n; i++) { const x = x0 + (x1 - x0) * i / n; cyl(p, 0.038, 0.038, 1.0, 8, m, [x, 0.5, z]); } for (const y of [0.28, 0.62, 0.95]) bx(p, [x0, y - 0.022, z - 0.018], [x1, y + 0.022, z + 0.018], m); }
// 공사 가림막: 걸어서 갈 수 있는 데의 끝을 막는다. 앞면이 +x 또는 -x
function hoard(p, x, z0, z1, s, seed) {
  const g = grp(p, [x, 0, s > 0 ? z1 : z0], s * PI / 2), L = z1 - z0; g.userData.chunk = 'hoard'; const pm = once('hoard', () => MP({ map: board(128, 128, (q, n, h, r) => { for (let x = 0; x < n; x++) { const v = 168 + 22 * Math.sin(x / n * PI * 16) + (r() - 0.5) * 4; q.fillStyle = `rgb(${v | 0},${v + 4 | 0},${v - 2 | 0})`; q.fillRect(x, 0, 1, h); } smudge(q, n, r, '#4a3a20', 9, 0.10, [10, 36]); }, 1220), shininess: 20 }));
  pane(g, [0, 0, 0], [L, 0, 0], [0, 2.4, 0], pm, [2, 2.4]); pane(g, [L, 0, -0.04], [-L, 0, 0], [0, 2.4, 0], pm, [2, 2.4]); for (let i = 0; i <= Math.round(L / 1.9); i++) { const q = i * L / Math.round(L / 1.9); bx(g, [q - 0.03, 0, 0], [q + 0.03, 2.48, 0.05], M({ color: 0x7c4a2a })); } bx(g, [0, 2.38, -0.05], [L, 2.46, 0.06], M({ color: 0x7c4a2a }));
  label(g, words(288, 128, '#e8b020', [['공 사 중', 144, 42, 56, F.sign, '#1c1a16'], ['통행에 불편을 드려 죄송합니다', 144, 98, 20, F.sign, '#1c1a16']], 1221), 1.7, 0.76, [L * 0.42, 1.55, 0.062]); label(g, words(128, 96, '#f0ece0', [['돌아가시오', 64, 36, 26, F.sign, '#b02820'], ['우회로 없음', 64, 72, 18, F.sans, '#2a2a2a']], 1222), 0.52, 0.39, [L * 0.80, 1.35, 0.062]);
  for (const q of [0.8, L - 1.0]) { const b = grp(g, [q, 0, 0.85], 0.08 * (q > 2 ? -1 : 1)); for (const x of [-0.55, 0.55]) { bx(b, [x - 0.02, 0, -0.18], [x + 0.02, 0.92, -0.14], M({ color: 0x5a5a56 })); bx(b, [x - 0.02, 0, 0.14], [x + 0.02, 0.92, 0.18], M({ color: 0x5a5a56 })); } for (const y of [0.40, 0.72]) bx(b, [-0.66, y, 0.15], [0.66, y + 0.17, 0.185], M({ map: board(128, 16, (c, n, h) => { c.fillStyle = '#e8e4d8'; c.fillRect(0, 0, n, h); c.fillStyle = '#c8401c'; for (let i = -1; i < 8; i++) { c.beginPath(); c.moveTo(i * 18, h); c.lineTo(i * 18 + 9, h); c.lineTo(i * 18 + 17, 0); c.lineTo(i * 18 + 8, 0); c.fill(); } }, 1223) })); }
  const c = Y.cone(); c.position.set(L * 0.5, 0, 0.7); g.add(c); return g;
}
export function town(g, time, { gy, RISE, ground, asph, house, pole, wires }) {
  const N = time === 'night', q = grp(g), rd = grp(g); rd.userData.chunk = 'road2'; q.userData.chunk = 'town';
  const tl = (s) => M({ map: tiles(8, 8, s, 1062, '#5a564e', 18) }), hill = (z) => gy(z) - 0.06 + Math.max(0, -31 - z) * 0.13;
  // 땅: 집 사이의 빈틈으로도 바닥이 보인다
  ground(rd, -90, 90, -85, 22, hill, M({ map: paint([104, 100, 92], 1230, { n: 256, amp: 9, stains: 16, cracks: 6 }) }), 4, 60, 4);
  // 큰길 이쪽 보도, 연석, 길, 건너편 보도
  ground(rd, -90, 90, 20, 22.1, () => 0.02, tl([130, 126, 120]), 2, 1, 8); ground(rd, -90, -16, 13.2, 20, () => 0.015, tl([132, 126, 118]), 2, 1, 6); ground(rd, 14, 90, 13.2, 20, () => 0.015, tl([126, 124, 120]), 2, 1, 6); bx(rd, [-90, -0.2, 22.1], [90, 0.035, 22.28], M({ map: speck([150, 148, 140], 16, 1060) }), { cast: false });
  ground(rd, -90, 90, 22.2, 34, () => -0.09, asph(), 2.4, 4, 16); bx(rd, [-90, -0.2, 33.9], [90, 0.035, 34.08], M({ map: speck([150, 148, 140], 16, 1060) }), { cast: false }); ground(rd, -90, 90, 34, 80, () => 0.02, tl([124, 122, 116]), 2, 2, 8); for (let x = -86; x < 88; x += 4) bx(rd, [x, -0.088, 28.0], [x + 2, -0.084, 28.15], M({ color: 0xb8b090 }), { cast: false }); for (const z of [22.62, 33.5]) bx(rd, [-90, -0.088, z], [90, -0.084, z + 0.10], M({ color: 0xa8a48c }), { cast: false });
  // 길가 난간. 버스 문이 열리는 데와 골목 어귀만 트였다. 어귀에는 말뚝이 섰다
  for (const [a, b] of [[-80, -6.6], [-2.9, -2.5], [2.5, 80]]) fence(rd, a, b, 21.95); for (const x of [-1.55, -0.5, 0.55, 1.6]) { cyl(rd, 0.075, 0.085, 0.82, 12, MP({ color: 0x3a3e3c, shininess: 40 }), [x, 0.43, 21.85]); cyl(rd, 0.079, 0.079, 0.07, 12, M({ color: 0xd8b830 }), [x, 0.68, 21.85]); }
  hoard(g, -10.3, 13.9, 22.0, 1, 1); hoard(g, 10.9, 14.3, 22.0, -1, 2);
  // 큰길 이쪽으로 이어지는 집들 (앞이 +z)
  { let x = -18.1, i = 0; for (const [w, f, k] of [[8.4, 4, 4], [9.6, 3, 1], [7.8, 5, 3], [9.2, 2, 0], [8.6, 4, 2], [9.4, 3, 4], [8.0, 4, 1]]) { x -= w; block(g, [x, 0, 14 + (i % 2) * 0.35], 0, w, 9, f, k, 101 + i++, N); } } { let x = 18.3, i = 0; for (const [w, f, k] of [[8.8, 3, 0], [8.0, 5, 3], [9.4, 2, 2], [8.2, 4, 4], [9.8, 3, 1], [8.4, 4, 3], [9.0, 3, 0]]) { block(g, [x, 0, 14.3 - (i % 2) * 0.3], 0, w, 9, f, k, 111 + i++, N); x += w; } }
  // 건너편 (앞이 -z)과 그 뒷줄
  { let x = 30, i = 0; for (const [w, f, k] of [[9, 4, 1], [8, 3, 3], [10, 5, 0], [9, 3, 4], [9, 4, 2], [9, 3, 1]]) { block(g, [x + w, 0, 36], PI, w, 9, f, k, 121 + i, N); block(g, [-x, 0, 36], PI, w, 9, 7 - f, (k + 2) % 5, 131 + i++, N); x += w; } for (let j = 0; j < 14; j++) block(g, [-66 + j * 10 + 9, -0.5, 49 + (j * 7 % 3)], PI, 9, 9, 3 + (j * 5 % 4), (j * 3) % 5, 141 + j, N); }
  // 큰길의 두 끝을 막아 선 건물
  for (const s of [-1, 1]) for (let j = 0; j < 4; j++) block(g, [s * 86, 0, s < 0 ? 40 - j * 9 + 9 : 13 + j * 9 - 9], s < 0 ? PI / 2 : -PI / 2, 9, 9, 4 + j % 2, (j + (s > 0 ? 2 : 0)) % 5, 161 + j + s * 5, N);
  for (const [x, z, c] of [[-22, 23.5, 0xa8a49a], [-31, 23.5, 0x6a2a28], [27, 23.5, 0x2a3a34], [-9, 32.6, 0x8a8e92], [16, 32.6, 0xc8c4b4], [36, 32.6, 0x24303a]]) { const k = Y.sedan({ color: c }); k.position.set(x, -0.09, z); k.rotation.y = z > 30 ? PI : 0; const h = grp(g); h.userData.chunk = 'cars'; h.add(k); }
  // 무상빌라의 옆 골목 (오른쪽: 402호 창 아래)과 왼쪽 골목
  const lane = (x0, x1, z0, z1) => ground(rd, x0, x1, z0, z1, (z) => hill(z) + 0.03, asph(), 2.4, 20, 1); lane(10.5, 13.5, -62, -9.4); lane(-9.9, -6.5, -62, -15.2);
  const R = (x, z0, o) => { const h = grp(g, [x, hill(z0 + o.w / 2) + 0.06, z0], -PI / 2); house(h, { ...o, time, chunk: 'thR' }); }, L = (x, z1, o) => { const h = grp(g, [x, hill(z1 - o.w / 2) + 0.06, z1], PI / 2); house(h, { ...o, time, chunk: 'thL' }); };
  R(13.8, -17.2, { w: 7.6, d: 7.5, floors: 2, kind: 4, seed: 41, doorX: 0.7 }); R(13.8, -25.4, { w: 7.4, d: 7.5, floors: 2, kind: 2, seed: 42, doorX: 0.3 }); R(13.8, -34.0, { w: 7.8, d: 7.5, floors: 3, kind: 0, seed: 43, doorX: 0.5 }); R(13.8, -42.4, { w: 7.6, d: 7.5, floors: 2, kind: 3, seed: 44, doorX: 0.3 });
  L(-10.1, -15.6, { w: 7.4, d: 7.5, floors: 2, kind: 1, seed: 45, doorX: 0.6 }); L(-10.1, -23.8, { w: 7.6, d: 7.5, floors: 3, kind: 3, seed: 46, doorX: 0.3 }); L(-10.1, -32.2, { w: 7.8, d: 7.5, floors: 2, kind: 2, seed: 47, doorX: 0.5 });
  for (const [x, w, f, k, s] of [[-5.6, 7.4, 3, 2, 48], [2.2, 7.6, 2, 4, 49]]) house(grp(g, [x, hill(-34) + 0.06, -33.6]), { w, d: 7, floors: f, kind: k, seed: s, time, chunk: 'thL' });
  pole(g, 13.35, hill(-22.4), -22.4, N, { arm: -1, power: 60, tag: 'street4' }); pole(g, -6.75, hill(-19.5), -19.5, N, { arm: -1, power: 55, tag: 'street5' }); pole(g, 13.35, hill(-44), -44, false, { arm: -1 }); wires(g, [13.35, hill(-22.4), -22.4], [13.35, hill(-44), -44], 4); wires(g, [13.35, hill(-22.4), -22.4], [9.4, RISE + 1.2, -9.8], 3); wires(g, [-6.75, hill(-19.5), -19.5], [-2.15, gy(-9.6), -9.6], 3);
  { const h = grp(g); h.userData.chunk = 'cars'; const k = Y.sedan({ color: 0x5a6068 }); k.position.set(12.4, hill(-31) + 0.03, -31.5); k.rotation.y = PI / 2; h.add(k); const u = (o, x, z, a) => { o.position.set(x, hill(z) + 0.03, z); o.rotation.y = a; h.add(o); }; u(Y.jars(), 11.0, -18.4, PI / 2); u(Y.bike(), 13.0, -25.2, 0.1); u(Y.clothesBin(), 13.45, -19.4, -PI / 2); u(Y.crates(3, 4), 10.95, -26.6, 0); u(Y.garden(2, 5), -9.6, -22.0, PI / 2); u(Y.sofa(), -9.4, -28.0, PI / 2); }
  // 옆 동네의 지붕들과 뒤쪽 언덕 동네
  let s = 201; const rr = rng(77); for (let i = 0; i < 4; i++) for (let j = 0; j < 7; j++) { const z = -4 - j * 9.4 - rr() * 1.2, w = 7 + rr() * 1.6; if (i === 0 && j === 0) { block(g, [22.6, hill(z), z], 0, w, 8, 2, 1, s++, N); continue; } block(g, [22.4 + i * 10.6 + rr(), hill(z), z], rr() < 0.5 ? 0 : 0.04, w, 7.4, 2 + (rr() < 0.35 ? 1 : 0) + (i > 2 ? 1 : 0), rr() * 5 | 0, s++, N); block(g, [-28.4 - i * 10.6 - rr(), hill(z), z], rr() < 0.5 ? 0 : -0.04, w, 7.4, 2 + (rr() < 0.4 ? 1 : 0) + (i > 2 ? 1 : 0), rr() * 5 | 0, s++, N); }
  for (let j = 0; j < 4; j++) for (let i = 0; i < 4; i++) { const z = -45 - j * 10 - rr(); block(g, [-20 + i * 9.6 + (j % 2) * 3, hill(z) + 0.2, z], 0, 7.6 + rr(), 7, 2 + (rr() * 2 | 0), rr() * 5 | 0, s++, N); }
  // 먼 아파트 단지와 산
  const A = rng(31); for (const [a0, n] of [[0.28, 6], [1.15, 7], [2.45, 5], [3.55, 5], [5.35, 5]]) for (let i = 0; i < n; i++) { const a = a0 + i * 0.145 + A() * 0.03, R0 = 97 + A() * 7; tower(g, Math.cos(a) * R0, Math.sin(a) * R0, 13 + A() * 5, 30 + A() * 17, time, i); }
  { const h = grp(g); h.userData.chunk = 'ridge'; const C = { day: [0x8b9690, 0xa3aaa4], morning: [0x8c8478, 0xb0a08a], night: [0x0c0f16, 0x12151d] }[time]; ridge(h, 116, -20, 21, C[0], 1.3); ridge(h, 122, -20, 33, C[1], 4.1); }
}
// 엄마 집 골목(home.js)의 둘레. 북쪽 끝은 집이 막아선 막다른 골목이고, 남쪽 끝은 차가 가로막아 선 갈림길이다. 땅은 y=G
export function homeTown(g, G, { ground, asph, house }) {
  const rd = grp(g); rd.userData.chunk = 'road2'; const tl = M({ map: tiles(8, 8, [156, 148, 136], 1230, '#7a7468', 14) }), H = (x, z, ry, o) => house(grp(g, [x, G, z], ry), { time: 'day', chunk: 'hm' + (z > 0 ? 'S' : 'N'), ...o });
  ground(rd, -95, 95, -95, 95, () => G - 0.05, M({ map: paint([116, 108, 94], 1230, { n: 256, amp: 9, stains: 16, cracks: 6 }) }), 4, 4, 4);
  ground(rd, -60, 60, 28, 33.4, () => G - 0.004, asph(), 2.4, 3, 12); ground(rd, -60, 60, 33.4, 34.3, () => G + 0.05, tl, 2, 1, 8); bx(rd, [-60, G - 0.05, 33.36], [60, G + 0.052, 33.42], M({ color: 0x9a968a }));
  // 골목에 이어지는 집들과 뒤가 비어 보이던 자리
  H(-5.3, 22.9, PI / 2, { w: 4.6, floors: 2, kind: 3, seed: 52, doorX: 0.4 }); H(-5.3, 27.8, PI / 2, { w: 4.6, floors: 2, kind: 1, seed: 53, doorX: 0.6 }); H(-0.16, 17.3, -PI / 2, { w: 5.0, floors: 2, kind: 2, seed: 54, doorX: 0.35 }); H(-0.16, 22.6, -PI / 2, { w: 5.2, floors: 1, kind: 4, seed: 55, doorX: 0.6 });
  H(-5.3, -19.9, PI / 2, { w: 6.0, floors: 1, kind: 1, seed: 56, doorX: 0.4 }); H(-0.16, -25.9, -PI / 2, { w: 6.4, floors: 2, kind: 0, seed: 57, doorX: 0.6 });
  // 북쪽 막다른 집과 남쪽 갈림길 건너편 집들
  H(-7.2, -25.95, 0, { w: 9.0, floors: 2, kind: 3, seed: 58, doorX: 0.52 }); { let x = -33.5, i = 0; for (const [w, f, k] of [[7.4, 2, 2], [7.0, 3, 4], [7.6, 2, 0], [7.2, 2, 3], [7.8, 3, 1], [7.0, 2, 2], [7.4, 2, 4]]) { x += w + 0.35; H(x, 34.35, PI, { w, floors: f, kind: k, seed: 61 + i++, doorX: 0.3 + (i % 3) * 0.2 }); } }
  // 갈림길에 세워 둔 차와 길가 말뚝
  { const h = grp(g); h.userData.chunk = 'cars'; for (const [x, z, c] of [[-2.75, 27.35, 0xc8c4b4], [8.5, 32.3, 0x5a6068], [-15, 32.3, 0x6a2a28]]) { const k = Y.sedan({ color: c }); k.position.set(x, G, z); h.add(k); } for (const x of [-5.02, -0.44]) { cyl(rd, 0.075, 0.085, 0.82, 12, MP({ color: 0x3a3e3c, shininess: 40 }), [x, G + 0.43, 27.35]); cyl(rd, 0.079, 0.079, 0.07, 12, M({ color: 0xd8b830 }), [x, G + 0.68, 27.35]); } }
  { const h = grp(g); h.userData.chunk = 'cars'; const u = (o, x, z, a) => { o.position.set(x, G + 0.05, z); o.rotation.y = a; h.add(o); }; u(Y.garden(2, 5), -4.9, -23.0, PI / 2); u(Y.jars(), -1.0, -25.2, 0); u(Y.clothesBin(), -0.55, 20.0, -PI / 2); u(Y.bike(), -4.9, 20.4, 0.08); }
  // 뒷줄의 집들과 그 너머 동네
  let s = 301; const rr = rng(79); for (let i = 0; i < 4; i++) for (let j = 0; j < 9; j++) { const z = 26 - j * 9.2 - rr(); block(g, [9.4 + i * 10.4 + rr(), G, z], 0, 7.2 + rr() * 1.6, 7.6, 2 + (rr() < 0.35 ? 1 : 0) + (i > 2 ? 1 : 0), rr() * 5 | 0, s++, false); block(g, [-21.6 - i * 10.4 - rr(), G, z], 0, 7.2 + rr() * 1.6, 7.6, 2 + (rr() < 0.4 ? 1 : 0) + (i > 2 ? 1 : 0), rr() * 5 | 0, s++, false); }
  for (let j = 0; j < 3; j++) for (let i = 0; i < 6; i++) { block(g, [-34 + i * 10.6 + (j % 2) * 3, G, -36 - j * 10 - rr()], 0, 7.8 + rr(), 7.4, 2 + (rr() * 2 | 0) + (j > 1 ? 1 : 0), rr() * 5 | 0, s++, false); block(g, [-26 + i * 10.6 + (j % 2) * 3, G, 46 + j * 10 + rr()], PI, 7.8 + rr(), 7.4, 2 + (rr() * 2 | 0) + (j > 1 ? 1 : 0), rr() * 5 | 0, s++, false); }
  const A = rng(37); for (const [a0, n] of [[1.1, 6], [2.7, 5], [4.35, 6], [5.7, 4]]) for (let i = 0; i < n; i++) { const a = a0 + i * 0.145 + A() * 0.03, R0 = 99 + A() * 7; tower(g, Math.cos(a) * R0, Math.sin(a) * R0, 13 + A() * 5, 28 + A() * 17, 'day', i); }
  { const h = grp(g); h.userData.chunk = 'ridge'; ridge(h, 116, -20, 21, 0x8b9690, 2.1); ridge(h, 122, -20, 33, 0xa3aaa4, 0.7); }
}

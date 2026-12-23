// 밤 버스 안 (프롤로그). 초아는 오른쪽 창가에 앉아 있다. 앞이 -z, 오른쪽 창이 +x, 바닥 y=0
// Road, Far는 게임에서 뒤로(+z) 흘려보낸다. Road는 24m마다, Far는 40m마다 되풀이된다
import * as THREE from 'three';
import { TEX, M, MP, Mglow, canvasTex } from './ps1.js';
import { add, bx, rb, tube, cyl, sph, puff } from './kit.js';

const PI = Math.PI, HW = 1.2, TOP = 1.95, ZF = -5.0, ZB = 1.5;

function seat(parent, x, z, tint) {
  const g = new THREE.Group(); g.position.set(x, 0, z); parent.add(g);
  const fab = M({ map: canvasTex(32, (c, n, r) => {
    for (let y = 0; y < n; y++) for (let xx = 0; xx < n; xx++) { const k = (r() - 0.5) * 16 + ((xx + y) % 8 < 2 ? 12 : 0); c.fillStyle = `rgb(${tint[0] + k | 0},${tint[1] + k | 0},${tint[2] + k | 0})`; c.fillRect(xx, y, 1, 1); }
  }, { repeat: [2, 3], seed: 503 }) });
  const dark = MP({ color: 0x1e2024, shininess: 25 });
  puff(g, [0.215, 0.07, 0.24], [0.35, 0.7, 0.35], fab, [0, 0.42, 0.0]);
  const b = new THREE.Group(); b.position.set(0, 0.42, 0.24); b.rotation.x = 0.16; g.add(b);
  puff(b, [0.22, 0.38, 0.06], [0.3, 0.4, 0.7], fab, [0, 0.36, 0]);
  rb(b, [-0.2, 0.02, 0.045], [0.2, 0.62, 0.07], dark, 0.02, 2);                 // 등판 뒤 플라스틱
  rb(b, [-0.15, 0.12, 0.07], [0.15, 0.3, 0.085], M({ color: 0x2c2e34 }), 0.01, 1);   // 그물 주머니
  bx(b, [-0.13, 0.3, 0.07], [0.02, 0.34, 0.082], M({ color: 0xc8c0a8 }), { cast: false });   // 꽂힌 전단
  puff(b, [0.155, 0.1, 0.065], [0.5, 0.6, 0.8], fab, [0, 0.76, -0.005]);          // 머리 받침
  puff(b, [0.16, 0.085, 0.07], [0.4, 0.5, 0.8], M({ map: TEX.fabric([206, 204, 196], [1, 1], 509, 8) }), [0, 0.785, -0.003]);   // 흰 덮개
  rb(b, [-0.12, 0.6, 0.06], [0.12, 0.635, 0.105], dark, 0.012, 2);             // 손잡이
  for (const s of [-1, 1]) rb(g, [s * 0.235 - 0.022, 0.56, -0.12], [s * 0.235 + 0.022, 0.6, 0.2], dark, 0.012, 1);
  rb(g, [-0.18, 0, 0.0], [0.18, 0.35, 0.16], M({ color: 0x24262a }), 0.01, 1);
  return g;
}
// 앞자리 승객의 뒤통수와 어깨 (얼굴은 어디에서도 보이지 않는다)
function rider(parent, x, z, { hair = 0x14100e, coat = [40, 44, 56], lean = 0, cap = null, y = 1.13 }) {
  const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.z = lean; parent.add(g);
  sph(g, 0.098, M({ map: TEX.fabric([(hair >> 16) + 6, (hair >> 8 & 255) + 5, (hair & 255) + 5], [3, 2], 521, 14) }), [0, 0.06, 0], [0.92, 1.14, 1.05], 12, 9);
  cyl(g, 0.05, 0.055, 0.1, 8, M({ color: 0x8a6a56 }), [0, -0.07, 0.0]);
  puff(g, [0.21, 0.14, 0.11], [0.7, 0.8, 0.8], M({ map: TEX.fabric(coat, [2, 1], 523, 10) }), [0, -0.23, 0]);
  if (cap) { sph(g, 0.106, M({ color: cap }), [0, 0.085, 0], [0.95, 0.95, 1.05], 12, 8); rb(g, [-0.07, 0.06, -0.2], [0.07, 0.075, -0.08], M({ color: cap }), 0.006, 1); }
  return g;
}

// 앞 유리 위의 빨간 시계. 시각마다 그림을 따로 뽑아 게임에서 바꿔 끼운다 (export.html)
export const clockTex = hm => canvasTex(64, (c, n, r, h) => {
  c.fillStyle = '#080204'; c.fillRect(0, 0, n, h); c.fillStyle = '#ff3a20';
  const G = { 0: [7, 5, 5, 5, 7], 1: [2, 6, 2, 2, 7], 2: [7, 1, 7, 4, 7], 3: [7, 1, 7, 1, 7], 4: [5, 5, 7, 1, 1], 5: [7, 4, 7, 1, 7], 6: [7, 4, 7, 5, 7], 7: [7, 1, 1, 1, 1], 8: [7, 5, 7, 5, 7], 9: [7, 5, 7, 1, 7] };
  let x = 7;
  for (const ch of hm) {
    if (ch === ':') { c.fillRect(x, 4.6, 2.6, 2.2); c.fillRect(x, 9.8, 2.6, 2.2); x += 6; continue; }
    G[ch].forEach((row, j) => { for (let i = 0; i < 3; i++) if (row & (4 >> i)) c.fillRect(x + i * 3, 2 + j * 2.6, 2.6, 2.2); }); x += 12;
  }
}, { h: 16, seed: 547 });

export function busScene() {
  const root = new THREE.Group(); root.name = 'BusRoot';
  const g = new THREE.Group(); g.name = 'Cabin'; root.add(g);
  const panel = MP({ map: TEX.plain([118, 118, 124], 6, 531), shininess: 16 }), trim = MP({ color: 0x34363c, shininess: 30 });
  const len = ZB - ZF, zc = (ZB + ZF) / 2;
  // 바닥, 통로, 천장
  add(g, new THREE.PlaneGeometry(HW * 2, len), M({ map: TEX.fabric([44, 46, 54], [6, 14], 533, 10) }), [0, 0, zc], [-PI / 2, 0, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(0.42, len), M({ map: TEX.plain([72, 72, 76], 10, 535) }), [0, 0.004, zc], [-PI / 2, 0, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(HW * 2, len), M({ map: TEX.plain([168, 168, 170], 5, 537) }), [0, TOP, zc], [PI / 2, 0, 0], { cast: false });
  for (const s of [-1, 1]) {
    const X = s * HW, lo = Math.min(X, X + s * 0.05), hi = Math.max(X, X + s * 0.05);
    bx(g, [lo, 0, ZF], [hi, 0.8, ZB], panel); bx(g, [lo, 1.5, ZF], [hi, TOP, ZB], panel);
    bx(g, [Math.min(X - s * 0.03, X), 0.78, ZF], [Math.max(X - s * 0.03, X), 0.81, ZB], trim);
    // 창틀 기둥과 묶어 둔 커튼
    for (let z = ZF; z <= ZB; z += 1.6) {
      bx(g, [Math.min(X - s * 0.02, X + s * 0.05), 0.8, z - 0.045], [Math.max(X - s * 0.02, X + s * 0.05), 1.5, z + 0.045], trim);
      const cur = M({ map: TEX.fabric([92, 40, 44], [2, 1], 541, 14) });
      for (let k = 0; k < 4; k++) cyl(g, 0.017, 0.024, 0.68, 6, cur, [X - s * 0.045, 1.16, z + 0.07 + k * 0.032]);
    }
    tube(g, [[X - s * 0.045, 1.505, ZF], [X - s * 0.045, 1.505, ZB]], 0.008, MP({ color: 0x9a9aa0 }), 2, 6);
    // 짐칸: 아래로 약한 독서등과 파란 띠등
    rb(g, [Math.min(X, X - s * 0.42), 1.6, ZF], [Math.max(X, X - s * 0.42), 1.64, ZB], panel, 0.01, 1);
    rb(g, [Math.min(X - s * 0.4, X - s * 0.43), 1.6, ZF], [Math.max(X - s * 0.4, X - s * 0.43), 1.73, ZB], trim, 0.01, 1);
    bx(g, [Math.min(X - s * 0.4, X - s * 0.412), 1.592, ZF], [Math.max(X - s * 0.4, X - s * 0.412), 1.6, ZB], Object.assign(Mglow(0x3a68d8, 1.1), { name: 'GLOW_STRIP' }), { cast: false });
    for (let k = 0; k < 5; k++) { const z = 0.1 - k * 0.8; cyl(g, 0.022, 0.022, 0.008, 10, Mglow(0xffe2b0, k === 2 && s < 0 ? 1.4 : 0.05), [X - s * 0.2, 1.597, z], [0, 0, 0], { cast: false }); }
  }
  bx(g, [-HW, 0, ZB], [HW, TOP, ZB + 0.05], panel);
  // 짐칸 위 가방
  puff(g, [0.15, 0.1, 0.24], [0.5, 0.6, 0.5], M({ map: TEX.fabric([60, 52, 44], [2, 1], 543, 10) }), [0.98, 1.75, -1.3]);
  puff(g, [0.13, 0.11, 0.2], [0.5, 0.6, 0.5], M({ map: TEX.fabric([36, 48, 66], [2, 1], 545, 10) }), [-1.0, 1.75, -2.4]);

  // 좌석: 통로 양쪽으로 둘씩. 초아는 오른쪽 창가(x 0.9, z 0)
  const tint = [58, 62, 92];
  for (let k = 0; k < 5; k++) for (const x of [-0.92, -0.44, 0.44, 0.92]) { if (k === 0 && x === 0.92) continue; seat(g, x, -0.82 * k, tint); }
  // 승객 여섯: 게임에서 한 명씩 내린다 (Rider0이 가장 먼저). 초아까지 일곱이다
  const R = [
    [-0.44, 4, { hair: 0x2a2622, coat: [66, 58, 74] }],
    [0.92, 4, { hair: 0x4a4844, coat: [58, 70, 58], lean: -0.12 }],
    [-0.44, 3, { cap: 0x23262e, coat: [30, 32, 38] }],
    [0.44, 3, { hair: 0x201814, coat: [96, 78, 62], lean: 0.05 }],
    [-0.92, 1, { hair: 0x2c1c12, coat: [92, 84, 80], lean: 0.3 }],
    [0.44, 2, { lean: 0.22, coat: [70, 62, 50] }],
  ];
  R.forEach(([x, k, o], i) => { rider(root, x, -0.82 * k + 0.12, o).name = `Rider${i}`; });

  // 앞: 운전석 칸막이, 앞 유리, 빨간 시계
  bx(g, [-HW, 0, ZF + 0.55], [-0.25, 1.0, ZF + 0.58], trim);
  bx(g, [-HW, 0, ZF - 0.05], [HW, 0.75, ZF], trim); bx(g, [-HW, 1.62, ZF - 0.05], [HW, TOP, ZF], panel);
  for (const x of [-HW, 0, HW]) bx(g, [x - 0.03, 0.75, ZF - 0.04], [x + 0.03, 1.62, ZF], trim);
  rider(g, -0.72, ZF + 0.42, { y: 1.05, cap: 0x101418, coat: [70, 84, 104] });
  rb(g, [0.12, 1.68, ZF], [0.72, 1.86, ZF + 0.05], M({ color: 0x0a0a0c }), 0.01, 1);
  add(g, new THREE.PlaneGeometry(0.54, 0.14), Mglow(0xffffff, 1.2), [0.42, 1.77, ZF + 0.053], [0, 0, 0], { cast: false }).material = Object.assign(M({ color: 0, emissive: 0xffffff, emissiveIntensity: 1.3, emissiveMap: clockTex('22:40') }), { name: 'BUS_CLOCK' });

  // ---------- 창밖 ----------
  const road = new THREE.Group(); road.name = 'Road'; root.add(road);
  const far = new THREE.Group(); far.name = 'Far'; root.add(far);
  const still = new THREE.Group(); still.name = 'Still'; root.add(still);
  const B = (c) => new THREE.MeshBasicMaterial({ color: c }), nc = { cast: false, recv: false };
  add(still, new THREE.PlaneGeometry(160, 160), B(0x07080b), [0, -1.3, 0], [-PI / 2, 0, 0], nc);
  const sky = new THREE.MeshBasicMaterial({ map: canvasTex(16, (c, n, r, h) => { const gr = c.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#04060c'); gr.addColorStop(0.7, '#0c1220'); gr.addColorStop(1, '#2a2024'); c.fillStyle = gr; c.fillRect(0, 0, n, h); }, { h: 64 }) });
  for (const [x, z, ry] of [[48, 0, -PI / 2], [-48, 0, PI / 2], [0, -60, 0]]) add(still, new THREE.PlaneGeometry(130, 34), sky, [x, 15, z], [0, ry, 0], nc);
  // 앞차들의 빨간 불 (막힌 길)
  for (const [x, z] of [[-0.6, -9], [2.6, -13], [-0.8, -17], [2.8, -22], [-3.6, -15], [-0.5, -27], [2.7, -33]]) for (const s of [-0.62, 0.62]) bx(still, [x + s - 0.12, -0.6, z], [x + s + 0.12, -0.48, z + 0.05], B(0xd01810), nc);
  for (let z = -48; z <= 36; z += 24) {
    // 가로등과 그 아래 방음벽 / 가드레일
    cyl(road, 0.07, 0.09, 7, 6, B(0x1a1c20), [5.2, 2.1, z], [0, 0, 0], nc); bx(road, [3.7, 5.5, z - 0.07], [5.2, 5.6, z + 0.07], B(0x1a1c20), nc);
    bx(road, [3.5, 5.42, z - 0.14], [4.3, 5.52, z + 0.14], B(0xffc070), nc);
    bx(road, [4.6, -0.75, z - 12], [4.66, -0.45, z + 12], B(0x3a3c42), nc);
    for (let k = -12; k < 12; k += 2) { bx(road, [4.66, -1.3, z + k], [4.74, -0.45, z + k + 0.1], B(0x22242a), nc); if (k % 4 === 0) bx(road, [4.58, -0.63, z + k], [4.6, -0.56, z + k + 0.07], B(0xc88830), nc); }
    for (let k = -12; k < 12; k += 6) bx(road, [2.15, -1.298, z + k], [2.27, -1.295, z + k + 2.4], B(0x4a4c50), nc);
    for (let k = -12; k < 12; k += 8) for (const s of [-0.55, 0.55]) bx(road, [-6.5 + s - 0.13, -0.6, z + k], [-6.5 + s + 0.13, -0.46, z + k + 0.05], B(0xfff2d8), nc);   // 맞은편 전조등
  }
  let sd = 77; const r = () => ((sd = (sd * 1664525 + 1013904223) >>> 0) / 4294967296);
  // 먼 건물과 산: 40m마다 되풀이. 창 불빛은 몇 개만
  const blk = [];
  for (let i = 0; i < 9; i++) blk.push([18 + r() * 16, i * 4.4 + r() * 2, 2.4 + r() * 2.4, 3 + r() * 10, Array.from({ length: 7 }, () => [r(), r(), r()])]);
  for (const side of [1, -1]) for (let rep = -2; rep <= 1; rep++) for (const [x, z, w, h, ws] of blk) {
    const zz = rep * 40 + z;
    bx(far, side > 0 ? [x, -1.3, zz] : [-x - 0.5, -1.3, zz], side > 0 ? [x + 0.5, -1.3 + h, zz + w] : [-x, -1.3 + h, zz + w], B(0x0a0c12), nc);
    for (const [a, b, c] of ws) if (b * h > 1.2) { const yy = -1.3 + Math.floor(b * h / 0.7) * 0.7, zq = zz + Math.floor(a * w / 0.6) * 0.6; const X = side > 0 ? x - 0.02 : -x + 0.02; bx(far, [X - 0.01, yy, zq], [X + 0.01, yy + 0.3, zq + 0.28], B(c < 0.7 ? 0xc89850 : 0x8098b8), nc); }
  }
  return root;
}

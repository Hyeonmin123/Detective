// 방 안의 소품: 책상, 의자, 창과 블라인드, 침대, 옷장, 러그와 좌식 테이블, 에어컨
// 벽에 붙는 것은 props.js와 같은 로컬 규칙 (x = 보는 사람의 오른쪽, z = 벽에서 나오는 쪽)
import * as THREE from 'three';
import { TEX, M, MP, Mglow, ps1 } from './ps1.js';
import { add, bx, rb, slab, lathe, tube, cyl, sph, puff, drape, blob } from './kit.js';

const PI = Math.PI;
const rnd = (seed) => { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); };

// ======================= 책상 =======================
// 폭 w(x), 깊이 0.6(z), 높이 0.73. 서랍장은 -x 쪽(창 쪽)
// opt: laptop 'open'|'closed', phone 'desk'|'none', lamp on/off, phoneLit
export function desk({ w = 1.25, laptop = 'closed', phone = 'desk', lampOn = true, phoneLit = false }) {
  const g = new THREE.Group();
  const hw = w / 2, d = 0.6, H = 0.73;
  const top = MP({ map: TEX.wood([1, 2], [204, 178, 140]), shininess: 18 });
  const body = MP({ map: TEX.plain([230, 228, 222], 3), shininess: 16 });
  const hm = MP({ color: 0x9a9a9e, shininess: 60, specular: 0x555555 });
  // 상판
  rb(g, [-hw, H - 0.03, 0], [hw, H, d], top, 0.008, 2);
  // 서랍장 (3단)
  bx(g, [-hw + 0.01, 0.02, 0.02], [-hw + 0.41, H - 0.03, d - 0.02], body);
  for (let i = 0; i < 3; i++) {
    const y0 = 0.04 + i * 0.22, y1 = y0 + 0.205;
    rb(g, [-hw + 0.012, y0, d - 0.02], [-hw + 0.408, y1, d - 0.002], body, 0.006, 2);
    rb(g, [-hw + 0.15, y1 - 0.05, d - 0.002], [-hw + 0.27, y1 - 0.038, d + 0.016], hm, 0.005, 2);
  }
  // 반대쪽 다리 판, 뒤 가림판
  rb(g, [hw - 0.025, 0, 0.02], [hw - 0.005, H - 0.03, d - 0.02], body, 0.005);
  bx(g, [-hw + 0.41, 0.35, 0.02], [hw - 0.025, H - 0.03, 0.035], body);

  const T = H;   // 책상 위 높이
  // ---- 노트북 ----
  const lap = new THREE.Group();
  lap.position.set(0.02, T, 0.34); lap.rotation.y = 0.06;
  const alu = MP({ color: 0xa8aab0, shininess: 50, specular: 0x444444 });
  rb(lap, [-0.165, 0, -0.115], [0.165, 0.014, 0.115], alu, 0.006, 2);
  if (laptop === 'open') {
    bx(lap, [-0.15, 0.0141, -0.1], [0.15, 0.0145, 0.02], M({ map: TEX.keyboard() }), { cast: false });
    const lid = new THREE.Group();
    lid.position.set(0, 0.014, -0.115); lid.rotation.x = -1.8 + PI / 2;
    rb(lid, [-0.165, 0, -0.006], [0.165, 0.22, 0.0], alu, 0.006, 2);
    bx(lid, [-0.155, 0.01, 0.0002], [0.155, 0.21, 0.001], Mglow(0x5a6a8a, 0.8), { cast: false });
    lap.add(lid);
  } else {
    rb(lap, [-0.165, 0.014, -0.115], [0.165, 0.022, 0.115], alu, 0.005, 2);
    bx(lap, [-0.165, 0.0135, 0.114], [0.165, 0.0145, 0.1155], M({ color: 0x3a3a3e }), { cast: false });
    // 뚜껑 위의 포스트잇 두 장
    bx(lap, [0.06, 0.0221, -0.04], [0.11, 0.0225, 0.01], M({ color: 0xf0e070 }), { cast: false });
    bx(lap, [0.08, 0.0221, 0.02], [0.13, 0.0225, 0.07], M({ color: 0xf0a0b0 }), { cast: false }).rotation.y = 0.3;
  }
  g.add(lap);

  // ---- 휴대폰 (충전 중) ----
  if (phone === 'desk') {
    const ph = new THREE.Group(); ph.name = 'DeskPhone';
    ph.position.set(0.36, T, 0.44); ph.rotation.y = -0.35;
    rb(ph, [-0.037, 0, -0.077], [0.037, 0.008, 0.077], MP({ color: 0x1a1a1e, shininess: 70, specular: 0x555555 }), 0.008, 2);
    bx(ph, [-0.033, 0.0081, -0.072], [0.033, 0.0085, 0.072], phoneLit ? Object.assign(M({ color: 0, emissive: 0xffffff, emissiveMap: TEX.phoneLock(), emissiveIntensity: 1 }), { name: 'SCREEN_PHONE' }) : MP({ color: 0x08090c, shininess: 90, specular: 0x777777 }), { cast: false });
    if (phoneLit) { const pl = new THREE.PointLight(0xc8d8ff, 0.05, 1.2, 2); pl.userData.tag = 'deskphone'; pl.position.set(0, 0.12, 0); ph.add(pl); }
    g.add(ph);
    // 충전 줄: 휴대폰 아래에서 책상 뒤로 넘어간다
    const p0 = new THREE.Vector3(0, 0.004, 0.077).applyMatrix4(ph.matrix.compose(ph.position, ph.quaternion, ph.scale));
    tube(g, [[p0.x, p0.y, p0.z], [p0.x + 0.05, T + 0.004, p0.z + 0.06], [0.48, T + 0.004, 0.3], [0.5, T + 0.004, 0.05], [0.5, T - 0.03, 0.01], [0.5, 0.5, 0.01]], 0.0025, M({ color: 0xf0f0f0 }), 40, 4);
  }

  // ---- 스탠드 (경첩 팔) ----
  const lampM = MP({ color: 0x2c2c30, shininess: 40 });
  lathe(g, [[0, 0], [0.075, 0], [0.075, 0.012], [0.06, 0.022], [0.015, 0.026], [0, 0.026]], 16, lampM, [0.5, T, 0.12]);
  tube(g, [[0.5, T + 0.025, 0.12], [0.49, T + 0.2, 0.13], [0.47, T + 0.38, 0.15]], 0.008, lampM, 8, 6);
  sph(g, 0.014, lampM, [0.47, T + 0.38, 0.15]);
  tube(g, [[0.47, T + 0.38, 0.15], [0.4, T + 0.42, 0.25], [0.33, T + 0.43, 0.33]], 0.007, lampM, 8, 6);
  const head = new THREE.Group();
  head.position.set(0.33, T + 0.43, 0.33); head.rotation.set(0.35, 0, 0.45);
  lathe(head, [[0.012, 0.02], [0.03, 0.0], [0.065, -0.07], [0.068, -0.075]], 16, lampM, [0, 0, 0]);
  lathe(head, [[0, -0.04], [0.02, -0.04], [0.025, -0.05], [0, -0.06]], 10, lampOn ? Object.assign(Mglow(0xffd8a0, 1.6), { name: 'GLOW_LAMP' }) : MP({ color: 0xe8e4d8 }), [0, 0, 0], [0, 0, 0], { cast: false });
  g.add(head);
  g.userData.lampHead = new THREE.Vector3(0.33, T + 0.37, 0.36);

  // ---- 자료 더미 (2주 동안 모은 것) ----
  const r = rnd(5);
  const pile = (x, z, n, ry0, seedBase, mixTable) => {
    let y = T;
    for (let i = 0; i < n; i++) {
      const tex = TEX.paper(seedBase + i, mixTable && i % 3 === 0 ? 'table' : 'text');
      add(g, new THREE.BoxGeometry(0.21, 0.0012, 0.297), M({ map: tex }), [x + (r() - 0.5) * 0.02, y + 0.0006, z + (r() - 0.5) * 0.02], [0, ry0 + (r() - 0.5) * 0.12, 0], { cast: i === n - 1 });
      y += 0.0013;
    }
    return y;
  };
  const ya = pile(-0.36, 0.26, 18, 0.1, 100, true);
  // 클리어 파일 (파란 반투명) 위에 얹힘
  add(g, new THREE.BoxGeometry(0.225, 0.003, 0.31), ps1(new THREE.MeshPhongMaterial({ color: 0x6a9ad0, transparent: true, opacity: 0.45, shininess: 80 })), [-0.355, ya + 0.0015, 0.26], [0, 0.05, 0], { cast: false });
  pile(-0.14, 0.44, 4, -0.5, 130, false);
  pile(0.2, 0.5, 3, 0.35, 140, true);
  pile(-0.05, 0.16, 6, -0.15, 150, true);
  // 세워 둔 바인더 세 권 (등이 방 쪽)
  for (const [x, c] of [[-0.6, 0x1e2a4a], [-0.55, 0x202022], [-0.5, 0x6a2020]]) {
    rb(g, [x - 0.022, T, 0.03], [x + 0.022, T + 0.3, 0.29], MP({ color: c, shininess: 30 }), 0.004, 1);
    bx(g, [x - 0.012, T + 0.18, 0.29], [x + 0.012, T + 0.26, 0.2905], M({ color: 0xe8e4d8 }), { cast: false });
    cyl(g, 0.007, 0.007, 0.002, 8, M({ color: 0x111111 }), [x, T + 0.08, 0.291], [PI / 2, 0, 0]);
  }
  // 형광펜, 볼펜
  for (const [x, z, ry, c] of [[0.12, 0.2, 0.4, 0xf8e830], [0.16, 0.22, 0.2, 0xff70a0], [-0.18, 0.56, -1.1, 0x2040a0]]) {
    cyl(g, 0.007, 0.007, 0.12, 8, MP({ color: c, shininess: 40 }), [x, T + 0.008, z], [0, ry, PI / 2]);
  }
  // 펜꽂이
  lathe(g, [[0.035, 0], [0.04, 0.1], [0.037, 0.1], [0.032, 0.004], [0, 0.004]], 12, MP({ color: 0x8a9aa8, shininess: 40 }), [-0.58, T, 0.48], [0, 0, 0]);
  for (const [dx, dz, c, t] of [[0.01, 0, 0x202020, 0.15], [-0.012, 0.008, 0xc02020, -0.12], [0, -0.012, 0x2050c0, 0.08]]) {
    cyl(g, 0.004, 0.004, 0.15, 6, M({ color: c }), [-0.58 + dx, T + 0.08, 0.48 + dz], [t, 0, -t]);
  }
  // 머그컵 (식은 커피)
  lathe(g, [[0, 0], [0.04, 0], [0.042, 0.09], [0.038, 0.09], [0.036, 0.006], [0, 0.006]], 14, MP({ color: 0xf0ece4, shininess: 60 }), [0.24, T, 0.2]);
  cyl(g, 0.036, 0.036, 0.002, 14, M({ color: 0x3a2418 }), [0.24, T + 0.07, 0.2]);
  add(g, new THREE.TorusGeometry(0.025, 0.006, 6, 12, PI), MP({ color: 0xf0ece4, shininess: 60 }), [0.282, T + 0.045, 0.2], [0, 0, -PI / 2]);
  // 탁상 달력 자리의 포스트잇 (벽에 붙은 것들)
  for (const [x, y, c, rz] of [[-0.25, 1.02, 0xf0e070, 0.05], [-0.17, 1.05, 0x90d0f0, -0.06], [-0.2, 0.96, 0xf0a0b0, 0.1], [0.05, 1.08, 0xf0e070, -0.03]]) {
    bx(g, [x - 0.035, y - 0.035, 0.001], [x + 0.035, y + 0.035, 0.002], M({ color: c }), { cast: false }).rotation.z = rz;
  }
  return g;
}

// ======================= 사무용 의자 =======================
// 원점 = 바닥 중심, 앉는 사람이 -z를 본다
export function officeChair() {
  const g = new THREE.Group();
  const blk = MP({ color: 0x1c1c20, shininess: 40 });
  const fab = M({ map: TEX.fabric([58, 60, 66], [2, 2], 91) });
  for (let i = 0; i < 5; i++) {
    const leg = new THREE.Group(); leg.rotation.y = i * 2 * PI / 5 + 0.3; g.add(leg);
    rb(leg, [0, 0.055, -0.022], [0.3, 0.09, 0.022], blk, 0.01, 2).rotation.z = 0.08;
    sph(leg, 0.028, blk, [0.29, 0.03, 0], [1, 1, 0.75], 8, 6);
  }
  lathe(g, [[0.05, 0.08], [0.03, 0.12], [0.03, 0.3], [0, 0.3]], 10, blk, [0, 0, 0]);
  cyl(g, 0.018, 0.018, 0.14, 8, MP({ color: 0xb0b0b4, shininess: 70 }), [0, 0.36, 0]);
  rb(g, [-0.12, 0.41, -0.12], [0.12, 0.44, 0.12], blk, 0.01);
  puff(g, [0.25, 0.05, 0.24], [0.35, 0.8, 0.35], fab, [0, 0.48, 0]);
  // 등받이 기둥과 등받이
  rb(g, [-0.03, 0.42, 0.18], [0.03, 0.62, 0.22], blk, 0.01).rotation.x = -0.1;
  puff(g, [0.22, 0.25, 0.04], [0.4, 0.4, 0.8], fab, [0, 0.86, 0.24], [-0.12, 0, 0]);
  // 팔걸이
  for (const s of [-1, 1]) {
    rb(g, [s * 0.25 - 0.015, 0.44, -0.02], [s * 0.25 + 0.015, 0.64, 0.02], blk, 0.008);
    rb(g, [s * 0.25 - 0.03, 0.64, -0.14], [s * 0.25 + 0.03, 0.665, 0.1], blk, 0.012, 2);
  }
  g.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
  return g;
}

// ======================= 벽 달력 =======================
export function wallCalendar(hi = false) {
  const g = new THREE.Group();
  const paper = M({ map: hi ? TEX.calendarHi() : TEX.calendar() });
  rb(g, [-0.15, -0.46, 0.002], [0.15, 0, 0.006], M({ color: 0xf6f4ee }), 0.002, 1, { cast: false });
  add(g, new THREE.PlaneGeometry(0.3, 0.46), paper, [0, -0.23, 0.0062], [0, 0, 0], { cast: false });
  rb(g, [-0.15, -0.46, 0.0], [0.15, 0, 0.002], M({ color: 0xdedad0 }), 0.002, 1, { cast: false });
  for (let i = 0; i < 14; i++) add(g, new THREE.TorusGeometry(0.006, 0.0012, 4, 8), MP({ color: 0x9a9a9a }), [-0.13 + i * 0.02, -0.004, 0.006], [0, PI / 2, 0], { cast: false });
  tube(g, [[-0.12, -0.004, 0.006], [0, 0.07, 0.008], [0.12, -0.004, 0.006]], 0.0012, M({ color: 0x777777 }), 8, 3);
  cyl(g, 0.003, 0.003, 0.012, 6, MP({ color: 0xc0c0c0 }), [0, 0.07, 0.006], [PI / 2, 0, 0]);
  g.rotation.z = 0.025;
  return g;
}

// ======================= 벽 선반 =======================
export function wallShelf(w = 0.9, { empty = false } = {}) {
  const g = new THREE.Group();
  const wood = MP({ map: TEX.wood([1, 1], [196, 166, 124]), shininess: 14 });
  rb(g, [-w / 2, 0, 0], [w / 2, 0.022, 0.22], wood, 0.005);
  for (const x of [-w / 2 + 0.1, w / 2 - 0.1]) {
    bx(g, [x - 0.008, -0.12, 0], [x + 0.008, 0, 0.004], M({ color: 0x404040 }));
    bx(g, [x - 0.008, -0.004, 0], [x + 0.008, 0.0, 0.18], M({ color: 0x404040 }));
  }
  if (empty) return g;
  const r = rnd(9);
  let x = -w / 2 + 0.03;
  const cols = [0x2a3a5a, 0xd8d0c0, 0x6a2a2a, 0x2a4a3a, 0xe0c060, 0x404048, 0xa04848, 0xc8c8c0];
  while (x < 0.12) {
    const bw = 0.022 + r() * 0.03, bh = 0.18 + r() * 0.08, bd = 0.15 + r() * 0.04;
    rb(g, [x, 0.022, 0.01], [x + bw, 0.022 + bh, 0.01 + bd], MP({ color: cols[(r() * cols.length) | 0], shininess: 20 }), 0.003, 1);
    x += bw + 0.002;
  }
  // 기울어진 책 한 권, 작은 화분, 상자
  const lean = rb(g, [0.13, 0.022, 0.02], [0.155, 0.022 + 0.22, 0.18], MP({ color: 0x8a5a3a }), 0.003, 1);
  lean.rotation.z = -0.25; lean.position.x += 0.03;
  lathe(g, [[0, 0], [0.04, 0], [0.05, 0.08], [0.048, 0.085], [0, 0.085]], 10, M({ color: 0xc06a40 }), [0.26, 0.022, 0.11]);
  for (let i = 0; i < 6; i++) {
    const a = i * 1.05;
    puff(g, [0.035, 0.012, 0.018], [0.8, 0.8, 0.8], M({ color: 0x3a7a3a }), [0.26 + Math.cos(a) * 0.03, 0.13 + (i % 2) * 0.03, 0.11 + Math.sin(a) * 0.03], [0.3 * Math.sin(a), a, 0.5]);
  }
  rb(g, [0.33, 0.022, 0.03], [0.43, 0.1, 0.19], M({ color: 0xe8e0d0 }), 0.004);
  return g;
}

// ======================= 콘센트, 멀티탭 =======================
export function outlet() {
  const g = new THREE.Group();
  slab(g, 0.08, 0.13, 0.004, 0.008, 0.003, MP({ color: 0xece8dc }), [0, 0, 0]);
  for (const y of [-0.03, 0.03]) cyl(g, 0.017, 0.017, 0.004, 12, M({ color: 0xd8d4c8 }), [0, y, 0.01], [PI / 2, 0, 0]);
  return g;
}
export function powerStrip() {
  const g = new THREE.Group();
  rb(g, [-0.17, 0, -0.03], [0.17, 0.04, 0.03], MP({ color: 0xf0eee8 }), 0.01, 2);
  for (let i = 0; i < 4; i++) {
    cyl(g, 0.016, 0.016, 0.002, 10, M({ color: 0xd0ccc0 }), [-0.12 + i * 0.075, 0.041, 0], [0, 0, 0]);
    bx(g, [-0.15 + i * 0.075, 0.041, -0.005], [-0.14 + i * 0.075, 0.043, 0.005], Mglow(0xff4020, 0.6), { cast: false });
  }
  rb(g, [-0.135, 0.04, -0.02], [-0.105, 0.075, 0.02], MP({ color: 0x222222 }), 0.006);
  return g;
}

// ======================= 창 + 블라인드 =======================
// 로컬: 창 가운데가 x=0, 창턱 높이가 y=0. 벽 두께는 z -wall..0
export function windowUnit({ w, h, wall = 0.1, tilt = 0.55, lowered = 1.0, backdrop = false }) {
  const g = new THREE.Group();
  const pvc = MP({ color: 0xf2f0ea, shininess: 25 });
  const glass = ps1(new THREE.MeshPhongMaterial({ color: 0x1a2a3a, transparent: true, opacity: 0.25, shininess: 100, specular: 0x666666, depthWrite: false }));
  const hw = w / 2;
  // 창 둘레 (벽 두께 안의 마감)
  bx(g, [-hw, -0.005, -wall], [hw, 0.0, 0], pvc);
  bx(g, [-hw, h, -wall], [hw, h + 0.005, 0], pvc);
  bx(g, [-hw - 0.005, 0, -wall], [-hw, h, 0], pvc);
  bx(g, [hw, 0, -wall], [hw + 0.005, h, 0], pvc);
  // 창틀
  const fr = 0.05;
  for (const [a, b] of [[[-hw, 0, -0.09], [hw, fr, -0.02]], [[-hw, h - fr, -0.09], [hw, h, -0.02]], [[-hw, 0, -0.09], [-hw + fr, h, -0.02]], [[hw - fr, 0, -0.09], [hw, h, -0.02]]]) rb(g, a, b, pvc, 0.006);
  // 미닫이 창짝 두 장 (안쪽 레일 / 바깥 레일)
  const sw = w / 2 + 0.03;
  for (const [x0, z0] of [[-hw + fr, -0.05], [hw - fr - sw + 0.06, -0.08]]) {
    const x1 = x0 + sw - 0.06, s = 0.045;
    for (const [a, b] of [[[x0, fr, z0], [x1, fr + s, z0 + 0.03]], [[x0, h - fr - s, z0], [x1, h - fr, z0 + 0.03]], [[x0, fr, z0], [x0 + s, h - fr, z0 + 0.03]], [[x1 - s, fr, z0], [x1, h - fr, z0 + 0.03]]]) rb(g, a, b, pvc, 0.005);
    add(g, new THREE.PlaneGeometry(x1 - x0 - s * 2, h - fr * 2 - s * 2), glass, [(x0 + x1) / 2, h / 2, z0 + 0.015], [0, 0, 0], { cast: false, recv: false });
  }
  // 창대 (대리석)
  rb(g, [-hw - 0.06, -0.03, -wall], [hw + 0.06, 0.0, 0.05], M({ map: TEX.marble([2, 0.3]) }), 0.006);
  // 창밖: 거리는 room.js에서 3D로 만든다. backdrop은 거리 없이 쓸 때만.
  if (backdrop) add(g, new THREE.PlaneGeometry(w * 2.2, h * 2.2), new THREE.MeshBasicMaterial({ map: TEX.night() }), [0, h / 2 - 0.2, -1.4], [0, 0, 0], { cast: false, recv: false });

  // 블라인드: 헤드레일, 살, 사다리 끈, 하단 바, 조절 끈
  const bw = w + 0.04;
  rb(g, [-bw / 2, h - 0.045, 0.0], [bw / 2, h + 0.005, 0.065], pvc, 0.008, 2);
  const slatM = MP({ color: 0xece9e2, shininess: 20 });
  const yTop = h - 0.06, yBot = h - 0.06 - (h - 0.1) * lowered;
  const slatGeo = new THREE.BoxGeometry(bw - 0.01, 0.002, 0.05);
  for (let y = yTop; y > yBot; y -= 0.044) {
    add(g, slatGeo, slatM, [0, y, 0.03], [tilt, 0, 0], { cast: true, recv: true });
  }
  rb(g, [-bw / 2 + 0.005, yBot - 0.02, 0.006], [bw / 2 - 0.005, yBot, 0.054], pvc, 0.006);
  for (const x of [-bw * 0.36, 0, bw * 0.36]) {
    for (const z of [0.004, 0.056]) bx(g, [x - 0.002, yBot, z - 0.0006], [x + 0.002, yTop, z + 0.0006], M({ color: 0xe0ddd4 }), { cast: false });
  }
  tube(g, [[bw / 2 - 0.04, h - 0.04, 0.05], [bw / 2 - 0.04, h * 0.5, 0.058], [bw / 2 - 0.035, h * 0.15, 0.06]], 0.0015, M({ color: 0xe8e4da }), 8, 3);
  lathe(g, [[0, 0], [0.008, 0.01], [0.006, 0.04], [0, 0.045]], 8, pvc, [bw / 2 - 0.035, h * 0.15 - 0.045, 0.06]);
  return g;
}

// ======================= 침대 (슈퍼싱글) =======================
// 세계 좌표: x 0~1.12, z 0.08~2.08. 머리는 창 쪽
export function bed() {
  const g = new THREE.Group();
  const x1 = 1.12, z0 = 0.08, z1 = 2.08;
  const wood = MP({ map: TEX.wood([1, 2], [176, 138, 98]), shininess: 15 });
  rb(g, [0.01, 0.05, z0 + 0.05], [x1, 0.3, z1], wood, 0.015, 2);
  for (const [x, z] of [[0.06, z1 - 0.05], [x1 - 0.05, z1 - 0.05]]) cyl(g, 0.025, 0.025, 0.05, 8, wood, [x, 0.025, z]);
  // 헤드보드
  rb(g, [0.01, 0.05, z0], [x1, 0.92, z0 + 0.05], wood, 0.03, 3);
  rb(g, [0.08, 0.5, z0 + 0.05], [x1 - 0.07, 0.86, z0 + 0.06], MP({ map: TEX.wood([1, 1], [160, 120, 84]), shininess: 15 }), 0.02, 2);
  // 매트리스
  rb(g, [0.03, 0.3, z0 + 0.06], [x1 - 0.02, 0.52, z1 - 0.02], M({ map: TEX.quilt([2, 3]) }), 0.05, 3);
  // 이불: 매트리스 위를 덮고 방 쪽과 발치로 늘어진다
  const duvet = new THREE.Group();
  duvet.position.set(0.0, 0, 0.72);
  drape(duvet, x1 - 0.03, 1.32, 0.3, 0.32, 0.585, M({ map: TEX.fabric([190, 200, 210], [2, 2], 97, 6) }), { r: 0.06, wrinkle: 0.008 });
  g.add(duvet);
  // 접어 올린 이불 끝 (말린 부분)
  puff(g, [0.56, 0.05, 0.1], [0.3, 0.8, 0.7], M({ map: TEX.fabric([182, 192, 204], [2, 1], 98, 6) }), [0.555, 0.58, 0.74], [0, 0, 0.0]);
  // 베개, 쿠션
  puff(g, [0.3, 0.065, 0.19], [0.45, 0.9, 0.45], M({ map: TEX.fabric([236, 234, 228], [1, 1], 99, 4) }), [0.55, 0.585, 0.36], [0.05, 0.04, 0]);
  puff(g, [0.19, 0.19, 0.06], [0.4, 0.4, 0.8], M({ map: TEX.fabric([200, 160, 80], [1, 1], 101, 8) }), [0.86, 0.73, 0.22], [-0.35, -0.2, 0.08]);
  g.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
  return g;
}

// ======================= 붙박이 옷장 =======================
// 로컬: 폭 w(x), 깊이 d(z), 높이 h. open = 오른쪽 문을 연 각도(0이면 닫힘)
// split: 왼쪽 칸에만 옷을 걸고 오른쪽 칸은 물건을 놓는 선반으로 둔다. 문 두 짝은 게임이 여닫는다 (CLOSET_L, CLOSET_R)
export function closet({ w = 1.4, d = 0.62, h = 2.3, open = 0, split = false }) {
  const g = new THREE.Group();
  const hw = w / 2;
  const panel = MP({ map: TEX.plain([226, 222, 212], 3), shininess: 22 });
  const hm = MP({ color: 0xa8a8a8, shininess: 60, specular: 0x666666 });
  // 몸통 옆판, 위 가림판, 걸레받이
  bx(g, [-hw, 0, 0], [-hw + 0.02, h, d], panel);
  bx(g, [hw - 0.02, 0, 0], [hw, h, d], panel);
  bx(g, [-hw, 2.2, 0.0], [hw, h, d], panel);
  bx(g, [-hw + 0.02, 0, 0], [hw - 0.02, 0.06, d - 0.02], M({ color: 0x6a5a48 }));
  // 안쪽 (열었을 때 보인다)
  bx(g, [-hw + 0.02, 0.06, 0], [hw - 0.02, 2.2, 0.01], M({ color: 0x8a8070 }));
  bx(g, [-hw + 0.02, 0.06, 0.01], [hw - 0.02, 0.08, d - 0.02], M({ color: 0x9a907e }));
  bx(g, [-hw + 0.02, 1.86, 0.01], [hw - 0.02, 1.88, d - 0.02], M({ color: 0x9a907e }));
  if (open > 0) {
    cyl(g, 0.012, 0.012, w - 0.04, 8, hm, [0, 1.78, d / 2], [0, 0, PI / 2]);
    const r = rnd(13);
    const cols = [0x2a2a30, 0xd8d0c0, 0x5a6a80, 0x8a3a3a, 0xe8e4dc, 0x3a4a3a, 0x9a8a70];
    for (let x = -hw + 0.1; x < (split ? -0.07 : hw - 0.1); x += 0.06 + r() * 0.05) {
      const len = 0.6 + r() * 0.45;
      tube(g, [[x, 1.79, d / 2], [x, 1.76, d / 2]], 0.004, hm, 2, 4);
      puff(g, [0.02, len / 2, 0.2], [0.5, 0.3, 0.4], M({ color: cols[(r() * cols.length) | 0] }), [x, 1.74 - len / 2, d / 2], [0, 0, (r() - 0.5) * 0.05]);
    }
    for (let i = 0; i < 3; i++) rb(g, [-hw + 0.08 + i * 0.4, 1.88, 0.06], [-hw + 0.4 + i * 0.4, 1.96 + (i % 2) * 0.04, d - 0.08], M({ color: cols[i + 2] }), 0.02);
  }
  if (split) {
    const bd = M({ color: 0xa79c88 });
    bx(g, [-0.009, 0.08, 0.01], [0.009, 1.86, d - 0.03], bd);
    for (const y of [0.56, 1.02, 1.48]) bx(g, [0.009, y, 0.01], [hw - 0.02, y + 0.016, d - 0.05], bd);
    // 왼쪽 바닥: 여행 가방, 오른쪽 맨 아래와 맨 위 칸: 상자와 개어 둔 옷
    rb(g, [-hw + 0.08, 0.08, 0.10], [-0.10, 0.44, 0.40], MP({ map: TEX.fabric([64, 70, 84], [1, 1], 131, 10), shininess: 12 }), 0.03, 3);
    tube(g, [[-0.50, 0.44, 0.25], [-0.49, 0.475, 0.25], [-0.29, 0.475, 0.25], [-0.28, 0.44, 0.25]], 0.009, M({ color: 0x20222a }), 10, 5);
    rb(g, [0.12, 0.08, 0.12], [0.52, 0.30, 0.44], M({ color: 0x9a7a52 }), 0.006, 1);
    for (const [i, c] of [0x7a8494, 0xc8beaa, 0x6a4a44].entries()) rb(g, [0.16 + i * 0.006, 1.496 + i * 0.05, 0.12], [0.50 - i * 0.01, 1.542 + i * 0.05, 0.42], M({ color: c }), 0.018, 2);
  }
  // 문 두 짝: 경첩은 바깥쪽
  const dw = (w - 0.044) / 2;
  for (const side of [-1, 1]) {
    const door = new THREE.Group();
    const hx = side * (hw - 0.02);
    door.position.set(hx, 0, d);
    const x0 = side < 0 ? 0 : -dw, x1 = side < 0 ? dw : 0;
    rb(door, [x0, 0.065, 0], [x1, 2.195, 0.02], panel, 0.006, 2);
    slab(door, dw - 0.12, 0.9, 0.001, 0.01, 0.003, panel, [(x0 + x1) / 2, 1.55, 0.02]);
    slab(door, dw - 0.12, 0.9, 0.001, 0.01, 0.003, panel, [(x0 + x1) / 2, 0.55, 0.02]);
    const inner = side < 0 ? x1 - 0.04 : x0 + 0.04;
    rb(door, [inner - 0.01, 0.95, 0.02], [inner + 0.01, 1.35, 0.045], hm, 0.008, 2);
    if (split) { door.name = side < 0 ? 'CLOSET_L' : 'CLOSET_R'; door.userData.keep = true; }
    else if (side > 0) door.name = 'ClosetDoorR';
    if (side > 0 && open > 0) door.rotation.y = open;
    g.add(door);
  }
  g.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
  return g;
}

// ======================= 러그, 좌식 테이블, 가방 =======================
export function rugAndTable({ bag = true }) {
  const g = new THREE.Group();
  slab(g, 1.5, 1.05, 0.004, 0.08, 0.004, M({ map: TEX.rug([3, 2]) }), [0, 0, 0], [-PI / 2, 0, 0], { cast: false });
  // 접이식 좌식 테이블
  const tbl = new THREE.Group(); tbl.position.set(0.05, 0.012, -0.05); tbl.rotation.y = 0.08;
  const top = MP({ color: 0xf0ece4, shininess: 30 });
  rb(tbl, [-0.4, 0.29, -0.26], [0.4, 0.315, 0.26], top, 0.012, 2);
  rb(tbl, [-0.38, 0.27, -0.24], [0.38, 0.29, 0.24], M({ color: 0xd8d4cc }), 0.006);
  const legM = MP({ color: 0x3a3a3a, shininess: 40 });
  for (const sx of [-1, 1]) tube(tbl, [[sx * 0.32, 0.28, -0.2], [sx * 0.32, 0.02, -0.2], [sx * 0.32, 0.0, -0.17], [sx * 0.32, 0.0, 0.17], [sx * 0.32, 0.02, 0.2], [sx * 0.32, 0.28, 0.2]], 0.01, legM, 20, 6);
  // 테이블 위: 티슈 상자, 리모컨, 물컵
  rb(tbl, [-0.3, 0.315, -0.18], [-0.08, 0.41, -0.06], M({ map: TEX.fabric([220, 230, 236], [1, 1], 103, 6) }), 0.008, 2);
  puff(tbl, [0.04, 0.03, 0.025], [0.6, 0.7, 0.6], M({ color: 0xf8f8f8 }), [-0.19, 0.43, -0.12]);
  rb(tbl, [0.1, 0.315, 0.04], [0.15, 0.33, 0.21], MP({ color: 0x222226, shininess: 40 }), 0.008, 2).rotation.y = 0.3;
  lathe(tbl, [[0, 0], [0.032, 0], [0.036, 0.11], [0.033, 0.11], [0.029, 0.006], [0, 0.006]], 12, ps1(new THREE.MeshPhongMaterial({ color: 0xc8d8e0, transparent: true, opacity: 0.55, shininess: 90 })), [0.25, 0.315, -0.1], [0, 0, 0], { cast: false });
  g.add(tbl);
  // 초아의 가방 (어깨에 메는 천 가방)
  if (bag) {
    const b = new THREE.Group(); b.position.set(-0.62, 0.0, 0.4); b.rotation.y = 0.6;
    const cloth = M({ map: TEX.fabric([70, 78, 96], [1, 1], 107, 8) });
    puff(b, [0.18, 0.15, 0.06], [0.35, 0.35, 0.6], cloth, [0, 0.13, 0], [-0.25, 0, 0]);
    tube(b, [[-0.14, 0.24, 0.0], [-0.1, 0.34, 0.12], [0.05, 0.3, 0.26], [0.2, 0.02, 0.3], [0.3, 0.01, 0.15]], 0.012, cloth, 24, 5);
    rb(b, [-0.12, 0.17, 0.04], [0.12, 0.2, 0.08], M({ color: 0x2a2e3a }), 0.01);
    g.add(b);
  }
  g.traverse(o => { if (o.isMesh) { o.receiveShadow = true; } });
  return g;
}

// ======================= 벽걸이 에어컨 =======================
export function airConditioner() {
  const g = new THREE.Group();
  const w = MP({ color: 0xf4f2ee, shininess: 35 });
  rb(g, [-0.42, -0.15, 0], [0.42, 0.14, 0.2], w, 0.05, 3);
  rb(g, [-0.38, -0.15, 0.09], [0.38, -0.11, 0.19], M({ color: 0x3a3a3c }), 0.01);
  rb(g, [-0.37, -0.145, 0.15], [0.37, -0.115, 0.21], w, 0.01).rotation.x = 0.4;
  bx(g, [0.22, -0.02, 0.2], [0.3, 0.0, 0.203], M({ color: 0x9aa0a8 }), { cast: false });
  bx(g, [0.31, -0.012, 0.2], [0.315, -0.007, 0.204], Mglow(0x40ff80, 0.4), { cast: false });
  return g;
}

// ======================= 컵라면 (싱크대 위) =======================
export function cupRamen() {
  const g = new THREE.Group();
  const geo = new THREE.LatheGeometry([[0, 0], [0.042, 0], [0.055, 0.1], [0.058, 0.102], [0.056, 0.104]].map(p => new THREE.Vector2(...p)), 14);
  add(g, geo, M({ map: TEX.cup() }));
  cyl(g, 0.053, 0.053, 0.004, 14, M({ map: TEX.noodles() }), [0, 0.09, 0]);                 // 불은 면과 국물
  // 반쯤 뜯어 젖힌 뚜껑, 나무젓가락
  const lid = new THREE.Group(); lid.position.set(0.03, 0.104, 0); lid.rotation.z = 1.2;
  cyl(lid, 0.058, 0.058, 0.002, 14, M({ color: 0xe8e4d8 }), [-0.058, 0, 0]);
  g.add(lid);
  for (const dz of [-0.006, 0.006]) bx(g, [-0.07, 0.106, dz - 0.003], [0.13, 0.112, dz + 0.003], M({ color: 0xd8c098 })).rotation.z = -0.05;
  return g;
}

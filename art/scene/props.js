// 소품. 벽에 붙는 것은 로컬 좌표로 만든다:
// x = 벽을 보는 사람의 오른쪽, y = 위, z = 벽에서 방 쪽으로 나오는 방향 (벽면은 z=0)
import * as THREE from 'three';
import { TEX, M, MP, Mglow } from './ps1.js';
import { add, bx, rb, slab, extrude, lathe, tube, cyl, sph, rrect, blob } from './kit.js';

const PI = Math.PI;

// ======================= 현관문 (안쪽 면) =======================
// 문 가운데가 x=0. 손잡이 쪽이 -x(왼쪽), 경첩 쪽이 +x(오른쪽). y0 = 현관 타일 높이
export function frontDoor({ latch, lit, y0, open = 0 }) {
  const g = new THREE.Group();
  const steel = MP({ map: TEX.steel([3, 3]), shininess: 14, specular: 0x1c1c1c });
  const panelM = MP({ map: TEX.steel([3, 3], [118, 114, 110]), shininess: 14, specular: 0x1c1c1c });
  const groove = M({ color: 0x4a4744 });
  const frame = MP({ map: TEX.steel([2, 6], [92, 88, 84]), shininess: 14, specular: 0x1c1c1c });
  const rubber = M({ color: 0x18181a });
  const chrome = MP({ color: 0xb4b4b8, shininess: 70, specular: 0x8a8a8a });
  const black = MP({ color: 0x1e1e22, shininess: 50, specular: 0x3a3a3a });
  const grey = MP({ color: 0x3c3c42, shininess: 40, specular: 0x2a2a2a });
  const top = 2.04;

  // 문틀: 철 프레임, 안쪽에 고무 패킹
  rb(g, [-0.515, y0, 0], [-0.445, top, 0.07], frame, 0.01, 2);
  rb(g, [0.445, y0, 0], [0.515, top, 0.07], frame, 0.01, 2);
  rb(g, [-0.515, 1.976, 0], [0.515, top + 0.02, 0.07], frame, 0.01, 2);
  bx(g, [-0.447, y0, 0], [-0.44, 1.978, 0.036], rubber);
  bx(g, [0.44, y0, 0], [0.447, 1.978, 0.036], rubber);
  bx(g, [-0.447, 1.972, 0], [0.447, 1.978, 0.036], rubber);
  // 문턱 (화강석)
  rb(g, [-0.53, y0 - 0.01, -0.02], [0.53, y0 + 0.014, 0.075], M({ map: TEX.marble([2, 0.3]) }), 0.006);

  // 문짝: 경첩(+x 쪽)을 축으로 바깥(-z)으로 열린다
  const pivot = new THREE.Group(); pivot.name = 'DoorPivot'; pivot.position.set(0.441, 0, 0); g.add(pivot);
  const L = new THREE.Group(); L.position.set(-0.441, 0, 0); pivot.add(L);
  pivot.rotation.y = -open;
  // 문짝
  rb(L, [-0.441, y0 + 0.016, 0], [0.441, 1.972, 0.042], steel, 0.006, 2);
  // 프레스 판넬 두 장 (홈 + 볼록한 판)
  for (const [cy, h] of [[1.46, 0.74], [0.47, 0.82]]) {
    slab(L, 0.63, h + 0.03, 0.0005, 0.035, 0, groove, [0, cy, 0.042], [0, 0, 0], { cast: false });
    slab(L, 0.6, h, 0.001, 0.03, 0.005, panelM, [0, cy, 0.042]);
  }
  // 도어뷰 (외시경)
  lathe(L, [[0, 0], [0.017, 0], [0.017, 0.006], [0.013, 0.012], [0.007, 0.013], [0, 0.011]], 10, chrome, [0, 1.56, 0.053], [PI / 2, 0, 0]);
  cyl(L, 0.006, 0.006, 0.002, 8, M({ color: 0x0a0c10 }), [0, 1.56, 0.066], [PI / 2, 0, 0]);

  // 디지털 도어락 실내 몸체
  const lx = -0.385;
  rb(L, [lx - 0.048, 1.0, 0.042], [lx + 0.048, 1.43, 0.097], black, 0.016, 3);
  slab(L, 0.074, 0.13, 0.001, 0.012, 0.0025, grey, [lx, 1.32, 0.097]);            // 배터리 덮개
  bx(L, [lx - 0.03, 1.24, 0.0975], [lx + 0.03, 1.243, 0.099], M({ color: 0x0c0c0e }), { cast: false }); // 덮개 틈
  bx(L, [lx - 0.006, 1.405, 0.096], [lx + 0.006, 1.411, 0.1], Mglow(0x3a7bff, lit ? 0.7 : 1.6), { cast: false }); // 상태등
  // 수동 손잡이 (엄지 돌림)
  lathe(L, [[0, 0], [0.026, 0], [0.026, 0.004], [0.022, 0.01], [0, 0.011]], 12, chrome, [lx, 1.14, 0.097], [PI / 2, 0, 0]);
  rb(L, [lx - 0.009, 1.105, 0.103], [lx + 0.009, 1.175, 0.122], chrome, 0.008, 2);
  // 열림 버튼, 자동/수동 스위치
  cyl(L, 0.009, 0.009, 0.006, 10, MP({ color: 0x8a8a90 }), [lx, 1.05, 0.099], [PI / 2, 0, 0]);
  bx(L, [lx + 0.022, 1.2, 0.097], [lx + 0.03, 1.215, 0.1], grey);

  // 레버 손잡이 (도어락 아래)
  lathe(L, [[0, 0], [0.034, 0], [0.034, 0.004], [0.028, 0.012], [0.014, 0.016], [0, 0.016]], 12, chrome, [lx, 0.92, 0.042], [PI / 2, 0, 0]);
  const lever = new THREE.Group(); lever.name = 'DoorLever'; lever.position.set(lx, 0.92, 0); L.add(lever);   // Godot가 돌린다 (문고리)
  cyl(lever, 0.012, 0.012, 0.04, 10, chrome, [0, 0, 0.072], [PI / 2, 0, 0]);
  tube(lever, [[0, 0, 0.092], [0.04, -0.002, 0.1], [0.1, -0.006, 0.104], [0.135, -0.014, 0.098]], 0.009, chrome, 12, 8);
  sph(lever, 0.0095, chrome, [0.135, -0.014, 0.098], [1.2, 1, 1]);

  // ---------- 바깥쪽 (복도에서 보는 면, -z) ----------
  for (const [cy, h] of [[1.46, 0.74], [0.47, 0.82]]) slab(L, 0.6, h, 0.001, 0.03, 0.005, panelM, [0, cy, 0], [0, PI, 0]);
  lathe(L, [[0, 0], [0.014, 0], [0.014, 0.005], [0.008, 0.01], [0, 0.009]], 10, chrome, [0, 1.56, -0.007], [-PI / 2, 0, 0]);
  rb(L, [lx - 0.042, 0.98, -0.034], [lx + 0.042, 1.36, 0.0], black, 0.014, 3);                       // 바깥 몸체
  slab(L, 0.07, 0.19, 0.001, 0.008, 0.001, MP({ color: 0x08080c, shininess: 95, specular: 0x777777 }), [lx, 1.25, -0.034], [0, PI, 0], { cast: false });   // 유리 번호판
  const keys = Object.assign(M({ color: 0, emissive: 0xffffff, emissiveMap: TEX.lockKeys(), emissiveIntensity: 1.2 }), { name: 'SCREEN_LOCK' });
  add(L, new THREE.PlaneGeometry(0.062, 0.12), keys, [lx, 1.26, -0.0375], [0, PI, 0], { cast: false });
  lathe(L, [[0, 0], [0.03, 0], [0.03, 0.004], [0.024, 0.012], [0, 0.014]], 12, chrome, [lx, 0.9, 0], [-PI / 2, 0, 0]);
  const leverOut = new THREE.Group(); leverOut.name = 'DoorLeverOut'; leverOut.position.set(lx, 0.9, 0); L.add(leverOut);
  tube(leverOut, [[0, 0, -0.01], [0, 0, -0.055], [0.05, -0.002, -0.064], [0.135, -0.01, -0.06]], 0.009, chrome, 12, 8);
  add(L, new THREE.PlaneGeometry(0.11, 0.15), M({ map: TEX.flyer(73, '#fff0d8', '#b02020', '#e09020') }), [0.12, 1.24, -0.0075], [0, PI, 0.05], { cast: false });

  // 도어 클로저 (경첩 쪽 위)
  const cl = MP({ color: 0xa4a4a6, shininess: 50, specular: 0x555555 });
  rb(L, [0.06, 1.885, 0.042], [0.37, 1.952, 0.104], cl, 0.014, 3);
  for (const x of [0.06, 0.37]) cyl(L, 0.026, 0.026, 0.01, 10, M({ color: 0x6a6a6c }), [x, 1.918, 0.073], [0, 0, PI / 2]);
  cyl(L, 0.01, 0.01, 0.03, 8, cl, [0.33, 1.965, 0.075]);
  tube(g, [[0.33, 1.98, 0.075], [0.22, 1.988, 0.11], [0.13, 1.992, 0.135]], 0.007, cl, 8, 6);
  tube(g, [[0.13, 1.992, 0.135], [0.05, 1.998, 0.11], [-0.03, 2.003, 0.085]], 0.006, cl, 8, 6);
  sph(g, 0.011, cl, [0.13, 1.992, 0.135]);
  rb(g, [-0.07, 1.982, 0.07], [0.01, 2.03, 0.085], cl, 0.004);

  // 말발굽 (문 받침)
  rb(L, [0.27, y0 + 0.04, 0.042], [0.33, y0 + 0.15, 0.072], chrome, 0.01, 2);
  cyl(L, 0.012, 0.012, 0.05, 8, rubber, [0.3, y0 + 0.055, 0.08], [0, 0, PI / 2]);
  rb(L, [0.288, y0 + 0.05, 0.072], [0.312, y0 + 0.14, 0.08], chrome, 0.005);

  // 배달 전단 자석
  const fl = [
    [TEX.flyer(61, '#fff4dc', '#c02020', '#e8a020'), 0.15, 1.27, 0.08, 0.11, 0.04],
    [TEX.flyer(67, '#ffffff', '#1a3a8a', '#2060c0'), 0.24, 1.16, 0.09, 0.06, -0.05],
    [TEX.flyer(71, '#20201e', '#f0d020', '#d03020'), -0.12, 1.21, 0.06, 0.08, 0.02],
  ];
  for (const [t, x, y, w, h, r] of fl) {
    const m = rb(L, [x - w / 2, y - h / 2, 0.0545], [x + w / 2, y + h / 2, 0.058], M({ map: t }), 0.004, 1, { cast: false });
    m.rotation.z = r;
  }

  // 도어가드 (걸쇠): 문틀의 고리 받침 + 문의 걸림쇠
  rb(g, [-0.505, 1.66, 0.07], [-0.455, 1.79, 0.082], chrome, 0.006);
  cyl(g, 0.009, 0.009, 0.03, 8, chrome, [-0.47, 1.725, 0.09], [PI / 2, 0, 0]);
  rb(L, [-0.39, 1.7, 0.042], [-0.34, 1.75, 0.056], chrome, 0.006);
  cyl(L, 0.01, 0.006, 0.02, 8, chrome, [-0.365, 1.725, 0.066], [PI / 2, 0, 0]);
  const arm = new THREE.Group(); arm.name = 'GuardArm';
  arm.position.set(-0.47, 1.725, 0.1);
  // Godot가 걸쇠 각도를 계산할 때 쓰는 표식 (문짝의 걸림쇠 자리)
  const studMark = new THREE.Object3D(); studMark.name = 'GuardStud'; studMark.position.set(-0.365, 1.725, 0.066); L.add(studMark);
  tube(arm, [[0, 0.013, 0], [0.06, 0.013, 0], [0.11, 0.013, 0], [0.122, 0, 0], [0.11, -0.013, 0], [0.06, -0.013, 0], [0, -0.013, 0], [-0.008, 0, 0]], 0.0045, chrome, 24, 6, {}, true);
  if (latch === 'on') {
    // 걸림쇠 쪽으로 팔을 뻗는다 (문이 열려 있으면 바깥쪽으로 비스듬히)
    pivot.updateMatrixWorld(true);
    const stud = L.localToWorld(new THREE.Vector3(-0.365, 1.725, 0.066));
    arm.rotation.y = Math.atan2(-(stud.z - 0.1), stud.x + 0.47);
  } else arm.rotation.z = -PI / 2 + 0.12;
  g.add(arm);
  return g;
}

// ======================= 인터폰 (수화기 달린 비디오폰) =======================
export function intercom({ on, lit, screen = null }) {
  const g = new THREE.Group();
  const ivory = MP({ color: 0xe4e0d4, shininess: 24, specular: 0x262626 });
  const dark = M({ color: 0x2a2a2c });
  rb(g, [-0.075, -0.125, 0], [0.125, 0.125, 0.036], ivory, 0.016, 3);
  // 화면
  rb(g, [-0.003, -0.002, 0.03], [0.11, 0.09, 0.042], dark, 0.006);
  bx(g, [0.006, 0.008, 0.0415], [0.1, 0.08, 0.0425], on ? Object.assign(M({ color: 0x000000, emissive: 0xffffff, emissiveMap: screen, emissiveIntensity: 1.0 }), { name: 'SCREEN_INTERCOM' }) : MP({ color: 0x0c0e10, shininess: 80, specular: 0x444444 }), { cast: false });
  // 버튼 네 개 + 빨간 대기등
  for (let i = 0; i < 4; i++) {
    lathe(g, [[0, 0], [0.009, 0], [0.009, 0.003], [0.006, 0.006], [0, 0.006]], 10, MP({ color: i === 1 ? 0xd8d0b8 : 0xc8c4b8 }), [0.008 + i * 0.03, -0.035, 0.036], [PI / 2, 0, 0]);
  }
  bx(g, [0.1, 0.1, 0.035], [0.108, 0.106, 0.039], Mglow(0xff3030, lit ? 0.5 : 1.4), { cast: false });
  // 스피커 구멍
  bx(g, [0.01, -0.11, 0.0355], [0.1, -0.065, 0.0365], M({ map: TEX.grille() }), { cast: false });
  // 수화기 받침 홈과 수화기
  rb(g, [-0.068, -0.112, 0.03], [-0.018, 0.112, 0.04], M({ color: 0xc8c4b8 }), 0.012);
  const hs = MP({ color: 0xece8dc, shininess: 30, specular: 0x303030 });
  rb(g, [-0.062, -0.085, 0.04], [-0.024, 0.085, 0.066], hs, 0.012, 3);
  rb(g, [-0.066, 0.045, 0.04], [-0.02, 0.108, 0.078], hs, 0.018, 3);
  rb(g, [-0.066, -0.108, 0.04], [-0.02, -0.045, 0.078], hs, 0.018, 3);
  // 꼬불꼬불한 수화기 줄: 수화기 아래에서 늘어졌다가 본체 아래로
  const pts = [];
  const P0 = new THREE.Vector3(-0.043, -0.11, 0.055), P1 = new THREE.Vector3(-0.03, -0.3, 0.06), P2 = new THREE.Vector3(0.02, -0.128, 0.02);
  const N = 160;
  for (let i = 0; i <= N; i++) {
    const t = i / N, u = 1 - t;
    const c = P0.clone().multiplyScalar(u * u).add(P1.clone().multiplyScalar(2 * u * t)).add(P2.clone().multiplyScalar(t * t));
    const tan = P1.clone().sub(P0).multiplyScalar(2 * u).add(P2.clone().sub(P1).multiplyScalar(2 * t)).normalize();
    const n1 = new THREE.Vector3(0, 0, 1).cross(tan).normalize(), n2 = tan.clone().cross(n1);
    const a = t * PI * 2 * 22, rr = 0.006 * Math.min(1, t * 12, (1 - t) * 12);
    c.addScaledVector(n1, Math.cos(a) * rr).addScaledVector(n2, Math.sin(a) * rr);
    pts.push([c.x, c.y, c.z]);
  }
  tube(g, pts, 0.0022, MP({ color: 0xe0dcd0 }), 320, 4);
  return g;
}

// 스위치 (2구)
export function lightSwitch() {
  const g = new THREE.Group();
  const iv = MP({ color: 0xece8dc, shininess: 20 });
  slab(g, 0.08, 0.125, 0.004, 0.008, 0.003, iv, [0, 0, 0]);
  for (const x of [-0.017, 0.017]) {
    const s = rb(g, [x - 0.014, -0.038, 0.008], [x + 0.014, 0.038, 0.016], iv, 0.004);
    s.rotation.x = 0.06;
  }
  return g;
}

// 분전함
export function breakerBox() {
  const g = new THREE.Group();
  const m = MP({ map: TEX.steel([2, 2], [196, 194, 184]), shininess: 16 });
  rb(g, [-0.16, -0.19, 0], [0.16, 0.19, 0.075], m, 0.008, 2);
  bx(g, [-0.145, -0.175, 0.075], [0.145, -0.172, 0.0765], M({ color: 0x6a6a64 }), { cast: false });
  bx(g, [-0.145, 0.172, 0.075], [0.145, 0.175, 0.0765], M({ color: 0x6a6a64 }), { cast: false });
  rb(g, [0.1, -0.03, 0.075], [0.125, 0.03, 0.085], M({ color: 0x5a5a58 }), 0.005);
  bx(g, [-0.11, 0.06, 0.0752], [-0.03, 0.14, 0.0762], M({ map: TEX.label() }), { cast: false });
  return g;
}

// ======================= 천장 =======================
// 원형 LED 등 (천장 아래로 매달린 회전체. 원점 = 천장면)
export function ceilingLight(r, on, glow = 1.2) {
  const g = new THREE.Group();
  lathe(g, [[0, 0], [r * 0.95, 0], [r, -0.01]], 16, M({ color: 0xe8e8e8 }), [0, 0, 0]);
  lathe(g, [[r, -0.01], [r * 0.98, -0.03], [r * 0.7, -0.045], [0, -0.05]], 16, on ? Object.assign(Mglow(0xf4f8ff, glow), { name: 'GLOW_CEIL' }) : MP({ color: 0xdedede, shininess: 40 }), [0, 0, 0], [0, 0, 0], { cast: false });
  return g;
}
// 현관 센서등
export function sensorLight() {
  const g = new THREE.Group();
  lathe(g, [[0, 0], [0.12, 0], [0.12, -0.012], [0.1, -0.05], [0.05, -0.07], [0, -0.074]], 14, MP({ color: 0xece8e0, shininess: 40 }), [0, 0, 0]);
  sph(g, 0.016, MP({ color: 0x40404a, shininess: 80, specular: 0x666666 }), [0.08, -0.03, 0], [1, 1, 1], 8, 6);
  return g;
}
// 화재감지기
export function smokeDetector() {
  const g = new THREE.Group();
  lathe(g, [[0, 0], [0.055, 0], [0.055, -0.012], [0.045, -0.035], [0, -0.04]], 14, MP({ color: 0xf0eee8 }), [0, 0, 0]);
  bx(g, [-0.004, -0.042, 0.02], [0.004, -0.036, 0.028], Mglow(0xff2020, 0.8), { cast: false });
  return g;
}

// ======================= 신발장 =======================
// 폭 w(로컬 x), 깊이 d(z), 높이 h. 아래 20cm는 비어 있어 신발을 넣는다
export function shoeCabinet({ w, d, h }) {
  const g = new THREE.Group();
  const wood = MP({ map: TEX.wood([1, 3]), shininess: 12, specular: 0x181410 });
  const woodS = M({ map: TEX.wood([1, 3], [120, 76, 44]) });
  const inside = M({ color: 0x3a2a1c });
  const hw = w / 2, t = 0.018, gap = 0.2;
  // 몸통: 옆판, 윗판, 아래 칸 바닥판, 뒷판
  rb(g, [-hw, 0, 0], [-hw + t, h, d], woodS, 0.003);
  rb(g, [hw - t, 0, 0], [hw, h, d], woodS, 0.003);
  rb(g, [-hw, h - t, 0], [hw, h, d], woodS, 0.003);
  rb(g, [-hw + t, gap - t, 0], [hw - t, gap, d - 0.004], woodS, 0.003);
  bx(g, [-hw + t, 0, 0], [hw - t, h - t, 0.006], inside);
  bx(g, [-hw + t, 0, 0.006], [hw - t, 0.004, d - 0.01], inside);
  // 문 두 짝 (사이 틈 4mm), 오른쪽 문에는 전신거울
  const dw = (w - 0.006) / 2;
  for (const [x0, mirror] of [[-hw, false], [-hw + dw + 0.006, true]]) {
    rb(g, [x0 + 0.002, gap + 0.004, d], [x0 + dw, h - 0.004, d + 0.018], wood, 0.005, 2);
    if (mirror) {
      rb(g, [x0 + 0.05, gap + 0.25, d + 0.018], [x0 + dw - 0.05, h - 0.12, d + 0.022], MP({ map: TEX.mirror(), shininess: 90, specular: 0x9a9a9a }), 0.004, 1, { cast: false });
    }
  }
  // 손잡이: 가운데 틈 양쪽에 세로 막대
  const hm = MP({ color: 0xa8a49c, shininess: 60, specular: 0x777777 });
  for (const x of [-0.04, 0.04]) {
    rb(g, [x - 0.007, 0.95, d + 0.03], [x + 0.007, 1.13, d + 0.042], hm, 0.006, 2);
    for (const y of [0.97, 1.11]) cyl(g, 0.004, 0.004, 0.014, 6, hm, [x, y, d + 0.024], [PI / 2, 0, 0]);
  }
  // 아래 칸의 플랫슈즈 한 켤레 (안쪽, 어둡게)
  for (const [x, s] of [[-0.2, 1], [-0.11, -1]]) flat(g, x, 0.006, d - 0.03, s, 0x3a3a48);
  return g;
}

// ======================= 냉장고 + 전자레인지 =======================
// 로컬: 폭 w(x), 깊이 d(z), 높이 h. 손잡이는 -x 쪽
export function fridge({ w, d, h, hi = false }) {
  const g = new THREE.Group();
  const body = MP({ map: TEX.plain([228, 228, 224], 4), shininess: 40, specular: 0x2a2a2a });
  const door = MP({ map: TEX.plain([234, 234, 230], 3), shininess: 50, specular: 0x333333 });
  const gasket = M({ color: 0x9a9a98 });
  const hw = w / 2;
  rb(g, [-hw, 0.03, 0], [hw, h, d - 0.04], body, 0.02, 3);
  bx(g, [-hw + 0.01, 0.0, 0.05], [hw - 0.01, 0.04, d - 0.06], M({ color: 0x2a2a2a }));                 // 아래 통풍구
  for (const x of [-hw + 0.05, hw - 0.05]) cyl(g, 0.015, 0.015, 0.03, 8, M({ color: 0x303030 }), [x, 0.015, d - 0.1]);
  // 문 두 개 (냉동 위, 냉장 아래)
  const split = h * 0.66;
  bx(g, [-hw + 0.01, 0.05, d - 0.045], [hw - 0.01, h - 0.01, d - 0.036], gasket, { cast: false });
  rb(g, [-hw, 0.05, d - 0.04], [hw, split - 0.006, d], door, 0.016, 3);
  rb(g, [-hw, split + 0.006, d - 0.04], [hw, h - 0.008, d], door, 0.016, 3);
  // 손잡이: 문 가장자리에 붙은 세로 손잡이 (둥근 단면)
  const hm = MP({ color: 0xc8c8c8, shininess: 60, specular: 0x555555 });
  rb(g, [-hw + 0.015, split - 0.3, d], [-hw + 0.04, split - 0.04, d + 0.03], hm, 0.012, 3);
  rb(g, [-hw + 0.015, split + 0.04, d], [-hw + 0.04, split + 0.22, d + 0.03], hm, 0.012, 3);
  // 냉동실 문: 사진(자석), 메모, 동그란 자석
  const fz = (split + h) / 2;
  rb(g, [0.02, fz - 0.065, d], [0.12, fz + 0.065, d + 0.002], M({ map: hi ? TEX.photoHi() : TEX.photo() }), 0.002, 1, { cast: false }).rotation.z = -0.04;
  cyl(g, 0.012, 0.012, 0.01, 10, MP({ color: 0xd04040, shininess: 60 }), [0.068, fz + 0.06, d + 0.006], [PI / 2, 0, 0]);
  rb(g, [-0.13, fz - 0.03, d], [-0.05, fz + 0.05, d + 0.002], M({ map: TEX.memo() }), 0.002, 1, { cast: false }).rotation.z = 0.06;
  cyl(g, 0.01, 0.01, 0.009, 10, MP({ color: 0x3060c0, shininess: 60 }), [-0.09, fz + 0.045, d + 0.005], [PI / 2, 0, 0]);
  // 냉장실 문: 배달 자석
  rb(g, [0.05, split - 0.2, d], [0.13, split - 0.12, d + 0.004], M({ map: TEX.flyer(73, '#ffe8e0', '#a01818', '#e04020') }), 0.003, 1, { cast: false });

  // 냉장고 위 전자레인지 (다이얼식)
  const mw = new THREE.Group();
  mw.position.set(0, h, 0.12);
  const mwB = MP({ map: TEX.plain([206, 204, 198], 4), shininess: 30 });
  rb(mw, [-0.235, 0.004, 0], [0.235, 0.27, 0.36], mwB, 0.02, 3);
  for (const x of [-0.2, 0.2]) cyl(mw, 0.012, 0.012, 0.008, 8, M({ color: 0x222222 }), [x, 0.004, 0.32]);
  rb(mw, [-0.225, 0.02, 0.355], [0.09, 0.255, 0.372], MP({ color: 0x2a2a2a, shininess: 40 }), 0.01, 2);       // 문
  rb(mw, [-0.195, 0.05, 0.37], [0.06, 0.225, 0.374], MP({ color: 0x101214, shininess: 90, specular: 0x555555 }), 0.006, 1, { cast: false }); // 창
  rb(mw, [0.06, 0.06, 0.372], [0.08, 0.215, 0.392], MP({ color: 0x9a9a9a, shininess: 60 }), 0.008, 2);       // 손잡이
  rb(mw, [0.1, 0.02, 0.36], [0.225, 0.255, 0.368], MP({ color: 0x3a3a3c, shininess: 30 }), 0.006);          // 조작부
  for (const y of [0.18, 0.09]) {
    lathe(mw, [[0, 0], [0.024, 0], [0.024, 0.006], [0.02, 0.016], [0, 0.018]], 12, MP({ color: 0xd8d8d4, shininess: 40 }), [0.162, y, 0.368], [PI / 2, 0, 0]);
    bx(mw, [0.159, y - 0.002, 0.383], [0.165, y + 0.018, 0.387], M({ color: 0x444444 }), { cast: false });
  }
  g.add(mw);
  return g;
}

// ======================= 싱크대 =======================
// 로컬: 폭 w(x), 깊이 0.6, 높이 0.85. 상부장 1.55~2.25
export function kitchen({ w }) {
  const g = new THREE.Group();
  const hw = w / 2, d = 0.6;
  const cab = MP({ map: TEX.plain([232, 230, 224], 3), shininess: 30 });
  const stain = MP({ map: TEX.stainless([1, 4]), shininess: 60, specular: 0x666666 });
  const hm = MP({ color: 0xb0b0b0, shininess: 60, specular: 0x666666 });
  // 하부장: 몸통 + 걸레받이 + 문 두 짝
  bx(g, [-hw, 0.08, 0], [hw, 0.85, d - 0.02], cab);
  bx(g, [-hw, 0, 0], [hw, 0.08, d - 0.07], M({ color: 0x3a3a38 }));
  const dw = (w - 0.006) / 2;
  for (const x0 of [-hw, -hw + dw + 0.006]) {
    rb(g, [x0 + 0.002, 0.085, d - 0.02], [x0 + dw, 0.83, d], cab, 0.006, 2);
    rb(g, [x0 + dw / 2 - 0.07, 0.76, d], [x0 + dw / 2 + 0.07, 0.775, d + 0.02], hm, 0.006, 2);
  }
  // 상판 (스테인리스, 앞 모서리 둥글게) + 개수대 + 전기레인지
  rb(g, [-hw, 0.85, 0], [hw, 0.89, d + 0.02], stain, 0.012, 2);
  bx(g, [-hw + 0.06, 0.8905, 0.1], [-0.14, 0.8915, d - 0.08], M({ color: 0x5a5c60 }), { cast: false });
  lathe(g, [[0, 0], [0.025, 0], [0.025, 0.06], [0.02, 0.07], [0, 0.07]], 10, hm, [-hw + 0.25, 0.89, 0.06]);
  tube(g, [[-hw + 0.25, 0.95, 0.06], [-hw + 0.25, 1.12, 0.08], [-hw + 0.25, 1.14, 0.18], [-hw + 0.25, 1.06, 0.26]], 0.012, hm, 14, 8);
  rb(g, [0.1, 0.89, 0.06], [hw - 0.04, 0.905, d - 0.05], MP({ color: 0x141416, shininess: 90, specular: 0x666666 }), 0.01, 2);
  for (const [x, z, r] of [[0.21, 0.2, 0.075], [0.4, 0.38, 0.065]]) {
    const ring = new THREE.Mesh(new THREE.RingGeometry(r - 0.006, r, 20), M({ color: 0x5a5a5e }));
    ring.rotation.x = -PI / 2; ring.position.set(x, 0.906, z); g.add(ring);
  }
  // 세제 통
  lathe(g, [[0, 0], [0.035, 0], [0.036, 0.15], [0.02, 0.18], [0.008, 0.2], [0, 0.2]], 10, MP({ color: 0x40a8a0, shininess: 70 }), [-hw + 0.08, 0.89, 0.12]);
  // 벽 타일
  bx(g, [-hw, 0.89, 0], [hw, 1.55, 0.004], M({ map: TEX.backsplash([w / 0.2, 3.3]) }), { cast: false });
  // 상부장
  bx(g, [-hw, 1.55, 0], [hw, 2.25, 0.33], cab);
  for (const x0 of [-hw, -hw + dw + 0.006]) {
    rb(g, [x0 + 0.002, 1.556, 0.33], [x0 + dw, 2.245, 0.348], cab, 0.006, 2);
    rb(g, [x0 + dw / 2 - 0.06, 1.585, 0.348], [x0 + dw / 2 + 0.06, 1.598, 0.366], hm, 0.006, 2);
  }
  // 슬림 후드
  rb(g, [0.0, 1.49, 0.0], [hw - 0.01, 1.55, 0.36], MP({ color: 0xc4c4c4, shininess: 40 }), 0.008);
  return g;
}

// ======================= 욕실 문 =======================
// 로컬: 문 가운데가 x=0, 손잡이 쪽이 -x. 벽 두께 안으로 들어가 있다
// name을 주면 문짝이 그 이름으로 남아 게임이 여닫는다 (경첩은 +x 쪽, 안으로 열린다)
export function bathDoor({ name = '' } = {}) {
  const g = new THREE.Group();
  const abs = MP({ map: TEX.plain([236, 234, 228], 3), shininess: 20 });
  const trim = MP({ color: 0xe8e6e0, shininess: 20 });
  const hm = MP({ color: 0xb8b8bc, shininess: 70, specular: 0x777777 });
  // 문선 (문틀 테두리 몰딩)
  rb(g, [-0.41, 0, -0.005], [-0.35, 2.06, 0.018], trim, 0.006);
  rb(g, [0.35, 0, -0.005], [0.41, 2.06, 0.018], trim, 0.006);
  rb(g, [-0.41, 2.0, -0.005], [0.41, 2.06, 0.018], trim, 0.006);
  // 문짝 (벽 안쪽으로 4cm). 경첩을 축으로 묶어 둔다
  const leaf = new THREE.Group(); leaf.position.set(0.348, 0, -0.075); g.add(leaf);
  if (name) { leaf.name = name; leaf.userData.keep = true; }
  const l = new THREE.Group(); l.position.set(-0.348, 0, 0.075); leaf.add(l);
  rb(l, [-0.348, 0.012, -0.075], [0.348, 1.995, -0.04], abs, 0.005, 2);
  slab(l, 0.5, 0.95, 0.001, 0.02, 0.004, abs, [0, 1.3, -0.04]);
  if (name) slab(l, 0.5, 0.95, 0.001, 0.02, 0.004, abs, [0, 1.3, -0.075], [0, Math.PI, 0]);
  // 아래 통풍 갤러리
  for (const s of name ? [0, 1] : [0]) {
    const v = new THREE.Group(); l.add(v);
    if (s) { v.position.z = -0.115; v.rotation.y = Math.PI; }
    rb(v, [-0.22, 0.1, -0.042], [0.22, 0.32, -0.038], M({ color: 0x6a6864 }), 0.004, 1, { cast: false });
    for (let i = 0; i < 7; i++) {
      const s = rb(v, [-0.215, 0.11 + i * 0.03, -0.042], [0.215, 0.128 + i * 0.03, -0.03], abs, 0.003);
      s.rotation.x = -0.5;
    }
    // 레버 손잡이
    const m = s ? -1 : 1, lx = -0.29 * m;
    lathe(v, [[0, 0], [0.03, 0], [0.03, 0.004], [0.022, 0.012], [0, 0.013]], 12, hm, [lx, 0.95, -0.04], [PI / 2, 0, 0]);
    cyl(v, 0.01, 0.01, 0.035, 8, hm, [lx, 0.95, -0.02], [PI / 2, 0, 0]);
    tube(v, [[lx, 0.95, -0.003], [lx + 0.04 * m, 0.948, 0.005], [lx + 0.1 * m, 0.944, 0.008], [lx + 0.12 * m, 0.938, 0.002]], 0.008, hm, 10, 8);
  }
  // 욕실 턱 (대리석)
  rb(g, [-0.35, -0.02, -0.1], [0.35, 0.03, 0.004], M({ map: TEX.marble([1, 0.2]) }), 0.008);
  return g;
}

// ======================= 우산 (접힌 장우산) =======================
export function umbrella(color) {
  const g = new THREE.Group();
  const cloth = M({ color });
  const metal = MP({ color: 0x8a8a8c, shininess: 60 });
  cyl(g, 0.004, 0.006, 0.08, 6, metal, [0, 0.04, 0]);                                     // 꼭지
  // 천 (8개 주름이 있는 회전체를 납작하게 비튼다)
  const geo = new THREE.LatheGeometry([[0.004, 0.06], [0.022, 0.12], [0.034, 0.32], [0.036, 0.5], [0.02, 0.62], [0.008, 0.66]].map(p => new THREE.Vector2(...p)), 16);
  const pa = geo.attributes.position;
  for (let i = 0; i < pa.count; i++) {
    const x = pa.getX(i), z = pa.getZ(i), a = Math.atan2(z, x), f = 1 + 0.18 * Math.cos(a * 8);
    pa.setXYZ(i, x * f, pa.getY(i), z * f);
  }
  geo.computeVertexNormals();
  add(g, geo, cloth);
  rb(g, [-0.03, 0.4, -0.03], [0.03, 0.43, 0.03], M({ color: 0x1a1a1a }), 0.012);          // 끈
  cyl(g, 0.006, 0.006, 0.18, 6, metal, [0, 0.74, 0]);
  tube(g, [[0, 0.82, 0], [0, 0.88, 0], [0.012, 0.92, 0], [0.045, 0.93, 0], [0.065, 0.9, 0], [0.06, 0.875, 0]], 0.011, MP({ color: 0x3a2618, shininess: 40 }), 16, 8);
  g.traverse(o => { if (o.isMesh) o.castShadow = true; });
  return g;
}

// ======================= 신발 =======================
// 발 모양 윤곽 (뒤꿈치 y=0, 앞코 y=L)
function footShape(W, L, sx = 1, sy = 1, oy = 0) {
  const p = [[0, 0], [0.34, 0.03], [0.43, 0.16], [0.41, 0.38], [0.48, 0.62], [0.43, 0.84], [0.24, 0.97], [0, 1], [-0.2, 0.975], [-0.38, 0.86], [-0.44, 0.64], [-0.36, 0.42], [-0.38, 0.18], [-0.32, 0.03]];
  const pts = p.map(([x, y]) => new THREE.Vector2(x * W * sx, oy + y * L * sy));
  const s = new THREE.Shape();
  s.moveTo(pts[0].x, pts[0].y);
  s.splineThru([...pts.slice(1), pts[0]]);
  return s;
}
// 윤곽을 바닥에 눕혀 위로 솟게 한다 (뒤꿈치 z=0, 앞코 z=-L)
function footSolid(shape, depth, bevelT, bevelS, segs = 2) {
  const geo = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: true, bevelThickness: bevelT, bevelSize: bevelS, bevelSegments: segs, curveSegments: 3 });
  geo.rotateX(-PI / 2);
  geo.translate(0, bevelT, 0);
  return geo;
}

// 운동화: kind 'sneaker'. mirror = 1(오른발) / -1(왼발)
export function sneaker(parent, x, y, z, ry, mirror, upperC, accentC) {
  const g = new THREE.Group();
  const L = 0.265, W = 0.095;
  const sole = M({ color: 0xeeeeea });
  add(g, footSolid(footShape(W, L), 0.012, 0.006, 0.004), sole);
  // 갑피: 안쪽으로 줄인 윤곽을 두툼하게 올리고, 앞으로 갈수록 낮춘다
  const up = footSolid(footShape(W, L, 0.9, 0.93, 0.008), 0.02, 0.022, 0.012, 3);
  const pa = up.attributes.position;
  const base = 0.024;
  const prof = (t) => 1 - 0.58 * THREE.MathUtils.smoothstep(t, 0.3, 1.0);
  for (let i = 0; i < pa.count; i++) {
    const t = -pa.getZ(i) / L, yy = pa.getY(i);
    pa.setY(i, base + Math.max(0, yy) * prof(t));
  }
  up.computeVertexNormals();
  add(g, up, M({ color: upperC }));
  const topAt = (t) => base + 0.064 * prof(t);
  // 발목 입구 (안이 어둡다)
  add(g, new THREE.CylinderGeometry(0.03, 0.026, 0.02, 12), M({ color: 0x2a2a30 }), [0, topAt(0.18) - 0.004, -0.06], [0, 0, 0], { scale: [1, 1, 1.45] });
  rb(g, [-0.02, topAt(0.05) - 0.03, -0.012], [0.02, topAt(0.05) + 0.006, 0.004], M({ color: accentC }), 0.008);   // 뒤꿈치 탭
  // 혀와 끈
  const tg = rb(g, [-0.022, topAt(0.42), -0.13], [0.022, topAt(0.42) + 0.012, -0.095], M({ color: upperC }), 0.006);
  tg.rotation.x = -0.5;
  for (let i = 0; i < 4; i++) {
    const t = 0.47 + i * 0.065;
    bx(g, [-0.022, topAt(t) + 0.001, -t * L - 0.004], [0.022, topAt(t) + 0.005, -t * L + 0.004], M({ color: 0xf4f4f0 }));
  }
  // 옆 띠 (상표가 아닌 단순한 색 띠)
  bx(g, [-W * 0.47, 0.026, -0.2], [W * 0.47, 0.034, -0.06], M({ color: accentC }));
  g.scale.x = mirror;
  g.position.set(x, y, z); g.rotation.y = ry;
  g.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
  parent.add(g);
  blob(parent, x - Math.sin(ry) * 0.13, z - Math.cos(ry) * 0.13, y, 0.16, 0.34, 0.45, ry);
  return g;
}

// 굽 있는 구두 (펌프스)
export function pump(parent, x, y, z, ry, mirror, color) {
  const g = new THREE.Group();
  const L = 0.24, W = 0.078, heel = 0.055;
  const tilt = new THREE.Group();
  const mat = MP({ color, shininess: 60, specular: 0x444444 });
  add(tilt, footSolid(footShape(W, L), 0.003, 0.002, 0.0015), M({ color: 0x141414 }));
  // 갑피: 뒤쪽 2/3는 구멍이 뚫린 얇은 벽, 앞코는 덮여 있다
  const s = footShape(W, L, 1, 1);
  const hole = footShape(W, L, 0.8, 0.62, 0.025);
  s.holes.push(hole);
  const up = footSolid(s, 0.024, 0.004, 0.0025);
  const pa = up.attributes.position;
  for (let i = 0; i < pa.count; i++) {
    const t = -pa.getZ(i) / L, yy = pa.getY(i);
    if (yy > 0.008) pa.setY(i, 0.008 + (yy - 0.008) * (t > 0.6 ? 1.15 - (t - 0.6) * 1.4 : 1));
  }
  up.computeVertexNormals();
  add(tilt, up, mat);
  // 깔창
  const ins = new THREE.ShapeGeometry(footShape(W, L, 0.8, 0.62, 0.025), 3);
  ins.rotateX(-PI / 2);
  add(tilt, ins, M({ color: 0xb89a7a }), [0, 0.0065, 0]);
  const a = Math.asin(heel / L);
  tilt.rotation.x = -a;
  tilt.position.y = heel;
  g.add(tilt);
  cyl(g, 0.016, 0.008, heel, 8, mat, [0, heel / 2, -0.025]);
  g.scale.x = mirror;
  g.position.set(x, y, z); g.rotation.y = ry;
  g.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
  parent.add(g);
  blob(parent, x - Math.sin(ry) * 0.12, z - Math.cos(ry) * 0.12, y, 0.13, 0.3, 0.4, ry);
  return g;
}

// 납작한 단화 (신발장 아래 칸)
function flat(parent, x, y, z, mirror, color) {
  const g = new THREE.Group();
  const L = 0.235, W = 0.08;
  add(g, footSolid(footShape(W, L), 0.004, 0.002, 0.0015), M({ color: 0x222222 }));
  const s = footShape(W, L); s.holes.push(footShape(W, L, 0.8, 0.6, 0.02));
  add(g, footSolid(s, 0.02, 0.004, 0.0025), M({ color }));
  g.scale.x = mirror; g.position.set(x, y, z); g.rotation.y = 0.04 * mirror;
  parent.add(g);
}

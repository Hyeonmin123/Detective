// 4층 복도: 프롤로그에서 초아가 걸어오는 곳, 걸쇠 걸린 문틈과 도어뷰로 보이는 곳
// 방(room.js)과 같은 좌표를 쓴다. 언니 집(402호) 현관문이 z=7.0이고 복도는 z 7.1~8.8, 바닥 y=-0.12
import * as THREE from 'three';
import { TEX, M, MP, Mglow, canvasTex } from './ps1.js';
import { add, bx, rb, slab, tube, cyl, place, crease, blob, puff } from './kit.js';

const PI = Math.PI;
export const HALL = { x0: -4.6, x1: 5.3, z0: 7.1, z1: 8.8, y0: -0.12, y1: 2.4 };
const { x0, x1, z0, z1, y0, y1 } = HALL;
const WAIN = 1.02;                        // 아래쪽 어두운 칠의 높이

// 아래는 짙은 회녹색, 위는 누렇게 바랜 흰색으로 칠한 벽. 긁힌 자국과 물때
const paintTex = (rep, base, seed) => canvasTex(64, (g, n, r) => {
  for (let y = 0; y < n; y += 2) for (let x = 0; x < n; x += 2) {
    const k = (r() - 0.5) * 7; g.fillStyle = `rgb(${base[0] + k | 0},${base[1] + k | 0},${base[2] + k | 0})`; g.fillRect(x, y, 2, 2);
  }
  g.globalAlpha = 0.1; g.fillStyle = '#2a2418';
  for (let i = 0; i < 5; i++) { g.beginPath(); g.ellipse(r() * n, r() * n, 5 + r() * 12, 3 + r() * 8, r() * 3, 0, 7); g.fill(); }
  g.globalAlpha = 0.22; g.strokeStyle = '#4a4436';
  for (let i = 0; i < 3; i++) { let x = r() * n, y = r() * n; g.beginPath(); g.moveTo(x, y); for (let k = 0; k < 4; k++) { x += (r() - 0.5) * 12; y += r() * 9; g.lineTo(x, y); } g.stroke(); }
}, { repeat: rep, seed });
// 도끼다시(인조석) 바닥
const terrazzo = (rep) => canvasTex(64, (g, n, r) => {
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const v = r(), b = v < 0.12 ? 74 : v < 0.2 ? 168 : 122 + (r() - 0.5) * 16;
    g.fillStyle = `rgb(${b | 0},${b | 0},${b - 6 | 0})`; g.fillRect(x, y, 1, 1);
  }
  g.fillStyle = '#8a7a4a'; g.fillRect(0, 0, n, 1); g.fillRect(0, 0, 1, n);
}, { repeat: rep, seed: 401 });
// 호수 판, 층수 표시: 가까이 가면 읽힌다
const plate = (text, bg, fg, h = 24) => canvasTex(48, (g, n, r, hh) => {
  g.fillStyle = bg; g.fillRect(0, 0, n, hh); g.fillStyle = fg;
  g.font = `bold ${hh * 0.72 | 0}px sans-serif`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(text, n / 2, hh / 2 + 1);
}, { h, seed: 403 });

// 다른 집 현관문 (겉면). 로컬: 문 가운데 x=0, 벽면 z=0, 복도 쪽이 +z. 여는 쪽이 +x
function neighborDoor(num, tint, flyers = []) {
  const g = new THREE.Group();
  const frame = MP({ map: TEX.steel([2, 6], [84, 80, 76]), shininess: 14, specular: 0x1c1c1c });
  const steel = MP({ map: TEX.steel([3, 3], tint), shininess: 16, specular: 0x1c1c1c });
  const chrome = MP({ color: 0xa8a8ac, shininess: 70, specular: 0x8a8a8a });
  bx(g, [-0.52, y0, -0.02], [-0.44, 2.05, 0.025], frame); bx(g, [0.44, y0, -0.02], [0.52, 2.05, 0.025], frame);
  bx(g, [-0.52, 1.97, -0.02], [0.52, 2.05, 0.025], frame);
  bx(g, [-0.44, y0 + 0.012, -0.03], [0.44, 1.97, -0.005], steel);
  for (const [cy, h] of [[1.46, 0.74], [0.47, 0.82]]) slab(g, 0.62, h, 0.001, 0.03, 0.005, steel, [0, cy, -0.006]);
  cyl(g, 0.013, 0.013, 0.01, 10, chrome, [0, 1.56, 0.004], [PI / 2, 0, 0]);
  rb(g, [0.34, 0.98, -0.006], [0.42, 1.3, 0.03], MP({ color: 0x18181c, shininess: 60, specular: 0x444444 }), 0.012, 2);
  tube(g, [[0.38, 0.9, 0.0], [0.38, 0.9, 0.05], [0.32, 0.9, 0.06], [0.25, 0.895, 0.055]], 0.01, chrome, 10, 6);
  rb(g, [-0.1, 1.68, -0.006], [0.1, 1.77, 0.008], M({ map: plate(num, '#d8d4c8', '#2a2a2a') }), 0.003, 1);
  for (const [t, x, y, w, h, r] of flyers) add(g, new THREE.PlaneGeometry(w, h), M({ map: t }), [x, y, 0.007], [0, 0, r], { cast: false });
  return g;
}

function boxes(parent, x, z, ry, list) {
  const g = new THREE.Group(); g.position.set(x, y0, z); g.rotation.y = ry; parent.add(g);
  let y = 0;
  for (const [w, h, d, dx, r, c] of list) {
    const b = new THREE.Group(); b.position.set(dx, y, 0); b.rotation.y = r; g.add(b);
    rb(b, [-w / 2, 0, -d / 2], [w / 2, h, d / 2], M({ map: TEX.plain(c, 8, 407) }), 0.004, 1);
    bx(b, [-0.025, h, -d / 2], [0.025, h + 0.001, d / 2], M({ color: 0xc8b078 }), { cast: false });
    bx(b, [-w * 0.35, h * 0.35, d / 2], [w * 0.05, h * 0.7, d / 2 + 0.001], M({ color: 0xe8e6de }), { cast: false });
    y += h;
  }
  return g;
}

export function hallway() {
  const g = new THREE.Group(); g.name = 'Hall';
  const up = (n) => M({ map: paintTex([n, 1], [196, 190, 172], 411) });
  const low = (n) => M({ map: paintTex([n, 1], [92, 106, 98], 413) });
  const ceilM = M({ map: paintTex([5, 1], [178, 176, 166], 417) });
  const W = x1 - x0;

  // 바닥과 천장
  add(g, new THREE.PlaneGeometry(W, z1 - z0), M({ map: terrazzo([W / 0.9, 2]) }), [(x0 + x1) / 2, y0, (z0 + z1) / 2], [-PI / 2, 0, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(W, z1 - z0), ceilM, [(x0 + x1) / 2, y1, (z0 + z1) / 2], [PI / 2, 0, 0], { cast: false });
  // 벽 한 토막: 위아래 색이 다르고 사이에 짙은 줄
  const wall = (a, b, zf, dir) => {
    const len = b - a, mk = (h0, h1, m) => add(g, new THREE.PlaneGeometry(len, h1 - h0), m, [(a + b) / 2, (h0 + h1) / 2, zf], [0, dir > 0 ? 0 : PI, 0], { cast: false });
    mk(y0, WAIN, low(Math.max(1, Math.round(len / 1.3)))); mk(WAIN, y1, up(Math.max(1, Math.round(len / 1.3))));
    const z = zf + dir * 0.002;
    add(g, new THREE.PlaneGeometry(len, 0.03), M({ color: 0x2e3a34 }), [(a + b) / 2, WAIN, z], [0, dir > 0 ? 0 : PI, 0], { cast: false });
    bx(g, [a, y0, Math.min(zf, zf + dir * 0.012)], [b, y0 + 0.09, Math.max(zf, zf + dir * 0.012)], M({ color: 0x3a3c38 }), { cast: false });
  };
  // 언니 집 쪽 벽 (z=7.1): 문 자리 둘을 비운다. 402호 문은 room.js의 frontDoor가 채운다
  // 방 벽의 바깥 면과 겹치면 그림자에 줄이 생겨서 1.2cm 앞에 둔다
  const zw = z0 + 0.012; wall(x0, -1.72, zw, 1); wall(-0.68, 1.835, zw, 1); wall(2.865, x1, zw, 1);
  for (const [a, b] of [[-1.72, -0.68], [1.835, 2.865]]) add(g, new THREE.PlaneGeometry(b - a, y1 - 2.05), up(1), [(a + b) / 2, (y1 + 2.05) / 2, zw], [0, 0, 0], { cast: false });
  // 402호 문이 벽보다 들어간 만큼의 옆면
  const jamb = MP({ map: TEX.steel([1, 6], [84, 80, 76]), shininess: 14, specular: 0x1c1c1c });
  bx(g, [1.835, y0, 7.0], [1.905, 2.05, 7.112], jamb); bx(g, [2.795, y0, 7.0], [2.865, 2.05, 7.112], jamb); bx(g, [1.835, 1.976, 7.0], [2.865, 2.05, 7.112], jamb);
  bx(g, [1.905, y0, 7.0], [2.795, y0 + 0.012, 7.12], M({ map: TEX.marble([2, 0.3]) }));
  // 맞은편 벽 (z=8.8): 왼쪽 끝은 계단으로 트여 있다
  wall(-2.2, 0.08, z1, -1); wall(1.12, 3.26, z1, -1); wall(4.3, x1, z1, -1);
  for (const [a, b] of [[0.08, 1.12], [3.26, 4.3]]) add(g, new THREE.PlaneGeometry(b - a, y1 - 2.05), up(1), [(a + b) / 2, (y1 + 2.05) / 2, z1], [0, PI, 0], { cast: false });
  // 양 끝 벽
  const endWall = (x, dir) => {
    const ry = dir > 0 ? PI / 2 : -PI / 2;
    add(g, new THREE.PlaneGeometry(z1 - z0, WAIN - y0), low(1), [x, (y0 + WAIN) / 2, (z0 + z1) / 2], [0, ry, 0], { cast: false });
    add(g, new THREE.PlaneGeometry(z1 - z0, y1 - WAIN), up(1), [x, (y1 + WAIN) / 2, (z0 + z1) / 2], [0, ry, 0], { cast: false });
  };
  endWall(x0, 1); endWall(x1, -1);

  // 이웃집 문
  const tint = [92, 84, 80];
  place(g, neighborDoor('401', tint, [[TEX.flyer(431, '#fff4dc', '#2060a0', '#e8a020'), -0.1, 1.2, 0.12, 0.16, 0.06]]), [-1.2, 0, z0], 'z+');
  place(g, neighborDoor('405', tint), [0.6, 0, z1], 'z-');
  place(g, neighborDoor('403', tint, [[TEX.flyer(433, '#ffffff', '#a01a1a', '#d03030'), 0.12, 1.3, 0.1, 0.13, -0.05], [TEX.flyer(435, '#fff8d0', '#222222', '#30a050'), -0.08, 1.22, 0.09, 0.12, 0.08]]), [3.78, 0, z1], 'z-');

  // 언니 집 옆: 호수 판과 초인종 (카메라 렌즈가 달린 인터폰 바깥쪽)
  rb(g, [2.25, 2.1, z0], [2.45, 2.2, z0 + 0.024], M({ map: plate('402', '#d8d4c8', '#2a2a2a') }), 0.003, 1);
  const bell = new THREE.Group(); bell.position.set(1.62, 1.34, zw); g.add(bell);
  rb(bell, [-0.045, -0.075, 0], [0.045, 0.075, 0.022], MP({ color: 0xd8d6d0, shininess: 40 }), 0.01, 2);
  cyl(bell, 0.013, 0.013, 0.006, 12, MP({ color: 0x0a0a0e, shininess: 90, specular: 0x888888 }), [0, 0.04, 0.024], [PI / 2, 0, 0]);
  bx(bell, [-0.02, -0.004, 0.022], [0.02, 0.0, 0.0235], M({ color: 0x55534c }), { cast: false }); bx(bell, [-0.02, 0.006, 0.022], [0.02, 0.01, 0.0235], M({ color: 0x55534c }), { cast: false });
  cyl(bell, 0.016, 0.016, 0.008, 12, MP({ color: 0xf2f0ea, shininess: 50 }), [0, -0.04, 0.024], [PI / 2, 0, 0]);
  add(bell, new THREE.TorusGeometry(0.018, 0.002, 4, 16), Mglow(0xff7030, 0.9), [0, -0.04, 0.0225], [0, 0, 0], { cast: false });

  // 센서등 셋: 사람이 지나가면 켜진다. 재질 이름으로 게임에서 켜고 끈다
  [-3.0, 0.3, 2.9].forEach((x, i) => {
    const s = new THREE.Group(); s.position.set(x, y1, 7.95); g.add(s);
    cyl(s, 0.13, 0.13, 0.02, 16, MP({ color: 0xc8c4b8, shininess: 30 }), [0, -0.01, 0]);
    add(s, new THREE.SphereGeometry(0.115, 14, 6, 0, PI * 2, PI / 2, PI / 2), Object.assign(Mglow(0xfff0d0, 1.3), { name: 'GLOW_SENS' + i }), [0, -0.02, 0], [0, 0, 0], { cast: false, scale: [1, 0.7, 1] });
    rb(s, [0.14, -0.035, -0.02], [0.18, 0, 0.02], M({ color: 0x3a3a3e }), 0.006, 1);
  });

  // 소화전: 빨간 함과 늘 켜져 있는 작은 불
  rb(g, [-2.05, 0.35, z1 - 0.1], [-1.35, 1.35, z1], MP({ color: 0xa82a22, shininess: 30 }), 0.01, 2);
  rb(g, [-2.0, 0.4, z1 - 0.108], [-1.4, 1.1, z1 - 0.1], MP({ color: 0xb8342a, shininess: 30 }), 0.004, 1);
  bx(g, [-1.98, 0.9, z1 - 0.112], [-1.6, 1.0, z1 - 0.108], M({ color: 0xe8e0d8 }), { cast: false });
  cyl(g, 0.045, 0.045, 0.012, 14, MP({ color: 0x8a201a }), [-1.52, 1.23, z1 - 0.105], [PI / 2, 0, 0]);
  add(g, new THREE.SphereGeometry(0.032, 10, 6), Mglow(0xff2818, 1.6), [-1.85, 1.23, z1 - 0.105], [0, 0, 0], { cast: false });

  // 계량기 함, 천장 밑 배관, 전선 몰드
  for (const x of [0.95, 3.35]) {
    const zf = x < 2 ? z0 : z0;
    rb(g, [x - 0.17, 1.42, zf], [x + 0.17, 1.86, zf + 0.1], MP({ color: 0xb8b4a6, shininess: 20 }), 0.008, 1);
    bx(g, [x - 0.1, 1.66, zf + 0.1], [x + 0.1, 1.79, zf + 0.102], MP({ color: 0x1c2422, shininess: 80, specular: 0x777777 }), { cast: false });
  }
  const pipe = M({ color: 0xa8a498 });
  for (const [z, r, y] of [[z0 + 0.1, 0.035, y1 - 0.09], [z0 + 0.19, 0.02, y1 - 0.06]]) cyl(g, r, r, W, 8, pipe, [(x0 + x1) / 2, y, z], [0, 0, PI / 2]);
  for (let x = -4; x < 5.2; x += 1.5) bx(g, [x, y1 - 0.14, z0], [x + 0.025, y1, z0 + 0.22], M({ color: 0x6a665c }));

  // 오른쪽 끝 창: 뿌연 유리에 바깥 가로등 빛
  const win = canvasTex(32, (c, n, r) => {
    const gr = c.createLinearGradient(0, 0, 0, n); gr.addColorStop(0, '#0a0f1c'); gr.addColorStop(0.6, '#1c2230'); gr.addColorStop(1, '#5a3c1c');
    c.fillStyle = gr; c.fillRect(0, 0, n, n); for (let i = 0; i < 70; i++) { c.fillStyle = `rgba(255,220,170,${r() * 0.06})`; c.fillRect(r() * n, r() * n, 2, 1); }
  }, { seed: 441 });
  add(g, new THREE.PlaneGeometry(0.9, 0.95), new THREE.MeshBasicMaterial({ map: win }), [x1 - 0.004, 1.45, 7.95], [0, -PI / 2, 0], { cast: false, recv: false });
  const sash = MP({ color: 0x8a8880, shininess: 30 });
  for (const [a, b] of [[[7.46, 0.93], [8.44, 0.98]], [[7.46, 1.92], [8.44, 1.97]], [[7.46, 0.93], [7.51, 1.97]], [[8.39, 0.93], [8.44, 1.97]], [[7.93, 0.95], [7.97, 1.95]]]) bx(g, [x1 - 0.04, a[1], a[0]], [x1, b[1], b[0]], sash);

  // 복도에 내놓은 것들: 택배, 우산, 분리수거, 화분
  boxes(g, 4.55, 7.42, 0.1, [[0.46, 0.3, 0.34, 0, 0, [176, 138, 92]], [0.34, 0.2, 0.26, 0.03, 0.2, [186, 150, 104]]]);
  boxes(g, -0.35, 7.36, -0.05, [[0.32, 0.16, 0.24, 0, 0, [180, 144, 98]]]);
  const bagM = MP({ color: 0xd8d8d4, shininess: 50 });
  puff(g, [0.19, 0.22, 0.17], [0.8, 0.75, 0.8], bagM, [4.75, y0 + 0.21, 8.5]); puff(g, [0.05, 0.05, 0.05], [1, 1, 1], bagM, [4.75, y0 + 0.45, 8.5]);
  cyl(g, 0.11, 0.09, 0.42, 10, MP({ color: 0x4a5a66, shininess: 30 }), [1.32, y0 + 0.21, 8.6]);
  for (const [dx, dz, c] of [[0.02, 0.02, 0x7a2030], [-0.04, -0.01, 0x26303e]]) { cyl(g, 0.03, 0.012, 0.7, 6, M({ color: c }), [1.32 + dx, y0 + 0.5, 8.6 + dz], [dz * 2, 0, -dx * 3]); tube(g, [[1.32 + dx * 2, y0 + 0.84, 8.6 + dz], [1.33 + dx * 2, y0 + 0.93, 8.6 + dz], [1.37 + dx * 2, y0 + 0.93, 8.6 + dz]], 0.009, M({ color: 0x241a12 }), 8, 5); }
  cyl(g, 0.13, 0.1, 0.22, 12, M({ color: 0x9a5a3c }), [5.05, y0 + 0.11, 7.4]);
  for (let i = 0; i < 6; i++) tube(g, [[5.05, y0 + 0.2, 7.4], [5.05 + Math.cos(i * 1.05) * 0.08, y0 + 0.42, 7.4 + Math.sin(i * 1.05) * 0.08], [5.05 + Math.cos(i * 1.05) * 0.22, y0 + 0.36, 7.4 + Math.sin(i * 1.05) * 0.2]], 0.007, M({ color: 0x4a5a30 }), 6, 4);
  blob(g, 4.55, 7.42, y0, 0.7, 0.55, 0.5); blob(g, -0.35, 7.36, y0, 0.5, 0.4, 0.45); blob(g, 4.75, 8.5, y0, 0.55, 0.5, 0.5); blob(g, 1.32, 8.6, y0, 0.35, 0.35, 0.5);

  // 계단실 (z > 8.8, x -4.6~-2.2): 왼쪽은 내려가고 오른쪽은 올라간다
  const st = M({ map: terrazzo([1, 0.4]) }), nose = M({ color: 0x5a4c2a }), rail = MP({ color: 0x3a3e42, shininess: 30 });
  const run = 0.27, rise = 0.17, N = 8;
  for (let i = 0; i < N; i++) {
    const z = z1 + i * run;
    bx(g, [x0, y0 - rise * (i + 1) - 0.3, z], [-3.46, y0 - rise * (i + 1), z + run], st); bx(g, [x0, y0 - rise * i - 0.03, z - 0.012], [-3.46, y0 - rise * i, z], nose, { cast: false });
    bx(g, [-3.34, y0 + rise * i - 0.1, z + 0.06], [-2.2, y0 + rise * (i + 1), z + run + 0.06], st); bx(g, [-3.34, y0 + rise * (i + 1) - 0.03, z + 0.048], [-2.2, y0 + rise * (i + 1), z + 0.06], nose, { cast: false });
  }
  const zb = z1 + N * run;
  bx(g, [x0, y0 - rise * N - 0.2, zb], [-3.4, y0 - rise * N, zb + 1.1], st);
  bx(g, [-3.4, y0 + rise * N - 0.2, zb + 0.06], [-2.2, y0 + rise * N, zb + 1.1], st);
  const sw = M({ map: paintTex([3, 3], [150, 148, 134], 419) });
  add(g, new THREE.PlaneGeometry(4, 7), sw, [x0, 1, z1 + 2], [0, PI / 2, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(4, 7), sw, [-2.2, 1, z1 + 2], [0, -PI / 2, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(2.4, 7), sw, [-3.4, 1, zb + 1.1], [0, PI, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(2.4, 4), M({ color: 0x3a3a36 }), [-3.4, 4.4, z1 + 2], [PI / 2, 0, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(2.4, 2.1), sw, [-3.4, 3.45, z1 - 0.001], [0, 0, 0], { cast: false });
  bx(g, [x0, y1 - 0.02, z1], [-2.2, y1 + 0.2, z1 + 0.06], sw);
  // 난간
  for (let i = 0; i <= N; i += 2) {
    const z = z1 + i * run; cyl(g, 0.014, 0.014, 0.85, 6, rail, [-3.4, y0 - rise * i + 0.42, z]); cyl(g, 0.014, 0.014, 0.85, 6, rail, [-3.38, y0 + rise * i + 0.42, z + 0.06]);
  }
  tube(g, [[-3.4, y0 + 0.86, z1 - 0.06], [-3.4, y0 + 0.86 - rise * N, zb]], 0.024, MP({ color: 0x5a3a24, shininess: 40 }), 4, 6);
  tube(g, [[-3.38, y0 + 0.86, z1], [-3.38, y0 + 0.86 + rise * N, zb + 0.06]], 0.024, MP({ color: 0x5a3a24, shininess: 40 }), 4, 6);
  // 층수 표시
  add(g, new THREE.CircleGeometry(0.16, 20), M({ map: canvasTex(48, (c, n) => { c.fillStyle = '#2e5a4a'; c.fillRect(0, 0, n, n); c.fillStyle = '#e8e4d8'; c.font = 'bold 36px sans-serif'; c.textAlign = 'center'; c.textBaseline = 'middle'; c.fillText('4', n / 2, n / 2 + 2); }, { seed: 443 }) }), [x0 + 0.004, 1.65, 7.95], [0, PI / 2, 0], { cast: false });

  // 구석 그늘
  const F = [0, 1, 0];
  crease(g, [-4.6, y0, z0], [1.83, y0, z0], 0.16, [0, 0, 1], F, 0.5); crease(g, [2.87, y0, z0], [x1, y0, z0], 0.16, [0, 0, 1], F, 0.5);
  crease(g, [-2.2, y0, z1], [x1, y0, z1], 0.16, [0, 0, -1], F, 0.5); crease(g, [x1, y0, z0], [x1, y0, z1], 0.16, [-1, 0, 0], F, 0.5);
  crease(g, [x0, y1, z0], [x1, y1, z0], 0.35, [0, 0, 1], [0, -1, 0], 0.35); crease(g, [-2.2, y1, z1], [x1, y1, z1], 0.35, [0, 0, -1], [0, -1, 0], 0.35);
  return g;
}

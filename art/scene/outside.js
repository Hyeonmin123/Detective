// 창밖: 건물 앞 길, 맞은편 24시 편의점(가상), 닫힌 카페, 가로등, 차
// 방은 4층이라 땅은 y = GY. 창은 z=0 벽에 있고 밖은 -z 쪽이다
import * as THREE from 'three';
import { canvasTex, M, MP, Mglow, ps1 } from './ps1.js';
import { add, bx, rb, cyl } from './kit.js';

export const GY = -9.6;
const PI = Math.PI;

const basic = (opt) => ps1(new THREE.MeshBasicMaterial(opt));

function rng(seed) { let s = seed >>> 0; return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296); }

const SKY = {
  night: [['0', '#03050c'], ['0.55', '#0a1224'], ['0.85', '#1a1c2c'], ['1', '#2a2230']],
  blue: [['0', '#0a1430'], ['0.55', '#1c2c50'], ['0.85', '#3a4868'], ['1', '#5a5a70']],
  dawn: [['0', '#2a3a58'], ['0.5', '#5a6a84'], ['0.85', '#a8a4a8'], ['1', '#c8b8a8']],
  morning: [['0', '#6a8ab0'], ['0.5', '#98b0c8'], ['0.85', '#d8d4cc'], ['1', '#f0dcc0']],
};
const FILL = { night: 0x10141c, blue: 0x283248, dawn: 0x56606e, morning: 0x8c929a };
function skyTex(time) {
  return canvasTex(16, (g, n, r, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h);
    for (const [o, c] of SKY[time]) gr.addColorStop(+o, c);
    g.fillStyle = gr; g.fillRect(0, 0, n, h);
  }, { h: 64 });
}
// 맞은편 건물 정면: 창 격자, 밤에는 몇 집만 불이 켜져 있다
function facadeTex(time, seed, floors, cols) {
  return canvasTex(64, (g, n, r, h) => {
    const wall = time === 'night' ? '#14161c' : '#6a6c74';
    g.fillStyle = wall; g.fillRect(0, 0, n, h);
    const fh = h / floors, cw = n / cols;
    for (let f = 0; f < floors; f++) for (let c = 0; c < cols; c++) {
      const on = r() < (time === 'night' ? 0.12 : 0.05);
      g.fillStyle = on ? (r() < 0.6 ? '#e8c070' : '#a8c8e8') : (time === 'night' ? '#0a0c10' : '#3a4050');
      g.fillRect(c * cw + cw * 0.2, f * fh + fh * 0.25, cw * 0.6, fh * 0.45);
    }
    g.fillStyle = time === 'night' ? '#1c1e24' : '#7a7c82';
    for (let f = 1; f < floors; f++) g.fillRect(0, f * fh - 1, n, 1);
  }, { h: 64, seed });
}

// ---------- 차 ----------
// 길이 방향이 x. kind: 'sedan' | 'police'
export function car({ color = 0x3a3c40, kind = 'sedan', phoneGlow = false, lightsOn = false }) {
  const g = new THREE.Group();
  const body = MP({ color: kind === 'police' ? 0xf0f0ee : color, shininess: 60, specular: 0x666666 });
  const glass = MP({ color: 0x10141a, shininess: 90, specular: 0x888888 });
  rb(g, [-2.3, 0.3, -0.9], [2.3, 0.95, 0.9], body, 0.18, 3);
  rb(g, [-1.25, 0.9, -0.78], [1.05, 1.45, 0.78], glass, 0.16, 3);
  rb(g, [-1.15, 1.38, -0.74], [0.95, 1.48, 0.74], body, 0.08, 2);
  for (const x of [-1.45, 1.45]) for (const z of [-0.82, 0.82]) {
    cyl(g, 0.33, 0.33, 0.22, 12, M({ color: 0x111111 }), [x, 0.33, z], [PI / 2, 0, 0]);
    cyl(g, 0.18, 0.18, 0.23, 8, MP({ color: 0x9a9a9a }), [x, 0.33, z], [PI / 2, 0, 0]);
  }
  // 앞(+x) 전조등, 뒤 후미등
  for (const z of [-0.6, 0.6]) {
    bx(g, [2.28, 0.68, z - 0.16], [2.32, 0.78, z + 0.16], lightsOn ? Mglow(0xfff4e0, 1.2) : MP({ color: 0xd8d8d0 }), { cast: false });
    bx(g, [-2.32, 0.7, z - 0.18], [-2.28, 0.8, z + 0.18], Mglow(0xa01010, lightsOn ? 1.2 : 0.25), { cast: false });
  }
  if (kind === 'police') {
    bx(g, [-2.31, 0.55, -0.91], [2.31, 0.68, 0.91], M({ color: 0x1a2a6a }), { cast: false });
    rb(g, [-0.35, 1.48, -0.55], [0.35, 1.6, 0.55], M({ color: 0x222222 }), 0.03);
    bx(g, [-0.3, 1.5, -0.5], [0.3, 1.62, -0.02], Object.assign(Mglow(0xff2020, 2.0), { name: 'GLOW_POLICE_RED' }), { cast: false });
    bx(g, [-0.3, 1.5, 0.02], [0.3, 1.62, 0.5], Object.assign(Mglow(0x2050ff, 2.0), { name: 'GLOW_POLICE_BLUE' }), { cast: false });
  }
  if (phoneGlow) {
    // 운전석의 휴대폰 불빛 (사람은 그리지 않는다)
    bx(g, [0.3, 1.0, 0.25], [0.42, 1.08, 0.33], Mglow(0x9ab8ff, 2.5), { cast: false });
    const p = new THREE.PointLight(0x9ab8ff, 0.6, 2.5, 2.0); p.userData.tag = 'juwon'; p.position.set(0.25, 1.15, 0.3); g.add(p);
  }
  return g;
}

// ---------- 거리 전체 ----------
// time: 'night' | 'blue'(05:30) | 'dawn'(06:30) | 'morning'(06:50), car: 'none' | 'juwon' | 'police'
export function street({ time = 'night', carKind = 'none' }) {
  const g = new THREE.Group(); g.name = 'Street';
  // 가로등과 맞은편 창 불빛은 05:30까지 켜져 있다
  const night = time === 'night' || time === 'blue';
  const ft = night ? 'night' : 'dawn';
  // 하늘
  add(g, new THREE.PlaneGeometry(260, 90), basic({ map: skyTex(time), fog: false }), [0, 20, -90], [0, 0, 0], { cast: false, recv: false });
  // 땅: 건물 앞 주차장, 길, 맞은편 인도
  const asphalt = M({ map: canvasTex(32, (gg, n, r) => { for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const k = 46 + (r() - 0.5) * 14; gg.fillStyle = `rgb(${k},${k},${k + 2})`; gg.fillRect(x, y, 1, 1); } }, { repeat: [40, 30], seed: 5 }) });
  add(g, new THREE.PlaneGeometry(120, 90), asphalt, [0, GY, -40], [-PI / 2, 0, 0], { cast: false });
  bx(g, [-60, GY, -20.5], [60, GY + 0.15, -17.6], M({ color: 0x6a6a68 }));                 // 맞은편 인도
  bx(g, [-60, GY, -6.0], [60, GY + 0.15, -4.4], M({ color: 0x6a6a68 }));                   // 이쪽 인도
  for (let x = -30; x < 30; x += 4) bx(g, [x, GY + 0.005, -11.9], [x + 2, GY + 0.01, -11.75], M({ color: 0xb8b8a8 }), { cast: false });
  // 주차 칸 선 (건물 앞)
  for (let x = -8; x < 10; x += 2.5) bx(g, [x, GY + 0.005, -4.4 + 0.0], [x + 0.1, GY + 0.01, -0.5], M({ color: 0x9a9a90 }), { cast: false });

  // 맞은편 건물 (5층) + 1층 편의점, 카페
  const bw0 = -12, bw1 = 16, bz = -20.6;
  add(g, new THREE.PlaneGeometry(bw1 - bw0, 15), basic({ map: facadeTex(ft, 3, 5, 14) }), [(bw0 + bw1) / 2, GY + 3.6 + 7.5, bz], [0, 0, 0], { cast: false });
  bx(g, [bw0, GY, bz - 12], [bw1, GY + 3.6, bz - 0.05], M({ color: night ? 0x202228 : 0x5a5c62 }));
  // 편의점: 밝은 유리 정면과 띠 간판 (가상의 이름: 글자 없이 색 띠)
  bx(g, [0, GY + 0.15, bz + 0.0], [6.4, GY + 3.0, bz + 0.05], basic({ color: night ? 0xe8f0f4 : 0xc8d4d8 }), { cast: false });
  for (let x = 0.8; x < 6.4; x += 1.6) bx(g, [x, GY + 0.15, bz + 0.05], [x + 0.08, GY + 3.0, bz + 0.1], M({ color: 0x3a3a3a }));
  bx(g, [-0.1, GY + 3.0, bz], [6.5, GY + 3.65, bz + 0.25], basic({ color: night ? 0xf4f4f0 : 0xd8d8d0 }), { cast: false });
  bx(g, [-0.1, GY + 3.05, bz + 0.25], [6.5, GY + 3.2, bz + 0.27], basic({ color: 0x20a860 }), { cast: false });
  bx(g, [-0.1, GY + 3.45, bz + 0.25], [6.5, GY + 3.6, bz + 0.27], basic({ color: 0xf08a20 }), { cast: false });
  bx(g, [1.2, GY + 3.24, bz + 0.25], [4.6, GY + 3.41, bz + 0.27], basic({ color: 0x205aa8 }), { cast: false });
  const storeL = new THREE.SpotLight(0xe8f4ff, night ? 70 : 20, 16, 1.2, 0.7, 1.4); storeL.position.set(3.2, GY + 2.6, bz + 0.6); storeL.target.position.set(3.2, GY, bz + 6); g.add(storeL, storeL.target);
  // 닫힌 카페: 어두운 유리, 차양
  bx(g, [7.0, GY + 0.15, bz], [11.5, GY + 2.8, bz + 0.05], MP({ color: 0x0c0e12, shininess: 80 }), { cast: false });
  rb(g, [6.8, GY + 2.8, bz], [11.7, GY + 3.0, bz + 1.1], M({ color: 0x5a2a24 }), 0.05).rotation.x = -0.15;
  // 편의점 앞 파라솔 탁자
  for (const x of [1.2, 4.5]) {
    cyl(g, 0.4, 0.4, 0.05, 10, M({ color: 0x2a6a3a }), [x, GY + 0.85, bz + 1.4]);
    cyl(g, 0.03, 0.03, 0.85, 6, M({ color: 0x777777 }), [x, GY + 0.57, bz + 1.4]);
  }
  // 멀리 있는 건물들
  for (const [x0, x1, hh, z] of [[-40, -13, 22, -34], [17, 42, 26, -36], [-6, 8, 34, -52], [9, 24, 18, -45]]) {
    add(g, new THREE.PlaneGeometry(x1 - x0, hh), basic({ map: facadeTex(ft, x0 * 7 + 100, Math.round(hh / 3), Math.round((x1 - x0) / 2)) }), [(x0 + x1) / 2, GY + hh / 2, z], [0, 0, 0], { cast: false });
  }

  // 가로등 (이쪽 인도)
  const pole = M({ color: 0x5a5c60 });
  cyl(g, 0.08, 0.1, 7.2, 8, pole, [4.2, GY + 3.6, -5.2]);
  rb(g, [3.0, GY + 7.1, -5.35], [4.25, GY + 7.25, -5.05], pole, 0.05);
  bx(g, [2.9, GY + 7.0, -5.32], [3.5, GY + 7.1, -5.08], night ? Mglow(0xffb060, 2.0) : MP({ color: 0x9a9a90 }), { cast: false });
  if (night) {
    // 아래로만 비추는 스포트라이트: 위층 방 안으로 새어 들지 않는다
    const sl = new THREE.SpotLight(0xffa850, 60, 16, 1.15, 0.6, 1.6); sl.position.set(3.2, GY + 6.8, -5.2); sl.target.position.set(3.2, GY, -5.6); g.add(sl, sl.target);
  }

  // 세워 둔 차들 (맞은편 길가)
  const parked = [[-9, 0xd8d8d4], [9.5, 0x9a9ca0], [14, 0x2a2a30]];
  for (const [x, c] of parked) { const cc = car({ color: c }); cc.position.set(x, GY, -16.3); g.add(cc); }
  // carKind 'all': Godot로 내보낼 때 두 차를 다 넣고 이름을 붙인다 (게임에서 켜고 끈다)
  if (carKind === 'juwon' || carKind === 'all') {
    // 주원의 짙은 회색 승용차: 편의점 앞 길가, 운전석에 휴대폰 불빛
    const cc = car({ color: 0x3a3c42, phoneGlow: night }); cc.name = 'CarJuwon'; cc.position.set(5.2, GY, -16.3); g.add(cc);
  }
  if (carKind === 'police' || carKind === 'all') {
    const cc = car({ kind: 'police', lightsOn: true }); cc.name = 'CarPolice'; cc.position.set(1.4, GY, -12.2); cc.rotation.y = PI; g.add(cc);
    const red = new THREE.PointLight(0xff2020, 4, 6, 1.5); red.userData.tag = 'police_red'; red.position.set(1.4, GY + 2.2, -11.9); g.add(red);
    const blue = new THREE.PointLight(0x2060ff, 2.5, 6, 1.5); blue.userData.tag = 'police_blue'; blue.position.set(1.4, GY + 2.2, -12.5); g.add(blue);
  }
  g.traverse(o => { if (o.isMesh) { o.castShadow = false; } });
  // 바깥 전체에 하늘빛을 깐다 (방 안 조명과 따로 놀게 emissive로 흉내)
  const sky = new THREE.Color(FILL[time]);
  g.traverse(o => {
    if (!o.isMesh || !o.material || !o.material.isMeshLambertMaterial && !o.material.isMeshPhongMaterial) return;
    const m = o.material = o.material.clone();
    if (m.emissiveMap || (m.emissive && m.emissive.getHex() !== 0)) return;
    m.emissive = sky.clone().multiply(m.color);
    if (m.map) m.emissiveMap = m.map;
  });
  return g;
}

// 욕실: x 0~1.3(안쪽 면), z 4.45~7.0. 바닥은 복도보다 조금 낮다
import * as THREE from 'three';
import { canvasTex, TEX, M, MP, Mglow, ps1 } from './ps1.js';
import { add, bx, rb, slab, lathe, tube, cyl, sph, puff, place } from './kit.js';

const PI = Math.PI;
export const BY = -0.05;                 // 욕실 바닥 높이
export const BATH = { x0: 0, x1: 1.3, z0: 4.45, z1: 7.0, ceil: 2.2 };

function wallTile(rep) {
  return canvasTex(32, (g, n, r, h) => {
    for (let y = 0; y < h; y++) for (let x = 0; x < n; x++) { const k = 232 + (r() - 0.5) * 6; g.fillStyle = `rgb(${k},${k},${k - 4})`; g.fillRect(x, y, 1, 1); }
    g.fillStyle = '#b8b4ac'; g.fillRect(0, 0, n, 1); g.fillRect(0, 0, 1, h);
  }, { h: 48, repeat: rep, seed: 201 });
}
function floorTile(rep) {
  return canvasTex(32, (g, n, r) => {
    for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const k = 150 + (r() - 0.5) * 16; g.fillStyle = `rgb(${k},${k - 2},${k - 8})`; g.fillRect(x, y, 1, 1); }
    g.fillStyle = '#6a665e';
    for (let i = 0; i < n; i += 8) { g.fillRect(0, i, n, 1); g.fillRect(i, 0, 1, n); }
  }, { repeat: rep, seed: 203 });
}
// 김이 서린 거울: 흐린 흰빛, 아래로 흘러내린 물자국 몇 줄
function fogTex() {
  return canvasTex(32, (g, n, r, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h);
    gr.addColorStop(0, '#d8dcde'); gr.addColorStop(0.7, '#c4c8cc'); gr.addColorStop(1, '#b0b4b8');
    g.fillStyle = gr; g.fillRect(0, 0, n, h);
    for (let i = 0; i < 6; i++) {
      const x = 2 + r() * (n - 4), y0 = r() * h * 0.5, len = 6 + r() * 20;
      g.fillStyle = 'rgba(120,130,140,0.55)'; g.fillRect(x, y0, 1, len);
      g.fillStyle = 'rgba(110,120,130,0.6)'; g.fillRect(x - 0.5, y0 + len, 2, 2);
    }
    g.fillStyle = 'rgba(255,255,255,0.12)';
    for (let i = 0; i < 40; i++) g.fillRect(r() * n, r() * h, 1, 1);
  }, { h: 40, seed: 207 });
}
// 포스트잇: hi = 클로즈업용 (글씨가 읽힌다)
export function postitTex(hi = false) {
  if (!hi) return canvasTex(16, (g, n) => {
    g.fillStyle = '#f4e46a'; g.fillRect(0, 0, n, n);
    g.fillStyle = '#4a4a8a'; g.fillRect(3, 4, 8, 1); g.fillRect(3, 7, 6, 1); g.fillRect(3, 10, 5, 1);
  });
  return canvasTex(256, (g, n) => {
    g.fillStyle = '#f6e670'; g.fillRect(0, 0, n, n);
    g.fillStyle = '#e8d450'; g.fillRect(0, 0, n, 26);
    g.fillStyle = '#2a2a6a';
    g.save(); g.translate(30, 104); g.rotate(-0.04);
    g.font = '52px "WenQuanYi Zen Hei"'; g.fillText('샴푸 삼.', 0, 0);
    g.font = '64px "WenQuanYi Zen Hei"'; g.fillText('됬다', 14, 92);
    g.restore();
  }, { seed: 211 });
}

// postit: 거울의 쪽지. rack: 세면대와 변기 사이의 작은 수납장 (물건을 올려 둘 수 있다)
export function bathroom({ lit = true, postitHi = false, postit = true, rack = false, door = null }) {
  const g = new THREE.Group();
  const { x0, x1, z0, z1, ceil } = BATH;
  const tileW = M({ map: wallTile([(z1 - z0) / 0.25, (ceil - BY) / 0.4]) });
  // 바닥, 벽 타일 (안쪽 면), 천장 판
  add(g, new THREE.PlaneGeometry(x1 - x0, z1 - z0), M({ map: floorTile([5, 10]) }), [(x0 + x1) / 2, BY, (z0 + z1) / 2], [-PI / 2, 0, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(z1 - z0, ceil - BY), tileW, [x0 + 0.001, (ceil + BY) / 2, (z0 + z1) / 2], [0, PI / 2, 0], { cast: false });
  // 문 쪽 벽. door를 주면 [z 시작, z 끝, 높이]만큼 비운다
  for (const [a, b, y0, y1] of door ? [[z0, door[0], BY, ceil], [door[1], z1, BY, ceil], [door[0], door[1], door[2], ceil]] : [[z0, z1, BY, ceil]]) {
    const w = b - a, h = y1 - y0, q = new THREE.PlaneGeometry(w, h), uv = q.attributes.uv;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, (z1 - b + uv.getX(i) * w) / (z1 - z0), (y0 - BY + uv.getY(i) * h) / (ceil - BY));      // 줄눈이 이어지게
    add(g, q, tileW, [x1 - 0.001, (y0 + y1) / 2, (a + b) / 2], [0, -PI / 2, 0], { cast: false });
  }
  if (door) for (const z of door.slice(0, 2)) bx(g, [x1 - 0.004, BY, z - (z === door[0] ? 0.05 : 0)], [x1 + 0.012, door[2] + 0.05, z + (z === door[0] ? 0 : 0.05)], MP({ color: 0xe0ded6, shininess: 20 }), { cast: false });
  add(g, new THREE.PlaneGeometry(x1 - x0, ceil - BY), M({ map: wallTile([(x1 - x0) / 0.25, (ceil - BY) / 0.4]) }), [(x0 + x1) / 2, (ceil + BY) / 2, z0 + 0.001], [0, 0, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(x1 - x0, ceil - BY), M({ map: wallTile([(x1 - x0) / 0.25, (ceil - BY) / 0.4]) }), [(x0 + x1) / 2, (ceil + BY) / 2, z1 - 0.001], [0, PI, 0], { cast: false });
  bx(g, [x0, ceil, z0], [x1, ceil + 0.02, z1], M({ map: canvasTex(16, (gg, n) => { gg.fillStyle = '#ecece6'; gg.fillRect(0, 0, n, n); gg.fillStyle = '#c8c8c0'; gg.fillRect(0, 0, n, 1); }, { repeat: [1, 12] }) }));
  // 천장 등, 환풍기
  lathe(g, [[0, 0], [0.14, 0], [0.14, -0.015], [0.1, -0.04], [0, -0.045]], 14, lit ? Object.assign(Mglow(0xf4f6ff, 1.3), { name: 'GLOW_BATH' }) : MP({ color: 0xe8e8e8 }), [0.65, ceil, 5.8], [0, 0, 0], { cast: false });
  bx(g, [0.5, ceil - 0.01, 6.5], [0.75, ceil, 6.75], M({ map: TEX.grille() }), { cast: false });
  // 배수구
  cyl(g, 0.06, 0.06, 0.004, 12, MP({ color: 0x9a9a9a, shininess: 60 }), [0.4, BY + 0.002, 4.75]);

  // ---- 세면대 (x=0 벽, 문 맞은편) ----
  const cer = MP({ color: 0xf6f6f2, shininess: 70, specular: 0x555555 });
  const chrome = MP({ color: 0xc0c0c4, shininess: 90, specular: 0x999999 });
  const bz = 5.45;
  lathe(g, [[0.05, 0], [0.09, 0.02], [0.1, 0.6], [0.14, 0.7], [0, 0.7]], 12, cer, [0.2, BY, bz]);         // 받침 기둥
  const basin = new THREE.Group(); basin.position.set(0.24, 0.84, bz); g.add(basin);
  const bowl = new THREE.LatheGeometry([[0, -0.15], [0.12, -0.14], [0.2, -0.08], [0.25, 0.0], [0.26, 0.02], [0.22, 0.02], [0.18, -0.06], [0.1, -0.11], [0, -0.115]].map(p => new THREE.Vector2(...p)), 16);
  bowl.scale(1, 1, 1.25);
  add(basin, bowl, cer);
  cyl(basin, 0.02, 0.02, 0.005, 10, chrome, [0, -0.112, 0]);
  // 수전
  lathe(g, [[0, 0], [0.03, 0], [0.025, 0.08], [0, 0.08]], 10, chrome, [0.04, 0.86, bz]);
  tube(g, [[0.04, 0.93, bz], [0.06, 0.97, bz], [0.14, 0.97, bz], [0.16, 0.93, bz]], 0.012, chrome, 10, 6);
  rb(g, [0.02, 0.96, bz - 0.015], [0.1, 0.975, bz + 0.015], chrome, 0.006).rotation.z = 0.3;
  // 거울 (김이 서려 아무것도 비치지 않는다) + 포스트잇
  rb(g, [0.0, 1.08, bz - 0.3], [0.02, 1.88, bz + 0.3], MP({ color: 0xd0d0d0 }), 0.008);
  bx(g, [0.02, 1.1, bz - 0.28], [0.022, 1.86, bz + 0.28], MP({ map: fogTex(), shininess: 60, specular: 0x444444 }), { cast: false });
  if (postit) {
  const pi = bx(g, [0.022, 1.66, bz + 0.12], [0.0235, 1.74, bz + 0.2], M({ map: postitTex(postitHi) }), { cast: false });
  pi.rotation.x = 0.05;
  g.userData.postit = new THREE.Vector3(0.023, 1.70, bz + 0.16);
  }
  // 유리 선반: 칫솔 컵, 비누
  rb(g, [0.0, 1.0, bz - 0.25], [0.12, 1.012, bz + 0.25], ps1(new THREE.MeshPhongMaterial({ color: 0xc8e0e0, transparent: true, opacity: 0.5, shininess: 90 })), 0.004);
  lathe(g, [[0, 0], [0.03, 0], [0.034, 0.1], [0.031, 0.1], [0.027, 0.004], [0, 0.004]], 10, MP({ color: 0x8ac0d0, shininess: 60 }), [0.06, 1.012, bz - 0.15]);
  for (const [dz, c] of [[-0.008, 0xd04060], [0.01, 0x40a0d0]]) cyl(g, 0.005, 0.005, 0.18, 6, MP({ color: c }), [0.06, 1.1, bz - 0.15 + dz], [0.15, 0, dz * 10]);
  puff(g, [0.04, 0.015, 0.025], [0.5, 0.7, 0.5], MP({ color: 0xf0e0c0 }), [0.06, 1.03, bz + 0.12]);

  // ---- 변기 (x=0 벽, 문 쪽 구석) ----
  const tz = 6.45;
  rb(g, [0.0, 0.42, tz - 0.22], [0.2, 0.8, tz + 0.22], cer, 0.03, 2);                     // 물탱크
  rb(g, [0.02, 0.8, tz - 0.23], [0.22, 0.83, tz + 0.23], cer, 0.012);
  rb(g, [0.12, 0.83, tz + 0.12], [0.17, 0.85, tz + 0.18], chrome, 0.008);                   // 레버
  lathe(g, [[0.1, 0], [0.13, 0.15], [0.17, 0.32], [0.19, 0.4], [0, 0.4]], 14, cer, [0.42, BY, tz], [0, 0, 0], { scale: [1.35, 1, 1] });
  puff(g, [0.25, 0.02, 0.19], [0.5, 0.8, 0.5], MP({ color: 0xf8f8f6, shininess: 50 }), [0.44, BY + 0.42, tz]);
  rb(g, [0.17, BY + 0.4, tz - 0.18], [0.25, BY + 0.72, tz + 0.18], cer, 0.02).rotation.z = 0.15;       // 올린 뚜껑
  // 휴지걸이와 두루마리
  rb(g, [0.0, 0.66, 6.85], [0.04, 0.72, 6.97], chrome, 0.01);
  cyl(g, 0.055, 0.055, 0.1, 12, M({ color: 0xf8f8f4 }), [0.08, 0.64, 6.91], [PI / 2, 0, 0]);

  // ---- 수납장: 세면대와 변기 사이, 위 칸은 비어 있다 ----
  if (rack) {
    const pl = MP({ color: 0xe2e0d6, shininess: 30 }), a = 5.83, b = 6.18, dx = 0.27;
    rb(g, [0.004, 0.70, a], [dx, 0.72, b], pl, 0.006, 1);
    rb(g, [0.004, 0.70, a], [0.014, 0.78, b], pl, 0.004, 1);
    for (const z of [a, b - 0.016]) bx(g, [0.004, BY, z], [dx - 0.01, 0.70, z + 0.016], pl);
    for (const y of [0.02, 0.36]) bx(g, [0.004, y, a + 0.016], [dx - 0.012, y + 0.014, b - 0.016], pl);
    for (const [i, c] of [0xd8c8b0, 0x9ab0b8, 0xc8c0b4].entries()) rb(g, [0.04, 0.374 + i * 0.062, a + 0.04], [0.23, 0.432 + i * 0.062, b - 0.04], M({ map: TEX.fabric([(c >> 16) & 255, (c >> 8) & 255, c & 255], [1, 1], 215 + i, 10) }), 0.02, 2);
    for (const [z, c, h] of [[a + 0.09, 0x4a90a8, 0.20], [a + 0.20, 0xe8e0d0, 0.24]]) lathe(g, [[0, 0], [0.036, 0], [0.038, h * 0.8], [0.02, h * 0.9], [0.013, h], [0, h]], 12, MP({ color: c, shininess: 60 }), [0.12, 0.034, z]);
  }
  // ---- 샤워 (z=4.45 벽, 방 쪽) ----
  rb(g, [0.6, 0.95, z0], [0.8, 1.05, z0 + 0.06], chrome, 0.02);                              // 수전
  cyl(g, 0.012, 0.012, 1.0, 8, chrome, [0.35, 1.5, z0 + 0.05]);                              // 슬라이드 바
  const head = new THREE.Group(); head.position.set(0.35, 1.85, z0 + 0.09); head.rotation.x = 0.6; g.add(head);
  lathe(head, [[0, 0], [0.05, 0.0], [0.055, 0.02], [0, 0.03]], 12, chrome, [0, 0, 0], [PI / 2, 0, 0]);
  cyl(head, 0.013, 0.016, 0.18, 8, chrome, [0, -0.1, -0.02], [-0.3, 0, 0]);
  tube(g, [[0.7, 0.95, z0 + 0.06], [0.68, 0.5, z0 + 0.15], [0.5, 0.35, z0 + 0.2], [0.38, 0.9, z0 + 0.14], [0.36, 1.68, z0 + 0.12]], 0.008, chrome, 24, 6);
  // 코너 선반: 샴푸 통들
  bx(g, [0.95, 1.2, z0], [x1, 1.215, z0 + 0.25], MP({ color: 0xd8d8d8 }));
  for (const [x, z, c, h] of [[1.03, z0 + 0.08, 0xd04878, 0.22], [1.13, z0 + 0.1, 0x3a8ad0, 0.2], [1.22, z0 + 0.12, 0xf0f0e8, 0.16]]) {
    lathe(g, [[0, 0], [0.035, 0], [0.037, h * 0.8], [0.02, h * 0.9], [0.012, h], [0, h]], 10, MP({ color: c, shininess: 70 }), [x, 1.215, z]);
  }
  // 수건걸이와 수건 (문 쪽 벽)
  cyl(g, 0.01, 0.01, 0.5, 8, chrome, [0.65, 1.45, z1 - 0.06], [0, 0, PI / 2]);
  puff(g, [0.23, 0.32, 0.025], [0.3, 0.3, 0.8], M({ map: TEX.fabric([170, 190, 200], [1, 1], 213, 10) }), [0.65, 1.15, z1 - 0.06]);
  // 세탁 바구니
  lathe(g, [[0.16, 0], [0.19, 0.45], [0.18, 0.45], [0.15, 0.01], [0, 0.01]], 12, Object.assign(MP({ color: 0xb8c8d8 }), { side: THREE.DoubleSide }), [1.05, BY, 6.65]);
  g.traverse(o => { if (o.isMesh) o.receiveShadow = true; });
  return g;
}

// PS1풍 렌더 도구: 저해상도 텍스처, 정점 스냅 재질, 기본 도형
import * as THREE from 'three';

// ?hd=1 이면 비교용 고해상도(정점 스냅·픽셀 텍스처 없음)
export const HD = typeof location !== 'undefined' && new URLSearchParams(location.search).get('hd') === '1';
export const RES = HD ? { w: 1280, h: 960 } : { w: 320, h: 240 };

// ---------- 텍스처 (캔버스에 직접 그린다, 64px 이하) ----------
function rng(seed) {
  let s = seed >>> 0;
  return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296);
}

export function canvasTex(size, draw, { repeat = [1, 1], seed = 1 } = {}) {
  const c = document.createElement('canvas');
  c.width = c.height = size;
  const g = c.getContext('2d');
  draw(g, size, rng(seed));
  const t = new THREE.CanvasTexture(c);
  t.magFilter = HD ? THREE.LinearFilter : THREE.NearestFilter;
  t.minFilter = HD ? THREE.LinearMipmapLinearFilter : THREE.NearestFilter;
  t.generateMipmaps = HD;
  t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.repeat.set(repeat[0], repeat[1]);
  return t;
}

function noise(g, n, r, base, amp) {
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const k = (r() - 0.5) * amp;
    g.fillStyle = `rgb(${base[0] + k | 0},${base[1] + k | 0},${base[2] + k | 0})`;
    g.fillRect(x, y, 1, 1);
  }
}

export const TEX = {
  // 노란빛 장판: 얼룩과 희미한 이음선
  jangpan: (rep) => canvasTex(64, (g, n, r) => {
    noise(g, n, r, [204, 170, 104], 14);
    g.globalAlpha = 0.18; g.fillStyle = '#7a5a2a';
    for (let i = 0; i < 9; i++) { g.beginPath(); g.ellipse(r() * n, r() * n, 6 + r() * 10, 3 + r() * 5, r() * 3, 0, 7); g.fill(); }
    g.globalAlpha = 0.35; g.fillRect(0, 0, n, 1);
  }, { repeat: rep, seed: 3 }),
  // 미색 실크 벽지: 세로 결
  wall: (rep) => canvasTex(32, (g, n, r) => {
    noise(g, n, r, [222, 216, 200], 7);
    g.globalAlpha = 0.05; g.fillStyle = '#000';
    for (let x = 0; x < n; x += 8) g.fillRect(x, 0, 1, n);
  }, { repeat: rep, seed: 7 }),
  // 현관 타일 30cm
  tile: (rep) => canvasTex(32, (g, n, r) => {
    noise(g, n, r, [150, 150, 146], 12);
    g.fillStyle = '#6e6e6a'; g.fillRect(0, 0, n, 1); g.fillRect(0, 0, 1, n);
  }, { repeat: rep, seed: 11 }),
  // 회색 철문: 가운데 판넬 선
  door: () => canvasTex(64, (g, n, r) => {
    noise(g, n, r, [104, 100, 96], 6);
    g.strokeStyle = '#4c4844'; g.lineWidth = 1;
    g.strokeRect(8.5, 6.5, 47, 22); g.strokeRect(8.5, 34.5, 47, 24);
    g.strokeStyle = '#8a8680'; g.strokeRect(9.5, 7.5, 47, 22); g.strokeRect(9.5, 35.5, 47, 24);
  }, { seed: 13 }),
  // 신발장 나무
  wood: (rep) => canvasTex(64, (g, n, r) => {
    noise(g, n, r, [150, 110, 72], 10);
    g.globalAlpha = 0.25; g.strokeStyle = '#5a3a1e';
    for (let i = 0; i < 12; i++) { const x = r() * n; g.beginPath(); g.moveTo(x, 0); g.bezierCurveTo(x + 4, n * .3, x - 4, n * .6, x + 2, n); g.stroke(); }
  }, { repeat: rep, seed: 17 }),
  plain: (rgb, amp = 6, seed = 19) => canvasTex(16, (g, n, r) => noise(g, n, r, rgb, amp), { seed }),
};

// ---------- 재질: 정점을 저해상도 격자에 붙인다 ----------
export function ps1(mat) {
  if (HD) return mat;
  mat.onBeforeCompile = (sh) => {
    sh.vertexShader = sh.vertexShader.replace(
      '#include <project_vertex>',
      `#include <project_vertex>
       vec2 grid = vec2(${RES.w / 2}.0, ${RES.h / 2}.0);
       vec3 ndc = gl_Position.xyz / gl_Position.w;
       ndc.xy = floor(ndc.xy * grid + 0.5) / grid;
       gl_Position.xyz = ndc * gl_Position.w;`
    );
  };
  return mat;
}

export const M = (opt) => ps1(new THREE.MeshLambertMaterial(opt));
export const Mglow = (color, intensity = 1) =>
  ps1(new THREE.MeshLambertMaterial({ color: 0x000000, emissive: color, emissiveIntensity: intensity }));

// ---------- 도형 ----------
// 상자: x0..x1, y0..y1, z0..z1 (미터)
export function box(scene, [x0, y0, z0], [x1, y1, z1], mat, { cast = true, recv = true } = {}) {
  const g = new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0);
  const m = new THREE.Mesh(g, mat);
  m.position.set((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
  m.castShadow = cast; m.receiveShadow = recv;
  scene.add(m);
  return m;
}

// 바닥/벽용 평면. 텍스처 반복을 크기에 맞춘다
export function plane(scene, w, h, mat, pos, rot) {
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), mat);
  m.position.set(...pos); m.rotation.set(...rot);
  m.receiveShadow = true;
  scene.add(m);
  return m;
}

export function cyl(scene, r, h, pos, mat, seg = 8, rot = [0, 0, 0]) {
  const m = new THREE.Mesh(new THREE.CylinderGeometry(r, r, h, seg), mat);
  m.position.set(...pos); m.rotation.set(...rot);
  m.castShadow = true; m.receiveShadow = true;
  scene.add(m);
  return m;
}

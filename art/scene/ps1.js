// PS1풍 렌더 도구: 저해상도 텍스처, 정점 스냅 재질
import * as THREE from 'three';

// ?hd=1 이면 비교용 고해상도(정점 스냅 없음, 텍스처 부드럽게)
export const HD = typeof location !== 'undefined' && new URLSearchParams(location.search).get('hd') === '1';
export const RES = HD ? { w: 1280, h: 960 } : { w: 320, h: 240 };

// ---------- 텍스처 (캔버스에 직접 그린다, 64px 이하) ----------
function rng(seed) {
  let s = seed >>> 0;
  return () => ((s = (s * 1664525 + 1013904223) >>> 0) / 4294967296);
}

export function canvasTex(size, draw, { repeat = [1, 1], seed = 1, h = size, linear = false } = {}) {
  const c = document.createElement('canvas');
  c.width = size; c.height = h;
  const g = c.getContext('2d');
  draw(g, size, rng(seed), h);
  const t = new THREE.CanvasTexture(c);
  // 가까이서는 픽셀이 보이고, 멀리서는 무아레가 생기지 않게 밉맵을 쓴다
  t.magFilter = HD ? THREE.LinearFilter : THREE.NearestFilter;
  t.minFilter = THREE.LinearMipmapLinearFilter;
  t.generateMipmaps = true;
  t.colorSpace = linear ? THREE.NoColorSpace : THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.repeat.set(repeat[0], repeat[1]);
  return t;
}

function noise(g, w, r, base, amp, h = w, cell = 1) {
  for (let y = 0; y < h; y += cell) for (let x = 0; x < w; x += cell) {
    const k = (r() - 0.5) * amp;
    g.fillStyle = `rgb(${base[0] + k | 0},${base[1] + k | 0},${base[2] + k | 0})`;
    g.fillRect(x, y, cell, cell);
  }
}
// 큰 얼룩 (바램, 손때)
function blotch(g, n, r, color, count, alpha, size = [6, 16]) {
  g.save(); g.globalAlpha = alpha; g.fillStyle = color;
  for (let i = 0; i < count; i++) {
    g.beginPath();
    g.ellipse(r() * n, r() * n, size[0] + r() * (size[1] - size[0]), size[0] * 0.6 + r() * size[0], r() * 3, 0, 7);
    g.fill();
  }
  g.restore();
}
// 가짜 글자 줄 (실제 글자가 아닌 덩어리)
function scribble(g, x, y, w, rows, lh, color, r) {
  g.fillStyle = color;
  for (let i = 0; i < rows; i++) {
    let cx = x;
    while (cx < x + w * (0.6 + r() * 0.4)) { const ww = 2 + (r() * 5 | 0); g.fillRect(cx, y + i * lh, ww, Math.max(1, lh - 2)); cx += ww + 1; }
  }
}

export const TEX = {
  // 노란빛 모노륨 장판: 낡은 얼룩, 바램
  jangpan: (rep) => canvasTex(64, (g, n, r) => {
    noise(g, n, r, [206, 172, 106], 10);
    blotch(g, n, r, '#7a5622', 7, 0.12);
    blotch(g, n, r, '#f0d8a0', 5, 0.12);
    g.globalAlpha = 0.07; g.strokeStyle = '#6a4a1a';
    for (let i = 0; i < 7; i++) { const y = r() * n; g.beginPath(); g.moveTo(0, y); g.bezierCurveTo(n * .3, y + 3, n * .6, y - 3, n, y + 1); g.stroke(); }
  }, { repeat: rep, seed: 3 }),
  // 미색 실크 벽지 (가는 줄 없이 낮은 주파수만: 무아레 방지)
  wall: (rep) => canvasTex(64, (g, n, r) => {
    noise(g, n, r, [225, 219, 204], 5, n, 2);
    blotch(g, n, r, '#b8a888', 4, 0.06, [10, 22]);
    blotch(g, n, r, '#ffffff', 4, 0.06, [10, 22]);
  }, { repeat: rep, seed: 7 }),
  // 현관 타일 30cm, 2x2장: 한 장씩 색이 조금 다르고 줄눈에 때가 끼어 있다
  tile: (rep) => canvasTex(64, (g, n, r) => {
    const h = n / 2;
    for (let ty = 0; ty < 2; ty++) for (let tx = 0; tx < 2; tx++) {
      const b = 146 + (r() - 0.5) * 10;
      for (let y = 0; y < h; y++) for (let x = 0; x < h; x++) {
        const k = (r() - 0.5) * 10 + (r() < 0.04 ? -18 : 0);
        g.fillStyle = `rgb(${b + k | 0},${b + k | 0},${b - 3 + k | 0})`; g.fillRect(tx * h + x, ty * h + y, 1, 1);
      }
    }
    g.fillStyle = '#5e5a54';
    g.fillRect(0, 0, n, 1); g.fillRect(0, h, n, 1); g.fillRect(0, 0, 1, n); g.fillRect(h, 0, 1, n);
  }, { repeat: rep, seed: 11 }),
  // 분체도장 철판 (문, 문틀): 고운 점무늬
  steel: (rep, base = [112, 108, 104]) => canvasTex(32, (g, n, r) => noise(g, n, r, base, 7), { repeat: rep, seed: 13 }),
  // 대리석 (디딤판, 문턱)
  marble: (rep) => canvasTex(64, (g, n, r) => {
    noise(g, n, r, [196, 194, 188], 8);
    g.strokeStyle = '#8a8680'; g.lineWidth = 1;
    for (let i = 0; i < 5; i++) {
      g.globalAlpha = 0.15 + r() * 0.2;
      let x = r() * n, y = 0; g.beginPath(); g.moveTo(x, y);
      while (y < n) { x += (r() - 0.5) * 10; y += 4 + r() * 6; g.lineTo(x, y); }
      g.stroke();
    }
  }, { repeat: rep, seed: 23 }),
  // 체리색 시트지 나무 (신발장)
  wood: (rep, base = [150, 96, 58]) => canvasTex(64, (g, n, r) => {
    noise(g, n, r, base, 8);
    g.strokeStyle = '#4a2a14';
    for (let i = 0; i < 16; i++) {
      g.globalAlpha = 0.08 + r() * 0.14;
      const x = r() * n; g.beginPath(); g.moveTo(x, 0);
      g.bezierCurveTo(x + 3, n * .3, x - 3, n * .7, x + 2, n); g.stroke();
    }
    g.globalAlpha = 0.12; g.fillStyle = '#2a1408';
    for (let i = 0; i < 2; i++) { g.beginPath(); g.ellipse(r() * n, r() * n, 2, 5, 0, 0, 7); g.fill(); }
  }, { repeat: rep, seed: 17 }),
  // 스테인리스 (헤어라인)
  stainless: (rep) => canvasTex(32, (g, n, r) => {
    for (let y = 0; y < n; y++) { const k = 176 + (r() - 0.5) * 18; g.fillStyle = `rgb(${k | 0},${k | 0},${k + 2 | 0})`; g.fillRect(0, y, n, 1); }
  }, { repeat: rep, seed: 29 }),
  // 주방 벽 타일 (10cm 흰 타일)
  backsplash: (rep) => canvasTex(32, (g, n, r) => {
    noise(g, n, r, [228, 228, 222], 5);
    g.fillStyle = '#b4b2aa'; g.fillRect(0, 0, n, 1); g.fillRect(0, 0, 1, n);
  }, { repeat: rep, seed: 31 }),
  plain: (rgb, amp = 6, seed = 19) => canvasTex(16, (g, n, r) => noise(g, n, r, rgb, amp), { seed }),
  // 인터폰 스피커 구멍
  grille: () => canvasTex(16, (g, n) => {
    g.fillStyle = '#e2ded4'; g.fillRect(0, 0, n, n);
    g.fillStyle = '#5a5850';
    for (let y = 1; y < n; y += 3) for (let x = 1; x < n; x += 3) g.fillRect(x, y, 1, 1);
  }, { seed: 37 }),
  // 배달 전단 자석: 가상의 가게, 글자는 덩어리로만
  flyer: (seed, bg, fg, accent) => canvasTex(32, (g, n, r) => {
    g.fillStyle = bg; g.fillRect(0, 0, n, n);
    g.fillStyle = accent; g.fillRect(0, 0, n, 9);
    scribble(g, 3, 2, n - 6, 2, 3, fg, r);
    g.fillStyle = accent; g.beginPath(); g.arc(n * 0.7, n * 0.55, 7, 0, 7); g.fill();
    scribble(g, 3, 13, n * 0.4, 4, 3, '#333', r);
    g.fillStyle = '#222'; g.fillRect(3, n - 6, n - 6, 3);
  }, { seed }),
  // 냉장고의 사진: 두 사람의 흐린 실루엣 (얼굴은 보이지 않는다)
  photo: () => canvasTex(32, (g, n) => {
    const gr = g.createLinearGradient(0, 0, 0, n);
    gr.addColorStop(0, '#9fb6c8'); gr.addColorStop(0.55, '#c8d2d0'); gr.addColorStop(0.56, '#7a8a6a'); gr.addColorStop(1, '#5e6a50');
    g.fillStyle = gr; g.fillRect(0, 0, n, n);
    for (const [x, c] of [[11, '#3a3640'], [20, '#d8c8b0']]) {
      g.fillStyle = c; g.beginPath(); g.ellipse(x, 22, 4.5, 8, 0, 0, 7); g.fill();
      g.fillStyle = '#c8a088'; g.beginPath(); g.arc(x, 11, 3, 0, 7); g.fill();
      g.fillStyle = '#2a2020'; g.beginPath(); g.arc(x, 10, 3.2, Math.PI, 0); g.fill();
    }
    g.strokeStyle = '#f4f0e8'; g.lineWidth = 2; g.strokeRect(1, 1, n - 2, n - 2);
  }, { seed: 41 }),
  // 메모지 (손글씨 덩어리)
  memo: () => canvasTex(32, (g, n, r) => {
    g.fillStyle = '#f4e98a'; g.fillRect(0, 0, n, n);
    g.fillStyle = '#d8c860'; g.fillRect(0, 0, n, 4);
    scribble(g, 3, 7, n - 8, 6, 4, '#3a3a6a', r);
  }, { seed: 43 }),
  // 분전함 경고 스티커
  label: () => canvasTex(32, (g, n, r) => {
    g.fillStyle = '#f2f0e8'; g.fillRect(0, 0, n, n);
    g.fillStyle = '#d0a020'; g.beginPath(); g.moveTo(6, 14); g.lineTo(12, 3); g.lineTo(18, 14); g.fill();
    scribble(g, 3, 18, n - 6, 3, 4, '#333', r);
  }, { seed: 47 }),
  // 거울: 흐린 반사를 흉내 낸 세로 그라데이션
  mirror: () => canvasTex(16, (g, n, r, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h);
    gr.addColorStop(0, '#a8aeb4'); gr.addColorStop(0.45, '#c8ccd0'); gr.addColorStop(0.5, '#8a8a84'); gr.addColorStop(1, '#6a6458');
    g.fillStyle = gr; g.fillRect(0, 0, n, h);
    g.globalAlpha = 0.25; g.fillStyle = '#fff'; g.fillRect(3, 0, 2, h); g.fillRect(9, 0, 1, h);
  }, { h: 64, seed: 53 }),
  // 투명도용: 둥근 그림자, 띠 그림자 (흰색 = 진함)
  blob: () => canvasTex(32, (g, n) => {
    const gr = g.createRadialGradient(n / 2, n / 2, 0, n / 2, n / 2, n / 2);
    gr.addColorStop(0, '#fff'); gr.addColorStop(0.5, '#999'); gr.addColorStop(1, '#000');
    g.fillStyle = gr; g.fillRect(0, 0, n, n);
  }, { linear: true }),
  strip: () => canvasTex(4, (g, n, r, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h);
    gr.addColorStop(0, '#fff'); gr.addColorStop(0.3, '#888'); gr.addColorStop(1, '#000');
    g.fillStyle = gr; g.fillRect(0, 0, n, h);
  }, { h: 32, linear: true }),
};

// ---------- 재질: 정점을 화면 픽셀 격자에 붙인다 ----------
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
// 광택이 있는 것 (철, 플라스틱, 유리)
export const MP = (opt) => ps1(new THREE.MeshPhongMaterial({ shininess: 30, specular: 0x222222, ...opt }));
export const Mglow = (color, intensity = 1) =>
  ps1(new THREE.MeshLambertMaterial({ color: 0x000000, emissive: color, emissiveIntensity: intensity }));
// 그림자 데칼: 검정에 알파맵
export const Mshade = (tex, opacity) => {
  const m = ps1(new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true, opacity, alphaMap: tex, depthWrite: false }));
  m.polygonOffset = true; m.polygonOffsetFactor = -2; m.polygonOffsetUnits = -2;
  return m;
};

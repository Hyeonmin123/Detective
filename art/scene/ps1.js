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

const PI = Math.PI;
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
    blotch(g, n, r, '#7a5622', 5, 0.05, [10, 24]);
    blotch(g, n, r, '#f0d8a0', 4, 0.06, [10, 24]);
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
    // 아파트 베란다: 위는 창(밝음), 아래는 타일 바닥
    g.fillStyle = '#b8c8d0'; g.fillRect(0, 0, n, 15);
    g.fillStyle = '#d8d0c0'; g.fillRect(0, 15, n, n - 15);
    g.fillStyle = '#8a8478'; g.fillRect(0, 14, n, 1); g.fillRect(15, 0, 1, 14);
    for (const [x, c, hh] of [[8, '#c04050', 9], [17, '#3a5a9a', 7]]) {   // 언니(키 큼), 동생
      g.fillStyle = c; g.beginPath(); g.ellipse(x, 22 - (9 - hh), 3.5, hh, 0, 0, 7); g.fill();
      g.fillStyle = '#d0a890'; g.beginPath(); g.arc(x, 11 + (9 - hh), 2.6, 0, 7); g.fill();
      g.fillStyle = '#2a2020'; g.beginPath(); g.arc(x, 10.4 + (9 - hh), 2.8, Math.PI, 0); g.fill();
    }
    g.fillStyle = '#b07a40'; g.beginPath(); g.ellipse(25, 25, 4, 2.6, 0, 0, 7); g.fill();     // 순돌이
    g.beginPath(); g.arc(28, 22.5, 2, 0, 7); g.fill();
    g.fillStyle = '#6a4420'; g.fillRect(28, 20, 1, 2);
    g.fillStyle = '#e04040'; g.fillRect(19, 27, 4, 2);                                            // 밥그릇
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
  // ---- 방 ----
  // A4 종이: 글자 줄 덩어리 (kind: text / table)
  paper: (seed, kind = 'text') => canvasTex(32, (g, n, r, h) => {
    g.fillStyle = '#f2f0ea'; g.fillRect(0, 0, n, h);
    if (kind === 'table') {
      g.fillStyle = '#9a9a9a';
      for (let y = 6; y < h - 3; y += 3) g.fillRect(3, y, n - 6, 1);
      for (const x of [3, 12, 20, n - 4]) g.fillRect(x, 6, 1, h - 10);
      g.fillStyle = '#555'; g.fillRect(3, 2, 14, 2);
    } else {
      g.fillStyle = '#444'; g.fillRect(4, 3, 16, 2);
      scribble(g, 3, 8, n - 6, 11, 3, '#666', r);
    }
    if (r() < 0.5) { g.fillStyle = 'rgba(250,230,60,0.6)'; g.fillRect(3, 14 + (r() * 16 | 0), n - 8, 2); }
  }, { h: 44, seed }),
  // 벽 달력: 위는 사진, 아래는 날짜 칸
  calendar: () => canvasTex(32, (g, n, r, h) => {
    g.fillStyle = '#f6f4ee'; g.fillRect(0, 0, n, h);
    g.fillStyle = '#7a9ab0'; g.fillRect(2, 2, n - 4, 18);
    g.fillStyle = '#5a7a50'; g.fillRect(2, 13, n - 4, 7);
    g.fillStyle = '#c03030'; g.fillRect(3, 22, 6, 2);
    g.fillStyle = '#b8b8b0';
    for (let i = 0; i <= 5; i++) g.fillRect(2, 25 + i * 4, n - 4, 1);
    for (let j = 0; j <= 7; j++) g.fillRect(2 + j * 4, 25, 1, 20);
    g.fillStyle = '#d03030'; g.fillRect(23, 34, 3, 2);   // 금요일 칸의 표시
    g.fillStyle = '#4050a0'; g.fillRect(19, 38, 3, 1);
  }, { h: 48, seed: 59 }),
  // 노트북 키보드
  keyboard: () => canvasTex(32, (g, n, r, h) => {
    g.fillStyle = '#2a2a2e'; g.fillRect(0, 0, n, h);
    g.fillStyle = '#4a4a50';
    for (let y = 1; y < 11; y += 2) for (let x = 1; x < n - 1; x += 2) g.fillRect(x, y, 1, 1);
    g.fillStyle = '#3a3a40'; g.fillRect(11, 12, 10, 3);
  }, { h: 16, seed: 61 }),
  // 매트리스 누빔
  quilt: (rep) => canvasTex(32, (g, n, r) => {
    noise(g, n, r, [236, 234, 228], 4);
    g.strokeStyle = 'rgba(150,146,140,0.35)'; g.lineWidth = 1;
    g.beginPath(); g.moveTo(0, n / 2); g.lineTo(n / 2, 0); g.lineTo(n, n / 2); g.lineTo(n / 2, n); g.closePath(); g.stroke();
  }, { repeat: rep, seed: 67 }),
  // 천 (이불, 쿠션, 가방)
  fabric: (rgb, rep, seed = 71, amp = 8) => canvasTex(32, (g, n, r) => {
    noise(g, n, r, rgb, amp);
    blotch(g, n, r, '#000', 3, 0.04, [8, 14]);
  }, { repeat: rep, seed }),
  // 러그 (털)
  rug: (rep) => canvasTex(32, (g, n, r) => {
    noise(g, n, r, [176, 170, 160], 26);
  }, { repeat: rep, seed: 73 }),
  // 창밖 자리표시 (밤): 레이어는 따로 렌더해서 바꿔 끼운다
  night: () => canvasTex(64, (g, n, r, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h);
    gr.addColorStop(0, '#060a18'); gr.addColorStop(0.6, '#101a30'); gr.addColorStop(1, '#2a2430');
    g.fillStyle = gr; g.fillRect(0, 0, n, h);
    g.fillStyle = '#05070c';
    for (let x = 0; x < n;) { const w = 8 + r() * 14, hh = 14 + r() * 20; g.fillRect(x, h - hh, w, hh); x += w + 1; }
    for (let i = 0; i < 14; i++) { g.fillStyle = r() < 0.5 ? '#c8a050' : '#8ab0d0'; g.fillRect(r() * n | 0, h - 4 - (r() * 26 | 0), 1, 1); }
    g.fillStyle = '#e8f0f8'; g.fillRect(40, h - 10, 12, 3);       // 편의점 간판 (가상)
    g.fillStyle = '#ffb050'; g.fillRect(18, h - 18, 1, 1);
  }, { h: 48, seed: 79 }),
  // 컵라면 (가상의 상표, 글자 없음)
  cup: () => canvasTex(32, (g, n, r) => {
    g.fillStyle = '#f4f0e6'; g.fillRect(0, 0, n, n);
    g.fillStyle = '#d02a1a'; g.fillRect(0, 6, n, 10);
    g.fillStyle = '#f8d040'; g.fillRect(4, 9, 10, 4);
    g.fillStyle = '#e8a030'; g.beginPath(); g.arc(22, 24, 5, 0, 7); g.fill();
  }, { seed: 83 }),
  // ---- 클로즈업용 (읽혀야 하는 것) ----
  // 인터폰 화면: 어안 렌즈로 본 복도. 사람은 번진 윤곽만
  intercom: (kind = 'empty') => canvasTex(64, (g, n, r, h) => {
    const gr = g.createRadialGradient(n / 2, h / 2, 4, n / 2, h / 2, n * 0.7);
    gr.addColorStop(0, '#7a8a7c'); gr.addColorStop(0.7, '#3a4a40'); gr.addColorStop(1, '#0a100c');
    g.fillStyle = gr; g.fillRect(0, 0, n, h);
    // 복도 바닥선과 맞은편 벽, 계단 난간
    g.strokeStyle = 'rgba(30,40,34,0.8)'; g.lineWidth = 1;
    g.beginPath(); g.moveTo(0, h * 0.78); g.quadraticCurveTo(n / 2, h * 0.7, n, h * 0.78); g.stroke();
    g.beginPath(); g.moveTo(n * 0.15, 0); g.quadraticCurveTo(n * 0.1, h / 2, n * 0.15, h); g.stroke();
    g.fillStyle = 'rgba(200,210,190,0.35)'; g.beginPath(); g.ellipse(n / 2, 3, 8, 3, 0, 0, 7); g.fill();
    g.filter = 'blur(1.6px)';
    if (kind === 'tall') {                 // 키 큰 남자 (03:05)
      g.fillStyle = '#141a16';
      g.beginPath(); g.ellipse(n * 0.52, h * 0.2, 5, 6, 0, 0, 7); g.fill();
      g.beginPath(); g.moveTo(n * 0.36, h * 1.0); g.quadraticCurveTo(n * 0.36, h * 0.36, n * 0.52, h * 0.32); g.quadraticCurveTo(n * 0.68, h * 0.36, n * 0.68, h); g.fill();
    } else if (kind === 'suit') {          // 노트북 가방을 멘 정장 남자 (05:30)
      g.fillStyle = '#1a201c';
      g.beginPath(); g.ellipse(n * 0.47, h * 0.3, 4.5, 5.5, 0, 0, 7); g.fill();
      g.beginPath(); g.moveTo(n * 0.3, h); g.quadraticCurveTo(n * 0.3, h * 0.46, n * 0.47, h * 0.43); g.quadraticCurveTo(n * 0.64, h * 0.46, n * 0.64, h); g.fill();
      g.fillStyle = '#c8d0c4'; g.beginPath(); g.moveTo(n * 0.45, h * 0.45); g.lineTo(n * 0.49, h * 0.45); g.lineTo(n * 0.47, h * 0.62); g.fill();   // 셔츠
      g.strokeStyle = '#0a0e0c'; g.lineWidth = 2; g.beginPath(); g.moveTo(n * 0.36, h * 0.47); g.lineTo(n * 0.62, h * 0.85); g.stroke();      // 가방 끈
      g.fillStyle = '#0c100e'; g.fillRect(n * 0.58, h * 0.74, 12, 9);
    } else if (kind === 'det') {           // 점퍼 차림 형사 한 사람, 신분증을 렌즈에 들어 보인다 (2막)
      g.fillStyle = '#161c18';
      g.beginPath(); g.ellipse(n * 0.5, h * 0.27, 5, 5.5, 0, 0, 7); g.fill();
      g.fillStyle = '#20281f';
      g.beginPath(); g.moveTo(n * 0.3, h); g.quadraticCurveTo(n * 0.3, h * 0.42, n * 0.5, h * 0.4); g.quadraticCurveTo(n * 0.7, h * 0.42, n * 0.7, h); g.fill();
      g.fillStyle = '#d8dccc'; g.fillRect(n * 0.56, h * 0.5, 11, 8);                 // 신분증 (글자는 번져 안 보인다)
      g.fillStyle = '#5a6a8a'; g.fillRect(n * 0.56 + 2, h * 0.5 + 2, 3, 4);
    } else if (kind === 'police') {        // 경찰 두 사람
      for (const [x, s] of [[0.4, 1], [0.62, 0.85]]) {
        g.fillStyle = '#1a2230';
        g.beginPath(); g.ellipse(n * x, h * (0.27 + (1 - s) * 0.2), 4.5 * s, 5 * s, 0, 0, 7); g.fill();
        g.fillRect(n * x - 6 * s, h * (0.17 + (1 - s) * 0.2), 12 * s, 3 * s);
        g.beginPath(); g.moveTo(n * (x - 0.13 * s), h); g.quadraticCurveTo(n * (x - 0.13 * s), h * (0.42 + (1 - s) * 0.2), n * x, h * (0.39 + (1 - s) * 0.2)); g.quadraticCurveTo(n * (x + 0.13 * s), h * (0.42 + (1 - s) * 0.2), n * (x + 0.13 * s), h); g.fill();
        g.fillStyle = '#d8e070'; g.fillRect(n * (x - 0.12 * s), h * 0.7, n * 0.24 * s, 2);
      }
    }
    g.filter = 'none';
    // 주사선, 날짜 표시 자리
    g.fillStyle = 'rgba(0,0,0,0.18)'; for (let y = 0; y < h; y += 2) g.fillRect(0, y, n, 1);
    g.fillStyle = 'rgba(220,230,220,0.7)'; g.fillRect(3, 3, 14, 2);
  }, { h: 48, seed: 301 }),
  // 벽 달력 (고해상도): 금요일 24일 칸에 '10시 하늬 ☆'과 작게 '10시 팀장님?'
  calendarHi: () => canvasTex(768, (g, n, r, h) => {
    g.fillStyle = '#f6f4ee'; g.fillRect(0, 0, n, h);
    // 위: 풍경 사진
    const gr = g.createLinearGradient(0, 0, 0, h * 0.42);
    gr.addColorStop(0, '#7aa0c0'); gr.addColorStop(0.6, '#b8d0dc'); gr.addColorStop(0.61, '#6a8a58'); gr.addColorStop(1, '#4a6a40');
    g.fillStyle = gr; g.fillRect(30, 30, n - 60, h * 0.42 - 30);
    g.fillStyle = '#5a7a48'; g.beginPath(); g.moveTo(30, h * 0.3); g.quadraticCurveTo(n * 0.3, h * 0.2, n * 0.55, h * 0.27); g.quadraticCurveTo(n * 0.8, h * 0.33, n - 30, h * 0.26); g.lineTo(n - 30, h * 0.42); g.lineTo(30, h * 0.42); g.fill();
    const gx0 = n * 0.04, gw = n * 0.92, cw = gw / 7, top = h * 0.52, ch = h * 0.46 / 5;
    const days = ['일', '월', '화', '수', '목', '금', '토'];
    g.font = '30px "WenQuanYi Zen Hei"';
    days.forEach((d, i) => { g.fillStyle = i === 0 ? '#c03030' : i === 6 ? '#3050a0' : '#444'; g.fillText(d, gx0 + i * cw + cw / 2 - 15, h * 0.505); });
    g.strokeStyle = '#b8b8b0'; g.lineWidth = 2;
    for (let i = 0; i <= 5; i++) { g.beginPath(); g.moveTo(gx0, top + i * ch); g.lineTo(gx0 + gw, top + i * ch); g.stroke(); }
    for (let j = 0; j <= 7; j++) { g.beginPath(); g.moveTo(gx0 + j * cw, top); g.lineTo(gx0 + j * cw, top + 5 * ch); g.stroke(); }
    g.font = '24px "WenQuanYi Zen Hei"';
    for (let d = 1; d <= 31; d++) {
      const k = d + 2, row = Math.floor(k / 7), col = k % 7;
      if (row > 4) continue;
      g.fillStyle = col === 0 ? '#c03030' : col === 6 ? '#3050a0' : '#555';
      g.fillText(String(d), gx0 + col * cw + 6, top + row * ch + 26);
    }
    // 금요일 24일 칸 (row 3, col 5)
    const cx = gx0 + 5 * cw, cy = top + 3 * ch;
    g.fillStyle = '#1a2a8a'; g.font = '22px "WenQuanYi Zen Hei"';
    g.save(); g.translate(cx + 8, cy + 52); g.rotate(-0.03); g.fillText('10시 하늬', 0, 0); g.restore();
    // 별표 (손으로 그린)
    g.strokeStyle = '#c02020'; g.lineWidth = 3; g.beginPath();
    for (let i = 0; i <= 5; i++) { const a = -PI / 2 + i * 4 * PI / 5; const x = cx + cw - 24 + Math.cos(a) * 12, y = cy + 21 + Math.sin(a) * 12; i ? g.lineTo(x, y) : g.moveTo(x, y); }
    g.stroke();
    g.fillStyle = '#3a3a3a'; g.font = '15px "WenQuanYi Zen Hei"';
    g.save(); g.translate(cx + 10, cy + 84); g.rotate(0.02); g.fillText('10시 팀장님?', 0, 0); g.restore();
  }, { h: 1152, seed: 307 }),
  // 냉장고 사진 (고해상도): 아파트 베란다, 어린 자매, 순돌이와 밥그릇
  photoHi: () => canvasTex(128, (g, n) => {
    g.fillStyle = '#f4f0e8'; g.fillRect(0, 0, n, n);
    const x0 = 8, y0 = 8, w = n - 16, h = n - 26;
    g.fillStyle = '#c8d8e0'; g.fillRect(x0, y0, w, h * 0.5);
    g.fillStyle = '#e8e4dc'; g.fillRect(x0, y0, 3, h * 0.5); g.fillRect(x0 + w / 2, y0, 3, h * 0.5); g.fillRect(x0 + w - 3, y0, 3, h * 0.5);
    g.fillStyle = '#d8ccb8'; g.fillRect(x0, y0 + h * 0.5, w, h * 0.5);
    g.strokeStyle = 'rgba(150,140,120,0.5)'; for (let i = 1; i < 5; i++) { g.beginPath(); g.moveTo(x0, y0 + h * 0.5 + i * h * 0.1); g.lineTo(x0 + w, y0 + h * 0.5 + i * h * 0.1); g.stroke(); }
    g.filter = 'blur(1.2px)';
    // 언니 (키가 크다), 동생
    for (const [x, top, c, w2] of [[40, 30, '#c04050', 13], [64, 46, '#3a5a9a', 11]]) {
      g.fillStyle = '#2a2020'; g.beginPath(); g.arc(x, top, w2 * 0.6, 0, 7); g.fill();
      g.fillStyle = '#d4ac94'; g.beginPath(); g.arc(x, top + 3, w2 * 0.5, 0, 7); g.fill();
      g.fillStyle = c; g.beginPath(); g.moveTo(x - w2, y0 + h - 4); g.quadraticCurveTo(x - w2, top + 10, x, top + 9); g.quadraticCurveTo(x + w2, top + 10, x + w2, y0 + h - 4); g.fill();
    }
    // 순돌이 (누런 강아지)와 빨간 밥그릇
    g.fillStyle = '#b07a40'; g.beginPath(); g.ellipse(92, 94, 13, 8, 0, 0, 7); g.fill();
    g.beginPath(); g.arc(103, 84, 7, 0, 7); g.fill();
    g.fillStyle = '#6a4420'; g.beginPath(); g.ellipse(99, 79, 2.5, 4, -0.4, 0, 7); g.fill(); g.beginPath(); g.ellipse(107, 79, 2.5, 4, 0.4, 0, 7); g.fill();
    g.fillStyle = '#d03030'; g.beginPath(); g.ellipse(76, 104, 8, 3.5, 0, 0, 7); g.fill();
    g.filter = 'none';
  }, { seed: 311 }),
  // 서랍 속 사진: 앞 (강아지 순돌이) / 뒤 (손글씨)
  dogPhoto: (side = 'front') => canvasTex(256, (g, n, r, h) => {
    g.fillStyle = '#f6f2ea'; g.fillRect(0, 0, n, h);
    if (side === 'back') {
      g.fillStyle = 'rgba(200,190,170,0.35)'; g.fillRect(0, 0, n, h);
      g.fillStyle = '#2a2a5a';
      g.save(); g.translate(26, 72); g.rotate(-0.03);
      g.font = '23px "WenQuanYi Zen Hei"'; g.fillText('순돌이 우리 집 온 날', 0, 0);
      g.font = '30px "WenQuanYi Zen Hei"'; g.fillText('2009.4.17', 40, 48);
      g.restore();
      return;
    }
    const x0 = 10, y0 = 10, w = n - 20, hh = h - 20;
    g.fillStyle = '#d8b070'; g.fillRect(x0, y0, w, hh);                 // 장판 바닥
    g.fillStyle = 'rgba(160,110,50,0.25)'; for (let i = 0; i < 6; i++) g.fillRect(x0, y0 + i * hh / 6, w, 2);
    g.filter = 'blur(1px)';
    g.fillStyle = '#c08848'; g.beginPath(); g.ellipse(n / 2 - 10, hh * 0.62, 46, 30, 0, 0, 7); g.fill();     // 몸
    g.beginPath(); g.arc(n / 2 + 34, hh * 0.42, 26, 0, 7); g.fill();                                          // 머리
    g.fillStyle = '#7a5026'; g.beginPath(); g.ellipse(n / 2 + 18, hh * 0.28, 8, 14, -0.5, 0, 7); g.fill(); g.beginPath(); g.ellipse(n / 2 + 52, hh * 0.28, 8, 14, 0.5, 0, 7); g.fill();
    g.fillStyle = '#1a1210'; g.beginPath(); g.arc(n / 2 + 26, hh * 0.4, 3.5, 0, 7); g.fill(); g.beginPath(); g.arc(n / 2 + 44, hh * 0.4, 3.5, 0, 7); g.fill();
    g.beginPath(); g.ellipse(n / 2 + 35, hh * 0.5, 5, 3.5, 0, 0, 7); g.fill();
    g.fillStyle = '#d03030'; g.fillRect(n / 2 + 18, hh * 0.58, 34, 5);                                     // 빨간 목줄
    g.filter = 'none';
  }, { h: 172, seed: 313 }),
  // 불은 컵라면 면
  noodles: () => canvasTex(32, (g, n, r) => {
    g.fillStyle = '#b88a40'; g.fillRect(0, 0, n, n);
    g.strokeStyle = '#e8cc80'; g.lineWidth = 1.5;
    for (let i = 0; i < 14; i++) { const y = r() * n; g.beginPath(); g.moveTo(0, y); for (let x = 0; x <= n; x += 4) g.lineTo(x, y + Math.sin(x * 0.6 + i) * 2); g.stroke(); }
    g.fillStyle = '#e04020'; for (let i = 0; i < 5; i++) g.fillRect(r() * n, r() * n, 2, 2);
    g.fillStyle = '#40a040'; for (let i = 0; i < 4; i++) g.fillRect(r() * n, r() * n, 2, 1);
  }, { seed: 317 }),
  // 충전 중인 휴대폰 잠금 화면 (글자 없음: 시계 자리와 충전 표시만)
  phoneLock: () => canvasTex(32, (g, n, r, h) => {
    const gr = g.createLinearGradient(0, 0, 0, h);
    gr.addColorStop(0, '#2a3a6a'); gr.addColorStop(1, '#0a1020');
    g.fillStyle = gr; g.fillRect(0, 0, n, h);
    g.fillStyle = 'rgba(230,236,255,0.9)'; g.fillRect(8, 12, 16, 5);
    g.fillStyle = '#50d060'; g.fillRect(12, h - 14, 8, 3); g.fillStyle = 'rgba(230,236,255,0.6)'; g.fillRect(11, h - 15, 10, 1);
  }, { h: 64, seed: 319 }),
  // 도어락 번호판 (손을 대면 켜진다): 3×4 숫자가 푸르게 빛난다
  lockKeys: () => canvasTex(48, (g, n, r, h) => {
    g.fillStyle = '#000'; g.fillRect(0, 0, n, h); g.fillStyle = '#7ab0ff'; g.font = 'bold 15px sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
    ['1', '2', '3', '4', '5', '6', '7', '8', '9', '*', '0', '#'].forEach((k, i) => g.fillText(k, 8 + (i % 3) * 16, 12 + (i / 3 | 0) * 24));
  }, { h: 96, seed: 323 }),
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

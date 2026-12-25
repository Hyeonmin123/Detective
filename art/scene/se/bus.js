// 막차: 언덕 동네로 올라가는 작은 버스. 앞이 −z, 문은 오른쪽(+x)에 있다. 버스 바닥이 y=0, 길은 y=ROAD.
// 게임이 움직이는 것: ROAD(24m마다 되풀이), FAR(80m마다), STOP(정류장), 뒷문 두 짝, 손잡이, 안내판 글자 (godot/game/bus.gd)
import { THREE, PI, F, M, MP, grp, rng, pane, wall, words, board, label, lamp, tubeLight, glow, basic, smudge, alphaBoard, speck, cloth, once } from './kit2.js';
import { add, bx, rb, slab, cyl, tube, lathe, sph, puff, crease, blob } from '../kit.js';
import { keep } from '../gltf.js';
import { umbrella } from '../props.js';

const W = 1.12, H = 2.12, ZF = -4.9, ZB = 3.45, ROAD = -0.46, WALK = -0.30;
const SILL = 0.84, HEAD = 1.60;                       // 창 아래, 위
export const DOOR = [-1.30, -0.06], FRONT = [-4.55, -3.55], TOP = 1.98;      // 뒷문, 앞문
const nc = { cast: false }, no = { cast: false, recv: false };
const at = (p, o, pos, ry = 0) => { o.position.set(...pos); o.rotation.y = ry; p.add(o); return o; };

const yellow = () => once('byel', () => MP({ color: 0xd2a028, shininess: 46, specular: 0x5a5040 }));
const steel = () => once('bstl', () => MP({ color: 0x9a9c9e, shininess: 70, specular: 0x7a7a7a }));
const dark = () => once('bdrk', () => MP({ color: 0x24272b, shininess: 34 }));
const shellM = () => once('bshl', () => M({ map: speck([176, 176, 166], 6, 901) }));
const lowM = () => once('blow', () => MP({ map: speck([108, 116, 118], 7, 902), shininess: 18 }));
const glassB = () => once('bgls', () => MP({ color: 0x70868c, transparent: true, opacity: 0.13, shininess: 110, specular: 0x9a9a9a, depthWrite: false, side: THREE.DoubleSide }));

// ---------- 의자: 플라스틱 등받이에 천을 덧댄 1인석 ----------
function seat(p, x, z, { old = false, side = 1 } = {}) {
  const g = grp(p, [x, 0, z]), sh = old ? MP({ color: 0xb8842a, shininess: 34 }) : MP({ color: 0x3c5c66, shininess: 34 });
  const f = once('bfab' + old, () => M({ map: cloth(old ? [150, 112, 52] : [44, 62, 78], 903, 12, old ? [128, 92, 40] : [36, 50, 66]) }));
  rb(g, [-0.215, 0.36, -0.24], [0.215, 0.405, 0.20], sh, 0.02, 2);
  puff(g, [0.195, 0.045, 0.205], [0.35, 0.6, 0.35], f, [0, 0.425, -0.02]);
  const b = grp(g, [0, 0.40, 0.20]); b.rotation.x = 0.17;
  rb(b, [-0.215, 0, -0.012], [0.215, 0.60, 0.030], sh, 0.022, 3); puff(b, [0.185, 0.255, 0.035], [0.3, 0.35, 0.7], f, [0, 0.30, -0.022]);
  tube(b, [[-0.17, 0.56, 0.02], [-0.17, 0.655, 0.03], [0.17, 0.655, 0.03], [0.17, 0.56, 0.02]], 0.013, yellow(), 18, 7);      // 등받이 손잡이
  rb(b, [-0.13, 0.16, 0.030], [0.13, 0.36, 0.036], dark(), 0.006, 1);
  cyl(g, 0.030, 0.034, 0.36, 10, steel(), [side * 0.04, 0.18, -0.02]); rb(g, [side * 0.04 - 0.12, 0, -0.13], [side * 0.04 + 0.12, 0.02, 0.09], steel(), 0.006, 1);
  bx(g, [Math.min(side * 0.215, side * 0.30), 0.30, -0.10], [Math.max(side * 0.215, side * 0.30), 0.335, 0.06], steel(), nc);
  return g;
}
const pole = (p, x, z, y0 = 0, y1 = H, m = yellow()) => { cyl(p, 0.0165, 0.0165, y1 - y0, 10, m, [x, (y0 + y1) / 2, z]); for (const y of [y0 + 0.012, y1 - 0.012]) cyl(p, 0.034, 0.034, 0.024, 12, steel(), [x, y, z], [0, 0, 0], nc); };
const bar = (p, x0, x1, y, z, r, m) => cyl(p, r, r, Math.abs(x1 - x0), 10, m, [(x0 + x1) / 2, y, z], [0, 0, PI / 2]);
const rod = (p, x, y, z0, z1, r, m) => cyl(p, r, r, Math.abs(z1 - z0), 8, m, [x, y, (z0 + z1) / 2], [PI / 2, 0, 0], nc);
export function bell(p, pos, ry) { const g = grp(p, pos, ry); rb(g, [-0.028, -0.046, 0], [0.028, 0.046, 0.024], MP({ color: 0xc8a42c, shininess: 44 }), 0.008, 3); cyl(g, 0.0185, 0.0185, 0.012, 18, once('bbel', () => { const m = MP({ color: 0xb02a20, shininess: 60, emissive: 0xd02a1c, emissiveIntensity: 0.10 }); m.name = 'GLOW_BELL'; return m; }), [0, -0.010, 0.028], [PI / 2, 0, 0], nc); label(g, words(64, 24, '#c8a42c', [['STOP', 32, 13, 18, F.sign, '#5a1a14']], 904), 0.044, 0.016, [0, 0.026, 0.0246]); return g; }

// 매달린 손잡이
function strap(p, x, z, i) {
  const g = keep(grp(p, [x, 1.94, z]), 'STRAP' + i), w = M({ color: 0x4a4c4e }); bx(g, [-0.012, -0.20, -0.004], [0.012, 0.012, 0.004], w, nc); rb(g, [-0.022, -0.225, -0.010], [0.022, -0.185, 0.010], dark(), 0.004, 1, nc);
  add(g, new THREE.TorusGeometry(0.050, 0.0085, 7, 20), MP({ color: 0xd8d2c0, shininess: 50 }), [0, -0.278, 0], [0, PI / 2, 0], nc); return g;
}

// ---------- 문짝: 유리 두 장과 고무 테 ----------
function leaf(w) {
  const g = grp(null), fr = MP({ color: 0x5a6266, shininess: 40 }), rub = M({ color: 0x17181a }), h = TOP - 0.04;
  bx(g, [0, 0.02, -0.018], [0.07, h, 0.018], fr); bx(g, [w - 0.07, 0.02, -0.018], [w, h, 0.018], fr); for (const [a, b] of [[0.02, 0.22], [0.92, 0.99], [h - 0.09, h]]) bx(g, [0.07, a, -0.018], [w - 0.07, b, 0.018], fr);
  for (const [a, b] of [[0.22, 0.92], [0.99, h - 0.09]]) add(g, new THREE.PlaneGeometry(w - 0.14, b - a), glassB(), [w / 2, (a + b) / 2, 0], [0, 0, 0], nc);
  bx(g, [w - 0.012, 0.02, -0.024], [w + 0.012, h, 0.024], rub, nc); return g;
}

// ---------- 앞쪽: 운전석 ----------
function driver(p) {
  const g = grp(p, [-0.66, 0, -4.02]), uni = M({ map: cloth([58, 70, 86], 906, 9) }), skin = M({ color: 0x9a7460 }), cap = M({ map: cloth([28, 32, 42], 907, 6) }), hair = M({ color: 0x1a1614 });
  rb(g, [-0.26, 0.38, -0.22], [0.26, 0.50, 0.24], dark(), 0.04, 3); rb(g, [-0.25, 0.46, 0.22], [0.25, 1.16, 0.34], dark(), 0.05, 3); rb(g, [-0.13, 1.17, 0.23], [0.13, 1.36, 0.32], dark(), 0.03, 3); cyl(g, 0.16, 0.20, 0.38, 14, dark(), [0, 0.19, 0]);
  puff(g, [0.215, 0.29, 0.125], [0.5, 0.45, 0.75], uni, [0, 0.80, 0.06]); for (const s of [-1, 1]) { puff(g, [0.075, 0.075, 0.080], [0.8, 0.8, 0.8], uni, [s * 0.205, 1.01, 0.045]); tube(g, [[s * 0.225, 1.00, 0.03], [s * 0.275, 0.78, -0.10], [s * 0.17, 0.86, -0.36]], 0.050, uni, 12, 9); sph(g, 0.042, skin, [s * 0.165, 0.875, -0.40], [0.9, 0.8, 1.2], 10, 8); }
  rb(g, [-0.10, 1.045, 0.005], [0.10, 1.10, 0.125], M({ color: 0xb8bcc0 }), 0.02, 2); cyl(g, 0.052, 0.060, 0.13, 12, skin, [0, 1.13, 0.045]);
  sph(g, 0.098, skin, [0, 1.265, 0.0], [0.86, 1.16, 1.02], 18, 14); sph(g, 0.100, hair, [0, 1.275, 0.012], [0.90, 1.10, 1.02], 18, 14); for (const s of [-1, 1]) sph(g, 0.026, skin, [s * 0.088, 1.245, 0.0], [0.45, 1.15, 0.8], 8, 7);
  lathe(g, [[0.094, 0], [0.098, 0.035], [0.118, 0.078], [0.112, 0.098], [0, 0.112]], 26, cap, [0, 1.315, 0.0]); cyl(g, 0.0965, 0.0965, 0.022, 26, M({ color: 0x14161c }), [0, 1.328, 0], [0, 0, 0], nc); rb(g, [-0.075, 1.312, -0.165], [0.075, 1.322, -0.075], M({ color: 0x101216 }), 0.005, 1);
  const wh = grp(p, [-0.66, 0.86, -4.44]); wh.rotation.x = -0.95; add(wh, new THREE.TorusGeometry(0.215, 0.014, 8, 30), dark(), [0, 0, 0]); for (const a of [0.5, 2.6, 4.7]) bx(grp(wh, [0, 0, 0]), [-0.012, 0, -0.008], [0.012, 0.21, 0.008], dark(), nc).parent.rotation.z = a; cyl(wh, 0.05, 0.05, 0.03, 12, dark(), [0, 0, 0], [PI / 2, 0, 0]);
}

// ---------- 창밖 ----------
const LEN = 48;
// 길가 집 한 줄을 그림 한 장으로: 셔터 내린 가게, 불 꺼진 창, 드문드문 켜진 창. 가로등 밑은 밝다
function street(seed, lampAt, names) {
  return board(2048, 320, (g, w, h) => {
    const r = rng(seed), S = w / LEN, Y = (m) => h - m * h / 7.5; g.fillStyle = '#04050a'; g.fillRect(0, 0, w, h);
    let x = 0, k = 0; while (x < LEN - 0.5) {
      let bw = 4.2 + r() * 3.6; if (LEN - x - bw < 4) bw = LEN - x; const bh = 3.2 + (r() * 3 | 0) * 1.55 + r() * 0.5, c = [[62, 48, 42], [70, 68, 64], [52, 56, 60], [74, 62, 48], [46, 42, 44]][r() * 5 | 0], X = x * S, BW = bw * S, L = (q, a = 1) => `rgba(${q[0] | 0},${q[1] | 0},${q[2] | 0},${a})`;
      g.fillStyle = L(c); g.fillRect(X, Y(bh), BW, h); for (let i = 0; i < 160; i++) { g.fillStyle = `rgba(0,0,0,${r() * 0.16})`; g.fillRect(X + r() * BW, Y(r() * bh), 3 + r() * 14, 2 + r() * 3); } g.fillStyle = 'rgba(0,0,0,.45)'; g.fillRect(X, Y(bh), BW, 4); g.fillRect(X + BW - 3, Y(bh), 3, h);
      // 1층: 셔터나 대문
      const shop = r() < 0.72, sw = bw * (0.62 + r() * 0.2), sx = x + (bw - sw) / 2; if (shop) { const t = names[k++ % names.length], hue = r() * 360 | 0; g.fillStyle = L([88, 92, 94]); g.fillRect(sx * S, Y(2.45), sw * S, Y(0) - Y(2.45)); g.fillStyle = 'rgba(0,0,0,.34)'; for (let y = 0.1; y < 2.4; y += 0.13) g.fillRect(sx * S, Y(y), sw * S, 2); g.fillStyle = `hsl(${hue} 34% 30%)`; g.fillRect((sx - 0.2) * S, Y(3.12), (sw + 0.4) * S, Y(2.5) - Y(3.12)); g.font = `${0.46 * S | 0}px ${F.sign}`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = 'rgba(214,206,186,.80)'; g.fillText(t, (sx + sw / 2) * S, Y(2.80)); if (r() < 0.5) { g.fillStyle = 'rgba(200,190,160,.5)'; g.fillRect((sx + sw * 0.6) * S, Y(1.6), 0.4 * S, 0.5 * S); } }
      else { g.fillStyle = L([40, 34, 30]); g.fillRect(sx * S, Y(2.1), 1.1 * S, Y(0) - Y(2.1)); g.fillStyle = L([96, 90, 80]); g.fillRect((sx + 1.4) * S, Y(1.7), 1.4 * S, 1.0 * S); g.fillStyle = L([20, 22, 26]); g.fillRect((sx + 1.46) * S, Y(1.64), 1.28 * S, 0.88 * S); }
      for (let f = 1; 3.2 + (f - 1) * 1.55 < bh - 0.7; f++) for (let i = 0; i < (bw / 1.7 | 0); i++) { const wx = x + 0.5 + i * 1.7, wy = 3.45 + (f - 1) * 1.55, q = r(); g.fillStyle = L([104, 100, 92]); g.fillRect((wx - 0.06) * S, Y(wy + 1.06), 1.12 * S, 1.12 * S); g.fillStyle = q < 0.10 ? '#c8a060' : q < 0.15 ? '#8aa0a8' : '#0c0e12'; g.fillRect(wx * S, Y(wy + 1.0), 1.0 * S, 1.0 * S); g.fillStyle = L([84, 80, 74]); g.fillRect((wx + 0.48) * S, Y(wy + 1.0), 2, 1.0 * S); }
      x += bw; }
    // 어둠을 덮고 가로등 밑만 남긴다
    const o = document.createElement('canvas'); o.width = w; o.height = h; const q = o.getContext('2d'); q.fillStyle = 'rgba(5,7,14,.62)'; q.fillRect(0, 0, w, h); q.globalCompositeOperation = 'destination-out'; for (const l of lampAt) for (const s of [-w, 0, w]) { const gr = q.createRadialGradient(l * S + s, Y(3.0), 10, l * S + s, Y(2.0), 7.0 * S); gr.addColorStop(0, 'rgba(0,0,0,.92)'); gr.addColorStop(0.35, 'rgba(0,0,0,.55)'); gr.addColorStop(1, 'rgba(0,0,0,0)'); q.fillStyle = gr; q.fillRect(0, 0, w, h); }
    g.drawImage(o, 0, 0); g.globalCompositeOperation = 'overlay'; for (const l of lampAt) for (const s of [-w, 0, w]) { const gr = g.createRadialGradient(l * S + s, Y(3.0), 10, l * S + s, Y(2.0), 6.5 * S); gr.addColorStop(0, 'rgba(255,170,90,.75)'); gr.addColorStop(1, 'rgba(255,160,70,0)'); g.fillStyle = gr; g.fillRect(0, 0, w, h); }
    g.globalCompositeOperation = 'source-over';
  }, seed);
}
const halo = () => once('bhalo', () => basic({ map: board(64, 64, (g, n) => { g.clearRect(0, 0, n, n); const gr = g.createRadialGradient(32, 32, 1, 32, 32, 31); gr.addColorStop(0, 'rgba(255,190,110,.85)'); gr.addColorStop(0.25, 'rgba(255,170,90,.30)'); gr.addColorStop(1, 'rgba(255,160,80,0)'); g.fillStyle = gr; g.fillRect(0, 0, n, n); }, 908), transparent: true, depthWrite: false, side: THREE.DoubleSide }));
const pool = () => once('bpool', () => basic({ map: board(64, 64, (g, n) => { g.clearRect(0, 0, n, n); const gr = g.createRadialGradient(32, 32, 1, 32, 32, 31); gr.addColorStop(0, 'rgba(255,170,90,.42)'); gr.addColorStop(0.5, 'rgba(255,160,80,.16)'); gr.addColorStop(1, 'rgba(255,150,70,0)'); g.fillStyle = gr; g.fillRect(0, 0, n, n); }, 909), transparent: true, depthWrite: false }));
const B = (c) => once('bb' + c, () => basic({ color: c }));

function car(p, x, z, c) { const g = grp(p, [x, ROAD, z]); rb(g, [-0.85, 0.28, -2.05], [0.85, 0.82, 2.05], B(c), 0.12, 2, no); rb(g, [-0.72, 0.80, -1.1], [0.72, 1.36, 1.35], B(0x0a0c10), 0.18, 2, no); for (const s of [-1, 1]) for (const q of [-1.3, 1.3]) cyl(g, 0.32, 0.32, 0.2, 14, B(0x050506), [s * 0.78, 0.32, q], [0, 0, PI / 2], no); bx(g, [-0.78, 0.55, 2.04], [-0.50, 0.68, 2.07], B(0x3a0c0a), no); bx(g, [0.50, 0.55, 2.04], [0.78, 0.68, 2.07], B(0x3a0c0a), no); }

function outside(root) {
  const road = keep(grp(root, [0, 0, 0]), 'ROAD'), far = keep(grp(root, [0, 0, 0]), 'FAR'), still = keep(grp(root, [0, 0, 0]), 'STILL');
  const asp = basic({ map: board(256, 256, (g, n, h, r) => { g.fillStyle = '#0c0d10'; g.fillRect(0, 0, n, h); for (let i = 0; i < 2600; i++) { const v = 8 + r() * 14 | 0; g.fillStyle = `rgb(${v},${v},${v + 2})`; g.fillRect(r() * n, r() * h, 2, 2); } for (let i = 0; i < 5; i++) { g.strokeStyle = 'rgba(2,2,3,.7)'; g.lineWidth = 2; g.beginPath(); let x = r() * n, y = r() * h; g.moveTo(x, y); for (let k = 0; k < 6; k++) g.lineTo(x += (r() - 0.5) * 60, y += r() * 40); g.stroke(); } }, 910) });
  const NR = ['한길 철물', '초록 세탁소', '별 미용실', '언덕 슈퍼', '삼거리 분식', '정다운 약국', '은하 전파사', '우리 쌀집', '바다 횟집'], NL = ['행복 부동산', '제일 이발관', '동네 책방', '큰손 떡집', '새벽 김밥', '으뜸 열쇠', '푸른 안경', '고개 방앗간'];
  const tr = basic({ map: street(921, [6, 30], NR) }), tl = basic({ map: street(922, [18, 42], NL) }), side = B(0x07080c), pav = basic({ map: board(128, 128, (g, n, h, r) => { for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { const v = 20 + r() * 12 | 0; g.fillStyle = `rgb(${v},${v},${v + 1})`; g.fillRect(x * 16, y * 16, 15, 15); } }, 911) });
  for (const z0 of [-144, -96, -48, 0]) {
    pane(road, [-6.6, ROAD, z0 + LEN], [9.0, 0, 0], [0, 0, -LEN], asp, [4, 4], [0, 0], no); pane(road, [2.4, WALK, z0 + LEN], [2.2, 0, 0], [0, 0, -LEN], pav, [2, 2], [0, 0], no); pane(road, [-8.6, WALK, z0 + LEN], [2.0, 0, 0], [0, 0, -LEN], pav, [2, 2], [0, 0], no);
    bx(road, [2.30, ROAD, z0], [2.42, WALK + 0.005, z0 + LEN], B(0x2c2d30), no); bx(road, [-6.72, ROAD, z0], [-6.60, WALK + 0.005, z0 + LEN], B(0x2c2d30), no); pane(road, [-2.26, ROAD + 0.004, z0 + LEN], [0.12, 0, 0], [0, 0, -LEN], B(0x6a5420), [1, 1], [0, 0], no); pane(road, [-2.02, ROAD + 0.004, z0 + LEN], [0.12, 0, 0], [0, 0, -LEN], B(0x6a5420), [1, 1], [0, 0], no);
    // 오른쪽 집들은 +x를 등지고 −x를 본다. 그림의 왼쪽이 뒤(+z)로 간다
    pane(road, [4.6, WALK, z0], [0, 0, LEN], [0, 7.5, 0], tr, [LEN, 7.5], [0, 0], no); pane(road, [-8.6, WALK, z0 + LEN], [0, 0, -LEN], [0, 7.5, 0], tl, [LEN, 7.5], [0, 0], no);
    // 튀어나온 것들: 차양, 돌출 간판, 화분, 쓰레기, 자판기, 세워 둔 차
    const r = rng(930); for (let i = 0; i < 9; i++) { const z = z0 + 2 + i * 5.2 + r() * 2; if (i % 3 === 0) { const s = grp(road, [4.6, 0, z]); bx(s, [-0.95, 2.35, -0.05], [-0.05, 3.30, 0.05], B([0x3a1c18, 0x1c2c38, 0x36301a][i / 3 | 0]), no); bx(s, [-0.9, 2.42, -0.056], [-0.1, 3.22, 0.056], B([0x5a4038, 0x40525c, 0x5a5234][i / 3 | 0]), no); } if (i % 3 === 1) { const a = grp(road, [4.55, 2.30, z]); a.rotation.z = 0.35; bx(a, [-1.0, -0.02, -1.4], [0, 0.02, 1.4], B(0x20242a), no); } if (i % 4 === 2) { rb(road, [4.0, WALK, z], [4.35, WALK + 0.5, z + 0.4], B(0x141416), 0.08, 2, no); rb(road, [3.85, WALK, z + 0.38], [4.2, WALK + 0.36, z + 0.75], B(0x1e1e20), 0.08, 2, no); } }
    const vm = grp(road, [4.2, WALK, z0 + 33.4]); rb(vm, [-0.4, 0, -0.5], [0.4, 1.8, 0.5], B(0x5a2220), 0.03, 1, no); bx(vm, [-0.415, 0.75, -0.42], [-0.40, 1.68, 0.42], once('bvm', () => basic({ map: board(64, 72, (g, n, h, q) => { g.fillStyle = '#e8f0ee'; g.fillRect(0, 0, n, h); for (let y = 0; y < 3; y++) for (let x = 0; x < 6; x++) { g.fillStyle = `hsl(${q() * 360 | 0} 60% 45%)`; g.fillRect(4 + x * 10, 6 + y * 22, 6, 14); } }, 912) })), no); add(road, new THREE.PlaneGeometry(3.4, 2.6), pool(), [3.4, WALK + 0.01, z0 + 33.4], [-PI / 2, 0, 0], no);
    car(road, -5.7, z0 + 11, 0x1c2026); car(road, -5.7, z0 + 26, 0x2a2622); car(road, -5.7, z0 + 38.5, 0x161a1c);
    // 가로등과 전봇대, 전선
    for (const [lz, x, d] of [[6, 2.75, -1], [30, 2.75, -1], [LEN - 18, -7.0, 1], [LEN - 42, -7.0, 1]]) { const z = z0 + lz; cyl(road, 0.06, 0.085, 6.2, 9, B(0x1c1d20), [x, WALK + 3.1, z], [0, 0, 0], no); tube(road, [[x, WALK + 6.1, z], [x + d * 0.5, WALK + 6.45, z], [x + d * 1.3, WALK + 6.45, z]], 0.035, B(0x1c1d20), 8, 6, no); rb(road, [x + d * 1.3 - 0.30, WALK + 6.36, z - 0.10], [x + d * 1.3 + 0.30, WALK + 6.46, z + 0.10], B(0x26282c), 0.03, 1, no); bx(road, [x + d * 1.3 - 0.24, WALK + 6.345, z - 0.07], [x + d * 1.3 + 0.24, WALK + 6.36, z + 0.07], B(0xffc888), no);
      add(road, new THREE.PlaneGeometry(2.4, 2.4), halo(), [x + d * 1.3, WALK + 6.3, z + 0.12], [0, 0, 0], no); add(road, new THREE.PlaneGeometry(7.5, 9), pool(), [x + d * 0.9, ROAD + 0.012, z], [-PI / 2, 0, 0], no); add(road, new THREE.PlaneGeometry(2.6, 7), pool(), [x + 0.5, WALK + 0.012, z], [-PI / 2, 0, 0], no); }
    for (const lz of [18, 42]) { cyl(road, 0.11, 0.15, 8.5, 9, B(0x17181a), [4.25, WALK + 4.25, z0 + lz], [0, 0, 0], no); bx(road, [3.6, WALK + 7.6, z0 + lz - 0.05], [4.9, WALK + 7.7, z0 + lz + 0.05], B(0x17181a), no); cyl(road, 0.18, 0.18, 0.7, 10, B(0x202226), [3.95, WALK + 6.8, z0 + lz], [0, 0, 0], no); for (const wx of [3.65, 4.0, 4.8]) tube(road, [[wx, WALK + 7.72, z0 + lz], [wx, WALK + 7.2, z0 + lz + 12], [wx, WALK + 7.72, z0 + lz + 24]], 0.012, B(0x0a0b0d), 8, 4, no); }
    for (let k = 0; k < LEN; k += 12) bx(road, [1.9, ROAD + 0.002, z0 + k], [2.0, ROAD + 0.006, z0 + k + 6], B(0x3a3b3e), no);
  }
  // 먼 언덕 동네: 층층이 붙은 집과 켜진 창
  const hill = (seed) => board(1024, 256, (g, w, h) => { const r = rng(seed); g.clearRect(0, 0, w, h); for (let L = 0; L < 4; L++) { const c = [[13, 17, 28], [11, 14, 23], [9, 11, 18], [7, 8, 13]][L]; for (let x = -20; x < w; ) { const bw = 16 + r() * 34, top = 40 + L * 44 + Math.sin(x / w * PI * 2 + 0.6) * 34 + r() * 26; g.fillStyle = `rgb(${c})`; g.fillRect(x, top, bw + 1, h); if (r() < 0.4) { g.beginPath(); g.moveTo(x - 2, top); g.lineTo(x + bw / 2, top - 10); g.lineTo(x + bw + 2, top); g.fill(); } for (let i = 0; i < 5; i++) if (r() < 0.24) { g.fillStyle = r() < 0.72 ? '#d8a058' : r() < 0.6 ? '#a8b8c0' : '#e8e0c0'; g.fillRect(x + 4 + r() * (bw - 9), top + 7 + (r() * 5 | 0) * 9, 3 + r() * 2, 4); } x += bw; } } }, seed);
  const h1 = basic({ map: hill(941), transparent: true, side: THREE.DoubleSide }), h2 = basic({ map: hill(942), transparent: true, side: THREE.DoubleSide }); for (const z0 of [-160, -80, 0]) { pane(far, [34, -4, z0], [0, 0, 80], [0, 22, 0], h1, [80, 22], [0, 0], no); pane(far, [-34, -4, z0 + 80], [0, 0, -80], [0, 22, 0], h2, [80, 22], [0, 0], no); }
  const sky = basic({ map: board(16, 128, (g, n, h) => { const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, '#05070e'); gr.addColorStop(0.6, '#0e1524'); gr.addColorStop(0.86, '#262632'); gr.addColorStop(1, '#3a2e2c'); g.fillStyle = gr; g.fillRect(0, 0, n, h); }, 943), side: THREE.DoubleSide }); for (const [x, z, ry, w] of [[52, -40, -PI / 2, 260], [-52, -40, PI / 2, 260], [0, -125, 0, 120], [0, 60, PI, 120]]) add(still, new THREE.PlaneGeometry(w, 60), sky, [x, 24, z], [0, ry, 0], no); pane(still, [-70, ROAD - 0.05, 60], [140, 0, 0], [0, 0, -190], B(0x060709), [1, 1], [0, 0], no);
  const hf = basic({ map: hill(944), transparent: true }); pane(still, [-46, -3, -112], [92, 0, 0], [0, 24, 0], hf, [92, 24], [0, 0], no);
  // 종점 정류장: 비 가림막, 의자, 등 켜진 노선표, 표지판
  const s = keep(grp(root, [0, 0, 0]), 'STOP'); s.position.set(0, 0, -0.68); const q = grp(s, [3.95, WALK, 0]), al = B(0x55595c), lit = (t, k) => basic({ map: t, color: new THREE.Color(k, k, k) });
  for (const z of [-1.7, 1.7]) for (const x of [-0.55, 0.45]) bx(q, [x - 0.03, 0, z - 0.03], [x + 0.03, 2.3, z + 0.03], al, no); rb(q, [-0.85, 2.3, -1.9], [0.55, 2.38, 1.9], B(0x7a8084), 0.02, 1, no); bx(q, [-0.6, 2.27, -1.6], [-0.45, 2.30, 1.6], B(0xf0f6f0), no); pane(q, [0.42, 0.25, -1.7], [0, 0, 3.4], [0, 2.0, 0], lit(board(512, 300, (g, w, h) => { g.fillStyle = '#6a7478'; g.fillRect(0, 0, w, h); const gr = g.createLinearGradient(0, 0, 0, h); gr.addColorStop(0, 'rgba(230,240,236,.55)'); gr.addColorStop(1, 'rgba(10,14,18,.6)'); g.fillStyle = gr; g.fillRect(0, 0, w, h); g.fillStyle = '#e8ece4'; g.fillRect(24, 40, 150, 190); g.fillStyle = '#1e4a6a'; g.fillRect(24, 40, 150, 34); g.font = `22px ${F.sign}`; g.textAlign = 'center'; g.fillStyle = '#fff'; g.fillText('노선 안내', 99, 65); g.fillStyle = '#b03a30'; g.fillRect(96, 88, 5, 126); for (let i = 0; i < 6; i++) { g.fillStyle = i === 5 ? '#b03a30' : '#fff'; g.beginPath(); g.arc(98, 90 + i * 24, 6, 0, 7); g.fill(); g.strokeStyle = '#b03a30'; g.lineWidth = 2; g.stroke(); g.fillStyle = '#222'; g.font = `15px ${F.sign}`; g.textAlign = 'left'; g.fillText(['역 앞', '큰시장', '삼거리', '학교 앞', '약수터', '종점'][i], 112, 96 + i * 24); } g.save(); g.translate(330, 150); g.rotate(-0.02); g.fillStyle = '#d8ccb0'; g.fillRect(-60, -80, 120, 160); g.fillStyle = '#3a2a20'; g.font = `30px ${F.bold}`; g.textAlign = 'center'; g.fillText('사람을', 0, -36); g.fillText('찾습니다', 0, 0); g.fillStyle = '#8a7a68'; g.fillRect(-34, 14, 68, 50); g.restore(); }, 951), 0.80), [3.4, 2.0], [0, 0], no);
  bx(q, [0.0, 0.42, -1.3], [0.36, 0.47, 1.3], B(0x5a4632), no); for (const z of [-1.1, 0, 1.1]) bx(q, [0.14, 0, z - 0.03], [0.20, 0.42, z + 0.03], al, no); add(s, new THREE.PlaneGeometry(4.6, 6.5), once('bpool2', () => basic({ map: board(64, 64, (g, n) => { g.clearRect(0, 0, n, n); const gr = g.createRadialGradient(32, 32, 1, 32, 32, 31); gr.addColorStop(0, 'rgba(220,232,220,.42)'); gr.addColorStop(1, 'rgba(210,225,215,0)'); g.fillStyle = gr; g.fillRect(0, 0, n, n); }, 952), transparent: true, depthWrite: false })), [3.4, WALK + 0.016, 0], [-PI / 2, 0, 0], no);
  const sg = grp(s, [2.85, WALK, 2.35]); cyl(sg, 0.03, 0.03, 2.5, 9, al, [0, 1.25, 0], [0, 0, 0], no); for (const rz of [0, PI]) { const f = grp(sg, [0, 2.25, 0], rz); add(f, new THREE.CircleGeometry(0.27, 26), lit(words(128, 128, '#1e4a6a', [['종점', 64, 62, 46, F.bold, '#f4f0e0'], ['언덕마을', 64, 98, 20, F.sign, '#cfe0e8']], 953), 0.9), [0, 0, 0.012], [0, 0, 0], no); }
}

// ---------- 버스 ----------
export function bus() {
  const root = new THREE.Group(), g = grp(root), fl = MP({ map: speck([84, 88, 94], 14, 960, 128), shininess: 22 }), pan = shellM(), low = lowM(), zc = (ZF + ZB) / 2, len = ZB - ZF;
  pane(g, [-W, 0, ZB], [W * 2, 0, 0], [0, 0, -len], fl, [1.1, 1.1]); pane(g, [-W, H, ZF], [W * 2, 0, 0], [0, 0, len], pan, [1.4, 1.4]);
  const D = [DOOR[0] - ZF, DOOR[1] - ZF], E = [FRONT[0] - ZF, FRONT[1] - ZF];
  wall(g, [W, ZF], [W, ZB], [[0, SILL, low, [1.2, 1.2]], [HEAD, H, pan, [1.4, 1.4]]], [[...D, 0, TOP], [...E, 0, TOP]], { depth: 0.07, reveal: dark() }); wall(g, [-W, ZB], [-W, ZF], [[0, SILL, low, [1.2, 1.2]], [HEAD, H, pan, [1.4, 1.4]]], [], {});
  wall(g, [W, ZB], [-W, ZB], [[0, 0.95, low, [1.2, 1.2]], [1.55, H, pan, [1.4, 1.4]]], [], {}); for (const [a, b] of [[-W, -0.86], [0.86, W]]) pane(g, [b, 0.95, ZB], [a - b, 0, 0], [0, 0.6, 0], pan, [1.4, 1.4]);
  add(g, new THREE.PlaneGeometry(1.72, 0.6), glassB(), [0, 1.25, ZB + 0.01], [0, PI, 0], nc);
  // 창틀, 유리, 고무. 창은 위쪽 작은 창만 열린다
  const fr = MP({ color: 0x2a2d30, shininess: 40 }), cuts = { 1: [[ZF + 0.02, FRONT[0]], [FRONT[1], DOOR[0]], [DOOR[1], ZB]], '-1': [[ZF + 0.02, ZB]] };
  for (const s of [1, -1]) for (const [a, b] of cuts[s]) {
    const X = (d) => s * (W + d), box = (d0, d1, y0, y1, z0, z1, m = fr) => bx(g, [Math.min(X(d0), X(d1)), y0, z0], [Math.max(X(d0), X(d1)), y1, z1], m, nc);
    box(-0.028, 0.05, SILL - 0.02, SILL + 0.022, a, b); box(-0.018, 0.05, HEAD - 0.02, HEAD + 0.02, a, b); const n = Math.max(1, Math.round((b - a) / 1.45)); for (let i = 0; i <= n; i++) { const z = a + (b - a) * i / n; box(-0.022, 0.05, SILL, HEAD, z - 0.030, z + 0.030); if (i < n) { const z1 = z + (b - a) / n, zm = (z + z1) / 2; add(g, new THREE.PlaneGeometry(z1 - z, HEAD - SILL), glassB(), [X(0.03), (SILL + HEAD) / 2, zm], [0, -s * PI / 2, 0], nc); if (z1 - z > 0.9) { box(0.018, 0.042, 1.345, 1.372, z, z1); box(0.018, 0.042, 1.372, HEAD, zm - 0.012, zm + 0.012); }
      // 김 서린 자국과 손때
      const d = alphaBoard(256, 128, (q, w, h, r) => { const gr = q.createLinearGradient(0, h, 0, h * 0.35); gr.addColorStop(0, 'rgba(176,190,196,.34)'); gr.addColorStop(1, 'rgba(176,190,196,0)'); q.fillStyle = gr; q.fillRect(0, 0, w, h); smudge(q, w, r, '#b8c4c8', 7, 0.06, [10, 34]); for (let k = 0; k < 9; k++) { const x = r() * w, y = h * (0.45 + r() * 0.3); q.fillStyle = 'rgba(20,26,34,.18)'; q.fillRect(x, y, 2, h - y); } }, { seed: 961 + (i + (s > 0 ? 0 : 3)) % 4 }); add(g, new THREE.PlaneGeometry(z1 - z - 0.06, HEAD - SILL - 0.04), d, [X(0.026), (SILL + HEAD) / 2, zm], [0, -s * PI / 2, 0], nc); } }
  }
  // 창 위의 광고와 노선도 (꾸며 낸 가게들)
  const ads = [words(384, 96, '#d8cfb4', [['허리 무릎 아플 때는', 120, 30, 24, F.sign, '#4a3a2a'], ['튼튼 한의원', 130, 64, 38, F.bold, '#8a2c20'], ['큰시장 정류장 앞', 306, 50, 18, F.sign, '#4a3a2a']], 971), words(384, 96, '#24465a', [['상자 하나도 이사입니다', 192, 32, 28, F.sign, '#e8e0c8'], ['밤새 택배', 192, 70, 34, F.bold, '#f0c040']], 972), words(384, 96, '#e0dccc', [['전세 보증금, 못 받으셨나요?', 192, 34, 27, F.sign, '#20262c'], ['혼자 앓지 마세요', 192, 70, 25, F.sign, '#a03028']], 973), words(384, 96, '#5a2a30', [['빌려드립니다', 192, 34, 34, F.bold, '#f0dcc0'], ['당일 가능, 무직 가능', 192, 72, 23, F.sign, '#f0dcc0']], 974)];
  const route = words(768, 72, '#e6e6de', [['역 앞', 60, 52, 20, F.sign, '#222'], ['큰시장', 180, 52, 20, F.sign, '#222'], ['삼거리', 300, 52, 20, F.sign, '#222'], ['학교 앞', 420, 52, 20, F.sign, '#222'], ['약수터', 540, 52, 20, F.sign, '#222'], ['언덕마을 종점', 680, 52, 20, F.sign, '#a02c20'], ['●', 60, 24, 20, F.sans, '#2a6a8a'], ['●', 180, 24, 20, F.sans, '#2a6a8a'], ['●', 300, 24, 20, F.sans, '#2a6a8a'], ['●', 420, 24, 20, F.sans, '#2a6a8a'], ['●', 540, 24, 20, F.sans, '#2a6a8a'], ['●', 680, 24, 24, F.sans, '#a02c20'], ['━━━━━━━━━━━━━━━━━━━━━━━━', 370, 24, 26, F.sans, 'rgba(42,106,138,.55)']], 975);
  const ad = (s, z, t, w, h = 0.27) => { const q = grp(g, [s * (W - 0.012), 1.79, z], -s * PI / 2); q.rotation.order = 'YXZ'; q.rotation.x = 0.10; bx(q, [-w / 2 - 0.02, -h / 2 - 0.02, -0.012], [w / 2 + 0.02, h / 2 + 0.02, -0.002], steel(), nc); label(q, t, w, h, [0, 0, 0]); };
  ad(1, 0.75, ads[1], 1.08); ad(1, 2.15, ads[2], 1.08); ad(-1, 2.3, ads[0], 1.08); ad(-1, 0.9, ads[3], 1.08); ad(-1, -1.35, route, 1.9, 0.18); ad(1, -2.4, ads[2], 1.08); ad(-1, -3.0, ads[1], 1.08);
  const st = (s, y, z, t, w, h) => label(g, t, w, h, [s * (W - 0.004), y, z], [0, -s * PI / 2, 0]); st(1, 0.62, 0.42, words(160, 96, '#f0ead8', [['내리는 문', 80, 32, 32, F.bold, '#b03028'], ['문에 기대지 마세요', 80, 70, 17, F.sign, '#333']], 976), 0.24, 0.144); st(-1, 1.70, 3.0, words(128, 96, '#d8e4e0', [['막차', 64, 34, 38, F.bold, '#1e4a3a'], ['11시 05분 출발', 64, 74, 17, F.sign, '#1e4a3a']], 977), 0.20, 0.15);
  crease(g, [-W, 0, ZF], [-W, 0, ZB], 0.20, [1, 0, 0], [0, 1, 0], 0.5); crease(g, [W, 0, DOOR[1]], [W, 0, ZB], 0.20, [-1, 0, 0], [0, 1, 0], 0.5); crease(g, [W, 0, FRONT[1]], [W, 0, DOOR[0]], 0.20, [-1, 0, 0], [0, 1, 0], 0.5); crease(g, [-W, H, ZF], [-W, H, ZB], 0.30, [1, 0, 0], [0, -1, 0], 0.4); crease(g, [W, H, ZF], [W, H, ZB], 0.30, [-1, 0, 0], [0, -1, 0], 0.4);
  for (const s of [-1, 1]) { rod(g, s * (W - 0.06), 0.10, ZF + 0.8, ZB, 0.020, steel()); }
  // 노란 안전선, 문 앞 고무 깔개
  for (const [a, b] of [DOOR, FRONT]) { pane(g, [0.62, 0.004, b], [0.05, 0, 0], [0, 0, a - b], M({ color: 0xb08a28 }), [1, 1]); rb(g, [0.70, 0, a + 0.06], [W + 0.06, 0.012, b - 0.06], M({ map: speck([38, 38, 40], 12, 978) }), 0.004, 1, nc); bx(g, [W - 0.02, -0.02, a], [W + 0.08, 0.014, b], steel(), nc); }
  // 의자
  for (const [i, z] of [-2.62, -1.80, -0.98, -0.16, 0.66, 1.48, 2.30].entries()) seat(g, -0.84, z, { old: i < 2, side: -1 }); for (const [i, z] of [-2.75, -1.95].entries()) seat(g, 0.84, z, { old: i < 1 }); for (const z of [0.70, 1.52, 2.34]) seat(g, 0.84, z); for (const x of [-0.84, -0.38, 0.08, 0.54]) { const k = seat(g, x + 0.15, 3.10, {}); k.position.x = [-0.84, -0.28, 0.28, 0.84][[-0.84, -0.38, 0.08, 0.54].indexOf(x)]; }
  // 뒷문 옆 칸막이와 기둥, 벨
  const pt = (z, y1 = 1.32) => { pole(g, 0.60, z); bar(g, 0.60, W - 0.02, y1, z, 0.013, yellow()); bar(g, 0.60, W - 0.02, 0.42, z, 0.013, yellow()); add(g, new THREE.PlaneGeometry(W - 0.64, y1 - 0.46), MP({ color: 0x8aa0a4, transparent: true, opacity: 0.22, shininess: 80, side: THREE.DoubleSide, depthWrite: false }), [(0.60 + W) / 2, (y1 + 0.44) / 2, z], [0, 0, 0], nc); };
  pt(DOOR[1] + 0.09); pt(DOOR[0] - 0.09); pt(FRONT[1] + 0.09);
  for (const z of [-2.2, 1.09, 2.72]) pole(g, -0.56, z); pole(g, 0.60, 1.93);
  bell(g, [0.60, 1.30, DOOR[1] + 0.107], 0); bell(g, [-0.56, 1.32, 1.107], 0); bell(g, [-0.56, 1.32, -2.183], 0); bell(g, [0.60, 1.32, 1.947], 0); bell(g, [-W + 0.022, 1.20, -0.42], PI / 2); bell(g, [W - 0.022, 1.20, 2.05], -PI / 2);
  // 천장: 손잡이 봉, 등 두 줄 (몇 개는 꺼졌다), 환풍구, 스피커
  let k = 0; for (const x of [-0.44, 0.44]) { rod(g, x, 1.96, -3.2, 2.7, 0.0145, steel()); for (const z of [-3.1, -1.2, 0.7, 2.6]) cyl(g, 0.011, 0.011, 0.18, 7, steel(), [x, 2.04, z], [0, 0, 0], nc); for (let z = -2.75; z < 2.5; z += 0.66) strap(g, x, z, k++); }
  for (const [x, z, on] of [[0, -3.0, 0], [0, -1.55, 1], [0, 0.05, 1], [0, 1.6, 0], [0, 2.75, 1]]) { rb(g, [x - 0.11, H - 0.045, z - 0.56], [x + 0.11, H, z + 0.56], M({ color: 0xb8b8b0 }), 0.012, 1, nc); bx(g, [x - 0.085, H - 0.052, z - 0.52], [x + 0.085, H - 0.044, z + 0.52], on ? glow(0xe6f0e4, 1.15, 'GLOW_CABIN') : M({ color: 0x8a8c86 }), nc); }
  rb(g, [-0.34, H - 0.05, -0.92], [0.34, H, -0.66], M({ color: 0x9a9a94 }), 0.015, 1, nc); for (let i = 0; i < 7; i++) bx(g, [-0.30, H - 0.054, -0.90 + i * 0.033], [0.30, H - 0.049, -0.885 + i * 0.033], dark(), nc); for (const z of [-2.3, 1.2]) cyl(g, 0.075, 0.075, 0.014, 18, dark(), [0.72, H - 0.008, z], [0, 0, 0], nc);
  // 앞: 운전석, 칸막이, 앞 유리, 안내판, 시계, 거울, 요금 단말기
  driver(g); rb(g, [-W, 0, -3.62], [-0.22, 1.02, -3.57], low, 0.012, 1); for (const x of [-W + 0.02, -0.24]) bx(g, [x - 0.018, 1.02, -3.615], [x + 0.018, H, -3.575], dark()); bx(g, [-W, 1.78, -3.612], [-0.22, 1.81, -3.578], dark(), nc); add(g, new THREE.PlaneGeometry(0.86, 0.76), MP({ color: 0x3a484e, transparent: true, opacity: 0.48, shininess: 90, specular: 0x7a7a7a, side: THREE.DoubleSide, depthWrite: false }), [-0.67, 1.40, -3.595], [0, 0, 0], nc);
  rb(g, [-0.24, 0, -4.60], [-0.20, 0.92, -3.60], low, 0.01, 1); label(g, words(224, 80, '#e8d9a0', [['달리는 동안 기사님께', 112, 26, 21, F.sign, '#3a2a1a'], ['말을 걸지 마세요', 112, 55, 23, F.sign, '#a02c20']], 979), 0.56, 0.20, [-0.67, 0.80, -3.566]);
  bx(g, [-W, 0, ZF - 0.03], [W, 0.78, ZF], low); rb(g, [-W, 0.70, ZF], [W, 0.80, ZF + 0.30], dark(), 0.03, 2); bx(g, [-0.92, 0.80, ZF + 0.06], [-0.40, 0.92, ZF + 0.20], dark()); label(g, board(128, 32, (q, n, h) => { q.fillStyle = '#04080a'; q.fillRect(0, 0, n, h); for (const [x, c] of [[24, '#5ad0a0'], [64, '#e0a040'], [104, '#5ad0a0']]) { q.strokeStyle = c; q.lineWidth = 2; q.beginPath(); q.arc(x, 20, 11, PI, 0); q.stroke(); q.beginPath(); q.moveTo(x, 20); q.lineTo(x + 5, 11); q.stroke(); } }, 980), 0.46, 0.10, [-0.66, 0.862, ZF + 0.202], [0, 0, 0], 0.9);
  bx(g, [-W, 1.74, ZF - 0.03], [W, H, ZF], pan); for (const x of [-W + 0.02, 0, W - 0.02]) bx(g, [x - 0.025, 0.78, ZF - 0.02], [x + 0.025, 1.74, ZF + 0.015], dark(), nc); add(g, new THREE.PlaneGeometry(W * 2, 0.98), glassB(), [0, 1.26, ZF - 0.01], [0, 0, 0], nc); for (const x of [-0.5, 0.55]) tube(g, [[x, 0.80, ZF - 0.03], [x + 0.36, 1.22, ZF - 0.035]], 0.010, dark(), 2, 5, nc);
  const lb = grp(g, [0, 1.93, ZF + 0.02]); rb(lb, [-0.50, -0.10, -0.02], [0.50, 0.10, 0.05], dark(), 0.012, 1); const led = (t, c = '#ff8a2a') => board(320, 48, (q, n, h) => { q.fillStyle = '#0a0503'; q.fillRect(0, 0, n, h); q.font = `32px ${F.sign}`; q.textAlign = 'center'; q.textBaseline = 'middle'; q.fillStyle = c; q.fillText(t, n / 2, h / 2 + 2); q.fillStyle = 'rgba(8,4,2,.62)'; for (let x = 0; x < n; x += 3) q.fillRect(x, 0, 1, h); for (let y = 0; y < h; y += 3) q.fillRect(0, y, n, 1); }, 981);
  for (const [n, t, c] of [['LED_A', '다음 정류장  약수터'], ['LED_B', '다음  언덕마을 종점'], ['LED_C', '이번에 섭니다', '#ff4a30']]) { const q = keep(grp(lb, [0, 0, 0.051]), n); label(q, led(t, c), 0.92, 0.14, [0, 0, 0], [0, 0, 0], 1.3); }
  const ck = grp(g, [0.80, 1.93, ZF + 0.02]); rb(ck, [-0.15, -0.065, -0.02], [0.15, 0.065, 0.04], dark(), 0.01, 1); label(ck, board(96, 36, (q, n, h) => { q.fillStyle = '#0a0302'; q.fillRect(0, 0, n, h); q.font = `30px ${F.sign}`; q.textAlign = 'center'; q.textBaseline = 'middle'; q.fillStyle = '#ff3a24'; q.fillText('11:31', n / 2, h / 2 + 2); }, 982), 0.25, 0.094, [0, 0, 0.041], [0, 0, 0], 1.2);
  const mir = grp(g, [-0.62, 1.66, ZF + 0.30]); mir.rotation.x = 0.35; rb(mir, [-0.24, -0.07, -0.015], [0.24, 0.07, 0.015], dark(), 0.02, 2); add(mir, new THREE.PlaneGeometry(0.44, 0.11), MP({ color: 0x2a3438, shininess: 120, specular: 0xbababa }), [0, 0, 0.0165], [0, 0, 0], nc);
  for (const [x, z, ry] of [[-0.12, -3.70, PI / 2], [0.60, DOOR[0] - 0.09, 0]]) { const t = grp(g, [x, 1.05, z], ry); if (x < 0) pole(g, x - 0.05, z, 0, 1.0, steel()); rb(t, [-0.07, -0.12, 0.018], [0.07, 0.12, 0.075], MP({ color: 0x2a5a78, shininess: 40 }), 0.016, 2); label(t, words(64, 64, '#0c2030', [['카드를', 32, 22, 17, F.sign, '#9ae0f0'], ['대 주세요', 32, 44, 14, F.sign, '#9ae0f0']], 983), 0.10, 0.10, [0, 0.045, 0.0756], [0, 0, 0], 0.8); }
  // 작은 살림: 소화기, 비상 망치, 신문, 빈 음료수 병, 굴러다니는 영수증
  cyl(g, 0.055, 0.055, 0.30, 14, MP({ color: 0x9a2620, shininess: 60 }), [0.42, 0.17, -3.80]); cyl(g, 0.02, 0.05, 0.06, 10, dark(), [0.42, 0.35, -3.80]); const hm = grp(g, [-W + 0.03, 1.72, -0.42], PI / 2); rb(hm, [-0.06, -0.10, 0], [0.06, 0.10, 0.02], M({ color: 0xb03028 }), 0.006, 1, nc); rb(hm, [-0.045, 0.03, 0.02], [0.045, 0.06, 0.045], dark(), 0.006, 1, nc); bx(hm, [-0.008, -0.08, 0.02], [0.008, 0.04, 0.035], M({ color: 0xd8b040 }), nc);
  const nw = grp(g, [-0.84, 0.475, 0.66], 0.3); bx(nw, [-0.15, 0, -0.11], [0.15, 0.012, 0.11], M({ color: 0xa8a496 }), nc); label(nw, board(192, 136, (q, n, h, r) => { q.fillStyle = '#c6c2b2'; q.fillRect(0, 0, n, h); q.fillStyle = '#26241f'; q.font = `21px ${F.bold}`; q.fillText('전세금 떼인 청년들', 8, 28); q.fillStyle = 'rgba(40,38,32,.55)'; for (let y = 42; y < h - 6; y += 7) for (let c = 0; c < 3; c++) q.fillRect(8 + c * 61, y, 50 - r() * 12, 2.5); q.fillStyle = '#6a665a'; q.fillRect(69, 44, 52, 40); }, 984), 0.29, 0.21, [0, 0.0125, 0], [-PI / 2, 0, 0]); label(g, words(48, 96, '#d0ccc0', [['영수증', 24, 14, 13, F.sign, '#444'], ['- - - -', 24, 34, 12, F.sans, '#888'], ['- - -', 24, 50, 12, F.sans, '#888'], ['- - - -', 24, 66, 12, F.sans, '#888']], 985), 0.055, 0.12, [0.22, 0.006, 1.32], [-PI / 2, 0, 0.7]);
  // 뒷자리에 두고 내린 우산
  { const u = umbrella(0x26303e); u.position.set(-0.52, 0.505, 2.98); u.rotation.set(0.06, 0, -PI / 2 + 0.05); g.add(u); }
  // 문
  const L = (DOOR[1] - DOOR[0]) / 2, da = keep(grp(g, [W + 0.045, 0.015, DOOR[0]], -PI / 2), 'DOOR_BUS_A'), db = keep(grp(g, [W + 0.045, 0.015, DOOR[1]], -PI / 2), 'DOOR_BUS_B'); da.add(leaf(L)); const b2 = leaf(L); b2.scale.x = -1; db.add(b2);
  for (const [z, s] of [[FRONT[0], 1], [FRONT[1], -1]]) { const q = grp(g, [W + 0.045, 0.015, z], -PI / 2), l = leaf(0.5); l.scale.x = s; q.add(l); }
  // 빛: 켜진 등 아래, 앞쪽의 빨간 글씨
  for (const [x, z, e] of [[0, -1.55, 3.4], [0, 0.05, 3.4], [0, 2.75, 2.8]]) lamp(g, 'omni', [x, 1.86, z], { color: 0xe0ead8, power: e, dist: 4.6, decay: 1.5, tag: 'cabin' }); lamp(g, 'omni', [0, 1.80, -4.5], { color: 0xff7a3a, power: 0.8, dist: 2.2, decay: 1.6, tag: 'led' }); lamp(g, 'hemi', [0, 5, 0], { color: 0x8896ac, target: 0x4a4a4e, power: 1.2, tag: 'hemi' });
  outside(root); root.userData.info = {}; return root;
}

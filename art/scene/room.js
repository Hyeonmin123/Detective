// 언니의 원룸 (방_설계.md 3장의 평면도)
// 좌표: x 0(왼쪽 벽)~3.3(오른쪽 벽), z 0(창 벽)~7.0(현관문 벽), y 0 = 방 바닥, 천장 2.3
import * as THREE from 'three';
import { TEX, M, MP, Mshade } from './ps1.js';
import { add, bx, rb, place, crease, blob } from './kit.js';
import {
  frontDoor, intercom, lightSwitch, breakerBox, ceilingLight, sensorLight, smokeDetector,
  shoeCabinet, fridge, kitchen, bathDoor, umbrella, sneaker, pump,
} from './props.js';
import {
  desk, officeChair, wallCalendar, wallShelf, outlet, powerStrip, windowUnit, bed, closet,
  rugAndTable, airConditioner, cupRamen,
} from './props_room.js';
import { street, GY } from './outside.js';
import { bathroom, BY } from './bath.js';

const W = 3.3, D = 7.0, H = 2.3, T = 0.1;   // 폭, 깊이, 천장 높이, 벽 두께
const STEP = -0.12;                         // 현관 타일 높이
const STEP_Z = 6.13;                        // 디딤판 앞 끝 (여기부터 타일)

export const VIEWS = {
  // 복도에서 현관문을 본다
  V1: { pos: [2.05, 1.5, 4.55], look: [2.35, 0.7, 7.0], fov: 64 },
  // 현관(디딤판 위)에서 방을 본다
  V2: { pos: [2.3, 1.5, 6.35], look: [1.55, 0.85, 0.0], fov: 62 },
  // 방 가운데서 책상을 본다
  V4: { pos: [1.7, 1.45, 2.4], look: [3.05, 0.82, 0.95], fov: 58 },
  // 복도에서 싱크대와 냉장고를 본다
  V3: { pos: [1.72, 1.55, 6.05], look: [3.0, 0.95, 5.0], fov: 60 },
  // 창 앞에서 블라인드 아래로 밖을 본다
  V5: { pos: [1.65, 1.42, 0.4], look: [2.0, -6.8, -16.0], fov: 62 },
  // 욕실 안에서 세면대 거울을 본다
  V6: { pos: [1.12, 1.55, 5.62], look: [0.0, 1.32, 5.42], fov: 62 },
  // 방에서 침대와 옷장을 본다
  V7: { pos: [2.75, 1.45, 3.15], look: [0.4, 0.72, 1.95], fov: 64 },
  // 옷장 안에서 문틈으로 방을 본다 (숨기)
  V7G: { pos: [0.55, 1.45, 2.86], look: [2.2, 1.1, 4.9], fov: 52 },
  // ---- 클로즈업 ----
  C1: { pos: [2.35, 0.72, 5.86], look: [2.35, -0.12, 6.62], fov: 48 },     // 신발장 앞
  C2: { pos: [2.5, 1.56, 6.33], look: [2.76, 1.48, 6.95], fov: 50 },       // 도어락, 걸쇠
  C3: { pos: [1.68, 1.5, 6.4], look: [1.4, 1.5, 6.4], fov: 26 },           // 인터폰 화면
  C4: { pos: [2.66, 1.24, 4.78], look: [2.97, 0.93, 4.93], fov: 32 },      // 컵라면
  C5: { pos: [2.36, 1.07, 5.82], look: [2.7, 1.065, 5.82], fov: 22 },      // 냉장고 사진
  C6: { pos: [0, 0.36, 0.06], look: [0, 0, 0], fov: 42 },                  // 서랍 속 사진 (따로 지은 장면)
  C7: { pos: [3.05, 1.355, 1.3], look: [3.29, 1.352, 1.3], fov: 14 },      // 달력
  C8: { pos: [0.3, 1.71, 5.61], look: [0.02, 1.70, 5.61], fov: 16 },       // 거울 포스트잇
  C9: { pos: [2.3, 1.32, 1.25], look: [3.0, 0.74, 0.95], fov: 44 },        // 책상 위
};

// 창: 창 벽(z=0)의 x 0.5~2.8, 높이 0.85~2.05
const WIN = { x0: 0.5, x1: 2.8, y0: 0.85, y1: 2.05 };

// 벽을 따라 가는 몰딩 (천장 몰딩, 걸레받이). 로컬 x 방향으로 len만큼
function molding(len, profile, mat) {
  const s = new THREE.Shape(profile.map(p => new THREE.Vector2(...p)));
  const g = new THREE.ExtrudeGeometry(s, { depth: len, bevelEnabled: false, curveSegments: 4 });
  g.rotateY(-Math.PI / 2);   // 단면 x → 벽에서 나오는 쪽(+z), 압출 → -x
  g.translate(len, 0, 0);    // 0..len
  const m = new THREE.Mesh(g, mat);
  m.receiveShadow = true;
  return m;
}
const CROWN = [[0, 0], [0.05, 0], [0.05, -0.008], [0.036, -0.014], [0.018, -0.026], [0.01, -0.042], [0.006, -0.05], [0, -0.05]];
const BASE = [[0, 0], [0.013, 0], [0.013, 0.058], [0.009, 0.068], [0, 0.07]];

export function build(state) {
  if (state.view === 'C6') return drawerScene(state.side || 'front');
  const s = new THREE.Scene();
  const lit = state.light === 'on';
  // 새벽 단계: blue 05:30, dawn 06:30, morning 06:50 (모두 불 끈 상태)
  const DAWN_K = { blue: 0.3, dawn: 1, morning: 1.9 };
  const dawnK = DAWN_K[state.light] || 0;
  const dawn = dawnK > 0;
  const v = state.view || 'V1';
  // export: Godot용. 바뀌는 물건을 전부 '켠' 상태로 짓고, 거리와 빛은 따로 내보낸다
  const exp = !!state.export;
  const hi = exp || !!state.hi;

  // ---------- 재질 ----------
  const mWall = M({ map: TEX.wall([5, 2]) });
  const mWallB = M({ map: TEX.wall([3, 2]) });
  const mCeil = M({ map: TEX.plain([228, 228, 224], 3) });
  const mCrown = MP({ color: 0xf0eee8, shininess: 10 });
  const mBase = MP({ color: 0x6a4a30, shininess: 20 });
  const mBaseT = MP({ color: 0x8a8884, shininess: 20 });

  // ---------- 바닥 ----------
  add(s, new THREE.PlaneGeometry(W, 4.4), M({ map: TEX.jangpan([4, 6]) }), [W / 2, 0, 2.2], [-Math.PI / 2, 0, 0], { cast: false });
  add(s, new THREE.PlaneGeometry(W - 1.4, 6.02 - 4.4), M({ map: TEX.jangpan([2, 2]) }), [1.4 + (W - 1.4) / 2, 0, (4.4 + 6.02) / 2], [-Math.PI / 2, 0, 0], { cast: false });
  add(s, new THREE.PlaneGeometry(W - 1.4, D - 6.0), M({ map: TEX.tile([(W - 1.4) / 0.6, 1 / 0.6]) }), [1.4 + (W - 1.4) / 2, STEP, 6.5], [-Math.PI / 2, 0, 0], { cast: false });
  // 디딤판 (대리석): 방 바닥과 현관 타일 사이의 턱
  rb(s, [1.4, STEP, 6.0], [W, 0.012, STEP_Z], M({ map: TEX.marble([3, 0.25]) }), 0.01, 2);
  // 바닥 밑 슬래브 (밖에서 오는 빛이 바닥을 뚫지 않게. 보이지 않는다)
  bx(s, [-T, STEP - 0.25, -T], [W + T, STEP - 0.02, D + T], M({ color: 0x222222 }));
  // 천장 위 슬래브 (위에서 오는 새벽빛이 천장을 뚫지 않게)
  bx(s, [-T - 0.05, H + 0.01, -T - 0.05], [W + T + 0.05, H + 0.3, D + T + 0.05], M({ color: 0x222222 }));
  // 천장
  add(s, new THREE.PlaneGeometry(W, D), mCeil, [W / 2, H, D / 2], [Math.PI / 2, 0, 0], { cast: false });

  // ---------- 벽 ----------
  bx(s, [-T, STEP, 0], [0, H, 4.4], mWall);                  // 왼쪽 벽 (방)
  bx(s, [W, STEP, 0], [W + T, H, D], mWall);                 // 오른쪽 벽
  // 창 벽: 창 자리를 비운다
  bx(s, [0, STEP, -T], [WIN.x0, H, 0], mWall);
  bx(s, [WIN.x1, STEP, -T], [W, H, 0], mWall);
  bx(s, [WIN.x0, STEP, -T], [WIN.x1, WIN.y0, 0], mWall);
  bx(s, [WIN.x0, WIN.y1, -T], [WIN.x1, H, 0], mWall);
  bx(s, [0, 0, 4.4 - T / 2], [1.4, H, 4.4 + T / 2], mWallB);  // 욕실 벽 (방 쪽)
  // 욕실 벽 (복도 쪽), 욕실 문 자리 z 5.1~5.8
  bx(s, [1.4 - T, STEP, 4.4], [1.4, H, 5.1], mWallB);
  bx(s, [1.4 - T, 2.0, 5.1], [1.4, H, 5.8], mWallB);
  bx(s, [1.4 - T, STEP, 5.8], [1.4, H, D], mWallB);
  // 욕실 바깥 벽 (왼쪽 벽 연장, 현관 쪽 벽)
  bx(s, [-T, STEP, 4.4], [0, H, D + T], mWall);
  bx(s, [0, STEP, D], [1.4, H, D + T], mWall);
  // 현관문 벽, 문틀 자리 x 1.835~2.865
  bx(s, [1.4, STEP, D], [1.835, H, D + T], mWall);
  bx(s, [2.865, STEP, D], [W, H, D + T], mWall);
  bx(s, [1.835, 2.06, D], [2.865, H, D + T], mWall);

  // ---------- 몰딩 ----------
  place(s, molding(D - 4.4, CROWN, mCrown), [1.4, H, D], 'x+');         // 욕실 벽 위
  place(s, molding(W - 1.4, CROWN, mCrown), [W, H, D], 'z-');           // 현관문 벽 위
  place(s, molding(4.4, CROWN, mCrown), [W, H, 0], 'x-');               // 오른쪽 벽 위 (방~주방)
  place(s, molding(0.62, CROWN, mCrown), [1.4, H, 5.1], 'x+');
  // 걸레받이: 복도(장판)는 나무색, 현관(타일)은 회색
  place(s, molding(5.1 - 4.4, BASE, mBase), [1.4, 0, 5.1], 'x+');
  place(s, molding(6.0 - 5.8, BASE, mBase), [1.4, 0, 6.0], 'x+');
  place(s, molding(D - STEP_Z, BASE, mBaseT), [1.4, STEP, D], 'x+');
  place(s, molding(1.835 - 1.4, BASE, mBaseT), [1.835, STEP, D], 'z-');

  // ---------- 현관 ----------
  const doorOpen = !exp && state.door === 'crack' ? 0.12 : 0;
  place(s, frontDoor({ latch: state.latch, lit, y0: STEP, open: doorOpen }), [2.35, 0, D], 'z-');
  if (doorOpen > 0 || exp || state.allLights) s.add(hallway());
  const icKind = exp ? 'empty' : !state.intercom || state.intercom === '0' ? null : state.intercom === '1' ? 'empty' : state.intercom;
  place(s, intercom({ on: !!icKind, lit, screen: icKind ? TEX.intercom(icKind) : null }), [1.4, 1.46, 6.45], 'x+');
  place(s, breakerBox(), [1.4, 1.95, 6.5], 'x+');
  place(s, lightSwitch(), [1.4, 1.2, 6.86], 'x+');
  place(s, shoeCabinet({ w: 0.84, d: 0.34, h: 2.1 - STEP }), [W, STEP, 6.56], 'x-');

  // 신발: 디딤판 앞에 한 줄로 가지런히. 가운데에 슬리퍼 한 켤레만큼의 빈자리
  pump(s, 1.97, STEP, 6.6, 0.03, -1, 0x1a1a1c);
  pump(s, 2.08, STEP, 6.61, -0.02, 1, 0x1a1a1c);
  sneaker(s, 2.62, STEP, 6.63, 0.03, -1, 0xe8e6e0, 0x2c3e66);
  sneaker(s, 2.75, STEP, 6.64, -0.04, 1, 0xe8e6e0, 0x2c3e66);
  sneaker(s, 1.6, STEP, 6.62, 0.08, -1, 0x2a2a2e, 0x8a2a2a);    // 검은 운동화 (구석)
  sneaker(s, 1.73, STEP, 6.6, 0.02, 1, 0x2a2a2e, 0x8a2a2a);
  // 슬리퍼가 늘 있던 자리: 타일이 조금 덜 바래 있다
  add(s, new THREE.PlaneGeometry(0.3, 0.3), Object.assign(Mshade(TEX.blob(), 0.07), { color: new THREE.Color(0xffffff) }), [2.35, STEP + 0.002, 6.47], [-Math.PI / 2, 0, 0], { cast: false, recv: false });

  // 우산: 욕실 벽과 현관문 벽 사이 구석에 기대 있다
  const um = umbrella(0x1e2a44);
  const tip = new THREE.Vector3(1.52, STEP, 6.86), head = new THREE.Vector3(1.47, 0.79, 6.965);
  um.position.copy(tip);
  um.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), head.clone().sub(tip).normalize());
  s.add(um);
  blob(s, 1.5, 6.92, STEP, 0.14, 0.14, 0.35);

  // ---------- 주방 ----------
  place(s, kitchen({ w: 1.1 }), [W, 0, 4.95], 'x-');
  place(s, fridge({ w: 0.5, d: 0.6, h: 1.28, hi: hi || v === 'C5' }), [W, 0, 5.75], 'x-');

  // ---------- 욕실 ----------
  place(s, bathDoor(), [1.4, 0, 5.45], 'x+');
  const bath = bathroom({ lit: exp || lit || v === 'V6' || v === 'C8', postitHi: hi || v === 'C8' });
  s.add(bath);
  // ---------- 창밖 ----------
  if (!exp) s.add(street({ time: dawn ? state.light : 'night', carKind: state.car || 'none' }));

  // ---------- 방 ----------
  const winG = windowUnit({ w: WIN.x1 - WIN.x0, h: WIN.y1 - WIN.y0, wall: T, tilt: 0.45, lowered: 0.6 });
  place(s, winG, [(WIN.x0 + WIN.x1) / 2, WIN.y0, 0], 'z+');
  s.add(bed());
  place(s, closet({ open: exp ? 0.0001 : v === 'V7G' ? 0.17 : state.closet === 'open' ? 1.1 : 0 }), [0, 0, 3.05], 'x+');
  const rt = rugAndTable({ bag: state.bag !== 'none' });
  rt.position.set(1.75, 0, 2.75); s.add(rt);
  const dk = desk({ laptop: state.laptop || 'closed', phone: exp ? 'desk' : state.phone || (lit || v === 'C9' ? 'desk' : 'none'), lampOn: exp || lit, phoneLit: exp || v === 'C9' });
  place(s, dk, [W, 0, 0.925], 'x-');
  const ch = officeChair(); ch.position.set(2.45, 0, 0.98); ch.rotation.y = -Math.PI / 2 + 0.12; s.add(ch);
  blob(s, 2.45, 0.98, 0, 0.7, 0.7, 0.35);
  place(s, wallCalendar(hi || v === 'C7'), [W, 1.74, 1.22], 'x-');
  place(s, wallShelf(0.9), [W, 1.86, 0.78], 'x-');
  place(s, outlet(), [W, 0.3, 1.45], 'x-');
  const ps = powerStrip(); ps.position.set(3.05, 0, 1.4); ps.rotation.y = 1.4; s.add(ps);
  place(s, airConditioner(), [W, 2.05, 3.1], 'x-');
  // 휴지통 (책상 옆)
  add(s, new THREE.LatheGeometry([[0.1, 0], [0.12, 0.3], [0.115, 0.3], [0.095, 0.006], [0, 0.006]].map(p => new THREE.Vector2(...p)), 14), Object.assign(MP({ color: 0xc8ccd0, shininess: 30 }), { side: THREE.DoubleSide }), [3.08, 0, 1.75]);
  // 책상 옆 벽이 살짝 누렇다
  {
    const m = Mshade(TEX.blob(), 0.16); m.color = new THREE.Color(0x8a6a10);
    add(s, new THREE.PlaneGeometry(1.8, 1.4), m, [W - 0.003, 1.3, 0.95], [0, -Math.PI / 2, 0], { cast: false, recv: false });
  }
  // 싱크대 위의 식은 컵라면
  const cr = cupRamen(); cr.position.set(2.97, 0.89, 4.93); cr.rotation.y = 0.7; s.add(cr);

  // 방 몰딩, 걸레받이
  place(s, molding(4.4, CROWN, mCrown), [0, H, 4.4], 'x+');
  place(s, molding(W, CROWN, mCrown), [0, H, 0], 'z+');
  place(s, molding(1.4, CROWN, mCrown), [1.4, H, 4.4 - T / 2], 'z-');
  place(s, molding(4.4, BASE, mBase), [0, 0, 4.35], 'x+');
  place(s, molding(W, BASE, mBase), [0, 0, 0], 'z+');
  place(s, molding(4.4, BASE, mBase), [W, 0, 0], 'x-');
  place(s, molding(1.4, BASE, mBase), [1.4, 0, 4.4 - T / 2], 'z-');

  // ---------- 천장 ----------
  place(s, ceilingLight(0.16, exp || lit), [2.05, H, 5.2], 'z+');
  place(s, sensorLight(), [2.35, H, 6.55], 'z+');
  place(s, smokeDetector(), [2.55, H, 5.85], 'z+');
  place(s, ceilingLight(0.24, exp || lit), [1.65, H, 2.2], 'z+');

  // ---------- 구석 그늘 (벽과 바닥, 가구 밑) ----------
  const F = [0, 1, 0];
  crease(s, [1.4, STEP, STEP_Z], [1.4, STEP, D], 0.12, [1, 0, 0], F, 0.4);
  crease(s, [1.4, STEP, D], [W, STEP, D], 0.12, [0, 0, -1], F, 0.4);
  crease(s, [1.4, STEP, STEP_Z], [2.96, STEP, STEP_Z], 0.1, [0, 0, 1], F, 0.3);
  crease(s, [2.96, STEP, 6.14], [2.96, STEP, 6.98], 0.1, [-1, 0, 0], F, 0.45);
  crease(s, [1.4, 0, 4.4], [1.4, 0, 6.0], 0.1, [1, 0, 0], F, 0.3);
  crease(s, [2.7, 0, 4.4], [2.7, 0, 6.0], 0.1, [-1, 0, 0], F, 0.45);
  crease(s, [1.4, STEP, 6.2], [1.4, STEP, D], 0.25, [0, 1, 0], [1, 0, 0], 0.25);       // 벽 아래쪽
  crease(s, [1.4, 0, 4.45], [1.4, 0, 5.05], 0.2, [0, 1, 0], [1, 0, 0], 0.2);
  crease(s, [1.4, H, 4.4], [1.4, H, D], 0.25, [0, -1, 0], [1, 0, 0], 0.12);            // 천장 구석
  crease(s, [1.4, H, D], [W, H, D], 0.25, [0, -1, 0], [0, 0, -1], 0.12);
  crease(s, [1.4, H, 4.4], [1.4, H, D], 0.25, [1, 0, 0], [0, -1, 0], 0.1);
  crease(s, [1.4, STEP, D], [1.835, STEP, D], 0.25, [0, 1, 0], [0, 0, -1], 0.2);

  // 방의 구석 그늘
  crease(s, [0, 0, 0], [W, 0, 0], 0.12, [0, 0, 1], F, 0.3);
  crease(s, [W, 0, 0], [W, 0, 4.4], 0.12, [-1, 0, 0], F, 0.3);
  crease(s, [0, 0, 2.08], [0, 0, 4.35], 0.12, [1, 0, 0], F, 0.3);
  crease(s, [0, 0, 4.35], [1.4, 0, 4.35], 0.12, [0, 0, -1], F, 0.3);
  crease(s, [1.12, 0, 0.1], [1.12, 0, 2.08], 0.16, [1, 0, 0], F, 0.45);    // 침대 밑
  crease(s, [0, 0, 2.08], [1.12, 0, 2.08], 0.16, [0, 0, 1], F, 0.45);
  crease(s, [0.62, 0, 2.35], [0.62, 0, 3.75], 0.1, [1, 0, 0], F, 0.35);    // 옷장 밑
  crease(s, [2.7, 0, 0.3], [2.7, 0, 1.55], 0.2, [-1, 0, 0], F, 0.35);      // 책상 밑
  for (const [a, b, sp, n] of [
    [[0, H, 0], [W, H, 0], [0, -1, 0], [0, 0, 1]], [[0, H, 0], [0, H, 4.35], [0, -1, 0], [1, 0, 0]],
    [[W, H, 0], [W, H, 4.4], [0, -1, 0], [-1, 0, 0]], [[0, H, 0], [W, H, 0], [0, 0, 1], [0, -1, 0]],
    [[0, H, 0], [0, H, 4.35], [1, 0, 0], [0, -1, 0]], [[W, H, 0], [W, H, 4.4], [-1, 0, 0], [0, -1, 0]],
  ]) crease(s, a, b, 0.25, sp, n, 0.12);

  // ---------- 빛 ----------
  const view = VIEWS[v] || VIEWS.V1;
  const inBath = v === 'V6' || v === 'C8';
  if (exp) return s;
  if (lit) {
    s.add(new THREE.HemisphereLight(0xdfe6f0, 0x6a5a40, 0.3));
    // 천장 LED: 아래로 퍼지는 빛 + 천장을 조금 밝히는 보조광
    const ceil = (x, z, power, fill) => {
      const sp = new THREE.SpotLight(0xeef3ff, power, 0, 1.25, 0.9, 1.6);
      sp.position.set(x, H - 0.06, z); sp.target.position.set(x, 0, z);
      sp.userData.tag = 'ceil'; sp.castShadow = true; sp.shadow.mapSize.set(1024, 1024); sp.shadow.bias = -0.0015;
      s.add(sp, sp.target);
      if (!inBath) {
        const f = new THREE.PointLight(0xeef3ff, fill, 0, 2.0);
        f.userData.tag = 'fill'; f.position.set(x, H - 0.5, z);
        s.add(f);
      }
    };
    ceil(2.05, 5.2, 7, 1.2);
    ceil(1.65, 2.2, 10, 1.8);
    // 책상 스탠드 (따뜻한 빛): 스탠드 머리에서 책상으로
    s.updateMatrixWorld(true);
    const lp = dk.localToWorld(dk.userData.lampHead.clone());
    const lt = dk.localToWorld(new THREE.Vector3(0.15, 0.73, 0.42));
    const l = new THREE.SpotLight(0xffc27a, 2.2, 0, 1.0, 0.8, 2.0);
    l.position.copy(lp); l.target.position.copy(lt);
    l.userData.tag = 'lamp'; l.castShadow = true; l.shadow.mapSize.set(512, 512); l.shadow.bias = -0.002;
    s.add(l, l.target);
    const lf = new THREE.PointLight(0xffc27a, 0.25, 0, 2.0);
    lf.userData.tag = 'lamp'; lf.position.copy(lp); s.add(lf);
  } else {
    s.add(new THREE.HemisphereLight(dawnK > 1.5 ? 0x9098a8 : dawn ? 0x5a6478 : 0x141a2a, dawnK > 1.5 ? 0x2a2620 : 0x050403, dawnK > 1.5 ? 0.5 : dawn ? 0.07 + 0.09 * dawnK : 0.07));
    // 초아의 손에 든 휴대폰 화면 빛: 카메라 조금 앞, 가슴 높이
    const cam = new THREE.Vector3(...view.pos), fwd = new THREE.Vector3(...view.look).sub(cam).setY(0).normalize();
    const p = new THREE.PointLight(0x9ab8ff, dawn ? 0.45 : 0.75, 0, 2.0);
    p.userData.tag = 'phone'; p.position.copy(cam).addScaledVector(fwd, 0.25).setY(view.pos[1] - 0.3);
    if (!v.startsWith('C') && v !== 'V5' && v !== 'V7G') s.add(p);
    if (dawn) {
      // 새벽: 창으로 들어오는 회청색 빛 (블라인드 살 그림자가 진다)
      const d = new THREE.DirectionalLight(dawnK > 1.5 ? 0xd8d0c4 : 0xa8b4cc, 1.3 * dawnK);
      d.position.set(1.2, 4.5, -7); d.target.position.set(1.9, 0.6, 2.5);
      d.userData.tag = 'dawn'; d.castShadow = true; d.shadow.mapSize.set(2048, 2048); d.shadow.bias = -0.0008;
      Object.assign(d.shadow.camera, { left: -6, right: 6, top: 6, bottom: -6, near: 1, far: 26 });
      s.add(d, d.target);
    }
  }
  if (inBath || state.allLights) {
    const bl = new THREE.PointLight(0xf4f6ff, 2.4, 0, 1.8);
    bl.position.set(0.65, 2.1, 5.8); bl.userData.tag = 'bath'; bl.castShadow = true; bl.shadow.mapSize.set(512, 512); bl.shadow.bias = -0.002;
    s.add(bl);
  }
  // 블라인드 틈으로 들어오는 가로등 (아래 길에서 위로 비춘다)
  if (!lit && dawnK < 0.5) {
    const sl = new THREE.SpotLight(0xffa850, 130, 13.5, 0.3, 0.4, 2);
    sl.position.set(0.6, -1.6, -6.0); sl.target.position.set(2.4, 1.7, 1.4);
    sl.userData.tag = 'window_street'; sl.castShadow = true; sl.shadow.mapSize.set(2048, 2048); sl.shadow.bias = -0.0005;
    sl.shadow.camera.near = 3; sl.shadow.camera.far = 12;
    s.add(sl, sl.target);
  }
  // 현관문 틈: 바깥 복도 센서등이 켜져 있다
  if (doorOpen > 0 || state.allLights) {
    // 복도 쪽 빛: 복도만 밝히는 약한 등 + 문틈으로 들어와 현관 바닥에 떨어지는 좁은 빛
    const hl = new THREE.PointLight(0xe8eeff, 3, 1.6, 1.6);
    hl.userData.tag = 'hall'; hl.position.set(2.3, 2.1, 8.3); s.add(hl);
    const hs = new THREE.SpotLight(0xe8eeff, 14, 4, 0.42, 0.5, 1.4);
    hs.position.set(3.1, 2.15, 8.1); hs.target.position.set(2.55, STEP, 6.3);
    hs.userData.tag = 'hall'; hs.castShadow = true; hs.shadow.mapSize.set(1024, 1024); hs.shadow.bias = -0.0008; hs.shadow.camera.near = 0.3;
    s.add(hs, hs.target);
  }
  return s;
}

// 현관문 밖 공용 복도 (문틈으로만 보인다)
function hallway() {
  const g = new THREE.Group();
  const paint = M({ map: TEX.steel([3, 2], [176, 178, 170]) });
  const z0 = D + T, z1 = D + 1.8;
  add(g, new THREE.PlaneGeometry(6, z1 - z0), M({ map: TEX.marble([6, 2]) }), [2.3, STEP, (z0 + z1) / 2], [-Math.PI / 2, 0, 0], { cast: false });
  add(g, new THREE.PlaneGeometry(6, z1 - z0), M({ color: 0xd8d8d2 }), [2.3, H + 0.1, (z0 + z1) / 2], [Math.PI / 2, 0, 0], { cast: false });
  bx(g, [-0.7, STEP, z1], [5.3, H + 0.1, z1 + 0.1], paint);
  bx(g, [-0.8, STEP, z0], [-0.7, H + 0.1, z1], paint);
  bx(g, [5.3, STEP, z0], [5.4, H + 0.1, z1], paint);
  // 맞은편 집 현관문
  rb(g, [3.3, STEP, z1 - 0.04], [4.25, 1.98, z1], MP({ map: TEX.steel([2, 2], [96, 90, 84]) }), 0.006);
  rb(g, [3.38, 0.9, z1 - 0.08], [3.46, 1.3, z1 - 0.04], MP({ color: 0x202024 }), 0.01);
  place(g, sensorLight(), [2.3, H + 0.1, 8.0], 'z+');
  return g;
}

// 서랍 속 사진 클로즈업: 따로 지은 작은 장면 (위에서 내려다본다)
export function drawerScene(side) {
  const s = new THREE.Scene();
  const inner = M({ color: 0xeeece6 });
  bx(s, [-0.2, -0.02, -0.17], [0.2, 0, 0.17], inner);
  for (const [a, b] of [[[-0.21, -0.02, -0.18], [-0.2, 0.1, 0.18]], [[0.2, -0.02, -0.18], [0.21, 0.1, 0.18]], [[-0.21, -0.02, -0.18], [0.21, 0.1, -0.17]], [[-0.21, -0.02, 0.17], [0.21, 0.1, 0.18]]]) bx(s, a, b, inner);
  // 사진 (15×10cm)
  const ph = add(s, new THREE.PlaneGeometry(0.15, 0.1), Object.assign(M({ map: TEX.dogPhoto(side) }), { name: 'PHOTO_DOG' }), [0.01, 0.0015, 0.01], [-Math.PI / 2, 0, 0.06], { cast: true });
  // 서랍 속 잡동사니: 고무줄, 볼펜, 포스트잇 묶음, USB, 동전
  add(s, new THREE.TorusGeometry(0.02, 0.0015, 4, 16), M({ color: 0xc8a060 }), [-0.13, 0.002, -0.1], [Math.PI / 2, 0, 0]);
  add(s, new THREE.TorusGeometry(0.018, 0.0015, 4, 16), M({ color: 0xd04040 }), [-0.115, 0.002, -0.085], [Math.PI / 2, 0, 0.4]);
  add(s, new THREE.CylinderGeometry(0.004, 0.004, 0.14, 6), MP({ color: 0x2040a0 }), [0.12, 0.005, -0.05], [Math.PI / 2, 0, 0.3]);
  rb(s, [0.1, 0, 0.08], [0.17, 0.012, 0.15], M({ color: 0x90d0f0 }), 0.002);
  rb(s, [-0.17, 0, 0.06], [-0.12, 0.008, 0.08], MP({ color: 0x3a3a3e }), 0.003);
  for (const [x, z] of [[-0.06, 0.12], [-0.04, 0.13]]) add(s, new THREE.CylinderGeometry(0.012, 0.012, 0.002, 12), MP({ color: 0xb8a070, shininess: 80 }), [x, 0.001, z]);
  s.add(new THREE.HemisphereLight(0xfff4e0, 0x4a4030, 0.35));
  const l = new THREE.SpotLight(0xffd8a0, 1.6, 0, 0.8, 0.7, 1.5);
  l.position.set(0.15, 0.5, 0.25); l.target.position.set(0, 0, 0); l.castShadow = true; l.shadow.mapSize.set(512, 512);
  s.add(l, l.target);
  s.background = new THREE.Color(0x000000);
  return s;
}

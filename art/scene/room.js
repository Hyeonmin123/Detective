// 언니의 원룸 (방_설계.md 3장의 평면도)
// 좌표: x 0(왼쪽 벽)~3.3(오른쪽 벽), z 0(창 벽)~7.0(현관문 벽), y 0 = 방 바닥, 천장 2.3
import * as THREE from 'three';
import { TEX, M, MP, Mshade } from './ps1.js';
import { add, bx, rb, place, crease, blob } from './kit.js';
import {
  frontDoor, intercom, lightSwitch, breakerBox, ceilingLight, sensorLight, smokeDetector,
  shoeCabinet, fridge, kitchen, bathDoor, umbrella, sneaker, pump,
} from './props.js';

const W = 3.3, D = 7.0, H = 2.3, T = 0.1;   // 폭, 깊이, 천장 높이, 벽 두께
const STEP = -0.12;                         // 현관 타일 높이
const STEP_Z = 6.13;                        // 디딤판 앞 끝 (여기부터 타일)

export const VIEWS = {
  // 복도에서 현관문을 본다
  V1: { pos: [2.05, 1.5, 4.55], look: [2.35, 0.7, 7.0], fov: 64 },
};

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
  const s = new THREE.Scene();
  const lit = state.light === 'on';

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
  // 천장
  add(s, new THREE.PlaneGeometry(W, D), mCeil, [W / 2, H, D / 2], [Math.PI / 2, 0, 0], { cast: false });

  // ---------- 벽 ----------
  bx(s, [-T, STEP, 0], [0, H, 4.4], mWall);                  // 왼쪽 벽 (방)
  bx(s, [W, STEP, 0], [W + T, H, D], mWall);                 // 오른쪽 벽
  bx(s, [0, STEP, -T], [W, H, 0], mWall);                    // 창 벽 (창은 나중에)
  bx(s, [0, 0, 4.4 - T / 2], [1.4, H, 4.4 + T / 2], mWallB);  // 욕실 벽 (방 쪽)
  // 욕실 벽 (복도 쪽), 욕실 문 자리 z 5.1~5.8
  bx(s, [1.4 - T, STEP, 4.4], [1.4, H, 5.1], mWallB);
  bx(s, [1.4 - T, 2.0, 5.1], [1.4, H, 5.8], mWallB);
  bx(s, [1.4 - T, STEP, 5.8], [1.4, H, D], mWallB);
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
  place(s, frontDoor({ latch: state.latch, lit, y0: STEP }), [2.35, 0, D], 'z-');
  place(s, intercom({ on: state.intercom, lit }), [1.4, 1.46, 6.45], 'x+');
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
  place(s, fridge({ w: 0.5, d: 0.6, h: 1.28 }), [W, 0, 5.75], 'x-');

  // ---------- 욕실 문 ----------
  place(s, bathDoor(), [1.4, 0, 5.45], 'x+');

  // ---------- 천장 ----------
  place(s, ceilingLight(0.16, lit), [2.05, H, 5.2], 'z+');
  place(s, sensorLight(), [2.35, H, 6.55], 'z+');
  place(s, smokeDetector(), [2.55, H, 5.85], 'z+');
  place(s, ceilingLight(0.24, lit), [1.65, H, 2.2], 'z+');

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

  // ---------- 빛 ----------
  if (lit) {
    s.add(new THREE.HemisphereLight(0xdfe6f0, 0x6a5a40, 0.28));
    const c = new THREE.PointLight(0xeef3ff, 6.5, 0, 1.8);
    c.position.set(2.05, 2.17, 5.2); c.castShadow = true;
    c.shadow.mapSize.set(1024, 1024); c.shadow.bias = -0.002; c.shadow.radius = 2;
    s.add(c);
    const r = new THREE.PointLight(0xeef3ff, 7, 0, 1.6);
    r.position.set(1.65, 2.15, 2.2);
    s.add(r);
  } else {
    s.add(new THREE.HemisphereLight(0x141a2a, 0x050403, 0.07));
    // 초아의 손에 든 휴대폰 화면 빛
    const p = new THREE.PointLight(0x9ab8ff, 0.75, 0, 2.0);
    p.position.set(2.15, 1.15, 4.75); p.castShadow = true;
    p.shadow.mapSize.set(512, 512); p.shadow.bias = -0.002;
    s.add(p);
  }
  return s;
}

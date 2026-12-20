// 언니의 원룸 (방_설계.md 3장의 평면도)
// 좌표: x 0(왼쪽 벽)~3.3(오른쪽 벽), z 0(창 벽)~7.0(현관문 벽), y 0 = 방 바닥, 천장 2.3
import * as THREE from 'three';
import { TEX, M, Mglow, box, plane, cyl } from './ps1.js';

const W = 3.3, D = 7.0, H = 2.3, T = 0.1;   // 폭, 깊이, 천장 높이, 벽 두께
const STEP = -0.12;                         // 현관 타일 높이

export const VIEWS = {
  // 복도에서 현관문을 본다
  V1: { pos: [2.1, 1.52, 4.5], look: [2.4, 0.72, 7.0], fov: 62 },
};

export function build(state) {
  const s = new THREE.Scene();
  const lit = state.light === 'on';

  // ---------- 재질 ----------
  const mWall = M({ map: TEX.wall([4, 3]) });
  const mWallB = M({ map: TEX.wall([3, 3]) });
  const mJang = M({ map: TEX.jangpan([4, 8]) });
  const mTile = M({ map: TEX.tile([6, 3]) });
  const mCeil = M({ map: TEX.plain([226, 226, 222], 4) });
  const mDoor = M({ map: TEX.door() });
  const mFrame = M({ color: 0x55504a });
  const mWood = M({ map: TEX.wood([1, 2]) });
  const mWhite = M({ map: TEX.plain([214, 214, 208], 6) });
  const mDark = M({ color: 0x26262a });
  const mMetal = M({ color: 0x9a9a9c });
  const mTrim = M({ color: 0x8a6a44 });

  // ---------- 바닥 ----------
  plane(s, W, 4.4, mJang, [W / 2, 0, 2.2], [-Math.PI / 2, 0, 0]);
  plane(s, W - 1.4, 1.7, M({ map: TEX.jangpan([2, 3]) }), [1.4 + (W - 1.4) / 2, 0, 4.4 + 0.85], [-Math.PI / 2, 0, 0]);
  plane(s, W - 1.4, D - 6.1, mTile, [1.4 + (W - 1.4) / 2, STEP, 6.1 + 0.45], [-Math.PI / 2, 0, 0]);
  // 현관 턱 (나무 몰딩)
  box(s, [1.4, STEP, 6.08], [W, 0.0, 6.12], mTrim);
  // 천장
  plane(s, W, D, mCeil, [W / 2, H, D / 2], [Math.PI / 2, 0, 0]);

  // ---------- 벽 ----------
  box(s, [-T, STEP, 0], [0, H, 4.4], mWall);                 // 왼쪽 벽 (방)
  box(s, [W, STEP, 0], [W + T, H, D], mWall);                // 오른쪽 벽
  box(s, [0, STEP, -T], [W, H, 0], mWall);                   // 창 벽 (창은 나중에)
  box(s, [0, 0, 4.4 - T / 2], [1.4, H, 4.4 + T / 2], mWallB); // 욕실 벽 (방 쪽)
  // 욕실 벽 (복도 쪽), 욕실 문 자리 z 5.1~5.8
  box(s, [1.4 - T, STEP, 4.4], [1.4, H, 5.1], mWallB);
  box(s, [1.4 - T, 2.0, 5.1], [1.4, H, 5.8], mWallB);
  box(s, [1.4 - T, STEP, 5.8], [1.4, H, D], mWallB);
  // 욕실 문 (닫힘)
  box(s, [1.36, 0, 5.12], [1.39, 2.0, 5.78], mWhite);
  cyl(s, 0.025, 0.06, [1.42, 0.95, 5.7], mMetal, 6, [0, 0, Math.PI / 2]);
  // 현관문 벽, 문 자리 x 1.9~2.8
  box(s, [1.4, STEP, D], [1.9 - 0.06, H, D + T], mWall);
  box(s, [2.8 + 0.06, STEP, D], [W, H, D + T], mWall);
  box(s, [1.84, 2.04, D], [2.86, H, D + T], mWall);

  // ---------- 현관문 ----------
  box(s, [1.84, STEP, D - 0.06], [1.9, 2.04, D], mFrame);   // 문틀 왼쪽
  box(s, [2.8, STEP, D - 0.06], [2.86, 2.04, D], mFrame);   // 문틀 오른쪽
  box(s, [1.84, 1.98, D - 0.06], [2.86, 2.04, D], mFrame);  // 문틀 위
  box(s, [1.9, STEP, D - 0.04], [2.8, 1.98, D], mDoor);      // 문짝
  // 도어락 안쪽 몸통 (문 오른쪽, 손잡이 쪽)
  box(s, [2.56, 0.88, D - 0.09], [2.73, 1.3, D - 0.04], mDark);
  box(s, [2.58, 1.2, D - 0.095], [2.71, 1.27, D - 0.09], M({ color: 0x3a3a40 }));  // 배터리 덮개
  // 상태 표시등 (불을 끄면 이것만 희미하게 보인다)
  box(s, [2.63, 1.23, D - 0.1], [2.66, 1.245, D - 0.095], Mglow(0x3a7bff, lit ? 0.6 : 1.4), { cast: false });
  // 레버 손잡이
  box(s, [2.44, 1.0, D - 0.13], [2.64, 1.035, D - 0.1], mMetal);
  cyl(s, 0.025, 0.05, [2.62, 1.017, D - 0.11], mMetal, 6, [Math.PI / 2, 0, 0]);
  // 걸쇠 (안전고리): 문틀에 붙은 받침 + 문에 붙은 팔
  box(s, [2.8, 1.66, D - 0.08], [2.85, 1.76, D - 0.06], mMetal);
  if (state.latch === 'on') {
    box(s, [2.66, 1.69, D - 0.08], [2.82, 1.715, D - 0.06], mMetal);     // 받침에 걸려 있다
  } else {
    const arm = box(s, [2.7, 1.6, D - 0.075], [2.725, 1.74, D - 0.055], mMetal); // 늘어져 있다
    arm.rotation.z = 0.25;
  }
  box(s, [2.66, 1.66, D - 0.07], [2.71, 1.74, D - 0.04], mMetal);       // 문 쪽 고정쇠

  // ---------- 인터폰 (문 왼쪽 벽 = 욕실 벽의 복도 쪽 면) ----------
  box(s, [1.4, 1.34, 6.34], [1.43, 1.58, 6.58], mWhite);
  box(s, [1.43, 1.42, 6.37], [1.435, 1.54, 6.5], state.intercom ? Mglow(0x8aa0a8, 0.9) : M({ color: 0x101214 }), { cast: false });
  box(s, [1.43, 1.37, 6.52], [1.435, 1.39, 6.55], Mglow(0xff3030, lit ? 0.4 : 1.2), { cast: false });
  box(s, [1.43, 1.36, 6.37], [1.436, 1.39, 6.43], M({ color: 0x9a9a98 }));

  // ---------- 신발장 (현관 오른쪽) ----------
  box(s, [2.96, STEP, 6.12], [W, 2.1, 6.98], mWood);
  box(s, [2.955, STEP + 0.05, 6.545], [2.96, 2.05, 6.555], M({ color: 0x4a3420 }), { cast: false }); // 문 사이 선
  box(s, [2.94, 1.0, 6.5], [2.955, 1.12, 6.52], mMetal);
  box(s, [2.94, 1.0, 6.58], [2.955, 1.12, 6.6], mMetal);
  box(s, [2.955, STEP, 6.12], [2.96, STEP + 0.08, 6.98], M({ color: 0x4a3420 }));      // 걸레받이

  // ---------- 신발 (타일 위). 슬리퍼 자리는 비어 있다 ----------
  shoe(s, 2.62, 6.55, 0.02, 0xd8d8d4, 0x2c3e66, 'sneaker');   // 운동화
  shoe(s, 2.79, 6.55, -0.03, 0xd8d8d4, 0x2c3e66, 'sneaker');
  shoe(s, 2.12, 6.62, 0.05, 0x1a1a1c, 0x1a1a1c, 'pump');      // 구두
  shoe(s, 2.26, 6.62, -0.02, 0x1a1a1c, 0x1a1a1c, 'pump');
  // 슬리퍼가 늘 있던 자리 (턱 바로 앞): 타일이 조금 덜 바래 있다
  plane(s, 0.3, 0.26, M({ color: 0x9e9e9a }), [2.38, STEP + 0.002, 6.28], [-Math.PI / 2, 0, 0]);

  // ---------- 주방 (오른쪽): 싱크대, 냉장고 ----------
  box(s, [2.7, 0, 4.4], [W, 0.85, 5.5], mWhite);
  box(s, [2.68, 0.85, 4.4], [W, 0.89, 5.5], M({ color: 0xb8b8b4 }));
  box(s, [2.85, 1.55, 4.4], [W, 2.25, 5.5], mWhite);                    // 상부장
  box(s, [2.7, 0, 5.5], [W, 1.28, 6.08], M({ map: TEX.plain([230, 230, 226], 4) }));  // 소형 냉장고
  box(s, [2.69, 0.55, 5.54], [2.7, 1.2, 5.56], mMetal);                 // 손잡이
  // 냉장고 문의 사진 (자석)
  box(s, [2.695, 0.92, 5.72], [2.7, 1.06, 5.86], M({ color: 0xc9b48a }), { cast: false });
  box(s, [2.694, 0.94, 5.735], [2.696, 1.045, 5.845], M({ color: 0x7d93a8 }), { cast: false });
  box(s, [2.693, 0.945, 5.76], [2.694, 0.99, 5.78], M({ color: 0xd8b090 }), { cast: false });
  box(s, [2.693, 0.945, 5.8], [2.694, 0.98, 5.815], M({ color: 0xd8b090 }), { cast: false });
  box(s, [2.693, 0.942, 5.785], [2.694, 0.962, 5.8], M({ color: 0xe8e0d0 }), { cast: false });
  box(s, [2.69, 1.05, 5.78], [2.695, 1.07, 5.8], M({ color: 0xd04040 }), { cast: false });

  // ---------- 조명 기구 ----------
  cyl(s, 0.16, 0.03, [2.05, H - 0.015, 5.2], lit ? Mglow(0xf2f6ff, 1.2) : M({ color: 0xd8d8d8 }), 10);  // 복도 LED
  cyl(s, 0.1, 0.04, [2.35, H - 0.02, 6.55], M({ color: 0xe0e0e0 }), 8);                               // 현관 센서등 (꺼짐)
  cyl(s, 0.24, 0.03, [1.65, H - 0.015, 2.2], lit ? Mglow(0xf2f6ff, 1.2) : M({ color: 0xd8d8d8 }), 12); // 방 LED

  // ---------- 빛 ----------
  if (lit) {
    s.add(new THREE.HemisphereLight(0xdfe6f0, 0x6a5a40, 0.35));
    const c = new THREE.PointLight(0xeef3ff, 6.5, 0, 1.8);
    c.position.set(2.05, 2.15, 5.2); c.castShadow = true;
    c.shadow.mapSize.set(512, 512); c.shadow.bias = -0.002;
    s.add(c);
    const r = new THREE.PointLight(0xeef3ff, 7, 0, 1.6);
    r.position.set(1.65, 2.15, 2.2);
    s.add(r);
  } else {
    s.add(new THREE.HemisphereLight(0x141a2a, 0x050403, 0.12));
    // 초아의 손에 든 휴대폰 화면 빛
    const p = new THREE.PointLight(0x9ab8ff, 0.9, 0, 2.0);
    p.position.set(2.15, 1.15, 4.75); p.castShadow = true;
    p.shadow.mapSize.set(256, 256); p.shadow.bias = -0.002;
    s.add(p);
  }
  return s;
}

// 저폴리 신발 한 짝
function shoe(s, x, z, rot, upper, accent, kind) {
  const g = new THREE.Group();
  const sole = new THREE.Mesh(new THREE.BoxGeometry(0.095, 0.025, 0.26), M({ color: kind === 'sneaker' ? 0xf0f0ec : 0x111111 }));
  sole.position.y = 0.0125;
  g.add(sole);
  if (kind === 'sneaker') {
    const up = new THREE.Mesh(new THREE.BoxGeometry(0.085, 0.06, 0.2), M({ color: upper }));
    up.position.set(0, 0.055, 0.02); g.add(up);
    const toe = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.035, 0.06), M({ color: upper }));
    toe.position.set(0, 0.04, -0.1); g.add(toe);
    const stripe = new THREE.Mesh(new THREE.BoxGeometry(0.087, 0.02, 0.1), M({ color: accent }));
    stripe.position.set(0, 0.05, 0.02); g.add(stripe);
  } else {
    const up = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.04, 0.18), M({ color: upper }));
    up.position.set(0, 0.045, -0.02); g.add(up);
    const heel = new THREE.Mesh(new THREE.BoxGeometry(0.04, 0.06, 0.03), M({ color: accent }));
    heel.position.set(0, 0.03, 0.115); g.add(heel);
  }
  g.traverse(o => { if (o.isMesh) { o.castShadow = true; o.receiveShadow = true; } });
  g.position.set(x, STEP, z);
  g.rotation.y = rot;
  s.add(g);
}

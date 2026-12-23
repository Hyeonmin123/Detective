import { THREE, grp, lamp, M, speck, pane } from './kit2.js';
import { keep } from '../gltf.js';
import { ALL } from './props.js';
// 게임에서 꺼내 쓸 소품 모음: 물건마다 이름을 붙여 원점에 둔다
export function props() { const g = new THREE.Group(); for (const [n, f] of Object.entries(ALL)) g.add(keep(f(), n)); return g; }
// 확인용: 한 판에 늘어놓는다
const BIG = { Chair: 1, BoxClosed: 1, BoxOpen: 1, BoxSeven: 1, BoxSevenTaped: 1, Bat: 1, Coat0: 1, Blanket: 1, Rolls: 1, WallClock0: 2, WallClock1: 2, WallClock2: 2, WallClock3: 2, WallClock4: 2, WallClock5: 2 };
export function propSheet() {
  const g = new THREE.Group(); pane(g, [-3, 0, 3], [9, 0, 0], [0, 0, -6], M({ map: speck([120, 112, 104], 8) }), [0.5, 0.5]); let i = 0, j = 0, k = 0;
  for (const [n, f] of Object.entries(ALL)) { const o = f(), b = BIG[n]; const q = grp(g); q.add(o); if (b === 1) { q.position.set(-2.2 + j++ * 0.62, n === 'Coat0' ? 1.35 : 0, -1.3); } else if (b === 2) { o.position.set(-1.6 + k++ * 0.45, 0.45, -2.2); } else { q.position.set(-1.25 + (i % 9) * 0.27, 0, -0.45 + (i / 9 | 0) * 0.32); if (/Memo|MomNote|Tag$/.test(n)) o.rotation.x = -Math.PI / 2, o.position.y = 0.005; i++; } }
  lamp(g, 'hemi', [0, 5, 0], { color: 0xcfd6e2, target: 0x6a5a48, power: 1.4 }); lamp(g, 'spot', [1.2, 4, 3], { color: 0xfff0dc, power: 60, dist: 12, target: [0, 0, -0.5], angle: 0.8, shadow: true }); return g;
}

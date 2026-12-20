// 모델링 도구: 둥근 상자, 둥근 판, 회전체, 관, 그림자 데칼
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { TEX, Mshade } from './ps1.js';

const V2 = (p) => new THREE.Vector2(p[0], p[1]);
const V3 = (p) => new THREE.Vector3(p[0], p[1], p[2]);

export function add(parent, geo, mat, pos = [0, 0, 0], rot = [0, 0, 0], { cast = true, recv = true, scale } = {}) {
  const m = new THREE.Mesh(geo, mat);
  m.position.set(...pos); m.rotation.set(...rot);
  if (scale) m.scale.set(...scale);
  m.castShadow = cast; m.receiveShadow = recv;
  parent.add(m);
  return m;
}

// 각진 상자: 두 꼭짓점 a, b
export function bx(parent, a, b, mat, opt) {
  const g = new THREE.BoxGeometry(b[0] - a[0], b[1] - a[1], b[2] - a[2]);
  return add(parent, g, mat, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2], [0, 0, 0], opt);
}

// 모서리를 둥글린 상자: 두 꼭짓점 a, b, 반지름 r
export function rb(parent, a, b, mat, r = 0.01, seg = 2, opt) {
  const w = b[0] - a[0], h = b[1] - a[1], d = b[2] - a[2];
  const g = new RoundedBoxGeometry(w, h, d, seg, Math.max(0.0005, Math.min(r, w / 2 - 1e-4, h / 2 - 1e-4, d / 2 - 1e-4)));
  return add(parent, g, mat, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2], [0, 0, 0], opt);
}

// 모서리가 둥근 직사각형 (가운데 기준)
export function rrect(w, h, r, s = new THREE.Shape()) {
  const x = -w / 2, y = -h / 2;
  s.moveTo(x + r, y);
  s.lineTo(x + w - r, y); s.quadraticCurveTo(x + w, y, x + w, y + r);
  s.lineTo(x + w, y + h - r); s.quadraticCurveTo(x + w, y + h, x + w - r, y + h);
  s.lineTo(x + r, y + h); s.quadraticCurveTo(x, y + h, x, y + h - r);
  s.lineTo(x, y + r); s.quadraticCurveTo(x, y, x + r, y);
  return s;
}

// 둥근 판: 뒷면이 z=0이고 앞(+z)으로 두께만큼, 앞 모서리를 깎는다
export function slab(parent, w, h, depth, r, bevel, mat, pos, rot = [0, 0, 0], opt) {
  const g = new THREE.ExtrudeGeometry(rrect(w - bevel * 2, h - bevel * 2, Math.max(0.001, r - bevel)), {
    depth, bevelEnabled: bevel > 0, bevelThickness: bevel, bevelSize: bevel, bevelSegments: 2, curveSegments: 4,
  });
  g.translate(0, 0, bevel);
  return add(parent, g, mat, pos, rot, opt);
}

// 임의 모양 판
export function extrude(parent, shape, depth, bevel, mat, pos, rot = [0, 0, 0], opt, curveSegments = 6) {
  const g = new THREE.ExtrudeGeometry(shape, {
    depth, bevelEnabled: bevel > 0, bevelThickness: bevel, bevelSize: bevel * 0.7, bevelSegments: 2, curveSegments,
  });
  return add(parent, g, mat, pos, rot, opt);
}

// 회전체: pts = [[반지름, 높이], ...]
export function lathe(parent, pts, seg, mat, pos, rot, opt) {
  return add(parent, new THREE.LatheGeometry(pts.map(V2), seg), mat, pos, rot, opt);
}

// 관: 점들을 지나는 곡선
export function tube(parent, pts, r, mat, seg = 16, rseg = 6, opt, closed = false) {
  const c = new THREE.CatmullRomCurve3(pts.map(V3), closed, 'catmullrom', 0.3);
  return add(parent, new THREE.TubeGeometry(c, seg, r, rseg, closed), mat, [0, 0, 0], [0, 0, 0], opt);
}

// 원기둥 (y축)
export function cyl(parent, rt, rbot, h, seg, mat, pos, rot = [0, 0, 0], opt) {
  return add(parent, new THREE.CylinderGeometry(rt, rbot, h, seg), mat, pos, rot, opt);
}

export function sph(parent, r, mat, pos, scale = [1, 1, 1], ws = 10, hs = 8, opt) {
  return add(parent, new THREE.SphereGeometry(r, ws, hs), mat, pos, [0, 0, 0], { scale, ...opt });
}

// 벽에 붙이는 물건: 로컬 좌표(x = 보는 사람의 오른쪽, z = 벽에서 나오는 쪽)를 세계에 놓는다
// face: 'z+' (창 벽, z=0에서 방 쪽), 'z-' (현관문 벽), 'x+' (왼쪽 벽들), 'x-' (오른쪽 벽)
const FACE = { 'z+': 0, 'z-': Math.PI, 'x+': Math.PI / 2, 'x-': -Math.PI / 2 };
export function place(parent, obj, pos, face) {
  obj.position.set(...pos); obj.rotation.y = FACE[face];
  parent.add(obj);
  return obj;
}

// ---------- 그림자 데칼 (접지 그림자, 구석 그늘) ----------
let _blob, _strip;
// 바닥에 둥근 그림자
export function blob(parent, cx, cz, y, w, d, opacity = 0.5, ry = 0) {
  _blob ??= TEX.blob();
  const m = add(parent, new THREE.PlaneGeometry(w, d), Mshade(_blob, opacity), [cx, y + 0.002, cz], [-Math.PI / 2, 0, ry], { cast: false, recv: false });
  m.renderOrder = 1;
  return m;
}
// 구석 그늘: a→b 선을 따라 진하고, spread 방향으로 width만큼 옅어진다.
// n = 그늘이 붙는 면의 법선 (바닥이면 [0,1,0])
export function crease(parent, a, b, width, spread, n, opacity = 0.35) {
  _strip ??= TEX.strip();
  const A = V3(a), B = V3(b), S = V3(spread).normalize(), Nn = V3(n).normalize();
  const g = new THREE.PlaneGeometry(A.distanceTo(B), width);
  g.translate(0, -width / 2, 0);                // 위쪽 끝(진한 쪽)이 선 위
  const m = add(parent, g, Mshade(_strip, opacity), [0, 0, 0], [0, 0, 0], { cast: false, recv: false });
  let X = B.clone().sub(A).normalize();
  const Y = S.clone().negate();
  if (new THREE.Vector3().crossVectors(X, Y).dot(Nn) < 0) X.negate();
  m.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(X, Y, Nn));
  m.position.copy(A.clone().add(B).multiplyScalar(0.5)).addScaledVector(Nn, 0.002);
  m.renderOrder = 1;
  return m;
}

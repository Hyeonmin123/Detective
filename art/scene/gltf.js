// 만든 장면을 glb와 json으로 바꾸는 함수 (export.html과 se/export.html이 같이 쓴다)
import * as THREE from 'three';
import { GLTFExporter } from 'three/addons/exporters/GLTFExporter.js';

// ---------- 내보내기 전 손질 ----------
// 1) 텍스처 반복(repeat)을 UV에 굽는다 (glTF/Godot 쪽에서 반복 설정이 빠져도 같게 보이게)
// 2) 모든 재질을 MeshStandardMaterial로 바꾼다 (Lambert/Phong은 glTF에 그대로 안 들어간다)
// 3) 알파맵 데칼(그늘)은 알파 채널이 있는 텍스처로 바꾼다
const alphaCache = new Map();
function alphaTex(t) {
  if (alphaCache.has(t)) return alphaCache.get(t);
  const src = t.image, c = document.createElement('canvas');
  c.width = src.width; c.height = src.height;
  const g = c.getContext('2d'); g.drawImage(src, 0, 0);
  const d = g.getImageData(0, 0, c.width, c.height);
  for (let i = 0; i < d.data.length; i += 4) { const a = d.data[i + 1]; d.data[i] = d.data[i + 1] = d.data[i + 2] = 255; d.data[i + 3] = a; }
  g.putImageData(d, 0, 0);
  const nt = new THREE.CanvasTexture(c); nt.colorSpace = THREE.SRGBColorSpace; nt.flipY = t.flipY;
  alphaCache.set(t, nt); return nt;
}
function toStandard(m) {
  const sm = new THREE.MeshStandardMaterial({
    name: m.name || '', color: m.color ? m.color.clone() : new THREE.Color(1, 1, 1),
    map: m.map || null, emissive: m.emissive ? m.emissive.clone() : new THREE.Color(0),
    emissiveMap: m.emissiveMap || null, emissiveIntensity: m.emissiveIntensity ?? 1,
    transparent: m.transparent, opacity: m.opacity, side: m.side, metalness: 0,
    roughness: m.isMeshPhongMaterial ? Math.min(1, Math.sqrt(2 / ((m.shininess || 30) + 2)) * 1.6) : 1,
    alphaTest: m.alphaTest || 0,
  });
  if (m.alphaMap) { sm.map = alphaTex(m.alphaMap); sm.transparent = true; }
  if (m.isMeshBasicMaterial) {
    // 빛을 받지 않는 재질(하늘, 간판, 창밖 건물): unlit로 내보낸다
    const b = new THREE.MeshBasicMaterial({ name: m.name || '', color: sm.color, map: sm.map, transparent: m.transparent, opacity: m.opacity, side: m.side });
    return b;
  }
  return sm;
}
export function prepare(root) {
  root.updateMatrixWorld(true);
  const lights = [];
  root.traverse(o => { if (o.isLight) lights.push(o); });
  for (const l of lights) l.parent.remove(l);
  const matCache = new Map();
  root.traverse(o => {
    if (!o.isMesh) return;
    const m = o.material;
    const tex = m.map || m.emissiveMap || m.alphaMap;
    if (tex && (tex.repeat.x !== 1 || tex.repeat.y !== 1 || tex.offset.x || tex.offset.y)) {
      const geo = o.geometry.clone(), uv = geo.attributes.uv;
      if (uv) {
        for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * tex.repeat.x + tex.offset.x, uv.getY(i) * tex.repeat.y + tex.offset.y);
        uv.needsUpdate = true;
      }
      o.geometry = geo;
    }
    if (!matCache.has(m)) matCache.set(m, toStandard(m));
    o.material = matCache.get(m);
  });
  // 반복을 구웠으니 텍스처 쪽 반복은 지운다 (UV가 0..1 밖으로 나가면 Godot에서 repeat로 감는다)
  root.traverse(o => {
    if (!o.isMesh) return;
    for (const t of [o.material.map, o.material.emissiveMap]) if (t) { t.repeat.set(1, 1); t.offset.set(0, 0); t.wrapS = t.wrapT = THREE.RepeatWrapping; }
  });
  return lights;
}

// 빛을 Godot가 읽을 숫자로
export function lightData(l, extraTag) {
  l.updateMatrixWorld(true);
  const p = new THREE.Vector3(); l.getWorldPosition(p);
  const d = { type: l.isSpotLight ? 'spot' : l.isDirectionalLight ? 'dir' : l.isHemisphereLight ? 'hemi' : 'omni',
    tag: l.userData.tag || extraTag || '', color: '#' + l.color.getHexString(), energy: l.intensity,
    pos: p.toArray().map(v => +v.toFixed(4)), shadow: !!l.castShadow };
  if (l.isHemisphereLight) d.ground = '#' + l.groundColor.getHexString();
  if (l.distance !== undefined) d.range = l.distance;
  if (l.decay !== undefined) d.decay = l.decay;
  if (l.isSpotLight) { d.angle = l.angle; d.penumbra = l.penumbra; }
  if (l.target) { l.target.updateMatrixWorld(true); const t = new THREE.Vector3(); l.target.getWorldPosition(t); d.target = t.toArray().map(v => +v.toFixed(4)); }
  return d;
}
export function collectLights(scene, extraTag) {
  scene.updateMatrixWorld(true);
  const res = [];
  scene.traverse(o => { if (o.isLight && o.userData.tag !== 'phone') res.push(lightData(o, extraTag)); });
  return res;
}

export async function glb(root) {
  const ex = new GLTFExporter();
  const buf = await ex.parseAsync(root, { binary: true, onlyVisible: true, maxTextureSize: 2048 });
  return btoa(Array.from(new Uint8Array(buf), c => String.fromCharCode(c)).join(''));
}
// glb 안의 텍스처와 같은 방향이 되게 위아래를 뒤집어 저장한다
export const png = t => {
  const c = document.createElement('canvas'); c.width = t.image.width; c.height = t.image.height;
  const g = c.getContext('2d'); if (t.flipY !== false) { g.translate(0, c.height); g.scale(1, -1); }
  g.drawImage(t.image, 0, 0);
  return c.toDataURL('image/png').split(',')[1];
};

// 재질이 같은 조각을 한 덩어리로 합친다. keep()으로 이름을 준 것과 숨겨 둔 것은 따로 남는다
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
export const keep = (o, name) => { o.name = name; o.userData.keep = true; return o; };
export function merge(root) {
  root.updateMatrixWorld(true);
  const out = new THREE.Group(); out.name = root.name; const nodes = new Map([[root, out]]), bins = new Map(), mats = new Map();
  const sig = (m) => [m.type, m.color?.getHexString(), m.map?.source.uuid, m.map && [m.map.repeat.x, m.map.repeat.y, m.map.offset.x, m.map.offset.y].join(), m.alphaMap?.source.uuid, m.emissive?.getHexString(), m.emissiveIntensity, m.emissiveMap?.source.uuid, m.transparent, m.opacity, m.side, m.shininess, m.alphaTest, m.name].join('|');
  const walk = (o, own) => {
    let k = own;
    if (o !== root && (o.userData.keep || !o.visible)) {
      const n = new THREE.Group(); n.name = (o.name || 'x') + (o.visible ? '' : '__hide'); const p = nodes.get(own); p.add(n);
      const m = new THREE.Matrix4().copy(own.matrixWorld).invert().multiply(o.matrixWorld); m.decompose(n.position, n.quaternion, n.scale); nodes.set(o, n); k = o;
    }
    if (o.isLight) { const l = o.clone(); l.userData = o.userData; const m = new THREE.Matrix4().copy(k.matrixWorld).invert().multiply(o.matrixWorld); l.position.setFromMatrixPosition(m); if (o.target) { const t = new THREE.Object3D(); t.position.setFromMatrixPosition(new THREE.Matrix4().copy(k.matrixWorld).invert().multiply(o.target.matrixWorld)); l.target = t; nodes.get(k).add(t); } nodes.get(k).add(l); }
    if (o.isMesh) {
      const s = sig(o.material); if (!mats.has(s)) mats.set(s, o.material);
      let q = o, ch = ''; while (q && q !== k) { if (q.userData.chunk) { ch = q.userData.chunk; break; } q = q.parent; }
      const id = nodes.get(k).uuid + s + ch; if (!bins.has(id)) bins.set(id, { own: k, mat: mats.get(s), list: [] });
      let g = o.geometry.clone(); for (const a of Object.keys(g.attributes)) if (!['position', 'normal', 'uv'].includes(a)) g.deleteAttribute(a); g.morphAttributes = {};
      if (!g.attributes.uv) g.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(g.attributes.position.count * 2), 2));
      if (!g.index) g.setIndex([...Array(g.attributes.position.count).keys()]);
      const m = new THREE.Matrix4().copy(k.matrixWorld).invert().multiply(o.matrixWorld); g.applyMatrix4(m);
      if (m.determinant() < 0) { const ix = g.index.array; for (let i = 0; i < ix.length; i += 3) { const t = ix[i]; ix[i] = ix[i + 1]; ix[i + 1] = t; } }
      g.clearGroups(); bins.get(id).list.push(g);
    }
    for (const c of o.children) if (!c.isLight || true) walk(c, k);
  };
  walk(root, root);
  for (const b of bins.values()) { const m = new THREE.Mesh(b.list.length > 1 ? mergeGeometries(b.list) : b.list[0], b.mat); nodes.get(b.own).add(m); }
  return out;
}

// 겹친 면 떼어 놓기: 같은 자리에 같은 쪽을 보는 면이 둘이면 움직일 때 깜빡인다. 작은 쪽(또는 위에 붙은 쪽)을 앞으로 GAP만큼씩 민다
const GAP = 0.003, TIE = 0.0012;
const clipArea = (A, B) => {      // 두 삼각형이 겹치는 넓이 (평면 좌표)
  const sg = Math.sign((B[2] - B[0]) * (B[5] - B[1]) - (B[3] - B[1]) * (B[4] - B[0])); let P = [[A[0], A[1]], [A[2], A[3]], [A[4], A[5]]];
  for (let e = 0; e < 3 && P.length; e++) { const ax = B[e * 2], ay = B[e * 2 + 1], f = (e + 1) % 3, ex = B[f * 2] - ax, ey = B[f * 2 + 1] - ay, s = (p) => sg * (ex * (p[1] - ay) - ey * (p[0] - ax)), Q = []; for (let i = 0; i < P.length; i++) { const a = P[i], b = P[(i + 1) % P.length], u = s(a), v = s(b); if (u >= 0) Q.push(a); if ((u > 0 && v < 0) || (u < 0 && v > 0)) { const t = u / (u - v); Q.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]); } } P = Q; }
  let r = 0; for (let i = 1; i + 1 < P.length; i++) r += (P[i][0] - P[0][0]) * (P[i + 1][1] - P[0][1]) - (P[i][1] - P[0][1]) * (P[i + 1][0] - P[0][0]); return Math.abs(r) / 2;
};
export function unfight(root) {
  root.updateMatrixWorld(true); const objs = [], tris = new Map(), patches = new Map(), pid = [];
  root.traverseVisible(o => { if (o.isMesh && !/^(SKY|SUN|FAR)/.test(o.material.name || '')) objs.push(o); });
  const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), n = new THREE.Vector3(), u = new THREE.Vector3();
  objs.forEach((o, oi) => {
    const p = o.geometry.attributes.position, ix = o.geometry.index?.array, N = ix ? ix.length : p.count, neg = o.matrixWorld.determinant() < 0;
    for (let i = 0; i < N; i += 3) {
      const g = (k) => ix ? ix[i + k] : i + k; a.fromBufferAttribute(p, g(0)).applyMatrix4(o.matrixWorld); b.fromBufferAttribute(p, g(1)).applyMatrix4(o.matrixWorld); c.fromBufferAttribute(p, g(2)).applyMatrix4(o.matrixWorld);
      n.subVectors(b, a).cross(u.subVectors(c, a)); const ar = n.length() / 2; if (ar < 0.0004) continue; n.divideScalar(ar * 2 * (neg ? -1 : 1));
      for (const s of o.material.side === THREE.DoubleSide ? [1, -1] : o.material.side === THREE.BackSide ? [-1] : [1]) {
        const nx = n.x * s, ny = n.y * s, nz = n.z * s, kn = [nx, ny, nz].map(v => Math.round(v * 40) + 0).join(), d = nx * a.x + ny * a.y + nz * a.z, m = Math.abs(nx) > Math.abs(ny) ? (Math.abs(nx) > Math.abs(nz) ? 0 : 2) : (Math.abs(ny) > Math.abs(nz) ? 1 : 2), pk = oi + '|' + kn + '|' + Math.round(d / 0.0005);
        let q = patches.get(pk); if (!q) { q = { i: pid.length, oi, n: [nx, ny, nz], d, ar: 0, sh: 0, tr: !!o.material.transparent }; patches.set(pk, q); pid.push(q); } q.ar += ar;
        const f = (v) => m === 0 ? [v.y, v.z] : m === 1 ? [v.x, v.z] : [v.x, v.y], P = [...f(a), ...f(b), ...f(c)]; if (!tris.has(kn)) tris.set(kn, []);
        tris.get(kn).push({ d, P, q: q.i, o: oi, x0: Math.min(P[0], P[2], P[4]), x1: Math.max(P[0], P[2], P[4]), y0: Math.min(P[1], P[3], P[5]), y1: Math.max(P[1], P[3], P[5]) });
      }
    }
  });
  const E = new Map();
  for (const L of tris.values()) {
    L.sort((x, y) => x.d - y.d);
    for (let i = 1; i < L.length; i++) for (let j = i - 1; j >= 0 && L[i].d - L[j].d < GAP * 1.5; j--) {
      const x = L[i], y = L[j]; if (x.o === y.o || x.x0 > y.x1 - 0.004 || y.x0 > x.x1 - 0.004 || x.y0 > y.y1 - 0.004 || y.y0 > x.y1 - 0.004) continue; const k = x.q < y.q ? x.q + '_' + y.q : y.q + '_' + x.q; if (E.has(k)) continue;
      const A = objs[x.o].material, B = objs[y.o].material; if (A === B && !A.map && !A.transparent) continue; if (clipArea(x.P, y.P) < 0.00015) continue;
      const p = pid[x.q], q = pid[y.q], tie = Math.abs(p.d - q.d) < TIE; let lo = q, hi = p; if (tie) { if (p.tr !== q.tr ? q.tr : p.ar > q.ar || (p.ar === q.ar && p.i < q.i)) { lo = p; hi = q; } } else if (hi.ar > lo.ar * 4 && !hi.tr) continue; E.set(k, [lo, hi]);
    }
  }
  for (let r = 0; r < 12; r++) { let ch = 0; for (const [lo, hi] of E.values()) { const w = lo.d + lo.sh + GAP - hi.d; if (w > hi.sh + 1e-6 && w < 0.03) { hi.sh = w; ch++; } } if (!ch) break; }
  const mv = new Map(); let cnt = 0; for (const q of pid) if (q.sh > 0) { cnt++; if (!mv.has(q.oi)) mv.set(q.oi, []); mv.get(q.oi).push(q); }
  for (const [oi, qs] of mv) {
    const o = objs[oi], g = o.geometry = o.geometry.clone(), p = g.attributes.position = g.attributes.position.clone(), inv = new THREE.Matrix4().copy(o.matrixWorld).invert(), P0 = [];
    for (let i = 0; i < p.count; i++) P0.push(new THREE.Vector3().fromBufferAttribute(p, i).applyMatrix4(o.matrixWorld));
    P0.forEach((v, i) => { const w = v.clone(); let hit = 0; for (const q of qs) if (Math.abs(q.n[0] * v.x + q.n[1] * v.y + q.n[2] * v.z - q.d) < 0.0007) { w.x += q.n[0] * q.sh; w.y += q.n[1] * q.sh; w.z += q.n[2] * q.sh; hit = 1; } if (hit) { w.applyMatrix4(inv); p.setXYZ(i, w.x, w.y, w.z); } });
  }
  return cnt;
}

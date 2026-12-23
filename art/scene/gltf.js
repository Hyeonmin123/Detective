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

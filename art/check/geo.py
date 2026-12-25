# 장소 모델 살피기: 겹쳐서 깜빡일 면(같은 자리에 같은 쪽을 보는 두 면)과, 걸어다니며 볼 때 뚫려 보이는 빈틈을 찾는다
# python geo.py fight 이름...      python geo.py hole 이름 걷는바닥.json [띄엄 m]
import json, struct, sys, os
import numpy as np
P = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'se', 'place')

def load(name, off=(0, 0, 0), skip=()):
    b = open(os.path.join(P, name + '.glb'), 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); base = 20 + n + 8
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; o = base + v.get('byteOffset', 0) + a.get('byteOffset', 0)
        t = {5123: np.uint16, 5125: np.uint32, 5126: np.float32, 5121: np.uint8}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        return np.frombuffer(b, t, a['count'] * c, o).reshape(-1, c) if c > 1 else np.frombuffer(b, t, a['count'], o)
    T, M, N = [], [], []; names = []; mats = j['materials']
    def walk(i, m, path):
        nd = j['nodes'][i]; nm = nd.get('name', '')
        if nm.endswith('__hide') or nm in skip: return
        l = np.eye(4)
        if 'matrix' in nd: l = np.array(nd['matrix']).reshape(4, 4).T
        else:
            x, y, z, w = nd.get('rotation', [0, 0, 0, 1]); s = nd.get('scale', [1, 1, 1])
            R = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
            l[:3, :3] = R * np.array(s); l[:3, 3] = nd.get('translation', [0, 0, 0])
        m = m @ l; path = path + ('/' + nm if nm else '')
        if 'mesh' in nd:
            for p in j['meshes'][nd['mesh']]['primitives']:
                v = acc(p['attributes']['POSITION']).astype(np.float64); v = v @ m[:3, :3].T + m[:3, 3]; ix = acc(p['indices']).reshape(-1, 3).astype(np.int64)
                if np.linalg.det(m[:3, :3]) < 0: ix = ix[:, ::-1]
                T.append(v[ix]); M.append(np.full(len(ix), p['material'])); names.append(path); N.append(np.full(len(ix), len(names) - 1))
        for c in nd.get('children', []): walk(c, m, path)
    for r in j['scenes'][0]['nodes']: walk(r, np.eye(4), '')
    return np.concatenate(T) + np.array(off), np.concatenate(M), np.concatenate(N), names, mats

def stand(floor, step):      # 설 수 있는 자리의 눈높이
    pts = {}
    for q in json.load(open(floor)):
        q = np.array(q)
        for i in range(1, len(q) - 1):
            a, b, c = q[0], q[i], q[i + 1]; n = max(1, int(max(np.linalg.norm(b - a), np.linalg.norm(c - a)) / step * 2))
            for u in range(n + 1):
                for v in range(n + 1 - u): p = a + (b - a) * u / n + (c - a) * v / n; pts.setdefault(tuple(np.round(p / [step, 1.0, step]).astype(int)), p)
    return np.array(list(pts.values())) + [0, 1.5, 0]

def fight(name):
    T, M, N, names, mats = load(name); tex = ['baseColorTexture' in m.get('pbrMetallicRoughness', {}) for m in mats]
    F, FB = T, np.array([not m.get('doubleSided', False) for m in mats])[M]; FS = np.array([3 if m.get('alphaMode', 'OPAQUE') == 'BLEND' else 0 for m in mats])[M]; OFF = -np.array(json.loads(os.environ.get('AT', '[0,0,0]')))
    clear = np.array([m.get('alphaMode', 'OPAQUE') != 'OPAQUE' or m.get('name', '').split('.')[0] in ('SKY', 'SUN', 'FAR') for m in mats])[M]
    e1, e2 = T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]; c = np.cross(e1, e2); A = np.linalg.norm(c, axis=1) / 2; ok = (A > 0.0015) & ~clear
    T, M, N, c, A = T[ok], M[ok], N[ok], c[ok], A[ok]; n = c / (2 * A[:, None]); d = (n * T[:, 0]).sum(1)
    key = np.concatenate([np.round(n, 2), np.round(d[:, None] / 0.004)], axis=1); out = []
    for sh in (0, 0.5):
        k = np.concatenate([np.round(n * 50), np.round(d[:, None] / 0.004 + sh)], axis=1).astype(np.int64); o = np.lexsort(k.T); k = k[o]; cut = np.flatnonzero(np.any(k[1:] != k[:-1], axis=1)) + 1
        for g in np.split(o, cut):
            if len(g) < 2: continue
            nn = n[g[0]]; ax = np.argmax(np.abs(nn)); uv = [i for i in range(3) if i != ax]; t = T[g][:, :, uv]; lo, hi = t.min(1), t.max(1)
            for i in range(len(g)):
                m = (np.minimum(hi[i], hi[i + 1:]) - np.maximum(lo[i], lo[i + 1:]) > 0.03).all(1) & (np.abs(d[g[i]] - d[g[i + 1:]]) < 0.0012)
                for q in np.flatnonzero(m) + i + 1:
                    if M[g[i]] == M[g[q]] and not tex[M[g[i]]]: continue      # 무늬 없는 같은 재질은 겹쳐도 표가 나지 않는다
                    # 겹친 상자 안의 점들이 두 삼각형에 다 드는가
                    a, b = np.maximum(lo[i], lo[q]), np.minimum(hi[i], hi[q]); s = (a + (b - a) * (np.stack(np.meshgrid(np.arange(9), np.arange(9)), -1).reshape(-1, 2) + 0.5) / 9)
                    def ins(tr, s):
                        r = np.ones(len(s)); p, w2 = tr[1] - tr[0], tr[2] - tr[0]; sg = np.sign(p[0] * w2[1] - p[1] * w2[0])
                        for w in range(3):
                            e = tr[(w + 1) % 3] - tr[w]; r = np.minimum(r, sg * (e[0] * (s[:, 1] - tr[w][1]) - e[1] * (s[:, 0] - tr[w][0])) / (np.linalg.norm(e) + 1e-9))
                        return r > 0.004
                    h = ins(t[i], s) & ins(t[q], s); ar = h.mean() * np.prod(b - a)
                    if ar > 0.004: P3 = np.zeros(3); P3[uv] = s[h].mean(0); P3[ax] = (d[g[i]] - (nn[uv] * P3[uv]).sum()) / nn[ax]; out.append((ar, tuple(np.round(P3, 2).tolist()), tuple(np.round(nn, 1).tolist()), names[N[g[i]]], names[N[g[q]]], mats[M[g[i]]].get('name', ''), mats[M[g[q]]].get('name', ''), tuple(nn.tolist())))
    # 사람이 서는 자리에서 정말 보이는 것만 남긴다 (WALK=걷는바닥.json)
    if os.environ.get('WALK') and out:
        import trimesh
        mesh = trimesh.Trimesh(F.reshape(-1, 3), np.arange(len(F) * 3).reshape(-1, 3), process=False); fn = np.cross(F[:, 1] - F[:, 0], F[:, 2] - F[:, 0]); E = stand(os.environ['WALK'], 1.0) + OFF; keep = []
        for x in out:
            p, nn = np.array(x[1]), np.array(x[7]); v = p - E; L = np.linalg.norm(v, axis=1); q = np.flatnonzero((L < 22) & ((v * nn).sum(1) < -0.12 * L)); q = q[np.argsort(L[q])][:60]
            if not len(q): continue
            tri, ray, loc = mesh.ray.intersects_id(E[q], v[q] / L[q][:, None], multiple_hits=True, return_locations=True, max_hits=6); far = np.linalg.norm(loc - E[q][ray], axis=1) < L[q][ray] - 0.02; front = ~(FB[tri] & ((fn[tri] * v[q][ray]).sum(1) > 0)) & (FS[tri] != 3); blk = np.zeros(len(q), bool); blk[ray[far & front]] = True
            if (~blk).any(): keep.append(x[:7] + (x[7], round(float(L[q][~blk].min()), 1)))
        out = keep
    seen = set(); out.sort(key=lambda x: -x[0]); r = []
    for x in out:
        k = tuple(np.round(np.array(x[1]) / 0.4)) + x[2]
        if k not in seen: seen.add(k); r.append(x)
    print(f'== {name}: 겹친 곳 {len(r)}'); [print('  %.3f㎡ 자리 %s 향 %s  %s | %s  (%s, %s) %s' % (x[:7] + ((x[8] if len(x) > 8 else ''),))) for x in r[:int(os.environ.get('TOP', 25))]]

def hole(name, floor, step=1.4, parts=None):
    import trimesh
    parts = parts or [[name, (0, 0, 0)]]; T, B, S = [], [], []; skip = tuple(x for x in os.environ.get('SKIP', '').split(',') if x)
    for nm, off in parts:
        t, M, N, names, mats = load(nm, off, skip); T.append(t); B.append(np.array([not m.get('doubleSided', False) for m in mats])[M]); S.append(np.array([{'SKY': 1, 'FAR': 2}.get(m.get('name', '').split('.')[0], 3 if m.get('alphaMode', 'OPAQUE') == 'BLEND' else 0) for m in mats])[M])
    T, B, S = np.concatenate(T), np.concatenate(B), np.concatenate(S); mesh = trimesh.Trimesh(T.reshape(-1, 3), np.arange(len(T) * 3).reshape(-1, 3), process=False); nrm = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
    E = stand(floor, step); az = np.radians(np.arange(0, 360, 5)); pt = np.radians([-70, -50, -35, -25, -17, -11, -7, -4, -2, 0] + ([12, 30, 55, 80] if os.environ.get('UP') else [])); D = np.array([[np.sin(a) * np.cos(p), np.sin(p), np.cos(a) * np.cos(p)] for p in pt for a in az])
    O = np.repeat(E, len(D), 0); R = np.tile(D, (len(E), 1)); alive = np.arange(len(O)); src = O.copy(); bad = []
    for it in range(14):
        tri, ray, loc = mesh.ray.intersects_id(src[alive], R[alive], multiple_hits=False, return_locations=True); hit = np.full(len(alive), -1); hit[ray] = tri; L = np.zeros((len(alive), 3)); L[ray] = loc
        miss = hit < 0; bad += list(alive[miss]); back = np.zeros(len(alive), bool); ok = ~miss
        back[ok] = (B[hit[ok]] & ((nrm[hit[ok]] * R[alive][ok]).sum(1) > 0)) | (S[hit[ok]] == 3); sky = ok & (S[np.maximum(hit, 0)] == 1) & ~back; bad += list(alive[sky & (R[alive][:, 1] < 0.02)]) if not os.environ.get('UP') else []
        src[alive[back]] = L[back] + R[alive[back]] * 0.004; alive = alive[back]
        if not len(alive): break
    bad = np.array(bad, int); print(f'== {name}: 선 자리 {len(E)}, 뚫려 보이는 데 {len(bad)} / {len(O)}'); 
    k = {}
    for i in bad: k.setdefault(i // len(D), []).append(i % len(D))
    for e, ds in sorted(k.items(), key=lambda x: -len(x[1]))[:int(os.environ.get('TOP', 14))]: q = ds[0]; print('  눈', np.round(E[e], 2), '개수', len(ds), '예: 방향(도)', [(round(np.degrees(np.arctan2(-D[x][0], -D[x][2]))), round(np.degrees(np.arcsin(D[x][1])))) for x in ds[:5]])
if __name__ == '__main__':
    if sys.argv[1] == 'fight': [fight(x) for x in sys.argv[2:]]
    else: hole(sys.argv[2], sys.argv[3], float(sys.argv[4]) if len(sys.argv) > 4 else 1.4, json.loads(os.environ['PARTS']) if 'PARTS' in os.environ else None)

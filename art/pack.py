# 모델 줄이기: python3 art/pack.py [원본 폴더 → 결과 폴더]   (기본: godot/se를 그 자리에서 고친다. pillow, numpy 필요)
#   모델을 다시 내보냈으면 꼭 돌린다. 이미 줄인 파일은 건너뛴다. 보이는 것은 그대로다
# - 그림: 사람은 긴 변 1024까지, 모두 WebP로. 그림은 glTF의 images가 아니라 맨 위 "x"에 적고 place.gd가 읽는다
#   (고도가 같은 그림을 한 번 더 푸는 것을 막는다)
# - 모양: 똑같은 꼭짓점은 합치고, 법선은 8비트, 무늬 자리는 16비트, 위치는 0.06mm에서 끊는다
# - 똑같은 덩어리는 한 번만 담는다. SHARE로 묶은 장소끼리는 <이름>.bin 하나를 함께 읽는다
import sys, os, io, json, struct, hashlib, collections
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'se')
SHARE = {'alley': ['alley_night', 'alley_day', 'alley_morning'], 'roof': ['roof_sunset', 'roof_dawn']}
N = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4, 'MAT4': 16}
T = {5120: 'i1', 5121: 'u1', 5123: '<u2', 5125: '<u4', 5126: '<f4'}


def read(f):
    b = open(f, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    return json.loads(b[20:20 + n]), b[28 + n:]


def cut(a, bits):
    k = float(1 << bits)
    return (np.round(a.astype('f8') * k) / k + 0.0).astype('<f4')


def picture(a):
    raw, side = a
    im = Image.open(io.BytesIO(raw))
    im = im.convert('RGBA' if 'A' in im.getbands() or 'transparency' in im.info else 'RGB')
    if im.mode == 'RGBA' and im.getextrema()[3] == (255, 255):
        im = im.convert('RGB')
    if max(im.size) > side:
        k = side / max(im.size)
        im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = []
    for o in ({'lossless': True, 'quality': 90}, {'quality': 92}):
        s = io.BytesIO()
        im.save(s, 'WEBP', method=5, exact=True, **o)
        out.append(s.getvalue())
    return out[0] if len(out[0]) < len(out[1]) * 1.6 else out[1]      # 글씨처럼 원본 그대로도 작은 것은 그대로 둔다


def pack(name, j, b, person, pics):
    """→ (json, [덩어리], 덩어리를 가리키는 자리들)"""
    views, blobs, index = [], [], {}

    def put(raw, stride=0, target=0):
        key = (hashlib.md5(raw).digest(), len(raw), stride, target)
        if key not in index:
            index[key] = len(views)
            v = {'buffer': 0, 'byteLength': len(raw)}
            if stride:
                v['byteStride'] = stride
            if target:
                v['target'] = target
            views.append(v)
            blobs.append(raw)
        return index[key]

    def raw_of(i):
        v = j['bufferViews'][i]
        return b[v.get('byteOffset', 0):][:v['byteLength']]

    def arr(i):
        a = j['accessors'][i]
        v = j['bufferViews'][a['bufferView']]
        c, t = N[a['type']], T[a['componentType']]
        o = v.get('byteOffset', 0) + a.get('byteOffset', 0)
        w = np.dtype(t).itemsize * c
        s = v.get('byteStride', w)
        if s != w:
            m = np.lib.stride_tricks.as_strided(np.frombuffer(b, 'u1', offset=o)[:], (a['count'], w), (s, 1))
            return np.frombuffer(m.tobytes(), t).reshape(-1, c)
        return np.frombuffer(b, t, a['count'] * c, o).reshape(-1, c)

    acc, acc_i = [], {}

    def add(a):
        k = json.dumps(a, sort_keys=True)
        if k not in acc_i:
            acc_i[k] = len(acc)
            acc.append(a)
        return acc_i[k]

    def keep(i, bits=None):                    # 자리만 옮긴다
        a = dict(j['accessors'][i])
        if a['componentType'] == 5126 and bits and 'bufferView' in a and 'sparse' not in a:
            m = cut(arr(i), bits)
            a['bufferView'] = put(m.tobytes())
            a.pop('byteOffset', None)
            if 'min' in a:
                a['min'], a['max'] = m.min(0).tolist(), m.max(0).tolist()
            return add(a)
        if 'bufferView' in a:
            v = j['bufferViews'][a['bufferView']]
            a['bufferView'] = put(raw_of(a['bufferView']), v.get('byteStride', 0))
        if 'sparse' in a:
            a['sparse'] = json.loads(json.dumps(a['sparse']))
            for q in ('indices', 'values'):
                a['sparse'][q]['bufferView'] = put(raw_of(a['sparse'][q]['bufferView']))
        return add(a)

    done = {}
    for m in j['meshes']:
        for p in m['primitives']:
            at = p['attributes']
            if 'JOINTS_0' in at or p.get('targets'):
                for k in at:
                    at[k] = keep(at[k], {'POSITION': 15, 'NORMAL': 10, 'TEXCOORD_0': 14, 'WEIGHTS_0': 14}.get(k))
                for t in p.get('targets', []):
                    for k in t:
                        t[k] = keep(t[k])
                p['indices'] = keep(p['indices'])
                continue
            key = json.dumps([at, p['indices']], sort_keys=True)
            if key not in done:
                assert set(at) <= {'POSITION', 'NORMAL', 'TEXCOORD_0'}, at
                pos = cut(arr(at['POSITION']), 14)
                tri = arr(p['indices']).reshape(-1, 3)
                ok = np.isfinite(pos).all(1)
                if not ok.all():                           # 자리가 없는 꼭짓점: 어차피 안 그려지는 면이라 버린다
                    print('  자리 없는 꼭짓점', name, m.get('name'), int((~ok).sum()), '/', len(ok))
                    tri = tri[ok[tri].all(1)]
                    pos = np.where(np.isfinite(pos), pos, 0).astype('<f4')
                    use = np.unique(tri)
                    pos[~ok] = pos[use[0]]
                nor = arr(at['NORMAL']).astype('f8')
                nor[~np.isfinite(nor).all(1)] = (0, 1, 0)      # 넓이가 없는 면
                nor = np.round(nor / np.maximum(np.linalg.norm(nor, axis=1, keepdims=True), 1e-9) * 127).astype('i1')
                cols = [pos.view('u1').reshape(len(pos), -1), nor.view('u1'), np.zeros((len(pos), 1), 'u1')]
                small = False
                if 'TEXCOORD_0' in at:
                    uv = np.nan_to_num(arr(at['TEXCOORD_0']), posinf=0, neginf=0)
                    small = uv.min() >= 0 and uv.max() <= 1
                    uv = np.round(uv.astype('f8') * 65535).astype('<u2') if small else cut(uv, 12)
                    cols.append(np.ascontiguousarray(uv).view('u1').reshape(len(pos), -1))
                all_ = np.ascontiguousarray(np.hstack(cols))
                rows = all_.view(np.dtype((np.void, all_.shape[1]))).ravel()
                _, first, inv = np.unique(rows, return_index=True, return_inverse=True)
                order = np.argsort(first)                  # 처음 나온 차례를 지킨다
                rank = np.empty_like(order)
                rank[order] = np.arange(len(order))
                sel = first[order]
                ix = rank[inv.ravel()][tri.ravel()]
                n = len(sel)
                pp = pos[sel]
                new = {'POSITION': add({'bufferView': put(pp.tobytes(), 0, 34962), 'componentType': 5126, 'count': n, 'type': 'VEC3', 'min': pp.min(0).tolist(), 'max': pp.max(0).tolist()}),
                       'NORMAL': add({'bufferView': put(all_[sel][:, 12:16].tobytes(), 4, 34962), 'componentType': 5120, 'normalized': True, 'count': n, 'type': 'VEC3'})}
                if 'TEXCOORD_0' in at:
                    q = {'bufferView': put(all_[sel][:, 16:].tobytes(), 0, 34962), 'componentType': 5123 if small else 5126, 'count': n, 'type': 'VEC2'}
                    if small:
                        q['normalized'] = True
                    new['TEXCOORD_0'] = add(q)
                wide = n > 65534
                done[key] = new, add({'bufferView': put(ix.astype('<u4' if wide else '<u2').tobytes(), 0, 34963), 'componentType': 5125 if wide else 5123, 'count': len(ix), 'type': 'SCALAR'})
            p['attributes'], p['indices'] = dict(done[key][0]), done[key][1]
    for s in j.get('skins', []):
        if 'inverseBindMatrices' in s:
            s['inverseBindMatrices'] = keep(s['inverseBindMatrices'])
    for n in j.get('animations', []):
        for s in n['samplers']:
            s['input'], s['output'] = keep(s['input']), keep(s['output'], 15)

    # 그림은 따로 적는다
    ims = [{'v': put(p)} for p in pics]
    mats = []
    for m in j['materials']:
        e = []
        for o, k in ((m.get('pbrMetallicRoughness', {}), 'baseColorTexture'), (m, 'emissiveTexture')):
            t = o.pop(k, None)
            e.append(-1 if t is None else j['textures'][t['index']]['source'])
            assert t is None or 'extensions' not in t, (name, t)
        mats.append(e)
        assert not any(k.endswith('Texture') for k in list(m) + list(m.get('pbrMetallicRoughness', {}))), (name, m)
    for k in ('images', 'textures', 'samplers'):
        j.pop(k, None)
    j['x'] = {'images': ims, 'mats': mats}
    j['accessors'], j['bufferViews'] = acc, views
    return j, blobs


def layout(j, blobs, shared, sname):
    """shared: {내용: 함께 쓰는 파일 안의 자리}"""
    out = bytearray()
    for v, r in zip(j['bufferViews'], blobs):
        if r in shared:
            v['buffer'], v['byteOffset'] = 1, shared[r]
        else:
            out += b'\0' * (-len(out) % 4)
            v['byteOffset'] = len(out)
            out += r
    for im in j['x']['images']:
        v = j['bufferViews'][im.pop('v')]
        im.update(b=v['buffer'], o=v['byteOffset'], n=v['byteLength'])
    out += b'\0' * (-len(out) % 4)
    j['buffers'] = [{'byteLength': len(out)}]
    if sname:
        j['buffers'].append({'byteLength': sname[1], 'uri': sname[0]})
    t = json.dumps(j, ensure_ascii=False, allow_nan=False, separators=(',', ':')).encode()
    t += b' ' * (-len(t) % 4)
    return struct.pack('<4sIIII', b'glTF', 2, 28 + len(t) + len(out), len(t), 0x4E4F534A) + t + struct.pack('<II', len(out), 0x004E4942) + bytes(out)


def main():
    src = sys.argv[1] if len(sys.argv) > 1 else ROOT
    dst = sys.argv[2] if len(sys.argv) > 2 else src
    todo = {}
    for d in ('place', 'people'):
        for f in sorted(os.listdir(os.path.join(src, d))):
            if f.endswith('.glb'):
                j, b = read(os.path.join(src, d, f))
                if 'x' not in j:
                    todo[d + '/' + f[:-4]] = (j, b)
    for g, names in SHARE.items():
        have = ['place/' + n in todo for n in names]
        if any(have) and not all(have):
            sys.exit('함께 다시 내보내야 합니다: ' + ', '.join(names))
    jobs = {}
    for n, (j, b) in todo.items():
        for im in j['images']:
            v = j['bufferViews'][im['bufferView']]
            jobs[b[v.get('byteOffset', 0):][:v['byteLength']]] = 1024 if n.startswith('people') else 8192      # 벽의 글씨는 읽어야 하니 줄이지 않는다
    with ProcessPoolExecutor() as ex:
        done = dict(zip(jobs, ex.map(picture, jobs.items(), chunksize=4)))
    res = {}
    for n, (j, b) in todo.items():
        pics = []
        for im in j['images']:
            v = j['bufferViews'][im['bufferView']]
            pics.append(done[b[v.get('byteOffset', 0):][:v['byteLength']]])
        res[n] = pack(n, j, b, n.startswith('people'), pics)
    in_group = {'place/' + n: g for g, ns in SHARE.items() for n in ns}
    shared = {}
    for g, ns in SHARE.items():
        if 'place/' + ns[0] not in res:
            continue
        cnt = collections.Counter(r for n in ns for r in set(res['place/' + n][1]))
        at, out = {}, bytearray()
        for n in ns:                               # 차례를 늘 같게
            for r in res['place/' + n][1]:
                if cnt[r] == len(ns) and r not in at:
                    out += b'\0' * (-len(out) % 4)
                    at[r] = len(out)
                    out += r
        out += b'\0' * (-len(out) % 4)
        open(os.path.join(dst, 'place', g + '.bin'), 'wb').write(out)
        shared[g] = at, (g + '.bin', len(out))
        print('%-22s %6d KB' % (g + '.bin', len(out) // 1000))
    for n, (j, blobs) in res.items():
        at, nm = shared.get(in_group.get(n), ({}, None))
        out = layout(j, blobs, at, nm)
        p = os.path.join(dst, n + '.glb')
        old = os.path.getsize(os.path.join(src, n + '.glb'))
        open(p, 'wb').write(out)
        print('%-22s %6d → %6d KB' % (n, old // 1000, len(out) // 1000))


if __name__ == '__main__':
    main()

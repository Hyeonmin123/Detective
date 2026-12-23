# 얼굴의 음영을 부드럽게 한다: 코 밑과 입 밑이 천장 불빛에 검게 뭉치지 않도록, 얼굴 살의 면 방향을 둥근 달걀꼴에 가깝게 바꾼다
# 쓰는 법: python3 se_soft.py 사람.glb ...   (제자리에서 고친다. se_make.py, se_isul.py, se_lord.py 다음에 한 번만 돌린다)
import sys,json,struct
import numpy as np
K=.82      # 귀(양옆 끝)는 제 모양대로 둔다. 앞에서 오는 빛을 받아야 까맣게 보이지 않는다
def run(path):
    d=bytearray(open(path,'rb').read()); n=struct.unpack_from('<I',d,12)[0]; J=json.loads(d[20:20+n]); base=20+n+8
    if J['asset'].get('extras',{}).get('soft'): print(path,'이미 했음'); return
    def acc(i):
        a=J['accessors'][i]; v=J['bufferViews'][a['bufferView']]; assert a['componentType']==5126 and 'byteStride' not in v
        return np.frombuffer(memoryview(d),np.float32,a['count']*3,base+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,3)
    done=[]; hit=[]
    for m in J['meshes']:
        for p in m['primitives']:
            name=J['materials'][p['material']]['name']
            if not name.endswith('_FACE'): continue
            P,N=acc(p['attributes']['POSITION']),acc(p['attributes']['NORMAL']); i=p['attributes']['NORMAL']
            if i in done: continue
            done.append(i); lo,hi=P.min(0),P.max(0); c=(lo+hi)/2; c[2]=lo[2]+(hi[2]-lo[2])*.35     # +z가 얼굴 앞
            r=np.maximum((hi-lo)/2,1e-4)*np.array([1.,1.35,1.]); e=(P-c)/r**2; e/=np.linalg.norm(e,axis=1,keepdims=True)
            t=np.clip((np.abs(P[:,:1]-c[0])/r[0]-.78)/.10,0,1); k=K*(1-t*t*(3-2*t)); q=N*(1-k)+e*k; q/=np.linalg.norm(q,axis=1,keepdims=True); N[:]=q.astype(np.float32); hit.append((name,len(P)))
    J['asset']['extras']={**J['asset'].get('extras',{}),'soft':1}; s=json.dumps(J,ensure_ascii=False,separators=(',',':')).encode(); s+=b' '*(-len(s)%4); b=bytes(d[20+n:])
    open(path,'wb').write(struct.pack('<4sII',b'glTF',2,20+len(s)+len(b))+struct.pack('<I4s',len(s),b'JSON')+s+b); print(path.split('/')[-1],hit)
for f in sys.argv[1:]: run(f)

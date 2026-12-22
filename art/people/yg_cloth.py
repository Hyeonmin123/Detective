# 염기준의 옷: 점퍼, 바지, 니트
from dg_rig import *
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree
SUIT=mat('점퍼',(0.098,0.092,0.058),0.62,0.1,0.4); SHIRT=mat('니트',(0.150,0.152,0.158),0.92,0.3,0.2)
bpy.context.view_layer.update()
# 정점마다 어느 부위인지
CAT={}
def cat(n):
    for k,v in (('finger','hand'),('metacarpal','hand'),('wrist','hand'),('upperarm','uarm'),('lowerarm','larm'),('upperleg','leg'),('lowerleg','leg'),('foot','foot'),('toe','foot'),('neck','neck'),('spine','tor'),('clavicle','tor'),('shoulder','tor'),('breast','tor'),('root','tor'),('pelvis','tor')):
        if n.startswith(k): return v
    return 'head'
acc={}
for n,ws in wt.items():
    c=cat(n)
    for i,w in ws: acc.setdefault(i,{}).setdefault(c,0); acc[i][c]+=w
for i,d in acc.items(): CAT[i]=max(d,key=d.get)
bf=[f for f,g in zip(F,G) if g=='body']
def adj(fs):
    a={}
    for f in fs:
        for k in range(len(f)): a.setdefault(f[k],set()).add(f[k-1]); a.setdefault(f[k-1],set()).add(f[k])
    return a
def smooth(P,a,it,lam=0.5,fix=()):
    ks=[k for k in a if k not in fix]
    for _ in range(it):
        Q={k:P[k]+lam*(np.mean([P[j] for j in a[k]],0)-P[k]) for k in ks}
        P.update(Q)
    return P
def normals(P,fs):
    N={k:np.zeros(3) for k in P}
    for f in fs:
        c=np.cross(P[f[2]]-P[f[0]],P[f[3 if len(f)>3 else 1]]-P[f[1]])
        for i in f: N[i]+=c
    return {k:v/(np.linalg.norm(v)+1e-9) for k,v in N.items()}
def garment(name,sel,ease,m,it=12,push=None):
    fs=[f for f in bf if all(sel(i) for i in f)]
    a=adj(fs); P={k:V[k].copy() for k in a}
    n0=normals(P,fs)
    P=smooth(P,a,it)
    n=normals(P,fs)
    # 몸 밖으로: 부드럽게 한 몸에서 여유만큼 띄우되 원래 몸보다 안쪽이면 더 민다
    for k in P:
        e=ease(k,V[k]); d=max(0,np.dot(V[k]-P[k],n[k])); P[k]=P[k]+n[k]*(e+d)
    P=smooth(P,a,4)
    ix=sorted(P); mp={i:k for k,i in enumerate(ix)}
    o=mesh(name,[P[i] for i in ix],[[mp[i] for i in f] for f in fs],m); o['src']=ix; weights(o)
    return o
Zb=lambda i:V[i][2]
neckz=J['neck01____head'][2]
def ramp(x,a,b): return min(1,max(0,(x-a)/(b-a)))
WAIST=1.0*S
def jk(i): return (CAT[i] in('tor','uarm','larm') or (CAT[i]=='neck' and Zb(i)<neckz+0.012)) and (Zb(i)>WAIST or CAT[i] in('uarm','larm'))
def jk_e(i,v):
    # 점퍼: 품이 넉넉하고 소매와 밑단에서 조여진다
    if CAT[i]=='uarm': return 0.026
    if CAT[i]=='larm': return 0.026-0.014*ramp(abs(v[0]),0.42,0.48)
    return 0.022+0.020*ramp(1.32-v[2],0,0.2)
JK=garment('재킷',jk,jk_e,SUIT)
# 점퍼 아랫단: 허리 고리를 엉덩이를 감싸는 고리로 늘려 내린다
hip=np.array([V[i] for i in CAT if CAT[i] in('tor','leg') and 0.80*S<V[i][2]<1.02*S and abs(V[i][0])<0.24 and i in set(x for f in bf for x in f)])
cx,cy=0,hip[:,1].mean()
def hull(th,z):
    d=np.array([math.cos(th),math.sin(th)]); q=hip[abs(hip[:,2]-z)<0.05]
    return ((q[:,:2]-[cx,cy])@d).max() if len(q) else 0
bm=bmesh.new(); bm.from_mesh(JK.data); dl=bm.verts.layers.deform.verify()
low=[e for e in bm.edges if e.is_boundary and max(v.co.z for v in e.verts)<WAIST+0.09 and max(abs(v.co.x) for v in e.verts)<0.26]
HEM=0.835*S; steps=6; z0=np.mean([v.co.z for e in low for v in e.verts])
cur=low
for s in range(1,steps+1):
    r=bmesh.ops.extrude_edge_only(bm,edges=cur); nv=[g for g in r['geom'] if isinstance(g,bmesh.types.BMVert)]; cur=[g for g in r['geom'] if isinstance(g,bmesh.types.BMEdge) and all(v in nv for v in g.verts)]
    z=z0+(HEM-z0)*s/steps
    for v in nv:
        th=math.atan2(v.co.y-cy,v.co.x-cx); r0=math.hypot(v.co.x-cx,v.co.y-cy)
        tgt=max(hull(th,max(z,0.86*S)),hull(th,min(z+0.05,1.0*S)))+(0.040 if s<steps-1 else 0.028 if s<steps else 0.016)
        rr=r0+(tgt-r0)*min(1,s/3.0); rr=max(rr,r0*0.98) if s<steps-1 else tgt
        v.co=(cx+rr*math.cos(th),cy+rr*math.sin(th),z)
ws=[v for v in bm.verts if WAIST-0.06<v.co.z<WAIST+0.10 and abs(v.co.x)<0.25]
for _ in range(8): bmesh.ops.smooth_vert(bm,verts=ws,factor=0.5,use_axis_x=True,use_axis_y=True,use_axis_z=True)
bmesh.ops.recalc_face_normals(bm,faces=bm.faces); bm.to_mesh(JK.data); bm.free()
JK.data.update()
# 새로 생긴 아랫단의 무게: 골반
nb=len(JK['src']); g=JK.vertex_groups.get('root') or JK.vertex_groups.new(name='root')
for q in JK.vertex_groups: q.remove(list(range(nb,len(JK.data.vertices))))
g.add(list(range(nb,len(JK.data.vertices))),1.0,'REPLACE')
# 바지
PANT=mat('바지',(0.026,0.026,0.028),0.88,0.2,0.3)
ank=0.075*S; kn=J['lowerleg01.L____head'][2]
def pt(i): return (CAT[i]=='leg' and Zb(i)>0.14) or (CAT[i]=='tor' and Zb(i)<1.03*S)
def pt_e(i,v): return 0.010+0.012*ramp(0.80-v[2],0,0.2)+0.007*ramp(kn-v[2],0,0.3)
PT=garment('바지',pt,pt_e,PANT,14)
# 셔츠 (V 사이로만 보인다)
SH=garment('셔츠',lambda i:(CAT[i]=='tor' and Zb(i)>0.98*S) or (CAT[i]=='neck' and Zb(i)<neckz+0.045),lambda i,v:0.008,SHIRT,8)

import os
import sys; sys.argv=[sys.argv[0]]+sys.argv[1:]
from dg_rig import *
import random
from mathutils.bvhtree import BVHTree
SPD=os.environ['OUT_DIR']+'/'
import fc1, fc2; from fc1 import W as FW,ids as FIDS,headmesh,eyeball,tex,O_
_rest=V.copy()
bpy.ops.wm.open_mainfile(filepath=SPD+'dg_sim.blend'); sc=bpy.context.scene
import dg_rig; dg_rig.sc=sc
O=bpy.data.objects; BODY,JK,PT,SH,EYES=O['몸'],O['재킷'],O['바지'],O['셔츠'],O['눈']
B=json.load(open(SPD+'dg_bones.json')); bh=lambda n:Vector(B[n][0]); bt=lambda n:Vector(B[n][1])
def bvh(o): return BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices],[list(p.vertices) for p in o.data.polygons])
for o in (JK,PT,SH,BODY):
    b=bmesh.new(); b.from_mesh(o.data)
    if o is JK: bmesh.ops.recalc_face_normals(b,faces=b.faces)
    b.to_mesh(o.data); b.free()
TJ,TB,TS=bvh(JK),bvh(BODY),bvh(SH)
BODY.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.66,.42,.30,1); SUIT=JK.data.materials[0]; PANT=PT.data.materials[0]; SHIRT=SH.data.materials[0]
def mt(n,*a,**k): return mat(n,*a,**k)
TIE=mt('넥타이',(0.05,0.012,0.016),0.55,0.3); LEA=mt('구두',(0.012,0.010,0.010),0.32); SOLE=mt('밑창',(0.02,0.018,0.016),0.8); BAG=mt('가방',(0.014,0.015,0.017),0.72,0.1); STR=mt('끈',(0.018,0.019,0.021),0.8); HAIR=mt('머리',(0.010,0.0085,0.008),0.62,0,0.35); METAL=mt('쇠',(0.35,0.35,0.36),0.35); METAL.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=1
FRAME=mt('안경테',(0.012,0.012,0.013),0.3); BUT=mt('단추',(0.03,0.028,0.026),0.4)
LENS=mt('안경알',(0.8,0.9,1.0),0.03); bs=LENS.node_tree.nodes['Principled BSDF']; bs.inputs['Alpha'].default_value=0.09
def grid(name,R,m,thick=0,close=False,sub=0):
    n=len(R[0]); vs=[p for r in R for p in r]; fs=[]
    for i in range(len(R)-1):
        for k in range(n if close else n-1): fs.append([i*n+k,i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k])
    o=mesh(name,vs,fs,m)
    if thick: q=o.modifiers.new('두께','SOLIDIFY'); q.thickness=thick; q.offset=0
    if sub: q=o.modifiers.new('곡','SUBSURF'); q.levels=q.render_levels=sub
    return o
def solid(o,t,off=-1): q=o.modifiers.new('두께','SOLIDIFY'); q.thickness=t; q.offset=off
def near(T,p,h):
    l,n,_,_=T.find_nearest(p); return l+n*h,n
# ---------- 머리: 처음 자세 → 지금 자세 ----------
src=list(BODY['src']); hv=[k for k,i in enumerate(src) if _rest[i][2]>J['head____head'][2]+0.06]
A0=np.array([_rest[src[k]] for k in hv]); A1=np.array([BODY.data.vertices[k].co for k in hv]); c0,c1=A0.mean(0),A1.mean(0)
U,_,Vt=np.linalg.svd((A0-c0).T@(A1-c1)); D=np.diag([1,1,np.sign(np.linalg.det(Vt.T@U.T))]); RH=Vt.T@D@U.T
HM=Matrix.Translation(Vector(c1))@Matrix(RH.tolist()).to_4x4()@Matrix.Translation(-Vector(c0))
# 새 얼굴: 얼굴형의 차이만큼 옮긴다
_p={i:k for k,i in enumerate(src)}; RM=Matrix(RH.tolist()); HX=np.array(FW)
for i,k in _p.items(): HX[i]=np.array(BODY.data.vertices[k].co)+RH@(FW[i]-_rest[i])
_cut=J['neck01____head'][2]-0.075; FK=[k for k in FIDS if all(_rest[i][2]>_cut and abs(_rest[i][0])<0.12 for i in F[k])]
FACEM=tex('얼굴피부',O_+'dg_face.png',.5,.4,.15); EYEM=tex('눈알',O_+'dg_eye.png',.08,.6)
HEAD=headmesh(HX,FK,FACEM); q_=HEAD.modifiers.new('곡','SUBSURF'); q_.levels=q_.render_levels=1
HX2=HX.copy(); _sm=fc2.smile(.5)
for i in _p: HX2[i]=HX[i]+RH@_sm[i]
HEADS=headmesh(HX2,FK,FACEM,'얼굴웃음'); q_=HEADS.modifiers.new('곡','SUBSURF'); q_.levels=q_.render_levels=1; HEADS.hide_render=True
_rest=np.array(FW)
bpy.data.objects.remove(EYES)
def onhead(o): o.data.transform(HM); o.data.update()
EL,ER=Vector(fc1.EL),Vector(fc1.ER); ez=EL.z
for n_,c_ in (('눈L',EL),('눈R',ER)):
    e_=eyeball(HM@c_,fc1.rl,EYEM,n_)
# ---------- 머리카락 ----------
hf=[f for f,g in zip(F,G) if g=='body' and all(_rest[i][2]>ez-0.10 for i in f)]
TH0=BVHTree.FromPolygons([Vector(v) for v in _rest],hf)
top=max(_rest[i][2] for f in hf for i in f); hc=Vector((0,np.mean([_rest[i][1] for f in hf for i in f if _rest[i][2]>ez+0.03]),ez+0.035))
def line(az):   # 앞=0, 옆=90, 뒤=180: 머리선 높이
    a=abs(az); P=[(0,.066),(28,.064),(48,.046),(62,.022),(72,-.012),(80,-.014),(86,.022),(104,.026),(116,-.004),(135,-.040),(180,-.058)]
    for (x0,y0),(x1,y1) in zip(P,P[1:]):
        if a<=x1: return ez+y0+(y1-y0)*(a-x0)/(x1-x0)
    return ez-.058
azm=lambda p: math.degrees(math.atan2(p.x-hc.x,-(p.y-hc.y)))
sc_f=[]
for f in hf:
    c=Vector(np.mean([_rest[i] for i in f],0))
    ear=abs(c.x)>0.074 and ez-0.05<c.z<ez+0.030 and 78<abs(azm(c))<112
    if c.z>line(azm(c)) and not ear: sc_f.append(f)
ix=sorted({i for f in sc_f for i in f}); mp={i:k for k,i in enumerate(ix)}
cap=mesh('머리밑',[_rest[i] for i in ix],[[mp[i] for i in f] for f in sc_f],HAIR)
for v in cap.data.vertices: v.co+=v.normal*0.004
onhead(cap)
rnd=random.Random(7); crown=Vector((0.012,hc.y+0.055,top-0.012))
ar=[]; 
for f in sc_f:
    p=[Vector(_rest[i]) for i in f]; ar.append((p[1]-p[0]).cross(p[2]-p[0]).length+(p[2]-p[0]).cross(p[-1]-p[0]).length)
hvv,hff=[],[]
def lock(root,n,L,W,lift,gx):
    p=root+n*0.003; pts=[p.copy()]; ns=[n.copy()]; seg=6; d=None
    for s in range(seg):
        t=(s+1)/seg; l,nn,_,_=TH0.find_nearest(p); out=(p-crown); flow=(out-nn*out.dot(nn))
        flow=flow.normalized() if flow.length>1e-4 else Vector((0,-1,0))
        front=max(0,-(p.y-hc.y)/0.09); topn=max(0,nn.z)
        want=flow+Vector((gx*(0.55 if topn>0.5 else 0.15),-0.35*topn*(1 if p.y<crown.y else 0),-0.25-0.5*t*(1-topn)))+Vector((rnd.uniform(-1,1),rnd.uniform(-1,1),rnd.uniform(-1,1)))*0.10
        want=want-nn*want.dot(nn)*(0.85 if not(front>0.6 and p.z<ez+0.085) else 0.3); want.normalize()
        d=want if d is None else (d*0.45+want*0.55).normalized()
        p=p+d*(L/seg); l,nn,_,_=TH0.find_nearest(p); h=lift*math.sin(min(1,t*1.15)*math.pi*0.62)+0.003; p=l+nn*max(h,0.004) if (p-l).length<0.03 else p
        pts.append(p.copy()); ns.append(nn.copy())
    k0=len(hvv)
    for i,(q,nn) in enumerate(zip(pts,ns)):
        tg=(pts[min(i+1,seg)]-pts[max(i-1,0)]).normalized(); sd=tg.cross(nn).normalized(); w=W*(0.75+0.5*math.sin(math.pi*min(1,i/seg*1.2)))*(1-(i/seg)**2.4)+0.0004
        hvv.extend([q-sd*w-nn*0.002,q+nn*w*0.35,q+sd*w-nn*0.002])
    for i in range(seg):
        a=k0+i*3; hff.extend([[a,a+1,a+4,a+3],[a+1,a+2,a+5,a+4]])
for _ in range(900):
    f=rnd.choices(sc_f,ar)[0]; w=[rnd.random() for _ in f]; w=[x/sum(w) for x in w]
    r=sum((Vector(_rest[i])*x for i,x in zip(f,w)),Vector()); _,n,_,_=TH0.find_nearest(r); a=abs(azm(r)); up=r.z-ez
    tp=min(1,max(0,(up-0.045)/0.045)); part=1 if r.x>-0.028 else -1     # 그의 오른쪽에 가르마
    if up<0.045 and a>60: L,lift,W=0.022+0.018*max(0,(up+0.05)/0.09),0.004+0.05*max(0,up),0.0042
    else: L,lift,W=0.045+0.030*tp,0.008+0.011*tp,0.0058
    if a<48 and up>0.040: L*=0.80        # 앞머리: 눈썹이 보일 만큼
    lock(r,n,L*rnd.uniform(0.8,1.15),W*rnd.uniform(0.75,1.2),lift*rnd.uniform(0.75,1.25),part*(0.9 if a<100 else 0.2))
for _ in range(170):   # 정수리: 가마에서 사방으로 덮는다
    a=rnd.uniform(0,2*math.pi); q_=crown+Vector((math.cos(a),math.sin(a),0))*rnd.uniform(0.0,0.040)+Vector((0,0,0.02)); r,n,_,_=TH0.find_nearest(q_)
    lock(r+n*0.002,n,rnd.uniform(0.050,0.075),0.0062*rnd.uniform(.8,1.2),0.013*rnd.uniform(.7,1.2),(1 if r.x>-0.028 else -1)*.5)
ho=mesh('머리카락',hvv,hff,HAIR); onhead(ho)
# ---------- 안경 ----------
def tube(name,P,r,m,cyc=False,res=6):
    c=bpy.data.curves.new(name,'CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=1; s=c.splines.new('POLY'); s.points.add(len(P)-1)
    for q,p in zip(s.points,P): q.co=(*p,1)
    s.use_cyclic_u=cyc; o=bpy.data.objects.new(name,c); sc.collection.objects.link(o); c.materials.append(m); return o
fy=min(TH0.ray_cast(Vector((x,-1,z)),Vector((0,1,0)))[0].y for x in (0.018,0.03,0.045) for z in (ez-0.012,ez,ez+0.012) )-0.006
gl=[]
for s in (1,-1):
    cx=0.0335*s; ring=[]
    for i in range(28):
        a=2*math.pi*i/28; ca,sa=math.cos(a),math.sin(a); e=0.42
        x=cx+0.0255*math.copysign(abs(ca)**e,ca); z=ez-0.002+0.0185*math.copysign(abs(sa)**e,sa)*(1 if sa>0 else 0.95)
        ring.append(Vector((x,fy+0.10*max(0,abs(x)-0.03)**1.0*1.2,z)))
    gl.append(tube('테',ring,0.0016,FRAME,True))
    ln=mesh('알',ring,[list(range(28))],LENS); onhead(ln)
    ear=max((Vector(_rest[i]) for f in hf for i in f if _rest[i][0]*s>0.06 and abs(_rest[i][2]-(ez+0.006))<0.012),key=lambda v:abs(v.x))
    h=Vector((0.0600*s,fy+0.004,ez+0.010)); gl.append(tube('다리',[Vector((0.0585*s,fy+0.004,ez+0.010)),Vector((0.0665*s,fy+0.010,ez+0.010)),Vector(((abs(ear.x)-0.004)*s,ear.y-0.012,ez+0.010)),Vector(((abs(ear.x)-0.006)*s,ear.y+0.004,ez+0.002)),Vector(((abs(ear.x)-0.010)*s,ear.y+0.012,ez-0.014))],0.0017,FRAME))
gl.append(tube('코걸이',[Vector((x,fy-0.001-0.002*(1-(x/0.009)**2),ez+0.004+0.0025*(1-(x/0.009)**2))) for x in (-.009,-.005,0,.005,.009)],0.0015,FRAME))
for o in gl: o.matrix_world=HM
# ---------- 셔츠 깃 ----------
n0,n1=bh('neck01'),bh('head'); ax=(n1-n0).normalized(); fr=Vector((0,-1,0)); fr=(fr-ax*fr.dot(ax)).normalized(); sd=ax.cross(fr).normalized()*-1
def nring(th,up,h):
    d=fr*math.cos(th)+sd*math.sin(th); o=n0+ax*up
    q=TB.ray_cast(o,d,0.2); r=(q[0]-o).length if q[0] else 0.06
    return o+d*(r+h),d
N=41; g0=math.radians(7); R1=[];R2=[]
for i in range(N):
    th=g0+(2*math.pi-2*g0)*i/(N-1); bk=(1-math.cos(th))/2; b=0.004+0.030*bk
    lo,d=nring(th,b-0.004,0.007); hi,_=nring(th,b+0.032,0.007); R1.append([lo,(lo+hi)/2+d*0.001,hi])
    L=0.036+0.022*(1-bk)**6; T=Vector((0,0,-1)); side=sd*math.copysign(1,math.sin(th))*(0.0 if bk>0.2 else 0.32*(1-bk))
    row=[hi]; 
    for u in (0.12,0.4,0.7,1.0):
        p=hi+d*(0.006+0.009*u)+(T+side).normalized()*L*u+Vector((0,0,0.002)); 
        l,n,_,_=TS.find_nearest(p); 
        if (p-l).dot(n)<0.007: p=l+n*0.008
        row.append(p)
    R2.append(row)
grid('깃대',R1,SHIRT,0.002); grid('셔츠깃',R2,SHIRT,0.0022)
# ---------- 넥타이 (조금 풀려 있다) ----------
kp=nring(0,0.004,0.014)[0]
def front(T,x,z,h): 
    q=T.ray_cast(Vector((x,-1,z)),Vector((0,1,0))); return q[0]+Vector((0,-h,0)) if q[0] else None
BTN=1.085; rows=[]; zt=kp.z-0.030; zb=BTN-0.03; tx0=kp.x
for i in range(16):
    t=i/15; z=zt+(zb-zt)*t; w=0.013+0.021*min(1,t*1.6); r=[]
    for u in (-1,-.5,0,.5,1):
        p=front(TS,tx0*(1-t)+w*u+0.006*math.sin(t*3),z,0.006+0.004*(1-u*u)) or Vector((w*u,-0.1,z)); r.append(p)
    rows.append(r)
grid('넥타이',rows,TIE,0.003)
kv=[]
for z,w,d in ((0.010,0.019,0.007),(0.004,0.0205,0.013),(-0.016,0.0165,0.013),(-0.032,0.0125,0.008)):
    c=kp+Vector((0,0,z)); q=front(TS,tx0,c.z,0) or c; c.y=min(c.y,q.y)
    kv.append([c+Vector((w*math.cos(a),-d*math.sin(a)-0.002,0)) for a in np.linspace(0,math.pi,9)])
grid('매듭',kv,TIE,0.002)
# ---------- 재킷 깃 ----------
b=bmesh.new(); b.from_mesh(JK.data); b.edges.ensure_lookup_table()
es=[e for e in b.edges if e.is_boundary and all(v.co.z>BTN-0.03 and abs(v.co.x)<0.2 for v in e.verts)]
nb={}
for e in es:
    x,y=[v.index for v in e.verts]; nb.setdefault(x,[]).append(y); nb.setdefault(y,[]).append(x)
co={v.index:v.co.copy() for v in b.verts}; b.free()
def loops(nb):
    seen=set(); out=[]
    for s in nb:
        if s in seen: continue
        l=[s]; seen.add(s); c=s
        while True:
            nx=[q for q in nb[c] if q not in seen]
            if not nx: break
            c=nx[0]; seen.add(c); l.append(c)
        out.append(l)
    return max(out,key=len)
lp=loops(nb); ap=min(range(len(lp)),key=lambda k:co[lp[k]].z); lp=lp[ap:]+lp[:ap]; P=[co[i] for i in lp]
def walk(P):   # 꼭짓점(단추)에서 목 뒤 가운데까지
    D=[0]
    for i in range(1,len(P)): D.append(D[-1]+(P[i]-P[i-1]).length)
    return D
for s in (1,-1):
    Q=P if s==1 else [P[0]]+P[:0:-1]; D=walk(Q); half=min(range(len(Q)//4,3*len(Q)//4+1),key=lambda k:abs(Q[k].x)-Q[k].y); tot=D[half]
    def at(u):
        x=u*tot; k=next((k for k in range(1,len(D)) if D[k]>=x),len(D)-1); f=(x-D[k-1])/max(1e-6,D[k]-D[k-1]); return Q[k-1].lerp(Q[k],f)
    Z=[at(k/50) for k in range(51)]     # 앞선을 곧고 매끈하게
    for _ in range(60): Z=[Z[0]]+[(Z[k-1]+2*Z[k]+Z[k+1])/4 for k in range(1,50)]+[Z[-1]]
    def at(u,Z=Z): x=min(max(u,0),1)*50; k=min(49,int(x)); return Z[k].lerp(Z[k+1],x-k)
    side=1 if at(0.4).x>0 else -1
    def cross(u): 
        p=at(u); t=(at(min(1,u+.05))-at(max(0,u-.05))).normalized(); _,n,_,_=TJ.find_nearest(p); 
        if n.dot(p-Vector((0,0.03,p.z)))<0: n=-n
        o=n.cross(t).normalized(); 
        if u<0.7 and o.x*side<0: o=-o
        if u>=0.7 and o.z>0: o=-o
        return p,t,n,o
    def strip(us,wf,hf,skew=0):
        R=[]
        for u in us:
            p,t,n,o=cross(u); r=[]
            for k in range(7):
                v=k/6; q=p+o*wf(u)*v+t*skew*v*v; l,nn,_,_=TJ.find_nearest(q)
                if nn.dot(n)<0: nn=-nn
                nn=n.lerp(nn,0.4).normalized(); h=hf(u,v); r.append(l+nn*h if k else p+n*h-o*0.005)
            R.append(r)
        return R
    NT=0.66
    lap=lambda u:0.004+0.080*min(1,u/NT/0.92)**0.85
    R=strip(np.linspace(0.015,NT,18),lap,lambda u,v:0.004+0.007*math.sin(math.pi*min(1,v*1.5+0.1))*(1-v*0.5),0.012)
    def even(R,it):
        for _ in range(it):
            C=[[q.copy() for q in r] for r in R]
            for i in range(1,len(R)-1):
                for k in range(len(R[0])): R[i][k]=(C[i-1][k]+2*C[i][k]+C[i+1][k])/4
            C=[[q.copy() for q in r] for r in R]
            for i in range(len(R)):
                for k in range(1,len(R[0])-1): R[i][k]=(C[i][k-1]+2*C[i][k]+C[i][k+1])/4
        for r in R:
            for k,q in enumerate(r):
                l,nn,_,_=TJ.find_nearest(q)
                if nn.dot(q-Vector((0,0.03,q.z)))<0: nn=-nn
                if (q-l).dot(nn)<0.004: r[k]=l+nn*0.0045
        return R
    R=even(R,5)
    grid('라펠',R,SUIT,0.003)
    def up(u): return 0.024*ramp2(u,0.70,0.9)
    def ramp2(x,a,b): x=min(1,max(0,(x-a)/(b-a))); return x*x*(3-2*x)
    R=[]
    for u in np.linspace(NT+0.012,1.0,14):
        p,t,n,o=cross(u); r=[]; z=up(u); w=0.052+0.012*ramp2(u,0.8,1)
        q0=p-n0; th=math.atan2(q0.dot(sd),q0.dot(fr)); bk=(1-math.cos(th))/2
        base=(p+Vector((0,0,z))-n*0.002).lerp(nring(th,0.012+0.028*bk,0.017)[0],ramp2(u,0.70,0.86)); dd=(fr*math.cos(th)+sd*math.sin(th)); o=o.lerp((dd*0.55+Vector((0,0,-0.85))).normalized(),ramp2(u,0.67,0.80)).normalized(); n=n.lerp(dd,ramp2(u,0.67,0.80)).normalized(); r.append(p-n*0.001+Vector((0,0,z*0.4))); r.append(base)
        for v in (0.1,0.3,0.55,0.8,1.0):
            q=base+o*w*v+n*0.012*math.sin(math.pi*min(1,v+0.12)); l,nn,_,_=TJ.find_nearest(q)
            if nn.dot(n)<0: nn=-nn
            if (q-l).dot(nn)<0.005: q=l+nn*0.006
            r.append(q)
        R.append(r)
    R=even(R,2)
    grid('윗깃',R,SUIT,0.003)
# 주머니 덮개, 가슴 주머니, 단추
def patch(name,c,w,h,tilt,off,m,th=0.003,dirv=None):
    R=[]
    for i in range(7):
        r=[]
        for k in range(4):
            u=(i/6-0.5)*w; v=(k/3-0.5)*h; x=c[0]+u*math.cos(tilt)-v*math.sin(tilt); z=c[1]+u*math.sin(tilt)+v*math.cos(tilt)
            q=TJ.ray_cast(Vector((x*1.6,-1,z)),(Vector((x,-0.02,z))-Vector((x*1.6,-1,z))).normalized())
            if not q[0]: q=TJ.find_nearest(Vector((x,-0.15,z)))
            r.append(q[0]+q[1]*(off if q[1].y<0 else -off))
        R.append(r)
    grid(name,R,m,th)
for s in (1,-1): patch('덮개',(0.125*s,0.945),0.13,0.048,0.05*s,0.004,SUIT)
patch('가슴주머니',(0.105,1.285),0.095,0.020,0.10,0.003,SUIT,0.002)
def disc(p,n,r,m,h=0.003):
    bpy.ops.mesh.primitive_cylinder_add(radius=r,depth=h,vertices=16,location=p,rotation=n.to_track_quat('Z','Y').to_euler()); o=bpy.context.object; o.data.materials.append(m); return o
for x,z in ((0.008,BTN),(0.012,BTN-0.095)):
    q=TJ.ray_cast(Vector((x,-1,z)),Vector((0,1,0)))
    if q[0]: n=q[1] if q[1].y<0 else -q[1]; disc(q[0]+n*0.005,n,0.010,BUT)
solid(JK,0.004); solid(PT,0.003)
# ---------- 소맷부리 ----------
for s in 'LR':
    a=bh('wrist.'+s); d=(bh('lowerarm02.'+s)-a).normalized(); x=d.orthogonal().normalized(); y=d.cross(x); R=[]
    for k in range(5):
        c=a+d*(-0.008+0.018*k); r=[]
        for i in range(20):
            t=2*math.pi*i/20; e=x*math.cos(t)+y*math.sin(t); q=TB.ray_cast(c,e,0.08); r.append(c+e*(((q[0]-c).length if q[0] else 0.03)+0.0055))
        R.append(r)
    grid('소매끝',R,SHIRT,0.002,True)
# ---------- 구두 ----------
toe={}
for s in 'LR':
    ids=[k for k,i in enumerate(src) if (_rest[i][0]>0)==(s=='L') and _rest[i][2]<0.09]
    Pn=np.array([BODY.data.vertices[k].co for k in ids]); a=Vector(B['foot.'+s][0]); 
    d=np.array([(0.22 if s=='L' else -0.22),-0.97]); d/=np.linalg.norm(d); e=np.array([-d[1],d[0]]); q=(Pn[:,:2]-[a.x,a.y]); u=q@d; w=q@e; lo,hi=u.min()-0.010,u.max()+0.020; mid=np.median(w); L=hi-lo
    zmin=Pn[:,2].min(); R=[]; So=[]; S2=[]
    W=[(0,.018),(.06,.029),(.2,.034),(.4,.036),(.62,.046),(.75,.047),(.87,.040),(.95,.029),(1,.012)]; H=[(0,.050),(.05,.075),(.2,.095),(.36,.090),(.5,.066),(.65,.050),(.8,.041),(.92,.034),(1,.018)]
    ip=lambda T,x:np.interp(x,[p[0] for p in T],[p[1] for p in T])
    ins=1 if s=='L' else -1
    for t in np.concatenate([np.linspace(0,1,22)]):
        c=lo+L*t; hw=ip(W,t); hh=ip(H,t); sh=mid+0.006*math.sin(t*3)*0; r=[]
        for a2 in np.linspace(0,math.pi,13):
            ca,sa=math.cos(a2),math.sin(a2); x2=hw*math.copysign(abs(ca)**0.75,ca); z2=0.016+(hh-0.016)*sa**(0.8 if t>0.4 else 0.6); p=np.array([a.x,a.y])+d*c+e*(sh+x2); r.append(Vector((p[0],p[1],z2)))
        R.append(r); y0=[]
        for z2,g in ((0.018,0.004),(0.013,0.005),(0.0 if t<0.3 or t>0.45 else 0.0,0.004)):
            for sg in (1,-1): p=np.array([a.x,a.y])+d*(c+(0.005 if t==1 else -0.004 if t==0 else 0))+e*(sh+sg*(hw+g)); y0.append(Vector((p[0],p[1],z2)))
        So.append([y0[0],y0[2],y0[4],y0[5],y0[3],y0[1]])
    grid('구두',R,LEA,0.002,False,1); o=grid('밑창',So,SOLE,0,True)
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.holes_fill(b,edges=[x for x in b.edges if x.is_boundary]); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free()
    for p in o.data.polygons: p.use_smooth=False
    for k in np.linspace(0.47,0.60,4):   # 끈
        c=lo+L*k; hh=ip(H,k)+0.003; tube('구두끈',[Vector((*(np.array([a.x,a.y])+d*(c+0.004*abs(z))+e*(mid+z*0.016)),hh-0.006*abs(z)**2)) for z in (-1,-.5,0,.5,1)],0.0018,SOLE)
# ---------- 노트북 가방 ----------
bc=Vector((-0.246,0.055,0.815)); yaw=math.radians(6)
def boxm(name,c,sz,m,bev,rot=(0,0,0),seg=3):
    bpy.ops.mesh.primitive_cube_add(size=1,location=c); o=bpy.context.object; o.name=name; o.scale=sz; o.rotation_euler=rot; bpy.ops.object.transform_apply(location=False,rotation=False,scale=True); q=o.modifiers.new('둥글','BEVEL'); q.width=bev; q.segments=seg; o.data.materials.append(m)
    for p in o.data.polygons: p.use_smooth=True
    return o
ro=(math.radians(0),math.radians(5),yaw); BM=Matrix.Translation(bc)@(Matrix.Rotation(yaw,4,'Z')@Matrix.Rotation(math.radians(5),4,'Y'))
boxm('가방',bc,(0.066,0.37,0.265),BAG,0.026,ro); boxm('앞주머니',BM@Vector((-0.036,0,-0.032)),(0.022,0.32,0.17),BAG,0.011,ro)
boxm('지퍼',BM@Vector((0,0,0.133)),(0.008,0.32,0.003),METAL,0.001,ro,1); tube('지퍼2',[BM@Vector((-0.047,y,0.036)) for y in np.linspace(-0.15,0.15,5)],0.0018,METAL)
hd=[BM@Vector((-0.012,0.07*math.cos(t),0.130+0.040*math.sin(t)**0.6)) for t in np.linspace(0.02,math.pi-0.02,12)]; tube('손잡이',hd,0.0065,STR)
fistc=(bh('finger2-1.R')+bh('finger5-1.R')+bt('finger3-2.R')+bh('finger1-2.R'))/4
sh=(bh('upperarm01.R')*0.55+bh('clavicle.R')*0.45); shp=TJ.ray_cast(Vector((sh.x,sh.y+0.01,2)),Vector((0,0,-1)))[0]
K=[BM@Vector((0.0,-0.172,0.135)),BM@Vector((0.004,-0.175,0.20)),None,fistc,None,shp+Vector((0,-0.02,0.004)),shp+Vector((0,0.05,-0.01)),None,None,BM@Vector((0.004,0.175,0.20)),BM@Vector((0.0,0.172,0.135))]
f2=TJ.ray_cast(Vector((shp.x-0.004,-1,fistc.z+0.11)),Vector((0,1,0)))[0]; K[4]=f2 or fistc.lerp(shp,0.5)
f1=TJ.ray_cast(Vector((fistc.x*0.55+K[1].x*0.45,-1,1.10)),Vector((0,1,0)))[0]; K[2]=(f1 or fistc.lerp(K[1],0.5)).lerp(fistc.lerp(K[1],0.5),0.5)
for k,f in ((7,0.34),(8,0.67)):
    x=shp.x+(K[9].x-shp.x)*f; z=(shp.z-0.01)+(K[9].z-shp.z)*f; q=TJ.ray_cast(Vector((x,1,z)),Vector((0,-1,0)))[0]; K[k]=q or Vector((x,0.12,z))
def cat(P,n=7):
    out=[]
    for i in range(len(P)-1):
        a,b_,c,d_=P[max(0,i-1)],P[i],P[i+1],P[min(len(P)-1,i+2)]
        for k in range(n):
            t=k/n; out.append(0.5*((2*b_)+(c-a)*t+(2*a-5*b_+4*c-d_)*t*t+(3*b_-a-3*c+d_)*t**3))
    return out+[P[-1]]
C=cat(K); C2=[]
for i,p in enumerate(C):
    l,n,_,_=TJ.find_nearest(p); c=Vector((0,0.02,p.z)); 
    if n.dot(p-c)<0: n=-n
    if (p-l).dot(n)<0.006 and 6<i<len(C)-7: p=l+n*0.007
    q=None
    if p.z<shp.z-0.015 and p.z>1.0:
        back=i>7*5.5
        q=TJ.ray_cast(Vector((p.x,1 if back else -1,p.z)),Vector((0,-1 if back else 1,0)))[0]
        if q: p.y=max(p.y,q.y+0.009) if back else min(p.y,q.y-0.009)
    C2.append(p)
for _ in range(2): C2=[C2[0]]+[(C2[i-1]+C2[i]*2+C2[i+1])/4 for i in range(1,len(C2)-1)]+[C2[-1]]
for _ in range(3): C2=[C2[0]]+[(C2[i-1]+C2[i]*2+C2[i+1])/4 for i in range(1,len(C2)-1)]+[C2[-1]]
NN=[]
for i,p in enumerate(C2):
    a=i/(len(C2)-1); top_=max(0,1-abs(p.z-shp.z)/0.06); b_=-1 if i<39 else 1
    NN.append((Vector((-0.12,b_,0.05))*(1-top_)+Vector((0,0,1))*top_).normalized() if 7<i<len(C2)-8 else Vector((-1,0.0,0)))
for _ in range(6): NN=[NN[0]]+[(NN[i-1]+NN[i]+NN[i+1]).normalized() for i in range(1,len(NN)-1)]+[NN[-1]]
R=[]
for i,p in enumerate(C2):
    t=(C2[min(i+1,len(C2)-1)]-C2[max(i-1,0)]).normalized(); s=t.cross(NN[i]).normalized(); R.append([p-s*0.018,p,p+s*0.018])
for _ in range(3):   # 옷 밖으로 밀고 고르기
    for i,r in enumerate(R):
        if not(9<i<len(R)-9) or r[1].z>shp.z-0.02: continue
        bk=i>38
        for q in r:
            h=TJ.ray_cast(Vector((q.x,1 if bk else -1,q.z)),Vector((0,-1 if bk else 1,0)))[0]
            if h: q.y=max(q.y,h.y+0.008) if bk else min(q.y,h.y-0.008)
        if (r[1]-fistc).length<0.09: continue
    for k in range(3):
        c=[r[k].copy() for r in R]
        for i in range(1,len(R)-1): R[i][k].y=(c[i-1].y+2*c[i].y+c[i+1].y)/4
grid('끈',R,STR,0.0028)
for y in (-0.172,0.172): boxm('고리',BM@Vector((0,y,0.128)),(0.010,0.014,0.030),METAL,0.003,ro,1)
# ---------- 옷 속의 몸은 지운다 ----------
b=bmesh.new(); b.from_mesh(BODY.data); lay=[_rest[i] for i in src]; b.faces.ensure_lookup_table()
from_=J['neck01____head'][2]-0.075
wrL=abs(J['wrist.L____head'][0])-0.045
bmesh.ops.delete(b,geom=[f for f in b.faces if not(all(lay[v.index][2]>from_ and abs(lay[v.index][0])<0.12 for v in f.verts) and False or all(abs(lay[v.index][0])>wrL for v in f.verts))],context='FACES'); b.to_mesh(BODY.data); b.free()
bpy.ops.wm.save_as_mainfile(filepath=SPD+'dg_full.blend')
dg=bpy.context.evaluated_depsgraph_get(); print('삼각형',sum(len(o.evaluated_get(dg).to_mesh().loop_triangles) for o in sc.objects if o.type in('MESH','CURVE')))

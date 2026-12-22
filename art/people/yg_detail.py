import os
import sys; sys.argv=[sys.argv[0]]+sys.argv[1:]
from dg_rig import *
import random
from mathutils.bvhtree import BVHTree
SPD=os.environ['OUT_DIR']+'/'
def idcard():
    from PIL import Image,ImageDraw,ImageFilter
    im=Image.new('RGB',(256,360),(214,218,222)); d=ImageDraw.Draw(im); R=random.Random(4)
    d.rectangle((0,0,256,58),fill=(38,54,92)); d.rectangle((60,20,196,36),fill=(200,206,220))
    d.rectangle((76,78,180,206),fill=(150,170,192)); d.ellipse((104,98,152,156),fill=(188,146,120)); d.pieslice((102,92,154,140),180,360,fill=(28,25,24)); d.ellipse((84,160,172,250),fill=(52,56,60)); d.rectangle((70,207,190,260),fill=(214,218,222))
    for y,w,h in ((226,96,13),(252,140,8),(270,120,8),(288,150,8)): d.rectangle((128-w/2,y,128+w/2,y+h),fill=(70,74,84))
    d.ellipse((104,312,152,350),outline=(150,60,56),width=4)
    im.filter(ImageFilter.GaussianBlur(1.6)).save(SPD+'yg_id.png')
idcard()
import fc1; from fc1 import W as FW,ids as FIDS,headmesh,eyeball,tex,O_
_rest=V.copy()
bpy.ops.wm.open_mainfile(filepath=SPD+'yg_sim.blend'); sc=bpy.context.scene
import dg_rig; dg_rig.sc=sc
O=bpy.data.objects; BODY,JK,PT,SH,EYES=O['몸'],O['재킷'],O['바지'],O['셔츠'],O['눈']
for v,c in zip(BODY.data.vertices,json.load(open(SPD+'body.json'))): v.co=c
B=json.load(open(SPD+'yg_bones.json')); bh=lambda n:Vector(B[n][0]); bt=lambda n:Vector(B[n][1])
def bvh(o): return BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices],[list(p.vertices) for p in o.data.polygons])
for o in (JK,PT,SH,BODY):
    b=bmesh.new(); b.from_mesh(o.data)
    if o is JK: bmesh.ops.recalc_face_normals(b,faces=b.faces)
    b.to_mesh(o.data); b.free()
b=bmesh.new(); b.from_mesh(JK.data)
for it in range(26):
    mv_={}
    for v in b.verts:
        if v.is_boundary: continue
        nb_=[e.other_vert(v).co for e in v.link_edges]; m_=sum(nb_,Vector())/len(nb_); L_=sum((q-v.co).length for q in nb_)/len(nb_); c=v.co
        ch=math.exp(-((c.z-1.235)/.075)**2)*(c.y<0)*min(1,max(0,(.20-abs(c.x))/.05))
        w_=max(.45*ch,.5 if (m_-v.co).length>.33*L_ else 0)
        if w_: mv_[v]=v.co.lerp(m_,w_)
    for v,q in mv_.items(): v.co=q
b.to_mesh(JK.data); b.free()
TJ,TB,TS=bvh(JK),bvh(BODY),bvh(SH)
BODY.data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.66,.42,.30,1); SUIT=JK.data.materials[0]; PANT=PT.data.materials[0]; SHIRT=SH.data.materials[0]
def mt(n,*a,**k): return mat(n,*a,**k)
LEA=mt('운동화',(0.085,0.088,0.095),0.75,0.1); SOLE=mt('밑창',(0.42,0.41,0.38),0.8); LACE=mt('운동화끈',(0.30,0.30,0.29),0.9)
HAIR=mt('머리',(0.0075,0.0068,0.0066),0.85,0,0.2); GREY=mt('센머리',(0.115,0.112,0.108),0.85,0,0.15)
METAL=mt('쇠',(0.16,0.15,0.13),0.5); METAL.node_tree.nodes['Principled BSDF'].inputs['Metallic'].default_value=1
RIB=mt('고무단',(0.052,0.050,0.034),0.9,0.2,0.2); WAL=mt('지갑',(0.022,0.014,0.010),0.45); CARD=tex('신분증',O_+'yg_id.png',.35)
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
FACEM=tex('얼굴피부',O_+'yg_face.png',.5,.4,.15); EYEM=tex('눈알',O_+'yg_eye.png',.08,.6)
HEAD=headmesh(HX,FK,FACEM); q_=HEAD.modifiers.new('곡','SUBSURF'); q_.levels=q_.render_levels=1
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
from fc_base import hairline
azm=lambda p: math.degrees(math.atan2(p.x-hc.x,-(p.y-hc.y)))
sc_f=[]
for f in hf:
    c=Vector(np.mean([_rest[i] for i in f],0))
    ear=False
    if c.z>ez+float(hairline(c.x,c.y,abs(azm(c)))) and not ear: sc_f.append(f)
ix=sorted({i for f in sc_f for i in f}); mp={i:k for k,i in enumerate(ix)}
cap=mesh('머리밑',[_rest[i] for i in ix],[[mp[i] for i in f] for f in sc_f],HAIR)
for v in cap.data.vertices: v.co+=v.normal*0.0022
onhead(cap)
rnd=random.Random(7); crown=Vector((0.012,hc.y+0.055,top-0.012))
ar=[]; 
for f in sc_f:
    p=[Vector(_rest[i]) for i in f]; ar.append((p[1]-p[0]).cross(p[2]-p[0]).length+(p[2]-p[0]).cross(p[-1]-p[0]).length)
HS={0:([],[]),1:([],[])}
def lock(root,n,d0,L,W,lift,grey,seg=4):
    hvv,hff=HS[grey]; p=root+n*0.001; pts=[p.copy()]; ns=[n.copy()]; d=d0
    for s in range(seg):
        t=(s+1)/seg; l,nn,_,_=TH0.find_nearest(p); d=(d+Vector((rnd.uniform(-1,1),rnd.uniform(-1,1),rnd.uniform(-1,1)))*.16); d=(d-nn*d.dot(nn)).normalized()
        q=p+d*(L/seg); l,nn,_,_=TH0.find_nearest(q); p=l+nn*(lift*math.sin(min(1,t*1.1)*math.pi*.60)+.0025); pts.append(p.copy()); ns.append(nn.copy())
    k0=len(hvv)
    for i,(q,nn) in enumerate(zip(pts,ns)):
        tg=(pts[min(i+1,seg)]-pts[max(i-1,0)]).normalized(); sd=tg.cross(nn).normalized(); w=W*(1-(i/seg)**2.2)+.0003
        hvv.extend([q-sd*w-nn*.0015,q+nn*w*.4,q+sd*w-nn*.0015])
    for i in range(seg):
        a=k0+i*3; hff.extend([[a,a+1,a+4,a+3],[a+1,a+2,a+5,a+4]])
for _ in range(4200):
    f=rnd.choices(sc_f,ar)[0]; w=[rnd.random() for _ in f]; w=[x/sum(w) for x in w]
    r=sum((Vector(_rest[i])*x for i,x in zip(f,w)),Vector()); _,n,_,_=TH0.find_nearest(r); a=abs(azm(r)); up=r.z-ez
    tp=min(1,max(0,(up-.050)/.035)); fr_=max(0,-(r.y-hc.y)/.09)
    side=1 if r.x>-.058 else -1      # 가르마 없이 한쪽으로 넘긴다
    top_d=Vector((-.35,.3*fr_,-.9)) if side<0 else Vector((side*.85,.55*fr_-.35*(1-fr_),.15)); low_d=Vector((.0,.35 if a<120 else .0,-1)); d0=low_d.lerp(top_d,tp)
    L=.010+.023*tp; lift=.0018+.010*tp; W=.0015+.0030*tp
    g=1 if rnd.random()<(.40*(1-tp)*(1 if 55<a<140 else .15)+.03*tp) else 0
    lock(r,n,d0,L*rnd.uniform(.8,1.2),W*rnd.uniform(.75,1.2),lift*rnd.uniform(.7,1.25),g,4 if tp>.3 else 2)
for g,nm,m_ in ((0,'머리카락',HAIR),(1,'센머리카락',GREY)):
    ho=mesh(nm,*HS[g],m_); onhead(ho)
def tube(name,P,r,m,cyc=False,res=6):
    c=bpy.data.curves.new(name,'CURVE'); c.dimensions='3D'; c.bevel_depth=r; c.bevel_resolution=1; s=c.splines.new('POLY'); s.points.add(len(P)-1)
    for q,p in zip(s.points,P): q.co=(*p,1)
    s.use_cyclic_u=cyc; o=bpy.data.objects.new(name,c); sc.collection.objects.link(o); c.materials.append(m); return o
# ---------- 셔츠 깃 ----------
n0,n1=bh('neck01'),bh('head'); ax=(n1-n0).normalized(); fr=Vector((0,-1,0)); fr=(fr-ax*fr.dot(ax)).normalized(); sd=ax.cross(fr).normalized()*-1
def nring(th,up,h):
    d=fr*math.cos(th)+sd*math.sin(th); o=n0+ax*up
    q=TB.ray_cast(o,d,0.2); r=(q[0]-o).length if q[0] else 0.06
    return o+d*(r+h),d
# 니트의 목: 골이 진 둥근 목단
R1=[]
for i in range(96):
    th=2*math.pi*i/96; bk=(1-math.cos(th))/2; rb=.0011*(1 if i%2 else -1); r_=[]
    for z_,h_ in ((-.040,.003),(-.020,.0125),(-.006,.0135),(.008,.0135),(.018,.011),(.020,.0070)): r_.append(nring(th,.012+.030*bk+z_,h_+rb*{-.040:0,-.020:.35,-.006:1,.008:1,.018:.35,.020:0}[z_])[0])
    R1.append(r_)
R1.append(R1[0]); grid('니트목',R1,SHIRT,0)
BTN=1.235
# ---------- 재킷 깃 ----------
b=bmesh.new(); b.from_mesh(JK.data); b.edges.ensure_lookup_table()
es=[e for e in b.edges if e.is_boundary and all(v.co.z>BTN-0.012 and abs(v.co.x)<0.2 for v in e.verts)]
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
    for _ in range(260): Z=[Z[0]]+[(Z[k-1]+2*Z[k]+Z[k+1])/4 for k in range(1,50)]+[Z[-1]]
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
    NT=0.50
    lap=lambda u:0.013
    R=strip(np.linspace(0.0,NT+.06,18),lap,lambda u,v:0.004)
    def even(R,it,k0=0):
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
                if (q-l).dot(nn)<0.004 and k>=k0 and (q-l).length<.03: r[k]=l+nn*0.0045
        return R
    R=even(R,3)
    grid('지퍼단',R,SUIT,0.003); tube('지퍼이빨',[r_[0]+(r_[0]-r_[2]).normalized()*.001 for r_ in R],.0016,METAL)
    def up(u): return 0.026*ramp2(u,0.58,0.85)
    def ramp2(x,a,b): x=min(1,max(0,(x-a)/(b-a))); return x*x*(3-2*x)
    R=[]
    for u in np.linspace(NT+0.03,1.0,15):
        p,t,n,o=cross(u); r=[]; z=up(u); w=0.066-0.004*ramp2(u,0.6,1)
        q0=p-n0; th=math.atan2(q0.dot(sd),q0.dot(fr)); bk=(1-math.cos(th))/2
        base=(p+Vector((0,0,z))-n*0.002).lerp(nring(th,0.016+0.030*bk,0.022)[0],ramp2(u,0.60,0.82)); dd=(fr*math.cos(th)+sd*math.sin(th)); o=o.lerp((dd*0.55+Vector((0,0,-0.85))).normalized(),ramp2(u,0.56,0.74)).normalized(); n=n.lerp(dd,ramp2(u,0.56,0.74)).normalized(); r.append(p-n*0.001+Vector((0,0,z*0.4))); r.append(base)
        kf=ramp2(u,0.58,0.84); tg_=p+dd*.024-Vector((0,0,.026))       # 뒤쪽: 접힌 깃이 점퍼의 목선을 덮고 내려온다
        for v in (0.1,0.3,0.55,0.8,1.0):
            q=(base+o*w*v+n*0.012*math.sin(math.pi*min(1,v+0.12))).lerp(base.lerp(tg_,v)+(dd*.7+Vector((0,0,.7)))*.010*math.sin(math.pi*min(1,v*.9+.1)),kf); l,nn,_,_=TJ.find_nearest(q)
            if nn.dot(n)<0: nn=-nn
            if (q-l).dot(nn)<0.005 and (kf<.05 or v>=.8): q=l+nn*0.006
            r.append(q)
        R.append(r)
    R=even(R,4,5)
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
for s in (1,-1): patch('주머니단',(0.128*s,1.015),0.150,0.017,(math.pi/2-.42)*s,0.004,SUIT,0.003)
lo_=min(v.co.z for v in JK.data.vertices)
def fz(z,h,x=0):
    for k in range(12):
        q=TJ.ray_cast(Vector((x or .0005,-1,z-.003*k)),Vector((0,1,0)))[0]
        if q and q.y<0: return Vector((x,q.y-h,z))
    return Vector((x,-.15,z))
# 밑단 고무: 점퍼 끝선을 따라 골이 진 띠
b=bmesh.new(); b.from_mesh(JK.data); he=[v.co.copy() for v in b.verts if v.is_boundary and v.co.z<lo_+.10 and abs(v.co.x)<.30]; b.free()
cz=Vector((0,(min(v.y for v in he)+max(v.y for v in he))/2,0)); K_=168; R=[]
an_=sorted((math.atan2(v.y-cz.y,v.x)%(2*math.pi),v.z,math.hypot(v.x,v.y-cz.y)) for v in he); A_=[a[0] for a in an_]
ZE=np.interp(np.arange(K_)*2*math.pi/K_,A_,[a[1] for a in an_],period=2*math.pi)
HZ=(-.004,.004,.026,.046,.052)
for i in range(K_):
    th=2*math.pi*i/K_; d=Vector((math.cos(th),math.sin(th),0)); r_=[]
    for h_ in HZ:
        q=TJ.ray_cast(cz+d*.6+Vector((0,0,ZE[i]+min(max(h_,.006),.046))),-d,.6)[0]; r_.append((Vector((q.x,q.y,0))-cz).length if q and abs(q.x)<.27 else np.nan)
    R.append(r_)
R=np.array(R)
for k in range(len(HZ)): m_=np.isnan(R[:,k]); R[m_,k]=np.interp(np.where(m_)[0],np.where(~m_)[0],R[~m_,k],period=K_)
R[:,1]=np.maximum(R[:,1],R[:,2]-.006)
for _ in range(14): R=(np.roll(R,1,0)+2*R+np.roll(R,-1,0))/4; ZE=(np.roll(ZE,1)+2*ZE+np.roll(ZE,-1))/4
R+=np.array([0,.005,.006,.005,-.003]); R[:,0]=R[:,1]-.008
grid('밑단고무',[[cz+Vector((math.cos(2*math.pi*i/K_),math.sin(2*math.pi*i/K_),0))*(R[i%K_][k]+(.0012*(1 if i%2 else -1) if 0<k<4 else 0))+Vector((0,0,ZE[i%K_]+h_)) for k,h_ in enumerate(HZ)] for i in range(K_+1)],RIB,0)
ho_=lambda z:.0065*(1-min(1,max(0,(z-ZE[int(K_*.75)]-.046)/.012)))
Zs=np.linspace(ZE[int(K_*.75)]+.001,BTN+.004,44)
for q in (-1,1): grid('지퍼덮개',[[fz(z,.0035+ho_(z),.0045*q),fz(z,.0055+ho_(z),.0085*q),fz(z,.0045+ho_(z),.0160*q),fz(z,.0005+ho_(z),.0185*q)] for z in Zs],SUIT,.0015)
tube('지퍼이빨',[fz(z,.0028+ho_(z)) for z in Zs],.0019,METAL)
grid('지퍼손잡이',[[Vector((x,fz(BTN,.0085).y,BTN+z)) for x in (-.0035,.0035)] for z in (.004,-.006,-.022)],METAL,.0018)
solid(JK,0.004); solid(PT,0.003)
# ---------- 소맷부리 ----------
for s in 'LR':
    a=bh('wrist.'+s); d=(bh('lowerarm02.'+s)-a).normalized()
    for v in JK.data.vertices:
        t=(v.co-a).dot(d); r_=v.co-a-d*t
        if -.09<t<.105 and r_.length<.10:
            q=TB.ray_cast(a+d*max(t,-.002),r_.normalized(),.08); f_=((q[0]-a-d*max(t,-.002)).length if q[0] else .03)+.0055; k=min(1,max(0,(t-.050)/.055)); k=k*k*(3-2*k)
            v.co=a+d*max(t,.014)+r_.normalized()*(f_+(max(r_.length,f_)-f_)*k)
for s in 'LR':
    a=bh('wrist.'+s); d=(bh('lowerarm02.'+s)-a).normalized(); x=d.orthogonal().normalized(); y=d.cross(x); R=[]
    for k,h_ in enumerate((.0018,.0085,.0100,.0100,.0110,.0120)):
        c=a+d*(-0.006+0.013*k); r=[]
        for i in range(48):
            t=2*math.pi*i/48; e=x*math.cos(t)+y*math.sin(t); q=TB.ray_cast(c,e,0.08); r.append(c+e*(((q[0]-c).length if q[0] else 0.03)+h_+.0009*(1 if i%2 else -1)))
        R.append(r)
    grid('소매고무',R,RIB,0,True)
# ---------- 구두 ----------
toe={}
for s in 'LR':
    ids=[k for k,i in enumerate(src) if (_rest[i][0]>0)==(s=='L') and _rest[i][2]<0.09]
    Pn=np.array([BODY.data.vertices[k].co for k in ids]); a=Vector(B['foot.'+s][0]); 
    d=np.array([(0.22 if s=='L' else -0.22),-0.97]); d/=np.linalg.norm(d); e=np.array([-d[1],d[0]]); q=(Pn[:,:2]-[a.x,a.y]); u=q@d; w=q@e; lo,hi=u.min()-0.010,u.max()+0.020; mid=np.median(w); L=hi-lo
    zmin=Pn[:,2].min(); R=[]; So=[]; S2=[]
    W=[(0,.020),(.06,.032),(.2,.037),(.4,.040),(.62,.050),(.76,.051),(.88,.045),(.96,.033),(1,.016)]; H=[(0,.062),(.05,.085),(.2,.098),(.34,.096),(.48,.080),(.62,.066),(.78,.057),(.90,.052),(.96,.044),(1,.030)]
    ip=lambda T,x:np.interp(x,[p[0] for p in T],[p[1] for p in T])
    ins=1 if s=='L' else -1
    for t in np.concatenate([np.linspace(0,1,22)]):
        c=lo+L*t; hw=ip(W,t); hh=ip(H,t); sh=mid+0.006*math.sin(t*3)*0; r=[]
        for a2 in np.linspace(0,math.pi,13):
            ca,sa=math.cos(a2),math.sin(a2); x2=hw*math.copysign(abs(ca)**0.75,ca); z2=0.026+(hh-0.026)*sa**(0.8 if t>0.4 else 0.6); p=np.array([a.x,a.y])+d*c+e*(sh+x2); r.append(Vector((p[0],p[1],z2)))
        R.append(r); y0=[]
        for z2,g in ((0.031,0.003),(0.022,0.006),(0.0,0.004)):
            for sg in (1,-1): p=np.array([a.x,a.y])+d*(c+(0.005 if t==1 else -0.004 if t==0 else 0))+e*(sh+sg*(hw+g)); y0.append(Vector((p[0],p[1],z2)))
        So.append([y0[0],y0[2],y0[4],y0[5],y0[3],y0[1]])
    grid('구두',R,LEA,0.002,False,1); o=grid('밑창',So,SOLE,0,True)
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.holes_fill(b,edges=[x for x in b.edges if x.is_boundary]); bmesh.ops.recalc_face_normals(b,faces=b.faces); b.to_mesh(o.data); b.free()
    for p in o.data.polygons: p.use_smooth=False
    for k in np.linspace(0.40,0.62,5):   # 끈
        c=lo+L*k; hh=ip(H,k)+0.003; tube('구두끈',[Vector((*(np.array([a.x,a.y])+d*(c+0.004*abs(z))+e*(mid+z*0.016)),hh-0.006*abs(z)**2)) for z in (-1,-.5,0,.5,1)],0.0024,LACE)
# ---------- 신분증 지갑: 위쪽은 신분증, 아래쪽은 가죽. 엄지가 앞에서 누른다 ----------
o_,u_,x_,n_=[Vector(v) for v in B['_card']]
def panel(name,cx,cz,w,h,m,off,th):
    P_=[[o_+x_*(cx+w*a)+u_*(cz+h*b_)+n_*off for a in (-.5,.5)] for b_ in (-.5,.5)]; o=grid(name,P_,m,th); o.data.uv_layers.new(name='UV')
    for l in o.data.loops: v=l.vertex_index; o.data.uv_layers[0].data[l.index].uv=((v%2),(v//2))
    for p in o.data.polygons: p.use_smooth=False
    return o
if os.environ.get('POSE')!='down': panel('지갑',0,.058,.080,.116,WAL,0,.005)
if os.environ.get('POSE')!='down':
    q=panel('신분증',0,.061,.064,.090,CARD,.0031,0)
    if (q.data.polygons[0].normal).dot(n_)<0: q.data.flip_normals()
th_=bt('finger1-3.R'); print('엄지와 지갑 사이',(th_-o_).dot(n_),'가로',(th_-o_).dot(x_),'세로',(th_-o_).dot(u_))
neck_=bh('neck01').z
TJ2=bvh(JK)
for v in SH.data.vertices:
    l,n,_,ds=TJ2.find_nearest(v.co)
    if n.dot(l-Vector((0,0.03,l.z)))<0: n=-n
    if ds<.05 and (v.co-l).dot(n)>-.006 and not(abs(v.co.x)<.075 and v.co.y<0 and v.co.z>BTN+.02 and abs(v.co.x)<.003+.068*(v.co.z-BTN)/(neck_-BTN)): v.co=l-n*.007
# ---------- 니트: 점퍼 앞이 벌어진 곳만 남긴다 ----------
b=bmesh.new(); b.from_mesh(SH.data)
bmesh.ops.delete(b,geom=[f for f in b.faces if not((f.calc_center_median().y<-.02 and abs(f.calc_center_median().x)<.085 and f.calc_center_median().z>BTN-.05) )],context='FACES'); b.to_mesh(SH.data); b.free()
# ---------- 옷 속의 몸은 지운다 ----------
b=bmesh.new(); b.from_mesh(BODY.data); lay=[_rest[i] for i in src]; b.faces.ensure_lookup_table()
from_=J['neck01____head'][2]-0.075
wrL=abs(J['wrist.L____head'][0])-0.045
bmesh.ops.delete(b,geom=[f for f in b.faces if not(all(lay[v.index][2]>from_ and abs(lay[v.index][0])<0.12 for v in f.verts) and False or all(abs(lay[v.index][0])>wrL or (abs(lay[v.index][0])>.34 and lay[v.index][2]<J['wrist.L____head'][2]-.01) for v in f.verts))],context='FACES'); b.to_mesh(BODY.data); b.free()
bpy.ops.wm.save_as_mainfile(filepath=SPD+'yg_full.blend')
dg=bpy.context.evaluated_depsgraph_get(); print('삼각형',sum(len(o.evaluated_get(dg).to_mesh().loop_triangles) for o in sc.objects if o.type in('MESH','CURVE')))

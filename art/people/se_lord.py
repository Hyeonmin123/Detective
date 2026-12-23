# 집주인: 여러 사람의 옷을 겹겹이 입고, 오려 낸 얼굴들을 붙인 키 큰 것.  python3 se_lord.py 견본폴더 작업폴더 lord
#   먼저 se_photo.py와 se_album.py로 얼굴 종이를 만든다. 손만 견본(HairSample_Male)의 손을 길게 늘려 쓰고 나머지는 모두 여기서 만든다
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import numpy as np
from se_lib import *
T=W+'/lord/tex/'; os.makedirs(T,exist_ok=True)
# ---------- 옷감 ----------
def up(a,h,w):
    H,Wd=a.shape; y=np.linspace(0,H-1,h); x=np.linspace(0,Wd-1,w); y0=np.floor(y).astype(int); x0=np.floor(x).astype(int); y1=np.minimum(y0+1,H-1); x1=np.minimum(x0+1,Wd-1); fy=(y-y0)[:,None]; fx=(x-x0)[None]; fy=fy*fy*(3-2*fy); fx=fx*fx*(3-2*fx)
    return (a[y0][:,x0]*(1-fx)+a[y0][:,x1]*fx)*(1-fy)+(a[y1][:,x0]*(1-fx)+a[y1][:,x1]*fx)*fy
def nz_(h,w,cy,cx,seed,o=3):
    r=np.random.default_rng(seed); x=np.zeros((h,w)); a=1.
    for i in range(o): x+=a*(up(r.random((max(2,int(h/cy)),max(2,int(w/cx)))),h,w)-.5); a*=.5; cy/=2; cx/=2
    return x
def cloth(name,col,fn=None,weave=.05,fold=.22,dirt=.25,seed=1,rough=.9,s=512):      # 세로 주름, 결, 얼룩이 있는 옷감. 위(1)가 어깨, 아래(0)가 밑단
    y,x=np.mgrid[0:s,0:s]/s; I=np.ones((s,s,3))*np.array(col)
    if fn: I=fn(I,x,y,s)
    f=nz_(s,s,s*.9,s*.055,seed)*(.35+.65*y)+.5*nz_(s,s,s*.25,s*.16,seed+1); I=I*(1+fold*f*2)[...,None]
    gx,gy=np.mgrid[0:s,0:s]; I=I*(1+weave*(((gx//2+gy//2)%2)-.5)*2+weave*np.random.default_rng(seed).normal(0,.5,(s,s)))[...,None]
    d=np.clip(nz_(s,s,s*.12,s*.12,seed+5)*2.2+(y-.72)*1.5,0,1)*dirt; I=I*(1-d)[...,None]+d[...,None]*np.array([.15,.12,.09])*I.mean()*2
    I=I*(1-.30*np.exp(-((1-y)/.018)**2))[...,None]
    I=np.clip(I,0,1); im=bpy.data.images.new(name,s,s,alpha=False); a=np.ones((s,s,4),np.float32); a[...,:3]=I[::-1]; im.pixels=a.ravel().tolist(); im.filepath_raw=T+name+'.png'; im.file_format='PNG'; im.save(); bpy.data.images.remove(im)
    return mat(name,0,rough)
def pat_flower(col,k,r_,seed):
    def f(I,x,y,s):
        r=np.random.default_rng(seed)
        for i in range(k):
            cx,cy,R=r.random(),r.random(),r_*r.uniform(.7,1.2); c1=np.array(col[i%len(col)])
            for j in range(6):
                a=j*math.pi/3+i; px,py=cx+math.cos(a)*R*.62,cy+math.sin(a)*R*.62; dx=(x-px+.5)%1-.5; dy=(y-py+.5)%1-.5; m=np.clip((R*.45-np.hypot(dx,dy))*s*.5,0,1)[...,None]; I=I*(1-m)+(c1 if j<5 else np.array([.85,.72,.35]))*m
            dx=(x-cx+.5)%1-.5; dy=(y-cy+.5)%1-.5; m=np.clip((R*.36-np.hypot(dx,dy))*s*.5,0,1)[...,None]; I=I*(1-m)+np.array([.85,.70,.35])*m
        return I
    return f
def stripe(c2,n,duty=.22): return lambda I,x,y,s: np.where((((x*n)%1)<duty)[...,None],np.array(c2),I)
def dots(c2,n): return lambda I,x,y,s: np.where((np.hypot(((x*n+.5*(np.floor(y*n)%2))%1-.5),((y*n)%1-.5))<.15)[...,None],np.array(c2),I)
COAT=cloth('coat',(.225,.205,.195),weave=.10,fold=.26,seed=11); RAIN=cloth('rain',(.60,.52,.20),weave=.012,fold=.34,dirt=.45,seed=21,rough=.42); BLZ=cloth('blazer',(.135,.155,.235),weave=.07,seed=31); GOWN=cloth('gown',(.70,.77,.74),dots((.42,.56,.60),26),weave=.05,fold=.20,dirt=.30,seed=41)
APR=cloth('apron',(.72,.62,.50),pat_flower(((.62,.22,.20),(.50,.28,.36)),26,.050,5),weave=.05,dirt=.35,seed=51); KNIT=cloth('knit',(.42,.20,.22),stripe((.36,.165,.19),64,.4),weave=.10,seed=61); SUIT=cloth('suit',(.165,.160,.165),weave=.07,seed=71); PAJ=cloth('pajama',(.60,.66,.74),stripe((.30,.38,.54),18),weave=.05,dirt=.3,seed=81)
DARK=flat('DARK',(.03,.028,.027),1.)
# ---------- 뼈대와 손 ----------
M=load('HM'); arm,b0=M['arm'],M['b']; body=M['body']; bpy.data.objects.remove(M['hair']); bpy.data.objects.remove(M['face']); H=b0[B+'C_Head']; J=lambda n:b0[B+n]; wr=abs(J('L_Hand').x)
cut(body,lambda f,b: 'Body_00_SKIN' not in body.data.materials[f.material_index].name or min(abs(v.co.x) for v in f.verts)<wr-.075)
y,x=np.mgrid[0:256,0:256]/256; body.data.materials.clear()
s_=np.array(c['skin']); I=np.ones((256,256,3))*s_*(1+.16*nz_(256,256,60,60,3)[...,None]); I[...,0]*=1+.05*nz_(256,256,30,30,8); im=bpy.data.images.new('hand',256,256); a=np.ones((256,256,4),np.float32); a[...,:3]=np.clip(I,0,1); im.pixels=a.ravel().tolist(); im.filepath_raw=T+'hand.png'; im.file_format='PNG'; im.save(); bpy.data.images.remove(im); body.data.materials.append(mat('hand',0,.7))
for p in body.data.polygons: p.material_index=0
def longhand(p):            # 손가락을 길고 가늘게
    d=abs(p.x)-wr; 
    if d<=0: return p.copy()
    q=p.copy(); q.x=math.copysign(wr+d*1.36,p.x); az=J('L_Hand').z; ay=J('L_Hand').y; t=smooth(.06,.15,d); q.z=az+(p.z-az)*(1-.14*t); return q
warp_mesh(body,longhand)
# ---------- 옷을 만드는 도구 ----------
SH=J('L_UpperArm'); hz=J('C_Hips').z; nz=J('C_Neck').z; kn=J('L_LowerLeg').z; an=J('L_Foot').z; cy=.012
def wt(p):                  # 몸통 옷의 뼈 무게: 가슴 → 배 → 골반 → 다리
    zz=[(nz-.06,'C_UpperChest'),(J('C_UpperChest').z,'C_UpperChest'),(J('C_Chest').z,'C_Chest'),(J('C_Spine').z,'C_Spine'),(hz,'C_Hips')]
    if p.z>=zz[0][0]: return (('C_UpperChest',1),)
    for (a,n),(b,m) in zip(zz,zz[1:]):
        if p.z>=b:
            t=(a-p.z)/(a-b); return ((n,1-t),(m,t)) if n!=m else ((n,1),)
    l=smooth(hz,hz-.22,p.z)*.88; k=smooth(-.07,.07,p.x); lo=smooth(kn+.14,kn-.14,p.z); return (('C_Hips',1-l),('L_UpperLeg',l*k*(1-lo)),('R_UpperLeg',l*(1-k)*(1-lo)),('L_LowerLeg',l*k*lo),('R_LowerLeg',l*(1-k)*lo))
def robe(name,m,off,hem,op,seed,flare=1.,top=None,nu=44,nv=20,drop=0,rep=(2,1)):      # 앞이 열린 겉옷. off: 몸에서 뜬 두께, op: 앞이 벌어진 각도(위, 아래), hem: 밑단 높이
    top=top or nz-.005; prof=[(nz+.02,.066,.066),(nz-.030,.105,.080),(SH.z+.045,.165,.092),(SH.z-.02,.188,.108),(SH.z-.13,.178,.122),(J('C_Spine').z+.06,.168,.120),(hz,.182,.132),(hz-.25,.205,.158),(kn,.235,.185),(an,.262,.212)]
    def R(z):
        for (a,x,y),(b,u,v) in zip(prof,prof[1:]):
            if z>=b: t=min(1,max(0,(a-z)/(a-b))); return x+(u-x)*t,y+(v-y)*t
        return prof[-1][1:]
    V=[];U=[];Fc=[]; ph=(1.1,4.0,2.2,.7); sg=-1 if name=='apron' else 1       # 겹친 옷은 같은 주름을 타야 서로 뚫고 나오지 않는다
    for iv in range(nv+1):
        g=iv/nv; z=top+(hem-top)*(g**1.12); rx,ry=R(z); lw=smooth(hz+.05,hem,z)*flare; o_=op[0]+(op[1]-op[0])*g
        for iu in range(nu+1):
            a=o_+(2*math.pi-2*o_)*iu/nu; a_=a if sg>0 else a+math.pi; zq=(nz-z)*1.3; lz=smooth(hz+.05,an+.085,z); w=(.0040+.017*lz)*math.sin(a_*9+ph[0]+zq)+(.0025+.008*lz)*math.sin(a_*17+ph[1]); k=1+.10*lz*flare; e=smooth(.25,0,min(iu,nu-iu)/nu*4)
            px=math.sin(a)*(rx*k+off+w); py=-math.cos(a)*(ry*k+off+w)+cy-e*.006; zz=z-drop*lw*(.5+.5*math.sin(a*2+ph[2]))+(.010*lw*math.sin(a*5+ph[3]+seed)); V.append(Vector((px,py,zz))); U.append((iu/nu*rep[0],1-g*rep[1] if rep[1]!=1 else 1-g))
    for iv in range(nv):
        for iu in range(nu): a=iv*(nu+1)+iu; Fc.append((a,a+nu+1,a+nu+2,a+1))
    o=geo(name,V,Fc,m,U); rigid(o,wt); L=[o]
    # 두께: 앞 가장자리와 밑단을 안으로 접는다
    ed=[[iv*(nu+1) for iv in range(nv+1)],[iv*(nu+1)+nu for iv in range(nv+1)],[nv*(nu+1)+i for i in range(nu+1)]]; V2=[];F2=[];U2=[]
    for E in ed:
        k0=len(V2)
        for i in E: p=V[i]; n=Vector((p.x,p.y-cy,0)).normalized(); V2+=[p,p-n*.012+Vector((0,0,.012 if E is ed[2] else 0))]; U2+=[U[i],(U[i][0],U[i][1]+.02)]
        for i in range(len(E)-1): a=k0+2*i; F2.append((a,a+2,a+3,a+1))
    e=geo(name+'_e',V2,F2,m,U2); rigid(e,wt); return [o,e]
def tube(name,m,x0,x1,r0,r1,side,seed,cuff=0,cz=0,rep=(1.2,1.6),n=14,seg=16):          # 소매
    V=[];U=[];Fc=[]; ph=(1.7+(side>0)*1.3,.6); el=abs(J('L_LowerArm').x)
    for i in range(seg+1):
        t=i/seg; x=x0+(x1-x0)*t; R=r0+(r1-r0)*t; R+=.006*math.exp(-((x-el)/.04)**2)
        for j in range(n+1):
            q=2*math.pi*j/n; w=.0050*math.sin(x*70+q*2+ph[0])*(.4+1.2*math.exp(-((x-el)/.09)**2)+.8*smooth(.10,wr,x))+.002*math.sin(q*5+ph[1]); k=R+w+(.004 if cuff and x>x1-cuff else 0); V.append(Vector((side*x,SH.y+math.cos(q)*k,SH.z+cz+math.sin(q)*k*1.04-.006*math.sin(t*3.1)))); U.append((j/n*rep[0],1-t*rep[1]))
    for i in range(seg):
        for j in range(n): a=i*(n+1)+j; Fc.append((a,a+1,a+n+2,a+n+1))
    k0=len(V)
    for j in range(n+1): p=V[seg*(n+1)+j]; V.append(Vector((p.x-side*.022,SH.y+(p.y-SH.y)*.88,SH.z+(p.z-SH.z)*.88))); U.append((j/n*rep[0],.02))
    for j in range(n): a=seg*(n+1)+j; Fc.append((a,a+1,k0+j+1,k0+j))
    S='L' if side>0 else 'R'; o=geo(name,V,Fc,m,U); ax=abs(SH.x); hx=wr
    def w_(p):
        x=abs(p.x); a=smooth(ax-.055,ax+.035,x); e=smooth(el-.05,el+.05,x); h=smooth(hx-.02,hx+.06,x)*.35; return ((S+'_Shoulder',(1-a)*.6),('C_UpperChest',(1-a)*.4),(S+'_UpperArm',a*(1-e)),(S+'_LowerArm',a*e*(1-h)),(S+'_Hand',a*e*h))
    rigid(o,w_); return o
BC=[(.12,.10,.09),(.78,.74,.66),(.52,.12,.10),(.16,.24,.42),(.66,.52,.22),(.30,.42,.30),(.86,.84,.80),(.40,.26,.16)]
def button(p,n,r,i,w_,holes=4):   # 단추: 하나도 같은 것이 없다
    n=n.normalized(); u=n.cross(Vector((0,0,1)) if abs(n.z)<.9 else Vector((1,0,0))).normalized(); v=n.cross(u); V=[];Fc=[]; k=[8,10,6,10,4,12,8,10][i%8]
    for rr,h in ((r,0),(r,.0028),(r*.80,.0040),(r*.70,.0026)): V+=[p+(u*math.cos(2*math.pi*j/k)+v*math.sin(2*math.pi*j/k))*rr+n*h for j in range(k)]
    for q in range(3): Fc+=[(q*k+j,q*k+(j+1)%k,(q+1)*k+(j+1)%k,(q+1)*k+j) for j in range(k)]
    Fc.append(tuple(3*k+j for j in range(k))); o=geo('btn',V,Fc,flat('BTN%d'%(i%8),BC[i%8],.35),smooth_=False); L=[o]
    for a in range(holes): c_=p+(u*math.cos(math.pi/4+a*math.pi/2)+v*math.sin(math.pi/4+a*math.pi/2))*r*.26+n*.0032; L.append(geo('h',[c_+u*r*.10,c_+v*r*.10,c_-u*r*.10,c_-v*r*.10],[(0,1,2,3)],DARK))
    for o in L: rigid(o,w_)
    return L
from mathutils.bvhtree import BVHTree
def bvh(o): return BVHTree.FromPolygons([v.co.copy() for v in o.data.vertices],[tuple(p.vertices) for p in o.data.polygons])
P=[]
# ---------- 안에서 밖으로 겹겹이 ----------
P+=robe('gown',GOWN,-.004,kn+.03,(.0,.0),1,.55,top=nz+.012,rep=(2,1))
P+=robe('apron',APR,.016,kn-.09,(2.05,1.95),2,.85,top=SH.z-.055,nu=22,rep=(.9,1)); 
for o in P[-2:]:             # 앞치마는 앞쪽에만 있다: 벌어진 쪽을 앞뒤로 뒤집는다
    for v in o.data.vertices: v.co.y=2*cy-v.co.y; v.co.x=-v.co.x
    rigid(o,wt)
bz=robe('blazer',BLZ,.031,hz-.10,(.42,.62),3,.6,top=nz-.012,nv=14,rep=(2,1)); P+=bz
rn=robe('rain',RAIN,.047,kn-.17,(.78,.66),4,1.0,top=nz-.016,rep=(2,1)); P+=rn
ct=robe('coat',COAT,.070,an+.085,(.98,.80),5,1.2,top=nz-.020,drop=.05,rep=(2.4,1.4)); P+=ct
for sd in (1,-1):
    P+=[tube('s1',GOWN,.10,wr+.030,.056,.040,sd,40+sd),tube('s2',BLZ,.10,wr-.010,.066,.050,sd,50+sd,.03),tube('s3',RAIN,.10,wr-.055,.077,.062,sd,60+sd),tube('s4',COAT if sd<0 else KNIT,.095,wr-.105,.090,.075,sd,70+sd,.05)]
P.append(tube('s5',COAT,.09,abs(J('L_LowerArm').x)-.035,.100,.093,1,77,.0))         # 왼팔은 외투 소매가 팔꿈치에서 뜯겨 나갔다
# 깃: 목둘레에 겹친 깃들. 가운데는 비어 있다
def collar(name,m,r,h,z,op,out,seed,point=0):
    V=[];U=[];Fc=[]; n=30
    for iu in range(n+1):
        a=op+(2*math.pi-2*op)*iu/n; f=min(iu,n-iu)/n; pt=point*math.exp(-(f/.10)**2)
        for iv,(rr,zz) in enumerate(((r,z-.012),(r+.004,z+h*.55),(r+.012,z+h),(r+.020+out*.45,z+h*.86),(r+.022+out,z+h*.10-pt),)): V.append(Vector((math.sin(a)*rr*1.06,-math.cos(a)*rr+cy+.004-pt*.25*(iv==4),zz+(.012*math.cos(a)*-1)))); U.append((iu/n*1.5,iv/4*.35))
    for iu in range(n):
        for iv in range(4): a=iu*5+iv; Fc.append((a,a+1,a+6,a+5))
    o=geo(name,V,Fc,m,U); rigid(o,lambda p:(('C_Neck',smooth(z-.01,z+h,p.z)*.55),('C_UpperChest',1-smooth(z-.01,z+h,p.z)*.55))); return o
P+=[collar('c1',GOWN,.064,.034,nz+.004,.35,.008,1,.02),collar('c2',BLZ,.078,.042,nz-.010,.50,.026,2,.05),collar('c3',RAIN,.094,.046,nz-.018,.62,.012,3,.0),collar('c4',COAT,.112,.070,nz-.030,.70,.052,4,.10)]
# 목구멍: 깃 속은 새까만 구멍이다
V=[Vector((math.sin(a)*.062,-math.cos(a)*.062+cy,z)) for z in (nz+.020,nz-.05) for a in [2*math.pi*i/18 for i in range(18)]]; o=geo('hole',V,[(i,(i+1)%18,18+(i+1)%18,18+i) for i in range(18)]+[tuple(range(18,36))],DARK); rigid(o,lambda p:(('C_UpperChest',1),)); P.append(o)
# 단추
Tc,Tb,Tr=bvh(ct[0]),bvh(bz[0]),bvh(rn[0]); k=0
def on(Tq,x,z):
    h=Tq.ray_cast(Vector((x,-1,z)),Vector((0,1,0))); return (h[0],-h[1] if h[1].y>0 else h[1]) if h[0] is not None and h[0].y<-.02 else None
for z in np.linspace(SH.z-.10,kn+.05,8):
    q=None
    for x in np.linspace(-.05,-.30,40):
        q=on(Tc,x,z)
        if q: q=on(Tc,x-.026,z) or q; break
    if q: P+=button(q[0],q[1],[.017,.012,.020,.013,.016,.011,.018,.014][k%8],k,wt,4 if k%3 else 2); k+=1
for z in (SH.z-.17,SH.z-.27,SH.z-.36):
    for x in np.linspace(.03,.2,40):
        q=on(Tb,x,z)
        if q: q=on(Tb,x+.016,z) or q; P+=button(q[0],q[1],[.010,.013,.009][k%3],k+2,wt); k+=1; break
for sd in (1,-1):
    S='L' if sd>0 else 'R'
    for j,(xx,rr) in enumerate(((wr-.125,.078),(wr-.075,.064),(wr-.028,.055),(wr+.014,.043))):
        for i in range(2 if j<3 else 1): P+=button(Vector((sd*(xx-.020*i),SH.y-rr*1.0,SH.z+.010)),Vector((0,-1,0)),[.011,.009,.013,.008,.012][(k+i)%5],k+i*3,lambda p,S=S:((S+'_LowerArm',1),)); k+=1
# 이름표: 이름은 지워졌다
for i,(x,z,a) in enumerate(((.135,SH.z-.095,.08),(.150,SH.z-.150,-.12),(.128,SH.z-.205,.05))):
    q=on(Tc,x,z) or on(Tr,x,z)
    if q:
        n=q[1].normalized(); u=n.cross(Vector((0,0,1))).normalized(); v=u.cross(n)*1; u2=u*math.cos(a)+v*math.sin(a); v2=v*math.cos(a)-u*math.sin(a); p=q[0]+n*.004
        for hw_,hh,d,m in ((.034,.012,0,flat('TAG%d'%i,[(.88,.87,.82),(.80,.86,.80),(.86,.80,.66)][i],.5)),(.026,.0032,.0012,flat('TAGL',(.62,.61,.58),.8))): o=geo('tag',[p+n*d+u2*sx*hw_+v2*sy*hh for sx,sy in ((-1,-1),(1,-1),(1,1),(-1,1))]+[p+n*(d+.002)+u2*sx*hw_+v2*sy*hh for sx,sy in ((-1,-1),(1,-1),(1,1),(-1,1))],[(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)],m,smooth_=False); rigid(o,wt); P.append(o)
# ---------- 열쇠 꾸러미 ----------
import random; random.seed(12); KM=[flat('KEY%d'%i,q,.35) for i,q in enumerate(((.62,.58,.46),(.50,.50,.52),(.40,.32,.22),(.66,.64,.62)))]
Lk=[]
def key(q,d,s,n,ln,m,rd):
    V=[];Fc=[]
    for (u0,u1,w0) in ((0,.020,rd),(.020,ln,.0034),(ln*.70,ln*.78,.0078),(ln*.86,ln*.94,.0070)):
        k0=len(V); V+=[q+d*uu+s*ww+n*tt for uu in (u0,u1) for ww in (-w0,w0) for tt in (-.0013,.0013)]; Fc+=[tuple(k0+z for z in f) for f in ((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3))]
    return geo('key',V,Fc,m,smooth_=False)
C0=Vector((-.150,-.215,hz-.085))
for ri,(dx,dz,R,cnt) in enumerate(((0,0,.040,15),(.034,-.035,.030,10),(-.030,-.030,.034,11))):
    C=C0+Vector((dx,-.004*ri,dz)); Lk.append(pipe('ring',[C+Vector((math.cos(t)*R,.005*math.sin(t),math.sin(t)*R)) for t in [2*math.pi*i/18 for i in range(18)]],.0026,KM[1],5,True))
    for i in range(cnt):
        t=-math.pi/2+random.uniform(-1.25,1.25); q=C+Vector((math.cos(t)*R,random.uniform(-.012,.012),math.sin(t)*R)); a=random.uniform(-.45,.45); d=Vector((math.sin(a),random.uniform(-.12,.12),-math.cos(a))).normalized(); s=Vector((math.cos(a),0,math.sin(a))); n=d.cross(s); Lk.append(key(q,d,s,n,random.uniform(.050,.095),KM[random.randrange(4)],random.uniform(.010,.015)))
Lk.append(pipe('cord',[C0+Vector((0,0,.040)),C0+Vector((.012,.004,.085)),C0+Vector((.055,.020,.150))],.0045,flat('CORD',(.34,.10,.09),.9)))
for o in Lk: rigid(o,lambda p:(('C_Hips',.6),('R_UpperLeg',.4)))
P+=Lk
# ---------- 다리: 왼쪽은 양복 바지, 오른쪽은 잠옷 ----------
def leg(S,m,lo,r1,seed):
    A,K,F=J(S+'_UpperLeg'),J(S+'_LowerLeg'),J(S+'_Foot'); V=[];U=[];Fc=[]; n=14; seg=16; ph=seed
    for i in range(seg+1):
        t=i/seg; z=A.z+.02+(lo-A.z-.02)*t
        if z>K.z: k=(A.z-z)/(A.z-K.z); X=A.x+(K.x-A.x)*k; Y=A.y+(K.y-A.y)*k
        else: k=(K.z-z)/(K.z-F.z); X=K.x+(F.x-K.x)*k; Y=K.y+(F.y-K.y)*k
        R=.088+(r1-.088)*t**.8
        for j in range(n+1): q=2*math.pi*j/n; w=.004*math.sin(i*1.9+q*2+ph)*(.5+t); V.append(Vector((X+math.cos(q)*(R+w),Y+math.sin(q)*(R+w)*1.08,z))); U.append((j/n,1-t))
    for i in range(seg):
        for j in range(n): a=i*(n+1)+j; Fc.append((a,a+1,a+n+2,a+n+1))
    o=geo('leg',V,Fc,m,U); rigid(o,lambda p:(lambda l,f:((S+'_UpperLeg',1-l),(S+'_LowerLeg',l*(1-f)),(S+'_Foot',l*f)))(smooth(K.z+.05,K.z-.05,p.z),smooth(F.z+.05,F.z-.05,p.z)*.4)); return o
P+=[leg('L',SUIT,an-.028,.064,1),leg('R',PAJ,an+.055,.060,2)]
SKN=MT['hand']
for S,lo in (('L',an-.02),('R',an-.03)):       # 발목
    F=J(S+'_Foot'); P.append(o:=pipe('ankle',[Vector((F.x,F.y+.004,an+.16)),Vector((F.x,F.y+.004,an+.03)),Vector((F.x,F.y+.004,lo))],.030,SKN if S=='R' else flat('SOCK',(.13,.12,.13),.95),10)); rigid(o,lambda p,S=S:((S+'_LowerLeg',smooth(an-.02,an+.06,p.z)),(S+'_Foot',1-smooth(an-.02,an+.06,p.z))))
# ---------- 신발: 한 걸음마다 다른 신발. 게임에서 하나씩 켜고 끈다 ----------
def shoe(S,L,wd,hh,cols,kind):       # L: 길이, wd: 너비, hh: 발등 높이
    F=J(S+'_Foot'); sx=1 if S=='L' else -1; cx_=F.x+sx*.004; heel=F.y+.055; n=22; out=[]
    def sole(t,g=0):                  # 바닥 둘레
        a=2*math.pi*t; y=heel-L/2-(L/2+g)*math.cos(a); f=(heel-y)/L; w=wd/2*(.80+.32*math.sin(min(1,max(0,f))*math.pi*.92-.35))+g; w=max(w,.004); return cx_+math.copysign(abs(math.sin(a))**.62,math.sin(a))*w+sx*.006*math.sin(f*3),y
    zb=0; th=dict(dress=.022,kid=.020,boot=.020,sandal=.016,bare=.0,slip=.016,taeo=.026)[kind]; mU=flat('SH_%s_U'%kind,cols[0],.45 if kind in('dress','boot') else .85); mS=flat('SH_%s_S'%kind,cols[1],.8); mT=flat('SH_%s_T'%kind,cols[2],.8)
    if th:
        V=[Vector((*sole(i/n,.004),z)) for z in (zb,zb+th) for i in range(n)]; out.append(geo('s',V,[(i,(i+1)%n,n+(i+1)%n,n+i) for i in range(n)]+[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))],mS,smooth_=False))
    def last(rows,m,nm='u',f0=0,f1=1):  # 발 모양: 앞코에서 뒤꿈치까지 반원을 이어 붙인다
        V=[];Fc=[]; nu,nv=11,len(rows)
        for f,h,w in rows:
            y=heel-L*(1-f)
            for iu in range(nu): a=math.pi*iu/(nu-1); V.append(Vector((cx_+sx*.006*math.sin((1-f)*3)-math.cos(a)*wd/2*w,y,zb+th*.8+h*max(0,math.sin(a))**.70)))
        for iv in range(nv-1):
            for iu in range(nu-1): a=iv*nu+iu; Fc.append((a,a+1,a+nu+1,a+nu))
        return geo(nm,V,Fc,m)
    if kind in('dress','kid','taeo','boot'):
        out.append(last([(0,hh*.18,.42),(.03,hh*.36,.66),(.10,hh*.50,.86),(.22,hh*.60,.98),(.36,hh*.72,.98),(.50,hh*.92,.90),(.60,hh*1.02,.84),(.72,hh*1.02,.80),(.86,hh*1.04,.78),(.96,hh*1.02,.66),(1.0,hh*.86,.45)],mU))
        if kind=='boot': out.append(pipe('shaft',[Vector((F.x,F.y,z)) for z in (hh*.8,an+.06,an+.16,an+.235)],.052,mU,12)); out.append(pipe('rim',[Vector((F.x+math.cos(t)*.053,F.y+math.sin(t)*.053,an+.235)) for t in [2*math.pi*i/12 for i in range(12)]],.004,mT,5,True))
        if kind in('kid','taeo'):
            for i in range(4): y=heel-L*(.62-.075*i); z=zb+th*.8+hh*(.80+.075*i); out.append(pipe('lace',[Vector((cx_-wd*.26,y,z-.012)),Vector((cx_,y-.004,z+.004)),Vector((cx_+wd*.26,y,z-.012))],.0030,mT,4))
            for e in (-1,1): out.append(geo('band',[Vector((cx_+e*wd*.485,heel-L*.38,th+hh*.10)),Vector((cx_+e*wd*.485,heel-L*.30,th+hh*.10)),Vector((cx_+e*wd*.40,heel-L*.24,th+hh*.70)),Vector((cx_+e*wd*.40,heel-L*.32,th+hh*.70))],[(0,1,2,3)],mT))
        if kind=='dress': out.append(geo('heel',[Vector((*sole(i/n,.004),z)) for z in (-.0,.0) for i in range(n)],[],mS)); out.append(pipe('toe',[Vector((cx_-math.cos(a)*wd*.47,heel-L*.78,th*.8+hh*.60*max(0,math.sin(a))**.7)) for a in [math.pi*i/8 for i in range(9)]],.0022,mT,4))
    if kind in('sandal','bare','slip'):
        ft=last([(.03,.012,.50),(.08,.020,.80),(.20,.026,.88),(.36,.036,.86),(.52,.054,.74),(.64,.074,.64),(.76,.080,.60),(.90,.066,.58),(.985,.040,.40)],SKN,'foot'); out.append(ft)
        for i in range(5): w=(-.38+.19*i)*sx; out.append(pipe('toe',[Vector((cx_-w*wd,heel-L*(.90),th+.012)),Vector((cx_-w*wd*1.04,heel-L*(1.0-.035*i),th+.010)),Vector((cx_-w*wd*1.04,heel-L*(1.045-.045*i),th+.007))],.0105-.0012*i,SKN,7))
        if kind=='sandal':
            for f,h in ((.80,.036),(.46,.062)): out.append(pipe('st',[Vector((cx_-math.cos(a)*wd*.50,heel-L*f,th*.6+h*max(0,math.sin(a))**.7)) for a in [math.pi*i/8 for i in range(9)]],.0075,mU,5))
        if kind=='slip': out.append(last([(.02,.030,.72),(.10,.046,.98),(.24,.056,1.04),(.40,.066,1.04),(.50,.074,1.02)],mU,'cap'))
    for o in out: rigid(o,lambda p,S=S:(lambda t:((S+'_LowerLeg',t),(S+'_Foot',1-t)))(smooth(an+.02,an+.10,p.z) if kind=='boot' else 0))
    return join(out,UP+'SHOE_%s_%s'%(S,kind.upper()))
SHOES=[]
for S in 'LR':
    SHOES+=[shoe(S,.265,.092,.074,((.085,.075,.072),(.05,.045,.042),(.12,.10,.09)),'dress'),shoe(S,.172,.072,.058,((.74,.20,.18),(.88,.87,.82),(.92,.90,.84)),'kid'),shoe(S,.270,.100,.082,((.16,.22,.19),(.10,.12,.11),(.60,.54,.30)),'boot'),shoe(S,.168,.070,.05,((.88,.52,.62),(.82,.80,.76),(.9,.8,.4)),'sandal'),shoe(S,.235,.086,.05,((.5,.4,.4),)*3,'bare')]
# ---------- 얼굴: 종이만 있고 뒤에는 아무것도 없다 ----------
Fk=[]; rr=random.Random(7); fc=H+Vector((0,-.052,.085))
def sheet(i,off,rot,sh,sc_):
    im=W+'/album/face%d.png'%i; m=bpy.data.materials.new(UP+'FACE%d'%i); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(im); t.image.name='lord_face%d'%i; nt.links.new(t.outputs[0],b.inputs['Base Color']); nt.links.new(t.outputs[1],b.inputs['Alpha']); b.inputs['Roughness'].default_value=.55; b.inputs['Metallic'].default_value=0; m.surface_render_method='BLENDED'; m.use_backface_culling=False
    V=[];U=[];Fc=[]; n=10; s=.300*sc_; bend=rr.uniform(.45,.85); cu=rr.uniform(-.018,.018)
    for iy in range(n+1):
        for ix in range(n+1):
            u,v=ix/n,iy/n; X,Z=(u-.5)*s,(v-.48)*s; cX=X*math.cos(rot)-Z*math.sin(rot); cZ=X*math.sin(rot)+Z*math.cos(rot); d=bend*X*X/.10+.12*max(0,abs(Z)-.06)+cu*(u-.5)*(v-.5)*4+.010*max(0,(.30-v)/.30)*rr.choice((.6,.8,1)); V.append(fc+Vector((cX+sh[0],-off+d,cZ+sh[1]))); U.append((u,v))
    for iy in range(n):
        for ix in range(n): a=iy*(n+1)+ix; Fc.append((a,a+1,a+n+2,a+n+1))
    o=geo(UP+'PAPER%d'%i,V,Fc,m,U); rigid(o,lambda p:(('C_Head',1),)); return o
PAPER=[sheet(i,(.074 if i==0 else .050-.0125*i),[.05,-.26,.30,-.52,.60,.16,-.80,.72,-.24][i],[(0,0),(.052,.018),(-.050,.022),(.060,-.040),(-.058,-.044),(.010,.058),(.076,.026),(-.074,.040),(.016,-.060)][i],[1.10,1.02,1.0,.96,1.0,1.02,.94,.98,.96][i]) for i in range(9)]
# ---------- 모으기, 키 늘리기 ----------
body=join([body]+P,UP+'BODY'); ob=[body]+SHOES+PAPER
def tall(p):                # 다리와 팔을 길게. 머리(종이)는 사람 크기 그대로라 더 작아 보인다
    p=p.copy(); 
    if p.z>an+.03: p.z=an+.03+(p.z-an-.03)*1.07 if p.z<hz else p.z+(hz-an-.03)*.07
    x=abs(p.x); a=abs(SH.x)+.02
    if x>a and p.z>SH.z-.2: p.x=math.copysign(a+(min(x,wr)-a)*1.16+max(0,x-wr),p.x)
    return p
for o in ob: warp_mesh(o,tall)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT')
hand={n for n in arm.data.edit_bones.keys() if any(k in n for k in ('Hand','Thumb','Index','Middle','Ring','Little'))}
for eb in arm.data.edit_bones:
    f=longhand if eb.name in hand else (lambda p:p.copy()); h,t=tall(f(eb.head)),tall(f(eb.tail)); eb.use_connect=False; eb.head,eb.tail=h,(t if (t-h).length>.002 else h+Vector((0,0,.01)))
bpy.ops.object.mode_set(mode='OBJECT')
Sk=c['tall']/(H.z+.07*(hz-an-.03)+.24)
for o in [arm]+ob: o.scale=(Sk,)*3
bpy.ops.object.select_all(action='DESELECT')
for o in [arm]+ob: o.select_set(True)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
for o in ob:
    for m in list(o.modifiers): o.modifiers.remove(m)
    o.modifiers.new('a','ARMATURE').object=arm; o.parent=arm
bpy.context.view_layer.update(); bring=mover(arm); w,i,s=c['anim']
if '--quick' in sys.argv: bring('xy/'+w,'walk',True,cut_=(8,9)); bring('static/'+i,'idle',False,cut_=(1,2)); bring('static/'+s,'sit',False,cut_=(1,2))
else: bring('xy/'+w,'walk',True); bring('static/'+i,'idle',False,2,(1,241)); bring('static/'+s,'sit',False,2,(1,121))
for pb in arm.pose.bones: pb.matrix_basis=Matrix()
for o in SHOES: o.hide_render=not (o.name.endswith('L_DRESS') or o.name.endswith('R_KID'))
sc.frame_set(0); bpy.ops.object.select_all(action='DESELECT'); arm.name=UP+'ARM'
for o in [arm]+ob: o.select_set(True)
bpy.context.view_layer.objects.active=arm; D_=W+'/%s/'%NAME; bpy.ops.wm.save_as_mainfile(filepath=D_+NAME+'.blend')
if '--quick' not in sys.argv: bpy.ops.export_scene.gltf(filepath=D_+NAME+'.glb',export_format='GLB',export_yup=True,use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_morph=False,export_image_format='AUTO',export_optimize_animation_size=True,export_materials='EXPORT',export_vertex_color='NONE'); print('완성',os.path.getsize(D_+NAME+'.glb'))
print({o.name:len(o.data.polygons) for o in ob}); print('키',round(max(v.co.z for o in PAPER for v in o.data.vertices),3))

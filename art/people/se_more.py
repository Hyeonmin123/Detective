# 나중에 더한 사람들의 옷가지와 소품: 모자 떼기, 옷깃, 반코트 자락, 목도리, 모자, 가방 (se_make.py가 쓴다)
from se_lib import *
from mathutils.bvhtree import BVHTree
import se_hair
import random
def tree(body,key):         # 그 재질의 면만으로 만든 나무와 면, 점
    me=body.data; V=[v.co.copy() for v in me.vertices]; F=[tuple(p.vertices) for p in me.polygons if key in me.materials[p.material_index].name]; return BVHTree.FromPolygons(V,F),F,V
def follow(o,body,T,F,V):   # 가장 가까운 옷 점의 뼈 무게를 따른다
    o.vertex_groups.clear(); G={}
    for v in o.data.vertices:
        f=F[T.find_nearest(v.co)[2]]; k=min(f,key=lambda i:(V[i]-v.co).length)
        for e in body.data.vertices[k].groups:
            n=body.vertex_groups[e.group].name
            if n not in G: G[n]=o.vertex_groups.new(name=n)
            G[n].add([v.index],e.weight,'REPLACE')
    return o
def ribbon(name,P,N,w,th,m):   # 길을 따라가는 납작한 띠. P=자리, N=바깥쪽
    V=[];Fc=[];n=len(P)
    for i,p in enumerate(P):
        t=(P[min(n-1,i+1)]-P[max(0,i-1)]).normalized(); s=t.cross(N[i]).normalized(); V+=[p-s*w,p-s*w+N[i]*th,p+s*w+N[i]*th,p+s*w]
    for i in range(n-1):
        for j in range(4): a,b=i*4+j,i*4+(j+1)%4; Fc.append((a,b,b+4,a+4))
    return geo(name,V,Fc,m)
def rbox(name,c0,c1,r,m,bulge=.0):  # 모서리를 둥글린 상자
    b=bmesh.new(); bmesh.ops.create_cube(b,size=1); C=(Vector(c0)+Vector(c1))/2; S_=Vector(c1)-Vector(c0)
    for v in b.verts: v.co=C+Vector((v.co.x*S_.x,v.co.y*S_.y,v.co.z*S_.z))
    bmesh.ops.bevel(b,geom=list(b.edges)+list(b.verts),offset=r,segments=3,profile=.6,affect='EDGES'); me=bpy.data.meshes.new(name); b.to_mesh(me); b.free(); me.materials.append(m); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    return o
def nohood(body):           # 후드티에서 모자와 끈을 뗀다 (무늬 자리로 고른다)
    ids={i for i,m in enumerate(body.data.materials) if m and 'TOP' in m.name}
    def t(f,b):
        if f.material_index not in ids: return False
        u=sum(l[cut.uv].uv.x for l in f.loops)/len(f.loops); v=sum(l[cut.uv].uv.y for l in f.loops)/len(f.loops)
        return (.235<u<.765 and v>.575) or ((.345<u<.366 or .634<u<.655) and v>.375)
    cut(body,t)
def slimarm(body,b0,k):
    a=b0[B+'L_UpperArm']; ids={i for i,m in enumerate(body.data.materials) if m and 'TOP' in m.name}; vs={i for p in body.data.polygons if p.material_index in ids for i in p.vertices}
    for i in vs:
        v=body.data.vertices[i]; t=smooth(.15,.24,abs(v.co.x))
        if t: q=1-(1-k)*t; v.co.y=a.y+(v.co.y-a.y)*q; v.co.z=a.z-.008+(v.co.z-a.z+.008)*q
def coat(body,b0,tgt):      # 윗옷 아랫단을 무릎 위까지 늘인다. 다리를 따라 조금 움직인다
    hz=b0[B+'C_Hips'].z; ids={i for i,m in enumerate(body.data.materials) if m and 'TOP' in m.name}; vs={i for p in body.data.polygons if p.material_index in ids for i in p.vertices if abs(body.data.vertices[i].co.x)<.3}; top=hz+.02; hem=min(body.data.vertices[i].co.z for i in vs)
    GL,GR=[body.vertex_groups.get(B+s+'_UpperLeg') or body.vertex_groups.new(name=B+s+'_UpperLeg') for s in 'LR']; cy=b0[B+'C_Hips'].y
    for i in vs:
        v=body.data.vertices[i]
        if v.co.z<top:
            t=(top-v.co.z)/(top-hem); v.co.z=top-(top-tgt)*t; v.co.x*=1+.10*t; v.co.y=cy+(v.co.y-cy)*(1+.22*t); w=.62*smooth(.10,1,t); s=smooth(-.09,.09,v.co.x)
            for e in list(v.groups): body.vertex_groups[e.group].add([i],e.weight*(1-w),'REPLACE')
            for g,k in ((GL,s),(GR,1-s)):
                old=[e.weight for e in v.groups if e.group==g.index]; g.add([i],(old[0] if old else 0)+w*k,'REPLACE')
def neck(body,b0):          # 방위와 높이마다 목살까지의 거리
    T,_,_=tree(body,'BODY'); c0=b0[B+'C_Neck']
    def r(a,z):
        d=Vector((math.sin(a),-math.cos(a),0)); C=Vector((c0.x,c0.y+.004,z)); h=T.ray_cast(C+d*.30,-d,.30); return max(.045,min(.095,(h[0]-C).length)) if h[0] is not None else .055
    return r,c0
def collar(body,b0,col,h=.050):
    r,c0=neck(body,b0); V=[];Fc=[]; n=40; m=flat('COLLAR',col,.9); zs=((-.085,.066,0),(-.052,.042,0),(-.030,.024,0),(-.012+h*.5,.016,0),(-.012+h,.015,0),(-.012+h+.003,.011,0),(-.012+h,.007,0),(-.030,.006,0))
    for i in range(n+1):
        a=math.radians(7)+(2*math.pi-math.radians(14))*i/n; d=Vector((math.sin(a),-math.cos(a),0)); fr=.5+.5*math.cos(a)
        for dz,off,_ in zs: z=c0.z+dz-(.014*fr if dz>-.05 else .030*fr); V.append(Vector((c0.x,c0.y+.004,z))+d*(r(a,max(z,c0.z-.02))+off+.004*fr))
    k=len(zs)
    for i in range(n):
        for j in range(k-1): a=i*k+j; Fc.append((a,a+k,a+k+1,a+1))
    o=geo('collar',V,Fc,m); rigid(o,lambda p:(('C_UpperChest',1-smooth(c0.z-.03,c0.z+.05,p.z)*.6),('C_Neck',smooth(c0.z-.03,c0.z+.05,p.z)*.6))); return [o]
def scarf(body,b0,col):
    r,c0=neck(body,b0); rng=random.Random(5); m=flat('SCARF',col,.95); m2=flat('SCARF2',tuple(q*.80 for q in col),.95); L=[]
    for k,(dz,off,rad_,tl) in enumerate(((-.012,.030,.027,.10),(.022,.026,.024,-.14))):
        V=[];Fc=[]; n,q=44,12
        for i in range(n):
            a=2*math.pi*i/n; d=Vector((math.sin(a),-math.cos(a),0)); C=Vector((c0.x,c0.y+.004,c0.z+dz+tl*.12*math.cos(a+k)))+d*(r(a,c0.z+.01)+off); w=1+.16*math.sin(a*3+k)+.08*math.sin(a*7+2*k)
            for j in range(q): b=2*math.pi*j/q; rr=rad_*w*(1+.07*math.cos(b*4)); V.append(C+d*math.cos(b)*rr*.82+Vector((0,0,1))*math.sin(b)*rr)
        for i in range(n):
            for j in range(q): Fc.append((i*q+j,i*q+(j+1)%q,((i+1)%n)*q+(j+1)%q,((i+1)%n)*q+j))
        L.append(geo('scarf',V,Fc,m if k else m2))
    T,F,V0=tree(body,'TOP')
    for x0,x1,ln,w in ((.022,.045,.27,.040),(-.004,-.012,.21,.036)):
        P=[];N=[]
        for i in range(12):
            t=i/11; x=x0+(x1-x0)*t; z=c0.z-.022-ln*t; h=T.ray_cast(Vector((x,-1,z)),Vector((0,1,0))); y=(h[0].y if h[0] is not None else -.09)-.010-.016*(1-t)**2; P.append(Vector((x,min(y,c0.y-.075) if t<.25 else y,z))); N.append(Vector((x*2,-1,0)).normalized())
        for _ in range(30):
            for i in range(1,11): P[i].y=min(P[i].y,(P[i-1].y+P[i+1].y)/2)
        L.append(ribbon('scarfend',P,N,w,.011,m if x0>0 else m2))
    for o in L[:2]: rigid(o,lambda p:(('C_UpperChest',.55),('C_Neck',.45)))
    for o in L[2:]: rigid(o,lambda p:(('C_UpperChest',1),))
    return L
def strap(body,T,F,V0,pts,w,m,off=.004):   # pts=[(x,z,앞 -1 뒤 1)...] 를 옷 겉에 붙여 잇는다
    P=[];N=[]
    for x,z,s in pts:       # s가 0이면 위에서 내려다본 자리(어깨 위). 그때 z 자리에는 앞뒤 위치를 적는다
        h=T.ray_cast(Vector((x,s*1.0,z)),Vector((0,-s,0))) if s else T.ray_cast(Vector((x,z,2)),Vector((0,0,-1)))
        if h[0] is None: continue
        n=Vector((x*.8,s,.15)).normalized() if s else Vector((x*.5,0,1)).normalized(); P.append(h[0]+(Vector((0,s*off,0)) if s else n*off)); N.append(n)
    Q=[];M=[]
    for i in range(len(P)-1):
        for k in range(4): Q.append(P[i].lerp(P[i+1],k/4)); M.append(N[i].lerp(N[i+1],k/4).normalized())
    Q.append(P[-1]); M.append(N[-1]); return follow(ribbon('strap',Q,M,w,.0065,m),body,T,F,V0)
def shoulder(T,b0,x):       # 어깨 위 옷의 높이. 목둘레 구멍으로 빠지면 바깥으로 옮겨 다시 잰다
    a=b0[B+'L_UpperArm']
    while True:
        h=T.ray_cast(Vector((x,a.y,2)),Vector((0,0,-1)))[0]
        if h is not None and h.z>a.z-.03: return abs(x),h.z
        x+=math.copysign(.006,x)
def bag(body,b0,k):
    T,F,V0=tree(body,'TOP'); nk=b0[B+'C_Neck'].z; hz=b0[B+'C_Hips'].z; m=flat('BAG',k['col'],.85); m2=flat('BAG2',tuple(q*.72 for q in k['col']),.85); mt=flat('BUCKLE',(.62,.58,.48),.4,.0); L=[]
    if k['kind'] in ('back','school'):
        by=max(T.ray_cast(Vector((x,1,z)),Vector((0,-1,0)))[0].y for x in (-.05,0,.05) for z in (hz+.12,hz+.22,nk-.12)); sm=k['kind']=='school'; w,z0,z1,d=(.135,hz+.075,nk-.075,.115) if sm else (.150,hz+.055,nk-.045,.150)
        L.append(rbox('bag',(-w,by-.004,z0),(w,by+d,z1),.030 if sm else .045,m)); L.append(rbox('flap',(-w*1.01,by+.006,z1-(z1-z0)*.52),(w*1.01,by+d+.008,z1+.006),.032 if sm else .046,m2)); L.append(rbox('pocket',(-w*.72,by+d-.02,z0+.018),(w*.72,by+d+.026,z0+(z1-z0)*.42),.018,m if sm else m2))
        for sx in (-1,1): L.append(rbox('buckle',(sx*w*.5-.012,by+d+.006,z1-(z1-z0)*.56),(sx*w*.5+.012,by+d+.016,z1-(z1-z0)*.47),.003,mt))
        L.append(pipe('grab',[Vector((math.cos(t)*.035,by+.03,z1+.002+math.sin(t)*.026)) for t in [math.pi*i/8 for i in range(9)]],.006,m2))
        for o in L: rigid(o,lambda p:(('C_UpperChest',.7),('C_Chest',.3)))
        for sx in (-1,1):
            xs,sh=shoulder(T,b0,sx*.088); ay=b0[B+'L_UpperArm'].y
            L.append(strap(body,T,F,V0,[(sx*(xs-.006),sh-.055,1),(sx*xs,ay+.020,0),(sx*xs,ay-.022,0),(sx*xs,sh-.050,-1),(sx*.092,nk-.13,-1),(sx*.098,nk-.20,-1),(sx*.110,nk-.26,-1),(sx*.128,hz+.17,-1),(sx*.142,hz+.13,-1),(sx*.142,hz+.12,1),(sx*.125,hz+.115,1)],.019,m2))
    else:                   # 어깨에 비껴 멘 가방
        x0=min(V0[i].x for f in F for i in f if abs(V0[i].z-(hz-.05))<.05 and abs(V0[i].x)<.3); L.append(rbox('bag',(x0-.090,-.070,hz-.180),(x0-.004,.150,hz+.030),.026,m)); L.append(rbox('flap',(x0-.096,-.074,hz-.075),(x0-.002,.154,hz+.036),.024,m2)); L.append(rbox('clasp',(x0-.102,.022,hz-.088),(x0-.090,.058,hz-.058),.003,mt))
        for o in L: rigid(o,lambda p:(('C_Hips',1),))
        xs,sh=shoulder(T,b0,.080); ay=b0[B+'L_UpperArm'].y; dn=[(.060,nk-.10),(.034,nk-.16),(.000,nk-.225),(-.040,nk-.30),(-.080,hz+.14),(-.120,hz+.07),(-.152,hz+.015)]
        L.append(strap(body,T,F,V0,[(x,z,1) for x,z in dn[::-1]]+[(xs-.004,sh-.050,1),(xs,ay+.020,0),(xs,ay-.022,0),(xs-.004,sh-.050,-1)]+[(x,z,-1) for x,z in dn],.013,m2,.007))
    return L
def hat(k,hair,ez):         # 심은 머리(se_hair.LAST) 위에 씌운다. 모자 속 머리는 눌러 넣는다
    K=se_hair.LAST; kind=k['kind']; m=flat('HAT',k['col'],.95); m2=flat('HAT2',k.get('band') or tuple(q*.78 for q in k['col']),.95); wrap=lambda a:(a+180)%360-180; crv,dv=se_hair.crv,se_hair.dv
    rim={'beanie':[(0,.056),(45,.040),(85,.004),(120,-.012),(180,-.016)],'cap':[(0,.062),(50,.052),(90,.036),(180,.012)],'fedora':[(0,.060),(60,.056),(100,.048),(180,.036)]}[kind]; re_=lambda az:K.el(az,ez+crv(rim,abs(wrap(az))))
    for v in hair.data.vertices:
        d=v.co-K.C; r=d.length; u=d/r; az=math.degrees(math.atan2(u.x,-u.y)); lim=K.r(u)+.0095
        if v.co.z>ez+crv(rim,abs(wrap(az)))-.004 and r>lim: v.co=K.C+u*lim
    V=[];Fc=[];U=[]; na,ne=96,16; L=[]; tz=K.p(Vector((0,0,1)),.0).z
    for i in range(na):
        az=-180+360*i/na; e=dv(az,re_(az)); top=dv(180,80 if kind!='beanie' else 72)
        for j in range(ne+1):
            t=j/ne; d=se_hair.sl(e,top,t); h=.0175
            if kind=='beanie': h=(.0215 if t<.30 else .0170)+(.0010 if i%2 else 0)+.012*smooth(.55,1,t)
            p=K.p(d,h)
            if kind=='cap': p.z+=.010*smooth(.25,.8,t)
            if kind=='fedora': f=smooth(.0,.55,t); p.z+=(.030-.022*math.exp(-(p.x/.026)**2)*smooth(.4,1,t))*f; p.x*=1+.05*f
            V.append(p)
    for i in range(na):
        for j in range(ne): a,b=i*(ne+1)+j,((i+1)%na)*(ne+1)+j; Fc.append((a,b,b+1,a+1))
    o=geo('hat',V,Fc,m); L.append(o)
    if kind in ('beanie','fedora'):    # 접은 단 또는 띠
        o.data.materials.append(m2)
        for p in o.data.polygons: p.material_index=1 if (p.index%ne)<(5 if kind=='beanie' else 4) else 0
    if kind=='fedora':
        V=[];Fc=[]
        for i in range(na):
            az=-180+360*i/na; a=math.radians(az); p=K.p(dv(az,re_(az)),.0165); d=Vector((math.sin(a),-math.cos(a),0)); w=.048+.012*abs(math.cos(a))
            for q,up in ((0,.004),(.35,.000),(.75,.000),(1,.006-.010*max(0,math.cos(a))),(1,.002-.010*max(0,math.cos(a))),(.4,-.004),(0,-.002)): V.append(p+d*w*q+Vector((0,0,up)))
        for i in range(na):
            for j in range(6): a,b=i*7+j,((i+1)%na)*7+j; Fc.append((a,b,b+1,a+1))
        L.append(geo('brim',V,Fc,m))
    if kind=='cap':
        V=[];Fc=[]; n=26
        for i in range(n+1):
            az=-66+132*i/n; a=math.radians(az); p=K.p(dv(az,re_(az)+2.5),.0125); w=.066*math.cos(a*1.30)**.55 if abs(az)<66 else 0
            for q in (0,.5,1): V.append(p+Vector((0,-w*q,-.004-.016*q-.012*(abs(az)/66)**2*q)))
            for q in (1,.5,0): V.append(p+Vector((0,-w*q,-.008-.016*q-.012*(abs(az)/66)**2*q)))
        for i in range(n):
            for j in range(5): Fc.append((i*6+j,i*6+6+j,i*6+7+j,i*6+1+j))
        L.append(geo('visor',V,Fc,m2)); L.append(rbox('button',(-.008,K.C.y+.004,tz+.022),(.008,K.C.y+.020,tz+.034),.004,m2))
        if 'mark' in k:     # 앞에 붙은 작은 표
            V=[];Fc=[]
            for i in range(9):
                for j in range(4): az=-17+34*i/8; V.append(K.p(dv(az,re_(az)+9+17*j/3),.0225)+Vector((0,0,.004+.004*j/3)))
            for i in range(8):
                for j in range(3): Fc.append((i*4+j,i*4+4+j,i*4+5+j,i*4+1+j))
            L.append(geo('mark',V,Fc,flat('MARK',k['mark'],.8)))
    for o in L: rigid(o,lambda p:(('C_Head',1),))
    return L
def armpit(body,b0,m):       # 조끼 진동 둘레 안쪽에 소매 색 덩이를 넣어 뒤에서 속이 비쳐 보이지 않게 한다
    L=[]
    for sg,S_,D,R,k in [(s,t,*u) for s,t in ((1,'L'),(-1,'R')) for u in (((.004,.004,-.034),(.066,.052,.070),.55),((.010,.026,-.096),(.052,.054,.076),.25))]:
        C=b0[B+S_+'_UpperArm']+Vector((sg*D[0],D[1],D[2])); V=[];Fc=[];U=[]; n,q=9,14
        for i in range(n+1):
            a=math.pi*i/n
            for j in range(q+1): t=2*math.pi*j/q; V.append(C+Vector((sg*math.cos(a)*R[0],math.sin(a)*math.cos(t)*R[1],math.sin(a)*math.sin(t)*R[2]))); U.append((.02+.10*j/q,.70+.08*i/n))
        for i in range(n):
            for j in range(q): a=i*(q+1)+j; Fc.append((a,a+1,a+q+2,a+q+1))
        o=geo('armpit',V,Fc,m,U); rigid(o,lambda p,s=S_,k=k:(('C_UpperChest',1-k),(s+'_UpperArm',k))); L.append(o)
    return L
def jaw(face,body,H,ez,m):        # 다른 견본의 얼굴을 얹은 사람: 턱 밑에서 목 안쪽까지 살을 이어 검은 틈을 막는다
    me=face.data; cnt={}
    ids={i for i,k in enumerate(me.materials) if k and k.name.endswith('_FACE')}
    pos=lambda v:tuple(round(x,5) for x in me.vertices[v].co)
    for p in me.polygons:
        if p.material_index in ids:
            n=len(p.vertices)
            for i in range(n): e=tuple(sorted((pos(p.vertices[i]),pos(p.vertices[(i+1)%n])))); cnt[e]=cnt.get(e,0)+1
    E=[e for e,k in cnt.items() if k==1 and max(e[0][2],e[1][2])<ez-.035 and not (abs(e[0][0])<.032 and e[0][1]<-.088)]; V=[];Fc=[]; C=H+Vector((0,.004,0)); rim=[v.co for p_ in body.data.polygons if 'BODY' in body.data.materials[p_.material_index].name for v in [body.data.vertices[i] for i in p_.vertices] if abs(v.co.x)<.012 and v.co.y<H.y-.02 and H.z-.12<v.co.z<min(e[0][2] for e in E)+.004]; rz=max(q.z for q in rim)
    for a,b in E:
        i=len(V)
        for q in (a,b):
            q=Vector(q)
            for t,k in ((0,0),(.18,.5),(.42,1.),(1.,1.6)): V.append(Vector((q.x+(C.x-q.x)*t,q.y+(C.y-q.y)*t,q.z+(rz-.010-q.z)*k)))
        for k in range(3): Fc.append((i+k,i+k+1,i+k+5,i+k+4))
    o=geo('jaw',V,Fc,m,[(.5,.12)]*len(V)); bm=bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bm.to_mesh(o.data); bm.free(); rigid(o,lambda p:(('C_Head',1),)); return [o]

# 안경, 가방, 신분증, 휴대폰
GLASS=[]
def mesh(name,V,F,mat,uv=None):
    m=bpy.data.meshes.new(name); m.from_pydata(V,[],F); o=bpy.data.objects.new(name,m); sc.collection.objects.link(o); u=m.uv_layers.new(name='UVChannel_1')
    if uv:
        for l in m.loops: u.data[l.index].uv=uv[l.vertex_index]
    m.materials.append(mat); m.update(); return o
def tube(name,pts,r,mat,closed=False,n=8,flat_=1.):
    V=[];F=[];N=len(pts); pts=[Vector(p) for p in pts]
    for i,p in enumerate(pts):
        t=(pts[(i+1)%N]-pts[i-1] if closed else pts[min(i+1,N-1)]-pts[max(i-1,0)]).normalized(); a=t.cross(Vector((0,1,.01))).normalized() if abs(t.y)<.8 else t.cross(Vector((0,0,1))).normalized(); b=t.cross(a)
        for j in range(n): q=2*math.pi*j/n; V.append(p+a*math.cos(q)*r+b*math.sin(q)*r*flat_)
    for i in range(N if closed else N-1):
        for j in range(n): F.append((i*n+j,i*n+(j+1)%n,((i+1)%N)*n+(j+1)%n,((i+1)%N)*n+j))
    if not closed: F+= [tuple(range(n))[::-1],tuple(range((N-1)*n,N*n))]
    return mesh(name,V,F,mat)
if W=='dg':
    fr=flat('FRAME',(.012,.012,.013),.8); ln=flat('LENS',(.8,.9,1.),.03,.09); FB=BVHTree.FromPolygons([v.co for v in head.data.vertices],[tuple(p.vertices) for p in head.data.polygons])
    ez=E['L'].z-.003; hit=lambda o,d:FB.ray_cast(Vector(o),Vector(d))[0]
    ny=hit((0,-1,ez+.002),(0,1,0)).y; gy=ny-.0045; print('콧등',ny,'눈',E['L'].y)
    def rim(cx,s):      # 둥근 네모
        P=[]
        for i in range(40):
            t=2*math.pi*i/40; c,q=math.cos(t),math.sin(t); x=.0255*math.copysign(abs(c)**.72,c); z=.0195*math.copysign(abs(q)**.78,q)-(.0015 if q<0 else 0); X=cx+x; P.append((X,gy+.16*X*X/.06*.5+.0*z,ez-.001+z))
        return P
    for s in (1,-1):
        cx=s*.0335; R=rim(cx,s); GLASS.append(tube('rim',R,.00135,fr,True,8,1.25)); c=Vector((cx,sum(p[1] for p in R)/40,ez)); GLASS.append(mesh('lens',[c]+[c.lerp(Vector(p),.965) for p in R],[(0,1+i,1+(i+1)%40) for i in range(40)],ln))
        hx=s*.0605; hy=gy+.08*hx*hx/.06+.001; P=[(hx-s*.002,hy-.001,ez+.010)]
        for yy in (-.095,-.075,-.05,-.03,-.012,.0):
            h=hit((s*.3,yy,ez+.010-.02*max(0,yy+.05)),(-s,0,0)); w=abs(h.x) if h else .075; P.append((s*(max(w+.0022,.0615 if yy>-.09 else .062)),yy,ez+.010-.02*max(0,yy+.05)))
        P[1:]=[(s*max(abs(p[0]),.0620),p[1],p[2]) for p in P[1:]]; P.append((P[-1][0]-s*.001,.014,ez-.010)); GLASS.append(tube('temple',P,.0013,fr,False,8,1.9))
    GLASS.append(tube('bridge',[(-.0095,gy+.0005,ez+.003),(-.005,gy-.0012,ez+.0062),(0,gy-.0016,ez+.0070),(.005,gy-.0012,ez+.0062),(.0095,gy+.0005,ez+.003)],.0013,fr))
    # 노트북 가방: 왼쪽 어깨에서 오른쪽 허리로 멘다
    st=flat('STRAP',(.018,.019,.021),.8); bg=flat('BAG',(.014,.015,.017),.72); C=Vector((0,.02,1.22)); A_=Vector((.115,.0,1.50))-C; ax=A_.normalized(); ay=Vector((0,1,0)); Pn=[]
    for i in range(64):
        t=2*math.pi*i/64; d=ax*math.cos(t)*.62+ay*math.sin(t)*.40; d=d.normalized(); h=TORSO.ray_cast(C+d*.9,-d); Pn.append((h[0],h[1],d) if h[0] else None)
    good=[q for q in Pn if q]; rr=[(q[0]-C).length for q in good]; m_=len(good); print('끈',m_)
    rs=[max(sum(rr[(i+j)%m_] for j in (-2,-1,0,1,2))/5,rr[i])+.004 for i in range(m_)]; pn=ax.cross(ay).normalized(); V=[];F=[]
    for q,r_ in zip(good,rs):
        p=C+q[2]*r_
        for a,b in ((-.018,0),(.018,0),(.018,.003),(-.018,.003)): V.append(p+pn*a+q[2]*b)
    for i in range(m_):
        k=(i+1)%m_
        for j in range(4): F.append((i*4+j,i*4+(j+1)%4,k*4+(j+1)%4,k*4+j))
    extra['down'].append(mesh('strap',V,F,st))
    extra['down'].append(box('bag',bg,Vector((-.185,.175,.86)),Vector((.62,.78,0)).normalized(),Vector((-.78,.62,0)).normalized(),Vector((0,0,1)),(.36,.07,.27),.012))
    extra['down'].append(box('flap',bg,Vector((-.222,.200,.915)),Vector((.62,.78,0)).normalized(),Vector((-.78,.62,0)).normalized(),Vector((0,0,1)),(.33,.012,.15),.004))
if W=='yg':
    h,f,a,n=frame('up'); wl=flat('WALLET',(.022,.014,.010),.45); cm=mk('CARD','yg_id.png',rough=.35)
    face=Vector((.0,-1,-.05)).normalized(); up=Vector((.06,0,1)); up=(up-face*up.dot(face)).normalized(); rt=up.cross(face).normalized()
    c=(h['Finger11']+h['Finger21']+h['Finger3'])/3+up*.013+face*.022; print('신분증',c,'손',h['Hand'])
    extra['up'].append(box('wallet',wl,c,rt,up,face,(.078,.112,.007))); q=c+face*.0042; x,z=.034,.0478
    extra['up'].append(mesh('card',[q-rt*x-up*z,q+rt*x-up*z,q+rt*x+up*z,q-rt*x+up*z],[(0,1,2,3)],cm,[(1,0),(0,0),(0,1),(1,1)]))
if W=='mj':
    ph=flat('PHONE',(.012,.012,.014),.25)
    for k in kinds:
        h,f,a,n=frame(k); s_=1 if (h['Finger02']-h['Finger1']).dot(n)>0 else -1; mid=(h['Finger1']+h['Finger2']+h['Finger3'])/3
        c=mid+f*.030+n*s_*.017; extra[k].append(box('phone',ph,c,a,f,n,(.072,.148,.0085),.003))

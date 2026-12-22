import os
# 얼굴 칠하기: UV의 점마다 얼굴의 어느 자리인지 구해서 색을 정한다 (처음 자세 기준)
from fc_base import *
from PIL import Image
OUT=os.environ['OUT_DIR']+'/'
rng=np.random.default_rng(5); GR=rng.random((64,64,64))
def noise(P,f,o=0):
    q=P*f+o*7.3; i=np.floor(q).astype(int); t=q-i; t=t*t*(3-2*t); r=0
    for a in (0,1):
        for b in (0,1):
            for c in (0,1):
                r=r+GR[(i[...,0]+a)%64,(i[...,1]+b)%64,(i[...,2]+c)%64]*np.where(a,t[...,0],1-t[...,0])*np.where(b,t[...,1],1-t[...,1])*np.where(c,t[...,2],1-t[...,2])
    return r
def fbm(P,f,n=4): return sum(noise(P,f*2**k,k)/2**k for k in range(n))/sum(1/2**k for k in range(n))
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def paint(W,S,EC,ER_,MZ,HCY,N=2048,name='dg_face.png'):
    """W: 얼굴형을 더한 꼭짓점(처음 자세, 배율 S 포함), EC: 두 눈 가운데, ER_: 눈알 반지름"""
    T,U=uvs(); ez=EC[0][2]
    ids=[k for k,(f,g) in enumerate(zip(F,G)) if g=='body' and all(W[i][2]>ez-0.20*S for i in f) and all(abs(W[i][0])<0.13*S for i in f)]
    uv=np.array([T[i] for k in ids for i in U[k]]); lo,hi=uv.min(0),uv.max(0); sz=(hi-lo).max()*1.01; lo=lo-0.004
    mv=lambda n:np.linalg.norm(tg(n),axis=1)
    A=np.zeros((len(V),3)); A[:,0]=mv('mouth/mouth-upperlip-volume-incr'); A[:,1]=mv('mouth/mouth-lowerlip-volume-incr'); A/=np.maximum(A.max(0),1e-9)
    pos=np.zeros((N,N,3)); att=np.zeros((N,N,3)); cov=np.zeros((N,N),bool)
    for k in ids:
        f=F[k]; q=(np.array([T[i] for i in U[k]])-lo)/sz*N
        for t in ([0,1,2],[0,2,3]) if len(f)==4 else ([0,1,2],):
            a,b,c=q[t]; d=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
            if abs(d)<1e-9: continue
            x0,y0=np.floor(np.minimum(np.minimum(a,b),c)-1).astype(int); x1,y1=np.ceil(np.maximum(np.maximum(a,b),c)+1).astype(int)
            x0=max(x0,0);y0=max(y0,0);x1=min(x1,N-1);y1=min(y1,N-1)
            X,Y=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5)
            w1=((X-a[0])*(c[1]-a[1])-(c[0]-a[0])*(Y-a[1]))/d; w2=((b[0]-a[0])*(Y-a[1])-(X-a[0])*(b[1]-a[1]))/d; w0=1-w1-w2
            m=(w0>-.02)&(w1>-.02)&(w2>-.02)
            if not m.any(): continue
            B=np.stack([w0,w1,w2],-1)[m]; I=[f[i] for i in t]; yy=(N-1-(np.arange(y0,y1+1)))[:,None].repeat(X.shape[1],1)[m]; xx=np.arange(x0,x1+1)[None].repeat(X.shape[0],0)[m]
            pos[yy,xx]=B@W[I]; att[yy,xx]=B@A[I]; cov[yy,xx]=True
    P=pos[cov]/S; L=att[cov]; e=np.array(EC)/S; ez=e[0][2]; r=ER_/S; x,y,z=P.T; ax=np.abs(x); h=z-ez
    C=lambda *c:np.array(c)/255.
    col=np.tile(C(216,174,148),(len(P),1))
    def mixc(c,m): nonlocal col; col=col+(C(*c)-col)*np.clip(m,0,1)[:,None]
    g=lambda cx,cz,sx,sz:np.exp(-(((ax-cx)/sx)**2+((h-cz)/sz)**2)/2)
    front=ss(-0.02,-0.06,y)
    mixc((222,184,152),0.5*g(0,.055,.05,.025)*front)
    red=0.55*g(.040,-.040,.020,.016)+0.5*g(0,-.040,.013,.012)+0.25*g(0,-.092,.018,.010); mixc((206,140,120),red*front*(0.6+0.5*fbm(P,60)))
    mixc((205,140,122),0.5*ss(.071,.078,ax)*ss(-.05,-.03,h)*ss(.03,.015,h))     # 귀
    ex=abs(e[0][0]); mixc((178,130,112),front*(0.42*g(ex,-.017,.015,.0065)+0.35*g(ex-.017,-.004,.006,.012)+0.30*g(ex,.012,.018,.006)))
    # 수염 자국
    jaw=front*ss(-.045,-.062,h)*(1-ss(.045,.066,ax))*(1-ss(-.105,-.125,h)); lipz=-.066
    st=noise(P,1500)*0.6+noise(P,900,3)*0.4; mixc((150,128,116),jaw*(0.16+0.35*ss(.55,.8,st)))
    # 얼룩, 모공
    col*=(1+0.07*(fbm(P,35)-.5)+0.05*(fbm(P,160,3)-.5)+0.05*(noise(P,1100,2)-.5))[:,None]
    # 입술
    edge=.10*(fbm(P,240)-.5); up,dn=ss(.34,.66,L[:,0]+edge)*ss(.0262,.0150,ax),ss(.34,.68,L[:,1]+edge)*ss(.0255,.0185,ax); mixc((172,116,103),0.62*up); mixc((186,126,112),0.55*dn)
    mz=MZ/S-ez; mixc((74,40,36),ss(.0022,.0004,np.abs(h-mz))*ss(.027,.022,ax)*ss(.0,.3,L.max(1)+.15)*front)
    lip=np.maximum(up,dn); col*=(1-0.06*lip*(noise(np.stack([x*1.0,y*.2,z*.35],-1),1500)-.3))[:,None]
    # 눈꺼풀 가장자리: 속눈썹 자리와 붉은 점막
    de=np.minimum(*[np.linalg.norm(P-c,axis=1) for c in e])-r; nearx=ss(.019,.014,np.abs(ax-ex))
    hh=h-0.0; mixc((60,42,36),nearx*ss(.0036,.0014,de)*np.where(hh>-.001,.92,.25)); mixc((188,120,108),nearx*ss(.0016,.0006,de)*np.where(hh>-.001,0,.5))
    # 눈썹: 가운데에서 바깥으로 누운 털
    s=(ax-.0135)/.043; mid=.0140+.0042*np.sin(np.clip(s,0,1)*2.0)-.0030*np.clip(s,0,1)**2; wd=.0043*(1-.55*np.clip(s,0,1)**1.5)*ss(-.05,.14,s)
    t=(h-mid)/np.maximum(wd,1e-4); band=ss(1.15,.45,np.abs(t))*ss(-.03,.06,s)*ss(1.04,.86,s)*front
    mixc((104,82,70),band*.42)
    R=np.random.default_rng(3); k=np.where(band>.001)[0]; X2,H2=x[k],h[k]; dark=np.zeros(len(k))
    for sg in (1,-1):
        for _ in range(230):   # 털 한 올씩: 안쪽은 위로, 바깥쪽은 옆으로 눕는다
            a=R.random()**.9; mm=.0140+.0042*np.sin(a*2.0)-.0030*a*a; ww=.0043*(1-.55*a**1.5)*float(ss(-.05,.14,a)); b=R.uniform(-1,.75)
            p0=np.array([(.0135+.043*a)*sg,mm+ww*b*.9]); an=math.radians((68-60*min(1,a*1.5))*(1 if b<.2 else .35)-14*(b>.2)+R.normal(0,7)); L_=R.uniform(.0045,.0075)*(1-.3*a)
            p1=p0+L_*np.array([math.cos(an)*sg,math.sin(an)*(1-.35*a)]); d=p1-p0; t_=np.clip(((X2-p0[0])*d[0]+(H2-p0[1])*d[1])/(d@d),0,1)
            ds=np.hypot(X2-p0[0]-t_*d[0],H2-p0[1]-t_*d[1]); dark=np.maximum(dark,ss(.00034,.00008,ds)*(1-.6*t_)*R.uniform(.6,1))
    m_=np.zeros(len(P)); m_[k]=dark*ss(0,.25,band[k]); mixc((34,27,24),m_*.88)
    # 머리카락 밑은 어둡게 (사이로 살이 비치지 않게)
    az=np.degrees(np.arctan2(ax,-(y-HCY/S))); Lx=[0,28,48,62,72,80,86,104,116,135,180]; Ly=[.066,.064,.046,.022,-.012,-.014,.022,.026,-.004,-.040,-.058]
    ln=np.interp(az,Lx,Ly)/S; ear=(ax>.069)&(h>-.05)&(h<.032)&(az>78)&(az<114); mixc((26,22,21),ss(-.003,.007,h-ln+.006*(noise(P,700)-.5))*~ear)
    img=np.zeros((N,N,3)); img[cov]=np.clip(col,0,1)
    for _ in range(12):   # 가장자리 번지기
        k=~cov; n=np.zeros((N,N)); acc=np.zeros((N,N,3))
        for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)): c=np.roll(cov,(dy,dx),(0,1)); acc+=np.roll(img,(dy,dx),(0,1))*c[...,None]; n+=c
        m=k&(n>0); img[m]=acc[m]/n[m][:,None]; cov=cov|m
    img[~cov]=C(200,160,136); Image.fromarray((img*255+.5).astype('uint8')).save(OUT+name)
    return ids,{k:[((T[i]-lo)/sz) for i in U[k]] for k in ids}
def paint_eye(N=512,name='dg_eye.png'):
    # 앞에서 본 눈알 (가운데 = 보는 쪽, 반지름 = 90도)
    y,x=np.mgrid[0:N,0:N]; X=(x+.5)/N*2-1; Y=1-(y+.5)/N*2; r=np.hypot(X,Y); th=r*90; a=np.arctan2(Y,X); P=np.stack([np.cos(a)*3,np.sin(a)*3,r*2],-1)
    C=lambda *c:np.array(c)/255.
    col=np.zeros((N,N,3))+C(222,212,205); v=ss(.62,.75,fbm(P*np.array([1,1,.5]),3.5))*ss(35,70,th); col+= (C(200,140,130)-col)*(v*.35)[...,None]; col+=(C(205,170,158)-col)*(ss(38,75,th)*.6)[...,None]
    ir=C(40,27,20)*(0.75+0.6*noise(np.stack([np.cos(a)*14,np.sin(a)*14,r*1.5],-1),1.0))[...,None]; ir=ir*(1-.6*ss(22,28,th))[...,None]*(1+.5*ss(20,10,th)*(Y<0))[...,None]
    m=ss(29.5,27.5,th)[...,None]; col=col*(1-m)+ir*m; p=ss(10.5,9.3,th)[...,None]; col=col*(1-p)+C(6,5,5)*p
    Image.fromarray((np.clip(col,0,1)*255).astype('uint8')).save(OUT+name)

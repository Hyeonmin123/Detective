# 짧은 남자 머리를 한 가닥씩 심는다: 머리통 모양을 재고, 가마(또는 가르마)에서 끝선까지 살결을 따라 눕힌 가닥을 겹겹이 놓는다
# se_make.py가 쓴다. 모양은 se_cast.py의 grow='이름'
from se_lib import *
from mathutils.bvhtree import BVHTree
import random
rad=math.radians
def dv(az,el): a,e=rad(az),rad(el); return Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)))      # 0도=앞, +90도=+X, 위=90
def sl(a,b,t):
    w=a.angle(b); return (a*math.sin((1-t)*w)+b*math.sin(t*w))/math.sin(w) if w>1e-4 else a.copy()
def crv(P,x):           # 꺾은선을 매끈하게 잇는다. P=[(x,값)...]
    for (a,p),(b,q) in zip(P,P[1:]):
        if x<=b: t=(x-a)/(b-a); t=t*t*(3-2*t); return p+(q-p)*t
    return P[-1][1]
class Skull:            # 중심에서 살까지의 거리. 귀와 코처럼 톡 튀어나온 것은 깎아 낸다
    def __init__(s,C,obs):
        T=[]
        for o in obs: me=o.data; T.append(BVHTree.FromPolygons([v.co.copy() for v in me.vertices],[tuple(p.vertices) for p in me.polygons]))
        s.C=C; NA,NE=90,45; g=[]
        for j in range(NE+1):
            r=[]
            for i in range(NA):
                d=dv(i*4,-90+j*4); m=0
                for t in T:
                    h=t.ray_cast(C+d*.30,-d,.29)
                    if h[0] is not None: m=max(m,(h[0]-C).length)
                r.append(m or .09)
            g.append(r)
        def flt(g,f,ka,ke): return [[f([g[min(NE,max(0,j+b))][(i+a)%NA] for a in range(-ka,ka+1) for b in range(-ke,ke+1)]) for i in range(NA)] for j in range(NE+1)]
        e=flt(flt(g,min,5,4),max,5,4)      # 열기 연산으로 귀를 지운다
        g=[[g[j][i] if (abs(((i*4+180)%360)-180)<40 or -90+j*4>38) else e[j][i] for i in range(NA)] for j in range(NE+1)]
        for _ in range(2): g=flt(g,lambda q:sum(q)/len(q),1,1)
        s.g=g; s.NA,s.NE=NA,NE
    def r(s,d):
        el=math.degrees(math.asin(max(-1,min(1,d.z)))); az=math.degrees(math.atan2(d.x,-d.y))%360; x,y=az/4,(el+90)/4; i,j=int(x)%s.NA,min(s.NE-1,int(y)); u,v=x-int(x),y-j; g=s.g
        return (g[j][i]*(1-u)+g[j][(i+1)%s.NA]*u)*(1-v)+(g[j+1][i]*(1-u)+g[j+1][(i+1)%s.NA]*u)*v
    def p(s,d,h): return s.C+d*(s.r(d)+h)
    def el(s,az,z):     # 이 방위에서 높이가 z인 자리의 각도
        a,b=-75.,88.
        for _ in range(30):
            m=(a+b)/2
            if s.p(dv(az,m),.004).z<z: a=m
            else: b=m
        return a
class Bag:
    def __init__(s): s.V=[];s.F=[];s.U=[]
    def lock(s,K,a,b,hs,w,u=.0,uw=.05,bend=0,twist=0,n=12,th=.0035,pt=.0,rootw=.55,lift=None,droop=0):
        # a→b 방향으로 눕는 가닥. hs=[(t,살에서 뜬 높이)], w=가장 넓은 데의 반폭, bend=옆으로 휘는 정도
        side0=a.cross(b); side0=side0.normalized() if side0.length>1e-5 else Vector((1,0,0)); P=[]
        for i in range(n+1):
            t=i/n; d=(sl(a,b,t)+side0*bend*math.sin(math.pi*min(1,t*.95))).normalized(); q=K.p(d,crv(hs,t))
            if lift: q=q+lift(t)
            if droop: q.z-=droop*max(0,t-.55)**2*5
            P.append((q,d))
        m0=len(s.V)
        for i,(q,d) in enumerate(P):
            t=i/n; f=(P[min(n,i+1)][0]-P[max(0,i-1)][0]).normalized(); o=(d-f*d.dot(f)).normalized(); r=f.cross(o); a_=twist*t; r,o=r*math.cos(a_)+o*math.sin(a_),o*math.cos(a_)-r*math.sin(a_)
            ww=w*(rootw+(1-rootw)*smooth(0,.35,t))*(1-smooth(.50,1.02,t)**1.25*(1-pt)); ww=max(ww,.0004)
            for k,x in enumerate((-1,-.55,0,.55,1)): s.V.append(q+r*x*ww+o*(th*(1-x*x)*(ww/w)-.10*ww*abs(x))); s.U.append((u+uw*(x*.5+.5),1-(.03+.94*t)))
        for i in range(n):
            for k in range(4): e=m0+i*5+k; s.F.append((e,e+1,e+6,e+5))
def capmesh(K,B,end,h=.0035,top=None,ug=lambda az:.1,na=72,ne=14):   # 가닥 밑에 까는 머리통 거죽. 끝선 end(방위)까지 덮는다
    top=top or dv(180,78); m0=len(B.V)
    for i in range(na+1):
        az=-180+360*i/na; e=dv(az,end(az))
        for j in range(ne+1): t=j/ne; B.V.append(K.p(sl(top,e,t),h*(1-.75*smooth(.8,1,t)))); B.U.append((ug(az)+.5*abs((i/na*4)%2-1)*.5,1-(.45+.3*t)))
    for i in range(na):
        for j in range(ne): e=m0+i*(ne+1)+j; B.F.append((e,e+1,e+ne+2,e+ne+1))

def flatboy(K,ez,rng):  # 문 씨: 손질하지 않아 눌린 짧은 머리. 앞머리는 힘없이 갈라져 눈썹까지 처지고, 옆과 뒤는 짧다
    B=Bag(); W=dv(160,64); J=lambda a:rng.uniform(-a,a); wrap=lambda a:(a+180)%360-180
    dz=[(0,.070),(24,.066),(40,.054),(52,.036),(58,.008),(65,-.012),(74,-.016),(82,.012),(100,.018),(112,-.004),(124,-.034),(150,-.050),(180,-.052)]
    end=lambda az:K.el(az,ez+crv(dz,abs(wrap(az))))
    capmesh(K,B,lambda az:end(az)+1.5,.0035,W,lambda az:.05)
    # 옆과 뒤의 짧은 머리: 머리통에 붙어 아래로 흐른다
    for lay,(n,st,ln,h,w) in enumerate(((64,0,20,.0040,.0060),(60,9,24,.0056,.0066),(54,19,28,.0072,.0074),(46,31,30,.0088,.0086))):
        for i in range(n):
            az=-180+360*(i+.5*(lay%2))/n+J(2.5); A=abs(wrap(az)); sg=1 if wrap(az)>0 else -1
            if A<57: continue
            e0=end(az)+st+J(2.2 if lay==0 else 6.5); bk=smooth(160,80,A)*9
            B.lock(K,dv(az-sg*bk*.6,min(84,e0+ln)),dv(az+sg*bk*.4,e0),[(0,h*.7),(.4,h),(1,h*.5)],w*rng.uniform(.8,1.2),rng.uniform(0,.9),.04,J(.03),J(.15),n=7,pt=.12,th=.0016)
    # 윗머리: 가마에서 사방으로. 옆과 뒤는 중간에서 끝난다
    for lay,(n,h,dl,w) in enumerate(((34,.0092,20,.0105),(30,.0116,28,.0115),(24,.0136,37,.0120))):
        for i in range(n):
            az=-180+360*(i+.5*(lay%2))/n+J(5); A=abs(wrap(az))
            if A<62: continue
            B.lock(K,sl(W,dv(az,40),J(.05)+.06).normalized(),dv(az+J(6),end(az)+dl+J(5)),[(0,.006),(.35,h),(1,h*.60)],w*rng.uniform(.75,1.25),rng.uniform(0,.9),.06,J(.07),J(.25),n=10,pt=.03,th=.0028)
    # 앞머리: 가운데에서 조금 비킨 자리에서 저절로 갈라져 양쪽 눈썹 끝으로 처진다. 갈라진 틈은 잔가닥이 덮는다
    F0=dv(13,K.el(13,ez+.071)); part=lambda t:sl(F0,W,t).normalized()
    for sd,n0,lim in ((-1,15,88),(1,12,86)):
        for lay,(h,w,up) in enumerate(((.0085,.0105,.000),(.0118,.0118,.003),(.0150,.0120,.010))):
            for i in range(n0):
                t=(i+.5*(lay%2))/(n0-.5); q=part(min(1,t*.96+J(.015)+.01)); s=sl(q,dv(-sd*88,48),.05).normalized(); fr=smooth(.55,.0,t); lo_=(26 if sd<0 else 38); az=sd*(lo_+(lim-lo_)*t**.72)+J(3)
                z=crv([(0,.020),(38,.012),(56,.002),(66,-.004),(76,.016),(90,.040)],abs(az))+up+rng.uniform(-.008,.010)+(1-fr)*.016*lay; e=dv(az,K.el(az,ez+z))
                B.lock(K,s,e,[(0,.003),(.14,.009+.005*fr),(.38,h+.007*fr),(.72,h*1.0+.003*fr),(1,h*.72)],w*rng.uniform(.72,1.22),rng.uniform(0,.9),.06,(.09*fr+.03)*(1 if sd>0 else -1)+J(.035),J(.32),n=15,pt=.02,th=.0040)
    for a0,a1,z1,w,h in ((10,-6,.030,.0042,.013),(16,14,.036,.0034,.012),(8,-15,.022,.0050,.014),(18,27,.028,.0040,.013),(12,3,.040,.0030,.011)):      # 이마로 흘러내린 잔가닥
        B.lock(K,sl(dv(a0,K.el(a0,ez+.074)),W,.10).normalized(),dv(a1,K.el(a1,ez+z1)),[(0,.005),(.3,h),(.7,h*.8),(1,h*.5)],w,rng.random()*.9,.03,J(.06),J(.3),n=11,pt=.02,th=.0018)
    for az,l,h in ((150,30,.0175),(205,33,.0170),(95,28,.0165)):      # 가마에서 조금 뜬 가닥
        B.lock(K,sl(W,dv(az,30),.02).normalized(),sl(W,dv(az,0),l/75).normalized(),[(0,.009),(.5,h*.93),(1,h)],.0080,rng.random()*.9,.05,J(.10),J(.3),n=8,th=.0022)
    return B
def parted(K,ez,rng):   # 배상호: 7대 3 가르마를 타서 옆으로 빗어 넘긴 단정한 머리. 옆과 뒤는 짧게 쳤고 관자놀이가 희끗하다
    B=Bag(); J=lambda a:rng.uniform(-a,a); wrap=lambda a:(a+180)%360-180
    dz=[(0,.070),(20,.066),(38,.054),(50,.038),(57,.010),(64,-.016),(73,-.022),(82,.014),(100,.020),(114,-.004),(128,-.036),(180,-.050)]
    end=lambda az:K.el(az,ez+crv(dz,abs(wrap(az)))); W=dv(158,63); F0=dv(30,end(30)-1); part=lambda t:sl(F0,W,t).normalized()
    def gr(A,e0,az): k=smooth(48,62,A)*smooth(150,105,A)*smooth(26,4,e0-end(az)); return rng.uniform(.0,.36)+k*rng.uniform(.18,.52)
    capmesh(K,B,lambda az:end(az)+1.5,.0035,W,lambda az:.02)
    # 옆과 뒤: 짧게 쳐서 머리통에 붙은 머리. 결은 아래와 뒤로 흐른다
    for lay,(n,st,ln,h,w) in enumerate(((66,0,20,.0040,.0056),(62,8,24,.0054,.0062),(58,17,28,.0068,.0070),(50,28,30,.0082,.0082),(40,40,30,.0095,.0095))):
        for i in range(n):
            az=-180+360*(i+.5*(lay%2))/n+J(2); A=abs(wrap(az)); sg=1 if wrap(az)>0 else -1
            if A<56: continue
            e0=end(az)+st+J(2 if lay==0 else 6.5); bk=smooth(160,85,A)*15
            B.lock(K,dv(az-sg*bk*.6,min(80,e0+ln)),dv(az+sg*bk*.4,e0),[(0,h*.75),(.4,h),(1,h*.5)],w*rng.uniform(.8,1.2),gr(A,e0,az),.035,J(.02),J(.12),n=7,pt=.15,th=.0012)
    # 가마에서 뒤로 흐르는 머리
    for lay,(n,h,dl) in enumerate(((22,.0100,30),(18,.0128,40),(15,.0150,48))):
        for i in range(n):
            az=88+184*(i+.5*(lay%2))/(n-.5)+J(3); B.lock(K,sl(W,dv(az,40),.03+J(.03)).normalized(),dv(az+J(4),end(az)+dl+J(3)),[(0,.008),(.35,h),(1,h*.62)],.0118*rng.uniform(.85,1.15),rng.uniform(0,.38),.06,J(.05),J(.2),n=9,pt=.06,th=.0028)
    # 가르마 왼쪽(좁은 쪽): 짧게 옆뒤로 빗어 내린다
    for lay,(h,dl) in enumerate(((.0092,28),(.0118,36),(.0135,44))):
        for i in range(12):
            t=(i+.5*(lay%2))/11.5; q=part(min(1,max(0,t+J(.02)))); az=50+t*78+J(3); s=sl(q,dv(-60,50),.05).normalized()
            B.lock(K,s,dv(az+10,end(az)+dl+J(3)),[(0,.003),(.3,h),(1,h*.66)],.0118*rng.uniform(.85,1.15),rng.uniform(0,.40),.06,-.03+J(.03),J(.2),n=9,pt=.08,th=.0028)
    # 가르마 오른쪽(넓은 쪽): 앞은 이마 위로 솟았다가 옆뒤로 넘어간다
    for lay,(n,h,dl) in enumerate(((18,.0100,24),(17,.0142,32),(15,.0182,41))):
        for i in range(n):
            t=(i+.5*(lay%2))/(n-.5); q=part(min(1,max(0,t+J(.02)))); s=sl(q,dv(90,45),.06).normalized(); fr=smooth(.42,.0,t); az=-(60+t*88)+J(4); e=dv(az,end(az)+dl+J(4)-fr*13)
            hh=[(0,.003),(.12,.010+.008*fr),(.32,h+.010*fr),(.65,h*.95+.004*fr),(1,h*.60)]
            B.lock(K,s,e,hh,.0135*rng.uniform(.8,1.25),rng.uniform(0,.38),.07,(-.10*fr-.02)+J(.04),J(.28),n=15,pt=.06,th=.0042)
    # 앞머리: 이마 윗부분을 비스듬히 덮고 관자놀이로 넘어간다. 끝이 제각각이다
    for a0,a1,z1,h,w in ((28,-46,.036,.0165,.0125),(22,-54,.028,.0205,.0130),(12,-58,.020,.0225,.0125),(2,-62,.014,.0200,.0115),(-10,-60,.024,.0170,.0105),(30,-30,.047,.0125,.0100),(18,-38,.040,.0150,.0075),(26,-18,.050,.0170,.0050)):
        B.lock(K,dv(a0,end(a0)+7+J(2)),dv(a1,K.el(a1,ez+z1)),[(0,.006),(.25,h),(.65,h*.84),(1,h*.42)],w,rng.uniform(0,.36),.06,.05+J(.04),J(.25),n=15,pt=.02,th=.0042)
    return B
def buzz(K,ez,rng):     # 짧게 친 머리: 머리통에 붙은 짧은 가닥이 가마에서 사방으로 흐른다. 이마 양옆이 조금 벗겨졌다
    B=Bag(); W=dv(165,62); J=lambda a:rng.uniform(-a,a); wrap=lambda a:(a+180)%360-180
    dz=[(0,.066),(18,.068),(34,.072),(48,.050),(57,.012),(65,-.010),(74,-.014),(82,.014),(100,.020),(114,-.002),(128,-.032),(180,-.048)]
    end=lambda az:K.el(az,ez+crv(dz,abs(wrap(az))))
    capmesh(K,B,lambda az:end(az)+1.0,.0035,W,lambda az:.05)
    for lay,(st,h,w) in enumerate(((0,.0042,.0062),(8,.0050,.0068),(17,.0056,.0074),(27,.0062,.0078),(38,.0068,.0082),(50,.0074,.0084),(63,.0080,.0086),(76,.0084,.0086))):
        n=int(92-lay*8)
        for i in range(n):
            az=-180+360*(i+.5*(lay%2))/n+J(3); e=dv(az,min(86,end(az)+st+J(2 if lay==0 else 5))); a=sl(e,W,min(.9,16/max(8,math.degrees(e.angle(W))))).normalized()
            B.lock(K,a,e,[(0,h*.8),(.5,h*1.1),(1,h*.75)],w*rng.uniform(.62,.98),rng.uniform(0,.36) if rng.random()<.86 else rng.uniform(.40,.62),.03,J(.05),J(.2),n=5,pt=.10,th=.0016)
    return B
def perm(K,ez,rng):     # 뽀글뽀글한 파마: 머리통을 동그란 컬로 덮는다. 컬 하나는 납작한 소라 모양
    B=Bag(); wrap=lambda a:(a+180)%360-180
    dz=[(0,.058),(30,.050),(48,.034),(60,.002),(72,-.026),(90,-.034),(120,-.050),(180,-.062)]
    end=lambda az:K.el(az,ez+crv(dz,abs(wrap(az))))
    capmesh(K,B,lambda az:end(az)+1.5,.006,dv(180,80),lambda az:.05)
    pts=[]
    for i in range(900):    # 고르게 흩은 자리
        y=1-2*(i+.5)/900; r=math.sqrt(1-y*y); t=i*2.399963; d=Vector((math.cos(t)*r,math.sin(t)*r,y)); az=math.degrees(math.atan2(d.x,-d.y)); el=math.degrees(math.asin(d.z))
        if el>end(az)+3: pts.append((d,el-end(az)))
    for k,(d,up) in enumerate(pts):
        if k%2 and up>14: continue
        R=rng.uniform(.0125,.0175); h=.009+.012*min(1,up/38)+rng.uniform(-.002,.004); C=K.p(d,h); a=d.cross(Vector((0,0,1))).normalized() if abs(d.z)<.98 else Vector((1,0,0)); b=d.cross(a); ph=rng.uniform(0,6.28); sg=rng.choice((-1,1)); m0=len(B.V); n=15; u=rng.uniform(0,.9)
        for i in range(n+1):          # 소라처럼 말린 가닥
            t=i/n; q=ph+sg*t*9.6; rr=R*(1-.72*t); c=C+(a*math.cos(q)+b*math.sin(q))*rr+d*(.010*t); w=.0062*(1-.35*t); o_=(a*math.cos(q)+b*math.sin(q))
            for x,z in ((1,-.7),(.55,.55),(-.3,.9),(-1,.1)): B.V.append(c+o_*w*x+d*w*z); B.U.append((u+.06*(x*.5+.5),1-(.10+.8*t)))
        for i in range(n):
            for j in range(3): e=m0+i*4+j; B.F.append((e,e+1,e+5,e+4))
    return B
STY=dict(flatboy=flatboy,parted=parted,buzz=buzz,perm=perm)
LAST=None                # 마지막에 잰 머리통. 모자를 씌울 때 쓴다
def grow(style,H,ez,obs,m):
    global LAST
    K=LAST=Skull(H+Vector((0,.012,.085)),obs); B=STY[style](K,ez,random.Random(302)); return geo('grown',B.V,B.F,m,B.U)

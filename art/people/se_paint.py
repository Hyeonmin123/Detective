# 「세」의 사람 무늬: 브이로이드 견본(CC0) → 이 게임의 살빛, 머리, 옷.  python3 se_paint.py 견본폴더 작업폴더 이름...
import sys,struct,json,io,os
import numpy as np
from PIL import Image,ImageFilter,ImageDraw,ImageFont
from se_cast import CAST
SRC,W=sys.argv[1:3]
FONT='/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc'
blurI=lambda im,r:im.filter(ImageFilter.GaussianBlur(r))
def blur(x,r):
    if x.ndim==3: return np.stack([blur(x[...,i],r) for i in range(x.shape[2])],-1)
    return np.asarray(blurI(Image.fromarray((np.clip(x,0,1)*255).astype(np.uint8)),r),np.float32)/255
lum=lambda c:(c[...,:3]*[.3,.59,.11]).sum(-1)
def ell(s,cx,cy,rx,ry,soft=.5):
    y,x=np.mgrid[0:s,0:s]/s; d=np.sqrt(((x-cx)/rx)**2+((y-cy)/ry)**2); return np.clip((1+soft-d)/(2*soft),0,1)
def noise(h,w,cell,seed):
    r=np.random.default_rng(seed); a=(r.random((max(2,h//cell),max(2,w//cell)))*255).astype(np.uint8); return np.asarray(Image.fromarray(a).resize((w,h),3),np.float32)/255-.5
class Src:
    def __init__(s,p):
        s.b=open(p,'rb').read(); l=struct.unpack('<I',s.b[12:16])[0]; s.j=json.loads(s.b[20:20+l]); s.o=28+l; s.pos={}
        s.par={c:i for i,n in enumerate(s.j['nodes']) for c in n.get('children',[])}
    def tex(s,mat):          # 재질 이름의 일부로 무늬를 찾는다
        m=[m for m in s.j['materials'] if mat in m['name']]
        if not m: return None
        im=s.j['images'][s.j['textures'][m[0]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; v=s.j['bufferViews'][im['bufferView']]; a=s.o+v.get('byteOffset',0)
        return np.asarray(Image.open(io.BytesIO(s.b[a:a+v['byteLength']])).convert('RGBA'),np.float32)/255
    def acc(s,k):
        a=s.j['accessors'][k]; v=s.j['bufferViews'][a['bufferView']]; n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; dt={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]
        st=v.get('byteStride',0) or np.dtype(dt).itemsize*n; base=s.o+v.get('byteOffset',0)+a.get('byteOffset',0); return np.ndarray((a['count'],n),dt,s.b,base,(st,np.dtype(dt).itemsize)).copy()
    def bone(s,name):
        k=next(i for i,n in enumerate(s.j['nodes']) if n.get('name')==name); q=np.zeros(3)
        while k is not None: q+=np.array(s.j['nodes'][k].get('translation',[0,0,0])); k=s.par.get(k)
        return q
    def posmap(s,mat,size):  # 무늬의 점마다 몸의 어디인지 (x, y, 앞으로 z)
        key=(mat,size)
        if key in s.pos: return s.pos[key]
        PM=np.full((size,size,3),np.nan,np.float32)
        for me in s.j['meshes']:
            for pr in me['primitives']:
                if mat not in s.j['materials'][pr['material']]['name']: continue
                P=s.acc(pr['attributes']['POSITION']); U=s.acc(pr['attributes']['TEXCOORD_0'])*size; I=s.acc(pr['indices']).reshape(-1,3)
                for t in I:
                    u=U[t]; x0,y0=np.floor(u.min(0)-1.5).astype(int).clip(0,size-1); x1,y1=np.ceil(u.max(0)+1.5).astype(int).clip(0,size-1)
                    d=(u[1,0]-u[0,0])*(u[2,1]-u[0,1])-(u[2,0]-u[0,0])*(u[1,1]-u[0,1])
                    if abs(d)<1e-6: continue
                    gx,gy=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5)
                    w1=((gx-u[0,0])*(u[2,1]-u[0,1])-(u[2,0]-u[0,0])*(gy-u[0,1]))/d; w2=((u[1,0]-u[0,0])*(gy-u[0,1])-(gx-u[0,0])*(u[1,1]-u[0,1]))/d; e=1.6/max(abs(d)**.5,1.); ins=(w1>-e)&(w2>-e)&(w1+w2<1+e)
                    q=P[t[0]]*(1-w1-w2)[...,None]+P[t[1]]*w1[...,None]+P[t[2]]*w2[...,None]; r=PM[y0:y1+1,x0:x1+1]; r[ins]=q[ins]
        fz=np.sign(s.bone('J_Bip_L_ToeBase')[2]-s.bone('J_Bip_L_Foot')[2]) or 1; lx=np.sign(s.bone('J_Bip_L_UpperArm')[0]) or 1
        PM[...,2]*=fz; PM[...,0]*=lx; s.pos[key]=PM; return PM      # x: 왼손 쪽이 +
    def B(s,n): return s.bone('J_Bip_'+n)
_src={}
def S(n):
    if n not in _src: _src[n]=Src(SRC+'/%s.glb'%n)
    return _src[n]
def save(n,f,x):
    os.makedirs(W+'/%s/tex'%n,exist_ok=True); im=Image.fromarray((np.clip(x,0,1)*255+.5).astype(np.uint8))
    if CAST[n].get('lite') and im.width>512: im=im.resize((512,im.height*512//im.width),Image.LANCZOS)      # 멀리 서는 사람은 무늬를 반으로 줄인다
    im.save(W+'/%s/tex/%s.png'%(n,f))
def even(c,sk,r,k,SK):
    w=blur(sk.astype(np.float32),r)+1e-3; lo=np.stack([blur(c[...,i]*sk,r)/w for i in range(3)],-1); return np.where(sk[...,None]>0,c*((1-k)+k*SK/np.clip(lo,.2,1)),c)
def fold(t,q=1.6,lo=.42,hi=1.16):      # 원래 무늬의 주름만 뽑는다
    g=lum(t); a=t[...,3]>.9; m=np.median(g[a]) if a.any() else .5; return np.clip(g/m,lo,hi)[...,None]**q
def fz_(x): return np.nan_to_num(x)
# ---------- 얼굴 ----------
def line(im,pts,w,col,s):      # 부드러운 주름 한 줄
    d=ImageDraw.Draw(im); d.line([(x*s,y*s) for x,y in pts],fill=col,width=max(1,int(w*s)),joint='curve')
def face(n,c):
    s0=S(c['face']); t=s0.tex('Face_00_SKIN'); s=t.shape[0]; x=t[...,:3].copy(); SK=np.array(c['skin']); g=lum(x)[...,None]; x=g+(x-g)*.75; x=even(x,np.ones((s,s),np.float32),30,.9,SK)
    def shade(m,col,k): x[:]=x*(1-m[...,None]*k)+x*np.array(col)*m[...,None]*k
    old=c.get('old',0); man=c.get('man',0)
    for sx in (-1,1):
        shade(ell(s,.5+sx*.150,.520,.080,.036,.8),(.72,.55,.53),.40+.15*old); shade(ell(s,.5+sx*.150,.600,.062,.015,.9),(.78,.62,.60),.30+.25*old+c.get('tired',0)*.5)
        shade(ell(s,.5+sx*.160,.670,.085,.055,.98),(.95,.70,.67),c.get('blush',.12)); shade(ell(s,.5+sx*.036,.585,.012,.055,.95),(.83,.68,.64),.30+.2*man)
        if man or old: shade(ell(s,.5+sx*.235,.715,.075,.085,.98),(.80,.66,.62),.22+.30*old)     # 볼 아래 그늘
    shade(ell(s,.5,.757,.032,.0085,.8),(.76,.46,.45) if man else (.80,.44,.45),c.get('lip',.5)); shade(ell(s,.5,.793,.036,.010,.9),(.82,.67,.63),.42); shade(ell(s,.5,.668,.024,.010,.9),(.74,.57,.54),.40)
    if c.get('stubble'):       # 수염 자국
        k=c['stubble']; m=np.maximum.reduce([ell(s,.5,.800,.150,.085,.55),ell(s,.5,.722,.075,.018,.7)])*(1-ell(s,.5,.757,.045,.014,.6)); m=m*(1+.9*noise(s,s,3,5)); shade(np.clip(m,0,1),(.62,.62,.64),k)
    if old:                    # 팔자 주름, 이마 주름, 눈가 주름
        im=Image.new('L',(s,s),0)
        for sx in (-1,1):
            line(im,[(.5+sx*a,b) for a,b in ((.046,.672),(.066,.690),(.086,.716),(.098,.745),(.101,.768))],.0040,int(150*old),s)
            line(im,[(.5+sx*a,b) for a,b in ((.092,.603),(.120,.618),(.155,.622),(.190,.612))],.0032,int(150*old),s)
            for dy in (-.018,0,.018): line(im,[(.5+sx*.232,.535+dy),(.5+sx*.262,.530+dy*2.1)],.0028,int(120*old),s)
            line(im,[(.5+sx*.018,.470),(.5+sx*.021,.500)],.003,int(110*old),s)
        for y0,wd in ((.355,.13),(.390,.15)): line(im,[(.5-wd,y0+.006),(.5-wd*.4,y0),(.5+wd*.4,y0+.001),(.5+wd,y0+.007)],.003,int(95*old),s)
        m=np.asarray(blurI(im,3.0),np.float32)/255; shade(np.clip(m*1.5,0,1),(.62,.46,.41),.70)
    save(n,'face',np.dstack([x,np.ones((s,s))]))
    H=np.array(c['hair']); bc=np.array(c.get('brow',H*1.05))
    for m,f,k in (('EyeWhite','white',np.array([.90,.885,.89])),('FaceEyeline','line',H*1.1+.02),('FaceEyelash','lash',H*1.1+.02),('FaceBrow','brow',bc),('FaceMouth','mouth',np.array([.9,.82,.82]))):
        t=s0.tex(m); a=t[...,3]
        if f in('line','lash','brow'): save(n,f,np.dstack([np.ones(t.shape[:2]+(3,))*k,np.clip(a*(1.0 if f!='brow' else c.get('browk',1.3)),0,1)]))
        elif f=='white': g=lum(t)[...,None]; g=g/g.max(); save(n,f,np.dstack([np.clip(g*1.03,0,1)*k,np.ones(a.shape)]))
        else: save(n,f,np.dstack([t[...,:3]*k,a]))
    t=s0.tex('EyeIris'); g=lum(t)[...,None]; mx=t[...,:3].max(-1,keepdims=True); I=np.array(c['iris']); save(n,'iris',np.dstack([np.clip((mx**1.4)*I*1.05+.02,0,1),t[...,3]]))
    t=s0.tex('EyeHighlight'); g=t[...,:3].max(-1,keepdims=True); save(n,'hl',np.dstack([np.repeat(np.clip(g*1.1,0,1),3,-1),t[...,3]*c.get('hl',.8)]))
# ---------- 머리카락 ----------
def hair(n,c):
    H=np.array(c['hair']); gray=c.get('gray',0); rng=np.random.default_rng(len(n)*7+3); hh,w=1024,512
    st=rng.random((1,w)); st=np.asarray(blurI(Image.fromarray((np.repeat(st,8,0)*255).astype(np.uint8)),1.1),np.float32)[4]/255; st=(st-st.mean())/st.std()
    big=noise(8,w,34,11)[4]*2; yy=np.linspace(0,1,hh)[:,None]; k=(1+.17*st[None]+.22*big[None])*(1+.38*yy**1.5)*(1+.30*np.exp(-((yy-.27)/.07)**2)*(1+.6*st[None])); x=H[None,None]*k[...,None]
    if gray: m=np.clip((st[None]*.8+big[None]*2.2+gray*2.6-1.5)*1.5,0,1)*(.75+.25*yy); m=m*c.get('grayk',1.); x=x*(1-m[...,None])+np.array([.56,.55,.54])*(k*.95)[...,None]*m[...,None]
    if c.get('grow') and gray:      # 심은 머리: 왼쪽 반은 검고 흰 올이 드문드문, 오른쪽 반은 희끗희끗하다 (관자놀이)
        g=np.linspace(0,1,w)[None]; q=np.clip((g-.42)/.12,0,1); m=(.03+.07*np.clip(st-.4,0,2))*(1-q)+q*np.clip(.44+.20*st,.08,.80); x=H[None,None]*k[...,None]; x=x*(1-m[...,None])+np.array([.50,.49,.475])*(k*.95)[...,None]*m[...,None]
    save(n,'hair',np.dstack([x,np.ones((hh,w))]))
    t=S(c.get('cap','SF')).tex('HairBack'); g=lum(t)[...,None]; g=g/np.median(g[t[...,3]>.9]); x=H*np.clip(g,.55,1.5)**1.3*1.12
    if gray: q=np.clip((noise(1024,1024,5,3)+gray*.6-.15)*4,0,.8)[...,None]; x=x*(1-q)+np.array([.5,.49,.48])*g*q
    save(n,'cap',np.dstack([x,t[...,3]]))
# ---------- 옷감 ----------
def weave(h,w,k=.05): y,x=np.mgrid[0:h,0:w]; return (1+k*np.sin(x*1.3)+k*.7*np.sin(y*1.7))[...,None]
def plaid(P,a,b,c_,sc=.055):       # 체크무늬: 몸의 자리로 그려 솔기에서 어긋나지 않게
    u=fz_(P[...,0]*1.0+P[...,2]*.9)/sc; v=fz_(P[...,1])/sc; m=((u%1)<.45)*.5+((v%1)<.45)*.5; l=(((u+.62)%1)<.07)|(((v+.62)%1)<.07); x=np.array(a)*(1-m[...,None])+np.array(b)*m[...,None]; return np.where(l[...,None],np.array(c_),x)
def sleeves(n,c):                  # 긴소매: 다른 견본의 소매 조각을 이어 붙인다
    k=c.get('sleeve')
    if not k: return
    T=S(k['src']).tex('Tops_01'); T=np.asarray(Image.fromarray((T*255).astype(np.uint8)).resize((1024,1024),2),np.float32)/255; s=1024; P=S(k['src']).posmap('Tops_01',s); f=np.clip(fold(T,1.25,.5,1.12),k.get('fmin',.80),1.12); wr=abs(S(k['src']).B('L_Hand')[0]); ax=np.abs(P[...,0]); xx=np.mgrid[0:s,0:s][1]
    x=(plaid(P,*k['plaid']) if 'plaid' in k else np.ones((s,s,3))*np.array(k['col']))*f*weave(s,s,.03); m=np.clip(1-np.abs(ax-(wr-.050))/.0025,0,1); x=x*(1-.45*fz_(m))[...,None]; cf=fz_((ax>wr-.050)*1.)[...,None]
    if k.get('rib'): x=x*(1-cf)+x*(.86+.12*np.sin(xx*.9))[...,None]*cf
    else: x=x*(1+.05*cf)
    save(n,'sleeve',np.dstack([x,np.ones((s,s))]))
# ---------- 몸 ----------
def bodyskin(n,c):
    t=S(c['body']).tex('Body_00_SKIN'); t=np.asarray(Image.fromarray((t*255).astype(np.uint8)).resize((1024,1024),2),np.float32)/255; s=1024; x=t[...,:3].copy(); dark=lum(x)<.42; white=(x[...,2]>x[...,0]-.02)&(lum(x)>.75); SK=np.array(c['skin']); sk=~dark&~white
    g=lum(x)[...,None]; x=g+(x-g)*.75; x=even(x,sk.astype(np.float32),30,.92,SK); y=np.mgrid[0:s,0:s][0]/s; sock=np.array(c.get('sock',(.16,.16,.17))); x=np.where(dark[...,None],sock*np.clip(lum(t)[...,None]/.17,.7,1.4),x); x=np.where(white[...,None],np.array([.2,.2,.21]),x)
    if 'inner' in c:            # 목 밑까지 올라오는 속티
        P=S(c['body']).posmap('Body_00_SKIN',s); nk=S(c['body']).B('C_Neck'); hp=S(c['body']).B('C_Hips'); dx=np.abs(P[...,0]); dy=P[...,1]-nk[1]; ed=(-.004+c.get('innery',0)-.012*np.clip((P[...,2]+.02)/.07,0,1.3)+1.0*np.clip(dx-.012,0,.055))-dy; m=np.nan_to_num(np.clip(ed/.0025+.5,0,1)*(dx<.15)*(P[...,1]>hp[1]))[...,None]; x=x*(1-m)+np.array(c['inner'])*weave(s,s)*m
    if 'slipper' in c:         # 양말
        P=S(c['body']).posmap('Body_00_SKIN',s); m=np.nan_to_num(np.clip((S(c['body']).B('L_Foot')[1]+.085-P[...,1])/.002+.5,0,1))[...,None]; x=x*(1-m)+sock*weave(s,s,.05)*(1+.10*noise(s,s,16,8))[...,None]*m
    a=t[...,3]; save(n,'body',np.dstack([x,np.maximum(a,1.*('slipper' in c))]))
def put(x,P,m,col,k=1.):       # m인 자리에 색을 얹는다 (주름은 남긴다)
    m=fz_(m*1.)[...,None]*k; return x*(1-m)+np.array(col)*m
def box(P,x0,x1,y0,y1,front=1,e=.0012):   # 몸의 네모 자리 (안쪽 1)
    X,Y,Z=[P[...,i] for i in range(3)]; return np.clip((X-x0)/e+.5,0,1)*np.clip((x1-X)/e+.5,0,1)*np.clip((Y-y0)/e+.5,0,1)*np.clip((y1-Y)/e+.5,0,1)*((Z*front)>0)
def edge(P,*a,**k): b=box(P,*a,**k); (x0,x1,y0,y1)=a; g=.0022; return b-box(P,x0+g,x1-g,y0+g,y1-g,**k)
# 후드티 견본에서 모자를 떼고 새로 칠하는 옷들. k: 색, P: 몸의 자리
def zipper(x,P,Y,Z,X,k,nk,hp):
    m=(np.abs(X)<.0042)&(Z>0); x=put(x,P,(np.abs(X)<.0105)&(Z>0),np.array(k['col'])*.62,.8); x=put(x,P,m,np.array(k['zip'])); return put(x,P,m&(np.sin(fz_(Y)*1500)>0),np.array(k['zip'])*.45)
def s_track(k,T,P,X,Y,Z,s,nk,hp,bn,xx,yy):        # 츄리닝, 바람막이: 지퍼, 소매의 줄, 비스듬한 주머니
    x=np.array(k['col'])*fold(T,1.35,.5,1.14)*weave(s,s,.02); wr=abs(bn('L_Hand')[0]); ay=bn('L_UpperArm')[1]; az=bn('L_UpperArm')[2]; ax=np.abs(X); rib=(Y<hp-.095)|(ax>wr-.035); x=np.where(fz_(rib*1.)[...,None]>0,x*(.80+.14*np.sin(xx*s*.9))[...,None],x)
    for o in (-.012,.012): x=put(x,P,(np.abs(Z-az-o)<.0052)&(ax>.10)&(ax<wr-.035)&(Y>ay),k['side'])
    x=zipper(x,P,Y,Z,X,k,nk,hp)
    for sx in (-1,1): d=np.abs((X*sx-.085)-(Y-(hp+.03))*(-.42)); x=put(x,P,(d<.0030)&(Y>hp-.045)&(Y<hp+.095)&(Z>0),np.array(k['side']),.85)
    return put(x,P,box(P,.052,.088,nk-.135,nk-.123),k['side'])
def s_coat(k,T,P,X,Y,Z,s,nk,hp,bn,xx,yy):         # 반코트: 앞이 조금 열려 속옷이 보이고 단추가 두 줄
    f=fold(T,1.1,.62,1.10); x=np.array(k['col'])*f*(1+.05*noise(s,s,3,4)+.05*noise(s,s,9,5))[...,None]; v=np.clip((Y-(nk-.27))/.23,0,1)*.066; inn=(np.abs(X)<v)&(Z>0); lap=(np.abs(X)<v+.040*np.clip((Y-(nk-.27))/.08,0,1))&(Z>0)&~inn
    x=put(x,P,lap,np.array(k['col'])*.90,.9); x=put(x,P,(np.abs(np.abs(X)-v-.040*np.clip((Y-(nk-.27))/.08,0,1))<.0022)&(Z>0)&(Y>nk-.27),np.array(k['col'])*.45,.8); x=put(x,P,inn,np.array(k['inner'])*(1+.07*np.sin(xx*s*.8))[...,None]); x=put(x,P,(np.abs(np.abs(X)-v)<.0022)&(Z>0)&(Y>nk-.27),np.array(k['col'])*.40,.8)
    x=put(x,P,(np.abs(X-.050)<.0016)&(Z>0)&(Y<nk-.27),np.array(k['col'])*.45,.8)
    for i in range(3):
        for sx in (-1,1): r=((X-sx*.034)**2+(Y-(nk-.30-i*.088))**2)**.5; x=put(x,P,(r<.0088)&(Z>0),k['btn']); x=put(x,P,(r<.0088)&(r>.0066)&(Z>0),np.array(k['btn'])*.55)
    for sx in (-1,1): q=(min(sx*.075,sx*.145),max(sx*.075,sx*.145),hp-.02,hp+.012); x=put(x,P,box(P,*q),np.array(k['col'])*.92,.8); x=put(x,P,edge(P,*q),np.array(k['col'])*.42,.9)
    wr=abs(bn('L_Hand')[0]); return put(x,P,np.abs(np.abs(X)-(wr-.075))<.0020,np.array(k['col'])*.45,.8)
def s_cardi(k,T,P,X,Y,Z,s,nk,hp,bn,xx,yy):        # 가디건: 굵은 골, 둥근 목의 속티, 앞단추
    wr=abs(bn('L_Hand')[0]); x=np.array(k['col'])*fold(T,1.0,.62,1.10)*(1+.085*np.sin(xx*s*.62))[...,None]*(1+.03*np.sin(yy*s*1.1))[...,None]; v=np.clip((Y-(nk-.21))/.17,0,1)*.058; x=put(x,P,(np.abs(X)<v)&(Z>0),k['inner']); band=(np.abs(X)>v)&(np.abs(X)<v+.016)&(Z>0); x=put(x,P,band,np.array(k['col'])*1.08,.9); x=put(x,P,(np.abs(np.abs(X)-v-.016)<.0016)&(Z>0),np.array(k['col'])*.55,.8); x=put(x,P,(np.abs(X)<.0013)&(Z>0)&(Y<nk-.21),np.array(k['col'])*.45,.9)
    for i in range(5): r=((X-.0085)**2+(Y-(nk-.235-i*.062))**2)**.5; x=put(x,P,(r<.0066)&(Z>0),k['btn'])
    rib=(Y<hp-.085)|(np.abs(X)>wr-.045); return np.where(fz_(rib*1.)[...,None]>0,x*(.84+.12*np.sin(xx*s*.9))[...,None],x)
def s_quilt(k,T,P,X,Y,Z,s,nk,hp,bn,xx,yy):        # 누빔 조끼: 마름모 누빔에 꽃무늬, 소매는 뜨개
    ax=np.abs(X); vest=ax<.150+.035*np.clip((Y-(nk-.20))/.15,0,1)*0; f=fold(T,1.0,.6,1.1); kn=np.array(k['knit'])*f*(1+.09*np.sin(xx*s*.7))[...,None]*(1+.04*np.sin(yy*s*1.2))[...,None]
    u=fz_(X+Y)/.052; v=fz_(X-Y)/.052; du=np.abs(u-np.round(u)); dv=np.abs(v-np.round(v)); pf=np.clip(np.minimum(du,dv)*5,0,1)[...,None]; q=np.array(k['col'])*f; rng=np.random.default_rng(3)
    for i in range(130):
        a,b=rng.uniform(-3.14,3.14),rng.uniform(hp-.16,nk); d=np.abs((np.arctan2(fz_(X),fz_(Z))-a+np.pi)%(2*np.pi)-np.pi)*.14; dy=Y-b; r=np.hypot(d,dy); t=np.arctan2(dy,d); q=put(q,P,r<.0200*(.78+.22*np.cos(t*5+i)),k['flower'][i%3],.9); q=put(q,P,r<.0038,(.90,.84,.55),.9)
    q=q*(.70+.36*pf); x=np.where(vest[...,None],q,kn); x=put(x,P,np.abs(ax-.150)<.0045,np.array(k['col'])*.62); x=put(x,P,(ax<.0060)&(Z>0),np.array(k['col'])*.62)
    for i in range(5): r=(X**2+(Y-(nk-.09-i*.075))**2)**.5; x=put(x,P,(r<.0085)&(Z>0),(.86,.80,.62))
    for sx in (-1,1): e=(min(sx*.045,sx*.125),max(sx*.045,sx*.125),hp-.035,hp+.055); x=put(x,P,edge(P,*e),np.array(k['col'])*.50,.9)
    return x
def s_stripe(k,T,P,X,Y,Z,s,nk,hp,bn,xx,yy):       # 가로줄 긴팔 티
    f=fold(T,1.15,.55,1.1); wr=abs(bn('L_Hand')[0]); ax=np.abs(X); u=np.where(ax<.15,Y,ax)/.052; m=(fz_(u)%1)<.42; x=np.where(m[...,None],np.array(k['line']),np.array(k['col']))*f*weave(s,s,.03); rib=(Y<hp-.10)|(ax>wr-.030)|(((X/.085)**2+((Y-nk-.012)/.075)**2)<1); return put(x,P,rib,np.array(k['line'])*.9,.95)
SEWN=dict(track=s_track,coat=s_coat,cardi=s_cardi,quilt=s_quilt,stripe=s_stripe)
def tops(n,c):
    b=c['body']; T=S(b).tex('Tops_01'); s=T.shape[0]; T=np.asarray(Image.fromarray((T*255).astype(np.uint8)).resize((1024,1024),2),np.float32)/255; s=1024; P=S(b).posmap('Tops_01',s); X,Y,Z=[P[...,i] for i in range(3)]; bn=S(b).B; nk=bn('C_Neck')[1]; hp=bn('C_Hips')[1]; k=c['top']; kind=k['kind']; yy,xx=np.mgrid[0:s,0:s]/s
    if kind in SEWN: x=SEWN[kind](k,T,P,X,Y,Z,s,nk,hp,bn,xx,yy)
    elif kind=='hood':
        f=fold(T,1.3,.5,1.12); x=np.array(k['col'])*f*weave(s,s,.03); rib=np.nan_to_num((Y<hp-.030))|np.nan_to_num(np.abs(X)>abs(bn('L_Hand')[0])-.045); x=np.where(rib[...,None],x*(.80+.16*np.sin(xx*s*.9))[...,None],x)
        x=put(x,P,box(P,-.105,.105,hp+.015,hp+.135)*0+edge(P,-.105,.105,hp+.012,hp+.135),np.array(k['col'])*.55,.8)      # 앞주머니 선
        if 'print' in k: r=((X/.055)**2+((Y-(nk-.175))/.055)**2); m=((r<1)&(r>.62)|(np.abs(Y-(nk-.175))<.010)&(np.abs(X)<.05))&(Z>0); x=put(x,P,m,k['print'],.8)
    else:                       # 조끼와 셔츠 견본: 위쪽 조각은 셔츠, 아래쪽은 조끼. 흰 V자는 속셔츠
        L=lum(T); vest=(yy>.355)&(L<.62)|(yy>.52); shirt=~vest; fs=np.clip(np.maximum(L,T[...,2])/.95,.45,1.08)[...,None]**1.1; fv=np.clip(L/np.median(L[(yy>.5)&(T[...,3]>.9)]),.55,1.7)[...,None]**.55
        sc=plaid(P,*k['plaid']) if 'plaid' in k else np.ones((s,s,3))*np.array(k['shirt']); x=np.where(shirt[...,None],sc*fs*weave(s,s,.03),np.array(k['vest'])*fv*weave(s,s,.05 if kind!='knit' else .02))
        if kind=='knit': x=np.where(vest[...,None],x*(1+.07*np.sin(xx*s*.8)*1.)[...,None]*(1+.03*np.sin(yy*s*1.1))[...,None],x)
        if kind=='shirt':       # 조끼까지 셔츠로 이어 입힌다: 앞단, 단추, 주머니
            x=np.array(k['shirt'])*np.where(shirt[...,None],fs,np.clip(fv,.6,1.12)*(1+.09*noise(s,s,30,6)+.05*noise(s,s,12,8))[...,None])*weave(s,s,.03); x=put(x,P,edge(P,-.014,.014,hp-.2,nk-.05),np.array(k['shirt'])*.62,.7)
            for i in range(6): r=(X**2+(Y-(nk-.10-i*.075))**2)**.5; x=put(x,P,(r<.0052)&(Z>0),(.62,.60,.55)); x=put(x,P,(r<.0052)&(r>.0036)&(Z>0),(.40,.38,.34))
            x=put(x,P,edge(P,.050,.115,nk-.215,nk-.130),np.array(k['shirt'])*.62,.8)
        if kind=='work':        # 작업 조끼: 지퍼, 주머니 넷, 어깨 이음선
            x=put(x,P,vest*box(P,-.004,.004,hp-.2,nk-.06),(.55,.53,.46)); x=put(x,P,vest*edge(P,-.010,.010,hp-.2,nk-.06),np.array(k['vest'])*.5,.8)
            for sx in (-1,1):
                for (a0,a1,y0,y1) in ((.040,.120,nk-.220,nk-.125),(.035,.128,hp+.000,hp+.125)):
                    q=(min(sx*a0,sx*a1),max(sx*a0,sx*a1),y0,y1); x=put(x,P,vest*box(P,*q),np.array(k['vest'])*1.12,.55); x=put(x,P,vest*edge(P,*q),np.array(k['vest'])*.42,.9); fl=(q[0],q[1],y1-.026,y1); x=put(x,P,vest*box(P,*fl),np.array(k['vest'])*.86,.8); x=put(x,P,vest*edge(P,*fl),np.array(k['vest'])*.42,.9)
            pen=box(P,.060,.067,nk-.135,nk-.085); x=put(x,P,pen,(.12,.14,.30))
        if kind=='courier':     # 택배 조끼: 가상의 회사 '밤새 택배'. 형광 띠와 등판 글씨
            for y0 in (nk-.300,nk-.250): x=put(x,P,vest*box(P,-.3,.3,y0,y0+.022,1)+vest*box(P,-.3,.3,y0,y0+.022,-1),k['band'])
            x=put(x,P,vest*box(P,-.004,.004,hp-.2,nk-.09),(.62,.62,.60))
            im=Image.new('L',(900,300),0); ImageDraw.Draw(im).text((450,150),'밤새 택배',font=ImageFont.truetype(FONT,190),fill=255,anchor='mm'); im=np.asarray(im,np.float32)/255
            for z_,w_,cx_,cy_ in ((-1,.190,0,nk-.175),(1,.060,.078,nk-.170)):
                u=np.clip(((fz_(X)*z_-cx_*z_)/w_+.5)*899,0,899).astype(int); v=np.clip((.5-(fz_(Y)-cy_)/(w_/3))*299,0,299).astype(int); ins=(np.abs(X-cx_)<w_/2)&(np.abs(Y-cy_)<w_/6)&(Z*z_>0); x=put(x,P,vest*ins*im[v,u],(.93,.92,.86))
            for sx in (-1,1): q=(min(sx*.035,sx*.120),max(sx*.035,sx*.120),hp-.005,hp+.100); x=put(x,P,vest*edge(P,*q),np.array(k['vest'])*.45,.9)
        if kind=='store':       # 편의점 조끼: 가상의 가게. 초록 바탕에 주황 띠, 이름표
            x=put(x,P,vest*box(P,-.3,.3,nk-.245,nk-.215,1)+vest*box(P,-.3,.3,nk-.245,nk-.215,-1),k['band']); x=put(x,P,vest*box(P,-.3,.3,nk-.211,nk-.203,1)+vest*box(P,-.3,.3,nk-.211,nk-.203,-1),(.93,.93,.88))
            x=put(x,P,vest*box(P,-.004,.004,hp-.2,nk-.09),(.80,.80,.76)); x=put(x,P,box(P,.045,.105,nk-.185,nk-.150),(.95,.95,.92)); x=put(x,P,edge(P,.045,.105,nk-.185,nk-.150),(.45,.45,.45),.6)
            for i,w in ((0,.036),(1,.026)): x=put(x,P,box(P,.054,.054+w,nk-.1665-i*.010,nk-.1615-i*.010),(.2,.2,.22))
            for sx in (-1,1): q=(min(sx*.03,sx*.115),max(sx*.03,sx*.115),hp-.005,hp+.095); x=put(x,P,vest*edge(P,*q),np.array(k['vest'])*.5,.8)
    save(n,'top',np.dstack([x,T[...,3]]))
def dress(n,c):                # 엄마: 원피스 견본을 뜨개 윗옷과 긴 치마로 나누고 앞치마를 두른다
    b=c['body']; T=S(b).tex('Tops_01'); T=np.asarray(Image.fromarray((T*255).astype(np.uint8)).resize((1024,1024),2),np.float32)/255; s=1024; P=S(b).posmap('Tops_01',s); X,Y,Z=[P[...,i] for i in range(3)]; bn=S(b).B; nk=bn('C_Neck')[1]; hp=bn('C_Hips')[1]; k=c['top']; yy,xx=np.mgrid[0:s,0:s]/s
    f=fold(T,1.2,.5,1.12); up=np.nan_to_num(Y>hp+.075)|np.nan_to_num(np.abs(X)>.13)&np.nan_to_num(Y>hp+.1); x=np.where(up[...,None],np.array(k['knit'])*f*(1+.08*np.sin(xx*s*.75))[...,None],np.array(k['skirt'])*f*weave(s,s,.04))
    rng=np.random.default_rng(5)                         # 치마의 잔꽃
    for _ in range(170):
        a=rng.uniform(-3.14,3.14); hy=rng.uniform(hp-.5,hp+.07); d=(np.abs(np.arctan2(fz_(X),fz_(Z))-a)*.17)**2+(Y-hy)**2; x=put(x,P,(d<.0048**2)&~up,k['flower'],.75)
    if 'bloom' in k:                                     # 홈웨어: 위아래가 같은 큰 꽃무늬
        x=np.array(k['knit'])*f*weave(s,s,.03); rng=np.random.default_rng(9)
        for i in range(260):
            a=rng.uniform(-3.14,3.14); hy=rng.uniform(hp-.5,nk+.03); d=np.abs((np.arctan2(fz_(X),fz_(Z))-a+np.pi)%(2*np.pi)-np.pi)*.16; far=np.abs(X)>.14
            if i%4==0: d=np.abs(fz_(X)-rng.uniform(-.55,.55)); hy=bn('L_UpperArm')[1]+rng.uniform(-.05,.05)
            r=np.hypot(d,Y-hy); t=np.arctan2(Y-hy,d); w=.030*(.80+.20*np.cos(t*5+i)); sel=far if i%4==0 else ~far; x=put(x,P,(r<w)&sel,k['bloom'][i%3],.9); x=put(x,P,(r<.0080)&sel,(.95,.88,.60),.9)
    save(n,'top',np.dstack([x,T[...,3]]))
def bottoms(n,c):
    T=S(c.get('legs',c['body'])).tex('Bottoms_01')
    if T is None or 'bottom' not in c: return
    f=fold(T,1.0,.35,2.2); m=np.array(c['bottom']); g=np.clip(lum(T)/np.median(lum(T)[T[...,3]>.9]),.4,2.4)[...,None]**.55; h,w=T.shape[:2]; x=m*g*weave(h,w,.06 if c.get('jean') else .03)
    if 'bottom_flower' in c or 'bottom_side' in c:
        P=S(c.get('legs',c['body'])).posmap('Bottoms_01',h); X,Y,Z=[P[...,i] for i in range(3)]; b_=S(c.get('legs',c['body'])).B('L_UpperLeg'); rng=np.random.default_rng(8)
        if 'bottom_side' in c:
            for o in (-.012,.012): x=put(x,P,(np.abs(Z-b_[2]-o)<.0052)&(np.abs(X)>abs(b_[0])+.012),c['bottom_side'])
        if 'bottom_flower' in c:
            for i in range(260): cx,cy,fr=rng.uniform(-.2,.2),rng.uniform(.08,1.0),rng.choice((-1,1)); r=np.hypot(X-cx,Y-cy); t=np.arctan2(Y-cy,X-cx); x=put(x,P,(r<.0125*(.70+.30*np.cos(t*5+i)))&(Z*fr>0),c['bottom_flower'],.85)
    save(n,'bottom',np.dstack([x,T[...,3]]))
def shoes(n,c):
    T=S(c['body']).tex('Shoes_01')
    if T is None or 'shoe' not in c: return
    a=T[...,3]; g=np.clip(lum(T)/max(.02,np.median(lum(T)[a>.9])),.4,2.)[...,None]**.5; s=T.shape[0]; P=S(c['body']).posmap('Shoes_01',s); X,Y,Z=[P[...,i] for i in range(3)]; q=c['shoe']; x=np.array(q['col'])*np.clip(g,.7,1.2)
    x=put(x,P,Y<q.get('sole_h',.026),q.get('sole',(.10,.10,.10)))
    if 'stripe' in q:
        z0=np.nanmin(Z); u=(Z-z0)/(np.nanmax(Z)-z0); side=(Y>.03);
        for o in (.40,.50): x=put(x,P,(np.abs(u-o-(Y-.03)*1.6)<.018)&side&(Y<.085),q['stripe'])
        x=put(x,P,(u>.80)&(Y<.055)&side,np.array(q['col'])*.86); m=(u>.50)&(u<.80)&(Y>.055); x=put(x,P,m&((np.sin(fz_(u)*130)>.35)),(.98,.98,.98)); x=put(x,P,m&((np.sin(fz_(u)*130)<-.55)),np.array(q['col'])*.7)
        x=put(x,P,(np.abs(Y-.028)<.0022),np.array(q['stripe'])*.9)
    save(n,'shoe',np.dstack([x,np.ones((s,s))]))
if __name__=='__main__':
    for n in sys.argv[3:]:
        c=CAST[n]; face(n,c); hair(n,c); bodyskin(n,c); (dress if c['top']['kind']=='dress' else tops)(n,c); bottoms(n,c); shoes(n,c); sleeves(n,c); print('무늬',n)

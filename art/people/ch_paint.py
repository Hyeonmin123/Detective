# 브이로이드 견본(AvatarSample_A) 무늬 → 초아의 무늬.  python3 ch_paint.py 견본.vrm 작업폴더
import sys,struct,json,io,os
import numpy as np
from PIL import Image,ImageFilter,ImageDraw
src,W=sys.argv[1:3]; os.makedirs(W+'/tex',exist_ok=True)
b=open(src,'rb').read(); l=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+l]); o=28+l; T={}
for im in j['images']:
    v=j['bufferViews'][im['bufferView']]; a=o+v.get('byteOffset',0); T[im['name']]=Image.open(io.BytesIO(b[a:a+v['byteLength']])).convert('RGBA')
A=lambda n:np.asarray(T[n],np.float32)/255
def save(n,x,q=None):
    im=Image.fromarray((np.clip(x,0,1)*255+.5).astype(np.uint8)); im.save(W+'/tex/'+n)
lum=lambda c:(c[...,:3]*[.3,.59,.11]).sum(-1)
def blur(x,r):
    return np.asarray(Image.fromarray((np.clip(x,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)),np.float32)/255
SK=np.array([.925,.800,.755])
def even(c,sk,r,k):      # 살빛의 큰 얼룩(하얀 턱, 주황색 목)을 고르게: 넓게 흐린 색을 목표 살빛으로 당긴다
    w=blur(sk.astype(np.float32),r)+1e-3; lo=np.stack([blur(c[...,i]*sk,r)/w for i in range(3)],-1); return np.where(sk[...,None]>0,c*((1-k)+k*SK/np.clip(lo,.2,1)),c)
def ell(s,cx,cy,rx,ry,soft=.5):
    y,x=np.mgrid[0:s,0:s]/s; d=np.sqrt(((x-cx)/rx)**2+((y-cy)/ry)**2); return np.clip((1+soft-d)/(2*soft),0,1)
# --- 얼굴: 노란 기를 빼고, 눈두덩·콧날·볼에 옅은 그늘을 넣는다. 머리카락 밑은 새 머리색으로
f=A('F00_000_00_Face_00'); s=f.shape[0]; c=f[...,:3].copy(); y,x=np.mgrid[0:s,0:s]/s
hair=np.clip((.55-lum(c))/.12,0,1)*(y<.70); c=c*np.array([.965,.925,.93])
gray=lum(c)[...,None]; c=gray+(c-gray)*.82; c=even(c,(hair<.3).astype(np.float32),26,.85)
def shade(m,col,k): c[:]=c*(1-m[...,None]*k)+c*np.array(col)*m[...,None]*k
for sx in (-1,1):
    shade(ell(s,.5+sx*.150,.525,.075,.035,.8),(.74,.56,.54),.42)          # 눈두덩
    shade(ell(s,.5+sx*.150,.598,.060,.014,.9),(.80,.64,.62),.34)          # 눈 밑
    shade(ell(s,.5+sx*.140,.660,.085,.055,.98),(.95,.70,.68),.26)          # 볼의 발그레한 빛
    shade(ell(s,.5+sx*.036,.575,.012,.055,.95),(.84,.69,.65),.32)         # 콧날 옆
shade(ell(s,.5,.755,.030,.0085,.8),(.80,.44,.45),.62)                      # 입술
shade(ell(s,.5,.790,.034,.010,.9),(.84,.69,.65),.45)                        # 입술 밑
HAIR=np.array([.150,.100,.080]); hc=HAIR*(.75+.5*lum(f)/.15)[...,None].clip(.6,1.5)
c=c*(1-hair[...,None])+hc*hair[...,None]; save('ch_face.png',np.dstack([c,f[...,3]]))
# --- 머리카락: 분홍 끝을 없앤 짙은 밤색. 결은 원래 무늬의 밝기에서 얻는다
rng=np.random.default_rng(7)
for k in '1234':
    h=A('F00_000_Hair_00_0'+k); H_,W_=h.shape[:2]; L=lum(h); base=np.median(L,axis=1,keepdims=True); d=np.clip(L-base,-.2,.35)
    st=rng.random((1,W_)); st=np.asarray(Image.fromarray((np.repeat(st,8,0)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.1)),np.float32)[4]/255; st=(st-st.mean())/st.std()
    yy=np.linspace(0,1,H_)[:,None]; c=(HAIR*1.02)[None,None]*(1+.16*st[None,:,None])*(1+.45*yy[...,None]**1.5)*(1+1.5*d[...,None]); save('ch_hair%s.png'%k,np.dstack([c,h[...,3]]))
# --- 카디건: 파란 끈과 매듭을 지우고, 몸판을 바랜 우윳빛으로
t=A('F00_006_01_Tops_01'); c=t[...,:3].copy(); blue=((c[...,2]-c[...,0])>.02)|(lum(c)<.55); m=blur(blue.astype(np.float32),5)>.05; m&=t[...,3]>.2
ok=((~m)&(t[...,3]>.9)).astype(np.float32); ww=blur(ok,30)+1e-3; fill=np.stack([blur(c[...,i]*ok,30)/ww for i in range(3)],-1); mm=blur(m.astype(np.float32),2)[...,None]; c=c*(1-mm)+fill*mm
g=lum(c)[...,None]; det=np.clip(g/np.median(g[t[...,3]>.9]),.4,1.15)**1.7; yy,xx=np.mgrid[0:c.shape[0],0:c.shape[1]]
rib=1+.030*np.sin(xx*.62)[...,None]+.018*np.sin(yy*.9+np.sin(xx*.62)*1.5)[...,None]      # 뜨개 결
c=det*np.array([.80,.745,.66])*rib; save('ch_top.png',np.dstack([c,t[...,3]]))
# --- 몸: 속옷 레이스를 민무늬 짙은 티로, 손톱의 파란색을 살빛으로, 스타킹은 그대로 짙게
bd=A('F00_000_00_Body_00'); s=bd.shape[0]; c=bd[...,:3].copy(); y,x=np.mgrid[0:s,0:s]/s
lace=(y<.225)&(lum(c)<.55)|((y<.225)&(blur((lum(c)<.5).astype(np.float32),7)>.18)&(y>.13)&(x>.25)&(x<.75))
skin=(lum(c)>.55)&~lace; c=np.where(skin[...,None],c*np.array([.965,.925,.93]),c); gr=lum(c)[...,None]; c=np.where(skin[...,None],gr+(c-gr)*.82,c); c=even(c,skin.astype(np.float32),30,.85)
nail=(y>.77)&(c[...,2]>c[...,0]+.01)&(lum(c)>.2); nm=blur(nail.astype(np.float32),3)[...,None]; c=c*(1-nm)+np.array([.86,.68,.64])*nm
top=((y<.46)&(y>.10)&(x>.235)&(x<.765)&(lum(c)<.42)|lace&(x>.2)&(x<.8)); tp=np.clip((blur(top.astype(np.float32),13)-.30)/.06,0,1)*((y>.10)&(y<.46)&(x>.24)&(x<.76)); tm=np.maximum(blur(top.astype(np.float32),2)*((y>.30)|(tp>0)),tp)[...,None]; c=c*(1-tm)+(np.clip(np.where(lum(bd)>.42,.20,lum(bd)),.12,.4)[...,None]*np.array([.62,.62,.66]))*tm
# 몸의 점 자리를 무늬 위에 펴서, 목 밑까지 올라오는 둥근 목 티셔츠를 입힌다
def acc(k):
    a=j['accessors'][k]; v=j['bufferViews'][a['bufferView']]; n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; dt={5126:'<f4',5123:'<u2',5125:'<u4',5121:'u1'}[a['componentType']]
    st=v.get('byteStride',0) or np.dtype(dt).itemsize*n; base=o+v.get('byteOffset',0)+a.get('byteOffset',0); return np.ndarray((a['count'],n),dt,b,base,(st,np.dtype(dt).itemsize)).copy()
def gpos(name):
    par={c:i for i,n in enumerate(j['nodes']) for c in n.get('children',[])}; k=next(i for i,n in enumerate(j['nodes']) if n.get('name')==name); q=np.zeros(3)
    while k is not None: q+=np.array(j['nodes'][k].get('translation',[0,0,0])); k=par.get(k)
    return q
PM=np.full((s,s,3),np.nan,np.float32)
for me in j['meshes']:
    for pr in me['primitives']:
        mt=j['materials'][pr['material']]; tx=mt.get('pbrMetallicRoughness',{}).get('baseColorTexture')
        if not tx or j['images'][j['textures'][tx['index']]['source']]['name']!='F00_000_00_Body_00': continue
        P3=acc(pr['attributes']['POSITION']); UV=acc(pr['attributes']['TEXCOORD_0'])*s; I=acc(pr['indices']).reshape(-1,3)
        for t3 in I:
            u=UV[t3]; x0,y0=np.floor(u.min(0)-1.5).astype(int).clip(0,s-1); x1,y1=np.ceil(u.max(0)+1.5).astype(int).clip(0,s-1); gx,gy=np.meshgrid(np.arange(x0,x1+1)+.5,np.arange(y0,y1+1)+.5)
            d=(u[1,0]-u[0,0])*(u[2,1]-u[0,1])-(u[2,0]-u[0,0])*(u[1,1]-u[0,1])
            if abs(d)<1e-6: continue
            w1=((gx-u[0,0])*(u[2,1]-u[0,1])-(u[2,0]-u[0,0])*(gy-u[0,1]))/d; w2=((u[1,0]-u[0,0])*(gy-u[0,1])-(gx-u[0,0])*(u[1,1]-u[0,1]))/d; e=1.6/max(abs(d)**.5,1.); ins=(w1>-e)&(w2>-e)&(w1+w2<1+e)
            q3=P3[t3[0]]*(1-w1-w2)[...,None]+P3[t3[1]]*w1[...,None]+P3[t3[2]]*w2[...,None]; r_=PM[y0:y1+1,x0:x1+1]; r_[ins]=q3[ins]
nk=gpos('J_Bip_C_Neck'); hp=gpos('J_Bip_C_Hips'); fz=np.sign(gpos('J_Bip_L_ToeBase')[2]-gpos('J_Bip_L_Foot')[2]) or 1
dx=PM[...,0]; dy=PM[...,1]-nk[1]; dz=(PM[...,2]-nk[2])*fz                       # dz: 앞쪽이 +
line=-.007-.012*np.clip((dz+.02)/.07,0,1.3)+1.05*np.clip(np.abs(dx)-.010,0,.055); edge=line-dy     # 목선: 앞은 조금 낮고 뒤는 높다 (m, 모델 크기)
body=(np.abs(dx)<.150)&(PM[...,1]>hp[1])&(dy<.03); tee=np.nan_to_num(np.clip(edge/.0025+.5,0,1)*body)[...,None]; band=np.nan_to_num(np.clip(1-np.abs(edge-.007)/.007,0,1)*body)[...,None]
wv=(1+.05*np.sin(x*s*1.3)+.03*np.sin(y*s*1.7))[...,None]; c=c*(1-tee)+np.array([.088,.084,.096])*wv*(1+.35*band)*tee
un=np.nan_to_num(np.clip((np.abs(dx)-.084)/.004,0,1)*(dy<-.075)*(PM[...,1]>hp[1]+.06)*(np.abs(dx)<.30))[...,None]; c=c*(1-un)+np.array([.60,.555,.49])*un     # 카디건 밑에서 비어져 나오는 데는 같은 색으로
leg=(y>.44)&(lum(bd)<.60)&(bd[...,2]<bd[...,0]+.02)&~((y>.77)&(x>.38)&(x<.62)); lm=blur(leg.astype(np.float32),2)[...,None]*((y<.80)|(x<.25)|(x>.75))[...,None]
c=c*(1-lm)+(np.clip(lum(bd),.05,.6)[...,None]**1.15*np.array([.66,.60,.60]))*lm
hr=(y>.77)&(x>.37)&(x<.63)&(lum(bd)<.5); c=np.where(hr[...,None],HAIR*1.0,c); save('ch_body.png',np.dstack([c,np.ones_like(gr)]))
# --- 치마바지, 눈
q=A('F00_008_01_Bottoms_01'); c=q[...,:3]; g=lum(c)[...,None]; save('ch_bottom.png',np.dstack([np.clip(g,0,.6)*np.array([.62,.64,.72])*1.25,q[...,3]]))
i=A('F00_000_00_EyeIris_00'); c=i[...,:3]; g=lum(c)[...,None]; c=(g**1.25)*np.array([.86,.55,.38])*.95; save('ch_iris.png',np.dstack([c,i[...,3]]))
for a,n,k in (('F00_000_00_EyeWhite_00','ch_white.png',(.90,.885,.89)),('F00_000_00_FaceEyeline_00','ch_line.png',(.55,.45,.45)),('F00_000_00_FaceEyelash_00','ch_lash.png',(.45,.38,.38)),('F00_000_00_FaceBrow_00','ch_brow.png',(.55,.45,.42)),('F00_000_00_EyeHighlight_00','ch_hl.png',(1,1,1)),('F00_000_00_FaceMouth_00','ch_mouth.png',(.9,.82,.82))):
    q=A(a); save(n,np.dstack([q[...,:3]*np.array(k),q[...,3]]))
q=A('F00_000_00_EyeHighlight_00'); g=lum(q)[...,None]; save('ch_hl.png',np.dstack([np.repeat(g,3,-1)*np.array([.97,.97,1.]),q[...,3]*np.clip(g[...,0]*1.2,0,1)]))
print('무늬 끝')

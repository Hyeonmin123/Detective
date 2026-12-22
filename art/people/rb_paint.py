# 로켓박스 무늬 → 세 사람의 무늬. python3 rb_paint.py dg|mj|yg
import sys,numpy as np
from PIL import Image,ImageDraw
def G(a,s):      # 가우스 흐림 (푸리에)
    sy,sx=s if isinstance(s,tuple) else (s,s); fy=np.fft.fftfreq(a.shape[0])[:,None]; fx=np.fft.rfftfreq(a.shape[1])[None]
    return np.fft.irfft2(np.fft.rfft2(a)*np.exp(-2*np.pi**2*((fy*sy)**2+(fx*sx)**2)),a.shape).astype(np.float32)
W=sys.argv[1]; N=2048
def L(p,s=N): return np.asarray(Image.open('src/'+p).convert('RGB').resize((s,s),Image.LANCZOS),np.float32)/255
def A(p,s): return np.asarray(Image.open('src/'+p).convert('RGBA').resize((s,s),Image.LANCZOS),np.float32)/255
lin=lambda x:np.where(x<=.04045,x/12.92,((x+.055)/1.055)**2.4); srgb=lambda x:np.where(x<=.0031308,x*12.92,1.055*np.clip(x,0,None)**(1/2.4)-.055)
lum=lambda x:(x*[.2126,.7152,.0722]).sum(-1)
def save(p,x,q=93): Image.fromarray((np.clip(x,0,1)*255+.5).astype(np.uint8)).save('tex/'+p,quality=q)
def poly(pts,s=N,soft=3):
    m=Image.new('L',(s,s)); ImageDraw.Draw(m).polygon([(x*s,y*s) for x,y in pts],fill=255); return G(np.asarray(m,np.float32)/255,soft)
def ell(cx,cy,rx,ry,s=N,soft=1.):
    y,x=np.mgrid[0:s,0:s]/s; d=np.sqrt(((x-cx)/rx)**2+((y-cy)/ry)**2); return np.clip((1+soft-d)/(soft*2),0,1)
SK=dict(dg=(.80,.64,.55),mj=(.80,.635,.54),yg=(.72,.55,.45))[W]      # 볼의 살빛
HEAD=dict(dg='m008',mj='m024',yg='m017')[W]; BODY=dict(dg='m008',mj='m152',yg='m101')[W]
h=lin(L(HEAD+'_head.png'))
# --- 얼굴 살빛 맞추기: 볼 색을 목표로 옮기고, 눈·이·머리카락은 그대로 둔다
def tone(x,ref,goal,k=1.): return x*(1+k*(lin(np.array(goal,np.float32))/ref-1))
ck=h[int(.30*N):int(.36*N),int(.40*N):int(.44*N)].mean((0,1)); print('볼',srgb(ck))
sat=(h.max(-1)-h.min(-1))/(h.max(-1)+1e-4); skin=np.clip((lum(h)-.07)/.10,0,1); y=np.mgrid[0:N,0:N][0]/N
xx=np.mgrid[0:N,0:N][1]/N; face=(y<.595)|((y<.84)&(xx>.235))|((y<.90)&(xx>.37)&(xx<.80)); h=np.where(face[...,None],h*(1-skin[...,None])+tone(h,ck,SK)*skin[...,None],h)
# 얼굴 아닌 곳(눈·입속)은 그대로
if W=='yg':      # 나이: 나이 든 얼굴의 주름과 잡티를 얹는다
    o=lin(L('m101_head.png')); lo=np.log(lum(o)+.02); d=lo-G(lo,15); d=np.clip(d,-.55,.30)
    m=ell(.5,.36,.17,.17,soft=.18)*(1-ell(.405,.275,.045,.028,soft=.5))*(1-ell(.595,.275,.045,.028,soft=.5))*(1-ell(.5,.405,.07,.022,soft=.4))
    m*=(y>.20); h*=np.exp(d*m*.95)[...,None]
    bag=np.maximum(ell(.43,.312,.040,.016,soft=.7),ell(.57,.312,.040,.016,soft=.7)); h*=(1-.22*bag)[...,None]*np.array([1,.97,.97])
    beard=np.clip(ell(.5,.455,.115,.075,soft=.45)-ell(.5,.405,.055,.016,soft=.5),0,1)*(y>.375); rn=G(np.random.default_rng(3).random((N,N)),1.1); rn=(rn-rn.mean())/rn.std()
    h*=(1-beard*(.16+.10*np.clip(rn,-1,2)))[...,None]*np.array([1-.02,1,1.02])
    # 옆머리의 흰머리
    hair=np.clip((.09-lum(h))/.05,0,1)*face; g=np.maximum(ell(.27,.27,.09,.13,soft=.5),ell(.73,.27,.09,.13,soft=.5)); st=G(np.random.default_rng(5).random((N,N)),(5,.8)); st=np.clip((st-st.mean())/st.std(),0,2)
    h+=(hair*g*st*.034)[...,None]
if W=='mj':      # 밤새 못 잔 눈: 눈가가 붉고 그늘졌다
    r=np.maximum(ell(.43,.292,.034,.022,soft=.7),ell(.57,.292,.034,.022,soft=.7)); h*=1-r[...,None]*np.array([.10,.24,.22])
if W=='dg':
    r=np.maximum(ell(.43,.300,.034,.016,soft=.7),ell(.57,.300,.034,.016,soft=.7)); h*=1-r[...,None]*np.array([.10,.15,.12])
    b=lin(L('m024_head.png')); lb=np.log(lum(b)+.02); d=np.clip(lb-G(lb,40),-1.2,0)      # 눈썹이 옅어서 조금 짙게
    m=np.maximum(ell(.415,.243,.060,.022,soft=.35),ell(.585,.243,.060,.022,soft=.35)); h*=np.exp(d*m*.95)[...,None]
lo_=(y>.50)&((y<.595)|(xx>.37)|((xx>.235)&(y<.83))); full=((lum(h)>.05)&lo_).astype(np.float32); full=(G(full,3)>.97).astype(np.float32)
if W=='yg': full*=1-((xx>.58)&(y>.62))
mean=h[int(.52*N):int(.56*N),int(.42*N):int(.58*N)].mean((0,1)); ww=G(full,40)+1e-3; fill=np.stack([(G(h[...,i]*full,40)+1e-3*mean[i])/ww for i in range(3)],-1); fm=(lo_*np.clip((y-.56)/.03,0,1)*(1-G(full,2)))[...,None]; h=h*(1-fm)+fill*fm
hairk=dict(dg=1.9,mj=1.4,yg=.85)[W]; hm=np.clip((.06-lum(h))/.04,0,1)*(y<.5); h*=(1-hm*(1-hairk))[...,None]
if W!='mj':
    dk=np.clip((.24-lum(h))/.12,0,1)*np.clip((.225-y)/.03,0,1)*np.clip((lum(h)-.03)/.03,0,1); h=h*(1-dict(dg=.85,yg=.72)[W]*dk[...,None])
save(W+'_head.jpg',srgb(h))
# --- 몸
b=lin(L(BODY+'_body.png')); l=lum(b); x=np.mgrid[0:N,0:N][1]/N
hand=((y>.83)&((x<.235)|(x>.765)))&((b[...,0]>b[...,2]*1.25)); hs=G(hand.astype(np.float32),2)
hr=b[hand].mean(0); hd=tone(b,hr,tuple(np.array(SK)*.95))
if W=='dg':
    c=l[...,None]*np.array([.52,.56,.72])*1.0; white=np.clip((l-.16)/.12,0,1); c=c*(1-white[...,None])+srgb(b)**2.2*white[...,None]*.92
    tie=poly([(.345,.862),(.52,.862),(.60,.93),(.60,1),(.345,1)]); c=c*(1-tie[...,None])+(np.sqrt(l)[...,None]*np.array([.115,.022,.030])*1.2)*tie[...,None]
if W=='mj':
    dl=l/G(l,60)                                            # 주름만 남긴다
    coat=(.35*l/.62+.65*dl)[...,None]**1.5*np.array([.040,.041,.046])
    # 바지: 위의 왼쪽·오른쪽 큰 조각
    leg=np.maximum(poly([(0,0),(.29,0),(.29,.46),(0,.46)]),poly([(.71,0),(1,0),(1,.46),(.71,.46)])); pant=(dl**1.6)[...,None]*np.array([.016,.016,.018])
    c=coat*(1-leg[...,None])+pant*leg[...,None]
    tee=poly([(.452,.505),(.470,.48),(.530,.48),(.548,.505),(.545,.56),(.527,.63),(.527,.80),(.500,.81),(.473,.79),(.473,.63),(.455,.56)],soft=2); c=c*(1-tee[...,None])+(np.clip(l/.75,0,1)[...,None]**1.2*np.array([.40,.40,.41]))*tee[...,None]
    sh=np.maximum(poly([(.21,1),(.215,.95),(.27,.84),(.33,.84),(.39,.93),(.39,1)]),poly([(.61,1),(.61,.93),(.67,.84),(.73,.84),(.785,.95),(.79,1)])); c=c*(1-sh[...,None])+(l[...,None]/.6)**1.3*np.array([.030,.027,.026])*sh[...,None]
if W=='yg':
    blue=np.clip((b[...,2]-b[...,0]*1.6)/.03,0,1); red=np.clip((b[...,0]-b[...,2]*3)/.05,0,1)*(1-hs)*(y<.62); lb=b[...,2]*.55+b[...,1]*.6
    k=lb/.13; c1=k[...,None]**1.15*np.array([.088,.080,.050]); leg=np.maximum(poly([(0,0),(.285,0),(.285,.455),(0,.455)]),poly([(.715,0),(1,0),(1,.455),(.715,.455)])); belt=poly([(.45,.61),(.545,.61),(.60,.77),(.60,.81),(.40,.81),(.40,.77)])
    c2=k[...,None]**1.1*np.array([.030,.030,.033]); c0=c1*(1-leg[...,None])+c2*leg[...,None]
    grey=l[...,None]*np.array([.36,.365,.38]); c=grey*(1-blue[...,None])+c0*blue[...,None]; sx=np.clip((np.abs(xx-.5)-.030)/.035,0,1); sm=(1-.80*sx*sx*(3-2*sx))[...,None]*(.72+.28*np.clip(G(k,14)/.9,0,1.2))[...,None]*np.array([.150,.152,.160]); c=c*(1-belt[...,None])+sm*belt[...,None]
    lin_=poly([(.325,.77),(.675,.77),(.675,.88),(.325,.88)])[...,None]*(1-np.clip(belt,0,1))[...,None]; c=c*(1-lin_)+(l[...,None]*np.array([.075,.070,.050]))*lin_
    rm=G((red>.2).astype(np.float32),5); rm=np.clip(rm*4,0,1)[...,None]; flat=np.where(leg[...,None]>.5,np.array([.028,.028,.031]),np.array([.080,.073,.046])); c=c*(1-rm)+flat*rm
    sh=np.maximum(poly([(.21,1),(.215,.93),(.30,.83),(.42,.97),(.42,1)]),poly([(.58,1),(.58,.97),(.70,.83),(.785,.93),(.79,1)])); c=c*(1-sh[...,None])+(l[...,None]*np.array([.42,.40,.38]))*sh[...,None]
c=c*(1-hs[...,None])+hd*hs[...,None]; save(W+'_body.jpg',srgb(c))
# --- 머리카락
o=A(dict(dg='m008',mj='m024',yg='m017')[W]+'_opacity.png',1024); oh=lin(o[...,:3]); ref=h[int(.12*N):int(.25*N),int(.04*N):int(.21*N)].mean((0,1)); av=oh[o[...,3]>.6].mean(0); o[...,:3]=srgb(oh/av*ref*1.1); print('머리색',ref,av); Image.fromarray((np.clip(o,0,1)*255+.5).astype(np.uint8)).save('tex/'+W+'_hair.png')

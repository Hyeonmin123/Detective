# 가족사진 세 가지(셋, 아빠 자리가 빈 둘, 혼자)와 집주인이 쓰는 오려 낸 얼굴: python3 se_album.py 작업폴더 → 작업폴더/album/
import sys,os
import numpy as np
from PIL import Image,ImageFilter,ImageDraw
W=sys.argv[1]; O=W+'/album/'; os.makedirs(O,exist_ok=True); R=np.random.default_rng(3)
def noise(h,w,cy,cx,seed,o=3):
    r=np.random.default_rng(seed); x=np.zeros((h,w),np.float32); a=1.
    for i in range(o): t=(r.random((max(2,int(h/cy)),max(2,int(w/cx))))*255).astype(np.uint8); x+=a*(np.asarray(Image.fromarray(t).resize((w,h),3),np.float32)/255-.5); a*=.5; cy/=2; cx/=2
    return x
mix=lambda a,b,t:a+(b-a)*np.clip(t,0,1)[...,None]
def sea(w,h,hz=.36):                       # 여름 바다
    y,x=np.mgrid[0:h,0:w]/np.array([h,w]).reshape(2,1,1); I=mix(np.array([.36,.60,.80]),np.array([.78,.88,.92]),y/hz); I=mix(I,np.array([.97,.97,.95]),(noise(h,w,h*.09,w*.22,1)+.12)*3*np.clip((hz-y)/hz*1.6,0,1))
    s=(y-hz)/.30; S=mix(np.array([.16,.42,.52]),np.array([.38,.66,.66]),s); S=S*(1+.22*noise(h,w,h*.012,w*.10,2)[...,None]); I=np.where((y>hz)[...,None],S,I)
    sh=hz+.27+.025*np.sin(x*7+1)+.03*noise(h,w,h,w*.15,4); foam=np.exp(-((y-sh)/.012)**2)+.7*np.exp(-((y-sh+.045)/.007)**2)*(noise(h,w,h*.05,w*.05,6)>-.1); sand=mix(np.array([.62,.55,.44]),np.array([.86,.78,.62]),(y-sh)/.12); sand=sand*(1+.10*noise(h,w,6,6,5,2)[...,None]); I=np.where((y>sh)[...,None],sand,I); return np.clip(mix(I,np.array([1,1,.98]),foam*.9),0,1)
def film(I,fade=.5,grain=.035,seed=9):     # 오래된 필름 사진의 색
    h,w=I.shape[:2]; y,x=np.mgrid[0:h,0:w]; I=np.asarray(Image.fromarray((np.clip(I,0,1)*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(h/900)),np.float32)/255
    l=(I*[.3,.59,.11]).sum(-1,keepdims=True); I=l+(I-l)*(1-.25*fade); I=I*(1-.16*fade)+.10*fade*np.array([1,.86,.70]); I=I*np.array([1.03,1.0,.93]); v=((x/w-.5)**2+(y/h-.5)**2); I=I*(1-.45*v)[...,None]; g=np.random.default_rng(seed).normal(0,grain,(h,w,1)); return np.clip(I+g,0,1)
def paste(I,p,cx,foot,hh):                  # 투명 바탕 그림을 놓는다. cx, foot, hh는 화면 비율
    h,w=I.shape[:2]; a=Image.open(p).convert('RGBA'); b=a.getbbox(); a=a.crop(b); k=hh*h/a.height; a=a.resize((int(a.width*k),int(a.height*k)),3); x0=int(cx*w-a.width/2); y0=int(foot*h-a.height); L=Image.new('RGBA',(w,h)); L.paste(a,(x0,y0)); L=np.asarray(L,np.float32)/255
    sd=np.asarray(Image.fromarray((L[...,3]*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(w/60)),np.float32)/255; I=I*(1-.16*np.roll(sd,w//40,1))[...,None]; return I*(1-L[...,3:])+L[...,:3]*np.array([1.02,1,.96])*L[...,3:]
w,h=1200,900; PP=dict(dad=(.285,1.62,1.50),mom=(.735,1.60,1.355),kid=(.515,1.585,.965))
for n,who in ((3,('dad','mom','kid')),(2,('mom','kid')),(1,('kid',))):
    I=sea(w,h)
    for p in who: I=paste(I,W+'/%s/p_%s.png'%(p,p),*PP[p])
    I=film(I); F=np.ones((h+90,w+90,3))*np.array([.95,.94,.90]); F[45:-45,45:-45]=I; Image.fromarray((F*255).astype(np.uint8)).save(O+'photo%d.png'%n)
# ---------- 오려 낸 얼굴 ----------
FC=[('dad','sea',0,0),('han','studio',0,1),('taeo','bw',1,0),('clerk','sepia',0,0),('moon','studio',1,0),('mom','bw',0,0),('han','sepia',1,0),('clerk','bw',1,1),('taeo','sea',0,1)]
S=512
for i,(n,bg,fl,wear) in enumerate(FC):
    a=np.asarray(Image.open(W+'/%s/f_%s.png'%(n,n)).convert('RGBA'),np.float32)/255
    if fl: a=a[:,::-1]
    B=sea(S,S,.62) if bg=='sea' else np.ones((S,S,3))*np.linspace(.55,.80,S)[:,None,None]*np.array(dict(studio=(.62,.74,.86),bw=(1,1,1),sepia=(1,.95,.85))[bg])
    I=B*(1-a[...,3:])+a[...,:3]*a[...,3:]; I=film(I,.35+.35*wear,.03,i); l=(I*[.3,.59,.11]).sum(-1,keepdims=True)
    if bg=='bw': I=l*np.array([.98,.99,1.])*.92+.05
    if bg=='sepia': I=l*np.array([1.08,.93,.74])*.95+.03
    cx,cy=S*.5,S*.52; P=[]; A=a[...,3]>.4; N=23; r=np.random.default_rng(20+i); lim=dict(dad=.815,mom=.765,taeo=.84,moon=.795,han=.805,clerk=.785)[n]*S     # 턱 바로 아래에서 자른다
    for k in range(N):
        t=2*np.pi*(k+r.uniform(-.25,.25))/N; d=np.array([np.sin(t),-np.cos(t)]); q=0
        for s in range(20,330,3):
            x,y=int(cx+d[0]*s),int(cy+d[1]*s)
            if 0<=x<S and 0<=y<S and A[y,x] and y<lim: q=s
        s=min(q+r.uniform(3,20),S*.42); x,y=cx+d[0]*s,cy+d[1]*s; P.append((float(np.clip(x,8,S-8)),float(np.clip(y,8,lim+r.uniform(2,22)))))
    m=Image.new('L',(S*2,S*2)); ImageDraw.Draw(m).polygon([(x*2,y*2) for x,y in P],fill=255); m=m.resize((S,S),1); e=np.asarray(m.filter(ImageFilter.MinFilter(9)),np.float32)/255; m=np.asarray(m,np.float32)/255
    cr=np.clip(noise(S,S,S*.25,S*.25,50+i),-.3,.3); I=I*(1+.25*cr)[...,None]              # 구겨진 자국
    for _ in range(1+2*wear):
        x0,y0=r.uniform(100,400,2); t=r.uniform(0,3.14); yy,xx=np.mgrid[0:S,0:S]; d=(xx-x0)*np.sin(t)-(yy-y0)*np.cos(t); I=I*(1-.12*np.exp(-(d/1.6)**2))[...,None]+(.08*np.exp(-((d-3)/1.8)**2))[...,None]
    I=mix(np.ones((S,S,3))*np.array([.93,.92,.88]),I,e); Image.fromarray((np.dstack([np.clip(I,0,1),m])*255).astype(np.uint8)).save(O+'face%d.png'%i)

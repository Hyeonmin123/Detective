# 때 무늬: 벽과 바닥에 덧입힐 얼룩(R), 잔 때와 긁힘(G), 흘러내린 물때(B). 이어 붙여도 이음매가 없다
# python3 art/grime.py → godot/assets/tex/grime.png
import os
import numpy as np
from PIL import Image
N=512; R=np.random.default_rng(302)
def fbm(cy,cx,o,seed,p=.5):                      # 가장자리가 이어지는 잡음
    r=np.random.default_rng(seed); s=np.zeros((N,N)); a=1.; t=0
    for i in range(o):
        g=r.random((cy,cx)); y=np.arange(N)/N*cy; x=np.arange(N)/N*cx; yi=y.astype(int); xi=x.astype(int); f=lambda u:u*u*(3-2*u); v=f(y-yi)[:,None]; u=f(x-xi)[None]
        G=lambda a_,b_: g[np.ix_((yi+a_)%cy,(xi+b_)%cx)]
        s+=a*((G(0,0)*(1-u)+G(0,1)*u)*(1-v)+(G(1,0)*(1-u)+G(1,1)*u)*v); t+=a; a*=p; cy*=2; cx*=2
    s/=t; return (s-s.min())/(s.max()-s.min())
st=lambda a,b,x: (lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
# 얼룩: 가장자리가 짙은 물 얼룩과 뭉근한 때
a=fbm(4,4,6,1); b=fbm(5,5,5,2); ring=np.exp(-((b-.56)/.018)**2)*st(.35,.6,fbm(6,6,4,3)); r=np.clip(.75*st(.42,.78,a)+.35*st(.50,.75,b)*st(.4,.7,a)+.30*ring,0,1)
# 잔 때: 고운 알갱이, 점, 긁힌 줄
g=.5+.55*(fbm(64,64,3,4)-.5)+.35*(fbm(16,16,4,5)-.5); y,x=np.mgrid[0:N,0:N]
for _ in range(150):
    cx,cy=R.random(2)*N; rr=R.uniform(.6,2.4); d=np.hypot((x-cx+N/2)%N-N/2,(y-cy+N/2)%N-N/2); g-=.35*np.exp(-(d/rr)**2)
for _ in range(38):
    px,py=R.random(2)*N; an=R.uniform(0,np.pi); L=int(R.uniform(12,70)); s=R.choice([-1,1])*R.uniform(.05,.16)
    for k in range(L): g[int(py+np.sin(an)*k)%N,int(px+np.cos(an)*k+2*np.sin(k/17))%N]+=s
# 물때: 위에서 아래로 길게
c=np.zeros((N,N)); w=fbm(1,40,3,6)[0]; c+=st(.55,.85,fbm(3,48,4,7))*st(.3,.7,fbm(3,6,3,8))
for _ in range(34):
    px=R.random()*N; py=R.random()*N; L=R.uniform(60,260); wd=R.uniform(1.2,5); t=((y-py)%N)/L; dx=(x-px-3*np.sin(y/40+px)+N/2)%N-N/2; c+=np.where(t<1,(1-t)**1.3*st(0,.03,t),0)*np.exp(-(dx/(wd*(1-.4*np.clip(t,0,1))))**2)*R.uniform(.25,.8)
o=(np.clip(np.stack([r,g,np.clip(c,0,1)],-1),0,1)*255).astype(np.uint8)
Image.fromarray(o).save(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../godot/assets/tex/grime.png'))

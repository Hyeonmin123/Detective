# '아무도 없네'에 쓰는 소리를 합성한다: python3 sounds.py 폴더
import sys,os
import numpy as np
from scipy.signal import butter,sosfilt,sosfiltfilt
from scipy.io import wavfile
R=44100; D=sys.argv[1]; os.makedirs(D,exist_ok=True); rng=np.random.default_rng(5)
T=lambda s:np.arange(int(s*R))/R
def bp(x,a,b,o=2): return sosfilt(butter(o,[a/(R/2),min(b,R*.49)/(R/2)],'band',output='sos'),x)
def lp(x,f,o=2): return sosfilt(butter(o,f/(R/2),output='sos'),x)
def save(n,x,peak=.8,fade=.004):
    k=int(fade*R); x=x.copy(); x[:k]*=np.linspace(0,1,k); x[-k*4:]*=np.linspace(1,0,k*4); x=x/np.abs(x).max()*peak; wavfile.write(D+'/%s.wav'%n,R,(x*32767).astype(np.int16)); print(n,round(len(x)/R,2),'초 rms',round(float(20*np.log10(np.sqrt((x**2).mean())+1e-9)),1))
def put(b,at,x,a=1.):
    i=int(at*R); n=min(len(x),len(b)-i); b[i:i+n]+=a*x[:n]
def smooth_noise(n,f): x=rng.standard_normal(int(n)); return lp(x,f)/np.sqrt(f/(R/2))
# 쇠 옷걸이끼리 부딪힌다: 어긋난 배음, 짧은 여운, 되튀는 잔소리
def clink(f,dec,a=1.):
    t=T(.5); x=np.zeros_like(t)
    for m,g in ((1,1),(1.52,.7),(2.31,.5),(2.93,.35),(4.17,.22)): x+=g*np.sin(2*np.pi*f*m*t*(1+rng.uniform(-.004,.004))+rng.uniform(0,6))*np.exp(-t/(dec/m**.7))
    n=bp(rng.standard_normal(len(t)),2500,9000)*np.exp(-t/.0025); return a*(x*.35+n*.9)
b=np.zeros(int(1.5*R)); put(b,.0,clink(1870,.055)); put(b,.012,clink(2240,.05),.6); put(b,.17,clink(1890,.045),.28); put(b,.29,clink(2230,.04),.16); put(b,.46,clink(1880,.035),.07)
w=bp(rng.standard_normal(len(b)),180,900)*np.exp(-((np.arange(len(b))/R-.05)/.12)**2); b+=w*.10; save('hanger',b)
b=np.zeros(int(1.6*R))
for i,at in enumerate((0,.21,.44,.71,1.02)): put(b,at,clink(1850+rng.uniform(-60,420),.04),.5*.62**i)
save('hanger_swing',b,.5)
# 옷깃 스치는 소리
def rustle(d,k=5,hi=5200):
    n=int(d*R); x=rng.standard_normal(n); e=np.zeros(n); t=np.arange(n)/R
    for _ in range(k): c=rng.uniform(.08,d-.1); s=rng.uniform(.03,.11); e+=rng.uniform(.4,1)*np.exp(-((t-c)/s)**2)
    g=np.abs(lp(rng.standard_normal(n),45))*8; return (bp(x,500,hi)*.8+bp(x,150,600)*1.1)*e*(.5+g)
save('rustle1',rustle(1.1,7)); save('rustle2',rustle(.6,3,3800))
# 옷장 문: 자석이 떨어지는 소리, 얇은 문짝, 작은 경첩 소리
def squeak(d,f0,f1,a):
    t=T(d); f=np.interp(t,[0,d*.3,d*.7,d],[f0,(f0+f1)/2*1.04,f1*.97,f1])*(1+.012*lp(rng.standard_normal(len(t)),18)*30); ph=np.cumsum(2*np.pi*f/R); st=.5+.5*np.sign(np.sin(2*np.pi*np.cumsum(np.interp(t,[0,d],[34,52])/R)))  ; st=lp(st,400)
    x=(np.sin(ph)+.6*np.sin(2.01*ph)+.35*np.sin(3.02*ph)+.2*np.sin(4.9*ph))*st; return a*x*np.sin(np.pi*np.clip(t/d,0,1))**.7
def wood(f,a,dec=.05): t=T(.4); x=sum(g*np.sin(2*np.pi*f*m*t)*np.exp(-t/(dec/m)) for m,g in ((1,1),(1.9,.5),(3.1,.25),(4.7,.12))); return a*(x+lp(rng.standard_normal(len(t)),900)*np.exp(-t/.018)*3)
b=np.zeros(int(2.0*R)); put(b,0,wood(210,.5,.02)); put(b,0,bp(rng.standard_normal(3000),2000,7000)*np.exp(-np.arange(3000)/R/.003),.5); put(b,.12,squeak(.95,520,690,.16)); put(b,.75,squeak(.55,640,560,.09)); save('closet_open',b,.7)
b=np.zeros(int(1.6*R)); put(b,.0,squeak(.8,660,500,.13)); put(b,.86,wood(128,.9)); put(b,.875,bp(rng.standard_normal(3000),1500,6000)*np.exp(-np.arange(3000)/R/.004),.35); save('closet_close',b,.75)
# 숨: 들숨은 높고 좁게, 날숨은 낮고 길게. 몸속에서 듣는 내 숨은 낮은 쪽이 두껍다
def breath(tin,tout,near,shake=0.,gap=.12):
    def part(d,f,q,up):
        n=int(d*R); x=rng.standard_normal(n); t=np.linspace(0,1,n); e=np.sin(np.pi*t**(.62 if up else .42))**1.25
        y=sum(g*bp(x,fc*.82,fc*1.2,1) for fc,g in f); y+=q*lp(x,320)*near
        if shake: e*=1-shake*(.5+.5*np.sin(2*np.pi*np.cumsum(7.5+2*lp(rng.standard_normal(n),4)*40)/R))
        return y*e
    a=part(tin,((1450,1.),(2600,.8),(4100,.35)),.25,True); c=part(tout,((620,1.),(1250,.8),(2300,.35)),.55,False)
    return np.concatenate([a*.8,np.zeros(int(gap*R)),c])
save('me_breath1',breath(.62,.85,1.,.45)); save('me_breath2',breath(.55,.95,1.,.55)); save('me_breath3',breath(.7,.8,1.,.35)); save('me_gasp',breath(.34,.10,1.,.2,.0)); save('me_let',breath(.25,1.5,1.,.7))
save('her_breath',breath(1.05,1.45,.35,.0,.25),.6)
# 양말 신은 발: 장판을 누르는 낮은 소리
for i in range(4):
    t=T(.32); x=lp(rng.standard_normal(len(t)),260+30*i)*np.exp(-t/.030)*4+np.sin(2*np.pi*(62+5*i)*t)*np.exp(-t/.045)*.8; s=bp(rng.standard_normal(len(t)),700,2600)*np.exp(-((t-.045)/.035)**2)*.10; y=bp(rng.standard_normal(len(t)),160,420)*np.exp(-((t-.10)/.03)**2)*(.35 if i==2 else .1); save('sock%d'%i,x+s+y,.7)
# 눈이 마주치는 동안: 아주 낮은 울림과 귀울림. 가락도 박자도 없다
def seam(x,s=1.):
    k=int(s*R); y=x[:-k].copy(); f=np.linspace(0,1,k); y[:k]=y[:k]*f+x[-k:]*(1-f); return y
t=T(13.); d=lp(rng.standard_normal(len(t)),90,3)*5; x=.5*np.sin(2*np.pi*41*t)+.42*np.sin(2*np.pi*43.3*t)+.16*np.sin(2*np.pi*61.7*t)+d*.35; x*=.75+.25*np.sin(2*np.pi*t/12); wavfile.write(D+'/low.wav',R,(seam(x)/2.6*32767*.8).clip(-32767,32767).astype(np.int16))
x=.5*np.sin(2*np.pi*7930*t)+.35*np.sin(2*np.pi*7936.5*t)+.12*np.sin(2*np.pi*5210*t); wavfile.write(D+'/ring_ear.wav',R,(seam(x)*.5*32767).astype(np.int16))
# 빈방의 공기
x=lp(rng.standard_normal(len(t)),170,2)*3+bp(rng.standard_normal(len(t)),300,1100)*.05; x*=.8+.2*np.sin(2*np.pi*t/12); wavfile.write(D+'/air.wav',R,(seam(x)/np.abs(x).max()*.7*32767).astype(np.int16)); print('끝')

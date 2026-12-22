# 도겸의 얼굴: MakeHuman 얼굴 + 얼굴형 자료(CC0) + 직접 칠한 피부와 눈
from dg_base import *
D=os.environ['MH_TARGETS']+'/'
def tg(n):
    d=np.zeros_like(V)
    for l in open(D+n+'.target'):
        q=l.split()
        if l[0]!='#' and len(q)==4: d[int(q[0])]=[float(x) for x in q[1:]]
    return conv(d)
# 순하고 피곤한 서른한 살: 쌍꺼풀 없는 눈, 조금 긴 얼굴, 다문 입
FACE={'nose/nose-width2-decr':.3,'nose/nose-width3-decr':.4,'nose/nose-hump-incr':.2,'nose/nose-scale-depth-incr':.3,'nose/nose-width1-decr':.1,
 'head/head-oval':.3,'head/head-rectangular':.15,'chin/chin-width-decr':.15,'chin/chin-prominent-incr':.2,'cheek/*-cheek-bones-incr':.3,'cheek/*-cheek-volume-decr':.45,'cheek/*-cheek-inner-decr':.2,
 'eyes/*-eye-height2-incr':.28,'eyes/*-eye-height1-incr':.12,'eyes/*-eye-height3-incr':.12,'eyes/*-eye-scale-incr':.22,'eyes/*-eye-bag-incr':.3,'eyebrows/eyebrows-trans-forward':.25,'forehead/forehead-temple-decr':.15,
 'mouth/mouth-scale-horiz-incr':.15,'mouth/mouth-upperlip-volume-decr':.2,'mouth/mouth-lowerlip-middle-up':.25,'mouth/mouth-upperlip-middle-down':.1,'mouth/mouth-angles-up':.32,'eyebrows/eyebrows-angle-up':.0}
import ast, os
if WHO=='yg':   # 마흔넷의 형사: 각진 턱, 처진 눈매, 눈 밑 주머니, 팔자 주름. 피곤하지만 믿음이 가는 얼굴
    FACE={'head/head-square':.35,'head/head-fat-incr':.12,'chin/chin-width-incr':.35,'chin/chin-prominent-incr':.15,'cheek/*-cheek-bones-incr':.45,'cheek/*-cheek-volume-decr':.15,
     'nose/nose-width2-incr':.15,'nose/nose-flaring-incr':.15,'nose/nose-hump-incr':.25,'nose/nose-scale-depth-incr':.25,
     'eyes/*-eye-bag-incr':.6,'eyes/*-eye-corner2-down':.35,'eyes/*-eye-height2-incr':.36,'eyes/*-eye-height1-incr':.10,'eyes/*-eye-height3-incr':.05,'eyes/*-eye-scale-incr':.15,'eyebrows/eyebrows-trans-forward':.35,
     'mouth/mouth-laugh-lines-in':.45,'mouth/mouth-scale-horiz-incr':.25,'mouth/mouth-upperlip-volume-decr':.35,'mouth/mouth-lowerlip-volume-decr':.15,'mouth/mouth-lowerlip-middle-up':.25,'mouth/mouth-upperlip-middle-down':.1,'mouth/mouth-angles-up':.32,
     'expression/units/asian/eyebrows-left-inner-up':.4,'expression/units/asian/eyebrows-right-inner-up':.4}
def facedelta(FACE=FACE):
    d=np.zeros_like(V)
    for n,w in FACE.items():
        for m in ([n.replace('*',s) for s in 'lr'] if '*' in n else [n]): d+=w*tg(m)
    return d
def uvs():
    T=[];U=[]
    for l in open(MH+'base.obj'):
        p=l.split()
        if p and p[0]=='vt': T.append([float(p[1]),float(p[2])])
        elif p and p[0]=='f': U.append([int(q.split('/')[1])-1 for q in p[1:]])
    return np.array(T),U

def hairline(x,y,az):
    """염기준의 머리선: 눈높이에서 얼마나 위인지. 앞은 각도로, 옆은 귀 자리(앞뒤 위치)로 정한다"""
    front=np.interp(az,[0,28,46,60,75],[.070,.070,.062,.053,.044])
    side=np.interp(y,[-.150,-.125,-.106,-.094,-.086,-.073,-.069,-.034,-.024,-.006,.02,.05],[.052,.046,.036,.018,-.010,-.014,.021,.023,.0,-.028,-.045,-.050])
    return np.where((np.abs(x)>.055)&(y>-.150)|(az>120),side,front)

# MakeHuman 기본 몸 → 도겸의 몸. 자료 단위는 dm. Blender는 Z 위, -Y 앞.
import sys, os, json, math
sys.path.insert(0,os.environ.get('BPY_DIR',''))
import bpy, bmesh, numpy as np
from mathutils import Vector, Matrix, Quaternion
MH=os.environ['MH_DIR']+'/'; WHO=os.environ.get('WHO','dg')
def load():
    V=[];F=[];G=[];g=None
    for l in open(MH+'base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v': V.append([float(x) for x in p[1:4]])
        elif p[0]=='g': g=p[1]
        elif p[0]=='f': F.append([int(q.split('/')[0])-1 for q in p[1:]]); G.append(g)
    V=np.array(V)
    for n,w in TARGETS:
        for l in open((MH if os.path.exists(MH+n+'.target') else os.environ['MH_TARGETS']+'/macrodetails/')+n+'.target'):
            if l[0]=='#': continue
            q=l.split()
            if len(q)==4: V[int(q[0])]+=w*np.array([float(x) for x in q[1:]])
    return V,F,G
# 서른 앞뒤의 회사원, 175cm쯤, 마른 편
TARGETS=[('asian-male-young',1.0),('universal-male-young-averagemuscle-averageweight',1.0),('universal-male-young-averagemuscle-minweight',0.25),('universal-male-young-minmuscle-averageweight',0.35)]
if WHO=='yg':   # 염기준: 마흔넷, 어깨와 몸통이 두툼하다 (나이 = 젊음 0.7 + 늙음 0.3)
    TARGETS=[]
    for age,a in (('young',.80),('old',.20)):
        TARGETS.append((f'asian-male-{age}',a))
        for m,mw in (('averagemuscle',.72),('maxmuscle',.28)):
            for w,ww in (('averageweight',.66),('maxweight',.34)): TARGETS.append((f'universal-male-{age}-{m}-{w}',a*mw*ww))
V,F,G=load()
sk=json.load(open(MH+'default.mhskel')); wt=json.load(open(MH+'default_weights.mhw'))['weights']
def conv(a): a=np.asarray(a); return np.stack([a[...,0],-a[...,2],a[...,1]],-1)*0.1
V=conv(V)
body=sorted({i for f,g in zip(F,G) if g=='body' for i in f}); V[:,2]-=V[body][:,2].min()
J={n:V[ix].mean(0) for n,ix in sk['joints'].items()}
if __name__=='__main__':
    print('키',V[body][:,2].max()); 
    for n in ('upperarm01.L','lowerarm01.L','wrist.L','upperleg01.L','lowerleg01.L','foot.L','head','neck01','spine03'): print(n,J[sk['bones'][n]['head']].round(3))

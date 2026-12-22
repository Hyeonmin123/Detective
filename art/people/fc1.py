import os
from fc_base import *
import dg_rig; from dg_rig import *
import fc_paint as fp, sys, time
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
S=1.075; O_=os.environ['OUT_DIR']+'/'
W=dg_rig.V+facedelta()*S
# 입 다물기: 아랫입술을 올려 틈을 없앤다
_u,_d=[np.linalg.norm(tg('mouth/mouth-%slip-volume-incr'%k),axis=1) for k in ('upper','lower')]; _u/=_u.max(); _d/=_d.max()
lipi=np.where((_u>.15)&(_d>.02)|(_d>.15)&(_u>.02)|(_u>.3)|(_d>.3))[0]; up_=lipi[(_u>_d)[lipi]]; dn_=lipi[(_d>=_u)[lipi]]
MZ=(W[up_][:,2].min()+W[dn_][:,2].max())/2; print('입',W[up_][:,2].min(),W[dn_][:,2].max())
_y=W[:,1]; _r=np.exp(-((W[:,2]-MZ)/.0075)**2)*(np.abs(W[:,0])<.034)*(_y<W[up_][:,1].max()+.006); W[:,2]+=np.where(W[:,2]<MZ,1,-1)*_r*np.minimum(.0014,np.abs(W[:,2]-MZ)+.0003)
ZTOP=max(W[i][2] for f,g in zip(F,G) if g=='body' for i in f)
def eye(g): p=np.array(sorted({i for f,q in zip(F,G) if q==g for i in f})); q=W[p]; c=(q.min(0)+q.max(0))/2; return c,(q.max(0)-q.min(0))[0]/2
HCY=float(np.mean([W[i][1] for f,g in zip(F,G) if g=='body' for i in f if W[i][2]>(1.665 if WHO=='dg' else ZTOP-0.105)]))
(EL,rl),(ER,rr)=eye('helper-l-eye'),eye('helper-r-eye'); print('눈',EL,rl,'키',ZTOP)
t=time.time(); ids,UVM=fp.paint(W,S,[EL,ER],rl,MZ,HCY,2048 if len(sys.argv)<2 or not sys.argv[1].isdigit() else int(sys.argv[1]),WHO+'_face.png'); fp.paint_eye(name=WHO+'_eye.png'); print('칠하기',time.time()-t)
def tex(name,path,rough,spec=.5,sss=0):
    m=mat(name,(1,1,1),rough,0,spec); t=m.node_tree.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(path); b=m.node_tree.nodes['Principled BSDF']; m.node_tree.links.new(t.outputs[0],b.inputs['Base Color']); 
    if sss: b.inputs['Subsurface Weight'].default_value=sss; b.inputs['Subsurface Radius'].default_value=(.01,.004,.002); b.inputs['Subsurface Scale'].default_value=.3
    return m
def headmesh(X,ids,m,name='얼굴'):
    ix=sorted({i for k in ids for i in F[k]}); mp={i:k for k,i in enumerate(ix)}
    o=mesh(name,X[ix],[[mp[i] for i in F[k]] for k in ids],m); u=o.data.uv_layers.new(name='UV'); n=0
    for k in ids:
        for q in UVM[k]: u.data[n].uv=q; n+=1
    return o
def eyeball(c,r,m,name):
    # 앞쪽 반구만: 고리마다 각도
    vs=[(0,-r,0)]; uv=[(.5,.5)]; fs=[]; K=14; M=24
    for i in range(1,K+1):
        t=math.radians(95)*i/K; bulge=1+.035*max(0,1-(math.degrees(t)/30)**2)
        for j in range(M):
            a=2*math.pi*j/M; vs.append((r*bulge*math.sin(t)*math.cos(a),-r*bulge*math.cos(t),r*bulge*math.sin(t)*math.sin(a))); q=math.degrees(t)/90/2*.99; uv.append((.5+q*math.cos(a),.5+q*math.sin(a)))
    vs[0]=(0,-r*1.035,0)
    fs=[(0,1+j,1+(j+1)%M) for j in range(M)]+[(1+i*M+j,1+(i+1)*M+j,1+(i+1)*M+(j+1)%M,1+i*M+(j+1)%M) for i in range(K-1) for j in range(M)]
    o=mesh(name,vs,fs,m); u=o.data.uv_layers.new(name='UV')
    for l in o.data.loops: u.data[l.index].uv=uv[l.vertex_index]
    o.location=c; return o
if __name__=='__main__':
    FM=tex('얼굴피부',O_+WHO+'_face.png',.5,.4,.15); EM=tex('눈알',O_+WHO+'_eye.png',.08,.6)
    h=headmesh(W,ids,FM); q=h.modifiers.new('s','SUBSURF'); q.levels=q.render_levels=2
    eyeball(Vector(EL),rl,EM,'눈L'); eyeball(Vector(ER),rl,EM,'눈R')
    light(); ez=EL[2]
    for w,a,d in (('a',0,1.6),('b',-38,1.6)): shoot(O_+f'fc2{w}.png',a,smp=10,dist=d,fov=12 ,res=(600,700),tgt=(0,-0.03,ez-0.01) if w!='c' else (0,-.1,ez-.02))

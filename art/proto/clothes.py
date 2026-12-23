# 옷장에 걸린 옷: 하나씩 따로 흔들 수 있게 나눠 만든다. BPY_DIR=bpy위치 python3 clothes.py 결과.glb
#   옷마다 원점은 옷걸이가 걸린 봉. 로컬 x = 어깨 쪽(옷장 깊이), y = 옷 두께(봉 방향), z = 위
import sys,os,math
sys.path.insert(0,os.environ['BPY_DIR'])
import bpy
import numpy as np
from mathutils import Vector
OUT=os.path.abspath(sys.argv[1]); TD=os.path.dirname(OUT); rng=np.random.default_rng(11)
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
from PIL import Image,ImageFilter
def tex(name,col,kind):
    N=256; y,x=np.mgrid[0:N,0:N]; n=rng.random((N,N)); im=np.asarray(Image.fromarray((n*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1)),np.float32)/255-.5; big=np.asarray(Image.fromarray((np.tile(rng.random((N//32,N//32)),(1,1))*255).astype(np.uint8)).resize((N,N),Image.BICUBIC),np.float32)/255-.5
    v=1+im*.7+big*.12
    if kind=='knit': v+=.16*np.sin(x*math.pi/4)*(.6+.4*np.sin(y*math.pi/3+np.floor(x/8)*math.pi))
    if kind=='wool': v+=.10*np.sign(np.sin((x+np.where((x//16)%2,y,-y))*math.pi/4))
    if kind=='rib': v+=.13*np.sin(x*math.pi/5)
    c=np.array(col)[None,None]*np.clip(v,.3,1.7)[...,None]
    if kind=='flower':
        for _ in range(46):
            cx,cy,r=rng.integers(0,N),rng.integers(0,N),rng.uniform(4,7); d=np.hypot((x-cx+N/2)%N-N/2,(y-cy+N/2)%N-N/2); a=np.arctan2((y-cy+N/2)%N-N/2,(x-cx+N/2)%N-N/2); m=np.clip(r*(.75+.25*np.cos(5*a))-d,0,1); c=c*(1-m[...,None])+np.array([.62,.50,.42])*m[...,None]
    if kind=='check': c*=(1-.35*((x//16)%4==0)-.35*((y//16)%4==0))[...,None]
    p=TD+'/cl_%s.png'%name; Image.fromarray((np.clip(c,0,1)*255).astype(np.uint8)).save(p); return p
def mat(name,col,kind='plain'):
    m=bpy.data.materials.new('CL_'+name); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; b.inputs['Roughness'].default_value=.95
    if kind=='flat': b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=.6
    else: t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(tex(name,col,kind)); nt.links.new(t.outputs[0],b.inputs['Base Color'])
    m.use_backface_culling=False; return m
wood=mat('WOOD',(.10,.055,.03),'flat'); steel=mat('STEEL',(.35,.35,.36),'flat')
def surf(V,F,UV,m,name):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in V],[],F); u=me.uv_layers.new(name='UVMap')
    for l in me.loops: u.data[l.index].uv=UV[l.vertex_index]
    me.materials.append(m)
    for p in me.polygons: p.use_smooth=True
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); return o
def grid(P,UV,closed=True):      # P[행][열]
    V=[];F=[];U=[]; R=len(P); C=len(P[0])
    for r in range(R):
        for c in range(C): V.append(P[r][c]); U.append(UV(r,c))
    for r in range(R-1):
        for c in range(C-1): a=r*C+c; F.append((a,a+1,a+C+1,a+C))
    return V,F,U
def garment(name,m,L,ws=.20,wh=.19,ds=.030,dh=.055,fold=.011,sleeve=.0,slen=.52,neck=.055,collar=False):
    parts=[]; C=57; R=26; ph=rng.uniform(0,6.28,6); k=[3,5,7,9,11,14]; am=rng.uniform(.5,1,6)
    z0=-.105; P=[]
    for r in range(R):
        t=r/(R-1); row=[]
        s=min(1,t/.10); sh=math.sin(s*math.pi/2)                 # 어깨까지
        z=z0-(.075*s**1.6 if t<=.10 else .075+(L-.075)*(t-.10)/.90); q=max(0,(t-.10)/.90)
        a=neck+(ws-neck)*sh if t<=.10 else ws+(wh-ws)*q; b=.020+(ds-.020)*sh if t<=.10 else ds+(dh-ds)*q**.8
        for c in range(C):
            th=2*math.pi*c/(C-1); x=a*math.copysign(abs(math.cos(th))**.8,math.cos(th)); y=b*math.copysign(abs(math.sin(th))**.75,math.sin(th))
            f=fold*q**.7*sum(am[i]*math.sin(k[i]*th+ph[i]+q*1.2*(i%3-1)) for i in range(6))/2.2; y+=f*(1.2+abs(math.sin(th))); x+=f*.5*math.cos(th)
            row.append((x,y+.006*math.sin(q*3+ph[0]),z-.012*q*math.sin(3*th+ph[1])*(t>.97)))
        P.append(row)
    parts.append(surf(*grid(P,lambda r,c:(c/(C-1)*3,r/(R-1)*L*3.2)),m,name+'_b'))
    if sleeve:
        for sx in (-1,1):
            P=[]; R2=16; C2=15; dy=rng.uniform(-.03,.03); fx=rng.uniform(.01,.035)
            for r in range(R2):
                t=r/(R2-1); cx=sx*(ws-.022+.020*math.sin(t*2.2)-(fx if sx>0 else fx*.4)*t); cz=z0-.030-slen*t; cy=dy*t+.004*math.sin(t*9+ph[2]); rr=sleeve*(1.10-.32*t)*min(1,.12+(t/.16)**.55); cx-=sx*.045*max(0,1-t/.14)**2; P.append([(cx+rr*.80*math.cos(6.2832*c/(C2-1))*(1+.10*math.sin(t*23+ph[3])),cy+rr*math.sin(6.2832*c/(C2-1))*(1+.08*math.sin(t*19+c)),cz) for c in range(C2)])
            parts.append(surf(*grid(P,lambda r,c:(c/(C2-1),r/(R2-1)*slen*3.2)),m,name+'_s'))
    if collar:
        P=[]
        for r in range(7):
            t=r/6; o=(0,.004,.007,.012,.022,.032,.040)[r]; zz=(-.030,-.010,.012,.016,.004,-.018,-.040)[r]; P.append([((neck+.004+o)*math.cos(6.2832*c/24),(.026+o*.9)*math.sin(6.2832*c/24),z0+zz-.012*abs(math.cos(6.2832*c/24))*t) for c in range(25)])
        parts.append(surf(*grid(P,lambda r,c:(c/8,r/12)),m,name+'_c'))
    # 옷걸이
    def tube(pts,r,mt):
        V=[];F=[];U=[]
        for i,p in enumerate(pts):
            p=Vector(p); d=(Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)])).normalized(); u=d.cross(Vector((0,1,0))).normalized(); v=d.cross(u)
            for j in range(6): a=6.2832*j/6; V.append(p+u*math.cos(a)*r+v*math.sin(a)*r); U.append((0,0))
        for i in range(len(pts)-1):
            for j in range(6): F.append((i*6+j,i*6+(j+1)%6,i*6+6+(j+1)%6,i*6+6+j))
        parts.append(surf(V,F,U,mt,name+'_h'))
    tube([(.016*math.cos(a)-.0,0,.0+.016*math.sin(a)) for a in np.linspace(-.5,3.6,9)]+[(-.004,0,-.045),(0,0,-.09)],.0024,steel); tube([(-ws*.93,0,-.165),(-.05,0,-.105),(0,0,-.092),(.05,0,-.105),(ws*.93,0,-.165)],.009,wood)
    bpy.ops.object.select_all(action='DESELECT')
    for p in parts: p.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]; bpy.ops.object.join(); o=parts[0]; o.name=name; return o
G=[garment('G0',mat('coat',(.085,.075,.072),'wool'),1.12,.215,.23,.045,.080,.012,.062,.60,collar=True),
   garment('G1',mat('shirt',(.60,.60,.62)),.72,.20,.205,.024,.034,.009,.042,.56,collar=True),
   garment('G2',mat('navy',(.075,.088,.135),'knit'),.62,.205,.20,.040,.052,.009,.052,.54),
   garment('G3',mat('dress',(.105,.085,.095),'flower'),1.16,.175,.27,.024,.075,.020),
   garment('G4',mat('trench',(.42,.335,.235)),1.08,.21,.235,.040,.070,.013,.058,.60,collar=True),
   garment('G5',mat('grey',(.27,.27,.285),'rib'),.66,.20,.20,.038,.050,.010,.050,.55),
   garment('G6',mat('blouse',(.52,.43,.42)),.68,.19,.20,.020,.034,.012,.044,.54),
   garment('G7',mat('checked',(.33,.16,.13),'check'),.74,.20,.21,.026,.038,.010,.046,.56,collar=True),
   garment('G8',mat('black',(.050,.050,.056)),1.02,.18,.24,.026,.060,.017),
   garment('G9',mat('cream',(.55,.51,.44),'knit'),.64,.205,.205,.044,.056,.009,.054,.54)]
for i,o in enumerate(G): o.location=(0,i*.2,0)
bpy.ops.object.select_all(action='SELECT'); bpy.ops.export_scene.gltf(filepath=OUT,export_format='GLB',export_yup=True,export_animations=False,export_image_format='AUTO')
print('옷',len(G),os.path.getsize(OUT))
if len(sys.argv)>2:
    w=bpy.data.worlds.new('v'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[1].default_value=.35
    l=bpy.data.lights.new('l','AREA'); l.energy=60; l.size=1; lo=bpy.data.objects.new('l',l); lo.location=(2.2,.2,.8); sc.collection.objects.link(lo); lo.rotation_euler=(Vector((0,.8,-.6))-lo.location).to_track_quat('-Z','Y').to_euler()
    for i,o in enumerate(G): o.location=(0,i*.17,0)
    c=bpy.data.cameras.new('c'); c.angle=.75; co=bpy.data.objects.new('c',c); sc.collection.objects.link(co); co.location=(2.6,-.1,-.2); co.rotation_euler=(Vector((0,.78,-.62))-co.location).to_track_quat('-Z','Y').to_euler(); sc.camera=co
    sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.use_denoising=True; sc.render.resolution_x,sc.render.resolution_y=900,680; sc.view_settings.view_transform='Standard'; sc.render.filepath=os.path.abspath(sys.argv[2]); bpy.ops.render.render(write_still=True)
for f in os.listdir(TD):
    if f.startswith('cl_') and f.endswith('.png'): os.remove(TD+'/'+f)

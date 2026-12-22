# 로켓박스(MIT) 머리 + 몸 → 문 앞의 사람. python3 rb_build.py dg|mj|yg
import sys,os,math
sys.path.insert(0,os.environ['BPY_DIR'])
import bpy,bmesh,numpy as np
from mathutils import Vector,Matrix,Quaternion,kdtree
W=sys.argv[1]; PRE=dict(dg='DG_',mj='MJ_',yg='YG_')[W]; OUT=os.path.abspath('out')+'/'
HB,BB=dict(dg=('m008','m008'),mj=('m024','m152'),yg=('m017','m101'))[W]
EYE_H=dict(dg=1.60,mj=1.70,yg=1.61)[W]      # 눈높이(m)
FACE=dict(dg={'AK_19_EyeSquintLeft':.15,'AK_20_EyeSquintRight':.15,'AK_36_MouthPressLeft':.25,'AK_37_MouthPressRight':.25},
          mj={'AK_03_BrowInnerUp':.55,'AK_30_MouthFrownLeft':.18,'AK_31_MouthFrownRight':.18,'AK_09_EyeBlinkLeft':.06,'AK_10_EyeBlinkRight':.06},
          yg={'AK_01_BrowDownLeft':.18,'AK_02_BrowDownRight':.18,'AK_36_MouthPressLeft':.3,'AK_37_MouthPressRight':.3,'AK_09_EyeBlinkLeft':.14,'AK_10_EyeBlinkRight':.14})[W]
BLINK={'AK_09_EyeBlinkLeft':1,'AK_10_EyeBlinkRight':1}
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene
def bring(tag):
    with bpy.data.libraries.load('src/%s.blend'%tag) as (a,b): b.objects=a.objects
    r={}
    for o in b.objects:
        if o: sc.collection.objects.link(o); r[o.type]=o
    bpy.context.view_layer.update()
    return r['MESH'],r['ARMATURE']
def matkey(m): n=m.name.lower(); return 'head' if 'head' in n else 'hair' if 'opac' in n else 'helmet' if 'helm' in n else 'body'
def uvc(me,p): u=me.uv_layers[0].data; return sum((Vector(u[l].uv) for l in p.loop_indices),Vector((0,0)))/p.loop_total
Hm,Ha=bring(HB)
if BB!=HB: Bm,Ba=bring(BB)
else: Bm,Ba=Hm,Ha
# 나이 든 얼굴의 생김새를 조금 섞는다 (무늬 자리가 같은 점끼리)
if W=='yg':
    a=np.load('src/m101.npz'); kd=kdtree.KDTree(len(a['uv']))
    for i,u in enumerate(a['uv']): kd.insert((u[0],u[1],0),i)
    kd.balance(); me=Hm.data; hi=[i for i,m in enumerate(me.materials) if matkey(m)=='head'][0]; uv={}
    for p in me.polygons:
        if p.material_index==hi:
            for l,v in zip(p.loop_indices,p.vertices): uv[v]=me.uv_layers[0].data[l].uv.copy()
    MI=Hm.matrix_world.inverted(); mv={}
    for v,u in uv.items():
        if u.y<.40: continue
        L=kd.find_n((u.x,u.y,0),4); ws=[1/(d+1e-4)**2 for _,_,d in L]
        if L[0][2]<.02:
            w0=Hm.matrix_world@me.vertices[v].co; q=sum((Vector(a['co'][i])*w for (_,i,_),w in zip(L,ws)),Vector())/sum(ws); f=max(0,min(1,(w0.z-1.60)/.03))*max(0,min(1,(1.745-w0.z)/.03))
            mv[v]=(q-w0)*.40*f
    nb={v:[] for v in mv}
    for e in me.edges:
        x,y_=e.vertices
        if x in mv and y_ in mv: nb[x].append(y_); nb[y_].append(x)
    for _ in range(6): mv={v:(d+sum((mv[n] for n in nb[v]),Vector()))/(1+len(nb[v])) for v,d in mv.items()}      # 울퉁불퉁하지 않게 고르게
    R3=MI.to_3x3(); mv={v:R3@d for v,d in mv.items()}
    print('섞은 점',len(mv),'/',len(uv)); 
    for k in me.shape_keys.key_blocks:
        for v,d in mv.items(): k.data[v].co+=d
# --- 자세
TW=[float(x) for x in os.environ.get('TW','-.7,-.75,.4,-.6,-.3,-.3').split(',')]
def aim(arm,name,child,d,twist=0):
    W_=arm.matrix_world; pb=arm.pose.bones['Bip01 '+name]; cb=arm.pose.bones['Bip01 '+child]; h=W_@pb.head; cur=(W_@cb.head-h).normalized(); d=Vector(d).normalized()
    R=Matrix.Rotation(twist,4,d)@cur.rotation_difference(d).to_matrix().to_4x4(); pb.matrix=W_.inverted()@Matrix.Translation(h)@R@Matrix.Translation(-h)@W_@pb.matrix; bpy.context.view_layer.update()
def turn(arm,name,axis,a):
    W_=arm.matrix_world; pb=arm.pose.bones['Bip01 '+name]; h=W_@pb.head; pb.matrix=W_.inverted()@Matrix.Translation(h)@Matrix.Rotation(a,4,Vector(axis))@Matrix.Translation(-h)@W_@pb.matrix; bpy.context.view_layer.update()
def curl(arm,s,k,th=.25):
    W_=arm.matrix_world; H=lambda n:W_@arm.pose.bones['Bip01 %s %s'%(s,n)].head
    kn=(H('Finger1')-H('Finger4')).normalized(); fd=(H('Finger2')-H('Hand')).normalized(); pal=fd.cross(kn)*(1 if s=='R' else -1)   # 손바닥 쪽
    for f in '1234':
        for j,m in (('',1.),('1',1.15),('2',.8)):
            n='%s Finger%s%s'%(s,f,j); W_=arm.matrix_world; pb=arm.pose.bones['Bip01 '+n]; dr=((W_@pb.tail)-(W_@pb.head)).normalized(); ax=fd.cross(pal).normalized(); turn(arm,n,ax,k*m*(1+.12*(int(f)-1)))
    turn(arm,s+' Finger0',fd,(-th if s=='L' else th))
def pose(arm,kind):
    for pb in arm.pose.bones: pb.matrix_basis=Matrix()
    bpy.context.view_layer.update()
    for s,sg in (('L',1),('R',-1)):
        raised=kind=='up' and s=='R'
        turn(arm,s+' Clavicle',(0,1,0),sg*.10)
        if not raised:
            aim(arm,s+' UpperArm',s+' Forearm',(sg*.17,.05,-1)); aim(arm,s+' Forearm',s+' Hand',(sg*.05,-.22,-1)); aim(arm,s+' Hand',s+' Finger2',(-sg*.02,-.16,-1)); curl(arm,s,.24)
        elif W=='yg':      # 신분증을 얼굴 옆에 들어 보인다
            aim(arm,'R UpperArm','R Forearm',(-.22,-.42,-1)); aim(arm,'R Forearm','R Hand',(.02,-.62,.95),TW[0]); aim(arm,'R Hand','R Finger2',(.05,-.10,1),TW[1]); curl(arm,s,.13,TW[2])
            for n,a in (('R Finger0',TW[3]),('R Finger01',TW[4]),('R Finger02',TW[5])): turn(arm,n,(0,0,1),a)
        else:              # 휴대폰을 가슴께에 든다
            aim(arm,'R UpperArm','R Forearm',(-.16,-.20,-1)); aim(arm,'R Forearm','R Hand',(.38,-1,.42)); aim(arm,'R Hand','R Finger2',(.45,-.9,.35)); curl(arm,s,.40,.4)
def bake(ob,keys):
    for k in ob.data.shape_keys.key_blocks: k.value=keys.get(k.name,0)
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get(); me=bpy.data.meshes.new_from_object(ob.evaluated_get(dg),preserve_all_data_layers=True,depsgraph=dg); me.transform(ob.matrix_world); return me
def sub(me,ob,keep,name):
    m=me.copy(); b=bmesh.new(); b.from_mesh(m); b.faces.ensure_lookup_table(); bmesh.ops.delete(b,geom=[f for f in b.faces if not keep[f.index]],context='FACES'); b.to_mesh(m); b.free(); o=bpy.data.objects.new(name,m); sc.collection.objects.link(o); return o
def mats(o,kind):
    m=bpy.data.materials.get(PRE+kind)
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index=0
def mk(kind,file,alpha=False,rough=.55):
    m=bpy.data.materials.new(PRE+kind); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(os.path.abspath('tex/'+file)); nt.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=0
    if alpha: nt.links.new(t.outputs[1],b.inputs['Alpha']); m.surface_render_method='BLENDED'
    m.use_backface_culling=False; return m
def flat(kind,col,rough=.5,al=1.):
    m=bpy.data.materials.new(PRE+kind); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough; b.inputs['Alpha'].default_value=al
    if al<1: m.surface_render_method='BLENDED'
    return m
mk('FACE',W+'_head.jpg',rough=.5); mk('EYEB',W+'_head.jpg',rough=.12); mk('HAIR',W+'_hair.png',True,.7); mk('CLOTH',W+'_body.jpg',rough=.85)
# 면 고르기
def islands(me):
    b=bmesh.new(); b.from_mesh(me); b.faces.ensure_lookup_table(); lab=[-1]*len(b.faces); n=0
    for f in b.faces:
        if lab[f.index]>=0: continue
        st=[f]; lab[f.index]=n
        while st:
            for e in st.pop().edges:
                for g in e.link_faces:
                    if lab[g.index]<0: lab[g.index]=n; st.append(g)
        n+=1
    b.free(); return lab,n
def faces(ob):
    me=ob.data; names=[matkey(m) for m in me.materials]; gi={g.index:g.name for g in ob.vertex_groups}; ev={}
    for v in me.vertices:
        for g in v.groups:
            if g.weight>.9 and gi[g.group] in('Bip01 LEye','Bip01 REye'): ev[v.index]=gi[g.group][6]
    lab,nl=islands(me); top=[-9]*nl; seen=set(); k=[]
    for p in me.polygons: top[lab[p.index]]=max(top[lab[p.index]],max((ob.matrix_world@me.vertices[v].co).z for v in p.vertices))
    out={}      # 겹친 머리카락 면 가운데 바깥을 보는 쪽
    for p in me.polygons:
        if names[p.material_index]=='hair':
            q=tuple(round(x,2) for x in p.center); d=((ob.matrix_world.to_3x3()@p.normal).normalized()).dot(ob.matrix_world@p.center-Vector((0,.0,1.68)))
            if q not in out or d>out[q][0]: out[q]=(d,p.index)
    for p in me.polygons:
        n=names[p.material_index]
        if n=='head' and all(v in ev for v in p.vertices): n='eye'+ev[p.vertices[0]]
        elif n=='head' and ob is Hm and W=='yg':
            u=uvc(me,p)
            if u.x>.5 and u.y<.42 and (ob.matrix_world@p.center).y>.06: n='tail'          # 묶은 머리
        elif n=='hair':
            q=tuple(round(x,2) for x in p.center)      # 앞뒤로 겹친 면은 하나만
            if out[q][1]!=p.index: n='dup'
            c=ob.matrix_world@p.center
            if W=='yg' and c.z<1.60 and c.y>.07: n='tail'
        elif n=='body' and W=='mj':
            u=uvc(me,p)
            if .42<u.x<.635 and .045<u.y<.125: n='badge'     # 병원 이름표와 볼펜
        k.append(n)
    return k
hf=faces(Hm); bf=faces(Bm) if Bm is not Hm else hf
from collections import Counter; print('면',Counter(hf),Counter(bf))
from mathutils.bvhtree import BVHTree
def torso(ob,arm):      # 팔을 뺀 몸통
    me=bake(ob,{}); gi={g.index:g.name for g in ob.vertex_groups}; bad=set()
    for v in ob.data.vertices:
        if v.groups:
            g=max(v.groups,key=lambda g:g.weight); n=gi[g.group]
            if any(t in n for t in ('UpperArm','Forearm','Hand','Finger')): bad.add(v.index)
    P=[p for p in me.polygons if bf[p.index]=='body' and not any(v in bad for v in p.vertices)]
    return BVHTree.FromPolygons([v.co for v in me.vertices],[tuple(p.vertices) for p in P])
pose(Ha,'down'); Ha_w=Ha.matrix_world
base=bake(Hm,FACE); bl=dict(FACE); bl.update(BLINK); shut=bake(Hm,bl)
E={s:Ha_w@Ha.pose.bones['Bip01 %sEye'%s].head for s in 'LR'}; NECK=Ha_w@Ha.pose.bones['Bip01 Neck'].head; print('눈',E,'목',NECK)
def pick(me,ks,want,name): return sub(me,None,[k in want for k in ks],name)
head=pick(base,hf,('head',),'h'); hs=pick(shut,hf,('head',),'hs'); assert len(head.data.vertices)==len(hs.data.vertices)
if W=='yg':      # 볼의 굴곡이 옆빛에 멍처럼 보여서 면 방향을 고르게 편다
    me=head.data; Nn=[Vector() for _ in me.vertices]
    for l,cn in zip(me.loops,me.corner_normals): Nn[l.vertex_index]+=cn.vector
    Nn=[n.normalized() if n.length else Vector((0,0,1)) for n in Nn]; nb=[[] for _ in me.vertices]
    for e in me.edges: x,y_=e.vertices; nb[x].append(y_); nb[y_].append(x)
    ss=lambda a,b,v:(lambda t:t*t*(3-2*t))(max(0,min(1,(v-a)/(b-a))))
    def wt(c): x=abs(c.x); return ss(.020,.032,x)*ss(1.575,1.60,c.z)*(1-ss(1.665,1.685,c.z))*(1-ss(-.075,-.055,c.y))
    ww=[wt(v.co) for v in me.vertices]; Q=list(Nn)
    for _ in range(9): Q=[(q+sum((Q[n] for n in nb[i]),Vector())).normalized() if ww[i]>0 else q for i,q in enumerate(Q)]
    me.normals_split_custom_set_from_vertices([n.lerp(q,w).normalized() for n,q,w in zip(Nn,Q,ww)])
hair=pick(base,hf,('hair',),'hair'); eyes={s:pick(base,hf,('eye'+s,),'e'+s) for s in 'LR'}
nko=pick(bake(Bm,{}) if Bm is not Hm else base,bf,('head',),'nk')
kinds=['down'] if W=='dg' else ['up','down']; bodies=[]; hand={}
for k in kinds:
    pose(Ba,k); me=bake(Bm,{}); o=pick(me,bf,('body',),'body_'+k); mats(o,'CLOTH'); bodies.append(o)
    B=lambda n:Ba.matrix_world@Ba.pose.bones['Bip01 R '+n].head
    hand[k]={n:B(n) for n in ('Hand','Finger0','Finger01','Finger02','Finger1','Finger11','Finger12','Finger2','Finger21','Finger22','Finger3','Finger4','Finger41')}
TORSO=torso(Bm,Ba)
for o in [Hm,Ha]+([Bm,Ba] if Bm is not Hm else []): bpy.data.objects.remove(o)
mats(head,'FACE'); mats(nko,'FACE'); mats(hair,'HAIR'); [mats(e,'EYEB') for e in eyes.values()]
# --- 물건
def box(name,mat,c,ax,ay,az,sz,bev=.0015):
    bm=bmesh.new(); bmesh.ops.create_cube(bm,size=1); M=Matrix([[*(a*s)] for a,s in zip((ax,ay,az),sz)]).transposed().to_4x4(); M.translation=c; bmesh.ops.transform(bm,matrix=M,verts=bm.verts); bmesh.ops.bevel(bm,geom=bm.edges[:],offset=bev,segments=2,affect='EDGES')
    m=bpy.data.meshes.new(name); bm.to_mesh(m); o=bpy.data.objects.new(name,m); sc.collection.objects.link(o); m.uv_layers.new(name='UVChannel_1'); m.materials.append(mat); return o
extra={k:[] for k in kinds}
def frame(k):      # 손에 쥔 물건의 자리: 손가락과 엄지 사이
    h=hand[k]; f=(h['Finger2']-h['Hand']).normalized(); a=(h['Finger1']-h['Finger4']).normalized(); n=f.cross(a).normalized(); a=n.cross(f).normalized(); return h,f,a,n
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'rb_props.py')).read())
# --- 크기, 붙이기
S=EYE_H/((E['L'].z+E['R'].z)/2); T=Matrix.Scale(S,4)
def join(L,name,piv):
    bpy.ops.object.select_all(action='DESELECT')
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active=L[0]
    if len(L)>1: bpy.ops.object.join()
    o=L[0]; o.name=name; o.data.transform(T); o.data.transform(Matrix.Translation(-piv*S)); o.location=piv*S
    for p in o.data.polygons: p.use_smooth=True
    return o
co=np.array([v.co for v in hs.data.vertices]); nh=len(co)
# 구석 그늘 (정점 색)
allo=[head,nko,hair,*eyes.values(),*bodies]+[x for L in extra.values() for x in L]+[g for g in globals().get('GLASS',[])]
sc.render.engine='CYCLES'; sc.cycles.samples=24; sc.cycles.device='CPU'; w=bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=.12
for o in allo:
    c=o.data.color_attributes.new('AO','BYTE_COLOR','POINT'); o.data.color_attributes.active_color=c; o.data.color_attributes.render_color_index=0
hs.hide_render=True      # 겹친 얼굴 복사본이 그늘을 만들지 않게
def ao(vis,L):
    for o in allo: o.hide_render=o not in vis
    for o in L:
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o; bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
        lo=.62 if o is head else .45
        for d in o.data.color_attributes['AO'].data: a=lo+(1-lo)*min(1,d.color[0]*1.15)**.8; d.color=(a,a,a,1)
G_=list(globals().get('GLASS',[])); ao([head,bodies[-1]]+G_,[head]); 
for k,b in zip(kinds,bodies): ao([head,b]+extra[k],[b]+extra[k])
ao([nko,bodies[-1]],[nko])
for o in allo: o.hide_render=False
for o in [hair,*eyes.values()]+G_:
    for d in o.data.color_attributes['AO'].data: d.color=(1,1,1,1)
# 목: 머리는 목 밑에서 돌고, 옷깃 속의 목은 몸에 남긴다
nk=nko
def cut(o,keep):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.delete(b,geom=[f for f in b.faces if not keep(f.calc_center_median())],context='FACES'); b.to_mesh(o.data); b.free()
cut(nk,lambda c:c.z<NECK.z+(.034 if W=='mj' else .012)+.5*(c.y-NECK.y))
LOWZ=min(v.co.z for v in head.data.vertices if abs(v.co.x)<.05 and v.co.y<.0); print('목 끝',LOWZ)
for v in nk.data.vertices: v.co-=v.normal*(.003+.011*max(0,min(1,(v.co.z-LOWZ+.004)/.02)))      # 머리의 목 속으로 숨긴다
head.shape_key_add(name='Basis'); sk=head.shape_key_add(name='blink'); sk.data.foreach_set('co',co.ravel()); sk.value=0
H=head; H.name=PRE+'HEAD'
bpy.ops.object.select_all(action='DESELECT')
for o in [head,hair]+G_: o.select_set(True)
bpy.context.view_layer.objects.active=head; bpy.ops.object.join()
for k in H.data.shape_keys.key_blocks:
    for v in k.data: v.co=(v.co-NECK)*S
for v,k in zip(H.data.vertices,H.data.shape_keys.key_blocks[0].data): v.co=k.co
H.location=NECK*S
for p in H.data.polygons: p.use_smooth=True
res=[H]
for i,(k,b) in enumerate(zip(kinds,bodies)):
    n=nk.copy(); n.data=nk.data.copy(); sc.collection.objects.link(n); res.append(join([b,n]+extra[k],PRE+'BODY'+('2' if i else ''),Vector((0,0,0))))
bpy.data.objects.remove(nk); bpy.data.objects.remove(hs)
for s,e in eyes.items(): res.append(join([e],PRE+'EYE_'+s,E[s]))
for o in res:
    while len(o.data.uv_layers)>1: o.data.uv_layers.remove(o.data.uv_layers[-1])
TAG=os.environ.get('TAG',''); bpy.ops.wm.save_as_mainfile(filepath=OUT+W+TAG+'.blend')
bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in res]
F=OUT+dict(dg='dogyeom',mj='juwon',yg='yeom')[W]+TAG+'.glb'
bpy.ops.export_scene.gltf(filepath=F,export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True,export_animations=False,use_selection=True,export_morph=True,export_morph_normal=False,export_image_format='AUTO')
print('완성',F,os.path.getsize(F),{o.name:len(o.data.polygons) for o in res},'배율',S)

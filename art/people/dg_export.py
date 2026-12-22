# dg_full.blend → 게임용 도겸 (머리와 몸 두 덩이, 약 2만 삼각형, 구석 그늘은 정점 색으로)
from dg_rig import *
import os
P=os.environ['OUT_DIR']+'/'
bpy.ops.wm.open_mainfile(filepath=P+'dg_full.blend'); sc=bpy.context.scene
B=json.load(open(P+'dg_bones.json')); NECK=Vector(B['neck02'][0])
for o in list(sc.objects):
    if o.type not in('MESH','CURVE'): bpy.data.objects.remove(o)
EC={n:sc.objects[n].location.copy() for n in ('눈L','눈R')}
GOAL={'재킷':5200,'바지':2600,'셔츠':700,'머리카락':15000,'머리밑':900,'몸':3600,'구두':700,'셔츠깃':4000,'윗깃':500,'라펠':700,'소매끝':500,'가방':700,'넥타이':300}
thin={'재킷','바지','셔츠'}      # 두께는 빼고 양면으로 그린다
dg=None; out=[]
for o in list(sc.objects):
    base=o.name.split('.')[0]
    if base in thin:
        for m in list(o.modifiers):
            if m.type=='SOLIDIFY': o.modifiers.remove(m)
    if o.type=='CURVE': o.data.bevel_resolution=0
    bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
    me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.transform(o.matrix_world)
    q=bpy.data.objects.new('_'+o.name,me); q['base']=base; out.append(q)
for o in list(sc.objects): bpy.data.objects.remove(o)
for q in out: sc.collection.objects.link(q)
def tris(o): return sum(len(p.vertices)-2 for p in o.data.polygons)
def act(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
for q in out:
    g=GOAL.get(q['base']); n=tris(q)
    if g and n>g: act(q); m=q.modifiers.new('줄임','DECIMATE'); m.ratio=g/n; bpy.ops.object.modifier_apply(modifier='줄임')
# 웃는 얼굴은 쓰지 않는다 (사용자: 웃으니까 더 별로)
fc=[q for q in out if q['base']=='얼굴'][0]; fs=[q for q in out if q['base']=='얼굴웃음'][0]; assert len(fc.data.vertices)==len(fs.data.vertices)
out.remove(fs); bpy.data.objects.remove(fs)
# 목: 머리와 함께 도는 위쪽과, 옷깃 속에 가만히 있는 아래쪽(조금 가늘게)이 겹친다
fc=[q for q in out if q['base']=='얼굴'][0]; nk=fc.copy(); nk.data=fc.data.copy(); nk['base']='목'; sc.collection.objects.link(nk); out.append(nk)
def cut(o,keep):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.delete(b,geom=[f for f in b.faces if not keep(f.calc_center_median())],context='FACES'); b.to_mesh(o.data); b.free()
NP=lambda c:NECK.z-0.044+0.35*(c.y-NECK.y)     # 턱 밑을 지나 뒤로 올라가는 면
cut(fc,lambda c:c.z>NP(c)); cut(nk,lambda c:NECK.z-0.11<c.z<NP(c)+0.022 and abs(c.x)<0.066 and c.y>-0.135)
for v in nk.data.vertices: v.co-=v.normal*0.0022
print('합계',sum(tris(q) for q in out)); 
for q in sorted(out,key=tris)[-14:]: print(q['base'],tris(q))
HEAD={'얼굴','머리밑','머리카락','눈썹','테','알','다리','코걸이'}
sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.cycles.device='CPU'
w=sc.world or bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=0.22
for q in out:
    c=q.data.color_attributes.new('AO','BYTE_COLOR','POINT'); q.data.color_attributes.active_color=c; q.data.color_attributes.render_color_index=0
bpy.ops.object.select_all(action='DESELECT')
for q in out:
    if q['base'] in('알','눈L','눈R'): continue
    act(q); bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
for q in out:
    lo={'알':1,'눈L':1,'눈R':1,'얼굴':.45,'셔츠':.6,'셔츠깃':.72,'깃대':.6}.get(q['base'],.30)      # 흰 옷의 가장자리에 검은 점이 생기지 않게
    for v,d in zip(q.data.vertices,q.data.color_attributes['AO'].data):
        a=lo+(1-lo)*d.color[0]**0.85
        if q['base']=='얼굴' and v.co.y<-0.17 and abs(v.co.x)<0.05 and abs(v.co.z-NECK.z)<0.03: a=max(a,0.85)   # 입꼬리
        d.color=(a,a,a,1)
LH=sorted([q for q in out if q['base'] in HEAD],key=lambda q:q['base']!='얼굴'); LE=[q for q in out if q['base'] in('눈L','눈R')]; LB=[q for q in out if q['base'] not in HEAD and q not in LE]
def join(names,name,piv):
    L=LH if names else LB; bpy.ops.object.select_all(action='DESELECT')
    for q in L: q.select_set(True)
    bpy.context.view_layer.objects.active=L[0]; bpy.ops.object.join(); o=L[0]; o.name=name; o.data.transform(Matrix.Translation(-piv)); o.location=piv
    for p in o.data.polygons: p.use_smooth=True
    return o
H=join(True,'DG_HEAD',NECK); D=join(False,'DG_BODY',Vector((0,0,0)))
for e in LE:   # 눈알: 제 가운데를 축으로 돈다
    c=EC[e['base']]; e.data.transform(Matrix.Translation(-c)); e.location=c; e.name='DG_EYE_'+e['base'][-1]
    for p in e.data.polygons: p.use_smooth=True
for m in {s.material for o in [H,D]+LE for s in o.material_slots}:
    m.use_backface_culling=False
    if m.name.startswith('안경알'): m.surface_render_method='BLENDED'
    m.name='DG_'+{'피부':'SKIN','얼굴피부':'FACE','눈알':'EYEB','정장':'SUIT','바지':'PANT','셔츠':'SHIRT','넥타이':'TIE','구두':'SHOE','밑창':'SOLE','가방':'BAG','끈':'STRAP','머리':'HAIR','쇠':'METAL','안경테':'FRAME','안경알':'LENS','단추':'BUTTON','눈':'EYE'}.get(m.name.split('.')[0],'X')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=P+'dogyeom.glb',export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True,export_animations=False,use_selection=True)
print('크기',os.path.getsize(P+'dogyeom.glb'),'머리',tris(H),'몸',tris(D),'목',NECK)

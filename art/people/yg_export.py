# yg_full.blend → 게임용 염기준 (머리와 몸, 구석 그늘은 정점 색으로). POSE=down은 손 내린 몸만 만들고, OUT2를 주면 그것을 함께 담는다
from dg_rig import *
import os
P=os.environ['OUT_DIR']+'/'
bpy.ops.wm.open_mainfile(filepath=P+'yg_full.blend'); sc=bpy.context.scene
B=json.load(open(P+'yg_bones.json')); NECK=Vector(B['neck02'][0])
for o in list(sc.objects):
    if o.type not in('MESH','CURVE'): bpy.data.objects.remove(o)
EC={n:sc.objects[n].location.copy() for n in ('눈L','눈R')}
GOAL={'재킷':9000,'바지':2800,'셔츠':500,'머리카락':17000,'센머리카락':2600,'머리밑':900,'몸':4600,'구두':900,'밑단고무':1300,'소매고무':700,'니트목':1000,'윗깃':900,'지퍼단':500,'지퍼덮개':400,'지퍼이빨':300,'구두끈':200}
PRE=os.environ.get('PRE','YG_')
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
# 목: 머리와 함께 도는 위쪽과, 옷깃 속에 가만히 있는 아래쪽(조금 가늘게)이 겹친다
fc=[q for q in out if q['base']=='얼굴'][0]; nk=fc.copy(); nk.data=fc.data.copy(); nk['base']='목'; sc.collection.objects.link(nk); out.append(nk)
def cut(o,keep):
    b=bmesh.new(); b.from_mesh(o.data); bmesh.ops.delete(b,geom=[f for f in b.faces if not keep(f.calc_center_median())],context='FACES'); b.to_mesh(o.data); b.free()
NP=lambda c:NECK.z-0.044+0.35*(c.y-NECK.y)     # 턱 밑을 지나 뒤로 올라가는 면
cut(fc,lambda c:c.z>NP(c)); cut(nk,lambda c:NECK.z-0.11<c.z<NP(c)+0.022 and abs(c.x)<0.080 and c.y>-0.15)
for v in nk.data.vertices: v.co-=v.normal*0.0022
print('합계',sum(tris(q) for q in out)); 
for q in sorted(out,key=tris)[-14:]: print(q['base'],tris(q))
HEAD={'얼굴','머리밑','머리카락','센머리카락','눈썹','테','알','다리','코걸이'}
sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.cycles.device='CPU'
w=sc.world or bpy.data.worlds.new('w'); sc.world=w; w.light_settings.distance=0.22
for q in out:
    c=q.data.color_attributes.new('AO','BYTE_COLOR','POINT'); q.data.color_attributes.active_color=c; q.data.color_attributes.render_color_index=0
bpy.ops.object.select_all(action='DESELECT')
for q in out:
    if q['base'] in('알','눈L','눈R'): continue
    act(q); bpy.ops.object.bake(type='AO',target='VERTEX_COLORS')
for q in out:
    lo={'알':1,'눈L':1,'눈R':1,'얼굴':.45,'셔츠':.55,'니트목':.55,'신분증':1,'지갑':.7,'지퍼단':.65,'지퍼이빨':.65,'윗깃':.5,'지퍼덮개':.55}.get(q['base'],.30)      # 흰 옷의 가장자리에 검은 점이 생기지 않게
    for v,d in zip(q.data.vertices,q.data.color_attributes['AO'].data):
        a=lo+(1-lo)*d.color[0]**0.85
        if q['base']=='얼굴' and v.co.y<-0.17 and abs(v.co.x)<0.05 and abs(v.co.z-NECK.z)<0.03: a=max(a,0.85)   # 입꼬리
        d.color=(a,a,a,1)
LH=sorted([q for q in out if q['base'] in HEAD],key=lambda q:q['base']!='얼굴'); LE=[q for q in out if q['base'] in('눈L','눈R')]; LB=[q for q in out if q['base'] not in HEAD and q not in LE]
for q in out:   # 그림 좌표는 'UV' 한 벌만 (다른 이름이 섞이면 합칠 때 두 벌이 된다)
    for l in [l for l in q.data.uv_layers if l.name!='UV']: q.data.uv_layers.remove(l)
    if not q.data.uv_layers: q.data.uv_layers.new(name='UV')
def join(names,name,piv):
    L=LH if names else LB; bpy.ops.object.select_all(action='DESELECT')
    for q in L: q.select_set(True)
    bpy.context.view_layer.objects.active=L[0]; bpy.ops.object.join(); o=L[0]; o.name=name; o.data.transform(Matrix.Translation(-piv)); o.location=piv
    for p in o.data.polygons: p.use_smooth=True
    return o
H=join(True,PRE+'HEAD',NECK); D=join(False,PRE+'BODY',Vector((0,0,0)))
for e in LE:   # 눈알: 제 가운데를 축으로 돈다
    c=EC[e['base']]; e.data.transform(Matrix.Translation(-c)); e.location=c; e.name=PRE+'EYE_'+e['base'][-1]
    for p in e.data.polygons: p.use_smooth=True
for m in {s.material for o in [H,D]+LE for s in o.material_slots}:
    m.use_backface_culling=False
    if m.name.startswith('안경알'): m.surface_render_method='BLENDED'
    m.name=PRE+{'점퍼':'JUMPER','니트':'KNIT','운동화':'SHOE','운동화끈':'LACE','센머리':'GREY','고무단':'RIB','지갑':'WALLET','신분증':'CARD','피부':'SKIN','얼굴피부':'FACE','눈알':'EYEB','정장':'SUIT','바지':'PANT','셔츠':'SHIRT','넥타이':'TIE','구두':'SHOE','밑창':'SOLE','가방':'BAG','끈':'STRAP','머리':'HAIR','쇠':'METAL','안경테':'FRAME','안경알':'LENS','단추':'BUTTON','눈':'EYE'}.get(m.name.split('.')[0],'X')
T_=os.environ.get('OUT2')
if os.environ.get('POSE')=='down':   # 손 내린 몸만 남겨 두고 끝낸다
    D.name=D.data.name=PRE+'BODY2'
    for o in list(sc.objects):
        if o is not D: bpy.data.objects.remove(o)
    bpy.ops.wm.save_as_mainfile(filepath=P+'body2.blend'); print('크기 몸2',tris(D)); sys.exit()
if T_:      # 손 내린 몸을 같은 파일에 넣는다
    with bpy.data.libraries.load(T_+'/body2.blend') as (a_,b_): b_.objects=[PRE+'BODY2']
    d2=b_.objects[0]; sc.collection.objects.link(d2)
    for sl in d2.material_slots:
        n_=sl.material.name.split('.')[0]; sl.material=bpy.data.materials.get(n_) or sl.material
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=P+'yeom.glb',export_format='GLB',export_yup=True,export_vertex_color='ACTIVE',export_all_vertex_colors=False,export_active_vertex_color_when_no_material=True,export_animations=False,use_selection=True)
print('크기',os.path.getsize(P+'yeom.glb'),'머리',tris(H),'몸',tris(D),'목',NECK)

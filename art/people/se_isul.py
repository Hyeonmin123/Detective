# 이설: 초아 모델(godot/proto/choa.glb)에 슬리퍼를 신기고 앉는 동작을 더한다
# 쓰는 법: BPY_DIR=.. RB_DIR=.. python3 se_isul.py <저장소> <작업 폴더> isul
from se_lib import *
bpy.ops.import_scene.gltf(filepath=SRC+'/godot/proto/choa.glb'); O=bpy.data.objects
for o in [o for o in O if o.name.startswith('Icosphere')]: O.remove(o)
arm,body,face,hair=[O['CH_'+n] for n in ('ARM','BODY','FACE','HAIR')]; b0={b.name:b.head_local.copy() for b in arm.data.bones}
Q=[v.co for v in body.data.vertices if abs(v.co.x)<.09 and v.co.z<.03]; print('발바닥',min(p.z for p in Q))
S=slippers(c['slipper'],body,b0); lift=.020-min(p.z for p in Q)
for o in S: o.parent=arm
body=join([body]+S,'CH_BODY'); obs=[body,face,hair]
arm.animation_data.action=None
bpy.ops.object.select_all(action='DESELECT')
for o in [arm]+obs:
    o.location.z+=lift if o.parent is None else 0; o.select_set(True)
bpy.context.view_layer.update()
for o in obs:
    mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw
bpy.context.view_layer.objects.active=arm; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
for o in obs:
    for m in list(o.modifiers): o.modifiers.remove(m)
    o.modifiers.new('a','ARMATURE').object=arm; o.parent=arm
bpy.context.view_layer.update(); mover(arm)('static/'+c['anim'][2],'sit',False,2,(1,121))
for pb in arm.pose.bones: pb.matrix_basis=Matrix()
sc.frame_set(0); bpy.ops.object.select_all(action='DESELECT')
for o in [arm]+obs: o.select_set(True)
bpy.context.view_layer.objects.active=arm; D_=W+'/%s/'%NAME; os.makedirs(D_,exist_ok=True)
bpy.ops.export_scene.gltf(filepath=D_+NAME+'.glb',export_format='GLB',export_yup=True,use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_morph=True,export_morph_normal=False,export_image_format='AUTO',export_optimize_animation_size=True,export_materials='EXPORT',export_vertex_color='NONE'); print('완성',os.path.getsize(D_+NAME+'.glb'),{o.name:len(o.data.polygons) for o in obs},'동작',[t.name for t in arm.animation_data.nla_tracks])

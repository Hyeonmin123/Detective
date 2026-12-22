# 로켓박스 fbx → src/에 작업용 blend, npz, 무늬 png.  python3 rb_prep.py Business_Male_02 Professions m008
#   RB_DIR=받은 로켓박스 폴더  BPY_DIR=bpy 위치
import sys,os
sys.path.insert(0,os.environ['BPY_DIR'])
import bpy,numpy as np
n,cat,tag=sys.argv[1:4]; R=os.environ['RB_DIR']+'/Assets/Avatars/%s/%s/'%(cat,n); os.makedirs('src',exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=R+'Export/%s_facial.fbx'%n)
ob=[o for o in bpy.context.scene.objects if o.type=='MESH'][0]; arm=[o for o in bpy.context.scene.objects if o.type=='ARMATURE'][0]
me=ob.data; hi=[i for i,m in enumerate(me.materials) if 'head' in m.name.lower()][0]
vs=sorted({v for p in me.polygons if p.material_index==hi for v in p.vertices})
co=np.array([ob.matrix_world@me.vertices[v].co for v in vs])
uv=np.zeros((len(me.vertices),2))
for p in me.polygons:
    if p.material_index==hi:
        for l,v in zip(p.loop_indices,p.vertices): uv[v]=me.uv_layers[0].data[l].uv
np.savez('src/%s.npz'%tag,co=co,uv=uv[vs])
W=arm.matrix_world
print('결과',tag,'머리꼭짓점',len(vs),[ (m.name,sum(p.material_index==i for p in me.polygons)) for i,m in enumerate(me.materials)])
for b in ('Neck','Head','REye','LEye','L UpperArm','L Forearm','L Hand','R Hand'): print('  ',b,[round(x,3) for x in W@arm.data.bones['Bip01 '+b].head_local])
print('  눈 무게',sum(1 for v in me.vertices for g in v.groups if ob.vertex_groups[g.group].name=='Bip01 LEye' and g.weight>.9))
bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath('src/%s.blend'%tag))
# 무늬 tga → png
from PIL import Image
import glob
for t in glob.glob(R+'Textures/*_color.tga'): Image.open(t).save('src/'+os.path.basename(t).replace('_color.tga','.png'))

# 내 손: 1인칭으로 볼 때 보이는 두 팔.  python3 se_hand.py 견본폴더 작업폴더 me   (먼저 se_paint.py)
#   팔꿈치 위까지의 소매와 손만 남긴다. 자세는 게임(game/hands.gd)이 만든다. 결과: 작업폴더/me/me.glb
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from se_lib import *
M=load(c['body']); arm,b0,body=M['arm'],M['b'],M['body']; [bpy.data.objects.remove(M[k]) for k in ('hair','face')]
setmats(body,[('Body_00_SKIN',('body',0,.7)),('Tops_01',('top',0,.9))])
sh=b0[B+'L_UpperArm']; el=b0[B+'L_LowerArm']; wr=b0[B+'L_Hand']; x0=sh.x+(el.x-sh.x)*.25
is_=lambda f,k: k in body.data.materials[f.material_index].name
cut(body,lambda f,b: min(abs(v.co.x) for v in f.verts)<x0)
cut(body,lambda f,b: is_(f,'BODY') and max(abs(v.co.x) for v in f.verts)<wr.x-.045)
# 손: 손등과 손가락을 조금 갸름하게. 소매는 팔뚝에 맞게 조이고 소맷부리에 두께를 준다
top=[i for i,m in enumerate(body.data.materials) if 'TOP' in m.name]; tv={v for p in body.data.polygons if p.material_index in top for v in p.vertices}; xe=max(abs(body.data.vertices[i].co.x) for i in tv)
print('소매 끝',round(xe,3),'손목',round(wr.x,3),'팔꿈치',round(el.x,3))
for v in body.data.vertices:
    p=v.co; ax=abs(p.x); cy,cz=(el.y+(wr.y-el.y)*(ax-el.x)/(wr.x-el.x),el.z+(wr.z-el.z)*(ax-el.x)/(wr.x-el.x))
    if v.index in tv:
        t=smooth(el.x,xe-.02,ax); k=.90-.10*t; p.y=cy+(p.y-cy)*k; p.z=cz+(p.z-cz)*k
bm=bmesh.new(); bm.from_mesh(body.data); bmesh.ops.remove_doubles(bm,verts=[v for v in bm.verts],dist=1e-6)
ed=[e for e in bm.edges if e.is_boundary and all(abs(v.co.x)>xe-.03 for v in e.verts) and e.link_faces[0].material_index in top]
g=bmesh.ops.extrude_edge_only(bm,edges=ed)['geom']; nv=[v for v in g if isinstance(v,bmesh.types.BMVert)]; ul=bm.loops.layers.uv.active
for v in nv:
    p=v.co; ax=abs(p.x); cy,cz=(el.y+(wr.y-el.y)*(ax-el.x)/(wr.x-el.x),el.z+(wr.z-el.z)*(ax-el.x)/(wr.x-el.x)); p.y=cy+(p.y-cy)*.86; p.z=cz+(p.z-cz)*.86; p.x-=math.copysign(.022,p.x)
bm.normal_update(); bm.to_mesh(body.data); bm.free()
for p in body.data.polygons: p.use_smooth=True
body.name=UP+'BODY'; body.data.name=UP+'BODY'
# 쓰지 않는 뼈를 지운다
bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=arm; arm.select_set(True); bpy.ops.object.mode_set(mode='EDIT')
KEEP=('_Shoulder','_UpperArm','_LowerArm','_Hand','_Thumb','_Index','_Middle','_Ring','_Little'); eb=arm.data.edit_bones
for e in list(eb):
    if not (e.name.startswith(B) and any(k in e.name for k in KEEP)): eb.remove(e)
bpy.ops.object.mode_set(mode='OBJECT')
have={b.name for b in arm.data.bones}
for g in list(body.vertex_groups):
    if g.name not in have:
        s_='L' if '_L_' in g.name else 'R'; to=B+s_+('_LowerArm' if 'Sleeve' in g.name or 'Lower' in g.name else '_UpperArm'); t=body.vertex_groups.get(to); gi=g.index
        for v in body.data.vertices:
            for e in v.groups:
                if e.group==gi and e.weight>0: t.add([v.index],e.weight,'ADD')
        body.vertex_groups.remove(g)
for m in list(body.modifiers): body.modifiers.remove(m)
body.modifiers.new('a','ARMATURE').object=arm; body.parent=arm; arm.name=UP+'ARM'
D_=W+'/%s/'%NAME; bpy.ops.wm.save_as_mainfile(filepath=D_+NAME+'.blend'); bpy.ops.object.select_all(action='DESELECT')
for o in (arm,body): o.select_set(True)
bpy.ops.export_scene.gltf(filepath=D_+NAME+'.glb',export_format='GLB',export_yup=True,use_selection=True,export_animations=False,export_image_format='AUTO')
print(len(body.data.polygons),sorted(have))

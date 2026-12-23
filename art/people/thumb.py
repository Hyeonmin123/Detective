# 6장 끝, 언니 폰 위에서 글자를 치는 왼손 엄지. 초아 모델(godot/proto/choa.glb)의 손을 손톱 쪽에서 찍는다.
#   BPY_DIR=<bpy가 든 폴더> python3 art/people/thumb.py godot/assets/ui/thumb.png
# 그림에서 엄지 뿌리는 (20,84), 끝은 (66,22) (96칸 기준, godot/scripts/phone_ui.gd의 THUMB_ROOT, THUMB_TIP)
import math
import os
import sys
sys.path.insert(0, os.environ['BPY_DIR'])
import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.abspath(sys.argv[1])
TURN = float(os.environ.get('TURN', 2.0))          # 엄지를 축으로 도는 각도 (π/4의 배수)
PX = 768
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=os.path.join(HERE, '../../godot/proto/choa.glb'))
sc = bpy.context.scene
for o in list(bpy.data.objects):
    if o.name not in ('CH_ARM', 'CH_BODY'):
        bpy.data.objects.remove(o)
arm = bpy.data.objects['CH_ARM']
arm.data.pose_position = 'REST'
ob = bpy.data.objects['CH_BODY']
bpy.context.view_layer.update()
me = ob.data
g = {n: ob.vertex_groups['J_Bip_L_' + n].index for n in ('Thumb1', 'Thumb2', 'Thumb3', 'Hand')}
w = np.zeros((len(me.vertices), 4))
for v in me.vertices:
    for k in v.groups:
        for i, n in enumerate(g):
            if k.group == g[n]:
                w[v.index, i] = k.weight

# 손톱: 살보다 짙은 무늬가 그려진 면. 가까이에서는 무늬가 뭉개지니 민 손톱으로 바꾼다
skin = me.materials.find('CH_SKIN')
img = [n.image for n in me.materials[skin].node_tree.nodes if n.type == 'TEX_IMAGE'][0]
px = np.array(img.pixels[:]).reshape(img.size[1], img.size[0], 4)
uv = me.uv_layers.active.data
nail = bpy.data.materials.new('nail')
nail.use_nodes = True
b = nail.node_tree.nodes['Principled BSDF']
b.inputs['Base Color'].default_value = (0.80, 0.50, 0.46, 1)
b.inputs['Roughness'].default_value = 0.28
me.materials.append(nail)
cen = {}
for p in me.polygons:
    if all(w[i, 2] > 0.5 for i in p.vertices):
        c = np.mean([uv[l].uv for l in p.loop_indices], axis=0)
        cen[p.index] = (c, px[int(c[1] % 1 * img.size[1]), int(c[0] % 1 * img.size[0])][1] < 0.70)
q = np.array([c for c, dark in cen.values() if dark])
lo, hi = q.min(0), q.max(0)
for i, (c, dark) in cen.items():
    if dark or ((c >= lo).all() and (c <= hi).all()):
        me.polygons[i].material_index = len(me.materials) - 1
import bmesh
bm = bmesh.new()
bm.from_mesh(me)
bm.verts.ensure_lookup_table()
keep = {i for i in range(len(w)) if w[i, :3].sum() > 0.02 or w[i, 3] > 0.5}
bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.index not in keep], context='VERTS')
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00005)
bm.to_mesh(me)
bm.free()
for p in me.polygons:
    p.use_smooth = True
s = ob.modifiers.new('s', 'SUBSURF')
s.levels = s.render_levels = 2

tip = arm.matrix_world @ arm.data.bones['J_Bip_L_Thumb3_end'].head_local
base = arm.matrix_world @ arm.data.bones['J_Bip_L_Thumb1'].head_local
ax = (tip - arm.matrix_world @ arm.data.bones['J_Bip_L_Thumb2'].head_local).normalized()
d = Quaternion(ax, TURN * math.pi / 4) @ Vector((0, 0, 1))
# 그림에서 뿌리→끝의 방향은 (46, 62): 위를 그만큼 돌린다
K = 0.050 / 77.2                                    # 한 칸의 길이 (m)
rot = math.atan2(46, 62)
z = d.normalized()
y = (Quaternion(z, rot) @ ax).normalized()
x = y.cross(z).normalized()
size = 96 * K
# 끝이 (66, 22)에 오게
mid = tip + ax * 0.001 - x * ((66 - 48) * K) - y * ((48 - 22) * K) + z * 0.3
cam = bpy.data.cameras.new('c')
cam.type = 'ORTHO'
cam.ortho_scale = size
co = bpy.data.objects.new('c', cam)
sc.collection.objects.link(co)
sc.camera = co
co.matrix_world = Matrix(((x.x, y.x, z.x, mid.x), (x.y, y.y, z.y, mid.y), (x.z, y.z, z.z, mid.z), (0, 0, 0, 1)))

def sun(vec, e, col, ang=0.5):
    l = bpy.data.lights.new('l', 'SUN')
    l.energy = e
    l.color = col
    l.angle = ang
    o = bpy.data.objects.new('l', l)
    sc.collection.objects.link(o)
    o.rotation_mode = 'QUATERNION'
    o.rotation_quaternion = (x * vec[0] + y * vec[1] + z * vec[2]).to_track_quat('Z', 'Y')

# 오른쪽 뒤의 스탠드, 아래에서 비치는 화면의 푸른빛
sun((0.75, 0.55, 0.55), 1.5, (1.0, 0.80, 0.56))
sun((0.5, -0.2, -0.85), 0.9, (0.55, 0.78, 0.85), 1.2)
wd = bpy.data.worlds.new('w')
sc.world = wd
wd.use_nodes = True
wd.node_tree.nodes['Background'].inputs[0].default_value = (0.10, 0.10, 0.13, 1)
sc.render.engine = 'CYCLES'
sc.cycles.samples = 64
sc.cycles.device = 'CPU'
sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = PX
sc.view_settings.view_transform = 'Standard'
sc.render.image_settings.color_mode = 'RGBA'
sc.render.filepath = OUT
bpy.ops.render.render(write_still=True)
# 손목 쪽은 어둠에 묻고, 떼어 낸 집게손가락 자리는 지운다
im = bpy.data.images.load(OUT)
a = np.array(im.pixels[:]).reshape(PX, PX, 4)
yy, xx = np.mgrid[0:PX, 0:PX] * 96.0 / PX
yy = 96.0 - yy
ss = lambda e0, e1, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - e0) / (e1 - e0), 0, 1))
a[..., 3] *= ss(12, 30, xx + np.maximum(0, yy - 58) * 0.8)
u = ((66 - xx) * 46 + (yy - 22) * 62) / 77.2        # 끝에서 뿌리 쪽으로 잰 거리
a[..., :3] *= (1.0 - 0.72 * ss(34, 88, u))[..., None]
im.pixels = a.ravel().tolist()
im.filepath_raw = OUT
im.file_format = 'PNG'
im.save()
print('OK', OUT)

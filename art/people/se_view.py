# 만든 사람을 그려 본다: python3 se_view.py 작업폴더 이름 [표정=값 ...]
import sys,os,math
sys.path.insert(0,os.environ['BPY_DIR'])
import bpy
from mathutils import Vector
W,N=os.path.abspath(sys.argv[1]),sys.argv[2]; U=N.upper()+'_'; bpy.ops.wm.open_mainfile(filepath=W+'/%s/%s.blend'%(N,N)); sc=bpy.context.scene; arm=bpy.data.objects[U+'ARM']
def act(a):
    for t in arm.animation_data.nla_tracks: t.mute=t.name!=a
    sc.frame_set(1); bpy.context.view_layer.update()
act('idle')
for k,v in [x.split('=') for x in sys.argv[3:] if '=' in x and x[0]!='-']: bpy.data.objects[U+'FACE'].data.shape_keys.key_blocks[k].value=float(v)
w=bpy.data.worlds.new('v'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.4,.5,1); w.node_tree.nodes['Background'].inputs[1].default_value=.7
for loc,e,sz in (((-1.4,-2.4,2.6),75,.9),((2.2,-1.2,1.8),24,1.5),((.8,2.4,2.6),40,1.5)):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=sz; o=bpy.data.objects.new('l',l); o.location=loc; sc.collection.objects.link(o); o.rotation_euler=(Vector((0,0,1.1))-o.location).to_track_quat('-Z','Y').to_euler()
sc.render.engine='CYCLES'; sc.cycles.samples=8; sc.cycles.use_denoising=True; sc.cycles.transparent_max_bounces=32; sc.view_settings.view_transform='Standard'
def shoot(n,az,t,dist,fov,res):
    c=bpy.data.cameras.new('c'); c.angle=math.radians(fov); o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); a=math.radians(az); t=Vector(t); o.location=t+Vector((math.sin(a)*dist,-math.cos(a)*dist,0)); o.rotation_euler=(t-o.location).to_track_quat('-Z','Y').to_euler(); sc.camera=o; sc.render.resolution_x,sc.render.resolution_y=res; sc.render.filepath=W+'/%s/v_%s.png'%(N,n); bpy.ops.render.render(write_still=True)
big=[a for a in sys.argv if a.startswith('--big')]
h=(arm.matrix_world@arm.pose.bones['J_Bip_C_Head'].head); R=(400,480)
if big:               # 크게: 앞, 옆, 뒤 온몸
 for n,a in (('b0',-12),('b1',-80),('b2',170)): shoot(n,a,(0,0,.88),5.2,22,(560,1000))
else:
 shoot('0',0,(h.x,h.y,h.z+.05),1.8,14,R); shoot('1',-40,(h.x,h.y,h.z+.05),1.8,14,R); shoot('2',-25,(0,0,.9),5.4,21,R); shoot('3',155,(0,0,.9),5.4,21,R)

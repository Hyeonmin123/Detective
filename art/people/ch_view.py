# choa.blend을 그려 본다: python3 ch_view.py 작업폴더 이름 [동작 프레임]
import sys,os,math
sys.path.insert(0,os.environ['BPY_DIR'])
import bpy
from mathutils import Vector
W=os.path.abspath(sys.argv[1]); bpy.ops.wm.open_mainfile(filepath=W+'/choa.blend'); sc=bpy.context.scene; arm=bpy.data.objects['CH_ARM']
ac,fr=(sys.argv[3],int(sys.argv[4])) if len(sys.argv)>4 else (None,0)
for t in arm.animation_data.nla_tracks: t.mute=t.name!=ac
sc.frame_set(fr); bpy.context.view_layer.update()
for k,v in [x.split('=') for x in sys.argv[5:]]: bpy.data.objects['CH_FACE'].data.shape_keys.key_blocks[k].value=float(v)
w=bpy.data.worlds.new('v'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.4,.5,1); w.node_tree.nodes['Background'].inputs[1].default_value=.6
for loc,e,sz in (((-1.4,-2.4,2.6),70,.9),((2.2,-1.2,1.8),20,1.5),((.8,2.4,2.6),30,1.5)):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=sz; o=bpy.data.objects.new('l',l); o.location=loc; sc.collection.objects.link(o); o.rotation_euler=(Vector((0,0,1.1))-o.location).to_track_quat('-Z','Y').to_euler()
sc.render.engine='CYCLES'; sc.cycles.samples=10; sc.cycles.use_denoising=True; sc.cycles.transparent_max_bounces=32; sc.view_settings.view_transform='Standard'
def shoot(n,az,t,dist,fov,res):
    c=bpy.data.cameras.new('c'); c.angle=math.radians(fov); o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); a=math.radians(az); t=Vector(t); o.location=t+Vector((math.sin(a)*dist,-math.cos(a)*dist,0)); o.rotation_euler=(t-o.location).to_track_quat('-Z','Y').to_euler(); sc.camera=o; sc.render.resolution_x,sc.render.resolution_y=res; sc.render.filepath=W+'/v_%s_%s.png'%(sys.argv[2],n); bpy.ops.render.render(write_still=True)
h=(arm.matrix_world@arm.pose.bones['J_Bip_C_Head'].head)
shoot('a',-25,(h.x,h.y,h.z+.05),1.8,14,(460,540)); shoot('c',-35,(0,0,.82),5.2,21,(460,540))

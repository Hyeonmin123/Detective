import sys,os,math
sys.path.insert(0,os.environ['BPY_DIR'])
import bpy
from mathutils import Vector
W=sys.argv[1]; TAG=os.environ.get('TAG',''); bpy.ops.wm.open_mainfile(filepath='out/%s.blend'%(W+TAG)); sc=bpy.context.scene; P=dict(dg='DG_',mj='MJ_',yg='YG_')[W]; up='up' in sys.argv or '-h' in sys.argv; TAG=os.environ.get('TAG','')
b2=sc.objects.get(P+'BODY2'); b1=sc.objects[P+'BODY']
if b2: (b1 if not up else b2).hide_render=True
w=bpy.data.worlds.new('v'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.35,.4,.5,1); w.node_tree.nodes['Background'].inputs[1].default_value=.5
for loc,e,sz in (((-1.4,-2.4,2.6),90,.9),((2.2,-1.2,1.8),24,1.5),((.8,2.4,2.6),30,1.5)):
    l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=sz; o=bpy.data.objects.new('l',l); o.location=loc; sc.collection.objects.link(o); o.rotation_euler=(Vector((0,0,1.1))-o.location).to_track_quat('-Z','Y').to_euler()
ez=sc.objects[P+'EYE_L'].location.z; sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.use_denoising=True; sc.cycles.transparent_max_bounces=40; sc.view_settings.view_transform='AgX'
def shoot(n,az,t,dist,fov,res):
    c=bpy.data.cameras.new('c'); c.angle=math.radians(fov); o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); a=math.radians(az); t=Vector(t); o.location=t+Vector((math.sin(a)*dist,-math.cos(a)*dist,0)); o.rotation_euler=(t-o.location).to_track_quat('-Z','Y').to_euler(); sc.camera=o; sc.render.resolution_x,sc.render.resolution_y=res; sc.render.filepath=os.path.abspath('out/v_%s_%s%s.png'%(W,n,TAG)); bpy.ops.render.render(write_still=True)

if '-h' in sys.argv:
    shoot('h1',0,(-.235,-.25,1.44),1.4,13,(460,520)); shoot('h2',60,(-.235,-.25,1.44),1.4,13,(460,520))
elif '-x' in sys.argv:
    z=ez-.03; shoot('d',180,(0,0,z),1.8,14,(420,480)); shoot('e',90,(0,0,z),1.8,14,(420,480)); shoot('f',-30,(-.24,-.02,.80),1.4,14,(420,480)); shoot('g',-10,(-.10,0,1.38),2.6,18,(420,480))
else:
    shoot('a',0,(0,0,ez-.03),1.8,14,(560,640)); shoot('b',-38,(0,0,ez-.03),1.8,14,(560,640)); shoot('c',-20,(0,0,.93),5.2,22,(500,640))

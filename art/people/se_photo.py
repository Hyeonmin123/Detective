# 사진에 쓸 얼굴과 온몸을 투명 바탕으로 뽑는다: python3 se_photo.py 작업폴더 이름...  → 작업폴더/이름/f_이름.png(얼굴), p_이름.png(온몸)
import sys,os,math
sys.path.insert(0,os.environ['BPY_DIR'])
import bpy
from mathutils import Vector
W=os.path.abspath(sys.argv[1]); SM=dict(taeo=dict(smile=.7),moon=dict(smile=.7,brow_up=.2),han=dict(smile=.7,eye_joy=.2),clerk=dict(smile=.8),bae=dict(smile=.4),mom=dict(smile=.7,eye_joy=.2),dad={},kid={})
for N in sys.argv[2:]:
    U=N.upper()+'_'; bpy.ops.wm.open_mainfile(filepath=W+'/%s/%s.blend'%(N,N)); sc=bpy.context.scene; arm=bpy.data.objects[U+'ARM']
    for t in arm.animation_data.nla_tracks: t.mute=t.name!='idle'
    sc.frame_set(1)
    for k,v in SM.get(N,{}).items(): bpy.data.objects[U+'FACE'].data.shape_keys.key_blocks[k].value=v
    w=bpy.data.worlds.new('v'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.75,.85,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
    for loc,e,sz in (((-1.6,-2.6,2.9),95,.5),((2.4,-1.4,1.6),18,1.5)):
        l=bpy.data.lights.new('l','AREA'); l.energy=e; l.size=sz; o=bpy.data.objects.new('l',l); o.location=loc; sc.collection.objects.link(o); o.rotation_euler=(Vector((0,0,1.2))-o.location).to_track_quat('-Z','Y').to_euler()
    sc.render.engine='CYCLES'; sc.cycles.samples=12; sc.cycles.use_denoising=True; sc.cycles.transparent_max_bounces=32; sc.view_settings.view_transform='Standard'; sc.render.film_transparent=True; sc.render.image_settings.color_mode='RGBA'
    def shoot(n,az,t,dist,fov,res):
        c=bpy.data.cameras.new('c'); c.angle=math.radians(fov); o=bpy.data.objects.new('c',c); sc.collection.objects.link(o); a=math.radians(az); t=Vector(t); o.location=t+Vector((math.sin(a)*dist,-math.cos(a)*dist,0)); o.rotation_euler=(t-o.location).to_track_quat('-Z','Y').to_euler(); sc.camera=o; sc.render.resolution_x,sc.render.resolution_y=res; sc.render.filepath=W+'/%s/%s_%s.png'%(N,n,N); bpy.ops.render.render(write_still=True)
    h=arm.matrix_world@arm.pose.bones['J_Bip_C_Head'].head; e=arm.matrix_world@arm.pose.bones['J_Adj_L_FaceEye'].head if 'J_Adj_L_FaceEye' in arm.pose.bones else h+Vector((0,0,.07)); q=arm.pose.bones['J_Bip_C_Head'].matrix.to_3x3()@arm.data.bones['J_Bip_C_Head'].matrix_local.to_3x3().inverted()@Vector((0,-1,0)); az=math.degrees(math.atan2(q.x,-q.y))
    if N in('dad','mom','kid'):
        for o in bpy.data.objects:                     # 사진 찍던 날에는 앞치마가 없다
            if o.type=='MESH' and o.name.startswith(U):
                import bmesh; b=bmesh.new(); b.from_mesh(o.data); bad=[f for f in b.faces if 'APRON' in o.data.materials[f.material_index].name]; bmesh.ops.delete(b,geom=bad,context='FACES'); b.to_mesh(o.data); b.free()
    k=(e.z-h.z)/.07 if e.z>h.z else 1
    shoot('f',az,(h.x,h.y,e.z+.012),2.2,10.5*(1.3 if N=='kid' else 1),(512,512)); 
    if N in('dad','mom','kid'): shoot('p',{'dad':12,'mom':-12,'kid':0}[N],(0,0,.92),6.0,19,(640,1000))

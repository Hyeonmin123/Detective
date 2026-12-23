# 브이로이드 견본(AvatarSample_A) + 로켓박스 동작(MIT) → 초아.  python3 ch_make.py 견본.vrm 작업폴더
#   BPY_DIR=bpy 위치  RB_DIR=로켓박스 폴더. 먼저 ch_paint.py로 무늬를 만든다. 결과: 작업폴더/choa.glb
import sys,os,math,shutil
sys.path.insert(0,os.environ['BPY_DIR'])
import bpy,bmesh
from mathutils import Vector,Matrix,Quaternion
src,W=sys.argv[1:3]; W=os.path.abspath(W); AN=os.environ['RB_DIR']+'/Assets/Animations/all_animations_max_motextr_'
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.fps=30
shutil.copy(src,W+'/src.glb'); bpy.ops.import_scene.gltf(filepath=W+'/src.glb'); os.remove(W+'/src.glb')
arm=[o for o in sc.objects if o.type=='ARMATURE'][0]; ob=[o for o in sc.objects if o.type=='MESH' and o.parent==arm or o.type=='MESH' and any(m.type=='ARMATURE' for m in o.modifiers)]
for o in list(sc.objects):
    if o is not arm and o not in ob: bpy.data.objects.remove(o)
if arm.animation_data: arm.animation_data_clear()
# 앞이 -Y를 보게 돌린다 (glb로 내보내면 +Z)
bpy.context.view_layer.update(); R=Matrix.Rotation(math.pi,4,'Z'); 
for o in [arm]+ob:
    if o.parent: 
        mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=mw
bpy.context.view_layer.update()
for o in [arm]+ob: o.matrix_world=R@o.matrix_world
bpy.ops.object.select_all(action='DESELECT')
for o in [arm]+ob: o.select_set(True)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
# --- 재질 이름으로 무늬를 바꿔 끼운다
FILE={'FaceMouth':'mouth','EyeWhite':'white','FaceEyeline':'line','FaceEyelash':'lash','FaceBrow':'brow','EyeIris':'iris','EyeHighlight':'hl','Face_00_SKIN':'face','Body':'body','Tops':'top','Bottoms':'bottom','HAIR_01':'hair1','HAIR_02':'hair2','HAIR_03':'hair3','HAIR_04':'hair4'}
KIND={'mouth':('MOUTH',1),'white':('WHITE',0),'line':('LINE',1),'lash':('LINE2',1),'brow':('BROW',1),'iris':('IRIS',1),'hl':('HL',1),'face':('FACE',0),'body':('SKIN',0),'top':('KNIT',1),'bottom':('SHORT',1),'hair1':('HAIR1',1),'hair2':('HAIR2',1),'hair3':('HAIR3',1),'hair4':('HAIR4',1)}
def mk(f):
    n,al=KIND[f]; m=bpy.data.materials.new('CH_'+n); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(W+'/tex/ch_%s.png'%f); nt.links.new(t.outputs[0],b.inputs['Base Color'])
    b.inputs['Roughness'].default_value=dict(face=.62,body=.7,white=.9,iris=1.).get(f,.8 if not f.startswith('hair') else .5); b.inputs['Metallic'].default_value=0
    if al: nt.links.new(t.outputs[1],b.inputs['Alpha']); m.surface_render_method='BLENDED'
    m.use_backface_culling=False; return m
MT={f:mk(f) for f in KIND}; drop=('Shoes','EyeExtra')
for o in ob:
    me=o.data; bad=set()
    for i,m in enumerate(me.materials):
        n=m.name; hit=[v for k,v in FILE.items() if k in n]
        if any(d in n for d in drop): bad.add(i)
        elif hit: me.materials[i]=MT[hit[0]]
        else: print('모르는 재질',n)
    b=bmesh.new(); b.from_mesh(me); bmesh.ops.delete(b,geom=[f for f in b.faces if f.material_index in bad],context='FACES'); b.to_mesh(me); b.free()
face=[o for o in ob if 'Face' in o.name][0]; body=[o for o in ob if 'Body' in o.name][0]; hair=[o for o in ob if 'Hair' in o.name][0]
for o,n in ((face,'CH_FACE'),(body,'CH_BODY'),(hair,'CH_HAIR')): o.name=n; o.data.name=n
# 표정은 쓸 것만 남긴다
KEEP={'EYE_Close':'blink','EYE_Surprised':'wide','EYE_Spread':'spread','BRW_Sorrow':'brow_sad','BRW_Surprised':'brow_up','MTH_Down':'mouth_down','MTH_A':'mouth_a','EYE_Sorrow':'eye_sad'}
import struct,json
rb=open(src,'rb').read(); J=json.loads(rb[20:20+struct.unpack('<I',rb[12:16])[0]]); TN=[m for m in J['meshes'] if 'Face' in m['name']][0]; TN=(TN.get('extras') or TN['primitives'][0]['extras'])['targetNames']
kb=face.data.shape_keys.key_blocks; names=[k.name for k in kb]; print('표정',len(names),len(TN)); assert len(names)==len(TN)+1
for i,n in enumerate(names[1:]):
    e=[v for k,v in KEEP.items() if TN[i].endswith('Fcl_'+k)]
    if e: kb[n].name=e[0]
    else: face.shape_key_remove(kb[n])
print('남긴 표정',[k.name for k in face.data.shape_keys.key_blocks])
zs=[v.co.z for v in body.data.vertices]; print('키',max(v.co.z for v in hair.data.vertices),'발',min(zs))
# 키를 163cm로 (정수리 머리카락까지 약 1.65)
S=1.63/(max(v.co.z for v in hair.data.vertices)-min(zs)); lo=min(zs)
arm.scale=(S,)*3; arm.location.z=-lo*S
for o in ob: o.scale=(S,)*3; o.location.z=-lo*S
bpy.ops.object.select_all(action='DESELECT')
for o in [arm]+ob: o.select_set(True)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
for o in ob:
    if not any(m.type=='ARMATURE' for m in o.modifiers): o.modifiers.new('a','ARMATURE').object=arm
    for p in o.data.polygons: p.use_smooth=True
# 머리카락 뼈 이름을 짧게
i=0
for b in arm.data.bones:
    if b.name.startswith('HairJoint'): b.name='HR%02d'%i; i+=1
print('머리카락 뼈',[(b.name,b.parent.name) for b in arm.data.bones if b.name.startswith('HR')])
bpy.context.view_layer.update()
# --- 동작 옮기기: 두 뼈대의 쉬는 자세 차이를 뼈마다 구해 두고, 매 프레임 월드 회전을 옮긴다
B='J_Bip_'
MAP=[('C_Hips','Pelvis',0),('C_Spine','Spine',0),('C_Chest','Spine1',0),('C_UpperChest','Spine2',0),('C_Neck','Neck',0),('C_Head','Head',0)]
for s in 'LR':
    MAP+=[(s+'_Shoulder',s+' Clavicle',s+'_UpperArm|'+s+' UpperArm'),(s+'_UpperArm',s+' UpperArm',s+'_LowerArm|'+s+' Forearm'),(s+'_LowerArm',s+' Forearm',s+'_Hand|'+s+' Hand'),(s+'_Hand',s+' Hand',s+'_Middle1|'+s+' Finger2'),
          (s+'_UpperLeg',s+' Thigh',s+'_LowerLeg|'+s+' Calf'),(s+'_LowerLeg',s+' Calf',s+'_Foot|'+s+' Foot'),(s+'_Foot',s+' Foot',0),(s+'_ToeBase',s+' Toe0',0)]
    for f,k in (('Thumb',0),('Index',1),('Middle',2),('Ring',3),('Little',4)):
        for q,(a,c) in enumerate((('','1'),('1','2'),('2','Nub'))):
            MAP.append((s+'_%s%d'%(f,q+1),s+' Finger%d%s'%(k,a),(s+'_%s%d'%(f,q+2) if q<2 else s+'_%s3_end'%f)+'|'+s+' Finger%d%s'%(k,c)))
rest={b.name:arm.matrix_world@b.matrix_local for b in arm.data.bones}; order=[b.name for b in arm.data.bones]; mp={B+a:(('Bip01 '+b),c) for a,b,c in MAP if B+a in rest}
LEG=rest[B+'C_Hips'].translation.z
def bring(path,name,loop,zero_xy=True,step=1,cut=None):
    before=set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=AN+path+'.max.fbx'); new=[o for o in bpy.data.objects if o not in before]; A=[o for o in new if o.type=='ARMATURE'][0]
    ac=A.animation_data.action; f0,f1=[int(round(x)) for x in ac.frame_range]
    if cut: f0,f1=cut
    Ws=A.matrix_world.copy(); sr={b.name:(Ws@b.matrix_local) for b in A.data.bones}; D={}
    for t,(s,c) in mp.items():
        if s not in sr: continue
        if c:
            tc,sc_=c.split('|'); sc_='Bip01 '+sc_; tc=B+tc
            if tc not in rest or sc_ not in sr: D[t]=Quaternion(); continue
            D[t]=(rest[tc].translation-rest[t].translation).normalized().rotation_difference((sr[sc_].translation-sr[s].translation).normalized())
        else: D[t]=Quaternion()
    act=bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action=act; k=0; hips=[]; feet=[]
    lr=LEG/sr['Bip01 Pelvis'].translation.z
    for f in range(f0,f1+1,step):
        sc.frame_set(f); bpy.context.view_layer.update(); Wm=A.matrix_world; P=A.pose.bones; world={}
        root=Wm@P['Bip01 Pelvis'].head; hips.append(root.copy()); feet.append([(Wm@P['Bip01 %s Foot'%s].head).copy() for s in 'LR'])
        for n in order:
            b=arm.data.bones[n]; par=b.parent
            pw=world[par.name] if par else None; local=(rest[par.name].inverted()@rest[n]) if par else rest[n]; base=(pw@local) if par else local
            if n in D:
                s=mp[n][0]; q=(Wm@P[s].matrix).to_quaternion()@sr[s].to_quaternion().inverted()@D[n]@rest[n].to_quaternion(); q.normalize(); loc=base.translation
                if n==B+'C_Hips': loc=Vector((0 if zero_xy else root.x*lr,(0 if zero_xy else root.y*lr),root.z*lr))+Vector((rest[n].translation.x,rest[n].translation.y,0))
                if n==B+'C_Hips' and not loop: loc=Vector((root.x*lr,root.y*lr,root.z*lr))+Vector((rest[n].translation.x,rest[n].translation.y,0))
                m=Matrix.LocRotScale(loc,q,Vector((1,1,1)))
            else: m=base
            world[n]=m
            if n in D:
                pb=arm.pose.bones[n]; pb.rotation_mode='QUATERNION'; mb=local.inverted()@(pw.inverted()@m if par else m); q=mb.to_quaternion()
                if k and pb.rotation_quaternion.dot(q)<0: q.negate()
                pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=k)
                if n==B+'C_Hips': pb.location=mb.translation; pb.keyframe_insert('location',frame=k)
        k+=step
    st=(hips[-1]-hips[0]).length*lr; print('동작',name,'프레임',f1-f0,'한 걸음 주기 길이',round(st,3),'다리비',round(lr,3)); arm.animation_data.action=None
    tr=arm.animation_data.nla_tracks.new(); tr.name=name; tr.strips.new(name,0,act)
    for o in new: bpy.data.objects.remove(o)
bring('xy/f_walk_slow_01','walk',True); bring('static/f_idle_neutral_01','idle',False,step=2,cut=(1,241))
for pb in arm.pose.bones: pb.matrix_basis=Matrix()
sc.frame_set(0)
bpy.ops.object.select_all(action='DESELECT')
for o in [arm]+ob: o.select_set(True)
bpy.context.view_layer.objects.active=arm; arm.name='CH_ARM'
for o in ob: o.parent=arm
bpy.ops.wm.save_as_mainfile(filepath=W+'/choa.blend')
bpy.ops.export_scene.gltf(filepath=W+'/choa.glb',export_format='GLB',export_yup=True,use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_morph=True,export_morph_normal=False,export_image_format='AUTO',export_optimize_animation_size=True,export_materials='EXPORT',export_vertex_color='NONE')
print('완성',os.path.getsize(W+'/choa.glb'),{o.name:len(o.data.polygons) for o in ob})

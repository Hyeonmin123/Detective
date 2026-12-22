from dg_base import *
import os
ROLL=float(os.environ.get('ROLL','0.15')); CURL=float(os.environ.get('CURL','1'))
S=1.075; V*=S; J={k:v*S for k,v in J.items()}
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def mesh(name,vs,fs,mat=None):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in vs],[],fs); me.update()
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    for p in me.polygons: p.use_smooth=True
    if mat: me.materials.append(mat)
    return o
def mat(name,col,rough=0.7,sheen=0.0,spec=0.5,coat=0):
    m=bpy.data.materials.new(name); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*col,1); b.inputs['Roughness'].default_value=rough
    b.inputs['Sheen Weight'].default_value=sheen; b.inputs['Specular IOR Level'].default_value=spec; b.inputs['Coat Weight'].default_value=coat
    return m
SKIN=mat('피부',(0.50,0.33,0.25),0.55)
def part(groups,name,m,keep=None):
    fs=[f for f,g in zip(F,G) if g in groups and (keep is None or all(keep[i] for i in f))]
    ix=sorted({i for f in fs for i in f}); mp={i:k for k,i in enumerate(ix)}
    o=mesh(name,V[ix],[[mp[i] for i in f] for f in fs],m); o['src']=ix
    return o
# 뼈대
arm=bpy.data.armatures.new('뼈'); ao=bpy.data.objects.new('뼈',arm); sc.collection.objects.link(ao)
bpy.context.view_layer.objects.active=ao; bpy.ops.object.mode_set(mode='EDIT')
for n,b in sk['bones'].items():
    e=arm.edit_bones.new(n); e.head=Vector(J[b['head']]); e.tail=Vector(J[b['tail']])
    if e.length<0.001: e.tail=e.head+Vector((0,0,0.01))
for n,b in sk['bones'].items():
    if b['parent']: arm.edit_bones[n].parent=arm.edit_bones[b['parent']]
bpy.ops.object.mode_set(mode='OBJECT')
def weights(o):
    ix={s:k for k,s in enumerate(o['src'])}
    for n,ws in wt.items():
        l=[(ix[i],w) for i,w in ws if i in ix]
        if l:
            g=o.vertex_groups.new(name=n)
            for i,w in l: g.add([i],w,'REPLACE')
def bind(o):
    m=o.modifiers.new('뼈','ARMATURE'); m.object=ao; o.parent=ao; return m
BODY=part(['body'],'몸',SKIN); weights(BODY); bind(BODY)
EYE=mat('눈',(0.75,0.72,0.7),0.2); EYES=part(['helper-l-eye','helper-r-eye'],'눈',EYE); weights(EYES); bind(EYES)
# 자세: 뼈를 원하는 쪽으로 향하게 (가장 짧은 회전)
def aim(n,d,roll=0.0,amt=1.0):
    pb=ao.pose.bones[n]; bpy.context.view_layer.update()
    M=pb.matrix.copy(); y=(M.to_3x3()@Vector((0,1,0))).normalized(); q=y.rotation_difference(Vector(d).normalized())
    q=Quaternion().slerp(q,amt)
    R=Quaternion(Vector(d).normalized(),roll).to_matrix().to_4x4()@q.to_matrix().to_4x4()
    pb.matrix=Matrix.Translation(M.translation)@R@Matrix.Translation(-M.translation)@M
def turn(n,ax,deg):
    pb=ao.pose.bones[n]; bpy.context.view_layer.update(); M=pb.matrix.copy()
    pb.matrix=Matrix.Translation(M.translation)@Matrix.Rotation(math.radians(deg),4,ax)@Matrix.Translation(-M.translation)@M
ROLLR=[0.0]; DOWN=os.environ.get('POSE')=='down'      # 손을 내린 자세 (문이 열린 뒤의 대화)
def pose_yg(t=1.0):
    # 염기준: 두 발로 고르게 서서 오른손으로 신분증을 들어 보인다. 왼팔은 내린다
    for pb in ao.pose.bones: pb.matrix_basis=Matrix()
    A=lambda n,d,r=0: aim(n,d,r*t,t)
    T=lambda n,ax,g: turn(n,ax,g*t)
    for s,k in (('L',1),('R',-1)):
        A('upperleg01.'+s,(0.045*k,-0.02,-1)); A('upperleg02.'+s,(0.040*k,-0.02,-1)); A('lowerleg01.'+s,(0.030*k,0.04,-1)); A('lowerleg02.'+s,(0.025*k,0.04,-1)); aim('foot.'+s,(0.26*k,-0.83,-0.5),0,t)
    T('spine03','X',1); T('spine02','X',2); T('spine01','X',3); T('neck01','X',3); T('head','X',0); T('head','Z',-3)
    T('clavicle.L','Y',5); T('clavicle.R','Y',-2)
    A('upperarm01.L',(0.20,0.06,-1)); A('upperarm02.L',(0.18,0.05,-1)); A('lowerarm01.L',(0.07,-0.24,-1),ROLL*0.3); A('lowerarm02.L',(0.05,-0.26,-1),ROLL*0.4); A('wrist.L',(0.0,-0.18,-1),ROLL*0.3)
    if DOWN:
        A('upperarm01.R',(-0.19,0.05,-1)); A('upperarm02.R',(-0.17,0.04,-1)); A('lowerarm01.R',(-0.05,-0.20,-1),-ROLL*0.3); A('lowerarm02.R',(-0.03,-0.23,-1),-ROLL*0.4); A('wrist.R',(0.0,-0.16,-1),-ROLL*0.3)
    else:
        q=ROLLR[0]
        A('upperarm01.R',(-0.24,-0.10,-1),q*.05); A('upperarm02.R',(-0.24,-0.12,-1),q*.05); A('lowerarm01.R',(0.05,-0.74,0.62),q*.25); A('lowerarm02.R',(0.07,-0.70,0.66),q*.40); A('wrist.R',(0.05,-0.06,1.0),q*.25)
    for s in 'LR':
        d=(ao.pose.bones['finger3-1.'+s].matrix.to_3x3()@Vector((0,1,0)))
        for f in '245': aim('finger%s-1.%s'%(f,s),d,0,(0.65 if s=='L' or DOWN else .85)*t)
    for s,c in (('L',(21,24,16)),('R',(24,26,17) if DOWN else (-2,9,7))):
        for f in '2345':
            for k in '123':
                b='finger%s-%s.%s'%(f,k,s); pb=ao.pose.bones[b]; bpy.context.view_layer.update(); M=pb.matrix.copy()
                a=ao.pose.bones['finger2-1.'+s].matrix.translation; z=ao.pose.bones['finger5-1.'+s].matrix.translation
                ax=(z-a).normalized()*(1 if s=='L' else -1)
                pb.matrix=Matrix.Translation(M.translation)@Matrix.Rotation(math.radians(c[int(k)-1]*t*(1+.12*(int(f)-2) if s=='L' or DOWN else 1)),4,ax)@Matrix.Translation(-M.translation)@M
    P=lambda n:ao.pose.bones[n].matrix.translation.copy(); bpy.context.view_layer.update()
    aim('finger1-1.L',P('finger2-2.L')-P('finger1-1.L'),0,0.35*t); aim('finger1-2.L',P('finger2-3.L')-P('finger1-2.L'),0,0.5*t)
    if DOWN:
        aim('finger1-1.R',P('finger2-2.R')-P('finger1-1.R'),0,0.35*t); aim('finger1-2.R',P('finger2-3.R')-P('finger1-2.R'),0,0.5*t); bpy.context.view_layer.update(); return
    # 오른손: 손가락은 신분증 뒤에 곧게 대고, 엄지는 앞에서 아래쪽을 누른다
    c,u,x,n=card(); m=c+u*.022+n*.011
    aim('finger1-1.R',m+n*.030-u*.012-P('finger1-1.R'),0,.9*t); aim('finger1-2.R',m+n*.010-u*.004-P('finger1-2.R'),0,.95*t); aim('finger1-3.R',m+u*.012-n*.002-P('finger1-3.R'),0,.9*t)
    bpy.context.view_layer.update()
def card():   # 신분증이 놓일 자리: 아래 가운데, 위쪽, 옆, 앞
    bpy.context.view_layer.update(); B_=ao.pose.bones; P=lambda n:B_[n].matrix.translation.copy()
    base=P('finger2-1.R').lerp(P('finger3-1.R'),.6); tip=(B_['finger2-3.R'].tail+B_['finger3-3.R'].tail)/2
    u=((tip-base).normalized()*.5+Vector((.03,.16,1)).normalized()).normalized()      # 위쪽을 조금 눕혀 머리 위 등의 빛을 받는다
    x=(P('finger2-1.R')-P('finger5-1.R')).normalized()+Vector((1,.1,0)); x=(x-u*x.dot(u)).normalized(); n=x.cross(u).normalized()
    if n.y>0: n=-n
    pads=[P('finger%d-%d.R'%(f,k)) for f in (2,3) for k in (2,3)]+[B_['finger%d-3.R'%f].tail for f in (2,3)]
    return base+n*(max(max((p-base).dot(n) for p in pads)+.0095,.015))+u*.008,u,x,n
def palm():   # 오른손 손바닥이 보는 쪽
    bpy.context.view_layer.update(); P=lambda n:ao.pose.bones[n].matrix.translation
    u=P('finger3-1.R')-P('wrist.R'); k=P('finger5-1.R')-P('finger2-1.R'); n=u.cross(k).normalized(); th=P('finger1-3.R')-P('finger3-1.R')
    return n if n.dot(th)>0 else -n
def pose(t=1.0):
    if WHO=='yg':
        if ROLLR[0]==0 and not DOWN:   # 손바닥이 앞을 보도록 팔을 얼마나 돌릴지 찾는다
            best=max((k*.2 for k in range(-12,13)),key=lambda r:(ROLLR.__setitem__(0,r),pose_yg(1),palm().dot(Vector((.15,-1,0))))[2]); ROLLR[0]=best or 1e-6; print('손 돌리기',best)
        return pose_yg(t)
    # t: 0 = 처음 자세(팔 벌림), 1 = 끝 자세
    for pb in ao.pose.bones: pb.matrix_basis=Matrix()
    A=lambda n,d,r=0: aim(n,d,r*t,t)
    T=lambda n,ax,g: turn(n,ax,g*t)
    # 서 있는 다리 (L = 그의 왼쪽 = +X)
    A('upperleg01.L',(0.015,-0.02,-1)); A('upperleg02.L',(0.012,-0.02,-1)); A('lowerleg01.L',(0.015,0.03,-1)); A('lowerleg02.L',(0.012,0.04,-1))
    A('upperleg01.R',(-0.03,-0.05,-1)); A('upperleg02.R',(-0.025,-0.05,-1)); A('lowerleg01.R',(-0.03,0.04,-1)); A('lowerleg02.R',(-0.03,0.05,-1))
    for s,k in (('L',1),('R',-1)): aim('foot.'+s,(0.22*k,-0.83,-0.5),0,t)
    # 어깨가 조금 앞으로 말리고 고개를 숙인다
    T('spine03','X',3); T('spine02','X',4); T('spine01','X',4); T('neck01','X',3); T('neck02','X',2); T('head','X',5); T('head','Y',-3)
    T('clavicle.L','Y',5); T('clavicle.R','Y',-3)
    # 왼팔은 그냥 내린다
    A('upperarm01.L',(0.13,0.05,-1)); A('upperarm02.L',(0.12,0.04,-1)); A('lowerarm01.L',(0.04,-0.2,-1),ROLL*0.3); A('lowerarm02.L',(0.03,-0.22,-1),ROLL*0.4); A('wrist.L',(0.0,-0.16,-1),ROLL*0.3)
    # 오른손은 어깨의 가방끈을 쥔다
    A('upperarm01.R',(-0.20,0.26,-1)); A('upperarm02.R',(-0.20,0.24,-1)); A('lowerarm01.R',(0.22,-0.70,0.56),0.3); A('lowerarm02.R',(0.24,-0.66,0.60),0.5); A('wrist.R',(0.42,-0.34,0.70),0.4)
    # 벌어진 손가락을 모은다
    for s in 'LR':
        d=(ao.pose.bones['finger3-1.'+s].matrix.to_3x3()@Vector((0,1,0)))
        for f in '245': aim('finger%s-1.%s'%(f,s),d,0,0.65*t)
    for s,c in (('L',19),('R',66)):
        for f in '2345':
            for k in '123':
                b='finger%s-%s.%s'%(f,k,s); pb=ao.pose.bones[b]; bpy.context.view_layer.update()
                M=pb.matrix.copy()
                # 손바닥 쪽으로 굽히기: 손가락 줄의 축을 쓴다
                a=ao.pose.bones['finger2-1.'+s].matrix.translation; z=ao.pose.bones['finger5-1.'+s].matrix.translation
                ax=(z-a).normalized()*(CURL if s=='L' else -1)
                pb.matrix=Matrix.Translation(M.translation)@Matrix.Rotation(math.radians(c*t*(1.25 if s=='R' and k=='2' else 1)),4,ax)@Matrix.Translation(-M.translation)@M
    # 엄지: 오른손은 주먹을 감싸고 왼손은 편하게 붙인다
    P=lambda n:ao.pose.bones[n].matrix.translation.copy()
    bpy.context.view_layer.update()
    aim('finger1-1.R',P('finger2-2.R')-P('finger1-1.R'),0,0.45*t); aim('finger1-2.R',P('finger3-3.R')-P('finger1-2.R'),0,0.8*t); aim('finger1-3.R',P('finger4-2.R')-P('finger1-3.R'),0,0.8*t)
    aim('finger1-1.L',P('finger2-2.L')-P('finger1-1.L'),0,0.35*t); aim('finger1-2.L',P('finger2-3.L')-P('finger1-2.L'),0,0.5*t)
    bpy.context.view_layer.update()
def light():
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(0.35,0.4,0.5,1); w.node_tree.nodes['Background'].inputs[1].default_value=0.5
    for loc,e,sz,c in (((-1.6,-2.4,2.9),110,0.9,(1,0.95,0.88)),((2.2,-1.2,1.8),28,1.5,(0.75,0.85,1)),((0.8,2.4,2.6),70,1.0,(0.9,0.95,1))):
        l=bpy.data.lights.new('빛','AREA'); l.energy=e; l.size=sz; l.color=c; o=bpy.data.objects.new('빛',l); o.location=loc; sc.collection.objects.link(o)
        o.rotation_euler=(Vector((0,0,1.1))-Vector(loc)).to_track_quat('-Z','Y').to_euler()
def shoot(path,az=0,z=0.93,dist=6.0,fov=20,res=(420,760),smp=24,tgt=None):
    c=bpy.data.cameras.new('c'); c.angle=math.radians(fov); o=bpy.data.objects.new('c',c); sc.collection.objects.link(o)
    a=math.radians(az); t=Vector(tgt or (0,0,z)); o.location=t+Vector((math.sin(a)*dist,-math.cos(a)*dist,0.05))
    o.rotation_euler=(t-o.location).to_track_quat('-Z','Y').to_euler(); sc.camera=o
    sc.render.engine='CYCLES'; sc.cycles.samples=smp; sc.cycles.use_denoising=True; sc.cycles.device='CPU'
    sc.render.resolution_x,sc.render.resolution_y=res; sc.render.filepath=path; sc.view_settings.view_transform='AgX'
    bpy.ops.render.render(write_still=True)

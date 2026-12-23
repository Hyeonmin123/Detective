# 「세」의 사람 조립에 함께 쓰는 도구: 견본 불러오기, 재질, 면 자르기, 관, 뼈 무게, 동작 옮기기 (se_make.py와 se_lord.py가 쓴다)
import sys,os,math,struct,json
sys.path.insert(0,os.environ['BPY_DIR']); sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import bpy,bmesh
from mathutils import Vector,Matrix,Quaternion
from se_cast import CAST
SRC,W,NAME=[a if i==2 else os.path.abspath(a) for i,a in enumerate(sys.argv[1:4])]; c=CAST[NAME]; AN=os.environ['RB_DIR']+'/Assets/Animations/all_animations_max_motextr_'
UP=NAME.upper()+'_'; B='J_Bip_'
bpy.ops.wm.read_factory_settings(use_empty=True); sc=bpy.context.scene; sc.render.fps=30
smooth=lambda a,b,x: (lambda t:t*t*(3-2*t))(min(1,max(0,(x-a)/(b-a))))
def load(n):            # 견본 하나를 불러와 앞이 -Y를 보게 돌린다
    old=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=SRC+'/%s.glb'%n); new=[o for o in bpy.data.objects if o not in old]; arm=[o for o in new if o.type=='ARMATURE'][0]; ms=[o for o in new if o.type=='MESH' and 'Icosphere' not in o.name]
    if arm.animation_data: arm.animation_data_clear()
    bpy.context.view_layer.update(); R=Matrix.Rotation(math.pi,4,'Z')
    for o in [arm]+ms:
        mw=o.matrix_world.copy(); o.parent=None; o.matrix_world=R@mw
    bpy.ops.object.select_all(action='DESELECT')
    for o in [arm]+ms: o.select_set(True)
    bpy.context.view_layer.objects.active=arm; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    g=lambda k:[o for o in ms if o.name.startswith(k)][0]; bones={b.name:b.head_local.copy() for b in arm.data.bones}
    for o in new:
        if o is not arm and o not in ms: bpy.data.objects.remove(o)
    return dict(arm=arm,face=g('Face'),body=g('Body'),hair=g('Hair'),b=bones)
MT={}
def mat(f,alpha=0,rough=.8):
    if f in MT: return MT[f]
    m=bpy.data.materials.new(UP+f.upper()); m.use_nodes=True; nt=m.node_tree; b=nt.nodes['Principled BSDF']; t=nt.nodes.new('ShaderNodeTexImage'); t.image=bpy.data.images.load(W+'/%s/tex/%s.png'%(NAME,f)); t.image.name=NAME+'_'+f; nt.links.new(t.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=0
    if alpha: nt.links.new(t.outputs[1],b.inputs['Alpha']); m.surface_render_method='BLENDED'
    m.use_backface_culling=False; MT[f]=m; return m
def flat(n,col,rough=.7,metal=0,alpha=1):
    if n in MT: return MT[n]
    m=bpy.data.materials.new(UP+n); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value=(*[x**2.2 for x in col],1); b.inputs['Roughness'].default_value=rough; b.inputs['Metallic'].default_value=metal
    if alpha<1: b.inputs['Alpha'].default_value=alpha; m.surface_render_method='BLENDED'
    m.use_backface_culling=False; MT[n]=m; return m
def setmats(o,table,drop=()):   # 재질 이름 → 우리 무늬. 모르는 것과 뺄 것은 면째 지운다
    bad=set()
    for i,m in enumerate(o.data.materials):
        hit=[v for k,v in table if k in m.name]
        if hit and hit[0] and not any(d in m.name for d in drop): o.data.materials[i]=mat(*hit[0])
        else: bad.add(i)
    cut(o,lambda f,b: f.material_index in bad)
def cut(o,test,keep_loose=False):
    b=bmesh.new(); b.from_mesh(o.data); cut.uv=b.loops.layers.uv.active; bmesh.ops.delete(b,geom=[f for f in b.faces if test(f,b)],context='FACES'); b.verts.ensure_lookup_table(); bmesh.ops.delete(b,geom=[v for v in b.verts if not v.link_faces],context='VERTS'); b.to_mesh(o.data); b.free()
def parts(o):           # 떨어진 조각마다 점 번호
    me=o.data; par=list(range(len(me.vertices)))
    def f(i):
        while par[i]!=i: par[i]=par[par[i]]; i=par[i]
        return i
    for e in me.edges:
        a,b=f(e.vertices[0]),f(e.vertices[1])
        if a!=b: par[a]=b
    r={}
    for i in range(len(par)): r.setdefault(f(i),[]).append(i)
    return list(r.values())
def cutparts(o,test):
    me=o.data; bad=set()
    mi={}
    for p in me.polygons:
        for v in p.vertices: mi[v]=p.material_index
    for q in parts(o):
        P=[me.vertices[i].co for i in q]
        if test(P,mi.get(q[0],0)): bad.update(q)
    cut(o,lambda f,b: f.verts[0].index in bad)
def shift(o,d,s=1,piv=None):
    piv=piv or Vector(); fn=lambda p:(p-piv)*s+piv+d; warp_mesh(o,fn)
def warp_mesh(o,fn):
    ks=o.data.shape_keys
    if ks:
        co=[[fn(k.co) for k in kb.data] for kb in ks.key_blocks]
        for kb,cc in zip(ks.key_blocks,co):
            for k,p in zip(kb.data,cc): k.co=p
        for v,p in zip(o.data.vertices,co[0]): v.co=p
    else:
        for v in o.data.vertices: v.co=fn(v.co)
def rigid(o,w):         # 점마다 뼈 무게를 새로 준다
    o.vertex_groups.clear(); G={}
    for v in o.data.vertices:
        for n,k in w(v.co):
            if k>0:
                if n not in G: G[n]=o.vertex_groups.new(name=B+n)
                G[n].add([v.index],k,'REPLACE')
def geo(name,verts,faces,m,uv=None,smooth_=True):
    me=bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts],[],faces); me.materials.append(m); o=bpy.data.objects.new(name,me); sc.collection.objects.link(o)
    if uv:
        l=me.uv_layers.new(name='UVMap')
        for i,lp in enumerate(me.loops): l.data[i].uv=uv[lp.vertex_index]
    for p in me.polygons: p.use_smooth=smooth_
    return o
def pipe(name,pts,r,m,k=6,closed=False):
    V=[];F=[]; n=len(pts); pts=[Vector(p) for p in pts]
    for i,p in enumerate(pts):
        a=pts[(i-1)%n] if closed or i else p; b=pts[(i+1)%n] if closed or i<n-1 else p; t=(b-a).normalized(); u=t.cross(Vector((0,0,1)) if abs(t.z)<.9 else Vector((1,0,0))).normalized(); v=t.cross(u)
        for j in range(k): q=j/k*2*math.pi; V.append(p+u*math.cos(q)*r+v*math.sin(q)*r)
    for i in range(n if closed else n-1):
        for j in range(k): a=i*k+j; b=i*k+(j+1)%k; e=((i+1)%n)*k; F.append((a,b,e+(j+1)%k,e+j))
    return geo(name,V,F,m)
def join(objs,name):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active=objs[0]; bpy.ops.object.join(); o=bpy.context.view_layer.objects.active; o.name=name; o.data.name=name; return o
# ---------- 발에 맞춘 슬리퍼 ----------
def slippers(col,body,b0):
    out=[]
    for sx,S_ in ((1,'L'),(-1,'R')):
        Q=[v.co for v in body.data.vertices if v.co.z<b0[B+S_+'_Foot'].z+.02 and abs(v.co.x-b0[B+S_+'_Foot'].x)<.065 and abs(v.co.y-b0[B+S_+'_Foot'].y)<.2]; zm=min(p.z for p in Q); P=[p for p in Q if p.z<zm+.060]; x0=min(p.x for p in P); x1=max(p.x for p in P); y0=min(p.y for p in P); y1=max(p.y for p in P); zb=min(p.z for p in P); cx=(x0+x1)/2; hwid=(x1-x0)/2+.006; V=[];Fc=[]; n=24
        def out_(t,grow=1): 
            a=2*math.pi*t; y=(y0+y1)/2+((y1-y0)/2+.010)*math.cos(a)*1.0; w=hwid*(1-.16*smooth(0,1,math.cos(a)))*abs(math.sin(a))**.62*(1 if math.sin(a)>0 else -1); return cx+w*grow,y
        for z in (zb-.020,zb-.003):
            for i in range(n): x,y=out_(i/n); V.append((x,y,z))
        for i in range(n): Fc.append((i,(i+1)%n,n+(i+1)%n,n+i))
        Fc+=[tuple(range(n-1,-1,-1)),tuple(range(n,2*n))]; out.append((geo('sole',V,Fc,flat('SOLE',tuple(q*.55 for q in col),.8),smooth_=False),S_))
        V=[];Fc=[]; nu,nv=13,9
        for iv in range(nv):
            f=iv/(nv-1); y=y0-.010+f*((y1-y0)*.50+.010)
            hh=[p.z for p in P if abs(p.y-max(y,y0+.010))<.016] or [zb+.03]; cl=math.sin(min(1,f/.30)*math.pi/2); top=zb+(max(hh)+.012-zb)*(.10+.90*cl); ww=hwid*(.62+.38*cl)+.002
            for iu in range(nu): a=math.pi*iu/(nu-1); V.append((cx-math.cos(a)*ww,y,zb-.004+(top-zb+.004)*math.sin(a)**.75))
        for iv in range(nv-1):
            for iu in range(nu-1): a=iv*nu+iu; Fc.append((a,a+1,a+nu+1,a+nu))
        out.append((geo('strap',V,Fc,flat('SLIP',col,.9)),S_))
    for o,S_ in out: rigid(o,lambda p,s=S_:((s+'_Foot',1),))
    return [o for o,_ in out]
# ---------- 동작 옮기기 (ch_make.py와 같은 방법) ----------
def mover(arm):
    MAP=[('C_Hips','Pelvis',0),('C_Spine','Spine',0),('C_Chest','Spine1',0),('C_UpperChest','Spine2',0),('C_Neck','Neck',0),('C_Head','Head',0)]
    for s in 'LR':
        MAP+=[(s+'_Shoulder',s+' Clavicle',s+'_UpperArm|'+s+' UpperArm'),(s+'_UpperArm',s+' UpperArm',s+'_LowerArm|'+s+' Forearm'),(s+'_LowerArm',s+' Forearm',s+'_Hand|'+s+' Hand'),(s+'_Hand',s+' Hand',s+'_Middle1|'+s+' Finger2'),(s+'_UpperLeg',s+' Thigh',s+'_LowerLeg|'+s+' Calf'),(s+'_LowerLeg',s+' Calf',s+'_Foot|'+s+' Foot'),(s+'_Foot',s+' Foot',0),(s+'_ToeBase',s+' Toe0',0)]
        for f,k in (('Thumb',0),('Index',1),('Middle',2),('Ring',3),('Little',4)):
            for q,(a,d) in enumerate((('','1'),('1','2'),('2','Nub'))): MAP.append((s+'_%s%d'%(f,q+1),s+' Finger%d%s'%(k,a),(s+'_%s%d'%(f,q+2) if q<2 else s+'_%s3_end'%f)+'|'+s+' Finger%d%s'%(k,d)))
    rest={b.name:arm.matrix_world@b.matrix_local for b in arm.data.bones}; order=[b.name for b in arm.data.bones]; mp={B+a:(('Bip01 '+b),d) for a,b,d in MAP if B+a in rest}; LEG=rest[B+'C_Hips'].translation.z
    def bring(path,name,loop,step=1,cut_=None):
        before=set(bpy.data.objects); bpy.ops.import_scene.fbx(filepath=AN+path+'.max.fbx'); new=[o for o in bpy.data.objects if o not in before]; A=[o for o in new if o.type=='ARMATURE'][0]; f0,f1=[int(round(x)) for x in A.animation_data.action.frame_range]
        if cut_: f0,f1=cut_
        Ws=A.matrix_world.copy(); sr={b.name:(Ws@b.matrix_local) for b in A.data.bones}; D={}
        for t,(s,d) in mp.items():
            if s not in sr: continue
            D[t]=Quaternion()
            if d:
                tc,s2=d.split('|'); s2='Bip01 '+s2; tc=B+tc
                if tc in rest and s2 in sr: D[t]=(rest[tc].translation-rest[t].translation).normalized().rotation_difference((sr[s2].translation-sr[s].translation).normalized())
        act=bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action=act; k=0; hips=[]; lr=LEG/sr['Bip01 Pelvis'].translation.z
        for f in range(f0,f1+1,step):
            sc.frame_set(f); bpy.context.view_layer.update(); Wm=A.matrix_world; P=A.pose.bones; world={}; root=Wm@P['Bip01 Pelvis'].head; hips.append(root.copy())
            for n in order:
                b=arm.data.bones[n]; par=b.parent; pw=world[par.name] if par else None; local=(rest[par.name].inverted()@rest[n]) if par else rest[n]; base=(pw@local) if par else local
                if n in D:
                    s=mp[n][0]; q=(Wm@P[s].matrix).to_quaternion()@sr[s].to_quaternion().inverted()@D[n]@rest[n].to_quaternion(); q.normalize(); loc=base.translation
                    for a_n,a_k in (('UpperArm',1),('LowerArm',.8),('Hand',.5)):      # 몸이 굵거나 치마가 넓으면 팔을 조금 벌린다
                        if n.endswith('_'+a_n) and c.get('arms'): q=Quaternion((0,1,0),math.radians(c['arms']*a_k)*(-1 if n[len(B)]=='L' else 1))@q
                    if n[len(B):] in c.get('lean',{}): q=Quaternion((1,0,0),math.radians(c['lean'][n[len(B):]]))@q       # 허리와 고개를 굽힌다
                    if n==B+'C_Hips': r0=rest[n].translation; loc=Vector((r0.x,r0.y,root.z*lr)) if loop else Vector(((root.x-hips[0].x)*lr+r0.x,(root.y-hips[0].y)*lr+r0.y,root.z*lr))
                    m=Matrix.LocRotScale(loc,q,Vector((1,1,1)))
                else: m=base
                world[n]=m
                if n in D:
                    pb=arm.pose.bones[n]; pb.rotation_mode='QUATERNION'; mb=local.inverted()@(pw.inverted()@m if par else m); q=mb.to_quaternion()
                    if k and pb.rotation_quaternion.dot(q)<0: q.negate()
                    pb.rotation_quaternion=q; pb.keyframe_insert('rotation_quaternion',frame=k)
                    if n==B+'C_Hips': pb.location=mb.translation; pb.keyframe_insert('location',frame=k)
            k+=step
        print('동작',name,f1-f0,'한 주기 길이',round((hips[-1]-hips[0]).length*lr,3)); arm.animation_data.action=None; tr=arm.animation_data.nla_tracks.new(); tr.name=name; tr.strips.new(name,0,act)
        for o in new: bpy.data.objects.remove(o)
    return bring

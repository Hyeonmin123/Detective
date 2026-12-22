from yg_cloth import *
import time
BTN=1.235; VTOP=neckz+0.03    # 지퍼를 올린 높이
def edit(o,fn):
    b=bmesh.new(); b.from_mesh(o.data); fn(b); b.normal_update(); b.to_mesh(o.data); b.free(); o.data.update()
def sub(o):
    m=o.modifiers.new('s','SUBSURF'); m.levels=1; m.render_levels=1
    bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='s')
def cut_front(b):
    # 앞섶: 단추 위로는 V, 아래로는 살짝 벌어지는 앞단
    fr=lambda f:f.calc_center_median().y<-0.03 and abs(f.calc_center_median().x)<0.2 and f.normal.y<0.2
    k1=0.070/(neckz-BTN)
    for q in (1,-1):
        fs=[f for f in b.faces if fr(f) and f.calc_center_median().z-BTN>-0.03]
        g=list({x for f in fs for x in list(f.verts)+list(f.edges)})+fs
        bmesh.ops.bisect_plane(b,geom=g,plane_co=(0.003*q,0,BTN),plane_no=Vector((1,0,-q*k1)).normalized(),dist=1e-5)
    b.faces.ensure_lookup_table()
    bmesh.ops.delete(b,geom=[f for f in b.faces if fr(f) and f.calc_center_median().z>BTN+0.004 and abs(f.calc_center_median().x)<0.003+k1*(f.calc_center_median().z-BTN)-1e-4],context='FACES')
def hem(b):
    for s in (1,-1):
        cen=np.array(J['lowerleg02.%s____head'%('L' if s>0 else 'R')]); cen=(cen+np.array(J['foot.%s____head'%('L' if s>0 else 'R')]))/2
        cur=[e for e in b.edges if e.is_boundary and all(v.co.z<0.3 and v.co.x*s>0 for v in e.verts)]
        zs=np.mean([v.co.z for e in cur for v in e.verts])
        for k in range(1,5):
            r=bmesh.ops.extrude_edge_only(b,edges=cur); nv=[g for g in r['geom'] if isinstance(g,bmesh.types.BMVert)]; cur=[g for g in r['geom'] if isinstance(g,bmesh.types.BMEdge) and all(v in nv for v in g.verts)]
            for v in nv:
                d=Vector((v.co.x-cen[0],v.co.y-cen[1])); d=d.normalized()*(d.length+(0.069-d.length)*k/4)
                v.co=(cen[0]+d.x,cen[1]+d.y,zs+(0.046+(0.016 if d.y<0 else 0)-zs)*k/4)
PART=os.environ.get('PART','jk')      # 점퍼와 바지는 서로 닿지 않는다: 따로 동시에 돌린다
if __name__=='__main__':
    sub(JK); edit(PT,hem); sub(PT)
    def pin(o,fn):
        g=o.vertex_groups.new(name='고정')
        for v in o.data.vertices:
            w=fn(v.co)
            if w>0: g.add([v.index],w,'REPLACE')
    shz=J['upperarm01.L____head'][2]
    pin(JK,lambda c: ramp(c.z,shz+0.03,shz+0.07) if abs(c.x)<0.19 else 0)
    g=JK.vertex_groups['고정']; lo_=min(v.co.z for v in JK.data.vertices if abs(v.co.x)<0.3)
    for v in JK.data.vertices:
        c=v.co; w=0
        if abs(c.x)<0.30: w=1.0*(1-ramp(c.z,lo_+0.012,lo_+0.045))      # 밑단 고무는 골반에 붙어 있다
        if abs(c.x)<0.02 and c.y<0 and c.z<BTN: w=max(w,0.35)           # 지퍼는 덜 구겨진다
        if abs(c.x)>0.24: w=max(w,0.10+0.88*ramp(abs(c.x),0.45,0.48))    # 소맷부리
        for q in 'LR':
            e=Vector(J['lowerarm01.%s____head'%q]); d=(c-e).length
            if d<0.13: w=max(w,(0.80 if q=='R' else 0.35)*(1-ramp(d,0.05,0.12)))
        if w and not any(q.group==g.index and q.weight>w for q in v.groups): g.add([v.index],w,'REPLACE')
    pin(PT,lambda c: ramp(c.z,0.95*S,0.99*S))
    for i in range(6):
        sc.frame_set(1+i*9); pose(i/5)
        for pb in ao.pose.bones:
            pb.rotation_mode='QUATERNION'
            for c in ('location','rotation_quaternion'): pb.keyframe_insert(c)
    COL=part(['body'],'충돌',SKIN,{i:CAT[i] in('tor','leg','uarm','larm') or (CAT[i]=='neck') for i in CAT}); weights(COL); bind(COL)
    print('정점',len(JK.data.vertices),len(PT.data.vertices),len(COL.data.vertices),flush=True)
    c=COL.modifiers.new('부딪힘','COLLISION'); COL.collision.thickness_outer=0.004; COL.collision.cloth_friction=8; COL.collision.damping=0.3
    for o,ben,shr in [q for q in ((JK,1.6,-0.05),(PT,2.5,-0.02)) if q[0] is (JK if PART=='jk' else PT)]:
        bind(o); m=o.modifiers.new('천','CLOTH'); s=m.settings
        s.quality=5; s.mass=0.35; s.air_damping=2; s.tension_stiffness=s.compression_stiffness=35; s.shear_stiffness=18; s.bending_stiffness=ben; s.bending_model='ANGULAR'
        s.vertex_group_mass='고정'; s.pin_stiffness=1.5; s.shrink_min=shr
        k=m.collision_settings; k.distance_min=0.004; k.collision_quality=2; k.use_self_collision=False; k.self_distance_min=0.004
        m.point_cache.frame_start=1; m.point_cache.frame_end=64
    bind(SH)
    if PART=='jk': bind(PT)
    else: bind(JK)
    t=time.time()
    for f in range(1,65):
        sc.frame_set(f)
        if f%8==0: print(f,round(time.time()-t),flush=True)
    print('천',round(time.time()-t,1),'초')
    if PART=='pt':
        me=bpy.data.meshes.new_from_object(PT.evaluated_get(bpy.context.evaluated_depsgraph_get())); me.transform(PT.matrix_world); json.dump([[list(v.co) for v in me.vertices],[list(p.vertices) for p in me.polygons]],open(os.environ['OUT_DIR']+'/pt.tmp','w')); os.rename(os.environ['OUT_DIR']+'/pt.tmp',os.environ['OUT_DIR']+'/pt.json'); sys.exit()
    dg=bpy.context.evaluated_depsgraph_get()
    for o in (BODY,EYES,JK,PT,SH):
        me=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); me.transform(o.matrix_world)
        n=o.name; o.name=n+'_옛'; q=bpy.data.objects.new(n,me); sc.collection.objects.link(q)
        if 'src' in o: q['src']=list(o['src'])
    bones={n:[list(ao.pose.bones[n].head),list(ao.pose.bones[n].tail)] for n in ao.pose.bones.keys()}
    json.dump(bones,open(os.environ['OUT_DIR']+'/yg_bones.json','w'))
    for o in list(sc.objects):
        if o.name.endswith('_옛') or o is ao or o.name=='충돌': bpy.data.objects.remove(o)
    def edges(b):   # 가장자리를 고르게
        bv=[v for v in b.verts if v.is_boundary]
        for _ in range(8):
            P={v:sum((e.other_vert(v).co for e in v.link_edges if e.is_boundary),Vector())/2 for v in bv if sum(e.is_boundary for e in v.link_edges)==2}
            for v,q in P.items(): v.co=v.co.lerp(q,0.5)
    for _ in range(900):
        if os.path.exists(os.environ['OUT_DIR']+'/pt.json'): break
        time.sleep(.2)
    q_=json.load(open(os.environ['OUT_DIR']+'/pt.json')); o_=bpy.data.objects['바지']; m_=o_.data.materials[0]; me=bpy.data.meshes.new('바지'); me.from_pydata(q_[0],[],q_[1]); me.materials.append(m_); o_.data=me
    for p in me.polygons: p.use_smooth=True
    edit(bpy.data.objects['재킷'],edges); edit(bpy.data.objects['재킷'],cut_front); edit(bpy.data.objects['재킷'],edges); edit(bpy.data.objects['바지'],edges)
    light(); bpy.ops.wm.save_as_mainfile(filepath=os.environ['OUT_DIR']+'/yg_sim.blend')
    for i,a in enumerate((0,-45,90,180)): shoot(os.environ['OUT_DIR']+'/t3_%d.png'%i,a,smp=5,dist=5.4,res=(360,650))

# 「세」의 사람 조립: 견본 몸 + 얼굴 다듬기 + 머리카락 + 옷 이어 붙이기 + 소품 + 동작.  python3 se_make.py 견본폴더 작업폴더 이름
#   BPY_DIR=bpy 위치  RB_DIR=로켓박스 폴더. 먼저 se_paint.py로 무늬를 만든다. 결과: 작업폴더/이름/이름.glb
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from se_lib import *
import se_more as more
# ---------- 견본 불러오기 ----------
M=load(c['body']); arm,b0=M['arm'],M['b']; body=M['body']; bpy.data.objects.remove(M['hair']); H=b0[B+'C_Head']; kill=[]
if c['face']!=c['body']:
    F=load(c['face']); face=F['face']; bpy.data.objects.remove(M['face']); shift(face,H-F['b'][B+'C_Head']); kill+=[F['arm'],F['body']]+([F['hair']] if c['wig']!=c['face'] else [])
else: face=M['face']
if c['wig']==c['face'] and c['face']!=c['body']: wg=F
else: wg=load(c['wig']); kill+=[wg['arm'],wg['body'],wg['face']]
hair=wg['hair']; WH=wg['b'][B+'C_Head']
# 머리통 거죽(HairBack)은 몸 그물에 들어 있다
cap=None
for m in wg['body'].data.materials:
    if 'HairBack' in m.name:
        cap=wg['body'].copy(); cap.data=wg['body'].data.copy(); sc.collection.objects.link(cap); cut(cap,lambda f,b: 'HairBack' not in cap.data.materials[f.material_index].name); break
if cap is None and c.get('cut'):
    X=load('SF'); cap=X['body'].copy(); cap.data=X['body'].data.copy(); sc.collection.objects.link(cap); cut(cap,lambda f,b: 'HairBack' not in cap.data.materials[f.material_index].name); shift(cap,WH-X['b'][B+'C_Head'],.97 if not c.get('man') else 1,X['b'][B+'C_Head']); kill+=[X['arm'],X['body'],X['face'],X['hair']]
# ---------- 얼굴 ----------
KEEP={'EYE_Close':'blink','EYE_Surprised':'wide','EYE_Spread':'spread','BRW_Sorrow':'brow_sad','BRW_Surprised':'brow_up','BRW_Angry':'brow_down','MTH_Down':'mouth_down','MTH_A':'mouth_a','MTH_I':'mouth_i','MTH_O':'mouth_o','EYE_Sorrow':'eye_sad','EYE_Joy':'eye_joy','MTH_Fun':'smile','MTH_Joy':'laugh'}
rb_=open(SRC+'/%s.glb'%c['face'],'rb').read(); J=json.loads(rb_[20:20+struct.unpack('<I',rb_[12:16])[0]]); TN=[m for m in J['meshes'] if 'Face' in m['name']][0]; TN=(TN.get('extras') or TN['primitives'][0]['extras'])['targetNames']; kb=face.data.shape_keys.key_blocks; nm=[k.name for k in kb]; assert len(nm)==len(TN)+1
got={}
for i,n in enumerate(nm[1:]):
    e=[v for k,v in KEEP.items() if TN[i].endswith('Fcl_'+k) or TN[i].endswith('_'+k)]
    if e and e[0] not in got: kb[n].name=e[0]; got[e[0]]=1
    else: face.shape_key_remove(kb[n])
print(NAME,'표정',sorted(got),'없는 것',sorted(set(KEEP.values())-set(got)))
FT=[('FaceMouth',('mouth',1)),('EyeWhite',('white',0,.9)),('FaceEyeline',('line',1)),('FaceEyelash',('lash',1)),('FaceBrow',('brow',1)),('EyeIris',('iris',1,1.)),('EyeHighlight',('hl',1,1.)),('Face_00_SKIN',('face',0,.62))]
# 도형 열쇠가 있는 그물은 bmesh로 면을 지워도 열쇠가 따라온다
def face_cut():
    bad={i for i,m in enumerate(face.data.materials) if not any(k in m.name for k,_ in FT)}
    ir=[i for i,m in enumerate(face.data.materials) if 'EyeIris' in m.name]
    iv={v for p in face.data.polygons if p.material_index in ir for v in p.vertices}
    P=[face.data.vertices[v].co for v in iv if face.data.vertices[v].co.x>0]; e=Vector((sum(p.x for p in P)/len(P),sum(p.y for p in P)/len(P),sum(p.z for p in P)/len(P)))
    for i,m in enumerate(face.data.materials):
        h=[v for k,v in FT if k in m.name]
        if h: face.data.materials[i]=mat(*h[0])
    cut(face,lambda f,b: f.material_index in bad); return e
E_=face_cut(); ex,ez=abs(E_.x),E_.z; zs=[v.co.z for v in face.data.vertices]; chin=min(v.co.z for v in face.data.vertices if v.co.y<H.y-.075); es,ev=c.get('eye',(1,1)); print('눈',E_,'턱',chin,'머리뼈',H)
def fshape(p):
    p=p.copy(); f=smooth(H.y-.005,H.y-.060,p.y)          # 앞쪽일수록 1
    for sx in (-1,1):
        d=math.hypot((p.x-sx*ex)/1.12,p.z-ez); w=(1-smooth(.024,.047,d))*f*smooth(.003,.014,p.x*sx)
        if w>0: p.x+=w*(es-1)*(p.x-sx*ex); p.z+=w*(ev-1)*(p.z-(ez-.006))
    if p.z<ez:
        t=(ez-p.z)/(ez-chin); p.x*=1+(c.get('jaw',1)-1)*smooth(.15,.75,t)*f; p.z-=(c.get('long',1)-1)*(ez-chin)*smooth(.1,1,t)*f
        if c.get('old'): 
            q=math.exp(-((abs(p.x)-.045)/.020)**2-((t-.78)/.20)**2)*f; p.x+=math.copysign(.0035*c['old']*q,p.x); p.z-=.003*c['old']*q      # 처진 볼
    if c.get('man') and f>0:                                         # 콧대와 눈썹뼈를 조금 세운다
        p.y-=.0022*math.exp(-(p.x/.007)**2-((p.z-(ez-.018))/.014)**2)+.0012*math.exp(-((abs(p.x)-ex)/.020)**2-((p.z-(ez+.022))/.008)**2)
    return p
warp_mesh(face,fshape)
if c.get('mood'):
    kb=face.data.shape_keys.key_blocks; b0_=[k.co.copy() for k in kb[0].data]; add=[Vector() for _ in b0_]
    for n,w in c['mood'].items():
        for i,k in enumerate(kb[n].data): add[i]+=(k.co-b0_[i])*w
    for k in kb:
        for i,q in enumerate(k.data): q.co+=add[i]
    for v,k in zip(face.data.vertices,kb[0].data): v.co=k.co
# ---------- 머리카락 ----------
k=c.get('wigk',1.0 if c.get('man')==(1 if c['wig'] in('HM','SF') else None) else (1.035 if c.get('man') else .97)); nh=len(hair.data.materials)
names=[m.name for m in hair.data.materials]; ez_w=[v for v in wg['b'].items() if 'L_FaceEye' in v[0]][0][1].z
if c['wig']=='SN': cutparts(hair,lambda P,m: '_01' not in names[m] and 'HairBack' not in names[m])
if c['wig']=='VT': cutparts(hair,lambda P,m: ('_02' in names[m] or '_03' in names[m] or '_04' in names[m]))
if c.get('nobun'): cutparts(hair,lambda P,m: (lambda x,z: abs(x)>.085 or (abs(x)>.055 and z>.160))(sum(p.x for p in P)/len(P),sum(p.z for p in P)/len(P)-WH.z))
if c.get('cut')=='bun':
    cutparts(hair,lambda P,m: '_02' in names[m] or max(abs(p.x) for p in P)>.118 or min(p.z for p in P)<ez_w-.10)
if c.get('cut')=='tail': cutparts(hair,lambda P,m: '_02' in names[m] or max(abs(p.x) for p in P)>.118 or min(p.z for p in P)<ez_w-.10)
if c.get('nopin'): cutparts(hair,lambda P,m: len(P)<70 and max(p.x for p in P)-min(p.x for p in P)<.05 and max(p.z for p in P)-min(p.z for p in P)<.035)
if c.get('cut')=='twin':       # 양갈래: 고양이 귀를 떼고 길이를 줄인다
    cutparts(hair,lambda P,m: '_02' in names[m] or max(p.z for p in P)>WH.z+.2335)
    for v in hair.data.vertices:
        t=smooth(.095,.125,abs(v.co.x))
        if t: a=ez_w+.045; v.co.z=a+(v.co.z-a)*(1-.45*t); v.co.x=math.copysign(.10+(abs(v.co.x)-.10)*(1-.25*t),v.co.x)
if c.get('cut')=='back':       # 이마를 가리는 가닥을 걷어 낸다
    cutparts(hair,lambda P,m: min(P,key=lambda p:p.z).y<WH.y-.055 and min(p.z for p in P)<ez_w+.048)
if not c.get('ahoge') and c.get('cut') not in ('bun','tail','twin'):
    tz=sorted(v.co.z for v in hair.data.vertices)[int(len(hair.data.vertices)*.985)]; 
    def tuft(P,m):
        z=[p.z for p in P]; cz_=sum(z)/len(z); r_=[(p-Vector((WH.x,WH.y+.012,tz-.115))).length for p in P]; return max(r_)>.128 and cz_>tz-.035 and sum(1 for q in r_ if q>.120)>len(r_)*.35
    cutparts(hair,tuft)
if c.get('flip'):
    for v in hair.data.vertices: v.co.x=-v.co.x
    hair.data.flip_normals()
hs=[hair]+([cap] if cap else [])
for o in hs: shift(o,H-WH+Vector((0,0,c.get('wigz',0))),k,WH)
for o,f in ((hair,('hair',0,.55)),)+(((cap,('cap',1,.7)),) if cap else ()):
    mm=mat(*f); o.data.materials.clear(); o.data.materials.append(mm)
    for p in o.data.polygons: p.material_index=0
if c.get('slim'):              # 옆머리를 눌러 둥글게 부풀지 않게 하고 뒷머리를 짧게 올린다
    for o in hs:
        for v in o.data.vertices:
            d=v.co-H; t=smooth(.115,.010,d.z)
            v.co.x=H.x+d.x*(1-(1-c['slim'])*t); v.co.y=H.y+(d.y if d.y<0 else d.y*(1-(1-c['slim'])*.8*t)); z0=.035
            if d.z<z0 and d.y>-.02: v.co.z=H.z+z0+(d.z-z0)*.55
if c.get('cut')=='back':       # 옆과 뒤는 짧게 붙인다
    for v in hair.data.vertices:
        d=v.co-(H+Vector((0,.012,.085))); r=d.length; lim=.128
        if r>lim: v.co=H+Vector((0,.012,.085))+d*((lim+(r-lim)*.25)/r)
if c.get('cut')=='bun':        # 뒤로 낮게 묶은 머리
    V=[];Fc=[];U=[]; C=H+Vector((0,.108,.020))
    for i in range(13):
        a=math.pi*i/12
        for j in range(21): q=2*math.pi*j/20; w=1+.05*math.sin(q*5+a*4); V.append(C+Vector((math.sin(a)*math.cos(q)*.043*w,-math.cos(a)*.030,math.sin(a)*math.sin(q)*.040*w))); U.append((j/20*1.5+i*.06,.25+.5*i/12))
    for i in range(12):
        for j in range(20): a=i*21+j; Fc.append((a,a+1,a+22,a+21))
    hs.append(geo('bun',V,Fc,MT['hair'],U)); hs.append(pipe('tie',[C+Vector((math.cos(t)*.030,-.022,math.sin(t)*.028)) for t in [2*math.pi*i/16 for i in range(16)]],.006,flat('TIE',(.42,.20,.22)),6,True))
if c.get('cut')=='tail':       # 목덜미에서 낮게 묶어 등으로 내린 긴 머리
    V=[];Fc=[];U=[]; C=H+Vector((0,.098,.010)); n,q=16,14
    for i in range(n+1):
        t=i/n; p=C+Vector((.012*math.sin(t*3),.030*math.sin(min(1,t*2.2)*math.pi*.5)-.030*t,-.30*t)); r=.031*(.62+.55*math.sin(min(1,t*1.5)*math.pi*.62))*(1-.86*smooth(.62,1,t))
        for j in range(q+1): a=2*math.pi*j/q; w=1+.09*math.sin(a*5+t*5)+.05*math.sin(a*9-t*3); V.append(p+Vector((math.cos(a)*r*1.12*w,math.sin(a)*r*.80*w,0))); U.append((j/q*1.6,1-(.10+.85*t)))
    for i in range(n):
        for j in range(q): a=i*(q+1)+j; Fc.append((a,a+1,a+q+2,a+q+1))
    hs.append(geo('tail',V,Fc,MT['hair'],U)); hs.append(pipe('tie',[C+Vector((math.cos(t)*.024,.022+math.sin(t)*.020,-.020)) for t in [2*math.pi*i/16 for i in range(16)]],.0065,flat('TIE',(.30,.36,.34)),6,True))
nz=b0[B+'C_Neck'].z
def hw(p):
    t=smooth(nz-.02,nz-.13,p.z); return (('C_Head',1-t),('C_UpperChest',t))
if c.get('grow'):              # 견본 머리 대신 한 가닥씩 심은 머리를 쓴다 (견본은 머리통 모양을 재는 데만)
    from se_hair import grow
    G_=grow(c['grow'],H,ez,[face]+([cap] if cap else []),MT['hair'])
    for o in hs: bpy.data.objects.remove(o)
    hs=[G_]
    if 'hat' in c: HAT=more.hat(c['hat'],G_,ez)
for o in hs: rigid(o,hw)
hair=join(hs,UP+'HAIR')
# ---------- 몸과 옷 ----------
BT=[('Body_00_SKIN',('body',1,.7)),('Tops_01',('top',1,.85)),('Bottoms_01',('bottom',1,.85) if 'bottom' in c and 'legs' not in c else None),('Shoes_01',('shoe',0,.6) if 'shoe' in c else None),('AccessoryNeck',('tie',1,.8) if 'tie' in c else None),('HairBack',None)]
if 'tie' in c:
    m=[m for m in body.data.materials if 'AccessoryNeck' in m.name][0]; im=[n for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image][0].image; import numpy as np
    a=np.array(im.pixels[:],np.float32).reshape(-1,4); g=a[:,:3].max(1); a[:,:3]=np.array(c['tie'])*np.clip(g/np.median(g),.5,1.4)[:,None]; q=bpy.data.images.new('t',*im.size,alpha=True); q.pixels=a.ravel().tolist(); q.filepath_raw=W+'/%s/tex/tie.png'%NAME; q.file_format='PNG'; q.save(); bpy.data.images.remove(q)
setmats(body,BT); extra=[]; bx=b0
if c.get('nohood'): more.nohood(body)
if c.get('slim_arm'): more.slimarm(body,b0,c['slim_arm'])
if 'coat' in c: more.coat(body,b0,c['coat'])
if 'collar' in c: extra+=more.collar(body,b0,c['collar'])
if 'scarf' in c: extra+=more.scarf(body,b0,c['scarf'])
if 'bag' in c: extra+=more.bag(body,b0,c['bag'])
if 'hat' in c: extra+=HAT
if c.get('nohood') and c['face'] not in ('HM','SF'): extra+=more.jaw(face,body,H,ez,MT['face'])
def graft(src,key,m,xt,keep,name):          # 다른 견본의 옷 조각을 우리 뼈대 자리로 옮긴다
    X=load(src); o=X['body']; cut(o,lambda f,b: key not in o.data.materials[f.material_index].name or not keep(f,X['b'])); s=X['b']; fn=xt(s); warp_mesh(o,fn); o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index=0
    for q in (X['arm'],X['face'],X['hair']): bpy.data.objects.remove(q)
    for g in list(o.vertex_groups):
        if g.name not in arm.data.bones:       # 없는 뼈의 무게는 가까운 뼈로
            to=B+('L_LowerArm' if '_L_' in g.name else 'R_LowerArm'); 
            t=o.vertex_groups.get(to) or o.vertex_groups.new(name=to); gi=g.index
            for v in o.data.vertices:
                for e in v.groups:
                    if e.group==gi: t.add([v.index],e.weight,'ADD')
            o.vertex_groups.remove(g)
    o.name=name; return o
if 'sleeve' in c:
    s0=.146 if c.get('man') else .112
    cut(body,lambda f,b: 'TOP' in body.data.materials[f.material_index].name and min(abs(v.co.x) for v in f.verts)>s0 and max(v.co.z for v in f.verts)>b0[B+'L_UpperArm'].z-.088)
    wr=abs(b0[B+'L_Hand'].x); extra.append(graft(c['sleeve']['src'],'Tops',mat('sleeve',0,.85),lambda s:(lambda p,d=b0[B+'L_UpperArm']-s[B+'L_UpperArm']:p+Vector((0,d.y,d.z))),lambda f,s:min(abs(v.co.x) for v in f.verts)>s0-.034 and max(abs(v.co.x) for v in f.verts)<wr-(.030 if c['sleeve']['src']=='HF' else -.05) and abs(sum(l[cut.uv].uv.x for l in f.loops)/len(f.loops)-.5)>.20 and min(v.co.z for v in f.verts)>s[B+'L_UpperArm'].z-.13,'sleeve'))
    a_=b0[B+'L_UpperArm']                # 어깨 쪽은 조끼 안으로 들어가게 가늘게 조인다
    def nar(p):
        q_=.88 if c.get('man') else .74; k_=q_+(1-q_)*smooth(s0-.01,s0+.055,abs(p.x)); return Vector((p.x,a_.y+(p.y-a_.y)*k_,a_.z-.008+(p.z-a_.z+.008)*k_))
    warp_mesh(extra[-1],nar)
    so=extra[-1]; bm=bmesh.new(); bm.from_mesh(so.data); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); nv_=[]      # 안쪽 끝을 어깨 속까지 이어 틈을 없앤다
    for x_,q_ in ((s0-.006,.92),(s0-.040,.72)):
        ed=[e for e in bm.edges if e.is_boundary and max(abs(v.co.x) for v in e.verts)<s0+.075]; g=bmesh.ops.extrude_edge_only(bm,edges=ed)['geom']
        for v in [t for t in g if isinstance(t,bmesh.types.BMVert)]:
            nv_.append(v)
            if abs(v.co.x)>x_: v.co.x=math.copysign(x_,v.co.x)
            v.co.y=a_.y+(v.co.y-a_.y)*q_; v.co.z=a_.z-.008+(v.co.z-a_.z+.008)*q_
    bm.normal_update(); bm.verts.index_update(); nv_=[v.index for v in nv_]; bm.to_mesh(so.data); bm.free()
    tp=[v for v in body.data.vertices if s0-.09<abs(v.co.x)<s0+.01 and abs(v.co.z-a_.z)<.12]     # 새로 이은 자리는 조끼의 뼈 무게를 따른다
    for v in [so.data.vertices[i] for i in nv_]:
        q=min(tp,key=lambda t:(t.co-v.co).length_squared)
        for g in so.vertex_groups: g.remove([v.index])
        for e in q.groups:
            n=body.vertex_groups[e.group].name; (so.vertex_groups.get(n) or so.vertex_groups.new(name=n)).add([v.index],e.weight,'REPLACE')
    cut(body,lambda f,b: 'BODY' in body.data.materials[f.material_index].name and all(s0<abs(v.co.x)<wr-.030 for v in f.verts))
    if c.get('man'):                     # 조끼 속 셔츠: 진동 둘레로 속이 비어 보이지 않게 조끼 안쪽에 셔츠를 한 겹 대고 막는다
        ins=body.copy(); ins.data=body.data.copy(); sc.collection.objects.link(ins); cut(ins,lambda f,b: 'TOP' not in ins.data.materials[f.material_index].name or min(abs(v.co.x) for v in f.verts)<.075 or min(v.co.z for v in f.verts)<a_.z-.21 or max(v.co.z for v in f.verts)>a_.z+.045)
        bm=bmesh.new(); bm.from_mesh(ins.data); dl=bm.verts.layers.deform.active; bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); bm.normal_update()
        for v in bm.verts: q=Vector((v.co.x,.0,v.co.z))-v.co; q.z=0; v.co+=(-v.normal*.007 if v.normal.length>.5 else q.normalized()*.007)
        for sg in (1,-1):
            ed=[e for e in bm.edges if e.is_boundary and all(v.co.x*sg>s0-.045 for v in e.verts) and all(v.co.z>a_.z-.15 for v in e.verts)]
            if not ed: continue
            rv=list({v for e in ed for v in e.verts}); m_=bm.verts.new(sum((v.co for v in rv),Vector())/len(rv)+Vector((sg*.010,0,0))); near=min(rv,key=lambda v:(v.co-m_.co).length)
            for k_,x_ in near[dl].items(): m_[dl][k_]=x_
            ul=bm.loops.layers.uv.active; u0=near.link_loops[0][ul].uv.copy()
            for e in ed:
                f=bm.faces.new((e.verts[0],e.verts[1],m_)); f.smooth=True
                for l in f.loops: l[ul].uv=u0
        bm.to_mesh(ins.data); bm.free(); ins.data.materials.clear(); ins.data.materials.append(MT['sleeve'])
        for q in ins.data.polygons: q.material_index=0
        ins.name='inner'; extra.append(ins); extra+=more.armpit(body,b0,MT['sleeve'])
if 'legs' in c:
    J=['C_Hips','L_UpperLeg','L_LowerLeg','L_Foot']
    def xt(s):
        a=[s[B+q].z for q in J[1:]]+[0]; d=[b0[B+q].z for q in J[1:]]+[0]; kx=b0[B+'L_UpperLeg'].x/s[B+'L_UpperLeg'].x*1.03; dy=[b0[B+q].y-s[B+q].y for q in J[1:]]
        def fn(p):
            if p.z>a[0]: z=d[0]+(p.z-a[0]); y=dy[0]
            else:
                i=0 if p.z>a[1] else 1 if p.z>a[2] else 2; t=(p.z-a[i+1])/(a[i]-a[i+1]); z=d[i+1]+(d[i]-d[i+1])*t; y=dy[min(i+1,2)]*(1-t)+dy[i]*t
            return Vector((p.x*kx,p.y+y,z))
        return fn
    extra.append(graft(c['legs'],'Bottoms',mat('bottom',0,.85),xt,lambda f,s:True,'pants'))
    lo,hi=b0[B+'L_Foot'].z+.02,b0[B+'L_UpperLeg'].z+.04; cut(body,lambda f,b:'BODY' in body.data.materials[f.material_index].name and all(lo<v.co.z<hi and abs(v.co.x)<.2 for v in f.verts))
if c['top']['kind']=='hood' and 0: pass
hz=b0[B+'C_Hips'].z
if c['top']['kind']=='dress':  # 치마를 종아리까지 늘이고 앞치마를 두른다
    hem=min(v.co.z for p in body.data.polygons if 'TOP' in body.data.materials[p.material_index].name for v in [body.data.vertices[i] for i in p.vertices]); top={i for p in body.data.polygons if 'TOP' in body.data.materials[p.material_index].name for i in p.vertices}; tgt=.27
    for i in top:
        v=body.data.vertices[i]
        if v.co.z<hz and abs(v.co.x)<.4: t=(hz-v.co.z)/(hz-hem); v.co.z=hz-(hz-tgt)*t; v.co.x*=1-.16*t*t; v.co.y=v.co.y*(1-.16*t*t)
    from mathutils.bvhtree import BVHTree
    keep={i for p in body.data.polygons if 'TOP' in body.data.materials[p.material_index].name for i in p.vertices}; tv=[v.co.copy() for v in body.data.vertices]; tf=[tuple(p.vertices) for p in body.data.polygons if 'TOP' in body.data.materials[p.material_index].name and all(abs(tv[i].x)<.24 for i in p.vertices)]; T=T0=BVHTree.FromPolygons(tv,tf)
    nk=nz-.115; wa=hz+.095
    def onto(x,z,off,T=None):                     # 앞에서 옷 겉에 닿는 자리
        hh=[(T or T0).ray_cast(Vector((x+u,-1,z+v)),Vector((0,1,0))) for u,v in (((0,0),) if T else ((0,0),(.012,0),(-.012,0),(0,.014),(0,-.014),(.010,.010),(-.010,-.010)))]; hh=[t for t in hh if t[0] is not None]; h=(Vector((x,min(t[0].y for t in hh),z)),) if hh else (None,); return None if h[0] is None else h[0]+Vector((0,-off,0))+Vector((x,0,0))*.04
    def sheet(name,x_of,z0,z1,nx,nz_,off,m,T_=None):    # 옷 겉을 따라가는 반듯한 천 한 장
        V=[];Fc=[];Wt=[]
        for iz in range(nz_+1):
            z=z0+(z1-z0)*iz/nz_; hw_=x_of(z); last=None
            for ix in range(nx+1):
                x=hw_*(2*ix/nx-1); q=onto(x,z,off,T_)
                if q is None: q=onto(x*.8,z,off,T_) or Vector((x,-.05,z)); q=Vector((x,q.y+.012,z))
                V.append(q)
        for iz in range(nz_):
            for ix in range(nx): a=iz*(nx+1)+ix; Fc.append((a,a+nx+1,a+nx+2,a+1))
        for _ in range(40):                # 주름을 조금 편다
            for iz in range(1,nz_):
                if abs(z0+(z1-z0)*iz/nz_-wa)<.5*(z0-z1)/nz_+1e-4: continue      # 허리는 끈으로 묶인 자리라 그대로 둔다
                for ix in range(nx+1): a=iz*(nx+1)+ix; V[a].y=min(V[a].y,(V[a-nx-1].y+V[a+nx+1].y+2*V[a].y)/4)
        o=geo(name,V,Fc,m); G={}
        for i,q in enumerate(V):           # 가장 가까운 옷 점의 뼈 무게를 따른다
            h=T.find_nearest(q); f=tf[h[2]]; k0=min(f,key=lambda t:(tv[t]-q).length)
            for e in body.data.vertices[k0].groups:
                n=body.vertex_groups[e.group].name
                if n not in G: G[n]=o.vertex_groups.new(name=n)
                G[n].add([i],e.weight,'REPLACE')
        return o
if c['top']['kind']=='dress' and 'apron' in c:
    AP=flat('APRON',c['apron'],.9); R0=max(abs(onto(0,wa-.02,0).y),.09)
    def xa(z): return .070+.012*smooth(nk,wa+.03,z)+(.062+.022*smooth(wa,tgt,z))*smooth(wa+.030,wa-.030,z)
    extra.append(sheet('apron',xa,nk,tgt+.075,16,34,.0135,AP)); ap_=extra[-1].data; TA=BVHTree.FromPolygons([v.co.copy() for v in ap_.vertices],[tuple(p.vertices) for p in ap_.polygons]); extra.append(sheet('hemband',lambda z:xa(z)+.001,tgt+.085,tgt+.073,16,1,.0020,flat('APRON2',tuple(q*.86 for q in c['apron']),.9),TA))
    def ring(z,r=.0075,off=.010):          # 허리끈
        P=[]
        for i in range(28):
            a=2*math.pi*i/28; d=Vector((math.sin(a),-math.cos(a),0)); h_=[T.ray_cast(d*.6+Vector((0,0,z+q)),-d) for q in (-.008,0,.008)]; R=max([h[0].to_2d().length for h in h_ if h[0] is not None] or [.08]); P.append(Vector((d.x*(R+off),d.y*(R+off),z)))
        return P
    w=pipe('waist',ring(wa),.0075,MT['APRON'],6,True); extra.append(w); w.vertex_groups.clear()
    for v in w.data.vertices:
        f=tf[T.find_nearest(v.co)[2]]
        for e in body.data.vertices[f[0]].groups:
            n=body.vertex_groups[e.group].name; (w.vertex_groups.get(n) or w.vertex_groups.new(name=n)).add([v.index],e.weight,'REPLACE')
    for sx in (-1,1):
        P=[onto(sx*.062,nk-.010,.012),onto(sx*.060,nk+.035,.008),Vector((sx*.050,-.052,nz-.020)),Vector((sx*.040,.010,nz+.012)),Vector((0,.052,nz+.006))]; s=pipe('neckstrap',P,.006,MT['APRON'],5); rigid(s,lambda p:(('C_UpperChest',1),)); extra.append(s)
    extra.append(sheet('pocket',lambda z:.052,wa-.085,wa-.175,8,5,.0030,MT['APRON2'],TA))
if 'keys' in c:                # 허리에 찬 열쇠 꾸러미
    me=flat('KEY',(.62,.58,.46),.35,.0); C=Vector((-.112,-.100,hz-.060)); P=[C+Vector((math.sin(t)*.004,math.cos(t)*.026,math.sin(t)*.026)) for t in [2*math.pi*i/16 for i in range(16)]]; L=[pipe('kring',P,.0022,me,5,True)]
    import random; random.seed(4)
    for i in range(11):
        t=-math.pi/2+random.uniform(-.9,.9); q=C+Vector((random.uniform(-.010,.004),math.cos(t)*.026,math.sin(t)*.026)); ln=random.uniform(.046,.074); a=random.uniform(-.35,.35); V=[];Fc=[]
        d=Vector((0,math.sin(a),-math.cos(a))); s=Vector((0,math.cos(a),math.sin(a))); n=Vector((1,0,0)); hw_=.0115
        for (u0,u1,w0) in ((0,.018,hw_),(.018,ln,.0032),(ln*.72,ln*.80,.0065),(ln*.88,ln*.95,.006)):
            k0=len(V)
            for uu in (u0,u1):
                for ww in (-w0,w0):
                    for tt in (-.0011,.0011): V.append(q+d*uu+s*ww+n*tt)
            Fc+=[tuple(k0+z for z in f) for f in ((0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3))]
        L.append(geo('key',V,Fc,me if i%3 else flat('KEY2',(.50,.50,.52),.35),smooth_=False))
    L.append(pipe('kloop',[C+Vector((.006,0,.026)),C+Vector((.004,.0,.065)),C+Vector((.022,.02,.105))],.004,flat('KEYLOOP',(.12,.12,.12))))
    for o in L: rigid(o,lambda p:(('C_Hips',1),))
    extra+=L
def flatfoot():            # 굽 있는 신에 맞춰 들린 뒤꿈치를 바닥에 붙인다
    for sx,S_ in ((1,'L'),(-1,'R')):
        A=b0[B+S_+'_Foot']; Q=[v for v in body.data.vertices if v.co.z<A.z+.05 and v.co.x*sx>0 and (abs(v.co.x-A.x)<.09)]; h=min((v.co for v in Q if v.co.y>A.y),key=lambda p:p.z); t=min((v.co for v in Q if v.co.y<A.y-.06),key=lambda p:p.z); an=math.atan2(h.z-t.z,h.y-t.y); print('발',S_,round(math.degrees(an),1))
        for v in Q:
            w=1-smooth(A.z-.005,A.z+.05,v.co.z); q=v.co-A; q.rotate(Matrix.Rotation(-an*w,3,'X')); v.co=A+q
if 'slipper' in c: flatfoot(); extra+=slippers(c['slipper'],body,b0)
if c.get('glasses'):           # 가는 금속테 안경
    m=flat('FRAME',(.16,.15,.15),.35); L=[]; fy=min(v.co.y for v in face.data.vertices if abs(v.co.z-ez)<.01 and abs(abs(v.co.x)-ex)<.012)-.0095; gx=ex*.98; rw,rh=.0265,.0185
    for sx in (-1,1):
        P=[]
        for i in range(28):
            t=2*math.pi*i/28; q=.62; x=rw*math.copysign(abs(math.cos(t))**q,math.cos(t)); z=rh*math.copysign(abs(math.sin(t))**q,math.sin(t)); X=sx*gx+x; P.append(Vector((X,fy+abs(X)**2*2.2,ez-.004+z)))
        L.append(pipe('rim',P,.0013,m,5,True)); cen=sum(P,Vector())/28; L.append(geo('LENS',[cen]+P,[(0,i+1,(i+1)%28+1) for i in range(28)],flat('LENS',(.80,.86,.88),.12,0,.07)))
        ear=Vector((sx*.099,H.y+.002,ez+.004)); L.append(pipe('temple',[Vector((sx*(gx+rw),fy+(gx+rw)**2*2.2,ez+.004)),Vector((sx*(gx+rw+.013),fy+.030,ez+.005)),ear,ear+Vector((0,.018,-.016))],.0014,m,5))
    L.append(pipe('bridge',[Vector((-gx+rw,fy+.0007,ez)),Vector((-.006,fy-.002,ez+.005)),Vector((.006,fy-.002,ez+.005)),Vector((gx-rw,fy+.0007,ez))],.0013,m,5))
    for o in L: rigid(o,lambda p:(('C_Head',1),))
    hair=join([hair]+L,UP+'HAIR')
for o in kill:
    try: bpy.data.objects.remove(o)
    except ReferenceError: pass
body=join([body]+extra,UP+'BODY')
# 몸집: 굵기, 배, 다리 길이. 뼈도 같이 옮긴다
wd=c.get('wide',1); be=c.get('belly',0); lg=c.get('leg',1); az=b0[B+'L_Foot'].z+.01; zz=b0[B+'C_Spine'].z+.03
def shape(p):
    p=p.copy(); 
    if wd!=1 and p.z<nz+.03: 
        f=1-smooth(nz-.03,nz+.03,p.z); a=min(abs(p.x),.15); g=(wd-1)*f*(1 if p.z>hz-.2 else .55); p.x+=math.copysign(a*g,p.x)*(1 if abs(p.x)<.3 else 1); p.y=p.y+(p.y-0.)*g*(1 if abs(p.x)<.2 else 0)
    if be and p.y<0 and abs(p.x)<.19: p.y-=be*math.exp(-((p.z-zz)/.095)**2)*smooth(.19,.05,abs(p.x))
    hk=c.get('headk',1)
    if hk!=1 and p.z>nz: t=smooth(nz,nz+.05,p.z); q_=1+(hk-1)*t; p=Vector((p.x*q_,H.y+(p.y-H.y)*q_,nz+(p.z-nz)*(1+(hk-1)*min(1,t))))
    if c.get('neck') and p.z>nz-.02: p.z-=c['neck']*smooth(nz-.02,nz+.05,p.z)
    if lg!=1: p.z=p.z if p.z<az else (az+(p.z-az)*lg if p.z<hz else p.z-(hz-az)*(1-lg))
    return p
lo=min(v.co.z for v in body.data.vertices)
for o in (body,face,hair): warp_mesh(o,shape)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.mode_set(mode='EDIT')
for eb in arm.data.edit_bones: h,t=shape(eb.head),shape(eb.tail); eb.use_connect=False; eb.head,eb.tail=h,(t if (t-h).length>.002 else h+Vector((0,0,.01)))
bpy.ops.object.mode_set(mode='OBJECT')
ob=[body,face,hair]; face.name=UP+'FACE'; face.data.name=UP+'FACE'
Sk=c['tall']/(max(v.co.z for v in hair.data.vertices)-.018-lo)
for o in [arm]+ob: o.scale=(Sk,)*3; o.location.z=-lo*Sk
bpy.ops.object.select_all(action='DESELECT')
for o in [arm]+ob: o.select_set(True)
bpy.context.view_layer.objects.active=arm; bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
for o in ob:
    for m in list(o.modifiers): o.modifiers.remove(m)
    o.modifiers.new('a','ARMATURE').object=arm; o.parent=arm
bpy.context.view_layer.update()
bring=mover(arm)
w,i,s=c['anim']
if '--quick' in sys.argv: bring('static/'+i,'idle',False,cut_=(1,2)); bring('static/'+s,'sit',False,cut_=(1,2))
else: bring('xy/'+w,'walk',True); bring('static/'+i,'idle',False,2,(1,241)); bring('static/'+s,'sit',False,2,(1,121))
for pb in arm.pose.bones: pb.matrix_basis=Matrix()
sc.frame_set(0); bpy.ops.object.select_all(action='DESELECT'); arm.name=UP+'ARM'
for o in [arm]+ob: o.select_set(True)
bpy.context.view_layer.objects.active=arm; D_=W+'/%s/'%NAME
bpy.ops.wm.save_as_mainfile(filepath=D_+NAME+'.blend')
if '--quick' not in sys.argv: bpy.ops.export_scene.gltf(filepath=D_+NAME+'.glb',export_format='GLB',export_yup=True,use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_morph=True,export_morph_normal=False,export_image_format='AUTO',export_optimize_animation_size=True,export_materials='EXPORT',export_vertex_color='NONE'); print('완성',os.path.getsize(D_+NAME+'.glb'))
print({o.name:len(o.data.polygons) for o in ob})

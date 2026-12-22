from dg_rig import *
P=os.environ['OUT_DIR']+'/'
bpy.ops.wm.open_mainfile(filepath=P+'yg_full.blend'); import dg_rig; dg_rig.sc=bpy.context.scene
w=sys.argv[1]; pre=sys.argv[2]; smp=int(sys.argv[3]) if len(sys.argv)>3 else 10
VW={'f':(0,.90,5.6),'q':(-40,.90,5.6),'s':(90,.90,5.6),'r':(-90,.90,5.6),'b':(180,.90,5.6)}
if w=='game':
    for o in list(bpy.data.objects):
        if o.type=='LIGHT': bpy.data.objects.remove(o)
    sc=bpy.context.scene; sc.world.node_tree.nodes['Background'].inputs[1].default_value=0.012
    W=mat('벽',(0.42,0.44,0.40),0.9); W2=mat('바닥',(0.16,0.16,0.15),0.8)
    mesh('벽',[(-3,1.0,0),(3,1.0,0),(3,1.0,2.4),(-3,1.0,2.4)],[[0,1,2,3]],W); mesh('바닥',[(-3,-3,0),(3,-3,0),(3,1.0,0),(-3,1.0,0)],[[0,1,2,3]],W2); mesh('천장',[(-3,-3,2.4),(3,-3,2.4),(3,1,2.4),(-3,1,2.4)],[[0,1,2,3]],W)
    l=bpy.data.lights.new('센서등','AREA'); l.energy=26; l.size=0.25; l.color=(1,0.93,0.8); o=bpy.data.objects.new('센서등',l); o.location=(0.25,0.35,2.35); sc.collection.objects.link(o)
    shoot(P+pre+'_game.png',-14,smp=40,dist=1.75,fov=62,res=(1280,560),tgt=(0.12,0,1.38))
elif w=='hand': shoot(P+pre+'_hand.png',-20,smp=smp,dist=1.0,fov=13,res=(700,900),tgt=(-.235,-.25,1.43))
elif w=='nape': shoot(P+pre+'_nape.png',165,smp=smp,dist=1.5,fov=16,res=(700,900),tgt=(0,0,1.52))
elif w in VW: a,z,d=VW[w]; shoot(P+pre+'_'+w+'.png',a,z,d*0.97,smp=smp,res=(560,1010) if smp>15 else (420,760))
else:
    a={'h1':0,'h2':-35,'h3':90,'h4':180}[w]; shoot(P+pre+'_'+w+'.png',a,smp=smp,dist=2.2,res=(816,1010) if smp>15 else (420,520),tgt=(0,-0.02,1.47))

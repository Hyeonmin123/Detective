# 손과 신분증 자리. 옷 시뮬레이션(yg_sim.py) 뒤에 늘 한 번 돌린다
from dg_rig import *
pose(1); dg=bpy.context.evaluated_depsgraph_get(); me=BODY.evaluated_get(dg).to_mesh()
json.dump([list(v.co) for v in me.vertices],open(os.environ['OUT_DIR']+'/body.json','w'))
CD=[list(v) for v in card()]
json.dump({'_card':CD,**{n:[list(ao.pose.bones[n].head),list(ao.pose.bones[n].tail)] for n in ao.pose.bones.keys()}},open(os.environ['OUT_DIR']+'/yg_bones.json','w'))

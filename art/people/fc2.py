import sys
from fc1 import *
from dg_rig import *
U_='expression/units/asian/'
def smile(k):
    # 예의 바른 옅은 미소: 입꼬리와 볼이 올라가고, 눈이 조금 가늘어지고, 눈썹 안쪽이 미안한 듯 올라간다
    d=1.0*k*tg(U_+'mouth-corner-puller')
    for s in ('left','right'): d+=k*(.22*tg(U_+f'eye-{s}-slit')+.95*tg(U_+f'eyebrows-{s}-inner-up')+.10*tg(U_+f'eyebrows-{s}-up'))
    return d*S
if __name__=='__main__':
    FM=tex('얼굴피부',O_+'dg_face.png',.5,.4,.15); EM=tex('눈알',O_+'dg_eye.png',.08,.6); light(); ez=EL[2]
    eyeball(Vector(EL),rl,EM,'눈L'); eyeball(Vector(ER),rl,EM,'눈R')
    for n,k in enumerate((0,.3,.5,.75)):
        h=headmesh(W+smile(k),ids,FM); q=h.modifiers.new('s','SUBSURF'); q.levels=q.render_levels=2
        shoot(O_+f'sm{n}.png',-12,smp=10,dist=1.6,fov=9.5,res=(480,600),tgt=(0,-0.03,ez-0.025)); bpy.data.objects.remove(h)

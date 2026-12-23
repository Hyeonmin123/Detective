# 「세」에 나오는 사람들. 견본 이름: HM HairSample_Male, SF Sakurada_Fumiriya, HF HairSample_Female, SB Sendagaya_Shibu, SN Sendagaya_Shino, VT Vita, VV Vivi (모두 CC0)
# face: 얼굴, body: 몸, wig: 머리카락을 가져올 견본. eye: 눈 크기, jaw: 턱 너비, long: 얼굴 길이, wide: 몸통 두께
CAST={
 'taeo':dict(ko='강태오',tall=1.76,man=1,face='HM',body='HM',wig='HM',skin=(.905,.765,.705),hair=(.135,.098,.080),iris=(.62,.42,.28),
    eye=(.93,.90),jaw=1.03,long=1.02,blush=.10,mood=dict(smile=.55,brow_sad=.45,brow_up=.25),top=dict(kind='hood',col=(.70,.50,.20),print=(.86,.82,.72)),bottom=(.17,.22,.31),jean=1,
    shoe=dict(col=(.93,.93,.91),sole=(.86,.86,.84),stripe=(.78,.20,.14)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'moon':dict(ko='문정훈',tall=1.79,man=1,face='SF',body='SF',wig='SF',grow='flatboy',skin=(.880,.775,.735),hair=(.205,.180,.165),iris=(.40,.36,.33),hl=.35,
    eye=(.88,.80),jaw=1.00,long=1.05,blush=.0,tired=1,browk=1.0,stubble=.22,lip=.3,leg=.95,mood=dict(brow_sad=.6,eye_sad=.25),top=dict(kind='knit',shirt=(.78,.77,.74),vest=(.47,.44,.39)),notie=1,sleeve=dict(src='HM',col=(.78,.77,.74)),
    bottom=(.27,.255,.235),shoe=dict(col=(.23,.21,.19),sole=(.09,.09,.09)),glasses=1,anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'bae':dict(ko='배상호',tall=1.71,man=1,old=1.0,face='HM',body='SF',wig='SF',grow='parted',skin=(.840,.680,.600),hair=(.120,.110,.108),gray=.34,iris=(.34,.26,.20),hl=.55,
    eye=(.84,.68),jaw=1.13,long=1.05,blush=.10,stubble=.42,browk=1.9,lip=.45,mood=dict(smile=.9,brow_sad=.30,brow_up=.2,eye_joy=.16),wide=1.16,belly=.030,arms=5,leg=.83,top=dict(kind='work',vest=(.250,.275,.235),plaid=((.56,.52,.45),(.36,.24,.20),(.22,.17,.15))),notie=1,
    sleeve=dict(plaid=((.56,.52,.45),(.36,.24,.20),(.22,.17,.15)),src='HM'),bottom=(.235,.215,.185),shoe=dict(col=(.13,.12,.11),sole=(.07,.07,.07)),keys=1,anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'mom':dict(ko='엄마',tall=1.57,old=.72,face='HF',body='HF',wig='HF',cut='bun',skin=(.890,.750,.690),hair=(.150,.115,.100),gray=.18,grayk=.45,iris=(.42,.28,.20),hl=.7,
    eye=(.88,.74),jaw=1.07,long=1.03,blush=.20,lip=.5,mood=dict(smile=.7,brow_sad=.35,eye_joy=.12),wide=1.13,arms=13,leg=.93,top=dict(kind='dress',knit=(.52,.33,.36),skirt=(.23,.22,.27),flower=(.62,.50,.46)),apron=(.80,.75,.62),slipper=(.55,.32,.34),sock=(.50,.45,.42),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 'clerk':dict(ko='편의점 점원',tall=1.64,face='SB',body='SB',wig='SN',skin=(.905,.775,.725),hair=(.255,.165,.115),iris=(.50,.34,.24),
    eye=(.92,.88),jaw=1.02,long=1.02,blush=.16,top=dict(kind='store',shirt=(.86,.86,.84),vest=(.10,.36,.23),band=(.90,.50,.13)),notie=1,sleeve=dict(src='HF',col=(.86,.86,.84)),legs='HM',bottom=(.19,.19,.21),
    shoe=dict(col=(.85,.85,.83),sole=(.75,.75,.73),stripe=(.3,.3,.32)),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 'han':dict(ko='이한',tall=1.72,man=1,face='SF',body='SF',wig='SF',flip=1,skin=(.915,.785,.735),hair=(.130,.092,.078),iris=(.56,.37,.26),
    eye=(.98,.98),jaw=.98,long=1.0,blush=.12,mood=dict(smile=.35,brow_sad=.3),top=dict(kind='knit',shirt=(.88,.88,.86),vest=(.17,.19,.27)),tie=(.34,.12,.14),sleeve=dict(src='HM',col=(.88,.88,.86)),bottom=(.27,.28,.31),shoe=dict(col=(.88,.88,.86),sole=(.78,.78,.76),stripe=(.2,.25,.42)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 # 가족사진 속 두 사람. 아빠의 얼굴은 집주인이 쓰고 있는 얼굴이기도 하다
 'dad':dict(ko='아빠',tall=1.74,man=1,old=.55,face='SF',body='SF',wig='SF',gray=.10,skin=(.870,.715,.640),hair=(.115,.095,.085),iris=(.40,.28,.20),hl=.8,
    eye=(.90,.80),jaw=1.09,long=1.03,blush=.16,browk=1.6,lip=.4,mood=dict(smile=1.15,eye_joy=.36,brow_up=.3),wide=1.06,top=dict(kind='shirt',shirt=(.80,.83,.86),vest=(.46,.60,.70)),notie=1,
    bottom=(.62,.56,.44),shoe=dict(col=(.35,.28,.22),sole=(.2,.17,.14)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'kid':dict(ko='어린 나',tall=1.12,headk=1.42,face='SB',body='HM',wig='VV',nobun=1,skin=(.915,.785,.725),hair=(.150,.105,.085),iris=(.48,.32,.22),
    eye=(1.06,1.06),jaw=1.05,long=.96,blush=.30,mood=dict(smile=1.1,eye_joy=.22),top=dict(kind='hood',col=(.72,.27,.22),print=(.90,.84,.70)),bottom=(.25,.33,.45),jean=1,
    shoe=dict(col=(.90,.86,.55),sole=(.86,.86,.84),stripe=(.25,.4,.65)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 # 이설: 확정한 초아 모델에 슬리퍼만 신긴다. se_isul.py가 따로 만든다
 'isul':dict(ko='이설',slipper=(.60,.41,.45),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 # 집주인: 옷과 얼굴을 모두 남에게서 가져왔다. se_lord.py가 따로 만든다
 'lord':dict(ko='집주인',tall=2.30,man=1,skin=(.60,.575,.545),arms=6,lean=dict(C_Spine=9,C_Chest=17,C_UpperChest=26,C_Neck=34,C_Head=16,L_Shoulder=18,R_Shoulder=18,L_LowerArm=6,R_LowerArm=6),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
}

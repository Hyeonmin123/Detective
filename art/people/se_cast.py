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
 # ---------- 나중에 더한 사람들. 옷은 후드티 견본(HM)에서 모자를 떼고 새로 칠했다. lite=1이면 무늬를 반으로 줄인다 ----------
 # 새 세입자: 막 이사 온 사람. 베이지 반코트, 목도리, 어깨 가방
 'new':dict(ko='새 세입자',tall=1.65,face='SB',body='HM',wig='SB',skin=(.900,.770,.715),hair=(.165,.118,.092),iris=(.44,.30,.22),hl=.7,
    eye=(.88,.80),jaw=1.05,long=1.05,blush=.14,lip=.5,mood=dict(brow_sad=.35,brow_up=.15),nohood=1,inner=(.80,.77,.71),top=dict(kind='coat',col=(.66,.55,.41),inner=(.88,.86,.81),btn=(.25,.19,.14)),coat=.60,scarf=(.42,.16,.17),bag=dict(kind='shoulder',col=(.23,.17,.13)),
    bottom=(.22,.27,.36),jean=1,shoe=dict(col=(.82,.79,.72),sole=(.86,.84,.80),stripe=(.62,.56,.46)),slim_arm=.90,anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 # 전등 든 사람: 지하를 뒤지고 다닌 다른 세입자. 남색 바람막이, 비니, 배낭
 'seek':dict(ko='전등 든 사람',tall=1.77,man=1,face='SF',body='HM',wig='SF',grow='flatboy',skin=(.875,.745,.685),hair=(.110,.090,.082),iris=(.36,.28,.22),hl=.55,
    eye=(.88,.78),jaw=1.08,long=1.06,tired=1,browk=1.5,stubble=.38,lip=.4,mood=dict(brow_sad=.5,brow_up=.2,mouth_down=.25),nohood=1,collar=(.13,.16,.22),inner=(.15,.18,.25),top=dict(kind='track',col=(.16,.20,.28),side=(.72,.42,.14),zip=(.62,.60,.54)),hat=dict(kind='beanie',col=(.30,.27,.24)),bag=dict(kind='back',col=(.27,.29,.22)),
    bottom=(.23,.22,.19),shoe=dict(col=(.30,.26,.21),sole=(.12,.11,.10),stripe=(.55,.36,.16)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 # 문 씨의 아내: 뒤로 낮게 묶은 긴 머리, 연둣빛 도는 스웨터와 긴 치마
 'wife':dict(ko='문 씨의 아내',tall=1.62,arms=13,face='HF',body='HF',wig='HF',cut='tail',skin=(.905,.785,.735),hair=(.215,.150,.115),iris=(.46,.32,.23),hl=.8,
    eye=(.90,.82),jaw=1.01,long=1.04,blush=.18,lip=.5,mood=dict(smile=.75,eye_joy=.14),leg=.96,top=dict(kind='dress',knit=(.76,.70,.60),skirt=(.36,.30,.33),flower=(.36,.30,.33)),slipper=(.70,.62,.52),sock=(.80,.78,.72),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 # 문 씨의 딸: 양갈래 머리, 노란 가디건
 'girl':dict(ko='문 씨의 딸',tall=1.14,headk=1.42,neck=.030,leg=.86,face='HF',body='HM',wig='HF',cut='twin',skin=(.920,.795,.740),hair=(.205,.145,.110),iris=(.48,.33,.23),
    eye=(1.04,1.04),jaw=1.05,long=.96,blush=.32,mood=dict(smile=1.0,eye_joy=.18),nohood=1,inner=(.93,.91,.86),top=dict(kind='cardi',col=(.86,.68,.26),inner=(.93,.91,.86),btn=(.95,.93,.88)),slim_arm=.92,bottom=(.45,.33,.36),
    shoe=dict(col=(.86,.52,.52),sole=(.90,.88,.86),stripe=(.95,.93,.9)),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 # 여기부터 골목과 아래층에 선 이웃들
 'halme':dict(ko='할머니',tall=1.47,old=1.35,lite=1,face='HF',body='HM',wig='SF',grow='perm',skin=(.835,.690,.615),hair=(.44,.425,.41),gray=.2,iris=(.34,.26,.21),hl=.5,
    eye=(.80,.56),jaw=1.10,long=1.05,blush=.12,lip=.3,mood=dict(brow_sad=.6,mouth_down=.35),wide=1.13,arms=6,leg=.86,nohood=1,collar=(.55,.40,.44),inner=(.55,.42,.46),top=dict(kind='quilt',col=(.40,.20,.25),knit=(.56,.48,.49),flower=((.80,.62,.30),(.80,.50,.55),(.56,.62,.46))),bottom=(.30,.24,.34),bottom_flower=(.66,.52,.60),
    shoe=dict(col=(.42,.32,.36),sole=(.75,.72,.70)),lean=dict(C_Spine=13,C_Chest=27,C_UpperChest=37,C_Neck=28,C_Head=6,L_Shoulder=16,R_Shoulder=16),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 'harab':dict(ko='할아버지',tall=1.65,man=1,old=1.35,lite=1,face='SF',body='SF',wig='SF',grow='buzz',skin=(.820,.670,.590),hair=(.70,.69,.67),gray=.1,brow=(.62,.61,.59),iris=(.32,.26,.22),hl=.5,
    eye=(.82,.58),jaw=1.07,long=1.08,stubble=.12,browk=1.6,lip=.35,mood=dict(brow_sad=.5,mouth_down=.4),wide=1.05,arms=4,leg=.92,top=dict(kind='knit',shirt=(.74,.71,.63),vest=(.40,.33,.25)),notie=1,sleeve=dict(src='HM',col=(.74,.71,.63)),hat=dict(kind='fedora',col=(.36,.31,.25),band=(.16,.13,.11)),
    bottom=(.36,.33,.28),shoe=dict(col=(.20,.15,.11),sole=(.08,.07,.06)),lean=dict(C_Spine=4,C_Chest=9,C_UpperChest=14,C_Neck=14,C_Head=4,L_Shoulder=9,R_Shoulder=9),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'ajeo':dict(ko='아저씨',tall=1.71,man=1,old=.9,lite=1,face='HM',body='HM',wig='SF',grow='buzz',skin=(.815,.650,.565),hair=(.135,.125,.120),gray=.12,iris=(.32,.24,.19),hl=.55,
    eye=(.82,.66),jaw=1.17,long=1.02,blush=.16,stubble=.46,browk=1.9,lip=.4,mood=dict(mouth_down=.3),wide=1.17,belly=.042,arms=7,leg=.88,nohood=1,collar=(.42,.43,.45),inner=(.42,.43,.45),top=dict(kind='track',col=(.46,.47,.49),side=(.20,.22,.30),zip=(.70,.70,.70)),
    bottom=(.42,.43,.45),bottom_side=(.20,.22,.30),shoe=dict(col=(.22,.28,.38),sole=(.80,.80,.78)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'ajum':dict(ko='아주머니',tall=1.58,old=.85,lite=1,face='HF',body='HF',wig='SF',grow='perm',skin=(.880,.735,.665),hair=(.170,.115,.090),iris=(.38,.27,.20),hl=.6,
    eye=(.86,.68),jaw=1.13,long=1.01,blush=.22,lip=.7,browk=1.5,mood=dict(mouth_down=.25),wide=1.19,arms=14,leg=.92,top=dict(kind='dress',knit=(.33,.27,.37),skirt=(.33,.27,.37),flower=(.86,.66,.34),bloom=((.74,.58,.40),(.70,.46,.48),(.62,.62,.50))),slipper=(.36,.42,.56),sock=(.62,.52,.48),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 'chung':dict(ko='청년',tall=1.78,man=1,lite=1,face='SF',body='HM',wig='HM',flip=1,skin=(.895,.755,.700),hair=(.095,.080,.076),iris=(.40,.30,.24),hl=.6,
    eye=(.92,.84),jaw=1.02,long=1.03,tired=1,browk=1.2,lip=.3,mood=dict(mouth_down=.2),nohood=1,collar=(.10,.10,.11),inner=(.11,.11,.12),top=dict(kind='track',col=(.13,.13,.14),side=(.86,.86,.84),zip=(.80,.80,.80)),bottom=(.13,.13,.14),bottom_side=(.86,.86,.84),
    shoe=dict(col=(.88,.88,.86),sole=(.70,.70,.68),stripe=(.12,.12,.13)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'worker':dict(ko='택배 기사',tall=1.75,man=1,old=.3,lite=1,face='HM',body='SF',wig='SF',grow='buzz',skin=(.835,.680,.600),hair=(.125,.105,.098),iris=(.36,.26,.20),hl=.55,
    eye=(.87,.76),jaw=1.10,long=1.04,stubble=.30,browk=1.7,lip=.4,mood=dict(mouth_down=.2),wide=1.05,top=dict(kind='courier',vest=(.14,.20,.36),shirt=(.60,.62,.66),band=(.88,.76,.22)),notie=1,sleeve=dict(src='HM',col=(.60,.62,.66)),hat=dict(kind='cap',col=(.14,.20,.36),mark=(.88,.76,.22)),
    bottom=(.20,.20,.22),shoe=dict(col=(.20,.20,.22),sole=(.55,.52,.46),stripe=(.72,.42,.16)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'boy':dict(ko='남자아이',tall=1.20,headk=1.38,neck=.030,leg=.86,lite=1,face='HM',body='HM',wig='HM',skin=(.895,.755,.690),hair=(.120,.092,.080),iris=(.42,.29,.21),
    eye=(1.04,1.02),jaw=1.05,long=.95,blush=.26,mood=dict(),nohood=1,inner=(.20,.33,.47),top=dict(kind='stripe',col=(.88,.86,.80),line=(.22,.36,.52)),slim_arm=.92,bag=dict(kind='school',col=(.62,.18,.16)),bottom=(.30,.28,.24),
    shoe=dict(col=(.26,.40,.62),sole=(.90,.90,.88),stripe=(.95,.95,.93)),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
 'girl2':dict(ko='여자아이',tall=1.08,headk=1.44,neck=.030,leg=.86,lite=1,face='SB',body='HM',wig='VV',nobun=1,skin=(.915,.785,.730),hair=(.125,.090,.078),iris=(.42,.29,.21),
    eye=(1.05,1.04),jaw=1.04,long=.95,blush=.30,mood=dict(),nohood=1,inner=(.92,.90,.86),top=dict(kind='cardi',col=(.78,.50,.56),inner=(.92,.90,.86),btn=(.92,.88,.82)),slim_arm=.92,bottom=(.36,.40,.52),jean=1,
    shoe=dict(col=(.90,.88,.84),sole=(.88,.86,.84),stripe=(.80,.46,.52)),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 # 내 손: 1인칭으로 볼 때 보이는 두 팔. se_hand.py가 따로 만든다. 살빛은 어린 나와 같다
 'me':dict(ko='내 손',man=1,face='HM',body='HM',wig='HM',skin=(.905,.770,.710),hair=(.150,.105,.085),iris=(.48,.32,.22),nohood=1,inner=(.40,.41,.45),top=dict(kind='cardi',col=(.36,.38,.44),inner=(.40,.41,.45),btn=(.25,.26,.30)),bottom=(.25,.26,.30),
    shoe=dict(col=(.5,.5,.5),sole=(.5,.5,.5)),anim=()),
 # 이설: 확정한 초아 모델에 슬리퍼만 신긴다. se_isul.py가 따로 만든다
 'isul':dict(ko='이설',slipper=(.60,.41,.45),anim=('f_walk_slow_01','f_idle_neutral_01','f_sit_chair_idle_neutral_01')),
 # 집주인: 옷과 얼굴을 모두 남에게서 가져왔다. se_lord.py가 따로 만든다
 'lord':dict(ko='집주인',tall=2.30,man=1,skin=(.60,.575,.545),arms=6,lean=dict(C_Spine=9,C_Chest=17,C_UpperChest=26,C_Neck=34,C_Head=16,L_Shoulder=18,R_Shoulder=18,L_LowerArm=6,R_LowerArm=6),anim=('m_walk_slow_01','m_idle_neutral_01','m_sit_chair_idle_neutral_01')),
}

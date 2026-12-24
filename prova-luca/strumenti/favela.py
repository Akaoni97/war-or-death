"""Oggetti della mappa Favela. Uso, da prova-luca/strumenti: python favela.py [nome ...], poi bin2res.gd come per props.py.
Come props_uffici.py: ogni parte e un guscio staccato, cosi Ripari li smonta e li fa cadere uno per uno."""
import sys,os
os.makedirs("out",exist_ok=True)
from sdf import *
from props import L,STEEL,DARK,WD2,CARD
P={}
def prop(n,tris):
    def d(f): P[n]=(f,tris);return f
    return d
LEGNO=(.44,.30,.17);LEGNO2=(.33,.21,.12);BLU=(.07,.27,.52);LAM=(.46,.48,.48);RUG=(.40,.17,.07);CEM=(.46,.44,.41);NERO=(.07,.07,.075);GOMMA=(.085,.08,.08);MATT=(.52,.22,.11);BIANCO=(.72,.71,.66)
@prop('serbatoio',3600)
def _(s):   # la cisterna blu dell'acqua, su mattoni
    s.a(U(*[box((x,.05,z),(.12,.05,.075),.006) for x in(-.22,.22) for z in(-.22,.22)]),MATT,.95)
    s.a(box((0,.115,0),(.38,.016,.38),.004),LEGNO2,.9)
    s.a(U(cone((0,.13,0),(0,.74,0),.31,.375),*[tor((0,y,0),(0,1,0),r,.016) for y,r in((.30,.332),(.46,.350),(.62,.366))]),BLU,.42,0,w=.5)
    s.a(U(cyl((0,.74,0),(0,.775,0),.40,.012),cone((0,.77,0),(0,.86,0),.37,.13),cyl((0,.85,0),(0,.885,0),.12,.012)),(.09,.33,.60),.42,0,w=.5)
    s.a(U(cap((.35,.20,.05),(.44,.20,.05),.020),cap((.44,.20,.05),(.44,.0,.05),.020),cap((-.30,.66,-.15),(-.45,.66,-.20),.016),cap((-.45,.66,-.20),(-.45,0,-.20),.016)),(.62,.60,.54),.6)
@prop('bancarella',6400)
def _(s):   # banco del mercato, due caselle lungo X, davanti verso +Z
    rs=np.random.RandomState(5)
    for i in range(3): s.a(box((0,.12+.135*i,.26),(.93,.060,.014),.005),tuple(np.array([(.10,.36,.33),(.62,.44,.14),(.52,.16,.10)][i])*(.9+.2*rs.rand())),.85,w=.9)
    for x in(-.9,.9): s.a(box((x,.22,-.02),(.014,.22,.27),.005),LEGNO2,.85)
    s.a(box((0,.455,0),(.96,.018,.31),.006),LEGNO,.8)
    s.a(U(*[cap((x,0,z),(x,h,z),.022) for x in(-.92,.92) for z,h in((-.30,1.18),(.30,1.02))]),LEGNO2,.9)
    frutta=[((.80,.36,.04),.045),((.70,.10,.06),.042),((.22,.42,.08),.050),((.82,.66,.10),.040)]
    for k,x in enumerate((-.69,-.23,.23,.69)):
        s.a(cut(box((x,.525,.04),(.205,.055,.225),.006),box((x,.56,.04),(.188,.060,.208),.004)),tuple(np.array(LEGNO)*(.85+.3*rs.rand())),.9)
        c,r=frutta[k]
        for q in range(3):
            s.a(U(*[ell((x-.13+.088*(i%4)+rs.uniform(-.01,.01),.545+.03*((i+q)%2)+.012*rs.rand(),-.13+.105*(i//4)+.035*q),(r,r,r)) for i in range(q,16,3)]),tuple(np.array(c)*(.85+.3*rs.rand())),.55,h=.011)
    for k in range(6): s.a(box((-.80+.32*k,1.135,0),(.158,.007,.42),.003,rot(-9.5)),((.62,.60,.54) if k%2 else (.55,.12,.08)),.9,h=.012,w=.7)
    s.a(U(*[ell((.45+.05*i,.88-.02*(i%2),-.2),(.026,.10,.026)) for i in range(4)]),(.72,.56,.10),.7);s.a(cap((.52,.96,-.2),(.52,1.12,-.2),.006),DARK,.6)
@prop('moto',7000)
def _(s):   # motorino di chi porta la roba, sul cavalletto, lungo Z
    for z in(-.37,.37):
        s.a(cut(cyl((-.045,.17,z),(.045,.17,z),.17,.03),cyl((-.1,.17,z),(.1,.17,z),.115)),GOMMA,.9)
        s.a(U(cyl((-.02,.17,z),(.02,.17,z),.035),*[cap((0,.17,z),(0,.17+.12*np.sin(a),z+.12*np.cos(a)),.010) for a in np.arange(6)*1.0472]),STEEL,.35,.7)
    s.a(U(cap((0,.20,-.10),(0,.42,.20),.026),cap((0,.42,.20),(0,.40,-.28),.022),cap((0,.20,-.10),(0,.17,-.37),.022),cap((0,.20,-.10),(0,.38,-.26),.020)),DARK,.5,.4)
    s.a(U(cap((-.045,.17,.37),(-.045,.50,.24),.016),cap((.045,.17,.37),(.045,.50,.24),.016),cap((-.23,.60,.17),(.23,.60,.17),.014),cap((0,.48,.24),(0,.60,.18),.02)),STEEL,.35,.7,w=.8)
    s.a(ell((0,.465,.06),(.095,.085,.17)),(.60,.08,.05),.28,.1,w=.8);s.a(ell((0,.455,-.20),(.10,.045,.20)),NERO,.7)
    s.a(box((0,.23,.0),(.085,.085,.10),.03),(.42,.43,.44),.45,.5);s.a(U(cap((.09,.17,.02),(.10,.17,-.42),.028)),STEEL,.3,.8)
    s.a(U(ell((0,.52,.30),(.065,.065,.05))),STEEL,.3,.7);s.a(ell((0,.52,.335),(.05,.05,.022)),(.85,.82,.62),.2)
    s.a(box((0,.62,-.34),(.155,.135,.145),.02),(.72,.30,.05),.6,w=.6);s.a(box((0,.765,-.34),(.165,.018,.155),.01),(.55,.20,.04),.6);s.a(U(cap((0,.42,-.30),(0,.50,-.34),.03)),DARK,.5)
    s.a(U(cap((-.05,.20,-.05),(-.20,.0,-.02),.012)),STEEL,.4,.6);s.a(U(cap((-.24,.60,.16),(-.16,.60,.17),.022),cap((.24,.60,.16),(.16,.60,.17),.022)),NERO,.8)
@prop('mattoni',5200)
def _(s):   # bancale di forati, mezzo usato
    rs=np.random.RandomState(9)
    s.a(U(*[box((0,.035,z),(.42,.035,.05),.004) for z in(-.34,0,.34)],*[box((x,.085,0),(.055,.012,.42),.003) for x in(-.36,-.18,0,.18,.36)]),LEGNO2,.95)
    for y in range(5):
        for i in range(4):
            if y==4 and i>1: continue
            if y==3 and i==3: continue
            x=-.30+.20*i;q=rs.uniform(-.012,.012)
            s.a(cut(U(*[box((x+q,.155+.125*y,z),(.092,.057,.185),.006) for z in(-.20,.20)]),*[box((x+q+dx,.155+.125*y+dy,.30),(.030,.018,.12),.002) for dx in(-.042,.042) for dy in(-.026,.026)]),tuple(np.array(MATT)*rs.uniform(.82,1.2)),.95,w=.5)
    for k in range(4): s.a(box((.18+.14*(k%2)+rs.uniform(-.02,.02),.045,.42+.05*k-.04),(.085,.045,.05),.006,rot(0,rs.uniform(-50,50))),tuple(np.array(MATT)*rs.uniform(.8,1.1)),.95)
@prop('gomme',4200)
def _(s):
    rs=np.random.RandomState(3)
    def ruota(x,y,z,r=.225,t=None):
        s.a(cut(cyl((x,y,z),(x,y+.155,z),r,.045),cyl((x,y-.1,z),(x,y+.3,z),r*.60)),tuple(np.array(GOMMA)*rs.uniform(.8,1.5)) if t is None else t,.92,w=.4)
    for i in range(4): ruota(-.20+rs.uniform(-.02,.02),.0+.158*i,-.19+rs.uniform(-.02,.02))
    for i in range(3): ruota(.235+rs.uniform(-.02,.02),.0+.158*i,.02+rs.uniform(-.02,.02),t=(.62,.60,.55) if i==1 else None)
    for i in range(2): ruota(-.16+rs.uniform(-.02,.02),.158*i,.265,.20,t=(.55,.10,.07) if i==0 else None)
@prop('frigo_rotto',3000)
def _(s):   # frigorifero buttato, con la porta aperta
    s.a(cut(box((0,.60,-.05),(.32,.58,.29),.03),box((0,.60,.10),(.27,.52,.26),.01)),BIANCO,.45,.1,w=.8);s.a(U(*[box((0,.35+.24*i,.0),(.265,.008,.20),.002) for i in range(3)]),STEEL,.4,.5)
    s.a(box((-.36,.60,.38),(.025,.57,.27),.02,rot(0,-16)),BIANCO,.45,.1,w=.8);s.a(box((-.40,.72,.56),(.014,.14,.014),.006,rot(0,-16)),STEEL,.3,.7);s.a(box((.02,.10,.02),(.24,.05,.17),.02),RUG,.95)
@prop('bombole',3600)
def _(s):   # bombole del gas in fila, vuote: non scoppiano
    for i,(x,z,c) in enumerate(((-.27,-.16,(.10,.24,.42)),(.03,-.20,(.10,.24,.42)),(.31,-.10,(.36,.38,.39)),(-.13,.16,(.36,.38,.39)),(.18,.19,(.10,.24,.42)))):
        s.a(U(cyl((x,.05,z),(x,.50,z),.140,.05)),c,.4,.4,w=.8);s.a(U(cut(cyl((x,.0,z),(x,.07,z),.115,.005),cyl((x,-.1,z),(x,.2,z),.10)),cut(cyl((x,.50,z),(x,.62,z),.085,.006),cyl((x,.4,z),(x,.7,z),.070),box((x,.60,z+.09),(.05,.05,.05)))),tuple(np.array(c)*.8),.5,.4);s.a(cyl((x,.49,z),(x,.57,z),.022),(.60,.44,.16),.35,.7)
@prop('fusca',9000)
def _(s):   # maggiolino bruciato dal sole: due caselle lungo X, muso a +X
    C=(.60,.50,.28);z0=.41
    corpo=U(ell((.0,.36,0),(.92,.20,.37)),ell((-.10,.56,0),(.52,.30,.335)),box((0,.27,0),(.66,.10,.36),.06))
    fin=[box((.10,.63,0),(.20,.105,.6),.03),box((-.30,.62,0),(.14,.095,.6),.03),box((.40,.66,0),(.13,.10,.26),.03,rot(0,0,-28)),box((-.60,.62,0),(.13,.07,.20),.03,rot(0,0,32))]
    ar=[cyl((x,.20,-.6),(x,.20,.6),.205) for x in(-.55,.56)]
    s.a(cut(corpo,*fin,*ar,box((0,.0,0),(1.2,.13,.6))),C,.40,.2,w=1.)
    s.a(ell((-.10,.55,0),(.485,.265,.300)),(.05,.06,.07),.12,.1)
    for x in(-.55,.56):
        for z in(-1,1): s.a(cut(U(ell((x,.27,z*.37),(.27,.17,.105))),cyl((x,.18,-.6),(x,.18,.6),.185)),tuple(np.array(C)*(.8 if x<0 else 1.05)),.42,.2,w=1.)
    for x in(-.55,.56):
        for z in(-1,1): s.a(cut(cyl((x,.165,z*.31),(x,.165,z*.43),.165,.03),cyl((x,.165,z*.42),(x,.165,z*.6),.085)),GOMMA,.9);s.a(ell((x,.165,z*.40),(.085,.085,.03)),STEEL,.3,.7)
    s.a(U(cap((.93,.23,-.33),(.93,.23,.33),.024),cap((-.93,.24,-.33),(-.93,.24,.33),.024)),STEEL,.3,.8,w=1.);s.a(U(*[ell((.80,.38,z),(.04,.062,.062)) for z in(-.29,.29)]),(.80,.78,.66),.2)
    s.a(U(cap((-.62,.90,.24),(.38,.90,.24),.012),cap((-.62,.90,-.24),(.38,.90,-.24),.012),*[cap((x,.90,-.27),(x,.90,.27),.010) for x in(-.55,-.2,.12,.34)],*[cap((x,.80,z),(x,.90,z),.010) for x in(-.4,.2) for z in(-.24,.24)]),DARK,.5,.5)
    s.a(box((-.24,.985,0),(.24,.075,.19),.012,rot(0,7)),CARD,.9);s.a(box((.16,.965,.02),(.13,.055,.17),.03,rot(0,-10)),(.30,.10,.09),.9)
if __name__=='__main__':
    for n,(f,t) in P.items():
        if len(sys.argv)>1 and n not in sys.argv[1:]: continue
        s=L();f(s);build(s,{'m':t},1.,'p_'+n,out=os.environ.get('FUORI','out'))

"""Oggetti della mappa Trincee. Uso, da prova-luca/strumenti: python trincee.py [nome ...], poi bin2res.gd come per props.py.
Come favela.py: ogni parte e un guscio staccato, cosi Ripari li smonta e li fa cadere uno per uno."""
import sys,os
os.makedirs("out",exist_ok=True)
from sdf import *
from props import L,STEEL,DARK
P={}
def prop(n,tris):
    def d(f): P[n]=(f,tris);return f
    return d
LEGNO=(.36,.27,.18);LEGNO2=(.25,.18,.12);NEVE=(.74,.78,.83);ROCCIA=(.285,.285,.295);ROCCIA2=(.235,.235,.25);VERDE=(.24,.27,.17);RUG=(.34,.16,.08);FERRO=(.22,.22,.23);GOMMA=(.085,.08,.08);TELA=(.33,.30,.21);OTT=(.62,.46,.17);CARB=(.075,.068,.062)
def sasso(c,r,rs,n=3): return U(*[box((c[0]+rs.uniform(-.18,.18)*r,c[1]+rs.uniform(-.10,.14)*r,c[2]+rs.uniform(-.18,.18)*r),(r*rs.uniform(.55,.8),r*rs.uniform(.45,.75),r*rs.uniform(.55,.8)),r*.10,rot(rs.uniform(-28,28),rs.uniform(0,90),rs.uniform(-28,28))) for _ in range(n)])
@prop('masso',3600)
def _(s):   # masso con la neve sopra: la stessa pietra, un dito piu su
    rs=np.random.RandomState(4)
    for c,r,t,n,y in(((-.04,.30,-.02),.44,ROCCIA,4,.61),((.28,.13,.26),.19,ROCCIA2,3,.24),((-.32,.10,.30),.14,ROCCIA,3,.17),((.33,.10,-.28),.13,ROCCIA2,3,.16)):
        q=sasso(c,r,rs,n);s.a(q,t,.95,h=.013,w=.8)
        if n==4: s.a(cut(xf(q,t=(0,.028,0)),box((c[0],y-.5,c[2]),(.8,.5,.8))),(.56,.60,.65),.9,h=.013)
@prop('frisia',3000)
def _(s):   # riccio ceco: tre travi di ferro saldate, arrugginite
    r=np.random.RandomState(2)
    for k,(a,b) in enumerate((((-.38,.0,-.22),(.38,.86,.22)),((.36,.0,-.30),(-.30,.84,.30)),((.02,.02,.46),(-.02,.84,-.42)))):
        a=np.array(a);b=np.array(b);d=(b-a)/np.linalg.norm(b-a);u=np.cross(d,(0,1,0));u/=np.linalg.norm(u);v=np.cross(d,u)
        for q in(-.055,.055): s.a(U(*[cap(tuple(a+v*q+u*z),tuple(b+v*q+u*z),.013) for z in(-.034,0,.034)]),tuple(np.array(RUG)*r.uniform(.8,1.25)),.75,.4,w=.9)
        s.a(U(*[cap(tuple(a+v*z),tuple(b+v*z),.011) for z in(-.035,0,.035)]),FERRO,.6,.5,w=.9)
    s.a(box((0,.43,0),(.10,.10,.012),.004,rot(0,20)),FERRO,.6,.5)
    s.a(U(*[tor((.0+.10*i-.22,.28+.05*(i%2),.16-.05*i),(np.cos(i),.3,np.sin(i)),.13,.006) for i in range(5)]),FERRO,.5,.6)
@prop('munizioni',5200)
def _(s):   # casse di granate, una aperta, coi bossoli accanto
    rs=np.random.RandomState(6)
    def cassa(x,y,z,g,aperta=False):
        R=rot(0,g);t=tuple(np.array(VERDE)*rs.uniform(.85,1.2));c=box((x,y,z),(.37,.115,.19),.006,R)
        s.a(cut(c,box((x,y+.06,z),(.345,.10,.165),.003,R)) if aperta else c,t,.8,w=.9)
        co,se=np.cos(np.radians(g)),np.sin(np.radians(g))
        for d in(-.24,.24): s.a(box((x+d*co,y,z-d*se),(.022,.120,.197),.003,R),LEGNO2,.85)
        s.a(U(*[box((x+d*co,y+.02,z-d*se),(.010,.022,.045),.004,R) for d in(-.385,.385)]),STEEL,.4,.7)
        return R
    cassa(-.02,.118,-.20,4);cassa(.0,.118,.24,-5);cassa(.03,.352,-.17,-7);cassa(-.03,.352,.23,3,True)
    for i in range(4): s.a(U(cyl((-.32+.16*i,.40,.14),(-.32+.16*i,.40,.30),.055),cone((-.32+.16*i,.40,.30),(-.32+.16*i,.40,.375),.055,.012)),OTT if i%2 else (.30,.31,.24),.35,.7)
    s.a(box((-.08,.62,-.20),(.30,.016,.18),.004,rot(6,12,3)),VERDE,.8,w=.9);s.a(U(*[ell((-.14+.17*i,.645,-.22),(.13,.030,.12)) for i in range(2)]),NEVE,.9)
    for i in range(3): s.a(cut(cyl((.40,.0,-.05+.11*i),(.40,.26-.05*i,-.05+.11*i),.042),cyl((.40,.03,-.05+.11*i),(.40,.4,-.05+.11*i),.035)),OTT,.3,.8)
@prop('cannone',11000)
def _(s):   # cannone da campagna: due caselle lungo X, bocca a +X
    for z in(-.36,.36):
        s.a(cut(cyl((.05,.30,z-.045),(.05,.30,z+.045),.30,.02),cyl((.05,.30,z-.2),(.05,.30,z+.2),.245)),GOMMA,.9);s.a(cut(cyl((.05,.30,z-.035),(.05,.30,z+.035),.25,.008),cyl((.05,.30,z-.2),(.05,.30,z+.2),.215)),VERDE,.6,.3)
        s.a(U(*[cap((.05,.30,z),(.05+.225*np.cos(a),.30+.225*np.sin(a),z),.015) for a in np.arange(10)*.6283]),LEGNO2,.8);s.a(cyl((.05,.30,z-.07),(.05,.30,z+.07),.055,.01),FERRO,.4,.6)
    s.a(cap((.05,.30,-.34),(.05,.30,.34),.035),FERRO,.5,.5)
    for q in(-1,1): s.a(U(cap((.02,.30,.10*q),(-.92,.07,.30*q),.042),box((-.94,.09,.31*q),(.045,.09,.055),.008,rot(0,-12*q))),VERDE,.6,.3,w=.9)
    s.a(U(cap((-.30,.60,0),(.92,.74,0),.050),cyl((.84,.731,0),(.96,.745,0),.070,.01),cap((-.05,.63,0),(.42,.685,0),.068)),VERDE,.5,.4,w=.9)
    s.a(U(cap((-.18,.70,0),(.50,.78,0),.034),cap((-.14,.545,0),(.40,.605,0),.034)),(.19,.21,.14),.5,.4);s.a(box((-.33,.595,0),(.085,.075,.075),.012,rot(0,0,6)),STEEL,.35,.7)
    s.a(cut(box((.20,.60,0),(.014,.285,.44),.004,rot(0,0,-8)),box((.2,.69,0),(.1,.09,.085)),box((.22,.92,0),(.1,.10,.14))),VERDE,.55,.4,w=1.)
    s.a(U(*[box((.225,.45+.0*i,-.34+.17*i),(.010,.10,.012),.003,rot(0,0,-8)) for i in range(5)]),(.18,.20,.13),.5,.4)
    s.a(U(tor((-.12,.52,.17),(0,.2,1),.085,.012),cap((-.12,.52,.05),(-.12,.52,.17),.012),tor((-.05,.42,-.17),(0,.2,1),.07,.011),cap((-.05,.42,-.05),(-.05,.42,-.17),.012)),STEEL,.4,.7)
    s.a(box((0,.42,0),(.15,.12,.11),.02),(.19,.21,.14),.6,.3)
    s.a(U(*[cyl((-.58+.10*i,.045,-.02),(-.50+.10*i,.045,.10),.035) for i in range(3)]),OTT,.3,.8)
@prop('carretto',6400)
def _(s):   # carro di legno rovesciato su un fianco: due caselle lungo X
    rs=np.random.RandomState(8);R=rot(-24,0,3)
    for i in range(5): s.a(box((0,.36+.085*(i-2),-.10+.165*(i-2)),(.80,.016,.078),.004,R),tuple(np.array(LEGNO)*rs.uniform(.75,1.25)),.9,w=.9)
    for x in(-.62,0,.62): s.a(box((x,.325,-.09),(.034,.026,.44),.004,R),LEGNO2,.9)
    for i in range(2): s.a(box((.02,.64+.11*i,.30-.045*i+.03),(.78,.046,.014),.004,R),tuple(np.array(LEGNO)*rs.uniform(.75,1.2)),.9,w=.9)
    def ruota(c,n,r=.30):
        c=np.array(c);n=np.array(n)/np.linalg.norm(n);u=np.cross(n,(0,1,.01));u/=np.linalg.norm(u);v=np.cross(n,u)
        s.a(tor(tuple(c),tuple(n),r,.028),LEGNO2,.85,w=.9);s.a(U(*[cap(tuple(c),tuple(c+r*(u*np.cos(a)+v*np.sin(a))),.014) for a in np.arange(8)*.7854]),LEGNO,.9);s.a(cyl(tuple(c-n*.06),tuple(c+n*.06),.05,.008),FERRO,.5,.5)
    ruota((-.50,.30,-.40),(0,.25,1));ruota((.50,.29,-.40),(0,.25,1));ruota((.62,.055,.36),(.1,1,.1),.26)
    s.a(U(cap((-.80,.36,-.05),(-.98,.03,.12),.026)),LEGNO2,.9)
    for i,(x,g) in enumerate(((-.42,20),(-.02,-14))): s.a(box((x,.13,.33),(.17,.115,.12),.05,rot(0,g)),tuple(np.array(TELA)*(1+.15*i)),.95)
@prop('tronco',4600)
def _(s):   # abete abbattuto da un colpo: due caselle lungo X
    rs=np.random.RandomState(11)
    for i in range(4): s.a(cone((-.90+.42*i,.235-.012*i,.02*(i%2)),(-.47+.42*i,.225-.012*i,.02*((i+1)%2)),.205-.016*i,.190-.016*i),tuple(np.array(LEGNO2)*(rs.uniform(.75,1.1))),.95,w=.8)
    s.a(U(*[cone((.76,.19+.05*np.sin(a),.05*np.cos(a)),(.96,.19+.13*np.sin(a),.12*np.cos(a)),.045,.006) for a in np.arange(7)*.9]),(.52,.38,.22),.9);s.a(cyl((-.915,.235,0),(-.88,.235,0),.175),(.50,.37,.22),.9)
    for i in range(8):
        x=-.62+.19*i;q=1 if i%2 else -1;s.a(U(cone((x,.26,.10*q),(x+.14,.46+.12*rs.rand(),(.30+.1*rs.rand())*q),.030,.010),cap((x+.08,.36,.20*q),(x+.02,.50,.30*q),.010)),tuple(np.array(LEGNO2)*.8),.95)
    s.a(U(ell((-.45,.425,0),(.36,.035,.10)),ell((.32,.385,0),(.30,.032,.09))),NEVE,.9)
@prop('albero',4200)
def _(s):   # tronco bruciato, spezzato in alto: ripara e basta
    rs=np.random.RandomState(12)
    s.a(U(cone((0,0,0),(.02,.62,.01),.20,.145),*[cone((.0,.10,0),(.34*np.cos(a),.0,.34*np.sin(a)),.10,.03) for a in np.arange(6)*1.047+.3]),CARB,.95,h=.014,w=.6)
    s.a(cone((.02,.60,.01),(.0,1.25,.05),.145,.105),tuple(np.array(CARB)*1.25),.95,h=.013,w=.6);s.a(U(*[cone((.03*np.cos(a),1.20,.05+.03*np.sin(a)),(.08*np.cos(a),1.42+.16*rs.rand(),.05+.08*np.sin(a)),.050,.006) for a in np.arange(6)*1.047]),(.30,.21,.13),.95,h=.012)
    s.a(U(cone((.02,.92,.03),(.42,1.18,-.06),.045,.012),cap((.26,1.08,-.02),(.36,1.32,.06),.012),cone((.0,1.05,.03),(-.36,1.30,.16),.040,.010),cone((.01,.70,.0),(-.10,.86,-.32),.035,.010)),CARB,.95,h=.012)
if __name__=='__main__':
    for n,(f,t) in P.items():
        if len(sys.argv)>1 and n not in sys.argv[1:]: continue
        s=L();f(s);build(s,{'m':t},1.,'p_'+n,out=os.environ.get('FUORI','out'))

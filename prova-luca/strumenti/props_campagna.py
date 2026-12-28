"""Modelli della campagna zombie. Uso, da prova-luca/strumenti: python props_campagna.py [nome ...], poi bin2res.gd come per props.py."""
import sys,os
os.makedirs("out",exist_ok=True)
from sdf import *
from props import L,STEEL,DARK
P={}
def prop(n,tris):
    def d(f): P[n]=(f,tris);return f
    return d
@prop('lavatrice',5200)
def _(s):   # lavatrice a gettoni: oblo verso +Z, sportello aperto, panni che escono, asciugatrice sopra
    B=(.56,.60,.61);V=(.07,.11,.14)
    s.a(cut(box((0,.60,-.03),(.40,.575,.33),.025),U(cyl((0,.42,.20),(0,.42,.40),.225),cyl((0,.95,.20),(0,.95,.40),.165))),B,.4,.15,w=.9)
    s.a(box((0,.03,-.03),(.37,.03,.30),.004),DARK,.7);s.a(box((0,.735,.303),(.385,.052,.010),.005),(.10,.26,.42),.45)
    for y,r in((.42,.225),(.95,.165)):
        s.a(cut(cyl((0,y,.285),(0,y,.325),r+.028,.008),cyl((0,y,.25),(0,y,.36),r-.018)),STEEL,.25,.8,w=1.);s.a(cyl((0,y,.02),(0,y,.05),r),V,.3)
    s.a(cut(cyl((0,.95,.315),(0,.95,.335),.155,.008),cyl((0,.95,.28),(0,.95,.40),.120)),STEEL,.25,.8);s.a(cyl((0,.95,.312),(0,.95,.322),.122),(.10,.17,.22),.12)
    R=rot(0,-62);c=np.array((-.25,.42,.32));o=c+np.array((-.225,0,0))@R.T   # lo sportello spalancato a sinistra
    n=np.array((0,0,1.))@R.T;s.a(cut(cyl(tuple(o-n*.015),tuple(o+n*.015),.205,.008),cyl(tuple(o-n*.05),tuple(o+n*.05),.150)),STEEL,.25,.8);s.a(cyl(tuple(o-n*.006),tuple(o+n*.006),.152),(.12,.20,.25),.12)
    rs=np.random.RandomState(9)
    for i,(p,k) in enumerate([((.03,.30,.24),.10),((-.08,.33,.20),.09),((.10,.34,.18),.08),((.02,.25,.37),.075),((.05,.08,.42),.09),((-.06,.05,.45),.075)]): s.a(box(p,(k*1.2,k*.55,k*.8),.035,rot(rs.uniform(-25,25),rs.uniform(-60,60))),[(.46,.16,.14),(.62,.60,.54),(.16,.28,.42)][i%3],.95,0,2)
    s.a(U(*[cyl((x,.735,.310),(x,.735,.330),.024,.004) for x in(-.30,-.22)]),STEEL,.3,.7);s.a(box((.27,.735,.313),(.055,.030,.008),.003),DARK,.5);s.a(box((.02,.735,.313),(.09,.020,.004),.002),(.10,.62,.42),.2,0,5,h=.006)
    s.a(box((0,1.180,-.03),(.385,.012,.315),.006),(.10,.27,.44),.5);s.a(box((-.14,1.25,-.05),(.17,.065,.13),.03),(.60,.46,.16),.8,0,2)   # il piano azzurro, con la cesta dei panni e il detersivo
    for i,(p,k) in enumerate([((-.20,1.32,-.08),.09),((-.08,1.33,-.02),.085),((-.15,1.35,-.04),.07)]): s.a(box(p,(k,k*.5,k*.8),.03,rot(0,40*i)),[(.62,.60,.54),(.46,.16,.14),(.16,.28,.42)][i],.95,0,2)
    s.a(box((.20,1.27,-.06),(.055,.08,.04),.008,rot(0,18)),(.70,.30,.06),.6)
if __name__=='__main__':
    for n,(f,t) in P.items():
        if len(sys.argv)>1 and n not in sys.argv[1:]: continue
        s=L();f(s);build(s,{'m':t},1.,'p_'+n,out=os.environ.get('FUORI','out'))

"""Le difese di Difendi o Muori (tower defense). Uso, da prova-luca/strumenti: python difese.py [nome ...], poi bin2res.gd come per props.py: escono in mappe/modelli/d_*_m.res.
Misure: una casella = 1. Il fronte guarda +Z, dove arriva il nemico. L'origine sta a terra in mezzo alla casella; le parti che girano (_testa, _arma) hanno l'origine sul perno (altezze in DIFESE.md).
Tipo 3 = colore della squadra. Solo modelli: regole e numeri li scelgono Nicholas e Kael."""
import sys,os
os.makedirs("out",exist_ok=True)
from sdf import *
from props import L,STEEL,DARK,WD2,WOOD,RUST,GRN
P={}
def prop(n,tris):
    def d(f): P[n]=(f,tris);return f
    return d
OLIVA=(.24,.27,.16);SABBIA=(.40,.34,.23);NERO=(.08,.085,.095);TERRA=(.20,.155,.11);CENERE=(.055,.05,.047);OTTONE=(.72,.54,.20);GIALLO=(.76,.52,.07);ROSSO=(.62,.08,.05);LAMIERA=(.33,.35,.36)
WOOD=(.33,.24,.15);WD2=(.26,.185,.115)   # legno vecchio, non da mobile
C=lambda c,k:tuple(np.array(c)*k)
def onda(a,k=20,h=.01): return disp(a,lambda p:h*np.sin(p[...,0]*k)*np.sin(p[...,2]*k*1.13+.7),.02)
def terra(s,r,rs,h=.035,buco=0):
    "mucchietto di terra smossa"
    g=onda(ell((0,-.01,0),(r,h,r)),26,.008);s.a(g if not buco else cut(g,cyl((0,-.2,0),(0,.3,0),buco)),TERRA,.98)
    s.a(U(*[box((r*k*np.cos(a),.014,r*k*np.sin(a)),(rs.uniform(.010,.022),.012,rs.uniform(.010,.02)),.005,rot(0,rs.uniform(0,180),rs.uniform(-20,20))) for a,k in zip(rs.uniform(0,6.28,12),rs.uniform(.85,1.12,12))]),C(TERRA,1.35),.98,h=.008)
def lamiera(s,c,h,R,amp=.009):
    "foglio ondulato: tutto il foglio segue l'onda"
    b=box((0,0,0),(h[0],h[1],.0075),.004);f=S(lambda p:b(np.stack([p[...,0],p[...,1],p[...,2]-amp*np.sin(p[...,0]*78)],-1))*.8,b.lo-(0,0,amp),b.hi+(0,0,amp))
    s.a(xf(f,R,c),LAMIERA,.5,.65,w=1.,h=.007)
def sacco(s,x,y,z,g=0,k=1.,c=SABBIA):
    def f(p):   # juta: grinze, cucitura e i due orecchi legati
        q=p/k;e=np.abs(q[...,0])
        return .0045*np.sin(q[...,0]*52+q[...,2]*21)*np.sin(q[...,2]*47+1)+.005*np.exp(-(q[...,2]/.012)**2)*(q[...,1]>0)+.012*np.exp(-((e-.185)/.022)**2)-.008*np.exp(-((e-.150)/.014)**2)
    s.a(xf(disp(box((0,0,0),(.195*k,.066*k,.110*k),.062*k),f,.02),rot(0,g),(x,y,z)),c,.98,0,2,h=.0095)

# --- mine
@prop('mina_pressione',3400)
def _(s):   # larga, contro chi pesa: piatto a croce, maniglia, sicura gialla
    rs=np.random.RandomState(1);terra(s,.34,rs,.045)
    s.a(U(cyl((0,.02,0),(0,.085,0),.235,.016),tor((0,.055,0),(0,1,0),.235,.012)),OLIVA,.55,.35,w=.9)
    s.a(cut(cyl((0,.08,0),(0,.112,0),.150,.010),*[box((0,.115,0),(.012,.014,.16),.003,rot(0,a)) for a in(0,45,90,135)]),C(OLIVA,.72),.55,.35,w=.8);s.a(cyl((0,.10,0),(0,.128,0),.045,.008),STEEL,.35,.8)
    s.a(U(*[cyl((.192*np.cos(a),.08,.192*np.sin(a)),(.192*np.cos(a),.094,.192*np.sin(a)),.014) for a in np.arange(8)*.7854+.39]),STEEL,.4,.8,h=.007)
    s.a(U(*[box((.195*np.cos(a),.087,-.195*np.sin(a)),(.030,.004,.011),.002,rot(0,np.degrees(a)+90)) for a in np.arange(4)*1.5708]),GIALLO,.7,h=.006);s.a(tor((.262,.05,0),(0,0,1),.036,.008,(1,.6,1)),STEEL,.4,.8,h=.007)
@prop('mina_uomo',3000)
def _(s):   # piccola: salta e scoppia a mezz'aria. Tre antenne e la spia rossa
    rs=np.random.RandomState(2);terra(s,.20,rs,.04)
    s.a(U(cyl((0,.0,0),(0,.13,0),.082,.010),tor((0,.115,0),(0,1,0),.080,.010),tor((0,.045,0),(0,1,0),.081,.007)),C(OLIVA,.9),.5,.4,w=.9);s.a(cyl((0,.12,0),(0,.165,0),.030,.006),STEEL,.35,.8,h=.007)
    s.a(U(*[cone((0,.155,0),(.065*np.cos(a),.245,.065*np.sin(a)),.008,.006) for a in np.arange(3)*2.094+.4]),STEEL,.35,.8,h=.006);s.a(ell((0,.172,0),(.015,.012,.015)),(1.,.10,.05),.3,0,5,h=.005)
    s.a(U(*[box((.083*np.cos(a),.08,-.083*np.sin(a)),(.004,.012,.018),.002,rot(0,np.degrees(a))) for a in np.arange(3)*2.094]),GIALLO,.7,h=.006)
def cratere(s,r,seme):
    rs=np.random.RandomState(seme)
    s.a(cut(onda(ell((0,-.02,0),(r,.115,r)),23,.012),ell((0,.075,0),(r*.62,.085,r*.62))),CENERE,.98);s.a(cyl((0,-.012,0),(0,.007,0),r*.62,.004),(.028,.025,.024),.98)
    s.a(U(*[box((r*k*np.cos(a),.03,r*k*np.sin(a)),(rs.uniform(.014,.034),rs.uniform(.012,.022),rs.uniform(.012,.030)),.007,rot(rs.uniform(-30,30),rs.uniform(0,180),0)) for a,k in zip(rs.uniform(0,6.28,16),rs.uniform(.72,1.25,16))]),C(TERRA,.8),.98,h=.009)
    s.a(U(*[box((r*k*np.cos(a),.035,r*k*np.sin(a)),(.030,.004,.014),.002,rot(rs.uniform(-60,60),rs.uniform(0,180),rs.uniform(-30,30))) for a,k in zip(rs.uniform(0,6.28,7),rs.uniform(.5,1.1,7))]),RUST,.6,.6,w=1.,h=.007)
@prop('mina_pressione_esplosa',2600)
def _(s): cratere(s,.42,5)
@prop('mina_uomo_esplosa',1800)
def _(s): cratere(s,.25,6)

# --- filo spinato a rotoli, tutta la casella in larghezza
def paletto(s,x,seme,giu=0.):
    R=rot(0,0,giu);o=np.array((x,0,0));Q=lambda *p:tuple(np.array(p)@R.T+o)
    s.a(U(cap(Q(0,.01,-.24),Q(0,.62,.17),.026),cap(Q(0,.01,.24),Q(0,.62,-.17),.026)),C(WD2,1.1+.1*seme),.95);s.a(U(tor(Q(0,.40,0),(0,1,0),.034,.008),tor(Q(0,.425,0),(0,1,.3),.034,.008)),STEEL,.4,.7,h=.007)
def spire(s,anelli,y,r,tri=1.,seme=0):
    rs=np.random.RandomState(seme);o=[];b=[]
    for i,(x,g,t) in enumerate(anelli):
        R=rot(0,g,t);n=R@np.array((1,0,0),F);o.append(tor((x,y,0),n,r,.0085))
        for a in np.arange(9)*.698+rs.uniform(0,.6):
            p=np.array((0,r*np.cos(a),r*np.sin(a)),F)@R.T+np.array((x,y,0),F);d=norm(np.array((0,np.cos(a),np.sin(a)),F)@R.T);e=norm(np.cross(d,n))
            b.append(cap(p-d*.032+e*.012,p+d*.032-e*.012,.0065))
    for q in range(0,len(o),3): s.a(U(*o[q:q+3]),(.42,.44,.45),.4,.75,h=.0068,w=.9)
    for q in range(0,len(b),27): s.a(U(*b[q:q+27]),(.55,.56,.56),.35,.8,h=.0062,w=.4)
@prop('filo_spinato',8600)
def _(s):
    paletto(s,-.44,0);paletto(s,.44,1);A=np.linspace(-.40,.40,9);spire(s,[(x,(16 if i%2 else -16),(9 if i%3 else -11)) for i,x in enumerate(A)],.285,.255,seme=3)
    s.a(U(cap((-.44,.40,0),(.44,.385,.0),.006),cap((-.44,.05,.14),(.44,.05,.12),.006)),STEEL,.4,.75,h=.0065)
@prop('filo_spinato_rotto',5200)
def _(s):   # tagliato in mezzo e schiacciato: si passa
    paletto(s,-.38,0,14);paletto(s,.33,1,64);spire(s,[(-.36,20,22),(-.28,-14,34),(-.18,18,48)],.235,.22,seme=4);spire(s,[(.24,12,-74),(.32,-20,-82)],.055,.23,seme=5)
    s.a(U(chain([(-.10,.02,.05),(0,.05,.16),(.06,.015,.24),(.02,.02,.34)],.007),chain([(.10,.02,-.12),(.0,.07,-.20),(-.08,.015,-.30)],.007)),(.42,.44,.45),.4,.75,h=.0065)

# --- barricata di legno, lamiera e sacchi. 0 intera, 1 rovinata, 2 giu
def barricata(s,stato):
    rs=np.random.RandomState(8);manca=[(),(2,5),()][stato]
    if stato<2:
        for i in range(7):   # tavole in piedi
            x=-.42+.14*i;h=.40+rs.uniform(-.035,.045);c=C(WOOD,rs.uniform(.72,1.12));g=rs.uniform(-2,2)
            if i in manca: s.a(cut(box((x,.16,0),(.062,.16,.022),.006,rot(0,0,g)),*[box((x-.05+.034*k,.33,0),(.013,.05+.03*(k%2),.04),.002,rot(0,0,14*(k%2)-7)) for k in range(4)]),c,.92);continue
            s.a(cut(box((x,h,0),(.064,h,.022),.007,rot(0,0,g)),box((x+.07,h*2+.03,0),(.07,.05,.05),.002,rot(0,0,34+g*4))),c,.92)
        s.a(U(box((0,.24,.045),(.49,.052,.022),.007,rot(0,0,1.5)),box((0,.62,.045),(.49,.052,.022),.007,rot(0,0,-2 if not stato else -9))),C(WD2,1.05),.92);s.a(box((.02,.43,.072),(.46,.045,.016),.006,rot(0,0,38)) if not stato else box((.20,.33,.072),(.24,.045,.016),.006,rot(0,0,38)),C(WOOD,1.05),.92)
        s.a(U(*[box((x,.33,-.20),(.030,.40,.030),.008,rot(-34)) for x in(-.33,.33)],*[box((x,.03,-.22),(.035,.028,.24),.008) for x in(-.33,.33)]),WD2,.92)
        s.a(U(*[cyl((x,y,.060),(x,y,.076),.012) for x in(-.42,-.28,0,.28,.42) for y in(.24,.62)]),STEEL,.4,.8,h=.007)
        R=rot(0,0,5 if not stato else 24);o=np.array((-.23,.45 if not stato else .40,.092));lamiera(s,o,(.185,.235),R);s.a(U(*[cyl(o+R@np.array((a,b,0)),o+R@np.array((a,b,.016)),.013) for a in(-.155,.155) for b in(-.20,.20)]),DARK,.4,.8,h=.007)
        for i,x in enumerate((-.34,.02,.36)): sacco(s,x,.07,.19,rs.uniform(-8,8),.88,C(SABBIA,rs.uniform(.85,1.1)))
        if not stato: sacco(s,-.16,.185,.19,5,.84);sacco(s,.20,.185,.19,-6,.84,C(SABBIA,.9))
        for x,k in((-.38,1),(.12,1),(.40,1)):   # punte verso chi arriva
            if stato and x>.1: continue
            s.a(cone((x,.52,.05),(x*1.04,.60,.36),.024,.004),C(WOOD,1.25),.9,h=.008)
    else:
        for i in range(9): s.a(cut(box((rs.uniform(-.32,.32),.035+.022*(i%4),rs.uniform(-.24,.24)),(rs.uniform(.17,.30),.018,.056),.006,rot(rs.uniform(-7,7),rs.uniform(-70,70),rs.uniform(-6,6)))),C(WOOD,rs.uniform(.55,1.05)),.95)
        s.a(U(box((-.42,.09,-.02),(.05,.10,.02),.006,rot(0,0,7)),box((.40,.12,.0),(.05,.12,.02),.006,rot(8,0,-9))),C(WOOD,.8),.95)
        lamiera(s,(.10,.135,.06),(.185,.235),rot(-78,30,12))
        sacco(s,-.30,.055,.24,30,.85);sacco(s,.32,.05,.27,-50,.85,C(SABBIA,.85));s.a(onda(ell((.06,.0,.28),(.20,.045,.13)),30,.008),C(SABBIA,1.1),.99)
        s.a(U(*[box((rs.uniform(-.45,.45),.012,rs.uniform(-.36,.36)),(rs.uniform(.03,.07),.008,.012),.003,rot(0,rs.uniform(0,180))) for _ in range(14)]),C(WOOD,1.3),.95,h=.008)
@prop('barricata',7600)
def _(s): barricata(s,0)
@prop('barricata_rovinata',6400)
def _(s): barricata(s,1)
@prop('barricata_giu',5000)
def _(s): barricata(s,2)

# --- torretta automatica: base ferma e testa che gira sul perno (y .60)
def zampe(s,rs,giu=0):
    for a in np.radians((90,210,330)):
        d=np.array((np.cos(a),0,np.sin(a)));s.a(U(cap(d*.07+(0,.34,0),d*.36+(0,.075,0),.034),cap(d*.05+(0,.17,0),d*.24+(0,.135,0),.018)),OLIVA,.55,.4,w=.9);s.a(box(d*.38+(0,.022,0),(.072,.020,.072),.008,rot(0,-np.degrees(a))),DARK,.6,.5,w=.9);s.a(cyl(d*.42+(0,.03,0),d*.42+(0,.062,0),.018),STEEL,.35,.8,h=.007)
@prop('torretta_base',5200)
def _(s):
    rs=np.random.RandomState(3);zampe(s,rs);s.a(U(cyl((0,.14,0),(0,.42,0),.090,.012),cyl((0,.40,0),(0,.46,0),.150,.012),k=.02),OLIVA,.5,.45,w=.9);s.a(cyl((0,.45,0),(0,.60,0),.085,.008),DARK,.35,.8);s.a(U(*[tor((0,y,0),(0,1,0),.088,.007) for y in(.49,.525,.56)]),STEEL,.3,.9,h=.007)
    s.a(tor((0,.43,0),(0,1,0),.152,.011),(.5,.5,.5),.5,0,3,h=.008)
    s.a(box((-.02,.115,-.23),(.135,.095,.085),.012),GRN,.6,.2,w=.8);s.a(U(box((-.02,.215,-.23),(.142,.014,.092),.006)),C(GRN,.8),.6,.2,w=.8);s.a(U(*[box((x,.17,-.318),(.018,.030,.006),.003) for x in(-.10,.06)]),STEEL,.4,.8,h=.007);s.a(ell((-.02,.12,-.317),(.012,.012,.006)),(.15,1.,.3),.3,0,5,h=.005)
    s.a(U(chain([(.10,.16,-.24),(.18,.10,-.20),(.16,.20,-.10),(.07,.30,-.07)],.012),chain([(.10,.12,-.26),(.21,.06,-.20),(.19,.16,-.06),(.08,.27,.02)],.010)),NERO,.7,h=.008)
@prop('torretta_testa',7600)
def _(s):   # origine sul perno: due canne, scudo, occhio rosso, due caricatori
    s.a(U(cyl((0,.0,0),(0,.045,0),.115,.010),box((0,.13,-.02),(.095,.095,.155),.022),k=.015),OLIVA,.5,.4,w=.9);s.a(box((0,.235,-.05),(.070,.018,.105),.008),C(OLIVA,.75),.5,.4,w=.9)
    s.a(U(*[box((x*.10,.085+.115*(x>9),.16),(.004,.004,.004),.001) for x in(0,)],box((0,.13,-.182),(.075,.070,.012),.006)),DARK,.5,.5)
    s.a(U(*[box((sx*.152,.135,.165),(.066,.125,.012),.006,rot(0,sx*18)) for sx in(1,-1)],box((0,.045,.185),(.09,.035,.012),.005)),C(OLIVA,1.1),.5,.5,w=1.)
    s.a(U(*[box((sx*.158,.215,.175),(.060,.018,.013),.004,rot(0,sx*18)) for sx in(1,-1)]),(.5,.5,.5),.5,0,3,h=.008)
    for sx in(1,-1):
        x=sx*.048;s.a(U(cyl((x,.115,.12),(x,.115,.30),.030,.006)),DARK,.4,.7);s.a(cut(U(cyl((x,.115,.28),(x,.115,.56),.0165,.003),cyl((x,.115,.53),(x,.115,.60),.026,.005)),cyl((x,.115,.54),(x,.115,.7),.011)),STEEL,.3,.85,h=.007)
        s.a(U(*[tor((x,.115,z),(0,0,1),.030,.006) for z in(.16,.195,.23,.265)]),STEEL,.35,.85,h=.007);s.a(box((sx*.165,.085,-.045),(.052,.085,.095),.010),GRN,.6,.2,w=.9);s.a(box((sx*.165,.175,-.045),(.055,.010,.099),.004),C(GRN,.75),.6,.2,w=.9)
        s.a(U(*[cyl((sx*(.150-.016*i),.188+.006*np.sin(i),.0),(sx*(.150-.016*i),.188+.006*np.sin(i),.055),.0075) for i in range(5)]),OTTONE,.3,.8,h=.006);s.a(box((sx*.218,.09,-.045),(.002,.030,.045),.001),GIALLO,.7,h=.006)
    s.a(U(box((0,.285,.02),(.050,.034,.060),.010),cyl((0,.285,.07),(0,.285,.095),.030,.004)),DARK,.4,.5);s.a(ell((0,.285,.096),(.020,.020,.010)),(1.,.10,.04),.2,0,5,h=.005);s.a(cap((-.055,.24,-.14),(-.075,.46,-.17),.0055),NERO,.5,.3,h=.006)
@prop('torretta_giu',7200)
def _(s):   # bruciata: la testa pende, una zampa piegata, bossoli attorno
    rs=np.random.RandomState(5);B=(.10,.095,.085)
    for a,y in((np.radians(90),.34),(np.radians(210),.34),(np.radians(330),.16)):
        d=np.array((np.cos(a),0,np.sin(a)));s.a(cap(d*.07+(0,y,0),d*.38+(0,.05,0),.034),B,.8,.4,w=1.);s.a(box(d*.40+(0,.022,0),(.07,.020,.07),.008,rot(0,-np.degrees(a))),DARK,.7,.5,w=1.)
    R=rot(-6,0,9);s.a(U(cyl((.0,.12,0),(-.05,.42,0),.088,.012),cyl((-.045,.40,0),(-.055,.45,0),.148,.012),k=.02),B,.8,.45,w=1.)
    R=rot(38,24,22);o=np.array((-.04,.44,.05));Q=lambda *p:tuple(np.array(p)@R.T+o)
    s.a(cut(box(Q(0,.12,-.02),(.095,.095,.155),.022,R),ell(Q(.08,.20,-.10),(.075,.075,.075))),(.13,.13,.10),.8,.4,w=1.);s.a(box(Q(-.152,.135,.165),(.066,.125,.012),.006,R@rot(0,-18)),(.18,.19,.13),.7,.5,w=1.)
    for sx,l in((1,.52),(-1,.40)): s.a(U(cyl(Q(sx*.048,.115,.10),Q(sx*.048,.115,.28),.030,.006),cyl(Q(sx*.048,.115,.26),Q(sx*.048+(0 if sx>0 else -.03),.115+(0 if sx>0 else .02),l),.017,.003)),DARK,.5,.7,w=.9)
    s.a(box((.30,.085,.20),(.052,.085,.095),.010,rot(0,40,84)),(.14,.16,.10),.7,.2,w=1.);s.a(chain([(.02,.40,-.10),(.10,.46,-.20),(.12,.24,-.27),(.22,.03,-.30)],.011),NERO,.7,h=.008);s.a(U(*[ell(Q(.075+.02*np.cos(i*2.1),.17,-.09+.03*np.sin(i*2.1)),(.014,.010,.014)) for i in range(3)]),(1.,.34,.05),.8,0,5,h=.006)
    s.a(U(*[cap((x,.010,z),(x+.030*np.cos(a),.010,z+.030*np.sin(a)),.0075) for x,z,a in rs.uniform((-.42,-.40,0),(.42,.42,6.28),(22,3))]),OTTONE,.3,.8,h=.006);s.a(cyl((0,-.012,0),(0,.007,0),.36,.004),CENERE,.99)

# --- mitragliatrice pesante: postazione di sacchi col treppiede, arma che gira (perno y .56)
def treppiede(s):
    for a in np.radians((38,142,270)): d=np.array((np.cos(a),0,np.sin(a)));s.a(U(cap(d*.04+(0,.42,0),d*.33+(0,.02,0),.022),ell(d*.33+(0,.018,0),(.042,.018,.042))),DARK,.5,.6,w=.9)
    s.a(U(cyl((0,.34,0),(0,.52,0),.040,.006),cyl((0,.40,0),(0,.44,0),.065,.008)),STEEL,.4,.8,w=.8);s.a(tor((0,.47,0),(0,1,0),.046,.009),(.5,.5,.5),.5,0,3,h=.007)
def muretto(s,rs,giri):
    for g,n,y in giri:
        for i in range(n): a=np.radians(g+(180-2*g)*i/(n-1));sacco(s,.40*np.cos(a)*1.0,y,.06+.31*np.sin(a),90-np.degrees(a)+rs.uniform(-6,6),.80,C(SABBIA,rs.uniform(.82,1.12)))
@prop('mitragliatrice_base',7400)
def _(s):
    rs=np.random.RandomState(7);treppiede(s);muretto(s,rs,((-14,6,.06),(4,5,.165),(22,4,.27)))
    s.a(box((.27,.10,-.24),(.105,.090,.070),.008),GRN,.6,.2,w=.9);s.a(box((.27,.195,-.24),(.110,.010,.075),.004),C(GRN,.75),.6,.2,w=.9);s.a(box((.27,.10,-.312),(.07,.025,.003),.001),GIALLO,.75,h=.006)
    s.a(U(*[cap((x,.010,z),(x+.032*np.cos(a),.010,z+.032*np.sin(a)),.0085) for x,z,a in rs.uniform((-.36,-.42,0),(.16,-.12,6.28),(16,3))]),OTTONE,.3,.8,h=.006)
@prop('mitragliatrice_arma',7200)
def _(s):   # origine sul perno
    s.a(U(cyl((0,-.04,0),(0,.03,0),.030,.005),box((0,.045,0),(.044,.030,.055),.008)),STEEL,.4,.8);s.a(U(box((0,.105,-.06),(.040,.050,.185),.010),box((0,.163,-.045),(.036,.014,.120),.007)),DARK,.42,.65,w=.9)
    s.a(U(cyl((0,.105,.12),(0,.105,.40),.032,.005)),DARK,.4,.7);s.a(U(*[tor((0,.105,z),(0,0,1),.033,.0055) for z in np.arange(.145,.40,.036)]),STEEL,.35,.85,h=.0068);s.a(cut(U(cyl((0,.105,.38),(0,.105,.66),.0175,.003),cone((0,.105,.64),(0,.105,.71),.020,.032)),cyl((0,.105,.66),(0,.105,.9),.014)),STEEL,.3,.85,h=.007)
    s.a(U(*[cap((sx*.030,.105,-.245),(sx*.062,.105,-.285),.010) for sx in(1,-1)]),STEEL,.4,.8,h=.007);s.a(U(*[cap((sx*.064,.055,-.290),(sx*.064,.150,-.290),.0165) for sx in(1,-1)]),(.30,.17,.09),.6,h=.008);s.a(U(box((0,.185,.09),(.005,.022,.010),.002),tor((0,.205,-.12),(0,0,1),.018,.004)),STEEL,.35,.8,h=.006)
    s.a(cut(U(box((-.165,.13,.105),(.112,.150,.009),.005,rot(0,-14)),box((.165,.13,.105),(.112,.150,.009),.005,rot(0,14))),box((0,.13,.1),(.052,.09,.09),.004)),OLIVA,.5,.5,w=1.);s.a(U(box((-.165,.262,.112),(.108,.014,.011),.004,rot(0,-14)),box((.165,.262,.112),(.108,.014,.011),.004,rot(0,14))),(.5,.5,.5),.5,0,3,h=.008)
    s.a(U(box((-.135,.045,-.055),(.065,.075,.090),.008)),GRN,.6,.2,w=.9);s.a(U(*[cyl((-.115+.018*i,.128+.010*np.sin(i*.9),-.085),(-.115+.018*i,.128+.010*np.sin(i*.9),-.020),.0085) for i in range(5)]),OTTONE,.3,.8,h=.006)
@prop('mitragliatrice_giu',7800)
def _(s):   # sacchi sventrati, treppiede rovesciato, arma a terra
    rs=np.random.RandomState(11)
    for i,(x,y,z,g) in enumerate(((-.36,.06,.10,70),(-.22,.06,.32,20),(.10,.06,.38,-8),(.38,.06,.20,-60),(-.30,.165,.22,50),(.30,.05,-.08,15),(.02,.05,.10,80))): sacco(s,x,y,z,g,.80,C(SABBIA,rs.uniform(.62,1.)))
    s.a(onda(ell((.16,0,.20),(.26,.05,.20)),28,.010),C(SABBIA,1.1),.99);s.a(onda(ell((-.12,0,-.14),(.17,.035,.13)),28,.008),C(SABBIA,1.05),.99)
    for a,b in(((-.05,.12,-.12),(-.34,.03,-.30)),((-.05,.12,-.12),(.12,.02,-.38)),((-.05,.12,-.12),(-.12,.34,-.22))): s.a(cap(a,b,.021),(.10,.10,.095),.7,.6,w=1.)
    R=rot(8,58,28);o=np.array((.06,.10,.02));Q=lambda *p:tuple(np.array(p)@R.T+o)
    s.a(U(box(Q(0,.05,-.08),(.040,.050,.185),.010,R)),DARK,.5,.6,w=1.);s.a(U(cyl(Q(0,.05,.10),Q(0,.05,.38),.032,.005),cyl(Q(0,.05,.36),Q(.0,.05,.62),.0175,.003)),DARK,.45,.7,w=1.);s.a(U(*[tor(Q(0,.05,z),R@np.array((0,0,1)),.033,.0055) for z in np.arange(.125,.38,.036)]),STEEL,.4,.8,h=.0068)
    s.a(box((-.30,.12,-.06),(.112,.150,.009),.005,rot(-68,30,10)),C(OLIVA,.6),.6,.5,w=1.);s.a(U(*[cap((x,.010,z),(x+.032*np.cos(a),.010,z+.032*np.sin(a)),.0085) for x,z,a in rs.uniform((-.40,-.42,0),(.40,.10,6.28),(26,3))]),OTTONE,.3,.8,h=.006)
# --- ripetitore: porta la corrente dal generatore. Palo su un treppiede coi sacchi, traversa con gli isolatori, scatola e bobina. Il cavo si attacca a y 1.43, la spia a y 1.60 (effetti/cavi_corrente.gd)
def ripet(s,giu=0):
    rs=np.random.RandomState(21);R=rot(0,24,-76) if giu else np.eye(3);o=np.array((-.30,.10,.05)) if giu else np.zeros(3)
    Q=lambda *p:tuple(np.array(p)@R.T+o);A=lambda *d:tuple(R@np.array(d,float));k=.62 if giu else 1.
    B=lambda c,h,r,g=0:box(Q(*c),h,r,R@rot(0,0,g))
    for g in(18,140,262):
        a=np.radians(g);d=np.array((np.cos(a),0,np.sin(a)));s.a(cap(d*.05+(0,.40 if not giu else .16,0),d*.30+(0,.035,0),.022),WD2,.85);s.a(box(d*.31+(0,.016,0),(.05,.014,.05),.006,rot(0,-g)),DARK,.6,.5,w=1.)
    for x,z,g in((.25,-.20,20),(-.27,-.16,-35),(.0,.30,88)): sacco(s,x,.062,z,g+(rs.uniform(-25,25) if giu else 0),.74)
    s.a(disp(cyl(Q(0,.04,0),Q(0,1.46*k,0),.043,.006),lambda p:.0035*np.sin(p[...,0]*70+p[...,1]*9)*np.sin(p[...,2]*64),.01),WOOD,.85,h=.010)
    if giu: s.a(U(cap((0,.05,0),(.02,.34,.01),.040),cone((.02,.32,.01),(.045,.47,.02),.034,.008)),WOOD,.9)
    s.a(U(B((0,1.18*k,0),(.29,.032,.026),.006),B((0,1.18*k,.045),(.05,.05,.010),.004)),WD2,.85);s.a(U(*[cap(Q(x*.20,1.17*k,.0),Q(0,.98*k,.0),.010) for x in(1,-1)]),STEEL,.4,.8,w=1.,h=.007)
    for x in(-.24,.24): s.a(U(*[cyl(Q(x,(1.215*k+i*.036),0),Q(x,(1.236*k+i*.036),0),.040-.005*i,.007) for i in range(3)],cyl(Q(x,1.20*k,0),Q(x,1.33*k,0),.016)),(.70,.68,.62),.22,.05,h=.007)
    s.a(U(*[cyl(Q(0,(1.45*k+i*.030),0),Q(0,(1.468*k+i*.030),0),.052-.006*i,.007) for i in range(4)],cyl(Q(0,1.42*k,0),Q(0,1.57*k,0),.017)),(.70,.68,.62),.22,.05,h=.007);s.a(tor(Q(0,1.43*k,0),A(0,1,0),.052,.010),NERO,.6,.2,h=.007)
    s.a(B((0,.74*k,.085),(.098,.128,.048),.010),OLIVA,.55,.45,w=.9);s.a(U(B((0,.74*k,.136),(.080,.108,.005),.003),B((0,.875*k,.088),(.108,.010,.062),.004)),C(OLIVA,.72),.55,.45,w=.9);s.a(B((0,.765*k,.143),(.044,.040,.003),.002),GIALLO,.65,h=.006)
    s.a(U(B((.007,.782*k,.147),(.008,.020,.003),.001,-24),B((-.007,.748*k,.147),(.008,.020,.003),.001,-24),B((0,.765*k,.147),(.015,.005,.003),.001)),NERO,.6,h=.005);s.a(U(B((.085,.70*k,.146),(.008,.022,.008),.003)),STEEL,.35,.8,h=.006)
    s.a(U(chain([Q(.05,.86*k,.08),Q(.10,.98*k,.05),Q(.17,1.10*k,.03),Q(.235,1.22*k,.035)],.010),chain([Q(-.05,.86*k,.08),Q(-.075,1.02*k,.055),Q(-.05,1.25*k,.05),Q(-.01,1.42*k,.05)],.010),chain([Q(.0,.62*k,.09),Q(.06,.40*k,.085),Q(.05,.20*k,.09)],.012)),NERO,.65,.1,h=.008)
    b=np.array((.17,.115,.12));n=np.array((.92,0,.39));s.a(U(cyl(b-n*.075,b-n*.062,.110,.004),cyl(b+n*.062,b+n*.075,.110,.004)),WD2,.85,h=.008);s.a(U(*[tor(b+n*t,n,.076,.0135) for t in np.linspace(-.05,.05,5)]),NERO,.55,.15,h=.007)
    if giu: s.a(U(*[cap((x,.012,z),(x+.05*np.cos(a),.012,z+.05*np.sin(a)),.007) for x,z,a in rs.uniform((-.42,-.38,0),(.42,.42,6.28),(12,3))]),NERO,.6,.2,h=.007);s.a(U(*[box((x,.014,z),(.020,.007,.013),.004,rot(rs.uniform(-20,20),rs.uniform(0,180),0)) for x,z in rs.uniform((-.42,-.38),(.42,.42),(14,2))]),(.70,.68,.62),.3,.05,h=.007)
@prop('ripetitore',8200)
def _(s): ripet(s)
@prop('ripetitore_giu',7600)
def _(s): ripet(s,1)
if __name__=='__main__':
    for n,(f,t) in P.items():
        if len(sys.argv)>1 and n not in sys.argv[1:]: continue
        s=L();f(s);build(s,{'m':t},1.,'d_'+n,out=os.environ.get('FUORI','out'))

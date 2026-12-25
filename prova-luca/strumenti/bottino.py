"""La cassa militare bassa della SOPRAVVIVENZA ZOMBIE (Luca, 25/12/2026), con gli attrezzi di sdf.py.
Uso: python bottino.py [nomi]   poi bin2res.gd. Due pezzi: la cassa con la gommapiuma dentro, e il coperchio, che gira attorno alla sua origine (la cerniera, dietro). Le chiusure guardano +z."""
import sys,os
os.makedirs("out",exist_ok=True)
from sdf import *
from props import L,DARK,STEEL
OLIVA=(.25,.30,.15);OLV2=(.19,.23,.12);SPUGNA=(.095,.10,.105);GIALLO=(.80,.60,.10);CHIARO=(.70,.68,.55)
X,Z,H=.450,.215,.215          # mezza larghezza, mezza profondita, altezza della cassa
PERNO=(0,H+.004,-Z-.008)      # la cerniera, nella casella
def cassa(s):
    s.a(U(cut(box((0,H/2+.012,0),(X,H/2-.012,Z),.022),box((0,H*.80,0),(X-.026,H*.42,Z-.026),.012)),
          *[cut(box((x,H/2+.008,0),(.020,H/2-.010,Z+.011),.007),box((x,H*.80,0),(.05,H*.42,Z-.026),.002)) for x in(-.29,.29)]),OLIVA,.55,.15,w=.95)
    s.a(U(*[box((x,.012,z),(.045,.012,.030),.006) for x in(-.36,.36) for z in(-.14,.14)]),DARK,.9)
    s.a(cut(box((0,H+.001,0),(X+.004,.007,Z+.004),.003),box((0,H,0),(X-.024,.03,Z-.024),.010)),OLV2,.5,.3,w=1.)
    # la gommapiuma, col posto dell'arma e dei caricatori
    s.a(cut(box((0,.115,0),(X-.030,.060,Z-.030),.008),box((-.02,.175,-.055),(.345,.040,.026),.010),box((.22,.175,-.030),(.090,.040,.052),.012),box((-.03,.175,.020),(.030,.040,.060),.010),
          *[box((-.33+.105*i,.175,.100),(.040,.036,.055),.008) for i in range(3)],box((.22,.175,.110),(.120,.036,.042),.010)),SPUGNA,.95,h=.008,w=.2)
    s.a(U(*[box((-.33+.105*i,.150,.100),(.031,.022,.046),.005) for i in range(3)]),STEEL,.45,.6,w=.9)
    # maniglie ai lati, chiusure davanti, scritta a stampino
    for v in(1,-1):
        s.a(U(cap((v*(X+.030),.125,-.075),(v*(X+.030),.125,.075),.011),*[cap((v*(X-.004),.140,z),(v*(X+.030),.125,z),.009) for z in(-.075,.075)],k=.008),DARK,.7)
    s.a(U(*[box((x,H-.045,Z+.012),(.034,.030,.008),.004) for x in(-.19,.19)]),STEEL,.35,.85,w=1.)
    s.a(U(*[box((x,.095,Z+.001),(w,.011,.0025),.001) for x,w in((-.055,.020),(-.010,.016),(.030,.014),(.066,.012))],*[box((x,.066,Z+.001),(w,.006,.0025),.001) for x,w in((-.030,.040),(.045,.025))]),CHIARO,.8,h=.005)
def coperchio(s):
    y,z=.034,Z+.008          # nel sistema della cerniera la cassa sta davanti, verso +z
    s.a(U(cut(box((0,y,z),(X+.004,.034,Z+.004),.018),box((0,.004,z),(X-.022,.042,Z-.022),.010)),*[box((x,y+.004,z),(.020,.036,Z+.013),.007) for x in(-.29,.29)],box((0,y+.036,z),(.215,.006,.115),.005)),OLIVA,.55,.15,w=.95)
    s.a(box((0,.030,z),(X-.030,.014,Z-.030),.006),SPUGNA,.95,h=.008,w=.2)
    s.a(U(*[box((x,.012,2*Z+.022),(.024,.036,.007),.004) for x in(-.19,.19)],*[cyl((x-.045,0,0),(x+.045,0,0),.011,.003) for x in(-.30,0,.30)]),STEEL,.35,.85,w=1.)
    # la fascia gialla: si riconosce dall'alto
    s.a(U(*[box((x,y+.0365,z),(.026,.0045,Z-.006),.002) for x in(-.375,.375)]),GIALLO,.6,w=.7)
    s.a(U(*[box((x,y+.044,z+dz),(w,.0025,.011),.001) for x,w,dz in((-.110,.052,-.045),(.005,.045,-.045),(.110,.040,-.045),(-.080,.082,.005),(.075,.055,.005))],*[box((0,y+.044,z+.055),(.150,.0025,.004),.001)]),CHIARO,.8,h=.005)
BIANCO=(.86,.87,.83);VERDE=(.05,.52,.20)
def pronto_soccorso(s):   # la cassetta dei PUNTI STRATEGICI (carte/punti.gd): sta sopra un mobile, croce verde davanti e sul coperchio
    croce=lambda c,l,g,su: U(*[box(c,(a,.006,b) if su else (a,b,.006),.003) for a,b in((l,g),(g,l))])
    s.a(box((0,.085,0),(.200,.080,.130),.026),BIANCO,.42,w=.55)
    s.a(U(box((0,.122,0),(.2035,.0045,.1335),.004),*[box((x,.010,z),(.026,.010,.020),.006) for x in(-.14,.14) for z in(-.08,.08)]),DARK,.8)
    s.a(U(croce((0,.166,.012),.066,.024,True),croce((0,.066,.131),.044,.016,False)),VERDE,.5,w=.4)
    s.a(U(cap((-.062,.166,-.092),(-.050,.200,-.092),.009),cap((.062,.166,-.092),(.050,.200,-.092),.009),cap((-.050,.200,-.092),(.050,.200,-.092),.011),k=.006),DARK,.7)
    s.a(U(*[box((x,.118,.137),(.020,.024,.006),.004) for x in(-.125,.125)]),STEEL,.35,.85,w=1.)
LAMIERA=(.36,.47,.56);BUIO=(.07,.08,.09);KEVLAR=(.24,.28,.17);TASCHE=(.36,.38,.24)
def armadietti(s):   # il vestiario: due armadietti di lamiera, uno spalancato col giubbotto appeso. Le ante guardano +z
    h,z=.66,.20
    s.a(cut(box((0,h+.03,0),(.43,h,z),.012),box((-.215,h+.03,.05),(.185,h-.035,z),.006),box((.215,h+.03,z+.012),(.186,h-.030,.022),.004)),LAMIERA,.55,.10,w=.95)
    s.a(box((-.215,h+.03,-.125),(.184,h-.036,.012),.002),BUIO,.95)
    s.a(box((.215,h+.03,z-.004),(.180,h-.036,.012),.006),LAMIERA,.50,.10,w=1.)
    anta=rot(0,-105,0); s.a(xf(U(box((.182,0,0),(.180,h-.036,.012),.006),box((.330,-.02,.018),(.010,.055,.012),.004)),anta,(-.398,h+.03,z)),LAMIERA,.50,.10,w=1.)
    s.a(U(*[box((.215,y,z+.010),(.095,.006,.004),.002) for y in(1.18,1.21,1.24,.20,.23)],*[box((x,.018,q),(.03,.02,.03),.005) for x in(-.38,.38) for q in(-.15,.15)]),BUIO,.9)
    s.a(U(box((.335,.69,z+.018),(.011,.060,.012),.004),cyl((-.390,1.17,.02),(-.040,1.17,.02),.009,.002),box((-.215,.255,.04),(.180,.007,.135),.003)),STEEL,.35,.85,w=1.)
    # il giubbotto appeso
    s.a(U(box((-.215,.80,.045),(.140,.180,.060),.045),*[box((-.215+v*.085,1.03,.040),(.030,.100,.045),.022) for v in(1,-1)],k=.03),KEVLAR,.92,h=.008,w=.3)
    s.a(U(*[box((-.215+x,.72,.108),(.036,.052,.020),.010) for x in(-.085,0,.085)],box((-.215,.885,.104),(.115,.034,.012),.006)),TASCHE,.9,h=.006,w=.3)
    s.a(U(ell((-.215,.330,.05),(.105,.085,.120))),TASCHE,.7,w=.6)       # un elmetto sul ripiano basso
    s.a(box((.215,1.37,.0),(.150,.035,.130),.012),(.36,.27,.16),.9,w=.5)  # uno scatolone sopra
P={'armadietti':(armadietti,4200),'pronto_soccorso':(pronto_soccorso,2200),'cassa_militare':(cassa,3400),'cassa_militare_coperchio':(coperchio,2000)}
if __name__=='__main__':
    for n,(f,t) in P.items():
        if len(sys.argv)>1 and n not in sys.argv[1:]: continue
        s=L();f(s);build(s,{'m':t},1.,'p_'+n)

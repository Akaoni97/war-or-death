"""La valigetta delle armi (Nicholas e Luca, 28/12/2026): sta a sinistra nella partita, si apre e dentro c'e quello che porta l'operatore scelto.
Uso, da prova-luca/strumenti: python valigetta.py [nome ...], poi bin2res.gd (vedi docs/guida-mappe.md). Le misure sono le stesse di interfaccia/hud/valigetta_scena.gd.
Vista di fronte: x a destra, y in alto, z verso chi guarda. La vasca ha il centro nell'origine; il coperchio ha la cerniera nell'origine e sale.
Disegno nostro, nessun marchio. I file col nome _guscio prendono la tinta della modalita (interfaccia/hud/valigetta.gdshader)."""
import sys,os
os.makedirs("out",exist_ok=True)
from sdf import *
from cassa_armi import lettere,area
P={}
def prop(n,tris):
    def d(f): P[n]=(f,tris);return f
    return d
C=.105;COL,RIG=10,6;W,H=COL*C+.09,RIG*C+.09   # dentro
GUSCIO=(.62,.62,.62);SPUGNA=(.062,.066,.069);FONDO=(.060,.064,.070);FERRO=(.50,.52,.54);SCURO=(.13,.14,.15);GOMMA=(.055,.06,.065);ORO=(.88,.55,.10);TELA=(.205,.222,.158);TELA2=(.125,.135,.098);LEGNO=(.42,.27,.14);BIANCO=(.80,.78,.71);VERDE=(.06,.46,.22)
POSTI={'morti':[(0,0,8,2),(8,0,2,2),(0,2,6,2),(6,2,4,2),(0,4,6,1),(0,5,2,1),(2,5,2,1),(4,5,2,1),(6,4,2,2),(8,4,2,2)],'armi':[(0,0,10,2),(0,2,6,2),(6,2,4,2),(0,4,6,1),(0,5,6,1)]}
def centro(x,y,w,h): return (-COL*C/2+(x+w/2)*C,RIG*C/2-(y+h/2)*C)
def lastra(w,h,z0,z1,r):
    "piastra con gli angoli tondi visti di fronte"
    a,b=w/2-r,h/2-r;m,k=(z0+z1)/2,(z1-z0)/2;e=.004
    def f(p):
        qx=np.abs(p[...,0])-a;qy=np.abs(p[...,1])-b;d=np.sqrt(np.maximum(qx,0)**2+np.maximum(qy,0)**2)+np.minimum(np.maximum(qx,qy),0)-r+e;z=np.abs(p[...,2]-m)-k+e
        return np.minimum(np.maximum(d,z),0)+np.sqrt(np.maximum(d,0)**2+np.maximum(z,0)**2)-e
    return S(f,A(-w/2,-h/2,z0),A(w/2,h/2,z1))
def su(sd,x,y,z=0.): return xf(sd,None,(x,y,z))
def stesa(s,forme,z,col,r=.6,m=0.,w=.3):
    V=[];T=[]
    for f in forme: b=len(V);V+=[(a,c,z) for a,c in f];T+=[(b,b+i,b+i+1) for i in range(1,len(f)-1)]
    V=np.array(V,F);x=Sh(S(lambda p:p[...,2]-z,V.min(0)-.001,V.max(0)+.001),col,r,m,0,.004,w);x.lista=(V,np.array(T,np.int32));s.append(x)
def a(s,sd,c,r=.6,m=0.,h=.0045,w=.6,k=0,imp=1.): s.a(sd,c,r,m,k,h=h,w=w);s[-1].imp=imp;s[-1].ombra=.45 if c in(SPUGNA,FONDO,GUSCIO) else .10   # sulle facce grandi l'ombra la fa la luce vera

def scocca(alta,z0,z1,cava0,cava1):
    "un mezzo guscio: vasca (cava verso +z)"
    g=lastra(W+.056,alta+.056,z0,z1,.050);orlo=lastra(W+.074,alta+.074,z1-.020,z1,.058);return cut(U(g,orlo,k=.006),lastra(W,alta,cava0,cava1,.030))
@prop('valigia_guscio',3000)
def _(s):
    g=scocca(H,-.125,.012,-.105,.05);costole=U(*[box((x,sy*(H/2+.030),-.066),(.026,.010,.044),.006) for x in np.linspace(-W/2+.12,W/2-.12,6) for sy in(-1,1)],*[box((sx*(W/2+.030),y,-.066),(.010,.026,.044),.006) for y in(-.2,0,.2) for sx in(-1,1)])
    a(s,U(g,costole,k=.004),GUSCIO,.62,.0,.0065,1.)
    a(s,U(*[box((sx*(W/2+.014),sy*(H/2+.014),-.03),(.030,.030,.036),.012) for sx in(-1,1) for sy in(-1,1)]),(.40,.40,.40),.8,0,.006,.5)
def letto(s,quali):
    base=lastra(W-.004,H-.004,-.098,-.010,.028);buche=[su(lastra(w*C-.013,h*C-.013,-.080,.05,.013),*centro(x,y,w,h)) for x,y,w,h in quali]
    a(s,cut(base,*buche),SPUGNA,.97,0,.0052,0)
    fondi=[]
    for x,y,w,h in quali:
        cx,cy=centro(x,y,w,h);piano=su(lastra(w*C-.010,h*C-.010,-.090,-.079,.012),cx,cy);righe=[box((cx-w*C/2+i*C,cy,-.079),(.0012,h*C/2,.0022),.0005) for i in range(1,w)]+[box((cx,cy+h*C/2-i*C,-.079),(w*C/2,.0012,.0022),.0005) for i in range(1,h)]
        fondi.append(cut(piano,*righe) if righe else piano)
    a(s,U(*fondi),FONDO,.95,0,.0042,.05)
@prop('valigia_letto_morti',5200)
def _(s): letto(s,POSTI['morti'])
@prop('valigia_letto_armi',4400)
def _(s):
    letto(s,POSTI['armi']);x,y=centro(6,4,4,2);a(s,su(lastra(.36,.155,-.012,-.004,.010),x,y),FERRO,.42,.85,.004,.9)   # la targa
    f,fine=lettere('ARMI',0,0,.062);stesa(s,[[(p-fine/2+x,q+y-.006) for p,q in t] for t in f]+[[(x-.14+i*.047,y-.055),(x-.115+i*.047,y-.055),(x-.10+i*.047,y-.030),(x-.125+i*.047,y-.030)] for i in range(6)],-.0032,ORO)
    a(s,U(*[cyl((x+sx*.165,y+sy*.062,-.006),(x+sx*.165,y+sy*.062,.000),.0065,.002) for sx in(-1,1) for sy in(-1,1)]),SCURO,.4,.8,.002,.9)

# --- coperchio: la cerniera sta in y=0, il centro in y=M
M=H/2+.030
@prop('valigia_coperchio_guscio',3000)
def _(s):
    g=scocca(H,-.135,.004,-.118,.05);fuori=U(*[box((x,0,-.137),(.030,H*.40,.010),.007) for x in np.linspace(-W*.38,W*.38,5)])
    a(s,xf(U(g,fuori,k=.004),None,(0,M,0)),GUSCIO,.62,0,.0065,1.)
    a(s,xf(U(*[box((sx*(W/2+.014),sy*(H/2+.014),-.03),(.030,.030,.032),.012) for sx in(-1,1) for sy in(-1,1)]),None,(0,M,0)),(.40,.40,.40),.8,0,.006,.5)
@prop('valigia_coperchio_dentro',9000)
def _(s):
    y0,y1=M-H/2,M+H/2;q=lambda sd:xf(sd,None,(0,M,0))
    a(s,q(cut(lastra(W-.004,H-.004,-.116,-.014,.028),su(lastra(W-.085,.405,-.075,.05,.026),0,.088),su(lastra(W-.085,.150,-.034,.05,.014),0,-.232))),SPUGNA,.97,0,.0052,0)   # la cornice profonda: sopra il vano dell'arma, sotto la targa
    # il fondo del vano: tela con le fettucce, cucite ogni poco, bombate fra una cucitura e l'altra
    a(s,box((0,M+.088,-.079),(W/2-.045,.200,.006),.003),TELA2,.97,0,.0055,.1,2)
    a(s,U(*[box((x,M+.088+y,-.071),(.0355,.0125,.0050),.0045) for y in np.linspace(-.165,.165,8) for x in np.linspace(-W/2+.090,W/2-.090,13)]),TELA,.95,0,.0040,.25,imp=1.3)
    a(s,U(*[box((x,M+.088+y,-.0715),(.0025,.0120,.0062),.001) for y in np.linspace(-.165,.165,8) for x in np.linspace(-W/2+.0503,W/2-.0503,14)]),(.13,.14,.10),.95,0,.0030,0,imp=.6)
    # due culle di gomma che tengono l'arma staccata dal fondo
    for x in(-.19,.17):
        a(s,U(box((x,M+.098,-.055),(.030,.040,.020),.006),box((x,M+.098,-.030),(.013,.030,.016),.005),k=.008),GOMMA,.85,0,.0035,.5)
    # la barra della luce, in alto nel vano
    a(s,box((0,M+.270,-.048),(.300,.011,.020),.005),SCURO,.45,.6,.0035,.9);a(s,box((0,M+.264,-.028),(.278,.0050,.0035),.001),(1.,.90,.70),.2,0,.0025,0,5)
    a(s,U(*[box((x,M+.274,-.048),(.014,.020,.026),.004) for x in(-.285,.285)]),FERRO,.35,.85,.0035,.9)
    # la targa dei numeri: ferro spazzolato con cinque finestre
    pz=-.030;finestre=[box((x,M-.232,pz+.005),(.0895,.052,.006),.004) for x in np.linspace(-.408,.408,5)];a(s,cut(box((0,M-.232,pz),(W/2-.052,.066,.006),.004),*finestre),FERRO,.38,.85,.0038,1.)
    a(s,box((0,M-.232,pz-.004),(W/2-.060,.058,.003),.001),(.035,.045,.050),.35,0,.005,0)
    a(s,U(*[cyl((sx*(W/2-.064),M-.232+sy*.054,pz+.004),(sx*(W/2-.064),M-.232+sy*.054,pz+.010),.0060,.002) for sx in(-1,1) for sy in(-1,1)]),SCURO,.4,.8,.002,.9)
    # elastici ai lati del vano, con tre cartucce per parte
    for sx in(-1,1):
        for i in range(3):
            y=M+.030+i*.052;x=sx*(W/2-.098);a(s,cyl((x-.030,y,-.052),(x+.022,y,-.052),.0125,.003),(.74,.53,.20),.28,.9,.0028,.9,imp=.7);a(s,cone((x+.020,y,-.052),(x+.040,y,-.052),.0095,.0030),(.62,.33,.17),.35,.8,.0025,.6,imp=.7)
        a(s,box((sx*(W/2-.100),M+.082,-.046),(.013,.080,.012),.005),GOMMA,.9,0,.0035,.2)

@prop('valigia_chiusura',900)
def _(s):
    "sulla vasca, in basso: gira intorno al suo lato alto (y=0) e scatta in fuori"
    a(s,cut(box((0,-.030,.006),(.052,.034,.008),.005),box((0,-.036,.012),(.030,.014,.006),.003)),FERRO,.32,.9,.003,1.);a(s,cyl((-.050,0,.004),(.050,0,.004),.009,.002),SCURO,.4,.8,.0028,.9);a(s,box((0,-.036,.009),(.024,.004,.004),.001),ORO,.5,.1,.002,.5)
@prop('valigia_cerniera',500)
def _(s): a(s,U(cyl((-.075,0,0),(-.027,0,0),.0135,.003),cyl((-.024,0,0),(.024,0,0),.0135,.003),cyl((.027,0,0),(.075,0,0),.0135,.003)),FERRO,.32,.9,.003,1.)
@prop('valigia_maniglia',900)
def _(s):
    "appesa in y=0"
    a(s,U(cap((-.100,-.004,0),(-.092,-.062,0),.0095),cap((.100,-.004,0),(.092,-.062,0),.0095),k=.004),FERRO,.35,.9,.003,.9);a(s,U(cap((-.090,-.066,0),(.090,-.066,0),.0165),*[tor((x,-.066,0),(1,0,0),.0150,.0032) for x in np.linspace(-.07,.07,8)],k=.003),GOMMA,.8,0,.003,.5)
    a(s,U(*[box((x,.002,-.004),(.020,.012,.016),.004) for x in(-.100,.100)]),SCURO,.4,.8,.003,.9)

# --- quello che ci sta dentro. Centrato nell'origine, visto di fianco
@prop('valigia_coltello',1500)
def _(s):
    lama=inter(box((-.130,.002,0),(.150,.021,.0042),.0012),half(norm((-.42,-1,0)),.098));a(s,cut(lama,box((-.16,.010,.0050),(.10,.0035,.0016),.001),box((-.16,.010,-.0050),(.10,.0035,.0016),.001)),(.66,.69,.72),.22,.95,.0022,1.)
    a(s,box((.026,0,0),(.0055,.034,.012),.003),SCURO,.35,.85,.0022,1.);a(s,cut(cap((.045,0,0),(.158,-.002,0),.0185),*[tor((x,0,0),(1,0,0),.0200,.0032) for x in np.linspace(.058,.145,7)]),GOMMA,.85,0,.0022,.5);a(s,cyl((.160,-.002,0),(.176,-.002,0),.0175,.004),FERRO,.35,.9,.0025,1.)
@prop('valigia_piede',1000)
def _(s): a(s,U(cap((-.230,.004,0),(.200,.004,0),.0110),chain([(.200,.004,0),(.236,.010,0),(.250,-.010,0),(.236,-.032,0)],.0105),box((-.246,.004,0),(.026,.0145,.0045),.002),box((.226,-.038,0),(.018,.006,.012),.002,rot(0,0,28)),k=.008),(.46,.10,.07),.45,.35,.0026,1.)
@prop('valigia_mazza',1200)
def _(s):
    a(s,U(cap((-.250,0,0),(.120,0,0),.0120),cap((-.250,0,0),(-.140,0,0),.0145),k=.01),LEGNO,.75,0,.0028,.7);a(s,box((.165,0,0),(.040,.044,.030),.007),SCURO,.35,.85,.003,1.);a(s,U(*[box((.165,y,0),(.043,.006,.033),.003) for y in(-.040,.040)]),FERRO,.3,.9,.003,1.)
@prop('valigia_ascia',1200)
def _(s):
    a(s,U(cap((-.250,-.010,0),(.180,.006,0),.0120),cap((-.250,-.010,0),(-.170,-.008,0),.0150),k=.01),LEGNO,.75,0,.0028,.7)
    a(s,cut(U(box((.172,.000,0),(.034,.026,.013),.004),box((.172,-.034,0),(.050,.018,.0055),.002),k=.012),cyl((.110,-.030,-.05),(.110,-.030,.05),.018)),(.40,.09,.07),.4,.6,.0025,1.);a(s,box((.172,-.0465,0),(.052,.005,.0040),.0015),(.74,.76,.78),.2,.95,.0022,1.)
@prop('valigia_giubbotto',2600)
def _(s):
    corpo=U(box((0,-.022,0),(.074,.062,.017),.012),box((-.050,.050,0),(.017,.042,.013),.008),box((.050,.050,0),(.017,.042,.013),.008),k=.014);a(s,corpo,TELA,.95,0,.0035,.3,2);a(s,U(*[box((0,y,.0175),(.066,.0042,.0030),.002) for y in(.026,.012,-.002)]),TELA2,.95,0,.0025,.2)
    a(s,U(*[box((x,-.048,.022),(.0195,.027,.012),.005) for x in(-.045,0,.045)]),TELA2,.95,0,.0028,.35,2);a(s,U(*[box((x,-.026,.030),(.0200,.008,.006),.003) for x in(-.045,0,.045)]),TELA,.95,0,.0025,.4,2);a(s,U(*[box((x,.040,.014),(.012,.006,.004),.002) for x in(-.050,.050)]),GOMMA,.6,0,.002,.6)
@prop('valigia_bende',1500)
def _(s):
    for x in(-.058,0,.058):
        a(s,cut(cyl((x,-.031,0),(x,.031,0),.0255,.004),cyl((x,.026,0),(x,.05,0),.008),*[tor((x,y,0),(0,1,0),.0262,.0011) for y in(-.018,.020)]),BIANCO,.95,0,.0024,.1);a(s,box((x,.001,.0245),(.0035,.0110,.0022),.0006),VERDE,.7,0,.0014,0);a(s,box((x,.001,.0245),(.0110,.0035,.0022),.0006),VERDE,.7,0,.0014,0)
@prop('valigia_antidoti',1500)
def _(s):
    for x in(-.044,.030):
        a(s,U(cyl((x,-.036,0),(x,.012,0),.0215,.006),cyl((x,.012,0),(x,.026,0),.0110,.003),k=.012),(.70,.80,.76),.12,0,.0024,.2);a(s,cyl((x,.022,0),(x,.038,0),.0140,.003),GOMMA,.6,0,.0022,.5);a(s,cyl((x,-.024,0),(x,.002,0),.0222,.001),VERDE,.6,0,.0022,.1)
    a(s,U(cyl((.072,-.030,0),(.072,.018,0),.0075,.002),cyl((.072,.018,0),(.072,.038,0),.0015,.0005),cyl((.072,-.042,0),(.072,-.030,0),.0030,.001)),(.78,.82,.84),.2,.2,.0014,.2)
@prop('valigia_stecche',1200)
def _(s):
    a(s,U(*[box((0,y,0),(.088,.0085,.0060),.003) for y in(-.024,0,.024)]),(.72,.55,.33),.8,0,.0024,.4);a(s,U(*[box((x,0,.001),(.011,.036,.0085),.003) for x in(-.050,.050)]),BIANCO,.95,0,.0024,.1)
@prop('valigia_colpi',2600)
def _(s):
    for i in range(12):
        x=-.255+i*.0464;a(s,cyl((x,-.036,0),(x,.012,0),.0135,.002),(.80,.58,.22),.25,.92,.0024,.9);a(s,U(cone((x,.012,0),(x,.022,0),.0130,.0085),cone((x,.022,0),(x,.040,0),.0082,.0022)),(.66,.36,.19),.32,.85,.0022,.6);a(s,cyl((x,-.041,0),(x,-.036,0),.0148,.001),(.70,.50,.18),.25,.92,.0024,.9)
    a(s,box((0,-.020,-.004),(.275,.0075,.0135),.003),GOMMA,.9,0,.003,.2)
if __name__=='__main__':
    import time
    from props import L
    for n in (sys.argv[1:] or P):
        t=time.time();s=L();P[n][0](s);build(s,{'m':P[n][1]},1.,'p_'+n);print(n,round(time.time()-t),'s',flush=True)

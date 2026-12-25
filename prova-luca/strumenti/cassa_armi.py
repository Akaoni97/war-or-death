"""La cassa armi: il contenitore di tutto cio che si apre (Nicholas, 25/12/2026). Uso, da prova-luca/strumenti: python cassa_armi.py [nome ...], poi bin2res.gd come per props.py.
Blindata, quadrata, con quattro petali che si aprono verso fuori: da dove la si apre e indifferente, e dall'alto si riconosce dalla X. Disegno nostro, nessun marchio.
Quattro modelli: chiusa (quella sulla mappa), aperta (il vano, senza coperchio), un petalo solo, quello verso +Z (gli altri sono lui girato), e la serratura, che salta via.
Li muove effetti/cassa_armi.gd, che ha le stesse misure."""
import sys,os
os.makedirs("out",exist_ok=True)
from sdf import *
from props import L
P={}
def prop(n,tris):
    def d(f): P[n]=(f,tris);return f
    return d
def m3(c,k): return tuple(np.array(c)*k)
BLINDO=(.285,.305,.285);SCURO=(.140,.153,.155);FERRO=(.36,.38,.39);ORO=(.88,.50,.05);GOMMA=(.075,.08,.085);SPUGNA=(.125,.13,.135);FONDO=(.055,.058,.062)
ALTO=.560      # l'orlo: qui sta la cerniera dei petali
COLMO=.650     # il centro del coperchio
LATO=.372      # mezzo coperchio, dal centro alla cerniera
FESSA=.0065    # mezza fessura fra un petalo e l'altro
FORO=.074      # al centro i petali non arrivano: li copre la serratura
TG=(COLMO-ALTO-.022)/LATO;PEND=np.degrees(np.arctan(TG));CP,SP=np.cos(np.radians(PEND)),np.sin(np.radians(PEND));RP=rot(PEND)
QUARTI=[rot(0,90*i) for i in range(4)]
def quattro(sd): return U(*[xf(sd,R) for R in QUARTI])
def piano(alto): return half((0,CP,SP),CP*alto)   # la faccia verso +Z della piramide, che al centro sta ad alto
def spicchio(g=FESSA): r=2**-.5;return inter(half((r,0,-r),-g),half((-r,0,-r),-g))   # |x| <= z - fessura
def insieme(*s):
    a=s[0]
    for b in s[1:]: a=inter(a,b)
    return a
def dentro(sd,m): return S(sd.f,np.maximum(sd.lo,m[0]),np.minimum(sd.hi,m[1]))
def sul(x,z,su=0.): return (x,COLMO-z*TG+su,z)   # un punto sulla faccia di fuori del petalo

# --- cose a spigolo vivo: pochi triangoli, contorno netto
def stesa(s,forme,o,u,v,col,r=.62,w=.0,giri=QUARTI,su=.0022):
    "vernice: poligoni convessi [(a,b),...] sul piano o,u,v, appena sopra la superficie. giri: le copie sugli altri lati"
    o,u,v=[np.array(q,F) for q in(o,u,v)];n=norm(np.cross(u,v));o=o+n*su
    for R in giri:
        V=[];T=[]
        for f in forme:
            b=len(V);V+=[(o+u*a+v*c)@R.T for a,c in f];T+=[(b,b+i,b+i+1) for i in range(1,len(f)-1)]
        V=np.array(V,F);nn=n@R.T;x=Sh(S(lambda p,oo=o@R.T,nn=nn:(p-oo)@nn,V.min(0)-.001,V.max(0)+.001),col,r,.0,0,.004,w);x.lista=(V,np.array(T,np.int32));s.append(x)
def scatole(s,pezzi,col,r=.5,m=0.,w=.9,giri=QUARTI):
    "pezzi: [centro, mezza misura, rotazione]. Dodici triangoli l'uno"
    V=[];T=[];sd=[]
    for G in giri:
        for q in pezzi:
            c,h=np.array(q[0],F),np.array(q[1],F);R=q[2] if len(q)>2 else np.eye(3,dtype=F);b=len(V);sd.append(xf(box(c,h,.0015,R),G))
            for i in range(8): V.append((c+(h*np.array([1 if i&1 else -1,1 if i&2 else -1,1 if i&4 else -1],F))@R.T)@G.T)
            for a,e,f,g in((0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)): T+=[(b+a,b+e,b+f),(b+a,b+f,b+g)]
    # ogni scatola e un guscio suo: la normale la decide lei, non la vicina
    for k in range(len(sd)): x=Sh(sd[k],col,r,m,0,.004,w);x.lista=(np.array(V[k*8:k*8+8],F),np.array(T[:12],np.int32));s.append(x)

ASTA=.0105   # mezzo tratto delle lettere
def lettere(t,x,y,h):
    "stampatello da mascherina: ogni lettera sono barre"
    o=[];b=h*.62;k=ASTA*2*h/.075
    R=lambda x0,y0,x1,y1: o.append([(x+x0*b,y+y0*h),(x+x1*b,y+y0*h),(x+x1*b,y+y1*h),(x+x0*b,y+y1*h)])
    tb=k/b;th=k/h
    for c in t:
        if c=='A': o.append([(x,y),(x+k,y),(x+b*.5+k*.3,y+h),(x+b*.5-k*.5,y+h)]);o.append([(x+b-k,y),(x+b,y),(x+b*.5+k*.5,y+h),(x+b*.5-k*.3,y+h)]);R(.28,.24,.72,.24+th*.85)
        elif c=='R': R(0,0,tb,1);R(tb,1-th,.92,1);R(tb,.44,.92,.44+th);R(1-tb,.52,1,.95);o.append([(x+b*.42,y+h*.44),(x+b*.42+k*1.1,y+h*.44),(x+b,y),(x+b-k*1.15,y)])
        elif c=='M': R(0,0,tb,1);R(1.25-tb,0,1.25,1);o.append([(x+k,y+h),(x+k,y+h*.66),(x+b*.625,y+h*.26),(x+b*.625,y+h*.60)]);o.append([(x+b*.625,y+h*.60),(x+b*.625,y+h*.26),(x+b*1.25-k,y+h*.66),(x+b*1.25-k,y+h)]);x+=b*.25
        elif c=='I': R(0,0,tb,1);x-=b*(1-tb)
        x+=b*1.24
    return [f if area(f)>0 else f[::-1] for f in o],x-b*.24
def area(f): return sum(f[i][0]*f[(i+1)%len(f)][1]-f[(i+1)%len(f)][0]*f[i][1] for i in range(len(f)))
def colpo(x,y,k=1.):
    "un proiettile: fondello, bossolo, palla"
    a=.022*k;punta=[(x+a*np.cos(t),y+.062*k+.058*k*np.sin(t)) for t in np.linspace(0,np.pi,9)]
    return [[(x-a*1.12,y),(x+a*1.12,y),(x+a*1.12,y+.014*k),(x-a*1.12,y+.014*k)],[(x-a,y+.021*k),(x+a,y+.021*k),(x+a,y+.055*k),(x-a,y+.055*k)],punta]

def petalo(s,giri):
    "quello verso +Z, chiuso, nel sistema della cassa. giri: solo lui, o tutti e quattro"
    m=(A(-.40,ALTO-.06,-.02),A(.40,COLMO+.06,.42));g=lambda sd:U(*[xf(sd,R) for R in giri]);n=len(giri)
    corpo=dentro(insieme(piano(COLMO),half((0,-1,0),-(ALTO-.004)),half((0,0,1),LATO),spicchio(),half((0,0,-1),-FORO)),m)
    vuoto=dentro(insieme(piano(COLMO-.034),half((0,0,1),LATO-.03),spicchio(.034),half((0,0,-1),-FORO-.02)),(m[0]-.1,m[1]+.1))
    s.a(g(cut(corpo,vuoto)),BLINDO,.5,.35,h=.0075,w=.95)
    # lungo le fessure una banda gialla: dall'alto la cassa e una X. I punti sono sul piano inclinato: (x, distanza dal centro)
    # u va verso -X: cosi la faccia dipinta guarda in su
    O=sul(0,0);Vz=norm((0,-TG,1));kz=1/CP;fa,fb=.016,.064;z0,z1=.122,LATO-.010
    banda=[(z0-fa,z0*kz),(z0-fb,z0*kz),(z1-fb,z1*kz),(z1-fa,z1*kz)];stesa(s,[banda,[(-a,b) for a,b in banda][::-1]],O,(-1,0,0),tuple(Vz),ORO,.58,.35,giri)
    scatole(s,[[sul(0,.245,.007),(.030,.010,.078),RP]],SCURO,.45,.5,1.,giri)   # la costola in mezzo
    s.a(g(U(*[cyl(sul(x,.318,-.004),sul(x,.318,.012),.013,.004) for x in(-.15,.15)])),FERRO,.35,.85,w=1.,h=.005)
    s.a(g(U(*[cyl((x-.045,ALTO+.008,LATO+.006),(x+.045,ALTO+.008,LATO+.006),.0155,.004) for x in(-.19,0,.19)])),FERRO,.35,.85,w=1.,h=.006)
    if n==1:   # sotto: gomma e una costola, si vede solo quando e aperto
        s.a(dentro(insieme(piano(COLMO-.030),half((0,-CP,-SP),-CP*(COLMO-.052)),half((0,0,1),LATO-.045),spicchio(.052),half((0,0,-1),-FORO-.03)),m),SPUGNA,.95,h=.008,w=.1)
        scatole(s,[[sul(0,.24,-.056),(.012,.010,.080),RP]],FERRO,.4,.7,.9,giri)

def serratura(s):
    "la ruota in mezzo, con la gola per l'anello di luce e quattro tacche"
    y=COLMO;ruota=cut(cyl((0,y-.030,0),(0,y+.030,0),.104,.012),tor((0,y+.032,0),(0,1,0),.066,.0140),*[box((np.cos(a)*.108,y+.02,np.sin(a)*.108),(.012,.03,.012),.003,rot(0,-np.degrees(a))) for a in np.arange(4)*np.pi/2])
    s.a(ruota,FERRO,.35,.8,w=1.,h=.005);s.a(box((0,y+.034,0),(.040,.010,.012),.004,rot(0,45)),SCURO,.45,.5,w=1.,h=.005)

def corpo(s,vano=False):
    "guscio, montanti, orlo, zoccolo, targhe"
    buca=box((0,.41,0),(.318,.285,.318),.012);k=ALTO/2
    guscio=box((0,k+.020,0),(.358,k-.032,.358),.012);s.a(cut(guscio,buca) if vano else guscio,BLINDO,.5,.35,w=.9,h=.009)
    s.a(U(*[box((x,k+.016,z),(.046,k-.030,.046),.014) for x in(-.358,.358) for z in(-.358,.358)]),SCURO,.45,.5,w=1.,h=.009)
    s.a(cut(box((0,ALTO-.013,0),(.408,.024,.408),.009),box((0,ALTO,0),(.322,.06,.322),.010)),SCURO,.45,.5,w=1.,h=.008)
    s.a(box((0,.066,0),(.408,.028,.408),.010),SCURO,.45,.5,w=1.,h=.009)
    s.a(U(*[box((x,.022,0),(.060,.022,.385),.008) for x in(-.27,.27)]),GOMMA,.9,h=.010)
    scatole(s,[[(.374,ALTO+.013,.374),(.026,.006,.026)]],ORO,.6,.05,.6)   # le piastre d'angolo, dove i petali non arrivano
    # ogni lato: la targa fra due costole, i proiettili, la scritta, le strisce sullo zoccolo
    y=k+.030;s.a(quattro(box((0,y,.360),(.208,.146,.010),.006)),m3(BLINDO,.92),.5,.3,w=.9,h=.007)
    s[-1].imp=.45;scatole(s,[[(x,y,.366),(.016,.190,.014)] for x in(-.264,.264)],SCURO,.45,.5,1.)
    scritta,fine=lettere('ARMI',0,0,.066);z=.3702;ox=-fine/2
    stesa(s,[[(a+ox,b+y-.118) for a,b in f] for f in scritta]+[f for x in(-.070,0,.070) for f in colpo(x,y-.018)],(0,0,z),(1,0,0),(0,1,0),ORO,.62,.3)
    stesa(s,[[(x-.018,.043),(x+.012,.043),(x+.042,.089),(x+.012,.089)] for x in np.linspace(-.255,.225,7)],(0,0,.4082),(1,0,0),(0,1,0),ORO,.62,.3)
    # una maniglia per lato e i bulloni dei montanti
    ym=ALTO-.052;s.a(quattro(U(chain([(-.075,ym,.352),(-.075,ym,.394),(.075,ym,.394),(.075,ym,.352)],.0105),k=.006)),FERRO,.35,.85,w=1.,h=.006)
    s.a(quattro(U(*[cyl((x,q,.398),(x,q,.411),.0115,.003) for x in(-.360,.360) for q in(.17,ALTO-.13)])),FERRO,.35,.85,w=1.,h=.005)

@prop('cassa_armi',3800)
def _(s): corpo(s);petalo(s,QUARTI);serratura(s);s.a(box((0,ALTO+.005,0),(.30,.020,.30),.004),FONDO,.95,h=.012)   # nelle fessure si vede nero, non il vuoto
@prop('cassa_armi_aperta',3200)
def _(s):
    corpo(s,True);s.a(cut(box((0,.32,0),(.322,.235,.322),.006),box((0,.44,0),(.292,.275,.292),.012)),SPUGNA,.95,h=.010,w=.1)
    # il letto di gommapiuma: la sagoma di un fucile in diagonale, tre caricatori
    R=rot(0,45);T=lambda x,z:tuple(np.array((x,.205,z),F)@R.T)
    sagoma=U(*[box(T(x,z),(a,.050,b),.008,R) for x,z,a,b in((-.07,0,.085,.036),(.13,.004,.150,.017),(-.235,.006,.085,.026),(-.045,.062,.020,.050),(-.135,.052,.017,.040))],*[box(T(x,-.115),(.022,.050,.052),.006,R) for x in(-.09,-.02,.05)])
    s.a(cut(box((0,.165,0),(.296,.040,.296),.004),sagoma),SPUGNA,.95,h=.009,w=.1);s.a(box((0,.118,0),(.290,.010,.290),.003),FONDO,.95,h=.014)
@prop('cassa_armi_petalo',1000)
def _(s): petalo(s,QUARTI[:1])
@prop('cassa_armi_serratura',520)
def _(s): serratura(s)

if __name__=='__main__':
    for n,(f,t) in P.items():
        if len(sys.argv)>1 and n not in sys.argv[1:]: continue
        s=L();f(s);build(s,{'m':t},1.,'p_'+n,out=os.environ.get('FUORI','out'))

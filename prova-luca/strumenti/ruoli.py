"""Equipaggiamento che distingue i cinque ruoli: armi, copricapo e carico sulle spalle.
Ogni ruolo deve riconoscersi dalla sagoma, prima ancora che dal colore. man.py mette tutto addosso al corpo comune."""
from sdf import *
from ossa import *
BLK=(.095,.098,.105);GUN=(.185,.19,.205);RUB=(.09,.087,.083);SQ=(.6,.6,.6);STEEL=(.30,.32,.34);BRASS=(.78,.55,.16)
WHITE=(.60,.61,.60);GREEN=(.05,.52,.20);YEL=(.95,.68,.06);ORA=(.95,.38,.05);STRAW=(.40,.37,.23);MOSS=(.235,.265,.145);WOOD=(.30,.21,.13)
# tessuto del giubbotto, tasche, fettucce
VESTE={'assalto':((.27,.28,.29),(.32,.33,.34),(.37,.38,.385)),'medico':((.43,.44,.435),(.50,.51,.50),(.36,.37,.37)),'pesante':((.15,.155,.16),(.20,.205,.21),(.25,.255,.26)),
    'cecchino':((.27,.30,.19),(.32,.345,.22),(.36,.38,.26)),'genio':((.40,.325,.195),(.46,.375,.23),(.35,.29,.18)),
    'esploratore':((.36,.335,.27),(.41,.385,.31),(.45,.42,.345))}
# calcio, impugnatura e paramano: un'arma tutta nera di lontano sparisce
MOBILIO={'assalto':(.42,.355,.245),'medico':(.36,.37,.375),'pesante':(.20,.205,.21),'cecchino':(.36,.355,.22),'genio':(.29,.30,.20),'esploratore':(.42,.37,.27)}
# pelle (solo il taglio degli occhi), passamontagna
VOLTI={'assalto':((.60,.42,.32),(.13,.133,.14),True),'medico':((.60,.42,.32),(.27,.28,.285),True),'pesante':((.60,.42,.32),(.1,.1,.1),True),
    'cecchino':((.30,.30,.19),(.20,.215,.15),True),'genio':((.60,.42,.32),(.14,.14,.13),True),'esploratore':((.44,.28,.19),(.40,.35,.25),True)}

def croce(c,h,w,t,R=None):
    "croce verde del pronto soccorso (la croce rossa e un emblema protetto)"
    R=np.eye(3,dtype=F) if R is None else R
    return U(box(c,(h,w,t),.002,R),box(c,(w,h,t),.002,R))

# --- armi: stesso sistema locale del fucile (+Z canna, +Y alto), stesse impugnature
def mitragliatrice(base):
    s=[x for i,x in enumerate(base) if i not in (3,9,10,11,15,16,17,18,20,21,22,23)];a=lambda sd,c=GUN,r=.45,m=.40,k=0,h=.0022,w=.9,imp=1.4:s.append(Sh(sd,c,r,m,k,h,w,imp))
    a(box((0,.012,.33),(.030,.036,.135),.006));a(box((0,.052,.31),(.027,.008,.10),.004));s[-1].pezzo=SCORRE
    a(cyl((0,.008,.085),(0,.008,.215),.0150),r=.5);a(box((0,.050,.500),(.0085,.012,.0085),.002),BLK,.7,0)   # il tubo del calcio e la gamba della maniglia
    a(cut(cyl((0,.012,.44),(0,.012,.70),.033,.004),*[box((sx*.033,.012,.485+.045*i),(.012,.009,.014),.004) for i in range(5) for sx in(1,-1)],*[box((0,.045,.485+.045*i),(.009,.012,.014),.004) for i in range(5)]),BLK,.5,.5)
    a(cyl((0,.012,.69),(0,.012,.90),.0135),r=.35);a(cut(cone((0,.012,.88),(0,.012,.955),.018,.026),cyl((0,.012,.92),(0,.012,.99),.013)),BLK,.5,.4)
    a(U(box((-.005,-.105,.345),(.058,.062,.058),.010),box((-.005,-.045,.345),(.050,.008,.050),.004)),(.24,.27,.15),.7,.1);s[-1].pezzo=CARICA
    a(U(*[cap((-.032-.004*i,-.040+.012*i,.345-.017),(-.032-.004*i,-.040+.012*i,.345+.017),.0052) for i in range(5)]),BRASS,.3,.9);s[-1].pezzo=CARICA
    a(U(chain([(0,.058,.40),(0,.115,.405),(0,.118,.49),(0,.060,.50)],.0065)),BLK,.7,0)
    a(U(cap((.020,-.018,.74),(.030,-.035,.50),.0075),cap((-.020,-.018,.74),(-.030,-.035,.50),.0075),tor((0,.012,.745),(0,0,1),.018,.006)),BLK,.5,.4)
    return s
def fucile_lungo(base):
    s=[x for i,x in enumerate(base) if i not in (3,9,10,11,15,16,17,18,20,21,22,23)];a=lambda sd,c=GUN,r=.45,m=.40,k=0,h=.002,w=.9,imp=1.6:s.append(Sh(sd,c,r,m,k,h,w,imp))
    a(U(box((0,-.012,.40),(.021,.022,.24),.010),box((0,-.004,.09),(.018,.030,.085),.010),box((0,.034,.09),(.015,.014,.055),.008),k=.012),STRAW,.7,0)
    a(box((0,-.058,.345),(.013,.026,.030),.004),BLK,.6,.2);s[-1].pezzo=CARICA
    a(U(cap((-.012,.016,.222),(-.040,-.002,.214),.0050),ell((-.045,-.005,.2125),(.0090,.0090,.0090))),STEEL,.3,.9);s[-1].pezzo=SCORRE   # la manetta dell'otturatore
    a(cone((0,.012,.60),(0,.012,.99),.0135,.0105),r=.35);a(cyl((0,.012,.96),(0,.012,1.17),.0225,.004),BLK,.6,.3)
    a(U(cyl((0,.090,.21),(0,.090,.46),.0175,.003),cone((0,.090,.42),(0,.090,.50),.0175,.031),cyl((0,.090,.50),(0,.090,.545),.031,.003),cyl((0,.090,.175),(0,.090,.225),.0235,.003),cyl((0,.09,.33),(0,.122,.33),.012),cyl((.0,.09,.33),(.034,.09,.33),.011),*[box((0,.060,z),(.012,.020,.009),.003) for z in(.26,.40)]),BLK,.45,.4)
    a(U(cyl((0,.090,.543),(0,.090,.548),.0275,.001),cyl((0,.090,.171),(0,.090,.176),.020,.001)),(.15,.45,.65),.05,.2,5)
    a(U(cap((.018,-.020,.62),(.030,-.034,.41),.006),cap((-.018,-.020,.62),(-.030,-.034,.41),.006)),BLK,.5,.4)
    for z in(.66,.76,.86): a(disp(cyl((0,.012,z-.022),(0,.012,z+.022),.020,.004),lambda p:.004*noise(p,70.),.005),MOSS,.95,0,2,.003,.1)
    return s
def carabina(base):
    "piu corta, senza silenziatore ne ingranditore: rompifiamma a feritoie"
    s=[x for i,x in enumerate(base) if i not in (10,16,17)]
    s.append(Sh(cut(cyl((0,.010,.690),(0,.010,.752),.0155,.003),cyl((0,.010,.74),(0,.010,.77),.007),*[box((sx*.0155,.010,.722),(.006,.0035,.016),.002) for sx in(1,-1)],box((0,.0255,.722),(.0035,.006,.016),.002)),BLK,.5,.4,0,.0017,.9,1.6));return s
ARMI={'assalto':lambda b:b,'medico':carabina,'genio':carabina,'esploratore':carabina,'pesante':mitragliatrice,'cecchino':fucile_lungo}
# le tre armi che nascono addosso al soldato, e i loro punti: bocca, espulsione, caricatore, manetta (x negativa = la tira la destra), quanto arretra l'otturatore, attacco della cinghia
DI_SERIE={'assalto':'mastino','pesante':'orso','cecchino':'airone'}
PUNTI={'assalto':[(0,.010,.815),(-.018,.014,.31),(0,-.115,.355),(.018,.000,.300),(0,0,-.055),(.018,0,.20)],
    'pesante':[(0,.012,.955),(-.034,.010,.345),(-.005,-.105,.345),(.030,.030,.300),(0,0,-.09),(.018,0,.20)],
    'cecchino':[(0,.012,1.17),(-.018,.014,.31),(0,-.070,.345),(-.045,-.005,.2125),(0,0,-.085),(.018,0,.20)]}

# --- copricapo: H porta dal sistema della testa a quello del corpo
def altyn(ad,H):
    "casco d'acciaio con visiera abbassata e feritoia"
    he=ell((0,.040,-.010),(.130,.138,.150));cav=ell((0,.030,-.006),(.114,.122,.132))
    ad(H(cut(inter(U(he,box((0,-.02,-.055),(.118,.070,.085),.05),k=.03),half((0,-1,0),.085)),cav,box((0,-.04,.13),(.090,.075,.10),.02))),(.185,.19,.20),.42,.35,0,.0032,.9,1.5)
    v=cut(inter(ell((0,-.005,.022),(.128,.135,.148)),box((0,-.012,.12),(.112,.088,.09),.022)),ell((0,-.005,.018),(.115,.122,.134)),box((0,.022,.16),(.070,.0185,.09),.010))
    ad(H(v),(.235,.24,.25),.38,.4,0,.003,1.,1.5);ad(H(inter(ell((0,-.005,.020),(.121,.128,.141)),box((0,.022,.13),(.076,.024,.07),.008))),SQ,.08,.1,7,.003,0)
    ad(H(U(*[cyl((sx*.108,.058,.040),(sx*.138,.058,.040),.021,.004) for sx in(1,-1)],box((0,.090,.128),(.024,.012,.016),.004,rot(-25)))),BLK,.5,.5,0,.0026,.9)
    ad(H(U(*[box((x,-.062,.155),(.004,.016,.012),.002) for x in(-.030,-.015,0,.015,.030)])),BLK,.7,0,0,.0024)
def striscia_altyn(ad,H): ad(H(inter(ell((0,.040,-.010),(.1335,.1415,.1535)),box((0,.17,-.045),(.032,.12,.105),.006))),(.6,.6,.6),.7,0,6,.003,.3)
def cappuccio(ad,H):
    "cappuccio di iuta sfrangiato"
    he=U(ell((0,.045,-.022),(.138,.142,.158)),ell((0,-.075,-.045),(.150,.120,.130)),k=.05);cav=U(ell((0,.000,.030),(.100,.088,.160)),ell((0,-.06,.09),(.088,.115,.14)),k=.03)
    ad(H(disp(cut(he,cav),lambda p:.0055*np.sin(p[...,1]*70+5*noise(p,9.))+.0035*noise(p,34.),.012)),(.25,.275,.165),.97,0,2,.0032,.15,2.6)
    ad(H(inter(disp(grow(he,.0075),lambda p:.0055*np.sin(p[...,1]*70+5*noise(p,9.)),.012),box((0,.10,-.075),(.032,.16,.10),.006))),SQ,.95,0,6,.003,.2,1.4);ad(H(cyl((0,.168,-.085),(0,.200,-.098),.012,.003)),SQ,.3,0,7,.0022,0)
def cappello(ad,H):
    "cappello floscio da giungla con le cuffie sopra: l'unica tesa tonda della squadra"
    tela=(.33,.32,.235)
    cor=inter(U(cone((0,.050,-.012),(0,.085,-.014),.114,.106),ell((0,.080,-.014),(.110,.085,.116)),k=.02),half((0,1,0),.158))
    q=lambda p:ln(np.stack([p[...,0],p[...,2]+.010],-1))
    tesa=S(lambda p:np.maximum(q(p)-.178,np.abs(p[...,1]-.064+.050*(q(p)/.178)**3-.026*np.abs(p[...,0]/.178)**3-.006*np.sin(np.arctan2(p[...,0],p[...,2])*3+1))-.0052),A(-.19,-.01,-.20),A(.19,.11,.18))
    cav=ell((0,.026,-.012),(.098,.104,.106))
    ad(H(disp(cut(U(cor,tesa,k=.012),cav),lambda p:.0028*noise(p,24.),.005)),tela,.95,0,2,.003,.3,1.8)
    ad(H(tor((0,.076,-.012),(0,1,0),.112,.0075,(1,1,1.03))),(.20,.20,.17),.8,0,2,.0028,.3);ad(H(U(*[box((np.sin(a)*.119,.076,np.cos(a)*.122-.012),(.007,.010,.004),.002,rot(0,np.degrees(a))) for a in np.arange(0,6.2,.52)])),(.42,.40,.31),.9,0,2,.0024)
    for sg in(1,-1): ad(H(U(ell((sg*.098,.004,-.010),(.026,.040,.035)),box((sg*.116,.006,-.010),(.009,.028,.022),.008),k=.008)),(.15,.155,.155),.6,h=.0025,w=.8)
    ad(H(chain([(.112,-.012,.008),(.100,-.045,.052),(.058,-.062,.104),(.030,-.060,.114)],.0034)),BLK,.6,0,0,.002)
def frange(ad,pts,seed=3):
    "strisce di tela che pendono dai punti dati; tre colori"
    g=np.random.default_rng(seed);out=[[],[],[]]
    for i,(p,n) in enumerate(pts):
        n=norm(n);d=norm(A(*(g.uniform(-.5,.5,3)))+A(0,-1.1,0)+n*.25);L=g.uniform(.045,.085);p=A(*p)
        out[i%3].append(cone(p+n*.004,p+d*L,g.uniform(.010,.015),.004))
    for o,c in zip(out,(STRAW,MOSS,(.38,.36,.20))): ad(U(*o),c,.97,0,2,.0042,.1,1.3)
def mantello(ad,H,pel,chs,kn):
    "mantella ghillie su spalle e schiena: niente zaino, solo sagoma sfrangiata"
    y1=chs[1]+.245;y0=pel[1]-(.02 if kn else .24);c=A(chs[0],0,chs[2]-.005)
    def f(p):
        t=np.clip((y1-p[...,1])/(y1-y0),0,1);rx=.125+.175*np.sqrt(np.clip(t*2.2,0,1))+.035*t;rz=.105+.125*np.sqrt(np.clip(t*3,0,1))+.05*t
        x=(p[...,0]-c[0])/rx;z=(p[...,2]-c[2])/rz;r=np.sqrt(x*x+z*z)+1e-6;an=np.arctan2(p[...,0]-c[0],-(p[...,2]-c[2]))
        w=.012*np.sin(an*13+t*2)*t;d=np.abs(r-1)*np.minimum(rx,rz)*.9-.0075-w*.4
        lim=2.05-1.0*np.clip(t*1.5,0,1);e=(np.abs(an)-lim)*.18
        hem=y0+.045*np.abs(np.sin(an*7.3))+.03*np.sin(an*17.);return np.maximum(np.maximum(d,e),np.maximum(hem-p[...,1],p[...,1]-y1))
    ad(disp(S(f,A(c[0]-.35,y0-.02,c[2]-.32),A(c[0]+.35,y1+.01,c[2]+.28)),lambda p:.006*noise(p,30.),.01),(.265,.28,.165),.97,0,2,.0055,.15,1.3)
    pts=[];g=np.random.default_rng(7)
    for i in range(66):
        t=g.uniform(.05,.92);an=g.uniform(-1,1)*(1.9-.9*min(1,t*1.5));rx=.13+.175*min(1,(t*2.2))**.5+.035*t;rz=.11+.125*min(1,t*3)**.5+.05*t
        n=A(np.sin(an),.2,-np.cos(an));pts.append(((c[0]+np.sin(an)*rx,y1-t*(y1-y0),c[2]-np.cos(an)*rz),n))
    frange(ad,pts)
    hp=[];
    for i in range(24):
        an=g.uniform(-2.1,2.1);el=g.uniform(-.1,1.2);n=A(np.sin(an)*np.cos(el),np.sin(el),-np.cos(an)*np.cos(el));hp.append((n*A(.138,.142,.158)+A(0,.045,-.022),n))
    ad.osso=HEAD;frange(lambda sd,*a:ad(H(sd),*a),hp,11)

# --- carico sulle spalle e corazza. T porta dal sistema del torace, B da quello dello zaino
def zaino_medico(ad,B,T):
    ad(B(disp(U(box((0,.0,-.070),(.145,.175,.070),.030),box((0,-.03,-.150),(.110,.115,.022),.016),k=.012),lambda p:.003*noise(p,22.),.006)),WHITE,.85,0,2,.004,.1,1.3)
    ad(B(U(*[box((x,0,-.072),(.012,.179,.074),.02) for x in(-.122,.122)])),(.10,.30,.17),.9,0,2,.0032,.1)
    ad(B(croce((0,-.03,-.174),.080,.027,.004)),GREEN,.7,0,0,.0026,.1)
    ad(B(U(cap((-.13,.215,-.065),(.13,.215,-.065),.042),*[tor((x,.215,-.065),(1,0,0),.042,.005) for x in(-.075,.075)])),(.62,.60,.52),.95,0,2,.0035)
    ad(B(box((0,.120,-.142),(.075,.022,.005),.002)),SQ,.9,0,6,.0028);ad(B(box((0,.088,-.142),(.070,.006,.006),.002)),SQ,.3,0,7,.0022,0)
    for sx in(1,-1): ad(B(croce((sx*.146,.02,-.072),.045,.015,.004,rot(0,90))),GREEN,.7,0,0,.0026,.1)
def fascia_medico(ad,H,shL,eL,shR,eR):
    band=lambda sd,k=0:ad(sd,WHITE,.9,0,2,.0028,.1)
    for a_,e_,ad.osso in((shL,eL,AL),(shR,eR,AR)):
        u=norm(e_-a_);c=a_*.45+e_*.55;band(cut(cyl(c-u*.034,c+u*.034,.0695,.006),cyl(c-u*.05,c+u*.05,.050)))
    ad.osso=HEAD
    he=ell((0,.048,-.012),(.1155,.1215,.1365));ad(H(cut(inter(he,box((0,.105,-.012),(.2,.030,.2),.004)),ell((0,.048,-.012),(.110,.116,.131)))),WHITE,.85,0,0,.0028,.15,1.4)
    for sx in(1,-1): ad(H(croce((sx*.1085,.105,-.012),.026,.0085,.006,rot(0,90,0))),GREEN,.7,0,0,.002,.1)
def corazza(ad,B,T,chs,shL,eL,shR,eR,hipL,kL,hipR,kR,pel):
    P=(.21,.215,.225)
    pl=U(box((0,.050,.205),(.150,.105,.026),.022),box((0,-.090,.200),(.128,.050,.024),.018),box((0,-.165,.185),(.110,.034,.020),.014),k=.004)
    ad(T(pl),P,.45,.65,0,.0036,.9,1.5);ad(T(U(*[cyl((x,y,.228),(x,y,.235),.009,.002) for x in(-.125,.125) for y in(-.03,.13)])),STEEL,.35,.9,0,.0024,.8)
    ad(T(box((0,.090,.232),(.060,.022,.004),.002)),(.6,.6,.6),.8,0,3,.0026,.2)
    ad(T(cut(cone((0,.175,-.010),(0,.255,-.004),.165,.150),cone((0,.150,-.010),(0,.30,.0),.140,.132),box((0,.40,0),(.3,.115,.3),.01))),(.17,.18,.18),.6,.4,0,.004,.8)
    for a_,e_,sg in((shL,eL,1),(shR,eR,-1)):
        ad.osso=AL if sg>0 else AR
        u=norm(e_-a_);o=norm(A(sg,.45,0)-u*np.dot(u,A(sg,.45,0))*.6)
        # spallacci a lamelle: tre piastre sovrapposte che scendono sul braccio
        f=norm(np.cross(o,u));R=np.stack([o,-u,f],1)
        for j in range(3):
            c=a_+u*(-.022+.050*j)+o*(.012-.004*j);q=xf(U(box((.040,0,0),(.050-.004*j,.036,.098-.007*j),.030)),R,c)
            ad(cut(q,xf(box((.020,-.02,0),(.056-.004*j,.05,.086-.007*j),.026),R,c)),((.6,.6,.6),(.20,.205,.215),(.17,.175,.185))[j],.55 if j else .7,.3 if j else 0,0 if j else 6,.0034,1.,1.4)
        x=norm(A(sg,.35,.1));ad(xf(box((.103,-.0,0),(.004,.020,.045),.003),R,a_-u*.022),(.6,.6,.6),.8,0,3,.0028,.2)
    for h_,k_,sg in((hipL,kL,1),(hipR,kR,-1)):
        ad.osso=TL if sg>0 else TR
        u=norm(k_-h_);f=norm(A(0,0,1)-u*u[2] if abs(u[2])<.8 else A(0,1,0)-u*u[1]);R=np.stack([np.cross(-u,f),-u,f],1);ad(disp(box(h_*.50+k_*.50+f*.088,(.066,.105,.013),.012,R),lambda p:.0012*noise(p,28.),.002),(.19,.195,.205),.5,.35,0,.0034,.9,9.)
    ad.osso=PEL
    ad(disp(box(pel+A(0,-.075,.150),(.075,.080,.012),.012),lambda p:.0012*noise(p,28.),.002),(.19,.195,.205),.5,.35,0,.0034,.9,9.)
    ad.osso=CHS
    # cassa munizioni rigida sulla schiena
    ad(B(U(box((0,.005,-.070),(.150,.150,.070),.012),box((0,.160,-.070),(.140,.016,.062),.006))),(.215,.235,.165),.6,.2,0,.0038,.8,1.3)
    ad(B(U(*[box((x,.0,-.070),(.010,.156,.075),.004) for x in(-.095,.095)],box((0,.165,-.144),(.030,.018,.006),.003))),BLK,.6,.2,0,.0032,.7)
    ad(B(box((0,.035,-.143),(.060,.036,.004),.002)),SQ,.8,0,6,.0028,.4);ad(B(box((0,-.040,-.143),(.060,.006,.005),.002)),SQ,.3,0,7,.0022,0)
def nastro(ad,p0,p1,p2):
    "nastro di munizioni dalla cassa all'arma"
    p0,p1,p2=(np.asarray(q,F) for q in(p0,p1,p2));c=lambda t:(1-t)**2*p0+2*t*(1-t)*p1+t*t*p2;o=[]
    for i in range(26):
        t=i/25;d=norm(c(min(1,t+.02))-c(max(0,t-.02)));x=norm(np.cross(d,(.2,1,.1)));o.append(cap(c(t)-x*.022,c(t)+x*.022,.0068))
    ad(U(*o),BRASS,.35,.5,0,.0028,.6,3.)
def zaino_genio(ad,B,T):
    ad(B(disp(box((0,-.005,-.060),(.125,.150,.060),.022),lambda p:.003*noise(p,24.),.006)),(.34,.28,.17),.93,0,8,.004,.15,1.2);ad(B(box((-.005,.112,-.121),(.058,.030,.004),.002)),SQ,.9,0,6,.0028);ad(B(box((-.005,.070,-.122),(.050,.006,.005),.002)),SQ,.3,0,7,.0022,0)
    ad(B(U(*[box((x,.0,-.062),(.007,.156,.064),.003) for x in(-.07,.07)])),BLK,.9,0,2,.0032,.1)
    # pala: manico di legno in diagonale, lama in alto oltre la spalla
    a_,b_=A(.075,-.24,-.145),A(-.125,.40,-.105);u=norm(b_-a_);f=norm(A(0,.05,-1)-u*np.dot(u,A(0,.05,-1)));R=np.stack([np.cross(u,f),u,f],1);c=b_+u*.085
    ad(B(cap(a_,b_,.0135)),WOOD,.75,0,0,.0032,.5);ad(B(cap(a_-R[:,0]*.042,a_+R[:,0]*.042,.013)),WOOD,.75,0,0,.0032,.5)
    bl=xf(U(box((0,0,0),(.074,.066,.0065),.006),ell((0,.060,0),(.074,.085,.0075)),box((0,-.066,0),(.074,.007,.013),.004),cone((0,-.10,0),(0,.05,.0),.019,.009),k=.006),R,c)
    ad(B(bl),(.20,.205,.215),.45,.5,0,.003,1.,1.6)
    # matassa di cavo arancione e mine a disco
    ad(B(U(*[tor((.045,-.035+.0,-.135-.012*i),(0,0,1),.068-.004*(i%2),.0095) for i in range(3)])),(.62,.25,.05),.6,0,0,.0034,.1,1.3)
    for i in range(2): ad(B(U(cyl((0,-.205-.038*i,-.065),(0,-.172-.038*i,-.065),.092,.006),cyl((0,-.172-.038*i,-.065),(0,-.166-.038*i,-.065),.040,.003))),(.27,.30,.14) if i else (.32,.35,.17),.6,.2,0,.0036,.7)
    # bretelle ad alta visibilita
    for sx in(1,-1): ad(T(strap([(sx*.088,-.02,.158),(sx*.090,.135,.150),(sx*.100,.212,.075),(sx*.100,.232,.0),(sx*.092,.200,-.095)],[A(0,.1,1),A(0,.5,1),A(0,1,.5),A(0,1,-.3)],.040,.012)),(.66,.43,.07),.85,0,2,.0032,.2)
    # tenaglia al fianco
    ad(T(U(cap((-.165,-.10,.055),(-.170,-.27,.060),.010),cap((-.165,-.10,.055),(-.195,-.27,.045),.010))),(.75,.10,.05),.5,0,0,.003,.4)
def zaino_esploratore(ad,B,T):
    "zaino stretto con il treppiede chiuso e la telecamera che sporge oltre la spalla"
    ad(B(disp(U(box((0,-.03,-.060),(.108,.140,.056),.026),box((0,-.075,-.122),(.080,.070,.020),.013),k=.012),lambda p:.003*noise(p,22.),.006)),(.25,.255,.235),.93,0,8,.004,.12,1.2);ad(B(box((.052,.045,-.118),(.036,.026,.005),.002)),SQ,.9,0,6,.0028);ad(B(box((.052,.008,-.118),(.034,.006,.006),.002)),SQ,.3,0,7,.0022,0)
    ad(B(U(*[box((x,-.03,-.062),(.008,.146,.060),.003) for x in(-.062,.062)])),(.40,.37,.28),.85,0,2,.0032,.2)
    for x in(-.030,0,.030): ad(B(U(cap((x*1.5-.045,-.20,-.135),(x*.6-.045,.250,-.105),.0115),cyl((x*1.5-.045,-.215,-.136),(x*1.5-.045,-.185,-.134),.016))),STEEL,.35,.85,0,.003,.7,1.4)
    ad(B(cyl((-.045,.235,-.108),(-.045,.285,-.104),.034,.006)),BLK,.5,.4,0,.003,.8)
    ad(B(U(box((-.045,.345,-.085),(.050,.052,.092),.012),box((-.045,.408,-.105),(.012,.010,.050),.004),k=.004)),(.30,.33,.35),.45,.3,0,.0028,1.,1.8)
    ad(B(U(cyl((-.045,.345,.000),(-.045,.345,.050),.036,.005),tor((-.045,.345,.050),(0,0,1),.034,.006))),BLK,.4,.4,0,.0026,.9,1.6)
    ad(B(cyl((-.045,.345,.044),(-.045,.345,.053),.027,.002)),SQ,.05,.2,7,.0024,0)
    ad(B(cyl((-.085,.385,-.150),(-.085,.385,-.146),.007)),(1.,.15,.08),.2,0,5,.002)
    ad(B(cap((.085,.08,-.070),(.105,.46,-.080),.0050)),BLK,.6,.2,0,.0028,.4)
    for sx in(1,-1): ad(T(strap([(sx*.088,-.02,.158),(sx*.090,.135,.150),(sx*.100,.212,.075),(sx*.100,.232,.0),(sx*.092,.200,-.095)],[A(0,.1,1),A(0,.5,1),A(0,1,.5),A(0,1,-.3)],.030,.012)),(.40,.37,.28),.8,0,2,.0032,.2)

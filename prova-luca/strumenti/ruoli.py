"""Equipaggiamento che distingue i cinque ruoli: armi, copricapo e carico sulle spalle.
Ogni ruolo deve riconoscersi dalla sagoma, prima ancora che dal colore. man.py mette tutto addosso al corpo comune."""
from sdf import *
from ossa import *
BLK=(.095,.098,.105);GUN=(.185,.19,.205);RUB=(.09,.087,.083);SQ=(.6,.6,.6);STEEL=(.30,.32,.34);BRASS=(.78,.55,.16)
WHITE=(.60,.61,.60);GREEN=(.05,.52,.20);YEL=(.95,.68,.06);ORA=(.95,.38,.05);STRAW=(.40,.37,.23);MOSS=(.235,.265,.145);WOOD=(.30,.21,.13)
# tessuto del giubbotto, tasche, fettucce
VESTE={'assalto':((.375,.355,.315),(.43,.41,.365),(.50,.48,.43)),'medico':((.43,.44,.435),(.50,.51,.50),(.36,.37,.37)),'pesante':((.19,.19,.19),(.25,.25,.245),(.33,.325,.31)),
    'cecchino':((.27,.30,.19),(.32,.345,.22),(.36,.38,.26)),'genio':((.40,.325,.195),(.46,.375,.23),(.35,.29,.18)),
    'esploratore':((.36,.335,.27),(.41,.385,.31),(.45,.42,.345)),
    'cinofilo':((.285,.195,.145),(.345,.245,.18),(.42,.33,.24)),'granatiere':((.205,.20,.165),(.25,.24,.195),(.33,.31,.25)),
    'ombra':((.135,.140,.155),(.19,.195,.215),(.29,.295,.32)),'comandante':((.255,.275,.215),(.31,.33,.26),(.45,.42,.31)),
    'guastatore':((.215,.205,.195),(.47,.33,.13),(.30,.285,.27))}
# calcio, impugnatura e paramano: un'arma tutta nera di lontano sparisce
MOBILIO={'assalto':(.42,.355,.245),'medico':(.36,.37,.375),'pesante':(.20,.205,.21),'cecchino':(.36,.355,.22),'genio':(.29,.30,.20),'esploratore':(.42,.37,.27),'cinofilo':(.42,.37,.27),'granatiere':(.29,.30,.20),'ombra':(.15,.16,.185),'comandante':(.30,.21,.13),'guastatore':(.36,.26,.12)}
# pelle (solo il taglio degli occhi), passamontagna
VOLTI={'assalto':((.60,.42,.32),(.13,.133,.14),True),'medico':((.60,.42,.32),(.27,.28,.285),True),'pesante':((.60,.42,.32),(.1,.1,.1),True),
    'cecchino':((.30,.30,.19),(.20,.215,.15),True),'genio':((.60,.42,.32),(.14,.14,.13),True),'esploratore':((.44,.28,.19),(.40,.35,.25),True),
    'cinofilo':((.60,.42,.32),(.115,.075,.05),False),'granatiere':((.60,.42,.32),(.15,.145,.125),True),
    'ombra':((.60,.42,.32),(.075,.080,.095),True),'comandante':((.60,.42,.32),(.42,.41,.39),False),'guastatore':((.60,.42,.32),(.17,.165,.16),True)}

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
ARMI={'assalto':lambda b:b,'medico':carabina,'genio':carabina,'esploratore':carabina,'cinofilo':carabina,'granatiere':carabina,'ombra':carabina,'comandante':carabina,'guastatore':carabina,'soccorritore':carabina,'medico_tattico':carabina,'pesante':mitragliatrice,'cecchino':fucile_lungo}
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

# --- Cinofilo (v0.77): berretto, barba, manica da morso e la base del cane sulle spalle
GIALLO_CANE=(.86,.55,.05)
def berretto(ad,H,face,pelo):
    "berretto con la visiera curva, cuffia da un lato solo e la barba: l'unico a faccia scoperta"
    tela=(.20,.205,.20);cor=inter(U(ell((0,.060,-.012),(.106,.104,.116)),cone((0,.045,-.012),(0,.075,-.014),.108,.106),k=.02),half((0,-1,0),-.030))
    vis=S(lambda p:np.maximum(np.maximum(np.abs(p[...,1]-.062+.32*(p[...,2]-.09)+2.6*p[...,0]**2)-.0046,ln(np.stack([p[...,0]*1.02,p[...,2]-.090],-1))-.088),.060-p[...,2]),A(-.10,-.02,.055),A(.10,.10,.19))
    ad(H(disp(cut(U(cor,vis,k=.008),ell((0,.026,-.012),(.096,.104,.104))),lambda p:.0014*noise(p,30.),.004)),tela,.95,0,2,.0026,.3,1.6)
    ad(H(U(*[inter(grow(cor,.0022),box((0,.12,-.012),(.0016,.08,.2),.001,rot(0,a))) for a in(0,60,120)],cyl((0,.160,-.012),(0,.168,-.012),.008,.003))),(.13,.135,.13),.9,0,2,.0022)
    ad(H(inter(grow(cor,.0040),box((0,.092,.11),(.034,.021,.05),.006))),SQ,.95,0,6,.0024,.2,1.3);ad(H(inter(grow(cor,.0036),box((0,.150,-.030),(.040,.03,.060),.006))),SQ,.95,0,6,.0026,.2,1.3)
    ad(H(tor((0,.088,-.014),(1,0,0),.100,.0065,(1,1,1))),BLK,.6,.2,0,.0024)   # l'archetto della cuffia
    ad(H(U(ell((.096,.004,-.012),(.026,.040,.036)),box((.114,.006,-.012),(.009,.028,.024),.008),k=.008)),(.15,.155,.155),.6,0,0,.0025,.8);ad(H(chain([(.112,-.012,.008),(.100,-.045,.052),(.058,-.062,.104),(.030,-.060,.114)],.0034)),BLK,.6,0,0,.002)
    ad(H(U(cap((.118,.030,-.020),(.128,.215,-.050),.0042),cyl((.128,.210,-.050),(.1285,.226,-.051),.0068))),BLK,.6,.2,0,.0024,.5)
    ad(H(box((-.094,.012,-.012),(.007,.024,.018),.006)),BLK,.8,0,0,.0024)
    barba=inter(disp(grow(face,.0105),lambda p:.0042*noise(p,85.)+.0030*noise(p*A(1,.35,1),130.),.010),S(lambda p:np.maximum(np.maximum(p[...,1]+.022-.55*np.maximum(0,np.abs(p[...,0])-.030),-.012-p[...,2]),-(ell((0,-.054,.098),(.021,.0065,.022))(p))),A(-.11,-.14,-.02),A(.11,.03,.14)))
    ad(H(barba),pelo,.95,0,4,.0026,.1,1.8);ad(H(U(*[cap((sg*.018,.052,.090),(sg*.050,.056,.074),.0055) for sg in(1,-1)],ell((0,-.030,.101),(.027,.0072,.0105)))),pelo,.95,0,4,.0024,.1,1.4)
def manica(ad,eL,wL):
    "manica imbottita da addestramento sull'avambraccio sinistro"
    d=norm(wL-eL);a=eL+d*.020;b=wL-d*.030;ad.osso=FL;IUTA=(.47,.36,.20)
    m=disp(cone(a,b,.079,.063),lambda p:.0035*np.sin((p-a)@d*150+noise(p,14.)*1.2)+.0035*noise(p,30.),.010)
    ad(m,IUTA,.97,0,2,.0032,.2,2.2);ad(U(*[fascia(cone(a,b,.079,.063),a+(b-a)*q,d,.010,.0070) for q in(.12,.50,.88)]),BLK,.9,0,2,.003,.2,1.5)
    ad(U(*[fascia(cone(a,b,.079,.063),a+(b-a)*q,d,.006,.0095) for q in(.31,)]),SQ,.95,0,6,.0028)
def zaino_cinofilo(ad,B,T):
    "telaio di ricarica del cane: due rotaie, le batterie, il tamburo del cavo e la parabola"
    ad(B(U(box((0,.0,-.035),(.112,.165,.026),.012),*[box((sx*.088,.005,-.078),(.013,.185,.017),.005) for sx in(1,-1)],*[box((0,y,-.076),(.088,.011,.012),.004) for y in(-.150,.150)],k=.004)),(.17,.175,.18),.55,.45,0,.0030,.9,1.5)
    for y in(-.092,-.018): ad(B(cut(box((0,y,-.092),(.068,.032,.034),.009),*[box((x,y,-.127),(.005,.022,.006),.002) for x in(-.040,-.020,0,.020,.040)])),GIALLO_CANE,.6,.05,0,.0028,.9,1.5)
    for y in(-.092,-.018): ad(B(U(*[box((sx*.060,y,-.1235),(.004,.018,.004),.0015) for sx in(1,-1)])),SQ,.3,0,7,.0022,0)
    ad(B(U(cyl((-.050,.082,-.090),(.050,.082,-.090),.044,.004),*[cyl((x-.004,.082,-.090),(x+.004,.082,-.090),.053,.003) for x in(-.052,.052)])),(.12,.12,.125),.7,.2,0,.0028,.7,1.4);ad(B(U(*[tor((x,.082,-.090),(1,0,0),.0445,.0042) for x in np.arange(-.040,.041,.0088)])),(.62,.24,.05),.7,0,0,.0024,.1)
    ad(B(U(cap((-.088,.185,-.078),(-.088,.285,-.078),.0085),cut(ell((-.088,.330,-.070),(.066,.066,.030)),ell((-.088,.330,-.030),(.060,.060,.036))),cap((-.088,.330,-.090),(-.088,.330,-.030),.0050),ell((-.088,.330,-.028),(.010,.010,.010)))),(.32,.33,.33),.5,.35,0,.0026,.9)
    ad(B(U(cap((.088,.185,-.078),(.094,.420,-.092),.0046),ell((.094,.424,-.092),(.0085,.0085,.0085)))),BLK,.6,.2,0,.0026,.4);ad(B(box((0,.150,-.0905),(.058,.0075,.004),.002)),SQ,.95,0,6,.0026)
    ad(T(U(box((.052,.098,.176),(.050,.036,.010),.005),box((.052,.140,.172),(.012,.010,.006),.003))),(.14,.145,.15),.55,.2,0,.0024,.8);ad(T(box((.052,.099,.1875),(.041,.027,.0016),.001)),(.20,.75,.55),.15,0,5,.0018)   # il comando del cane

# --- Granatiere (v0.77): visiera alzata, bandoliera, tubi nello zaino, il lanciagranate a tamburo sul dorso
PUNTE=((1.,.38,.04),(.72,.07,.05),(.40,.66,.86))   # esplosivo, incendiario, stordente: gli stessi colori di Lanciagranate.COLORI
def granata40(c,d,R=.0185,l=.030,punta=0):
    "colpo da quaranta: bossolo, fascia, ogiva. Restituisce i pezzi [(forma, colore, ruvido, metallo)]"
    c=np.asarray(c,F);d=norm(d);return [(U(cyl(c-d*l,c+d*l*.35,R,.003),cyl(c-d*(l+.004),c-d*(l-.003),R*1.10,.002)),BRASS,.35,.85),(U(cyl(c+d*l*.35,c+d*l*.75,R*.97,.002),cone(c+d*l*.8,c+d*l*1.35,R*.93,R*.55),k=.004),PUNTE[punta%3],.5,.05)]
def visiera_alzata(ad,H):
    "lo schermo da scoppio, alzato sopra la fronte"
    V=rot(-58);P=lambda sd:H(xf(sd,V,(0,.062,.010)))
    g=cut(inter(ell((0,-.010,.012),(.137,.150,.158)),box((0,-.030,.115),(.115,.082,.085),.020)),ell((0,-.010,.010),(.1315,.1445,.1520)))
    ad(P(g),(.30,.20,.07),.08,.25,5,.0028,0);ad(P(cut(grow(g,.0025),box((0,-.030,.12),(.103,.070,.10),.016))),BLK,.6,.2,0,.0026,.8)
    ad(H(U(*[cyl((sx*.112,.060,.010),(sx*.137,.060,.010),.021,.004) for sx in(1,-1)])),(.32,.33,.33),.4,.6,0,.0026,.9)
def bandoliera(ad,T,pel):
    "i colpi di traverso sul petto e tre sul fianco"
    a,b=A(.118,.150,.150),A(-.132,-.075,.196);d=norm(b-a);n=norm(A(-.05,.10,1));lat=norm(np.cross(n,d))
    ad(T(strap([a-d*.050+A(0,0,-.060),a,a*.5+b*.5+n*.012,b,b+d*.040+A(0,0,-.090)],[norm(n+A(0,.8,0)),n,n,norm(n+A(-.6,0,0))],.060,.007)),(.30,.21,.12),.9,0,2,.0030,.4,1.3)
    for i in range(6):
        c=a+(b-a)*((i+.35)/6.)+n*(.022+.012*np.sin(np.pi*(i+.35)/6.))
        for sd,col,r,m in granata40(c,-lat if lat[1]<0 else lat,.0190,.029,i): ad(T(sd),col,r,m,0,.0024,.6,1.3)
        ad(T(fascia(cyl(c-lat*.05,c+lat*.05,.0190),c-(-lat if lat[1]<0 else lat)*.010,lat,.0065,.0035)),(.36,.26,.15),.9,0,2,.0024)
    osso=ad.osso;ad.osso=PEL
    for i,an in enumerate((74,92,110)):
        r_=np.radians(an);c=pel+A(np.sin(r_)*.232,.010,np.cos(r_)*.196)
        for sd,col,r,m in granata40(c,(0,1,0),.0190,.030,i): ad(sd,col,r,m,0,.0024,.6,1.3)
    ad.osso=osso
def zaino_granatiere(ad,B,T):
    "cassetta stretta con tre tubi di colpi che sporgono"
    ad(B(disp(box((0,-.040,-.050),(.108,.118,.044),.016),lambda p:.0025*noise(p,24.),.005)),(.20,.195,.16),.93,0,8,.0038,.2,1.2)
    for i,x in enumerate((-.062,0,.062)):
        ad(B(cyl((x,-.10,-.050),(x,.125,-.050),.027,.004)),(.165,.165,.15),.7,.1,0,.0028,.7)
        for sd,col,r,m in granata40((x,.128,-.050),(0,1,0),.0215,.030,i): ad(B(sd),col,r,m,0,.0024,.6,1.3)
    ad(B(box((0,-.132,-.095),(.070,.012,.004),.002)),SQ,.95,0,6,.0026);ad(B(box((0,-.108,-.095),(.050,.005,.004),.002)),SQ,.3,0,7,.0020,0)
def lanciagranate(a,scorre=None):
    "sei colpi nel tamburo, canna corta. Stesso sistema delle altre armi. scorre: l'osso del tamburo"
    OLI=(.235,.245,.165);c=A(0,-.012,.352)
    a(cut(cyl((0,-.012,.292),(0,-.012,.412),.0640,.004),*[cyl((np.sin(t)*.070,-.012+np.cos(t)*.070,.330),(np.sin(t)*.070,-.012+np.cos(t)*.070,.42),.0125) for t in np.radians(np.arange(30,390,60))]),STEEL,.40,.75)
    for i,t in enumerate(np.radians(np.arange(0,360,60))): p=c+A(np.sin(t)*.0385,np.cos(t)*.0385,0);a(cyl(p+A(0,0,-.066),p+A(0,0,-.058),.0175,.002),BRASS,.35,.85)
    a(U(cyl((0,-.012,.272),(0,-.012,.288),.060,.004),box((0,-.004,.262),(.024,.040,.020),.008),k=.010),OLI,.6,.15);a(U(cyl((0,-.012,.414),(0,-.012,.428),.060,.004),box((0,.055,.350),(.014,.0085,.090),.004),k=.004),OLI,.6,.15)
    a(cut(U(cyl((0,.0265,.420),(0,.0265,.660),.0275,.003),*[tor((0,.0265,z),(0,0,1),.0275,.0045) for z in(.450,.640)]),cyl((0,.0265,.60),(0,.0265,.68),.0205)),BLK,.5,.4)
    a(U(*[box((0,.0265,.485+.026*i),(.0295,.0060,.0075),.002) for i in range(6)]),OLI,.65,.1)
    a(cone((0,.004,.529),(0,-.092,.522),.0150,.0160),BLK,.8,0);a(cone((0,-.036,.252),(0,-.114,.220),.0165,.0175),BLK,.8,0)
    a(U(chain([(0,-.040,.262),(0,-.068,.268),(0,-.071,.292),(0,-.058,.300)],.0030),chain([(0,-.036,.280),(0,-.050,.284),(0,-.058,.279)],.0028)),BLK,.5,.4)
    a(U(cyl((0,.004,.060),(0,.004,.250),.0140),box((0,-.004,.052),(.0150,.034,.042),.009),box((0,-.028,.110),(.0105,.0090,.052),.005),k=.010),OLI,.6,.15);a(box((0,-.008,.0045),(.0170,.052,.0075),.005),RUB,.95,0)
    a(U(box((0,.080,.345),(.020,.018,.026),.005),box((0,.068,.345),(.013,.010,.034),.003)),BLK,.5,.3);a(box((0,.082,.3725),(.0135,.0115,.0012),.0005),(.75,.20,.06),.05,.2,5)
def lancia_dorso(s,T):
    "lo stesso, di traverso sulla schiena: un file a parte (lancia_dorso), sparisce quando ce l'ha in mano"
    R_=np.stack([norm(A(0,0,-1)),norm(A(.80,-.60,0)),norm(np.cross(A(0,0,-1),A(.80,-.60,0)))],1).astype(F);R_=R_ if np.linalg.det(R_)>0 else R_*A(-1,1,1)
    d=R_[:,2];o=A(0,.02,-.292)-d*.35
    def a(sd,c=GUN,r=.45,m=.40,k=0,h=.0024,w=.9,imp=1.5): x=Sh(T(xf(sd,R_,o)),c,r,m,k,h,w,imp);x.bone=CHS;x.va='lancia_dorso';s.append(x)
    lanciagranate(a)

# --- Ombra (v0.80): cappuccio a punta, visore a fessura, mantellina strappata e due lame incrociate. Niente zaino: e il piu stretto di tutti
NOTTE=(.105,.115,.145);LAMA=(.42,.44,.47)
def cappuccio_ombra(ad,H,face):
    "cappuccio liscio, a punta dietro, e una maschera con la fessura accesa"
    he=U(ell((0,.045,-.020),(.128,.134,.146)),cone((0,.110,-.060),(0,.150,-.190),.085,.018),ell((0,-.080,-.040),(.142,.105,.122)),k=.045)
    cav=U(ell((0,.006,.040),(.090,.098,.150)),ell((0,-.065,.080),(.082,.095,.130)),k=.03);becco=U(cap((-.070,.112,.088),(0,.128,.122),.0105),cap((.070,.112,.088),(0,.128,.122),.0105),k=.02)
    ad(H(disp(cut(U(he,becco,k=.022),cav),lambda p:.0034*np.sin(p[...,1]*46+4*noise(p,7.))+.0014*noise(p,34.),.008)),NOTTE,.93,0,2,.0032,.25,2.6)
    orlo=S(lambda p:ln(np.stack([U(he,becco,k=.022)(p),cav(p)],-1))-.0052,A(-.16,-.17,-.06),A(.16,.16,.17));ad(H(orlo),(.19,.20,.235),.9,0,2,.0028,.2)
    m=cut(inter(grow(face,.0125),S(lambda p:np.maximum(p[...,1]-.052,.004-p[...,2]),A(-1,-1,-1),A(1,1,1))),grow(face,.004),box((0,.020,.105),(.062,.0085,.060),.003),*[box((sg*x,-.050-.010*i,.10),(.012,.0022,.05),.001,rot(0,0,-sg*22)) for sg in(1,-1) for x in(.026,) for i in range(3)])
    ad(H(m),(.125,.130,.145),.42,.25,0,.0021,1.,1.8);ad(H(inter(grow(face,.0085),box((0,.020,.09),(.064,.0100,.060),.003))),SQ,.25,0,7,.0019,0,1.6)
def lame_ombra(ad,B,T):
    "due lame ricurve in croce sulla schiena, i manici sopra le spalle"
    ad(B(U(box((0,.02,-.012),(.085,.125,.012),.010),box((0,-.105,-.014),(.060,.016,.014),.005),k=.006)),(.10,.105,.115),.7,.1,0,.0030,.7)
    for sg in(1,-1):
        z=-.034-.016*(sg<0);a_=A(-sg*.135,-.185,z);b_=A(sg*.118,.215,z);u=norm(b_-a_);x=norm(np.cross(A(0,0,1),u));R=np.stack([x,u,A(0,0,1)],1);c=(a_+b_)/2
        fo=S(lambda p:np.maximum(np.maximum(np.abs(p[...,0]-.55*(p[...,1]+.02)**2)-.021*np.clip(1.2-np.abs(p[...,1])/.27,.25,1),np.abs(p[...,1])-.235),np.abs(p[...,2])-.0085),A(-.06,-.24,-.01),A(.10,.24,.01))
        ad(B(xf(fo,R,c)),(.075,.078,.085),.6,.1,0,.0028,.8,1.4);ad(B(xf(U(*[box((.55*(y+.02)**2,y,0),(.024,.007,.0105),.002) for y in(-.12,.06,.20)]),R,c)),(.24,.25,.28),.4,.6,0,.0024,.8)
        ad(B(cap(b_+u*.012,b_+u*.125,.0125)),(.16,.13,.11),.9,0,2,.0024,.4,1.5);ad(B(U(box(b_+u*.004,(.030,.0065,.012),.003,R),ell(b_+u*.132,(.015,.013,.015)))),LAMA,.3,.85,0,.0022,.8,1.5);ad(B(tor(b_+u*.106,u,.0125,.0045)),SQ,.3,0,7,.0020,0)
    for sx in(1,-1): ad(T(strap([(sx*.088,-.02,.158),(sx*.090,.135,.150),(sx*.100,.212,.075),(sx*.100,.232,.0),(sx*.092,.200,-.095)],[A(0,.1,1),A(0,.5,1),A(0,1,.5),A(0,1,-.3)],.026,.012)),(.19,.20,.235),.85,0,2,.0030,.2)
def mantellina(ad,chs):
    "corta e a brandelli: copre le spalle e scende dietro in due code"
    y1=chs[1]+.240;c=A(chs[0],0,chs[2]-.005)
    def f(p):
        t=np.clip((y1-p[...,1])/.42,0,1);rx=.118+.145*np.sqrt(np.clip(t*2.6,0,1))+.02*t;rz=.100+.090*np.sqrt(np.clip(t*3,0,1))+.045*t
        x=(p[...,0]-c[0])/rx;z=(p[...,2]-c[2])/rz;r=np.sqrt(x*x+z*z)+1e-6;an=np.arctan2(p[...,0]-c[0],-(p[...,2]-c[2]))
        d=np.abs(r-1+.035*np.sin(an*9+t*3)*t)*np.minimum(rx,rz)*.9-.0062;lim=2.35-1.35*np.clip(t*1.7,0,1);e=(np.abs(an)-lim)*.18
        hem=y1-.40+.16*np.exp(-(an/.16)**2)+.060*np.abs(np.sin(an*4.6+.6))+.018*np.sin(an*19.);return np.maximum(np.maximum(d,e),np.maximum(hem-p[...,1],p[...,1]-y1))*.8
    ad(disp(S(f,A(c[0]-.32,y1-.46,c[2]-.28),A(c[0]+.32,y1+.01,c[2]+.26)),lambda p:.0022*noise(p,26.),.006),NOTTE,.95,0,2,.0042,.2,1.5)
def cosciali_ombra(ad,hipL,kL):
    "tre pugnali da lancio sulla coscia sinistra"
    ad.osso=TL;u=norm(kL-hipL);x=norm(A(1,0,.25)-u*np.dot(u,A(1,0,.25)));Rz=np.stack([np.cross(-u,x),-u,x],1);c=hipL+u*.150+x*.100
    ad(box(c,(.046,.060,.006),.005,Rz),(.10,.105,.115),.85,0,2,.0028,.3);ad(U(*[box(c+x*.010+Rz[:,0]*q-u*.004,(.0085,.050,.0035),.002,Rz) for q in(-.028,0,.028)]),LAMA,.3,.85,0,.0022,.9,1.4)
    ad(U(*[tor(c+x*.010+Rz[:,0]*q-u*.066,x,.0085,.0028) for q in(-.028,0,.028)]),LAMA,.3,.85,0,.0018,.6,1.4)

# --- Comandante (v0.80): basco di traverso, baffi, sigaro, spalline, binocolo e la radio col gagliardetto
VINO=(.36,.060,.075)
def basco(ad,H,face,pelo):
    "basco che cade a destra, fregio, basette e baffi; sigaro all'angolo della bocca"
    fa=inter(ell((0,.050,-.010),(.104,.108,.116)),box((0,.072,-.010),(.2,.017,.2),.004,rot(4)));ca=U(xf(ell((0,0,0),(.128,.040,.134)),rot(6,0,20),(-.022,.112,-.016)),ell((-.098,.072,-.010),(.040,.040,.074)),ell((0,.095,-.010),(.098,.045,.110)),k=.035)
    ad(H(disp(cut(ca,ell((0,.030,-.012),(.095,.098,.104))),lambda p:.0024*noise(p,20.)+.0008*noise(p,90.),.005)),VINO,.97,0,2,.0030,.15,2.2);ad(H(cut(grow(fa,.002),ell((0,.030,-.012),(.097,.104,.107)))),(.085,.08,.08),.8,0,2,.0026,.3)
    ad(H(xf(U(box((0,0,0),(.0165,.019,.004),.003),box((0,.004,.004),(.0045,.022,.003),.001),*[box((sg*.011,.006,.003),(.012,.0035,.003),.001,rot(0,0,sg*25)) for sg in(1,-1)]),rot(-16,24,0),(.044,.106,.100))),(.80,.60,.20),.3,.9,0,.0018,.9,2.5)
    cap_=inter(disp(grow(face,.0085),lambda p:.0030*noise(p,95.),.008),S(lambda p:np.maximum(np.maximum(p[...,2]-.030+.35*np.maximum(0,.03-p[...,1]),-.050-p[...,1]),p[...,1]-.075),A(-.11,-.06,-.12),A(.11,.08,.06)))
    ad(H(cap_),pelo,.95,0,4,.0024,.1,1.6);ad(H(U(*[cone((sg*.006,-.030,.108),(sg*.040,-.042,.088),.0095,.0050) for sg in(1,-1)],*[cap((sg*.018,.053,.090),(sg*.050,.058,.074),.0058) for sg in(1,-1)])),pelo,.95,0,4,.0022,.1,1.6)
    a_=A(.020,-.055,.094);d=norm(A(.42,-.10,1));ad(H(cap(a_,a_+d*.062,.0068)),(.24,.13,.07),.9,0,2,.0020,.3);ad(H(ell(a_+d*.066,(.0066,.0066,.0055))),(1.,.36,.06),.4,0,5,.0018)
    ad(H(U(cap((-.094,.050,.000),(-.112,.004,.010),.0042),ell((-.098,.006,-.010),(.020,.034,.028)))),BLK,.6,.2,0,.0024,.7);ad(H(chain([(-.110,-.012,.008),(-.098,-.045,.052),(-.058,-.066,.100),(-.034,-.064,.112)],.0034)),BLK,.6,0,0,.002)
def zaino_comandante(ad,B,T):
    "la radio da campo: manopole, cornetta, antenna alta col gagliardetto della squadra"
    ad(B(U(box((0,-.005,-.062),(.120,.150,.056),.010),box((0,.150,-.062),(.112,.012,.050),.005),k=.003)),(.235,.255,.185),.6,.2,0,.0034,.9,1.3);ad(B(U(*[box((x,-.005,-.064),(.008,.158,.060),.003) for x in(-.080,.080)])),(.42,.36,.24),.9,0,2,.0032,.2)
    ad(B(box((0,.070,-.119),(.066,.050,.005),.003)),(.10,.105,.10),.5,.2,0,.0028,.7);ad(B(U(*[cyl((x,.085,-.120),(x,.085,-.136),.0125,.003) for x in(-.040,-.008)])),BLK,.4,.4,0,.0024,.8);ad(B(box((.038,.084,-.1245),(.020,.014,.0015),.001)),(.95,.62,.15),.15,0,5,.0018)
    ad(B(U(*[box((0,-.045-.016*i,-.119),(.056,.0040,.004),.001) for i in range(4)])),BLK,.7,.1,0,.0024,.5);ad(B(box((0,.047,-.125),(.050,.005,.003),.001)),SQ,.3,0,7,.0020,0)
    ad(B(U(cap((.142,.095,-.050),(.142,-.030,-.050),.0125),ell((.142,.108,-.060),(.021,.020,.026)),ell((.142,-.044,-.060),(.021,.020,.026)),k=.010)),BLK,.6,.1,0,.0026,.6);ad(B(tor((.128,-.092,-.050),(1,0,0),.034,.0050)),BLK,.8,0,0,.0026,.3)
    ad(B(U(cyl((-.088,.155,-.060),(-.088,.205,-.060),.0125,.003),cone((-.088,.200,-.060),(-.100,.720,-.105),.0062,.0034),ell((-.100,.724,-.105),(.0075,.0075,.0075)))),BLK,.5,.3,0,.0028,.5)
    ban=S(lambda p:np.maximum(np.maximum(np.abs(p[...,2]+.018*np.sin(p[...,0]*34))-.0042,np.abs(p[...,1])-.060*(1-np.clip(p[...,0]/.235,0,1)*.86)),np.maximum(-p[...,0],p[...,0]-.225)),A(0,-.062,-.026),A(.226,.062,.026))
    ad(B(xf(ban,rot(0,90),(-.099,.640,-.106))),SQ,.95,0,6,.0034,.15,2.)
def petto_comandante(ad,T,shL,eL,shR,eR):
    "binocolo appeso al collo, cinghia di cuoio di traverso, spalline con le stelle"
    z=.222;ad(T(U(*[U(cone((sx*.034,.060,z),(sx*.036,-.022,z+.004),.0190,.0275),cyl((sx*.034,.058,z),(sx*.034,.072,z),.0205,.003)) for sx in(1,-1)],box((0,.030,z),(.026,.022,.012),.005),cyl((0,.012,z),(0,.052,z),.008),k=.004)),(.13,.135,.13),.6,.1,0,.0026,.8,1.8)
    ad(T(U(*[cyl((sx*.036,-.0225,z+.004),(sx*.036,-.0245,z+.004),.0225,.0005) for sx in(1,-1)])),(.15,.42,.50),.08,.2,5,.0018)
    for sx in(1,-1): ad(T(chain([(sx*.040,.062,z),(sx*.062,.130,.186),(sx*.078,.205,.092),(sx*.070,.235,.010)],.0052)),(.30,.19,.10),.8,0,2,.0024,.3)
    a,b=A(.120,.195,.110),A(-.150,-.110,.165);ad(T(strap([a+A(-.005,.030,-.09),a,a*.5+b*.5+A(0,0,.050),b],[A(0,1,.2),A(.2,.6,1),A(0,.1,1),A(-.3,0,1)],.034,.008)),(.33,.20,.10),.75,0,2,.0030,.4)
    for a_,e_,sg in((shL,eL,1),(shR,eR,-1)):
        q=a_+A(-sg*.050,.080,-.004);ad.osso=CHS;R=rot(0,0,-sg*16);ad(box(q,(.056,.0065,.026),.004,R),(.30,.32,.25),.85,0,2,.0028,.3);ad(U(*[box(q+R@A(sg*x,.0085,0),(.0085,.0030,.0085),.001,R@rot(0,45)) for x in(-.022,.006,.032)]),(.82,.62,.20),.3,.9,0,.0018,.9,2.)
    ad.osso=CHS

# --- Guastatore (v0.125): elmetto da cantiere con la lampada, occhialoni e maschera antipolvere, panetti di C4 sulla schiena e la mazza di traverso
GIALLO=(.66,.43,.07);C4=(.66,.60,.42);CAVO=(.62,.25,.05)
def panetto(c,R,g=(.036,.024,.017)):
    "un panetto di C4 con le due fascette nere: [forma, colore, ruvido, tipo]"
    return [(box(c,g,.004,R),C4,.85,0),(U(*[box(c+R@A(sx*g[0]*.52,0,0),(.0052,g[1]+.0022,g[2]+.0022),.0015,R) for sx in(1,-1)]),BLK,.6,0)]
def elmetto_cantiere(ad,H,face):
    "guscio con la costa in mezzo e la tesa tutta intorno, lampada davanti, occhialoni accesi e mezza maschera"
    q=lambda p:ln(np.stack([p[...,0],(p[...,2]+.010)*.90],-1))
    cu=inter(U(ell((0,.052,-.012),(.119,.122,.137)),*[cap((x,.150,.070),(x,.160,-.075),.0125) for x in(-.034,0,.034)],k=.012),half((0,-1,0),-.058))
    tesa=S(lambda p:np.maximum(q(p)-.153,np.abs(p[...,1]-.062+.35*np.maximum(q(p)-.115,0))-.0058),A(-.17,.03,-.20),A(.17,.09,.18))
    ad(H(disp(cut(U(cu,tesa,k=.010),ell((0,.040,-.012),(.104,.108,.120))),lambda p:.0010*noise(p,30.),.003)),GIALLO,.55,.05,0,.0030,.9,2.2)
    ad(H(inter(ell((0,.052,-.012),(.1215,.1245,.1395)),box((0,.092,-.012),(.2,.0105,.2),.002))),SQ,.6,0,6,.0026,.4)
    ad(H(U(cyl((0,.098,.112),(0,.098,.142),.0270,.005),box((0,.080,.118),(.016,.018,.012),.004))),BLK,.5,.3,0,.0024,.8);ad(H(cyl((0,.098,.140),(0,.098,.1445),.0215,.002)),(1.,.88,.55),.05,0,5,.0020,0,2.)
    oc=cut(inter(grow(face,.0165),box((0,.022,.10),(.082,.031,.085),.014)),grow(face,.005),*[box((sg*.037,.022,.12),(.0285,.0185,.06),.008) for sg in(1,-1)])
    ad(H(oc),(.12,.12,.12),.7,0,0,.0022,.7,1.8);ad(H(inter(grow(face,.0110),U(*[box((sg*.037,.022,.10),(.0300,.0200,.06),.008) for sg in(1,-1)]))),SQ,.12,.1,7,.0020,0,2.2)
    ma=cut(inter(grow(face,.0145),S(lambda p:np.maximum(p[...,1]+.012,.020-p[...,2]),A(-1,-1,-1),A(1,1,1))),grow(face,.004));fi=[(A(sg*.047,-.055,.070),norm(A(sg*.95,-.12,.45))) for sg in(1,-1)]
    ad(H(U(ma,cyl((0,-.050,.09),(0,-.054,.122),.0165,.004),k=.006)),(.20,.195,.19),.75,0,0,.0024,.6,1.4)
    ad(H(U(*[cyl(c,c+n*.034,.0265,.005) for c,n in fi])),(.52,.35,.10),.6,.05,0,.0024,.8,2.)
def zaino_guastatore(ad,B,T):
    "telaio con sei panetti, la bobina del cavo in cima e la mazza da demolizione dietro"
    ad(B(U(box((0,.0,-.034),(.118,.160,.022),.010),*[cap((sx*.112,-.165,-.060),(sx*.112,.185,-.060),.0085) for sx in(1,-1)],cap((-.112,.185,-.060),(.112,.185,-.060),.0085),k=.004)),(.17,.165,.16),.7,.2,0,.0034,.8)
    pa=[x for x in(-.052,.052) for _ in range(3)];I=np.eye(3,dtype=F)
    for i,x in enumerate(pa):
        for sd,col,r_,m in panetto(A(x,-.105+.078*(i%3),-.082),I,(.047,.034,.026)): ad(B(sd),col,r_,m,0,.0030,.4,1.3)
    ad(B(U(cyl((-.070,.150,-.090),(.070,.150,-.090),.020,.003),*[cyl((x-.005,.150,-.090),(x+.005,.150,-.090),.056,.004) for x in(-.072,.072)])),(.20,.20,.20),.5,.3,0,.0030,.9)
    ad(B(U(*[tor((-.054+.0135*i,.150,-.090),(1,0,0),.036,.0078) for i in range(9)])),CAVO,.6,0,0,.0032,.1,1.3)
    ad(B(chain([(.060,.115,-.110),(.098,.060,-.112),(.100,-.020,-.115),(.052,-.030,-.112)],.0045)),CAVO,.6,0,0,.0026,.1)
    ad(B(box((0,-.172,-.078),(.100,.016,.022),.005)),SQ,.9,0,6,.0028,.2);ad(B(U(*[box((x,-.066+.078*j,-.1095),(.006,.004,.002),.001) for x in(-.052,.052) for j in range(2)])),SQ,.3,0,7,.0020,0)
    a_,b_=A(-.120,-.300,-.128),A(.150,.330,-.128);u=norm(b_-a_);x=norm(np.cross(u,A(0,0,1)));R=np.stack([x,u,A(0,0,1)],1)
    ad(B(cap(a_,b_,.0140)),WOOD,.75,0,0,.0032,.5);ad(B(U(*[cap(a_+u*q,a_+u*(q+.060),.0165) for q in(.02,)])),BLK,.9,0,2,.0028,.2)
    ad(B(U(box(b_+u*.010,(.078,.033,.033),.007,R),*[box(b_+u*.010+x*sg*.072,(.014,.038,.038),.006,R) for sg in(1,-1)],k=.006)),(.27,.28,.29),.42,.6,0,.0030,1.,1.6)
    ad(B(box(b_+u*.010,(.020,.0350,.0350),.004,R)),GIALLO,.6,.1,0,.0026,.8)
def petto_guastatore(ad,T):
    "due panetti sul ventre, il detonatore sul petto col filo, nastro giallo e nero di traverso"
    I=np.eye(3,dtype=F)
    for sx in(1,-1):
        for sd,col,r_,m in panetto(A(sx*.052,-.070,.196),rot(0,sx*12),(.040,.028,.018)): ad(T(sd),col,r_,m,0,.0026,.4,1.4)
    d=A(-.062,.085,.196);ad(T(U(box(d,(.026,.042,.015),.006),cyl(d+A(.014,.040,0),d+A(.014,.085,0),.0045,.001))),(.115,.12,.12),.55,.2,0,.0022,.8,1.8)
    ad(T(box(d+A(-.004,.016,.0155),(.014,.010,.0015),.001)),SQ,.2,0,7,.0018,0,2.);ad(T(cyl(d+A(0,-.016,.014),d+A(0,-.016,.022),.0095,.002)),(.75,.10,.05),.4,0,0,.0018,.6,2.)
    ad(T(chain([d+A(0,-.042,.006),(-.080,.0,.215),(-.040,-.030,.222),(.020,-.045,.220)],.0038)),CAVO,.6,0,0,.0022,.1)
    a,b=A(.122,.190,.110),A(-.150,-.050,.172);st=strap([a+A(-.005,.030,-.09),a,a*.5+b*.5+A(0,0,.050),b],[A(0,1,.2),A(.2,.6,1),A(0,.1,1),A(-.3,0,1)],.040,.008);v=norm(b-a)
    fa=S(lambda p:np.abs(np.mod((p@v)+.5*(p@norm(np.cross(v,A(0,0,1)))),.052)-.026)-.013,A(-1,-1,-1),A(1,1,1))
    ad(T(st),GIALLO,.75,0,2,.0030,.4);ad(T(inter(grow(st,.0014),fa)),BLK,.75,0,2,.0026,.3)

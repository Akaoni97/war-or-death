"""I due medici nuovi (richiesta di Luca, 28/12/2026): il Soccorritore e il Medico tattico. man.py li mette addosso al corpo comune.
Il Medico e quello bianco con l'elmetto e lo zaino. Il Soccorritore e il piu semplice dei tre: zuccotto, viso scoperto, borsa a tracolla.
Il Medico tattico e quello da campo: elmetto coperto di tela con le croci, mascherina, barella arrotolata di traverso e la cassetta che si stacca e si apre a terra.
Il kit aperto (mappe/modelli/p_kit_campo) si crea da qui: python medici.py"""
from sdf import *
from ossa import *
from ruoli import *
VESTE.update({'soccorritore':((.40,.42,.33),(.47,.49,.39),(.60,.61,.52)),'medico_tattico':((.075,.120,.098),(.105,.155,.125),(.30,.33,.25))})
MOBILIO.update({'soccorritore':(.40,.42,.33),'medico_tattico':(.12,.17,.14)})
VOLTI.update({'soccorritore':((.60,.42,.32),(.13,.085,.055),False),'medico_tattico':((.60,.42,.32),(.070,.090,.082),True)})
SCIARPA={'soccorritore':(.55,.56,.47),'medico_tattico':(.10,.145,.12)}
LANA=(.150,.185,.120);AVORIO=(.58,.55,.45);SABBIA=(.50,.455,.335);PETROLIO=(.115,.235,.215)
def sul_viso(face,x,y):
    "quanto sporge il viso li: z della superficie"
    z=np.linspace(.16,0,641).astype(F);d=face(np.stack([np.full_like(z,x),np.full_like(z,y),z],-1));return float(z[np.argmax(d<0)])
LISTA=('soccorritore','medico_tattico')

# --- Soccorritore
def zuccotto(ad,H,face,pelo):
    "zuccotto di lana a coste col risvolto, capelli corti che spuntano, sopracciglia"
    an=lambda p:np.arctan2(p[...,0],p[...,2]+.012)
    capelli=inter(disp(grow(ell((0,.030,-.008),(.081,.099,.101)),.0065),lambda p:.0030*noise(p,90.),.008),S(lambda p:np.maximum(np.maximum(p[...,1]-.070,-.052-p[...,1]),p[...,2]-.030-.45*np.maximum(0,p[...,1]-.012)),A(-.12,-.07,-.13),A(.12,.09,.10)))
    ad(H(capelli),pelo,.95,0,4,.0024,.1,1.5)
    cor=inter(U(ell((0,.064,-.014),(.101,.108,.115)),ell((0,.130,-.038),(.060,.050,.066)),k=.03),half((0,-1,.10),-.062))
    ad(H(disp(cut(cor,ell((0,.030,-.012),(.092,.100,.104))),lambda p:.0022*np.abs(np.sin(an(p)*24))+.0035*noise(p,14.),.007)),LANA,.97,0,2,.0026,.15,2.2)
    ris=S(lambda p:ln(np.stack([(ln(np.stack([p[...,0]/1.0,(p[...,2]+.012)/1.10],-1))-.1015)*1.6,np.maximum(np.abs(p[...,1]-.073-.075*(p[...,2]+.012))-.0150,0)],-1))-.0105,A(-.13,.02,-.15),A(.13,.11,.14))
    ad(H(disp(ris,lambda p:.0022*np.abs(np.sin(an(p)*30)),.004)),(.56,.55,.46),.97,0,2,.0025,.2,1.8)
    ad(H(inter(grow(cor,.0085),box((0,.165,-.030),(.040,.050,.062),.006))),SQ,.95,0,6,.0026,.2,1.4)
    ad(H(box((0,.073,.1215),(.021,.0165,.004),.003,rot(-6))),WHITE,.85,0,2,.0020,.1,1.6);ad(H(croce((0,.073,.1262),.0115,.0040,.0022,rot(-6))),GREEN,.7,0,0,.0016,.1,1.6)
    Z=lambda x,y:sul_viso(face,x,y)
    ad(H(U(*[chain([(sg*.014,.0455,Z(.014,.0455)+.001),(sg*.032,.0500,Z(.032,.0500)+.001),(sg*.050,.0455,Z(.050,.0455)+.001)],.0044) for sg in(1,-1)])),pelo,.95,0,4,.0016,.1,1.6)
    z=Z(.031,.0265);ad(H(U(*[ell((sg*.031,.0265,z-.0030),(.0140,.0068,.0062)) for sg in(1,-1)])),(.62,.61,.58),.25,0,0,.0014,0,1.6);ad(H(U(*[ell((sg*.0305,.0265,z+.0018),(.0062,.0064,.0024)) for sg in(1,-1)])),(.07,.045,.03),.12,0,0,.0012,0,1.6)
    ad(H(U(*[chain([(sg*.0165,.0290,Z(.0165,.0290)+.0006),(sg*.031,.0345,z+.0026),(sg*.0465,.0300,Z(.0465,.0300)+.0012)],.0024) for sg in(1,-1)])),(.36,.23,.17),.7,0,4,.0014,0,1.4)   # palpebre
    ad(H(ell((0,-.0540,Z(0,-.0540)-.0025),(.0205,.0046,.0050))),(.40,.21,.17),.6,0,4,.0016,0,1.1)   # la bocca
    guancia=S(lambda p:np.maximum(p[...,1]+.063-.62*np.abs(p[...,0]),-.020-p[...,2]),A(-.12,-.13,-.03),A(.12,.03,.14))
    ad(H(inter(disp(grow(face,.0030),lambda p:.0022*noise(p,120.),.006),guancia)),tuple(.8*x for x in pelo),.97,0,4,.0022,.05,1.4)   # barba corta
    ad(H(U(*[chain([(sg*.002,-.0385,Z(.002,-.0385)+.0012),(sg*.016,-.0420,Z(.016,-.0420)+.0010),(sg*.028,-.0540,Z(.028,-.0540)+.0004)],.0048) for sg in(1,-1)])),tuple(.8*x for x in pelo),.97,0,4,.0016,.05,1.4)   # baffi
    ad(H(U(ell((-.092,.004,-.010),(.018,.032,.028)),chain([(-.100,-.014,.010),(-.090,-.045,.052),(-.052,-.062,.096),(-.030,-.058,.106)],.0032))),BLK,.6,.1,0,.0022,.6)   # auricolare
def tracolla(ad,pel,chs,hipL):
    "borsa bianca del pronto soccorso sul fianco sinistro, con la cinghia larga di traverso sul petto"
    ad.osso=PEL;c=pel+A(.232,-.055,-.030);R=rot(0,0,5);P=lambda sd:xf(sd,R,c)
    ad(P(disp(box((0,0,0),(.058,.105,.128),.020),lambda p:.0028*noise(p,24.),.005)),WHITE,.88,0,2,.0036,.15,1.8)
    pat=cut(box((.007,.040,0),(.060,.074,.134),.018),box((-.02,.03,0),(.062,.09,.124),.012))
    ad(P(disp(pat,lambda p:.0018*noise(p,30.),.004)),(.62,.63,.60),.85,0,2,.0032,.25,1.5)
    ad(P(U(box((.0675,-.0335,0),(.0025,.0055,.133),.002),*[box((.061,-.045,z),(.006,.030,.011),.003) for z in(-.080,.080)])),(.10,.34,.18),.85,0,2,.0028,.2)
    ad(P(croce((.0690,.030,0),.040,.0135,.0040,rot(0,90))),GREEN,.7,0,0,.0024,.1,1.6);ad(P(U(*[box((.0675,-.060,z),(.0030,.008,.013),.002) for z in(-.080,.080)])),STEEL,.4,.8,0,.0020,.9)
    ad(P(U(cyl((.0,.112,-.060),(.0,.112,.060),.022,.004),*[tor((.0,.112,z),(0,0,1),.022,.003) for z in(-.040,.040)])),(.66,.64,.55),.95,0,2,.0030,.1,1.2)   # benda arrotolata
    ad(P(U(chain([(.030,.080,.120),(.034,.150,.140)],.0050),tor((.034,.165,.146),(1,0,0),.0125,.0040),tor((.036,.158,.118),(1,0,0),.0125,.0040))),(.10,.50,.24),.5,0,0,.0020,.4,1.4)   # le forbici
    ad.osso=misto(PEL,CHS,lambda p:liscio(p[:,1],pel[1]+.03,pel[1]+.24))
    a=c+A(-.004,.085,.105);b=c+A(-.004,.085,-.120)
    ad(strap([a,chs+A(.150,-.180,.170),chs+A(.055,-.040,.220),chs+A(-.055,.105,.196),chs+A(-.105,.205,.080),chs+A(-.100,.215,-.050),chs+A(-.020,.080,-.178),chs+A(.110,-.140,-.176),b],[A(1,0,.6),A(.5,.1,1),A(0,.1,1),A(-.1,.5,1),A(0,1,.4),A(0,1,-.5),A(0,.2,-1),A(.4,0,-1)],.044,.008),(.62,.62,.56),.9,0,2,.0032,.25,1.5)
    ad.osso=CHS
def dorso_soccorritore(ad,B,T):
    "poca roba: una tasca piatta con la croce e una coperta arrotolata sotto"
    ad(B(disp(box((0,.030,-.026),(.098,.090,.026),.014),lambda p:.0024*noise(p,24.),.005)),WHITE,.88,0,2,.0036,.15,1.3)
    ad(B(croce((0,.030,-.0535),.046,.0160,.0040)),GREEN,.7,0,0,.0024,.1);ad(B(box((0,.106,-.030),(.075,.010,.026),.004)),SQ,.9,0,6,.0028,.2)
    ad(B(disp(cap((-.120,-.112,-.040),(.120,-.112,-.040),.040),lambda p:.0024*noise(p,26.),.005)),(.33,.35,.27),.95,0,2,.0036,.15);ad(B(U(*[tor((x,-.112,-.040),(1,0,0),.041,.0050) for x in(-.070,.070)])),BLK,.85,0,2,.0028,.2)
def fascia_bianca(ad,a_,e_,osso):
    "bracciale bianco con la croce verde, da un lato solo"
    vecchio=ad.osso;ad.osso=osso;u=norm(e_-a_);c=a_*.45+e_*.55;ad(cut(cyl(c-u*.036,c+u*.036,.0700,.006),cyl(c-u*.05,c+u*.05,.050)),WHITE,.9,0,2,.0028,.1)
    s=1. if a_[0]>0 else -1.;x=norm(A(s,.05,.10)-u*np.dot(u,A(s,.05,.10)));R=np.stack([np.cross(-u,x),-u,x],1);ad(croce(c+x*.0700,.0225,.0080,.0040,R),GREEN,.7,0,0,.0022,.1,1.4);ad.osso=vecchio

# --- Medico tattico
def elmetto_campo(ad,H,face):
    "elmetto largo coperto di tela, dischi bianchi con la croce, elastico, lampada frontale; mascherina e occhiali tondi"
    he=U(ell((0,.056,-.014),(.119,.122,.142)),ell((0,.040,.030),(.108,.060,.118)),k=.03);giu=S(lambda p:-(p[...,1]-np.where(p[...,2]>.02,.052,.052-.42*np.minimum(np.maximum(.02-p[...,2],0),.10))),A(-1,-1,-1),A(1,1,1))
    ad(H(disp(cut(inter(he,giu),ell((0,.045,-.012),(.1050,.112,.1270))),lambda p:.0026*noise(p,17.)+.0009*noise(p,60.),.006)),(.100,.155,.125),.95,0,2,.0028,.25,2.0)
    bordo=S(lambda p:ln(np.stack([np.maximum(np.abs(ell((0,.050,-.006),(.1135,.118,.1390))(p))-.002,0),giu(p)],-1))-.0056,A(-.14,-.06,-.17),A(.14,.10,.17));ad(H(bordo),(.055,.085,.072),.9,0,2,.0026,.3)
    ela=inter(grow(he,.0042),S(lambda p:np.abs(p[...,1]-.082-.05*(p[...,2]))-.0085,A(-1,-1,-1),A(1,1,1)));ad(H(ela),BLK,.9,0,2,.0026,.15,1.2)
    for sg in(1,-1):
        n=norm(A(sg,.30,0));c=A(sg*.1175,.099,-.014);ad(H(cyl(c-n*.010,c+n*.0065,.0330,.004)),WHITE,.85,0,0,.0024,.2,1.6);ad(H(croce(c+n*.0075,.0225,.0078,.0030,basis(n))),GREEN,.7,0,0,.0020,.1,1.6)
        ad(H(strap([(sg*.100,.050,.030),(sg*.078,-.040,.058),(sg*.036,-.112,.064),(0,-.119,.066)],A(sg,0,.3),.015,.004)),(.42,.40,.30),.95,0,2,.0018)
    ad(H(inter(grow(he,.0050),box((0,.16,-.035),(.036,.06,.085),.006))),SQ,.95,0,6,.0026,.2,1.4)
    ad(H(U(cyl((0,.106,.128),(0,.103,.160),.0230,.004),box((0,.104,.130),(.032,.014,.014),.005),k=.004)),BLK,.5,.3,0,.0022,.8);ad(H(cyl((0,.1032,.158),(0,.1028,.1625),.0185,.001)),(1.,.93,.72),.1,0,5,.0018)
    masc=inter(disp(grow(face,.0105),lambda p:.0024*np.sin(p[...,1]*210),.004),S(lambda p:np.maximum(np.maximum(np.abs(p[...,1]+.046-.05*np.maximum(0,.09-p[...,2])*0)-.043,np.abs(p[...,0])-.066),.028-p[...,2]),A(-1,-1,-1),A(1,1,1)))
    ad(H(masc),(.42,.62,.60),.9,0,2,.0021,.15,2.0);ad(H(U(*[chain([(sg*.066,y,.032),(sg*.086,.012,-.010)],.0026) for sg in(1,-1) for y in(-.020,-.066)])),WHITE,.9,0,2,.0018,.1)
    ad(H(U(*[tor((sg*.034,.028,.0985),norm(A(sg*.22,0,1)),.0215,.0030) for sg in(1,-1)],cap((-.013,.030,.1035),(.013,.030,.1035),.0028),*[cap((sg*.055,.030,.094),(sg*.086,.032,.010),.0028) for sg in(1,-1)])),(.62,.58,.40),.35,.8,0,.0016,.6,1.8)
    ad(H(U(*[cyl(A(sg*.034,.028,.0980),A(sg*.034,.028,.0980)+norm(A(sg*.22,0,1))*.0016,.0200,.0005) for sg in(1,-1)])),(.32,.52,.52),.05,.2,5,.0018,0,1.4)
def telaio_tattico(ad,B,T):
    "telaio di tubo che resta sulla schiena, e la barella arrotolata di traverso sopra le spalle"
    ad(B(U(*[cap((sx*.108,-.185,-.016),(sx*.108,.215,-.020),.0085) for sx in(1,-1)],*[cap((-.108,y,-.018),(.108,y,-.018),.0075) for y in(-.150,.020,.205)],box((0,-.190,-.060),(.115,.0065,.052),.004),k=.004)),(.22,.24,.22),.5,.6,0,.0030,.9,1.3)
    y,z=.250,-.075
    ad(B(disp(U(cap((-.285,y,z),(.285,y,z),.050),k=0),lambda p:.0030*noise(p,20.)+.0024*np.sin(np.arctan2(p[...,1],p[...,2])*3+p[...,0]*5),.006)),AVORIO,.95,0,2,.0038,.2,1.8)
    ad(B(U(*[cap((-.430,y+a,z+b),(.430,y+a,z+b),.0140) for a,b in((.034,-.030),(-.030,.030))])),WOOD,.75,0,0,.0030,.5,1.4);ad(B(U(*[cap((sx*.360,y+a,z+b),(sx*.432,y+a,z+b),.0175) for sx in(1,-1) for a,b in((.034,-.030),(-.030,.030))])),BLK,.85,0,2,.0028,.3,1.3)
    ad(B(U(*[tor((x,y,z),(1,0,0),.0520,.0070) for x in(-.190,.190)])),SQ,.95,0,6,.0028,.2,1.3);ad(B(U(*[box((x,y+.020,z-.054),(.012,.014,.005),.003) for x in(-.190,.190)])),STEEL,.4,.8,0,.0022,.9)
    ad(B(croce((0,y+.002,z-.0515),.034,.0120,.0050)),GREEN,.7,0,0,.0024,.1,1.4)
def cassetta(k=1.):
    "la cassetta chiusa, centrata: larga x, alta y, spessa z. Pezzi (forma, colore, ruvido, metallo, tipo, passo, logorio)"
    b=box((0,0,0),(.138,.150,.062),.014)
    return [(cut(U(b,*[box((x,0,0),(.0065,.153,.0655),.004) for x in(-.085,.085)],k=.003),box((0,0,-.0002),(.2,.2,.0014),.0005)),SABBIA,.7,.05,0,.0034,.9),
        (U(*[box((sx*.132,sy*.144,0),(.012,.012,.066),.005) for sx in(1,-1) for sy in(1,-1)]),(.21,.23,.21),.45,.6,0,.0028,.9),(U(*[box((x,.151,0),(.012,.0075,.020),.003) for x in(-.085,.085)]),STEEL,.35,.8,0,.0022,.9),
        (chain([(-.045,.150,0),(-.040,.176,0),(.040,.176,0),(.045,.150,0)],.0075),BLK,.8,0,0,.0026,.3),(cyl((0,0,-.058),(0,0,-.0665),.068,.003),WHITE,.8,0,0,.0030,.35),(croce((0,0,-.0680),.047,.0165,.0030),GREEN,.7,0,0,.0026,.1)]
def kit_dorso(s,B):
    "la cassetta sul telaio: un file a parte (kit_dorso), sparisce quando e aperta a terra"
    for sd,c,r,m,k,h,w in cassetta(): x=Sh(B(xf(sd,None,(0,.015,-.094))),c,r,m,k,h,w,1.5);x.bone=CHS;x.va='kit_dorso';s.append(x)
def petto_tattico(ad,T):
    "stetoscopio al collo, bisturi e siringhe nel taschino, rotolo di cerotto"
    z=.196;ad(T(U(chain([(.052,.225,.040),(.066,.170,.140),(.052,.085,.186),(.020,.035,z+.018),(-.012,.030,z+.020)],.0062),chain([(-.052,.225,.040),(-.066,.170,.140),(-.052,.085,.186),(-.012,.030,z+.020)],.0062))),(.10,.42,.38),.45,0,0,.0024,.3,1.6)
    ad(T(cyl((-.006,-.020,z+.014),(-.006,-.020,z+.026),.0200,.003)),STEEL,.25,.9,0,.0020,.8,1.6);ad(T(chain([(-.012,.030,z+.020),(-.006,-.004,z+.022)],.0058)),(.10,.42,.38),.45,0,0,.0024,.3)
    ad(T(tor((.100,-.004,.196),(0,.1,1),.0185,.0085)),(.66,.64,.55),.9,0,2,.0024,.2,1.3)
def addosso(gear,ad,s,H,B,T,face,pelo,pel,chs,shL,eL,shR,eR,hipL):
    "tutto quello che li distingue, tranne la testa"
    if gear=='soccorritore': dorso_soccorritore(ad,B,T);tracolla(ad,pel,chs,hipL);fascia_bianca(ad,shL,eL,AL);fascia_bianca(ad,shR,eR,AR)
    else: telaio_tattico(ad,B,T);kit_dorso(s,B);petto_tattico(ad,T);fascia_bianca(ad,shL,eL,AL)

# --- il kit aperto a terra: telo, cassetta aperta coi vassoi, flebo appesa. Davanti = +z, chi lavora sta a -z
def kit_campo(parte):
    "parte: base (telo e fondo), coperchio (origine sul perno, chiuso si gira di 90 gradi), flebo"
    s=[];a=lambda sd,c=STEEL,r=.45,m=.0,k=0,h=.0045,w=.6,imp=1.: s.append(Sh(sd,c,r,m,k,h,w,imp))
    if parte=='telo':
        a(disp(box((0,.006,0),(.300,.0065,.150),.005,rot(0,4)),lambda p:.0030*noise(p,14.)+.0015*noise(p,45.),.006),(.13,.36,.27),.95,0,2,.0050,.2,1.2)
        a(U(*[box((sx*.270,.0125,0),(.010,.0030,.147),.002,rot(0,4)) for sx in(1,-1)]),WHITE,.9,0,2)
    if parte=='base':
        # fondo e coperchio, col coperchio dritto verso +z
        fondo=cut(box((0,.050,.040),(.150,.040,.092),.010),box((0,.075,.040),(.141,.045,.083),.006));a(U(fondo,*[box((x,.050,.040),(.0065,.0420,.095),.004) for x in(-.095,.095)]) if 0 else fondo,SABBIA,.7,.05)
    if parte=='coperchio':
        C=lambda sd:sd
        a(C(cut(box((0,.092,0),(.150,.092,.030),.010),box((0,.092,-.024),(.140,.082,.036),.005))),SABBIA,.7,.05)
        a(C(cyl((0,.095,.026),(0,.095,.0345),.066,.003)),WHITE,.8);a(C(croce((0,.095,.0355),.046,.016,.003)),GREEN,.7,0,0,.0035)
        a(C(box((0,.092,-.0055),(.134,.076,.0030),.002)),(.12,.27,.23),.9,0,2);a(C(croce((0,.112,-.0100),.036,.0125,.0030)),WHITE,.7,0,0,.0035)
        a(C(U(*[cap((x,.040,-.012),(x,.076,-.012),.0070) for x in(-.110,-.088,.088,.110)])),(.70,.86,.88),.15,0,0,.0032);a(C(U(*[cap((x,.076,-.012),(x,.092,-.012),.0034) for x in(-.110,-.088,.088,.110)])),(.95,.45,.10),.4,0,0,.0030)
    if parte=='base':
        # dentro: bende, flaconi, un vassoio di ferri
        a(U(*[cyl((x-.026,.092,z),(x+.026,.092,z),.0205,.004) for x,z in((-.105,.005),(-.105,.050),(-.105,.092))]),(.68,.66,.58),.95,0,2,.0040,.2)
        a(U(*[cyl((x,.060,z),(x,.108,z),.0135,.003) for x,z in((-.050,.010),(-.018,.010),(-.050,.045))]),(.62,.30,.08),.2,.0,0,.0036);a(U(*[cyl((x,.106,z),(x,.120,z),.0100,.002) for x,z in((-.050,.010),(-.018,.010),(-.050,.045))]),WHITE,.6,0,0,.0034)
        a(box((.070,.084,.030),(.056,.0055,.056),.004),STEEL,.25,.9,0,.0036,.7);a(U(cap((.040,.093,-.005),(.052,.093,.070),.0034),cap((.066,.093,-.008),(.066,.093,.060),.0034),tor((.066,.093,-.014),(0,1,0),.0085,.0026),cap((.088,.093,.000),(.098,.093,.066),.0036)),(.62,.64,.66),.2,.95,0,.0030,.6)
        a(U(box((-.020,.084,.090),(.034,.022,.024),.005)),WHITE,.8);a(croce((-.020,.1065,.090),.0150,.0052,.0016,rot(90)),(.05,.52,.20),.7,0,0,.0030)
    if parte=='telo':
        # sul telo: rotolo di benda svolto, cerotto, laccio
        a(U(cyl((-.225,.036,-.105),(-.160,.036,-.105),.024,.004),box((-.192,.0145,-.055),(.031,.0024,.055),.002)),(.70,.68,.60),.95,0,2,.0042,.2);a(tor((.205,.022,-.105),(0,1,0),.026,.0095),(.70,.68,.60),.9,0,2,.0042)
        a(chain([(.140,.017,-.115),(.175,.017,-.140),(.235,.017,-.135),(.250,.017,-.050),(.215,.017,-.030)],.0055),(.10,.42,.38),.5)
    if parte=='flebo':
        # flebo: asta, gancio, sacca, tubicino
        x,z=.225,.120;a(U(cap((x,.012,z),(x,.700,z),.0075),cap((x,.700,z),(x-.055,.715,z),.0055),*[cap((x,.060,z),(x+dx,.012,z+dz),.0055) for dx,dz in((.060,.030),(-.035,.055),(-.010,-.070))],k=.004),(.52,.54,.55),.3,.85,0,.0040,.7,1.3)
        q=A(x-.055,.605,z);a(disp(box(q,(.041,.066,.0165),.014),lambda p:.0024*noise(p,30.),.004),(.74,.84,.84),.12,0,0,.0036,.1,1.2);a(box(q+A(0,-.018,-.0015),(.0375,.044,.0168),.010),(.78,.62,.22),.10,0,0,.0036,.0);a(croce(q+A(0,.030,-.0170),.0140,.0050,.0020),GREEN,.7,0,0,.0028)
        a(box(q+A(0,.076,0),(.016,.010,.005),.003),WHITE,.6);a(chain([q+A(0,-.066,0),q+A(.004,-.200,-.010),q+A(-.020,-.360,-.030),q+A(-.060,-.480,-.060),q+A(-.090,-.505,-.070)],.0040),(.82,.86,.86),.15,0,0,.0034)
    if parte=='telo':
        a(U(box((-.262,.016,.120),(.026,.0040,.026),.002),),SQ,.95,0,6)
    return s
if __name__=='__main__':
    import os;os.makedirs('out',exist_ok=True);[build(kit_campo(n),{'m':t},1.,'p_kit_campo'+('' if n=='base' else '_'+n)) for n,t in (('base',4200),('telo',1500),('coperchio',2200),('flebo',2000))]

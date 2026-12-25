"""I morti comuni della Sopravvivenza zombie: i sei Vaganti (gente del Supermercato, ognuno con la sua faccia), i due Corridori e l'Urlatore. Il corpo sta in corpo_morto.py.
Da lontano si riconoscono dal colore e dalla sagoma: i Vaganti hanno vestiti di tutti i giorni e braccia avanti, i Corridori sono arancioni e chini, l'Urlatore e bianco con i capelli neri.
    python zombie.py tutti 1.6     oppure     python zombie.py vagante_nonno,corridore 1.6     poi bin2res.gd come per gli altri modelli (LEGGIMI.md)"""
import sys,time
from corpo_morto import *
BIANCO=(.58,.59,.57);JEANS=(.19,.235,.32);CUOIO=(.10,.070,.050)
def stempiato(giu=.052): return lambda p:giu+.50*np.maximum(0,p[...,2]-.01)-p[...,1]+.020*np.exp(-(p[...,0]/.03)**2)*(p[...,2]>.0)
def folti(giu=.030): return lambda p:giu+.60*np.maximum(0,p[...,2]-.025)-p[...,1]
def commesso():
    "camicia bianca, cravatta rossa, cartellino: uno scarpa e un piede nudo"
    z=Morto(pelle=(.50,.53,.44),seme=3);z.testa(giu=.022,storta=.006);z.collo(morso=-1);z.chioma(stempiato(),(.17,.115,.075));z.braccia();z.mani(1);z.mani(-1)
    z.ferita(z.chs+A(.105,-.115,.085),(.052,.062,.060),costole=True);z.sporca(z.chs+A(0,.10,.12),(.075,.085,.08),.72,2.6)
    z.calzoni((.155,.175,.235),cinta=CUOIO);z.scarpa(1,(.095,.070,.055));z.piede(-1)
    c=orlo(z.tessuto(U(grow(z.torace,.008),z.manica(1,.72),z.manica(-1,.55,ph=3.),k=.02)),z.pel[1]-.030,.040);z.veste(c,BIANCO);z.colletto(BIANCO);z.abbottona(c,BIANCO);z.cravatta(c,(.42,.050,.045))
    s=posa(c,z.chs+A(-.085,.050,.4),(0,0,-1));n=normale(c,s);R=basis(n);z.ad(box(s+n*.004,(.030,.019,.0030),.002,R),(.80,.80,.76),.5,0,0,.0022,.2,2.2,CHS,.5);z.ad(box(s+n*.0075+R[:,1]*.009,(.030,.0075,.0012),.001,R),(.10,.33,.58),.5,0,0,.0016,0,2.2,CHS,.4);z.ad(U(*[box(s+n*.0075-R[:,1]*(.003+.007*i)-R[:,0]*.004*i,(.020-.004*i,.0016,.0010),.0005,R) for i in(0,1)]),(.12,.12,.13),.6,0,0,.0012,0,2.,CHS,.3)
    return z.fatto()
def cliente():
    "vestito rosa antico, golfino grigio, capelli lunghi e borsetta a tracolla"
    z=Morto(sh=.160,shy=.146,ga=.84,gl=.90,hip=.092,tor=(.90,.98,.94),hs=.965,gira=(8,0,-10),mano=.92,bac=1.02,pelle=(.54,.52,.46),seme=8,collo=.86)
    z.testa(lar=.96,mas=.90,giu=.026,storta=-.005,zig=1.05,iride=(.36,.38,.34),palpebre=(18,22));z.collo(morso=1);z.ciocche(58,(.30,.205,.115),(.12,.24),.42,5,1.04,2.2);z.braccia();z.mani(1);z.mani(-1,.5);z.gambe_nude();z.piede(1);z.scarpa(-1,(.30,.07,.08),(.05,.04,.04),'ballerina',.94)
    ROSA=(.47,.215,.245);GRI=(.40,.405,.41);z.sporca(z.chs+A(.05,.12,.10),(.08,.09,.09),.9,3.0);z.sporca(z.kL+A(0,.02,.05),(.05,.06,.05),.8,2.4)
    b=z.tessuto(U(grow(z.torace,.007),ell(z.chs+A(.062,.030,.082),(.058,.056,.046)),ell(z.chs+A(-.062,.030,.082),(.058,.056,.046)),k=.035),.0035);b=S(lambda p,q=b:np.maximum(q(p),1.02-p[...,1]),b.lo,b.hi);z.veste(b,ROSA,imp=1.2);z.gonna(ROSA,1.05,.54,(.128,.104),(.205,.180),11,.020,.045,ph=1.)
    g=orlo(z.tessuto(U(grow(z.torace,.017),grow(b,.007),z.manica(1,1.70,.92,largo=.006),z.manica(-1,1.45,.92,3.,largo=.006),k=.022),.0050,2.),.985,.030,20.,4.);g=cut(g,zona(lambda p:np.maximum(np.abs(p[...,0]-.006)-.040-.16*np.clip(1.20-p[...,1],0,.3)-.035*np.clip((p[...,1]-1.36)/.08,0,1),-p[...,2])),k=.006);z.veste(g,GRI,imp=1.5)
    TR=(.16,.085,.050);z.ad(cinghia(g,[(z.chs+A(.10,.24,-.10),(-.2,-.5,.6)),(z.chs+A(.098,.30,.0),(-.1,-1,0)),(z.chs+A(.06,.12,.4),(0,0,-1)),(z.chs+A(-.05,-.06,.4),(0,0,-1)),(z.chs+A(-.13,-.20,.4),(0,0,-1)),(z.chs+A(-.40,-.26,.02),(1,0,0))],.017,.0055),TR,.6,0,0,.0030,.4,1.6,z.pb)
    z.ad(U(box(A(-.215,.930,.015),(.034,.066,.088),.020),box(A(-.222,.960,.015),(.036,.036,.090),.016),k=.006),TR,.55,0,0,.0034,.5,1.4,PEL);z.ad(box(A(-.260,.925,.015),(.004,.012,.014),.003),(.62,.50,.24),.3,.85,0,.0020,.4,1.6,PEL)
    return z.fatto()
def operaio():
    "camicia di flanella rossa a quadri con le maniche tirate su, barba, berretto e scarponi"
    z=Morto(sh=.192,shy=.150,ga=1.14,gl=1.06,hip=.100,tor=(1.08,1.,1.10),hs=1.02,gira=(2,0,-8),mano=1.08,bac=1.08,pelle=(.49,.50,.42),seme=12,collo=1.14);z.pancia(1.02,-.190,.060)
    z.testa(lar=1.03,mas=1.10,giu=.017,storta=-.006,guance=.3,scavo=.6,orecchie=(1,0));z.collo();z.barba((.085,.060,.045),.0095);z.chioma(folti(.020),(.085,.060,.045));z.berretto((.46,.31,.085),-1,col2=(.40,.27,.075));z.braccia();z.mani(1);z.mani(-1)
    z.ferita(z.chs+A(-.095,.060,.100),(.055,.070,.060),costole=True);z.sporca(z.eL+A(0,0,.08),(.05,.05,.09),.85,1.4)
    z.calzoni(JEANS,1.02,.062,cinta=CUOIO,tagli=[(z.kL+A(.0,.0,.058),(.040,.048,.045))]);z.gambe_nude((1,),.5,.62)
    z.scarpa(1,(.33,.215,.105),(.06,.055,.05),'lavoro',1.06);z.scarpa(-1,(.33,.215,.105),(.06,.055,.05),'lavoro',1.06)
    R=(.52,.115,.080);c=orlo(z.tessuto(U(grow(z.torace,.010),z.manica(1,1.10,1.10,largo=.003),z.manica(-1,1.02,1.10,3.,largo=.003),k=.02),.0050,1.),z.pel[1]-.050,.028);c=cut(c,zona(lambda p:np.maximum(np.abs(p[...,0])-.004-.055*np.clip((p[...,1]-1.34)/.1,0,1)-.050*np.clip((1.02-p[...,1])/.1,0,1),-p[...,2])),k=.004);z.veste(c,R,13);z.colletto(R,13,.010)
    for l in(1,-1):   # il risvolto della manica
        a,e,w=(z.shL,z.eL,z.wL) if l>0 else (z.shR,z.eR,z.wR);u=norm(w-e);z.veste(cut(cyl(e+u*.006,e+u*.044,.060,.006),cyl(e-u*.01,e+u*.06,.046,.002)),tuple(np.array(R)*1.05),13,1.2,.0032,z.pb,tagli=False)
    z.abbottona(c,R,13,1.10,.008,(.66,.62,.52),4,.028);t=piastra(c,z.chs+A(.085,.055,.4),(0,0,-1),(.036,.040,.0042),.003);z.veste(U(t,piastra(c,z.chs+A(.085,.086,.4),(0,0,-1),(.038,.014,.0062),.003)),R,13,1.2,.0030,CHS,tagli=False)
    return z.fatto()
def nonno():
    "pelato, capelli bianchi ai lati, occhiali con una lente sola, golf verde e pantofole"
    z=Morto(sh=.166,shy=.140,ga=.88,gl=.92,hip=.092,tor=(.94,.97,.98),hd=(0,1.612,.050),hs=.99,gira=(12,0,7),mano=1.02,bac=1.,pelle=(.55,.53,.47),seme=21,collo=.90)
    z.testa(lar=.97,mas=.94,giu=.030,storta=.007,scavo=1.4,zig=1.1,occhi=(0,1),palpebre=(12,24),denti=(.55,.46,.30),rughe=2.0);z.collo();z.chioma(lambda p:np.maximum(-.030-p[...,1],np.maximum(p[...,1]-.075-.10*noise(p,14.),p[...,2]-.030)),(.62,.61,.58),.0105,.75);z.occhiali(lente=(0,1));z.braccia();z.mani(1,.6);z.mani(-1,.8)
    z.sporca(z.chs+A(-.02,.06,.12),(.07,.10,.08),.85,2.2);z.calzoni((.36,.315,.235),1.02,.064);z.scarpa(1,(.30,.10,.085),(.10,.09,.08),'pantofola');z.piede(-1)
    CEL=(.40,.47,.54);c=orlo(z.tessuto(grow(z.torace,.007),.0035),z.pel[1]-.010,.02);z.veste(c,CEL,imp=.8);z.colletto(CEL);z.abbottona(c,CEL,n=4)
    V=(.255,.285,.155);g=orlo(z.tessuto(U(grow(z.torace,.018),z.manica(1,1.84,1.,largo=.008),z.manica(-1,1.62,1.,3.,largo=.008),k=.024),.0062,5.),z.pel[1]-.055,.016,30.,2.);g=cut(g,zona(lambda p:np.maximum(np.abs(p[...,0]+.004)-.010-.30*np.clip(p[...,1]-1.20,0,.3)-.12*np.clip(1.06-p[...,1],0,.3),-p[...,2])),k=.006);g=disp(g,lambda p:.0011*np.sin(p[...,0]*700+p[...,2]*700),.002);g=cut(g,strappo(z.eL+A(.02,-.035,-.02),(.030,.030,.034)));z.veste(g,V)
    z.ad(U(*[bottone(g,(.024+.010*(i==0),1.165-.055*i,.5),(0,0,-1),.0085,.0035) for i in range(3)]),(.20,.12,.06),.4,0,0,.0020,.2,1.6,z.pb,.4)
    for x in(.105,-.105): z.veste(piastra(g,(x,1.055,.5),(0,0,-1),(.042,.040,.0050),.004),tuple(np.array(V)*.92),2,1.,.0032,z.pb,tagli=False)
    return z.fatto()
def ragazzo():
    "maglietta a righe, bermuda, zaino in spalla, guancia strappata"
    z=Morto(sh=.165,shy=.146,ga=.86,gl=.90,hip=.088,tor=(.90,1.,.90),hs=.985,gira=(2,0,12),mano=.98,bac=.94,pelle=(.52,.53,.45),seme=30,collo=.88)
    z.testa(lar=.96,mas=.93,giu=.034,storta=.004,guancia_rotta=1,iride=(.40,.42,.38),palpebre=(22,24));z.collo();z.ciocche(64,(.060,.052,.050),(.035,.085),.10,14,1.02,2.0,.92);z.braccia();z.mani(1);z.mani(-1,.9)
    z.ferita(z.chs+A(-.030,-.150,.105),(.058,.050,.060),interiora=True);z.gambe_nude(imp=1.2);z.sporca(z.kR*.6+z.anR*.4+A(0,0,.05),(.05,.09,.05),.95,1.6)
    z.calzoni((.33,.30,.215),1.10,.07,fino=.560);z.scarpa(1,(.56,.55,.52),(.44,.10,.07),'ginnastica');z.scarpa(-1,(.56,.55,.52),(.44,.10,.07),'ginnastica')
    for l in(1,-1): k,a=(z.kL,z.anL) if l>0 else (z.kR,z.anR);u=norm(k-a);z.osso=FTL if l>0 else FTR;z.ad(cut(cyl(a+u*.010,a+u*(.105 if l>0 else .060),.044,.004),zona(lambda p:-1-p[...,1])),(.62,.61,.58),.95,0,2,.0032,.2,1.,z.pg)
    c=orlo(z.tessuto(U(grow(z.torace,.009),z.manica(1,.70,.92,largo=.008),z.manica(-1,.66,.92,3.,largo=.008),k=.02),.0052,3.),z.pel[1]-.045,.030);z.veste(c,(.42,.545,.50),14);z.veste(tor(z.nk+A(0,-.012,.002),(0,1,.28),.066,.0060,(1,1,.98)),(.16,.24,.23),2,1.2,.0028,CHS,tagli=False)
    ZA=(.135,.185,.30);B=lambda sd:xf(sd,rot(4),z.chs+A(0,0,-.115));zp=disp(U(box((0,.010,-.075),(.128,.175,.066),.045),box((0,-.075,-.135),(.098,.075,.035),.026),k=.012),lambda p:.0045*noise(p,17.)+.0018*noise(p,40.),.008);z.ad(B(zp),ZA,.9,0,2,.0042,.4,1.3,CHS)
    z.ad(B(U(strap([(-.112,.110,-.090),(-.075,.172,-.110),(.075,.172,-.110),(.112,.110,-.090)],[A(-.6,.6,-.2),A(0,1,-.3),A(.6,.6,-.2)],.009,.005),strap([(-.080,-.035,-.171),(.080,-.035,-.171)],A(0,.2,-1),.009,.005),box((0,.178,-.050),(.026,.008,.007),.004))),(.60,.59,.55),.4,.5,0,.0024,.3,1.4,CHS)
    for x in(1,-1): z.ad(cinghia(c,[(z.chs+A(x*.100,.13,-.4),(0,0,1)),(z.chs+A(x*.098,.4,-.02),(0,-1,0)),(z.chs+A(x*.098,.12,.4),(0,0,-1)),(z.chs+A(x*.108,.0,.4),(0,0,-1)),(z.chs+A(x*.4,-.10,.02),(-x,0,0))],.036,.0085),tuple(np.array(ZA)*.62),.9,0,2,.0032,.3,1.3,CHS)
    z.osso=CHS;z.ad(U(tor(z.nk+A(0,.018,.012),(0,1,.34),.078,.0068,(1,1,1.05)),*[xf(cyl((0,0,-.012),(0,0,.012),.030,.006),basis(norm((x*.8,.1,.6))),z.nk+A(x*.056,-.006,.074)) for x in(1,-1)],k=.003),(.40,.075,.065),.4,0,0,.0026,.5,1.7)
    return z.fatto()
def guardia():
    "la guardia del negozio: camicia azzurra, cravatta blu, berretto con la visiera, cinturone e radio"
    z=Morto(sh=.190,shy=.150,ga=1.08,gl=1.04,hip=.100,tor=(1.08,1.,1.10),hs=1.02,gira=(6,0,6),mano=1.05,bac=1.08,pelle=(.48,.52,.45),seme=44,collo=1.10);z.pancia(1.05,-.185,.055)
    z.testa(lar=1.04,mas=1.06,giu=.015,storta=-.004,guance=.5,scavo=.5,ghigno=1.,guancia_rotta=-1);z.collo(morso=1);z.chioma(folti(.010),(.10,.085,.075));z.braccia();z.mani(1);z.mani(-1)
    H=z.H;NAVY=(.085,.105,.165);z.osso=HEAD;z.ad(H(U(cut(inter(grow(z.calotta,.010),zona(lambda p:np.abs(p[...,1]-.068)-.020)),grow(z.calotta,.003)),ell((0,.112,-.006),(.112,.022,.118)),cone((0,.080,-.012),(0,.108,-.008),.086,.106),k=.008)),NAVY,.9,0,2,.0030,.3,1.7);z.ad(H(cut(inter(ell((0,.048,.080),(.074,.014,.066)),zona(lambda p:.062-p[...,2])),ell((0,.037,.074),(.078,.015,.068)))),(.05,.05,.055),.25,0,0,.0022,.4,1.6);z.ad(H(ell((0,.093,.105),(.013,.015,.006))),(.60,.52,.28),.3,.85,0,.0018,.4,2.)
    z.ferita(z.chs+A(.100,-.100,.105),(.050,.052,.060));z.sporca(z.chs+A(-.02,.08,.12),(.08,.09,.09),.7,2.8);z.calzoni((.095,.105,.140),1.02,.062)
    z.scarpa(1,NERO,(.05,.05,.05),'lavoro');z.scarpa(-1,NERO,(.05,.05,.05),'lavoro');AZ=(.33,.43,.56);c=z.tessuto(U(grow(z.torace,.009),z.manica(1,1.80,1.06),z.manica(-1,.80,1.06,3.),k=.02),.0045,6.);c=orlo(c,z.pel[1]-.005,.012);z.veste(c,AZ);z.colletto(AZ);z.abbottona(c,AZ);z.cravatta(c,NAVY,-.025,.30)
    for x in(1,-1):
        z.veste(piastra(c,z.chs+A(x*.088,.050,.4),(0,0,-1),(.036,.036,.0045),.003),AZ,2,1.,.0030,CHS,tagli=False);sp=z.shL if x>0 else z.shR;z.ad(cinghia(c,[(sp+A(-x*.075,.3,0),(0,-1,0)),(sp+A(-x*.030,.3,0),(0,-1,0)),(sp+A(x*.015,.3,0),(0,-1,0))],.040,.0080),NAVY,.85,0,2,.0028,.3,1.4,CHS)
        q=sp*.62+(z.eL if x>0 else z.eR)*.38;z.ad(piastra(c,q+A(x*.3,.05,.05),(-x,0,0),(.026,.030,.0045),.004),NAVY,.9,0,2,.0026,.2,1.4,z.pb);z.ad(piastra(c,q+A(x*.3,.055,.05),(-x,0,0),(.016,.012,.0070),.003),(.62,.52,.20),.7,0,2,.0020,.2,1.6,z.pb)
    q=posa(c,z.chs+A(.090,.062,.4),(0,0,-1));n=normale(c,q);z.ad(U(*[xf(box((0,0,.007),(.017,.017,.0032),.002),basis(n)@rot(0,0,a)) for a in(0,45)]) if 0 else U(*[box(q+n*.007,(.0165,.0165,.0030),.002,basis(n)@rot(0,0,a)) for a in(0,45)]),(.64,.56,.30),.28,.9,0,.0018,.5,2.2,CHS,.4)
    ci=S(lambda p:np.maximum(np.abs(grow(U(z.torace,z.bacino,k=.04),.014)(p))-.0070,np.abs(p[...,1]-z.pel[1]-.035)-.025),A(-.3,.93,-.3),A(.3,1.03,.3));z.ad(ci,(.06,.058,.06),.5,0,0,.0034,.5,1.2,PEL);z.ad(box(posa(ci,(0,z.pel[1]+.035,.5),(0,0,-1)),(.028,.024,.005),.004),LEGA,.3,.85,0,.0022,.5,1.6,PEL)
    for a,h in((55,(.026,.040,.020)),(-60,(.022,.050,.022)),(110,(.030,.040,.022)),(-120,(.024,.034,.020))): d=A(np.sin(np.radians(a)),0,np.cos(np.radians(a)));q=posa(ci,A(0,z.pel[1]+.022,0)+d*.5,-d);z.ad(box(q+d*h[2]*.8,h,.007,basis(d)),(.065,.062,.065),.6,0,0,.0032,.5,1.2,PEL)
    q=posa(c,z.shL+A(-.050,.3,.045),(0,-1,0));z.ad(U(box(q+A(.0,-.004,.022),(.020,.028,.013),.004,rot(-28)),cap(q+A(.012,.022,.008),q+A(.014,.070,-.004),.0045)),(.055,.055,.06),.5,0,0,.0024,.5,1.6,CHS);z.ad(chain([q+A(.0,-.030,.034),z.chs+A(.150,.02,.125),z.chs+A(.165,-.10,.115),z.chs+A(.160,-.25,.10)],.0042),(.05,.05,.055),.6,0,0,.0026,0,1.2,z.pb)
    return z.fatto()
def corridore():
    "felpa arancione col cappuccio alzato, tuta con la riga, magro"
    z=Morto(sh=.168,shy=.146,ga=.84,gl=.92,hip=.090,tor=(.88,1.,.88),hs=1.,gira=(-6,0,-4),mano=1.04,bac=.94,pelle=(.55,.51,.45),seme=51,collo=.88)
    z.testa(lar=.97,mas=.95,giu=.034,storta=-.004,scavo=1.3,zig=1.1,ghigno=1.,iride=(.36,.24,.17),palpebre=(26,22),rosso=1.);z.collo();z.chioma(folti(.035),(.10,.07,.05));z.braccia();z.mani(1,.95);z.mani(-1,.95)
    z.ferita(z.chs+A(-.055,-.070,.095),(.055,.080,.060),costole=True);NE=(.115,.120,.140);q=z.calzoni(NE,1.,.052,tagli=[(z.kR+A(0,.0,.055),(.036,.045,.040))]);z.gambe_nude((-1,),.5,.62)
    ri=[]
    for l in(1,-1): h,k,a=(z.hipL,z.kL,z.anL) if l>0 else (z.hipR,z.kR,z.anR);P=[h+(k-h)*t for t in(.18,.5,.85)]+[k+(a-k)*t for t in(.15,.5,.86)];ri.append(cinghia(q,[(x+A(l*.3,0,0),(-l,0,0)) for x in P],.026,.0050))
    z.ad(U(*ri),(.72,.70,.64),.9,0,2,.0030,.2,1.5,z.pg)
    for l in(1,-1): z.scarpa(l,(.60,.58,.54),(.44,.10,.07),'ginnastica')
    AR=(.66,.265,.045);c=orlo(z.tessuto(U(grow(z.torace,.014),z.manica(1,1.80,.94,largo=.008),z.manica(-1,.92,.94,3.,largo=.008),k=.024),.0060,2.),z.pel[1]+.010,.034);z.veste(c,AR);z.sporca(z.chs+A(0,.08,.12),(.08,.09,.09),.85,2.6)
    z.veste(piastra(c,(0,1.085,.5),(0,0,-1),(.092,.050,.0060),.004),tuple(np.array(AR)*.94),2,1.2,.0034,z.pb);nk,hd=z.nk,z.hd
    cp=disp(cut(U(ell(hd+A(0,.024,-.024),(.114,.130,.130)),ell(nk+A(0,.02,-.050),(.120,.078,.092)),k=.05),U(ell(hd+A(0,.0,.050),(.084,.112,.130)),ell(hd+A(0,.012,-.012),(.100,.118,.112)),k=.02)),lambda p:.0045*np.sin(p[...,1]*55+3*noise(p,12.))+.0015*noise(p,40.),.01);z.ad(cp,AR,.95,0,2,.0034,.2,2.0,misto(CHS,HEAD,lambda p:liscio(p[:,1],nk[1]+.06,nk[1]+.16)*.8))
    z.ad(U(*[chain([posa(c,z.chs+A(x,.165,.4),(0,0,-1)),posa(c,z.chs+A(x*1.2,.09,.4),(0,0,-1),.002),posa(c,z.chs+A(x*1.3,y,.4),(0,0,-1),.002)],.0042) for x,y in((.026,.01),(-.026,.045))]),(.74,.72,.66),.8,0,0,.0024,.1,1.8,CHS)
    return z.fatto()
def corridora():
    "la podista: giacca arancione e nera, coda di cavallo, fascia in testa"
    z=Morto(sh=.156,shy=.144,ga=.78,gl=.90,hip=.090,tor=(.85,.98,.90),hs=.955,gira=(-4,0,6),mano=.96,bac=.98,pelle=(.56,.51,.46),seme=58,collo=.82)
    z.testa(lar=.95,mas=.88,giu=.036,storta=.006,scavo=1.2,zig=1.05,ghigno=1.,iride=(.36,.24,.17),palpebre=(26,22),rosso=1.,guancia_rotta=-1);z.collo(morso=-1);COL=(.36,.235,.10);z.chioma(folti(.018),COL,.0085,.9,2.);H=z.H;z.osso=HEAD
    co=[(0,.085,-.105),(.012,.092,-.155),(.022,.050,-.195),(.030,-.015,-.205),(.022,-.090,-.190),(.034,-.150,-.170)];z.ad(H(disp(U(*[cone(co[i],co[i+1],(.017,.026,.027,.022,.015,.005)[i],(.026,.027,.022,.015,.005,.002)[i]) for i in range(5)],k=.01),lambda p:.0035*noise(p*A(1,.3,1),60.),.005)),COL,.6,0,10,.0028,.1,1.8);z.ad(H(tor((0,.086,-.108),(0,.15,-1),.016,.0060)),(.66,.265,.045),.8,0,2,.0022,0,1.6)
    z.ad(H(cut(inter(grow(z.calotta,.0125),zona(lambda p:np.abs(p[...,1]-.062-.12*p[...,2])-.012)),grow(z.calotta,.004))),(.66,.265,.045),.9,0,2,.0024,.2,1.8);z.braccia();z.mani(1,.95);z.mani(-1,.95)
    NE=(.075,.078,.092);q=z.calzoni(NE,.90,.038,tagli=[(z.kL+A(.0,.05,.050),(.040,.060,.045))]);z.gambe_nude((1,),.6,.66);AR=(.66,.265,.045)
    for l in(1,-1): z.scarpa(l,(.62,.255,.05),(.66,.65,.60),'ginnastica',.94);h,k,a=(z.hipL,z.kL,z.anL) if l>0 else (z.hipR,z.kR,z.anR);z.ad(cinghia(q,[(k+(a-k)*t+A(l*.3,0,0),(-l,0,0)) for t in(.12,.4,.7,.92)],.018,.0045),AR,.9,0,2,.0028,.2,1.4,z.pg)
    b=U(grow(z.torace,.009),ell(z.chs+A(.058,.030,.080),(.054,.052,.044)),ell(z.chs+A(-.058,.030,.080),(.054,.052,.044)),z.manica(1,1.86,.88),z.manica(-1,1.30,.88,3.),k=.03);c=orlo(z.tessuto(b,.0042,4.),z.pel[1]+.050,.020);z.ferita(z.chs+A(.075,-.110,.085),(.048,.050,.060),costole=False);z.veste(c,AR)
    z.veste(inter(grow(c,.0025),zona(lambda p:np.maximum(np.abs(p[...,1]-1.235-.25*np.abs(p[...,0]))-.030,-1))),NE,2,1.3,.0034);z.veste(nastro_su(c,[(0,y,.5) for y in(1.405,1.33,1.25,1.15,1.05)],(0,0,-1),.012,.006,0.),(.70,.69,.62),2,1.2,.0024,z.pb);z.colletto(NE,2,-.012,.0075);z.sporca(z.chs+A(0,.09,.12),(.07,.08,.08),.8,2.6)
    return z.fatto()
def urlatore():
    "camice da ospedale, capelli neri lunghi, gola gonfia, mandibola slogata"
    z=Morto(sh=.160,shy=.146,ga=.72,gl=.78,hip=.090,tor=(.82,1.02,.84),hs=1.03,gira=(-14,0,5),mano=1.10,bac=.90,pelle=(.64,.65,.61),seme=66,collo=.86,br=(.300,.275))
    z.tinta(z.chs,(.3,.3,.3),(.60,.60,.60),.3);z.testa(lar=.96,mas=.92,giu=.070,storta=.004,scavo=1.2,zig=1.15,palpebre=(34,30),iride=(.46,.48,.47),bulbo=(.66,.68,.66),rosso=.95,imp=2.6);z.collo(gola=U(ell(z.nk+A(0,.030,.046),(.066,.052,.044)),ell(z.nk+A(.030,.010,.050),(.030,.030,.026)),k=.02),imp=1.6);z.ciocche(74,(.040,.036,.038),(.15,.34),.62,4,1.06,2.4)
    z.braccia(imp=1.3);z.mani(1,.6);z.mani(-1,.7);z.gambe_nude(imp=1.2);z.piede(1);z.piede(-1);z.sporca(z.kR+A(0,-.05,.05),(.06,.14,.06),.8,1.5);CA=(.60,.64,.62);z.sporca(z.chs+A(0,.05,.12),(.085,.12,.10),.98,3.2)
    b=z.tessuto(U(grow(z.torace,.012),z.manica(1,.66,.95,largo=.016),z.manica(-1,.80,.95,3.,largo=.016),k=.022),.0055,7.);b=S(lambda p,q=b:np.maximum(q(p),1.02-p[...,1]),b.lo,b.hi);b=cut(b,strappo(z.chs+A(.100,.115,.080),(.050,.055,.070)));z.veste(b,CA);z.gonna(CA,1.05,.50,(.128,.102),(.235,.205),10,.024,.085,ph=2.,imp=1.9);z.veste(tor(z.nk+A(0,-.018,.0),(0,1,.32),.072,.0055,(1.05,1,1)),(.30,.44,.46),2,1.3,.0026,CHS,tagli=False)
    f=[z.eL*.35+z.wL*.65+A(.005,.036,0),z.eL*.35+z.wL*.65+A(.050,.050,-.03),z.eL+A(.050,-.10,.02),z.eL+A(.03,-.28,.05),z.eL+A(.06,-.44,.03)];z.ad(U(chain(f,.0040),box(f[0],(.017,.006,.012),.003,rot(20)),box(f[-1],(.010,.026,.007),.003)),(.72,.75,.72),.3,0,0,.0024,.1,1.6,FL)   # la flebo strappata
    z.ad(U(*[cut(cyl(z.wR-norm(z.wR-z.eR)*.030,z.wR-norm(z.wR-z.eR)*.014,.0285,.002),cyl(z.wR-norm(z.wR-z.eR)*.05,z.wR+norm(z.wR-z.eR)*.01,.024,.001))]),(.70,.72,.74),.4,0,0,.0020,0,1.6,FR)
    return z.fatto()
GENTE={'vagante_commesso':commesso,'vagante_cliente':cliente,'vagante_operaio':operaio,'vagante_nonno':nonno,'vagante_ragazzo':ragazzo,'vagante_guardia':guardia,'corridore':corridore,'corridore_donna':corridora,'urlatore':urlatore}
if __name__=='__main__':
    q=float(sys.argv[2]) if len(sys.argv)>2 else 1.6
    for n in (GENTE if sys.argv[1]=='tutti' else sys.argv[1].split(',')): t=time.time();m,g=GENTE[n]();build(m,{'m':21000},q,'zombie_'+n,giunti=g);print(n,round(time.time()-t),'s',flush=True)

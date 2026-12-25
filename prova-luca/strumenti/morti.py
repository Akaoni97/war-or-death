"""I morti con un mestiere, per la Sopravvivenza zombie: Bestione, Vomitatore, Gonfio, Corazzato, Carrellista col suo carrello, Bruciato, Ospite (con la testa e senza), Cieco, Sporoso, i boss Macellaio e Vedova, il Cane, e quello che resta sotto uno Strisciante.
Il corpo comune sta in corpo_morto.py. Ognuno si riconosce dalla sagoma vista dall'alto, prima che dal colore.
    python morti.py tutti 1.6     oppure     python morti.py gonfio,cane 1.6     poi bin2res.gd come per gli altri modelli (LEGGIMI.md)"""
import sys,time
from corpo_morto import *
from zombie import folti,stempiato,JEANS,CUOIO,BIANCO
GOMMA=(.06,.055,.05)
def bestione():
    "il magazziniere: salopette di jeans, gobba con i tondini di ferro piantati, catena attorno al pugno"
    z=Morto(sh=.262,shy=.165,ga=1.75,gl=1.42,hip=.120,tor=(1.42,1.05,1.55),hd=(0,1.600,.100),hs=1.02,gira=(4,0,6),mano=1.50,bac=1.30,br=(.315,.300),pelle=(.53,.48,.50),seme=71,collo=1.5);c=z.chs;GO=z.shR+A(.05,.075,-.075)
    z.torace=U(z.torace,ell(GO,(.150,.125,.130)),ell(c+A(.17,.155,-.05),(.12,.075,.09)),ell(c+A(0,-.16,.055),(.178,.150,.152)),ell(c+A(.085,.055,.115),(.10,.078,.065)),ell(c+A(-.085,.055,.115),(.10,.078,.065)),k=.055)
    z.testa(lar=1.06,mas=1.42,giu=.024,storta=.010,naso=1.,zig=1.15,guance=.5,scavo=.35,orecchie=(1,0),occhi=(1,0),palpebre=(10,22),rughe=1.8,ghigno=1.,cranio_rotto=((-.040,.100,.030),(.030,.026,.036)));z.collo(imp=1.1)
    z.braccia(imp=1.5,fonde=.006);z.mani(1,.45);z.mani(-1,.95)
    f=z.su(.125,1.245);z.ferita(f,(.062,.078,.070),costole=True);z.sporca(z.su(-.04,1.36),(.09,.10,.09),.8,2.4);z.sporca(GO+A(0,.05,.02),(.10,.08,.09),.85,2.2);z.nudo(.003,1.3)
    q=z.calzoni(JEANS,.95,.068,tagli=[(z.kR+A(0,.0,.075),(.050,.055,.055))]);z.gambe_nude((-1,),.5,.60)
    pe=z.tessuto(grow(U(z.torace,z.bacino,k=.05),.012),.0060,2.);sal=inter(pe,zona(lambda p:np.maximum(np.maximum(p[...,1]-(c[1]+.055)+np.where(p[...,2]<0,.09,0.),z.pel[1]-.05-p[...,1]),np.abs(p[...,0])-.128-.42*np.maximum(0,c[1]-.03-p[...,1]))));sal=cut(sal,strappo(c+A(-.13,-.20,.18),(.045,.055,.07)));z.veste(sal,JEANS,imp=1.5)
    J2=tuple(np.array(JEANS)*1.22);z.veste(piastra(pe,(0,1.235,.8),(0,0,-1),(.066,.050,.0075),.004,.002),J2,2,1.3,.0034,z.pb,tagli=False);z.veste(piastra(pe,(0,1.279,.8),(0,0,-1),(.068,.008,.0110),.003,.002),J2,2,1.,.0030,z.pb,tagli=False)
    z.veste(cinghia(z.torace,[((.110,1.315,.8),(0,0,-1)),(c+A(.135,.13,.6),(0,-.25,-1)),(c+A(.150,.6,.03),(0,-1,0)),(c+A(.120,.16,-.6),(0,-.2,1)),((.045,1.20,-.8),(0,0,1)),((-.02,1.10,-.8),(0,0,1))],.050,.013,.004,4),J2,2,1.4,.0036,z.pb,tagli=False)
    p=z.su(-.105,1.315,t=.016);z.veste(strap([p,p+A(-.030,-.035,.022),p+A(-.036,-.105,.026),p+A(-.030,-.165,.016)],[A(0,.4,1),A(-.2,0,1),A(0,0,1)],.046,.011),J2,2,1.1,.0034,z.pb,tagli=False)   # una bretella si e rotta e pende
    z.ad_pezzi([gettone(z.su(x,1.312,t=.018),(0,.15,1),.0175,.0040,12) for x in(.110,-.108)],LEGA,r=.32,m=.85,k=0,h=.002,w=.5,osso=z.pb,sangue=.5)
    # i tondini di ferro nella gobba
    fe=[(GO+A(-.02,.02,-.02),GO+A(-.105,.265,-.075)),(GO+A(.045,.03,-.03),GO+A(.030,.300,-.165)),(GO+A(.02,-.02,-.06),GO+A(-.035,.110,-.290))]
    z.ad_pezzi([tubo([a+(b-a)*t+A(.030,-.012,-.020)*t*t*(1.+k) for t in np.linspace(0,1,23)],[.0072+.0017*(i%2) for i in range(23)],6) for k,(a,b) in enumerate(fe)],(.27,.185,.135),r=.62,m=.65,k=0,h=.003,w=.4,osso=CHS,sangue=.6);[z.sporca(posa(z.torace,b,a-b),(.035,.030,.035),1.,2.8) for a,b in fe]
    # la catena attorno all'avambraccio e al pugno destro
    e,w=z.eR,z.wR;d=norm(w-e);u=norm(np.cross(d,(0,1,.1)));v=np.cross(d,u);z.catena(z.nude,[(e+(w-e)*(.42+.60*t)+(u*np.cos(g)+v*np.sin(g))*.3,-(u*np.cos(g)+v*np.sin(g))) for t,g in zip(np.linspace(0,1,17),np.linspace(0,2*np.pi*2.6,17))],.0190,.0056,FR,.006);z.pende(w+d*.10+A(-.03,-.05,.0),w+d*.12+A(-.045,-.30,-.01),FR,.0190,.0056)
    for l in(1,-1): z.scarpa(l,(.33,.215,.105),GOMMA,'lavoro',1.24)
    return z.fatto()
def vomitatore():
    "il cuoco della gastronomia: giacca doppiopetto, cappello alto, gola gonfia, bile dappertutto"
    z=Morto(sh=.178,shy=.145,ga=.98,gl=.98,hip=.096,tor=(1.02,1.,1.1),hd=(0,1.625,.058),hs=1.06,gira=(-10,0,-5),mano=1.05,bac=1.06,pelle=(.49,.56,.34),seme=81,collo=1.14);z.bile=True;z.pancia(1.06,-.180,.072);c=z.chs;BI=(.42,.50,.075);TE=(.63,.635,.61)
    z.testa(lar=1.03,mas=1.0,giu=.060,storta=.005,lingua=True,guance=.8,scavo=.2,palpebre=(26,14),iride=(.46,.48,.16),bulbo=(.62,.60,.36),rosso=1.);go=U(ell(z.nk+A(.020,.045,.052),(.076,.064,.056)),ell(z.nk+A(-.047,.018,.042),(.047,.052,.047)),k=.02);z.collo(gola=go,imp=1.4);z.tinta(z.nk+A(.0,.04,.08),(.07,.07,.06),(.52,.50,.16),.7)
    z.bolle(z.nk+A(0,.035,.03),(.085,.07,.075),8,5,U(go,z.cono()),(.0075,.0135),(0,.1,1),(.56,.60,.15),z.pn);z.chioma(lambda p:np.maximum(np.maximum(-.020-p[...,1],p[...,1]-.052),p[...,2]-.022),(.16,.13,.09),.006);z.braccia();z.mani(1,.8);z.mani(-1,.6)
    z.sporca(c+A(0,.10,.13),(.085,.10,.10),1.,3.4);z.sporca(c+A(.03,-.22,.20),(.085,.12,.12),.95,2.6);z.sporca(z.kL+A(0,.10,.05),(.07,.10,.07),.7,2.4)
    # il cappello
    H=z.H;z.osso=HEAD;pl=lambda p,q:q*np.sin(np.arctan2(p[...,0]+.010,p[...,2]+.030)*17);fa=cut(S(lambda p,g=cone((0,.050,-.012),(-.004,.150,-.022),.0880,.0930):np.maximum(np.maximum(g(p),.056+.20*p[...,2]-p[...,1]),p[...,1]-.132),A(-.12,.02,-.13),A(.12,.15,.12)),grow(z.calotta,.003));z.ad(H(fa),TE,.95,0,2,.0032,.15,1.2)
    z.ad(H(disp(U(ell((-.010,.165,-.026),(.104,.050,.101)),ell((-.034,.196,-.052),(.106,.040,.100)),cone((0,.125,-.018),(-.006,.150,-.022),.092,.096),k=.030),lambda p:pl(p,.0050)+.0035*noise(p,22.),.01)),TE,.95,0,2,.0036,.15,1.7);z.sporca(z.in_testa((.05,.17,.05)),(.05,.045,.04),.75,2.2)
    q=z.calzoni((.40,.41,.42),1.,.062,13);g=orlo(z.tessuto(U(grow(z.torace,.010),z.manica(1,1.30,1.02,largo=.004),z.manica(-1,.76,1.02,3.,largo=.004),k=.02),.0048,4.),z.pel[1]-.050,.026);g=z.scollo(g,.014,.080,.010);z.veste(g,TE,imp=1.4)
    z.veste(inter(grow(g,.0035),zona(lambda p:np.maximum(np.maximum(np.abs(p[...,0]+.008)-.060-.05*np.clip(p[...,1]-1.28,0,.2)*2,-p[...,2]),np.maximum(p[...,1]-1.435,.99-p[...,1])))),TE,2,1.3,.0032);z.bottoni(g,[(x-.008,1.365-.068*i) for x in(.040,-.040) for i in range(5)],(.10,.10,.11),.0095,.0040,.006)
    a,e,w=z.shL,z.eL,z.wL;u=norm(w-e);z.veste(cut(cyl(e+u*.062,e+u*.092,.054,.005),cyl(e+u*.04,e+u*.11,.043,.002)),TE,2,1.,.0032,z.pb,tagli=False)
    P=z.grembiule((.60,.61,.585),U(z.torace,z.bacino,z.gamba(1),z.gamba(-1),k=.04),1.045,.545,lambda v:.150+.030*v,2,.0055,.020,sfila=.02,ph=1.);z.veste(cinghia(grow(U(z.torace,z.bacino,k=.05),.012),[(A(np.sin(g_)*.6,1.040,np.cos(g_)*.6),(-np.sin(g_),0,-np.cos(g_))) for g_ in np.linspace(-np.pi,np.pi,15)],.030,.0085,.004,2),(.60,.61,.585),2,1.2,.0032,z.pb,tagli=False)
    z.bolle(c+A(.03,-.02,.02),(.17,.10,.13),5,8,z.torace,(.009,.015),(.3,1,.4),(.56,.60,.15),z.pb)
    z.ad_pezzi([tubo([A(x,-.0720-z.giu*1.10,.086)+A(dx*t,-l*t,.004*np.sin(t*5)) for t in np.linspace(0,1,6)],[.0058,.0036,.0026,.0030,.0046,.0010],6) for x,dx,l in((-.016,.004,.070),(.004,-.004,.135),(.017,.003,.045))],BI,H,r=.12,k=0,h=.002,w=0,osso=HEAD,sangue=0)
    z.bile=False
    for l in(1,-1): z.scarpa(l,(.60,.60,.57),GOMMA,'pantofola',1.04)
    return z.fatto()
def gonfio():
    "pancia enorme tesa e venata, maglietta rossa troppo corta, pustole pronte a scoppiare"
    z=Morto(sh=.215,shy=.150,ga=1.30,gl=1.12,hip=.115,tor=(1.25,1.,1.45),hd=(0,1.618,.048),hs=1.12,gira=(-2,0,8),mano=1.12,bac=1.30,pelle=(.66,.565,.53),seme=91,collo=1.42);c=z.chs;palla=ell(c+A(0,-.115,.075),(.268,.265,.245));z.torace=disp(U(z.torace,palla,ell(c+A(0,-.02,-.085),(.20,.20,.13)),k=.07),lambda p:.010*np.maximum(0,noise(p,9.)-.1),.012);pb0=z.pb
    def pb(p):   # la pancia sta col busto: le braccia non se la tirano dietro
        w=pb0(p);k=1-liscio(palla(p),.012,.060)*liscio(p[:,1],c[1]-.06,c[1]+.05)
        for o in(AL,FL,AR,FR): w[:,CHS]+=w[:,o]*k;w[:,o]*=1-k
        return w
    z.braccia(imp=1.2);z.mani(1,.5);z.mani(-1,.7);z.pb=pb;VI=(.33,.17,.32);[z.tinta(c+A(*o),(.10,.10,.10),VI,.55) for o in((.20,-.16,.16),(-.19,-.05,.20),(.02,-.33,.17),(-.13,-.27,-.10),(.16,-.05,-.15))]
    z.testa(lar=1.15,mas=1.20,giu=.014,storta=-.004,guance=1.5,scavo=0.,zig=.8,palpebre=(10,8),occhi=(1,1),ghigno=.5,rughe=.8,iride=(.44,.38,.20),bulbo=(.62,.56,.34));dop=ell(z.nk+A(0,.048,.046),(.106,.050,.074));z.collo(gola=dop);z.chioma(lambda p:np.maximum(-.010-p[...,1],np.maximum(p[...,1]-.075-.04*noise(p,16.),p[...,2]-.006)),(.27,.20,.14),.0040,.25);sq=z.su(.030,1.135);z.ferita(sq,(.034,.105,.060),forza=1.,cola=1.8);z.sporca(sq+A(0,-.12,0),(.07,.10,.08),.9,1.8);PU=(.66,.55,.17)
    pa=z.nudo(.0030,1.5,.0046,vene=(.30,.13,.28));z.bolle(sq+A(0,0,-.03),(.055,.115,.05),12,31,grow(z.torace,-.010),(.013,.021),(0,0,1),PU,pb);z.bolle(c+A(0,-.08,.05),(.27,.25,.25),15,21,pa,(.014,.033),(0,.25,.35),PU,pb);z.bolle(c+A(0,.05,-.05),(.24,.18,.18),8,44,pa,(.014,.026),(0,.5,-.8),PU,pb)
    RO=(.55,.115,.090);mg=orlo(z.tessuto(U(grow(z.torace,.010),z.manica(1,.62,1.32,largo=.008),z.manica(-1,.58,1.32,3.,largo=.008),k=.022),.0060,3.),c[1]+.020,.040);mg=z.scollo(mg,.016);mg=cut(mg,strappo(c+A(-.11,.055,-.17),(.060,.070,.08)));z.veste(mg,RO,imp=1.5);z.girocollo(mg,(.62,.60,.55),gioco=.016,r=.0062);z.veste(inter(grow(mg,.0032),zona(lambda p:np.abs(p[...,1]-c[1]-.098)-.021)),(.66,.65,.60),2,1.4,.0040)
    q=z.calzoni((.255,.265,.23),1.02,.074,fino=.505);z.gambe_nude(imp=1.2,fino=.62);z.bolle(z.kL*.45+z.anL*.55,(.07,.12,.07),4,3,z.gamba(1),(.010,.017),None,PU,z.pg)
    for l in(1,-1):
        a,k=(z.anL,z.kL) if l>0 else (z.anR,z.kR);u=norm(k-a);z.scarpa(l,(.58,.57,.53),(.13,.16,.24),'ginnastica',1.10);z.osso=FTL if l>0 else FTR;z.ad(disp(cone(a+u*.014,a+u*(.150 if l>0 else .070),.0500,.0560),lambda p,l=l:.0024*np.sin(p[...,1]*(240 if l>0 else 380)+2*noise(p,20.)),.004),(.62,.61,.57),.95,0,2,.0034,.2,1.,z.pg)
    z.bolle((.012,.050,.0),(.085,.085,.085),7,13,z.pelle_testa,(.0085,.0160),(.1,.8,.4),PU,HEAD,z.H)
    return z.fatto()
def corazzato():
    "l'agente antisommossa: casco con la visiera alzata, placche, scudo ammaccato sul braccio sinistro"
    z=Morto(sh=.195,shy=.150,ga=1.08,gl=1.05,hip=.100,tor=(1.08,1.,1.08),hd=(0,1.625,.034),hs=1.02,gira=(4,0,-6),mano=1.12,bac=1.05,pelle=(.47,.50,.42),seme=101,collo=1.1);c=z.chs;DIV=(.115,.145,.215);PLA=(.165,.172,.195);CHI=(.63,.64,.62)
    z.testa(lar=1.02,mas=1.06,giu=.022,storta=.005,ghigno=1.,scavo=.7,orecchie=(1,1));z.collo(morso=-1);z.braccia((1,-1),.6);z.mani(1,.5,guanto=(.085,.085,.09));z.mani(-1,.8);z.sporca(c+A(.02,.10,.16),(.09,.10,.10),.85,2.6);z.sporca(z.kL+A(0,.0,.08),(.07,.09,.06),.8,2.2)
    H=z.H;z.osso=HEAD;gu=cut(ell((0,.042,-.012),(.114,.124,.130)),ell((0,.034,-.012),(.100,.112,.118)),box((0,-.060,.090),(.076,.096,.090),.020),box((0,-.150,0),(.2,.070,.2),.01));z.ad(H(gu),(.115,.130,.165),.34,.1,0,.0032,.75,1.9);z.ad(H(S(lambda p:np.maximum(np.maximum(ell((0,.042,-.012),(.119,.129,.135))(p),np.abs(p[...,0])-.017),.10-p[...,1]),A(-.03,.09,-.15),A(.03,.18,.13))),CHI,.55,0,0,.0030,.5,1.4)
    ne=[[A(np.sin(g)*(.104+.022*t),-.020-.085*t,-.020+np.cos(g)*(.112+.030*t)) for g in np.radians(np.linspace(118,242,13))] for t in(0.,.35,.7,1.)];z.ad_pezzi([foglio(ne,.009)],PLA,H,r=.5,k=0,h=.003,w=.6)
    vi=[[A(np.sin(g)*(.1205+.010*t),.098+.100*t-.030*(1-np.cos(g))*2*t,.012+np.cos(g)*(.112+.050*t*(1-.45*t))) for g in np.radians(np.linspace(-80,80,19))] for t in np.linspace(0,1,6)];z.ad_pezzi([foglio(vi,.0050)],(.40,.47,.52),H,r=.07,m=.1,k=5,h=.003,w=0,sangue=.9);z.ad_pezzi([tubo([v for v in vi[0]],.0060,5),tubo([v for v in vi[-1]],.0050,5)]+[gettone((x*.1200,.080,.030),(x,0,0),.0170,.0060,12) for x in(1,-1)],PLA,H,r=.45,k=0,h=.003,w=.6);z.sporca(z.in_testa((.05,.17,.13)),(.07,.05,.05),.8,1.6)
    z.ad(H(chain([(x*.080,-.030,.020) if i%2==0 else (x*.050,-.106-z.giu,.040) for x in(1,-1) for i in((0,1) if x>0 else (1,0))],.0048)),(.075,.072,.07),.8,0,2,.0026,.2,1.)
    q=z.calzoni(DIV,1.03,.064);g=z.tessuto(U(grow(z.torace,.009),z.manica(1,1.82,1.06,largo=.002),z.manica(-1,1.72,1.06,3.,largo=.002),k=.02),.0045,6.);z.veste(z.scollo(g,.010),DIV,imp=1.2)
    # corpetto rigido: petto, schiena, spallacci, gomitiere
    ba=U(z.torace,ell(c+A(0,-.03,.0),(.176,.20,.142)),k=.04);cor=cut(grow(ba,.022),z.cono(.040),*[ell(x+A(l*.025,-.035,0),(.082,.115,.115)) for x,l in((z.shL,1),(z.shR,-1))],zona(lambda p:p[...,1]-1.03),zona(lambda p:np.maximum(np.abs(p[...,2]+.004)-.010,np.abs(p[...,0])*0-1)),k=.008);z.ad(cor,PLA,.62,0,2,.0040,.5,1.8,z.pb)
    z.ad(U(*[piastra(cor,(x,1.165,.8*s_),(0,0,-s_),(.040,.056,.013),.007) for s_ in(1,) for x in(-.088,0,.088)],piastra(cor,(0,1.335,.8),(0,0,-1),(.105,.046,.0100),.008)),tuple(np.array(PLA)*.80),.55,0,0,.0032,.7,1.4,CHS);z.ad(U(piastra(cor,(0,1.335,.8),(0,0,-1),(.090,.018,.0150),.003),piastra(cor,(0,1.300,-.8),(0,0,1),(.120,.024,.0060),.003)),CHI,.7,0,0,.0024,.4,1.8,CHS)
    for l in(1,-1):
        sp,e,w=(z.shL,z.eL,z.wL) if l>0 else (z.shR,z.eR,z.wR);u=norm(e-sp);v=norm(w-e);z.osso=AL if l>0 else AR
        for i,(k,r_) in enumerate(((-.05,.104),(.20,.096),(.42,.086))): z.ad(cut(ell(sp+u*(.29*k)+A(l*.004,.010,0),(r_,.090,r_)),ell(sp+u*(.29*k)+A(l*.004,.002,0),(r_-.010,.082,r_-.010)),zona(lambda p,o=sp+u*(.29*k):-(p-o)@norm(A(l*.75,.75,0))+.012)),PLA if i else tuple(np.array(PLA)*1.15),.5,.1,0,.0034,.8,1.)
        z.osso=FL if l>0 else FR;z.ad(cut(U(cone(e-v*.01,w-v*.05,.062,.050),ell(e,(.066,)*3),k=.01),cone(e-v*.03,w,.050,.040),zona(lambda p,o=e,n_=norm(np.cross(v,np.cross((0,1,.25),v))):-((p-o)@n_)+.004)),PLA,.5,.1,0,.0034,.8,1.)
        h_,k_,a_=(z.hipL,z.kL,z.anL) if l>0 else (z.hipR,z.kR,z.anR);z.osso=SL if l>0 else SR;z.ad(U(inter(cut(cone(k_+A(0,.0,.016),a_+A(0,.075,.014),.092,.076),cone(k_+A(0,.0,.006),a_+A(0,.055,.004),.084,.066)),zona(lambda p,o=k_,b=a_:.018-(p[...,2]-(o[2]+(b[2]-o[2])*np.clip((o[1]-p[...,1])/(o[1]-b[1]),0,1))))),cut(ell(k_+A(0,.018,.050),(.066,.070,.056)),zona(lambda p,o=k_:p[...,2]-o[2]-.040)),*[tor(k_*(1-t)+a_*t+A(0,0,.012),norm(a_-k_),.074-.016*t,.0045) for t in(.30,.48,.66)][:0],k=.006),PLA,.45,.1,0,.0034,.85,1.4)
        z.osso=TL if l>0 else TR;z.ad(cut(inter(cone(h_*.72+k_*.28,h_*.18+k_*.82,.114,.098),zona(lambda p,o=h_*.5+k_*.5:.030-(p[...,2]-o[2]))),cone(h_,k_,.092,.066)),PLA,.5,.1,0,.0036,.7,1.);z.scarpa(l,(.07,.07,.075),GOMMA,'lavoro',1.08)
    ci=S(lambda p:np.maximum(np.abs(grow(U(z.torace,z.bacino,k=.04),.016)(p))-.0075,np.abs(p[...,1]-z.pel[1]-.030)-.026),A(-.3,.92,-.3),A(.3,1.03,.3));z.ad(ci,(.065,.062,.065),.6,0,0,.0036,.5,1.,PEL);z.ad(U(*[box(posa(ci,A(0,z.pel[1]+.018,0)+A(np.sin(a),0,np.cos(a))*.5,(-np.sin(a),0,-np.cos(a)))+A(np.sin(a),0,np.cos(a))*.016,(.026,.036,.018),.007,basis(A(np.sin(a),0,np.cos(a)))) for a in np.radians((38,78,-46,-86,150))]),PLA,.75,0,2,.0034,.5,1.1,PEL);ma=posa(ci,A(-.5,z.pel[1]+.02,-.06),(1,0,0));z.ad_pezzi([tubo([ma+A(-.018,.05,0),ma+A(-.020,-.10,.01),ma+A(-.030,-.42,.03)],[.0165,.0150,.0150],8)],(.05,.05,.055),r=.35,k=0,h=.003,w=.5,osso=PEL)
    # lo scudo, legato all'avambraccio sinistro
    R=rot(0,0,4);cs=z.wL+A(-.115,.055,.135);X=np.linspace(-1,1,17);Y=np.linspace(1,-1,21);inX=lambda y:.232*(1-.10*np.abs(y)**9);bordo_=lambda x:.425-.115*np.clip((x-.42)/.5,0,1)**1.5+.012*np.sin(x*17)*(x>.35);giu=lambda x:-.425+.050*np.clip((-x-.55)/.45,0,1)
    su_=lambda x,y,o=0.: A(x*inX(y),giu(x)+(bordo_(x)-giu(x))*(y+1)/2,-1.45*(x*inX(y))**2+.004*noise(A(x*.23,y*.42,0.)[None],7.)[0]*3-.016*np.exp(-((x+.35)/.2)**2-((y-.25)/.12)**2)+o)
    G=[[su_(x,y) for x in X] for y in Y];T=lambda P:[[R@q+cs for q in r_] for r_ in P];z.osso=FL;z.sporca(cs+A(.05,.10,.0),(.11,.13,.12),.85,2.6);z.sporca(cs+A(-.12,-.25,.0),(.08,.09,.10),.7,1.8);z.ad_pezzi([foglio(T(G),.0110)],(.235,.265,.315),r=.30,m=.35,k=0,h=.004,w=.8)
    gi=[su_(x,1) for x in X]+[su_(1,y) for y in Y[1:-1]]+[su_(x,-1) for x in X[::-1]]+[su_(-1,y) for y in Y[::-1][1:-1]];z.ad_pezzi([tubo([R@q+cs for q in gi],.0095,5,True)],(.075,.075,.08),r=.7,k=0,h=.003,w=.5)
    pez=lambda x0,x1,y0,y1,o,n=9,m=4:foglio(T([[su_(x,y,o) for x in np.linspace(x0,x1,n)] for y in np.linspace(y1,y0,m)]),.0050);z.ad_pezzi([pez(-.80,.80,.02,.20,.0085)],CHI,r=.6,k=0,h=.003,w=.7);z.ad_pezzi([pez(-.70,.70,-.86,-.80,.0085,9,2)],CHI,r=.6,k=0,h=.003,w=.7);z.ad_pezzi([pez(-.62,.62,.50,.74,.0085)],(.075,.095,.115),r=.05,m=.2,k=5,h=.003,w=0);z.ad_pezzi([tubo([R@su_(x,y,.010)+cs for x,y in q_],.0070,4,True) for q_ in([(x,.75) for x in np.linspace(-.63,.63,9)]+[(x,.49) for x in np.linspace(.63,-.63,9)],)],PLA,r=.5,k=0,h=.003,w=.6)
    fo=[(-.45,.32),(.30,-.18),(.10,.36),(-.20,-.45),(.55,.10)];z.ad_pezzi([gettone(R@su_(x,y,.0085)+cs,R@A(-.3*x,0,1),.0085,.0030,8) for x,y in fo],(.02,.02,.022),r=.6,k=0,h=.002,w=0,sangue=0);z.ad_pezzi([tubo([R@(su_(x,y,.0080)+A(np.cos(g_)*.0135,np.sin(g_)*.0135,0))+cs for g_ in np.arange(8)*np.pi/4],.0030,4,True) for x,y in fo],LEGA,r=.3,m=.8,k=0,h=.002,w=.9,sangue=.2)
    m=A(.092,-.105,.0);dita=[cap(m+A(-.028+.019*i,.030,0),m+A(-.040+.026*i,.092+.012*(i in(1,2))-.02*(i==3),0),.0085) for i in range(4)]+[cap(m+A(-.03,-.005,0),m+A(-.072,.022,0),.0090),ell(m,(.036,.040,.03))];sg=foglio(G,.0190);z.ad(xf(inter(sg[0],U(*[S(lambda p,d_=d_:d_(p*A(1,1,0)+A(0,0,m[2])),A(d_.lo[0],d_.lo[1],-.2),A(d_.hi[0],d_.hi[1],.2)) for d_ in dita])),R,cs),(.20,.020,.015),.35,0,0,.0030,0,1.2,sangue=0)   # la mano di qualcuno che si e difeso
    z.ad(U(cap(z.wL,cs+A(0,-.02,-.03),.020),cap(z.eL*.4+z.wL*.6,cs+A(.03,.06,-.04),.016)),PLA,.7,.2,0,.0034,.4,.8,FL)
    return z.fatto()
def macellaio():
    "boss: maschera di pelle cucita, grembiule di gomma, stivali bianchi, mannaia e gancio con la catena"
    z=Morto(sh=.250,shy=.165,ga=1.66,gl=1.36,hip=.118,tor=(1.38,1.05,1.48),hd=(0,1.640,.066),hs=1.10,gira=(2,0,-3),mano=1.42,bac=1.32,br=(.315,.300),pelle=(.64,.50,.47),seme=111,collo=1.52);c=z.chs;z.torace=U(z.torace,ell(c+A(0,-.165,.075),(.215,.192,.178)),ell(c+A(.085,.055,.105),(.10,.080,.065)),ell(c+A(-.085,.055,.105),(.10,.080,.065)),ell(c+A(0,.17,-.05),(.19,.07,.09)),k=.055)
    z.testa(lar=1.12,mas=1.30,giu=.022,storta=-.004,guance=1.2,scavo=0.,naso=1.,palpebre=(12,14),ghigno=1.,orecchie=(1,0),iride=(.30,.20,.18));z.collo(gola=ell(z.nk+A(0,.040,.040),(.100,.045,.070)));z.braccia(imp=1.5,fonde=.005);H=z.H;te=z.pelle_testa;g=z.giu
    # la maschera
    PM=(.47,.315,.205);z.osso=HEAD;by=-.0495-g*.5;ma=cut(inter(grow(te,.0050),zona(lambda p:np.maximum(np.maximum(-.012-p[...,2],p[...,1]-.098-.02*np.sin(p[...,0]*60)),-.118-g-p[...,1]))),*[ell((x,.0125,.100),(.0205,.0150,.050)) for x in(.0320,-.0320)],ell((0,by,.100),(.0330,.0155+g*.55,.050)),grow(te,.0004),k=.002);z.ad(H(disp(ma,lambda p:.0012*noise(p,38.),.003)),PM,.62,0,4,.0024,.3,2.2,sangue=.9)
    pt=lambda x,y,a=.0068:posa(te,(x,y,.3),(0,0,-1),a);cr=[]
    for i in range(5): y=.034+.014*i;cr+=[tubo([pt(-.0085+.002*(i%2),y+.004),pt(0,y,.0085),pt(.0085,y-.004)],.0018,4)]
    for x in(1,-1):
        for i in range(6): a=.45+.30*i;o=A(x*(.040+.007*np.sin(a)),-.020-.012*i,.3);q0=posa(te,o,(0,0,-1),.0068);u=norm(A(x*.9,.35,-.6));cr+=[tubo([posa(te,q0+u*.0085+A(x*.05,0,.1),(-x*.45,0,-.9),.0068),q0+A(x*.0008,0,.0012),posa(te,q0-u*.0085+A(0,0,.1),(0,0,-1),.0068)],.0018,4)]
    cr+=[tubo([pt(0,y) for y in np.linspace(.030,.096,6)],.0014,4)];z.ad_pezzi(cr,(.075,.060,.050),H,r=.85,k=0,h=.002,w=.1,sangue=.3);z.ad(H(U(*[cinghia(grow(U(z.calotta,te,k=.01),.0015),[(A(np.sin(a),0,np.cos(a))*.4+A(0,y+dy*abs(np.sin(a/2)),0),(-np.sin(a),0,-np.cos(a))) for a in np.radians(np.linspace(84,276,13))],.0125,.0046,.000,2) for y,dy in((.044,.02),(-.040,.030))])),(.15,.095,.060),.6,0,0,.0026,.4,1.5)
    z.sporca(c+A(0,.10,.20),(.10,.09,.10),.75,2.2);z.sporca(c+A(.03,-.10,.24),(.13,.14,.12),1.,2.4);z.sporca((-.06,.72,.24),(.12,.14,.10),.85,1.8);z.sporca(z.wR,(.09,.09,.09),.95,1.);z.nudo(.003,1.1);z.calzoni((.20,.205,.22),.95,.070,fino=.375)
    ca=cut(z.scollo(z.tessuto(grow(z.torace,.008),.0040,2.),.030,.10,.03),*[ell(x+A(l*.02,.02,0),(.118,.150,.150)) for x,l in((z.shL,1),(z.shR,-1))],k=.006);z.veste(ca,(.54,.53,.48),imp=1.1)
    # grembiule di gomma dal petto alle ginocchia, con la tracolla
    GR=(.61,.57,.47);so=U(grow(z.torace,.008),z.bacino,z.gamba(1),z.gamba(-1),k=.05);P=z.grembiule(GR,so,c[1]+.115,.44,lambda v:.118+.115*np.clip(v/.30,0,1)**.8-.012*v,0,.0075,.012,r=.34,sfila=.012,onde=7,righe=21,colonne=19);T0,T1=P[0][0],P[0][-1];z.ad(cinghia(so,[(T1,(0,0,-1)),(c+A(.110,.18,.5),(0,-.2,-1)),(c+A(.095,.6,.0),(0,-1,0)),(c+A(.050,.24,-.5),(0,-.1,1)),(c+A(-.050,.24,-.5),(0,-.1,1)),(c+A(-.095,.6,.0),(0,-1,0)),(c+A(-.110,.18,.5),(0,-.2,-1)),(T0,(0,0,-1))],.026,.0090,.004,3),(.15,.095,.060),.6,0,0,.0034,.4,1.5,z.pb);z.ad_pezzi([tubo(cerchio(q+A(0,-.014,.006),(0,0,1),.0095,9),.0028,4,True) for q in(T0+A(.012,0,0),T1-A(.012,0,0))],LEGA,r=.3,m=.85,k=0,h=.002,w=.5,osso=z.pb)
    # cintura coi ferri del mestiere
    ci=S(lambda p:np.maximum(np.abs(grow(so,.024)(p))-.0085,np.abs(p[...,1]-1.030+.05*p[...,2])-.027),A(-.35,.9,-.35),A(.35,1.12,.35));z.ad(ci,(.17,.105,.065),.6,0,0,.0040,.5,1.2,PEL);fi=posa(ci,(0,1.022,.8),(0,0,-1));z.ad(cut(box(fi+A(0,0,.006),(.040,.031,.007),.006),box(fi+A(0,0,.006),(.026,.018,.03),.003)),LEGA,.32,.85,0,.0026,.6,1.6,PEL)
    for a,L,fo in((58,.150,0),(76,.185,1),(-64,.165,0)):
        d=A(np.sin(np.radians(a)),0,np.cos(np.radians(a)));q=posa(ci,A(0,1.02,0)+d*.8,-d,.012);z.ad(box(q+A(0,-.050,0),(.022,.075,.010),.005,basis(d)),(.13,.085,.055),.7,0,0,.0032,.5,1.,PEL);z.ad_pezzi([tubo([q+A(0,.02,0),q+A(0,.055,0)+d*.004,q+A(0,.115,0)+d*.006],[.0115,.0125,.0100],7)],(.075,.055,.045) if fo else (.36,.22,.11),r=.5,k=0,h=.003,w=.5,osso=PEL);z.ad_pezzi([gettone(q+A(0,.026,0)+d*.002,(0,1,0),.0150,.0030,8)],LEGA,r=.3,m=.85,k=0,h=.002,w=.5,osso=PEL)
    z.catena(grow(so,.022),[(c+A(.165,.24,.0),(-.2,-1,0)),(c+A(.150,.13,.6),(0,0,-1)),(c+A(.05,-.01,.6),(0,0,-1)),(c+A(-.08,-.12,.6),(0,0,-1)),(c+A(-.21,-.19,.6),(0,0,-1)),(c+A(-.6,-.21,.0),(1,0,0)),(c+A(-.12,-.05,-.6),(0,0,1)),(c+A(.06,.12,-.6),(0,0,1)),(c+A(.165,.24,-.03),(-.2,-1,.2))],.0190,.0056,z.pb,.006)
    for l in(1,-1): z.stivale(l,(.62,.61,.57),(.42,.10,.075),.315,1.22);z.sporca((z.anL if l>0 else z.anR)+A(0,.10,.05),(.08,.09,.09),.75,1.2)
    # mannaia nella destra
    d=norm(z.wR-z.eR);Y=norm(A(0,.80,.60));X=A(1,0,0);R=np.stack([X,Y,np.cross(X,Y)],1);pu=z.pugno(-1,Y,.0195);P_=lambda v:R@A(*v)+pu;z.osso=FR
    z.ad_pezzi([tubo([P_((0,y,0)) for y in(-.115,-.105,-.05,0,.05,.090)],[.0150,.0215,.0190,.0180,.0190,.0205],8,piatto=.75,su=X)],(.30,.175,.085),r=.5,k=0,h=.003,w=.6);z.ad_pezzi([gettone(P_((s_*.0150,y,0)),R@A(s_,0,0),.0052,.0022,7) for s_ in(1,-1) for y in(-.07,.045)]+[tubo([P_((0,y,0)) for y in(.088,.108)],.0225,8,piatto=.75,su=X)],LEGA,r=.3,m=.85,k=0,h=.002,w=.6)
    fl=lambda t:.175+.006*np.sin(t*23)+.010*np.sin(t*9+1)-.016*np.exp(-((t-.62)/.035)**2)-.022*np.exp(-((t-.28)/.028)**2);la=xf(cut(U(box((0,.262,.062),(.0060,.170,.098),.004),box((0,.120,.000),(.0070,.030,.024),.004),k=.004),cyl((-.03,.392,.118),(.03,.392,.118),.0150,.001),zona(lambda p:fl(p[...,1]*2.6)-.020-p[...,2] if 0 else p[...,2]-fl(p[...,1]*2.6)+.018),zona(lambda p:(np.abs(p[...,0])-.0060*np.clip((.158-p[...,2])/.045,.06,1)))) if 0 else inter(cut(box((0,.262,.062),(.0065,.170,.098),.003),cyl((-.03,.392,.118),(.03,.392,.118),.0150,.001)),S(lambda p:np.maximum(p[...,2]-fl(p[...,1]*2.6)+.018,(np.abs(p[...,0])-.0068*np.clip((.160-p[...,2])/.048,.05,1))*.9),A(-.1,.0,-.1),A(.1,.5,.3))),R,pu);z.sporca(P_((0,.27,.13)),(.10,.15,.10),1.,1.);z.ad(la,(.50,.51,.53),.26,.9,0,.0030,1.,2.4)
    # gancio nella sinistra, con la catena che pende
    gu=z.pugno(1,A(-1,.1,0),.0165);z.osso=FL;q=norm(z.wL-z.eL);z.ad_pezzi([tubo([gu+A(x,0,0) for x in(-.075,-.066,0,.066,.075)],[.0120,.0170,.0155,.0170,.0120],8)],(.30,.175,.085),r=.5,k=0,h=.003,w=.6);AR=[(0,.0,.012),(0,.0,.075),(0,-.006,.120),(0,-.030,.158),(0,-.072,.176),(0,-.116,.166),(0,-.146,.134),(0,-.150,.098),(0,-.128,.070)];z.ad_pezzi([tubo([gu+A(*a) for a in AR],[.0088,.0088,.0092,.0098,.0100,.0092,.0076,.0052,.0008],7)],LEGA,r=.26,m=.9,k=0,h=.003,w=.8);z.sporca(gu+A(0,-.12,.12),(.05,.06,.06),1.,1.);z.pende(gu+A(.066,-.012,-.005),gu+A(.082,-.42,-.03),FL,.0190,.0056)
    return z.fatto()
def vedova():
    "boss: vestito da lutto lungo fino a terra, raggiera di ferro, velo, costole aperte e il cuore ancora acceso"
    z=Morto(sh=.172,shy=.160,ga=.80,gl=.74,hip=.090,tor=(.86,1.08,.88),hd=(0,1.668,.036),hs=1.0,gira=(8,0,7),mano=1.30,bac=.84,br=(.345,.335),pelle=(.70,.68,.72),seme=121,collo=.80);c=z.chs;LU=(.155,.080,.185);PO=(.40,.34,.43);VE=(.235,.195,.275)
    z.testa(lar=.94,mas=.86,giu=.044,storta=-.006,scavo=1.5,zig=1.2,palpebre=(20,26),iride=(.42,.36,.46),bulbo=(.68,.66,.68),rosso=.9,rughe=1.4);z.collo();z.tinta(z.in_testa((0,-.03,.08)),(.05,.05,.05),(.40,.32,.42),.35);z.ciocche(120,(.62,.61,.66),(.26,.46),.62,17,1.05,mosse=.7,limite=None);z.braccia(imp=1.4);z.mani(1,.6,1.9,(.045,.030,.045));z.mani(-1,.8,1.9,(.045,.030,.045))
    f=c+A(0,.005,.100);z.ferita(f,(.066,.112,.062),costole=True,cola=2.0);z.osso=CHS;z.ad(disp(U(ell(c+A(.012,.012,.064),(.036,.047,.030)),ell(c+A(-.012,.040,.062),(.022,.024,.022)),k=.02),lambda p:.0024*noise(p,60.),.004),SQ,.25,0,7,.0028,0,1.8,sangue=0);z.sporca(c+A(0,-.12,.11),(.07,.12,.08),.8,2.2)
    b=z.tessuto(U(grow(z.torace,.009),z.manica(1,1.62,.96,largo=.004),z.manica(-1,1.40,.96,3.,largo=.004),k=.02),.0040,3.);b=S(lambda p,q=b:np.maximum(q(p),1.00-p[...,1]),b.lo,b.hi);z.veste(z.scollo(b,.010),LU,imp=1.3);sf=lambda V:np.array(LU,F)+(np.array(PO,F)-np.array(LU,F))*(liscio(.62-V[:,1],0,.56)[:,None])*.80
    z.gonna(LU,1.045,.045,(.130,.104),(.330,.330),12,.034,.050,ph=.6,h=.0052,imp=2.2,segue=.62);z.s[-1].col=sf;z.piede(1);z.piede(-1)
    # pizzo chiaro: collo alto, polsi, vita
    co=z.cono(.004);z.ad(S(lambda p:np.maximum(np.abs(co(p)-.004-.35*np.maximum(0,p[...,1]-z.nk[1]))-.0032,np.maximum(p[...,1]-z.nk[1]-.046-.010*np.sin(np.arctan2(p[...,0],p[...,2])*13),z.nk[1]-.030-p[...,1])),z.nk-.12,z.nk+.12),PO,.95,0,2,.0028,.2,1.4,z.pn);z.veste(inter(grow(U(z.torace,z.bacino,k=.05),.017),zona(lambda p:np.abs(p[...,1]-1.045-.10*np.abs(p[...,0])*(p[...,2]>0))-.020)),PO,2,1.3,.0034,z.pb,tagli=False)
    for e,w,fi in((z.eL,z.wL,.62),(z.eR,z.wR,.40)):
        u=norm(w-e);o=e+(w-e)*fi;B=basis(u);z.ad_pezzi([foglio([[o+u*(.012+.075*t)+(B[:,0]*np.cos(a)+B[:,1]*np.sin(a))*(.040+.034*t+.006*t*np.sin(a*7))-A(0,.035*t*t,0) for a in np.arange(20)*2*np.pi/20] for t in(0.,.35,.7,1.)],.0045,True)],PO,r=.95,k=2,h=.003,w=.1,osso=z.pb)
    # la raggiera
    H=z.H;z.osso=HEAD;ce=A(0,.082,-.030);nx=norm(A(0,.30,1.));B=basis(nx);ra=[];r_=np.random.default_rng(4)
    for i,a in enumerate(np.radians(np.linspace(-24,204,13))): dd=B[:,0]*np.cos(a)+B[:,1]*np.sin(a);L=(.215 if i%2==0 else .165)*(.78 if i==3 else 1.);p0=ce+dd*.088;ra+=[tubo([p0,p0+dd*(L-.088)*.5+nx*-.004,p0+dd*(L-.088)],[.0066,.0050,.0008],5)]+([gettone(ce+dd*(L+.004),nx,.0085,.0040,8)] if i%2==0 and i!=6 else [])
    z.ad_pezzi(ra+[tubo([ce+(B[:,0]*np.cos(a)+B[:,1]*np.sin(a))*r0 for a in np.radians(np.linspace(-34,214,21))],t_,5) for r0,t_ in((.090,.0064),(.112,.0036))],(.42,.36,.25),H,r=.42,m=.75,k=0,h=.003,w=.8,sangue=.4)
    cg=grow(z.calotta,.016);z.ad_pezzi([tubo([posa(cg,A(np.sin(a)*.4,.074+.050*np.cos(a/2)**2*0,-.012+np.cos(a)*.4),(-np.sin(a),0,-np.cos(a))) for a in np.arange(22)*2*np.pi/22],.0070,5,True,1.4)]+[cone_ for cone_ in[tubo([posa(cg,A(np.sin(a)*.4,.076,-.012+np.cos(a)*.4),(-np.sin(a),0,-np.cos(a))),posa(cg,A(np.sin(a)*.4,.076,-.012+np.cos(a)*.4),(-np.sin(a),0,-np.cos(a)))+A(np.sin(a)*.010,.040+.018*(abs(a)<.1),np.cos(a)*.010)],[.0070,.0010],5) for a in np.radians((-64,-32,0,32,64))]],(.42,.36,.25),H,r=.42,m=.75,k=0,h=.003,w=.8,sangue=.4)
    # il velo: dalla corona alle spalle, poi giu fino ai fianchi
    co=U(grow(z.torace,.012),ell(z.shL,(.085,)*3),ell(z.shR,(.085,)*3),k=.03);righe=[];an=np.radians(np.linspace(72,288,29));Y=np.concatenate([np.linspace(1.768,1.46,7),np.linspace(1.40,.74,11)])
    for i,y in enumerate(Y):
        rg=[]
        for j,a in enumerate(an):
            d=A(np.sin(a),0,np.cos(a));t=np.clip((1.768-y)/1.03,0,1);m=(z.hd+A(0,0,-.012))*(1-np.clip((1.62-y)/.22,0,1))+A(0,0,-.010)*np.clip((1.62-y)/.22,0,1);m=A(m[0],y,m[2]);r0=.100+.018*np.clip((1.768-y)/.10,0,1)+.085*np.clip((1.60-y)/.30,0,1)+.10*np.clip((1.40-y)/.66,0,1);r0+=(.004+.014*t)*np.sin(a*11+2.*np.sin(y*5))
            q=m+d*r0
            for _ in range(5):
                x=float(co(q[None])[0])
                if x>=.012: break
                q=q+d*(.014-x)
            if i==len(Y)-1: q=q+A(0,.10*noise(A(a*2.1,0.,3.)[None],3.)[0]-.02*(j%2),0)
            rg.append(q)
        righe.append(rg)
    z.ad_pezzi([foglio(righe,.0048)],lambda V:np.array(VE,F)+(np.array(PO,F)-np.array(VE,F))*(liscio(1.02-V[:,1],0,.30)[:,None])*.7,r=.95,k=2,h=.004,w=.1,osso=z.pn,sangue=.4)
    return z.fatto()
def carrellista():
    "l'addetto ai carrelli: gilet giallo con le bande chiare, cappellino, guanti da lavoro. Il carrello e un modello a parte"
    z=Morto(sh=.186,shy=.150,ga=1.04,gl=1.02,hip=.098,tor=(1.04,1.,1.04),hd=(0,1.622,.040),hs=1.0,gira=(-4,0,5),mano=1.05,bac=1.02,pelle=(.52,.53,.45),seme=131,collo=1.04);c=z.chs;NA=(.135,.185,.30);GI=(.62,.66,.10);BA=(.70,.71,.68)
    z.testa(lar=1.0,mas=1.04,giu=.030,storta=.008,ghigno=1.,guancia_rotta=1,scavo=1.,palpebre=(28,18),orecchie=(1,1));z.collo(morso=-1);z.chioma(lambda p:np.maximum(folti(.005)(p),p[...,1]-.058),(.20,.13,.08),.0065);z.berretto((.15,.21,.34),1,alto=.0145,col2=(.62,.66,.10));z.braccia(imp=1.);z.mani(1,.8,guanto=(.52,.36,.13));z.mani(-1,.6)
    z.ferita(z.su(.085,1.165),(.052,.060,.060),costole=True);z.sporca(c+A(-.02,.09,.13),(.085,.10,.09),.75,2.4);z.sporca(z.kR+A(0,.0,.06),(.06,.08,.06),.85,2.2);q=z.calzoni(NA,1.02,.064,cinta=CUOIO,tagli=[(z.kR+A(0,.0,.056),(.040,.046,.045))]);z.gambe_nude((-1,),.5,.62)
    g=z.tessuto(U(grow(z.torace,.008),z.manica(1,1.80,1.02,largo=.004),z.manica(-1,.86,1.02,3.,largo=.004),k=.02),.0045,2.);z.veste(z.scollo(g,.010),(.37,.40,.43),imp=1.1);z.girocollo(g,(.30,.33,.36),gioco=.012)
    v=orlo(cut(z.tessuto(grow(z.torace,.020),.0045,8.),z.cono(.034),*[ell(x+A(l*.026,-.020,0),(.074,.125,.125)) for x,l in((z.shL,1),(z.shR,-1))],zona(lambda p:np.maximum(np.abs(p[...,0])-.010-.34*np.clip(p[...,1]-1.33,0,.2)-.10*np.clip(1.06-p[...,1],0,.2),-p[...,2])),k=.006),z.pel[1]-.030,.014);z.veste(v,GI,imp=1.6);z.veste(inter(grow(v,.0035),zona(lambda p:np.minimum(np.minimum(np.abs(p[...,1]-1.085)-.021,np.abs(p[...,1]-1.185)-.021),np.maximum(np.abs(np.abs(p[...,0])-.098)-.019,1.185-p[...,1])))),BA,0,1.7,.0036);z.s[-1].rough=.42
    p=z.su(-.085,1.275,sd=v);n=normale(v,p);z.ad_pezzi([scatola(p+n*.006,(.026,.034,.0026),basis(n))],(.72,.72,.68),r=.4,k=0,h=.002,w=.1,osso=CHS);z.ad_pezzi([scatola(p+n*.0092+A(0,.012,0),(.015,.013,.0008),basis(n))],(.12,.30,.52),r=.4,k=0,h=.002,w=.1,osso=CHS)
    for l in(1,-1): z.scarpa(l,(.21,.16,.11),GOMMA,'lavoro',1.05)
    return z.fatto()
def carrello():
    "il carrello della spesa del Carrellista: griglia di fili, maniglia rossa, dentro la spesa di mesi fa. Origine a terra, la maniglia sta verso chi spinge (-z)"
    z=Morto(seme=5);z.s=[];z.osso=PEL;FI=(.50,.51,.53);z.sporca((.0,.70,.52),(.30,.28,.16),1.,1.6);z.sporca((.10,.62,.20),(.16,.20,.22),.7,1.5);w=lambda zz:.285-.085*np.clip((zz+.46)/.96,0,1);y0=lambda zz:.40+.055*np.clip((zz+.46)/.96,0,1);y1=lambda zz:.955-.035*np.clip((zz+.46)/.96,0,1);P=[];g=np.random.default_rng(2);Z0,Z1=-.46,.50;bo=lambda x,y,zz:A(x,y,zz)+A(0,0,-.055*np.exp(-((x-.06)/.10)**2-((y-.68)/.10)**2)*(zz>.45))
    for x in(1,-1):
        for t in np.linspace(0,1,15): zz=Z0+(Z1-Z0)*t;P.append(tubo([(x*w(zz)*.90,y0(zz),zz),(x*w(zz)*.96,(y0(zz)+y1(zz))/2,zz),(x*w(zz),y1(zz),zz)],.0042,4))
        for k in(.22,.44,.66,.84): P.append(tubo([(x*w(zz)*(.90+.10*k),y0(zz)+(y1(zz)-y0(zz))*k,zz) for zz in(Z0,Z1)],.0042,4))
    for x in np.linspace(-1,1,9): zz=Z1;P.append(tubo([bo(x*w(zz)*(.90+.10*k),y0(zz)+(y1(zz)-y0(zz))*k,zz) for k in np.linspace(0,1,7)],.0042,4));P.append(tubo([(x*w(Z0)*.90,y0(Z0),Z0),(x*w(Z1)*.90,y0(Z1),Z1)],.0042,4))
    for k in(.18,.36,.54,.72,.88): P.append(tubo([bo(x*w(Z1)*(.90+.10*k),y0(Z1)+(y1(Z1)-y0(Z1))*k,Z1) for x in np.linspace(-1,1,9)],.0042,4))
    for t in np.linspace(0,1,8): zz=Z0+(Z1-Z0)*t;P.append(tubo([(-w(zz)*.90,y0(zz),zz),(w(zz)*.90,y0(zz),zz)],.0042,4))
    z.ad_pezzi(P,FI,r=.30,m=.85,k=0,h=.003,w=.7);G=[]
    for x in(1,-1): G+=[tubo([(x*w(Z0),y1(Z0)+.075,Z0-.055),(x*w(Z0),y1(Z0),Z0),(x*w(Z1),y1(Z1),Z1)],.0098,6),tubo([(x*w(Z0),y1(Z0),Z0),(x*w(Z0)*.90,y0(Z0),Z0),(x*.235,.17,Z0+.06),(x*.235,.135,Z0+.12),(x*.195,.150,Z1-.10)],.0125,6),tubo([(x*w(.30)*.90,y0(.30),.30),(x*.205,.152,.36)],.0105,6)]
    G+=[tubo([bo(x,y1(Z1),Z1) for x in np.linspace(-w(Z1),w(Z1),7)],.0098,6),tubo([(-w(Z0),y1(Z0),Z0),(w(Z0),y1(Z0),Z0)],.0085,6),tubo([(-.235,.145,Z0+.10),(.235,.145,Z0+.10)],.0095,6),tubo([(-.200,.150,.34),(.200,.150,.34)],.0095,6)]+[tubo([(x,.145,Z0+.10),(x*.85,.150,.34)],.0062,5) for x in(-.12,-.04,.04,.12)];z.ad_pezzi(G,(.44,.45,.47),r=.32,m=.85,k=0,h=.003,w=.8)
    RO=(.60,.075,.055);z.ad_pezzi([tubo([(x,y1(Z0)+.075,Z0-.055) for x in(-.300,-.296,.296,.300)],[.0140,.0175,.0175,.0140],9)]+[gettone((x*.292,y1(Z0)+.075,Z0-.055),(x,0,0),.0215,.0130,9) for x in(1,-1)],RO,r=.38,k=0,h=.003,w=.6);z.ad_pezzi([foglio([[A(x,y1(Z0)-.03-.17*t,Z0+.012+.10*t) for x in np.linspace(-.235,.235,6)] for t in(0.,.5,1.)],.010),scatola((0,y1(Z0)+.075,Z0-.055),(.052,.024,.020))],RO,r=.42,k=0,h=.003,w=.6)
    for x,zz,a in((.235,Z0+.12,12),(-.235,Z0+.12,-30),(.200,Z1-.10,-8),(-.200,Z1-.10,70)): d=rot(0,a)@A(1,0,0);f=rot(0,a)@A(0,0,1);o=A(x,.062,zz)-f*.022;z.ad_pezzi([tubo([o-d*.0165,o-d*.013,o+d*.013,o+d*.0165],[.050,.061,.061,.050],14,su=(.02,1,.03))],(.10,.10,.105),r=.7,k=0,h=.003,w=.3);z.ad_pezzi([tubo([A(x,.150,zz),A(x,.128,zz)],.0170,8),scatola(o+A(0,.036,0)+d*.022+f*.008,(.0025,.046,.0170),np.stack([d,A(0,1,0),f],1)),scatola(o+A(0,.036,0)-d*.022+f*.008,(.0025,.046,.0170),np.stack([d,A(0,1,0),f],1)),gettone(o,d,.013,.028,8)],LEGA,r=.35,m=.8,k=0,h=.003,w=.6)
    # la spesa
    SC=[((-.085,.545,-.05),(.115,.125,.150),(6,18,3),(.40,.28,.16)),((.120,.505,.22),(.085,.085,.105),(0,-24,-4),(.13,.32,.40)),((.095,.520,-.28),(.095,.105,.070),(0,8,6),(.52,.42,.20)),((-.090,.500,.330),(.070,.070,.075),(12,30,0),(.44,.10,.08))]
    for o,h,a,cl in SC: z.ad(box(o,h,.006,rot(*a)),cl,.8,0,0,.0052,.5,.8);R=rot(*a);z.ad(box(A(*o)+R@A(0,h[1]*.15,0),(h[0]*1.012,h[1]*.30,h[2]*1.012),.004,R),tuple(np.array(cl)*.35+.42),.7,0,0,.0052,.3,.6)
    z.ad_pezzi([tubo([A(*o)-A(*d)*.058,A(*o)-A(*d)*.054,A(*o)+A(*d)*.054,A(*o)+A(*d)*.058],[.036,.040,.040,.036],12) for o,d in(((.17,.70,-.06),(0,1,.1)),((.06,.655,.10),norm((.9,.1,.5))),((-.17,.70,.17),norm((.2,.3,1))))],(.62,.58,.46),r=.35,m=.5,k=0,h=.003,w=.6);z.ad(ell((.03,.70,.31),(.075,.070,.072)),(.36,.44,.12),.45,0,12,.0050,0,.8)
    # e il braccio di qualcuno, che penzola fuori
    b0,b1,b2=A(.030,.80,-.16),A(.225,1.000,.045),A(.375,.760,.120);br=U(cone(b0,b1,.050,.040),ell(b1,(.042,)*3),cone(b1,b2,.041,.027),k=.02);z.base_=(.62,.52,.46);z.sporca(b0,(.08,.08,.08),1.,1.);z.ad(disp(br,lambda p:.0016*noise(p,40.),.003),z.pelle,.6,0,4,.0040,.1,1.4);z.ad(ell(b0-norm(b1-b0)*.008,(.043,.043,.043)),CARNE,.25,0,9,.0036,0,1.);z.ad(cone(b0-norm(b1-b0)*.075,b0,.013,.015),OSSO,.5,0,0,.0030,.3,1.2)
    n_=len(z.s);z.wL,z.eL,z.mano=b2,b1,.92;z.mani(1,.8,1.6,chiude=.7)
    for x in z.s[n_:]: x.bone=PEL
    z.ad_pezzi([tubo(cerchio(b1+(b2-b1)*.86,b2-b1,.0330,14),.0055,5,True)],(.42,.34,.12),r=.3,m=.85,k=0,h=.003,w=.5)
    return z.fatto()
def bruciato():
    "carbonizzato, con la brace nelle crepe: niente naso, niente labbra, brandelli di tuta fusi addosso"
    z=Morto(sh=.178,shy=.148,ga=.86,gl=.88,hip=.094,tor=(.92,1.,.88),hd=(0,1.622,.040),hs=1.0,gira=(-6,0,-8),mano=1.08,bac=.94,pelle=(.110,.092,.082),seme=141,collo=.88);z.tipo=11;c=z.chs
    z.testa(lar=.97,mas=.98,giu=.040,storta=.007,naso=0.,scavo=1.7,zig=1.2,ghigno=1.,orecchie=(0,1),guancia_rotta=1,occhi=(1,1),palpebre=(38,34),iride=(.60,.26,.05),bulbo=(.72,.50,.24),denti=(.60,.50,.34),rosso=0.,rughe=2.);z.collo();z.braccia(imp=1.4,fonde=.003);z.mani(1,0,unghie=(.05,.04,.035));z.mani(-1,0,unghie=(.05,.04,.035));z.ferita(c+A(.045,-.030,.098),(.075,.100,.062),costole=True,forza=0.);z.nudo(.0040,1.5,costole=.0032);z.gambe_nude(imp=1.4)
    TU=(.305,.275,.250);z.osso=z.pg;q=z.calzoni(TU,1.,.060,y=.60,cinta=(.08,.06,.05),tagli=[(z.hipL+A(.05,-.02,.06),(.055,.050,.06)),(z.hipR*.25+z.kR*.75+A(.02,0,.05),(.07,.09,.07)),(z.hipL*.45+z.kL*.55+A(.02,0,.07),(.070,.105,.06)),(z.hipR*.6+z.kR*.4+A(-.05,0,.05),(.060,.120,.07)),(z.kR+A(0,.02,.05),(.05,.07,.05)),(z.hipL*.3+z.kL*.7+A(.03,0,-.06),(.06,.10,.06))])
    g=z.tessuto(U(grow(z.torace,.011),z.manica(1,.80,.92,largo=.003),z.manica(-1,1.35,.92,3.,largo=.003),k=.02),.0060,5.);g=cut(orlo(g,1.20,.13,13.,3.),strappo(c+A(.10,.07,.10),(.085,.095,.07)),strappo(c+A(-.12,.10,.10),(.055,.070,.07)),strappo(z.shL*.4+z.eL*.6,(.07,.07,.08)),strappo(c+A(.02,.12,-.12),(.075,.085,.06)),zona(lambda p:np.maximum(np.abs(p[...,0]+.02)-.030-.09*np.clip(1.40-p[...,1],0,.4)-.030*noise(p,18.),-p[...,2])),strappo(c+A(-.10,.04,-.11),(.085,.115,.07)),strappo(c+A(.11,-.12,-.09),(.07,.09,.07)),strappo(z.shR+A(-.03,.05,.02),(.06,.06,.07)),strappo(z.eR+A(0,.02,.05),(.05,.05,.07)));z.veste(z.scollo(g,.022,.06,.02),TU,imp=1.3)
    z.piede(1);z.scarpa(-1,(.075,.060,.052),(.04,.036,.034),'lavoro',1.0)
    for x in z.s: x.sangue=None
    return z.fatto()
def budella():
    "quello che resta sotto uno Strisciante: orlo di carne, spina dorsale e intestini, in coda al bacino. Si guarda a riposo, in piedi: nel gioco striscia"
    z=Morto(seme=9,pelle=(.50,.52,.43));p0=z.pel;z.osso=PEL;z.sporca(p0+A(0,-.02,0),(.30,.20,.24),1.,1.6);z.ad(disp(ell(p0+A(0,-.045,-.006),(.140,.050,.108)),lambda p:.012*noise(p,26.)+.006*noise(p,60.),.018),CARNE,.25,0,9,.0042,0,2.)
    z.ad(cut(disp(ell(p0+A(0,-.020,-.008),(.160,.072,.122)),lambda p:.010*noise(p,30.),.012),ell(p0+A(0,-.075,-.006),(.148,.075,.112))),z.pelle,.55,0,4,.0042,.1,1.4);S_=[p0+A(.010*np.sin(i*.8),-.050-.034*i,-.030-.004*i) for i in range(8)]
    z.ad(U(*[U(ell(q,(.0235,.0125,.0215)),cone(q+A(0,0,-.012),q+A(0,-.010,-.044),.0085,.0045),cap(q+A(-.030,.002,-.010),q+A(.030,.002,-.010),.0062),k=.006) for q in S_]),OSSO,.45,0,0,.0030,.3,2.2,sangue=.8)
    r_=np.random.default_rng(6);co=[]
    for x0,z0,L,g in((.055,.030,.62,.0175),(-.060,.020,.44,.0165),(.010,.055,.52,.0185),(-.020,-.045,.30,.0150)):
        n=44;f=r_.uniform(0,6);giri=L*17;P=[p0+A(x0*(1+.35*t)+.034*np.sin(giri*t+f)*min(1.,t*5)+.012*np.sin(giri*2.3*t),-.045-L*t,z0+.028*np.cos(giri*1.13*t+f)*min(1.,t*5)) for t in np.linspace(0,1,n)]
        co.append(tubo(P,[g*(1+.13*np.sin(i*1.35))*(1-.45*(i/n)**4) for i in range(n)],7))
    z.ad_pezzi(co,(.46,.20,.17),r=.18,k=9,h=.003,w=0,sangue=.55);z.ad(U(*[cone(p0+A(np.sin(a)*.130,-.050,np.cos(a)*.100),p0+A(np.sin(a)*.150,-.110-.05*abs(np.sin(a*2.3)),np.cos(a)*.112),.0170,.0035) for a in np.arange(0,6.2,.52)],k=.006),CARNE,.28,0,9,.0036,0,1.2)
    return z.fatto()
CREMA=(.80,.745,.58)
def tornio(o,d,prof,lati=15):
    "forma tornita attorno a d, liscia: prof = [(altezza, raggio)] dal basso in alto"
    o=A(*o);d=norm(d);f=tubo([o+d*h for h,_ in prof],[q for _,q in prof],lati,su=(.31,.2,.93));B=[];n=len(prof)
    for i in range(n):
        a,b=prof[max(i-1,0)],prof[min(i+1,n-1)];dh,dr=b[0]-a[0],b[1]-a[1];l=np.hypot(dh,dr)+1e-9
        for j in range(lati): v=f[1][i*lati+j]-(o+d*prof[i][0]);B.append(norm(v)*dh/l-d*dr/l)
    return f[0],f[1],f[2],np.array(B+[-d,d],F)
def fungo(o,d,gambo,r,piega=.25):
    "un fungo da o verso d: gambo e cappello, due forme separate"
    o=A(*o);d=norm(d);u=norm(d+A(0,piega,0));p=o+d*gambo*.55;c=o+d*gambo*.6+u*gambo*.4;g=tubo([o-d*.010,o,p,c+u*r*.2],[r*.30,r*.26,r*.20,r*.26],7)
    return g,tornio(c,u,[(r*h,r*q) for h,q in((0,.30),(.02,.70),(.05,.96),(.15,1.05),(.30,.98),(.45,.80),(.56,.57),(.63,.31),(.655,.03))])
def ospite(testa=True):
    "il direttore: camicia bianca, cravatta, e un collo che ha strappato il colletto. Senza testa: il moncone aperto, le costole che fanno da corolla. Il gozzo e la spina sono modelli a parte"
    z=Morto(sh=.180,shy=.150,ga=.98,gl=1.,hip=.095,tor=(1.02,1.,1.),hd=(-.060,1.640,.075),hs=.98,gira=(14,0,26),mano=1.05,bac=1.,pelle=(.60,.545,.50),seme=151,collo=1.25);c=z.chs;n=z.nk;CA=(.66,.67,.66);RO=(.40,.055,.075);VI=(.36,.13,.24)
    if testa:
        z.testa(lar=.98,mas=.98,giu=.052,storta=.010,lingua=True,scavo=1.3,palpebre=(6,8),iride=(.40,.36,.30),bulbo=(.66,.60,.52),rosso=1.,rughe=1.5);z.collo(imp=1.6);z.chioma(stempiato(.060),(.105,.085,.075),.0065,.35);z.occhiali(lente=(0,1))
    else:
        co=disp(U(cone(n+A(0,-.06,-.012),n+A(0,.055,.010),.082,.098),ell(n+A(0,-.030,0),(.105,.060,.085)),k=.02),lambda p:.0035*noise(p,34.),.006);z.osso=CHS;bu=cone(n+A(0,-.02,0),n+A(0,.13,.02),.040,.080)
        z.ad(cut(co,bu,strappo(n+A(.03,.075,.05),(.050,.036,.040)),strappo(n+A(-.07,.070,-.03),(.040,.034,.040),34.,.013,4.),k=.004),z.pelle,.55,0,4,.0034,.1,1.6);z.ad(cut(grow(co,-.007),bu,k=.004),CARNE,.22,0,9,.0034,0,1.6);z.sporca(n+A(0,.05,.02),(.12,.09,.12),1.,2.6);r_=np.random.default_rng(3);ar=[]
        for i,a in enumerate(np.radians((8,62,118,176,236,300))):   # la corolla: sei artigli d'osso che si sono aperti
            d=A(np.sin(a),0,np.cos(a));L=(.19,.15,.20,.17,.21,.16)[i];b=n+d*.066+A(0,.015,0);P=[b+d*L*(.05+.62*np.sin(t*1.75))+A(0,L*(.95*t-.30*t*t*t),0) for t in np.linspace(0,1,8)];ar.append(tubo(P,[.0165,.0170,.0155,.0138,.0115,.0088,.0056,.0010],6,piatto=.62,su=d))
            z.ad_pezzi([tubo([P[0]-A(0,.02,0),P[0],P[1],P[2]],[.021,.023,.021,.012],6)],CARNE,r=.2,k=9,h=.003,w=0)
        z.ad_pezzi(ar,(.80,.72,.55),r=.32,k=0,h=.002,w=.5,sangue=.30)
        li=[tubo([n+A(np.sin(a)*.085,.045,np.cos(a)*.080)+A(np.sin(a)*q*.045,-L*q*q,np.cos(a)*q*.045) for q in np.linspace(0,1,6)],[.018,.016,.013,.010,.007,.001],5,piatto=.35,su=(np.sin(a),.1,np.cos(a))) for a,L in((.5,.12),(1.9,.17),(3.6,.13),(4.7,.19),(5.6,.10))];z.ad_pezzi(li,z.pelle,r=.5,k=4,h=.003,w=0)
    z.tinta(n+A(0,.0,.02),(.12,.12,.12),VI,.50);z.braccia(imp=1.2);z.mani(1,.8);z.mani(-1,.9);z.sporca(c+A(0,.10,.13),(.11,.09,.09),1.,2.8);z.sporca(z.shR,(.09,.08,.09),.8,2.);z.sporca(z.kL+A(0,.05,.05),(.06,.09,.06),.6,2.)
    z.calzoni((.165,.17,.195),1.,.062,cinta=(.10,.07,.05));g=z.tessuto(U(grow(z.torace,.009),z.manica(1,1.72,1.02,largo=.005),z.manica(-1,1.20,1.02,3.,largo=.005),k=.02),.0052,6.);g=orlo(g,z.pel[1]-.020,.030);g=z.scollo(g,.030,.130,.026);z.veste(g,CA,imp=1.4);z.bottoni(g,[(.002,1.275-.068*i) for i in range(4)],(.80,.79,.74),.0060)
    for x,L,s_ in((.040,.30,.020),(-.026,.37,-.025)):   # il nodo ha ceduto: la cravatta pende slacciata
        P=[(x*(1.25-.4*t)+s_*t,1.415-L*t,.5) for t in np.linspace(0,1,7)];z.veste(nastro_su(U(g,z.cono(.012),k=.01),P,(0,0,-1),.040,.0085,.0050),RO,2,1.6,.0030,z.pb,tagli=False)
    pl=[g_ for g_ in (z.su(.090,1.30,sd=g),)];m=normale(g,pl[0]);z.ad_pezzi([scatola(pl[0]+m*.005,(.030,.012,.0022),basis(m))],(.70,.60,.26),r=.3,m=.7,k=0,h=.002,w=.3,osso=CHS)
    for l in(1,-1): z.scarpa(l,(.085,.060,.045),(.03,.03,.03),'classica',1.02)
    return z.fatto()
def gola():
    "il gozzo dell'Ospite, visto a parte perche pulsa: sotto la pelle si vede la spina arrotolata. Sta dove sta nel corpo"
    z=Morto(hd=(-.060,1.640,.075),hs=.98,gira=(14,0,26),pelle=(.60,.39,.36),seme=152);n=z.nk;z.s=[];z.osso=CHS;C=n+A(.042,.050,.035);go=U(ell(C,(.112,.104,.108)),ell(n+A(-.055,.020,.045),(.070,.066,.070)),ell(n+A(.02,.02,-.055),(.085,.078,.066)),k=.035)
    sp=[]
    for t in np.linspace(0,1,17): a=-1.1+t*6.6;q=.098-.052*t;d=norm(A(np.sin(a)*q*1.1+.35*.05,.066-.02*t+np.cos(a)*q*.8,.085+.010*np.sin(a)));sp.append(ell(posa(go,C+d*.35,-d,-.008),(.0205-.006*t,)*3))
    go=U(go,*sp,k=.012);go=disp(go,lambda p:.0022*noise(p,40.),.004);[z.tinta(C+A(*o),(.055,.060,.055),q,.70) for o,q in(((.07,.05,.05),(.44,.13,.24)),((-.03,-.05,.09),(.40,.12,.20)),((.02,.09,.0),(.72,.52,.36)),((.09,-.04,-.02),(.36,.12,.26)))]
    z.sporca(C+A(-.03,-.08,.07),(.06,.05,.06),.8,1.6);z.ad(go,z.pelle,.28,0,4,.0040,0,1.9);z.bolle(C,(.115,.110,.105),9,5,go,(.007,.014),(.2,.3,.9),(.70,.50,.30),CHS)
    return z.fatto()
def vertebra():
    "un anello della spina che esce dal collo: in gioco se ne mettono tanti in fila. Asse y, le punte verso -z"
    z=Morto(seme=6);z.s=[];z.osso=CHS;OS=(.80,.72,.55);z.sporca((0,-.012,0),(.03,.012,.03),.7,1.)
    z.ad_pezzi([tubo([A(0,y,0) for y in(-.0225,-.017,-.006,.006,.017,.0225)],[.0250,.0300,.0225,.0225,.0300,.0250],9,su=(.2,.1,1)),tubo([A(0,.004,-.012),A(0,.000,-.042),A(0,-.016,-.074)],[.0125,.0085,.0008],5)]+[tubo([A(x*.012,0,-.004),A(x*.042,.003,-.012),A(x*.058,.014,-.018)],[.0105,.0068,.0008],5) for x in(1,-1)],OS,r=.34,k=0,h=.0024,w=.5)
    z.ad_pezzi([tubo([A(x,-.032,zz),A(x*1.12,0,zz*1.12),A(x,.032,zz)],[.0085,.0125,.0085],6) for x,zz in((.020,.016),(-.020,.016),(.0,.027),(.024,-.010),(-.024,-.010))],CARNE,r=.2,k=9,h=.0024,w=0,sangue=0);return z.fatto()
def uncino():
    "la punta della spina: una lama d'osso ricurva. La base in basso, y in avanti, il taglio verso z"
    z=Morto(seme=7);z.s=[];z.osso=CHS;z.sporca((0,.16,.03),(.05,.07,.06),.9,1.);P=[A(0,.215*np.sin(t*1.25),.020+.165*t*t*t-.045*np.sin(t*3.1)) for t in np.linspace(0,1,12)]
    z.ad_pezzi([tubo(P,[.024,.031,.034,.033,.031,.028,.0245,.021,.0165,.012,.0065,.0006],8,piatto=.40,su=(1,0,0)),tubo([A(0,.055,-.015),A(0,.060,-.055),A(0,.030,-.085)],[.013,.008,.0006],5),tubo([A(0,.10,-.02),A(0,.115,-.055),A(0,.095,-.080)],[.011,.007,.0006],5)],(.84,.77,.60),r=.25,k=0,h=.002,w=.6);z.ad_pezzi([tubo([A(x,-.02,.0),A(x*1.2,.03,-.004),A(x*.5,.085,.0)],[.013,.016,.003],6) for x in(.020,-.020)],CARNE,r=.2,k=9,h=.0024,w=0);return z.fatto()
def cieco():
    "l'addetto alla frutta e verdura: grembiule verde, e i funghi che gli sono cresciuti dagli occhi e fuori dal cranio"
    z=Morto(sh=.172,shy=.152,ga=.88,gl=.92,hip=.093,tor=(.94,1.03,.92),hd=(0,1.630,.030),hs=1.02,gira=(2,0,20),mano=1.18,bac=.96,br=(.310,.295),pelle=(.56,.56,.47),seme=161,collo=.94);c=z.chs;VE=(.130,.270,.140);CR=CREMA;BR=(.64,.27,.08)
    z.testa(lar=.97,mas=.92,giu=.030,storta=-.004,scavo=1.6,zig=1.2,occhi=(0,0),orecchie=(1,1),rosso=.6,rughe=1.4,cranio_rotto=((.046,.098,.010),(.034,.030,.044)));z.collo();z.chioma(lambda p:np.maximum(folti(.012)(p),p[...,0]-.012),(.36,.31,.24),.0065,.30);z.braccia(imp=1.3);z.mani(1,.4,1.8);z.mani(-1,.5,1.8)
    # i funghi: dagli occhi, a grappolo; dal cranio, piu grandi; qualcuno sul collo e sulla spalla
    F_=[]
    for x in(1,-1):
        o=A(x*.0310,.0125,.0800);q=1.0 if x>0 else .86
        for d,g,r in(((x*.10,.18,1.),.046,.0300),((x*.62,.46,.80),.034,.0205),((-x*.18,.72,.75),.036,.0175),((x*.45,-.38,.85),.030,.0165),((x*.95,.02,.55),.026,.0130),((-x*.22,-.30,.95),.026,.0115)): F_.append(fungo(o,d,g*q*1.25,r*q*1.42))
    for p,d,g,r in(((.046,.100,.010),(.40,1.,.10),.052,.0440),((.062,.080,-.022),(1.,.62,-.25),.044,.0330),((.030,.118,-.030),(.05,1.,-.55),.040,.0300),((.062,.078,.040),(.95,.50,.62),.036,.0270),((.022,.118,.030),(-.15,1.,.55),.032,.0220),((.076,.050,.004),(1.,.12,.05),.034,.0240),((.070,.052,-.045),(.9,.15,-.6),.030,.0190)): F_.append(fungo(p,d,g*1.45,r*1.72))
    z.osso=HEAD;z.ad_pezzi([a for a,_ in F_],(.74,.69,.57),z.H,r=.6,k=0,h=.002,w=0,sangue=.25);z.ad_pezzi([b for i,(_,b) in enumerate(F_) if i<12],CR,z.H,r=.36,k=0,h=.002,w=0,sangue=.12);z.ad_pezzi([b for i,(_,b) in enumerate(F_) if i>=12],BR,z.H,r=.32,k=0,h=.002,w=0,sangue=.12)
    for o in((.031,.012,.075),(-.031,.012,.075),(.046,.098,.010)): z.tinta(z.in_testa(o),(.030,.028,.030),(.40,.36,.22),.75)
    q=z.calzoni((.235,.215,.18),.96,.060,cinta=(.12,.09,.06));g=z.tessuto(U(grow(z.torace,.009),z.manica(1,.95,.96,largo=.006),z.manica(-1,.88,.96,3.,largo=.006),k=.02),.0050,9.);g=orlo(g,z.pel[1]-.02,.02);g=z.scollo(g,.012,.060,.008);z.veste(g,(.62,.62,.52),14,1.4)
    pe=grow(U(z.torace,z.bacino,k=.05),.013);z.veste(inter(z.tessuto(pe,.0050,2.),zona(lambda p:np.maximum(np.maximum(p[...,1]-(c[1]+.075),1.035-p[...,1]),np.maximum(np.abs(p[...,0])-.098-.30*np.maximum(0,c[1]-p[...,1]),-p[...,2])))),VE,2,1.5);z.grembiule(VE,U(z.torace,z.bacino,z.gamba(1),z.gamba(-1),k=.04),1.050,.500,lambda v:.155+.030*v,2,.0055,.024,sfila=.03,ph=2.)
    z.veste(cinghia(pe,[(A(np.sin(a)*.6,1.045,np.cos(a)*.6),(-np.sin(a),0,-np.cos(a))) for a in np.linspace(-np.pi,np.pi,15)],.026,.0085,.004,2),tuple(np.array(VE)*.7),2,1.2,.0032,z.pb,tagli=False)
    p=z.su(.0,1.215,t=.012);z.ad_pezzi([gettone(p,(0,.1,1),.030,.0030,16)],(.66,.12,.09),r=.4,k=0,h=.002,w=.1,osso=CHS);z.ad_pezzi([tubo([p+A(.004,.026,.003),p+A(.012,.042,.004)],[.004,.002],5)],(.30,.42,.12),r=.5,k=0,h=.002,w=0,osso=CHS)
    sh=[fungo(posa(U(z.torace,z.braccio(1),k=.03),A(*o)+A(0,.2,0),(0,-1,0),.012),d,g_*1.4,r*1.75) for o,d,g_,r in((z.shL+A(.0,0,-.01),(.35,1.,.1),.040,.0330),(z.shL+A(-.055,0,-.03),(-.1,1.,-.35),.030,.0220),(z.shL+A(.035,0,.035),(.6,.9,.6),.028,.0190),(z.shL+A(-.03,0,.045),(0,.9,.7),.024,.0160))];z.osso=z.pb;z.ad_pezzi([a for a,_ in sh],(.74,.69,.57),r=.6,k=0,h=.002,w=0,sangue=0);z.ad_pezzi([b for _,b in sh],BR,r=.36,k=0,h=.002,w=0,sangue=.1)
    z.sporca(c+A(.02,.06,.12),(.07,.08,.08),.55,2.4);z.sporca(z.kR+A(0,.0,.05),(.05,.07,.05),.5,2.)
    for l in(1,-1): z.scarpa(l,(.20,.165,.12),GOMMA,'lavoro',1.02)
    return z.fatto()
def sporoso():
    "la donna delle pulizie: camice celeste, schiena curva sotto un grappolo di vesce chiare, piene di polvere"
    z=Morto(sh=.166,shy=.142,ga=.92,gl=.92,hip=.098,tor=(.98,1.,1.),hd=(0,1.595,.085),hs=1.0,gira=(8,0,-6),mano=1.0,bac=1.08,pelle=(.60,.585,.475),seme=171,collo=.94);c=z.chs;CE=(.27,.435,.555);BI=(.66,.67,.65)
    z.testa(lar=.98,mas=.90,giu=.026,storta=.006,scavo=1.1,palpebre=(26,16),iride=(.52,.50,.38),bulbo=(.62,.60,.50),rosso=.6);z.collo();lim=lambda p:np.where(p[...,2]>.018,.070-p[...,1]+.30*(p[...,2]-.05),np.where(p[...,2]>-.02,.020-p[...,1]+1.6*(p[...,2]+.02),-.034-p[...,1]));z.chioma(lim,(.40,.26,.15),.0090,.9,ciuffi=26,lungo=(.02,.05));z.braccia();z.mani(1,.5,guanto=(.66,.50,.10));z.mani(-1,.6,guanto=(.66,.50,.10))
    z.osso=HEAD;z.ad(z.H(disp(ell((0,.098,-.090),(.040,.036,.036)),lambda p:.0030*np.sin(np.arctan2(p[...,0],p[...,1]-.098)*9+p[...,2]*90),.004)),(.40,.26,.15),.6,0,10,.0026,.1,1.6)
    z.calzoni((.30,.33,.36),.98,.062,fino=.02);g=z.tessuto(U(grow(z.torace,.010),z.manica(1,1.02,.96,largo=.006),z.manica(-1,.98,.96,3.,largo=.006),k=.02),.0052,5.);g=S(lambda p,q=g:np.maximum(q(p),.99-p[...,1]),g.lo,g.hi);g=cut(z.scollo(g,.012,.070,.010),strappo(c+A(0,.05,-.16),(.135,.150,.085)));z.veste(g,CE,imp=1.4);z.gonna(CE,1.035,.560,(.140,.112),(.225,.205),9,.018,.030,ph=1.2,segue=.80);z.abbottona(g,BI,y1=1.02,w=.026,n=4)
    p=z.su(-.080,1.285,sd=g);m=normale(g,p);z.ad_pezzi([scatola(p+m*.005,(.028,.018,.0022),basis(m))],(.74,.74,.70),r=.4,k=0,h=.002,w=.1,osso=CHS)
    # le vesce: una grande gobba e le altre attorno, ognuna col suo foro in cima
    SA=[((.030,.110,-.205),.150),((-.120,.060,-.165),.112),((.140,-.010,-.150),.100),((-.030,-.090,-.185),.118),((-.070,.215,-.130),.088),((.105,.200,-.110),.078),((.105,-.130,-.135),.070),((-.145,-.070,-.115),.066),((-.165,.165,-.055),.056),((.185,.105,-.060),.052)];z.osso=CHS
    def pol(p): k=liscio(noise(p,17.)+.6*noise(p,41.),-.25,.55)[:,None];b=liscio(p[:,1],c[1]-.20,c[1]+.26)[:,None];return (np.array((.50,.36,.20),F)*(1-k)+np.array((.80,.73,.55),F)*k)*(.74+.30*b)
    sa=[disp(ell(c+A(*o),(r,r*.93,r)),lambda p,r=r:.0014*noise(p,60.)+.0022*np.maximum(0,noise(p,26.)),.005) for o,r in SA];z.ad(U(*sa,k=.007),pol,.62,0,4,.0052,0,1.5,sangue=.45)
    O_=[];SC=[]
    for (o,r) in SA:
        o=c+A(*o);d=norm(o-(c+A(0,-.02,.02))+A(0,.10,0));q=o+d*r*.985;O_.append(gettone(q,d,r*.17,.0040,9));SC.append(tubo(cerchio(q+d*.001,d,r*.20,11),r*.055,5,True))
        for k_ in range(5): e=norm(d+A(*z.r.normal(size=3))*.65);SC.append(gettone(o+e*r*.985,e,r*.065,.0032,6,.4))
    z.ad_pezzi(O_,(.10,.075,.045),r=.9,k=0,h=.002,w=0,sangue=0);z.ad_pezzi(SC,(.56,.43,.24),r=.8,k=0,h=.002,w=0,sangue=0);z.bolle(c+A(0,.06,-.02),(.19,.16,.13),9,12,U(z.torace,ell(z.shL,(.075,)*3),ell(z.shR,(.075,)*3),k=.03),(.012,.024),(0,.7,-.5),(.70,.60,.40),z.pb)
    z.sporca(c+A(.02,.08,.12),(.07,.08,.07),.6,2.4);z.gambe_nude(imp=1.,fino=.60) if 0 else None
    for l in(1,-1): z.scarpa(l,(.60,.60,.58),(.40,.40,.40),'pantofola',.98)
    return z.fatto()
from cane_morto import cane
MESTIERI={'bestione':(bestione,24000),'vomitatore':(vomitatore,22000),'gonfio':(gonfio,23000),'corazzato':(corazzato,23000),'macellaio':(macellaio,28000),'vedova':(vedova,28000),'carrellista':(carrellista,21000),'carrello':(carrello,9000),'bruciato':(bruciato,21000),'ospite':(ospite,21000),'ospite_aperto':(lambda:ospite(False),21000),'gola':(gola,3600),'vertebra':(vertebra,300),'uncino':(uncino,420),'cieco':(cieco,24000),'sporoso':(sporoso,24000),'budella':(budella,5600),'cane':(cane,18000)}
if __name__=='__main__':
    q=float(sys.argv[2]) if len(sys.argv)>2 else 1.6
    for n in (MESTIERI if sys.argv[1]=='tutti' else sys.argv[1].split(',')): t=time.time();f,m=MESTIERI[n];s,g=f();build(s,{'m':m},q,'zombie_'+n,giunti=g);print(n,round(time.time()-t),'s',flush=True)

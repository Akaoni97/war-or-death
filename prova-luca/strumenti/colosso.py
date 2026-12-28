"""L'Ammasso, il boss della campagna zombie (nota di Luca BOSS-LANCIATORE-BOZZI): il corpo, i bozzi e i mutanti senza gambe che ne nascono.
Con numpy, scikit-image e fast_simplification:  python colosso.py tutti 0.45   poi  strumenti/bin2res.gd  per i .res"""
import os,sys,time; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True
from corpo_morto import *
def braccio_libero(z,P,g,col,mano=1.,seme=1,aperta=.7):
    "un braccio in piu: P spalla, gomito, polso; con la mano aperta. Tutto rigido sul petto"
    a,e,w=[A(*x) for x in P];d=norm(w-e);z.osso=CHS;b=U(ell(a,(.066*g,)*3),cone(a,e,.052*g,.040*g),ell(e,(.038*g,)*3),cone(e,w,.043*g,.024*g),ell(e*.7+w*.3,(.046*g,)*3),k=.03)
    r=np.random.default_rng(seme);u=norm(np.cross(d,(.2,1,.3)));n=np.cross(u,d);m=.0011*0+mano;c=w+d*.045*m;o=[xf(ell((0,0,0),A(.040,.017,.048)*m),np.stack([u,n,d],1),c),cone(w-d*.01,c,.024*m,.026*m)]
    for i in range(4):
        k=i-1.5;p=c+d*.040*m+u*k*.021*m;v=norm(d+u*k*.22);f=r.uniform(5,35)*aperta
        for L,r0,r1 in((.046,.0100,.0088),(.034,.0088,.0076),(.026,.0078,.0055)): q=norm(v*np.cos(np.radians(f))-n*np.sin(np.radians(f)));t=p+q*L*m;o.append(cone(p,t,r0*m,r1*m));p=t;f+=r.uniform(14,38)
    p=c-d*.012*m+u*.032*m;t=p+norm(d*.5+u*.85)*.045*m;o+=[cone(p,t,.0145*m,.0112*m),cone(t,t+norm(d+u*.2)*.034*m,.0110*m,.0070*m)]
    s=disp(U(b,U(*o,k=.007),k=.010),lambda p:.0022*noise(p,30.),.004);z.ad(s,col,.6,0,4,.0040,.1,1.1);z.sporca(c,(.07*m,)*3,.7,1.3);return s
def schiena(z,*g,k=.07): z.torace=U(z.torace,*[ell(z.chs+A(*c),r) for c,r in g],k=k)
def pezzi(z): 
    for l in(1,-1): z.tinta(z.eL if l>0 else z.eR,(.1,.1,.1),tuple(np.array(z.base_)*(.7,.55,.55)),.6)
def ammasso():
    "tanti morti fusi in uno. Schiena a montagna, bocca nel ventre. Tre culle: due sulla schiena e la bocca davanti (PedinaColosso.CULLE)"
    z=Morto(sh=.335,shy=.150,ga=2.35,gl=1.75,hip=.160,tor=(1.85,1.05,2.0),hd=(0.02,1.455,.235),hs=.94,gira=(12,0,-9),mano=2.0,bac=1.75,br=(.370,.360),pelle=(.255,.225,.185),seme=201,collo=1.7);c=z.chs
    schiena(z,((0,.17,-.13),(.31,.25,.22)),((-.17,.30,-.13),(.19,.18,.17)),((.20,.24,-.15),(.17,.15,.16)),((0,-.15,.08),(.27,.22,.21)),((.13,.05,.15),(.14,.11,.09)),((-.13,.05,.15),(.14,.11,.09)))
    z.testa(lar=1.08,mas=1.35,giu=.050,storta=.010,guance=.2,scavo=.8,occhi=(1,0),palpebre=(14,22),ghigno=1.,rughe=2.,cranio_rotto=((.035,.105,.020),(.030,.028,.036)));z.collo(imp=1.1)
    z.braccia(imp=2.0,fonde=.012);z.mani(1,.8);z.mani(-1,.9);pezzi(z)
    f=z.su(.02,1.085);z.ferita(f,(.125,.105,.090),forza=1.,cola=2.4,interiora=True)
    for i,a in enumerate(np.linspace(0,2*np.pi,15)[:-1]):   # i denti del ventre: costole spezzate
        p=f+A(np.cos(a)*.128,np.sin(a)*.108,.3);p=posa(z.torace,p,(0,0,-1));z.ad_pezzi([tubo([p-A(0,0,.02),p+A(-np.cos(a)*.030,-np.sin(a)*.026,.028),p+A(-np.cos(a)*.066,-np.sin(a)*.055,.026)],[.014,.011,.001],6)],OSSO,r=.5,k=0,h=.003,w=.3,osso=CHS,sangue=.6)
    n=z.nudo(.010,2.6,.0052)
    for i,(o,col) in enumerate([((.20,.10,-.02),(.46,.50,.42)),((-.22,.14,.0),(.56,.50,.44)),((-.05,.30,-.10),(.40,.44,.36)),((.0,-.2,.16),(.55,.42,.38)),((.2,-.15,.05),(.42,.36,.40))]): z.tinta(c+A(*o),(.13,.12,.13),tuple(np.array(col)*.55),.75)
    BR=[((-.32,.26,-.04),(-.54,.42,.02),(-.60,.64,.14)),((.33,.24,-.04),(.56,.34,.04),(.70,.52,.16)),((.04,.36,-.16),(.10,.62,-.24),(.02,.82,-.18)),((-.30,.10,-.18),(-.44,.16,-.40),(-.56,.34,-.44)),((.25,.02,.16),(.36,-.08,.34),(.30,-.26,.42)),((-.20,-.08,.20),(-.30,-.22,.36),(-.18,-.36,.44)),((.16,-.22,-.16),(.30,-.30,-.32),(.38,-.14,-.46))]
    PE=[(.46,.50,.42),(.58,.50,.44),(.40,.42,.38),(.52,.46,.42),(.44,.36,.38),(.55,.55,.46),(.48,.44,.36)]
    for i,P in enumerate(BR): braccio_libero(z,[c+A(*x) for x in P],1.0,tuple(np.array(PE[i])*.6),1.15,30+i)
    for x in(1,-1): culla(z,c+A(.225*x,.33,-.235),norm(A(.45*x,.75,-.55)),.105,x)
    z.calzoni((.17,.165,.18),.98,.085,fino=.36,tagli=[(z.kL+A(0,.02,.09),(.07,.07,.07))]);z.gambe_nude(imp=1.3,fino=.52)
    for l in(1,-1): z.piede(l)
    z.sporca(c+A(0,.05,.2),(.2,.12,.15),.7,2.2);return z.fatto()

def culla(z,p,d,r,seme):
    "dove nasce un mutante: un cratere di carne viva con l'orlo strappato"
    B=basis(norm(d));z.osso=CHS;p=posa(z.torace,p+d*.25,-d)
    gi=[p+(B[:,0]*np.cos(a)+B[:,1]*np.sin(a))*r*(1+.10*np.sin(3*a+seme))+d*.004 for a in np.linspace(0,2*np.pi,15)]
    z.ad(disp(U(*[cap(gi[i],gi[i+1],.026+.006*np.sin(i*2.1+seme)) for i in range(14)],k=.02),lambda q:.004*noise(q,38.),.006),tuple(np.array(z.base_)*(.95,.60,.58)),.42,0,4,.0044,.1,1.4)
    z.ad(disp(xf(ell((0,0,0),(r,r,.030)),np.stack([B[:,0],B[:,1],norm(d)],1),p),lambda q:.005*noise(q,34.),.007),CARNE,.22,0,9,.0046,0,1.4);z.sporca(p,(r*1.7,)*3,1.,2.4)
def moncone(z,lungo=.26,spina=6):
    "dove finivano le gambe: orlo di pelle, carne, la spina e quello che ne pende"
    p0=z.pel;z.osso=PEL;z.sporca(p0+A(0,-.03,0),(.26,.17,.20),1.,1.6);z.ad(disp(ell(p0+A(0,-.045,-.006),(.132,.052,.100)),lambda p:.012*noise(p,26.)+.006*noise(p,60.),.018),CARNE,.25,0,9,.0042,0,2.)
    S_=[p0+A(.012*np.sin(i*.9),-.060-.036*i,-.026-.005*i) for i in range(spina)]
    z.ad(U(*[U(ell(q,(.0235,.0125,.0215)),cone(q+A(0,0,-.012),q+A(0,-.010,-.044),.0085,.0045),cap(q+A(-.030,.002,-.010),q+A(.030,.002,-.010),.0062),k=.006) for q in S_]),OSSO,.45,0,0,.0030,.3,2.,sangue=.8)
    r_=np.random.default_rng(12);co=[]
    for x0,z0,q,g in((.050,.030,1.,.0175),(-.055,.020,.75,.0165),(.005,.050,.55,.0180)):
        n=26;f=r_.uniform(0,6);L=lungo*q;co.append(tubo([p0+A(x0+.026*np.sin(17*L*t+f)*min(1.,t*5),-.05-L*t,z0+.022*np.cos(19*L*t+f)*min(1.,t*5)) for t in np.linspace(0,1,n)],[g*(1+.13*np.sin(i*1.35))*(1-.45*(i/n)**4) for i in range(n)],7))
    z.ad_pezzi(co,(.46,.20,.17),r=.18,k=9,h=.003,w=0,sangue=.55)
def mozzato():
    "lo sventrato: gli hanno strappato via tutto dal bacino in giu. Resta mezza felpa e due braccia lunghissime"
    z=Morto(sh=.180,shy=.150,ga=.98,hip=.090,tor=(.98,1.,.98),hd=(0,1.600,.075),hs=1.05,gira=(10,0,-10),mano=1.30,bac=.92,br=(.330,.330),pelle=(.42,.385,.33),seme=231,collo=.95);c=z.chs
    z.testa(lar=.98,mas=1.25,giu=.075,storta=-.012,scavo=1.4,zig=1.15,guance=-.1,palpebre=(6,8),ghigno=.6,rughe=1.5);z.collo(imp=1.3);z.chioma(lambda p:np.maximum(.045-p[...,1],p[...,2]-.035),(.10,.085,.07),.0060,.40)
    z.braccia(imp=1.5);z.mani(1,1.,unghie=(.10,.08,.06));z.mani(-1,1.,unghie=(.10,.08,.06));f=z.su(.035,1.13);z.ferita(f,(.075,.070,.070),costole=True,cola=2.6);z.nudo(.0032,1.5,costole=.0034)
    z.osso=PEL;z.ad(cut(disp(z.bacino,lambda p:.004*noise(p,30.),.006),ell(z.pel+A(0,-.115,0),(.20,.085,.16))),z.pelle,.55,0,4,.0042,.1,1.4);moncone(z)
    g=z.tessuto(U(grow(z.torace,.011),z.manica(1,.80,1.05,largo=.006),z.manica(-1,.35,1.05,2.,largo=.006),k=.02),.0060,4.);g=orlo(g,1.115,.050,19.);g=cut(z.scollo(g,.018,.02),strappo(f+A(0,-.02,.03),(.095,.085,.09)),strappo(c+A(-.12,.0,-.10),(.07,.09,.07)))
    z.veste(g,(.30,.115,.085),imp=1.4);z.sporca(c+A(0,-.06,.1),(.16,.12,.14),1.,2.2);z.sporca(z.hd+A(0,-.08,.08),(.06,.06,.06),1.,2.);return z.fatto()
def mozzato_due():
    "il mutato: e nato cosi dal boss, senza gambe. Pelle tesa, gobba, un braccio enorme e la coda di carne"
    z=Morto(sh=.200,shy=.145,ga=1.18,hip=.090,tor=(1.10,1.,1.10),hd=(-.02,1.565,.115),hs=1.05,gira=(14,0,14),mano=1.42,bac=.90,br=(.330,.330),pelle=(.40,.29,.30),seme=232,collo=1.35);c=z.chs
    z.torace=U(z.torace,ell(c+A(.06,.12,-.10),(.15,.13,.12)),ell(c+A(-.10,.05,-.08),(.10,.12,.10)),k=.06)
    z.testa(lar=1.05,mas=1.30,giu=.082,storta=.014,scavo=1.2,occhi=(1,1),palpebre=(4,10),orecchie=(1,0),rughe=1.8,cranio_rotto=((.030,.105,.015),(.028,.026,.032)));z.collo(imp=1.3)
    z.braccia(imp=1.6);z.mani(1,1.,unghie=(.09,.05,.05));z.mani(-1,.8,unghie=(.09,.05,.05));VI=(.30,.13,.24)
    for o in((.12,.1,-.05),(-.12,-.05,.05),(0,-.15,.05)): z.tinta(c+A(*o),(.11,.11,.11),VI,.55)
    f=z.su(-.02,1.20);z.ferita(f,(.055,.085,.070),costole=True,cola=2.2);z.nudo(.0045,1.7,costole=.0026,vene=(.27,.09,.17));z.bolle(c+A(.05,.10,-.10),(.15,.12,.12),11,14,z.torace,(.012,.026),(0,.5,-.8),(.72,.42,.16))
    p0=z.pel;z.osso=PEL;co=[p0+A(.02*np.sin(i*1.1),-.02-.050*i,-.004*i) for i in range(6)]
    z.ad(disp(U(z.bacino if 0 else ell(p0+A(0,.02,-.01),(.135,.10,.105)),*[ell(q,(.105*(1-.13*i),.050,.085*(1-.13*i))) for i,q in enumerate(co)],k=.035),lambda p:.005*noise(p,24.)+.0035*np.sin(p[...,1]*150),.009),z.pelle,.45,0,4,.0044,.1,1.7)
    z.ad(disp(ell(co[-1]+A(0,-.02,0),(.048,.045,.042)),lambda p:.007*noise(p,40.),.009),CARNE,.22,0,9,.0036,0,1.4);z.sporca(co[-1],(.09,.10,.09),1.,1.);z.sporca(z.hd+A(0,-.08,.08),(.07,.07,.07),1.,2.4);z.sporca(c+A(0,0,.12),(.12,.12,.10),.7,2.);return z.fatto()
def bozzo():
    "la sacca: pelle tesa color ambra, vene, e dentro si vede chi sta crescendo. Nasce in y=0 e cresce verso +y; +z e il davanti. Misure dei mutanti"
    z=Morto(seme=240,pelle=(.42,.25,.22));o=A(0,.36,0);z.osso=CHS
    dentro=U(ell(o+A(0,.14,.14),(.115,.130,.120)),ell(o+A(0,-.08,-.04),(.150,.20,.130)),cone(o+A(.15,.05,.0),o+A(.22,-.12,.14),.050,.040),cone(o+A(.22,-.12,.14),o+A(.10,.02,.27),.040,.032),cone(o+A(-.15,.05,.0),o+A(-.24,-.05,.10),.050,.040),cone(o+A(-.24,-.05,.10),o+A(-.17,.16,.24),.040,.032),k=.05)
    dita=[cone(o+A(-.17,.16,.24),o+A(-.17,.16,.24)+norm(A(-.35+.24*i,.8,.5))*.115,.019,.013) for i in range(4)]+[cone(o+A(.10,.02,.27),o+A(.10,.02,.27)+norm(A(-.5+.26*i,.25,.75))*.075,.019,.013) for i in range(4)]
    viso=[ell(o+A(0,.15,.255),(.070,.085,.050)),ell(o+A(0,.135,.300),(.018,.030,.020))]
    s=disp(cut(U(ell(o+A(0,.03,.02),(.250,.350,.255)),ell(o+A(.10,-.14,-.08),(.22,.19,.20)),ell(o+A(-.13,-.10,.05),(.19,.20,.18)),ell(o+A(.12,.10,-.10),(.15,.17,.14)),*viso,U(*dita,k=.012),k=.030),ell(o+A(.034,.170,.330),(.020,.013,.022)),ell(o+A(-.034,.170,.330),(.020,.013,.022)),k=.014),lambda p:.0022*noise(p,26.),.004)
    def col(V):
        d=dentro(V);k=liscio(d,-.010,.115)[:,None];n=(.80+.30*noise(V,13.))[:,None];b=liscio(V[:,1],.02,.30)[:,None]
        return np.clip((np.array((.150,.030,.030),F)*(1-k)+np.array((.62,.215,.085),F)*k)*n*(.40+.60*b),0,1)
    z.ad(s,col,.16,0,12,.0052,.05,2.2,sangue=.25)
    ve=lambda w,a,b:S(lambda p:(np.abs(noise(p+a,b)+.35*noise(p,b*2.3))-w)*.05,s.lo,s.hi)
    z.ad(inter(grow(s,.0036),U(ve(.020,7.,8.),ve(.012,31.,15.))),(.30,.040,.050),.30,0,4,.0046,0,1.3)
    pe=S(lambda p:p[...,1]-.20-.13*noise(p,7.)-.06*noise(p,17.),s.lo-.02,s.hi);z.ad(disp(inter(grow(s,.0075),pe),lambda p:.0035*noise(p,30.),.005),z.pelle,.45,0,4,.0050,.1,1.2)   # la pelle del boss che si e aperta attorno
    r=np.random.default_rng(4)
    for i in range(9):   # radici di carne che lo tengono al boss
        a=i*2*np.pi/9+r.uniform(-.2,.2);h=r.uniform(.22,.42);P=[A(np.cos(a)*q,y,np.sin(a)*q) for q,y in((.30,-.06),(.285,.04),(.300,.04+h*.45),(.255,.04+h))];z.ad_pezzi([tubo(P,[.050,.036,.020,.003],7)],tuple(np.array((.46,.20,.18))*r.uniform(.8,1.1)),r=.28,k=9,h=.003,w=0,sangue=.7)
    z.ad(disp(U(*[cap(A(np.cos(a)*.27,.0,np.sin(a)*.27),A(np.cos(a+.45)*.27,.0,np.sin(a+.45)*.27),.055) for a in np.arange(0,6.28,.45)],k=.03),lambda p:.008*noise(p,24.),.011),(.40,.20,.18),.4,0,4,.0060,0,1.);z.sporca(A(0,.0,0),(.34,.14,.34),1.,1.);z.sporca(o+A(0,.08,.28),(.07,.06,.06),.7,2.);return z.fatto()
G={'colosso':(ammasso,34000),'mozzato':(mozzato,17000),'mozzato_due':(mozzato_due,17000),'bozzo':(bozzo,9000)}
if __name__=='__main__':
    q=float(sys.argv[2]) if len(sys.argv)>2 else 1.
    for n in (G if sys.argv[1]=='tutti' else sys.argv[1].split(',')): t=time.time();f,k=G[n];s,g=f();build(s,{'m':k},q,'zombie_'+n,giunti=g);print(n,round(time.time()-t),'s',flush=True)

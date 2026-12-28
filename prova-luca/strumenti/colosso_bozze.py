import sys,time
import os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode=True
from corpo_morto import *
RUG=(.27,.185,.135)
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
    "A: tanti morti fusi in uno. Schiena a montagna, bocca nel ventre"
    z=Morto(sh=.335,shy=.150,ga=2.35,gl=1.75,hip=.160,tor=(1.85,1.05,2.0),hd=(0.02,1.455,.235),hs=.94,gira=(12,0,-9),mano=2.0,bac=1.75,br=(.370,.360),pelle=(.255,.225,.185),seme=201,collo=1.7);c=z.chs
    schiena(z,((0,.17,-.13),(.31,.25,.22)),((-.17,.30,-.13),(.19,.18,.17)),((.20,.24,-.15),(.17,.15,.16)),((0,-.15,.08),(.27,.22,.21)),((.13,.05,.15),(.14,.11,.09)),((-.13,.05,.15),(.14,.11,.09)))
    z.testa(lar=1.08,mas=1.35,giu=.050,storta=.010,guance=.2,scavo=.8,occhi=(1,0),palpebre=(14,22),ghigno=1.,rughe=2.,cranio_rotto=((.035,.105,.020),(.030,.028,.036)));z.collo(imp=1.1)
    z.braccia(imp=2.0,fonde=.012);z.mani(1,.8);z.mani(-1,.9);pezzi(z)
    f=z.su(.02,1.085);z.ferita(f,(.125,.105,.090),forza=1.,cola=2.4,interiora=True)
    for i,a in enumerate(np.linspace(0,2*np.pi,15)[:-1]):   # i denti del ventre: costole spezzate
        p=f+A(np.cos(a)*.128,np.sin(a)*.108,.3);p=posa(z.torace,p,(0,0,-1));z.ad_pezzi([tubo([p-A(0,0,.02),p+A(-np.cos(a)*.030,-np.sin(a)*.026,.028),p+A(-np.cos(a)*.066,-np.sin(a)*.055,.026)],[.014,.011,.001],6)],OSSO,r=.5,k=0,h=.003,w=.3,osso=CHS,sangue=.6)
    n=z.nudo(.010,2.6,.0052)
    for i,(o,col) in enumerate([((.20,.10,-.02),(.46,.50,.42)),((-.22,.14,.0),(.56,.50,.44)),((-.05,.30,-.10),(.40,.44,.36)),((.0,-.2,.16),(.55,.42,.38)),((.2,-.15,.05),(.42,.36,.40))]): z.tinta(c+A(*o),(.13,.12,.13),tuple(np.array(col)*.55),.75)
    BR=[((-.26,.36,-.10),(-.40,.60,-.06),(-.33,.80,.06)),((.24,.32,-.12),(.42,.48,-.10),(.52,.66,.02)),((.04,.36,-.16),(.10,.62,-.24),(.02,.82,-.18)),((-.30,.10,-.18),(-.44,.16,-.40),(-.56,.34,-.44)),((.25,.02,.16),(.36,-.08,.34),(.30,-.26,.42)),((-.20,-.08,.20),(-.30,-.22,.36),(-.18,-.36,.44)),((.16,-.22,-.16),(.30,-.30,-.32),(.38,-.14,-.46))]
    PE=[(.46,.50,.42),(.58,.50,.44),(.40,.42,.38),(.52,.46,.42),(.44,.36,.38),(.55,.55,.46),(.48,.44,.36)]
    for i,P in enumerate(BR): braccio_libero(z,[c+A(*x) for x in P],1.0,tuple(np.array(PE[i])*.6),1.15,30+i)
    z.calzoni((.17,.165,.18),.98,.085,fino=.36,tagli=[(z.kL+A(0,.02,.09),(.07,.07,.07))]);z.gambe_nude(imp=1.3,fino=.52)
    for l in(1,-1): z.piede(l)
    z.sporca(c+A(0,.05,.2),(.2,.12,.15),.7,2.2);return z.fatto()
def gomma(c,ax,R=.150,r=.050):
    c=A(*c);ax=norm(ax);B=basis(ax);return U(tor(c,ax,R,r),*[box(c+(B[:,0]*np.cos(a)+B[:,1]*np.sin(a))*(R+r*.94),(.010,.008,r*.80),.002,np.stack([-B[:,0]*np.sin(a)+B[:,1]*np.cos(a),B[:,0]*np.cos(a)+B[:,1]*np.sin(a),ax],1)) for a in np.arange(22)*2*np.pi/22],k=.004)
def cerchione(c,ax,R=.108):
    c=A(*c);ax=norm(ax);B=basis(ax);d=lambda a:B[:,0]*np.cos(a)+B[:,1]*np.sin(a);return U(tor(c,ax,R,.014),cyl(c-ax*.020,c+ax*.030,.030,.004),*[cap(c+d(a)*.02,c+d(a)*R,.011) for a in np.arange(5)*2*np.pi/5],k=.006)
def rottami():
    "B: il gigante dello sfascio. Una portiera per spallaccio, il braccio destro finisce in un blocco di motore e cemento"
    z=Morto(sh=.345,shy=.175,ga=2.25,gl=1.80,hip=.160,tor=(1.90,1.08,1.95),hd=(0.0,1.560,.165),hs=.92,gira=(8,0,5),mano=2.05,bac=1.65,br=(.370,.360),pelle=(.27,.285,.245),seme=211,collo=1.7);c=z.chs
    schiena(z,((0,.15,-.12),(.32,.20,.19)),((.19,.21,-.06),(.17,.13,.15)),((-.19,.21,-.06),(.17,.13,.15)),((0,-.16,.08),(.25,.20,.19)),((.13,.05,.14),(.14,.10,.09)),((-.13,.05,.14),(.14,.10,.09)))
    z.testa(lar=1.10,mas=1.45,giu=.026,storta=-.008,guance=.2,scavo=.7,palpebre=(10,18),ghigno=1.,rughe=2.);z.collo(imp=1.1);z.braccia(imp=1.8,fonde=.010);z.mani(1,.8);pezzi(z)
    f=z.su(-.10,1.12);z.ferita(f,(.075,.090,.080),costole=True);z.nudo(.007,2.2,.0054,vene=(.22,.20,.26))
    # maschera da saldatore alzata a meta
    H=z.H;z.osso=HEAD;ms=cut(S(lambda p:np.maximum(np.abs(ell((0,.010,.030),(.100,.118,.105))(p))-.0045,.030-p[...,2]),A(-.13,-.13,-.02),A(.13,.16,.17)),box((0,.020,.13),(.052,.020,.06),.004));z.ad(H(ms),(.21,.22,.23),.45,.7,0,.0030,.8,1.8);z.ad(H(box((0,.020,.126),(.050,.018,.003),.002)),(1.,.42,.08),.2,0,7,.003,0,1.2,sangue=0)
    # portiera gialla sulla spalla sinistra
    sp=z.shL+A(.135,.120,-.01);R=basis(norm((.86,.50,.10)),norm((-.45,.88,0)));GI=(.72,.47,.06)
    fr=cut(U(box((0,-.080,0),(.235,.125,.026),.012),box((.010,.130,0),(.205,.110,.018),.014),k=.004),box((.010,.125,0),(.160,.070,.06),.010),cyl((.20,-.21,-.1),(.20,-.21,.1),.085,.004));fr=cut(fr,box((-.14,-.02,.026),(.034,.011,.008),.003),box((0,-.055,.028),(.225,.0035,.006),.001),k=.001);fr=cut(fr,ell((.05,-.11,.050),(.090,.060,.032)),k=.012);fr=disp(fr,lambda p:.0025*noise(p,26.),.004);z.osso=AL;z.ad(xf(fr,R,sp),GI,.42,.35,0,.0036,1.6,2.4,sangue=.45)
    z.ad(xf(cut(box((.010,.125,0),(.162,.072,.004),.001),strappo((.07,.16,0),(.07,.06,.04),40.,.02),k=.001),R,sp),(.05,.07,.09),.12,.2,0,.003,.2,1.2);z.ad(xf(box((0,-.08,-.030),(.215,.105,.010),.004),R,sp),(.07,.065,.06),.8,0,0,.004,.3,1.)
    z.ad(xf(U(box((-.13,-.018,.026),(.030,.007,.006),.003),box((0,-.100,.024),(.215,.007,.006),.003),box((.225,.035,.030),(.022,.018,.030),.006)),R,sp),(.075,.075,.08),.5,.4,0,.003,.6,1.2)
    # il cofano sulla schiena, il paraurti sul petto con le catene
    s2=disp(inter(grow(z.torace,.024),zona(lambda p:np.maximum(np.abs(p[...,0]+.02)-.24,np.maximum(np.abs(p[...,1]-c[1]-.09)-.21,p[...,2]+.06)))),lambda p:.010*noise(p,8.),.02);z.ad(s2,(.10,.20,.33),.42,.45,0,.0050,1.5,1.7,CHS,.5);z.ad(inter(grow(z.torace,.030),zona(lambda p:np.maximum(np.maximum(np.abs(np.abs(p[...,0]+.02)-.055)-.030,np.abs(p[...,1]-c[1]-.09)-.21),p[...,2]+.06))),(.68,.67,.62),.45,.3,0,.005,1.2,1.1,CHS,.5)
    ta=U(z.torace,z.bacino,k=.05);cr=(.60,.61,.63);z.ad(cinghia(ta,[(c+A(x,-.030+.02*x,.7),(0,0,-1)) for x in np.linspace(-.27,.27,9)],.085,.030,.012,2),cr,.22,.95,0,.0045,1.2,1.7,CHS,.5)
    q=z.su(.085,1.245,t=.040);z.ad(box(q,(.070,.026,.004),.003),(.82,.82,.76),.6,0,0,.003,.8,1.,CHS);z.ad(U(*[box(q+A(x,0,.004),(.006,.015,.003),.001) for x in(-.05,-.03,-.012,.012,.03,.05)]),(.06,.06,.07),.6,0,0,.0024,.1,.8,CHS)
    for x in(1,-1): z.catena(grow(ta,.004),[(c+A(x*.25,-.03,.7),(0,0,-1)),(c+A(x*.24,.13,.6),(0,-.1,-1)),(c+A(x*.17,.6,-.02),(0,-1,0)),(c+A(x*.10,.2,-.7),(0,-.1,1))],.036,.0105,z.pb,.010)
    # il braccio destro: gomma al bicipite, blocco motore al posto della mano
    e,w=z.eR,z.wR;d=norm(w-e);z.osso=AR;up=norm(z.eR-z.shR);z.ad(gomma(z.shR+up*.20,up,.155,.052),(.055,.055,.058),.85,0,0,.0046,.4,1.8,AR)
    z.osso=FR;k=w+d*.10;B=basis(d);bl=lambda o,h,rd=.012,R_=None:xf(box(o,h,rd,R_),B,k)
    z.ad(disp(U(bl((0,0,.03),(.125,.105,.120)),bl((.03,.11,.03),(.075,.045,.10)),bl((-.09,-.06,.09),(.07,.07,.09)),k=.01),lambda p:.004*noise(p,30.),.006),(.20,.205,.215),.45,.75,0,.0046,1.3,2.0)
    z.ad(xf(U(*[cyl((x,.150,z_),(x,.185,z_),.017,.003) for x in(.0,.06) for z_ in(-.04,.03,.10)],*[cap((.12,y,z_),(.165,y-.03,z_+.01),.016) for y in(.04,-.03) for z_ in(-.03,.05,.12)]),B,k),(.38,.20,.11),.6,.6,0,.0036,.9,1.4)
    cem=disp(xf(ell((-.02,-.02,.15),(.150,.135,.110)),B,k),lambda p:.020*noise(p,11.)+.008*noise(p,30.),.03);z.ad(cem,(.40,.39,.37),.95,0,0,.0046,1.4,2.0)
    r_=np.random.default_rng(3);fe=[]
    for i in range(9): v=norm(A(*r_.normal(size=3))*A(1,1,.4)+A(0,0,.55));p=A(-.02,-.02,.15)+v*.10;t=p+v*r_.uniform(.14,.24);fe.append(tubo([k+B@x for x in(p,(p+t)/2+A(*r_.normal(size=3))*.012,t+A(*r_.normal(size=3))*.03)],.0085,6))
    z.ad_pezzi(fe,RUG,r=.62,m=.65,k=0,h=.003,w=.5,osso=FR,sangue=.8)
    z.catena(z.nude,[(e+(w-e)*(.35+.70*t)+(B[:,0]*np.cos(g)+B[:,1]*np.sin(g))*.35,-(B[:,0]*np.cos(g)+B[:,1]*np.sin(g))) for t,g in zip(np.linspace(0,1,21),np.linspace(0,2*np.pi*3,21))],.030,.009,FR,.008)
    # marmitte dietro, ruota sulla schiena, tondini
    z.osso=CHS
    for x in(.13,.21): p=c+A(x,.20,-.24);z.ad_pezzi([tubo([p,p+A(.02,.16,-.05),p+A(.05,.34,-.05)],[.026,.028,.030],10)],(.20,.19,.19),r=.35,m=.9,k=0,h=.004,w=1.2)
    wc=c+A(-.15,.20,-.34);ax=norm((-.25,.25,-1));z.ad(gomma(wc,ax,.150,.052),(.055,.055,.058),.85,0,0,.0046,.4,1.6);z.ad(cerchione(wc-ax*.0,ax),(.52,.53,.55),.3,.9,0,.004,1.,1.4)
    z.calzoni((.13,.15,.19),1.0,.090,cinta=CUOI);z.stivale(1,(.10,.09,.085),NERO,.26,1.65);z.stivale(-1,(.10,.09,.085),NERO,.26,1.65);z.sporca(c+A(0,.05,.2),(.2,.12,.15),.6,2.2);z.sporca(cem.lo*.5+cem.hi*.5,(.2,.2,.2),.9,1.3);return z.fatto()
CUOI=(.13,.085,.055)
def madre():
    "C: la covata. Bassa, enorme, sei arti, sacche che pulsano e il ventre che partorisce"
    z=Morto(sh=.300,shy=.100,ga=1.85,gl=1.65,hip=.190,tor=(1.65,1.0,1.8),hd=(0,1.470,.260),hs=1.0,gira=(4,0,12),mano=2.1,bac=1.9,br=(.420,.420),pelle=(.33,.235,.215),seme=221,collo=1.35);c=z.chs
    pal=[((0,-.16,-.16),(.40,.34,.40)),((0,.10,-.20),(.30,.26,.28)),((0,-.16,.12),(.32,.26,.24))]
    schiena(z,*pal,((.10,.03,.17),(.12,.10,.10)),((-.10,.03,.17),(.12,.10,.10)),k=.09);pb0=z.pb
    z.testa(lar=.96,mas=.95,giu=.078,storta=.006,scavo=1.3,zig=1.15,palpebre=(24,28),iride=(.46,.48,.47),bulbo=(.66,.68,.66),lingua=True);z.collo(gola=ell(z.nk+A(0,.02,.09),(.095,.055,.08)));z.ciocche(130,(.075,.060,.055),(.30,.55),.62,17,1.15,1.2,mosse=.7)
    z.braccia(imp=1.6,fonde=.008);z.mani(1,.9);z.mani(-1,.7);pezzi(z);VI=(.34,.17,.30)
    for o in((.28,-.1,.05),(-.28,-.02,-.05),(.1,-.3,.2),(-.15,-.28,.15),(.2,.2,-.25),(-.2,.15,-.35)): z.tinta(c+A(*o),(.13,.13,.13),VI,.6)
    f=z.su(0,1.02);z.ferita(f,(.085,.165,.110),forza=1.,cola=1.8);n=z.nudo(.007,2.6,.0056,vene=(.32,.12,.26))
    SA=lambda V:np.array((.90,.27,.03),F)*(.75+.35*noise(V,20.))[:,None]
    r=np.random.default_rng(8);sac=[((.24,.16,-.20),.125),((-.25,.12,-.22),.135),((.02,.30,-.26),.140),((.33,-.08,-.24),.115),((-.35,-.12,-.18),.110),((.12,.10,-.46),.130),((-.13,.02,-.50),.125),((-.14,.30,-.12),.085),((.16,.30,-.10),.080),((.30,-.24,.06),.075),((-.29,-.26,.08),.080)]
    z.osso=CHS
    for i,(o,q) in enumerate(sac):
        p=c+A(*o);s=disp(ell(p,(q,q*.98,q)),lambda p_,i=i:.004*noise(p_+i,22.),.008);z.ad(s,SA,.16,0,7,.0050,0,1.5,sangue=.2);z.ad(disp(cut(ell(p,(q*1.05,)*3),*[ell(p+norm(A(*r.normal(size=3))+A(*o)*A(2,2,2))*q*1.0,(q*.72,)*3) for _ in range(4)],k=.01),lambda p_:.004*noise(p_,30.),.006),(.44,.20,.20),.35,0,9,.0050,.1,1.2)
        v=norm(p-(c+A(0,-.05,-.12)));e=p+v*q*.35;z.ad(U(ell(e,(q*.30,q*.36,q*.30)),ell(e+A(.02,-q*.42,.0),(q*.24,q*.36,q*.24)),k=.02),(.20,.05,.04),.4,0,0,.006,0,.6)
    # gli altri quattro arti, fino a terra
    for i,(P,g,co) in enumerate([((( .33,-.10,-.10),(.66,.02,-.16),(.74,-1.04,-.08)),1.55,(.56,.47,.45)),(((-.33,-.10,-.10),(-.68,.0,-.12),(-.72,-1.04,.02)),1.55,(.58,.49,.44)),(((.24,-.20,-.36),(.48,.02,-.66),(.52,-1.04,-.72)),1.4,(.50,.44,.44)),(((-.24,-.20,-.36),(-.46,.04,-.68),(-.56,-1.04,-.66)),1.4,(.55,.45,.44))]): braccio_libero(z,[c+A(*x) for x in P],g,tuple(np.array(co)*.58),1.75,60+i,.15)
    z.gambe_nude(imp=1.5)
    for l in(1,-1): z.piede(l)
    CA=(.50,.55,.55);b=z.tessuto(inter(grow(z.torace,.014),zona(lambda p:np.maximum(c[1]-.10+.05*noise(p,14.)-p[...,1],-.03-p[...,2]))),.0060,3.);b=cut(z.scollo(b,.02),strappo(c+A(.10,-.02,.25),(.09,.10,.12)));z.veste(b,CA,imp=1.3);z.sporca(c+A(0,-.05,.25),(.2,.16,.15),1.,2.6);z.sporca(f+A(0,-.2,0),(.12,.2,.12),1.,1.6);return z.fatto()
G={'a':ammasso,'b':rottami,'c':madre}
if __name__=='__main__':
    q=float(sys.argv[2])
    for n in sys.argv[1]: t=time.time();m,g=G[n]();build(m,{'m':34000},q,'zombie_colosso_'+n,giunti=g);print(n,round(time.time()-t),'s',flush=True)

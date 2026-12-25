"""I morti con un mestiere, per la Sopravvivenza zombie: Bestione, Vomitatore, Gonfio, Corazzato, i boss Macellaio e Vedova, e il Cane.
Stesse ossa degli operatori (il Cane usa le stesse 14 ossa messe a quattro zampe: operatori/scheletro_cane.gd).
    python morti.py tutti 1.8     poi bin2res.gd come per gli altri modelli"""
from zombie import *
from zombie import zombie as _z
#        spalle, alte, braccia, gambe, anche, torace (x,y,z), testa dove, testa quanto, mandibola, bacino
PAR={'bestione':dict(sh=.262,shy=.165,ga=1.75,gl=1.42,hip=.120,tor=(1.42,1.05,1.55),hd=(0,1.600,.085),hs=1.00,giu=.030,mano=1.50,bac=1.30,pelle=(.47,.43,.50)),
 'vomitatore':dict(sh=.178,shy=.145,ga=.98,gl=.98,hip=.095,tor=(1.0,1.,1.1),hd=(0,1.625,.055),hs=1.08,giu=.074,mano=1.05,bac=1.05,pelle=(.50,.56,.33)),
 'gonfio':dict(sh=.215,shy=.150,ga=1.30,gl=1.12,hip=.115,tor=(1.25,1.,1.45),hd=(0,1.615,.040),hs=1.16,giu=.020,mano=1.12,bac=1.30,pelle=(.62,.52,.50)),
 'corazzato':dict(sh=.195,shy=.150,ga=1.08,gl=1.05,hip=.100,tor=(1.08,1.,1.08),hd=(0,1.625,.030),hs=1.02,giu=.020,mano=1.12,bac=1.05,pelle=(.45,.49,.42)),
 'macellaio':dict(sh=.250,shy=.165,ga=1.66,gl=1.36,hip=.118,tor=(1.38,1.05,1.48),hd=(0,1.635,.055),hs=1.10,giu=.026,mano=1.42,bac=1.32,pelle=(.60,.46,.45)),
 'vedova':dict(sh=.172,shy=.160,ga=.80,gl=.74,hip=.090,tor=(.86,1.08,.88),hd=(0,1.665,.035),hs=1.02,giu=.050,mano=1.30,bac=.84,pelle=(.66,.63,.70))}
BILE=(.36,.46,.05);NERO=(.045,.045,.052);FERRO=(.36,.37,.39);LEGA=(.55,.56,.58)
def attorno(sd,c,k):
    c=A(*c);return S(lambda p:sd((p-c)/k+c)*k,(sd.lo-c)*k+c,(sd.hi-c)*k+c)
def anelli(a,b,passo,r,t):
    "catena: anelli alternati da a a b"
    a,b=A(*a),A(*b);d=norm(b-a);n=max(2,int(np.linalg.norm(b-a)/passo));u=norm(np.cross(d,(.31,.9,.2)));v=np.cross(d,u)
    return [tor(a+(b-a)*((i+.5)/n),u if i%2 else v,r,t) for i in range(n)]
def morto(tipo):
    q_=PAR[tipo];s=[]
    def ad(sd,c,r=.8,m=0.,k=0,h=.004,w=.35,imp=1.): s.append(Sh(sd,c,r,m,k,h,w,imp));s[-1].bone=ad.osso
    P_=q_['pelle'];ga,gl,bk=q_['ga'],q_['gl'],q_['bac'];pel=A(0,.95,0);chs=A(0,1.27,.01);nk=A(0,1.47,.005+(.035 if ga>1.5 else 0));hd=A(*q_['hd'])
    hipL,hipR=A(q_['hip'],.92,0),A(-q_['hip'],.92,0);lg=.012*(gl-1)*10*.35;anL,anR=A(.165+lg,.105,.06),A(-.185-lg,.105,-.07);kL=ik(hipL,anL,.42,.415,(.25,0,1));kR=ik(hipR,anR,.42,.415,(-.35,0,1))
    shL,shR=chs+A(q_['sh'],q_['shy'],0),chs+A(-q_['sh'],q_['shy'],-.01);l1,l2=(.345,.335) if tipo=='vedova' else ((.315,.300) if ga>1.5 else (.295,.265))
    ap=q_['sh']+.055;wL,wR=chs+A(ap,-.13,.34),chs+A(-ap,-.13,.34)
    eL=ik(shL,wL,l1,l2,(.75,-1,-.1));eR=ik(shR,wR,l1,l2,(-1,-.75,-.25));st=chs+A(-.125,.115,.115);G=basis(norm((.40,-.36,.84)),norm((-.12,1,0)))
    ossa=[pel,A(0,1.03,0),nk,st,shL,eL,wL,shR,eR,wR,hipL,kL,anL,hipR,kR,anR,G[:,0],G[:,1],G[:,2]];pg=gambe(hipL,kL,anL,hipR,kR,anR);pb=busto(pel,chs,shL,eL,wL,shR,eR,wR)
    def macchie(sd,fr,quanto,ph,c=SANG,r=.4,k=0,h=.0042,imp=.8,sp=.0022): ad(chiazze(sd,fr,quanto,ph,sp=sp),c,r,0,k,h,0,imp)
    tx,ty,tz=q_['tor'];tor_=U(ell(chs+A(0,.02,-.005),(.165*tx,.205*ty,.112*tz+.004)),ell(chs+A(0,-.17,0),(.142*tx,.16,.106*tz)),cone(shL+A(-.05,.01,0),shR+A(.05,.01,0),.062*(ga*.6+.4),.062*(ga*.6+.4)),ell(nk+A(0,-.03,-.02),(.085*tx,.055,.066*tz)),k=.05)
    pv=ell(pel+A(0,-.005,-.012),(.158*bk,.112,.120*bk))
    # --- braccia e mani
    def braccio(a_,e_,w_): return U(ell(a_,A(.070,.068,.070)*ga),cone(a_,e_,.054*ga,.043*ga),ell(a_*.55+e_*.45,(.056*ga,.062*ga,.056*ga)),cone(e_,w_,.044*ga,.029*(ga*.8+.2)),ell(e_*.72+w_*.28,(.046*ga,.05*ga,.046*ga)),k=.03)
    B_=U(braccio(shL,eL,wL),braccio(shR,eR,wR));ad.osso=pb
    if ga>1.5: B_=disp(B_,lambda p:.0060*np.maximum(0,noise(p,16.)-.25)*2,.012)   # vene e bozzi
    nudo=disp(B_,lambda p:.0024*noise(p,42.)+.0016*np.sin(p[...,1]*120+noise(p,18.)*5),.005);ad(nudo,P_,.62,0,4,.0040,.1,1.1);macchie(nudo,15.,.34,3.1,k=4,r=.35)
    for w_,e_,sg,ad.osso in((wL,eL,1,FL),(wR,eR,-1,FR)):
        h_=attorno(artiglio(w_,e_,A(0,1,.2),sg,.0105 if ga>1.2 else .0092),w_,q_['mano']);ad(h_,P_ if tipo!='corazzato' else NERO,.6,0,4,.0028,.1,1.5);macchie(h_,26.,.02,sg*2.,k=4,r=.3,h=.0028)
    # --- collo e testa
    ad.osso=misto(CHS,HEAD,lambda p:liscio(p[:,1],nk[1]-.02,nk[1]+.08));gc=.062*(1.55 if ga>1.5 else (1.35 if tipo=='gonfio' else 1.))
    col=U(cone(nk+A(0,-.05,-.012),hd+A(0,-.075,-.018),gc,gc*.86),k=0)
    if tipo=='vomitatore': col=U(col,ell(nk+A(.02,.045,.050),(.074,.062,.054)),ell(nk+A(-.045,.020,.040),(.045,.05,.045)),k=.02)
    if tipo=='gonfio': col=U(col,ell(nk+A(0,.045,.045),(.108,.050,.075)),k=.03)
    ad(col,P_,.6,0,4,.0032,.1,1.3)
    ad.osso=HEAD;hs,giu=q_['hs'],q_['giu'];T0={'bestione':rot(4,0,6),'vomitatore':rot(-10,0,-5),'gonfio':rot(-2,0,8),'corazzato':rot(4,0,-6),'macellaio':rot(2,0,-3),'vedova':rot(8,0,7)}[tipo];H=lambda sd:xf(grande(sd,1.05*hs),T0,hd)
    lar=1.16 if tipo in('gonfio','macellaio') else 1.;guance=[ell((sx*.052,-.034,.034),(.036,.040,.044)) for sx in(1,-1)] if tipo in('gonfio','macellaio') else []
    cranio=U(ell((0,.036,-.010),(.078*lar,.096,.096)),ell((0,-.030,.034),(.054*lar,.046,.058)),box((0,.036,.078),(.046,.010,.016),.009),cone((0,.018,.086),(0,-.014,.098),.008,.011),ell((.040,-.010,.062),(.022,.018,.020)),ell((-.040,-.010,.062),(.022,.018,.020)),*guance,k=.020)
    mand=U(ell((0,-.066-giu,.046-giu*.25),(.046*lar,.024,.046)),cap((.048*lar,-.030,.012),(.034,-.066-giu,.050-giu*.2),.014),cap((-.048*lar,-.030,.012),(-.034,-.066-giu,.050-giu*.2),.014),k=.014)
    if ga>1.5: mand=U(mand,box((0,-.070-giu,.052),(.046,.017,.024),.012),k=.016)   # mascella da bue
    bocca=ell((0,-.050-giu*.5,.082),(.036,.015+giu*.62,.040));occhi=[ell((x,.014,.094),(.0195,.0150,.026)) for x in(.031,-.031)]
    testa=cut(U(cranio,mand,k=.012),bocca,*occhi,k=.005);testa=disp(testa,lambda p:.0017*noise(p,55.)-.004*np.exp(-((np.abs(p[...,0])-.052)/.012)**2)*(p[...,1]<-.01),.005)
    ad(H(testa),P_,.55,0,4,.0024,.1,2.);ad(H(U(ell((0,-.050-giu*.5,.052),(.034,.014+giu*.6,.034)),*[ell((x,.014,.074),(.021,.017,.016)) for x in(.031,-.031)])),SCURO,.5,0,0,.0024,0,1.2)
    den=.0088 if tipo!='bestione' else .0105;ad(H(U(*[box((x,-.036,.084-abs(x)*.45),(.0038,.0070,.0032),.0015) for x in np.arange(-.026,.027,den)],*[box((x,-.060-giu,.082-giu*.2-abs(x)*.45),(.0038,.0070+.006*(ga>1.5)*(abs(x)>.012)*(abs(x)<.020),.0032),.0015) for x in np.arange(-.022,.023,den)])),OSSO,.5,0,0,.0018,.2,3.)
    ad(H(U(*[ell((x,.0135,.0885),(.0098,.0086,.0062)) for x in(.031,-.031)])),SQ,.3,0,7,.0016,0,4.)
    bava=BILE if tipo=='vomitatore' else SANG;ad(H(inter(grow(testa,.0022),disp(ell((0,-.075-giu,.080),(.042,.044+giu*.3,.050)),lambda p:.018*noise(p,46.),.012))),bava,.22,0,4,.0024,0,1.4);ad(H(chiazze(cranio,24.,.40,5.,sp=.002)),SANG,.35,0,4,.0026,0,.8)
    # --- pezzi comuni
    def gamba(h_,k_,a_,g,f): return U(cone(h_,k_,.092*g,.066*g),cone(k_,a_+A(0,.03,0),.066*g,f*(g*.5+.5)),k=.045)
    def calzoni(c,g,f,k,y=None,imp=1.2):
        q=U(gamba(hipL,kL,anL,g,f),pv,gamba(hipR,kR,anR,g,f),k=.03);w=[folds(h_,k_,.008,30,i,.93,.24) for i,(h_,k_) in enumerate(((hipL,kL),(hipR,kR)))]+[folds(k_,a_,.010,34,i+2,.80,.3) for i,(k_,a_) in enumerate(((kL,anL),(kR,anR)))]
        q=disp(q,lambda p:sum(f_(p) for f_ in w)+.002*noise(p,28.),.015)
        if y is not None: q=orlo(q,y,.05,20.)
        ad.osso=pg;ad(q,c,.93,0,k,.0045,.2,imp);return q
    def scarpa(a_,sg,c,suola,g=1.):
        ad.osso=FTL if sg>0 else FTR;R=basis(norm((.18*sg,0,1)));P=lambda sd:xf(grande(sd,g),R,a_-A(0,.105,0));ad(P(U(ell((0,.045,.095),(.044,.040,.085)),ell((0,.052,-.005),(.041,.050,.055)),cone((0,.06,.0),(0,.13,-.010),.044,.047),k=.03)),c,.6,0,0,.003,.5);ad(P(U(box((0,.014,.110),(.046,.014,.078),.012),box((0,.014,.0),(.040,.014,.072),.012),k=.02)),suola,.9,0,0,.003,.3)
    T=lambda sd:xf(sd,None,chs)
    def manica(a_,e_,w_,t,fin,g=None):
        g=ga if g is None else g;q=U(ell(a_,A(.074,.071,.074)*g),cone(a_,e_,.064*g,.054*g),ell(a_*.55+e_*.45,(.061*g,.066*g,.061*g)),*([cone(e_,w_,.054*g,.043*g)] if fin>1 else []),k=.03);u=norm(e_-a_) if fin<=1 else norm(w_-e_);c=a_+(e_-a_)*fin if fin<=1 else e_+(w_-e_)*(fin-1);f1=folds(a_,e_,.008,32,t,.7,.4)
        return S(lambda p:np.maximum(q(p)-f1(p),(p-c)@u-.014*noise(p,34.)),q.lo-.02,q.hi+.02)
    def pelle_busto(sd,fr=17.,quanto=.15): ad.osso=pb;q=disp(sd,lambda p:.0040*np.sin((p[...,1]+np.abs(p[...,0])*.45)*150)*(np.abs(p[...,1]-chs[1])<.13)*(p[...,2]>0)*(ga<1.2)+.0030*noise(p,26.),.007);ad(q,P_,.6,0,4,.0042,.1,1.);macchie(q,fr,quanto,2.,k=4,r=.35);return q
    def bolle(c,r,n,seme,sd,rag=(.010,.024),kind=7,col_=SQ,lato=None):
        "pustole accese sulla pelle: punti a caso dentro un'ellisse, spinti sulla superficie"
        g=np.random.default_rng(seme);o=[]
        for _ in range(n*6):
            if len(o)>=n: break
            v=g.normal(0,1,3);v/=np.linalg.norm(v)
            if lato is not None and v@np.asarray(lato)<.15: continue
            p=A(*(np.asarray(c)+v*np.asarray(r)*1.3));
            for _ in range(24): d=float(sd(p[None])[0]);p=p-A(*v)*d*.8
            if abs(float(sd(p[None])[0]))<.006: o.append((p,g.uniform(*rag)))
        ad(U(*[ell(p,(q*1.5,)*3) for p,q in o],k=.01),tuple(np.array(P_)*(.72,.55,.62)),.45,0,4,.0036,0,1.1);ad(U(*[ell(p+norm(p-A(*c))*q*.75,(q,)*3) for p,q in o]),col_,.25,0,kind,.0032,0,1.4)
    # --- mestieri
    if tipo=='bestione':
        gob=ell(shR+A(.05,.075,-.075),(.150,.120,.125));bz=U(tor_,gob,ell(chs+A(0,-.16,.055),(.175,.150,.150)),ell(chs+A(.085,.055,.115),(.10,.075,.065)),ell(chs+A(-.085,.055,.115),(.10,.075,.065)),k=.055);q=pelle_busto(bz,12.,.24)
        bolle(shR+A(.05,.075,-.075),(.15,.12,.125),7,3,bz,(.014,.028),lato=(-.2,.8,-.35))
        c=calzoni((.12,.15,.24),1.10*gl*.86,.070,2,.17);ad.osso=pg;macchie(c,12.,.30,4.,h=.0045)
        ad.osso=pb;sal=inter(grow(bz,.010),S(lambda p:np.maximum(np.maximum(p[...,1]-(chs[1]+.055+.018*noise(p,18.)),pel[1]-.03-p[...,1]),np.abs(p[...,0])-.150-.25*np.maximum(0,chs[1]-.06-p[...,1])),A(-.4,.8,-.4),A(.4,1.5,.4)))
        sal=strappi(sal,[(chs+A(.09,-.10,.19),(.055,.06,.08))]);ad(sal,(.12,.15,.24),.93,0,2,.0044,.2,1.3);macchie(sal,9.,.25,7.,h=.0044)
        ad(U(strap([chs+A(-.125,.03,.150),chs+A(-.150,.15,.110),chs+A(-.150,.21,0),chs+A(-.10,.12,-.15),chs+A(-.05,-.05,-.16)],[A(0,.3,1),A(0,.7,.7),A(0,1,0),A(0,.3,-1)],.046,.012)),(.12,.15,.24),.93,0,2,.0036,.2,1.2)
        ad(U(*[cyl(chs+A(x,.02,.178),chs+A(x,.02,.190),.016,.003) for x in(-.115,.115)]),LEGA,.35,.8,0,.0024,.3,1.6);ad.osso=PEL;cn=S(lambda p:np.maximum(np.abs(grow(U(pv,bz,k=.05),.012)(p))-.010,np.abs(p[...,1]-(pel[1]+.055))-.026),A(-.35,.9,-.35),A(.35,1.1,.35));ad(cn,(.10,.075,.05),.7,0,0,.0040,.4,1.2)
        for a_,sg in((anL,1),(anR,-1)): scarpa(a_,sg,(.30,.20,.09),(.06,.055,.05),1.18)
        ad.osso=HEAD;ad(H(U(*[cap((x,.118-abs(x)*.5,z),(x*1.15,.100-abs(x)*.5,z-.035),.0045) for x,z in((-.03,.03),(0,.045),(.03,.02),(.015,-.01),(-.02,-.02))])),SANG,.4,0,0,.0024,0,1.2)
    elif tipo=='vomitatore':
        pan=U(tor_,ell(chs+A(0,-.17,.085),(.150,.165,.130)),k=.06);q=pelle_busto(pan,15.,.18);c=calzoni((.30,.31,.33),1.,.060,2);ad.osso=pg;macchie(c,11.,.30,4.,BILE,.4,h=.0045)
        ad.osso=pb;gi=orlo(disp(U(grow(pan,.008),manica(shL,eL,wL,0,.80,1.02),manica(shR,eR,wR,3,.55,1.02),k=.02),lambda p:folds(pel,chs,.008,26,0,.35,.5)(p)+.002*noise(p,30.),.012),pel[1]-.02,.05)
        gi=strappi(gi,[(chs+A(.02,-.16,.21),(.085,.110,.09)),(chs+A(-.12,.05,-.11),(.05,.08,.07))]);ad(gi,(.66,.65,.60),.93,0,2,.0042,.15,1.4)
        for x in(.045,-.045): ad(T(U(*[ell((x,.10-.055*i,.128+.022*i),(.0085,.0085,.0065)) for i in range(3)])),(.10,.10,.11),.4,0,0,.0024,.2,1.)
        ad(inter(grow(gi,.004),disp(U(ell(chs+A(0,.09,.13),(.095,.16,.10)),ell(chs+A(.02,-.16,.18),(.075,.18,.11)),k=.05),lambda p:.035*noise(p,22.),.025)),BILE,.22,0,2,.004,0,1.6);bolle(chs+A(.02,-.17,.09),(.14,.15,.13),9,11,pan,(.010,.020),lato=(0,0,1))
        ad.osso=misto(CHS,HEAD,lambda p:liscio(p[:,1],nk[1]-.02,nk[1]+.08));ad(U(*[ell(nk+A(*v),(r,)*3) for v,r in(((.055,.055,.080),.017),((-.050,.035,.078),.014),((.010,.030,.100),.013),((-.075,.050,.045),.012))]),SQ,.25,0,7,.0030,0,1.4)
        ad.osso=HEAD;filo=[cone((x,-.075-giu,.095),(x+dx,-.150-giu-l,.100),.0050,.0016) for x,dx,l in((-.018,.004,.03),(.004,-.003,.07),(.020,.002,.01))];ad(H(U(*filo)),BILE,.15,0,0,.0020,0,1.6)
        ad(H(cut(U(ell((0,.100,-.020),(.085,.036,.090)),cone((0,.105,-.02),(-.02,.165,-.045),.070,.082),ell((-.02,.170,-.045),(.092,.034,.088)),k=.02),ell((0,.04,-.01),(.070,.090,.088)))),(.70,.69,.64),.95,0,2,.0034,.15,1.6)   # il cappello da cuoco
        scarpa(anL,1,NERO,(.05,.05,.05));scarpa(anR,-1,NERO,(.05,.05,.05))
    elif tipo=='gonfio':
        pal=U(tor_,ell(chs+A(0,-.115,.075),(.262,.262,.238)),ell(chs+A(0,-.02,-.085),(.20,.20,.13)),k=.07);pal=disp(pal,lambda p:.010*np.maximum(0,noise(p,9.)-.1),.012);pb0=pb;palla=ell(chs+A(0,-.115,.075),(.262,.262,.238))
        def pb(p):   # la pancia sta col busto: le braccia non se la tirano dietro
            w=pb0(p);k=1-liscio(palla(p),.012,.060)*liscio(p[:,1],chs[1]-.06,chs[1]+.05)
            for o in(AL,FL,AR,FR): w[:,CHS]+=w[:,o]*k;w[:,o]*=1-k
            return w
        q=pelle_busto(pal,10.,.20);ad.osso=pb;ven=inter(grow(pal,.0030),S(lambda p:(np.abs(noise(p+4.,8.)+.4*noise(p,17.))-.045)*.05,pal.lo,pal.hi));ad(ven,(.27,.10,.26),.4,0,4,.0042,0,1.1);bolle(chs+A(0,-.10,.06),(.26,.26,.24),16,21,pal,(.014,.032),lato=(0,.1,.55))
        mg=orlo(disp(U(grow(pal,.008),manica(shL,eL,wL,0,.62,1.32),manica(shR,eR,wR,3,.55,1.32),k=.02),lambda p:folds(pel,chs,.007,24,0,.8,.4)(p)+.002*noise(p,30.),.012),chs[1]+.005,.045);mg=strappi(mg,[(chs+A(.10,.06,.20),(.05,.05,.09)),(chs+A(-.10,.05,-.17),(.06,.07,.08))]);ad(mg,(.44,.13,.12),.93,0,2,.0044,.2,1.4)
        ad(inter(grow(mg,.003),S(lambda p:np.maximum(np.abs(p[...,1]-(chs[1]+.085))-.020,-p[...,2]),mg.lo,mg.hi)),(.72,.70,.62),.93,0,2,.0042,.2,1.)
        c=calzoni((.20,.20,.17),1.12,.064,2,.30);ad.osso=pg;macchie(c,12.,.25,4.,h=.0045);pl=U(gamba(hipL,kL,anL,1.0,.052),gamba(hipR,kR,anR,1.0,.052),k=.02);ad(pl,P_,.6,0,4,.0044,.1,.8)
        scarpa(anL,1,(.24,.22,.20),(.60,.58,.54));scarpa(anR,-1,(.24,.22,.20),(.60,.58,.54))
        ad.osso=HEAD;ad(H(U(*[ell((x,y,z),(r,)*3) for x,y,z,r in((.055,.065,.060,.015),(-.068,.010,.050,.013),(-.030,.105,.040,.017),(.070,-.035,.045,.012))])),SQ,.25,0,7,.0028,0,1.4)
    elif tipo=='corazzato':
        q=pelle_busto(tor_);c=calzoni((.075,.082,.10),1.05,.064,2);ad.osso=pg;macchie(c,13.,.25,4.,h=.0045);ad.osso=pb
        gi=disp(U(grow(tor_,.007),manica(shL,eL,wL,0,1.80,1.08),manica(shR,eR,wR,3,1.80,1.08),k=.02),lambda p:folds(pel,chs,.007,26,0,.35,.5)(p)+.002*noise(p,30.),.012);ad(gi,(.075,.082,.10),.93,0,2,.0042,.2,1.2)
        cor=cut(U(ell(chs+A(0,.0,.0),(.195,.215,.155)),box(chs+A(0,-.06,.0),(.165,.16,.125),.05),k=.04),ell(nk+A(0,.02,0),(.115,.085,.12)),*[ell(x+A(sg*.02,-.04,0),(.075,.10,.10)) for x,sg in((shL,1),(shR,-1))]);cor=S(lambda p,c_=cor:np.maximum(c_(p),1.02-p[...,1]),cor.lo,cor.hi);ad(cor,NERO,.8,0,2,.0042,.5,1.4);macchie(cor,9.,.34,7.,h=.0042)
        ad.osso=CHS;ad(T(U(*[box((x,-.095,.148),(.036,.046,.018),.008) for x in(-.085,0,.085)],box((0,.075,.150),(.085,.022,.008),.004))),(.10,.105,.12),.85,0,2,.0032,.5,1.3);ad(T(box((0,.075,.159),(.075,.014,.003),.001)),(.66,.66,.62),.6,0,0,.0022,.4,1.6)
        for x,y in((shL,eL),(shR,eR)):
            ad.osso=AL if x is shL else AR;ad(cut(ell(x+(y-x)*.10+A(0,.012,0),(.105,.090,.105)),ell(x+(y-x)*.10+A(0,-.012,0),(.092,.080,.092))),NERO,.55,.1,0,.0036,.6,1.2)
        for k_,a_,oo in((kL,anL,SL),(kR,anR,SR)):
            ad.osso=oo;m=k_*.5+a_*.5;ad(inter(grow(U(cone(k_+A(0,.03,.01),a_+A(0,.05,.01),.086,.066)),0.),S(lambda p,m=m:np.maximum(.012-(p[...,2]-m[2]-(p[...,1]-m[1])*.0),np.abs(p[...,1]-m[1])-.165),m-.3,m+.3)),NERO,.5,.1,0,.0036,.6,1.2)
        for a_,sg in((anL,1),(anR,-1)): scarpa(a_,sg,NERO,(.05,.05,.05),1.08)
        ad.osso=HEAD;cas=cut(ell((0,.040,-.012),(.118,.128,.132)),ell((0,.03,-.012),(.102,.114,.118)),box((0,-.055,.085),(.074,.095,.085),.02),box((0,-.13,0),(.2,.07,.2),.01));ad(H(cas),(.085,.09,.105),.38,.1,0,.0032,.7,1.8);ad(H(cut(tor((0,.050,-.012),(0,1,.12),.121,.009),box((0,.05,-.10),(.2,.1,.05),.01))),(.55,.55,.52),.5,0,0,.0026,.4,1.3)
        vis=inter(cut(ell((0,.012,.012),(.124,.138,.138)),ell((0,.012,.012),(.1195,.1335,.1335))),S(lambda p:np.maximum(np.maximum(.045-p[...,2],np.abs(p[...,1]-.075-.03*np.sin(p[...,0]*38))-.030),np.abs(p[...,0])-.095),A(-.2,-.2,-.2),A(.2,.2,.2)));ad(H(vis),(.16,.19,.22),.12,.2,0,.0022,.3,1.5)   # quel che resta della visiera
        # lo scudo, legato all'avambraccio sinistro
        ad.osso=FL;R=rot(0,0,4);cs=wL+A(-.115,.055,.125);sc=S(lambda p:np.maximum(np.maximum(np.abs(p[...,2]+1.6*p[...,0]**2-.0)-.0085,np.abs(p[...,0])-.215),np.abs(p[...,1])-.385-.0*p[...,0])*.8,A(-.225,-.395,-.10),A(.225,.395,.02));sc=cut(sc,*[ell(c_,r_) for c_,r_ in(((.20,.36,-.06),(.07,.09,.09)),((-.21,-.30,-.06),(.05,.07,.09)))]);ad(xf(sc,R,cs),(.20,.225,.26),.28,.35,0,.0042,.7,2.2)
        ad(xf(U(*[box((0,y,-1.6*0+.009),(.150,.012,.004),.002) for y in(.30,-.33)],box((.0,.10,.010),(.135,.040,.004),.002)),R,cs),(.70,.70,.66),.6,0,0,.0030,.5,1.6);ad(chiazze(xf(sc,R,cs),8.,.18,3.,sp=.004),SANG,.4,0,0,.0040,0,1.2)
        ad(U(cap(wL,cs+A(0,-.02,-.03),.020),cap(eL*.4+wL*.6,cs+A(.03,.06,-.04),.016)),NERO,.7,.2,0,.0032,.4,1.)
    elif tipo=='macellaio':
        bz=U(tor_,ell(chs+A(0,-.165,.075),(.212,.190,.175)),ell(chs+A(.085,.055,.105),(.10,.080,.065)),ell(chs+A(-.085,.055,.105),(.10,.080,.065)),k=.055);q=pelle_busto(bz,12.,.20);c=calzoni((.16,.16,.17),1.10*gl*.86,.070,2);ad.osso=pg;macchie(c,12.,.35,4.,h=.0045)
        ad.osso=pb;can=orlo(cut(U(grow(bz,.007),k=0),*[ell(x+A(sg*.01,.02,0),(.115,.135,.14)) for x,sg in((shL,1),(shR,-1))],ell(nk+A(0,.03,.02),(.14,.12,.15))),pel[1]-.02,.03);ad(can,(.52,.51,.47),.93,0,2,.0044,.2,1.2);macchie(can,9.,.30,7.,h=.0044)
        # il grembiule di gomma, fino alle ginocchia
        gr=inter(grow(U(bz,pv,k=.06),.017),S(lambda p:np.maximum(np.maximum(-p[...,2]+.02,np.abs(p[...,0])-.175-.10*np.clip(chs[1]-p[...,1],0,1)),p[...,1]-chs[1]-.105),A(-.4,.8,-.1),A(.4,1.6,.4)));gr=cut(gr,grow(U(bz,pv,k=.06),.006));ad(gr,(.60,.57,.50),.42,0,0,.0040,.25,1.6);ad(inter(grow(gr,.0025),disp(U(ell(chs+A(.02,-.06,.20),(.15,.17,.12)),ell(chs+A(-.05,-.26,.21),(.13,.13,.12)),k=.05),lambda p:.05*noise(p,15.),.04)),SANG,.25,0,0,.0042,0,1.4)
        def pesi(p):
            w=pg(p);q=np.zeros_like(w);q[:,PEL]=1;t=liscio(.98-p[:,1],.0,.40)[:,None]*.55;return q*(1-t)+w*t
        ad.osso=pesi;fal=S(lambda p:np.maximum(np.maximum(np.abs(p[...,2]-.150-.050*np.clip(.95-p[...,1],0,.4)*2+1.9*p[...,0]**2-.010*np.sin(p[...,0]*36+2*noise(p,5.)))-.0075,np.abs(p[...,0])-.205),np.maximum(p[...,1]-.97,.46+.03*noise(p*A(1,.2,1),22.)-p[...,1]))*.75,A(-.22,.40,-.02),A(.22,.98,.26));ad(fal,(.60,.57,.50),.42,0,0,.0046,.25,1.4);ad(chiazze(fal,7.,.10,2.,sp=.0035),SANG,.25,0,0,.0046,0,1.2)
        ad.osso=CHS;cat=anelli(chs+A(.17,.20,.10),chs+A(0,.02,.232),.034,.016,.0052)+anelli(chs+A(0,.02,.232),chs+A(-.20,-.12,.185),.034,.016,.0052);ad(U(*cat),FERRO,.4,.85,0,.0028,.5,1.6)
        for a_,sg in((anL,1),(anR,-1)): scarpa(a_,sg,(.20,.21,.17),(.06,.055,.05),1.18)
        # mannaia nella destra, gancio nella sinistra
        d=norm(wR-eR);ad.osso=FR;pu=wR+d*.085+A(0,-.02,0);R=np.stack([A(1,0,0),norm(A(0,.80,.60)),np.cross(A(1,0,0),norm(A(0,.80,.60)))],1);P=lambda sd:xf(sd,R,pu)
        ad(P(U(cap((0,-.085,0),(0,.085,0),.019),ell((0,-.095,0),(.024,.018,.026)),k=.01)),(.16,.09,.045),.6,0,0,.0026,.4,1.4);lam=cut(U(box((0,.245,.055),(.0055,.165,.088),.004),k=0),cyl((-.02,.375,.100),(.02,.375,.100),.013,.001),ell((0,.12,.150),(.03,.045,.028)));ad(P(lam),LEGA,.30,.85,0,.0028,.9,2.);ad(P(chiazze(lam,12.,.10,1.,sp=.0016)),SANG,.3,0,0,.0030,0,1.2)
        d=norm(wL-eL);ad.osso=FL;gu=wL+d*.10+A(0,-.02,0);arc=[(0,.0,0),(0,.0,.07),(0,-.01,.13),(0,-.05,.165),(0,-.10,.160),(0,-.135,.125),(0,-.130,.085)];ad(xf(U(*[cone(arc[i],arc[i+1],.0095-.0010*i,.0085-.0010*i) for i in range(6)],k=.004),None,gu),LEGA,.3,.85,0,.0024,.6,1.8);ad(U(*anelli(gu+A(0,-.01,-.02),gu+A(.03,-.30,-.05),.034,.016,.0052)),FERRO,.4,.85,0,.0028,.5,1.4);ad(cap(gu+A(-.05,0,0),gu+A(.05,0,0),.017),(.16,.09,.045),.6,0,0,.0026,.4,1.2)
        # la maschera di pelle cucita
        ad.osso=HEAD;mas=cut(inter(grow(U(cranio,mand,k=.012),.0075),S(lambda p:np.maximum(.012-p[...,2]-.0,p[...,1]-.082),A(-.2,-.3,-.2),A(.2,.2,.2))),*[ell((x,.014,.10),(.023,.017,.040)) for x in(.031,-.031)],ell((0,-.058-giu*.4,.10),(.036,.020+giu*.6,.05)));ad(H(disp(mas,lambda p:.0022*noise(p,38.),.004)),(.38,.24,.17),.7,0,0,.0026,.3,2.);ad(H(U(*[cap((x*.3+.012*sg,.070-.018*i,.092),(x*.3-.012*sg,.062-.018*i,.092),.0022) for i in range(4) for x,sg in((0,1),)],*[cap((sx*(.050+.004*i),-.012-.014*i,.070-.006*i),(sx*(.066+.004*i),-.018-.014*i,.058-.006*i),.0022) for i in range(5) for sx in(1,-1)])),(.05,.04,.035),.8,0,0,.0018,0,1.4)
    else:   # vedova
        q=pelle_busto(tor_,14.,.10);nude=U(gamba(hipL,kL,anL,gl,.036),pv,gamba(hipR,kR,anR,gl,.036),k=.03);ad.osso=pg;ad(nude,P_,.62,0,4,.0044,.1,.7)
        for a_,sg in((anL,1),(anR,-1)): scarpa(a_,sg,NERO,(.04,.04,.04),.92)
        VEL=(.055,.045,.070)
        def gonna(p):
            t=np.clip((1.06-p[...,1])/.90,0,1);x=p[...,0]/(.118+.150*t);z=(p[...,2]+.002)/(.094+.155*t);r=np.sqrt(x*x+z*z)+1e-6;an=np.arctan2(p[...,0],p[...,2]);return np.maximum(np.maximum((np.abs(r-1)*.15-.006-.020*t*np.sin(an*13+3*noise(p,4.))),p[...,1]-1.08),(.115+.10*np.sin(an*3.1+1.)*np.sin(an*1.3)+.06*noise(p*A(1,.2,1),20.)-p[...,1])*.8)
        def pesi(p):
            w=pg(p);q=np.zeros_like(w);q[:,PEL]=1;t=liscio(1.0-p[:,1],.0,.55)[:,None]*.72;w[:,TL]+=w[:,FTL]*0;return q*(1-t)+w*t
        ad.osso=pesi;gn=S(gonna,A(-.33,.03,-.31),A(.33,1.09,.31));ad(gn,VEL,.95,0,2,.0052,.10,2.0);ad(chiazze(gn,7.,.05,2.2),(.13,.05,.14),.7,0,2,.0052,0,1.)
        ad.osso=pb;cp=disp(U(grow(tor_,.009),manica(shL,eL,wL,0,1.55,.92),manica(shR,eR,wR,3,1.45,.92),k=.02),lambda p:folds(pel,chs,.007,28,0,.25,.5)(p),.012);cp=S(lambda p,c=cp:np.maximum(c(p),1.0-p[...,1]),cp.lo,cp.hi);cp=strappi(cp,[(chs+A(0,.015,.115),(.070,.120,.07))]);ad(cp,VEL,.95,0,2,.0042,.1,1.4)
        ad(inter(grow(tor_,.004),ell(chs+A(0,.015,.115),(.062,.105,.06))),SCURO,.6,0,0,.0034,0,1.);ad(U(*[strap([chs+A(-.075,.085-.040*i,.095),chs+A(-.035,.070-.040*i,.122),chs+A(0,.066-.040*i,.128),chs+A(.035,.070-.040*i,.122),chs+A(.075,.085-.040*i,.095)],A(0,.1,1),.013,.009) for i in range(5)]),OSSO,.5,0,0,.0028,.3,1.6);ad(U(ell(chs+A(.012,.015,.108),(.036,.050,.020)),k=0),SQ,.3,0,7,.0030,0,2.)   # il cuore ancora acceso, dietro le costole
        ad.osso=HEAD;r_=np.random.default_rng(9);ci=[]
        for i in range(34):
            an=r_.uniform(-2.7,2.7)
            if abs(an)<.7: continue
            n=A(np.sin(an+np.pi),0,np.cos(an+np.pi));p0=A(n[0]*.045,.112,n[2]*.050-.012);p1=A(n[0]*.090,.040,n[2]*.104-.010);p2=p1+A(n[0]*.014,-.13,n[2]*.016);p3=p2+A(r_.uniform(-.02,.02),-r_.uniform(.10,.24),r_.uniform(-.012,.02));ci+=[cone(p0,p1,.017,.014),cone(p1,p2,.014,.010),cone(p2,p3,.010,.003)]
        ad(H(U(ell((0,.054,-.018),(.085,.086,.100)),*ci,k=.006)),(.62,.60,.64),.55,0,0,.0032,.1,1.8)   # capelli bianchi
        velo=lambda p:(lambda t,an,r:np.maximum(np.maximum(np.abs(r-1)*.10-.0035-.010*t*np.sin(an*12+2*noise(p,9.)),np.where(np.abs(np.arctan2(p[...,0],p[...,2]))<.62-.25*np.clip(p[...,1]*6,0,1),.02,-1)),(-.30+.06*np.sin(an*4)+.04*noise(p*A(1,.3,1),24.)-p[...,1])*.8))(np.clip((.10-p[...,1])/.40,0,1),np.arctan2(p[...,0],p[...,2]),np.sqrt((p[...,0]/(.098+.085*np.clip((.10-p[...,1])/.40,0,1)))**2+(np.maximum(0,p[...,1]-.045)/.088)**2+((p[...,2]+.012)/(.114+.080*np.clip((.10-p[...,1])/.40,0,1)))**2)+1e-6)
        ad(H(S(velo,A(-.22,-.36,-.24),A(.22,.15,.22))),(.035,.028,.048),.95,0,2,.0040,0,1.8);ad(H(U(*[cone((.075*np.sin(x),.112+.0*x,.075*np.cos(x)-.012),(.092*np.sin(x),.112+.055+.028*(abs(x)<.2),.092*np.cos(x)-.020),.0085,.0020) for x in np.arange(-1.2,1.21,.4)],tor((0,.108,-.012),(0,1,.05),.079,.0085))),(.20,.16,.10),.4,.7,0,.0026,.5,1.8)   # corona di ferro
    return s,np.array(ossa,F)
def cane():
    """A quattro zampe, sulle stesse 14 ossa: braccia = zampe davanti, piedi = metatarsi dietro."""
    s=[]
    def ad(sd,c,r=.8,m=0.,k=0,h=.0036,w=.35,imp=1.): s.append(Sh(sd,c,r,m,k,h,w,imp));s[-1].bone=ad.osso
    PEL_=(.115,.090,.085);CARNE=(.34,.075,.070);CHIARO=(.34,.21,.12)
    pel,vita,nk,st=A(0,.60,-.26),A(0,.61,-.04),A(0,.70,.23),A(0,.50,.12);hd=A(0,.80,.36)
    F_=[];ossa=[pel,vita,nk,st]
    for sg in(1,-1): ossa+=[A(sg*.088,.56,.17),A(sg*.100,.35,.115),A(sg*.098,.085,.150)]
    for sg in(1,-1): ossa+=[A(sg*.082,.56,-.28),A(sg*.108,.36,-.205),A(sg*.104,.185,-.375)]
    ossa+=[A(1,0,0),A(0,1,0),A(0,0,1)];shL,eL,wL,shR,eR,wR,hL,kL,aL,hR,kR,aR=ossa[4:16]
    # tronco: torace fondo, pancia rientrata, collo
    tr=U(ell((0,.565,.105),(.112,.150,.185)),ell((0,.590,-.075),(.090,.105,.170)),ell((0,.600,-.265),(.100,.105,.125)),*[ell((sg*.062,.575,.155),(.055,.105,.090)) for sg in(1,-1)],*[ell((sg*.060,.555,-.275),(.056,.110,.095)) for sg in(1,-1)],k=.05)
    cl=cone((0,.635,.185),(0,.775,.315),.088,.066)
    tr=U(tr,cl,k=.05);cost=lambda p:.0060*np.sin(p[...,2]*150+(p[...,1]-.5)*20)*(np.abs(p[...,2]-.03)<.13)*(p[...,1]<.66)*(p[...,1]>.44)
    def spina(p):
        w=np.zeros((len(p),14),F);a=liscio(p[:,2],-.17,.05);b=liscio(p[:,2]+.55*(p[:,1]-.72),.235,.34);w[:,PEL]=1-a;w[:,CHS]=a*(1-b);w[:,HEAD]=a*b;return w
    ad.osso=spina;pelo=disp(tr,lambda p:cost(p)+.0035*noise(p*A(1,1,.45),46.)+.0025*noise(p,90.),.010);buchi=[((.115,.56,-.01),(.050,.075,.085)),((-.105,.61,-.23),(.045,.060,.070)),((-.09,.50,.17),(.05,.05,.06)),((.04,.70,-.13),(.04,.03,.07))]
    ad(strappi(pelo,buchi),PEL_,.90,0,4,.0036,.1,1.6);ad(inter(grow(disp(tr,cost,.008),-.010),U(*[ell(c,A(*r)*1.25) for c,r in buchi])),CARNE,.32,0,4,.0034,0,1.2)
    ad(inter(grow(tr,-.004),U(*[cap((sg*.02,.655,z),(sg*.125,.50,z+.018),.0075) for z in np.arange(-.075,.066,.034) for sg in(1,-1)])),OSSO,.5,0,0,.0030,.3,1.4)
    ad(U(*[ell((0,.600+.105-.10*abs(z+.09)*.0,z),(.013,.016,.012)) for z in np.arange(-.30,.13,.048)]),tuple(np.array(PEL_)*1.3),.8,0,4,.0034,0,.8)   # le vertebre
    for (h_,e_,w_,ua,fa,sg) in((shL,eL,wL,AL,FL,1),(shR,eR,wR,AR,FR,-1)):
        z=U(ell(h_+A(0,-.01,0),(.050,.090,.070)),cone(h_,e_,.050,.036),cone(e_,w_,.035,.024),k=.03);ad.osso=(lambda h_,e_,ua,fa:misto(ua,fa,lambda p:liscio(e_[1]-p[:,1],-.03,.03)))(h_,e_,ua,fa);ad(disp(z,lambda p:.0025*noise(p,60.),.004),PEL_,.9,0,4,.0034,.1,1.1);ad.osso=fa
        pz=U(cone(w_+A(0,.02,0),(w_[0],.045,w_[2]+.010),.026,.028),ell((w_[0],.030,w_[2]+.030),(.034,.028,.045)),*[ell((w_[0]+x,.020,w_[2]+.072-abs(x)*.4),(.0115,.017,.022)) for x in(-.022,-.007,.008,.022)],k=.012);ad(pz,CHIARO,.85,0,4,.0028,.1,1.2);ad(U(*[cone((w_[0]+x,.020,w_[2]+.088-abs(x)*.4),(w_[0]+x,.006,w_[2]+.108-abs(x)*.4),.0055,.0015) for x in(-.022,-.007,.008,.022)]),(.06,.055,.05),.4,0,0,.0018,0,1.2)
    for (h_,k_,a_,t,sh,ft) in((hL,kL,aL,TL,SL,FTL),(hR,kR,aR,TR,SR,FTR)):
        z=U(ell(h_+A(0,-.04,.015),(.056,.110,.088)),cone(h_,k_,.066,.044),cone(k_,a_,.040,.021),k=.035)
        def pe(p,h_=h_,k_=k_,a_=a_,t=t,sh=sh):
            w=np.zeros((len(p),14),F);u=norm(k_-h_);v=norm(a_-k_);g=liscio((p-k_)@norm(u+v),-.035,.035);w[:,t]=1-g;w[:,sh]=g;return w
        ad.osso=pe;ad(disp(z,lambda p:.0025*noise(p,60.),.004),PEL_,.9,0,4,.0034,.1,1.1);ad.osso=ft;zp=A(a_[0],.03,a_[2]+.075)
        pz=U(cone(a_,(a_[0],.050,a_[2]+.050),.0225,.021),ell(zp+A(0,0,.005),(.031,.027,.045)),*[ell((a_[0]+x,.019,zp[2]+.048-abs(x)*.4),(.0110,.016,.021)) for x in(-.020,-.007,.007,.020)],k=.012);ad(pz,CHIARO,.85,0,4,.0028,.1,1.2);ad(U(*[cone((a_[0]+x,.019,zp[2]+.064-abs(x)*.4),(a_[0]+x,.006,zp[2]+.082-abs(x)*.4),.0050,.0015) for x in(-.020,-.007,.007,.020)]),(.06,.055,.05),.4,0,0,.0018,0,1.2)
    ad.osso=PEL;ad(disp(U(cone((0,.665,-.36),(0,.60,-.46),.026,.020),cone((0,.60,-.46),(.02,.47,-.52),.020,.012),k=.01),lambda p:.003*noise(p,70.),.004),PEL_,.9,0,4,.0030,.1,1.)
    # testa: muso lungo, orecchie tagliate, bocca aperta fino alle orecchie
    ad.osso=HEAD;T0=rot(10);H=lambda sd:xf(sd,T0,hd)
    cr=U(ell((0,.020,-.005),(.068,.062,.078)),cone((0,.006,.060),(0,-.008,.160),.040,.027),ell((0,.004,.172),(.024,.020,.020)),*[ell((sg*.040,.018,.030),(.026,.026,.030)) for sg in(1,-1)],k=.022);mn=U(cone((0,-.050,.010),(0,-.088,.125),.030,.018),ell((0,-.030,-.010),(.050,.040,.045)),k=.02)
    te=cut(U(cr,mn,k=.010),*[ell((sg*.040,.028,.062),(.015,.012,.018)) for sg in(1,-1)],S(lambda p:np.maximum(np.abs(p[...,1]+.036+.20*p[...,2]*.75)-.004-.18*np.maximum(0,p[...,2]-.01),.012-p[...,2])*.8,A(-.1,-.2,0),A(.1,.1,.3)),k=.004)
    ad(H(disp(te,lambda p:.0022*noise(p,60.),.004)),PEL_,.85,0,4,.0026,.1,2.);ad(H(U(cone((0,-.034,.02),(0,-.030,.150),.026,.015),cone((0,-.050,.02),(0,-.076,.120),.024,.013))),CARNE,.3,0,0,.0026,0,1.2)
    ad(H(U(*[cone((sg*(.024-.005*(z-.06)*8*.3),-.018-.03*(z-.05),z),(sg*.022,-.042-.03*(z-.05)-.012*(i==4),z+.002),.0052,.0012) for i,z in enumerate(np.arange(.062,.168,.021)) for sg in(1,-1)],*[cone((sg*.018,-.062-.24*(z-.05),z),(sg*.018,-.040-.20*(z-.05)+.012*(i==3),z+.003),.0050,.0012) for i,z in enumerate(np.arange(.050,.128,.020)) for sg in(1,-1)])),OSSO,.45,0,0,.0016,.2,3.)
    ad(H(U(*[ell((sg*.041,.028,.066),(.0100,.0085,.0090)) for sg in(1,-1)])),SQ,.3,0,7,.0016,0,4.);ad(H(ell((0,.012,.188),(.015,.012,.011))),(.03,.028,.03),.35,0,0,.0020,0,1.4)
    ad(H(cut(U(*[cone((sg*.044,.060,-.020),(sg*.062,.150-(.045 if sg<0 else 0),-.030),.026,.006) for sg in(1,-1)],k=0),*[ell((sg*.054,.100,.004),(.014,.050,.018)) for sg in(1,-1)])),PEL_,.9,0,4,.0026,.1,1.4)
    ad(H(inter(grow(te,.0020),disp(ell((0,-.045,.12),(.05,.055,.09)),lambda p:.02*noise(p,46.),.012))),SANG,.25,0,4,.0026,0,1.4)
    ad.osso=misto(CHS,HEAD,lambda p:np.full(len(p),.35,F));d=norm(A(0,.775,.315)-A(0,.635,.185));c0=A(0,.700,.245);ad(S(lambda p:np.maximum(np.abs(cl(p)-.010)-.006,np.abs((p-c0)@d)-.015),c0-.14,c0+.14),(.34,.05,.05),.6,0,0,.0030,.4,1.4)
    ad(U(*[cone(c0+np.array([np.sin(x),0,0],F)*.082+np.cross(A(1,0,0),d)*np.cos(x)*.082*-1,c0+np.array([np.sin(x),0,0],F)*.118+np.cross(A(1,0,0),d)*np.cos(x)*.118*-1,.0085,.0015) for x in np.arange(0,6.2,.5236)]),LEGA,.3,.85,0,.0022,.3,1.4)   # collare con le punte
    ad.osso=spina;ad(chiazze(pelo,11.,.34,2.),SANG,.35,0,4,.0036,0,1.)
    return s,np.array(ossa,F)
TUTTI=list(PAR)+['cane']
if __name__=='__main__':
    q=float(sys.argv[2]) if len(sys.argv)>2 else 1.
    for n in (TUTTI if sys.argv[1]=='tutti' else sys.argv[1].split(',')):
        t=time.time();m,g=cane() if n=='cane' else morto(n);build(m,{'m':20000 if n in('macellaio','vedova') else 17000},q,'zombie_'+n,giunti=g);print(n,round(time.time()-t),'s',flush=True)

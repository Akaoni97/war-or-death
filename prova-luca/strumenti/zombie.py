"""I morti della Sopravvivenza zombie: tre sagome diverse, stesse ossa degli operatori.
Vagante: commesso in camicia e cravatta, pesante. Corridore: tuta e cappuccio, magro. Urlatore: camice lungo, capelli davanti alla faccia, bocca spalancata.
    python zombie.py tutti 1.8     poi bin2res.gd come per gli altri modelli (LEGGIMI.md)"""
import sys,time
from man import *
MARCIO={'vagante':(.47,.52,.40),'corridore':(.52,.48,.42),'urlatore':(.64,.66,.62)}
SANG=(.23,.028,.02);SCURO=(.075,.045,.04);OSSO=(.70,.66,.52)
def chiazze(sd,fr,quanto,ph,lo=None,hi=None,sp=.0022):
    "sangue secco: la stessa forma appena piu gonfia, tenuta solo dove il rumore passa la soglia"
    m=S(lambda p:(quanto-noise(p+ph,fr)-.35*noise(p+ph*2,fr*2.7))*.02,sd.lo if lo is None else lo,sd.hi if hi is None else hi);return inter(grow(sd,sp),m)
def strappi(sd,pts):
    return cut(sd,*[disp(ell(c,r),lambda p:.012*noise(p,38.),.01) for c,r in pts])
def orlo(sd,y,amp=.03,fr=26.,ph=0.):
    "tela finita a brandelli all'altezza y"
    return S(lambda p:np.maximum(sd(p),(y+amp*noise(p*A(1,.15,1)+ph,fr)-p[...,1])*.8),sd.lo,sd.hi)
def artiglio(w,e,back,sg,l=.0092):
    "mano aperta, dita a uncino: w polso, e gomito, back dorso della mano"
    d=norm(w-e);bk=norm(back-d*np.dot(back,d));sd_=np.cross(d,bk)*sg;c=w+d*.045;o=[box(c,(.036,.013,.044),.011,np.stack([sd_,bk,np.cross(sd_,bk)],1))]
    for i in range(4):
        k=(i-1.5);p0=c+d*.040+sd_*k*.0195;p1=p0+d*(.040-.004*abs(k))+sd_*k*.007+bk*.008;p2=p1+d*.026-bk*.020+sd_*k*.003;p3=p2+d*.006-bk*.027
        o+=[cone(p0,p1,l*1.1,l),cone(p1,p2,l,l*.9),cone(p2,p3,l*.9,l*.45)]
    t0=c-d*.018+sd_*.034;t1=t0+d*.030+sd_*.026-bk*.008;o+=[cone(t0,t1,.0125,.0105),cone(t1,t1+d*.028-bk*.014,.0105,.006)];return U(*o,k=.007)
def zombie(tipo):
    s=[]
    def ad(sd,c,r=.8,m=0.,k=0,h=.004,w=.35,imp=1.): s.append(Sh(sd,c,r,m,k,h,w,imp));s[-1].bone=ad.osso
    PEL_=MARCIO[tipo];magro={'vagante':1.,'corridore':.86,'urlatore':.80}[tipo]
    pel=A(0,.95,0);chs=A(0,1.27,.01);nk=A(0,1.47,.005);hd=A(0,1.622,.03)
    hipL,hipR=A(.095,.92,0),A(-.095,.92,0);anL,anR=A(.165,.105,.06),A(-.185,.105,-.07);kL=ik(hipL,anL,.42,.415,(.25,0,1));kR=ik(hipR,anR,.42,.415,(-.35,0,1))
    shL,shR=chs+A(.180,.150,0),chs+A(-.180,.150,-.01)
    wL,wR=chs+A(.235,-.13,.34),chs+A(-.235,-.13,.34)   # braccia in avanti, gomiti poco piegati
    eL=ik(shL,wL,.295,.265,(.75,-1,-.1));eR=ik(shR,wR,.295,.265,(-1,-.75,-.25))
    st=chs+A(-.125,.115,.115);G=basis(norm((.40,-.36,.84)),norm((-.12,1,0)))
    ossa=[pel,A(0,1.03,0),nk,st,shL,eL,wL,shR,eR,wR,hipL,kL,anL,hipR,kR,anR,G[:,0],G[:,1],G[:,2]]
    # --- pelle: braccia, mani, collo, testa
    def braccio(a_,e_,w_,g=1.): return U(ell(a_,A(.070,.068,.070)*g),cone(a_,e_,.056*g,.043*g),cone(e_,w_,.044*g,.029*g),ell(e_*.72+w_*.28,(.046*g,.05*g,.046*g)),k=.03)
    B_=U(braccio(shL,eL,wL,magro),braccio(shR,eR,wR,magro))
    ad.osso=busto(pel,chs,shL,eL,wL,shR,eR,wR);nudo=disp(B_,lambda p:.0022*noise(p,42.)+.0016*np.sin(p[...,1]*120+noise(p,18.)*5),.005);ad(nudo,PEL_,.62,0,4,.0038,.1,1.1);ad(chiazze(nudo,15.,.36,3.1),SANG,.35,0,4,.0035,0,.8)
    for w_,e_,sg,ad.osso in((wL,eL,1,FL),(wR,eR,-1,FR)):
        h_=artiglio(w_,e_,A(0,1,.2),sg);ad(h_,PEL_,.6,0,4,.0026,.1,1.5);ad(chiazze(h_,26.,.02,sg*2.),SANG,.3,0,4,.0026,0,1.)
    ad.osso=misto(CHS,HEAD,lambda p:liscio(p[:,1],nk[1]-.02,nk[1]+.08));col=U(cone(nk+A(0,-.05,-.012),nk+A(0,.10,.012),.062*magro+.006,.050),cap(nk+A(.030,-.03,.030),nk+A(.040,.09,.020),.010),cap(nk+A(-.030,-.03,.030),nk+A(-.040,.09,.020),.010),k=.014)
    if tipo=='urlatore': col=U(col,ell(nk+A(0,.030,.045),(.062,.050,.040)),k=.02)   # la gola gonfia
    ad(col,PEL_,.6,0,4,.003,.1,1.3)
    ad.osso=HEAD;T0={'vagante':rot(4,0,9),'corridore':rot(-6,0,-4),'urlatore':rot(-14,0,5)}[tipo];H=lambda sd:xf(grande(sd,1.05),T0,hd)
    giu={'vagante':.016,'corridore':.024,'urlatore':.062}[tipo]   # quanto cade la mandibola
    cranio=U(ell((0,.036,-.010),(.078,.096,.096)),ell((0,-.030,.034),(.054,.046,.058)),box((0,.036,.078),(.046,.010,.016),.009),cone((0,.018,.086),(0,-.014,.098),.008,.011),ell((.040,-.010,.062),(.022,.018,.020)),ell((-.040,-.010,.062),(.022,.018,.020)),k=.020)
    mand=U(ell((0,-.066-giu,.046-giu*.25),(.044,.022,.046)),cap((.048,-.030,.012),(.034,-.066-giu,.050-giu*.2),.013),cap((-.048,-.030,.012),(-.034,-.066-giu,.050-giu*.2),.013),k=.014)
    bocca=ell((0,-.050-giu*.5,.082),(.034,.015+giu*.62,.040));occhi=[ell((x,.014,.094),(.0195,.0150,.026)) for x in(.031,-.031)]
    testa=cut(U(cranio,mand,k=.012),bocca,*occhi,k=.005);testa=disp(testa,lambda p:.0016*noise(p,55.)-.004*np.exp(-((np.abs(p[...,0])-.052)/.012)**2)*(p[...,1]<-.01),.005)
    ad(H(testa),PEL_,.55,0,4,.0024,.1,2.);ad(H(U(ell((0,-.050-giu*.5,.052),(.033,.014+giu*.6,.034)),*[ell((x,.014,.074),(.021,.017,.016)) for x in(.031,-.031)])),SCURO,.5,0,0,.0024,0,1.2)
    ad(H(U(*[box((x,-.036,.084-abs(x)*.45),(.0036,.0065,.0032),.0015) for x in np.arange(-.024,.025,.0088)],*[box((x,-.060-giu,.082-giu*.2-abs(x)*.45),(.0036,.0060,.0032),.0015) for x in np.arange(-.020,.021,.0088)])),OSSO,.5,0,0,.0018,.2,3.)
    ad(H(U(*[ell((x,.0135,.0885),(.0088,.0078,.0060)) for x in(.031,-.031)])),SQ,.3,0,7,.0016,0,4.)
    ad(H(inter(grow(testa,.0022),disp(ell((0,-.075-giu,.080),(.040,.040+giu*.3,.050)),lambda p:.018*noise(p,46.),.012))),SANG,.28,0,4,.0024,0,1.4)
    ad(H(chiazze(cranio,24.,.42,5.,sp=.002)),SANG,.35,0,4,.0026,0,.8)
    # --- gambe
    def gamba(h_,k_,a_,g,f): return U(cone(h_,k_,.092*g,.064*g),cone(k_,a_+A(0,.03,0),.064*g,f*g),k=.045)
    pv=ell(pel+A(0,-.005,-.012),(.152*magro+.012,.112,.116*magro+.008));ad.osso=gambe(hipL,kL,anL,hipR,kR,anR)
    def calzoni(col,g,f,k,y=None,imp=1.2):
        q=U(gamba(hipL,kL,anL,g,f),pv,gamba(hipR,kR,anR,g,f),k=.03);w=[folds(h_,k_,.008,30,i,.93,.24) for i,(h_,k_) in enumerate(((hipL,kL),(hipR,kR)))]+[folds(k_,a_,.009,34,i+2,.80,.3) for i,(k_,a_) in enumerate(((kL,anL),(kR,anR)))]
        q=disp(q,lambda p:sum(f_(p) for f_ in w)+.002*noise(p,28.),.015)
        if y is not None: q=orlo(q,y,.05,20.)
        ad(q,col,.93,0,k,.0045,.2,imp);return q
    def scarpa(a_,sg,col,suola):
        ad.osso=FTL if sg>0 else FTR;R=basis(norm((.18*sg,0,1)));P=lambda sd:xf(sd,R,a_-A(0,.105,0));ad(P(U(ell((0,.045,.095),(.044,.040,.085)),ell((0,.052,-.005),(.041,.050,.055)),cone((0,.06,.0),(0,.12,-.010),.043,.043),k=.03)),col,.6,0,0,.003,.5);ad(P(U(box((0,.014,.110),(.046,.014,.078),.012),box((0,.014,.0),(.040,.014,.072),.012),k=.02)),suola,.9,0,0,.003,.3)
    def piede(a_,sg):
        ad.osso=FTL if sg>0 else FTR;R=basis(norm((.18*sg,0,1)));P=lambda sd:xf(sd,R,a_-A(0,.105,0));q=P(U(ell((0,.034,.080),(.038,.028,.078)),ell((0,.040,-.012),(.030,.036,.040)),cone((0,.05,-.002),(0,.16,-.004),.034,.036),*[ell((x,.018,.150-abs(x-.012*sg)*.5),(.010,.012,.018)) for x in(-.028,-.012,.004,.018)],ell((.028*sg*-1,.02,.150),(.013,.014,.020)),k=.012));ad(q,PEL_,.65,0,4,.003,.1,1.2);ad(chiazze(q,20.,.1,sg),SANG,.35,0,4,.003,0,.8)
    # --- busto e vestiti
    T=lambda sd:xf(sd,None,chs);g=magro
    tor_=U(ell(chs+A(0,.02,-.005),(.165*g,.205,.112*g+.004)),ell(chs+A(0,-.17,.0),(.142*g,.16,.106*g)),cone(shL+A(-.05,.01,0),shR+A(.05,.01,0),.062*g+.004,.062*g+.004),ell(nk+A(0,-.03,-.02),(.085*g+.01,.05,.066)),k=.05)
    def manica(a_,e_,w_,t,fin):
        q=U(ell(a_,A(.074,.071,.074)*(g*.5+.5)),cone(a_,e_,.066*(g*.5+.5),.055*(g*.5+.5)),*([cone(e_,w_,.054*(g*.5+.5),.043)] if fin>1 else []),k=.03);u=norm(e_-a_) if fin<=1 else norm(w_-e_);c=a_+(e_-a_)*fin if fin<=1 else e_+(w_-e_)*(fin-1);f1=folds(a_,e_,.008,32,t,.7,.4)
        return S(lambda p:np.maximum(q(p)-f1(p),(p-c)@u-.014*noise(p,34.)),q.lo-.02,q.hi+.02)
    def costole(): ad.osso=busto(pel,chs,shL,eL,wL,shR,eR,wR);q=disp(tor_,lambda p:.0045*np.sin((p[...,1]+np.abs(p[...,0])*.45)*170)*(np.abs(p[...,1]-chs[1]-.0)<.13)*(p[...,2]>0),.006);ad(q,PEL_,.6,0,4,.0042,.1,.9);ad(chiazze(q,17.,.15,2.),SANG,.35,0,4,.004,0,.7)
    costole();ad.osso=busto(pel,chs,shL,eL,wL,shR,eR,wR)
    if tipo=='vagante':
        ad.osso=gambe(hipL,kL,anL,hipR,kR,anR);q=calzoni((.17,.19,.25),1.,.060,2);ad(chiazze(q,13.,.40,4.),SANG,.5,0,0,.0045,0,.6);scarpa(anL,1,(.10,.075,.06),(.05,.05,.05));piede(anR,-1)
        pancia=U(tor_,ell(chs+A(0,-.185,.055),(.158,.150,.135)),k=.06);ad.osso=busto(pel,chs,shL,eL,wL,shR,eR,wR)
        cam=orlo(disp(U(grow(pancia,.007),manica(shL,eL,wL,0,.72),manica(shR,eR,wR,3,.55),k=.02),lambda p:folds(pel,chs,.007,26,0,.35,.5)(p)+.002*noise(p,30.),.012),pel[1]-.045,.045)
        cam=strappi(cam,[(chs+A(.10,-.15,.14),(.050,.065,.08)),(chs+A(-.13,.03,-.11),(.045,.085,.07)),(chs+A(.055,.05,-.13),(.03,.05,.06))]);ad(cam,(.50,.53,.55),.93,0,2,.0042,.15,1.4);ad(chiazze(cam,9.,.30,7.),SANG,.6,0,2,.004,0,1.)
        ad(inter(grow(cam,.003),disp(ell(chs+A(0,.10,.13),(.085,.13,.10)),lambda p:.03*noise(p,24.),.02)),SANG,.5,0,2,.004,0,1.)
        ad.osso=CHS;ad(T(U(strap([(.004,.165,.112),(.016,.05,.146),(.034,-.075,.176),(.052,-.17,.200)],A(0,.2,1),.040,.007),box((.002,.172,.112),(.018,.016,.010),.005))),(.44,.075,.07),.7,0,2,.0028,.2,1.6)   # la cravatta storta
        ad(T(U(cut(cone((0,.165,-.004),(0,.205,-.008),.088,.074),cone((0,.150,-.004),(0,.23,-.008),.080,.062)),k=0)),(.50,.53,.55),.9,0,2,.003,.2,1.2)
        ad(T(box((-.082,.055,.128),(.030,.019,.004),.002,rot(0,-18,8))),(.80,.80,.76),.5,0,0,.0024,.2,2.);ad(T(box((-.082,.064,.1325),(.030,.007,.002),.001,rot(0,-18,8))),(.10,.35,.62),.5,0,0,.002,0,2.)   # il cartellino del negozio
        ad.osso=HEAD;cal=inter(grow(cranio,.007),S(lambda p:.050+.55*np.maximum(0,p[...,2]-.01)-p[...,1]+.012*noise(p,40.)+.10*(noise(p,13.)>.28),A(-1,)*1 if 0 else A(-1,-1,-1),A(1,1,1)));ad(H(disp(cal,lambda p:.003*noise(p,70.),.004)),(.15,.115,.085),.95,0,0,.0028,.1,1.6)
    elif tipo=='corridore':
        ad.osso=gambe(hipL,kL,anL,hipR,kR,anR);calzoni((.13,.135,.15),.90,.050,2);righe=[]
        for h_,k_,a_,sg in((hipL,kL,anL,1),(hipR,kR,anR,-1)):   # la riga chiara della tuta
            x=lambda q:A(sg*q,0,0);righe+=[strap([h_+(k_-h_)*.15+x(.084),h_+(k_-h_)*.6+x(.073),k_+x(.060)],x(1),.022,.006),strap([k_+x(.060),k_+(a_-k_)*.5+x(.055),k_+(a_-k_)*.85+x(.049)],x(1),.022,.006)]
        ad(U(*righe),(.70,.69,.64),.9,0,2,.003,.2,1.4)
        for a_,sg in((anL,1),(anR,-1)): scarpa(a_,sg,(.62,.60,.56),(.42,.10,.07))
        ad.osso=busto(pel,chs,shL,eL,wL,shR,eR,wR);fel=orlo(disp(U(grow(tor_,.012),manica(shL,eL,wL,0,1.75),manica(shR,eR,wR,3,.80),k=.022),lambda p:folds(pel,chs,.008,28,0,.25,.5)(p)+.002*noise(p,30.),.014),pel[1]+.035,.05)
        fel=strappi(fel,[(chs+A(-.02,-.06,.13),(.050,.105,.075)),(chs+A(.12,.02,-.09),(.04,.07,.06)),(chs+A(-.06,-.13,-.10),(.05,.045,.06))]);ad(fel,(.60,.27,.07),.94,0,2,.0042,.2,1.4);ad(chiazze(fel,10.,.28,1.7),SANG,.6,0,2,.004,0,1.)
        ad.osso=misto(CHS,HEAD,lambda p:liscio(p[:,1],nk[1]+.06,nk[1]+.16)*.8);ad(disp(cut(U(ell(hd+A(0,.022,-.022),(.112,.128,.128)),ell(nk+A(0,.02,-.045),(.115,.075,.085)),k=.05),U(ell(hd+A(0,.0,.045),(.082,.110,.130)),ell(hd+A(0,.012,-.010),(.098,.116,.110)),k=.02)),lambda p:.005*np.sin(p[...,1]*55+3*noise(p,12.))+.002*noise(p,40.),.01),(.52,.225,.055),.95,0,2,.0036,.2,1.8)
        ad.osso=CHS;ad(T(U(cap((.026,.150,.118),(.034,.02,.142),.0042),cap((-.026,.150,.118),(-.020,.055,.142),.0042))),(.72,.70,.64),.8,0,0,.0024,.1,1.6)
    else:
        ad.osso=gambe(hipL,kL,anL,hipR,kR,anR);nude=U(gamba(hipL,kL,anL,.74,.040),pv,gamba(hipR,kR,anR,.74,.040),k=.03);ad(nude,PEL_,.62,0,4,.0042,.1,1.);ad(chiazze(nude,12.,.22,8.),SANG,.35,0,4,.004,0,.7);piede(anL,1);piede(anR,-1)
        def gonna(p):   # il camice scende dai fianchi e si allarga, con le pieghe
            t=np.clip((1.06-p[...,1])/.56,0,1);x=p[...,0]/(.126+.109*t);z=(p[...,2]+.002)/(.099+.114*t);r=np.sqrt(x*x+z*z)+1e-6;an=np.arctan2(p[...,0],p[...,2]);return np.maximum(np.maximum((np.abs(r-1)*.13-.006-.012*t*np.sin(an*11+3*noise(p,5.))),p[...,1]-1.08),(.56+.10*np.sin(an*2.2)+.05*noise(p*A(1,.2,1),22.)-p[...,1])*.8)
        pg=gambe(hipL,kL,anL,hipR,kR,anR)
        def pesi(p):   # fino al ginocchio segue un poco le cosce, per il resto il bacino
            w=pg(p);q=np.zeros_like(w);q[:,PEL]=1;t=liscio(1.0-p[:,1],.0,.40)[:,None]*.62;return q*(1-t)+w*t
        ad.osso=pesi;gn=S(gonna,A(-.29,.40,-.26),A(.29,1.09,.26));ad(gn,(.60,.62,.60),.95,0,2,.0048,.1,1.6);ad(chiazze(gn,8.,.22,2.2),SANG,.6,0,2,.0045,0,1.1)
        ad.osso=busto(pel,chs,shL,eL,wL,shR,eR,wR);cm=disp(U(grow(tor_,.010),manica(shL,eL,wL,0,.60),manica(shR,eR,wR,3,.85),k=.02),lambda p:folds(pel,chs,.008,28,0,.25,.5)(p),.012);cm=strappi(cm,[(chs+A(.09,.09,.10),(.055,.06,.07)),(chs+A(-.08,-.10,-.10),(.04,.09,.06))]);cm=S(lambda p,c=cm:np.maximum(c(p),1.0-p[...,1]),cm.lo,cm.hi);ad(cm,(.60,.62,.60),.95,0,2,.0042,.1,1.3)
        ad(inter(grow(cm,.003),disp(ell(chs+A(0,.05,.12),(.10,.20,.10)),lambda p:.035*noise(p,20.),.025)),SANG,.5,0,2,.004,0,1.2)
        ad.osso=HEAD;r_=np.random.default_rng(4);ciocche=[]
        for i in range(46):
            an=r_.uniform(-2.9,2.9);
            if abs(an)<.55 and i%3: continue
            n=A(np.sin(an),0,-np.cos(an))*-1 if 0 else A(np.sin(an+np.pi),0,np.cos(an+np.pi));p0=A(n[0]*.045,.118,n[2]*.050-.012);p1=A(n[0]*.090,.045+r_.uniform(-.01,.02),n[2]*.106-.010);p2=p1+A(n[0]*.012,-.11,n[2]*.014)+A(*r_.uniform(-.012,.012,3));p3=p2+A(r_.uniform(-.02,.02),-r_.uniform(.06,.17),r_.uniform(-.012,.02));ciocche+=[cone(p0,p1,.017,.014),cone(p1,p2,.014,.010),cone(p2,p3,.010,.003)]
        ad(H(U(ell((0,.056,-.016),(.084,.086,.100)),*ciocche,k=.006)),(.060,.052,.050),.55,0,0,.0032,.1,2.2)
    return s,np.array(ossa,F)
if __name__=='__main__':
    q=float(sys.argv[2]) if len(sys.argv)>2 else 1.
    for n in (MARCIO if sys.argv[1]=='tutti' else sys.argv[1].split(',')):
        t=time.time();m,g=zombie(n);build(m,{'m':17000},q,'zombie_'+n,giunti=g);print(n,round(time.time()-t),'s')

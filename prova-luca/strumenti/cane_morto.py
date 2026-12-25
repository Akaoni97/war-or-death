"""Il Cane dei morti: stesse 14 ossa degli uomini messe a quattro zampe (braccia = zampe davanti, piedi = metatarsi dietro, operatori/scheletro_cane.gd).
Pelo a chiazze, costole e muscolo scoperti, mezzo muso senza pelle, collare chiodato con la catena spezzata. Lo chiama morti.py."""
from corpo_morto import *
def cane():
    PELO=(.255,.185,.125);SCURA=(.135,.100,.080);FULVO=(.46,.315,.175);NUDA=(.52,.40,.36);due=(1,-1)
    pel,vita,nk,st=A(0,.60,-.26),A(0,.61,-.04),A(0,.70,.23),A(0,.50,.12);hd=A(0,.80,.36);ossa=[pel,vita,nk,st]
    for sg in due: ossa+=[A(sg*.088,.56,.17),A(sg*.100,.35,.115),A(sg*.098,.085,.150)]
    for sg in due: ossa+=[A(sg*.082,.56,-.28),A(sg*.108,.36,-.205),A(sg*.104,.185,-.375)]
    ossa+=[A(1,0,0),A(0,1,0),A(0,0,1)];shL,eL,wL,shR,eR,wR,hL,kL,aL,hR,kR,aR=ossa[4:16]
    z=Morto(pelle=NUDA,seme=151);z.s=[];z.hd=hd;z.hs=1/1.05;z.T0=rot(10);H=z.H;r_=np.random.default_rng(5)
    def misto_col(a,b,f): return lambda V:np.array(a,F)*(1-f(V))[:,None]+np.array(b,F)*f(V)[:,None]
    macchia=lambda p:np.clip((noise(p,7.)+.30*noise(p,19.)-.12)*4,0,1)
    pelo=misto_col(PELO,SCURA,lambda V:np.maximum(macchia(V)*.75,liscio(V[:,1],.62,.72)*.8))
    # tronco: torace fondo, pancia rientrata, collo
    tr=U(ell((0,.565,.105),(.112,.150,.185)),ell((0,.590,-.075),(.088,.100,.170)),ell((0,.600,-.265),(.100,.105,.125)),*[ell((sg*.062,.575,.155),(.055,.105,.090)) for sg in due],*[ell((sg*.060,.555,-.275),(.056,.110,.095)) for sg in due],k=.05);cl=cone((0,.635,.185),(0,.775,.315),.088,.066);tr=U(tr,cl,k=.05)
    costa=lambda p:.0062*cresta((p[...,2]*75+(p[...,1]-.5)*10))*(1-liscio(np.abs(p[...,2]-.02),.09,.15))*(p[...,1]<.68)*(p[...,1]>.43)
    def spina(p):
        w=np.zeros((len(p),19),F);a=liscio(p[:,2],-.17,.05);b=liscio(p[:,2]+.55*(p[:,1]-.72),.235,.34);w[:,PEL]=1-a;w[:,CHS]=a*(1-b);w[:,HEAD]=a*b;return w
    buchi=[((.112,.560,-.005),(.055,.085,.100)),((-.102,.605,-.235),(.050,.068,.080)),((-.094,.500,.165),(.050,.055,.062)),((.045,.695,-.140),(.045,.032,.075)),((-.070,.680,.215),(.045,.050,.045))]
    for c,r in buchi: z.sporca(c,A(*r)*1.35,.80,2.0)
    z.sporca((0,.52,.29),(.10,.13,.10),.95,2.4);z.osso=spina;sd=disp(tr,lambda p:costa(p)+.0030*noise(p*A(1,1,.45),46.),.012);strappi_=[strappo(c,r,40.,.011,i*2.) for i,(c,r) in enumerate(buchi)];z.ad(cut(sd,*strappi_,k=.002),pelo,.85,0,15,.0038,.1,1.9)
    z.ad(cut(inter(grow(sd,-.0045),U(*[attorno(ell(c,r),c,1.22) for c,r in buchi])),strappo(buchi[0][0],A(*buchi[0][1])*.80,40.,.010,1.)),NUDA,.5,0,4,.0036,0,1.);z.ad(inter(grow(sd,-.0125),U(*[attorno(ell(c,r),c,1.15) for c,r in buchi])),CARNE,.28,0,9,.0036,0,1.2,sangue=.4)
    co=[]
    for i,zz in enumerate(np.arange(-.092,.080,.0335)): P=[posa(tr,A(.5,y,zz+.10*(.60-y)),(-1,0,0),-.0065) for y in np.linspace(.645,.505+max(0.,-zz)*.35,7)];co.append(tubo(P,[.0062,.0072,.0076,.0076,.0074,.0068,.0050],6))
    z.ad_pezzi(co,OSSO,r=.45,k=0,h=.003,w=.4,sangue=.45);z.ad(U(*[ell((0,.703-.05*abs(zz+.09),zz),(.0125,.0170,.0120)) for zz in np.arange(-.30,.13,.044)],k=.004),SCURA,.8,0,15,.0034,0,.9)
    # zampe
    for h_,e_,w_,ua,fa,sg in((shL,eL,wL,AL,FL,1),(shR,eR,wR,AR,FR,-1)):
        q=U(ell(h_+A(0,-.01,0),(.050,.092,.072)),cone(h_,e_,.050,.036),cone(e_,w_,.034,.0225),ell(e_*.7+w_*.3+A(0,0,-.006),(.030,.050,.034)),ell(e_+A(0,-.004,-.022),(.022,.024,.020)),k=.028);z.osso=misto(ua,fa,lambda p,e_=e_:liscio(e_[1]-p[:,1],-.03,.03));co_=misto_col(PELO,FULVO,lambda V,e_=e_:liscio(e_[1]-.02-V[:,1],0,.10));z.ad(disp(q,lambda p:.0024*noise(p*A(1,.5,1),60.),.004),co_,.85,0,15,.0034,.1,1.2);zampa(z,w_,A(w_[0],.0,w_[2]),fa,FULVO,sg)
    for h_,k_,a_,t,sh,ft,sg in((hL,kL,aL,TL,SL,FTL,1),(hR,kR,aR,TR,SR,FTR,-1)):
        q=U(ell(h_+A(0,-.04,.015),(.056,.112,.090)),cone(h_,k_,.066,.044),cone(k_,a_,.038,.0195),ell(k_*.75+a_*.25+A(0,0,-.012),(.030,.045,.038)),cone(a_+A(0,.070,.012),a_+A(0,-.004,-.014),.009,.012),k=.030)
        def pe(p,h_=h_,k_=k_,a_=a_,t=t,sh=sh): w=np.zeros((len(p),19),F);u=norm(k_-h_);v=norm(a_-k_);g=liscio((p-k_)@norm(u+v),-.035,.035);w[:,t]=1-g;w[:,sh]=g;return w
        z.osso=pe;z.ad(disp(q,lambda p:.0024*noise(p*A(1,.5,1),60.),.004),misto_col(PELO,FULVO,lambda V,k_=k_:liscio(k_[1]-.01-V[:,1],0,.10)),.85,0,15,.0034,.1,1.2);z.osso=ft;z.ad(U(cone(a_,(a_[0],.050,a_[2]+.050),.0215,.0205),k=0),FULVO,.85,0,15,.0030,.1,.7);zampa(z,None,A(a_[0],0,a_[2]+.050),ft,FULVO,sg)
    z.ad(disp(U(cone((0,.665,-.36),(0,.60,-.46),.025,.019),k=0),lambda p:.003*noise(p,70.),.004),pelo,.85,0,15,.0030,.1,.8,PEL);z.ad_pezzi([tubo([(0,.605,-.452),(.004,.565,-.478),(.010,.520,-.500),(.018,.475,-.512),(.026,.445,-.516)],[.0105,.0085,.0070,.0055,.0030],6)]+[sfera((.018*t*t,.600-.150*t,-.456-.058*t),.0098-.0050*t,8,6) for t in np.linspace(.12,.92,6)],OSSO,r=.5,k=0,h=.003,w=.3,osso=PEL,sangue=.7)
    # testa: muso lungo, un orecchio tagliato, bocca aperta fino alle orecchie, mezzo muso senza pelle
    z.osso=HEAD;cr=U(ell((0,.020,-.005),(.068,.062,.078)),cone((0,.006,.060),(0,-.008,.160),.040,.027),ell((0,.004,.172),(.024,.020,.020)),*[ell((sg*.040,.018,.030),(.026,.026,.030)) for sg in due],*[cap((sg*.018,.036,.058),(sg*.046,.034,.040),.0085) for sg in due],k=.022);mn=U(cone((0,-.050,.010),(0,-.088,.125),.030,.018),ell((0,-.030,-.010),(.050,.040,.045)),k=.02)
    bocca=S(lambda p:np.maximum(np.abs(p[...,1]+.036+.15*p[...,2])-.004-.18*np.maximum(0,p[...,2]-.01),.012-p[...,2])*.8,A(-.1,-.2,0),A(.1,.1,.3));te=cut(U(cr,mn,k=.010),*[ell((sg*.040,.028,.064),(.0155,.0125,.019)) for sg in due],bocca,k=.004);pelato=strappo((.036,-.002,.118),(.030,.026,.052),44.,.008);z.sporca(z.in_testa((0,-.045,.12)),(.055,.055,.085),1.,1.8);z.sporca(z.in_testa((.03,.01,.11)),(.03,.03,.05),.8,1.6)
    z.ad(H(cut(disp(te,lambda p:.0018*noise(p,60.),.004),pelato)),misto_col(PELO,SCURA,lambda V:np.maximum(liscio(V[:,2],.44,.52),macchia(V)*.6)),.8,0,15,.0026,.1,2.2);z.ad(H(inter(grow(te,-.0034),attorno(pelato,(.036,-.002,.118),1.2))),OSSO,.45,0,0,.0024,.4,1.4,sangue=.6);z.ad(H(U(cone((0,-.034,.02),(0,-.030,.150),.026,.015),cone((0,-.050,.02),(0,-.076,.120),.024,.013))),GENGIVA,.25,0,9,.0026,0,1.1)
    z.ad(H(U(cone((0,-.052,.05),(.004,-.062,.125),.0135,.0125),cone((.004,-.062,.125),(.024,-.092,.158),.0120,.0085),cone((.024,-.092,.158),(.032,-.130,.156),.0085,.0045),k=.006)),(.36,.12,.13),.22,0,9,.0024,0,1.2);D=[]
    for sg in due:
        for i,zz in enumerate(np.arange(.056,.170,.0165)): c_=i==5;x=sg*(.0245-.003*i*.4);y=-.018-.020*(zz-.05);D.append(tubo([(x,y+.006,zz),(x*.98,y-.008-.008*c_,zz+.001),(x*.94,y-.017-.017*c_,zz+.004)],[.0050+.0012*c_,.0042+.0012*c_,.0006],5))
        for i,zz in enumerate(np.arange(.046,.132,.0160)): c_=i==5;x=sg*(.0195-.0012*i);y=-.064-.215*(zz-.05);D.append(tubo([(x,y-.006,zz),(x,y+.007+.006*c_,zz+.002),(x*.96,y+.014+.014*c_,zz+.004)],[.0046+.0010*c_,.0040+.0010*c_,.0006],5))
    z.ad_pezzi(D,OSSO,H,r=.40,k=0,h=.002,w=.2,sangue=.5)
    for sg in due: o=A(sg*.0385,.0262,.0625);[z.ad_pezzi([sfera(o,q_,12,m_,(sg*.55,.12,1.),a_)],c_,H,r=.15,k=7,w=w_,h=.002,sangue=0) for q_,m_,a_,c_,w_ in((.0104,7,120.,(.40,.34,.25),0.),(.01065,4,40.,(.46,.40,.20),.9),(.01080,3,9.,(.03,.03,.03),0.))]
    z.ad(H(ell((0,.012,.188),(.0155,.0125,.0115))),(.035,.032,.034),.3,0,0,.0020,0,1.4)
    for sg,L in((1,.108),(-1,.058)): z.ad(H(cut(S(lambda p,e=cone((sg*.044,.050,-.022),(sg*(.050+.10*L),.050+L,-.034),.0290,.0050):e(p*A(1,1,1)),A(-.13,.02,-.08),A(.13,.18,.04)),ell((sg*.052,.090,.008),(.0165,.052,.022)),strappo((sg*.052,.050+L*1.02,-.03),(.020,.012+.010*(sg<0),.03),80.,.005))),misto_col(PELO,SCURA,lambda V:np.ones(len(V))*.7),.85,0,15,.0026,.1,1.4)
    # collare chiodato e un pezzo di catena
    z.osso=misto(CHS,HEAD,lambda p:np.full(len(p),.35,F));d=norm(A(0,.775,.315)-A(0,.635,.185));c0=A(0,.700,.245);z.ad(S(lambda p:np.maximum(np.abs(cl(p)-.0110)-.0060,np.abs((p-c0)@d)-.0165),c0-.14,c0+.14),(.40,.070,.055),.55,0,0,.0030,.5,1.6,sangue=.5);u_=A(1,0,0);v_=np.cross(u_,d)
    z.ad_pezzi([tubo([c0+(u_*np.sin(x)-v_*np.cos(x))*.092,c0+(u_*np.sin(x)-v_*np.cos(x))*.104,c0+(u_*np.sin(x)-v_*np.cos(x))*.130],[.0098,.0085,.0008],7) for x in np.arange(0,6.2,.5236)],LEGA,r=.28,m=.9,k=0,h=.002,w=.6,sangue=.4);g_=c0-A(0,.080,-.075);z.pende(g_,g_+A(.035,-.135,.030),z.osso,.0135,.0040)
    return z.s,np.array(ossa,F)
def zampa(z,w_,o,osso,col,sg):
    "piede di cane: cuscinetto, quattro dita, unghie. o: dove tocca terra, alla caviglia"
    dx=(-.0225,-.0075,.0075,.0225);z.osso=osso;q=U(*([] if w_ is None else [cone(w_+A(0,.02,0),(w_[0],.045,w_[2]+.010),.0235,.0265)]),ell(o+A(0,.030,.026),(.0330,.0270,.042)),*[ell(o+A(x,.0190,.068-abs(x)*.45),(.0112,.0165,.0225)) for x in dx],k=.010);z.ad(S(lambda p:np.maximum(q(p),.0015-p[...,1]),q.lo,q.hi),col,.85,0,15,.0028,.1,1.2)
    z.ad_pezzi([tubo([o+A(x,.0200,.084-abs(x)*.45),o+A(x,.0170,.096-abs(x)*.45),o+A(x,.0050,.106-abs(x)*.45)],[.0052,.0046,.0006],5) for x in dx],(.065,.055,.050),r=.35,k=0,h=.002,w=.3)

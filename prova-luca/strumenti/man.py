import sys,time,os
os.makedirs("out",exist_ok=True)
from sdf import *
from ossa import *
from ruoli import *
OD=(.20,.21,.15);TAN=(.52,.43,.28);BLK=(.105,.108,.115);GUN=(.20,.205,.22);RUB=(.10,.095,.09);SQ=(.6,.6,.6);CAMO=(.3,.31,.22)
def ik(a,c,l1,l2,pole):
    a,c=np.asarray(a,F),np.asarray(c,F);d=c-a;D=float(np.linalg.norm(d));D2=min(D,(l1+l2)*.995);u=d/D
    x=(l1*l1-l2*l2+D2*D2)/(2*D2);h=np.sqrt(max(l1*l1-x*x,1e-6));p=np.asarray(pole,F);p=norm(p-(p@u)*u);return a+u*x+p*h
def folds(a,b,amp,fr,ph=0,cen=.5,wid=.35):
    "pieghe trasversali concentrate vicino alle articolazioni"
    a=np.asarray(a,F);d=np.asarray(b,F)-a;L=float(np.linalg.norm(d));u=d/L;s=norm(np.cross(u,(.3,.2,1)));t=np.cross(u,s)
    def g(p):
        q=p-a;y=(q@u)/L;an=np.arctan2(q@s,q@t);w=np.exp(-((y-cen)/wid)**2)*(ln(q-(q@u)[...,None]*u)<.14)
        n=noise(p,11.);m=.45+.55*np.clip(noise(p+3.1,9.)+.45,0,1);v=np.sin(y*fr*.62+np.sin(an+ph)*2.3+n*2.8);return .72*amp*m*w*((1-np.abs(v))*1.6-.6)
    return g
def fingers(c,ax,back,r,flip=1,trigger=False,l=.0095):
    "mano chiusa attorno a un cilindro: c centro, ax asse (verso il mignolo), back = direzione del palmo"
    ax=norm(ax);bk=norm(np.asarray(back)-np.dot(back,ax)*ax);sd=np.cross(ax,bk)*flip;c=np.asarray(c,F);o=[]
    P=lambda th,off,R:c+ax*off+(bk*np.cos(th)+sd*np.sin(th))*R
    for i in range(4):
        off=(i-1.5)*.0205;R=r+l*.9
        th=[.55,1.35,2.2,3.0-.12*abs(i-1)]
        if trigger and i==0: pts=[P(.55,off,R),P(1.0,off-.006,R+.012),P(1.0,off-.006,R+.012)+sd*.0+(-bk)*.045]
        else: pts=[P(t,off,R) for t in th]
        for j in range(len(pts)-1): o.append(cone(pts[j],pts[j+1],l*(1.08-.07*j),l*(1.0-.07*j)))
        kn=pts[0];o.append(ell(kn+bk*.004,(l*1.15,)*3))
    th=[-.35,-1.1,-1.9]
    o+= [cone(P(th[0],-.012,r+.014),P(th[1],-.03,r+.012),.0145,.0118),cone(P(th[1],-.03,r+.012),P(th[2],-.034,r+.010),.0115,.0098)]
    palm=box(c+bk*(r+.016),(.043,.026,.0165),.014,np.stack([ax,sd,bk],1))
    knp=box(P(.42,0,r+.0265),(.038,.011,.006),.005,np.stack([ax,-bk*np.sin(.42)+sd*np.cos(.42),bk*np.cos(.42)+sd*np.sin(.42)],1))
    return U(palm,*o,k=.006),knp,c+bk*(r+.02)
def rifle(MOB=TAN):
    "locale: +Z canna, +Y alto, origine = calciolo. MOB: colore di calcio, impugnatura e paramano"
    s=[];a=lambda sd,c=GUN,r=.45,m=.40,k=0,h=.0017,w=.9,imp=1.6:s.append(Sh(sd,c,r,m,k,h,w,imp))
    up=box((0,.012,.305),(.0165,.021,.098),.006);lo=box((0,-.020,.285),(.0145,.020,.078),.006)
    port=box((-.017,.012,.31),(.004,.0085,.03),.002)
    a(cut(U(up,lo,k=.004),port,cap((.0,-.034,.33),(0,-.034,.37),.0) if 0 else port))
    a(box((-.0145,.012,.31),(.002,.0075,.029),.001),(.32,.31,.29),.3,.95)
    a(box((0,-.048,.345),(.0145,.018,.032),.004))
    # caricatore curvo
    mg=[]
    for i in range(7):
        t=i/6;mg.append(box((0,-.062-.105*t,.345+.030*t*t),(.0112,.0125,.0275),.003,rot(-14*t)))
    ribs=[box((0,-.082-.022*i,.347+.026*((.02+.022*i)/.105)**2),(.0128,.0022,.024),.002,rot(-12*(.2+.2*i))) for i in range(4)]
    a(U(*mg,*ribs,k=.002),TAN,.6,0.,w=.4)
    # impugnatura, grilletto, ponticello
    a(cut(cone((0,-.036,.252),(0,-.112,.222),.0165,.0175),*[box((0,-.062-.012*i,.262-.005*i),(.03,.0018,.006),.001,rot(-20)) for i in range(4)]),MOB,.75,0)
    a(U(chain([(0,-.040,.262),(0,-.066,.272),(0,-.068,.300),(0,-.046,.314)],.0028)))
    a(chain([(0,-.036,.285),(0,-.050,.289),(0,-.058,.284)],.0027))
    # paramano con feritoie
    hg=cut(U(cyl((0,.010,.402),(0,.010,.625),.0215,.003),box((0,.026,.513),(.0105,.008,.112),.002)),
        *[box((sx*.0215,.010,.43+.034*i),(.006,.0045,.012),.004) for i in range(6) for sx in(1,-1)],*[box((0,-.0125,.43+.034*i),(.0045,.006,.012),.004) for i in range(6)])
    a(hg,MOB,.65,0)
    a(U(*[box((0,.0365,.215+.0102*i),(.0105,.0028,.0029),.0008) for i in range(41)],box((0,.0335,.419),(.0078,.0025,.205),.001)))
    a(cyl((0,.010,.60),(0,.010,.70),.0125),r=.35)
    sup=cut(cyl((0,.010,.660),(0,.010,.815),.0195,.004),cyl((0,.010,.80),(0,.010,.83),.0055),*[tor((0,.010,.685+.018*i),(0,0,1),.0202,.0018) for i in range(3)])
    a(sup,BLK,.55,.4)
    # calcio
    a(cyl((0,.008,.085),(0,.008,.215),.0145),r=.5)
    a(cut(U(box((0,.004,.075),(.0165,.027,.068),.008),box((0,-.040,.028),(.0145,.035,.022),.007,rot(8)),box((0,-.022,.07),(.012,.012,.05),.006,rot(20)),k=.012),box((0,-.028,.075),(.03,.008,.02),.006,rot(20))),MOB,.7,0)
    a(box((0,-.022,.0045),(.0165,.055,.007),.005),RUB,.95,0)
    # ottica olografica + magnifier
    a(cut(U(box((0,.052,.36),(.0185,.0125,.040),.003),box((0,.080,.375),(.0215,.024,.022),.006),box((0,.045,.36),(.0225,.005,.034),.002)),box((0,.083,.375),(.0165,.0165,.05),.004)),BLK,.5,.3)
    a(box((0,.083,.386),(.0162,.0162,.0012),.0005),(.12,.55,.6),.05,.2,5,h=.0012)
    a(U(cyl((0,.080,.255),(0,.080,.318),.0165,.003),cyl((0,.080,.243),(0,.080,.262),.0195,.003),cyl((0,.080,.308),(0,.080,.326),.019,.003),box((0,.055,.288),(.012,.017,.014),.003)),BLK,.5,.3)
    a(cyl((0,.080,.240),(0,.080,.2445),.016,.001),(.1,.35,.5),.05,.2,5)
    # impugnatura anteriore, laser, torcia, leva
    a(cone((0,-.018,.535),(0,-.078,.522),.0135,.0145),MOB,.75,0)
    a(U(box((0,.049,.575),(.019,.0115,.030),.003),cyl((.010,.052,.60),(.010,.052,.609),.006)),TAN,.6,0)
    a(cyl((.010,.052,.606),(.010,.052,.6105),.0045,.0005),(.9,.1,.08),.1,0,5)
    a(U(cyl((.031,.014,.53),(.031,.014,.60),.0105),cyl((.031,.014,.595),(.031,.014,.622),.0135),box((.023,.012,.555),(.006,.006,.018),.002)),BLK,.5,.4)
    a(cyl((.031,.014,.618),(.031,.014,.6235),.0115,.001),(.9,.88,.75),.1,0,5)
    a(U(box((0,.030,.213),(.017,.004,.007),.002),box((.017,-.012,.262),(.003,.004,.012),.0015,rot(0,0,0)),cyl((-.0165,-.022,.315),(-.0185,-.022,.315),.005)))
    a(U(*[cyl((sx*.0155,y,z),(sx*.0165,y,z),.0028,.0005) for sx in(1,-1) for y,z in((-.014,.232),(-.012,.335),(.0,.225))]),(.3,.3,.3),.35,.9)
    return s
def man(pose='ready',gear='assalto'):
    s=[]
    def ad(sd,c,r=.8,m=0.,k=0,h=.004,w=.35,imp=1.): s.append(Sh(sd,c,r,m,k,h,w,imp));s[-1].bone=ad.osso   # ad.osso: l'osso che muove i pezzi aggiunti da qui in poi
    ad.osso=ARMA
    OD,PCH,FET=VESTE[gear];IMB=(.23,.235,.225);elm=gear in('assalto','medico')
    aim=pose!='ready';kn=pose=='kneel';dy=-.40 if kn else 0.
    O=A(0,dy,0);lean=.045 if aim else .0
    pel=A(0,.95,0)+O;chs=A(0,1.27,.01+lean)+O;nk=A(0,1.47,.005+lean*1.3)+O;hd=A(0,1.622,.03+lean*1.8)+O
    if kn: hipL,hipR=A(.095,.91,.02)+O,A(-.095,.90,-.01)+O;anL,anR=A(.13,.10,.34),A(-.15,.115,-.36);kL,kR=A(.15,.505,.40),A(-.16,.075,.06)
    else: hipL,hipR=A(.095,.92,0),A(-.095,.92,0);anL,anR=A(.165,.105,.12 if aim else .06),A(-.185,.105,-.15 if aim else -.07);kL=ik(hipL,anL,.42,.415,(.25,0,1));kR=ik(hipR,anR,.42,.415,(-.35,0,1))
    shL,shR=chs+A(.185,.155,0),chs+A(-.185,.155,-.01)
    if aim: st=chs+A(-.105,.185,.11);dr=norm((.03,.0,1))
    else: st=chs+A(-.125,.115,.115);dr=norm((.40,-.36,.84))
    G=basis(dr,(0,1,0) if aim else norm((-.12,1,0)));W=lambda p:G@np.asarray(p,F)+st
    # --- mani
    gax=G@norm((0,-.93,-.37));gc=W((0,-.074,.237))
    hR,kpR,wR=fingers(gc,gax,G@A(-.55,0,-.85),.0165,-1,True)
    lc=W((0,-.046,.529));lax=G@norm((0,-.97,-.2))
    hL,kpL,wL=fingers(lc,lax,G@A(.75,0,-.65),.0140,1)
    wR=wR+norm(shR-wR+A(0,-.25,0))*.055;wL=wL+norm(shL-wL+A(.05,-.35,0))*.055
    eR=ik(shR,wR,.295,.265,(-1,-.75,-.25));eL=ik(shL,wL,.295,.265,(.75,-1,-.1))
    for h_,kp in((hR,kpR),(hL,kpL)): ad(h_,(.36,.30,.21),.85,0,2,.0024,.3,1.5);ad(kp,BLK,.55,h=.002)
    for w_,e_,ad.osso in((wR,eR,FR),(wL,eL,FL)):
        d=norm(e_-w_);ad(U(cone(w_-d*.028,w_+d*.03,.031,.036),tor(w_+d*.022,d,.035,.0045)),(.36,.30,.21),.85,0,2,.003)
    # --- divisa
    def gamba(h_,k_,a_):
        return U(cone(h_,k_,.096,.069),cone(k_,a_+A(0,.07,0),.069,.057),ell(a_+A(0,.125,0),(.074,.052,.078)),ell(k_*.62+a_*.38+norm(np.cross(np.cross(k_-a_,A(0,0,1)),k_-a_))*-.018,(.068,.1,.07)),k=.045)
    def braccio(a_,e_,w_):
        return U(ell(a_,(.073,.07,.073)),cone(a_,e_,.066,.053),cone(e_,w_+norm(e_-w_)*.035,.053,.040),k=.03)
    def leg(h_,k_,a_,sg):
        th=cone(h_,k_,.096,.069);sh=cone(k_,a_+A(0,.07,0),.069,.057);bl=ell(a_+A(0,.125,0)*1.+norm(k_-a_)*.0,(.074,.052,.078))
        calf=ell(k_*.62+a_*.38+norm(np.cross(np.cross(k_-a_,A(0,0,1)),k_-a_))*-.018,(.068,.1,.07))
        g=U(th,sh,bl,calf,k=.045);f1=folds(h_,k_,.0085,30,sg,.93,.22);f2=folds(k_,a_,.009,34,1+sg,.78,.3);f3=folds(h_,k_,.0055,17,2,.12,.3)
        return disp(g,lambda p:f1(p)+f2(p)+f3(p)+.0022*noise(p,28.),.015)
    pv=ell(pel+A(0,-.005,-.012),(.158,.118,.122))
    ad.osso=gambe(hipL,kL,anL,hipR,kR,anR)
    ad(U(leg(hipL,kL,anL,1),pv,leg(hipR,kR,anR,-1),k=.03),CAMO,.92,0,1,.0045,.15,1.25)
    for h_,k_,sg in((hipL,kL,1),(hipR,kR,-1)):   # tasconi
        ad.osso=TL if sg>0 else TR
        u=norm(k_-h_);R=np.stack([norm(np.cross(-u,(0,0,1)))*1.,-u,np.cross(norm(np.cross(-u,(0,0,1))),-u)],1);c=h_*.42+k_*.58+R[:,0]*sg*-.0
        x=R[:,0] if R[0,0]*sg>0 else -R[:,0];c=c+x*.083-A(0,0,.012);Rz=np.stack([x,-u,np.cross(x,-u)],1)
        if sg>0 or 1:
            ad(U(disp(box(c,(.017,.075,.062),.013,Rz),lambda p:.0025*noise(p,30.),.004),box(c-u*.062+x*.005,(.0165,.021,.066),.006,Rz)),CAMO,.92,0,1,.0035,.2)
            ad(U(*[cyl(c-u*.052+x*.018+Rz[:,2]*z,c-u*.052+x*.0235+Rz[:,2]*z,.0075) for z in(-.035,.035)]),OD,.6,h=.002,imp=.6)
    tor_=U(ell(chs+A(0,.02,-.005),(.172,.215,.118)),ell(chs+A(0,-.17,.0),(.150,.16,.112)),cone(shL+A(-.05,.01,0),shR+A(.05,.01,0),.068,.068),ell(nk+A(0,-.025,-.02),(.10,.055,.075)),k=.05)
    def arm(a_,e_,w_,ph):
        g=U(ell(a_,(.073,.07,.073)),cone(a_,e_,.066,.053),cone(e_,w_+norm(e_-w_)*.035,.053,.040),k=.03);f1=folds(a_,e_,.0085,32,ph,.9,.25);f2=folds(e_,w_,.008,34,ph+2,.3,.45);f3=folds(a_,e_,.006,20,ph+1,.2,.3)
        return disp(g,lambda p:f1(p)+f2(p)+f3(p)+.0018*noise(p,32.),.015)
    f4=folds(pel,chs,.006,26,0,.25,.4)
    ad.osso=busto(pel,chs,shL,eL,wL,shR,eR,wR)
    ad(disp(U(tor_,arm(shL,eL,wL,0),arm(shR,eR,wR,3),k=.025),f4,.01),CAMO,.92,0,1,.0045,.15,1.25)
    for e_,a_,w_ in((eL,shL,wL),(eR,shR,wR)):   # gomitiere
        ad.osso=misto(*((AL,FL) if e_ is eL else (AR,FR)),lambda p:np.full(len(p),.5,F))
        o=norm(e_-(a_+w_)/2);B=basis(o,norm(a_-w_));P=lambda sd:xf(sd,B,e_+o*.034);ad(P(cut(U(ell((0,0,0),(.050,.064,.034)),box((0,0,.014),(.030,.042,.016),.013),k=.015),ell((0,0,-.030),(.058,.08,.040)),*[box((0,y,.033),(.026,.003,.006),.002) for y in(-.019,.006,.031)])),IMB,.6,h=.0028,w=.9,imp=1.3)
        ad(U(fascia(cone(a_,e_,.066,.053),e_+norm(a_-e_)*.074,a_-e_,.0060,.014),fascia(cone(e_,w_+norm(e_-w_)*.035,.053,.040),e_+norm(w_-e_)*.074,w_-e_,.0060,.013)),BLK,.9,0,2,.0032,.1,1.6)
    for a_,e_,w_,sg in((shL,eL,wL,1),(shR,eR,wR,-1)):   # spalla nel colore della squadra: e la parte che si vede dall'alto
        ad.osso=AL if sg>0 else AR
        u=norm(e_-a_);o=norm(A(sg,.55,0));br=braccio(a_,e_,w_);sp=lambda t,y0,y1,br=br,a_=a_,u=u,o=o:S(lambda p:np.maximum(np.maximum(br(p)-t,np.maximum((p-a_)@u-y1,y0-(p-a_)@u)),-.012-(p-a_)@o),a_-.15,a_+.16)
        if gear!='pesante':   # una protezione di tela imbottita, con le fettucce cucite e il bordo
            ad(disp(sp(.0125,-.045,.080),lambda p:.0025*noise(p,34.),.004),SQ,.95,0,6,.0032,.25,1.3);ad(U(*[sp(.0175,y,y+.018) for y in(-.008,.030)]),(.44,.44,.44),.95,0,6,.003,.15,2.4);ad(U(sp(.0185,.070,.082),sp(.0175,-.052,-.043)),IMB,.9,0,2,.003,.2,1.4)
    for a_,e_,sg in((shL,eL,1),(shR,eR,-1)):   # toppa di squadra sul braccio
        ad.osso=AL if sg>0 else AR
        u=norm(e_-a_);x=norm(A(sg,.1,.12)-u*np.dot(u,A(sg,.1,.12)));Rz=np.stack([np.cross(-u,x),-u,x],1);c=a_*.62+e_*.38+x*.058
        ad(box(c,(.033,.027,.011),.005,Rz),(.6,.6,.6),.8,0,3,.0025,.2);ad(U(box(c+x*.010,(.022,.0035,.003),.001,Rz),box(c+x*.010,(.0035,.018,.003),.001,Rz)) if 0 else U(*[box(c+x*.010+Rz[:,1]*y,(.021,.003,.003),.001,Rz) for y in(-.012,0,.012)]),(.85,.85,.82),.8,h=.0018)
    # --- scarponi
    for a_,k_,sg in((anL,kL,1),(anR,kR,-1)):
        ad.osso=FTL if sg>0 else FTR
        toe=(kn and sg<0);R=basis(norm((.18*sg,0,1))) if not toe else basis(norm((0,-.88,.45)),(0,0,-1) if 0 else (0,.5,.85));b=xf
        o=a_-A(0,.105,0) if not toe else a_
        t=A(0,0,0) if not toe else R@A(0,-.105,0)
        P=lambda sd:xf(sd,R,o+t)
        up_=U(ell((0,.055,.095),(.046,.047,.085)),ell((0,.065,-.005),(.043,.065,.055)),cone((0,.09,.0),(0,.215 if not toe else .2,-.012),.050,.056),k=.03)
        ad(P(up_),(.40,.30,.18),.85,0,2,.003,.4);ad(P(tor((0,.21,-.012),(0,1,0),.050,.010)),(.25,.19,.12),.9,0,2,.003)
        sole=cut(U(box((0,.016,.115),(.047,.016,.075),.013),box((0,.018,.0),(.041,.018,.075),.013),k=.02),*[box((0,-.002,-.06+.026*i),(.08,.007,.004),.001) for i in range(10)])
        ad(P(sole),RUB,.95,h=.003);ad(P(cut(ell((0,.043,.105),(.0485,.047,.0885)),half((0,0,1),.128))),RUB,.8,h=.003,w=.7)
        ad(P(U(*[U(cap((-.026,.098+.018*i,.078-.0135*i),(.026,.107+.018*i,.071-.0135*i),.0035),cap((.026,.098+.018*i,.078-.0135*i),(-.026,.107+.018*i,.071-.0135*i),.0035)) for i in range(6)])),(.32,.27,.18),.9,h=.0024,imp=1.5)
    # --- ginocchiere
    for h_,k_,a_ in((hipL,kL,anL),(hipR,kR,anR)):
        ad.osso=misto(*((TL,SL) if h_ is hipL else (TR,SR)),lambda p:np.full(len(p),.5,F))
        f=norm(k_-(h_+a_)/2) if kn or np.linalg.norm(k_-(h_+a_)/2)>.03 else A(0,0,1);f=norm(f+A(0,0,.6)) if not kn else f;B=basis(f,norm(h_-a_))
        P=lambda sd:xf(sd,B,k_+f*.045)
        shell=cut(U(ell((0,0,0),(.066,.088,.044)),box((0,.0,.018),(.040,.060,.020),.016),k=.02),ell((0,0,-.035),(.075,.105,.045)),*[box((0,y,.044),(.034,.0035,.007),.002) for y in(-.028,0,.028)])
        ad(P(shell),IMB,.6,h=.0028,w=.9,imp=1.4);u=norm(h_-k_);v=norm(a_-k_)
        ad(U(fascia(cone(h_,k_,.096,.069),k_+u*.070,u,.0075,.015),fascia(U(cone(k_,a_+A(0,.07,0),.069,.057),ell(k_*.62+a_*.38+norm(np.cross(np.cross(k_-a_,A(0,0,1)),k_-a_))*-.018,(.068,.1,.07)),k=.045),k_+v*.070,v,.0075,.015)),BLK,.9,0,2,.0034,.1,1.6)
    # --- testa
    ad.osso=HEAD
    H=lambda sd:xf(grande(sd,1.07),rot(0 if aim else 5,0 if aim else 14,-6 if aim else 0),hd)
    face=U(ell((0,.03,-.008),(.078,.098,.097)),ell((0,-.045,.028),(.056,.062,.064)),ell((0,-.092,.052),(.026,.020,.024)),cone((0,.018,.086),(0,-.020,.099),.009,.0125),ell((.036,-.012,.066),(.026,.022,.022)),ell((-.036,-.012,.066),(.026,.022,.022)),box((0,.034,.080),(.046,.009,.014),.008),k=.022)
    PELLE,PELO,coperto=VOLTI[gear]
    ad(H(face),PELLE,.55,0,4,.0028,0,1.4)
    msk=inter(disp(grow(face,.0045),lambda p:.0013*noise(p,60.)+.0016*(1-np.abs(np.sin(p[...,1]*75+np.abs(p[...,0])*40+noise(p,18.)*2)))),S(lambda p:p[...,1]+.006-.10*np.maximum(0,np.abs(p[...,0])-.02)-(.02*np.exp(-(p[...,0]/.02)**2)),A(-1,-1,-1),A(1,1,1)))
    if coperto: ad(H(msk),(.20,.205,.19) if gear!='cecchino' else (.27,.30,.17),.95,0,2,.0025,.1)
    else:
        ad(H(U(*[ell((sg*.079,.006,-.004),(.010,.022,.015)) for sg in(1,-1)])),PELLE,.55,0,4,.0026,0)
        ad(H(U(*[cap((sg*.014,.045,.090),(sg*.046,.043,.079),.0052) for sg in(1,-1)])),PELO,.9,0,0,.0024,0)
        ad(H(U(*[ell((sg*.029,.021,.083),(.0095,.0055,.006)) for sg in(1,-1)])),(.06,.05,.045),.2,0,0,.0018,0);ad(H(ell((0,-.056,.0935),(.019,.0048,.006))),tuple(x*.72 for x in PELLE),.6,0,4,.002,0)
        barba=inter(disp(grow(face,.007 if gear=='genio' else .0028),lambda p:.0022*noise(p,70.)),S(lambda p:np.maximum(p[...,1]+.030-.75*np.maximum(0,np.abs(p[...,0])-.038),.020-ln((p-A(0,-.052,.10))*A(1.,2.0,1.))),A(-1,-1,-1),A(1,1,1)))
        ad(H(barba),PELO,.95,0,2 if gear=='genio' else 0,.0026,.1)
        if gear!='esploratore': ad(H(disp(inter(grow(face,.008),S(lambda p:np.maximum(.012-p[...,1],p[...,2]-.045+.5*np.maximum(0,.05-p[...,1])),A(-1,-1,-1),A(1,1,1))),lambda p:.003*noise(p,55.),.004)),PELO,.95,0,0,.003,.1)
    ad.osso=misto(CHS,HEAD,lambda p:liscio(p[:,1],nk[1]-.01,nk[1]+.08))
    ad(disp(U(cone(nk+A(0,-.03,-.012),nk+A(0,.09,.012),.078,.060),tor(nk+A(0,.022,.0),(0,1,.15),.070,.022,(1,1,1)),tor(nk+A(0,.045,.006),(0,1,.1),.054,.016),k=.012),lambda p:.0035*np.sin(p[...,1]*150+noise(p,22.)*3.5),.006),(.33,.29,.2) if gear!='esploratore' else (.66,.58,.40),.95,0,2,.0028,.1,2.4)
    ad.osso=HEAD
    if gear=='pesante': altyn(ad,H);striscia_altyn(ad,H)
    elif gear=='genio': caschetto(ad,H)
    elif gear=='cecchino': cappuccio(ad,H)
    elif gear=='esploratore': cappello(ad,H)
    # elmetto taglio alto
    if elm:
        he=ell((0,.048,-.012),(.112,.118,.133));hi_=ell((0,.043,-.012),(.1035,.110,.1245))
        brim=S(lambda p:-(p[...,1]-np.where(p[...,2]>.0,.050-.0*p[...,2],.050+.52*np.minimum(p[...,2]+.02,0)*1.0-.0)+.0-.022*np.exp(-((p[...,2]+.005)/.045)**2)),A(-1,-1,-1),A(1,1,1))
        sh_=cut(inter(he,brim),hi_)
        ad(H(sh_),(.27,.26,.19),.75,0,1 if gear=='assalto' else 0,.0028,.7,1.4)
        edge=S(lambda p:ln(np.stack([np.maximum(np.abs(ell((0,.0455,-.012),(.1085,.1145,.1295))(p)),0),brim(p)],-1))-.0042,A(-.13,-.06,-.16),A(.13,.10,.14))
        ad(H(edge),BLK,.85,h=.0026)
        for sg in(1,-1):
            ad(H(U(box((sg*.113,.082,-.012),(.0055,.0085,.052),.003),box((sg*.111,.079,.045),(.006,.010,.014),.003),*[box((sg*.1185,.082,-.05+.015*i),(.003,.010,.0035),.001) for i in range(6)])),BLK,.6,h=.002,w=.7)
            # cuffie
            ad(H(U(ell((sg*.092,.008,-.012),(.027,.040,.035)),box((sg*.109,.010,-.012),(.0095,.029,.023),.008),k=.008)),(.16,.17,.12),.65,h=.0025,w=.8);ad(H(tor((sg*.085,.008,-.012),(1,0,0),.030,.010,(1,1.12,1))),BLK,.9,h=.0025)
            ad(H(U(cap((sg*.105,.035,-.010),(sg*.110,.070,-.018),.004),cyl((sg*.117,.022,-.004),(sg*.1215,.022,-.004),.007))),BLK,.5,.3,h=.002)
            ad(H(strap([(sg*.098,.052,.040),(sg*.074,-.040,.058),(sg*.034,-.112,.066),(0,-.119,.068)],A(sg,0,.3),.015,.004)),OD,.95,0,2,.0018)
            ad(H(strap([(sg*.095,.030,-.075),(sg*.078,-.038,.045)],A(sg,0,0),.013,.004)),OD,.95,0,2,.0018)
        ad(H(chain([(.108,-.012,.008),(.096,-.045,.050),(.055,-.062,.098),(.030,-.060,.108)],.0032)),BLK,.6,h=.0018);ad(H(ell((.024,-.060,.109),(.012,.008,.0075))),BLK,.95,h=.0018)
        ad(H(U(box((0,.112,.106),(.021,.022,.008),.004,rot(-35)),box((0,.128,.112),(.012,.010,.014),.003,rot(-30)))),BLK,.5,.4,h=.002,w=.9)
        # visore notturno alzato
        nv=[U(cyl((x,.158,.105),(x,.196,.150),.0165,.003),cyl((x,.190,.143),(x,.206,.162),.020,.003),cyl((x,.150,.096),(x,.162,.110),.0185,.004)) for x in(.026,-.026)]
        if gear=='assalto': ad(H(U(*nv,box((0,.160,.118),(.020,.009,.012),.004,rot(-40)),box((0,.143,.115),(.009,.020,.008),.003,rot(-20)),k=.003)),GUN,.45,.5,h=.0019,w=.9,imp=1.5)
        if gear=='assalto': ad(H(U(*[cyl((x,.2045,.1605),(x,.2075,.1638),.0155,.001) for x in(.026,-.026)])),(.10,.55,.30),.05,.2,5,.0018)
        ad(H(box((0,.066,-.148),(.034,.024,.014),.006,rot(12))),OD,.8,0,2,.0025);ad(H(U(cyl((0,.166,-.030),(0,.178,-.032),.013,.004))),BLK,.6,h=.002);ad(H(U(cyl((0,.177,-.031),(0,.181,-.032),.008,.001))),(.9,.15,.1),.2,0,5,.0018)
        he2=grow(he,.0022)
        if gear=='assalto': ad(H(inter(grow(he,.0035),box((0,.14,-.055),(.030,.10,.115),.006))),SQ,.95,0,6,.0026,.15,1.3)
    # occhiali balistici
    if gear in('assalto','cecchino','esploratore'):
        gl=cut(ell((0,.018,.052),(.080,.034,.066)),half((0,0,1),.058));gl2=grow(gl,.0)
        fr=cut(U(cut(ell((0,.020,.050),(.088,.043,.0725)),half((0,0,1),.046)),k=0),S(lambda p:np.maximum(ell((0,.020,.055),(.079,.034,.09))(p),-(p[...,2]-.055)),A(-1,)*1 if 0 else A(-1,-1,-1),A(1,1,1)))
        ad(H(fr),BLK,.6,h=.002,w=.5);ad(H(cut(ell((0,.020,.050),(.083,.036,.071)),half((0,0,1),.05))),{'assalto':(.75,.42,.08),'cecchino':(.30,.36,.20),'esploratore':(.10,.11,.13)}[gear],.06,.3,5 if gear=='assalto' else 0,.0022,0)
        ad(H(U(strap([(.078,.020,.06),(.098,.032,.01)],A(1,0,.2),.022,.004),strap([(-.078,.020,.06),(-.098,.032,.01)],A(-1,0,.2),.022,.004))),BLK,.95,0,2,.002)
    # --- giubbotto portapiastre
    ad.osso=CHS
    T=lambda sd:xf(sd,rot(6 if aim else 0),chs)
    fz=.128;pl=U(box((0,.012,fz),(.128,.150,.020),.017),ell((0,.03,fz-.01),(.125,.14,.032)),k=.02);pl=cut(pl,box((.145,.165,fz),(.05,.06,.09),.01,rot(0,0,-38)),box((-.145,.165,fz),(.05,.06,.09),.01,rot(0,0,38)),k=.008)
    bk=U(box((0,.015,-.128),(.130,.155,.019),.016))
    ad(T(pl),OD,.93,0,2,.0032,.35);ad(T(bk),OD,.93,0,2,.0035)
    cb=cut(S(lambda p:np.maximum(ln(np.stack([p[...,0]/1.42,p[...,2]],-1))-.131,np.abs(p[...,1]+.065)-.062),A(-.19,-.13,-.135),A(.19,0,.135)),S(lambda p:ln(np.stack([p[...,0]/1.42,p[...,2]],-1))-.118,A(-1,-1,-1),A(1,1,1)))
    ad(T(cb),OD,.93,0,2,.0035)
    mol=[]
    for i in range(6):
        y=-.118+.026*i;mol.append(cut(S(lambda p,y=y:np.maximum(np.abs(ln(np.stack([p[...,0]/1.42,p[...,2]],-1))-.1325)-.0032,np.abs(p[...,1]-y)-.0085),A(-.192,y-.0085,-.138),A(.192,y+.0085,.138)),*[]))
    ad(T(U(*mol[:5])),FET,.95,0,2,.0028,.2)
    ad(T(U(*[box((0,.055+.030*i,.151),(.095-.008*i,.009,.0025),.0015) for i in range(3)])),FET,.95,0,2,.0024,.2)
    ad(T(U(*[box((0,-.10+.032*i,-.148),(.118,.009,.0025),.0015) for i in range(8)])),FET,.95,0,2,.0026,.2)
    ad(T(U(strap([(.088,.13,.128),(.098,.195,.075),(.098,.215,.0),(.092,.185,-.085),(.088,.13,-.128)],[A(0,.5,1),A(0,1,.5),A(0,1,-.3),A(0,.4,-1)],.055,.017),strap([(-.088,.13,.128),(-.098,.195,.075),(-.098,.215,.0),(-.092,.185,-.085),(-.088,.13,-.128)],[A(0,.5,1),A(0,1,.5),A(0,1,-.3),A(0,.4,-1)],.055,.017))),OD,.93,0,2,.0032)
    # tasche caricatori + caricatori
    for i,x in enumerate((-.078,0,.078)):
        ad(T(disp(box((x,-.068,.170),(.0345,.062,.0215),.007),lambda p:.0015*noise(p,45.),.003)),PCH,.93,0,2,.0026);ad(T(box((x,.010,.171),(.026,.034,.0115),.004,rot(4))),TAN,.6,h=.0024,w=.7)
        ad(T(U(*[box((x,.004+.010*j,.171),(.0272,.0016,.0128),.001,rot(4)) for j in range(4)])),(.36,.30,.2),.6,h=.002)
        ad(T(U(strap([(x,-.02,.194),(x,.030,.186),(x,.046,.170)],A(0,.3,1),.012,.0035),box((x,-.030,.193),(.008,.013,.004),.002))),BLK,.9,h=.002);ad(T(U(*[box((x,-.05-.022*j,.1925),(.032,.0065,.002),.001) for j in range(3)])),(.27,.275,.2),.95,0,2,.0022)
    ad(T(box((-.055,.098,.158),(.046,.027,.010),.005)),PCH,.93,0,2,.0025);ad(T(box((-.055,.103,.169),(.034,.015,.003),.0015)),(.6,.6,.6),.9,0,3,.002)
    # radio, granate, cesoia
    ad(T(U(box((.155,.035,.085),(.021,.058,.017),.005,rot(0,35)),cyl((.150,.09,.085),(.150,.105,.085),.007),cyl((.166,.09,.075),(.166,.108,.075),.006))),BLK,.6,h=.0024,w=.8);ad(T(chain([(.158,.10,.082),(.165,.20,.06),(.172,.33,.02)],.003)),BLK,.7,h=.002)
    ad(T(box((.155,-.005,.087),(.026,.040,.022),.006,rot(0,35))),PCH,.93,0,2,.0026)
    ad(T(chain([(.150,.10,.095),(.125,.13,.125),(.085,.115,.158),(.072,.085,.166)],.0033)),BLK,.7,h=.002);ad(T(U(box((.068,.080,.164),(.017,.024,.010),.005),*[box((.068,.074+.006*i,.1745),(.010,.0012,.002),.0008) for i in range(4)])),BLK,.6,h=.002)
    for j,(x,z,a_) in enumerate(((-.150,.098,-38),(-.183,.040,-70))):
        ad(T(U(ell((x,-.052,z),(.026,.034,.026)),cyl((x,-.022,z),(x,.002,z),.011),k=.004)),(.14,.17,.09),.6,.1,h=.0024,w=.8);ad(T(U(box((x+.004,-.012,z+.019),(.005,.026,.003),.002,rot(10)),tor((x-.012,.0,z+.004),(0,0,1),.009,.0014))),(.45,.44,.40),.35,.9,h=.0014,imp=1.5)
    # --- cintura, tasche, fondina
    ad.osso=PEL
    ad(S(lambda p:np.maximum(np.abs(ln(np.stack([(p[...,0]-pel[0])/1.24,p[...,2]-pel[2]+.008],-1))-.1335)-.0055,np.abs(p[...,1]-pel[1]-.055)-.023),pel+A(-.175,.03,-.15),pel+A(.175,.08,.135)),(.24,.225,.17),.9,0,2,.003)
    ad(box(pel+A(0,.055,.130),(.026,.021,.007),.004),BLK,.45,.5,h=.002,w=1.)
    for an,h_,c_ in((62,(.030,.045,.022),0),(100,(.045,.055,.028),1),(140,(.034,.040,.022),0),(-120,(.050,.058,.030),1),(215,(.03,.036,.020),0)):
        r_=np.radians(an);n=A(np.sin(r_),0,np.cos(r_));c=pel+A(n[0]*.182,.035,n[2]*.148-.008);R=basis(n)
        ad(U(disp(box(c,h_,.010,R),lambda p:.002*noise(p,38.),.003),box(c+A(0,h_[1]*.55,0)+n*.004,(h_[0]*1.04,h_[1]*.42,h_[2]),.007,R)),PCH,.93,0,2,.003);ad(box(c+n*(h_[2]+.005)+A(0,h_[1]*.2,0),(.009,.012,.003),.002,R),BLK,.6,h=.002)
    ad.osso=TR
    u=norm(kR-hipR);x=norm(A(-1,0,.05)-u*np.dot(u,A(-1,0,.05)));Rz=np.stack([np.cross(-u,x),-u,x],1);c=hipR+u*.115+x*.108
    ad(U(box(c+u*.01,(.044,.075,.006),.005,Rz),strap([c-u*.07,c-u*.16+x*-.01],x,.045,.005)),BLK,.8,h=.0028)
    ad(U(box(c+x*.021+u*.015,(.022,.062,.0165),.006,Rz),box(c+x*.021+u*.075+Rz[:,0]*.002,(.019,.012,.014),.005,Rz)),BLK,.6,h=.0024,w=.8);ad(U(box(c+x*.021-u*.058-Rz[:,0]*.012,(.017,.036,.012),.005,Rz@rot(0,0,12)),box(c+x*.021-u*.040+Rz[:,0]*.01,(.024,.012,.0125),.003,Rz)),GUN,.4,.6,h=.002,w=1.)
    ad(U(*[fascia(cone(hipR,kR,.096,.069),hipR+u*q,u,.009,.0125) for q in(.135,.195)]),BLK,.92,0,2,.0034,.1,1.6)
    # --- zaino
    ad.osso=CHS
    B=lambda sd:T(xf(sd,None,(0,0,-.150)))
    if gear=='medico': zaino_medico(ad,B,T);fascia_medico(ad,H,shL,eL,shR,eR)
    elif gear=='genio': zaino_genio(ad,B,T)
    elif gear=='cecchino': mantello(ad,H,pel,chs,kn)
    elif gear=='esploratore': zaino_esploratore(ad,B,T)
    elif gear=='pesante':
        corazza(ad,B,T,chs,shL,eL,shR,eR,hipL,kL,hipR,kR,pel);TT=rot(6 if aim else 0)
        a0,a1=TT@A(-.13,.02,-.21)+chs,W((-.040,.0,.345));ad.osso=misto(CHS,ARMA,lambda p:liscio(ln(p-a0)/(ln(p-a0)+ln(p-a1)),.1,.9))
        nastro(ad,TT@A(-.13,.02,-.21)+chs,TT@A(-.42,-.22,.02)+chs,W((-.040,.0,.345)))
    else:
        ps=disp(U(box((0,.0,-.055),(.115,.155,.050),.030),box((0,.115,-.05),(.105,.045,.055),.028),k=.02),lambda p:.005*noise(p-chs,16.)+.0018*noise(p,44.),.01)
        BP=(.36,.32,.22)
        ad(B(ps),BP,.93,0,2,.004);ad(B(disp(box((0,-.045,-.115),(.085,.088,.022),.014),lambda p:.003*noise(p,24.),.005)),BP,.93,0,2,.0035)
        ad(B(disp(cut(U(box((0,.128,-.058),(.110,.040,.060),.028),k=0),box((0,.075,-.05),(.2,.016,.2),.002)),lambda p:.003*noise(p,24.),.005)),SQ,.93,0,6,.0035,.25)
        ad(B(U(*[strap([(x,.150,-.045),(x,.105,-.112),(x,.035,-.115),(x,-.05,-.143),(x,-.135,-.135)],[A(0,1,-1),A(0,0,-1),A(0,0,-1),A(0,0,-1)],.018,.0045) for x in(-.055,.055)],*[box((x,.055,-.119),(.014,.012,.005),.003) for x in(-.055,.055)])),BLK,.85,0,2,.0024)
        ad(B(box((0,-.045,-.138),(.040,.024,.004),.003)),(.6,.6,.6),.9,0,3,.0024);
        ad(B(U(cap((-.12,-.175,-.055),(.12,-.175,-.055),.036),*[tor((x,-.175,-.055),(1,0,0),.036,.004) for x in(-.07,.07)])),(.30,.26,.18),.95,0,2,.0035)
    # --- fucile e cinghia
    for r in ARMI[gear](rifle(MOBILIO[gear])): r.sd=xf(r.sd,G,st);r.bone=ARMA;s.append(r)
    sl=[W((.018,.0,.20)),chs+A(-.04,.07,.205) if not aim else W((.05,-.07,.12)),chs+A(.09,.17,.158),chs+A(.115,.222,.05),chs+A(.09,.21,-.06)]
    ad.osso=misto(ARMA,CHS,lambda p:liscio(ln(p-sl[0]),.03,.24))
    ad(strap(sl,[A(0,.2,1),A(0,.3,1),A(0,.8,.7),A(0,1,-.2)],.026,.0045),(.12,.12,.09),.95,0,2,.0024)
    # giunti nella posa di riposo, nello stesso ordine di operatori/scheletro.gd
    ossa=[pel,A(0,1.03,0)+O,nk,st,shL,eL,wL,shR,eR,wR,hipL,kL,anL,hipR,kR,anR,G[:,0],G[:,1],G[:,2]]
    return s,np.array(ossa,F)
if __name__=='__main__':
    t=time.time();q=float(sys.argv[2]) if len(sys.argv)>2 else 1.
    # python man.py tutti 1.8   oppure   python man.py cecchino,genio 1.8   (piu fitto di cosi i triangoli raddoppiano e i pezzi piccoli peggiorano)
    # un modello per ruolo, in piedi: le altre pose le fa lo scheletro nel gioco
    for n in (VESTE if sys.argv[1]=='tutti' else sys.argv[1].split(',')):
        m,g=man('ready',n);build(m,{'m':30000},q,n,giunti=g);print(n,round(time.time()-t),'s')

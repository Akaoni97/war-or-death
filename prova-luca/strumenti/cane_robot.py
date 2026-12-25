"""Il cane robot del Cinofilo. Quattro zampe sulle stesse 14 ossa degli operatori, come i cani zombie (morti.py): le braccia sono le zampe davanti.
Due moduli rigidi con un soffietto in mezzo, giunti a disco, muso con la tenaglia. Disegno nostro, nessuna copia.
    python cane_robot.py 1.7     poi bin2res.gd (LEGGIMI.md)"""
import sys,time
from man import *
GUSCIO=(.40,.405,.39);GIALLO=(.86,.55,.05);SCURO=(.10,.102,.108);ACC=(.36,.375,.39)
def cane():
    s=[]
    def ad(sd,c,r=.55,m=.25,k=0,h=.0030,w=.9,imp=1.4): s.append(Sh(sd,c,r,m,k,h,w,imp));s[-1].bone=ad.osso
    pel,vita,nk,st=A(0,.60,-.26),A(0,.61,-.04),A(0,.665,.215),A(0,.50,.12);ossa=[pel,vita,nk,st]
    for sg in(1,-1): ossa+=[A(sg*.140,.56,.17),A(sg*.152,.35,.115),A(sg*.148,.085,.150)]
    for sg in(1,-1): ossa+=[A(sg*.138,.56,-.28),A(sg*.156,.36,-.205),A(sg*.150,.185,-.375)]
    ossa+=[A(1,0,0),A(0,1,0),A(0,0,1)];shL,eL,wL,shR,eR,wR,hL,kL,aL,hR,kR,aR=ossa[4:16]
    def modulo(z,l,osso,davanti):
        ad.osso=osso;corpo=cut(box((0,.600,z),(.116,.090,l),.028),*[box((sg*.120,.625,z),(.010,.028,l*.62),.006) for sg in(1,-1)],box((0,.694,z),(.054,.010,l*.80),.004));ad(corpo,GUSCIO)
        ad(U(*[box((sg*.1115,.625,z),(.0060,.0260,l*.58),.005) for sg in(1,-1)]),GIALLO,.5,.05);ad(U(*[box((sg*.1185,.625,z+l*.30-.030*i),(.0016,.024,.0060),.001,rot(28)) for sg in(1,-1) for i in range(3)]),SCURO,.8,0)
        ad(box((0,.687,z),(.050,.0085,l*.74),.004),SQ,.9,0,6,.0026,.4);ad(U(*[box((sg*.066,.6885,z),(.0040,.0045,l*.70),.002) for sg in(1,-1)]),SQ,.3,0,7,.0020,0)
        ad(U(*[cyl((sg*.080,.540,z+x),(sg*.123,.540,z+x),.0060,.001) for sg in(1,-1) for x in(-l*.6,l*.6)]),ACC,.35,.85);ad(box((0,.508,z),(.080,.012,l*.8),.006),SCURO,.8,.1)
    modulo(.085,.118,CHS,True);modulo(-.285,.108,PEL,False)
    # soffietto di gomma fra i due moduli
    def spina(p): w=np.zeros((len(p),14),F);a=liscio(p[:,2],-.17,-.03);w[:,PEL]=1-a;w[:,CHS]=a;return w
    ad.osso=spina;ad(U(cyl((0,.600,-.185),(0,.600,-.025),.074,.004),*[tor((0,.600,-.172+.0185*i),(0,0,1),.074,.0095,(1.12,.94,1)) for i in range(8)],k=.004),(.085,.083,.080),.95,0,0,.0030,.4)
    # maniglia e carico sul dorso
    ad.osso=CHS;ad(chain([(0,.690,.010),(0,.738,.026),(0,.738,.136),(0,.690,.152)],.0100),SCURO,.8,.1);ad.osso=PEL
    ad(U(box((0,.710,-.300),(.060,.026,.066),.008),cyl((.034,.725,-.345),(.034,.765,-.345),.015,.003)),GUSCIO,.6,.2);ad(U(cap((.034,.76,-.345),(.046,.965,-.395),.0055),ell((.046,.968,-.396),(.0110,.0110,.0110))),SCURO,.6,.1);ad(cyl((-.022,.735,-.300),(-.022,.743,-.300),.019,.002),SQ,.2,0,7,.002,0)
    # codino: la presa di carica
    ad(U(cone((0,.610,-.385),(0,.635,-.430),.028,.020),cyl((0,.630,-.422),(0,.642,-.448),.025,.004)),SCURO,.6,.4)
    # zampe: dischi ai giunti, bracci piatti, stinchi a tubo con l'ammortizzatore, piede di gomma
    def disco(c,sg,r,sp): return U(cyl(c+A(-sg*sp,0,0),c+A(sg*sp,0,0),r,.004),cyl(c+A(sg*sp,0,0),c+A(sg*(sp+.006),0,0),r*.62,.002))
    def braccio(a,b,w0,w1,t):
        d=norm(b-a);x=norm(A(1,0,0)-d*d[0]);R=np.stack([x,d,np.cross(x,d)],1);L=float(np.linalg.norm(b-a));m=(a+b)/2
        return cut(U(box(m,(t,L/2,(w0+w1)/2),.007,R),cyl(a-x*t,a+x*t,w0*1.05,.003),cyl(b-x*t,b+x*t,w1*1.05,.003),k=.010),box(m,(t*2,L*.24,(w0+w1)*.18),.004,R))
    for (h_,e_,w_,ua,fa,sg) in((shL,eL,wL,AL,FL,1),(shR,eR,wR,AR,FR,-1)):
        ad.osso=ua;ad(disco(h_,sg,.062,.030),SCURO,.5,.4);ad(cyl(h_+A(sg*.035,0,0),h_+A(sg*.0395,0,0),.029,.001),GIALLO,.5,.05);ad(braccio(h_,e_,.050,.038,.0215),GUSCIO)
        ad.osso=fa;ad(disco(e_,sg,.043,.028),SCURO,.5,.4);d=norm(w_-e_);ad(cone(e_,w_,.0265,.0205),ACC,.35,.8);ad(U(cyl(e_+d*.060,e_+d*.165,.0335,.005),*[tor(e_+d*(.176+.011*i),d,.0260,.0050) for i in range(4)]),SCURO,.6,.3)
        ad(U(ell((w_[0],.036,w_[2]+.004),(.041,.037,.046)),cone(w_,(w_[0],.050,w_[2]),.027,.035),k=.012),RUB,.95,0,0,.0030,.3);ad(tor((w_[0],.078,w_[2]),(0,1,0),.029,.0062),SQ,.9,0,3,.0024)
    for (h_,k_,a_,t,sh,ft,sg) in((hL,kL,aL,TL,SL,FTL,1),(hR,kR,aR,TR,SR,FTR,-1)):
        ad.osso=t;ad(disco(h_,sg,.066,.030),SCURO,.5,.4);ad(cyl(h_+A(sg*.035,0,0),h_+A(sg*.0395,0,0),.031,.001),GIALLO,.5,.05);ad(braccio(h_,k_,.056,.041,.0220),GUSCIO)
        ad.osso=sh;ad(disco(k_,sg,.044,.028),SCURO,.5,.4);ad(braccio(k_,a_,.034,.026,.0165),ACC,.35,.8)
        ad.osso=ft;ad(disco(a_,sg,.031,.024),SCURO,.5,.4);b=A(a_[0],.045,a_[2]+.055);ad(cone(a_,b,.0235,.0205),ACC,.35,.8);ad(U(ell((b[0],.034,b[2]+.006),(.040,.036,.046)),cone(b+A(0,.02,-.012),b,.025,.034),k=.012),RUB,.95,0,0,.0030,.3)
    # collo e testa: visore a fessura, tenaglia d'acciaio, due antenne basse al posto delle orecchie
    ad.osso=misto(CHS,HEAD,lambda p:liscio(p[:,1]+.6*(p[:,2]-.21),.64,.72));d=norm(A(0,.720,.315)-A(0,.620,.175));ad(U(cone((0,.620,.170),(0,.725,.310),.062,.050),*[tor(A(0,.640,.198)+d*.0185*i,d,.060-.0015*i,.0090) for i in range(6)],k=.003),(.085,.083,.080),.95,0,0,.0030,.4)
    hd=A(0,.745,.365);ad.osso=HEAD;T0=rot(8);H=lambda sd:xf(grande(sd,1.36),T0,hd)
    ad(H(cut(U(box((0,.016,-.010),(.058,.044,.062),.016),box((0,.004,.085),(.038,.026,.052),.012),k=.022),box((0,.026,.052),(.050,.0125,.030),.004),box((0,.062,-.010),(.026,.006,.040),.003))),GUSCIO)
    ad(H(box((0,.026,.040),(.047,.0105,.022),.003)),SQ,.15,0,7,.0020,0);ad(H(U(*[cyl((sg*.020,.026,.055),(sg*.020,.026,.066),.0085,.002) for sg in(1,-1)])),SCURO,.1,.3)
    ad(H(U(*[box((sg*.0585,.012,-.008),(.0040,.026,.038),.004) for sg in(1,-1)])),GIALLO,.5,.05);ad(H(box((0,.058,-.010),(.024,.0050,.036),.002)),SQ,.9,0,6,.0024,.4)
    ad(H(U(*[cap((sg*.046,.050,-.040),(sg*.060,.112,-.066),.0062) for sg in(1,-1)],*[box((sg*.060,.112,-.066),(.0050,.018,.012),.003,rot(-22,0,-12*sg)) for sg in(1,-1)])),SCURO,.6,.2)
    ad(H(U(cut(box((0,-.040,.060),(.034,.0095,.078),.006),box((0,-.036,.075),(.020,.014,.052),.004)),*[box((sg*.036,-.028,-.004),(.0065,.022,.020),.005) for sg in(1,-1)])),ACC,.35,.85)
    ad(H(U(*[cone((sg*.029,-.032,.050+.020*i),(sg*.028,-.013,.052+.020*i),.0058,.0016) for sg in(1,-1) for i in range(5)],*[cone((sg*.030,-.016,.060+.020*i),(sg*.029,-.034,.060+.020*i),.0055,.0016) for sg in(1,-1) for i in range(4)])),(.50,.51,.52),.3,.9,0,.0018,.3,1.4)
    ad(H(U(*[cyl((sg*.036,-.022,-.004),(sg*.046,-.022,-.004),.010,.001) for sg in(1,-1)])),SCURO,.4,.6)
    return s,np.array(ossa,F)
if __name__=='__main__':
    t=time.time();m,g=cane();build(m,{'m':17000},float(sys.argv[1]) if len(sys.argv)>1 else 1.,'cane_robot',giunti=g);print('cane_robot',round(time.time()-t),'s')

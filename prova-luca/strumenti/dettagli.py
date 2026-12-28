"""Dettagli della divisa e del giubbotto uguali per tutti gli operatori (28/12/2026): li chiama man.py. Il resto dell'equipaggiamento di ogni ruolo sta in ruoli.py e medici.py."""
import numpy as np
from sdf import *
from ossa import *
BLK=(.095,.095,.10);ORLO=(.50,.49,.45)
def piano(f): return S(f,A(-9,-9,-9),A(9,9,9))
def attorno(a,b,t,w):
    "base di chi porta qualcosa sull'arto: y lungo l'arto verso a, z in fuori verso w"
    y=norm(a-b);z=norm(np.asarray(w,F)-y*float(np.dot(w,y)));return np.stack([np.cross(y,z),y,z],1).astype(F),a+(b-a)*t
def divisa(ad,gear,nk,pel,shL,eL,wL,shR,eR,wR,hipL,kL,hipR,kR):
    # colletto alto, aperto davanti, con l'orlo
    ad.osso=misto(CHS,HEAD,lambda p:liscio(p[:,1],nk[1]+.02,nk[1]+.14)*.5)
    co=cone(nk+A(0,-.035,-.012),nk+A(0,.040,-.004),.110,.101)
    cl=lambda t0,t1,y0,y1:inter(piano(lambda p:np.maximum(np.maximum(co(p)-t1,t0-co(p)),np.maximum(y0-(p[...,1]-nk[1]),(p[...,1]-nk[1])-y1+.30*np.maximum(p[...,2]-nk[2]-.02,0)))),S(lambda p:.016-np.abs(p[...,0])+(p[...,2]<nk[2])*(-9.),nk-.14,nk+.14))
    if gear not in('pesante','cecchino','ombra'): ad(cl(-.004,.0045,-.03,.032),(.5,.5,.5),.92,0,1,.0032,.6,1.6);ad(cl(-.001,.0062,.026,.034),ORLO,.9,0,2,.0028,.2,1.4)
    # avambraccio sinistro: il tablet (chi comanda, chi esplora, chi costruisce) o l'orologio; destro: la fascia coi laccetti
    ad.osso=FL;SU=norm(A(0,.75,.62))
    R,c=attorno(eL,wL,.60,SU);P=lambda sd:xf(sd,R,c)
    if gear in('assalto','comandante','genio','esploratore','guastatore'):
        ad(P(box((0,0,.054),(.030,.046,.0085),.004)),(.13,.135,.14),.6,.1,0,.0024,.9,2.2);ad(P(box((0,.004,.0615),(.0235,.033,.0025),.001)),(.035,.045,.055),.1,.2,0,.0020,0,1.6)
        ad(P(U(*[box((x,y,.0645),(w,.0022,.0010),.0005) for x,y,w in((-.004,.026,.015),(-.008,.016,.010),(.002,.006,.017),(-.006,-.004,.012))])),(.55,.60,.62),.4,0,7,.0016,0,1.4);ad(P(box((0,-.037,.0625),(.012,.0035,.002),.001)),(.40,.40,.38),.5,h=.0018)
        ad(P(U(*[tor((0,y,.004),(0,1,0),.0475,.0055,(1,1,1)) for y in(-.032,.034)])),BLK,.9,0,2,.0028,.1,1.4)
    elif gear not in('cinofilo','ombra','pesante'):
        R,c=attorno(eL,wL,.80,SU);P=lambda sd:xf(sd,R,c);ad(P(tor((0,0,.0),(0,1,0),.0415,.0055)),BLK,.85,0,2,.0026,.1,1.4);ad(P(cyl((0,0,.040),(0,0,.053),.0175,.003)),(.17,.17,.175),.45,.5,0,.0020,.9,1.8);ad(P(cyl((0,0,.0525),(0,0,.0545),.0135,.0005)),(.62,.66,.60),.2,0,5,.0018,0)
    # tasche davanti dei pantaloni col coltello a clip, patta e passanti della cintura
    ad.osso=misto(PEL,TR,lambda p:np.full(len(p),.6,F))
    if gear!='pesante':
        for sg,h_,k_ in((1,hipL,kL),(-1,hipR,kR)):
            ad.osso=misto(PEL,TL if sg>0 else TR,lambda p:np.full(len(p),.65,F));u=norm(k_-h_)
            a=h_+A(sg*.030,-.012,.093);b=h_+A(sg*.078,-.092,.066);ad(cap(a,b,.0065),(.5,.5,.5),.92,0,1,.0032,.8,1.6)
            if sg<0: ad(U(box((a+b)/2+A(-.003,.010,.010),(.0045,.026,.0035),.0015,rot(0,-30,-28))),(.50,.50,.49),.35,.8,h=.0020,w=.9)
def gilet(ad,T,B,pl,fz,gear,PCH,FET):
    "orlo cucito tutto intorno alla piastra, fettuccia chiara, sgancio rapido, cavo, laccio arancio e stecca"
    ad.osso=CHS
    if gear=='pesante': return
    sag=lambda p,q:pl(np.stack([p[...,0]*q,(p[...,1]-.012)*q+.012,np.full(p.shape[:-1],fz,F)],-1))
    ad(T(S(lambda p:np.maximum(np.maximum(pl(p)-.0030,-sag(p,1.085)),.004-(p[...,2]-fz)),pl.lo-.004,pl.hi+.004)),tuple(min(.8,x*1.5+.03) for x in FET),.92,0,2,.0030,.4,1.8)
    # maniglia di sgancio
    ad(T(U(cap((-.020,.150,.150),(.020,.150,.150),.0055),box((0,.137,.148),(.013,.014,.004),.002))),(.62,.20,.05),.75,0,2,.0024,.3,1.4)
    # laccio emostatico in vista, di traverso in basso a sinistra: arancio, si riconosce anche da lontano
    ad(T(cap((.118,-.030,.150),(.118,-.110,.146),.0125)),(.115,.115,.12),.9,0,2,.0028,.2,1.3);ad(T(U(*[tor((.118,y,.148),(0,1,0),.0125,.0032) for y in(-.050,-.090)])),(.80,.34,.06),.7,0,0,.0024,.3,1.4)
def spalle(ad,a_,e_,sg,pan):
    "due galloni scuri cuciti sul pannello di squadra"
    ad.osso=AL if sg>0 else AR
    u=norm(e_-a_);o=norm(A(sg,.55,0)-u*float(np.dot(A(sg,.55,0),u)));s=np.cross(u,o);R=np.stack([s,-u,o],1).astype(F);P=lambda sd:xf(sd,R,a_);pp=pan;pan=S(lambda p:pp(p@R.T+a_),A(-.09,-.09,-.09),A(.09,.09,.09));v=lambda y0:piano(lambda p:np.maximum(np.abs(p[...,1]+.42*np.abs(p[...,0])-y0)-.0042,np.abs(p[...,0])-.034))
    ad(P(inter(inter(pan,v(.010)),piano(lambda p:.03-p[...,2]))),(.36,.36,.35),.9,0,2,.0024,.05,2.);ad(P(inter(inter(pan,v(-.008)),piano(lambda p:.03-p[...,2]))),(.36,.36,.35),.9,0,2,.0024,.05,2.)
def elmetto(ad,H,he,gear):
    "fascia catarifrangente dietro, viti, e il cavo del visore fino alla batteria"
    ad(H(inter(grow(he,.0030),piano(lambda p:np.maximum(np.abs(p[...,1]-.058-.10*p[...,2])-.0065,p[...,2]+.045)))),(.72,.74,.70),.6,0,2,.0026,.2,1.6)
    ad(H(U(*[cyl((sg*.098,.112,z),(sg*.106,.1145,z),.0045,.001) for sg in(1,-1) for z in(.030,)],*[cyl((sg*.07,.075,-.108),(sg*.074,.077,-.114),.0045,.001) for sg in(1,-1)])),(.55,.55,.54),.35,.8,h=.0018)
    if gear=='assalto': ad(H(chain([(.018,.128,.112),(.046,.150,.070),(.052,.166,.0),(.046,.155,-.070),(.030,.100,-.140)],.0036)),BLK,.7,h=.0022,imp=1.6)
def cinghie(ad,s,corpo,giri,col=BLK,t=.0065,seg=30):
    "fettucce attorno a un arto: giri=[(centro, asse, mezza larghezza)]. Anelli costruiti a mano sulla stoffa vera, pieghe comprese: ridotte come gli altri pezzi, cosi sottili, diventavano punte"
    Vs=[];Ts=[];o=0
    for c,u,hw in giri:
        c=np.asarray(c,F);R=basis(u,A(0,0,1) if abs(float(norm(u)[2]))<.8 else A(0,1,0));an=np.arange(seg)*2*np.pi/seg;d=(np.cos(an)[:,None]*R[:,0]+np.sin(an)[:,None]*R[:,1]).astype(F);rs=np.linspace(.015,.135,121,dtype=F);z=R[:,2]
        def raggio(q):   # l'ultimo punto dentro la stoffa andando in fuori, senza saltare sull'altro arto
            v=corpo(c+z*q+d[:,None]*rs[None,:,None]);f=np.argmax(v>0,1);r=rs[f];r=(np.roll(r,1)+2*r+np.roll(r,-1))/4;return np.maximum(r,(np.roll(r,1)+r+np.roll(r,-1))/3)
        ra,rm,rb=raggio(-hw),raggio(0.),raggio(hw);rm=np.maximum(rm,(ra+rb)/2)
        pro=[(-hw,ra-.004),(-hw,ra+t*.75),(-hw*.72,ra*.72+rm*.28+t),(0.,rm+t),(hw*.72,rb*.72+rm*.28+t),(hw,rb+t*.75),(hw,rb-.004)]
        V=np.concatenate([c+z*q+d*r[:,None] for q,r in pro]);T=[]
        for i in range(len(pro)-1):
            for j in range(seg): k=(j+1)%seg;T+=[(i*seg+j,i*seg+k,(i+1)*seg+j),(i*seg+k,(i+1)*seg+k,(i+1)*seg+j)]
        Vs.append(V);Ts.append(np.array(T,np.int32)+o);o+=len(V)
    V=np.concatenate(Vs).astype(F);T=np.concatenate(Ts);N=np.zeros_like(V);fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]])
    for k in range(3): np.add.at(N,T[:,k],fn)
    N/=ln(N)[:,None]+1e-12;ad(U(*[fascia(corpo,c,u,hw,t) for c,u,hw in giri]),col,.9,0,2,.003,.6);s[-1].lista=(V,T,N)

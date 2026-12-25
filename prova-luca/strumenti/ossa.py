"""Ossa degli operatori: a quale osso segue ogni pezzo, e come si piegano divisa e cinghie.
L'ordine delle ossa e dei giunti e lo stesso di operatori/scheletro.gd."""
from sdf import *
PEL,CHS,HEAD,ARMA,AL,FL,AR,FR,TL,SL,FTL,TR,SR,FTR,MANO_S,MANO_D,CARICA,SCORRE,CINGHIA=range(19)   # le mani, il caricatore, quello che scorre (carrello, otturatore, pompa) e l'attacco della cinghia
def liscio(x,a,b):
    t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def _seg(p,a,b):
    ab=b-a;h=np.clip(((p-a)@ab)/(ab@ab),0,1);return ln(p-a-h[...,None]*ab)
def _vuoto(p): return np.zeros((len(p),19),F)
def gambe(hipL,kL,anL,hipR,kR,anR):
    def f(p):
        w=_vuoto(p);lato=liscio(p[:,0],-.03,.03)
        for h,k,a,l,(t,s,ft) in((hipL,kL,anL,lato,(TL,SL,FTL)),(hipR,kR,anR,1-lato,(TR,SR,FTR))):
            u=norm(k-h);v=norm(a-k);c=liscio((p-h)@u,-.05,.10);g=liscio((p-k)@norm(u+v),-.055,.055);q=liscio((p-a)@v,-.10,-.02)
            w[:,PEL]+=l*(1-c);w[:,t]+=l*c*(1-g);w[:,s]+=l*c*g*(1-q);w[:,ft]+=l*c*g*q
        return w
    return f
def busto(pel,chs,shL,eL,wL,shR,eR,wR):
    def f(p):
        w=_vuoto(p);dt=ell(chs+A(0,-.03,-.003),(.165,.26,.115))(p);tot=0
        for s,e,k,(ua,fa) in((shL,eL,wL,(AL,FL)),(shR,eR,wR,(AR,FR))):
            u=norm(e-s);v=norm(k-e);d1=_seg(p,s,e)-.062;d2=_seg(p,e,k)-.048;b=liscio(dt-np.minimum(d1,d2),-.035,.045)
            b=np.maximum(b*liscio((p-s)@u+np.maximum(0,(p[:,0]-s[0])*np.sign(s[0])),-.05,.05),liscio(.03-d2,0,.03)*(dt>.03))
            lato=liscio(p[:,0]*np.sign(s[0]),-.35,-.20) if 0 else 1.
            g=liscio((p-e)@norm(u+v),-.05,.05);b=b*lato*(d1<np.minimum(_seg(p,shR,eR),_seg(p,eR,wR))-.0 if s is shL else 1.)
            b=np.minimum(b,1-tot);w[:,ua]+=b*(1-g);w[:,fa]+=b*g;tot=tot+b
        c=liscio(p[:,1],pel[1]+.0,pel[1]+.17);w[:,CHS]+=(1-tot)*c;w[:,PEL]+=(1-tot)*(1-c);return w
    return f
def misto(a,b,quanto):
    "fra due ossa, secondo quanto(p) da 0 a 1"
    def f(p):
        w=_vuoto(p);t=np.clip(quanto(p),0,1);w[:,a]+=1-t;w[:,b]+=t;return w
    return f
def quattro(bone,p):
    "i 4 ossi piu pesanti per vertice: indici e pesi"
    if not callable(bone):
        i=np.zeros((len(p),4),F);i[:,0]=bone;w=np.zeros((len(p),4),F);w[:,0]=1;return i,w
    w=bone(p);i=np.argsort(-w,1)[:,:4];w=np.take_along_axis(w,i,1);return i.astype(F),(w/np.maximum(w.sum(1,keepdims=True),1e-6)).astype(F)

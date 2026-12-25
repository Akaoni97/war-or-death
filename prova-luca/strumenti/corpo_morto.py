"""Il corpo dei morti della Sopravvivenza zombie: volto, mani, piedi, vestiti, ferite, capelli. Qui l'anatomia comune; chi sono sta in zombie.py e morti.py.
Stesse ossa degli operatori (ossa.py). La superficie la fa operatori/morto.gdshader: ogni vertice porta colore, tipo e quanto sangue ha addosso, il disegno del sangue sta nell'immagine."""
from man import *
OSSO=(.66,.59,.43);CARNE=(.40,.10,.085);GENGIVA=(.33,.10,.10);BUIO=(.045,.022,.020);NERO=(.055,.054,.058);FERRO=(.36,.37,.39);LEGA=(.55,.56,.58)
OSSA_=OSSO
def cresta(v): return (1-np.abs(np.sin(v)))**1.6*1.55-.50   # una piega di stoffa: cresta stretta, valle larga
def cadute(n,amp,ph,y0,y1):
    "pieghe che scendono attorno al corpo, da y0 (appena) a y1 (tutte)"
    def g(p):
        an=np.arctan2(p[...,0],p[...,2]+.02);v=an*n*.5+ph+1.9*noise(p*A(1,.30,1)+ph,5.);m=np.clip(.55+.9*noise(p*A(1,.25,1)+ph*2+3,4.5),.05,1.25);return amp*m*(.12+.88*np.clip((y0-p[...,1])/(y0-y1),0,1))*cresta(v)
    return g
def raggi(c,lato,amp,ph=0.,n=8,largo=.15):
    "pieghe che partono dall'ascella e si aprono verso il petto e il fianco"
    c=A(*c)
    def g(p): q=p-c;d=ln(q);a=np.arctan2(q[...,1],-q[...,0]*lato);return np.clip((c[1]+.075-p[...,1])/.05,0,1)*amp*np.exp(-((d-.075)/largo)**2)*np.clip(d/.04-.6,0,1)*cresta(a*n*.5+ph+1.3*noise(p+ph,9.))
    return g
def sfera(o,r,n=14,m=9,verso=None,apre=180.):
    "palla fatta di triangoli precisi; con verso e apre solo la calotta che guarda di la"
    o=A(*o);z=norm((0,0,1) if verso is None else verso);B=basis(z);th=np.radians(np.linspace(0,apre,m));V=[o+z*r];T=[]
    for t in th[1:]:
        for i in range(n): a=2*np.pi*i/n;V.append(o+r*(z*np.cos(t)+(B[:,0]*np.cos(a)+B[:,1]*np.sin(a))*np.sin(t)))
    for i in range(n): T.append((0,1+i,1+(i+1)%n))
    for k in range(m-2):
        for i in range(n): a,b=1+k*n+i,1+k*n+(i+1)%n;T+=[(a,a+n,b),(b,a+n,b+n)]
    return ell(o,(r,)*3),np.array(V,F),np.array(T,np.int32)
def scatola(c,h,R=None,punta=1.):
    "scatola di 12 triangoli; punta: quanto si stringe il lato y negativo"
    R=np.eye(3,dtype=F) if R is None else R;V=[];c=A(*c)
    for x in(-1,1):
        for y in(-1,1):
            for z in(-1,1): k=punta if y<0 else 1.;V.append(c+R@A(x*h[0]*k,y*h[1],z*h[2]*k))
    return box(c,h,.0002,R),np.array(V,F),np.array([(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)],np.int32)
def tubo(P,R,lati=5,chiusa=False,piatto=1.,su=(0,1,0)):
    "tubo di triangoli precisi lungo i punti P. R: raggio, uno per tutti o uno per punto. su: il verso schiacciato da piatto (uno o uno per punto)"
    P=[A(*p) for p in P];n=len(P);R=[R]*n if np.isscalar(R) else list(R);V=[];T=[];uno=np.ndim(su)==1
    for i in range(n):
        a,b=(P[i-1],P[(i+1)%n]) if chiusa else (P[max(i-1,0)],P[min(i+1,n-1)]);t=norm(b-a);u=A(*(su if uno else su[i]));u=u-t*float(u@t);u=norm(u) if np.linalg.norm(u)>1e-3 else norm(np.cross(t,(.3,.2,.9)));v=np.cross(u,t)
        for j in range(lati): g=2*np.pi*j/lati;V.append(P[i]+R[i]*(v*np.cos(g)+u*np.sin(g)*piatto))
    for i in range(n if chiusa else n-1):
        k=(i+1)%n
        for j in range(lati): a,b=i*lati+j,i*lati+(j+1)%lati;c,d=k*lati+j,k*lati+(j+1)%lati;T+=[(a,b,c),(b,d,c)]
    if not chiusa:
        V+=[P[0],P[-1]];m=n*lati
        for j in range(lati): T+=[(m,(j+1)%lati,j),(m+1,(n-1)*lati+j,(n-1)*lati+(j+1)%lati)]
    q=[cone(P[i],P[(i+1)%n],R[i],R[(i+1)%n]) for i in range(n if chiusa else n-1)];return U(*q),np.array(V,F),np.array(T,np.int32)
def gettone(c,d,r,t,lati=9,punta=1.): c=A(*c);d=norm(d);return tubo([c-d*t,c+d*t],[r,r*punta],lati,su=(.02,1,.03))   # bottone, borchia, tappo
def cerchio(c,d,r,n=14,sc=(1.,1.)): c=A(*c);B=basis(norm(d));return [c+B[:,0]*np.cos(g)*r*sc[0]+B[:,1]*np.sin(g)*r*sc[1] for g in np.arange(n)*2*np.pi/n]
def piastrina(sd,p,d,h,alto=0.,gira=0.):
    "scatola precisa appoggiata su sd: h = mezze misure (largo, alto, spesso)"
    q=posa(sd,p,d,alto);return scatola(q,h,basis(normale(sd,q))@rot(0,0,gira))
def foglio(P,t,chiuso=False):
    "lamina precisa: griglia di punti P (righe, colonne, 3) spessa t, con le due facce e il bordo. chiuso: le colonne fanno il giro"
    P=np.asarray(P,F);m,n=P.shape[:2];du=np.gradient(P,axis=0);dv=(np.roll(P,-1,1)-np.roll(P,1,1))/2 if chiuso else np.gradient(P,axis=1);N=np.cross(dv,du);N/=ln(N)[...,None]+1e-9;a=(P+N*t/2).reshape(-1,3);b=(P-N*t/2).reshape(-1,3);V=[a,b];K=[N.reshape(-1,3),-N.reshape(-1,3)];T=[];q=m*n;ix=lambda i,j:i*n+j%n
    for i in range(m-1):
        for j in range(n if chiuso else n-1): c,d,e,f=ix(i,j),ix(i,j+1),ix(i+1,j),ix(i+1,j+1);T+=[(c,d,e),(d,f,e),(q+c,q+e,q+d),(q+d,q+e,q+f)]
    o=2*q
    def bordo(I,fuori):
        nonlocal o
        for k in range(len(I)-1):
            x,y=I[k],I[k+1];w=norm(fuori[k]+fuori[k+1]);V.append(np.array([a[x],a[y],b[x],b[y]],F));K.append(np.tile(w,(4,1)));z=np.cross(a[y]-a[x],b[x]-a[x]);T.extend([(o,o+1,o+2),(o+1,o+3,o+2)] if z@w>0 else [(o,o+2,o+1),(o+1,o+2,o+3)]);o+=4
    giro=list(range(n))+([0] if chiuso else []);bordo([ix(0,j) for j in giro],[P[0,j]-P[1,j] for j in giro]);bordo([ix(m-1,j) for j in giro],[P[-1,j]-P[-2,j] for j in giro])
    if not chiuso: bordo([ix(i,0) for i in range(m)],[P[i,0]-P[i,1] for i in range(m)]);bordo([i*n+n-1 for i in range(m)],[P[i,-1]-P[i,-2] for i in range(m)])
    pu=P.reshape(-1,3)[::max(1,q//70)]
    def f(p): d=np.full(p.shape[:-1],9.,F);[np.minimum(d,((p-x)**2).sum(-1),out=d) for x in pu];return np.sqrt(d)-t/2
    return S(f,P.reshape(-1,3).min(0)-t,P.reshape(-1,3).max(0)+t),np.concatenate(V).astype(F),np.array(T,np.int32),np.concatenate(K).astype(F)
def strappo(c,r,fr=34.,amp=.013,ph=0.): return disp(ell(c,r),lambda p:amp*noise(p+ph,fr)+amp*.5*noise(p+ph,fr*2.3),amp*1.4)
def orlo(sd,y,amp=.03,fr=26.,ph=0.):
    "tela finita a brandelli all'altezza y"
    return S(lambda p:np.maximum(sd(p),(y+amp*noise(p*A(1,.15,1)+ph,fr)-p[...,1])*.8),sd.lo,sd.hi)
def attorno(sd,c,k):
    c=A(*c);return S(lambda p:sd((p-c)/k+c)*k,(sd.lo-c)*k+c,(sd.hi-c)*k+c)
def zona(f,lo=(-1,-1,-1),hi=(1,2,1)): return S(f,A(*lo),A(*hi))
def posa(sd,p,d,t=0.):
    "dal punto p verso d fino a toccare sd; t: quanto resta fuori"
    p=A(*p).copy();d=norm(d)
    for _ in range(70):
        x=float(sd(p[None])[0])
        if x<2e-4: break
        p=p+d*x*.85
    return p-d*t
def normale(sd,p,e=.004):
    p=np.asarray(p,F);return norm(np.array([float(sd((p+np.eye(3,dtype=F)[k]*e)[None])[0]-sd((p-np.eye(3,dtype=F)[k]*e)[None])[0]) for k in range(3)],F))
def nastro_su(sd,punti,d,w,t,alto=0.):
    "un nastro cucito sulla superficie di sd: i punti si appoggiano venendo dalla direzione -d"
    q=[posa(sd,p,d,alto) for p in punti];n=[normale(sd,x) for x in q];return strap(q,[norm(n[i]+n[i+1]) for i in range(len(q)-1)],w,t)
def cinghia(sd,pd,w,t,alto=0.,fitto=1):
    "come nastro_su, ma ogni punto ha la sua direzione: (punto, direzione). fitto: in quante parti si divide ogni tratto, per seguire le pieghe"
    if fitto>1: pd=[(A(*pd[i][0])*(1-t_)+A(*pd[i+1][0])*t_,norm(norm(pd[i][1])*(1-t_)+norm(pd[i+1][1])*t_)) for i in range(len(pd)-1) for t_ in np.arange(fitto)/fitto]+[pd[-1]]
    q=[posa(sd,p,d,alto) for p,d in pd];n=[normale(sd,x) for x in q];return strap(q,[norm(n[i]+n[i+1]) for i in range(len(q)-1)],w,t)
def piastra(sd,p,d,h,rd=.002,alto=0.,gira=0.):
    "una targhetta, una tasca, un bottone quadrato appoggiato su sd: h = mezze misure (largo, alto, spesso)"
    q=posa(sd,p,d,alto);n=normale(sd,q);return box(q,h,rd,basis(n)@rot(0,0,gira))
def bottone(sd,p,d,r=.0062,t=.0022): q=posa(sd,p,d);n=normale(sd,q);return cyl(q-n*t,q+n*t,r,.001)
def anello(c,u,w,r,t):
    "un anello di catena, lungo u e largo w"
    return tubo([c+u*np.cos(g)*r*1.25+w*np.sin(g)*r*.80 for g in np.arange(8)*2*np.pi/8],t,4,True,su=norm(np.cross(u,w)))
def anelli(a,b,passo,r,t):
    "catena: anelli alternati da a a b"
    a,b=A(*a),A(*b);d=norm(b-a);n=max(2,int(np.linalg.norm(b-a)/passo));u=norm(np.cross(d,(.31,.9,.2)));v=np.cross(d,u)
    return [tor(a+(b-a)*((i+.5)/n),u if i%2 else v,r,t) for i in range(n)]

class Morto:
    def __init__(s,sh=.180,shy=.150,ga=1.,gl=1.,hip=.095,tor=(1.,1.,1.),hd=(0,1.622,.030),hs=1.,gira=(4,0,9),mano=1.,bac=1.,br=(.295,.265),pelle=(.47,.50,.41),seme=1,apre=.055,collo=1.):
        s.s=[];s.fonti=[];s.tinte=[];s.buchi=[];s.tagli=[];s.bile=False;s.tipo=4;s.base_=pelle;s.osso=CHS;s.r=np.random.default_rng(seme);s.ga,s.gl,s.hs,s.mano,s.bac,s.tor,s.gc=ga,gl,hs,mano,bac,tor,collo
        s.pel=pel=A(0,.95,0);s.chs=chs=A(0,1.27,.01);s.nk=nk=A(0,1.47,.005);s.hd=A(*hd);s.T0=rot(*gira);s.gira=gira
        s.hipL,s.hipR=A(hip,.92,0),A(-hip,.92,0);lg=max(0.,gl-1)*.042;s.anL,s.anR=A(.165+lg,.105,.06),A(-.185-lg,.105,-.07)
        s.kL=ik(s.hipL,s.anL,.42,.415,(.25,0,1));s.kR=ik(s.hipR,s.anR,.42,.415,(-.35,0,1))
        s.shL,s.shR=chs+A(sh,shy,0),chs+A(-sh,shy,-.01);ap=sh+apre;s.wL,s.wR=chs+A(ap,-.13,.34),chs+A(-ap,-.13,.34)   # braccia in avanti, gomiti poco piegati
        s.eL=ik(s.shL,s.wL,*br,(.75,-1,-.1));s.eR=ik(s.shR,s.wR,*br,(-1,-.75,-.25));st=chs+A(-.125,.115,.115);G=basis(norm((.40,-.36,.84)),norm((-.12,1,0)))
        s.giunti=np.array([pel,A(0,1.03,0),nk,st,s.shL,s.eL,s.wL,s.shR,s.eR,s.wR,s.hipL,s.kL,s.anL,s.hipR,s.kR,s.anR,G[:,0],G[:,1],G[:,2]],F)
        s.pg=gambe(s.hipL,s.kL,s.anL,s.hipR,s.kR,s.anR);s.pb=busto(pel,chs,s.shL,s.eL,s.wL,s.shR,s.eR,s.wR);s.pn=misto(CHS,HEAD,lambda p:liscio(p[:,1],nk[1]-.02,nk[1]+.08))
        tx,ty,tz=tor;spa=.062*(ga*.6+.4)
        s.torace=U(ell(chs+A(0,.02,-.005),(.165*tx,.205*ty,.112*tz+.004)),ell(chs+A(0,-.17,0),(.142*tx,.16,.106*tz)),cone(s.shL+A(-.05,.01,0),s.shR+A(.05,.01,0),spa,spa),ell(nk+A(0,-.03,-.02),(.085*tx,.055,.066*tz)),k=.05)
        s.bacino=ell(pel+A(0,-.005,-.012),(.156*bac,.112,.119*bac))
    # --- colore, sangue
    def ad(s,sd,c,r=.8,m=0.,k=0,h=.004,w=.35,imp=1.,osso=None,sangue=1.,bile=None):
        k=s.tipo if k==4 else k;x=Sh(sd,c,r,m,k+(20 if (s.bile if bile is None else bile) else 0),h,w,imp);x.bone=s.osso if osso is None else osso
        if sangue>0: x.sangue=lambda p,q=sangue:q*s.quanto(p)
        if k in(2,4,9,10,11,12,13,14,15): x.vivo=.25   # corpo e stoffa sono morbidi: niente faccette
        s.s.append(x);return sd
    def ad_pezzi(s,forme,c,T=None,**k):
        "forme gia fatte di triangoli (sfera, scatola): precise anche se piccole. T: portale al loro posto"
        V=[];I=[];n=0;K=None
        for f in forme: V.append(f[1]);I.append(f[2]+n);n+=len(f[1])
        if any(len(f)>3 for f in forme): e=.0015;K=[f[3] if len(f)>3 else np.stack([f[0](f[1]+np.eye(3,dtype=F)[k]*e)-f[0](f[1]-np.eye(3,dtype=F)[k]*e) for k in range(3)],1) for f in forme];K=np.concatenate(K);K=(K/(ln(K)[:,None]+1e-9)).astype(F)
        V=np.concatenate(V);sd=U(*[f[0] for f in forme]);sd_=sd if T is None else T(sd);s.ad(sd_,c,**k);s.s[-1].lista_=V;s.s[-1].lista=((V if T is None else s.in_testa(V)).astype(F),np.concatenate(I))+(() if K is None else ((K if T is None else K@s.T0.T).astype(F),));return sd_
    def sporca(s,c,r,f=.8,cola=1.9): s.fonti.append((A(*c),A(*r),f,cola))   # sangue attorno a c, che scende
    def quanto(s,p):
        m=np.zeros(len(p),F)
        for c,r,f,cola in s.fonti: d=(p-c)/r;d[:,1]=np.where(d[:,1]<0,d[:,1]/cola,d[:,1]);m=np.maximum(m,f*liscio(1.45-ln(d),0,1.1))
        return m
    def tinta(s,c,r,col,q=.6): s.tinte.append((A(*c),A(*r),col,q))
    def pelle(s,p):
        c=np.tile(np.array(s.base_,F),(len(p),1))
        for o,r,col,q in s.tinte: k=(q*liscio(1.35-ln((p-o)/r),0,1))[:,None];c=c*(1-k)+np.array(col,F)*k
        for f in s.buchi: k=f(p)[:,None];c=c*(1-k)+np.array(BUIO,F)*k
        return c
    # --- testa. Misure dal centro della testa: occhi a y .013, bocca a y -.050, +z avanti
    def H(s,sd): return xf(grande(sd,1.05*s.hs),s.T0,s.hd)
    def in_testa(s,v): return (np.asarray(v,F)*1.05*s.hs)@s.T0.T+s.hd
    def testa(s,lar=1.,mas=1.,giu=.018,storta=0.,naso=1.,zig=1.,scavo=1.,orecchie=(1,1),iride=(.36,.37,.33),bulbo=(.47,.42,.33),occhi=(1,1),palpebre=(16,20),guance=0.,guancia_rotta=0,denti=OSSO,cranio_rotto=None,ghigno=0.,imp=2.3,rughe=1.,bava=False,via=0.,lingua=False,rosso=.85):
        H=s.H;g=giu;J=A(storta,-g,-g*.28);due=(1,-1);s.giu=g;s.storta=storta;s.lar=lar;s.mas=mas
        s.calotta=U(ell((0,.040,-.014),(.0765*lar,.0925,.0975)),ell((0,.044,.026),(.0660*lar,.066,.0635)),k=.03)
        naso_=U(cone((0,.022,.0885),(0,-.009,.1075),.0060,.0088),ell((0,-.0120,.1065),(.0092,.0082,.0084)),*[ell((x*.0088,-.0145,.0985),(.0062,.0060,.0080)) for x in due],k=.006)
        cer=[A(x*.066*mas,-.006,-.006) for x in due];ang=[A(x*.0535*mas,-.050,.008)+J*.55 for x in due];men=[A(x*.015*mas,-.0805,.0640)+J for x in due]
        mandibola=U(*[cap(cer[i],ang[i],.0135) for i in(0,1)],*[cone(ang[i],men[i],.0135,.0125) for i in(0,1)],ell(A(0,-.0815,.0635)+J,(.0235*mas,.0155,.0185)),ell(A(0,-.066,.030)+J*.8,(.040*mas,.016,.040)),k=.012)
        gu=[ell((x*(.045+.006*guance)*lar,-.036-g*.42,.034),(.017+.017*guance,.034+g*.42,.031+.008*guance)) for x in due]
        te=U(s.calotta,ell((0,-.022,.034),(.0470*lar,.044,.0555)),*[cap((x*.007,.0345,.0920),(x*.050*lar,.0350,.0660),.0085) for x in due],*[cap((x*.027,-.0085,.0815),(x*.064*lar,.001,.034),.0112*zig) for x in due],*gu,ell((storta*.4,-.047-g*.46,.056),(.0400*(lar*.5+.5),.0330+g*.55,.0350)),k=.017)
        te=U(te,mandibola,k=.011);te=U(te,naso_,k=.007)
        te=cut(te,*[ell((x*.077*lar,.040,.043),(.0150,.034,.032)) for x in due],k=.022)
        if scavo>0: te=cut(te,*[ell((x*(.0665-.004*scavo)*lar,-.036-g*.35,.048),(.0150,.021+g*.3,.024)) for x in due],k=.018)
        occ=[A(x*.0310,.0125,.0765) for x in due];te=cut(te,*[ell(o+A(0,.0005,.0165),(.0195,.0140,.0215)) for o in occ],k=.010)
        te=cut(te,*[cap((x*.0145,-.0150,.0995),(x*.0320,-.0440-g*.3,.0820),.0008) for x in due],k=.0050)   # la piega dal naso alla bocca
        def palp(o,su,giu_):   # palpebre: una palla attorno all'occhio, aperta fra due piani che si toccano agli angoli
            a,b=np.radians(su),np.radians(giu_)
            def f(p): q=p-o;return np.maximum(ln(q)-.0156,np.minimum(q[...,2]*np.sin(a)-q[...,1]*np.cos(a),q[...,1]*np.cos(b)+q[...,2]*np.sin(b)))
            return S(f,o-.017,o+.017)
        te=U(te,*[palp(o,*palpebre) for i,o in enumerate(occ) if occhi[i]],k=.0035)
        su_,giu__=-.0385+.004*ghigno,-.0600-g*1.02;bo=A(storta*.5,(su_+giu__)/2,.0920);rx,ry=.0245+.004*ghigno,(su_-giu__)/2;la=[]
        def orl(a,q=1.): c_,s_=np.cos(a),np.sin(a);x_=rx*q*np.sign(c_)*abs(c_)**.80;return A(bo[0]+x_+(storta*.5 if s_<0 else 0),bo[1]+ry*q*np.sign(s_)*abs(s_)**.72,.0905-8.5*x_*x_-(g*.30*abs(s_) if s_<0 else -.0008))
        for i in range(30):
            a0,a1=2*np.pi*i/30,2*np.pi*(i+1)/30;su=np.sin(a0)>0;la.append(cap(orl(a0,1.05),orl(a1,1.05),.0024 if su else .0034))
        te=U(te,*la,k=.0060);te=cut(te,U(*[cap(orl(a,.80)-A(0,0,.030),orl(a,.80)+A(0,0,.030),ry*.24) for a in np.arange(0,6.28,.42)],ell(bo,(rx*.84,ry*.88,.050)),k=.004),k=.0025);s.labbra=[orl(a) for a in np.arange(0,6.28,.7)]
        s.buchi.append(lambda p,R=s.T0,o=s.hd,k=1.05*s.hs:(lambda q:liscio(1.06-np.sqrt(((q[:,0]-bo[0])/rx)**2+((q[:,1]-bo[1])/ry)**2),0,.10)*liscio(.0850-8.5*(q[:,0]-bo[0])**2-g*.30*(q[:,1]<bo[1])-q[:,2],0,.004))((p-o)@R/k))
        if guancia_rotta: x=guancia_rotta;ro=strappo((x*.0400,-.0440-g*.4,.0640),(.0190,.0130+g*.40,.0250),60.,.004);te=cut(te,ro,k=.002)
        if naso<.5: te=cut(te,strappo((0,-.0085,.1090),(.0125,.0150,.0150),70.,.0035),*[ell((x*.0040,-.0100,.0910),(.0034,.0075,.0110)) for x in due],k=.002)
        else: te=cut(te,*[ell((x*.0050,-.0205,.1030),(.0032,.0036,.0052)) for x in due],k=.002)
        if via>0: te=cut(te,strappo((-.045,-.045-g*.5,.070),(.030*via,.030*via,.040),55.,.006),k=.002)
        if cranio_rotto is not None: c_,r_=cranio_rotto;tg=strappo(c_,r_,40.,.007);te=cut(te,tg,k=.002);s.ad(H(inter(grow(s.calotta,-.0045),attorno(tg,c_,1.15))),OSSO,.55,0,0,.0024,.4,1.6,HEAD,.75);s.sporca(s.in_testa(c_),A(*r_)*1.25,.75,1.5)
        te=disp(te,lambda p:(.0012*noise(p,60.)+.0014*rughe*np.sin(p[...,1]*300+2*np.sin(p[...,0]*60)+2.5*noise(p,20.))*np.exp(-((p[...,1]-.062)/.020)**2)*(p[...,2]>.04)),.004);s.pelle_testa=te;s.osso=HEAD
        s.ad(H(te),s.pelle,.55,0,4,.0023,.1,imp)
        for i,o in enumerate(occ):
            x=due[i];s.tinta(s.in_testa(o+A(0,-.002,.012)),A(.0225,.0170,.020),(.17,.105,.115),.80)
            if not occhi[i]: s.ad(H(ell(o+A(0,0,.002),(.0130,.0120,.0120))),(.12,.03,.028),.3,0,9,.0022,0,1.4);s.sporca(s.in_testa(o+A(0,-.004,.012)),(.018,.015,.022),.85,3.0);continue
            gu_=A(.05*x+storta*2,-.05,1.);[s.ad_pezzi([sfera(o,r_,14,m_,gu_,ap_)],c_,H,r=.2,k=7,w=w_,h=.002,sangue=0) for r_,m_,ap_,c_,w_ in((.0126,8,120.,bulbo,0.),(.0129,4,33.,iride,.9),(.01305,3,8.,(.035,.03,.03),0.))]
        # dentro la bocca: buio, gengive e denti lungo l'arcata; quelle di sotto scendono con la mandibola
        s.tinta(s.in_testa(bo+A(0,0,-.040)),(rx+.012,ry+.012,.030),BUIO,.97);arc=lambda th,y,z0,o:A(.0232*np.sin(th),y,z0+.0272*np.cos(th))+o;sotto=J*A(1,1,1)
        for su,y,z0,o in((1,su_+.0015,.0600,A(0,0,0)),(0,giu__-.0010+g,.0580,sotto)):
            est=(1.18,1.45)[1] if guancia_rotta else 1.18;ths=np.arange(-est,est+.01,.262);pts=[arc(t,y+(.0040 if su else -.0040),z0-.0015,o) for t in ths];s.ad(H(chain(pts,.0044)),GENGIVA,.3,0,9,.0018,0,1.6);s.s[-1].ombra=.45;de=[]
            for t in ths:
                if s.r.uniform()<.10: continue
                L=.0062*(1.15 if abs(t)<.14 else 1.)*s.r.uniform(.86,1.16);R=rot(s.r.uniform(-6,6),np.degrees(t),s.r.uniform(-7,7));de.append(scatola(arc(t,y-(L*.62 if su else -L*.62),z0+.0008,o),(.0030,L*.74,.0022),R if su else R@rot(180),.80))
            s.ad_pezzi(de,denti,H,r=.42,k=0,h=.0013,w=.25,sangue=.35);s.s[-1].ombra=.72
        s.ad(H(ell(A(.003,-.0640,.066)+J*.85,(.0125,.0055,.026))),(.25,.085,.085),.3,0,9,.0020,0,1.);s.s[-1].ombra=.35
        if lingua: s.ad(H(U(cone(A(.004,-.064,.080)+J*.85,A(.010,-.074,.106)+J,.0100,.0092),cone(A(.010,-.074,.106)+J,A(.014,-.108,.112)+J,.0092,.0050),k=.006)),(.30,.10,.11),.25,0,9,.0020,0,1.6)
        for x in s.labbra: s.tinta(s.in_testa(x),(.0085,.0070,.012),tuple(np.array(s.base_)*(.58,.33,.36)),.75)
        for i,x in enumerate(due):
            if orecchie[i]:
                c=A(x*.0765*lar,.003,-.010);Re=rot(0,x*-16,x*-5);ore=xf(U(tor((0,0,0),(1,0,0),.0128,.0032,(1,1.45,.95)),ell((0,-.001,.002),(.0036,.0150,.0095)),ell((0,-.0195,.0055),(.0042,.0070,.0055)),k=.004),Re,c+A(x*.0055,0,0));s.ad(H(ore),s.pelle,.55,0,4,.0020,0,1.6);s.tinta(s.in_testa(c+A(x*.006,0,0)),(.014,.024,.018),(.36,.22,.22),.45)
            else: s.sporca(s.in_testa((x*.076*lar,.0,-.008)),(.016,.022,.020),.85,2.6)
        s.sporca(s.in_testa(bo+A(0,-.012,-.006)),A(.030,.024+g*.4,.040)*s.hs,rosso,2.4);s.tinta(s.in_testa((0,-.012,.108)),(.012,.012,.010),(.30,.17,.17),.55);s.tinta(s.in_testa((0,.10,-.01)),(.07,.03,.07),tuple(np.array(s.base_)*.86),.5)
        s.bocca=s.in_testa(bo+A(0,0,.004))
    def collo(s,morso=0,gola=None,imp=1.2):
        nk,g=s.nk,s.gc;a=nk+A(0,-.05,-.012);b=s.hd+A(0,-.070*s.hs,-.018);co=U(cone(a,b,.059*g,.049*g),*[cone(nk+A(x*.018*g,-.036,.044*g),b+A(x*.040*g,.022,.004),.0095,.0110) for x in(1,-1)],cap(nk+A(0,-.02,.046*g),b+A(0,-.012,.038*g),.0125),k=.013)
        if gola is not None: co=U(co,gola,k=.02)
        co=disp(co,lambda p:.0014*noise(p,50.)+.0011*np.sin(p[...,1]*190+2*noise(p,16.)),.004);s.osso=s.pn
        if morso: c=nk+A(morso*.050*g,.030,.018);t=strappo(c,(.026,.032,.032),50.,.007);s.ad(inter(grow(co,-.007),attorno(t,c,1.3)),CARNE,.3,0,9,.0028,0,1.4);co=cut(co,t,k=.003);s.sporca(c,(.040,.034,.045),.95,3.2)
        s.ad(U(co,inter(s.torace,ell(nk+A(0,-.045,.010),(.118,.085,.115))),k=.012),s.pelle,.6,0,4,.0034,.1,imp*1.15);return co
    # --- capelli e peli
    def chioma(s,limite,col,alto=.0075,buchi=.55,imp=1.7,fr=1.,ciuffi=0,lungo=(.012,.030)):
        "capelli corti: la forma del cranio appena piu gonfia, con chiazze dove sono caduti, piu qualche ciuffo che sporge. limite(p) < 0 dove ci sono"
        def f(p):
            an=np.arctan2(p[...,0],-(p[...,2]+.012));cio=.0013*np.sin(an*34*fr+5*noise(p,22.))+.0022*noise(p*A(1,.45,1),55.);return np.maximum(s.calotta(p)-alto-cio,np.maximum(limite(p)+.010*noise(p,38.),(noise(p+7.,15.)-buchi)*.03))
        s.osso=HEAD;s.ad(s.H(S(f,s.calotta.lo-.02,s.calotta.hi+.02)),col,.6,0,10,.0026,.1,imp,sangue=.8)
        if ciuffi: s.ciuffi(ciuffi,col,lungo,lambda p:np.maximum(limite(p)+.004,(noise(p+7.,15.)-buchi)*.03+.002),alto)
    def ciuffi(s,n,col,lungo,dove,alto=.006,seme=5,grosso=.0082,stacca=.006,ordine=.40):
        "ciuffi che seguono la testa, dalla cima verso il basso, con le punte che si staccano appena"
        r_=np.random.default_rng(seme);C=A(0,.040,-.014);cima=A(.010,.135,-.030);o=[];g=0
        while len(o)<n and g<n*30:
            g+=1;d=norm(A(*r_.normal(size=3))+A(0,.45,0));p=posa(s.calotta,C+d*.3,-d)
            if float(dove(p[None])[0])>0: continue
            v=norm(p-cima)*.9+A(0,-.45,0)+A(*r_.normal(size=3))*ordine;v=norm(v-d*float(v@d));L=r_.uniform(*lungo);P=[];SU=[]
            for t,a in ((-.25,.35),(.15,1.05),(.55,1.15),(1.,1.)):
                x=p+v*L*t;u=norm(x-C);P.append(posa(s.calotta,C+u*.3,-u,alto*a+(r_.uniform(.2,1.)*stacca if t==1. else 0.)));SU.append(u)
            g_=grosso*r_.uniform(.7,1.2);o.append(tubo(P,[g_*.8,g_,g_*.72,.0008],4,piatto=.42,su=SU))
        s.ad_pezzi(o,col,s.H,r=.6,k=10,h=.002,w=.1,sangue=.6)
    def ciocche(s,n,col,lung=(.10,.20),davanti=.55,seme=4,volume=1.,imp=1.5,grosse=1.,riga=0.,limite=None,rade=.10,mosse=1.,tirate=18):
        "capelli lunghi e sporchi: la calotta liscia e le ciocche, che seguono il cranio e poi cadono. davanti: quanto resta libera la faccia (in radianti)"
        r_=np.random.default_rng(seme);C=A(0,.040,-.014);o=[];q=volume;lim=limite or (lambda p:np.where(p[...,2]>.018,.074-p[...,1]+.30*(p[...,2]-.05),np.where(p[...,2]>-.02,.020-p[...,1]+1.6*(p[...,2]+.02),-.034-p[...,1])))
        for i in range(n):
            an=(i+r_.uniform(.1,.9))/n*2*np.pi-np.pi;L=r_.uniform(*lung)
            if abs(an)<davanti:
                if r_.uniform()>rade: continue
                L*=.75
            e0=r_.uniform(48,86);basso=-8. if abs(an)>1.1 else 22.;rad=[];P=[];SU=[]
            for t in (0.,.34,.68,1.):
                e=np.radians(e0+(basso-e0)*t);d=norm(A(np.sin(an)*np.cos(e)+riga*(1-t)*8,np.sin(e),np.cos(an)*np.cos(e)));p=posa(s.calotta,C+d*.3,-d,(.0085+.004*r_.uniform())*q);P.append(p);SU.append(d)
            f=A(np.sin(an),0,np.cos(an));dr=A(r_.uniform(-.10,.10),0,r_.uniform(-.08,.10))*mosse;u=P[-1]
            for k in range(3): u=u+(A(0,-1,0)+f*(.16-.13*k)+dr*(k+1)*.6)*L/3;P.append(u);SU.append(f)
            g=.0098*grosse*r_.uniform(.75,1.15);o.append(tubo(P,[g*.8,g,g*1.05,g,g*.92,g*.62,.0010],4,piatto=.42,su=SU))
        for i in range(tirate):   # dalla riga in mezzo alla fronte, di lato fino alla tempia, poi giu accanto al viso
            x=1 if i%2 else -1;z0=.074-.055*(i//2)/max(1,tirate//2)+r_.uniform(-.004,.004);az=x*(davanti+.30+.55*(i//2)/max(1,tirate//2)+r_.uniform(-.06,.06));P=[];SU=[];a=norm(posa(s.calotta,A(riga+x*.003,.3,z0),(0,-1,0))-C);b=norm(A(np.sin(az),.12,np.cos(az)))
            for t in (0.,.33,.66,1.): d=norm(a*(1-t)+b*t);P.append(posa(s.calotta,C+d*.3,-d,(.0095+.003*r_.uniform())*q));SU.append(d)
            f=A(np.sin(az),0,np.cos(az));L=r_.uniform(*lung);u=P[-1];dr=A(r_.uniform(-.06,.06),0,r_.uniform(-.04,.08))*mosse
            for k in range(3): u=u+(A(0,-1,0)+f*(.12-.12*k)+dr*(k+1)*.6)*L/3;P.append(u);SU.append(f)
            g=.0098*grosse*r_.uniform(.85,1.2);o.append(tubo(P,[g*.7,g,g*1.05,g,g*.92,g*.62,.0010],4,piatto=.42,su=SU))
        s.osso=HEAD;s.ad(s.H(S(lambda p:np.maximum(s.calotta(p)-.0085*q-.0020*noise(p*A(1,.45,1),50.),lim(p)+.006*noise(p,40.)),s.calotta.lo-.02,s.calotta.hi+.02)),col,.55,0,10,.0030,.1,imp,sangue=.7);s.ad_pezzi(o,col,s.H,r=.55,k=10,h=.003,w=.1,sangue=.8)
    def barba(s,col,lunga=.0055,imp=1.4):
        "barba corta sulla mascella, basette e baffi; la bocca resta libera"
        g=s.giu;by=-.0495-g*.5;ry=.0110+g*.51
        def f(p):
            x,y,z=p[...,0],p[...,1],p[...,2];ax=np.abs(x);e=np.sqrt((x/.0250)**2+((y-by)/(ry+.0015))**2);baffi=np.maximum((np.sqrt((x/.0360)**2+((y-by)/(ry+.0150))**2)-1)*.030,-(z-.05));mento=np.maximum(y+.050+g*.25-.9*np.maximum(0,ax-.036)-.35*np.maximum(0,.02-z),.004-z*1.);base=np.maximum(y-.018,np.maximum(z-.030,-.012-z));qui=np.minimum(np.minimum(baffi,mento),np.maximum(base,.052-ax))
            return np.maximum(s.pelle_testa(p)-lunga*(.75+.5*noise(p*A(1,.4,1),95.))-.6*lunga*np.clip(-(y+.075+g*.8)/.02,0,1),np.maximum(qui+.004*noise(p,60.),(1.10-e)*.020))
        s.osso=HEAD;s.ad(s.H(S(f,s.pelle_testa.lo-.02,s.pelle_testa.hi+.02)),col,.7,0,10,.0022,.1,imp)
    # --- braccia, mani, piedi
    def braccio(s,l,g=None):
        a,e,w=(s.shL,s.eL,s.wL) if l>0 else (s.shR,s.eR,s.wR);g=s.ga if g is None else g;d=norm(w-e);la=norm(np.cross(d,(0,1,.2)));m=g*.5+.5
        av=U(cone(e+la*.012*g,w+la*.013*m,.030*g,.0150*m),cone(e-la*.012*g,w-la*.013*m,.030*g,.0150*m),ell(e*.74+w*.26,(.043*g,.046*g,.043*g)),k=.018)
        return U(ell(a,A(.070,.068,.070)*g),cone(a,e,.053*g,.041*g),ell(a*.55+e*.45,(.054*g,.060*g,.054*g)),ell(e-norm(a+w-2*e)*.010,(.034*g,)*3),av,k=.028)
    def braccia(s,quali=(1,-1),imp=1.1,g=None,fonde=.0):
        s.osso=s.pb;sd=U(*[s.braccio(l,g) for l in quali]);sd=disp(sd,lambda p:.0018*noise(p,42.)+.0012*np.sin(p[...,1]*120+noise(p,18.)*5)+fonde*np.maximum(0,noise(p,16.)-.25)*2,.004+fonde);s.nude=sd;s.ad(sd,s.pelle,.62,0,4,.0038,.1,imp)
        for l in quali: e=s.eL if l>0 else s.eR;s.tinta(e,(.05,.05,.05),tuple(np.array(s.base_)*(.74,.60,.62)),.55)
    def mani(s,l,quanto_=.75,imp=1.7,unghie=(.085,.060,.045),chiude=1.,guanto=None):
        "mano a uncino, con nocche, tendini e unghie rotte; ogni dito a modo suo"
        w,e=(s.wL,s.eL) if l>0 else (s.wR,s.eR);d=norm(w-e);up=A(0,1,.2);bk=norm(up-d*np.dot(up,d));sd_=np.cross(d,bk)*l;c=w+d*.040;R=np.stack([sd_,bk,np.cross(sd_,bk)],1);q=1.06;o=[ell(c+d*.004,A(.0385,.0150,.0450)*q,) if 0 else xf(ell((0,0,0),A(.0385,.0145,.0450)*q),R,c),cone(w-d*.010,w+d*.022,.0235,.0225)];un=[]
        def gira(v,a): a=np.radians(a);return v*np.cos(a)-bk*np.sin(a)   # piega verso il palmo
        for i in range(4):
            k=i-1.5;lu=(.93,1.06,1.0,.80)[i]*q;K=c+d*(.041-.003*k*k)+sd_*k*.0198*q+bk*(.004-.0018*k*k);v=norm(d+sd_*k*.13+A(*s.r.uniform(-.06,.06,3)));f0=s.r.uniform(-16,14);f1=f0+s.r.uniform(34,62)*chiude;f2=f1+s.r.uniform(26,46)*chiude
            p1=K+gira(v,f0)*.043*lu;p2=p1+gira(v,f1)*.029*lu;p3=p2+gira(v,f2)*.021*lu;o+=[cap(w+d*.012+sd_*k*.009+bk*.012,K+bk*.004,.0058),ell(K,(.0108,)*3),cone(K,p1,.0096,.0084),ell(p1,(.0096,)*3),cone(p1,p2,.0084,.0074),ell(p2,(.0084,)*3),cone(p2,p3,.0076,.0060)];x=gira(v,f2);nb=norm(bk*np.cos(np.radians(f2))+v*np.sin(np.radians(f2)));nb=norm(nb-x*np.dot(nb,x));un.append(xf(ell((0,0,0),(.0058,.0022,.0098)),np.stack([np.cross(nb,x),nb,x],1),p3+x*.0035+nb*.0042))
        t0=c-d*.020+sd_*.030;t1=t0+norm(d*.55+sd_*.75-bk*.25)*.040;t2=t1+norm(d*.90+sd_*.25-bk*.45)*.030;o+=[cone(t0,t1,.0145,.0112),ell(t1,(.0118,)*3),cone(t1,t2,.0108,.0078)];x=norm(t2-t1);un.append(xf(ell((0,0,0),(.0066,.0024,.0100)),np.stack([norm(np.cross(bk,x)),norm(np.cross(x,np.cross(bk,x))),x],1),t2+x*.002+bk*.006))
        m=attorno(U(*o,k=.0065),w,s.mano);s.osso=FL if l>0 else FR;s.ad(m,s.pelle if guanto is None else guanto,.6 if guanto is None else .85,0,4 if guanto is None else 2,.0024,.1,imp);s.tinta(c+d*.075,(.045,.040,.045),tuple(np.array(s.base_)*(.52,.40,.44)),.75)
        if guanto is None: s.ad(attorno(U(*un),w,s.mano),unghie,.35,0,0,.0017,.2,2.4)
        s.sporca(c+d*.060,A(.062,.050,.062)*s.mano,quanto_,1.2);return m
    def base(s,l,g=1.):
        "la terna del piede: P porta dal sistema del piede (y=0 il pavimento, z avanti) al corpo; st: la direzione della tibia, vista da li"
        a,k=(s.anL,s.kL) if l>0 else (s.anR,s.kR);R=basis(norm((.18*l,0,1)));return (lambda sd:xf(grande(sd,g),R,a-A(0,.105,0))),(norm(k-a)@R),R,a-A(0,.105,0)
    def piede(s,l,imp=1.25,dita=True):
        P,st,R,o=s.base(l);s.osso=FTL if l>0 else FTR;di=[(-.029,.0105,.150),(-.0125,.0084,.158),(.0015,.0082,.160),(.0150,.0088,.158),(.0325,.0128,.156)];an=A(0,.075,-.004)
        q=U(ell((0,.032,-.020),(.0300,.032,.038)),cone((0,.050,.0),(0,.046,.050),.034,.030),cone((0,.044,.045),(0,.026,.108),.029,.0215),ell((0,.022,.104),(.0430,.0185,.036)),cone(an,an+st*.05,.0305,.0290),*[ell(an+A(x,-.004,.0),(.0115,)*3) for x in(.029,-.029)],k=.018)
        if dita: q=U(q,*[cone((x*-l*.92,.0145,.118),(x*-l,r_*.95,z),r_*1.02,r_) for x,r_,z in di],k=.005)
        q=disp(S(lambda p,q_=q:np.maximum(q_(p),.0015-p[...,1]),q.lo,q.hi),lambda p:.0011*noise(p,60.),.002);s.ad(P(q),s.pelle,.65,0,4,.0030,.1,imp);s.tinta(o+R@A(0,.02,.130),(.050,.030,.045),tuple(np.array(s.base_)*(.55,.42,.46)),.6)
        if dita: s.ad_pezzi([sfera(o+R@A(x*-l,r_*1.35,z+r_*.62),r_*.62,8,4,R@A(0,.75,.66),88.) for x,r_,z in di],(.13,.095,.065),r=.4,k=0,h=.002,w=.2)
    def scarpa(s,l,col,suola=(.05,.05,.05),tipo='classica',g=1.,imp=1.15):
        P,st,R,o=s.base(l,g);s.osso=FTL if l>0 else FTR;alt={'classica':.105,'ginnastica':.115,'lavoro':.185,'pantofola':.0,'ballerina':.0}[tipo];lav=tipo=='lavoro';bassa=alt==0;an=A(0,.062,-.004)
        fo=U(ell((0,.040,.122),(.0415,.036 if lav else .031,.056)),cone((0,.052,.010),(0,.042,.110),.0385,.0360 if lav else .0330),ell((0,.045,-.014),(.0360,.045,.044)),*([] if bassa else [cone(an,an+st*(alt-.062)/max(st[1],.5),.0400,.0470 if lav else .0400)]),k=.028);al=.024 if lav else .021 if tipo=='ginnastica' else .013
        if bassa: s.piede(l,dita=False);s.osso=FTL if l>0 else FTR;fo=cut(fo,U(ell((0,.092,.018),(.0330,.055,.080)),ell((0,.085,-.030),(.033,.045,.030)) if tipo=='ballerina' else ell((0,.085,-.040),(.045,.060,.060)),k=.01),k=.004)
        s.ad(P(S(lambda p:np.maximum(fo(p),al*.6-p[...,1]),fo.lo,fo.hi)),col,.55,0,2 if tipo in('pantofola','ginnastica') else 0,.0030,.45,imp,sangue=.7)
        orma=lambda q,y0,y1,f_=fo:S(lambda p:np.maximum(f_(p*A(1,0,1)+A(0,.034,0))-q,np.abs(p[...,1]-(y0+y1)/2)-(y1-y0)/2),A(fo.lo[0]-.01,y0-.002,fo.lo[2]-.01),A(fo.hi[0]+.01,y1+.002,fo.hi[2]+.01))   # la suola ha la forma della scarpa
        if bassa: ub=U(ell((0,.040,.122),(.0415,.031,.056)),cone((0,.052,.010),(0,.042,.110),.0385,.0330),ell((0,.045,-.014),(.0360,.045,.044)),k=.028);su=orma(.0012,0.,al,ub)
        else: su=orma(.0042 if lav else .0030,0.,al)
        if lav: su=cut(su,*[box((0,.0,z),(.06,.008,.0035),.001) for z in np.arange(-.05,.18,.019)])
        s.ad(P(su),suola,.9,0,0,.0028,.3,.8,sangue=.6);L=[]
        if tipo in('lavoro','ginnastica'):
            for i in range(4 if tipo=='ginnastica' else 6):
                z=.098-.0165*i;q=[posa(fo,A(x,.2,z+dz),(0,-1,0),.0008) for x,dz in((-.021,0),(0,-.004),(.021,-.009))] if i<4 else [posa(fo,A(x,.085+.022*(i-3)+dy,.2),(0,0,-1),.0008) for x,dy in((-.021,0),(0,.004),(.021,.009))];L.append(tubo(q,.0026,4));L.append(tubo([q[0]*A(-1,1,1),q[1]+A(0,.0014,0),q[2]*A(-1,1,1)],.0026,4))
            s.ad_pezzi(L,(.55,.52,.46) if tipo=='ginnastica' else (.10,.09,.08),lambda sd:P(sd),r=.9,k=0,h=.002,w=0);s.s[-1].lista=((s.s[-1].lista_*g)@R.T+o,s.s[-1].lista[1])
        if tipo=='ginnastica': s.ad(P(S(lambda p:np.maximum(np.maximum(fo(p)-.0022,.140-p[...,2]),np.maximum(p[...,1]-.036,.004-p[...,1])),fo.lo-.004,fo.hi+.004)),suola,.8,0,0,.0028,.4,.6)
    def gamba(s,l,g=None,f=.052):
        h,k,a=(s.hipL,s.kL,s.anL) if l>0 else (s.hipR,s.kR,s.anR);g=s.gl if g is None else g;po=norm(np.cross(np.cross(k-a,A(0,0,1)),k-a))
        return U(cone(h,k,.088*g,.056*g),ell(k+A(0,0,.012),(.052*g,.056*g,.050*g)),cone(k,a+A(0,-.012,.004),.052*g,.0325*(g*.5+.5)),ell(k*.66+a*.34-po*.014,(.054*g,.090,.056*g)),k=.035)
    def gambe_nude(s,quali=(1,-1),imp=1.,fino=None):
        s.osso=s.pg;sd=disp(U(*[s.gamba(l) for l in quali],s.bacino,k=.03),lambda p:.0018*noise(p,36.),.004)
        if fino is not None: sd=S(lambda p,q=sd:np.maximum(q(p),p[...,1]-fino),sd.lo,A(sd.hi[0],fino,sd.hi[2]))
        s.ad(sd,s.pelle,.62,0,4,.0042,.1,imp)
        for l in quali: s.tinta((s.kL if l>0 else s.kR)+A(0,0,.05),(.05,.05,.04),tuple(np.array(s.base_)*(.66,.48,.50)),.65)
        return sd
    # --- vestiti
    def pancia(s,q,y=-.185,z=.055,r=(.158,.150,.135)): s.torace=U(s.torace,ell(s.chs+A(0,y,z),A(*r)*q),k=.06)
    def manica(s,l,fin,g=None,ph=0.,rovina=.014,largo=0.):
        "manica fino a fin: da 0 a 1 lungo il braccio, da 1 a 2 lungo l'avambraccio"
        a,e,w=(s.shL,s.eL,s.wL) if l>0 else (s.shR,s.eR,s.wR);g=s.ga if g is None else g;G=g*.8+.2;q=U(ell(a,A(.074,.071,.074)*G+largo*.5),cone(a,e,.064*G+largo,.054*G+largo),ell(a*.55+e*.45,(.061*G+largo,.066*G,.061*G+largo)),*([cone(e,w,.053*G+largo*.8,.041*G+largo)] if fin>1 else []),k=.03)
        u=norm(e-a) if fin<=1 else norm(w-e);c=a+(e-a)*fin if fin<=1 else e+(w-e)*(fin-1);f1=folds(a,e,.0085,32,ph+l,.75,.42);f2=folds(e,w,.0070,34,ph+l+2,.25,.40) if fin>1 else (lambda p:0.)
        return S(lambda p:np.maximum(q(p)-f1(p)-f2(p),(p-c)@u-rovina*noise(p,34.)),q.lo-.02,q.hi+.02)
    def tessuto(s,sd,amp=.0045,ph=0.,basso=True):
        "le pieghe della stoffa addosso: cadono verso l'orlo, si aprono dalle ascelle, sbuffano sopra la cintura"
        w=[cadute(12,amp*1.35,ph,s.chs[1]+.12,s.pel[1]),cadute(25,amp*.40,ph+2.,s.chs[1]+.05,s.pel[1])]+[raggi(x+A(-l*.012,-.070,z),l,amp*1.25,ph+l+z*9) for x,l in((s.shL,1),(s.shR,-1)) for z in(.05,-.05)]+[folds(s.pel,s.chs,amp*1.1,15,ph,.42,.26)]
        return disp(sd,lambda p:sum(f_(p) for f_ in w),amp*3)
    def veste(s,sd,col,k=2,imp=1.4,h=.0042,osso=None,sangue=1.,tagli=True):
        if tagli and s.tagli: sd=cut(sd,*[strappo(c,A(*r)*1.22,30.,.015,i*3.) for i,(c,r) in enumerate(s.tagli)])
        s.ad(sd,col,.94,0,k,h,.2,imp,s.pb if osso is None else osso,sangue);return sd
    def calzoni(s,col,g=1.,f=.060,k=2,y=None,imp=1.25,tagli=(),fino=None,cinta=None):
        G=s.gl*g;due=((s.hipL,s.kL,s.anL),(s.hipR,s.kR,s.anR));q=U(*[U(cone(h_,k_,.093*G,.067*G),cone(k_,a_+A(0,.03,0),.066*G,f*(G*.5+.5)),k=.045) for h_,k_,a_ in due],ell(s.bacino.lo*.5+s.bacino.hi*.5,(s.bacino.hi-s.bacino.lo)*.5+.004),k=.03);w=[folds(h_,k_,.0085,30,i,.93,.24) for i,(h_,k_,a_) in enumerate(due)]+[folds(k_,a_,.0110,34,i+2,.84,.30) for i,(h_,k_,a_) in enumerate(due)]+[folds(h_,k_,.0060,20,i+5,.10,.22) for i,(h_,k_,a_) in enumerate(due)]
        q=disp(q,lambda p:sum(f_(p) for f_ in w),.016)
        if y is not None: q=orlo(q,y,.05,20.)
        if fino is not None: q=S(lambda p,q_=q:np.maximum(q_(p),fino+.006*noise(p,30.)-p[...,1]),A(q.lo[0],fino-.01,q.lo[2]),q.hi)
        for c_,r_ in tagli: q=cut(q,strappo(c_,r_,32.,.012))
        s.osso=s.pg;s.ad(q,col,.94,0,k,.0044,.2,imp)
        if cinta is not None:
            cn=S(lambda p,q_=q:np.maximum(np.abs(q_(p)-.003)-.0045,np.abs(p[...,1]-(s.pel[1]+.070))-.018),A(-.3,.99,-.3),A(.3,1.05,.3));s.ad(cn,cinta,.6,0,0,.0034,.4,1.,PEL);z=posa(q,(0,s.pel[1]+.070,.4),(0,0,-1));s.ad(cut(box(z+A(0,0,.006),(.024,.019,.005),.004),box(z+A(0,0,.006),(.015,.011,.02),.002)),LEGA,.35,.8,0,.0022,.6,1.6,PEL)
        return q
    # --- pezzi di vestiario
    def scollo(s,capo,r=.010,giu=0.,largo=0.):
        "apre il capo attorno al collo; giu: quanto scende davanti a punta, largo: quanto si allarga in alto"
        n=s.nk;co=s.cono(r);q=S(lambda p:np.maximum(co(p),n[1]-.045-p[...,1]),co.lo,co.hi)
        if giu>0: v=S(lambda p:np.maximum(np.maximum(np.abs(p[...,0])-.004-largo-(.070)*np.clip((p[...,1]-(n[1]-giu))/giu,0,1.5),n[1]-giu-p[...,1]),-p[...,2]),A(-.2,n[1]-giu,0),A(.2,n[1]+.1,.3));q=U(q,v)
        return cut(capo,q)
    def cono(s,r=0.): g=s.gc;a=s.nk+A(0,-.05,-.012);b=s.hd+A(0,-.070*s.hs,-.018);return cone(a,b,.059*g+r,.049*g+r)
    def girocollo(s,capo,col,k=2,r=.0052,gioco=.010): co=s.cono(gioco);g=S(lambda p:np.sqrt(co(p)**2+capo(p)**2)-r,s.nk-.13,s.nk+.13);s.ad(g,col,.9,0,k,.0026,.2,1.2,CHS)
    def colletto(s,capo,col,k=2,apre=0.,punte=.030,t=.0052,alto=.0078):
        "colletto da camicia: sale attorno al collo, si ripiega e si posa sul capo, con le due punte davanti"
        n=s.nk;a=n+A(0,-.05,-.012);b=s.hd+A(0,-.070*s.hs,-.018);g=s.gc;co=s.cono();R=[];U_=np.concatenate([[0,.025,.055,.095],np.linspace(.15,.85,17),[.905,.945,.975,1.]])
        for w,su in ((-.020,1),(-.004,1),(.0,0),(.007,0),(.35,0),(.68,0),(1.,0)):   # dentro, la piega, poi la falda fino al bordo
            riga=[]
            for u in U_:
                L=.037+punte*np.exp(-(min(u,1-u)/.050)**2);x=w if w<.01 else w*L;a0=.10+apre+7.5*max(0.,x);th=a0+(2*np.pi-2*a0)*u;d=A(np.sin(th),0,np.cos(th));y=n[1]+.040-.30*np.cos(th)*.058-max(0.,x)*.92+(w if su else 0.)
                h=np.clip((y-a[1])/(b[1]-a[1]),0,1);c=a+(b-a)*h;c[1]=y;p=c+d*(.059+(.049-.059)*h)*g;p=p+d*((.0045 if su else .0100)+.50*max(0.,x))
                if not su:
                    for _ in range(6):
                        q=float(capo(p[None])[0])
                        if q>=alto: break
                        p=p+norm(normale(capo,p)*.75+d*.25)*(alto-q)
                riga.append(p)
            R.append(riga)
        s.ad_pezzi([foglio(R,t)],col,r=.94,k=k,h=.003,w=.2,osso=CHS)
    def abbottona(s,sd,col,k=2,y1=None,x=.004,bott=(.70,.68,.60),n=6,w=.030):
        "la striscia dei bottoni, giu fino all'orlo"
        y1=s.pel[1]+.02 if y1 is None else y1;y0=s.nk[1]-.055;s.veste(nastro_su(sd,[(x,y,.5) for y in np.linspace(y0,y1,6)],(0,0,-1),w,.0050,-.001),col,k,1.2,.0030,s.pb);s.bottoni(sd,[(x,y0+(y1-y0)*(i+.4)/n) for i in range(n)],bott,alto=.003)
    def bottoni(s,sd,xy,col,r=.0062,t=.0022,alto=0.):
        o=[]
        for x,y in xy: q=posa(sd,(x,y,.5),(0,0,-1),alto);o.append(gettone(q,normale(sd,q),r,t,8))
        s.ad_pezzi(o,col,r=.4,k=0,h=.002,w=.2,sangue=.5);s.s[-1].bone=s.pb
    def cravatta(s,sd,col,storta=.035,lunga=.34):
        n=s.nk;su=U(sd,s.cono(.007),k=.01);giu=(0,0,-1);q=[(.002+storta*t*t,n[1]-.036-lunga*t,.5) for t in np.linspace(0,1,7)];s.veste(U(nastro_su(su,q[:3],giu,.030,.0090,.0055),nastro_su(su,q[2:5],giu,.045,.0085,.0050),nastro_su(su,q[4:],giu,.056,.0085,.0045),k=.008),col,2,1.7,.0028,s.pb,tagli=False);p=posa(su,(.002,n[1]-.027,.5),giu);R=basis(normale(su,p));s.veste(S(lambda q:(lambda v:np.maximum(np.maximum(np.abs(v[...,0])-(.0115+.0050*np.clip(v[...,1]/.016,-1,1)),np.abs(v[...,1])-.0125),np.abs(v[...,2]-.0055)-.0050-.0015*np.cos(v[...,0]*230))-.0035)((q-p)@R),p-.04,p+.04),col,2,1.8,.0022,CHS,tagli=False)   # il nodo: un trapezio, sotto le punte del colletto
    def occhiali(s,col=(.06,.055,.05),lente=(1,0)):
        "montatura di fil di ferro; lente: quali vetri ci sono ancora (sinistra, destra)"
        o=[A(x*.0315,.0085,.1010) for x in(1,-1)];s.osso=HEAD;P=[]
        for c,x in zip(o,(1,-1)):
            d=(x*.16,.05,1);P.append(tubo(cerchio(c,d,.0178,14,(1.12,.94)),.0019,4,True,su=d));b=c+A(x*.0195,.004,-.0035);or_=A(x*.0855*s.lar,.012,.004);m=posa(s.pelle_testa,A(x*.2,.012,.050),(-x,0,0),.004);P.append(tubo([b,m,or_,or_+A(-x*.004,-.018,-.022)],.0017,4))
        P.append(tubo([o[1]+A(.0185,.004,.0015),A(0,.0155,.1085),o[0]+A(-.0185,.004,.0015)],.0018,4));s.ad_pezzi(P,col,s.H,r=.35,m=.4,k=0,h=.0016,w=.4,sangue=.3)
        q=[tubo([c-norm((x*.16,.05,1))*.0004,c+norm((x*.16,.05,1))*.0004],.0180,14,su=(0,1,0)) for i,(c,x) in enumerate(zip(o,(1,-1))) if lente[i]]
        if q: s.ad_pezzi(q,(.46,.52,.54),s.H,r=.08,m=.1,k=5,h=.0016,w=0,sangue=.5)
    def elmetto(s,col,alto=.017,tesa=.030,imp=1.6):
        "elmetto da cantiere: guscio liscio, tre coste sopra, tesa piu lunga davanti"
        c=s.calotta;H=s.H;s.osso=HEAD;y0=lambda p:.040+.10*p[...,2];gu=S(lambda p:np.maximum(c(p)-alto,y0(p)-p[...,1]),c.lo-.03,c.hi+.03);gu=cut(gu,grow(c,alto*.45))
        co=[S(lambda p,x0=x0:np.maximum(np.maximum(c(p)-alto-.0050,np.abs(p[...,0]-x0*(1-.3*np.clip(np.abs(p[...,2])/.09,0,1)))-.0060),np.maximum(.078-p[...,1],-(c(p)-alto*.6))),c.lo-.03,c.hi+.03) for x0 in(0,.024,-.024)]
        s.ad(H(U(gu,*co,k=.004)),col,.42,0,0,.0030,.55,imp,sangue=.8);G=grow(c,alto);R=[]
        for a in np.arange(28)*2*np.pi/28:
            d=A(np.sin(a),0,np.cos(a));q=A(0,.046,-.010)
            for _ in range(3): q=posa(G,A(0,q[1],-.010)+d*.3,-d);q[1]=y0(q)
            w=.007+tesa*max(0.,np.cos(a))**1.4;R.append([q-d*.003,q+d*w*.5+A(0,-.0010,0),q+d*w+A(0,-.0030-.006*max(0.,np.cos(a)),0)])
        s.ad_pezzi([foglio(np.array(R).transpose(1,0,2),.0052,True)],col,H,r=.42,k=0,h=.003,w=.6,sangue=.8)
    def berretto_guardia(s,col,visiera=(.045,.045,.05),imp=1.6):
        "berretto rigido: fascia stretta, piatto largo e sollevato davanti, visiera lucida"
        c=s.calotta;H=s.H;s.osso=HEAD;R=rot(-13);O=A(0,.058,-.004);G=lambda sd:H(xf(sd,R,O))
        s.ad(H(cut(S(lambda p:np.maximum(c(p)-.0085,np.abs(p[...,1]-.066-.20*p[...,2])-.0200),c.lo-.02,c.hi+.02),grow(c,.003))),tuple(np.array(col)*.62),.8,0,2,.0028,.2,1.2)
        def piatto(p): x,y,z=p[...,0],p[...,1],p[...,2]+.002;ro=np.sqrt((x/1.0)**2+(z/1.04)**2);rr=.088+.040*np.clip((y-.008)/.036,0,1)**.8;return np.maximum(np.maximum((ro-rr)*.75,.006-y),y-(.0560+.0330*(1-np.minimum(ro/.128,1)**2.4)))
        s.ad(G(S(piatto,A(-.14,-.01,-.145),A(.14,.102,.145))),col,.9,0,2,.0034,.25,imp);s.ad_pezzi([tubo([R@(c_-A(0,0,.002))+O for c_ in [A(np.sin(g)*.1275,.0540,np.cos(g)*.1325) for g in np.arange(24)*2*np.pi/24]],.0042,5,True)],tuple(np.array(col)*.55),H,r=.7,k=0,h=.003,w=.2)
        vi=[[A(np.sin(g)*(.0865+.008*t),.049-.019*t-.010*(1-np.cos(g))+.004*(1-t),.006+np.cos(g)*(.0915+.038*t*max(np.cos(g),0.)**.5)) for g in np.radians(np.linspace(-66,66,13))] for t in (0.,.35,.7,1.)];s.ad_pezzi([foglio(vi,.0038)],visiera,H,r=.16,k=0,h=.003,w=.4)
        s.ad(H(ell((0,.079,.1080),(.0120,.0150,.0055))),(.62,.54,.28),.3,.85,0,.0020,.4,2.);s.ad_pezzi([tubo([v+A(0,.0065,.0020) for v in vi[0][2:-2]],.0030,4)],(.62,.54,.28),H,r=.35,m=.8,k=0,h=.003,w=.3)
    def cuffie(s,col,imbottitura=(.05,.05,.055)):
        "cuffie grandi sulla testa"
        c=grow(s.calotta,.012);s.osso=HEAD;q=[posa(c,A(np.sin(np.radians(a))*.3,.030+np.cos(np.radians(a))*.3,-.012),(-np.sin(np.radians(a)),-np.cos(np.radians(a)),0),.002) for a in np.linspace(-84,84,11)];s.ad_pezzi([tubo(q,[.0075]*2+[.0095]*7+[.0075]*2,6,piatto=.55,su=[norm(x-A(0,.03,-.012)) for x in q])],col,s.H,r=.4,k=0,h=.003,w=.5)
        for x in(1,-1):
            o=A(x*.0900*s.lar,.006,-.008);d=A(x,.08,.05);s.ad_pezzi([gettone(o,d,.0290,.0075,14),gettone(o+norm(d)*.011,d,.0290,.0040,14,.62)],col,s.H,r=.4,k=0,h=.003,w=.5);s.ad_pezzi([gettone(o-norm(d)*.0110,d,.0315,.0065,12,.94)],imbottitura,s.H,r=.8,k=0,h=.003,w=.1)
    def berretto(s,col,visiera=1,verso=0.,alto=.0125,col2=None,fascia=None):
        "cappello: visiera 1 davanti, -1 dietro, 0 senza (berretta di lana)"
        H=s.H;s.osso=HEAD;g=grow(s.calotta,alto);cu=inter(g,zona(lambda p:.052+.16*np.maximum(0,-p[...,2])*(-.45 if visiera else -.6)-p[...,1]+.0));cu=cut(cu,grow(s.calotta,alto*.35))
        if visiera==0: cu=disp(cu,lambda p:.0016*np.sin(np.arctan2(p[...,0],p[...,2])*46),.003)
        s.ad(H(cu),col,.92,0,2,.0028,.3,1.7);s.ad(H(ell((0,.1355+alto*.6,-.012),(.0070,.0050,.0070))),col2 or col,.8,0,2,.0020,0,1.)
        if visiera: z=visiera;s.ad(H(cut(inter(ell((0,.050,z*.075),(.0760,.0130,.0790)),zona(lambda p:.052-p[...,2]*z)),ell((0,.040,z*.070),(.080,.0135,.083)))),col2 or col,.85,0,2,.0024,.3,1.4)
        if fascia is not None: s.ad(H(cut(inter(grow(s.calotta,alto+.0022),zona(lambda p:np.abs(p[...,1]-.060)-.011)),grow(s.calotta,alto*.4))),fascia,.8,0,2,.0026,.3,1.2)
    def gonna(s,col,y0,y1,r0,r1,onde=13,amp=.016,sfila=.05,k=2,ph=0.,h=.0046,imp=1.5,segue=.86,sp=.006,fianchi=.13):
        "gonna o falda: dai fianchi y0 all'orlo y1, da r0 a r1 (x, z), con le pieghe che si aprono"
        def f(p):
            t=np.clip((y0-p[...,1])/(y0-y1),0,1);t2=t**.8;fi=1+fianchi*np.exp(-((p[...,1]-.925)/.085)**2);x=p[...,0]/((r0[0]+(r1[0]-r0[0])*t2)*fi);z=(p[...,2]+.010)/((r0[1]+(r1[1]-r0[1])*t2)*fi);r=np.sqrt(x*x+z*z)+1e-6;an=np.arctan2(p[...,0],p[...,2]);q=np.abs((r-1)*.13-amp*t*(np.sin(an*onde+ph+2.4*noise(p*A(1,.3,1)+ph,5.))*.7+.3*np.sin(an*onde*2.3+ph)))-sp
            return np.maximum(np.maximum(q,p[...,1]-y0-.01),(y1+sfila*(.8*np.sin(an*2.2+ph)+.55*noise(p*A(1,.2,1)+ph,22.))-p[...,1])*.8)*.85
        def pesi(p): w=s.pg(p);q=np.zeros_like(w);q[:,PEL]=1;t=liscio(.96-p[:,1],0,.26)[:,None]*segue;return q*(1-t)+w*t
        m=max(r1[0],r0[0])+.05;n=max(r1[1],r0[1])+.05;return s.veste(S(f,A(-m,y1-sfila*1.6,-n),A(m,y0+.02,n)),col,k,imp,h,pesi)
    def ferita(s,c,r,costole=False,sd=None,cola=2.6,forza=.95,interiora=False):
        "squarcio nel corpo: si taglia quello che si mette dopo, sotto c'e il muscolo e, volendo, le costole"
        c=A(*c);r=A(*r);s.tagli.append((c,r));b=s.torace if sd is None else sd;t=strappo(c,r,36.,.010);s.osso=s.pb;s.ad(cut(inter(b,attorno(grow(ell(c,r),.0),c,1.75)),t,k=.002),s.pelle,.6,0,4,.0036,.1,1.1)
        s.ad(disp(inter(grow(b,-.014),attorno(ell(c,r),c,1.30)),lambda p:.0030*noise(p,30.),.004),CARNE,.28,0,9,.0036,0,1.2,sangue=.55);s.sporca(c,r*1.25,forza,cola)
        if costole: y=[c[1]+(i-1)*.030 for i in range(-1,4) if abs((i-1)*.030)<r[1]*1.05];n=1. if c[2]>0 else -1.;s.ad(inter(U(*[S(lambda p,y_=y_:np.maximum(np.abs(b(p)+.0095)-.0050,np.abs(p[...,1]-y_-.10*np.abs(p[...,0])+.35*(p[...,2]*n-.10)*0)-.0068),b.lo,b.hi) for y_ in y],k=.002),attorno(ell(c,r),c,1.35)),OSSO,.5,0,0,.0026,.3,1.8,sangue=.5)
        if interiora:
            q=[c+A(s.r.uniform(-.5,.5)*r[0],-r[1]*(.1+.32*i),0) for i in range(5)];q=[posa(b,x+A(0,0,.3),(0,0,-1),.004) for x in q];s.ad(U(*[cap(q[i],q[i+1],.0135+.003*(i%2)) for i in range(4)],k=.004),(.42,.17,.15),.2,0,9,.0030,0,1.3)
    def su(s,x,y,lato=1,t=0.,sd=None): return posa(s.torace if sd is None else sd,(x,y,.8*lato),(0,0,-lato),t)   # il punto del busto davanti (lato 1) o dietro (-1)
    def nudo(s,amp=.0024,imp=1.3,h=.0042,costole=0.,vene=None):
        "il busto senza vestiti; costole: quanto si contano sotto la pelle; vene: di che colore, in rilievo"
        def f(p):
            q=amp*noise(p,26.)+.0012*np.sin(p[...,1]*130+noise(p,18.)*5)
            if costole: q=q+costole*cresta((p[...,1]+np.abs(p[...,0])*.42)*88)*np.clip(1-np.abs(p[...,1]-s.chs[1]+.01)/.13,0,1)
            return q
        sd=disp(s.torace,f,.008);v=grow(s.torace,amp*.6+.0016)
        if s.tagli: sd=cut(sd,*[strappo(c,A(*r)*1.10,32.,.010,i*3.) for i,(c,r) in enumerate(s.tagli)])
        s.osso=s.pb;s.ad(sd,s.pelle,.6,0,4,h,.1,imp)
        if vene is not None: s.ad(inter(v,S(lambda p:(np.abs(noise(p+4.,8.)+.4*noise(p,17.))-.040)*.05,v.lo,v.hi)),vene,.45,0,4,.0042,0,.9)
        return sd
    def bolle(s,c,r,n,seme,sd,rag=(.010,.022),verso=None,col=(.60,.50,.17),osso=None,T=None):
        "pustole appoggiate su sd, a caso attorno a c: pelle infiammata alla base, cima tesa e lucida"
        g=np.random.default_rng(seme);b=[];cime=[];c=A(*c);t=0
        while len(cime)<n and t<n*40:
            t+=1;v=norm(g.normal(size=3))
            if verso is not None and float(v@norm(verso))<.15: continue
            p=posa(sd,c+v*A(*r)*1.5,-v)
            if abs(float(sd(p[None])[0]))>.004 or any(np.linalg.norm(p-q[0])<q[1]*2.1 for q in cime): continue
            nn=normale(sd,p);q=g.uniform(*rag);cime.append((p,q,nn));b.append(ell(p-nn*q*.15,(q*1.45,)*3))
        if osso is not None: s.osso=osso
        T_=T or (lambda x:x);s.ad(T_(inter(U(*b,k=.012),grow(sd,rag[1]*.42))),tuple(np.array(s.base_)*(.86,.56,.56)),.45,0,4,.0030,0,1.9);s.ad_pezzi([sfera(p+nn*q*.22,q*.84,11,5,nn,96.) for p,q,nn in cime],col,T,r=.22,k=12,h=.003,w=0,sangue=.25)
    def catena(s,sd,pd,r=.0150,t=.0044,osso=None,alto=.004,passo=None):
        "catena appoggiata su sd lungo i punti (punto, direzione): anelli veri, uno per dritto e uno di taglio"
        fi=[(A(*pd[i][0])*(1-a)+A(*pd[i+1][0])*a,norm(norm(pd[i][1])*(1-a)+norm(pd[i+1][1])*a)) for i in range(len(pd)-1) for a in np.arange(12)/12]+[pd[-1]];Q=[posa(sd,p,d,alto) if d is not None else A(*p) for p,d in fi];N=[normale(sd,q) for q in Q];L=np.concatenate([[0],np.cumsum([np.linalg.norm(Q[i+1]-Q[i]) for i in range(len(Q)-1)])]);n=max(2,int(L[-1]/(passo or r*1.42)));o=[]
        for i in range(n+1):
            l=L[-1]*i/n;k=min(int(np.searchsorted(L,l,'right'))-1,len(Q)-2);a=(l-L[k])/max(L[k+1]-L[k],1e-6);q=Q[k]*(1-a)+Q[k+1]*a;u=norm(Q[k+1]-Q[k]);nn=norm(N[k]*(1-a)+N[k+1]*a);b=norm(np.cross(nn,u));nn=np.cross(u,b);w=b if i%2 else norm(nn*.85+b*.5);o.append(anello(q,u,w,r,t))
        s.ad_pezzi(o,FERRO,r=.38,m=.8,k=0,h=.003,w=.6,osso=s.pb if osso is None else osso,sangue=.7)
    def pende(s,a,b,osso,r=.0150,t=.0044):
        "catena che pende dritta da a a b"
        a,b=A(*a),A(*b);n=max(2,int(np.linalg.norm(b-a)/(r*1.42)));u=norm(b-a);v=norm(np.cross(u,(.3,.1,.9)));s.ad_pezzi([anello(a+(b-a)*(i/n),u,v if i%2 else np.cross(u,v),r,t) for i in range(n+1)],FERRO,r=.38,m=.8,k=0,h=.003,w=.6,osso=osso,sangue=.7)
    def grembiule(s,col,su,y0,y1,largo,k=2,t=.006,alto=.014,r=.94,sfila=.03,onde=9,ph=0.,colonne=17,righe=17,osso=None):
        "telo davanti: si appoggia sul corpo su, poi cade dritto. largo(v): mezza larghezza, da 0 in alto a 1 in basso"
        P=[];g=np.random.default_rng(3)
        for i in range(righe):
            v=i/(righe-1);R=[]
            for j in range(colonne):
                u=j/(colonne-1)*2-1;y=y0+(y1-y0)*v-(sfila*abs(g.normal())*.7 if i==righe-1 else 0.);x=u*largo(v);z=float(posa(su,(x,y,.8),(0,0,-1))[2])+alto;zc=float(posa(su,(0,y,.8),(0,0,-1))[2])+alto if y>.80 else -9.
                z=max(z,zc-2.3*x*x-.012 if zc>-1 else -9.);z=max(z,P[-1][j][2]-.16*(P[-1][j][1]-y)) if P else z;R.append(A(x,y,z+.016*max(0.,v-.35)*np.sin(u*onde+ph+1.5*np.sin(v*5+u*2))))
            P.append(R)
        def pesi(p): w=s.pg(p);q=np.zeros_like(w);q[:,PEL]=1;a=liscio(.96-p[:,1],0,.34)[:,None]*.60;b=s.pb(p);c=liscio(p[:,1],.98,1.06)[:,None];return (q*(1-a)+w*a)*(1-c)+b*c
        s.ad_pezzi([foglio(P,t)],col,r=r,k=k,h=.004,w=.25,osso=osso or pesi);return P
    def pugno(s,l,asse,r=.014,chiude=1.,imp=1.7):
        "mano chiusa attorno a un manico: asse e il verso del pollice. Rende il centro del manico"
        w,e=(s.wL,s.eL) if l>0 else (s.wR,s.eR);d=norm(w-e);c=w+d*(.062*s.mano);m,kn,_=fingers((0,0,0),-norm(asse),-d,r/s.mano,l);q=U(m,cone(-d*.030,-d*.066,.024,.0235),k=.010);s.osso=FL if l>0 else FR;s.ad(xf(grande(q,s.mano),None,c),s.pelle,.6,0,4,.0026,.1,imp);s.tinta(c,(.05,.05,.05),tuple(np.array(s.base_)*(.55,.40,.44)),.6);s.sporca(c,A(.06,.05,.06)*s.mano,.85,1.2);return c
    def stivale(s,l,col,suola,alto=.30,g=1.1):
        "stivale di gomma: la scarpa e il gambale, che segue la tibia"
        s.scarpa(l,col,suola,'lavoro',g);a,k=(s.anL,s.kL) if l>0 else (s.anR,s.kR);u=norm(k-a);q=s.gl*.5+.5;s.ad(cut(U(cone(a+u*.035,a+u*alto,.055*q,.074*q),tor(a+u*alto,u,.071*q,.0050)),cyl(a+u*(alto-.035),a+u*(alto+.05),.066*q,.001)),col,.32,0,0,.0040,.4,1.2,SL if l>0 else SR)
    def fatto(s): return s.s,s.giunti

import numpy as np, os
from skimage.measure import marching_cubes
import fast_simplification as fs
from multiprocessing import Pool
F=np.float32
def A(*v): return np.array(v,F)
def norm(v): v=np.asarray(v,F); return v/(np.linalg.norm(v)+1e-9)
class S:
    def __init__(s,f,lo,hi): s.f=f; s.lo=np.asarray(lo,F); s.hi=np.asarray(hi,F)
    def __call__(s,p): return s.f(p)
def ln(v): return np.sqrt((v*v).sum(-1))
def basis(fwd,up=(0,1,0)):
    "colonne x,y,z con z=fwd"
    z=norm(fwd); x=np.cross(up,z); x=norm(x) if np.linalg.norm(x)>1e-4 else A(1,0,0); return np.stack([x,np.cross(z,x),z],1).astype(F)
def rot(ax=0,ay=0,az=0):
    ax,ay,az=np.radians([ax,ay,az]);c,s=np.cos,np.sin
    X=np.array([[1,0,0],[0,c(ax),-s(ax)],[0,s(ax),c(ax)]]);Y=np.array([[c(ay),0,s(ay)],[0,1,0],[-s(ay),0,c(ay)]]);Z=np.array([[c(az),-s(az),0],[s(az),c(az),0],[0,0,1]])
    return (Y@X@Z).astype(F)
def xf(a,R=None,t=(0,0,0)):
    R=np.eye(3,dtype=F) if R is None else np.asarray(R,F); t=np.asarray(t,F)
    c=np.array([[x,y,z] for x in(a.lo[0],a.hi[0]) for y in(a.lo[1],a.hi[1]) for z in(a.lo[2],a.hi[2])])@R.T+t
    return S(lambda p:a((p-t)@R),c.min(0),c.max(0))
def cone(a,b,ra,rb):
    a=np.asarray(a,F);b=np.asarray(b,F);ab=b-a;L=float(ab@ab)+1e-12
    def f(p):
        h=np.clip(((p-a)@ab)/L,0,1); return ln(p-a-h[...,None]*ab)-(ra+(rb-ra)*h)
    m=max(ra,rb); return S(f,np.minimum(a,b)-m,np.maximum(a,b)+m)
def cap(a,b,r): return cone(a,b,r,r)
def ell(c,r):
    c=np.asarray(c,F);r=np.asarray(r,F)
    def f(p):
        q=p-c;k0=ln(q/r);k1=ln(q/(r*r))+1e-9;return k0*(k0-1)/k1
    return S(f,c-r,c+r)
def box(c,h,r=.004,R=None):
    c=np.asarray(c,F);h=np.asarray(h,F);r=min(r,float(h.min())*.95)
    def f(p):
        q=np.abs(p)-(h-r);return ln(np.maximum(q,0))+np.minimum(q.max(-1),0)-r
    return xf(S(f,-h,h),R,c)
def cyl(a,b,r,rd=.002):
    a=np.asarray(a,F);b=np.asarray(b,F);d=b-a;L=float(np.linalg.norm(d));d=d/L;m=(a+b)/2
    def f(p):
        q=p-m;y=q@d;x=ln(q-y[...,None]*d)-r+rd;y=np.abs(y)-L/2+rd
        return np.minimum(np.maximum(x,y),0)+np.sqrt(np.maximum(x,0)**2+np.maximum(y,0)**2)-rd
    e=r*np.sqrt(np.maximum(0,1-d*d));return S(f,np.minimum(a,b)-e,np.maximum(a,b)+e)
def tor(c,ax,R,r,sc=(1,1,1)):
    c=np.asarray(c,F);d=norm(ax);sc=np.asarray(sc,F)
    def f(p):
        q=(p-c)/sc;y=q@d;x=ln(q-y[...,None]*d)-R;return (np.sqrt(x*x+y*y)-r)*float(sc.min())
    return S(f,c-(R+r)*sc,c+(R+r)*sc)
def U(*s,k=0.):
    s=[x for x in s if x is not None]
    def f(p):
        d=s[0](p)
        for o in s[1:]:
            e=o(p)
            if k>0: h=np.maximum(k-np.abs(d-e),0)/k; d=np.minimum(d,e)-h*h*k*.25
            else: d=np.minimum(d,e)
        return d
    return S(f,np.min([x.lo for x in s],0)-k*.3,np.max([x.hi for x in s],0)+k*.3)
def cut(a,*bs,k=0.):
    def f(p):
        d=a(p)
        for b in bs:
            e=-b(p)
            if k>0: h=np.maximum(k-np.abs(d-e),0)/k; d=np.maximum(d,e)+h*h*k*.25
            else: d=np.maximum(d,e)
        return d
    return S(f,a.lo,a.hi)
def inter(a,b): return S(lambda p:np.maximum(a(p),b(p)),np.maximum(a.lo,b.lo),np.minimum(a.hi,b.hi))
def grow(a,r): return S(lambda p:a(p)-r,a.lo-r,a.hi+r)
def disp(a,g,pad=.01): return S(lambda p:a(p)-g(p),a.lo-pad,a.hi+pad)
def fascia(a,c,u,hw,t):
    "fascia che segue la forma di a: attorno a c, larga 2*hw lungo u, spessa t"
    c=np.asarray(c,F);u=norm(u);return S(lambda p:np.maximum(a(p)-t,np.abs((p-c)@u)-hw),c-.15,c+.15)
def grande(a,s): return S(lambda p:a(p/s)*s,a.lo*s,a.hi*s)
def half(n,d):
    n=norm(n);return S(lambda p:p@n-d,A(-9,-9,-9),A(9,9,9))
def chain(pts,r): return U(*[cap(pts[i],pts[i+1],r) for i in range(len(pts)-1)])
def strap(pts,ups,w,t):
    "nastro piatto lungo punti; ups = normale del nastro"
    o=[]
    for i in range(len(pts)-1):
        a,b=np.asarray(pts[i],F),np.asarray(pts[i+1],F);d=b-a;L=np.linalg.norm(d)
        n=ups[i] if isinstance(ups,list) else ups
        z=d/L;x=norm(np.cross(n,z));R=np.stack([x,np.cross(z,x),z],1)
        o.append(box((a+b)/2,(w/2,t/2,L/2+t*.6),t*.45,R))
    return U(*o,k=t*.5)
def hsh(i): 
    i=i.astype(np.int64);n=(i[...,0]*374761393+i[...,1]*668265263+i[...,2]*1274126177)&0x7fffffff
    n=((n^(n>>13))*1274126177)&0x7fffffff;return ((n^(n>>16))&0xffff).astype(F)/65535
def noise(p,s):
    q=p*s;i=np.floor(q);f=(q-i).astype(F);f=f*f*(3-2*f);r=0
    for x in(0,1):
        for y in(0,1):
            for z in(0,1):
                w=(f[...,0] if x else 1-f[...,0])*(f[...,1] if y else 1-f[...,1])*(f[...,2] if z else 1-f[...,2]);r=r+w*hsh(i+np.array([x,y,z]))
    return r*2-1
# ---- shell: kind 0 liscio,1 mimetico,2 cordura,3 accento squadra,4 pelle,5 lente/luce,6 stoffa nel colore della squadra,7 luce tattica della squadra,8 cordura con le fettucce MOLLE
class Sh:
    def __init__(s,sd,col,rough=.7,metal=0.,kind=0,h=.004,wear=.5,imp=1.): s.sd,s.col,s.rough,s.metal,s.kind,s.h,s.wear,s.imp=sd,col,rough,metal,kind,h,wear,imp;s.bone=None;s.pezzo=None;s.va=None;s.lista=None;s.sangue=None;s.vivo=.82;s.ombra=.06   # vivo: sotto questo coseno lo spigolo resta vivo; ombra: quanto buio puo diventare in fondo ai buchi; col puo essere una funzione dei punti; sangue: quanto ce n'e, da 0 a 1 (solo operatori/morto.gdshader); lista: (V,T) o (V,T,N) gia pronti, per scritte e scatole a spigolo vivo (cassa_armi.py)
def ev(sd,p,ch=400000):
    return np.concatenate([sd(p[i:i+ch]) for i in range(0,len(p),ch)]) if len(p) else np.zeros(0,F)
_SH=None;_Q=1.
def _mesh(i):
    s=_SH[i]
    if s.lista is not None: return s.lista[:2]
    h=s.h*_Q;lo=s.sd.lo-2.5*h;hi=s.sd.hi+2.5*h
    n=np.ceil((hi-lo)/h).astype(int)+1
    while n.prod()>14e6: h*=1.12;n=np.ceil((hi-lo)/h).astype(int)+1
    ax=[(lo[k]+np.arange(n[k])*h).astype(F) for k in range(3)]
    v=np.empty(n,F);Y,Z=np.meshgrid(ax[1],ax[2],indexing='ij');st=max(1,int(300000/(n[1]*n[2])))
    for a in range(0,n[0],st):
        X=ax[0][a:a+st];p=np.empty((len(X),n[1],n[2],3),F);p[...,0]=X[:,None,None];p[...,1]=Y;p[...,2]=Z;v[a:a+st]=s.sd(p)
    if v.min()>0 or v.max()<0: print('vuota',i,s.col);return np.zeros((0,3),F),np.zeros((0,3),np.int32)
    V,T,_,_=marching_cubes(v,0.,spacing=(h,h,h));return (V+lo).astype(F),T.astype(np.int32)
def _attr(a):
    i,V,T=a;s=_SH[i]
    if not len(V): return None
    e=s.h*.6;g=np.stack([ev(s.sd,V+np.eye(3,dtype=F)[k]*e)-ev(s.sd,V-np.eye(3,dtype=F)[k]*e) for k in range(3)],1);N=g/(ln(g)[:,None]+1e-9) if s.lista is None or len(s.lista)<3 else np.array(s.lista[2],F)
    e=.006;c=-6*ev(s.sd,V)
    for k in range(3):
        c=c+ev(s.sd,V+np.eye(3,dtype=F)[k]*e)+ev(s.sd,V-np.eye(3,dtype=F)[k]*e)
    cur=c/e; wear=np.clip((cur-.35)*1.3,0,1)*s.wear; cav=np.clip(-cur*.8,0,.5)
    occ=np.zeros(len(V),F);wt=0
    for d,w in((.012,1.),(.03,.8),(.07,.6),(.14,.4)):
        q=V+N*d;m=np.full(len(V),d,F)
        for o in _SH:
            k=np.all((q>o.sd.lo-d)&(q<o.sd.hi+d),1)
            if k.any(): m[k]=np.minimum(m[k],ev(o.sd,q[k]))
        occ+=w*np.clip((d-m)/d,0,1);wt+=w
    ao=np.clip(1-occ/wt*1.05,s.ombra,1)*(1-cav)
    t=V[T];fn=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]);fl=(fn*N[T].mean(1)).sum(1).mean()
    if fl>0: T=T[:,::-1]   # Godot: fronte = orario
    # spigoli vivi: dove la faccia non segue la normale si usa quella della faccia
    fu=-np.cross(V[T][:,1]-V[T][:,0],V[T][:,2]-V[T][:,0]);fu/=ln(fu)[:,None]+1e-12
    bad=(N[T]*fu[:,None]).sum(-1)<s.vivo
    if bad.any():
        T=T.copy();f,k=np.nonzero(bad);q=np.concatenate([T[f,k][:,None],np.round(fu[f]*24).astype(int)],1)
        uq,fi,inv=np.unique(q,axis=0,return_index=True,return_inverse=True);inv=inv.ravel();o=T[f,k][fi];T[f,k]=len(V)+inv
        V=np.concatenate([V,V[o]]);N=np.concatenate([N,fu[f][fi]]);ao=np.concatenate([ao,ao[o]]);wear=np.concatenate([wear,wear[o]])
    if s.bone is None: return V,N,T.astype(np.int32),ao,wear,None
    from ossa import quattro
    return V,N,T.astype(np.int32),ao,wear,np.concatenate(quattro(s.bone,V),1)
def build(shells,targets,q=1.,name='x',out='out',giunti=None,altri={}):
    "altri: {file: (R,t,punti)}. I pezzi con va=file finiscono li dentro, riportati nel sistema R,t; le ombre restano quelle di tutto l'insieme"
    global _SH,_Q;_SH=shells;_Q=q
    with Pool(4) as P: raw=P.map(_mesh,range(len(shells)),chunksize=1)
    tot=sum(len(r[1])*s.imp for r,s in zip(raw,shells));res={}
    for tag,tg in targets.items():
        jobs=[]
        for i,(V,T) in enumerate(raw):
            n=len(T);w=int(max(tg*n*shells[i].imp/tot,min(n,12 if tg<4000 else 44)))
            if n>w and n>12 and shells[i].lista is None:
                V,T=fs.simplify(V,T,target_count=w,agg=4)
            jobs.append((i,V.astype(F),T))
        with Pool(4) as P: r=P.map(_attr,jobs,chunksize=1)
        for va in [None]+list(altri):
          vs=[];ix=[];o=0
          for i,a in enumerate(r):
            if a is None or shells[i].va!=va: continue
            V,N,T,ao,we,bo=a;s=shells[i];n=len(V);c=np.asarray(s.col(V),F) if callable(s.col) else np.tile(np.array(s.col,F),(n,1));ki=np.full((n,1),s.kind,F) if s.sangue is None else (s.kind+.45*np.clip(s.sangue(V),0,1))[:,None].astype(F)
            if va: V=((V-altri[va][1])@altri[va][0]).astype(F);N=(N@altri[va][0]).astype(F)
            vs.append(np.concatenate([V,N,c,ao[:,None],np.full((n,1),s.rough,F),np.full((n,1),s.metal,F),ki,we[:,None]]+([] if bo is None else [bo]),1).astype(F));ix.append(T+o);o+=n
          v=np.concatenate(vs);t=np.concatenate(ix).astype(np.int32);coda=altri[va][2] if va else giunti
          with open(f'{out}/{va or name}_{tag}.bin','wb') as f:
            np.array([len(v),t.size],np.int32).tofile(f);v.tofile(f);t.tofile(f)
            if coda is not None: coda.astype(F).tofile(f)   # con le ossa: 22 numeri per vertice e i giunti in coda
          res[tag if va is None else va]=len(t)
    print(name,'gusci',len(shells),'grezzo',sum(len(r[1]) for r in raw),res,flush=True)

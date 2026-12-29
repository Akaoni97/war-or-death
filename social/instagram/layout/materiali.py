"""WAR OR DEATH - materiali dei video: metallo, tela, cuciture, lettere in rilievo.

Tutto nasce dalla bandiera (risorse/bandiera.jpg). Niente rettangoli piatti e
niente neon: se serve un pezzo nuovo si costruisce con queste funzioni.
"""
import functools
import math
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

QUI = Path(__file__).resolve().parent
FS = str(QUI / "risorse/SairaStencilOne.ttf")           # titoli
FC = str(QUI / "risorse/SairaExtraCondensed-Bold.ttf")  # righe piccole
BONE=(214,208,188);BLUE=(70,142,208);RED=(200,48,38);OLV=(92,90,64);AMB=(214,150,58);RUST=(176,70,34)
@functools.lru_cache(None)
def F(p,s): return ImageFont.truetype(p,s)
def noise(w,h,sc,seed,ax=1):
    r=np.random.default_rng(seed);n=r.random((max(2,int(h/sc)+2),max(2,int(w/(sc*ax))+2))).astype(np.float32)
    return cv2.resize(n,(w,h),interpolation=cv2.INTER_CUBIC)
@functools.lru_cache(None)
def fbm(w,h,seed): return sum(noise(w,h,s,seed+i)*a for i,(s,a) in enumerate(((160,.4),(60,.28),(22,.18),(7,.14))))
@functools.lru_cache(None)
def scratches(w,h,seed,n=60):
    m=np.zeros((h,w),np.float32);r=np.random.default_rng(seed)
    for _ in range(n):
        x,y=r.integers(0,w),r.integers(0,h);a=r.normal(.5,.5);l=r.integers(15,190)
        cv2.line(m,(int(x),int(y)),(int(x+l*math.cos(a)),int(y+l*math.sin(a))),float(r.uniform(.25,1)),1,cv2.LINE_AA)
    return m
def light(mask,r=3.0,k=1.0):
    """rilievo: luce da in alto a sinistra"""
    hgt=cv2.GaussianBlur(mask,(0,0),r);gx=cv2.Sobel(hgt,cv2.CV_32F,1,0,ksize=3);gy=cv2.Sobel(hgt,cv2.CV_32F,0,1,ksize=3)
    return np.clip((gx*.45+gy*.9)*r*k,-1,1)
def poly(w,h,pts):
    m=np.zeros((h*4,w*4),np.uint8);cv2.fillPoly(m,[np.array([(int(x*4),int(y*4)) for x,y in pts])],255)
    return cv2.resize(m,(w,h),interpolation=cv2.INTER_AREA).astype(np.float32)/255
def edge(w,h,k=16):
    y,x=np.mgrid[0:h,0:w].astype(np.float32);d=np.minimum(np.minimum(x,w-x),np.minimum(y,h-y));return np.clip(1-d/k,0,1)**2
def metal(w,h,base,seed=1,wear=.5):
    b=np.array(base,np.float32);n=fbm(w,h,seed);br=noise(w,h,1.6,seed+9,60)
    ys=np.linspace(1.18,.80,h)[:,None,None];c=b[None,None]*ys*(.70+.5*n[...,None]+.26*(br[...,None]-.5))
    grime=np.clip((fbm(w,h,seed+20)-.54)*4,0,1)[...,None];c=c*(1-.5*grime)
    chip=np.clip((noise(w,h,9,seed+31)*.6+noise(w,h,3,seed+32)*.4-(.86-.10*wear)+.30*edge(w,h))*14,0,1)[...,None]
    c=c*(1-chip)+np.array((138,134,114))*chip*(.7+.5*n[...,None])
    s=scratches(w,h,seed+3,int(w*h/9000))[...,None];return c*(1-.5*s)+np.array((205,200,180))*.5*s
def sprite(c,a): return Image.fromarray(np.dstack([np.clip(c,0,255),np.clip(a*255,0,255)]).astype(np.uint8))
PAD=30
def withshadow(rgb,m,blur=11,off=9,al=.75):
    h,w=m.shape;M=cv2.copyMakeBorder(m,PAD,PAD,PAD,PAD,cv2.BORDER_CONSTANT);C=cv2.copyMakeBorder(rgb.astype(np.float32),PAD,PAD,PAD,PAD,cv2.BORDER_CONSTANT)
    s=cv2.GaussianBlur(np.roll(M,(off,4),(0,1)),(0,0),blur)*al;A=M+s*(1-M);return sprite(C*(M/np.maximum(A,1e-4))[...,None],A)
def rivet(c,x,y,r=11):
    yy,xx=np.mgrid[0:c.shape[0],0:c.shape[1]].astype(np.float32);d=np.hypot(xx-x,yy-y)
    sh=np.clip(1-np.abs(d-r-2)/4,0,1)[...,None]*.7;c=c*(1-sh)
    m=np.clip(r-d,0,1)[...,None];l=.75+.6*(-(xx-x)*.5-(yy-y)*.85)/r
    return c*(1-m)+np.array((128,124,104))*l[...,None]*m
def emb(c,m,col,seed=5,depth=1.0,wear=.5,grad=True):
    """lettere di metallo in rilievo, col vernice consumata"""
    h,w=m.shape;o=cv2.GaussianBlur(cv2.dilate(m,np.ones((7,7))),(0,0),1.2)[...,None];c=c*(1-.82*o)
    drop=cv2.GaussianBlur(np.roll(m,(7,3),(0,1)),(0,0),5)[...,None];c=c*(1-.6*drop)
    n=fbm(w,h,seed);ys=np.linspace(1.16,.78,h)[:,None] if grad else 1
    p=np.array(col,np.float32)[None,None]*((.72+.5*n)*ys)[...,None]
    chip=np.clip((noise(w,h,8,seed+40)*.55+noise(w,h,2.6,seed+41)*.45-(.86-.12*wear))*14,0,1)[...,None]
    p=p*(1-chip)+np.array((70,66,54))*chip
    s=scratches(w,h,seed+44,int(w*h/2600))[...,None];p=p*(1-.55*s)
    l=light(m,1.3,1.5)[...,None];p=p+np.where(l>0,(255-p)*l*.55,p*l*.6)
    return c*(1-m[...,None])+p*m[...,None]
def tmask(w,h,items):
    im=Image.new("L",(w,h));d=ImageDraw.Draw(im)
    for x,y,t,f,s,an in items:d.text((x,y),t,font=F(f,s),fill=255,anchor=an)
    return np.array(im,np.float32)/255
def fit(t,f,s,mx):
    while F(f,s).getlength(t)>mx:s-=2
    return s
def cham(w,h,c): return [(c,0),(w-c,0),(w,c),(w,h-c),(w-c,h),(c,h),(0,h-c),(0,c)]
def frame(c,m,w,h,ch,inset=13):
    c=c*(1+.9*light(m,3,1.3)[...,None]);i=np.zeros_like(m);q=[(inset if x==0 else w-inset if x==w else x,inset if y==0 else h-inset if y==h else y) for x,y in cham(w,h,ch)]
    im=poly(w,h,q);l=light(1-im,2,1.6)[...,None];return c*(1+.75*l),im
@functools.lru_cache(None)
def titleplate(l1,l2,col,base=(92,90,72),seed=1,w=980):
    h=250 if l1 else 170;ch=26;m=poly(w,h,cham(w,h,ch));c=metal(w,h,base,seed,.35)
    c,im=frame(c,m,w,h,ch);c=c*(1-.42*im[...,None])          # incavo scuro
    for x in(34,w-34):
        for y in(34,h-34):c=rivet(c,x,y)
    if l1:
        c=emb(c,tmask(w,h,[(w/2,68,l1,FC,fit(l1,FC,76,w-150),"mm")]),BONE,seed+2,wear=.25)
        c=emb(c,tmask(w,h,[(w/2,162,l2,FS,fit(l2,FS,150,w-110),"mm")]),col,seed+5,wear=.35)
    else: c=emb(c,tmask(w,h,[(w/2,h/2+2,l2,FS,fit(l2,FS,150,w-110),"mm")]),col,seed+5,wear=.35)
    return withshadow(c,m,14,12)
@functools.lru_cache(None)
def cloth(w,h,base=(86,84,58),seed=3,folds=.5):
    y,x=np.mgrid[0:h,0:w].astype(np.float32);wv=.5+.25*np.sin(x*1.9+y*.02)+.25*np.sin(y*1.9)
    f=noise(w,h,260,seed,1.6)-.5;f=f+.5*(noise(w,h,95,seed+1,2)-.5)
    g=light(f,16,2.4*folds)[...,None]
    c=np.array(base,np.float32)[None,None]*(.72+.16*wv+.28*(fbm(w,h,seed+4)-.5)+.09*(np.random.default_rng(seed).random((h,w))-.5))[...,None]
    return c*(1+g)
def stitch(c,x0,y0,x1,y1,col=(168,160,120)):
    m=np.zeros(c.shape[:2],np.float32)
    def ln(a,b,v):
        L=(b[0]-a[0])+(b[1]-a[1]);p=0
        while p<L-4:
            q=min(p+11,L);A=(a[0]+(p if v==0 else 0),a[1]+(p if v else 0));B=(a[0]+(q if v==0 else 0),a[1]+(q if v else 0));cv2.line(m,tuple(map(int,A)),tuple(map(int,B)),1.0,3,cv2.LINE_AA);p+=17
    ln((x0,y0),(x1,y0),0);ln((x0,y1),(x1,y1),0);ln((x0,y0),(x0,y1),1);ln((x1,y0),(x1,y1),1)
    c=c*(1-.55*cv2.GaussianBlur(np.roll(m,2,0),(0,0),2.4)[...,None]);l=light(m,1.2,1)[...,None];return c*(1-m[...,None])+np.array(col)*(1+.5*l)*m[...,None]
def thread(c,m,col):
    h,w=m.shape;y,x=np.mgrid[0:h,0:w].astype(np.float32);t=.78+.3*np.sin((x*.55+y)*1.7)
    c=c*(1-.6*cv2.GaussianBlur(np.roll(m,3,0),(0,0),3)[...,None]);l=light(m,1.8,1.2)[...,None]
    return c*(1-m[...,None])+np.array(col,np.float32)*t[...,None]*(1+.55*l)*m[...,None]
@functools.lru_cache(None)
def tape(txt,sub=None,col=BONE,base=(84,82,56),w=520,h=112,seed=8,al="lm"):
    """fettuccia ricamata, come il nome cucito sulla divisa"""
    c=cloth(w,h,base,seed,.07);m=poly(w,h,[(3,3),(w-3,3),(w-3,h-3),(3,h-3)]);c=c*(1+.6*light(m,3,1)[...,None]);c=stitch(c,12,12,w-13,h-13)
    x=34 if al=="lm" else w/2
    if sub:
        c=thread(c,tmask(w,h,[(x,36,sub,FC,44,al)]),AMB);c=thread(c,tmask(w,h,[(x,h-40,txt,FS,fit(txt,FS,56,w-66),al)]),col)
    else:c=thread(c,tmask(w,h,[(x,h/2+1,txt,FS,fit(txt,FS,int(h*.62),w-60),al)]),col)
    return withshadow(c,m,8,7)
@functools.lru_cache(None)
def button(L,t,paint,hot=False,w=432,h=122,seed=12):
    ch=20;m=poly(w,h,cham(w,h,ch));c=metal(w,h,paint if hot else (76,74,56),seed,.6);c,im=frame(c,m,w,h,ch,10)
    if not hot:
        c=c*(1-.4*im[...,None]);pm=poly(w,h,[(0,0),(118,0),(96,h),(0,h)])*im;pc=metal(w,h,paint,seed+7,.7);c=c*(1-pm[...,None])+pc*pm[...,None]
    c=emb(c,tmask(w,h,[(58,h/2+2,L,FS,78,"mm")]),(236,230,210),seed+3,wear=.3)
    c=emb(c,tmask(w,h,[(120+(w-130)/2,h/2+2,t,FS,fit(t,FS,64,w-160),"mm")]),(236,230,210) if hot else BONE,seed+4,wear=.3)
    return withshadow(c,m,10,8)
@functools.lru_cache(None)
def scudo():
    """lo scudo ritagliato dalla bandiera"""
    im=Image.open(QUI/"risorse/bandiera.jpg").convert("RGB");k=im.width/1932
    L=[(966,656),(912,679),(743,683),(724,722),(684,762),(609,776),(609,1050),(620,1125),(650,1205),(700,1287),(770,1362),(850,1416),(966,1472)]
    P=[(x*k,y*k) for x,y in L]+[((1932-x)*k,y*k) for x,y in L[::-1]]
    m=Image.new("L",(im.width*2,im.height*2));ImageDraw.Draw(m).polygon([(a*2,b*2) for a,b in P],fill=255)
    s=im.convert("RGBA");s.putalpha(m.resize(im.size,Image.LANCZOS));return s.crop(tuple(int(v*k) for v in(600,648,1332,1480)))
@functools.lru_cache(None)
def shieldspr(h,glow=None):
    a=scudo();a=a.resize((int(a.width*h/a.height),h),Image.LANCZOS);A=np.array(a).astype(np.float32);return withshadow(np.clip(A[...,:3]*1.25,0,255),A[...,3]/255,12,9,.9)
def put(im,s,cx,cy,p=1.0,rot=0):
    """p 0..1: cade in posizione"""
    if p<=0:return
    if p<1 or rot:
        k=1+.55*(1-p)**2;s=s.resize((int(s.width*k),int(s.height*k)),Image.BILINEAR)
        if p<1:s=s.copy();s.putalpha(s.getchannel("A").point(lambda v:int(v*min(1,p*1.6))))
    x,y=int(cx-s.width/2),int(cy-s.height/2)
    if x<0 or y<0 or x+s.width>im.width or y+s.height>im.height:
        s=s.crop((max(0,-x),max(0,-y),min(s.width,im.width-x),min(s.height,im.height-y)));x,y=max(0,x),max(0,y)
    im.alpha_composite(s,(x,y))
def grade(f,tint=(1.0,.99,.95),con=1.05,sat=.97,seed=0):
    a=np.asarray(f).astype(np.float32);g=cv2.GaussianBlur(a,(0,0),2.2);a=a+(a-g)*.55
    m=a.mean(2,keepdims=True);a=m+(a-m)*sat;a=(a-118)*min(con,1.07)+122;t=np.array(tint);t=1+(t-1)*.6
    return Image.fromarray(np.clip(a*t,0,255).astype(np.uint8)).convert("RGBA")

"""Orme, cartelli, scritte e bruciature delle Trincee. Uso, da prova-luca: python strumenti/trincee_texture.py
Texture 1024x2048: i primi 4 quarti sono quella del magazzino (effetti/texture/dettagli.png), sotto i disegni nuovi. Posizioni in quarti: NUOVI_TRINCEE in effetti/dettagli_trincee.gd. Nomi inventati."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
r=np.random.default_rng(19); F='interfaccia/font/BlackOpsOne-Regular.ttf'
A=Image.new('RGBA',(1024,2048),(0,0,0,0)); A.paste(Image.open('effetti/texture/dettagli.png').convert('RGBA'),(0,0))
def rumore(w,h,base=4,ottave=5):
    out=np.zeros((h,w)); tot=0
    for o in range(ottave):
        k=base*2**o; g=Image.fromarray(r.random((k,max(1,k*w//h))).astype('f4')).resize((w,h),Image.BICUBIC); out+=np.asarray(g)*0.55**o; tot+=0.55**o
    return np.clip(out/tot,0,1)
def passo(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def metti(c,riga,im): A.paste(im,(int(c*256),int(riga*256)))
def consuma(im,quanto=0.3,sporco=0.4):
    v=np.asarray(im).astype(float)/255; h,w=v.shape[:2]; n=rumore(w,h,6); g=rumore(w,h,24,3)
    v[...,3]*=passo(quanto-0.14,quanto+0.02,n*0.6+g*0.4+0.1); v[...,:3]*=(1-sporco+1.1*sporco*rumore(w,h,5))[...,None]; return Image.fromarray((v.clip(0,1)*255).astype('u1'))
def testo(d,x,y,t,dim,c,**k): d.text((x,y),t,font=ImageFont.truetype(F,dim),fill=c+(255,),anchor='mm',**k)
def vuota(w,h,c): return Image.new('RGBA',(w,h),c+(0,))
TERRA=(46,34,25)
im=vuota(512,256,TERRA); d=ImageDraw.Draw(im)   # orme di scarponi, in fila lungo X
for i in range(11):
    x=26+46*i+r.normal(0,4); y=128+(26 if i%2 else -26)+r.normal(0,5); g=r.normal(0,.12); u=np.array((np.cos(g),np.sin(g))); w=np.array((-u[1],u[0])); q=np.array((x,y))
    for a,l,s in((9,13,8.5),(-13,7,7)):
        c=q+u*a; d.polygon([tuple(c+u*l*np.cos(t)+w*s*np.sin(t)) for t in np.linspace(0,6.28,18)],fill=TERRA+(215,))
        for k in range(-1,2): p=c+u*k*l*.55; d.line([tuple(p-w*s*.8),tuple(p+w*s*.8)],fill=(96,82,68,215),width=2)
metti(0,4,im.filter(ImageFilter.GaussianBlur(1.1)))
im=vuota(512,256,TERRA); d=ImageDraw.Draw(im)   # solchi di cingoli
for y in(62,194):
    d.rectangle((0,y-25,512,y+25),fill=TERRA+(150,))
    for x in range(0,512,16): d.rectangle((x,y-24,x+7,y+24),fill=(28,21,16,215))
v=np.asarray(im).astype(float); v[...,3]*=passo(.30,.46,rumore(512,256,5))*np.minimum(1,np.minimum(np.arange(512),511-np.arange(512))/70.)[None]; metti(2,4,Image.fromarray(v.astype('u1')))
im=vuota(256,256,(180,30,24)); d=ImageDraw.Draw(im)   # cartello delle mine
d.rectangle((6,6,249,249),fill=(168,34,26,255)); d.rectangle((16,16,239,239),outline=(236,230,212,255),width=6); testo(d,128,200,'MINE',62,(236,230,212))
d.ellipse((86,34,170,118),fill=(236,230,212,255)); d.rectangle((104,104,152,138),fill=(236,230,212,255)); d.ellipse((98,68,122,94),fill=(120,20,16,255)); d.ellipse((134,68,158,94),fill=(120,20,16,255)); d.polygon([(128,94),(120,108),(136,108)],fill=(120,20,16,255))
for x in(116,128,140): d.line((x,116,x,138),fill=(120,20,16,255),width=3)
metti(0,5,consuma(im,.16,.45))
def legno(w,h):
    a=np.zeros((h,w,4)); f=rumore(w*2,h,3,2)[:, :w]*.3+np.repeat(r.random((h,1)),w,1)*.18+rumore(w,h,20,2)*.2; a[...,:3]=np.array((122,92,60))*(.55+f)[...,None]; a[...,3]=255; return Image.fromarray(a.clip(0,255).astype('u1'))
im=legno(512,128); d=ImageDraw.Draw(im); testo(d,226,46,'PASSO DEL CORVO',43,(232,226,208)); testo(d,226,94,'2117 m',38,(232,226,208)); d.polygon([(440,34),(494,64),(440,94)],fill=(232,226,208,255)); metti(1,5,consuma(im,.10,.35))
im=vuota(512,128,(226,222,208)); testo(ImageDraw.Draw(im),256,62,'BNK-06',118,(226,222,208)); metti(1,5.5,consuma(im,.40,.25))
im=Image.new('RGBA',(256,256),(204,192,158,255)); d=ImageDraw.Draw(im); q=rumore(256,256,3,3)   # carta topografica con le frecce a matita
v=np.asarray(im).astype(float); riga=np.abs((q*16)%1-.5); v[...,:3]*=(1-.34*passo(.10,.02,riga))[...,None]; v[...,:3]=v[...,:3]*(1-.25*passo(.52,.6,q))[...,None]+np.array((70,110,60))*.25*passo(.52,.6,q)[...,None]; im=Image.fromarray(v.clip(0,255).astype('u1')); d=ImageDraw.Draw(im)
d.line([(0,150),(80,138),(150,146),(256,120)],fill=(60,96,140,255),width=6); d.line([(40,210),(96,160),(150,96)],fill=(186,30,24,255),width=6); d.polygon([(150,96),(128,104),(146,122)],fill=(186,30,24,255)); d.line([(214,40),(172,84)],fill=(30,60,140,255),width=6); d.ellipse((170,40,206,76),outline=(186,30,24,255),width=5)
for k in range(1,4): d.line((k*64,0,k*64,256),fill=(90,80,60,90)); d.line((0,k*64,256,k*64),fill=(90,80,60,90))
metti(3,5,consuma(im,.12,.35))
y,x=np.mgrid[0:256,0:256]/255*2-1; q=np.hypot(x,y); an=np.arctan2(y,x)
raggi=np.interp((an+np.pi)/(2*np.pi)*48,np.arange(49),np.r_[(t:=r.random(48)),t[0]]); a=passo(.95,.15,q*(1.15-.55*raggi)+.25*(rumore(256,256,6)-.5)); o=np.zeros((256,256,4)); o[...,:3]=np.array((20,17,15))+np.array((34,24,16))*(q[...,None]*.8); o[...,3]=a*225*passo(1.,.86,q); metti(0,6,Image.fromarray(o.clip(0,255).astype('u1')))
im=vuota(256,256,(120,100,58)); d=ImageDraw.Draw(im)   # erba secca che buca la neve
for _ in range(420):
    c=r.normal(128,40,2); g=r.uniform(0,6.28); l=r.uniform(8,26); k=r.uniform(.6,1.15); d.line([tuple(c),tuple(c+l*np.array((np.cos(g),np.sin(g))))],fill=(int(126*k),int(102*k),int(58*k),235),width=int(r.integers(1,4)))
metti(1,6,im)
im=vuota(256,128,(214,206,184)); d=ImageDraw.Draw(im); testo(d,128,40,'DEPOSITO',40,(214,206,184)); testo(d,128,84,'MUNIZIONI',36,(214,206,184)); metti(2,6,consuma(im,.36,.25))
im=vuota(256,128,(206,198,172)); d=ImageDraw.Draw(im)   # lettere e fogli
for _ in range(5):
    c=np.array((r.uniform(50,206),r.uniform(36,92))); g=r.uniform(0,3.14); u=np.array((np.cos(g),np.sin(g))); w=np.array((-u[1],u[0])); d.polygon([tuple(c+u*s*30+w*t*21) for s,t in((-1,-1),(1,-1),(1,1),(-1,1))],fill=(206,198,172,255),outline=(120,110,88,255))
    for k in range(-2,3): d.line([tuple(c-u*22+w*k*6),tuple(c+u*r.uniform(8,22)+w*k*6)],fill=(70,64,60,255),width=2)
metti(2,6.5,consuma(im,.10,.3))
a=passo(.44,.52,rumore(256,256,4)*passo(1.,.3,q)*1.3); o=np.zeros((256,256,4)); o[...,:3]=np.array((112,142,160))*(.7+.5*rumore(256,256,8,3))[...,None]+90*passo(.03,.0,np.abs(rumore(256,256,5,3)-.5))[...,None]; o[...,3]=a*205; metti(3,6,Image.fromarray(o.clip(0,255).astype('u1')))   # pozza gelata
A.save('effetti/texture/trincee.png'); print(A.size)

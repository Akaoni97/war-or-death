"""Scritte, cartelli, macchie e carte del magazzino in una sola texture 1024x1024. Uso, da prova-luca: python strumenti/dettagli_texture.py
Le posizioni (in quarti di texture) sono le stesse di RIQUADRI in effetti/dettagli.gd."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
r=np.random.default_rng(11); A=Image.new('RGBA',(1024,1024),(0,0,0,0)); F='interfaccia/font/BlackOpsOne-Regular.ttf'; M='interfaccia/font/ShareTechMono-Regular.ttf'
def rumore(w,h,base=4,ottave=5):
    out=np.zeros((h,w)); tot=0
    for o in range(ottave):
        k=base*2**o; g=Image.fromarray(r.random((k,max(1,k*w//h))).astype('f4')).resize((w,h),Image.BICUBIC); out+=np.asarray(g)*0.55**o; tot+=0.55**o
    return np.clip(out/tot,0,1)
def passo(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def metti(col,riga,im): A.paste(im,(int(col*256),int(riga*256)))
def tinta(c,a):
    h,w=a.shape; o=np.zeros((h,w,4)); o[...,:3]=c; o[...,3]=np.clip(a,0,1); return Image.fromarray((o*255).astype('u1'))
def consuma(im,quanto=0.5):
    """Vernice vecchia: buchi e graffi."""
    v=np.asarray(im).astype(float)/255; h,w=v.shape[:2]; n=rumore(w,h,6); g=rumore(w,h,24,3); v[...,3]*=passo(quanto-0.16,quanto+0.02,n*0.6+g*0.4+0.1); return Image.fromarray((v*255).astype('u1'))
def scritta(testo,w,h,c,dim,quanto=0.42):
    im=Image.new('RGBA',(w,h),c+(0,)); d=ImageDraw.Draw(im); d.text((w/2,h/2),testo,font=ImageFont.truetype(F,dim),fill=c+(255,),anchor='mm'); return consuma(im,quanto)

y,x=np.mgrid[0:256,0:256]/255*2-1; d=np.hypot(x,y)
for i in range(2):   # olio: chiazza con schizzi
    n=rumore(256,256,3+i); a=passo(0.0,0.10,0.80-d-0.75*(1-n)+0.18)
    for _ in range(9): px,py=r.uniform(-0.75,0.75,2); q=r.uniform(0.015,0.06); a=np.maximum(a,passo(q,q*0.6,np.hypot(x-px,y-py)))
    metti(i,0,tinta((0.012,0.011,0.012),a*0.88*passo(0.97,0.85,np.maximum(abs(x),abs(y)))))
# gomme: battistrada a spina, si ripete in verticale
u=np.abs(x); v=(y+1)*4; sp=((v+u*1.6)%1.0<0.55)&(u<0.62)&(u>0.06); n=rumore(256,256,5); a=np.asarray(Image.fromarray((sp*255).astype('u1')).filter(ImageFilter.GaussianBlur(2)))/255
metti(2,0,tinta((0.02,0.02,0.022),a*(0.55+0.45*n)))
# cavo: tondo, chiaro in cima
c=np.clip(1-(x/0.34)**2,0,1); o=np.zeros((256,256,4)); o[...,:3]=(0.018+0.11*c**3)[...,None]; o[...,3]=np.maximum(passo(0.36,0.33,abs(x)),0.45*passo(0.75,0.3,abs(x))); metti(3,0,Image.fromarray((o*255).astype('u1')))

def foglio(w,h,fondo): im=Image.new('RGBA',(256,256),fondo+(0,)); d=ImageDraw.Draw(im); d.rectangle((128-w//2,128-h//2,128+w//2,128+h//2),fill=fondo+(255,)); return im,d
im,d=foglio(150,212,(206,203,190)); d.text((128,42),'BOLLA N. 0714',font=ImageFont.truetype(M,19),fill=(40,40,46),anchor='mm')
for i in range(13): d.line((66,64+i*12,66+int(r.uniform(60,122)),64+i*12),fill=(96,97,104),width=3)
d.ellipse((140,186,186,226),outline=(150,40,36),width=4); metti(0,1,im)
im,d=foglio(208,150,(150,176,196)); d.rectangle((36,66,150,170),outline=(40,66,96),width=4); d.line((74,66,74,130),fill=(40,66,96),width=3); d.line((74,130,150,130),fill=(40,66,96),width=3); d.rectangle((164,140,222,192),outline=(40,66,96),width=2)
for i in range(5): d.line((164,68+i*12,222,68+i*12),fill=(62,88,116),width=2)
metti(1,1,im)
im,d=foglio(226,172,(128,92,58)); d.rectangle((15,120,241,136),fill=(158,128,88)); d.line((128,42,128,214),fill=(92,64,40),width=3); d.text((186,72),'FRAGILE',font=ImageFont.truetype(F,19),fill=(70,34,26),anchor='mm')
v=np.asarray(im).astype(float); v[...,:3]*=(0.72+0.5*rumore(256,256,5))[...,None]; metti(2,1,Image.fromarray(v.clip(0,255).astype('u1')))
im=Image.new('RGBA',(256,256),(206,150,20,0)); d=ImageDraw.Draw(im); d.polygon([(20,100),(140,100),(140,44),(238,128),(140,212),(140,156),(20,156)],fill=(206,150,20,255)); metti(3,1,consuma(im,0.44))

metti(0,2,scritta('DEPOSITO 7',512,256,(214,210,196),82,0.36)); metti(2,2,scritta('CARICO',512,256,(206,150,20),118,0.42))
def sporca(im):
    v=np.asarray(im).astype(float); h,w=v.shape[:2]; v[...,:3]*=(0.70+0.45*rumore(w,h,6))[...,None]; return Image.fromarray(v.clip(0,255).astype('u1'))
def cartello(w,h,fondo): im=Image.new('RGBA',(w,h),fondo+(0,)); d=ImageDraw.Draw(im); d.rounded_rectangle((8,8,w-9,h-9),14,fill=fondo+(255,)); return im,d
im,d=cartello(256,256,(222,170,24)); d.polygon([(128,28),(222,184),(34,184)],outline=(18,18,18),width=11); d.polygon([(140,72),(104,126),(128,126),(114,168),(152,114),(128,114)],fill=(18,18,18)); d.text((128,216),'380 VOLT',font=ImageFont.truetype(F,34),fill=(18,18,18),anchor='mm'); metti(0,3,sporca(im))
im,d=cartello(256,256,(214,212,204)); d.rectangle((70,122,176,140),fill=(24,24,24)); d.rectangle((180,122,194,140),fill=(190,70,30)); d.ellipse((38,38,218,218),outline=(176,26,22),width=20); d.line((66,66,190,190),fill=(176,26,22),width=20); metti(1,3,sporca(im))
im,d=cartello(256,128,(18,112,62)); d.text((128,64),'USCITA',font=ImageFont.truetype(F,54),fill=(226,232,222),anchor='mm'); metti(2,3,sporca(im))
im,d=cartello(256,128,(22,62,128)); d.text((128,64),'SERVER',font=ImageFont.truetype(F,54),fill=(224,228,234),anchor='mm'); metti(2,3.5,sporca(im))
im,d=cartello(256,256,(172,26,20)); b=(228,226,218); d.rounded_rectangle((98,84,158,220),16,fill=b); d.rectangle((114,60,142,86),fill=b); d.line((128,62,176,46),fill=b,width=10); d.line((114,70,76,110),fill=b,width=9); d.line((76,108,76,150),fill=b,width=9); metti(3,3,sporca(im))
# strisce a terra dell'area di carico: riga bianca e zebrato giallo, negli spazi liberi sopra e sotto DEPOSITO 7
im=Image.new('RGBA',(512,40),(196,192,178,0)); ImageDraw.Draw(im).rectangle((0,6,511,33),fill=(196,192,178,255)); metti(0,2.02,consuma(im,0.46))
im=Image.new('RGBA',(240,54),(206,150,20,0)); d=ImageDraw.Draw(im)
for i in range(-1,8): d.polygon([(i*36,54),(i*36+18,54),(i*36+48,0),(i*36+30,0)],fill=(206,150,20,255))
metti(0,2.77,consuma(im,0.46))
A.save('effetti/texture/dettagli.png',optimize=True)

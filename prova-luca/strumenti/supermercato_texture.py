"""Insegne, bollini e carte del supermercato. Uso, da prova-luca: python strumenti/supermercato_texture.py
Texture 1024x2048: sopra quella del magazzino (effetti/texture/dettagli.png) tale e quale, sotto i disegni nuovi. Posizioni in quarti: NUOVI in effetti/dettagli_supermercato.gd."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
r=np.random.default_rng(7); F='interfaccia/font/BlackOpsOne-Regular.ttf'; M='interfaccia/font/ShareTechMono-Regular.ttf'
A=Image.new('RGBA',(1024,2048),(0,0,0,0)); A.paste(Image.open('effetti/texture/dettagli.png').convert('RGBA'),(0,0))
def rumore(w,h,base=4,ottave=5):
    out=np.zeros((h,w)); tot=0
    for o in range(ottave):
        k=base*2**o; g=Image.fromarray(r.random((k,max(1,k*w//h))).astype('f4')).resize((w,h),Image.BICUBIC); out+=np.asarray(g)*0.55**o; tot+=0.55**o
    return np.clip(out/tot,0,1)
def passo(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def metti(col,riga,im): A.paste(im,(int(col*256),int(riga*256)))
def consuma(im,quanto=0.40,sporco=0.45):
    v=np.asarray(im).astype(float)/255; h,w=v.shape[:2]; n=rumore(w,h,6); g=rumore(w,h,24,3)
    v[...,3]*=passo(quanto-0.16,quanto+0.02,n*0.6+g*0.4+0.1); v[...,:3]*=(1-sporco+1.1*sporco*rumore(w,h,5))[...,None]; return Image.fromarray((v.clip(0,1)*255).astype('u1'))
def testo(d,x,y,t,dim,c,f=F): d.text((x,y),t,font=ImageFont.truetype(f,dim),fill=c+(255,),anchor='mm')
def pannello(w,h,fondo): im=Image.new('RGBA',(w,h),fondo+(0,)); d=ImageDraw.Draw(im); d.rounded_rectangle((6,6,w-7,h-7),12,fill=fondo+(255,)); return im,d
CREMA=(222,214,190); RO=(158,26,20); VE=(24,96,48); BL=(22,66,120); GI=(214,160,26)
im,d=pannello(1024,256,RO); d.rectangle((6,206,1017,226),fill=GI+(255,)); testo(d,512,112,'MERCATO 7',150,CREMA); metti(0,4,consuma(im,0.20))
im=Image.new('RGBA',(512,256),GI+(0,)); d=ImageDraw.Draw(im); testo(d,256,128,'OFFERTA',104,GI); d.rectangle((20,196,492,210),fill=GI+(255,)); d.rectangle((20,46,492,60),fill=GI+(255,)); metti(0,5,consuma(im,0.42))
for x,y,t,c in [(2,5,'ENTRATA',VE),(3,5,'CASSE',RO),(2,5.5,'FRUTTA',VE),(3,5.5,'PRIVATO',(92,100,112)),(3,7,'SURGELATI',BL),(3,7.5,'UFFICIO',(92,100,112))]:
    im,d=pannello(256,128,c); testo(d,128,64,t,34 if len(t)>8 else 44,CREMA); metti(x,y,consuma(im,0.18))
for i,(t,c) in enumerate([('PASTA',RO),('BIBITE',VE),('CASA',BL),('DOLCI',(150,84,20))]):   # bollini a terra, all'imbocco delle corsie
    im=Image.new('RGBA',(256,256),c+(0,)); d=ImageDraw.Draw(im); d.ellipse((10,10,246,246),fill=c+(255,)); d.ellipse((22,22,234,234),outline=CREMA+(255,),width=5); testo(d,128,104,str(i+1),120,CREMA); testo(d,128,190,t,36,CREMA); metti(i,6,consuma(im,0.36))
y,x=np.mgrid[0:256,0:256]/255*2-1; q=np.hypot(x,y); n=rumore(256,256,3); a=passo(0,0.08,0.80-q-0.75*(1-n)+0.18)   # latte versato
for _ in range(10): px,py=r.uniform(-0.8,0.8,2); k=r.uniform(0.012,0.05); a=np.maximum(a,passo(k,k*0.6,np.hypot(x-px,y-py)))
o=np.zeros((256,256,4)); o[...,:3]=(0.40+0.10*n)[...,None]*np.array([1,.99,.94]); o[...,3]=a*0.62*passo(0.98,0.86,np.maximum(abs(x),abs(y))); metti(0,7,Image.fromarray((o*255).astype('u1')))
im=Image.new('RGBA',(256,256),(196,190,170,0)); d=ImageDraw.Draw(im); d.rectangle((44,20,212,236),fill=(196,190,170,255)); d.rectangle((44,20,212,70),fill=RO+(255,)); testo(d,128,46,'SCONTI',34,CREMA)   # volantino
for i in range(6): X,Y=54+(i%2)*80,80+(i//2)*52; d.rectangle((X,Y,X+68,Y+40),fill=[(180,120,50),(70,110,60),(60,90,130),(150,60,50),(190,170,110),(110,80,120)][i]+(255,)); d.ellipse((X+44,Y+20,X+72,Y+46),fill=GI+(255,))
metti(1,7,consuma(im,0.05,0.35))
im=Image.new('RGBA',(256,256),(200,198,188,0)); d=ImageDraw.Draw(im); d.polygon([(92,14),(164,14),(170,240),(152,232),(134,242),(116,232),(98,242),(88,232)],fill=(200,198,188,255)); testo(d,128,34,'MERCATO 7',14,(50,50,54),M)   # scontrino
for i in range(11): d.line((98,56+i*13,98+int(r.uniform(20,34)),56+i*13),fill=(96,97,104,255),width=3); d.line((146,56+i*13,158,56+i*13),fill=(96,97,104,255),width=3)
testo(d,128,214,'TOT 47,10',14,(50,50,54),M); metti(2,7,im)
A.save('effetti/texture/supermercato.png',optimize=True)

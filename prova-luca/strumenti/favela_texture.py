"""Murales, insegne e manifesti della Favela. Uso, da prova-luca: python strumenti/favela_texture.py
Texture 1024x2048: i primi 4 quarti sono quella del magazzino (effetti/texture/dettagli.png), sotto i disegni nuovi. Posizioni in quarti: NUOVI_FAVELA in effetti/dettagli_favela.gd. Nomi inventati."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
r=np.random.default_rng(8); F='interfaccia/font/BlackOpsOne-Regular.ttf'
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
def cartello(w,h,fondo,t,c,dim,bordo=None):
    im=Image.new('RGBA',(w,h),fondo+(0,)); d=ImageDraw.Draw(im); d.rectangle((5,5,w-6,h-6),fill=fondo+(255,)); d.rectangle((14,14,w-15,h-15),outline=(bordo or c)+(255,),width=5); testo(d,w/2,h/2,t,dim,c); return consuma(im,0.18,0.4)
GI=(244,186,40); BL=(24,62,140); VE=(26,122,62); RO=(196,44,34); BI=(236,230,212); NE=(26,24,26)
metti(0,4,cartello(512,128,GI,'BAR DO MORRO',NE,54)); metti(0,4.5,cartello(512,128,BL,'MERCADINHO',GI,66)); metti(2,4,cartello(512,128,VE,'BARBEARIA',BI,70)); metti(2,4.5,cartello(512,128,BI,'OFICINA',RO,78))
def scritta(w,h,t,dim,c,c2,giro=0):   # bomboletta: contorno, sfumatura, colature
    im=Image.new('RGBA',(w,h),c2+(0,)); a=Image.new('L',(w,h),0); testo2=ImageDraw.Draw(a); f=ImageFont.truetype(F,dim); testo2.text((w/2,h/2),t,font=f,fill=255,anchor='mm',stroke_width=11)
    fuori=np.asarray(a.filter(ImageFilter.GaussianBlur(3))).astype(float)/255; b=Image.new('L',(w,h),0); ImageDraw.Draw(b).text((w/2,h/2),t,font=f,fill=255,anchor='mm'); dentro=np.asarray(b).astype(float)/255; y=np.linspace(0,1,h)[:,None]
    col=np.array(c)[None,None]*(1.1-0.45*y)[...,None]+np.array((250,240,200))[None,None]*(passo(.42,.36,y)*.25)[...,None]; o=np.zeros((h,w,4)); o[...,:3]=np.array(c2)*(1-dentro[...,None])+col*dentro[...,None]; o[...,3]=np.maximum(fuori,dentro)*255
    im=Image.fromarray(o.clip(0,255).astype('u1')); d=ImageDraw.Draw(im)
    for _ in range(14):
        x=int(r.uniform(w*.12,w*.88)); 
        if dentro[int(h*.62),x]>.5: d.line((x,h*.62,x,h*.62+r.uniform(15,h*.28)),fill=c2+(230,),width=int(r.uniform(2,5)))
    return consuma(im.rotate(giro,resample=Image.BICUBIC),0.22,0.25)
metti(0,5,scritta(512,256,'PAZ',170,(232,66,120),(28,22,60),4)); metti(2,5,scritta(512,256,'RUA 7',128,(60,200,190),(22,30,44),-3)); metti(0,6,scritta(512,256,'MORRO',112,(248,176,36),(120,26,22),3))
im=Image.new('RGBA',(256,256),(30,60,120,0)); d=ImageDraw.Draw(im)   # murale: pallone e numero 10
d.ellipse((8,8,248,248),fill=(26,110,64,255)); d.ellipse((8,8,248,248),outline=GI+(255,),width=12); testo(d,128,120,'10',150,GI,stroke_width=6,stroke_fill=(20,40,30)); d.ellipse((164,164,226,226),fill=BI+(255,),outline=NE+(255,),width=4); d.regular_polygon((195,195,14),5,fill=NE+(255,)); metti(2,6,consuma(im,0.26,0.35))
im=Image.new('RGBA',(256,256),(200,190,160,0)); d=ImageDraw.Draw(im)   # manifesti strappati uno sull'altro
for x,y,g,c,t in((78,84,-4,RO,'SHOW'),(170,92,3,BL,'SÁBADO'),(120,176,2,GI,'BAILE')):
    q=Image.new('RGBA',(256,256),c+(0,)); e=ImageDraw.Draw(q); e.rectangle((x-46,y-62,x+46,y+62),fill=BI+(255,)); e.rectangle((x-39,y-55,x+39,y+8),fill=c+(255,)); testo(e,x,y+26,t,20,NE); e.line((x-34,y+44,x+34,y+44),fill=NE+(255,),width=4); im.alpha_composite(q.rotate(g,resample=Image.BICUBIC))
metti(3,6,consuma(im,0.36,0.4))
def macchia(c,lim,scala):
    y,x=np.mgrid[0:256,0:256]/255*2-1; q=np.hypot(x,y); a=passo(lim,lim+.12,rumore(256,256,scala)*passo(1.,.35,q)*1.25); o=np.zeros((256,256,4)); o[...,:3]=np.array(c)*(.7+.6*rumore(256,256,16,3))[...,None]; o[...,3]=a*230; return Image.fromarray(o.clip(0,255).astype('u1'))
metti(0,7,macchia((58,74,26),.42,5)); metti(1,7,macchia((116,84,52),.40,4))   # erba, terra riportata
im=Image.new('RGBA',(256,256),(120,110,96,0)); d=ImageDraw.Draw(im)   # rifiuti schiacciati
for _ in range(26):
    x,y=r.normal(128,44,2); a=r.uniform(8,24); b=r.uniform(6,14); g=r.uniform(0,3.14); c=[(150,140,118),(168,44,36),(36,84,150),(196,182,150),(200,160,50),(70,66,62)][int(r.integers(6))]; u=np.array((np.cos(g),np.sin(g))); w=np.array((-u[1],u[0])); d.polygon([tuple(np.array((x,y))+u*a*i+w*b*j) for i,j in((-1,-1),(1,-1),(1,1),(-1,1))],fill=c+(255,))
metti(2,7,consuma(im,0.1,0.5))
im=Image.new('RGBA',(256,256),(230,226,214,0)); d=ImageDraw.Draw(im); d.ellipse((12,12,244,244),outline=(230,226,214,255),width=9); d.ellipse((120,120,136,136),fill=(230,226,214,255)); metti(3,7,consuma(im,0.44,0.2))   # cerchio di gesso del campetto
A.save('effetti/texture/favela.png'); print(A.size)

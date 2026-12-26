"""Scritte, orme, solchi, paglia, unghiate e manifesti dell'Avamposto. Uso, da prova-luca: python strumenti/avamposto_texture.py
Texture 1024x5376: i primi 17 quarti sono quella dell'Incursione, sotto i disegni nuovi. Posizioni in quarti: NUOVI_AVAMPOSTO in effetti/dettagli_avamposto.gd."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
r=np.random.default_rng(1226); F='interfaccia/font/BlackOpsOne-Regular.ttf'; M='interfaccia/font/ShareTechMono-Regular.ttf'
A=Image.new('RGBA',(1024,5120),(0,0,0,0)); A.paste(Image.open('effetti/texture/incursione.png').convert('RGBA'),(0,0))
def rumore(w,h,base=4,ottave=5):
    out=np.zeros((h,w)); tot=0
    for o in range(ottave):
        k=base*2**o; g=Image.fromarray(r.random((max(2,k*h//w),k)).astype('f4')).resize((w,h),Image.BICUBIC); out+=np.asarray(g)*0.55**o; tot+=0.55**o
    return np.clip(out/tot,0,1)
def passo(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def metti(col,riga,im): A.paste(im,(int(col*256),int(riga*256)))
def arr(rgb,a): o=np.zeros(a.shape+(4,)); o[...,:3]=rgb; o[...,3]=np.clip(a,0,1); return Image.fromarray((o.clip(0,1)*255).astype('u1'))
def consuma(im,quanto,sporco):
    v=np.asarray(im).astype(float)/255; h,w=v.shape[:2]; n=rumore(w,h,6); g=rumore(w,h,24,3)
    v[...,3]*=passo(quanto-.16,quanto+.02,n*.6+g*.4+.1); v[...,:3]*=(1-sporco+1.1*sporco*rumore(w,h,5))[...,None]; return Image.fromarray((v.clip(0,1)*255).astype('u1'))
def pennello(righe,dim,c,w,h,g=0,cola=8,f=F):   # vernice a mano: lettere storte, sbavature che colano
    im=Image.new('RGBA',(w,h),c+(0,)); d=ImageDraw.Draw(im); y=h/2-(len(righe)-1)*dim*.52
    for t in righe:
        fo=ImageFont.truetype(f,dim); x=w/2-d.textlength(t,font=fo)/2
        for ch in t:
            l=d.textlength(ch,font=fo); q=Image.new('RGBA',(int(l)+30,dim+40),c+(0,)); ImageDraw.Draw(q).text((15,14),ch,font=fo,fill=c+(255,)); q=q.rotate(r.uniform(-6,6),resample=Image.BICUBIC); im.alpha_composite(q,(int(max(0,x-15)),int(max(0,y-dim*.6-14+r.uniform(-4,4))))); x+=l
        for k in range(cola): x0=r.uniform(w*.14,w*.86); y0=y+dim*.28; d.line((x0,y0,x0+r.uniform(-1,1),y0+r.uniform(10,h*.24)),fill=c+(210,),width=int(r.integers(2,4)))
        y+=dim*1.05
    if g: im=im.rotate(g,resample=Image.BICUBIC)
    return im
yy,xx=np.mgrid[0:256,0:256]/255*2-1; q=np.hypot(xx,yy); y2,x2=np.mgrid[0:256,0:512]/np.array([255,511])[:,None,None]*2-1
# riga 17: scritte grandi sul legno
metti(0,17,consuma(pennello(['NESSUNO','È MORTO QUI'],62,(196,188,168),512,256,2,9),.30,.25)); metti(2,17,consuma(pennello(['ULTIMA','DIFESA'],84,(150,26,18),512,256,-2,12),.30,.25))
# riga 18: scritte strette, tacche delle notti, freccia
metti(0,18,consuma(pennello(['NON APRITE'],66,(150,26,18),512,128,1,7),.28,.2)); metti(0,18.5,consuma(pennello(['SPARA ALLA TESTA'],46,(196,188,168),512,128,-1,4),.28,.2))
im=Image.new('RGBA',(256,256),(0,0,0,0)); d=ImageDraw.Draw(im)
for g in range(6):
    x=26+(g%3)*76; y=34+(g//3)*104; [d.line((x+i*13+r.uniform(-2,2),y+r.uniform(-4,4),x+i*13+r.uniform(-2,2),y+72+r.uniform(-4,4)),fill=(206,200,184,235),width=4) for i in range(4 if g<5 else 3)]
    if g<5: d.line((x-8,y+58,x+50,y+14),fill=(206,200,184,235),width=4)
metti(2,18,consuma(im,.22,.2))
o=np.zeros((256,256))   # unghiate nel legno
for i in range(4): c=-.42+.28*i; o=np.maximum(o,passo(.045,.012,np.abs(xx-c-.16*yy-.05*np.sin(yy*3+i)))*passo(-.92+.1*i,-.6,yy)*passo(.92-.12*i,.45,yy))
metti(3,18,arr(np.array([.46,.35,.23])*(.6+.5*rumore(256,256,20)[...,None]),o*.9))
# riga 19: solchi delle gomme, paglia
n=rumore(512,256,5); a=np.zeros((256,512))
for c in(-.46,.46): b=passo(.24,.17,np.abs(y2-c-.03*np.sin(x2*4))); t=.55+.45*(np.abs(np.modf((x2*15+np.abs(y2-c)*7)%1)[0]-.5)<.27); a=np.maximum(a,b*t)
a*=passo(1.,.62,np.abs(x2))*passo(.24,.52,n); metti(0,19,arr(np.array([.050,.038,.027]),a*.85))
for k in range(2):
    im=Image.new('RGBA',(512,512),(120,92,44,0)); d=ImageDraw.Draw(im)
    for i in range([900,420][k]):
        x,y=256+r.normal(0,[86,100][k],2); g=r.uniform(0,6.28); l=r.uniform(12,38); c=np.array((186,148,74))*r.uniform(.55,1.12); d.line((x-l*np.cos(g),y-l*np.sin(g),x+l*np.cos(g),y+l*np.sin(g)),fill=tuple(int(v) for v in c)+(255,),width=int(r.integers(2,5)))
    metti(2+k,19,im.resize((256,256),Image.LANCZOS))
# manifesti e fogli attaccati: evacuazione, disperso, carta con le istruzioni
def foglio(w,h,c): im=Image.new('RGBA',(256,256),(0,0,0,0)); d=ImageDraw.Draw(im); x=(256-w)//2; y=(256-h)//2; d.rectangle((x+4,y+5,x+w+4,y+h+5),fill=(0,0,0,90)); d.rectangle((x,y,x+w,y+h),fill=c+(255,)); return im,d,x,y
def T(d,x,y,t,s,c,f=F): d.text((x,y),t,font=ImageFont.truetype(f,s),fill=c+(255,),anchor='mm')
im,d,x,y=foglio(170,226,(188,172,128)); d.rectangle((x,y,x+170,y+44),fill=(140,30,22,255)); T(d,128,y+22,'AVVISO',32,(222,210,180)); T(d,128,y+66,'EVACUAZIONE',21,(40,36,30)); [d.rectangle((x+16,y+86+i*13,x+16+int(r.uniform(90,138)),y+91+i*13),fill=(70,62,50,255)) for i in range(8)]; T(d,128,y+208,'ORE 06:00',21,(140,30,22));
E1=consuma(im,.16,.45)
im,d,x,y=foglio(150,200,(206,200,184)); T(d,128,y+24,'DISPERSO',26,(150,26,18)); d.rectangle((x+30,y+44,x+120,y+134),fill=(70,72,72,255)); d.ellipse((x+56,y+56,x+94,y+100),fill=(150,140,126,255)); d.pieslice((x+38,y+98,x+112,y+172),180,360,fill=(112,110,104,255)); d.rectangle((x+30,y+134,x+120,y+176),fill=(206,200,184,255)); [d.rectangle((x+18,y+146+i*12,x+130-i*16,y+151+i*12),fill=(80,76,68,255)) for i in range(4)]
E2=consuma(im,.16,.4)
A2=A
# orme di chi si trascina
im=Image.new('L',(512,256),0); d=ImageDraw.Draw(im)
A=Image.new('RGBA',(1024,5376),(0,0,0,0)); A.paste(A2,(0,0))
metti(0,20,E1); metti(1,20,E2)
for i in range(22):
    x=20+i*22+r.uniform(-4,4); y=128+(26 if i%2 else -26)+r.uniform(-7,7); w=30 if i%2 else 46; q2=Image.new('L',(70,40),0); e=ImageDraw.Draw(q2); e.rounded_rectangle((8,12,8+w*.62,26),7,fill=int(r.uniform(120,210))); e.rounded_rectangle((12+w*.62,13,12+w,25),5,fill=int(r.uniform(110,190))); q2=q2.rotate(r.uniform(-14,14)); im.paste(255,(int(x),int(y-20)),q2)
v=np.asarray(im)/255.*passo(.24,.5,rumore(512,256,8)); v=np.maximum(v,.45*passo(.05,.02,np.abs(y2-.22-.05*np.sin(x2*7)))*passo(.2,.5,rumore(512,256,7))); metti(2,20,arr(np.array([.045,.034,.025]),v*passo(1.,.8,np.abs(x2))))
A.save('effetti/texture/avamposto.png',optimize=True); print(A.size)

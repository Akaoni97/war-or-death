"""Insegne, finestre, crepe, lavagna e carte degli Uffici. Uso, da prova-luca: python strumenti/uffici_texture.py
Texture 1024x3072: i primi 4 quarti sono quella del magazzino (effetti/texture/dettagli.png), sotto i disegni nuovi. Posizioni in quarti: NUOVI_UFFICI in effetti/dettagli_uffici.gd."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
r=np.random.default_rng(21); F='interfaccia/font/BlackOpsOne-Regular.ttf'; M='interfaccia/font/ShareTechMono-Regular.ttf'
A=Image.new('RGBA',(1024,3072),(0,0,0,0)); A.paste(Image.open('effetti/texture/dettagli.png').convert('RGBA'),(0,0))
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
def pannello(w,h,fondo,o=6): im=Image.new('RGBA',(w,h),fondo+(0,)); d=ImageDraw.Draw(im); d.rounded_rectangle((o,o,w-o-1,h-o-1),10,fill=fondo+(255,)); return im,d
def arr(rgb,a): o=np.zeros(a.shape+(4,)); o[...,:3]=rgb; o[...,3]=np.clip(a,0,1); return Image.fromarray((o.clip(0,1)*255).astype('u1'))
CREMA=(222,216,198); OTTONE=(176,138,66); NOTTE=(22,32,46); VE=(22,96,56); RO=(150,30,22); GR=(70,78,88)
im,d=pannello(1024,256,NOTTE); d.rectangle((26,26,997,229),outline=OTTONE+(255,),width=5); testo(d,512,112,'UFFICI 7',142,OTTONE); testo(d,512,202,'DIREZIONE GENERALE',34,CREMA); metti(0,4,consuma(im,0.18,0.35))
im=Image.new('RGBA',(512,512),OTTONE+(0,)); d=ImageDraw.Draw(im); d.ellipse((14,14,498,498),fill=(30,38,50,255)); d.ellipse((14,14,498,498),outline=OTTONE+(255,),width=16); d.ellipse((54,54,458,458),outline=OTTONE+(255,),width=5)
for i in range(24):
    a=i*np.pi/12; d.line((256+206*np.cos(a),256+206*np.sin(a),256+(222 if i%2 else 238)*np.cos(a),256+(222 if i%2 else 238)*np.sin(a)),fill=OTTONE+(255,),width=5)
testo(d,256,262,'7',290,OTTONE); metti(0,5,consuma(im,0.34,0.5))   # stemma sul marmo dell'atrio
for x,y,t,c in [(2,5,'ARCHIVIO',GR),(3,5,'RIUNIONI',GR),(2,5.5,'OPEN SPACE',GR),(3,5.5,'RECEPTION',NOTTE),(2,6,'SCALE',VE),(3,6,'DIREZIONE',NOTTE),(2,6.5,'GUASTO',RO),(3,6.5,'ASCENSORE',GR)]:
    im,d=pannello(256,128,c); d.rectangle((16,16,239,111),outline=CREMA+(255,),width=3); testo(d,128,64,t,32 if len(t)>8 else 40,CREMA); metti(x,y,consuma(im,0.16,0.35))
im=Image.new('RGBA',(256,256),(200,196,184,0))   # mucchietto di fogli
for i in range(7):
    q=Image.new('RGBA',(256,256),(200,196,184,0)); d=ImageDraw.Draw(q); t=int(r.uniform(168,212)); d.rectangle((92,78,164,178),fill=(t,t-4,t-16,255))
    for k in range(9): d.line((99,88+k*9,99+int(r.uniform(28,58)),88+k*9),fill=(110,110,114,255),width=2)
    q=q.rotate(r.uniform(0,360),center=(128,128),resample=Image.BICUBIC); im.alpha_composite(q.transform((256,256),Image.AFFINE,(1,0,r.uniform(-62,62),0,1,r.uniform(-62,62))))
metti(0,7,im)
im,d=pannello(512,256,(196,200,198),8); d.rounded_rectangle((8,8,503,247),10,outline=(120,124,126,255),width=9)   # lavagna: il piano dell'assalto
d.rectangle((40,46,250,196),outline=(40,60,120,255),width=4); d.line((110,46,110,196),fill=(40,60,120,255),width=4); d.line((110,120,250,120),fill=(40,60,120,255),width=4); d.line((180,120,180,196),fill=(40,60,120,255),width=4)
d.line((56,172,92,172,92,86,150,86),fill=(180,34,26,255),width=5); d.polygon([(150,74),(172,86),(150,98)],fill=(180,34,26,255))
for x,y in((206,84),(226,164)): d.line((x-10,y-10,x+10,y+10),fill=(180,34,26,255),width=5); d.line((x+10,y-10,x-10,y+10),fill=(180,34,26,255),width=5)
for i,h in enumerate((34,58,46,90,70,24)): d.rectangle((286+i*30,196-h,306+i*30,196),fill=[(40,60,120,255),(28,110,60,255)][i%2])
d.line((280,198,474,198),fill=(40,44,50,255),width=4); testo(d,376,66,'TURNO 7 - ORE 03:40',19,(40,44,50),M); testo(d,144,222,'PIANO TERRA',18,(40,44,50),M); metti(1,7,consuma(im,0.06,0.2))
def crepa(dim,rami):
    im=Image.new('L',(dim,dim),0); d=ImageDraw.Draw(im)
    def ramo(x,y,a,l,w):
        while l>0:
            a+=r.uniform(-.55,.55); p=r.uniform(8,20); X,Y=x+p*np.cos(a),y+p*np.sin(a); d.line((x,y,X,Y),fill=255,width=max(1,int(w))); x,y=X,Y; l-=p; w*=.965
            if l>40 and r.random()<.17: ramo(x,y,a+r.choice([-1,1])*r.uniform(.5,1.2),l*.55,w*.7)
    for a in rami: ramo(dim/2,dim/2,a,dim*.50,5)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(.8)))/255.
y,x=np.mgrid[0:256,0:256]/255*2-1; q=np.hypot(x,y); metti(3,7,arr(np.array([.045,.042,.04]),crepa(256,(.3,2.2,3.9,5.2))*passo(1.,.8,q)*.9))
def finestra(seme):   # citta di notte dietro il vetro sfondato
    g=np.random.default_rng(seme); o=np.zeros((256,512,3)); yy=np.linspace(0,1,256)[:,None]; o[:]=np.array([.020,.035,.070])*(1-yy)[...,None]+np.array([.090,.110,.150])*yy[...,None]; im=Image.fromarray((o*255).astype('u1')); d=ImageDraw.Draw(im); X=0
    while X<512:
        w=int(g.uniform(34,80)); h=int(g.uniform(60,170)); d.rectangle((X,256-h,X+w,256),fill=(8,10,16))
        for a in range(X+6,X+w-6,11):
            for b in range(256-h+8,250,14):
                if g.random()<.13: d.rectangle((a,b,a+5,b+7),fill=[(120,92,46),(72,88,104)][int(g.random()<.4)])
        X+=w+int(g.uniform(0,10))
    v=np.asarray(im).astype(float)/255; v+=.045*passo(.40,.5,np.abs((np.mgrid[0:256,0:512][1]*.6+np.mgrid[0:256,0:512][0])/300%1-.5))[...,None]; im=Image.fromarray((v.clip(0,1)*255).astype('u1')).convert('RGBA'); d=ImageDraw.Draw(im)
    for _ in range(2):   # buco nel vetro: nero, con le punte chiare
        cx,cy=g.uniform(70,440),g.uniform(60,190); n=13; R=g.uniform(36,80); pt=[(cx+R*g.uniform(.45,1.25)*np.cos(t),cy+R*g.uniform(.45,1.25)*np.sin(t)) for t in np.linspace(0,6.28,n,False)]; d.polygon(pt,fill=(3,4,7,255)); d.line(pt+pt[:1],fill=(122,142,156,255),width=2)
        for px,py in pt[::2]: d.line((px,py,px+(px-cx)*g.uniform(.4,1.1),py+(py-cy)*g.uniform(.4,1.1)),fill=(92,110,124,255),width=1)
    c=(104,106,104,255); d.rectangle((0,0,511,255),outline=c,width=13); d.rectangle((250,0,262,255),fill=c); return im
metti(0,8,finestra(3)); metti(2,8,finestra(8))
im,d=pannello(256,256,(112,82,50),10); d.rectangle((10,10,245,245),outline=(66,46,28,255),width=9)   # bacheca
for i in range(8): X,Y=26+(i%4)*52,30+(i//4)*100+int(r.uniform(-6,14)); c=[(206,202,188),(196,182,96),(150,176,190),(190,126,112)][i%4]; d.rectangle((X,Y,X+42,Y+int(r.uniform(50,78))),fill=c+(255,)); d.ellipse((X+17,Y-2,X+25,Y+6),fill=(170,30,24,255)); [d.line((X+6,Y+14+k*9,X+34,Y+14+k*9),fill=(92,92,96,255),width=2) for k in range(4)]
metti(0,9,consuma(im,0.05,0.35))
for i in range(2):   # quadri astratti, storti sul muro
    im,d=pannello(256,256,(36,30,24),14); d.rectangle((34,34,221,221),fill=[(168,150,118),(60,86,98)][i]+(255,))
    for k in range(6): X,Y=r.uniform(44,150,2); d.rectangle((X,Y,X+r.uniform(24,68),Y+r.uniform(18,68)),fill=[(140,52,34),(40,58,76),(196,152,64),(90,104,80)][k%4]+(255,))
    metti(1+i,9,consuma(im,0.03,0.4))
im=Image.new('RGBA',(256,256),(200,200,194,0)); d=ImageDraw.Draw(im); d.ellipse((20,20,236,236),fill=(204,202,192,255)); d.ellipse((20,20,236,236),outline=(38,40,44,255),width=14)   # orologio fermo alle 3:40
for i in range(12): a=i*np.pi/6; d.line((128+82*np.cos(a),128+82*np.sin(a),128+94*np.cos(a),128+94*np.sin(a)),fill=(38,40,44,255),width=7)
d.line((128,128,128+50*np.sin(1.92),128-50*np.cos(1.92)),fill=(30,30,34,255),width=10); d.line((128,128,128+74*np.sin(4.19),128-74*np.cos(4.19)),fill=(30,30,34,255),width=7); metti(3,9,consuma(im,0.05,0.3))
yy,xx=np.mgrid[0:512,0:512]/511*2-1; q=np.hypot(xx,yy); n=rumore(512,512,3); g=rumore(512,512,40,3)   # calcinacci: polvere e pezzetti
a=passo(0,.30,.82-q-.62*(1-n)+.16)*(.34+.5*passo(.42,.6,g)); im=arr(np.array([.40,.385,.36])*(.65+.6*g)[...,None],a); d=ImageDraw.Draw(im)
for _ in range(150):
    X,Y=r.normal(256,92,2); k=r.uniform(2,9); t=int(r.uniform(74,134)); pt=[(X+k*r.uniform(.6,1.3)*np.cos(u),Y+k*r.uniform(.6,1.3)*np.sin(u)) for u in np.linspace(0,6.28,6,False)]; d.polygon([(X_+2,Y_+3) for X_,Y_ in pt],fill=(18,18,20,200)); d.polygon(pt,fill=(t,t-3,t-9,255))
metti(0,10,im)
y,x=np.mgrid[0:256,0:256]/255*2-1; q=np.hypot(x,y); n=rumore(256,256,3); k=.80-q-.7*(1-n)+.16; metti(2,10,arr(np.array([.10,.075,.045]),(.30*passo(0,.1,k)+.40*passo(0,.02,k)*passo(.09,.03,k))*passo(1.,.85,np.maximum(abs(x),abs(y)))))   # alone d'acqua
im=Image.new('RGBA',(256,256),(120,140,150,0)); d=ImageDraw.Draw(im)   # vetri rotti: opachi, senza luccichio
for _ in range(46):
    X,Y=r.normal(128,46,2); k=r.uniform(4,15); a=r.uniform(0,6.28); t=r.uniform(.7,1.2); d.polygon([(X+k*np.cos(a+u)*v,Y+k*np.sin(a+u)*v) for u,v in((0,1.2),(1.9,.7),(3.6,.9))],fill=(int(96*t),int(116*t),int(124*t),int(r.uniform(110,200))))
metti(3,10,im)
im=Image.new('RGBA',(256,256),(170,168,158,0)); d=ImageDraw.Draw(im); d.polygon([(22,22),(234,22),(234,150),(196,172),(206,234),(22,234)],fill=(150,148,140,255))   # pannello di controsoffitto caduto
for _ in range(420): X,Y=r.uniform(26,230,2); d.point((X,Y),fill=(84,82,78,255)); d.point((X+1,Y),fill=(84,82,78,255))
v=np.asarray(im).copy(); v[...,3]=np.where(v[...,3]>0,255,0); d=ImageDraw.Draw(im); d.line([(22,22),(234,22),(234,150),(196,172),(206,234),(22,234),(22,22)],fill=(92,90,86,255),width=4); metti(2,11,consuma(im,0.02,0.4))
im=Image.new('RGBA',(256,256),(150,120,66,0)); d=ImageDraw.Draw(im); d.polygon([(40,60),(126,48),(130,206),(44,214)],fill=(164,132,74,255)); d.polygon([(130,48),(218,64),(212,214),(130,206)],fill=(148,118,64,255)); d.polygon([(136,62),(206,74),(200,200),(136,194)],fill=(200,196,182,255)); d.line((130,48,130,206),fill=(96,74,38,255),width=4)
for i in range(8): d.line((146,84+i*13,146+int(r.uniform(26,46)),88+i*13),fill=(110,110,114,255),width=2)
metti(3,11,im)
A.save('effetti/texture/uffici.png',optimize=True)

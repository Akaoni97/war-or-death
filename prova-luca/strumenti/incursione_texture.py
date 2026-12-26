"""Mattoni scoperti, piano dell'assalto, finestre sprangate, scritte e stracci dell'Incursione. Uso, da prova-luca: python strumenti/incursione_texture.py
Texture 1024x4352: i primi 12 quarti sono quella degli Uffici, sotto i disegni nuovi. Posizioni in quarti: NUOVI_INCURSIONE in effetti/dettagli_incursione.gd."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
r=np.random.default_rng(88); F='interfaccia/font/BlackOpsOne-Regular.ttf'; M='interfaccia/font/ShareTechMono-Regular.ttf'
A=Image.new('RGBA',(1024,4352),(0,0,0,0)); A.paste(Image.open('effetti/texture/uffici.png').convert('RGBA'),(0,0))
def rumore(w,h,base=4,ottave=5):
    out=np.zeros((h,w)); tot=0
    for o in range(ottave):
        k=base*2**o; g=Image.fromarray(r.random((max(2,k*h//w),k)).astype('f4')).resize((w,h),Image.BICUBIC); out+=np.asarray(g)*0.55**o; tot+=0.55**o
    return np.clip(out/tot,0,1)
def passo(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def metti(col,riga,im): A.paste(im,(int(col*256),int(riga*256)))
def testo(d,x,y,t,dim,c,f=F,a=255): d.text((x,y),t,font=ImageFont.truetype(f,dim),fill=c+(a,),anchor='mm')
def arr(rgb,a): o=np.zeros(a.shape+(4,)); o[...,:3]=rgb; o[...,3]=np.clip(a,0,1); return Image.fromarray((o.clip(0,1)*255).astype('u1'))
def consuma(im,quanto,sporco):
    v=np.asarray(im).astype(float)/255; h,w=v.shape[:2]; n=rumore(w,h,6); g=rumore(w,h,24,3)
    v[...,3]*=passo(quanto-.16,quanto+.02,n*.6+g*.4+.1); v[...,:3]*=(1-sporco+1.1*sporco*rumore(w,h,5))[...,None]; return Image.fromarray((v.clip(0,1)*255).astype('u1'))
# il piano: planimetria al centro, foto, foglietti e filo rosso
im=Image.new('RGBA',(512,256),(96,74,48,255)); d=ImageDraw.Draw(im); d.rectangle((0,0,511,255),outline=(52,38,24,255),width=10)
d.rectangle((150,44,362,212),fill=(150,176,190,255)); b=(28,52,96,255); d.rectangle((166,62,346,194),outline=b,width=4); d.line((256,62,256,112),fill=b,width=4); d.line((256,140,256,194),fill=b,width=4); d.rectangle((250,112,262,140),outline=(180,30,22,255),width=4)
for x,y in((186,84),(186,166),(222,128),(326,84),(326,166),(292,128)): d.ellipse((x-6,y-6,x+6,y+6),outline=(180,30,22,255) if x>256 else b,width=3)
d.line((196,128,240,128),fill=(180,30,22,255),width=4); d.polygon([(238,118),(252,128),(238,138)],fill=(180,30,22,255)); P=[]
for x,y,k in((26,30,0),(84,34,1),(30,104,2),(88,120,0),(34,182,1),(384,28,2),(440,36,0),(380,104,1),(438,112,2),(392,178,0),(446,186,1)):
    q=Image.new('RGBA',(70,70),(0,0,0,0)); e=ImageDraw.Draw(q)
    if k==0: e.rectangle((8,8,56,60),fill=(196,192,178,255)); e.rectangle((12,12,52,46),fill=(46,48,50,255)); e.ellipse((25,16,39,32),fill=(116,108,98,255)); e.rectangle((19,32,45,46),fill=(80,78,72,255))
    elif k==1: e.rectangle((10,8,54,60),fill=(200,198,184,255)); [e.line((15,14+i*6,48-(i*7)%13,14+i*6),fill=(90,90,94,255),width=2) for i in range(7)]
    else: e.rectangle((12,12,52,50),fill=(200,180,80,255)); [e.line((17,20+i*8,46-(i*9)%14,20+i*8),fill=(70,60,30,255),width=2) for i in range(4)]
    q=q.rotate(r.uniform(-9,9),resample=Image.BICUBIC); im.alpha_composite(q,(x-6,y-6)); P.append((x+26,y+4))
for i,j in((0,1),(1,3),(2,4),(5,6),(6,8),(7,9),(9,10)): d.line((*P[i],*P[j]),fill=(176,24,18,255),width=2)
for i,c in((3,(186,166)),(1,(186,84)),(5,(326,84)),(7,(326,166))): d.line((*P[i],*c),fill=(176,24,18,255),width=2)
for p in P: d.ellipse((p[0]-4,p[1]-4,p[0]+4,p[1]+4),fill=(196,34,26,255))
metti(0,12,consuma(im,0.,.35))
# finestra sprangata: assi inchiodate, luce fredda che filtra
for k in range(2):
    im=Image.new('RGBA',(256,256),(70,72,72,255)); d=ImageDraw.Draw(im); d.rectangle((16,16,239,239),fill=[(96,128,160,255),(168,120,64,255)][k])
    for i in range(5):
        q=Image.new('RGBA',(300,60),(0,0,0,0)); e=ImageDraw.Draw(q); c=tuple(int(v*r.uniform(.75,1.1)) for v in(112,82,54)); e.rectangle((6,8,293,8+int(r.uniform(34,42))),fill=c+(255,)); [e.line((8,14+j*7,290,14+j*7+r.uniform(-3,3)),fill=tuple(int(v*.8) for v in c)+(255,),width=1) for j in range(4)]
        for x in(20,30,268,278): e.ellipse((x-3,24,x+3,30),fill=(30,28,26,255))
        q=q.rotate(r.uniform(-5,5),resample=Image.BICUBIC,center=(150,30)); im.alpha_composite(q.crop((22,0,278,60)),(0,4+i*46))
    metti(2+k,12,consuma(im,0.,.4))
# tappeto liso
im=Image.new('RGBA',(512,256),(0,0,0,0)); d=ImageDraw.Draw(im); d.rectangle((14,14,497,241),fill=(92,32,26,255))
for o,c in((24,(150,116,62)),(34,(40,44,58)),(54,(150,116,62)),(60,(92,32,26))): d.rectangle((o,o,511-o,255-o),fill=c+(255,))
for i in range(5):
    x=108+i*74; d.polygon([(x,80),(x+30,128),(x,176),(x-30,128)],fill=(40,44,58,255)); d.polygon([(x,98),(x+18,128),(x,158),(x-18,128)],fill=(168,132,74,255))
for y in range(16,240,5): d.line((2,y,14,y+r.uniform(-2,2)),fill=(150,136,108,255),width=2); d.line((497,y,509,y+r.uniform(-2,2)),fill=(150,136,108,255),width=2)
metti(0,13,consuma(im,.36,.55))
# telo di plastica e stracci
yy,xx=np.mgrid[0:256,0:256]/255*2-1; q=np.hypot(xx,yy)
n=rumore(256,256,3,3); pieghe=.5+.5*np.sin(xx*9+yy*4+n*9); v=.36+.26*pieghe+.05*rumore(256,256,9); metti(2,13,arr(np.dstack([v*.82,v*.90,v*.86]),passo(.98,.90,np.maximum(np.abs(xx),np.abs(yy))+.32*(n-.5))*.78))
n=rumore(256,256,3,2); v=.20+.20*(.5+.5*np.sin(yy*13+xx*5+n*10))+.08*rumore(256,256,20); metti(3,13,arr(np.dstack([v*1.02,v*.92,v*.74]),passo(.72,.66,q+.7*(rumore(256,256,3)-.5))))
# intonaco caduto: sotto ci sono i mattoni
for k in range(2):
    w=256; im=Image.new('RGB',(w,w),(128,122,112)); d=ImageDraw.Draw(im)
    for j in range(16):
        for i in range(-1,7): x=i*42+(21 if j%2 else 0); c=np.array((168,112,84))*r.uniform(.72,1.14); d.rectangle((x+2,j*17+2,x+39,j*17+14),fill=tuple(int(t) for t in c))
    v=np.asarray(im)/255.*(.72+.5*rumore(w,w,9)[...,None]); m=q+1.1*(rumore(w,w,3)-.5); a=passo(.74,.70,m); bordo=passo(.80,.74,m)-a
    metti(k,14,arr(v*(1-bordo[...,None])+np.array([.50,.49,.46])*bordo[...,None],np.maximum(a,bordo)))
# raffica nel muro
o=np.zeros((256,256)); s=np.zeros((256,256)); pts=[(-.75+.17*i+r.normal(0,.04),-.25+.055*i+r.normal(0,.13)) for i in range(10)]
for x,y in pts: t=np.hypot(xx-x,yy-y); R=r.uniform(.045,.07); o=np.maximum(o,passo(R,R*.6,t)); s=np.maximum(s,passo(R*2.7,R*1.4,t+.05*(rumore(256,256,14,3)-.5)))
v=np.array([.50,.48,.45])*(1-o[...,None])+.02; metti(2,14,arr(v,s*.92))
# scritte a stampino e a spray
def stampino(t,c,dim,w=256,h=128): im=Image.new('RGBA',(w,h),c+(0,)); testo(ImageDraw.Draw(im),w//2,h//2,t,dim,c); return consuma(im,.38,.2)
metti(3,14,stampino('STANZA 1',(196,206,212),48)); metti(3,14.5,stampino('STANZA 2',(214,196,160),48))
def spray(t,c,dim,w,h,g): im=Image.new('RGBA',(w,h),c+(0,)); testo(ImageDraw.Draw(im),w//2,h//2,t,dim,c,M); im=im.rotate(g,resample=Image.BICUBIC); al=im.split()[3].filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(1.6)); im=Image.new('RGBA',(w,h),c+(255,)); im.putalpha(al); return im
im=spray('NESSUNO ESCE',(150,24,18),74,512,128,2); d=ImageDraw.Draw(im); [d.line((x,74,x+r.uniform(-1,1),74+r.uniform(20,50)),fill=(150,24,18,220),width=3) for x in r.uniform(40,470,12)]; metti(0,15,im)
im=Image.new('RGBA',(512,128),(0,0,0,0)); d=ImageDraw.Draw(im)
for g in range(9):   # i giorni contati sul muro
    x=26+g*52; [d.line((x+i*9+r.uniform(-2,2),34+r.uniform(-4,4),x+i*9+r.uniform(-2,2),92+r.uniform(-4,4)),fill=(210,206,196,230),width=3) for i in range(4 if g<8 else 2)]
    if g<8: d.line((x-5,84,x+34,42),fill=(210,206,196,230),width=3)
metti(0,15.5,consuma(im,.2,.2))
# bossoli e sangue vecchio trascinato
im=Image.new('RGBA',(256,256),(0,0,0,0)); d=ImageDraw.Draw(im)
for i in range(46):
    x,y=128+r.normal(0,48,2); a=r.uniform(0,6.28); c=(int(r.uniform(150,196)),int(r.uniform(108,140)),52,255); e=(x+15*np.cos(a),y+15*np.sin(a)); d.line((x+2,y+3,e[0]+2,e[1]+3),fill=(8,8,8,120),width=7); d.line((x,y,*e),fill=c,width=6); d.line((x,y-1,*e),fill=(230,196,120,255),width=1)
metti(2,15,im)
a=np.zeros((256,256))
for i in range(9): c=r.uniform(-.32,.32); a=np.maximum(a,np.exp(-((yy-c-.12*np.sin(xx*2.2+i*.3))/r.uniform(.03,.09))**2)*passo(-.95,-.6,xx)*passo(r.uniform(.2,.95),r.uniform(-.2,.1),xx))
a=np.maximum(a,passo(.36,.24,np.hypot(xx+.62,yy)+.35*(rumore(256,256,4)-.5))); metti(3,15,arr(np.array([.085,.018,.014]),a*(.62+.5*rumore(256,256,12))))
# passi e trascinamenti verso la porta, grata di scolo
yy2,xx2=np.mgrid[0:256,0:512]/np.array([255,511])[:,None,None]*2-1; n=rumore(512,256,4); im=Image.new('L',(512,256),0); d=ImageDraw.Draw(im)
for i in range(46):   # impronte
    x=r.uniform(20,490); y=128+r.normal(0,34); q=Image.new('L',(40,40),0); e=ImageDraw.Draw(q); e.rounded_rectangle((8,14,24,25),5,fill=int(r.uniform(90,190))); e.rounded_rectangle((27,15,34,24),3,fill=int(r.uniform(90,190))); [e.line((k,12,k,28),fill=0,width=1) for k in range(10,24,4)]; q=q.rotate(r.uniform(-24,24)); im.paste(255,(int(x),int(y)),q)
a=np.asarray(im)/255.*passo(.30,.55,rumore(512,256,8)); a=np.maximum(a*.8,.62*passo(1.,.1,np.abs(yy2)+.7*(n-.5))*passo(1.,.7,np.abs(xx2))); metti(0,16,arr(np.array([.075,.068,.060]),a))
im=Image.new('RGBA',(256,256),(0,0,0,0)); d=ImageDraw.Draw(im); d.rounded_rectangle((8,8,247,247),10,fill=(74,74,72,255)); d.rectangle((26,26,229,229),fill=(6,6,7,255)); [d.rectangle((26,y,229,y+9),fill=(92,90,86,255)) for y in range(34,226,22)]; d.rectangle((122,26,133,229),fill=(84,82,78,255)); metti(2,16,consuma(im,0.,.5))
A.save('effetti/texture/incursione.png',optimize=True)

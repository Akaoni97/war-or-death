"""Cartelli, radiografie, manifesti, sangue secco e scritte a terra dell'Ospedale. Uso, da prova-luca: python strumenti/ospedale_texture.py
Texture 1024x3328: i primi 4 quarti sono quella del magazzino (effetti/texture/dettagli.png), qualche disegno viene dagli uffici, il resto e nuovo. Posizioni in quarti: NUOVI_OSPEDALE in effetti/dettagli_ospedale.gd.
La croce e bianca su verde o verde su bianco: quella rossa e un emblema protetto dalle Convenzioni di Ginevra."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
r=np.random.default_rng(505); F='interfaccia/font/BlackOpsOne-Regular.ttf'; M='interfaccia/font/ShareTechMono-Regular.ttf'
A=Image.new('RGBA',(1024,3328),(0,0,0,0)); A.paste(Image.open('effetti/texture/dettagli.png').convert('RGBA'),(0,0)); U=Image.open('effetti/texture/uffici.png').convert('RGBA')
def rumore(w,h,base=4,ottave=5):
    out=np.zeros((h,w)); tot=0
    for o in range(ottave):
        k=base*2**o; g=Image.fromarray(r.random((k,max(1,k*w//h))).astype('f4')).resize((w,h),Image.BICUBIC); out+=np.asarray(g)*0.55**o; tot+=0.55**o
    return np.clip(out/tot,0,1)
def passo(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def metti(col,riga,im): A.paste(im,(int(col*256),int(riga*256)))
def consuma(im,quanto=0.18,sporco=0.40):
    v=np.asarray(im).astype(float)/255; h,w=v.shape[:2]; n=rumore(w,h,6); g=rumore(w,h,24,3)
    v[...,3]*=passo(quanto-0.16,quanto+0.02,n*0.6+g*0.4+0.1); v[...,:3]*=(1-sporco+1.1*sporco*rumore(w,h,5))[...,None]; return Image.fromarray((v.clip(0,1)*255).astype('u1'))
def testo(d,x,y,t,dim,c,f=F): d.text((x,y),t,font=ImageFont.truetype(f,dim),fill=c+(255,),anchor='mm')
def pannello(w,h,fondo,o=6): im=Image.new('RGBA',(w,h),fondo+(0,)); d=ImageDraw.Draw(im); d.rounded_rectangle((o,o,w-o-1,h-o-1),10,fill=fondo+(255,)); return im,d
def arr(rgb,a): o=np.zeros(a.shape+(4,)); o[...,:3]=rgb; o[...,3]=np.clip(a,0,1); return Image.fromarray((o.clip(0,1)*255).astype('u1'))
def croce(d,x,y,l,c): k=l*.36; d.rectangle((x-l,y-k,x+l,y+k),fill=c+(255,)); d.rectangle((x-k,y-l,x+k,y+l),fill=c+(255,))
def griglia(w,h): y,x=np.mgrid[0:h,0:w]; return x/(w-1)*2-1,y/(h-1)*2-1
CREMA=(226,222,206); VE=(16,92,56); PE=(18,74,84); BLU=(26,62,112); RO=(150,32,24); GR=(74,82,88); GI=(204,158,40); BI=(214,214,204); NE=(26,28,30)
# insegna grande
im,d=pannello(1024,256,PE); d.rectangle((24,24,999,231),outline=CREMA+(255,),width=5); d.rounded_rectangle((48,48,208,208),14,fill=BI+(255,)); croce(d,128,128,60,VE); testo(d,606,106,'OSPEDALE CIVILE',75,CREMA); testo(d,612,188,'PADIGLIONE 5 - SEMPRE APERTO',34,CREMA); metti(0,4,consuma(im,.17,.38))
# cartelli dei reparti
def scala(d,x,y): d.line([(x-26,y+20),(x-10,y+20),(x-10,y+7),(x+4,y+7),(x+4,y-6),(x+18,y-6),(x+18,y-20),(x+30,y-20)],fill=CREMA+(255,),width=6)
def trifoglio(d,x,y):
    for k in range(3): d.pieslice((x-30,y-30,x+30,y+30),k*120+60-30+180,k*120+60+30+180,fill=NE+(255,))
    d.ellipse((x-9,y-9,x+9,y+9),fill=GI+(255,)); d.ellipse((x-5,y-5,x+5,y+5),fill=NE+(255,))
S=[('CORSIA A',None,VE,CREMA),('CORSIA B',None,VE,CREMA),('TERAPIA','INTENSIVA',BLU,CREMA),('PRONTO','SOCCORSO',RO,CREMA),('SALE','OPERATORIE',PE,CREMA),('+FARMACIA',None,VE,CREMA),('ACCETTAZIONE',None,GR,CREMA),('/SCALE',None,VE,CREMA),
   ('ASCENSORE',None,GR,CREMA),('FUORI','SERVIZIO',RO,CREMA),('SILENZIO',None,BLU,CREMA),('*RAGGI X',None,GI,NE),('OSSIGENO','NON FUMARE',BI,RO),('OBITORIO',None,GR,CREMA),('CALDAIA',None,GI,NE),('ARCHIVIO',None,GR,CREMA)]
for i,(a,b,c,t) in enumerate(S):
    im,d=pannello(256,128,c); d.rectangle((15,15,240,112),outline=t+(255,),width=3); dx=0
    if a[0] in '+/*': dx=25; {'+':lambda:croce(d,41,64,18,CREMA),'/':lambda:scala(d,52,64),'*':lambda:trifoglio(d,50,64)}[a[0]](); a=a[1:]
    if b: testo(d,128,44,a,34,t); testo(d,128,84,b,34 if len(b)<10 else 29,t)
    else: testo(d,128+dx,64,a,(38 if len(a)<9 else 31 if len(a)<10 else 23) if not dx else (36 if len(a)<7 else 28),t)
    metti(i%4,5+(i//4)*.5,consuma(im,.15,.36))
# sangue secco: pozza strisciata, scia di uno trascinato, orme che svaniscono
def sangue(a,g): return arr(np.stack([.215-.115*g,.030-.012*g,.022-.008*g],-1),a)
x,y=griglia(256,256); q=np.hypot(x*1.05,y*1.25); n=rumore(256,256,5); k=q+1.05*(n-.5); a=passo(.55,.52,k); im=sangue(a*(.70+.28*passo(.1,.5,rumore(256,256,4))),passo(.44,.53,k)*.9+.4*rumore(256,256,9)); d=ImageDraw.Draw(im)
for _ in range(46): k=r.uniform(0,6.28); e=r.uniform(.60,.96)*128; s=r.uniform(1,4.5); X,Y=128+e*np.cos(k),128+e*np.sin(k); d.ellipse((X-s,Y-s*.8,X+s,Y+s*.8),fill=(44,8,6,225))
metti(0,7,im)
x,y=griglia(512,256); fili=np.asarray(Image.fromarray((r.random((86,3))).astype('f4')).resize((512,256),Image.BICUBIC)); onda=.16*np.sin(x*2.6)+.05*np.sin(x*7.1); w=.30+.07*np.sin(x*4.+1.); a=passo(w+.05,w-.10,np.abs(y-onda))*passo(.30,.62,fili*.75+.35*rumore(512,256,5)+.10-.30*np.maximum(0,x-.1))*passo(-1.,-.86,x)*passo(1.,.55,x)
metti(1,7,sangue(a*.88,.35+.5*fili))
im=Image.new('RGBA',(256,256),(52,9,7,0)); d=ImageDraw.Draw(im)
for i in range(5):
    X=26+50*i; Y=128+(30 if i%2 else -30)+r.normal(0,4); g=r.normal(0,.13); u=np.array((np.cos(g),np.sin(g))); w=np.array((-u[1],u[0])); c0=np.array((X,Y)); al=int(225*(1-.17*i))
    for a,l,s in((10,14,9),(-15,7,7.5)):
        c=c0+u*a; d.polygon([tuple(c+u*l*np.cos(t)+w*s*np.sin(t)) for t in np.linspace(0,6.28,18)],fill=(52,9,7,al))
        for k in range(-1,2): p=c+u*k*l*.55; d.line([tuple(p-w*s),tuple(p+w*s)],fill=(52,9,7,al//4),width=2)
v=np.asarray(im).astype(float); v[...,3]*=passo(.26,.46,rumore(256,256,8)); metti(3,7,Image.fromarray(v.astype('u1')))
# radiografie
x,y=griglia(256,256); s=np.zeros((256,256)); s+=.50*np.exp(-(x/.10)**2)*passo(-1.,-.6,y); s+=.35*np.exp(-((x+.14)/.30)**2-((y-.25)/.34)**2)
for k in range(8): c=-.62+.165*k; larg=.42+.045*k; yy=c+.30*(np.abs(x)/larg)**2; s+=.34*np.exp(-((y-yy)/.028)**2)*passo(larg+.12,larg-.05,np.abs(x))*passo(.05,.14,np.abs(x))
s+=.42*np.exp(-((y+.74-.12*np.abs(x))/.035)**2)*passo(.75,.6,np.abs(x)); s+=.26*passo(.55,.95,np.abs(x)+.25*passo(0,1,y))+.30*passo(.62,.95,y+.22*np.abs(x)); s=np.clip(s*(.9+.2*rumore(256,256,12)),0,1)
im=arr(np.stack([.05+.62*s,.10+.70*s,.14+.74*s],-1),np.ones((256,256))); d=ImageDraw.Draw(im); testo(d,218,26,'DX',22,(196,214,218),M); d.rectangle((0,0,255,255),outline=(12,18,22,255),width=9); d.ellipse((92,150,104,162),fill=(236,244,244,255)); metti(0,8,im)   # torace, con una scheggia dentro
im=Image.new('L',(256,256),0); d=ImageDraw.Draw(im)
for i,(px,py,ang,ll) in enumerate(((78,150,-118,(38,30,20)),(100,112,-101,(50,34,22)),(128,104,-90,(56,38,24)),(156,110,-79,(50,34,22)),(182,126,-64,(40,26,18)))):
    p=np.array((px,py),float); g=np.radians(ang); u=np.array((np.cos(g),np.sin(g))); b=np.array((128+(px-128)*.35,206.)); d.line([tuple(b),tuple(p)],fill=170,width=11)
    for l in ll: d.line([tuple(p+u*5),tuple(p+u*(l-3))],fill=196,width=9); d.ellipse((p[0]-7,p[1]-7,p[0]+7,p[1]+7),fill=214); p=p+u*l
d.rectangle((112,212,128,256),fill=176); d.rectangle((134,212,150,256),fill=176); d.ellipse((100,190,158,220),fill=150)
s=np.asarray(im.filter(ImageFilter.GaussianBlur(2.2)))/255.; c=np.asarray(im.filter(ImageFilter.GaussianBlur(13)))/255.; s=np.clip(s*.9+c*.45,0,1); im=arr(np.stack([.05+.62*s,.10+.70*s,.14+.74*s],-1),np.ones((256,256))); d=ImageDraw.Draw(im); testo(d,34,26,'SN',22,(196,214,218),M); d.rectangle((0,0,255,255),outline=(12,18,22,255),width=9); metti(1,8,im)   # mano
# tabella della vista
im,d=pannello(256,256,(222,220,208),10); y=36
for t,k in(('E',62),('F P',44),('T O Z',34),('L P E D',26),('P E C F D',19),('E D F C Z P',14)): testo(d,128,y+k*.42,t,k,NE); y+=k*.92+6
metti(2,8,consuma(im,.05,.28))
# manifesto: lavarsi le mani
im,d=pannello(256,256,(34,104,112),8); d.rectangle((22,22,233,178),fill=(226,222,206,255)); d.polygon([(70,150),(60,112),(74,104),(88,120),(88,64),(102,64),(106,102),(110,52),(124,52),(126,100),(134,58),(148,60),(146,106),(158,78),(170,84),(160,132),(146,164),(92,166)],fill=(206,160,122,255),outline=(96,66,48,255))
for X,Y in((182,48),(200,72),(188,98),(206,118)): d.polygon([(X,Y-14),(X+9,Y+2),(X,Y+11),(X-9,Y+2)],fill=(58,132,176,255))
testo(d,128,196,'LAVATI',34,CREMA); testo(d,128,226,'LE MANI',30,CREMA); metti(3,8,consuma(im,.08,.36))
# tavola anatomica
im,d=pannello(256,256,(214,204,176),10); c=(166,72,56,255); o=(214,196,160,255); d.ellipse((108,26,148,74),fill=c); d.rectangle((119,70,137,86),fill=c); d.polygon([(82,88),(174,88),(160,160),(148,176),(108,176),(96,160)],fill=c)
for v in(-1,1): d.line([(128+v*44,94),(128+v*62,142),(128+v*70,186)],fill=c,width=15); d.line([(128+v*13,172),(128+v*18,212),(128+v*18,240)],fill=c,width=19)
d.line((128,84,128,170),fill=o,width=5); [d.arc((100-k*2,86+k*13,156+k*2,112+k*13),200,340,fill=o,width=3) for k in range(5)]; d.ellipse((122,104,146,128),fill=(112,24,24,255))
for X,Y,x1 in((60,60,112),(196,120,146),(200,70,150),(56,160,100)): d.line((X,Y,x1,Y+6),fill=(60,52,44,255),width=2); [d.line((X-(22 if X<128 else 0),Y-5+j*5,X+(0 if X<128 else 24),Y-5+j*5),fill=(60,52,44,255),width=2) for j in range(3)]
metti(0,9,consuma(im,.08,.40))
for n,(X,Y,w,h) in {(1,9):(0,9,1,1),(2,9):(3,9,1,1),(3,9):(0,7,1,1),(0,10):(0,10,2,2),(2,10):(2,10,1,1),(3,10):(3,10,1,1),(3,11):(3,11,1,1),(2,12):(3,7,1,1)}.items(): metti(n[0],n[1],U.crop((X*256,Y*256,(X+w)*256,(Y+h)*256)))   # bacheca, orologio, fogli, calcinacci, alone, vetri, cartella, crepa: dagli uffici
# garze e bende
im=Image.new('RGBA',(256,256),(190,186,170,0)); d=ImageDraw.Draw(im)
for _ in range(5):
    X,Y=r.uniform(60,196,2); g=r.uniform(0,3.14); u=np.array((np.cos(g),np.sin(g))); w=np.array((-u[1],u[0])); c=np.array((X,Y)); t=int(r.uniform(170,212)); d.polygon([tuple(c+u*s*28+w*z*28) for s,z in((-1,-1),(1,-1),(1,1),(-1,1))],fill=(t,t-3,t-16,245))
    for k in range(-3,4): d.line([tuple(c-u*27+w*k*8),tuple(c+u*27+w*k*8)],fill=(t-26,t-29,t-42,255),width=1); d.line([tuple(c-w*27+u*k*8),tuple(c+w*27+u*k*8)],fill=(t-26,t-29,t-42,255),width=1)
    if r.random()<.7: p=c+r.normal(0,8,2); k=r.uniform(8,15); d.ellipse((p[0]-k,p[1]-k*.8,p[0]+k,p[1]+k*.8),fill=(74,14,10,240))
t=np.linspace(0,1,90); X=28+t*200; Y=150+44*np.sin(t*7.5); pt=list(zip(X,Y)); d.line(pt,fill=(202,198,180,250),width=17); d.line([(a,b-7) for a,b in pt],fill=(158,154,138,255),width=2); d.line([(a,b+7) for a,b in pt],fill=(158,154,138,255),width=2); d.ellipse((208,150,248,190),fill=(208,204,188,255),outline=(140,136,120,255),width=3); d.ellipse((222,164,234,176),fill=(120,116,104,255)); metti(2,11,im)
# scritta a terra
im=Image.new('RGBA',(512,256),(206,176,74,0)); d=ImageDraw.Draw(im); testo(d,256,100,'AMBULANZE',70,(206,176,74)); d.rectangle((8,168,503,184),fill=(206,176,74,255)); d.rectangle((8,16,503,32),fill=(206,176,74,255)); testo(d,256,216,'LASCIARE LIBERO',40,(206,176,74)); metti(0,12,consuma(im,.40,.30))
# pozza d'acqua: scura e quasi opaca, non deve sembrare una trappola
x,y=griglia(256,256); q=np.hypot(x,y); n=rumore(256,256,3); k=.70-q-.60*(1-n)+.14; metti(3,12,arr(np.array([.030,.040,.052]),.62*passo(0,.10,k)))
A.save('effetti/texture/ospedale.png',optimize=True); print(A.size)

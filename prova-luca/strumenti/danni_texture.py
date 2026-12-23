"""Fori e rotture del magazzino, 4x2 riquadri da 256. Uso, da prova-luca: python strumenti/danni_texture.py
Riga 0: muro, legno, metallo, sacco. Riga 1: muro rotto (due), pavimento, squarcio nel legno. Ordine uguale a RIQUADRI in effetti/danni.gd."""
import numpy as np
from PIL import Image
r=np.random.default_rng(23); A=np.zeros((512,1024,4)); y,x=np.mgrid[0:256,0:256]/255*2-1; d=np.hypot(x,y); ang=np.arctan2(y,x)
def rumore(base=4,ottave=5,n=256):
    out=np.zeros((n,n)); tot=0
    for o in range(ottave):
        k=base*2**o; out+=np.asarray(Image.fromarray(r.random((k,k)).astype('f4')).resize((n,n),Image.BICUBIC))*0.55**o; tot+=0.55**o
    return np.clip(out/tot,0,1)
def passo(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def bordo(raggio,forza,base=4): return d-raggio-(rumore(base)-0.5)*forza      # sotto zero = dentro
def metti(c,l,col,a): A[l*256:(l+1)*256,c*256:(c+1)*256,:3]=np.clip(col,0,1); A[l*256:(l+1)*256,c*256:(c+1)*256,3]=np.clip(a,0,1)*passo(1.0,0.93,np.maximum(abs(x),abs(y)))
def misto(a,b,t): return a*(1-t[...,None])+b*t[...,None]
def pieno(*c): return np.ones((256,256,3))*np.array(c)
def crepe(quante,lung,spess):
    m=np.zeros((256,256))
    for i in range(quante):
        px=py=0.0; a=i*2*np.pi/quante+r.uniform(-0.4,0.4); L=r.uniform(0.6,1)*lung; n=22
        for k in range(n):
            a+=r.uniform(-0.45,0.45); px+=np.cos(a)*L/n; py+=np.sin(a)*L/n; s=spess*(1-k/n)+0.006; m=np.maximum(m,passo(s*1.6,s*0.6,np.hypot(x-px,y-py)))
    return m
def muro(raggio,cr,foro):
    b=bordo(raggio,raggio*1.3); g=rumore(10); c=misto(pieno(.80,.78,.74)*(0.75+0.45*g[...,None]),pieno(.45,.41,.37)*(0.6+0.8*g[...,None]),passo(-0.08,-0.26,b))
    luce=passo(0.10,-0.02,b)*passo(-0.10,0.0,b)*passo(0.4,-0.4,-y); c=c*(1+0.5*luce[...,None]); f=bordo(foro,foro*0.9,6); c=misto(c,pieno(.015,.013,.012),passo(0.05,-0.03,f)); k=crepe(cr,0.92,0.016); a=passo(0.03,-0.02,b); return misto(c,pieno(.05,.045,.04),k*(1-a)),np.maximum(a,k*0.85)
metti(0,0,*muro(0.50,5,0.15)); metti(0,1,*muro(0.70,9,0.10)); metti(1,1,*muro(0.62,11,0.12))
xs=x; b=np.hypot(x*0.62,y*1.5)-0.34-(np.asarray(Image.fromarray(rumore(6)).resize((900,256)).crop((0,0,256,256)))-0.5)*0.55   # legno: schegge lungo la fibra
def legno(b,foro): g=rumore(12); c=misto(pieno(.74,.55,.34)*(0.75+0.5*g[...,None]),pieno(.03,.018,.01),passo(foro,foro-0.12,b)); return c,passo(0.03,-0.03,b)
metti(1,0,*legno(b,-0.10)); metti(3,1,*legno(np.hypot(x*0.9,y*1.7)-0.62-(rumore(5)-0.5)*0.8,-0.14))
g=rumore(8); an=passo(0.44,0.36,d)*passo(0.20,0.30,d); c=misto(pieno(.05,.05,.055),pieno(.80,.81,.84)*(0.6+0.7*g[...,None]),an); metti(2,0,c,np.maximum(passo(0.46,0.38,d+(g-0.5)*0.12),0.55*passo(0.8,0.4,d+(g-0.5)*0.4)))
b=bordo(0.34,0.35,7); metti(3,0,misto(pieno(.55,.47,.32)*(0.7+0.6*g[...,None]),pieno(.05,.04,.03),passo(-0.10,-0.2,b)),passo(0.03,-0.04,b))
b=bordo(0.48,0.6); metti(2,1,misto(pieno(.46,.45,.43)*(0.6+0.8*g[...,None]),pieno(.05,.048,.045),passo(-0.10,-0.30,b)),passo(0.03,-0.03,b))
Image.fromarray((A*255).astype('u1')).save('effetti/texture/danni.png',optimize=True)

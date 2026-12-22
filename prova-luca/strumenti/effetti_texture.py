"""Texture degli effetti, disegnate da zero (numpy + PIL). Uso, da prova-luca: python strumenti/effetti_texture.py"""
import numpy as np
from PIL import Image
D='effetti/texture/'; r=np.random.default_rng(7)

def rumore(n,ottave=5,base=3):
    out=np.zeros((n,n)); tot=0
    for o in range(ottave):
        k=base*2**o; g=Image.fromarray(r.random((k,k)).astype('f4')).resize((n,n),Image.BICUBIC); p=0.55**o; out+=np.asarray(g)*p; tot+=p
    return np.clip(out/tot,0,1)
def griglia(n):
    y,x=np.mgrid[0:n,0:n]/(n-1)*2-1; return x,y,np.hypot(x,y),np.arctan2(y,x)
def passo(a,b,v): t=np.clip((v-a)/(b-a),0,1); return t*t*(3-2*t)
def salva(nome,l,a): Image.fromarray((np.dstack([l,l,l,a]).clip(0,1)*255).astype('u1')).save(D+nome,optimize=True)

n=256; x,y,d,ang=griglia(n)
# fumo: nuvola frastagliata, piu chiara in alto
m=rumore(n); f=rumore(n,6,5)
a=passo(0.0,0.62,1-d-0.42*(1-m)-0.12*(1-f)); a*=passo(1.0,0.8,d)
salva('fumo.png',np.clip(0.62+0.42*f-0.26*passo(-0.6,0.8,y),0,1),a)
# lampo: nucleo e punte irregolari
punte=np.zeros_like(d)
for k in range(9):
    t=r.random()*6.283; L=0.45+0.5*r.random(); w=0.05+0.06*r.random(); u=x*np.cos(t)+y*np.sin(t); v=-x*np.sin(t)+y*np.cos(t)
    punte=np.maximum(punte,np.exp(-(v/(w*np.clip(1-u/L,0.02,1)))**2)*passo(L,0,u)*(u>0))
salva('lampo.png',np.ones_like(d),np.clip(np.exp(-(d/0.2)**2)+punte*0.9,0,1)*passo(1,0.85,d))
# alone morbido
salva('alone.png',np.ones_like(d),np.clip(1-d,0,1)**2.2)
# bruciatura a terra: centro nero e schizzi
s=rumore(n,3,9); raggi=np.asarray(Image.fromarray(r.random((1,64)).astype('f4')).resize((1024,1),Image.BICUBIC))[0]
bordo=0.6+0.3*raggi[((ang+np.pi)/6.2832*1023).astype(int)]+0.25*(rumore(n,3,4)-0.5)
a=passo(1.0,0.45,d/bordo)*(0.62+0.5*s)
salva('bruciatura.png',0.05+0.10*f*passo(0.1,0.5,d),np.clip(a,0,0.92)*passo(1,0.9,d))

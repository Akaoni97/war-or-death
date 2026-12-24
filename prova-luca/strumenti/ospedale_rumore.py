"""Il rumore dei muri dell'ospedale, che si ripete senza giunture: una lettura di texture al posto di decine di conti per punto. Uso, da prova-luca: python strumenti/ospedale_rumore.py
R macchie, G grana, B crepe (0 sulla crepa), A colature verticali. Ogni canale va da 0 a 1 in parti uguali: la soglia 0.8 prende il 20 per cento."""
import numpy as np
from PIL import Image
from scipy.spatial import cKDTree
N=256; CREPA=.056; r=np.random.default_rng(5); kx,ky=np.meshgrid(np.fft.fftfreq(N)*N,np.fft.fftfreq(N)*N); f=np.hypot(kx,ky); f[0,0]=1
def onda(forma): return np.fft.ifft2(np.fft.fft2(r.normal(size=(N,N)))*forma).real
def pari(v): o=np.empty(N*N); o[np.argsort(v.ravel())]=np.linspace(0,1,N*N); return o.reshape(N,N)
macchie=pari(onda(np.where(f<2,.25,1)*f**-1.45)); grana=pari(onda((f>18)*np.exp(-(f/75)**2)))
g,h=onda(f**-1.8),onda(f**-1.8); g/=g.std(); h/=h.std()
semi=r.random((26,2)); semi=np.concatenate([semi+(i,j) for i in(-1,0,1) for j in(-1,0,1)]); y,x=np.mgrid[0:N,0:N]/N
d,i=cKDTree(semi).query(np.stack([x+.012*g,y+.012*h],-1),k=5); lontane=np.linalg.norm(semi[i[...,1:]]-semi[i[...,:1]],axis=-1)
crepe=np.clip(((d[...,1:]**2-d[...,:1]**2)/(2*lontane)).min(-1)/CREPA,0,1)   # distanza vera dalla crepa: con la differenza tra i due semi, dove le crepe si sfiorano veniva una macchia nera
colature=pari(onda((np.abs(kx)>3)*np.exp(-(np.abs(kx)/30)**2)/(1+(ky/2.2)**2)))
Image.fromarray((np.stack([macchie,grana,crepe,colature],-1)*255).round().astype('u1')).save('effetti/texture/ospedale_rumore.png')

# Erzeugt aus NASA-Karten: erde_tag, erde_daten (R=Wolken G=Nachtlichter B=Meer) als Vorstufe fuer erde_backen.py,
# dazu mond, milchstrasse und sterne.bin
import sys, numpy as np, OpenEXR
from PIL import Image
from scipy import ndimage as nd
Image.MAX_IMAGE_PIXELS=None
q,z=sys.argv[1],sys.argv[2]
def lade(n,gr,mode='RGB'): return np.asarray(Image.open(f'{q}/{n}').convert(mode).resize(gr,Image.LANCZOS)).astype(np.float32)/255
G=(4096,2048)
tag=lade('tag.jpg',G)
r,g,b=tag[...,0],tag[...,1],tag[...,2]
meer=np.clip((b-np.maximum(r,g)*1.05)*30,0,1)*np.clip((0.35-r)*12,0,1)
meer=nd.gaussian_filter(nd.median_filter(meer,5),0.8)
# Etwas mehr Farbe, Meer etwas blauer und heller: Das Original ist auf einem kleinen Bildschirm sehr dunkel.
grau=tag.mean(2,keepdims=True); f=np.clip(grau+(tag-grau)*1.25,0,1)**0.88
f=f*(1-meer[...,None])+np.stack([f[...,0]*0.9+0.005,f[...,1]*1.05+0.02,f[...,2]*1.1+0.06],2)*meer[...,None]
Image.fromarray((np.clip(f,0,1)*255).astype(np.uint8)).save(f'{z}/erde_tag.png')
w=lade('wolken.jpg',G,'L'); w=np.clip((w-0.06)/0.86,0,1)**0.9
# Feine Struktur, da die Karte nur 2048 breit ist
rng=np.random.default_rng(3); n=sum(nd.gaussian_filter(rng.standard_normal((2048,4096)),s,mode='wrap')*s for s in (1.2,2.5,5))
n/=n.std(); w=np.clip(w+w*(1-w)*n*0.16,0,1)
na=np.clip((lade('nacht.jpg',G,'L')-0.09)/0.8,0,1)**1.1
Image.fromarray((np.stack([w,na,meer],2)*255).astype(np.uint8)).save(f'{z}/erde_daten.png')
m=lade('mond.jpg',(2048,1024)); h=lade('mondhoehe.jpg',(2048,1024),'L')
Image.fromarray((np.clip(m*1.05,0,1)*255).astype(np.uint8)).save(f'{z}/mond.png')
def exr(n):
    with OpenEXR.File(f'{q}/{n}') as d: return np.asarray(d.channels()['RGB'].pixels,dtype=np.float32)[...,:3]
mw=exr('milch.exr'); print('Milch',mw.shape,mw.max(),np.percentile(mw,[50,90,99]))
mw=mw.reshape(1024,2,2048,2,3).mean((1,3)); mw=nd.gaussian_filter(mw,(2.2,2.2,0),mode='wrap')
mw=np.clip((mw-np.percentile(mw,30))/np.percentile(mw,99.7),0,1)**(1/1.9)*0.62
Image.fromarray((mw*255).astype(np.uint8)).save(f'{z}/milchstrasse.png')
s=exr('sterne.exr'); l=s.sum(2); print('Sterne',s.shape,l.max())
# Helligkeit je Stern: Summe im 5x5-Feld um jedes oertliche Maximum
su=nd.uniform_filter(l,5,mode='wrap')*25; mx=(l==nd.maximum_filter(l,7,mode='wrap'))&(l>0)
H,W=l.shape; y,x=np.nonzero(mx); lat=(0.5-(y+.5)/H)*np.pi
hell=su[y,x]*np.cos(lat) # Flaechentreue: nahe den Polen verteilt die Karte einen Stern auf mehr Pixel
o=np.argsort(-hell)
nehm=[];orte=np.zeros((0,3))
# Laengengrad: Kartenmitte = 0h, Rektaszension waechst nach links
lon=(0.5-(x+.5)/W)*2*np.pi
d=np.stack([np.cos(lat)*np.cos(lon),np.sin(lat),-np.cos(lat)*np.sin(lon)],1).astype(np.float32)
for i in o:
    if len(nehm)>=2600: break
    if len(nehm) and (d[nehm]@d[i]).max()>0.99999: continue
    nehm.append(i)
nehm=np.array(nehm); fa=np.stack([nd.uniform_filter(s[...,k],5,mode='wrap')[y[nehm],x[nehm]] for k in range(3)],1); fa/=fa.max(1,keepdims=True)
mag=-2.5*np.log10(hell[nehm]/hell[nehm[0]]); print('Groessenklassen',mag[[0,1,5,50,500,-1]])
print('hellste: RA h, Dekl', [(round(float((lon[i]*12/np.pi)%24),2),round(float(np.degrees(lat[i])),1)) for i in nehm[:8]])
np.concatenate([d[nehm],mag[:,None].astype(np.float32),fa.astype(np.float32)],1).astype('<f4').tofile(f'{z}/sterne.bin')

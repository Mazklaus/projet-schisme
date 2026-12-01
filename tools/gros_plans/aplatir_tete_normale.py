# Aplatit la normale (128,128,255) sur la tête et le cou d un buste peint : la tête porte sa
# propre lumière, Light2D ne doit pas relire une ancienne arête (QA 01/12, Vaskar).
# usage : aplatir_tete_normale.py buste.png buste_normal.png sortie.png [apercu.png]
import sys, numpy as np
from PIL import Image, ImageFilter
# usage: aplatir_tete.py buste.png normal.png sortie.png [apercu.png]
b=np.asarray(Image.open(sys.argv[1]).convert('RGBA')).astype(float)
n=np.asarray(Image.open(sys.argv[2]).convert('RGBA')).astype(float)
H,W=b.shape[:2]
a=b[...,3]>128
larg=a.sum(1)
yc=next(y for y in range(H) if larg[y]>0.45*W)   # première ligne des épaules
r,g,bl=b[...,0],b[...,1],b[...,2]
mx=b[...,:3].max(2); mn=b[...,:3].min(2); sat=(mx-mn)/np.maximum(mx,1)
ys=np.where(a.any(1))[0]; y0=ys[0]
haut=a[y0:y0+int(0.12*H)]
col=haut.sum(0)>0.25*haut.shape[0]
segs=[]; d=None
for x,v in enumerate(list(col)+[False]):
    if v and d is None: d=x
    if not v and d is not None: segs.append((d,x-1)); d=None
x0,x1=max(segs,key=lambda t:t[1]-t[0])
cx=(x0+x1)/2; w=x1-x0; cy=(y0+yc)/2+0.03*H; ry=(yc-y0)/2+0.05*H; rx=0.62*w
Y,X=np.mgrid[0:H,0:W]
tete=a&(((X-cx)/rx)**2+((Y-cy)/ry)**2<=1)
m=np.asarray(Image.fromarray((tete*255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3))).astype(float)/255
plat=np.array([128,128,255],float)
out=n.copy(); out[...,:3]=n[...,:3]*(1-m[...,None])+plat*m[...,None]
Image.fromarray(out.clip(0,255).astype(np.uint8),'RGBA').save(sys.argv[3])
print(sys.argv[2].split('/')[-1],'epaules y',yc,'tete px',int(tete.sum()))
if len(sys.argv)>4:
    v=b[...,:3].copy(); v[tete]=v[tete]*0.5+np.array([255,0,0])*0.5
    Image.fromarray(v.astype(np.uint8)).resize((384,384)).save(sys.argv[4])

import sys, numpy as np
# Raccord de mur : remplace un rectangle (ici la porte du fond de barge_briefing) par la texture des parois voisines,
# basses fréquences raccordées aux bords. Usage : python3 tools/raccord_mur.py <20_salle.png> <sortie.png>
from PIL import Image, ImageFilter
src, out = sys.argv[1], sys.argv[2]
im = Image.open(src).convert('RGBA'); W,H = im.size; s = W/1920
a = np.asarray(im).astype(np.float32)[..., :3]
x0,x1,y0,y1 = [int(v*s) for v in (872,1048,386,624)]
w = x1-x0; h = y1-y0
# texture : bandes de mur à gauche (820-872) et à droite miroir (1048-1100)
L = a[y0:y1, int(820*s):x0]; R = a[y0:y1, x1:int(1100*s)][:, ::-1]
tex = np.concatenate([L, R, L, R], axis=1)[:, :w]
def blur(z, r):
    return np.asarray(Image.fromarray(np.clip(z,0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r))).astype(np.float32)
rr = int(12*s)
high = tex - blur(tex, rr)
# basse fréquence : interpolation entre les bords gauche et droit (et haut)
lb = a[y0:y1, x0-int(6*s):x0].mean(1); rb = a[y0:y1, x1:x1+int(6*s)].mean(1)
lb = blur(lb[:,None,:].repeat(4,1), rr)[:,0]; rb = blur(rb[:,None,:].repeat(4,1), rr)[:,0]
t = np.linspace(0,1,w)[None,:,None]
low = lb[:,None,:]*(1-t) + rb[:,None,:]*t
tb = a[y0-int(4*s):y0, x0:x1].mean(0)  # bord haut
vt = np.clip(np.arange(h)/(30*s),0,1)[:,None,None]
low = low*vt + blur(tb[None].repeat(4,0), rr)[0][None]*(1-vt)
patch = np.clip(low + high, 0, 255)
alpha = np.ones((h,w), np.float32)
f = int(8*s)
for i in range(f):
    v=(i+1)/(f+1); alpha[:, i]=np.minimum(alpha[:, i],v); alpha[:, -1-i]=np.minimum(alpha[:, -1-i],v); alpha[i,:]=np.minimum(alpha[i,:],v)
o = np.zeros((H,W,4), np.uint8)
o[y0:y1, x0:x1, :3] = patch.astype(np.uint8); o[y0:y1, x0:x1, 3] = (alpha*255).astype(np.uint8)
Image.fromarray(o).save(out)

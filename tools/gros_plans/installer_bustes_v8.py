# Bustes 5b v8 (CA1, DA 01/12 16h50) : albédos copiés, normale = passe normale du rendu v8
# (0,6 plat + 0,4 rendu, comme tete_installee.py de CA1), puis tête aplatie (aplatir_tete_normale.py).
import sys, os, subprocess, numpy as np
from PIL import Image
B='/mnt/project-files/etude-heresie/cA1/gros_plans/bustes_5b_v8/'; DEP=sys.argv[1]; TMP='/tmp/claude-0/sc/v8/'
for p in ('vaskar','dremm','krenn'):
  for cote,c in (('gauche','g'),('droite','d')):
    nr=np.asarray(Image.open(B+f'{p}/buste_{c}_normal_rendu.png').convert('RGBA')).astype(np.float32)/255
    for e in ('assurance','doute','neutre','souvenir'):
      src=B+f'a_installer/{p}/buste_{cote}_{e}.png'; dst=f'{DEP}/assets/personnages/{p}/buste_{cote}_{e}.png'
      im=Image.open(src).convert('RGBA'); im.save(dst)
      alb=np.asarray(im).astype(np.float32)/255
      nn=nr[...,:3]*2-1; nn[nr[...,3]<0.5]=(0,0,1)
      nn=0.6*np.array([0,0,1.0])+0.4*nn; nn/=np.linalg.norm(nn,axis=-1,keepdims=True)+1e-6
      brut=TMP+f'{p}_{cote}_{e}_brut.png'
      Image.fromarray((np.clip(np.dstack([nn*0.5+0.5,alb[...,3]]),0,1)*255).astype(np.uint8),'RGBA').save(brut)
      iou=((nr[...,3]>0.5)&(alb[...,3]>0.5)).sum()/max(((nr[...,3]>0.5)|(alb[...,3]>0.5)).sum(),1)
      subprocess.run(['python3',f'{DEP}/tools/gros_plans/aplatir_tete_normale.py',dst,brut,f'{DEP}/assets/personnages/{p}/buste_{cote}_{e}_normal.png',TMP+f'{p}_{cote}_{e}_apercu.png'],check=True)
      print(p,cote,e,'IoU alpha rendu/albedo',round(float(iou),3))

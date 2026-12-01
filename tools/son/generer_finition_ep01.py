#!/usr/bin/env python3
"""Finition sonore de l'épisode 1 (GD, 30/11) : un bruitage propre à chaque geste des rigs, en
armure et en civil ; les sons des effets qui n'en avaient pas (explosions, ricochets, gravats,
braseros, lampes au sodium) ; les ambiances des décors en méthode A (galerie du Vengeful Spirit,
galerie de la barge). Les ambiances d'Orvane (soir et bloc) sont refaites dans
generer_ep01_ch3_5.py, qui les définit déjà.

Règle du GD (27/11) : chaque effet visible porte son propre son. Les ambiances ne gardent donc que
ce qu'on ne voit pas (le vent, le siège au loin, le cœur du vaisseau) ; le brasero, la lampe, le
tir et l'explosion sonnent depuis leur nœud.

Les gestes suivent l'entrée du profil (data/anim/gestes.json) : le contact (poing sur la
cuirasse, genou au sol) tombe à la fin de l'entrée, 0,85 s en armure, 0,6 s en civil.
Graines 9000 à 9399. Tout est synthétisé, sans voix ni fichier tiers ; traçabilité :
assets/audio/SOURCES.md.

Usage : python3 tools/son/generer_finition_ep01.py <dossier_wav>   (puis encoder_ogg.py)
"""
import numpy as np

from generer_ullanor import adoucir, SR, mk, nouveau_hasard, filtre, formants, bruit, place, reverb_st, boucler, sauver
from generer_ep01_ch3_5 import st_de, coup_de_feu
from generer_ep02 import coeur_du_vaisseau

ENTREE = {"armure": 0.85, "civil": 0.6}


def mono(y, sec=0.4, wet=0.12, graine=0, sombre=6000):
    return reverb_st(y, sec, wet, graine, sombre)


def env(t, a, b):
    """Enveloppe en cloche entre a et b (s)."""
    x = np.clip((t - a) / max(b - a, 1e-3), 0, 1)
    return np.sin(np.pi * x) ** 0.8 * ((t >= a) & (t <= b))


# ------------------------------------------------------------------------ briques des gestes

def b_servo(r, n, t0, d, f0=900.0, sens=1.0, force=0.10):
    """Un servo : moteur fin qui monte (sens 1) ou descend (sens -1) sur d secondes."""
    y = np.zeros(n)
    k = mk(d)
    tt = np.arange(k) / SR
    f = f0 * (1 + 0.3 * sens * (tt / d) + 0.08 * np.sin(np.pi * tt / d))
    s = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.35 * np.sin(2 * np.pi * np.cumsum(2.01 * f) / SR)) * np.sin(np.pi * tt / d) ** 0.6
    s = filtre(s, lo=400, hi=3500) * force + filtre(bruit(r, k), lo=1500, hi=6000) * np.sin(np.pi * tt / d) * force * 0.25
    place(y, s, t0)
    return y


def b_plaque(r, n, t0, force=0.25, grave=False):
    """Un choc de céramite feutré (deux plaques qui se touchent)."""
    y = np.zeros(n)
    k = mk(0.1)
    tt = np.arange(k) / SR
    f = r.uniform(350, 700) if grave else r.uniform(700, 1500)
    c = np.sin(2 * np.pi * f * tt) * np.exp(-tt * 60) + filtre(bruit(r, k), lo=600, hi=4000) * np.exp(-tt * 90) * 0.4
    place(y, c * force, t0)
    return y


def b_coup(r, n, t0, force=0.6, f=90.0, clair=0.5):
    """Un coup sourd (gantelet sur la cuirasse, genou au sol) : masse grave et contact."""
    y = np.zeros(n)
    k = mk(0.35)
    tt = np.arange(k) / SR
    c = np.sin(2 * np.pi * f * tt * (1 + 0.3 * np.exp(-tt * 40))) * np.exp(-tt * 20)
    c += filtre(bruit(r, k), lo=300, hi=3000) * np.exp(-tt * 70) * clair
    c += np.sin(2 * np.pi * r.uniform(900, 1400) * tt) * np.exp(-tt * 80) * clair * 0.3
    place(y, c * force, t0)
    return y


def b_tissu(r, n, t0, d, force=0.06):
    """Frottement d'étoffe ou de sous-combinaison."""
    y = np.zeros(n)
    k = mk(d)
    tt = np.arange(k) / SR
    vac = 0.6 + 0.4 * np.abs(filtre(r.standard_normal(k), hi=12)) * 4
    place(y, filtre(bruit(r, k), lo=700, hi=5000) * np.sin(np.pi * tt / d) ** 1.5 * vac * force, t0)
    return y


def b_cuir(r, n, t0, d, force=0.12):
    """Un cuir qui grince (sangle, poignée) : de petits accrocs qui s'accélèrent puis lâchent."""
    y = np.zeros(n)
    tc, pas = 0.0, 0.03
    while tc < d:
        k = mk(0.012)
        tt = np.arange(k) / SR
        c = filtre(bruit(r, k), lo=250, hi=2200) * np.exp(-tt * 300) + np.sin(2 * np.pi * r.uniform(280, 420) * tt) * np.exp(-tt * 250) * 0.5
        place(y, c * force * np.sin(np.pi * tc / d) ** 0.5, t0 + tc)
        tc += pas * r.uniform(0.7, 1.3)
        pas = max(0.008, pas * 0.9)
    return y


def b_lame(r, n, t0, d, force=0.12, lourde=True):
    """Une lame qui sort du fourreau : raclement métallique qui monte, puis la lame qui tinte."""
    y = np.zeros(n)
    k = mk(d)
    tt = np.arange(k) / SR
    racle = filtre(bruit(r, k), lo=2500, hi=9000) * (tt / d) ** 0.7 * 0.5
    reson = formants(r.standard_normal(k), (2300.0 + 900 * tt[-1], 4100.0), (40.0, 60.0), (1.0, 0.5)) * (tt / d) * 0.4
    place(y, (racle + reson) * force, t0)
    kk = mk(1.2)
    tt = np.arange(kk) / SR
    f = r.uniform(1800, 2300) if lourde else r.uniform(3000, 3600)
    ting = sum(np.sin(2 * np.pi * f * h * tt + r.uniform(0, 6)) * np.exp(-tt * (4 + 3 * i)) / (1 + i) for i, h in enumerate((1, 2.76, 5.4)))
    place(y, ting * force * 0.35, t0 + d)
    return y


def b_stylet(r, n, t0, d, force=0.1):
    """Une pointe qui grave : raclements courts et secs sur la pierre."""
    y = np.zeros(n)
    tc = 0.0
    while tc < d:
        k = mk(r.uniform(0.06, 0.14))
        tt = np.arange(k) / SR
        c = filtre(bruit(r, k), lo=2000, hi=8000) * np.sin(np.pi * tt / tt[-1]) * (0.7 + 0.3 * np.sin(2 * np.pi * 90 * tt))
        place(y, c * force, t0 + tc)
        tc += r.uniform(0.15, 0.35)
    return y


def b_joint(r, n, t0, force=0.12):
    """Le joint du casque qui se libère : déclic et souffle bref."""
    y = np.zeros(n)
    k = mk(0.4)
    tt = np.arange(k) / SR
    c = np.sin(2 * np.pi * 1900 * tt) * np.exp(-tt * 120) * 0.6 + filtre(bruit(r, k), lo=2500, hi=9000) * np.exp(-tt * 9) * (tt > 0.02) * 0.5
    place(y, c * force, t0)
    return y


# ------------------------------------------------------------------------------- les gestes

def geste(nom, genre, graine):
    """Bruitage d'un geste de data/anim/gestes.json, en armure (Astartes) ou en civil."""
    r = nouveau_hasard(graine)
    e = ENTREE[genre]
    n = mk(3.5)
    y = np.zeros(n)
    a = genre == "armure"
    if nom == "montrer":
        y += b_servo(r, n, 0.05, e, 950) + b_plaque(r, n, 0.2) + b_plaque(r, n, e) if a else b_tissu(r, n, 0.0, e + 0.1)
    elif nom == "croiser_bras":
        if a:
            y += b_servo(r, n, 0.0, e, 820) + b_plaque(r, n, 0.3) + b_coup(r, n, e - 0.05, 0.3, 140, 0.6) + b_plaque(r, n, e + 0.06, 0.2)
        else:
            y += b_tissu(r, n, 0.0, e + 0.25, 0.08) + b_coup(r, n, e - 0.05, 0.08, 160, 0.2)
    elif nom == "main_epaule":
        y += b_servo(r, n, 0.0, e, 900) + b_coup(r, n, e, 0.4, 120, 0.7) + b_plaque(r, n, e + 0.05, 0.15) if a \
            else b_tissu(r, n, 0.0, e) + b_coup(r, n, e, 0.1, 180, 0.15)
    elif nom == "saluer":
        y += b_servo(r, n, 0.0, e * 0.8, 1000) + b_coup(r, n, e * 0.8, 0.75, 85, 0.8) + b_plaque(r, n, e * 0.8 + 0.04, 0.2) if a \
            else b_tissu(r, n, 0.0, e * 0.8) + b_coup(r, n, e * 0.8, 0.2, 130, 0.25)
    elif nom == "degainer":
        y += b_cuir(r, n, 0.0, 0.25, 0.08) + b_lame(r, n, 0.2, e * 0.75, 0.13 if a else 0.08, lourde=a)
        if a:
            y += b_servo(r, n, 0.1, e, 880)
    elif nom == "agenouiller":
        if a:
            y += b_servo(r, n, 0.0, e, 700, -1, 0.12) + b_servo(r, n, 0.2, e, 1050, -1, 0.06)
            y += b_coup(r, n, e, 0.9, 60, 0.6) + b_plaque(r, n, e + 0.05, 0.25, True) + b_plaque(r, n, e + 0.14, 0.15)
        else:
            y += b_tissu(r, n, 0.0, e + 0.1, 0.07) + b_coup(r, n, e, 0.25, 110, 0.3)
    elif nom == "graver":
        e = 2.0
        y += b_tissu(r, n, 0.0, 0.6, 0.04) + b_stylet(r, n, e - 0.3, 1.3, 0.09)
        if a:
            y += b_servo(r, n, 0.2, 0.8, 1100, 1, 0.05)
    elif nom == "accroupi":
        if a:
            y += b_servo(r, n, 0.0, e, 650, -1, 0.11) + b_plaque(r, n, e * 0.6, 0.2, True) + b_cuir(r, n, e * 0.5, 0.4, 0.06)
        else:
            y += b_tissu(r, n, 0.0, e, 0.07) + b_cuir(r, n, e * 0.5, 0.3, 0.05)
    elif nom == "hocher":
        y += b_servo(r, n, 0.0, 0.25, 1200, -1, 0.05) + b_servo(r, n, 0.27, 0.25, 1200, 1, 0.04) if a else b_tissu(r, n, 0.0, 0.4, 0.02)
    elif nom == "tete_baissee":
        y += b_servo(r, n, 0.0, e, 1150, -1, 0.05) if a else b_tissu(r, n, 0.0, e, 0.02)
    elif nom == "tete_levee":
        y += b_servo(r, n, 0.0, e, 1150, 1, 0.05) if a else b_tissu(r, n, 0.0, e, 0.02)
    elif nom == "tete_face":
        y += b_servo(r, n, 0.0, e, 1250, 0.3, 0.05) if a else b_tissu(r, n, 0.0, e, 0.02)
    elif nom == "casque_sous_bras":
        y += b_joint(r, n, 0.0) + b_servo(r, n, 0.35, e, 900) + b_coup(r, n, 0.35 + e, 0.35, 150, 0.7) + b_plaque(r, n, 0.42 + e, 0.15)
    elif nom == "main_pommeau":
        y += b_cuir(r, n, e * 0.8, 0.3, 0.1) + b_plaque(r, n, e * 0.8, 0.08 if a else 0.05)
        if a:
            y += b_servo(r, n, 0.0, e * 0.8, 950, 1, 0.06)
    # La queue silencieuse est coupée : la durée suit le geste.
    fin = np.nonzero(np.abs(y) > 1e-4)[0]
    y = y[:min(n, fin[-1] + mk(0.3))] if len(fin) else y[:mk(0.5)]
    return mono(y, graine=graine + 100)


GESTES_ARMURE = ["montrer", "croiser_bras", "main_epaule", "saluer", "degainer", "agenouiller", "graver",
                 "accroupi", "hocher", "tete_baissee", "tete_levee", "tete_face", "casque_sous_bras", "main_pommeau"]
GESTES_CIVIL = [g for g in GESTES_ARMURE if g != "casque_sous_bras"]
## Crête de chaque geste en armure : un poing sur la cuirasse s'entend, une tête qui tourne à peine.
## En civil, 0,6 fois moins.
CRETE = {"saluer": 0.55, "agenouiller": 0.55, "casque_sous_bras": 0.45, "croiser_bras": 0.4, "main_epaule": 0.4,
         "degainer": 0.45, "montrer": 0.3, "accroupi": 0.3, "main_pommeau": 0.25, "graver": 0.25,
         "hocher": 0.12, "tete_baissee": 0.12, "tete_levee": 0.12, "tete_face": 0.12}


# --------------------------------------------------------------------------- effets de scène

def explosion(i):
    """Obus ou grenade, à moyenne distance : le claquement, la masse grave qui roule entre les murs,
    les gravats qui retombent. 3 s."""
    r = nouveau_hasard(9200 + i)
    n = mk(3.0)
    t = np.arange(n) / SR
    choc = filtre(bruit(r, n), lo=80, hi=4000) * np.exp(-t * 18)
    masse = np.sin(2 * np.pi * r.uniform(38, 48) * t * (1 + 0.5 * np.exp(-t * 6))) * np.exp(-t * 3.5) * 1.2
    roule = filtre(bruit(r, n), lo=30, hi=250) * np.exp(-t * 1.6) * 0.8
    gravats = np.zeros(n)
    for _ in range(25):
        k = mk(0.05)
        tt = np.arange(k) / SR
        place(gravats, filtre(bruit(r, k), lo=600, hi=5000) * np.exp(-tt * 70) * r.uniform(0.05, 0.2), 0.25 + abs(r.normal(0, 0.5)))
    return st_de(choc + masse + roule + gravats, 2.5, 0.45, 9210 + i, 3500, n)


def ricochet(i):
    """Un impact sur la pierre ou le métal : claquement sec, éclats, parfois un sifflement court."""
    r = nouveau_hasard(9220 + i)
    n = mk(0.6)
    t = np.arange(n) / SR
    y = filtre(bruit(r, n), lo=1500, hi=8000) * np.exp(-t * 90) + np.sin(2 * np.pi * r.uniform(2500, 4000) * t) * np.exp(-t * 40) * 0.25
    if i == 1:
        f = 3200 * (1 - 0.35 * t / 0.6)
        y += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7) * (t > 0.03) * 0.12
    return mono(y * 0.6, 0.6, 0.2, 9230 + i)


def gravats(i):
    """Une gerbe de gravats et de poussière qui retombe. 1,5 s."""
    r = nouveau_hasard(9240 + i)
    n = mk(1.5)
    y = filtre(bruit(r, n), lo=100, hi=900) * np.exp(-np.arange(n) / SR * 3) * 0.15
    for _ in range(40):
        k = mk(0.05)
        tt = np.arange(k) / SR
        place(y, (filtre(bruit(r, k), lo=500, hi=5000) * np.exp(-tt * 60) + np.sin(2 * np.pi * r.uniform(200, 600) * tt) * np.exp(-tt * 50) * 0.4)
              * r.uniform(0.05, 0.25), abs(r.normal(0.1, 0.4)))
    return mono(y, 0.8, 0.25, 9250 + i)


def brasero_boucle():
    """Un brasero de près : le souffle de la flamme qui vacille, le bois et le charbon qui craquent,
    une braise qui éclate de temps en temps. Boucle de 6 s."""
    r = nouveau_hasard(9260)
    L = mk(6.0)
    n = L + mk(0.6)
    vac = 0.7 + 0.3 * np.abs(filtre(r.standard_normal(n), hi=4)) * 5
    y = filtre(bruit(r, n), lo=60, hi=500) * vac * 0.25 + filtre(bruit(r, n), lo=800, hi=3000) * vac * 0.02
    for _ in range(90):
        k = mk(0.015)
        place(y, filtre(bruit(r, k), lo=1200, hi=7000) * np.hanning(k) * r.uniform(0.05, 0.3), r.uniform(0, 6.5))
    for _ in range(4):
        k = mk(0.05)
        tt = np.arange(k) / SR
        place(y, filtre(bruit(r, k), lo=800, hi=6000) * np.exp(-tt * 80) * r.uniform(0.4, 0.7), r.uniform(0.2, 6.3))
    return boucler(mono(y, 0.5, 0.15, 9261), L, 0.5)


def lampe_sodium_boucle():
    """Une lampe au sodium : le ballast qui ronfle à 100 Hz avec ses harmoniques, un grésillement
    qui va et vient. Discrète : elle ne doit s'entendre que de près. Boucle de 4 s."""
    r = nouveau_hasard(9270)
    L = mk(4.0)
    n = L + mk(0.4)
    t = np.arange(n) / SR
    y = sum(a * np.sin(2 * np.pi * 100 * h * t + r.uniform(0, 6)) for h, a in ((1, 1.0), (2, 0.5), (3, 0.35), (5, 0.2), (7, 0.1)))
    y = filtre(y, lo=80, hi=1500) * 0.05
    gres = filtre(bruit(r, n), lo=2500, hi=8000) * (np.sin(2 * np.pi * 100 * t) > 0.9) * 0.04
    gres *= 0.5 + 0.5 * (filtre(r.standard_normal(n), hi=1.5) > 0)
    return boucler(mono(y + filtre(gres, hi=8000), 0.3, 0.1, 9271), L, 0.3)


def lumen_boucle():
    """Un globe-lumen (lampe de l'archive, du codicier, servo-lampe d'armurier) : un bourdonnement
    électrique très doux, un filament qui grésille par moments. À peine audible : il ne s'entend que
    dans une pièce silencieuse. Boucle de 5 s."""
    r = nouveau_hasard(9280)
    L = mk(5.0)
    n = L + mk(0.4)
    t = np.arange(n) / SR
    y = sum(a * np.sin(2 * np.pi * 120 * h * t + r.uniform(0, 6)) for h, a in ((1, 1.0), (2, 0.4), (3, 0.2), (4, 0.08)))
    y = filtre(y, lo=90, hi=1200) * 0.04
    for _ in range(10):
        k = mk(r.uniform(0.05, 0.2))
        tt = np.arange(k) / SR
        place(y, filtre(bruit(r, k), lo=3000, hi=9000) * np.sin(np.pi * tt / tt[-1]) * r.uniform(0.005, 0.015), r.uniform(0, 5.2))
    return boucler(mono(y, 0.3, 0.1, 9281), L, 0.4)


# ---------------------------------------------------------------------------------- ambiances

def amb_vs_galerie():
    """La galerie d'observation du Vengeful Spirit (ch. 2, les confidences) : la grande verrière
    qui ronronne doucement, le cœur du vaisseau lointain, de l'air qui glisse, et le silence du vide
    derrière le verre. Pas d'escouade, pas de sas : ici on se parle bas. 60 s."""
    r = nouveau_hasard(9300)
    L = mk(60.0)
    n = L + mk(6)
    t = np.arange(n) / SR
    coeur = coeur_du_vaisseau(r, n, 0.3) * 0.12                                      # contrôle ép. 1 (01/12) : moins de grave
    verre = formants(r.standard_normal(n), (180.0, 410.0, 930.0), (4.0, 6.0, 9.0), (1.0, 0.6, 0.25)) * 0.14 * 3.0  # la verrière porte le lieu, plus l'air (01/12)
    verre *= 0.8 + 0.2 * np.sin(2 * np.pi * t / 17.0)
    air = filtre(bruit(r, n), lo=300, hi=1600) * 0.1 * (0.85 + 0.15 * np.sin(2 * np.pi * t / 11.0))
    air = adoucir(air, 0.3)  # vent adouci (retour de l'utilisateur, 01/12)
    loin = np.zeros(n)
    for _ in range(6):                                                                 # la coque qui travaille, très loin
        k = mk(2.5)
        tt = np.arange(k) / SR
        f0 = r.uniform(90, 180)
        c = sum(np.sin(2 * np.pi * f0 * h * tt) * np.exp(-tt * (1.5 + h)) / h for h in (1, 2.3, 3.7))
        place(loin, c * np.clip(tt / 0.4, 0, 1) * r.uniform(0.03, 0.06), r.uniform(1, 54))
    st = st_de(coeur + verre + air, 3.0, 0.5, 9301, 2500, n) + st_de(loin, 5.0, 0.85, 9303, 1800, n)
    return boucler(st, L, 5.0)


def amb_barge_galerie():
    """La galerie d'observation de la barge (ch. 5, le soir du serment) : la baie d'acier rivetée
    qui vibre avec les moteurs, plus nerveuse que celle du Vengeful Spirit ; la ventilation basse ;
    dehors, la flotte du détachement, des moteurs de navettes qui passent loin. 50 s."""
    r = nouveau_hasard(9310)
    L = mk(50.0)
    n = L + mk(5)
    t = np.arange(n) / SR
    moteur = np.zeros(n)
    for f, a in ((40.0, 1.0), (60.0, 0.5), (80.0, 0.35), (120.0, 0.15)):
        moteur += a * np.sin(2 * np.pi * f * t + r.uniform(0, 6.3))
    moteur = moteur * 0.03 * (0.9 + 0.1 * np.sin(2 * np.pi * t / 21.0)) + bruit(r, n, lo=25, hi=110) * 0.045  # contrôle ép. 1 (01/12)
    moteur = moteur * 0.3  # moins de grave une fois l'air adouci (01/12)
    baie = formants(r.standard_normal(n), (240.0, 520.0), (5.0, 8.0), (1.0, 0.4)) * 0.06 * 3.0  # la baie porte le lieu (01/12)
    for _ in range(9):                                                                 # un rivet qui travaille dans la baie
        k = mk(0.5)
        tt = np.arange(k) / SR
        f0 = r.uniform(400, 900)
        place(baie, sum(np.sin(2 * np.pi * f0 * h * tt) * np.exp(-tt * (8 + 3 * h)) / h for h in (1, 2.6)) * r.uniform(0.015, 0.03), r.uniform(0, 49))
    ventil = filtre(bruit(r, n), lo=300, hi=1800) * 0.06
    ventil = adoucir(ventil, 0.3)  # vent adouci (retour de l'utilisateur, 01/12)
    dehors = np.zeros(n)
    for t0 in (6.0, 29.0):                                                             # une navette qui passe loin
        d = 12.0
        k = mk(d)
        tt = np.arange(k) / SR
        f = 70 * (1 + 0.04 * np.tanh((tt - d / 2) / 2))
        c = (np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5 + filtre(bruit(r, k), lo=60, hi=500)) * np.sin(np.pi * tt / d) ** 2
        place(dehors, c * 0.12, t0)
    st = st_de(moteur + ventil + baie, 2.0, 0.35, 9311, 3000, n) + st_de(dehors, 4.0, 0.8, 9313, 2000, n)
    return boucler(st, L, 4.0)


def graver_eclat(i):
    """Ilse grave une plaque au poinçon (bivouac d'Ullanor) : un tic de métal sec et discret, la
    plaque qui sonne à peine, un grésillement très léger de copeau. 0,25 s. Trois variantes."""
    r = nouveau_hasard(9330 + i)
    n = mk(0.25)
    tt = np.arange(n) / SR
    f0 = (2650.0, 2900.0, 3150.0)[i] * r.uniform(0.98, 1.02)
    tic = filtre(bruit(r, n), lo=2500, hi=9000) * np.exp(-tt * 260) * 0.8
    plaque = sum(a * np.sin(2 * np.pi * f0 * h * tt + r.uniform(0, 6)) * np.exp(-tt * (55 + 30 * h))
                 for h, a in ((1, 0.35), (2.31, 0.18), (3.9, 0.08)))
    gresil = filtre(bruit(r, n), lo=4000, hi=10000) * np.clip((tt - 0.01) / 0.01, 0, 1) * np.exp(-tt * 28) * 0.05
    gresil *= (r.random(n) < 0.08)                                                     # quelques grains, pas un souffle
    st = mono(tic + plaque + gresil, 0.2, 0.1, 9340 + i)[:mk(0.3)]
    return st * np.clip((mk(0.3) - np.arange(len(st))) / mk(0.05), 0, 1)[:, None]      # 0,3 s au plus


if __name__ == "__main__":
    for i, g in enumerate(GESTES_ARMURE):
        sauver(f"sfx_geste_{g}", geste(g, "armure", 9000 + i), crete=CRETE[g])
    for i, g in enumerate(GESTES_CIVIL):
        sauver(f"sfx_geste_{g}_civil", geste(g, "civil", 9050 + i), crete=CRETE[g] * 0.6)
    for i in range(3):
        sauver(f"sfx_explosion_{i + 1:02d}", explosion(i), crete=0.89)
        sauver(f"sfx_ricochet_{i + 1:02d}", ricochet(i), crete=0.5)
    for i in range(2):
        sauver(f"sfx_gravats_{i + 1:02d}", gravats(i), crete=0.6)
    sauver("sfx_brasero_boucle", brasero_boucle(), crete=0.7, finir=False)
    sauver("sfx_lampe_sodium_boucle", lampe_sodium_boucle(), crete=0.12, finir=False)
    sauver("sfx_lumen_boucle", lumen_boucle(), crete=0.06, finir=False)
    sauver("amb_ep02_vs_galerie", amb_vs_galerie(), crete=0.5, rms_db=-29, finir=False)
    sauver("amb_ep05_barge_galerie", amb_barge_galerie(), crete=0.6, rms_db=-28, finir=False)
    for i in range(3):
        sauver(f"sfx_graver_eclat_{i + 1:02d}", graver_eclat(i), crete=0.5)

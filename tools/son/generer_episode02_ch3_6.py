#!/usr/bin/env python3
"""Son de l'épisode 2, chapitres 3 à 6 (préfixe e2_) : Murder, Xenobia et l'Interex, Nikaea, le nom.
Les noms suivent les @ambiance déjà posées par le Narrative Designer dans
etude-heresie/episode-02/chNN-repliques.dlg. Deux motifs : Sanguinius (« lumière, pas triomphe »)
et l'Interex (« étranger et raffiné »), décisions du GD.

Méthode A (GD, 27 et 30/11) : ce qui est visible porte son son. Les ambiances ne gardent que
l'invisible ; les sources visibles ont leur boucle (sfx_*_boucle) à poser dans le décor, et
l'éclair de Murder son tonnerre (sfx_tonnerre_NN), à lancer par l'effet d'éclair.

Rien d'occulte : les mégarachnides sont des bêtes (claquements de chitine), l'Interex est une
civilisation humaine raffinée (cloches accordées autrement, jamais inquiétantes). Aucune voix :
les foules sont des syllabes sans mots.

Graines 7100 à 7399. Usage : python3 tools/son/generer_episode02_ch3_6.py <dossier_wav>
"""
import numpy as np

from generer_ullanor import (adoucir, SR, mk, nouveau_hasard, filtre, formants, bruit, place, reverb_st, boucler, sauver,
                             foule, choeur, orgue, env_ar)
from generer_ep02 import coeur_du_vaisseau, voix_parlee
from generer_ep01_ch3_5 import st_de, coup_de_feu, oiseaux

A2 = 110.0


def ton(demi, base=A2):
    return base * 2 ** (demi / 12)


# ------------------------------------------------------------------------------- matériaux

def vent(r, n, lo=150, hi=1500, force=0.06, periode=13.0, profondeur=0.6):
    """Vent par rafales, normalisé : 0 entre deux rafales, 1 au plus fort, pondéré par profondeur."""
    g = filtre(r.standard_normal(n), hi=1.0 / periode)
    raf = 0.5 + 0.5 * np.tanh(1.5 * g / (np.std(g) + 1e-12))
    raf = 1 - profondeur + profondeur * raf
    v = filtre(bruit(r, n), lo=lo, hi=hi) * raf * force + bruit(r, n, lo=30, hi=160) * raf * force * 1.2
    return adoucir(v), raf                                                             # vent adouci (retour de l'utilisateur, 01/12)


def pluie(r, n, force=0.04, gouttes=600):
    """Pluie fine sur la boue et la chitine : un souffle large et des impacts épars."""
    y = filtre(bruit(r, n), lo=800, hi=7000) * force * 0.5                           # le souffle de la pluie plus bas, les gouttes restent (01/12)
    for _ in range(gouttes):
        k = mk(0.01)
        place(y, filtre(bruit(r, k), lo=2000, hi=8000) * np.hanning(k) * r.uniform(0.02, 0.08), r.uniform(0, n / SR))
    return y


def chitine(r, n, nombre, force=0.05):
    """Mégarachnides au loin : salves de claquements secs, comme des pinces qui se referment."""
    y = np.zeros(n)
    for _ in range(nombre):
        t0 = r.uniform(0, n / SR - 2)
        for k in range(int(r.integers(4, 12))):
            kk = mk(0.02)
            tt = np.arange(kk) / SR
            c = np.sin(2 * np.pi * r.uniform(1800, 3200) * tt) * np.exp(-tt * 250) + filtre(bruit(r, kk), lo=2000, hi=7000) * np.exp(-tt * 300)
            place(y, c * force * r.uniform(0.5, 1), t0 + k * r.uniform(0.04, 0.09))
    return y


def epines(r, n, nombre, force=0.03):
    """Les épines-tours qui travaillent dans le vent : un craquement long et grave de chitine."""
    y = np.zeros(n)
    for _ in range(nombre):
        k = mk(r.uniform(1.0, 2.2))
        tt = np.arange(k) / SR
        f = r.uniform(90, 160) * (1 + 0.15 * np.sin(2 * np.pi * r.uniform(5, 9) * tt))
        c = filtre(np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)), lo=80, hi=1200) * np.sin(np.pi * tt / tt[-1]) ** 2
        place(y, c * force, r.uniform(0, n / SR - 2.5))
    return y


def artillerie(r, n, instants, force=0.3):
    y = np.zeros(n)
    for t0 in instants:
        k = mk(4.0)
        tt = np.arange(k) / SR
        c = np.sin(2 * np.pi * r.uniform(30, 42) * tt * (1 + 0.3 * np.exp(-tt * 5))) * np.exp(-tt * 1.8)
        c += filtre(bruit(r, k), lo=25, hi=220) * np.exp(-tt * 1.2) * 1.2
        place(y, c * force * r.uniform(0.7, 1.0), t0)
    return y


def armures(r, n, nombre, force=0.06):
    """Une foule d'Astartes immobiles : céramite qui se déplace, servos brefs, un pied qui se pose."""
    y = np.zeros(n)
    for _ in range(nombre):
        t0 = r.uniform(0, n / SR - 1)
        kk = mk(0.12)
        tt = np.arange(kk) / SR
        c = np.sin(2 * np.pi * r.uniform(600, 1400) * tt) * np.exp(-tt * 60) + filtre(bruit(r, kk), lo=600, hi=4000) * np.exp(-tt * 80) * 0.4
        place(y, c * force * r.uniform(0.3, 1.0), t0)
        if r.random() < 0.3:
            kk = mk(0.35)
            tt = np.arange(kk) / SR
            f = r.uniform(800, 1200) * (1 + 0.3 * tt / 0.35)
            place(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / 0.35) * force * 0.25, t0 + 0.05)
    return y


def cloche_interex(r, f, dur=4.0, force=1.0):
    """Une cloche de verre de l'Interex : des partiels presque harmoniques (2,0 → 2,04 ; 3,0 → 3,11),
    ce qui la rend étrangère sans la rendre inquiétante ; attaque douce de mailloche feutrée."""
    k = mk(dur)
    tt = np.arange(k) / SR
    y = np.zeros(k)
    for h, a, amort in ((1.0, 1.0, 0.9), (2.04, 0.55, 1.3), (3.11, 0.3, 1.9), (4.23, 0.18, 2.6), (5.5, 0.08, 3.5)):
        y += a * np.sin(2 * np.pi * f * h * tt + r.uniform(0, 6)) * np.exp(-tt * amort)
    y *= np.clip(tt / 0.008, 0, 1)
    return y * force * 0.3


def harpe(r, f, dur=2.5, force=1.0):
    """Une corde pincée claire (Karplus-Strong simplifié)."""
    k = mk(dur)
    p = max(2, int(SR / f))
    buf = r.uniform(-1, 1, p)
    y = np.zeros(k)
    for i in range(k):
        y[i] = buf[i % p]
        buf[i % p] = 0.996 * 0.5 * (buf[i % p] + buf[(i + 1) % p])
    return filtre(y, hi=6000) * force * 0.4


def cordes(r, f, dur, force=1.0, attaque=1.2):
    """Cordes tenues en sourdine : plusieurs scies désaccordées, adoucies, vibrato lent."""
    n = mk(dur)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for _ in range(6):
        det = 2 ** (r.uniform(-6, 6) / 1200)
        vib = 1 + 0.003 * np.sin(2 * np.pi * r.uniform(4.5, 5.5) * t + r.uniform(0, 6))
        ph = np.cumsum(f * det * vib) / SR + r.uniform(0, 1)
        y += 2 * (ph % 1) - 1
    y = filtre(y, hi=min(f * 6, 9000))
    y *= 0.3 / (np.sqrt(np.mean(y ** 2)) + 1e-12)
    return y * env_ar(n, attaque, 1.5) * force


def boucle_feu(r, L, graine):
    vac = 0.7 + 0.3 * np.abs(filtre(r.standard_normal(L), hi=4)) * 5
    y = filtre(bruit(r, L), lo=60, hi=500) * vac * 0.25
    for _ in range(int(L / SR * 15)):
        k = mk(0.015)
        place(y, filtre(bruit(r, k), lo=1200, hi=7000) * np.hanning(k) * r.uniform(0.05, 0.3), r.uniform(0, L / SR))
    return y


# ----------------------------------------------------------------------------------- motifs

def mus_sanguinius():
    """Le motif de Sanguinius : la lumière, pas le triomphe (GD). La majeur avec la quarte haussée
    (lydien : le ré# qui monte au lieu de se poser), cordes aiguës et chœur doux bouche fermée, une
    harpe qui égrène, aucun cuivre, aucune timbale. La ligne monte par grands intervalles et se pose
    sur la quinte, en suspens. 4 accords de 6 s, deux fois. 48 s."""
    r = nouveau_hasard(7100)
    acc = [(0, (0, 4, 7, 11)), (2, (2, 6, 9, 13)), (-3, (-3, 4, 7, 11)), (0, (0, 6, 7, 14))]      # I, II (lydien), vi, I add #11
    ligne = [[(16, 3), (19, 3)], [(18, 4), (21, 2)], [(19, 3), (16, 3)], [(18, 2), (19, 4)]]      # depuis la 3, en demi-tons
    d = 6.0
    L = mk(d * 8)
    m = np.zeros(L + mk(8))
    for tour in range(2):
        for i, (basse, notes) in enumerate(acc):
            t0 = (tour * 4 + i) * d
            place(m, cordes(r, ton(basse - 12), d + 1.0, 0.35, 1.5), t0)
            for n_ in notes:
                place(m, cordes(r, ton(n_ + 12), d + 1.0, 0.18, 1.8), t0)
                place(m, choeur(r, ton(n_), d + 0.8, "u", voix=5, force=0.22, attaque=1.4), t0)
            tc = t0
            for n_, dur in ligne[i]:
                place(m, cordes(r, ton(n_ + 12), dur + 0.6, 0.3 if tour == 0 else 0.4, 0.5), tc)
                tc += dur
            for k, n_ in enumerate(sorted(notes)):                                          # la harpe égrène
                place(m, harpe(r, ton(n_ + 24), 2.5, 0.5), t0 + 0.4 + k * 0.35)
    st = reverb_st(m, 4.5, 0.45, 7101, sombre=9000)
    return boucler(st, L, 4.0)


ECHELLE_INTEREX = [0, 1.5, 3.5, 5, 7, 8.5, 10.5, 12]                                    # quarts de ton : ni majeur ni mineur


def mus_interex():
    """Le motif de l'Interex : étranger et raffiné (GD). Une échelle à intervalles neutres (tierce et
    sixte entre majeur et mineur), des cloches de verre accordées en conséquence, une harpe, un
    bourdon de cordes très doux. Rien de menaçant : une civilisation humaine qui a pris un autre
    chemin. Une phrase de 8 notes en 5/4, posée sur un bourdon, trois fois avec un contrechant. 45 s."""
    r = nouveau_hasard(7110)
    base = ton(-5)                                                                          # mi 2
    temps = 0.6
    phrase = [4, 2, 5, 4, 7, 6, 4, 3, 2, 0]                                                 # degrés de l'échelle
    L = mk(45.0)
    m = np.zeros(L + mk(8))
    place(m, cordes(r, base, 46.0, 0.25, 3.0), 0)
    place(m, cordes(r, base * 2 ** (7 / 12), 46.0, 0.15, 4.0), 0)
    for tour in range(3):
        t0 = 1.0 + tour * 14.5
        for k, deg in enumerate(phrase):
            f = base * 4 * 2 ** (ECHELLE_INTEREX[deg % 8] / 12) * (2 if deg >= 8 else 1)
            place(m, cloche_interex(r, f, 4.0, 0.7 if k % 5 == 0 else 0.5), t0 + k * temps)
            if tour > 0:
                f2 = base * 2 * 2 ** (ECHELLE_INTEREX[(deg + 2) % 8] / 12)
                place(m, harpe(r, f2, 2.5, 0.45), t0 + k * temps + temps / 2)
        if tour == 2:
            for k, deg in enumerate((0, 4, 7)):
                place(m, cloche_interex(r, base * 2 * 2 ** (ECHELLE_INTEREX[deg] / 12), 6.0, 0.4), t0 + 7.0 + k * 0.05)
    st = reverb_st(m, 5.0, 0.5, 7111, sombre=10000)
    return boucler(st, L, 4.0)


# --------------------------------------------------------------------------- ch. 3, Murder

def amb_murder_epines():
    """La forêt d'épines sous l'orage : la pluie sur la boue et la chitine, le vent qui siffle entre
    les épines-tours, les épines qui travaillent, le grondement de l'orage au loin, et les
    mégarachnides qui claquent quelque part dans la forêt. Le tonnerre d'un éclair visible est
    porté par l'effet (sfx_tonnerre_NN). 50 s."""
    r = nouveau_hasard(7120)
    L = mk(50.0)
    n = L + mk(5)
    v, raf = vent(r, n, 120, 1600, 0.07, 9.0, 0.7)
    sifflet = formants(r.standard_normal(n), (640.0, 980.0, 1450.0), (20.0, 30.0, 40.0), (1.0, 0.7, 0.4)) * np.clip(raf - 0.5, 0, 1) * 0.6 * 0.2  # sifflement presque effacé (01/12)
    loin = filtre(bruit(r, n), lo=20, hi=90) * (0.6 + 0.4 * np.sin(2 * np.pi * np.arange(n) / SR / 25.0)) * 0.12
    st = (st_de(v + pluie(r, n, 0.035) + loin, 1.2, 0.3, 7121, 6000, n) + st_de(sifflet + epines(r, n, 8, 0.05), 2.5, 0.6, 7123, 4000, n)
          + st_de(chitine(r, n, 6, 0.06), 3.5, 0.8, 7125, 4500, n))
    return boucler(st, L, 4.0)


def tonnerre(i):
    """Le tonnerre d'un éclair de Murder, proche puis roulant entre les épines. 5 s."""
    r = nouveau_hasard(7130 + i)
    n = mk(5.0)
    t = np.arange(n) / SR
    craque = filtre(bruit(r, n), lo=200, hi=6000) * np.exp(-t * 12) * (0.5 if i == 2 else 1.0)
    roule = filtre(bruit(r, n), lo=25, hi=300) * np.exp(-t * 0.8) * (0.6 + 0.4 * np.abs(filtre(r.standard_normal(n), hi=3)) * 6)
    return st_de(craque * 0.6 + roule, 3.0, 0.6, 7135 + i, 3000, n)


def amb_murder_ciel():
    """Murder, le ciel en contre-plongée : le vent en hauteur qui passe sur les pointes des épines, la
    pluie qui a cessé, l'orage qui s'éloigne, et, très haut, un bourdon grave qui s'installe : des
    moteurs de vaisseaux qu'on ne connaît pas. Pas de menace dans le son. 45 s."""
    r = nouveau_hasard(7140)
    L = mk(45.0)
    n = L + mk(5)
    t = np.arange(n) / SR
    v, raf = vent(r, n, 200, 2500, 0.06, 11.0, 0.6)
    pointes = formants(r.standard_normal(n), (820.0, 1300.0), (30.0, 40.0), (1.0, 0.6)) * raf * 0.25 * 0.2  # sifflement presque effacé (01/12)
    orage = filtre(bruit(r, n), lo=20, hi=80) * 0.08
    moteurs = sum(a * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) for f, a in ((41.2, 1.0), (61.7, 0.6), (82.4, 0.35), (123.5, 0.2)))
    moteurs = filtre(moteurs, hi=300) * 0.025 * (0.8 + 0.2 * np.sin(2 * np.pi * t / 22.5))
    gouttes = np.zeros(n)                                                              # les épines qui s'égouttent (relevé QA 01/12 : ciel vide)
    for _ in range(70):
        kk = mk(0.08)
        tt = np.arange(kk) / SR
        place(gouttes, np.sin(2 * np.pi * r.uniform(900, 2200) * tt) * np.exp(-tt * 70) * r.uniform(0.04, 0.16), r.uniform(0, 44.0))
    st = (st_de(v + pointes + orage, 1.5, 0.4, 7141, 6000, n) + st_de(moteurs, 5.0, 0.85, 7143, 1500, n)
          + st_de(gouttes, 2.0, 0.5, 7145, 5000, n))
    return boucler(st, L, 4.0)


def amb_murder_campagne():
    """Murder, la campagne commune : la tranchée sous la pluie, l'eau qui ruisselle des sacs de terre,
    l'artillerie de la flotte sur la forêt au loin, des Astartes des deux Légions qui se parlent bas
    (syllabes sans mots), des armures qui bougent, et la forêt où claquent les mégarachnides. 50 s."""
    r = nouveau_hasard(7150)
    L = mk(50.0)
    n = L + mk(5)
    v, _ = vent(r, n, 150, 1400, 0.04, 14.0, 0.5)
    ruisselle = filtre(bruit(r, n), lo=600, hi=3500) * 0.015 * (0.7 + 0.3 * np.abs(filtre(r.standard_normal(n), hi=2)) * 5)
    voix = np.zeros(n)
    for f0 in (88, 96, 104, 112):
        tc = r.uniform(0, 5)
        while tc < 48.0:
            d = r.uniform(1.0, 2.5)
            place(voix, voix_parlee(r, d, f0, fermee=900.0) * r.uniform(0.4, 0.8), tc)
            tc += d + r.uniform(3.0, 8.0)
    st = (st_de(v + pluie(r, n, 0.022, 400) + ruisselle, 1.0, 0.25, 7151, 6000, n)
          + st_de(voix * 0.25 + armures(r, n, 25, 0.05), 1.5, 0.4, 7153, 4000, n)
          + st_de(artillerie(r, n, (4.0, 17.0, 29.5, 41.0), 0.3) + chitine(r, n, 4, 0.04), 5.0, 0.85, 7155, 2500, n))
    return boucler(st, L, 4.0)


# -------------------------------------------------------------------------- ch. 4, Xenobia

def lit_xenobia(r, n):
    """La ville de l'Interex vue du sommet : brise douce, fontaines dans le feuillage, oiseaux d'un
    autre monde, et des cloches de verre très loin, accordées autrement."""
    t = np.arange(n) / SR
    v, _ = vent(r, n, 200, 2500, 0.05, 15.0, 0.4)
    eau = filtre(bruit(r, n), lo=900, hi=6000) * 0.02 * (0.85 + 0.15 * np.sin(2 * np.pi * t / 7.0))
    eau = eau * 0.5  # moins de souffle (retour de l'utilisateur, 01/12)
    cloches = np.zeros(n)
    base = ton(-5) * 4
    for _ in range(9):
        deg = int(r.integers(0, 8))
        place(cloches, cloche_interex(r, base * 2 ** (ECHELLE_INTEREX[deg] / 12), 5.0, r.uniform(0.05, 0.1)), r.uniform(0, n / SR - 5))
    return v + eau + oiseaux(r, n, 8, n / SR - 1) * 0.7, cloches


def amb_xenobia_sommet():
    """Xenobia Principis, le sommet, en paix : la ville raffinée en contrebas, le vent qui passe dans
    l'arcade de feuillage, l'eau, les oiseaux, des cloches lointaines. 50 s."""
    r = nouveau_hasard(7160)
    L = mk(50.0)
    n = L + mk(6)
    pres, cloches = lit_xenobia(r, n)
    st = st_de(pres, 1.2, 0.3, 7161, 7000, n) + st_de(cloches, 5.0, 0.85, 7163, 6000, n)
    return boucler(st, L, 4.0)


def amb_xenobia_alarme():
    """Le même sommet quand tout bascule : un signal d'alerte de l'Interex qui pulse à 1,2 Hz (en
    phase avec les lampes rouges du décor), deux notes en intervalle neutre, des cris lointains sans
    mots, des tirs loin dans la ville. Les oiseaux se sont tus. 40 s."""
    r = nouveau_hasard(7170)
    L = mk(40.0)
    n = L + mk(5)
    t = np.arange(n) / SR
    v, _ = vent(r, n, 200, 2500, 0.03, 15.0, 0.4)
    porte = (np.sin(2 * np.pi * 1.2 * t) > 0).astype(float)
    porte = filtre(porte, hi=40)
    f = np.where(np.sin(2 * np.pi * 0.6 * t) > 0, ton(19), ton(19 + 3.5))
    alerte = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.3 * np.sin(2 * np.pi * np.cumsum(2.02 * f) / SR)
    alerte = filtre(alerte * porte, hi=4000) * 0.06
    cris = filtre(foule(r, 45.0, (180, 380), 8, "a")[:n], lo=250, hi=1500) * 0.4 * (0.6 + 0.4 * np.sin(2 * np.pi * t / 10.0))
    tirs = np.zeros(n)
    tc = 1.0
    while tc < 38.0:
        place(tirs, filtre(coup_de_feu(r, r.uniform(0.3, 0.6), laser=r.random() < 0.5), hi=2000), tc)
        tc += r.uniform(0.6, 3.5)
    st = st_de(v + alerte, 2.0, 0.5, 7171, 5000, n) + st_de(cris + tirs * 0.5, 4.0, 0.85, 7173, 2500, n)
    return boucler(st, L, 4.0)


def amb_xenobia_salle():
    """La Salle des Objets : une galerie de musée feutrée, très haute. L'air, le souffle d'un système
    de climatisation qui garde les objets, les pas lointains d'un gardien sur la pierre, et une
    cloche de l'heure très loin dans le bâtiment. Le silence respectueux d'une collection. 45 s."""
    r = nouveau_hasard(7180)
    L = mk(45.0)
    n = L + mk(6)
    air = filtre(bruit(r, n), lo=200, hi=1200) * 0.02 + bruit(r, n, lo=30, hi=120) * 0.05
    pas = np.zeros(n)
    for t0 in (6.0, 27.0):
        for p in range(12):
            kk = mk(0.2)
            tt = np.arange(kk) / SR
            c = filtre(bruit(r, kk), lo=600, hi=5000) * np.exp(-tt * 70) + np.sin(2 * np.pi * 180 * tt) * np.exp(-tt * 40) * 0.3
            place(pas, c * 0.05 * np.sin(np.pi * (p + 0.5) / 12), t0 + p * 0.65)
    cloche = np.zeros(n)
    place(cloche, cloche_interex(r, ton(-5) * 2, 6.0, 0.08), 18.0)
    st = st_de(air, 2.0, 0.5, 7181, 4000, n) + st_de(pas + cloche, 5.5, 0.9, 7183, 4500, n)
    return boucler(st, L, 4.0)


def amb_xenobia_coursive():
    """La coursive de service, la nuit : les conduites qui ronronnent, une ventilation, un cliquetis
    de dilatation dans la voûte, le bâtiment endormi. Les trois lampes froides sont visibles et
    portent leur boucle (sfx_lumen_boucle) si le décor la pose. 40 s."""
    r = nouveau_hasard(7190)
    L = mk(40.0)
    n = L + mk(5)
    t = np.arange(n) / SR
    conduites = sum(a * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) for f, a in ((55.0, 1.0), (110.0, 0.4), (165.0, 0.15)))
    conduites = conduites * 0.02 + filtre(bruit(r, n), lo=250, hi=1500) * 0.015
    clics = np.zeros(n)
    for _ in range(8):
        kk = mk(0.05)
        tt = np.arange(kk) / SR
        place(clics, np.sin(2 * np.pi * r.uniform(1200, 2400) * tt) * np.exp(-tt * 90) * 0.04, r.uniform(0, 39))
    st = st_de(conduites, 1.5, 0.4, 7191, 3000, n) + st_de(clics, 3.0, 0.7, 7193, 4000, n)
    return boucler(st, L, 3.0)


# --------------------------------------------------------------------------- ch. 5, Nikaea

def amb_nikaea_amphi():
    """L'amphithéâtre du Concile : des milliers d'Astartes et d'officiers sur les gradins de pierre, une
    rumeur grave sans mots qui roule dans la cavea, des armures qui bougent, le vent de la montagne
    qui passe au-dessus du mur de scène, des bannières qui claquent. 50 s."""
    r = nouveau_hasard(7200)
    L = mk(50.0)
    n = L + mk(6)
    t = np.arange(n) / SR
    rumeur = filtre(foule(r, 56.0, (85, 160), 30, "o")[:n], lo=120, hi=1200) * (0.8 + 0.2 * np.sin(2 * np.pi * t / 16.7))
    v, raf = vent(r, n, 250, 2500, 0.03, 12.0, 0.6)
    bannieres = np.zeros(n)
    for _ in range(14):
        kk = mk(0.25)
        tt = np.arange(kk) / SR
        place(bannieres, filtre(bruit(r, kk), lo=200, hi=2500) * np.exp(-tt * 18) * r.uniform(0.04, 0.09), r.uniform(0, 49))
    st = st_de(rumeur * 0.5 + armures(r, n, 40, 0.035), 3.5, 0.7, 7201, 3500, n) + st_de(v + bannieres * raf, 2.0, 0.4, 7203, 6000, n)
    return boucler(st, L, 4.0)


def amb_nikaea_exterieur():
    """Nikaea, l'arrivée : le vent de montagne contre la falaise, le gravier de l'allée, des oiseaux
    de proie très haut, et, venue du portail, la rumeur assourdie de l'amphithéâtre. 50 s."""
    r = nouveau_hasard(7210)
    L = mk(50.0)
    n = L + mk(6)
    v, _ = vent(r, n, 150, 2000, 0.06, 13.0, 0.65)
    rumeur = filtre(foule(r, 56.0, (85, 160), 24, "o")[:n], lo=100, hi=500) * 0.25
    rapaces = np.zeros(n)
    for t0 in (7.0, 31.0):
        kk = mk(1.4)
        tt = np.arange(kk) / SR
        f = 2600 * (1 - 0.3 * tt / 1.4)
        place(rapaces, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / 1.4) ** 2 * 0.03, t0)
    st = st_de(v, 1.0, 0.25, 7211, 6000, n) + st_de(rumeur + rapaces, 4.0, 0.85, 7213, 3000, n)
    return boucler(st, L, 4.0)


def amb_nikaea_feu():
    """Nikaea, la nuit, entre les pavillons : le vent dans les toiles lourdes, les haubans qui
    grincent, les insectes, des conversations basses dans d'autres feux (sans mots). Le feu du
    milieu est visible et porte sa boucle (sfx_brasero_boucle, posée dans le décor). 50 s."""
    r = nouveau_hasard(7220)
    L = mk(50.0)
    n = L + mk(6)
    t = np.arange(n) / SR
    v, raf = vent(r, n, 120, 1200, 0.04, 14.0, 0.6)
    toile = filtre(bruit(r, n), lo=80, hi=600) * raf ** 2 * 0.05
    haubans = epines(r, n, 6, 0.015)
    insectes = sum(np.sin(2 * np.pi * f0 * t) * (np.sin(2 * np.pi * t / per) > 0.3) * (0.5 + 0.5 * np.sin(2 * np.pi * 28 * t)) * 0.005
                   for f0, per in ((4100, 1.1), (4800, 0.8)))
    voix = np.zeros(n)
    for f0 in (90, 100, 115):
        tc = r.uniform(0, 5)
        while tc < 48.0:
            d = r.uniform(1.5, 3.0)
            place(voix, voix_parlee(r, d, f0, fermee=700.0) * r.uniform(0.4, 0.8), tc)
            tc += d + r.uniform(3.0, 9.0)
    st = st_de(v + toile + haubans + insectes, 1.2, 0.3, 7221, 5000, n) + st_de(voix * 0.15, 3.5, 0.8, 7223, 2000, n)
    return boucler(st, L, 4.0)


def amb_nikaea_tente():
    """La tente d'Akhenet, la nuit : la toile qui respire dans le vent, un hauban qui grince, le camp
    étouffé dehors (un feu lointain, une voix basse), les insectes à travers la toile. 45 s."""
    r = nouveau_hasard(7230)
    L = mk(45.0)
    n = L + mk(5)
    v, raf = vent(r, n, 80, 500, 0.04, 16.0, 0.7)
    toile = filtre(bruit(r, n), lo=60, hi=400) * raf ** 2 * 0.06
    dehors = filtre(boucle_feu(r, n, 7231), hi=1500) * 0.15
    voix = np.zeros(n)
    tc = 4.0
    while tc < 43.0:
        d = r.uniform(1.5, 3.0)
        place(voix, voix_parlee(r, d, 95, fermee=500.0) * 0.5, tc)
        tc += d + r.uniform(6.0, 12.0)
    st = st_de(v + toile + epines(r, n, 4, 0.012), 0.8, 0.2, 7233, 3000, n) + st_de(dehors + voix * 0.12, 2.0, 0.6, 7235, 1500, n)
    return boucler(st, L, 3.0)


# ------------------------------------------------------------------------ ch. 6, le nom

def amb_hangar_legion():
    """Le grand hangar, la Légion assemblée devant l'estrade : des milliers d'Astartes immobiles, la
    céramite qui bouge à peine, une respiration collective, le cœur du vaisseau, et l'immense
    réverbération d'acier. Le champ de la bouche est visible et porte sa boucle (sfx_champ_boucle,
    posée dans le décor). 50 s."""
    r = nouveau_hasard(7240)
    L = mk(50.0)
    n = L + mk(8)
    coeur = coeur_du_vaisseau(r, n, 0.6)
    air = filtre(bruit(r, n), lo=200, hi=1500) * 0.02
    st = st_de(coeur * 0.25 + air, 3.0, 0.5, 7241, 2500, n) + st_de(armures(r, n, 90, 0.12), 6.0, 0.9, 7243, 4000, n)
    return boucler(st, L, 5.0)


def champ_boucle():
    """Le champ de force bleu pâle de la bouche du hangar : un bourdonnement électrique profond qui
    respire, un grésillement fin à sa surface. Boucle de 6 s."""
    r = nouveau_hasard(7250)
    L = mk(6.0)
    n = L + mk(0.5)
    t = np.arange(n) / SR
    y = sum(a * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) for f, a in ((50.0, 1.0), (100.0, 0.6), (150.0, 0.3), (250.0, 0.12)))
    y = y * (0.9 + 0.1 * np.sin(2 * np.pi * t / 3.0)) * 0.06
    y += filtre(bruit(r, n), lo=3000, hi=9000) * 0.01 * (0.6 + 0.4 * np.abs(filtre(r.standard_normal(n), hi=3)) * 5)
    return boucler(reverb_st(y, 1.5, 0.3, 7251, 5000), L, 0.5)


def amb_ateliers():
    """Les ateliers du Vengeful Spirit, où l'on repeint les armures : les compresseurs, le sifflement
    des pistolets à peinture dans les cabines lointaines, des bras-servos, des outils sur la
    céramite, des serfs qui s'appellent (sans mots). Les cabines proches sont visibles : leur
    souffle porte sa boucle (sfx_peinture_boucle) si le décor la pose. 50 s."""
    r = nouveau_hasard(7260)
    L = mk(50.0)
    n = L + mk(6)
    t = np.arange(n) / SR
    coeur = coeur_du_vaisseau(r, n, 0.4)
    compresseur = (np.sin(2 * np.pi * 47 * t) + 0.5 * np.sin(2 * np.pi * 94 * t)) * (0.8 + 0.2 * (np.sin(2 * np.pi * t / 5.0) > 0)) * 0.025
    jets = np.zeros(n)
    for _ in range(10):
        d = r.uniform(1.5, 4.0)
        kk = mk(d)
        tt = np.arange(kk) / SR
        place(jets, filtre(bruit(r, kk), lo=2500, hi=9000) * np.clip(tt / 0.1, 0, 1) * np.clip((d - tt) / 0.2, 0, 1) * r.uniform(0.01, 0.025), r.uniform(0, 49 - d))
    outils = np.zeros(n)
    for _ in range(18):
        kk = mk(0.4)
        tt = np.arange(kk) / SR
        f0 = r.uniform(700, 1600)
        place(outils, sum(np.sin(2 * np.pi * f0 * h * tt) * np.exp(-tt * (15 + 8 * h)) / h for h in (1, 2.7)) * r.uniform(0.02, 0.05), r.uniform(0, 49))
    voix = np.zeros(n)
    for f0 in (130, 160):
        tc = r.uniform(0, 8)
        while tc < 48.0:
            d = r.uniform(0.6, 1.2)
            place(voix, voix_parlee(r, d, f0, fermee=1500.0) * 0.6, tc)
            tc += d + r.uniform(5.0, 12.0)
    st = (st_de(coeur * 0.15 + compresseur * 0.6, 2.0, 0.4, 7261, 3000, n)
          + st_de(jets + outils + armures(r, n, 15, 0.04) + voix * 0.12, 4.0, 0.8, 7263, 5000, n))
    return boucler(st, L, 4.0)


def peinture_boucle():
    """Une cabine de peinture proche : le pistolet qui souffle, le compresseur qui reprend. Boucle de 5 s."""
    r = nouveau_hasard(7270)
    L = mk(5.0)
    n = L + mk(0.4)
    t = np.arange(n) / SR
    jet = filtre(bruit(r, n), lo=2000, hi=9000) * (0.7 + 0.3 * (np.sin(2 * np.pi * t / 2.5) > -0.3)) * 0.05
    comp = filtre(np.sin(2 * np.pi * 52 * t) + 0.4 * np.sin(2 * np.pi * 104 * t), hi=400) * 0.03
    return boucler(reverb_st(jet + comp, 0.8, 0.2, 7271, 6000), L, 0.4)


if __name__ == "__main__":
    sauver("mus_e2_sanguinius", mus_sanguinius(), crete=0.85, rms_db=-20, finir=False)
    sauver("mus_e2_interex", mus_interex(), crete=0.85, rms_db=-22, finir=False)
    sauver("amb_e2_murder_epines", amb_murder_epines(), crete=0.6, rms_db=-26, finir=False)
    for i in range(3):
        sauver(f"sfx_tonnerre_{i + 1:02d}", tonnerre(i), crete=0.85)
    sauver("amb_e2_murder_ciel", amb_murder_ciel(), crete=0.5, rms_db=-28, finir=False)
    sauver("amb_e2_murder_campagne", amb_murder_campagne(), crete=0.7, rms_db=-26, finir=False)
    sauver("amb_e2_xenobia_sommet", amb_xenobia_sommet(), crete=0.5, rms_db=-29, finir=False)
    sauver("amb_e2_xenobia_alarme", amb_xenobia_alarme(), crete=0.7, rms_db=-24, finir=False)
    sauver("amb_e2_xenobia_salle", amb_xenobia_salle(), crete=0.4, rms_db=-33, finir=False)
    sauver("amb_e2_xenobia_coursive", amb_xenobia_coursive(), crete=0.4, rms_db=-32, finir=False)
    sauver("amb_e2_nikaea_amphi", amb_nikaea_amphi(), crete=0.6, rms_db=-25, finir=False)
    sauver("amb_e2_nikaea_exterieur", amb_nikaea_exterieur(), crete=0.6, rms_db=-27, finir=False)
    sauver("amb_e2_nikaea_feu", amb_nikaea_feu(), crete=0.5, rms_db=-30, finir=False)
    sauver("amb_e2_nikaea_tente", amb_nikaea_tente(), crete=0.4, rms_db=-32, finir=False)
    sauver("amb_e2_hangar_legion", amb_hangar_legion(), crete=0.5, rms_db=-27, finir=False)
    sauver("sfx_champ_boucle", champ_boucle(), crete=0.3, finir=False)
    sauver("amb_e2_ateliers", amb_ateliers(), crete=0.6, rms_db=-27, finir=False)
    sauver("sfx_peinture_boucle", peinture_boucle(), crete=0.4, finir=False)

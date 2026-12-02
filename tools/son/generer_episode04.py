#!/usr/bin/env python3
"""Son de l'épisode 4 (Auretia, Tizca, les Loups) : les 13 ambiances e4_* des .dlg du Narrative
Designer (PR #273, §5 de etude-heresie/episode-04/mise-en-scene/01-gestes-regards-coupes.md).

Règles : aucun vent (utilisateur, 01/12 ; aucune ambiance de l'épisode n'en demande). Rien d'occulte
dans le son : Tizca est une ville savante et vivante, la pyramide résonne comme du cristal, pas comme
un sortilège. Aucune voix : murmures, foules, chœur et chant du skald sont des syllabes sans mots.
Méthode A : ce qui est visible porte son son ; les ambiances gardent l'invisible et le lointain.
Pas de musique nouvelle (le motif d'Horus n'est pas utilisé dans l'épisode).

Graines 7600 à 7799. Usage : python3 tools/son/generer_episode04.py <dossier_wav>
"""
import numpy as np

from generer_ullanor import SR, mk, nouveau_hasard, filtre, bruit, place, boucler, sauver, foule, choeur
from generer_ep02 import coeur_du_vaisseau, voix_parlee, rire
from generer_ep01_ch3_5 import st_de, coup_de_feu, oiseaux
from generer_episode02 import bolter
from generer_episode02_ch3_6 import armures, boucle_feu, cloche_interex
from generer_episode03 import coque_qui_grince


# --------------------------------------------------------------------------------- outils

def murmures(r, n, voix, f0=(85, 140), fermee=1000.0, pause=(3.0, 9.0)):
    """Des conversations basses, sans un mot, chacune à son rythme."""
    y = np.zeros(n)
    for _ in range(voix):
        f = r.uniform(*f0)
        tc = r.uniform(0, 6)
        while tc < n / SR - 1.5:
            d = r.uniform(1.2, 3.5)
            place(y, voix_parlee(r, d, f, fermee=fermee) * r.uniform(0.3, 0.7), tc)
            tc += d + r.uniform(*pause)
    return y


def choc_metal(r, f0=None, force=1.0, dur=0.6):
    """Un objet de métal qui heurte du métal : le choc, deux partiels inharmoniques qui sonnent."""
    kk = mk(dur)
    tt = np.arange(kk) / SR
    f0 = f0 or r.uniform(300, 900)
    y = filtre(bruit(r, kk), lo=300, hi=4000) * np.exp(-tt * 70)
    for h, a, amort in ((1.0, 0.6, 9), (2.76, 0.35, 14), (5.4, 0.15, 22)):
        y += a * np.sin(2 * np.pi * f0 * h * tt + r.uniform(0, 6)) * np.exp(-tt * amort)
    return y * force


def presse(r, force=1.0):
    """Une presse d'usine lointaine : le coup sourd, la tôle qui sonne, le retour hydraulique."""
    kk = mk(1.6)
    tt = np.arange(kk) / SR
    y = np.sin(2 * np.pi * np.cumsum(70 * np.exp(-tt * 3) + 38) / SR) * np.exp(-tt * 6)
    y += filtre(bruit(r, kk), lo=60, hi=800) * np.exp(-tt * 12) * 0.6
    y += choc_metal(r, r.uniform(160, 260), 0.25, 1.6)
    retour = filtre(bruit(r, kk), lo=200, hi=900) * np.clip((tt - 0.6) / 0.3, 0, 1) * np.clip((1.5 - tt) / 0.3, 0, 1) * 0.08
    return (y + retour) * force


def pas(r, force=1.0, lourd=False):
    """Un pas sur la pierre, ou un pas d'Astartes."""
    kk = mk(0.25)
    tt = np.arange(kk) / SR
    if lourd:
        y = np.sin(2 * np.pi * r.uniform(55, 75) * tt) * np.exp(-tt * 25) + filtre(bruit(r, kk), lo=200, hi=2500) * np.exp(-tt * 45) * 0.5
    else:
        y = filtre(bruit(r, kk), lo=150, hi=2200) * np.exp(-tt * 40)
    return y * force


def raclement(r, dur=1.4, force=1.0):
    """Une caisse qu'on traîne sur un sol lisse : un frottement qui accroche et relâche."""
    kk = mk(dur)
    tt = np.arange(kk) / SR
    accroche = 0.6 + 0.4 * np.abs(filtre(r.standard_normal(kk), hi=14)) * 8
    y = filtre(bruit(r, kk), lo=120, hi=1400) * np.clip(accroche, 0, 1.6)
    return y * np.clip(tt / 0.08, 0, 1) * np.clip((dur - tt) / 0.15, 0, 1) * force


def servo_crane(r, dur=3.0, force=1.0):
    """Un servo-crâne qui passe : un bourdon d'antigrav qui approche et s'éloigne (effet de
    Doppler léger), un petit servo qui pivote au milieu."""
    kk = mk(dur)
    tt = np.arange(kk) / SR
    s = tt / dur
    f = r.uniform(170, 230) * (1 + 0.03 * (0.5 - s))
    ph = np.cumsum(f) / SR
    y = np.sin(2 * np.pi * ph) + 0.4 * np.sin(4 * np.pi * ph) + 0.15 * np.sin(6 * np.pi * ph)
    y *= np.sin(np.pi * s) ** 2
    k0 = mk(dur * r.uniform(0.35, 0.6))
    ks = mk(0.18)
    fs = r.uniform(900, 1300) * (1 + 0.4 * np.arange(ks) / ks)
    place(y, np.sin(2 * np.pi * np.cumsum(fs) / SR) * np.hanning(ks) * 0.25, k0 / SR)
    return filtre(y, hi=3000) * force * 0.15


def eau(r, n, force=1.0, gouttes=200):
    """Une fontaine : un ruissellement continu et des gouttes claires qui tombent dans un bassin."""
    t = np.arange(n) / SR
    y = filtre(bruit(r, n), lo=300, hi=2500) * (0.8 + 0.2 * np.abs(filtre(r.standard_normal(n), hi=8)) * 6) * 0.05
    for _ in range(gouttes):
        kk = mk(0.05)
        tt = np.arange(kk) / SR
        f = r.uniform(700, 1800) * (1 + 1.2 * tt / 0.05)
        place(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-tt * 70) * r.uniform(0.02, 0.06), r.uniform(0, n / SR - 0.1))
    return y * force


def carillon(r, n, nombre, force=1.0):
    """Des carillons de cristal portés par la ville : quelques notes claires d'une gamme pentatonique,
    jamais une mélodie."""
    y = np.zeros(n)
    gamme = (0, 2, 4, 7, 9, 12, 14)
    for _ in range(nombre):
        t0 = r.uniform(0, n / SR - 4)
        base = 880 * 2 ** (gamme[int(r.integers(len(gamme)))] / 12)
        for k in range(int(r.integers(1, 4))):
            f = base * 2 ** (gamme[int(r.integers(len(gamme)))] / 12 - 1)
            place(y, cloche_interex(r, f, 3.5, r.uniform(0.3, 0.7)), t0 + k * r.uniform(0.2, 0.45))
    return filtre(y, hi=6000) * force


def resonance_cristal(r, n, force=1.0, periode=None):
    """Le cristal de la pyramide qui résonne : des partiels purs qui battent lentement entre eux.
    Les fréquences sont des multiples de 1/periode, pour une boucle exacte."""
    t = np.arange(n) / SR
    q = 1.0 / periode
    y = np.zeros(n)
    for f, a in ((660.0, 1.0), (660.0 + 2 * q, 0.8), (990.0 + q, 0.45), (1320.0 + 3 * q, 0.3), (1485.0, 0.18), (1980.0 + 2 * q, 0.1)):
        y += a * np.sin(2 * np.pi * f * t + r.uniform(0, 6.3))
    return y * 0.03 * force


def bourdon(r, n, f=55.0, force=1.0):
    """Un bourdon grave tenu (harmoniques stables)."""
    t = np.arange(n) / SR
    return sum(a * np.sin(2 * np.pi * f * h * t + r.uniform(0, 6)) for h, a in ((1, 1.0), (2, 0.45), (3, 0.2), (4, 0.1), (6, 0.04))) * 0.08 * force


def stereo_periodique(gauche, droite):
    return np.stack([gauche, droite], 1)


# ------------------------------------------------------------------- Vengeful Spirit (ch. 1, 5)

def amb_salle_audience():
    """La salle d'audience du Vengeful Spirit : une grande salle de pierre et de métal, des
    murmures d'Astartes et d'officiers, la céramite qui bouge ; pas de cuivre. Le silence des portes
    fermées passe par la coupure de l'ambiance dans le .dlg. 45 s."""
    r = nouveau_hasard(7600)
    L = mk(45.0)
    n = L + mk(6)
    coeur = coeur_du_vaisseau(r, n, 0.3)
    voix = murmures(r, n, 7, (78, 110)) * 0.35 + murmures(r, n, 4, (120, 170), 1300.0, (5.0, 12.0)) * 0.2
    st = st_de(coeur * 0.22, 2.0, 0.3, 7601, 2500, n) + st_de(voix + armures(r, n, 22, 0.04), 4.5, 0.65, 7603, 4000, n)
    return boucler(st, L, 4.0)


def amb_coursives_alarme():
    """Les coursives de service pendant l'alerte : une alarme rouge en boucle (deux tons graves, une
    pulsation par seconde et demie), des tirs loin dans les ponts, le métal qui résonne, des pas qui
    courent. Pas de sirène aiguë. 40 s."""
    r = nouveau_hasard(7610)
    L = mk(40.0)
    n = L + mk(5)
    t = np.arange(n) / SR
    coeur = coeur_du_vaisseau(r, n, 0.35)
    porte = filtre((np.sin(2 * np.pi * t / 1.6) > -0.2).astype(float), hi=30)            # 40 s = 25 cycles exacts
    f = np.where((t % 3.2) < 1.6, 247.0, 208.0)
    ph = np.cumsum(f) / SR
    alarme = filtre(np.sign(np.sin(2 * np.pi * ph)) * 0.6 + np.sin(4 * np.pi * ph) * 0.3, lo=150, hi=1600) * porte * 0.05
    tirs = np.zeros(n)
    tc = 1.5
    while tc < 38.0:
        place(tirs, bolter(r, r.uniform(0.2, 0.45)) if r.random() < 0.6 else coup_de_feu(r, 0.25, r.random() < 0.5), tc)
        tc += r.uniform(1.0, 4.5)
    metal = np.zeros(n)
    for _ in range(10):
        place(metal, choc_metal(r, force=r.uniform(0.05, 0.12)), r.uniform(0, 39))
    course = np.zeros(n)
    for _ in range(3):
        t0 = r.uniform(0, 34)
        for k in range(10):
            place(course, pas(r, r.uniform(0.15, 0.25), lourd=True), t0 + k * r.uniform(0.32, 0.4))
    st = (st_de(coeur * 0.4 + alarme, 1.8, 0.4, 7611, 3000, n)
          + st_de(filtre(tirs, hi=1800) * 0.6 + metal + course * 0.5, 3.5, 0.75, 7613, 3000, n))
    return boucler(st, L, 3.0)


def amb_quartiers_sefa():
    """La cabine de Sefa : une petite pièce, la lampe qui bourdonne à peine, le vaisseau au loin
    sous le plancher, un bruit de papier ou de vêtement. Pas d'aération qui souffle. 40 s."""
    r = nouveau_hasard(7650)
    L = mk(40.0)
    n = L + mk(3)
    t = np.arange(n) / SR
    fond = filtre(coeur_du_vaisseau(r, n, 0.6), hi=110) * 0.05 + filtre(bruit(r, n), lo=200, hi=900) * 0.012
    lampe = (np.sin(2 * np.pi * 100 * t) + 0.5 * np.sin(2 * np.pi * 200 * t) + 0.3 * np.sin(2 * np.pi * 300 * t)) * 0.004
    gestes = np.zeros(n)
    for t0 in (9.0, 23.5, 33.0):
        kk = mk(0.5)
        tt = np.arange(kk) / SR
        place(gestes, filtre(bruit(r, kk), lo=500, hi=3000) * np.exp(-tt * 10) * 0.025, t0)
    st = st_de(fond + lampe + gestes, 0.6, 0.2, 7651, 3500, n)
    return boucler(st, L, 2.0)


def amb_salle_astropathique():
    """La coursive astropathique : très calme ; derrière une porte épaisse, un chœur d'astropathes
    à peine audible, des accords lents, étouffés. Rien d'inquiétant : des voix qui chantent loin.
    45 s."""
    r = nouveau_hasard(7700)
    L = mk(45.0)
    n = L + mk(6)
    fond = filtre(coeur_du_vaisseau(r, n, 0.4), hi=120) * 0.15
    ch = np.zeros(n)
    accords = ((0, 7, 12), (-2, 5, 10), (-4, 3, 8), (0, 7, 15))
    for i, acc in enumerate(accords):
        for d in acc:
            place(ch, choeur(r, 110 * 2 ** (d / 12), 12.5, "u", voix=5, force=0.5, attaque=2.5), i * 11.25)
    ch = filtre(ch, lo=80, hi=600) * 0.35                                               # derrière la porte
    st = st_de(fond, 1.0, 0.2, 7701, 2500, n) + st_de(ch, 5.0, 0.8, 7703, 1500, n)
    return boucler(st, L, 5.0)


# --------------------------------------------------------------------------- Auretia (ch. 2)

def amb_cites_usines():
    """Les cités-usines d'Auretia pendant la prise : les machines qui tournent encore, des presses
    lointaines, des feux, des tirs épars dans les rues. 45 s."""
    r = nouveau_hasard(7620)
    L = mk(45.0)
    n = L + mk(6)
    t = np.arange(n) / SR
    machines = sum(a * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) for f, a in ((40.0, 1.0), (60.0, 0.6), (80.0, 0.3), (120.0, 0.25), (180.0, 0.08)))
    machines = machines * (0.85 + 0.15 * np.sin(2 * np.pi * t / 9.0)) * 0.012 + filtre(bruit(r, n), lo=80, hi=500) * 0.015
    presses = np.zeros(n)
    tc = 0.8
    while tc < 43.0:
        place(presses, presse(r, r.uniform(0.15, 0.3)), tc)
        tc += r.uniform(2.2, 3.4)
    feu = boucle_feu(r, n, 7621) * 0.18
    tirs = np.zeros(n)
    tc = 2.0
    while tc < 42.0:
        place(tirs, coup_de_feu(r, r.uniform(0.2, 0.4), r.random() < 0.6), tc)
        tc += r.uniform(2.0, 7.0)
    st = (st_de(machines + feu, 1.5, 0.3, 7623, 3000, n)
          + st_de(presses + filtre(tirs, hi=2200) * 0.5, 4.5, 0.85, 7625, 2500, n))
    return boucler(st, L, 4.0)


def amb_place():
    """Une place d'Auretia : plus sec, l'espace ouvert entre les façades. Des tirs isolés, un par un,
    avec leur écho sur la pierre ; entre eux, les usines très loin et des gravats qui retombent.
    40 s."""
    r = nouveau_hasard(7630)
    L = mk(40.0)
    n = L + mk(5)
    fond = filtre(bruit(r, n), lo=40, hi=250) * 0.025
    tirs = np.zeros(n)
    tc = 1.0
    while tc < 37.0:
        place(tirs, coup_de_feu(r, r.uniform(0.35, 0.6), r.random() < 0.5) if r.random() < 0.7 else bolter(r, r.uniform(0.3, 0.5)), tc)
        tc += r.uniform(3.0, 7.0)
    gravats = np.zeros(n)
    for _ in range(6):
        t0 = r.uniform(0, 38)
        for k in range(int(r.integers(3, 8))):
            kk = mk(0.06)
            tt = np.arange(kk) / SR
            place(gravats, filtre(bruit(r, kk), lo=500, hi=3500) * np.exp(-tt * 60) * r.uniform(0.02, 0.06), t0 + k * r.uniform(0.05, 0.15))
    st = st_de(fond + gravats, 1.5, 0.3, 7631, 3500, n) + st_de(filtre(tirs, hi=3000) * 0.7, 2.2, 0.55, 7633, 3500, n)
    return boucler(st, L, 3.0)


def amb_salle_stc():
    """La salle des STC : une salle propre et calme, l'air conditionné à peine, des servo-crânes qui
    passent, des caisses qu'on traîne au fond, un serf qui parle bas. 45 s."""
    r = nouveau_hasard(7640)
    L = mk(45.0)
    n = L + mk(5)
    t = np.arange(n) / SR
    fond = (np.sin(2 * np.pi * 60 * t) * 0.3 + np.sin(2 * np.pi * 120 * t) * 0.15) * 0.01 + filtre(bruit(r, n), lo=100, hi=500) * 0.01
    cranes = np.zeros(n)
    for t0 in (3.0, 15.0, 27.5, 37.0):
        place(cranes, servo_crane(r, r.uniform(2.5, 4.0), r.uniform(0.6, 1.0)), t0 + r.uniform(-1, 1))
    caisses = np.zeros(n)
    for t0 in (8.0, 21.0, 33.0):
        place(caisses, raclement(r, r.uniform(1.0, 1.8), 0.05), t0)
        place(caisses, choc_metal(r, r.uniform(120, 200), 0.05, 0.4), t0 + 1.9)
    voix = murmures(r, n, 1, (120, 140), 1100.0, (8.0, 15.0)) * 0.12
    st = st_de(fond, 1.0, 0.2, 7641, 3000, n) + st_de(cranes + caisses + voix, 2.8, 0.55, 7643, 4500, n)
    return boucler(st, L, 3.0)


def amb_usines_eteintes():
    """Auretia, à la fin : les usines se sont tues. Presque rien : du métal qui refroidit (des tics,
    des tintements), une poutre qui travaille, le grave d'une ville vide. 40 s."""
    r = nouveau_hasard(7660)
    L = mk(40.0)
    n = L + mk(5)
    fond = filtre(bruit(r, n), lo=30, hi=180) * 0.02
    tics = np.zeros(n)
    for _ in range(45):
        kk = mk(0.12)
        tt = np.arange(kk) / SR
        f = r.uniform(1500, 4500)
        place(tics, (np.sin(2 * np.pi * f * tt) * np.exp(-tt * 60) + filtre(bruit(r, kk), lo=2000, hi=6000) * np.exp(-tt * 200) * 0.3) * r.uniform(0.004, 0.015), r.uniform(0, 39))
    tintements = np.zeros(n)
    for _ in range(5):
        place(tintements, choc_metal(r, r.uniform(400, 900), r.uniform(0.01, 0.025), 1.2), r.uniform(0, 38))
    poutre = np.zeros(n)
    place(poutre, coque_qui_grince(r, 4.0, 0.03), 17.0)
    st = st_de(fond, 1.5, 0.3, 7661, 2000, n) + st_de(tics + tintements + poutre, 3.5, 0.7, 7663, 5000, n)
    return boucler(st, L, 3.0)


# ----------------------------------------------------------------------------- Tizca (ch. 3, 4)

def amb_tizca():
    """Tizca le jour : une ville vivante et savante. Des voix sur les places (sans mots), l'eau des
    fontaines, des carillons de cristal portés de loin, des oiseaux. Une ville en paix. 50 s."""
    r = nouveau_hasard(7670)
    L = mk(50.0)
    n = L + mk(6)
    rumeur = filtre(foule(r, n / SR, (110, 260), 8, "e")[:n], lo=200, hi=2000) * 0.25
    voix = murmures(r, n, 6, (100, 220), 1600.0, (2.0, 6.0)) * 0.15
    st = (st_de(rumeur, 3.0, 0.7, 7671, 3000, n)
          + st_de(voix + eau(r, n, 0.7) + oiseaux(r, n, 14, L / SR - 1), 1.8, 0.45, 7673, 6000, n)
          + st_de(carillon(r, n, 9, 0.25), 4.0, 0.8, 7675, 6000, n))
    return boucler(st, L, 4.0)


def _pyramide(r, n, L, force_cristal):
    bas = bourdon(r, n, 55.0, 0.45)
    cristal = resonance_cristal(r, n, force_cristal, periode=L / SR)
    return bas, cristal


def amb_pyramide():
    """La pyramide de Photep : le cristal qui résonne (des partiels purs qui battent lentement), un
    bourdon grave tenu. Un lieu de savoir, pas de rite. Boucle exacte de 40 s."""
    r = nouveau_hasard(7680)
    L = mk(40.0)
    t = np.arange(L) / SR
    bas, cristal = _pyramide(r, L, L, 1.0)
    souffle = (0.85 + 0.15 * np.sin(2 * np.pi * t / 20.0))
    g = (bas + cristal) * souffle
    d = (bas + resonance_cristal(nouveau_hasard(7682), L, 1.0, L / SR)) * souffle
    return stereo_periodique(g, d)


def amb_pyramide_silence():
    """La pyramide après le sort : la même résonance, éteinte. Le bourdon à peine, le cristal qui ne
    sonne presque plus, assourdi. Boucle exacte de 40 s."""
    r = nouveau_hasard(7680)                                                            # la même salle
    L = mk(40.0)
    bas, cristal = _pyramide(r, L, L, 1.0)
    g = filtre(bas, hi=120) * 0.5 + filtre(cristal, hi=900) * 0.06
    d = filtre(bas, hi=120) * 0.5 + filtre(resonance_cristal(nouveau_hasard(7682), L, 1.0, L / SR), hi=900) * 0.06
    return stereo_periodique(g, d)


def amb_tizca_nuit():
    """Tizca la nuit : la ville qui se tait. Une fontaine au loin, des pas de sentinelles sur les
    remparts, de rares voix, un carillon une fois. 45 s."""
    r = nouveau_hasard(7690)
    L = mk(45.0)
    n = L + mk(5)
    fond = filtre(bruit(r, n), lo=40, hi=200) * 0.012
    rondes = np.zeros(n)
    for t0 in (4.0, 26.0):
        for k in range(14):
            place(rondes, pas(r, r.uniform(0.04, 0.07)), t0 + k * r.uniform(0.55, 0.65))
    voix = murmures(r, n, 2, (110, 160), 1200.0, (10.0, 18.0)) * 0.08
    st = (st_de(fond + eau(r, n, 0.15, 40), 2.0, 0.5, 7691, 3000, n)
          + st_de(rondes + voix, 3.0, 0.7, 7693, 4000, n)
          + st_de(carillon(r, n, 1, 0.12), 5.0, 0.85, 7695, 5000, n))
    return boucler(st, L, 4.0)


# -------------------------------------------------------------------------- les Loups (ch. 5)

def pierre_a_aiguiser(r, n, t0, coups, force=0.03):
    """Une pierre sur une lame : des passes longues et régulières, le métal qui chante un peu."""
    y = np.zeros(n)
    tc = t0
    for _ in range(coups):
        d = r.uniform(0.45, 0.6)
        kk = mk(d)
        tt = np.arange(kk) / SR
        passe = filtre(bruit(r, kk), lo=1800, hi=6500) * np.sin(np.pi * tt / d) ** 1.5
        passe += np.sin(2 * np.pi * r.uniform(2800, 3400) * tt) * np.sin(np.pi * tt / d) * 0.08
        place(y, passe * force, tc)
        tc += d + r.uniform(0.5, 0.8)
    return y


def chant_skald(r, n, t0):
    """Le skald chante Nikaea, sans un mot : une voix grave sur une mélopée modale, et la meute qui
    reprend le refrain. Une seule fois dans la boucle."""
    y = np.zeros(n)
    melodie = ((0, 1.2), (3, 0.8), (5, 1.0), (3, 0.8), (0, 1.6), (-2, 0.8), (0, 2.0))
    tc = t0
    for d, dur in melodie:
        place(y, choeur(r, 98 * 2 ** (d / 12), dur + 0.15, "a", voix=1, force=0.5, attaque=0.08), tc)
        tc += dur
    tc += 0.6
    for d, dur in ((0, 1.0), (5, 1.0), (3, 1.2), (0, 2.0)):                              # la meute
        place(y, choeur(r, 98 * 2 ** (d / 12), dur + 0.2, "o", voix=10, force=0.6, attaque=0.1), tc)
        tc += dur
    return filtre(y, hi=2500)


def amb_loups():
    """Le vaisseau des Loups : des feux, des voix rauques et des rires, une pierre sur une lame, et le
    skald qui chante, une fois, repris par la meute. 55 s."""
    r = nouveau_hasard(7710)
    L = mk(55.0)
    n = L + mk(6)
    coeur = coeur_du_vaisseau(r, n, 0.25)
    feu = boucle_feu(r, n, 7711) * 0.18
    voix = murmures(r, n, 6, (75, 105), 1300.0, (2.0, 7.0)) * 0.3
    rires = np.zeros(n)
    for _ in range(4):
        place(rires, rire(r, r.uniform(85, 110)) * 0.12, r.uniform(0, 52))
    lame = pierre_a_aiguiser(r, n, 2.0, 14) + pierre_a_aiguiser(r, n, 33.0, 12)
    skald = chant_skald(r, n, 16.0)
    st = (st_de(coeur * 0.4 + feu, 1.5, 0.3, 7713, 3000, n)
          + st_de(voix + rires + armures(r, n, 14, 0.04), 3.0, 0.6, 7715, 3500, n)
          + st_de(lame, 1.2, 0.3, 7717, 6000, n)
          + st_de(skald * 0.35, 3.5, 0.65, 7719, 3000, n))
    return boucler(st, L, 4.0)


if __name__ == "__main__":
    sauver("amb_e4_salle_audience", amb_salle_audience(), crete=0.6, rms_db=-29, finir=False)
    sauver("amb_e4_coursives_alarme", amb_coursives_alarme(), crete=0.7, rms_db=-27, finir=False)
    sauver("amb_e4_cites_usines", amb_cites_usines(), crete=0.7, rms_db=-27, finir=False)
    sauver("amb_e4_place", amb_place(), crete=0.7, rms_db=-30, finir=False)
    sauver("amb_e4_salle_stc", amb_salle_stc(), crete=0.5, rms_db=-32, finir=False)
    sauver("amb_e4_quartiers_sefa", amb_quartiers_sefa(), crete=0.4, rms_db=-34, finir=False)
    sauver("amb_e4_usines_eteintes", amb_usines_eteintes(), crete=0.4, rms_db=-36, finir=False)
    sauver("amb_e4_tizca", amb_tizca(), crete=0.6, rms_db=-28, finir=False)
    sauver("amb_e4_pyramide", amb_pyramide(), crete=0.5, rms_db=-30, finir=False)
    sauver("amb_e4_pyramide_silence", amb_pyramide_silence(), crete=0.3, rms_db=-40, finir=False)
    sauver("amb_e4_tizca_nuit", amb_tizca_nuit(), crete=0.4, rms_db=-34, finir=False)
    sauver("amb_e4_salle_astropathique", amb_salle_astropathique(), crete=0.4, rms_db=-34, finir=False)
    sauver("amb_e4_loups", amb_loups(), crete=0.7, rms_db=-27, finir=False)

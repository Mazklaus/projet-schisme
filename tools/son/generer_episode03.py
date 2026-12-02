#!/usr/bin/env python3
"""Son de l'épisode 3 (Davin) : les 12 ambiances e3_* des .dlg du Narrative Designer (PR #167,
§5 de etude-heresie/episode-03/mise-en-scene/01-gestes-regards-coupes.md), deux bruitages
d'événement et la musique de l'épisode.

Règles : ni pacte, ni Warp, ni démon dans le son (GD) ; les malades sont des malades, filmés de
loin : des toux, des pas qui traînent, jamais des cris de monstres. Le marais n'a ni insecte ni
oiseau (c'est un point du texte). Le vent n'est jamais au premier plan (retours de l'utilisateur,
01/12) : il passe par adoucir(). Méthode A : ce qui est visible porte son son ; les ambiances gardent
l'invisible et le lointain. Aucune voix : prières, murmures et foules sont des syllabes sans mots.

Leitmotivs (leitmotivs.py, §7 de la concordance du ND) :
  mus_e3_torches       la note basse tenue des jours devant le temple (proposition du ND)
  mus_e3_legion_lente  la Légion, une seule fois, ralentie et déformée, quand les portes s'ouvrent
  mus_archive          le motif de l'archive pour les archives des chapitres
  mus_archive_coupe    le même, coupé avant la dernière note (ch. 5, « Je n'ai rien gardé »)

Graines 7400 à 7599. Usage : python3 tools/son/generer_episode03.py <dossier_wav>
"""
import numpy as np

from generer_ullanor import (SR, mk, nouveau_hasard, filtre, formants, bruit, place, boucler, sauver, adoucir,
                             foule, choeur, orgue, cuivre)
from generer_ep02 import coeur_du_vaisseau, voix_parlee
from generer_ep01_ch3_5 import st_de
from generer_episode02 import bolter, vox_canal
from generer_episode02_ch3_6 import armures, boucle_feu, cordes, harpe
from generer_musique_ep01 import jouer, _harpe, _cordes, _cor, pedale, D2, D3, G3
from leitmotivs import LEGION, ARCHIVE, HORUS


# ------------------------------------------------------------------------------- matériaux

def eau_stagnante(r, n, force=1.0):
    """L'eau qui ne coule pas : des bulles qui remontent de la vase (petits glissés graves), un
    clapotis lent contre les herbes, rien d'aigu."""
    t = np.arange(n) / SR
    y = filtre(bruit(r, n), lo=80, hi=450) * 0.025 * (0.7 + 0.3 * np.sin(2 * np.pi * t / 9.0))
    for _ in range(int(n / SR * 1.2)):                                                  # bulles
        kk = mk(r.uniform(0.04, 0.09))
        tt = np.arange(kk) / SR
        f = r.uniform(180, 420) * (1 + 1.5 * tt / tt[-1])
        place(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / tt[-1]) * r.uniform(0.02, 0.06), r.uniform(0, n / SR))
    for _ in range(int(n / SR * 0.4)):                                                  # un clapot
        kk = mk(0.5)
        tt = np.arange(kk) / SR
        place(y, filtre(bruit(r, kk), lo=150, hi=900) * np.exp(-tt * 9) * np.clip(tt / 0.05, 0, 1) * r.uniform(0.03, 0.07), r.uniform(0, n / SR))
    return y * force


def pas_vase(r, force=1.0):
    """Un pas dans la vase : le pied qui s'enfonce, puis la succion quand il se retire."""
    kk = mk(0.7)
    tt = np.arange(kk) / SR
    enfonce = filtre(bruit(r, kk), lo=90, hi=700) * np.exp(-tt * 18) * np.clip(tt / 0.02, 0, 1)
    k0 = mk(0.35)
    succion = np.zeros(kk)
    t2 = tt[:kk - k0]
    f = 260 * (1 + 2.0 * t2 / t2[-1])
    succion[k0:] = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t2 * 14) * 0.35 + filtre(bruit(r, kk - k0), lo=300, hi=1500) * np.exp(-t2 * 20) * 0.3
    return (enfonce + succion) * force


def toux(r, force=1.0, f0=None):
    """Une toux de fièvre, sans mot : deux ou trois secousses voisées, rauques."""
    f0 = f0 or r.uniform(95, 140)
    y = np.zeros(mk(1.5))
    tc = 0.0
    for _ in range(int(r.integers(2, 4))):
        kk = mk(r.uniform(0.12, 0.2))
        tt = np.arange(kk) / SR
        ph = np.cumsum(f0 * (1 - 0.2 * tt / tt[-1])) / SR
        v = (2 * (ph % 1) - 1) * 0.5 + bruit(r, kk) * 0.8
        c = formants(v, (550.0, 1300.0, 2400.0), (200.0, 300.0, 400.0), (1.0, 0.5, 0.2)) * np.exp(-tt * 14) * np.clip(tt / 0.008, 0, 1)
        place(y, c, tc)
        tc += kk / SR + r.uniform(0.08, 0.2)
    return y * force


def coque_qui_grince(r, dur=4.0, force=1.0):
    """Une coque échouée qui travaille : un gémissement de métal grave qui glisse, très lent."""
    kk = mk(dur)
    tt = np.arange(kk) / SR
    f = r.uniform(70, 130) * (1 + 0.25 * np.sin(np.pi * tt / dur) * r.choice([-1, 1]))
    ph = np.cumsum(f) / SR
    y = sum(a * np.sin(2 * np.pi * h * ph + r.uniform(0, 6)) for h, a in ((1, 1.0), (2.03, 0.5), (3.1, 0.3), (4.4, 0.15)))
    y *= np.sin(np.pi * tt / dur) ** 2 * (0.7 + 0.3 * np.abs(filtre(r.standard_normal(kk), hi=6)) * 5)
    return filtre(y, hi=1500) * force


def coup_pierre(r, force=1.0):
    """Un poing ganté sur une porte de pierre : le choc mat, la pierre qui sonne grave."""
    kk = mk(1.2)
    tt = np.arange(kk) / SR
    choc = filtre(bruit(r, kk), lo=60, hi=1200) * np.exp(-tt * 40)
    pierre = sum(np.sin(2 * np.pi * f * tt) * np.exp(-tt * d) for f, d in ((62.0, 6.0), (97.0, 9.0), (151.0, 14.0)))
    return (choc + pierre * 0.4) * force


def toile(r, dur=1.2, force=1.0):
    """Une toile de tente qu'on secoue ou qu'on plie : un froissé grave, par à-coups, sans souffle."""
    kk = mk(dur)
    tt = np.arange(kk) / SR
    acoups = np.abs(filtre(r.standard_normal(kk), hi=12)) * 8
    return filtre(bruit(r, kk), lo=200, hi=1600) * acoups * np.sin(np.pi * tt / dur) * 0.2 * force


def prieres(r, n, voix=14, force=1.0):
    """Des prières basses sans mots : beaucoup de voix graves qui murmurent chacune à son rythme,
    rien d'intelligible, rien d'étrange ; on prie l'Empereur et le primarque."""
    y = np.zeros(n)
    for _ in range(voix):
        f0 = r.uniform(80, 120)
        tc = r.uniform(0, 3)
        while tc < n / SR - 1:
            d = r.uniform(2.0, 5.0)
            place(y, voix_parlee(r, d, f0, fermee=700.0) * r.uniform(0.3, 0.7), tc)
            tc += d + r.uniform(0.5, 2.5)
    return y / np.sqrt(voix) * force


# ------------------------------------------------------------------------------- ambiances

def amb_salle_conseil():
    """Le conseil de guerre : une grande salle pleine, des murmures de géants (des Astartes qui
    parlent bas, sans un mot), la céramite qui bouge, le cœur du vaisseau sous le pont. Le moment où
    la salle se lève est un bruitage à part (sfx_e3_salle_se_leve). 45 s."""
    r = nouveau_hasard(7400)
    L = mk(45.0)
    n = L + mk(6)
    coeur = coeur_du_vaisseau(r, n, 0.3)
    murmures = np.zeros(n)
    for _ in range(9):
        f0 = r.uniform(78, 100)
        tc = r.uniform(0, 6)
        while tc < 44.0:
            d = r.uniform(1.5, 4.0)
            place(murmures, voix_parlee(r, d, f0, fermee=1000.0) * r.uniform(0.3, 0.7), tc)
            tc += d + r.uniform(3.0, 9.0)
    st = (st_de(coeur * 0.5, 2.0, 0.3, 7401, 2500, n) + st_de(murmures * 0.35 + armures(r, n, 30, 0.05), 3.5, 0.6, 7403, 4000, n))
    return boucler(st, L, 4.0)


def sfx_salle_se_leve():
    """La salle du conseil qui se lève derrière Horus : des dizaines d'Astartes qui se dressent,
    céramite, servos, des sièges lourds qui raclent, puis les pas qui s'assurent. 4 s."""
    r = nouveau_hasard(7410)
    n = mk(4.5)
    y = np.zeros(n)
    for _ in range(40):
        t0 = abs(r.normal(0.6, 0.35))
        kk = mk(0.5)
        tt = np.arange(kk) / SR
        f = r.uniform(700, 1100) * (1 + 0.4 * tt / tt[-1])
        place(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / tt[-1]) * r.uniform(0.01, 0.03), t0)   # servos
        kk = mk(0.6)
        tt = np.arange(kk) / SR
        place(y, filtre(bruit(r, kk), lo=120, hi=900) * np.exp(-tt * 6) * np.clip(tt / 0.1, 0, 1) * r.uniform(0.03, 0.07), t0 + 0.1)  # siège qui racle
        place(y, np.sin(2 * np.pi * r.uniform(55, 70) * tt) * np.exp(-tt * 20) * r.uniform(0.05, 0.12), t0 + r.uniform(0.6, 1.2))   # le pied qui se pose
    return st_de(y + armures(r, n, 50, 0.08), 3.0, 0.55, 7411, 4000, n)


def amb_marais():
    """Davin, le marais : de l'eau stagnante, des bulles, un clapot, des pas dans la vase. Aucun
    insecte, aucun oiseau : c'est ce qui inquiète (point du texte). Un air lourd, à peine. 50 s."""
    r = nouveau_hasard(7420)
    L = mk(50.0)
    n = L + mk(5)
    eau = eau_stagnante(r, n)
    pas = np.zeros(n)
    for t0 in (6.0, 27.0, 39.0):
        for p in range(int(r.integers(4, 8))):
            place(pas, pas_vase(r, r.uniform(0.04, 0.08)), t0 + p * r.uniform(0.9, 1.2))
    air = adoucir(bruit(r, n, lo=60, hi=400), 0.3)
    st = st_de(eau + air, 1.2, 0.25, 7421, 3500, n) + st_de(pas, 2.0, 0.4, 7423, 3000, n)
    return boucler(st, L, 4.0)


def amb_epave(r_graine=7430):
    """Le périmètre de l'épave : le même marais, la coque échouée qui grince, et de temps en temps le
    vox de la compagnie (porteuse brève, syllabes sans mots, clics). 50 s."""
    r = nouveau_hasard(r_graine)
    L = mk(50.0)
    n = L + mk(5)
    eau = eau_stagnante(r, n, 0.8)
    coque = np.zeros(n)
    for t0 in (3.0, 12.0, 19.0, 27.0, 33.5, 43.0):
        place(coque, coque_qui_grince(r, r.uniform(3.0, 5.0), r.uniform(0.04, 0.07)), t0)
    vox = np.zeros(n)
    for t0 in (11.0, 41.0):                                                            # deux appels, pas une porteuse continue
        d = r.uniform(1.2, 2.0)
        canal = vox_canal(r, mk(d + 0.3)) * 0.5
        v = voix_parlee(r, d, r.choice([95, 105, 112]), fermee=3000.0)
        v = np.tanh(filtre(v, lo=450, hi=2800) * 3.0) * 0.2
        canal[:len(v)] += v
        place(vox, canal * np.sin(np.pi * np.arange(len(canal)) / len(canal)) ** 0.3, t0)
    st = st_de(eau, 1.2, 0.25, 7431, 3500, n) + st_de(coque, 4.0, 0.7, 7433, 1800, n) + st_de(vox * 0.4, 0.8, 0.15, 7435, 4000, n)
    return boucler(st, L, 4.0)


def amb_epave_assaut():
    """L'assaut des malades autour de l'épave : les bolters de la compagnie à moyenne distance, des
    cris lointains (des hommes, sans mots), des pas qui traînent dans l'eau. Des malades, pas des
    monstres. 45 s."""
    r = nouveau_hasard(7440)
    L = mk(45.0)
    n = L + mk(5)
    eau = eau_stagnante(r, n, 0.6)
    tirs = np.zeros(n)
    tc = 0.5
    while tc < 44.0:
        for k in range(int(r.integers(1, 4))):
            place(tirs, bolter(r, r.uniform(0.3, 0.6)), tc + k * 0.17)
        tc += r.uniform(1.2, 3.5)
    cris = np.zeros(n)
    for _ in range(8):
        d = r.uniform(0.6, 1.4)
        v = voix_parlee(r, d, r.uniform(150, 210), fermee=1800.0)
        place(cris, np.tanh(v * 2.0) * r.uniform(0.15, 0.3), r.uniform(0, 43.0))
    traine = np.zeros(n)
    for _ in range(12):
        t0 = r.uniform(0, 43.0)
        for p in range(3):
            kk = mk(0.9)
            tt = np.arange(kk) / SR
            place(traine, filtre(bruit(r, kk), lo=120, hi=800) * np.sin(np.pi * tt / 0.9) ** 2 * r.uniform(0.02, 0.05), t0 + p * 1.1)
    st = (st_de(eau + traine, 1.2, 0.3, 7441, 3500, n) + st_de(tirs, 2.5, 0.55, 7443, 4000, n) * 0.7
          + st_de(filtre(cris, hi=1500), 5.0, 0.9, 7445, 2000, n))
    return boucler(st, L, 4.0)


def amb_epave_silence():
    """Après la chute : presque rien. L'eau, une goutte, un souffle humain très proche, lent. 30 s."""
    r = nouveau_hasard(7450)
    L = mk(30.0)
    n = L + mk(4)
    eau = eau_stagnante(r, n, 0.35)
    souffle = np.zeros(n)
    for t0 in np.arange(1.0, 29.0, 4.6):                                               # une respiration lente
        kk = mk(2.2)
        tt = np.arange(kk) / SR
        env = np.sin(np.pi * np.clip(tt / 1.0, 0, 1)) ** 2 * (tt < 1.0) + np.sin(np.pi * np.clip((tt - 1.1) / 1.1, 0, 1)) ** 2 * 0.7 * (tt >= 1.1)
        place(souffle, formants(bruit(r, kk), (500.0, 1200.0), (300.0, 400.0), (1.0, 0.4)) * env * 0.04, t0 + r.uniform(-0.2, 0.2))
    gouttes = np.zeros(n)
    for t0 in (5.0, 13.5, 22.0):
        kk = mk(0.2)
        tt = np.arange(kk) / SR
        place(gouttes, np.sin(2 * np.pi * 1300 * tt * (1 + 0.3 * tt)) * np.exp(-tt * 40) * 0.05, t0)
    st = st_de(eau + souffle, 0.8, 0.2, 7451, 3500, n) + st_de(gouttes, 2.0, 0.6, 7453, 4000, n)
    return boucler(st, L, 3.0)


def amb_apothicairion():
    """L'apothicairion, le couloir : des machines médicales (une pompe lente, des signaux brefs et
    doux), un goutte-à-goutte, et un couloir plein de blessés qui murmurent bas. Rien d'inquiétant
    dans les machines : de la médecine. 45 s."""
    r = nouveau_hasard(7460)
    L = mk(45.0)
    n = L + mk(5)
    t = np.arange(n) / SR
    pompe = np.zeros(n)
    for k in range(int(45 / 2.5) + 2):                                                # la pompe : un souffle grave et un clapet
        kk = mk(1.6)
        tt = np.arange(kk) / SR
        c = filtre(bruit(r, kk), lo=90, hi=400) * np.sin(np.pi * tt / 1.6) ** 2 * 0.06 + np.sin(2 * np.pi * 85 * tt) * np.exp(-tt * 30) * 0.05
        place(pompe, c, k * 2.5)
    signaux = np.zeros(n)
    for k in range(int(45 / 1.5) + 1):
        kk = mk(0.12)
        tt = np.arange(kk) / SR
        place(signaux, np.sin(2 * np.pi * 880 * tt) * np.sin(np.pi * tt / 0.12) * 0.02, k * 1.5 + 0.3)
    goutte = np.zeros(n)
    for k in range(int(45 / 1.2) + 1):
        kk = mk(0.15)
        tt = np.arange(kk) / SR
        place(goutte, np.sin(2 * np.pi * 1600 * tt * (1 + 0.5 * tt)) * np.exp(-tt * 45) * 0.03, k * 1.2 + 0.7)
    blesses = np.zeros(n)
    for _ in range(6):
        f0 = r.uniform(85, 130)
        tc = r.uniform(0, 8)
        while tc < 44.0:
            d = r.uniform(1.0, 2.5)
            place(blesses, voix_parlee(r, d, f0, fermee=900.0) * r.uniform(0.2, 0.4), tc)
            tc += d + r.uniform(4.0, 10.0)
    for t0 in (9.0, 31.0):
        place(blesses, toux(r, 0.06), t0)
    salle = coeur_du_vaisseau(r, n, 0.2) * 0.3
    st = (st_de(salle + pompe, 1.5, 0.3, 7461, 2500, n) + st_de(signaux + goutte, 1.2, 0.3, 7463, 5000, n)
          + st_de(blesses * 0.4, 2.5, 0.6, 7465, 3000, n))
    return boucler(st, L, 4.0)


def amb_temple_scelle():
    """Le temple scellé, au crépuscule : la plaine, des pas qui courent (armures), des poings sur la
    pierre de la porte, et le vent, grave et discret. 45 s."""
    r = nouveau_hasard(7470)
    L = mk(45.0)
    n = L + mk(5)
    t = np.arange(n) / SR
    vent = adoucir(bruit(r, n, lo=100, hi=900) * (0.7 + 0.3 * np.sin(2 * np.pi * t / 15.0)), 0.25)
    course = np.zeros(n)
    for t0 in (4.0, 24.0):
        for p in range(14):
            kk = mk(0.25)
            tt = np.arange(kk) / SR
            pas = np.sin(2 * np.pi * r.uniform(55, 70) * tt) * np.exp(-tt * 25) + filtre(bruit(r, kk), lo=400, hi=2500) * np.exp(-tt * 60) * 0.3
            place(course, pas * 0.12 * np.sin(np.pi * (p + 0.5) / 14), t0 + p * 0.33)
    coups = np.zeros(n)
    for t0 in (12.0, 13.4, 14.8, 33.0, 34.2, 35.4, 36.6):
        place(coups, coup_pierre(r, r.uniform(0.15, 0.25)), t0)
    st = st_de(vent, 1.0, 0.2, 7471, 3000, n) + st_de(course, 2.0, 0.45, 7473, 3500, n) + st_de(coups, 4.0, 0.7, 7475, 2000, n)
    return boucler(st, L, 4.0)


def amb_temple_torches():
    """Les nuits devant le temple : des milliers de torches qui crépitent au loin, des prières basses
    sans mots, une foule immense qui attend en silence. 50 s."""
    r = nouveau_hasard(7480)
    L = mk(50.0)
    n = L + mk(5)
    feu = filtre(boucle_feu(r, n, 7481), hi=3000) * 0.5                               # des milliers de torches, mais loin : pas d'aigu
    priere = prieres(r, n, 14, 1.0)
    attente = foule(r, n / SR, voix_hz=(85, 160), groupes=12, voyelle="u") * 0.08
    st = st_de(feu, 3.0, 0.6, 7483, 3500, n) + st_de(priere * 0.5 + attente, 4.0, 0.7, 7485, 2500, n)
    return boucler(st, L, 4.0)


def amb_temple_jour():
    """Le camp de jour devant le temple : des toiles qui battent, des serfs au travail (bois, métal),
    la toux de la fièvre, ici et là, et des voix lointaines sans mots. 45 s."""
    r = nouveau_hasard(7490)
    L = mk(45.0)
    n = L + mk(5)
    toiles = np.zeros(n)
    for _ in range(9):
        place(toiles, toile(r, r.uniform(0.8, 1.6), r.uniform(0.3, 0.6)), r.uniform(0, 43.0))
    travail = np.zeros(n)
    for _ in range(18):
        kk = mk(0.4)
        tt = np.arange(kk) / SR
        f0 = r.uniform(400, 1400)
        c = sum(np.sin(2 * np.pi * f0 * h * tt) * np.exp(-tt * (18 + 8 * h)) for h in (1, 2.7)) * 0.3
        place(travail, (c if r.random() < 0.5 else filtre(bruit(r, kk), lo=200, hi=1500) * np.exp(-tt * 25)) * r.uniform(0.03, 0.08), r.uniform(0, 44.0))
    toux_ = np.zeros(n)
    for _ in range(6):
        place(toux_, toux(r, r.uniform(0.03, 0.07)), r.uniform(0, 43.0))
    voix = np.zeros(n)
    for _ in range(5):
        place(voix, voix_parlee(r, r.uniform(1.0, 2.0), r.uniform(95, 150), fermee=1000.0) * 0.2, r.uniform(0, 43.0))
    camp = foule(r, n / SR, voix_hz=(100, 200), groupes=8, voyelle="a") * 0.025        # le camp qui vit, loin, sans un mot
    st = (st_de(toiles + travail, 1.5, 0.35, 7491, 4000, n) + st_de(toux_ + voix, 3.0, 0.6, 7493, 3000, n)
          + st_de(filtre(camp, hi=1500), 5.0, 0.85, 7495, 2000, n))
    return boucler(st, L, 4.0)


def _foule_retenue(r, n):
    """Une foule immense qui retient son souffle : des milliers de corps immobiles, un froissement,
    une respiration commune, très bas."""
    t = np.arange(n) / SR
    masse = foule(r, n / SR, voix_hz=(80, 140), groupes=10, voyelle="u") * 0.05
    respire = filtre(bruit(r, n), lo=150, hi=700) * 0.02 * (0.6 + 0.4 * np.sin(2 * np.pi * t / 6.0))
    froisse = np.zeros(n)
    for _ in range(int(n / SR * 2)):
        kk = mk(0.3)
        tt = np.arange(kk) / SR
        place(froisse, filtre(bruit(r, kk), lo=300, hi=2000) * np.sin(np.pi * tt / 0.3) * r.uniform(0.005, 0.015), r.uniform(0, n / SR))
    return masse + respire + froisse


def amb_temple_aube():
    """L'aube devant les portes : une foule qui retient son souffle. La clameur, quand les portes
    s'ouvrent, est un bruitage à part (sfx_e3_clameur). 40 s."""
    r = nouveau_hasard(7500)
    L = mk(40.0)
    n = L + mk(5)
    st = st_de(_foule_retenue(r, n), 4.0, 0.7, 7501, 3000, n)
    return boucler(st, L, 4.0)


def amb_temple_aube_silence():
    """Le regard froid : la même foule, étouffée, comme entendue sous l'eau. 40 s."""
    r = nouveau_hasard(7500)                                                           # la même foule que amb_temple_aube
    L = mk(40.0)
    n = L + mk(5)
    st = st_de(filtre(_foule_retenue(r, n), hi=380, ordre=4), 4.0, 0.7, 7501, 1200, n)
    return boucler(st, L, 4.0)


def sfx_clameur():
    """La clameur de l'aube quand les portes s'ouvrent : une foule immense qui crie d'une seule
    voix, sans un mot, qui monte puis tient et retombe. 6 s."""
    r = nouveau_hasard(7510)
    n = mk(6.0)
    t = np.arange(n) / SR
    env = np.clip(t / 0.8, 0, 1) ** 1.5 * np.clip((6.0 - t) / 2.5, 0, 1)
    y = foule(r, 6.0, voix_hz=(110, 260), groupes=24, voyelle="a") * env
    return st_de(y, 3.5, 0.55, 7511, 5000, n)


def amb_camp_leve():
    """Le camp qu'on lève : des toiles qu'on plie, des torches qu'on éteint dans la boue (un
    grésillement bref), des navettes qui décollent au loin. 45 s."""
    r = nouveau_hasard(7520)
    L = mk(45.0)
    n = L + mk(5)
    toiles = np.zeros(n)
    for _ in range(10):
        place(toiles, toile(r, r.uniform(1.0, 2.0), r.uniform(0.3, 0.6)), r.uniform(0, 43.0))
    eteint = np.zeros(n)
    for _ in range(7):
        kk = mk(0.9)
        tt = np.arange(kk) / SR
        c = filtre(bruit(r, kk), lo=1500, hi=5000) * np.exp(-tt * 6) * 0.05 + np.sin(2 * np.pi * 120 * tt) * np.exp(-tt * 25) * 0.08
        place(eteint, c, r.uniform(0, 44.0))
    loin = np.zeros(n)
    for t0 in (8.0, 30.0):                                                             # une navette qui décolle loin
        d = 12.0
        kk = mk(d)
        tt = np.arange(kk) / SR
        f = 65 * (1 + 0.15 * tt / d)
        c = (np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.5 + filtre(bruit(r, kk), lo=60, hi=500)) * np.sin(np.pi * tt / d) ** 2
        place(loin, c * 0.1, t0)
    camp = foule(r, n / SR, voix_hz=(100, 200), groupes=8, voyelle="o") * 0.025        # des milliers de gens qui rangent, loin
    st = (st_de(toiles + eteint, 1.5, 0.35, 7521, 4000, n) + st_de(loin, 4.0, 0.8, 7523, 2000, n)
          + st_de(filtre(camp, hi=1500), 5.0, 0.85, 7525, 2000, n))
    return boucler(st, L, 4.0)


# ------------------------------------------------------------------------------- musique

def mus_e3_torches():
    """Les jours devant le temple : une note basse tenue (la 1, sous le ré de la saga), orgue fermé
    et cordes graves, qui enfle et retombe très lentement. Pas de mélodie. 40 s, en boucle."""
    r = nouveau_hasard(7590)
    L = mk(40.0)
    m = np.zeros(L + mk(6))
    la1 = 55.0
    t = np.arange(mk(42.0)) / SR
    houle = 0.75 + 0.25 * np.sin(2 * np.pi * t / 20.0)                                 # période de 20 s : boucle juste
    place(m, orgue(r, la1, 42.0, 0.35, jeux=((1, 1.0), (2, 0.35), (3, 0.08))) * houle, 0)
    place(m, cordes(r, la1 * 2, 42.0, 0.35, attaque=4.0) * houle, 0)
    place(m, cordes(r, la1 * 3, 42.0, 0.12, attaque=6.0) * (1.75 - houle), 0)          # la quinte qui respire à contretemps
    from generer_ullanor import reverb_st
    st = reverb_st(m, 5.0, 0.5, 7591, sombre=3000)
    return boucler(st, L, 5.0)


def mus_e3_legion_lente():
    """Les portes du temple : la Légion, une seule fois, ralentie de moitié, un cor seul, désaccordé
    vers le bas sur la dernière note ; dessous, les cordes qui tiennent. 20 s, une fois."""
    r = nouveau_hasard(7592)
    noire = 60 / 30
    n = mk(20.0)
    m = np.zeros(n + mk(6))
    pedale(m, r, 19.0, force=0.8)
    tc = 0.5
    for i, (d, temps) in enumerate(LEGION):
        dur = temps * noire
        f = G3 * 2 ** (d / 12)
        if i == len(LEGION) - 1:
            f *= 2 ** (-0.6 / 12)                                                       # la dernière note s'affaisse
        place(m, cuivre(r, f, dur * 0.97, 0.45, attaque=0.6), tc)
        tc += dur
    from generer_ullanor import reverb_st
    st = reverb_st(m, 5.5, 0.55, 7593, sombre=4000)[:n]
    return st * np.clip((n - np.arange(n)) / mk(3.0), 0, 1)[:, None]


def mus_archive(coupe=False):
    """Le motif de l'archive, pour les archives des chapitres : la harpe, puis les cordes ; le ré
    grave tenu. Coupé : la dernière note (ré) n'arrive pas, le son s'arrête net (ch. 5, « Je n'ai
    rien gardé »). 16 s, une fois."""
    r = nouveau_hasard(7594)
    noire = 60 / 56
    n = mk(16.0)
    m = np.zeros(n + mk(6))
    pedale(m, r, 16.0, force=0.7)
    motif = ARCHIVE[:-1] if coupe else ARCHIVE
    fin = jouer(m, r, motif, D3 * 2, 0.6, noire, _harpe, force=0.8)
    jouer(m, r, motif, D3, 0.6 + 8 * noire * 0.5, noire, _cordes, force=0.35)
    from generer_ullanor import reverb_st
    st = reverb_st(m, 4.0, 0.45, 7595, sombre=6000)[:n]
    if coupe:                                                                           # le silence à la place du ré
        k = mk(fin)
        st[k:] = 0.0
        st[max(0, k - mk(0.03)):k] *= np.linspace(1, 0, k - max(0, k - mk(0.03)))[:, None]
        return st[:k + mk(0.5)]
    return st * np.clip((n - np.arange(n)) / mk(2.5), 0, 1)[:, None]


def mus_e3_horus_coupe():
    """Le regard froid (ch. 5) : les deux premières notes d'Horus au cor grave, ré puis la, puis le
    vide. Le joueur reconnaît le motif et l'entend s'interrompre là où l'octave devait monter
    (décision GD 02/12). Coupe sèche : une salle courte, tranchée avec la note. 2,4 s, une fois."""
    r = nouveau_hasard(7596)
    noire = 60 / 52
    m = np.zeros(mk(6.0))
    t0 = 0.15
    lie = lambda r, f, dur, force: cuivre(r, f, dur + 0.4, force, attaque=min(0.4, dur * 0.3))
    fin = jouer(m, r, HORUS[:2], D3, t0, noire, lie, force=0.55)                     # le la tient encore quand on coupe
    place(m, cordes(r, D2, fin - t0 + 0.4, 0.14, attaque=0.4), t0)                    # un ré grave à peine, sous le cor
    from generer_ullanor import reverb_st
    st = reverb_st(m, 1.0, 0.18, 7597, sombre=4500)
    k = mk(fin)                                                                         # là où l'octave devait arriver
    st[max(0, k - mk(0.04)):k] *= np.linspace(1, 0, k - max(0, k - mk(0.04)))[:, None]
    st[k:] = 0.0
    return st[:k + mk(0.3)]


if __name__ == "__main__":
    sauver("amb_e3_salle_conseil", amb_salle_conseil(), crete=0.6, rms_db=-29, finir=False)
    sauver("sfx_e3_salle_se_leve", sfx_salle_se_leve(), crete=0.7)
    sauver("amb_e3_marais", amb_marais(), crete=0.5, rms_db=-32, finir=False)
    sauver("amb_e3_epave", amb_epave(), crete=0.5, rms_db=-31, finir=False)
    sauver("amb_e3_epave_assaut", amb_epave_assaut(), crete=0.8, rms_db=-26, finir=False)
    sauver("amb_e3_epave_silence", amb_epave_silence(), crete=0.3, rms_db=-40, finir=False)
    sauver("amb_e3_apothicairion", amb_apothicairion(), crete=0.5, rms_db=-31, finir=False)
    sauver("amb_e3_temple_scelle", amb_temple_scelle(), crete=0.7, rms_db=-29, finir=False)
    sauver("amb_e3_temple_torches", amb_temple_torches(), crete=0.6, rms_db=-29, finir=False)
    sauver("amb_e3_temple_jour", amb_temple_jour(), crete=0.6, rms_db=-30, finir=False)
    sauver("amb_e3_temple_aube", amb_temple_aube(), crete=0.5, rms_db=-32, finir=False)
    sauver("amb_e3_temple_aube_silence", amb_temple_aube_silence(), crete=0.4, rms_db=-36, finir=False)
    sauver("sfx_e3_clameur", sfx_clameur(), crete=0.85)
    sauver("amb_e3_camp_leve", amb_camp_leve(), crete=0.6, rms_db=-30, finir=False)
    sauver("mus_e3_torches", mus_e3_torches(), crete=0.6, rms_db=-26, finir=False)
    sauver("mus_e3_legion_lente", mus_e3_legion_lente(), crete=0.6)
    sauver("mus_archive", mus_archive(), crete=0.55)
    sauver("mus_archive_coupe", mus_archive(coupe=True), crete=0.55)
    sauver("mus_e3_horus_coupe", mus_e3_horus_coupe(), crete=0.55)

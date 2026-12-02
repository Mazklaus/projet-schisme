#!/usr/bin/env python3
"""Sons des cinés et des effets visibles de l'épisode 2, d'après les feuilles de temps du Level
Designer (etude-heresie/episode-02/mise-en-scene/04-feuilles-de-temps-son.md, 02/12). La chute
(sfx_e2_chute_cape) est dans generer_episode02.py.

Règles : le vent le moins possible (utilisateur, 01/12), rien d'occulte (le psyker de Nikaea est
froid, pas inquiétant), et chaque son s'entend à la distance où l'image le montre.

  sfx_e2_tonnerre_01..03   tonnerre lointain et roulant, sans claquement (3.1/3.2)
  sfx_e2_impact_sanguinius l'impact sourd de Sanguinius au sol (3.2, à 4 s ; option du LD)
  sfx_e2_bannieres         les bannières qui tombent en cascade au carton du nom (6.2)
  sfx_e2_vs_approche       le Vengeful Spirit qui emplit la baie (1.1)
  sfx_e2_vox_coupe         un vox de la table qui s'éteint (1.3, joué 4 fois)
  sfx_e2_grondement        le vaisseau entier qui gronde (1.3)
  sfx_e2_salut_01..03      une salve de salut très lointaine, superposable (3.5)
  sfx_e2_porte_loge        la porte de cale qui glisse et se verrouille (4.3)
  sfx_e2_lampe_gresille    la lampe qui grésille quand la silhouette disparaît (4.4)
  sfx_e2_psy_boucle        la flamme bleue d'Akhenet (5.5)
  sfx_e2_peinture_boucle   les cabines de peinture au loin, fond de zone (6.3)
  sfx_e2_flotte_boucle     la flotte qui pivote (6.5)

Graines 7300 à 7399. Usage : python3 tools/son/generer_cines_ep02.py <dossier_wav>
"""
import numpy as np

from generer_ullanor import SR, mk, nouveau_hasard, filtre, bruit, place, reverb_st, boucler, sauver
from generer_ep02 import coeur_du_vaisseau
from generer_ep01_ch3_5 import st_de
from generer_episode02 import vox_canal
from generer_episode03 import coque_qui_grince


def lent(r, n, hz):
    """Une enveloppe qui fluctue lentement autour de 1 (0,4 à 1,6)."""
    e = filtre(r.standard_normal(n), hi=hz)
    return np.clip(1 + 0.6 * e / (np.abs(e).max() + 1e-12), 0.4, 1.6)


def tonnerre(i):
    """Un tonnerre loin derrière les épines : pas de claquement, deux ou trois roulements qui se
    chevauchent et s'éloignent. Assez sourd pour passer sous la mêlée et sous e2_sanguinius."""
    r = nouveau_hasard(7300 + i)
    dur = (3.2, 3.8, 2.8)[i]
    n = mk(dur + 1.5)
    t = np.arange(n) / SR
    y = np.zeros(n)
    t0 = 0.0
    for k in range(int(r.integers(2, 4))):
        kk = mk(dur - t0)
        tt = np.arange(kk) / SR
        a = r.uniform(0.25, 0.45)                                                       # montée douce : pas de claquement
        env = np.clip(tt / a, 0, 1) ** 2 * np.exp(-tt * r.uniform(0.9, 1.6))
        couche = filtre(bruit(r, kk), lo=22, hi=r.uniform(160, 260)) * env * lent(r, kk, 6)
        place(y, couche * (1.0 if k == 0 else r.uniform(0.5, 0.8)), t0)
        t0 += r.uniform(0.5, 1.1)
        if t0 > dur - 1.0:
            break
    y *= np.clip((dur + 1.5 - t) / 1.2, 0, 1)
    return st_de(y, 3.5, 0.55, 7305 + i, 1500, n)


def impact_sanguinius():
    """Sanguinius touche le sol, à distance de mêlée : un choc sourd qu'on sent plus qu'on n'entend,
    la terre qui retombe. Rien de métallique ni d'éclatant : le chœur reste au-dessus. 1,8 s."""
    r = nouveau_hasard(7310)
    n = mk(1.8)
    t = np.arange(n) / SR
    f = 52 * np.exp(-t * 1.2) + 30
    choc = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 3.5) * np.clip(t / 0.006, 0, 1)
    sol = filtre(bruit(r, n), lo=30, hi=350) * np.exp(-t * 4.0) * 0.8
    sol += filtre(bruit(r, n), lo=150, hi=700) * np.exp(-t * 9.0) * 0.25
    terre = filtre(bruit(r, n), lo=300, hi=1800) * np.clip((t - 0.15) / 0.2, 0, 1) * np.exp(-np.clip(t - 0.35, 0, None) * 3) * 0.08
    return st_de(choc + sol + terre, 2.0, 0.35, 7311, 2000, n)


def bannieres():
    """Le carton du nom : cinq bannières se déroulent de haut en bas, en cascade de 0,3 s. Chacune
    est un lourd tissu qui file, puis claque une fois ; la dernière ne retombe pas, elle finit
    tendue. 3,5 s, lancé à 8 s du nœud."""
    r = nouveau_hasard(7320)
    n = mk(3.5 + 1.0)
    y = np.zeros(n)
    for b in range(5):
        t0 = 0.05 + 0.3 * b
        d = r.uniform(1.2, 1.6)                                                         # le tissu qui file (≈ 2 s de déroulé)
        kk = mk(d)
        tt = np.arange(kk) / SR
        file_ = filtre(bruit(r, kk), lo=180, hi=1600) * (tt / d) ** 1.5 * (0.7 + 0.3 * np.abs(filtre(r.standard_normal(kk), hi=25)) * 8)
        place(y, file_ * 0.12, t0)
        kc = mk(0.12)                                                                    # le claquement en bout de course
        tc = np.arange(kc) / SR
        claque = filtre(bruit(r, kc), lo=90, hi=2200) * np.exp(-tc * 38) + np.sin(2 * np.pi * r.uniform(70, 95) * tc) * np.exp(-tc * 25) * 0.6
        place(y, claque * r.uniform(0.8, 1.0), t0 + d)
        if b == 4:                                                                       # la tension : le tissu qui tire sur sa hampe
            kt = mk(1.0)
            ttt = np.arange(kt) / SR
            tension = filtre(bruit(r, kt), lo=120, hi=600) * np.exp(-ttt * 2.2) * 0.25
            tension += np.sin(2 * np.pi * np.cumsum(140 + 8 * ttt) / SR) * np.exp(-ttt * 3) * 0.06
            place(y, tension, t0 + d + 0.03)
    return st_de(y, 2.8, 0.45, 7321, 4000, n)[:mk(3.5)] * np.clip((mk(3.5) - np.arange(mk(3.5))) / mk(0.4), 0, 1)[:, None]


def vs_approche():
    """Le Vengeful Spirit emplit la baie : un grave qui monte, des masses qui glissent, la coque
    perçue à travers la verrière (une résonance de vitre, très basse). Pic vers 7 s ; il s'éteint en
    2 s une fois le vaisseau en place. 10 s."""
    r = nouveau_hasard(7330)
    n = mk(10.0)
    t = np.arange(n) / SR
    monte = np.clip(t / 7.0, 0, 1) ** 1.6 * np.clip((10.0 - t) / 2.0, 0, 1)
    f = 26 + 14 * np.clip(t / 7.0, 0, 1)
    grave = sum(a * np.sin(2 * np.pi * np.cumsum(f * h) / SR + r.uniform(0, 6)) for h, a in ((1, 1.0), (1.5, 0.5), (2, 0.35), (3, 0.12)))
    masses = filtre(bruit(r, n), lo=25, hi=220) * lent(r, n, 0.8) * 0.6
    verre = filtre(bruit(r, n), lo=280, hi=420) * lent(r, n, 3) * 0.05                   # la verrière qui vibre
    masses += filtre(bruit(r, n), lo=150, hi=600) * lent(r, n, 1.2) * 0.12              # assez de médium pour de petites enceintes
    y = (grave * 0.5 + masses + verre) * monte
    return st_de(y, 3.0, 0.4, 7331, 1800, n)


def vox_coupe():
    """Un vox de la table s'éteint : le clic du contact, la porteuse qui meurt d'un coup. 0,55 s."""
    r = nouveau_hasard(7340)
    n = mk(0.55)
    t = np.arange(n) / SR
    clic = np.zeros(n)
    kk = mk(0.006)
    clic[:kk] = filtre(bruit(r, kk), lo=1500, hi=7000) * np.hanning(kk) * 1.5
    porteuse = vox_canal(r, n) + np.sin(2 * np.pi * 1000 * t) * 0.012
    porteuse *= (t > 0.012) & (t < 0.30)
    porteuse[mk(0.30) - mk(0.01):mk(0.30)] *= np.linspace(1, 0, mk(0.01))
    chute = np.sin(2 * np.pi * np.cumsum(900 * np.exp(-(t - 0.3) * 25)) / SR) * ((t >= 0.30) & (t < 0.36)) * np.exp(-np.clip(t - 0.3, 0, None) * 50) * 0.04
    return st_de(clic + porteuse + chute, 0.4, 0.15, 7341, 5000, n)


def grondement():
    """Le vaisseau entier qui gronde sous le briefing : une montée lente sur 4,5 s, le cœur du
    vaisseau qui enfle, la coque qui travaille ; pas de pic final, il se retire sous la réplique
    de Dremm. 5,2 s, lancé à 7,5 s."""
    r = nouveau_hasard(7350)
    n = mk(5.2)
    t = np.arange(n) / SR
    env = np.clip(t / 4.5, 0, 1) ** 1.3 * np.clip((5.2 - t) / 0.9, 0, 1)
    coeur = coeur_du_vaisseau(r, n, 1.0)
    sous = filtre(bruit(r, n), lo=18, hi=90) * lent(r, n, 1.5) * 0.35
    coque = np.zeros(n)
    place(coque, coque_qui_grince(r, 3.0, 0.25), 1.6)
    sous += filtre(bruit(r, n), lo=120, hi=450) * lent(r, n, 2.0) * 0.06
    return st_de((coeur + sous) * env + coque * env, 2.0, 0.3, 7351, 1500, n)


def salut(i):
    """Une salve de salut entendue de très loin : une détonation sourde, puis son écho qui roule dans
    les nuages. Courte en tête pour se superposer quand les feux s'allument toutes les 0,6 s. 1,5 s."""
    r = nouveau_hasard(7360 + i)
    n = mk(1.5)
    t = np.arange(n) / SR
    coup = filtre(bruit(r, n), lo=40, hi=600) * np.exp(-t * 18) + np.sin(2 * np.pi * r.uniform(55, 70) * t) * np.exp(-t * 12) * 0.6
    coup *= np.clip(t / 0.004, 0, 1)
    echo = np.zeros(n)
    for d, a in ((0.28, 0.35), (0.55, 0.22), (0.85, 0.12)):
        place(echo, filtre(coup, hi=350) * a, d + r.uniform(-0.04, 0.04))
    y = coup + echo
    return st_de(y, 2.0, 0.5, 7365 + i, 1500, n) * np.clip((n - np.arange(n)) / mk(0.3), 0, 1)[:, None]


def porte_loge():
    """La porte de cale qui se referme derrière le chapelain : le glissement lourd sur ses rails,
    puis deux verrous. Sec, sans long écho. 2,1 s."""
    r = nouveau_hasard(7370)
    n = mk(2.1)
    t = np.arange(n) / SR
    g = 1.35
    glisse = (filtre(bruit(r, n), lo=60, hi=900) * lent(r, n, 18) * 0.35
              + np.sin(2 * np.pi * np.cumsum(55 + 10 * np.sin(2 * np.pi * 7 * t)) / SR) * 0.12)
    glisse *= np.clip(t / 0.15, 0, 1) * np.clip((g - t) / 0.08, 0, 1)
    verrous = np.zeros(n)
    for tv, f0, a in ((g, 140, 1.0), (g + 0.22, 190, 0.7)):
        kk = mk(0.25)
        tt = np.arange(kk) / SR
        c = filtre(bruit(r, kk), lo=200, hi=3500) * np.exp(-tt * 60) + np.sin(2 * np.pi * f0 * tt) * np.exp(-tt * 22) * 0.8
        c += np.sin(2 * np.pi * f0 * 4.1 * tt) * np.exp(-tt * 40) * 0.15
        place(verrous, c * a, tv)
    return st_de(glisse + verrous, 0.6, 0.18, 7371, 4000, n)


def lampe_gresille():
    """La troisième lampe grésille à l'instant où la silhouette disparaît : le bourdon électrique à
    100 Hz et ses harmoniques, des crépitements, trois micro-coupures. Démarre net. 1,3 s."""
    r = nouveau_hasard(7380)
    n = mk(1.3)
    t = np.arange(n) / SR
    buzz = sum(a * np.sign(np.sin(2 * np.pi * 100 * h * t)) for h, a in ((1, 1.0), (2, 0.4), (3, 0.25)))
    buzz = filtre(buzz, lo=90, hi=3500) * 0.12
    crep = np.zeros(n)
    for _ in range(40):
        kk = mk(0.004)
        place(crep, filtre(bruit(r, kk), lo=1500, hi=6000) * np.hanning(kk) * r.uniform(0.1, 0.5), r.uniform(0, 1.25))
    porte = np.ones(n)
    for tc in sorted(r.uniform(0.15, 1.0, 3)):                                           # micro-coupures
        k0 = mk(tc)
        porte[k0:k0 + mk(r.uniform(0.015, 0.045))] = 0.0
    porte = np.convolve(porte, np.ones(mk(0.002)) / mk(0.002), mode="same")
    y = (buzz + crep) * porte * np.clip((1.3 - t) / 0.25, 0, 1)
    y[:mk(0.002)] *= np.linspace(0, 1, mk(0.002))
    return st_de(y, 0.5, 0.15, 7381, 5000, n)


def psy_boucle():
    """La flamme bleue au-dessus de la paume d'Akhenet : un bourdonnement froid et aigu, des
    partiels presque purs, un battement d'une pulsation par seconde calé sur la lumière. Pas de
    crépitement de feu. Toutes les fréquences sont des multiples de 0,2 Hz : la boucle de 5 s est
    exactement périodique, sans fondu."""
    r = nouveau_hasard(7390)
    n = mk(5.0)
    t = np.arange(n) / SR
    pulse = 0.65 + 0.35 * np.sin(2 * np.pi * 1.0 * t - np.pi / 2) ** 2                    # 1 pulsation par seconde
    canaux = []
    for _ in range(2):                                                                   # mêmes partiels, phases propres à chaque canal
        y = np.zeros(n)
        for f, a in ((880.0, 1.0), (881.0, 0.8), (1320.0, 0.35), (1321.2, 0.3), (1760.4, 0.12), (440.0, 0.25)):
            y += a * np.sin(2 * np.pi * f * t + r.uniform(0, 6.3))
        canaux.append(y * pulse * 0.05)
    return np.stack(canaux, 1)


def peinture_boucle():
    """Le fond de la zone libre des ateliers : des pistolets à peinture au loin, plusieurs cabines qui
    se chevauchent, des souffles irréguliers, un compresseur. Filtré comme on l'entend de loin, sans
    sifflement au premier plan. 9 s, sans couture."""
    r = nouveau_hasard(7395)
    L = mk(9.0)
    n = L + mk(1.5)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for _ in range(14):
        d = r.uniform(0.6, 2.2)
        kk = mk(d)
        tt = np.arange(kk) / SR
        jet = filtre(bruit(r, kk), lo=r.uniform(500, 900), hi=r.uniform(2200, 3000))
        jet *= np.clip(tt / 0.05, 0, 1) * np.clip((d - tt) / 0.12, 0, 1) * r.uniform(0.03, 0.08)
        place(y, jet, r.uniform(0, 9.0 - 0.2))
    compresseur = (np.sin(2 * np.pi * 47 * t) + 0.5 * np.sin(2 * np.pi * 94 * t)) * 0.02
    st = st_de(y, 2.5, 0.7, 7396, 3500, n) + st_de(compresseur, 1.5, 0.3, 7398, 2000, n)
    return boucler(st, L, 1.5)


def flotte_boucle():
    """Les cinq vaisseaux de la flotte qui tournent ensemble : un grave massif qui pivote d'un côté à
    l'autre, plus large que l'approche du Vengeful Spirit et sans montée. Fréquences et panoramique
    multiples de 1/6 Hz : la boucle de 6 s est exactement périodique."""
    r = nouveau_hasard(7393)
    n = mk(6.0)
    t = np.arange(n) / SR
    graves = []
    for f, a in ((29.0 + 1 / 6, 1.0), (36.0 + 2 / 6, 0.6), (43.5, 0.45), (58.0 + 2 / 6, 0.3), (87.5, 0.12),
                 (174.5, 0.2), (233.0 + 2 / 6, 0.12), (349.0, 0.07)):
        graves.append(a * np.sin(2 * np.pi * f * t + r.uniform(0, 6.3)))
    y = sum(graves) * (0.85 + 0.15 * np.sin(2 * np.pi * t / 3.0)) * 0.12
    pan = 0.5 + 0.35 * np.sin(2 * np.pi * t / 6.0)                                       # le pivot
    return np.stack([y * np.sqrt(1 - pan), y * np.sqrt(pan)], 1)


if __name__ == "__main__":
    for i in range(3):
        sauver(f"sfx_e2_tonnerre_{i + 1:02d}", tonnerre(i), crete=0.5)
    sauver("sfx_e2_impact_sanguinius", impact_sanguinius(), crete=0.6)
    sauver("sfx_e2_bannieres", bannieres(), crete=0.7)
    sauver("sfx_e2_vs_approche", vs_approche(), crete=0.6)
    sauver("sfx_e2_vox_coupe", vox_coupe(), crete=0.4)
    sauver("sfx_e2_grondement", grondement(), crete=0.6)
    for i in range(3):
        sauver(f"sfx_e2_salut_{i + 1:02d}", salut(i), crete=0.45)
    sauver("sfx_e2_porte_loge", porte_loge(), crete=0.7)
    sauver("sfx_e2_lampe_gresille", lampe_gresille(), crete=0.4)
    sauver("sfx_e2_psy_boucle", psy_boucle(), crete=0.4, rms_db=-30, finir=False)
    sauver("sfx_e2_peinture_boucle", peinture_boucle(), crete=0.4, rms_db=-30, finir=False)
    sauver("sfx_e2_flotte_boucle", flotte_boucle(), crete=0.55, rms_db=-26, finir=False)

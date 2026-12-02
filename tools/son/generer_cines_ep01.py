#!/usr/bin/env python3
"""Sons des cinématiques du ch. 4 de l'épisode 1 (assaut d'Orvane, chute de la citadelle, plan muet
après l'assaut), calés sur la feuille de temps du Level Designer (30/11, PR #154). t = 0 à
l'entrée du nœud ; chaque son est lancé par l'élément de mise en scène qui le porte (clé « son »
de MiseEnScene) ou par le .dlg pour respiration_aube.

Méthode A : les tirs, l'explosion visible, les vitres et la poussière ont déjà leur son ; ici,
ce qui n'est pas un effet : le souffle et les masses qui retombent, la soute du Stormbird, les
drisses des drapeaux, les Stormbirds qui tournent, l'hololithe, et le silence d'après.

Graines 9500 à 9599. Usage : python3 tools/son/generer_cines_ep01.py <dossier_wav>
"""
import numpy as np

from generer_ullanor import adoucir, SR, mk, nouveau_hasard, filtre, formants, bruit, place, reverb_st, boucler, sauver, foule
from generer_ep01_ch3_5 import st_de, oiseaux, sirene


def moteur_stormbird(r, n, f0=55.0, force=1.0):
    """Les réacteurs d'un Stormbird : un grondement grave à harmoniques, un souffle de turbine large."""
    t = np.arange(n) / SR
    y = sum(a * np.sin(2 * np.pi * f0 * h * t + r.uniform(0, 6)) for h, a in ((1, 1.0), (2, 0.6), (3, 0.3), (5, 0.12)))
    y = y * 0.3 + filtre(bruit(r, n), lo=200, hi=3000) * 0.5 + filtre(bruit(r, n), lo=30, hi=150) * 0.6
    return y * force


def stormbirds_approche():
    """approche, plan stormbirds de 6 s : dans la soute (derrière la caméra) le grondement des
    réacteurs, la carlingue qui vibre, les sangles qui claquent ; les phares et la coque flottent sur
    3 s, le son respire avec eux. Fin en fondu pour laisser place aux répliques. 7 s."""
    r = nouveau_hasard(9500)
    n = mk(7.0)
    t = np.arange(n) / SR
    flotte = 0.85 + 0.15 * np.sin(2 * np.pi * t / 3.0)
    y = moteur_stormbird(r, n, 52.0) * flotte
    vibre = filtre(bruit(r, n), lo=80, hi=400) * (0.5 + 0.5 * np.abs(np.sin(2 * np.pi * 11 * t))) * 0.3
    for _ in range(10):                                                                 # sangles et carlingue
        kk = mk(0.05)
        tt = np.arange(kk) / SR
        place(vibre, np.sin(2 * np.pi * r.uniform(500, 1200) * tt) * np.exp(-tt * 80) * r.uniform(0.1, 0.25), r.uniform(0, 6.5))
    y = (y + vibre) * np.clip(t / 0.4, 0, 1) * np.clip((7.0 - t) / 1.5, 0, 1)
    return st_de(y, 1.2, 0.25, 9501, 4000, n)


def breche_souffle():
    """percer_suite, la brèche : à lancer à 1,8 s, sur l'éclair blanc (l'explosion visible a déjà son
    claquement). Le souffle qui traverse l'immeuble, puis les masses qui retombent (béton, poutres,
    plaques), jusqu'au carton noir de 4,0 s ; la queue s'éteint sous le noir. 4 s."""
    r = nouveau_hasard(9510)
    n = mk(4.0)
    t = np.arange(n) / SR
    souffle = filtre(bruit(r, n), lo=40, hi=1500) * np.exp(-t * 2.2) * np.clip(t / 0.05, 0, 1)
    masses = np.zeros(n)
    for _ in range(9):                                                                  # gros blocs, de plus en plus rares
        t0 = 0.25 + abs(r.normal(0, 0.7))
        kk = mk(0.6)
        tt = np.arange(kk) / SR
        c = np.sin(2 * np.pi * r.uniform(45, 80) * tt) * np.exp(-tt * 12) + filtre(bruit(r, kk), lo=150, hi=2500) * np.exp(-tt * 25) * 0.6
        place(masses, c * r.uniform(0.3, 0.7), min(t0, 2.4))
    for _ in range(60):                                                                 # gravats fins
        kk = mk(0.04)
        tt = np.arange(kk) / SR
        place(masses, filtre(bruit(r, kk), lo=800, hi=6000) * np.exp(-tt * 70) * r.uniform(0.03, 0.12), 0.3 + abs(r.normal(0, 0.9)))
    metal = np.zeros(n)
    kk = mk(1.8)
    tt = np.arange(kk) / SR
    f = 210 * (1 - 0.25 * tt / 1.8)                                                     # une poutre qui ploie
    place(metal, filtre(np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)), lo=150, hi=1500) * np.sin(np.pi * tt / 1.8) * 0.08, 0.6)
    y = souffle * 0.8 + masses + metal
    return st_de(y * np.clip((4.0 - t) / 1.2, 0, 1) ** 0.5, 2.0, 0.5, 9511, 3500, n)


def civils_sortent(i):
    """evacuer : un groupe de civils qui sort de l'immeuble en 4 s, des pas pressés sur les gravats,
    des étoffes, un souffle court, un enfant qu'on porte (aucun mot). Trois variantes, une par sortie
    (1,5 ; 2,4 ; 3,3 s)."""
    r = nouveau_hasard(9520 + i)
    n = mk(4.2)
    y = np.zeros(n)
    for p in range(int(r.integers(4, 7))):                                              # chaque personne
        tc = r.uniform(0, 0.6)
        cad = r.uniform(0.28, 0.4)
        while tc < 3.9:
            kk = mk(0.15)
            tt = np.arange(kk) / SR
            c = filtre(bruit(r, kk), lo=500, hi=5000) * np.exp(-tt * 70) + filtre(bruit(r, kk), lo=1500, hi=7000) * np.exp(-tt * 40) * 0.3
            place(y, c * 0.12 * np.sin(np.pi * tc / 4.0) ** 0.5, tc)
            tc += cad * r.uniform(0.9, 1.1)
    k = mk(4.0)
    tt = np.arange(k) / SR
    place(y, filtre(bruit(r, k), lo=700, hi=4000) * np.sin(np.pi * tt / 4.0) * 0.02, 0.1)   # étoffes
    souffle = formants(r.standard_normal(k), (600.0, 1100.0), (150.0, 200.0), (1.0, 0.5)) * (np.sin(2 * np.pi * tt / 0.7) > 0.2) * np.sin(np.pi * tt / 4.0) * 0.015
    place(y, souffle, 0.2)
    return st_de(y, 1.0, 0.3, 9525 + i, 5000, n)


def explosion_lointaine():
    """citadelle, à 5,0 s : une explosion de l'autre côté de la ville, sourde, qui roule longtemps
    entre les tours. 6 s."""
    r = nouveau_hasard(9530)
    n = mk(6.0)
    t = np.arange(n) / SR
    y = np.sin(2 * np.pi * 34 * t * (1 + 0.3 * np.exp(-t * 4))) * np.exp(-t * 1.5) + filtre(bruit(r, n), lo=25, hi=300) * np.exp(-t * 0.9) * 1.1
    return st_de(filtre(y, hi=800) * np.clip(t / 0.08, 0, 1), 5.0, 0.85, 9531, 1500, n)


def drapeau_descend():
    """citadelle, branche à l'heure, 1,5 à 4,5 s : le drapeau du gouverneur qu'on amène. La poulie
    qui grince par à-coups, la drisse qui file, l'étoffe qui claque au vent puis retombe. 3 s."""
    r = nouveau_hasard(9540)
    n = mk(3.3)
    t = np.arange(n) / SR
    y = np.zeros(n)
    tc = 0.0
    while tc < 2.9:                                                                     # la poulie, par tirées
        kk = mk(0.25)
        tt = np.arange(kk) / SR
        f = r.uniform(900, 1300) * (1 + 0.2 * np.sin(2 * np.pi * 12 * tt))
        place(y, np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / 0.25) * 0.05, tc)
        place(y, filtre(bruit(r, kk), lo=1500, hi=6000) * np.sin(np.pi * tt / 0.25) * 0.03, tc)
        tc += r.uniform(0.45, 0.6)
    etoffe = filtre(bruit(r, n), lo=150, hi=2000) * np.abs(filtre(r.standard_normal(n), hi=6)) * 4 * 0.08 * np.clip((3.0 - t) / 3.0, 0, 1)
    return st_de(y + etoffe, 1.5, 0.35, 9541, 5000, n)


def etendard_monte():
    """citadelle, 4,5 à 7 s : l'étendard de la Légion monte. La drisse tirée d'un geste ample et
    régulier, la poulie bien graissée, le lourd tissu qui se déploie et prend le vent en haut. 2,5 s."""
    r = nouveau_hasard(9550)
    n = mk(2.9)
    t = np.arange(n) / SR
    drisse = filtre(bruit(r, n), lo=1200, hi=5000) * (np.sin(2 * np.pi * t / 0.8) > 0) * 0.03
    poulie = np.sin(2 * np.pi * np.cumsum(700 * (1 + 0.05 * np.sin(2 * np.pi * 3 * t))) / SR) * 0.015
    deploie = filtre(bruit(r, n), lo=80, hi=1500) * np.clip((t - 1.4) / 0.6, 0, 1) * np.abs(filtre(r.standard_normal(n), hi=5)) * 4 * 0.12
    claque = np.zeros(n)
    kk = mk(0.3)
    tt = np.arange(kk) / SR
    place(claque, filtre(bruit(r, kk), lo=100, hi=2500) * np.exp(-tt * 20) * 0.25, 2.2)
    y = (drisse + poulie) * np.clip((2.5 - t) / 0.4, 0, 1) + deploie + claque
    return st_de(y, 1.5, 0.35, 9551, 5000, n)


def stormbirds_boucle():
    """citadelle : trois Stormbirds qui tournent au-dessus de la ville, en boucle de 20 s comme leur
    animation. Chacun passe une fois par tour, de plus en plus proche puis s'éloigne."""
    r = nouveau_hasard(9560)
    L = mk(20.0)
    n = L + mk(2.0)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for k, (decal, f0) in enumerate(((0.0, 50.0), (6.7, 56.0), (13.3, 47.0))):
        prox = np.exp(-((((t - decal - 3.0) % 20.0) - 3.0) / 3.5) ** 2) * 0.8 + 0.2
        y += filtre(moteur_stormbird(r, n, f0, 0.5), hi=2500) * prox
    return boucler(st_de(y, 4.0, 0.7, 9561, 2500, n), L, 2.0)


def hololithe_allume():
    """L'hololithe qui s'allume : un claquement électrique, une montée de bourdonnement qui se stabilise,
    un grésillement de projection. Le bourdon tient 3,5 s puis s'efface sous les répliques. 4 s."""
    r = nouveau_hasard(9570)
    n = mk(4.0)
    t = np.arange(n) / SR
    claque = filtre(bruit(r, n), lo=1500, hi=9000) * np.exp(-t * 60) * 0.5
    f = 110 * (0.6 + 0.4 * np.clip(t / 0.35, 0, 1))
    bourdon = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(2 * np.pi * np.cumsum(3 * f) / SR)) * 0.12
    gres = filtre(bruit(r, n), lo=3000, hi=9000) * (0.5 + 0.5 * (filtre(r.standard_normal(n), hi=8) > 0)) * 0.02
    env = np.clip(t / 0.05, 0, 1) * np.clip((4.0 - t) / 2.0, 0, 1)
    return st_de((claque + (bourdon + gres) * env), 1.0, 0.25, 9571, 6000, n)


def hololithe_eteint():
    """L'hololithe qui s'éteint : le bourdon qui tombe d'une quinte et se coupe, un dernier clic. 1 s."""
    r = nouveau_hasard(9580)
    n = mk(1.0)
    t = np.arange(n) / SR
    f = 110 * (1 - 0.35 * np.clip(t / 0.4, 0, 1))
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.12 * np.clip((0.45 - t) / 0.45, 0, 1)
    k0 = mk(0.45)
    y[k0:k0 + mk(0.02)] += filtre(bruit(r, mk(0.02)), lo=2000, hi=8000) * 0.3
    return st_de(y, 1.0, 0.25, 9581, 6000, n)


def hololithe_boucle():
    """Le bourdonnement d'un hololithe allumé, tant qu'il reste allumé : le même bourdon que
    hololithe_allume (110 Hz et sa douzième), qui respire très lentement, un grésillement de
    projection par moments. Discret sous les répliques. Boucle de 6 s."""
    r = nouveau_hasard(9585)
    L = mk(6.0)
    n = L + mk(0.5)
    t = np.arange(n) / SR
    y = (np.sin(2 * np.pi * 110 * t) + 0.4 * np.sin(2 * np.pi * 330 * t)) * (0.9 + 0.1 * np.sin(2 * np.pi * t / 3.0)) * 0.1
    y += filtre(bruit(r, n), lo=3000, hi=9000) * (0.5 + 0.5 * (filtre(r.standard_normal(n), hi=6) > 0)) * 0.015
    return boucler(reverb_st(y, 1.0, 0.25, 9586, 6000), L, 0.5)


def hololithe_trace():
    """briefing, 6e réplique : un trait lumineux qu'on tire sur la carte hololithique. Un sifflement
    fin qui glisse vers l'aigu sur 1,6 s, des cliquetis de données le long du trait, une petite note
    de confirmation à l'arrivée. 2 s."""
    r = nouveau_hasard(9587)
    n = mk(2.2)
    t = np.arange(n) / SR
    f = 1400 * (1 + 0.6 * np.clip(t / 1.6, 0, 1))
    trait = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.clip(t / 0.05, 0, 1) * (t < 1.6) * 0.05
    clics = np.zeros(n)
    for k in range(16):
        kk = mk(0.01)
        tt = np.arange(kk) / SR
        place(clics, np.sin(2 * np.pi * r.uniform(3000, 5000) * tt) * np.exp(-tt * 400) * 0.06, k * 0.1 + r.uniform(0, 0.03))
    note = np.zeros(n)
    kk = mk(0.6)
    tt = np.arange(kk) / SR
    place(note, (np.sin(2 * np.pi * 1760 * tt) + 0.5 * np.sin(2 * np.pi * 2640 * tt)) * np.exp(-tt * 7) * 0.08, 1.6)
    return st_de(trait + clics + note, 0.8, 0.25, 9588, 7000, n)


def pas_titan():
    """Ullanor, plan d'ouverture (à 2,0 et 6,0 s) : le pas d'un Titan, loin et énorme. Les vérins
    hydrauliques qui gémissent avant l'appui, l'impact très grave qui fait trembler la plaine, puis le
    roulement qui revient du granit et les gravats qui retombent au pied. 1,5 s plus la queue."""
    r = nouveau_hasard(9596)
    n = mk(3.0)
    t = np.arange(n) / SR
    t0 = 0.25
    vt = np.clip(t - t0, 0, None)
    verin = filtre(np.sign(np.sin(2 * np.pi * np.cumsum(70 * (1 + 0.3 * t / t0)) / SR)), lo=60, hi=600) * np.clip(t / 0.15, 0, 1) * (t < t0 + 0.05) * 0.05
    impact = np.sin(2 * np.pi * 24 * vt * (1 + 0.6 * np.exp(-vt * 6))) * np.exp(-vt * 2.2) * (t >= t0)
    impact += filtre(bruit(r, n), lo=20, hi=200) * np.exp(-vt * 1.4) * (t >= t0) * 1.2
    claque = filtre(bruit(r, n), lo=150, hi=2500) * np.exp(-vt * 18) * (t >= t0) * 0.7
    gravats = np.zeros(n)
    for _ in range(30):
        kk = mk(0.04)
        tt = np.arange(kk) / SR
        place(gravats, filtre(bruit(r, kk), lo=500, hi=4000) * np.exp(-tt * 60) * r.uniform(0.02, 0.07), t0 + 0.2 + abs(r.normal(0, 0.5)))
    y = verin + filtre(impact, hi=1500) + filtre(claque, hi=3000) + gravats
    return st_de(y, 4.0, 0.6, 9597, 2000, n)


def amb_respiration():
    """respiration_aube : le plan muet après l'assaut, où le son est seul (10 s, la musique coupée en
    2 s). Les oreilles sifflent encore des tirs (un sifflement aigu qui s'éteint sur 7 s, réaliste,
    rien d'étrange), puis le monde revient : le vent, la ville au loin, une sirène très loin qui
    s'éteint, un oiseau vers 8 s. La fumée et les braises visibles portent leur boucle. Boucle de
    30 s : après les 10 premières secondes, il ne reste que le vent et la ville. 30 s."""
    r = nouveau_hasard(9590)
    L = mk(30.0)
    n = L + mk(4)
    t = np.arange(n) / SR
    sifflement = (np.sin(2 * np.pi * 6200 * t) + 0.3 * np.sin(2 * np.pi * 6260 * t)) * np.exp(-t / 2.5) * (t < 9.0) * 0.012
    retour = np.clip((t - 0.5) / 5.0, 0, 1)                                              # le monde revient en 5 s
    vent = (filtre(bruit(r, n), lo=150, hi=1800) * 0.06 + bruit(r, n, lo=30, hi=150) * 0.05) * (0.8 + 0.2 * np.sin(2 * np.pi * t / 15.0))
    vent = adoucir(vent)  # vent adouci (retour de l'utilisateur, 01/12)
    ville = filtre(foule(r, 34.0, (150, 300), 8, "a")[:n], lo=200, hi=900) * 0.15
    loin = sirene(r, n, 15.0, 380, 520, 0.02) * np.clip((12.0 - t) / 6.0, 0, 1)
    oiseau = np.zeros(n)
    place(oiseau, oiseaux(nouveau_hasard(9591), mk(1.0), 1, 0.01), 8.0)
    y = st_de((vent + oiseau * 1.5) * retour, 1.2, 0.3, 9592, 5000, n) + st_de((ville + loin) * retour, 4.0, 0.85, 9594, 2500, n)
    y[:, 0] += sifflement
    y[:, 1] += sifflement
    return y[:L]


def ciseau_boucle():
    """Un frère grave des noms au maillet et au ciseau dans la pierre (ch. 5, orvane_soir, zone
    graver) : un coup toutes les 1,2 s environ, irrégulier, le choc sec du maillet sur l'acier, la
    pierre qui cède avec quelques éclats ; plus lourd que le poinçon d'Ilse, discret sous les
    répliques. Boucle de 12 s, portée par les particules du ciseau (clé « son »)."""
    r = nouveau_hasard(9598)
    L = mk(12.0)
    n = L + mk(2)
    y = np.zeros(n)
    tc = 0.15
    while tc < 12.0:
        kk = mk(0.4)
        tt = np.arange(kk) / SR
        force = r.uniform(0.7, 1.0)
        maillet = np.sin(2 * np.pi * r.uniform(150, 190) * tt) * np.exp(-tt * 45) * 0.6     # le bois du maillet
        acier = sum(a * np.sin(2 * np.pi * f * tt + r.uniform(0, 6)) * np.exp(-tt * d)
                    for f, a, d in ((r.uniform(1900, 2300), 0.25, 60.0), (r.uniform(3300, 3900), 0.12, 90.0)))
        pierre = filtre(bruit(r, kk), lo=500, hi=4500) * np.exp(-tt * 70) * 0.5
        place(y, (maillet + acier + pierre) * force, tc)
        for _ in range(int(r.integers(2, 6))):                                         # éclats qui tombent
            k2 = mk(0.02)
            place(y, filtre(bruit(r, k2), lo=2500, hi=7000) * np.hanning(k2) * r.uniform(0.05, 0.15), tc + r.uniform(0.05, 0.35))
        tc += r.uniform(0.95, 1.45)
    st = reverb_st(y, 1.2, 0.3, 9599, sombre=5000)
    return boucler(st, L, 0.3)


if __name__ == "__main__":
    sauver("sfx_e1_ciseau_boucle", ciseau_boucle(), crete=0.5, finir=False)
    sauver("sfx_e1_stormbirds_approche", stormbirds_approche(), crete=0.7)
    sauver("sfx_e1_breche_souffle", breche_souffle(), crete=0.85)
    for i in range(3):
        sauver(f"sfx_e1_civils_sortent_{i + 1:02d}", civils_sortent(i), crete=0.4)
    sauver("sfx_explosion_lointaine", explosion_lointaine(), crete=0.6)
    sauver("sfx_e1_drapeau_descend", drapeau_descend(), crete=0.4)
    sauver("sfx_e1_etendard_monte", etendard_monte(), crete=0.45)
    sauver("sfx_stormbirds_boucle", stormbirds_boucle(), crete=0.3, finir=False)
    sauver("sfx_hololithe_allume", hololithe_allume(), crete=0.45)
    sauver("sfx_hololithe_eteint", hololithe_eteint(), crete=0.35)
    sauver("sfx_hololithe_boucle", hololithe_boucle(), crete=0.12, finir=False)
    sauver("sfx_hololithe_trace", hololithe_trace(), crete=0.4)
    sauver("sfx_pas_titan", pas_titan(), crete=0.85)
    sauver("amb_ep04_respiration", amb_respiration(), crete=0.5, rms_db=-30, finir=False)

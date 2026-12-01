#!/usr/bin/env python3
"""Musique de cadre de l'épisode 1 (bilan du GD, 01/12) : le menu, le carton de chapitre et l'écran de
fin « Ce que l'archive a gardé ». Les trois leitmotivs de la saga (leitmotivs.py) y sont posés
pour la première fois ensemble : l'archive porte le cadre, la Légion et Horus n'y passent qu'une
fois, de loin.

Mêmes instruments que le reste du projet (generer_ullanor, generer_episode02_ch3_6), tout synthétisé
à graine fixe, sans voix (le chœur chante des voyelles). Rien d'occulte, rien d'héroïque : une
grandeur retenue.

Graines 9600 à 9699. Usage : python3 tools/son/generer_musique_ep01.py <dossier_wav>
"""
import numpy as np

from generer_ullanor import SR, mk, nouveau_hasard, place, reverb_st, boucler, sauver, orgue, choeur, cuivre, timbale
from generer_episode02_ch3_6 import harpe, cordes
from leitmotivs import LEGION, HORUS_DOUTE, ARCHIVE

D2 = 73.42
D3 = 146.83
G3 = 196.0


def ton(demi, base):
    return base * 2 ** (demi / 12)


def jouer(m, r, motif, base, t0, noire, instrument, **k):
    """Pose un motif note par note à partir de t0 ; rend l'instant de fin."""
    tc = t0
    for d, temps in motif:
        dur = temps * noire
        place(m, instrument(r, ton(d, base), dur, **k), tc)
        tc += dur
    return tc


def _harpe(r, f, dur, force=1.0):
    return harpe(r, f, max(dur + 1.5, 2.5), force * 3.0)                             # la harpe seule est 10 dB sous les cordes


def _cordes(r, f, dur, force=1.0, attaque=0.6):
    return cordes(r, f, dur + 0.4, force, attaque=min(attaque, dur * 0.5))


def _cor(r, f, dur, force=1.0):
    return cuivre(r, f, dur * 0.97, force, attaque=min(0.4, dur * 0.3))


def _choeur(r, f, dur, force=1.0):
    return choeur(r, f, dur + 0.5, "u", voix=6, force=force, attaque=0.8)


def pedale(m, r, dur, t0=0.0, force=1.0):
    """Le sol de l'archive : ré et la graves aux cordes, un orgue à peine ouvert."""
    place(m, cordes(r, D2, dur, 0.32 * force, attaque=3.0), t0)
    place(m, cordes(r, ton(7, D2), dur, 0.2 * force, attaque=3.0), t0)
    place(m, orgue(r, D2, dur, 0.12 * force, jeux=((1, 1.0), (2, 0.3))), t0)


def mus_menu():
    """Le menu : la salle de l'archive avant qu'on ouvre le registre. Le motif de l'archive à la
    harpe, sa réponse aux cordes une octave plus bas, puis la Légion, une seule fois, à un cor
    lointain ; le chœur respire, et la harpe referme. 12 mesures à 56, en boucle."""
    r = nouveau_hasard(9600)
    noire = 60 / 56
    mesure = 4 * noire
    L = mk(12 * mesure)
    m = np.zeros(L + mk(8))
    pedale(m, r, 12 * mesure + 4.0)
    jouer(m, r, ARCHIVE, D3 * 2, 0.5 * mesure, noire, _harpe, force=0.8)
    jouer(m, r, ARCHIVE, D3, 2.5 * mesure, noire, _cordes, force=0.5)
    for i, d in enumerate((0, 3, 7, 12, 14)):                                         # ré mineur, la neuvième en haut
        place(m, harpe(r, ton(d, D3), 3.0, 1.0), 2.5 * mesure + 4 * noire + i * 0.18)
    loin = np.zeros_like(m)
    jouer(loin, r, LEGION, G3, 5 * mesure, noire, _cor, force=0.35)                   # un seul cor : de loin
    place(m, cordes(r, G3 / 2, 2 * mesure + 1.0, 0.25, attaque=1.5), 5 * mesure)
    for d in (0, 7):
        place(m, _choeur(r, ton(d, D3), 2 * mesure, 0.35), 7.5 * mesure)
    jouer(m, r, ARCHIVE, D3 * 2, 9.5 * mesure, noire, _harpe, force=0.7)
    proche = reverb_st(m, 4.0, 0.45, 9601, sombre=6000)
    st = reverb_st(loin, 6.0, 0.85, 9603, sombre=3500)[:len(proche)]
    st[:len(proche)] += proche
    return boucler(st, L, 4.0)


def sfx_carton_chapitre():
    """Le carton de chapitre : la page qu'on tourne. Les deux premières notes de l'archive à la
    harpe (la, fa) sur un ré grave qui s'ouvre et se referme. 4 s, sous le carton (3,5 s)."""
    r = nouveau_hasard(9610)
    n = mk(4.5)
    m = np.zeros(n)
    noire = 60 / 56
    place(m, cordes(r, D2, 3.6, 0.18, attaque=1.0), 0.0)
    place(m, cordes(r, ton(7, D2), 3.6, 0.1, attaque=1.0), 0.0)
    place(m, harpe(r, ton(7, D3 * 2), 3.0, 2.4), 0.25)
    place(m, harpe(r, ton(3, D3 * 2), 3.0, 2.0), 0.25 + 1.5 * noire)
    st = reverb_st(m, 3.0, 0.4, 9611, sombre=6000)[:n]
    fin = np.clip((n - np.arange(n)) / mk(0.8), 0, 1)                                 # s'éteint avant 4,5 s
    return st * fin[:, None]


def mus_ep01_fin():
    """L'écran de fin, « Ce que l'archive a gardé ». L'archive aux cordes ; la Légion à un seul cor
    (il manque un frère) ; Horus au cor grave, avec sa note qui doute, qui glisse sur do naturel et
    y reste ; l'archive à la harpe seule, puis au chœur, et le ré à vide qui tient. Aucune
    conclusion : la saga continue. 12 mesures à 52, en boucle."""
    r = nouveau_hasard(9620)
    noire = 60 / 52
    mesure = 4 * noire
    L = mk(12 * mesure)
    m = np.zeros(L + mk(8))
    pedale(m, r, 12 * mesure + 4.0, force=1.1)
    jouer(m, r, ARCHIVE, D3 * 2, 0.0, noire, _cordes, force=0.55)
    place(m, cordes(r, G3 / 2, 2 * mesure + 1.0, 0.3, attaque=1.5), 2 * mesure)
    jouer(m, r, LEGION, G3, 2 * mesure, noire, _cor, force=0.45)
    place(m, timbale(r, D2, 0.35), 4 * mesure)
    jouer(m, r, HORUS_DOUTE, D3, 4 * mesure, noire, _cor, force=0.5)
    jouer(m, r, HORUS_DOUTE, D3 / 2, 4 * mesure, noire, _choeur, force=0.4)
    for d in (0, 4, 7):                                                                # l'accord ne bouge pas sous le doute
        place(m, orgue(r, ton(d, D3), 2 * mesure + 0.5, 0.12, jeux=((1, 1.0), (2, 0.3))), 4 * mesure)
    jouer(m, r, ARCHIVE, D3 * 2, 6 * mesure, noire, _harpe, force=0.8)
    jouer(m, r, ARCHIVE, D3, 8 * mesure, noire, _choeur, force=0.5)
    jouer(m, r, ARCHIVE, D3 * 2, 8 * mesure, noire, _cordes, force=0.3)
    for d in (0, 7, 12):                                                               # le ré à vide, sans tierce
        place(m, cordes(r, ton(d, D3), 2 * mesure + 2.0, 0.25, attaque=2.0), 10 * mesure)
    st = reverb_st(m, 4.5, 0.48, 9621, sombre=6000)
    return boucler(st, L, 4.0)


if __name__ == "__main__":
    sauver("mus_menu", mus_menu(), crete=0.6, rms_db=-24, finir=False)
    sauver("sfx_carton_chapitre", sfx_carton_chapitre(), crete=0.35)
    sauver("mus_ep01_fin", mus_ep01_fin(), crete=0.65, rms_db=-22, finir=False)

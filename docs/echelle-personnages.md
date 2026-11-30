# Échelle des personnages

Valeurs de référence pour les décors (CA2, TP), les figures peintes (CA1) et les rigs (moteur).

| Figure | Taille | Source |
|---|---|---|
| Astartes en armure Mk II (héros nommés et frères génériques) | **2,45 m** | décision du GD, 30/11 |
| Humain | 1,70 m | |

- Moteur : `IntegrationFigure.TAILLE_M` (src/anim/integration_figure.gd). La hauteur à l'écran vaut (y_sol − horizon) × taille / hauteur de caméra, avec le bloc `camera` du JSON du décor.
- Dans les décors, la clé `echelle.astartes_m` doit valoir 2,45. Les figures peintes de CA1 sont déjà calées sur 2,45 m.
- Une caméra déduite des figures peintes se calcule ainsi : hauteur_m = (y_sol − horizon) × 2,45 / hauteur_px. Exemple, vs_galerie : 3,65 m.

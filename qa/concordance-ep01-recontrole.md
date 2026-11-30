# Épisode 1 : nouveau contrôle des six écarts texte-image (30/11)

*Narrative Designer, à la demande du GD. Ce contrôle part de l'audit `etude-heresie/episode-01/concordance-texte-image.md` (27/11). Je l'ai fait sur les captures de méthode A des fichiers du projet : `qa-suivi/captures/20261130-1400_92bd904` (main 92bd904, 101 captures de décors et de plans) et `etude-heresie/captures-lead/`.*

**Limite :** ce sont des captures de décors et de plans, sans les mises en scène du jeu. Les hologrammes et les figures posées par `c0X_jeu.json` n'y apparaissent donc pas. Quand un point dépend de ce qui n'est posé qu'en jeu, je le dis.

| # | Écart (27/11) | État au 30/11 | Verdict |
|---|---|---|---|
| 1 | **L'archive ne change jamais** (le bolter, le drapeau, la liste, les plaques de données) | L'archive est repeinte en méthode A, avec ses étagères, son livre, sa lampe, la plaque et la main. Mais `archive.json` n'a **aucun état**, et ses calques ne contiennent ni le bolter (A3), ni la plaque de données (A4, A5), ni le drapeau (A6), ni la liste (A7). Les alias `archive_ch2_fin` et `archive_fin` (#48) renvoient à des états `ch2_fin`, `fin_courte` et `fin_longue` qui n'existent pas encore. Le plan `archive_liste` montre toujours la plaque d'Ilse en plein cadre. | **Ouvert.** Il faut les calques de CA2 (A3 à A7) et les états `ch2_fin`, `fin_courte`, `fin_longue`, plus un état par chapitre pour le bolter (ch. 2) et le drapeau (ch. 4) |
| 2 | **L'hololithe manque à l'aube d'Orvane** | La mise en scène `citadelle` pose maintenant `horus_holo` à (1560, 760), à l'échelle 0,6, et l'éteint après la 4e ligne. On ne peut pas le voir dans une capture de décor. Le projecteur de campagne (A8) n'est pas dans `orvane_aube`. | **Résolu en jeu (à confirmer sur une capture de partie).** L'accessoire A8 reste ouvert : sans lui, l'hologramme flotte au-dessus des toits sans source visible |
| 3 | **Le vaisseau d'or n'apparaît nulle part** | `vs_galerie`, plan `galerie_flotte` : uniquement des vaisseaux gris. `ullanor_aube`, plan `depart_flottes` : un ciel vide, sans vaisseau d'or ni flotte blanche. | **Ouvert** (A9) |
| 4 | **Varo est debout au lieu de lire** | `barge_quartiers_codicier` : une figure debout près du pupitre. Le JSON du décor dit que c'est **Vaskar**, peint dans le décor (« Vaskar debout dans l'embrasure »). Varo est une figure posée en jeu à (1230, 756), sans rig et sans pose assise. | **Ouvert.** Varo n'a ni rig ni geste assis, et le Vaskar peint dans le décor risque de **faire double** avec la figure `vaskar` que la mise en scène pose à (1644, 716). À voir par le LD |
| 5 | **Le ciel ne pâlit pas** (le bloc et l'aube d'Ullanor) | `orvane_bloc`, état `aube_naissante` : un ciel rose et fumé à droite, et le texte « À l'est, le ciel pâlit » est tenu. `ullanor_aube`, état `aube` : une lueur au ras de l'horizon, quelques étoiles en haut. | **Résolu** |
| 6 | **Sefa n'est pas seule la nuit** | `barge_quartiers_civils`, état `nuit_lampe_serre`, plan `sefa_ecrit` : Sefa assise, seule, à sa table, et la lampe est la seule lumière. | **Résolu** |

## Points nouveaux relevés au passage

- **La galerie de nuit du ch. 2** (`vs_galerie`, plan `galerie_nuit`) montre encore la texture du Warp, faite de nappes bleues. La DA a pourtant tranché pour les étoiles le 27/11, puisque le texte dit « Ils regardent les étoiles ».
- **La barge, au pont d'embarquement** : les trois civils sont maintenant à l'échelle, à côté des Astartes. Le point « civils minuscules » est tenu.

## En résumé

Trois écarts sont résolus : le ciel qui pâlit, Sefa seule, et l'hololithe en jeu. Trois restent ouverts : l'archive figée, le vaisseau d'or et Varo. Ce sont tous des accessoires ou des figures, et non plus des réglages de lumière.

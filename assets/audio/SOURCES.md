# Sources des sons

**Aucun fichier tiers.** Tous les sons de ce dossier sont calculés par synthèse dans
`tools/son/generer_ullanor.py` (Python, numpy, scipy), à graine fixe : la même commande redonne
les mêmes .wav. Aucun échantillon, aucune banque de sons, aucune voix enregistrée ou synthétisée
(le jeu est sans voix : les chœurs et la foule sont des voyelles tenues, sans mots).
Licence : produits par l'équipe pour le projet. Aucun son CC0 n'est utilisé pour l'instant ; s'il en
entrait un, il serait listé ici avec son auteur, son URL et sa licence.

**Vent adouci (retours de l'utilisateur, 01/12).** On n'entendait presque que le vent, et ce
souffle n'était pas agréable. Dans 28 ambiances des ép. 1 et 2, le vent (et la ventilation des
vaisseaux) passe par `adoucir()` (`generer_ullanor.py`) : plus rien au-dessus de 500 Hz, et
environ 16 dB plus bas (ventilation : 10 dB) ; les sifflements de vent sont presque effacés.
`amb_ullanor_vent` est refait de la même façon et 6 dB plus bas. Les intérieurs qui perdaient
leur médium (galeries, barge, cabine) sont rééquilibrés par leurs autres couches. Règle pour la
suite : le vent est un fond grave et discret, jamais au premier plan, jamais un souffle aigu.

Régénérer :

```
python3 tools/son/generer_ullanor.py /tmp/wav
python3 tools/son/encoder_ogg.py /tmp/wav assets/audio
godot --headless --import
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `mus_ullanor_triomphe` | `mus_triomphe` | 1001 | 1b–1c (entre sur 1b, tient à plein jusqu'à 1d) | Boucle de 25 s : hymne lumineux en ré majeur, 48 à la noire, deux temps par accord ; la première phrase (I–IV–V4-3–I) se pose sur la tonique à 7,5 s, juste au début de 1c, puis vi–IV–V4-3–I ; plein jeu d'orgue, chœur, cuivres larges, ligne au chœur et à la trompette douce |
| `mus_ullanor_attente` | `mus_attente` | 1002 | 1d à 1f | Boucle de 30 s : bourdon d'orgue ré–la, chœur voilé, couleur napolitaine non résolue |
| `mus_ullanor_horus` | `mus_horus` | 1003 | 5b–5c | Boucle de 20 s : la note tenue (ré à l'unisson et à l'octave : orgue, chœur, cuivre grave) |
| `amb_ullanor_triomphe` | `amb_triomphe` | 2001 | 1a, 1c | Boucle de 40 s : tambours de défilé lointains, des millions de pas, armures, vent |
| `amb_ullanor_vent` | `amb_vent` | 2002 | 1b, ciné de fin | Boucle de 30 s : vent et poussière sur la plaine, sans foule |
| `amb_ullanor_bivouac` | `amb_bivouac` | 2003 | jeu (bivouac) | Méthode A (30/11) : feux réduits au lointain, le feu proche porte `sfx_brasero_boucle` depuis le décor. Boucle de 60 s : vent, feux de camp, outils sur le métal, moteur au ralenti, un tambour très loin |
| `sfx_clameur_maitre` | `sfx_clameur_maitre` | 3001 | 1c–1d | La plaine exulte (vagues de joie, armes levées) ; à 1d, environ 3,2 s plus tard, la clameur retombe, inquiète (16 s avec la réverbération) |
| `sfx_clameur_lupercal` | `sfx_clameur_lupercal` | 3002 | 5d | La Légion scande en trois temps (LU-PER-CAL) : trois frappes de poings sur les plastrons et trois cris de gorge sur u, e, a, sans syllabes articulées ; le dernier tient |
| `sfx_vox_crepite_01`, `sfx_vox_crepite_02`, `sfx_vox_crepite_03` | `sfx_vox_crepite` | 3010–3012 | lignes vox de Dremm | Clic de micro et parasites en bande étroite |
| `sfx_eboulement` | `sfx_eboulement` | 3020 | 3 (éboulement) | Le métal hurle, le choc, les débris, puis le silence |
| `sfx_poutre_grince` | `sfx_poutre_grince` | 3030 | QTE et choix | Boucle de 2 s, collé-glissé de l'acier ; volume et hauteur suivent la jauge |
| `sfx_choix_tic` | `sfx_choix_tic` | 3040 | choix minuté | Tic sourd à chaque seconde (signal `delai_seconde` de la boîte) |
| `sfx_choix_battement_01`, `sfx_choix_battement_02` | `sfx_choix_battement` | 3050–3051 | choix minuté | Coup sourd comme un cœur sous l'armure, 0,3 s ; la boîte le rapproche de 1 s à 0,35 s (signal `battement`) |
| `amb_nef_imperiale` | `amb_nef` | 2004 | décor test de la nef (épisodes suivants) | Boucle de 60 s : pierre immense, air, machines du palais sous le dallage, bannières dans un courant d'air, pas lourds et porte de bronze lointains (réverbération de 8 s), chant grave des salles voisines |

### Épisode 1 : palette (`tools/son/generer_ep01.py`, qui reprend les instruments de `generer_ullanor.py`)

```
python3 tools/son/generer_ep01.py /tmp/wav_ep01
python3 tools/son/encoder_ogg.py /tmp/wav_ep01 assets/audio
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `mus_ep01_luna_wolves` | `mus_luna_wolves` | 4001 | épisode 1, thème de la Légion | Boucle de 58 s : sol mixolydien, deux cors à l'unisson (la fraternité), quintes à vide, timbales ; la reprise ajoute l'octave, le chœur et un tambour discret ; la phrase finit sur la quinte, ouverte |
| `mus_ep01_horus` | `mus_horus_motif` | 4002 | épisode 1, motif d'Horus | Boucle de 19 s : ré – la – ré – do# – ré au cor grave et au chœur sur un ré majeur d'orgue ; à la reprise, le do# glisse sur do naturel et y reste (la note qui doute) |
| `amb_ep01_cthonia` | `amb_cthonia` | 4003 | flash-backs, tunnels de Cthonia | Boucle de 45 s : roche, gouttes, vapeur dans les conduites, pilon de mine lointain (1 coup / 1,5 s), étais qui travaillent, coups sourds dans une galerie voisine ; espace étroit et sombre |
| `amb_archive` | `amb_archive` | 4004 | l'archive (cadre, 017.M31), ch. 1 et 2 | Méthode A (30/11) : la lampe n'est plus mixée, le globe-lumen visible porte `sfx_lumen_boucle`. Boucle de 40 s : petite salle fermée la nuit, lampe à huile qui vacille, une page tournée, le bois qui craque ; très calme |
| `amb_ep02_unification` | `amb_unification` | 4005 | ch. 2, flash-back de Krenn (Terra, l'Unification) | Boucle de 45 s : boue et ruines, rafales et tirs isolés lointains avec écho, explosions qui roulent, feu, vent chargé de cendres |

### Épisode 2 et 3 : Vengeful Spirit (`tools/son/generer_ep02.py`, mêmes outils que `generer_ullanor.py`)

```
python3 tools/son/generer_ep02.py /tmp/wav_ep02
python3 tools/son/encoder_ogg.py /tmp/wav_ep02 assets/audio
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `amb_ep02_vengeful_spirit` | `amb_vengeful_spirit` | 5001 | chapitres 2 et 3, le vaisseau à l'état pur | Boucle de 60 s : cœur du vaisseau (harmoniques stables de 32 Hz), air dans les gaines, relais régulier, escouade qui passe en cadence, sas lourds, machines des ponts inférieurs ; réverbération de cathédrale (6,5 s) |
| `amb_ep02_loge` | `amb_loge` | 5002 | chapitres 2 et 3, la salle de la loge | Méthode A (30/11) : les bougies ne sont plus mixées, elles portent `sfx_bougie_boucle` depuis le décor. Boucle de 45 s, veillée chaleureuse : conversations graves et inintelligibles de cinq frères (syllabes voisées sans mots, filtrées), gobelets posés sur la caisse-table, un rire bref de temps en temps, bougies qui grésillent, cœur du vaisseau étouffé ; rien d'occulte, aucun mot |

### Épisode 1, chapitres 3 à 5 : barge et Orvane (`tools/son/generer_ep01_ch3_5.py`, mêmes outils)

```
python3 tools/son/generer_ep01_ch3_5.py /tmp/wav_ch35
python3 tools/son/encoder_ogg.py /tmp/wav_ch35 assets/audio
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `amb_ep03_barge_pont` | `amb_barge_pont` | 6001 | ch. 3, pont d'embarquement (`barge_pont_embarquement`) | Boucle de 50 s : hangar immense, turbines de navette qui retombent, hydraulique, métal chaud qui cliquette, grue, serfs au loin (voix sans mots) |
| `amb_ep03_barge` | `amb_barge` | 6002 | ch. 3 à 5, intérieur de la barge (`barge_quartiers_27`, `barge_briefing`) | Boucle de 50 s : moteurs proches, ventilation, relais toutes les 1,25 s, tuyaux qui travaillent, pas dans une coursive voisine |
| `amb_ep03_quartiers_civils` | `amb_quartiers_civils` | 6003 | ch. 3, quartiers des remembrancers (`barge_quartiers_civils`) | Boucle de 45 s : conversations d'hommes et de femmes sans mots, plume, papier, tasses, rires, la barge assourdie |
| `amb_ep03_cabine` | `amb_cabine` | 6004 | ch. 3 et 5, Sefa la nuit, quartiers du codicier (`barge_quartiers_codicier`) | Contrôle de l'ép. 1 (01/12) : moins de grave, plus d'aération, pour qu'elle s'entende sous la voix. Boucle de 40 s : cabine close, barge étouffée, aération ; rien d'étrange (le frisson du codicier passe par ses yeux) |
| `amb_ep04_orvane_nuit` | `amb_orvane_nuit` | 6005 | ch. 4, approche et émissaire (`orvane_nuit`) | Boucle de 50 s : cité-ruche humaine la nuit, grondement de la ville, sirène lointaine, vent, générateur, coups sourds |
| `amb_ep04_orvane_rues` | `amb_orvane_rues` | 6006 | ch. 4, assaut (`orvane_rues`, `or-rue`, `orvane_barricade`) | Contrôle de l'ép. 1 (01/12) : 3 dB plus bas, c'était l'ambiance la plus forte de l'épisode. Refaite le 30/11 (méthode A) : tirs proches, impacts, grenades et feu de barricade sont des effets visibles ; reste le combat des rues voisines étouffé, la sirène, la foule qui fuit. Boucle de 50 s : tirs laser et à projectiles à moyenne distance, ricochets, sirène, feu, gravats, foule qui fuit au loin (sans mots) |
| `amb_ep04_orvane_bloc` | `amb_orvane_bloc` | 6007 | ch. 4, le bloc d'habitation de la nuit à l'aube (`orvane_bloc`, crise C7) | Refaite le 30/11 pour la méthode A : les tirs et le verre visibles portent leur son. Boucle de 45 s : siège au loin (artillerie qui roule, salves laser étouffées), voix étouffées de civils (sans mots), vent dans la rue, quelques oiseaux |
| `amb_ep04_orvane_bloc_treve` | `amb_orvane_bloc(avec_siege=False)` | 6007 | ch. 4, nœud « attendre » (la trêve) | Le même lit que `amb_ep04_orvane_bloc`, sans le siège : le cessez-le-feu s'entend |
| `amb_ep04_orvane_matin` | `amb_orvane_matin` | 6008 | ch. 4, retombée (`orvane_aube`) | Méthode A (30/11) : feux réduits au lointain, les fumées et braises visibles portent leur son. Boucle de 45 s : feux qui finissent, conduite qui goutte, sirène qui s'éloigne, cendre dans le vent, quelques oiseaux ; identique pour toutes les branches |
| `amb_ep05_orvane_soir` | `amb_orvane_soir` | 6009 | ch. 5, graver les morts (`orvane_soir`) | Refaite le 30/11 pour la méthode A : les braseros sont des lumières qui portent `sfx_brasero_boucle`. Boucle de 45 s : vent sur le rempart par rafales, qui siffle dans les créneaux, générateur, insectes du soir, et loin deux ciseaux qui frappent la pierre (on grave des noms). 01/12 : le frère qui grave au premier plan porte son ciseau (`sfx_e1_ciseau_boucle`) ; dans l'ambiance, la gravure n'est plus que celle d'un autre frère, plus loin (×0,35). |

### Épisode 2 (`tools/son/generer_episode02.py`, préfixe `e2_`, mêmes outils)

Le préfixe `e2_` désigne l'épisode 2. Dans l'épisode 1, les fichiers `amb_ep0N_` portaient le numéro du chapitre.

```
python3 tools/son/generer_episode02.py /tmp/wav_e2
python3 tools/son/encoder_ogg.py /tmp/wav_e2 assets/audio
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `amb_e2_cour_or` | `amb_cour_or` | 7001 | ch. 1, cours d'or de 63-19 avant l'assaut (`palais_6319`) | Boucle de 40 s : dallage immense, bannières, fontaine, garde d'apparat, fanfare de deux trompettes un peu fausses (le faste creux) |
| `amb_e2_cour_or_assaut` | `amb_cour_or_assaut` | 7002 | ch. 1, l'assaut du palais | Boucle de 45 s : bolters de la Légion contre fusils laser des gardes, marbre qui éclate, corne d'alarme archaïque |
| `amb_e2_tour` | `amb_tour` | 7003 | ch. 1, le flanc pendant qu'Horus monte à la tour | Boucle de 40 s : la bataille qui se tait par vagues, tirs lointains, vent en hauteur, feux |
| `sfx_e2_teleport` | `sfx_teleport` | 7004 | ch. 1, l'éclair au sommet de la tour | L'air qui se charge, l'implosion, le tonnerre qui roule (8 s avec la réverbération) |
| `sfx_e2_tir_unique` | `sfx_tir_unique` | 7005 | ch. 1, Horus tue l'« Empereur » | Un seul coup très loin et ses trois échos sur les façades |
| `sfx_e2_chute_cape` | `sfx_chute_cape` | 7013–7014 | ch. 1, ciné 1.5 « La chute » : part à t = 4,0 | Le faux Empereur tombe de la tour, vu de loin, 4,5 s en accélérant : la cape claque de plus en plus vite (5 à 16 coups par seconde), l'air sourd monte avec la vitesse (+17 dB), puis coupure nette derrière les toits, sans impact ; 0,5 s de silence. 5 s |
| `amb_e2_palais_soir` | `amb_palais_soir` | 7006 | ch. 1, le palais pris le soir (`palais_salle_trone`) | Boucle de 45 s : salle du trône vide, vent par les vitres brisées, fontaine qui goutte, pas lointains |
| `sfx_e2_couronne` | `sfx_couronne` | 7007 | ch. 1, Dremm jette la couronne | L'or creux sur le marbre, les rebonds, la couronne qui tourne sur sa tranche |
| `amb_e2_navettes` | `amb_navettes` | 7008 | ch. 2, arrivée des civils (`vs_grand_hangar`) | Boucle de 50 s : turbines, foule civile sans mots, malles, signal de bord à deux tons (aucune annonce parlée) |
| `amb_e2_whisperheads` | `amb_whisperheads` | 7009 | ch. 2, la crête (`whisperheads`) | Boucle de 50 s : brouillard et pluie de montagne, vent qui siffle, pierres, assaut de la 10e étouffé par le brouillard |
| `amb_e2_vox_escouade` | `amb_vox_escouade` | 7010 | ch. 2, le vox de l'escouade | Boucle de 30 s : porteuse, crépitements, appels brefs sans mots dans la bande du vox, clics de micro |
| `sfx_e2_vox_anomalie` | `sfx_vox_anomalie` | 7011 | ch. 2, « la voix » (Venn) | Sans voix : une respiration trop régulière dans la porteuse, puis le bruit qui bat en deux temps (long-court) trois fois, une modulation qui descend sous le souffle, et la coupure. Ambigu : on peut croire à une panne |
| `sfx_e2_vox_cris` | `sfx_vox_cris` | 7012 | ch. 2, l'incident de Jubal, entendu au vox | Tirs et cris de gorge sans mots, saturés, puis le canal qui coupe |

### Bruitages d'animation et d'effets (`tools/son/generer_bruitages.py`, graines 8000 à 8185)

Chaque famille a plusieurs variantes ; `Son.bruitage("<famille>")` en tire une au hasard.

```
python3 tools/son/generer_bruitages.py /tmp/wav_bruit
python3 tools/son/encoder_ogg.py /tmp/wav_bruit assets/audio
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `sfx_pas_armure_01`, `sfx_pas_armure_02`, `sfx_pas_armure_03`, `sfx_pas_armure_04`, `sfx_pas_armure_05`, `sfx_pas_armure_06` | `pas_armure` | 8000–8005 | marche des Astartes | Masse sourde, semelle de céramite, plaques qui cliquettent, servo du genou |
| `sfx_pas_civil_01`, `sfx_pas_civil_02`, `sfx_pas_civil_03`, `sfx_pas_civil_04` | `pas_civil` | 8010–8013 | marche des mortels (Sefa, Ilse, serfs) | Semelle de cuir sur métal ou pierre, sans poids |
| `sfx_servo_01`, `sfx_servo_02`, `sfx_servo_03`, `sfx_servo_04` | `servo` | 8020–8023 | gestes (bras, tête) | Moteur fin qui monte puis se pose, frottement de joint |
| `sfx_geste_armure_01`, `sfx_geste_armure_02`, `sfx_geste_armure_03`, `sfx_geste_armure_04` | `geste_armure` | 8030–8033 | gestes | Chocs de céramite feutrés et frottement de sous-combinaison |
| `sfx_tir_laser_01`, `sfx_tir_laser_02`, `sfx_tir_laser_03` | `tir_laser` | 8040–8042 | tirs (Armée, gardes, insurgés) | Claquement et « zip » qui descend |
| `sfx_tir_projectile_01`, `sfx_tir_projectile_02`, `sfx_tir_projectile_03` | `tir_projectile` | 8050–8052 | tirs (armes à projectiles) | Claquement et culasse |
| `sfx_tir_bolter_01`, `sfx_tir_bolter_02`, `sfx_tir_bolter_03` | `tir_bolter` | 8060–8062 | tirs des Astartes | Départ sourd puis détonation de l'obus |
| `sfx_fumee_boucle` | `fumee_boucle` | 8070 | sous un effet de fumée | Boucle de 4 s : souffle sourd, crépitements, braises |
| `sfx_bougie_boucle` | `bougie_boucle` | 8071 | près d'une bougie, dans le silence | Boucle de 3 s : flamme qui vacille, mèche qui grésille |
| `sfx_bougie_souffle` | `bougie_souffle` | 8072 | bougie éteinte | Souffle, flamme qui claque, filet de fumée |
| `sfx_vitre_01`, `sfx_vitre_02` | `vitre` | 8080–8081 | vitre qui éclate | Choc, éclat, pluie d'éclats |
| `sfx_vitre_fissure` | `vitre_fissure` | 8085 | vitre qui se fend | Craquement sec qui court sur la surface |

### Finition de l'épisode 1 (`tools/son/generer_finition_ep01.py`, graines 9000 à 9342)

Un bruitage par geste de `data/anim/gestes.json`, en armure (`sfx_geste_<nom>`) et en civil (`sfx_geste_<nom>_civil`) : le contact tombe à la fin de l'entrée du profil (0,85 s en armure, 0,6 s en civil). Les effets de scène qui n'avaient pas de son, et les ambiances des galeries en méthode A.

```
python3 tools/son/generer_finition_ep01.py /tmp/wav_fin
python3 tools/son/encoder_ogg.py /tmp/wav_fin assets/audio
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `sfx_geste_montrer`, `sfx_geste_montrer_civil` | `geste` | 9000, 9050 | @geste montrer (armure / civil) | servo, deux plaques / étoffe |
| `sfx_geste_croiser_bras`, `sfx_geste_croiser_bras_civil` | `geste` | 9001, 9051 | @geste croiser_bras (armure / civil) | servo, plaques, avant-bras qui se rencontrent / étoffe |
| `sfx_geste_main_epaule`, `sfx_geste_main_epaule_civil` | `geste` | 9002, 9052 | @geste main_epaule (armure / civil) | gantelet sur l'épaulière / main sur l'étoffe |
| `sfx_geste_saluer`, `sfx_geste_saluer_civil` | `geste` | 9003, 9053 | @geste saluer (armure / civil) | poing sur la cuirasse / poing sur la poitrine |
| `sfx_geste_degainer`, `sfx_geste_degainer_civil` | `geste` | 9004, 9054 | @geste degainer (armure / civil) | cuir, lame qui sort du fourreau et tinte |
| `sfx_geste_agenouiller`, `sfx_geste_agenouiller_civil` | `geste` | 9005, 9055 | @geste agenouiller (armure / civil) | deux servos qui descendent, genou de céramite au sol / genou au sol |
| `sfx_geste_graver`, `sfx_geste_graver_civil` | `geste` | 9006, 9056 | @geste graver (armure / civil) | pointe qui raye la pierre |
| `sfx_geste_accroupi`, `sfx_geste_accroupi_civil` | `geste` | 9007, 9057 | @geste accroupi (armure / civil) | servo qui descend, plaque, cuir / étoffe, cuir |
| `sfx_geste_hocher`, `sfx_geste_hocher_civil` | `geste` | 9008, 9058 | @geste hocher (armure / civil) | servo du cou, bas puis haut / col |
| `sfx_geste_tete_baissee`, `sfx_geste_tete_baissee_civil` | `geste` | 9009, 9059 | @geste tete_baissee (armure / civil) | servo du cou qui descend / col |
| `sfx_geste_tete_levee`, `sfx_geste_tete_levee_civil` | `geste` | 9010, 9060 | @geste tete_levee (armure / civil) | servo du cou qui monte / col |
| `sfx_geste_tete_face`, `sfx_geste_tete_face_civil` | `geste` | 9011, 9061 | @geste tete_face (armure / civil) | servo du cou qui tourne / col |
| `sfx_geste_casque_sous_bras` | `geste` | 9012 | @geste casque_sous_bras (armure / civil) | joint du casque qui se libère, servo, casque contre la hanche (armure seulement) |
| `sfx_geste_main_pommeau`, `sfx_geste_main_pommeau_civil` | `geste` | 9013, 9062 | @geste main_pommeau (armure / civil) | cuir de la poignée, déclic du pommeau |
| `sfx_explosion_01`, `sfx_explosion_02`, `sfx_explosion_03` | `explosion` | 9200–9202 | obus et grenades (MiseEnScene) | Claquement, masse grave qui roule entre les murs, gravats qui retombent |
| `sfx_ricochet_01`, `sfx_ricochet_02`, `sfx_ricochet_03` | `ricochet` | 9220–9222 | impact d'un tir (étincelles) | Claquement sec, éclats ; la 02 siffle |
| `sfx_gravats_01`, `sfx_gravats_02` | `gravats` | 9240–9241 | gerbe de gravats | Poussière et pierres qui retombent |
| `sfx_brasero_boucle` | `brasero_boucle` | 9260 | brasero ou feu visible | Boucle de 6 s : flamme qui vacille, charbon qui craque, braise qui éclate |
| `sfx_lumen_boucle` | `lumen_boucle` | 9280 | globe-lumen visible (archive, codicier, servo-lampe des quartiers de la barge) | Boucle de 5 s : bourdonnement électrique très doux, filament qui grésille ; à peine audible |
| `sfx_lampe_sodium_boucle` | `lampe_sodium_boucle` | 9270 | lampe au sodium visible | Boucle de 4 s : ballast à 100 Hz, grésillement qui va et vient |
| `amb_ep02_vs_galerie` | `amb_vs_galerie` | 9300 | ch. 2, la galerie du Vengeful Spirit (`vs_galerie`) | Contrôle de l'ép. 1 (01/12) : cœur du vaisseau moitié moins fort, verrière et air plus présents. Boucle de 60 s : verrière qui ronronne, cœur du vaisseau lointain, air qui glisse, coque qui travaille très loin ; ni escouade ni sas |
| `amb_ep05_barge_galerie` | `amb_barge_galerie` | 9310 | ch. 5, la galerie de la barge (`barge_galerie`) | Contrôle de l'ép. 1 (01/12) : moteurs plus bas, ventilation plus présente. Boucle de 50 s : baie d'acier qui vibre avec les moteurs, rivets qui travaillent, ventilation basse, navettes de la flotte qui passent loin |
| `sfx_graver_eclat_01` | `graver_eclat` | 9330 | bivouac d'Ullanor : Ilse grave une plaque au poinçon, avec l'éclat visuel (toutes les 3 à 7 s, -12 dB) | Tic de métal sec, la plaque qui sonne à peine, quelques grains de copeau. 0,3 s (variante 1) |
| `sfx_graver_eclat_02` | `graver_eclat` | 9331 | bivouac d'Ullanor : Ilse grave une plaque au poinçon, avec l'éclat visuel (toutes les 3 à 7 s, -12 dB) | Tic de métal sec, la plaque qui sonne à peine, quelques grains de copeau. 0,3 s (variante 2) |
| `sfx_graver_eclat_03` | `graver_eclat` | 9332 | bivouac d'Ullanor : Ilse grave une plaque au poinçon, avec l'éclat visuel (toutes les 3 à 7 s, -12 dB) | Tic de métal sec, la plaque qui sonne à peine, quelques grains de copeau. 0,3 s (variante 3) |

### Épisode 2, chapitres 3 à 6 (`tools/son/generer_episode02_ch3_6.py`, graines 7100 à 7271)

Noms d'ambiance repris des `@ambiance` déjà posées dans `etude-heresie/episode-02/chNN-repliques.dlg`. Méthode A : les sources visibles portent leur boucle (`sfx_champ_boucle`, `sfx_peinture_boucle`, `sfx_brasero_boucle`, `sfx_lumen_boucle`) et l'éclair de Murder son tonnerre.

```
python3 tools/son/generer_episode02_ch3_6.py /tmp/wav_e2b
python3 tools/son/encoder_ogg.py /tmp/wav_e2b assets/audio
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `mus_e2_sanguinius` | `mus_sanguinius` | 7100 | motif de Sanguinius (« lumière, pas triomphe ») | La majeur lydien, cordes aiguës, chœur bouche fermée, harpe ; ni cuivre ni timbale ; la ligne se pose sur la quinte. 48 s en boucle |
| `mus_e2_interex` | `mus_interex` | 7110 | motif de l'Interex (« étranger et raffiné ») | Échelle à intervalles neutres, cloches de verre à partiels presque harmoniques, harpe, bourdon de cordes. 45 s en boucle |
| `amb_e2_murder_epines` | `amb_murder_epines` | 7120 | ch. 3, la forêt d'épines (`murder_epines`) | Pluie sur la boue, vent qui siffle entre les épines, épines qui craquent, orage lointain, mégarachnides qui claquent au loin. 50 s |
| `sfx_tonnerre_01`, `sfx_tonnerre_02`, `sfx_tonnerre_03` | `tonnerre` | 7130–7132 | éclair visible de `murder_epines` | Craquement puis roulement entre les épines, 5 s |
| `amb_e2_murder_ciel` | `amb_murder_ciel` | 7140 | ch. 3, le ciel (`murder_ciel`) | Vent en hauteur sur les pointes, orage qui s'éloigne, bourdon grave de moteurs inconnus, sans menace. 45 s |
| `amb_e2_murder_campagne` | `amb_murder_campagne` | 7150 | ch. 3, la tranchée (`murder_campagne`) | Pluie, eau qui ruisselle, voix basses sans mots des deux Légions, armures, artillerie et mégarachnides au loin. 50 s |
| `amb_e2_xenobia_sommet` | `amb_xenobia_sommet` | 7160 | ch. 4, le sommet en paix (`xenobia_sommet`) | Brise, eau dans le feuillage, oiseaux, cloches de verre lointaines. 50 s |
| `amb_e2_xenobia_alarme` | `amb_xenobia_alarme` | 7170 | ch. 4, le sommet en alarme (`xenobia_sommet_alarme`) | Signal à deux notes pulsé à 1,2 Hz (en phase avec les lampes), cris sans mots et tirs loin dans la ville. 40 s |
| `amb_e2_xenobia_salle` | `amb_xenobia_salle` | 7180 | ch. 4, la Salle des Objets (`xenobia_salle_objets`) | Air feutré, climatisation, pas d'un gardien, cloche de l'heure très loin. 45 s |
| `amb_e2_xenobia_coursive` | `amb_xenobia_coursive` | 7190 | ch. 4, la coursive de nuit (`xenobia_coursive_nuit`) | Conduites, ventilation, clics de dilatation. 40 s |
| `amb_e2_nikaea_amphi` | `amb_nikaea_amphi` | 7200 | ch. 5, l'amphithéâtre (`nikaea_amphitheatre`) | Rumeur grave sans mots dans la cavea, armures, vent, bannières. 50 s |
| `amb_e2_nikaea_exterieur` | `amb_nikaea_exterieur` | 7210 | ch. 5, l'arrivée (`nikaea_exterieur`) | Vent de montagne, rapaces, rumeur assourdie de l'amphithéâtre. 50 s |
| `amb_e2_nikaea_feu` | `amb_nikaea_feu` | 7220 | ch. 5, la nuit entre les pavillons (`nikaea_feu`) | Vent dans les toiles, haubans, insectes, voix basses lointaines ; le feu visible porte `sfx_brasero_boucle`. 50 s |
| `amb_e2_nikaea_tente` | `amb_nikaea_tente` | 7230 | ch. 5, la tente d'Akhenet (`nikaea_tente`) | Toile qui respire, hauban, camp étouffé dehors. 45 s |
| `amb_e2_hangar_legion` | `amb_hangar_legion` | 7240 | ch. 6, la Légion au grand hangar (`vs_grand_hangar`) | Cœur du vaisseau, des milliers d'armures qui bougent à peine, réverbération d'acier. 50 s |
| `sfx_champ_boucle` | `champ_boucle` | 7250 | champ de force visible de la bouche du hangar | Boucle de 6 s : bourdonnement profond qui respire, grésillement fin |
| `amb_e2_ateliers` | `amb_ateliers` | 7260 | ch. 6, les ateliers (`vs_ateliers`) | Compresseurs, pistolets à peinture lointains, outils sur la céramite, serfs qui s'appellent sans mots. 50 s |
| `sfx_peinture_boucle` | `peinture_boucle` | 7270 | cabine de peinture visible | Boucle de 5 s : pistolet qui souffle, compresseur |

### Épisode 2, cinés et effets visibles (`tools/son/generer_cines_ep02.py`, graines 7300 à 7399)

D'après les feuilles de temps du Level Designer (`etude-heresie/episode-02/mise-en-scene/04-feuilles-de-temps-son.md`, 02/12). Chaque son est lancé par la mise en scène qui le montre ; les `_boucle` tiennent tant que l'effet vit. Le vent est absent.

```
python3 tools/son/generer_cines_ep02.py /tmp/wav_cines_e2
python3 tools/son/encoder_ogg.py /tmp/wav_cines_e2 assets/audio
```

| Fichier | Fonction | Graine | Utilisé par | Description |
|---|---|---|---|---|
| `sfx_e2_tonnerre_01`, `sfx_e2_tonnerre_02`, `sfx_e2_tonnerre_03` | `tonnerre` | 7300–7302 | ch. 3, `murder_epines` état `orage`, éclairs aléatoires (3.1, 3.2) | Tonnerre lointain et roulant, sans claquement : deux ou trois roulements qui se chevauchent, assez sourds pour passer sous la mêlée et sous `mus_e2_sanguinius`. 2,8 à 3,8 s (+ queue) |
| `sfx_e2_impact_sanguinius` | `impact_sanguinius` | 7310 | ciné 3.2, à 4 s : Sanguinius touche le sol | Choc sourd qu'on sent plus qu'on n'entend, la terre qui retombe ; rien de métallique. 1,8 s |
| `sfx_e2_bannieres` | `bannieres` | 7320 | ciné 6.2, au carton du nom (8 s) | Cinq bannières en cascade de 0,3 s : le tissu lourd qui file, un claquement chacune ; la dernière finit tendue, sans retombée. 3,5 s |
| `sfx_e2_vs_approche` | `vs_approche` | 7330 | ch. 1.1, `barge_galerie`, à l'entrée de la zone | Le *Vengeful Spirit* emplit la baie : grave qui monte, masses qui glissent, verrière qui vibre ; pic vers 7 s, éteint en 2 s. 10 s |
| `sfx_e2_vox_coupe` | `vox_coupe` | 7340 | ch. 1.3, `vs_salle_briefing`, 4 fois (0 / 0,9 / 1,8 / 2,7 s) | Clic du contact, porteuse vox coupée net. 0,55 s |
| `sfx_e2_grondement` | `grondement` | 7350 | ch. 1.3, à 7,5 s, sous le tremblement | Le vaisseau entier qui gronde : montée lente sur 4,5 s, la coque qui travaille, pas de pic final. 5,2 s |
| `sfx_e2_salut_01`, `sfx_e2_salut_02`, `sfx_e2_salut_03` | `salut` | 7360–7362 | ch. 3.5, `murder_ciel`, à chaque feu (toutes les 0,6 s) | Salve de salut très lointaine : détonation sourde et écho dans les nuages, superposable. 1,5 s |
| `sfx_e2_porte_loge` | `porte_loge` | 7370 | ch. 4.3, `vs_cales_loge_porte`, état `fermee` | Porte de cale : glissement lourd sur rails puis deux verrous, sec. 2,1 s |
| `sfx_e2_lampe_gresille` | `lampe_gresille` | 7380 | ch. 4.4, `xenobia_coursive_nuit`, déclencheur x 1150 | Bourdon électrique à 100 Hz, crépitements, trois micro-coupures ; démarre net. 1,3 s |
| `sfx_e2_psy_boucle` | `psy_boucle` | 7390 | ch. 5.5, `nikaea_tente`, la flamme d'Akhenet | Bourdonnement froid et aigu (partiels presque purs autour de 880 Hz), une pulsation par seconde, sans crépitement. Boucle exacte de 5 s |
| `sfx_e2_peinture_boucle` | `peinture_boucle` | 7395 | ch. 6.3, `vs_ateliers`, zone libre | Fond de zone : pistolets à peinture au loin, plusieurs cabines qui se chevauchent, compresseur ; filtré, sans sifflement au premier plan. Boucle de 9 s |
| `sfx_e2_flotte_boucle` | `flotte_boucle` | 7393 | ch. 6.5, `vs_galerie` état `detour` | Les cinq vaisseaux qui tournent : grave massif qui pivote d'un côté à l'autre, sans montée. Boucle exacte de 6 s |

### Épisode 4, Auretia, Tizca et les Loups (`tools/son/generer_episode04.py`, graines 7600 à 7799)

Les 13 ambiances des `.dlg` du Narrative Designer (PR #273, §5 de `etude-heresie/episode-04/mise-en-scene/01-gestes-regards-coupes.md`). Aucun vent. Rien d'occulte : Tizca est une ville savante, la pyramide résonne comme du cristal. Aucune musique nouvelle.

```
python3 tools/son/generer_episode04.py /tmp/wav_e4
python3 tools/son/encoder_ogg.py /tmp/wav_e4 assets/audio
```

| Fichier | Fonction | Graine | Utilisé par | Description |
|---|---|---|---|---|
| `amb_e4_salle_audience` | `amb_salle_audience` | 7600 | ch. 1, `vs_salle_audience` | Grande salle de pierre et de métal, murmures d'Astartes et d'officiers sans mots, céramite ; pas de cuivre. Le silence des portes fermées passe par la coupure dans le .dlg. 45 s |
| `amb_e4_coursives_alarme` | `amb_coursives_alarme` | 7610 | ch. 1, `vs_coursives_service` | Alarme rouge en boucle (deux tons graves, une pulsation toutes les 1,6 s, pas de sirène aiguë), tirs loin dans les ponts, métal, pas qui courent. 40 s |
| `amb_e4_cites_usines` | `amb_cites_usines` | 7620 | ch. 2, `auretia_cites_usines` | Machines qui tournent encore, presses lointaines, feux, tirs épars. 45 s |
| `amb_e4_place` | `amb_place` | 7630 | ch. 2, `auretia_place` | Plus sec : tirs isolés un par un avec leur écho sur la pierre, gravats qui retombent, usines très loin. 40 s |
| `amb_e4_salle_stc` | `amb_salle_stc` | 7640 | ch. 2, `auretia_salle_stc` | Salle propre et calme : servo-crânes qui passent, caisses qu'on traîne, un serf qui parle bas. 45 s |
| `amb_e4_quartiers_sefa` | `amb_quartiers_sefa` | 7650 | ch. 2, `vs_quartiers_sefa` | Petite pièce : la lampe qui bourdonne à peine, le vaisseau au loin, un papier, un vêtement ; pas d'aération. 40 s |
| `amb_e4_usines_eteintes` | `amb_usines_eteintes` | 7660 | ch. 2, `auretia_usines_eteintes` | Presque rien : métal qui refroidit (tics, tintements), une poutre qui travaille. 40 s |
| `amb_e4_tizca` | `amb_tizca` | 7670 | ch. 3 et 4, `tizca_ville` | Une ville vivante : voix sur les places sans mots, fontaines, carillons de cristal de loin (gamme pentatonique, jamais une mélodie), oiseaux. 50 s |
| `amb_e4_pyramide` | `amb_pyramide` | 7680 | ch. 3 et 4, `tizca_pyramide` | Résonance de cristal (partiels purs qui battent lentement) sur un bourdon grave ; un lieu de savoir, pas de rite. Boucle exacte de 40 s |
| `amb_e4_pyramide_silence` | `amb_pyramide_silence` | 7680 | ch. 4, `tizca_pyramide` après le sort | La même résonance, éteinte : le bourdon à peine, le cristal assourdi. Boucle exacte de 40 s |
| `amb_e4_tizca_nuit` | `amb_tizca_nuit` | 7690 | ch. 4, `tizca_nuit` | La ville qui se tait : fontaine au loin, rondes sur les remparts, rares voix, un carillon une fois. 45 s |
| `amb_e4_salle_astropathique` | `amb_salle_astropathique` | 7700 | ch. 5, `vs_salle_astropathique` | Très calme ; derrière une porte épaisse, un chœur d'astropathes à peine audible, accords lents et étouffés. 45 s |
| `amb_e4_loups` | `amb_loups` | 7710 | ch. 5, `loups_vaisseau` | Feux, voix rauques et rires sans mots, une pierre sur une lame, et une fois le skald qui chante (mélopée sans paroles) repris par la meute. 55 s |

### Cinématiques du ch. 4 de l'épisode 1 (`tools/son/generer_cines_ep01.py`, graines 9500 à 9594)

Calés sur la feuille de temps du Level Designer (30/11). Chaque son est porté par l'élément de mise en scène qui le déclenche (clé « son »), sauf `amb_ep04_respiration` (`@ambiance` du nœud).

```
python3 tools/son/generer_cines_ep01.py /tmp/wav_cines
python3 tools/son/encoder_ogg.py /tmp/wav_cines assets/audio
```

| Fichier | Fonction du générateur | Graine | Où il sonne | Ce que c'est |
|---|---|---|---|---|
| `sfx_e1_stormbirds_approche` | `stormbirds_approche` | 9500 | approche, plan stormbirds (0 à 6 s) | Soute du Stormbird : réacteurs, carlingue qui vibre, sangles ; respire sur 3 s avec la coque. 7 s |
| `sfx_e1_breche_souffle` | `breche_souffle` | 9510 | percer_suite, à 1,8 s (éclair blanc) | Souffle qui traverse l'immeuble, masses et gravats qui retombent, poutre qui ploie, jusqu'au carton de 4,0 s. 4 s |
| `sfx_e1_civils_sortent_01`, `sfx_e1_civils_sortent_02`, `sfx_e1_civils_sortent_03` | `civils_sortent` | 9520–9522 | evacuer, à 1,5 ; 2,4 ; 3,3 s | Un groupe qui sort en 4 s : pas pressés sur les gravats, étoffes, souffle court, sans mots |
| `sfx_explosion_lointaine` | `explosion_lointaine` | 9530 | citadelle, à 5,0 s | Explosion de l'autre côté de la ville, sourde, qui roule entre les tours. 6 s |
| `sfx_e1_drapeau_descend` | `drapeau_descend` | 9540 | citadelle (à l'heure), 1,5 à 4,5 s | Poulie qui grince par tirées, drisse, étoffe qui claque puis retombe. 3,3 s |
| `sfx_e1_etendard_monte` | `etendard_monte` | 9550 | citadelle (à l'heure), 4,5 à 7 s | Drisse tirée d'un geste ample, tissu lourd qui se déploie et prend le vent. 2,9 s |
| `sfx_stormbirds_boucle` | `stormbirds_boucle` | 9560 | citadelle, trois Stormbirds en boucle de 20 s | Boucle de 20 s : trois passages, chacun s'approche puis s'éloigne |
| `sfx_hololithe_allume` | `hololithe_allume` | 9570 | hologramme allumé (hololithe_horus, briefing) | Claquement électrique, bourdon qui monte et se stabilise, grésillement. 4 s |
| `sfx_hololithe_eteint` | `hololithe_eteint` | 9580 | hologramme éteint | Bourdon qui tombe et se coupe, dernier clic. 1 s |
| `amb_ep04_respiration` | `amb_respiration` | 9590 | respiration_aube, le plan muet après l'assaut | Oreilles qui sifflent encore (s'éteint sur 7 s), puis le vent, la ville au loin, une sirène qui s'éteint, un oiseau vers 8 s. 30 s |
| `sfx_hololithe_boucle` | `hololithe_boucle` | 9585 | tant qu'un hololithe est allumé (briefing) | Boucle de 6 s : bourdon de 110 Hz qui respire, grésillement de projection ; discret |
| `sfx_hololithe_trace` | `hololithe_trace` | 9587 | briefing, 6e réplique : le trait tiré sur la carte | Sifflement fin qui glisse vers l'aigu, cliquetis de données, note de confirmation. 2 s |
| `sfx_pas_titan` | `pas_titan` | 9596 | Ullanor, plan d'ouverture, à 2,0 et 6,0 s | Pas de Titan lointain : vérins qui gémissent, impact très grave, roulement sur le granit, gravats au pied. 3 s |
| `sfx_e1_ciseau_boucle` | `ciseau_boucle` | 9598 | ch. 5, orvane_soir, zone graver : porté par les particules du ciseau (clé « son ») | Boucle de 12 s : maillet sur le ciseau dans la pierre, un coup toutes les 1,2 s environ, irrégulier, quelques éclats ; plus lourd que le poinçon d'Ilse, discret |

### Musique de cadre de l'épisode 1 et leitmotivs de la saga (`tools/son/generer_musique_ep01.py`, graines 9600 à 9621)

Leitmotivs de la saga, définis dans `tools/son/leitmotivs.py` (demande du GD, 01/12) : **Légion** sol – ré – do – la (tête du thème des Luna Wolves, deux cors à l'unisson, un seul quand il manque un frère), **Horus** ré – la – ré – do# – ré (variante qui doute : do# glisse sur do naturel), **Archive** la – fa – sol – ré (la mémoire et l'archiviste ; harpe ou cordes seules, jamais de cuivre).

| Fichier | Fonction | Graine | Où | Description |
|---|---|---|---|---|
| `mus_menu` | `mus_menu` | 9600 | menu principal | Boucle de 51 s à 56 : pédale ré–la grave aux cordes ; l'archive à la harpe, sa réponse aux cordes une octave plus bas, la Légion une fois à un cor lointain, le chœur qui respire, la harpe qui referme |
| `sfx_carton_chapitre` | `sfx_carton_chapitre` | 9610 | chaque carton de chapitre | La page qu'on tourne : la, fa (les deux premières notes de l'archive) à la harpe sur un ré grave qui s'ouvre et se referme. 4,5 s |
| `mus_ep01_fin` | `mus_ep01_fin` | 9620 | écran de fin « Ce que l'archive a gardé » | Boucle de 55 s à 52 : l'archive aux cordes, la Légion à un seul cor, Horus au cor grave avec sa note qui doute, l'archive à la harpe puis au chœur, le ré à vide qui tient, sans conclusion |

### Épisode 3, Davin (`tools/son/generer_episode03.py`, graines 7400 à 7595)

Les 12 ambiances `e3_*` posées par le Narrative Designer (§5 de `episode-03/mise-en-scene/01-gestes-regards-coupes.md`), deux bruitages d'événement et la musique de l'épisode. Rien d'occulte ; les malades sont des malades (toux, pas qui traînent). Le marais n'a ni insecte ni oiseau. Le vent passe par `adoucir()`.

| Fichier | Fonction | Graine | Où | Description |
|---|---|---|---|---|
| `amb_e3_salle_conseil` | `amb_salle_conseil` | 7400 | conseil_guerre | Boucle de 45 s : grande salle pleine, murmures de géants sans mots, céramite qui bouge, cœur du vaisseau |
| `sfx_e3_salle_se_leve` | `sfx_salle_se_leve` | 7410 | quand Horus se lève et la salle avec lui | Des dizaines d'Astartes qui se dressent : servos, sièges qui raclent, pieds qui se posent. 4,5 s |
| `amb_e3_marais` | `amb_marais` | 7420 | debarquement, malades | Boucle de 50 s : eau stagnante, bulles, clapot, pas dans la vase ; aucun insecte ni oiseau |
| `amb_e3_epave` | `amb_epave` | 7430 | perimetre | Boucle de 50 s : le marais, la coque échouée qui grince, deux appels brefs au vox de la compagnie |
| `amb_e3_epave_assaut` | `amb_epave_assaut` | 7440 | assaut_malades | Boucle de 45 s : bolters à moyenne distance, cris d'hommes lointains sans mots, pas qui traînent dans l'eau |
| `amb_e3_epave_silence` | `amb_epave_silence` | 7450 | chute, horus_porte | Boucle de 30 s : presque rien, l'eau, une goutte, une respiration lente et proche |
| `amb_e3_apothicairion` | `amb_apothicairion` | 7460 | apothicairion_couloir | Boucle de 45 s : pompe médicale lente, signaux doux, goutte-à-goutte, blessés qui murmurent, une toux |
| `amb_e3_temple_scelle` | `amb_temple_scelle` | 7470 | trop_tard | Boucle de 45 s : plaine au crépuscule, pas qui courent, poings sur la porte de pierre, vent grave et discret |
| `amb_e3_temple_torches` | `amb_temple_torches` | 7480 | premiere_nuit, jours, veille_camp | Boucle de 50 s : des milliers de torches au loin, prières basses sans mots, foule qui attend |
| `amb_e3_temple_jour` | `amb_temple_jour` | 7490 | jours (ellipse) | Boucle de 45 s : toiles qui battent, serfs au travail, toux de fièvre, le camp qui vit au loin |
| `amb_e3_temple_aube` | `amb_temple_aube` | 7500 | portes, sortie, regard | Boucle de 40 s : une foule immense qui retient son souffle |
| `amb_e3_temple_aube_silence` | `amb_temple_aube_silence` | 7500 | regard_froid | La même foule, étouffée, comme sous l'eau (filtrée à 380 Hz). 40 s |
| `sfx_e3_clameur` | `sfx_clameur` | 7510 | quand les portes s'ouvrent | Une foule immense qui crie d'une seule voix, sans un mot. 6 s |
| `amb_e3_camp_leve` | `amb_camp_leve` | 7520 | camp_leve | Boucle de 45 s : toiles qu'on plie, torches éteintes dans la boue, navettes qui décollent au loin |
| `mus_e3_torches` | `mus_e3_torches` | 7590 | jours (ch. 4) | Boucle de 40 s : une note basse tenue (la 1), orgue fermé et cordes, qui enfle et retombe ; pas de mélodie |
| `mus_e3_legion_lente` | `mus_e3_legion_lente` | 7592 | les portes du temple | La Légion une seule fois, ralentie de moitié, un cor seul dont la dernière note s'affaisse. 20 s |
| `mus_archive` | `mus_archive` | 7594 | les archives des chapitres | Le motif de l'archive à la harpe puis aux cordes, sur le ré grave. 16 s |
| `mus_archive_coupe` | `mus_archive` (coupé) | 7594 | ch. 5, « Je n'ai rien gardé » | Le même, arrêté net avant la dernière note. 5,4 s |
| `mus_e3_horus_coupe` | `mus_e3_horus_coupe` | 7596 | ch. 5, regard froid (`regard_froid`) | Les deux premières notes d'Horus au cor grave (ré, la), puis le vide : coupé net là où l'octave devait monter (décision GD 02/12). Salle courte, aucune réverbération qui traîne. 2,8 s |

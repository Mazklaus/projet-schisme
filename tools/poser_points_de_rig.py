"""Points de rig des personnages nommés de chaque scène de l'ép. 1 (demande GD 30/11).
Nommés = locuteurs du registre + personnages du registre cités dans la narration (« > »).
Absents = ni figurant/prop/personnage de zone sur ce décor, ni figure avec « de » dans les nœuds
de la scène. Chaque absent reçoit un point dans mises_en_scene[premier nœud].figures."""
import re, json, glob, os, sys
R = sys.argv[1]; ECRIRE = '--ecrire' in sys.argv
reg = json.load(open(f'{R}/data/personnages.json'))['personnages']
alias = json.load(open(f'{R}/data/decors_alias.json'))
def norm(d):
    a = alias.get(d); return a['decor'] if isinstance(a, dict) else d
SLOTS = {  # silhouettes des gabarits retirés : (x pieds, y pieds, hauteur px)
    'orvane_nuit': {'vaskar': (329, 1076, 296)},
    'orvane_rues': [(365, 884, 392), (733, 836, 324)],
    'orvane_soir': [(943, 856, 356), (1273, 800, 276), (1501, 788, 260)],
    'orvane_barricade': [(1538, 900, 472), (1206, 824, 240)],
}
scenes = []
for f in sorted(glob.glob(f'{R}/data/dialogues/ep01/ch0*.dlg')):
    chap = os.path.basename(f)[2:4]; cur = None; noeud = None
    for l in open(f, encoding='utf-8'):
        m = re.match(r'===\s*(\S+)', l)
        if m:
            noeud = m.group(1)
            if cur: cur['noeuds'].append(noeud)
            continue
        m = re.match(r'@decor\s+(\S+)', l)
        if m:
            cur = {'chap': chap, 'decor': m.group(1), 'noeuds': [noeud], 'noms': [], 'jeu': False}
            scenes.append(cur); continue
        if not cur: continue
        if l.startswith('@jeu'): cur['jeu'] = True
        m = re.match(r"([A-ZÉÈÀÂÎÔÛÇ][A-ZÉÈÀÂÎÔÛÇ' \-]+):", l)
        if m and m.group(1).strip().lower() in reg and m.group(1).strip().lower() not in cur['noms']:
            cur['noms'].append(m.group(1).strip().lower())
        if l.startswith('>'):
            for k in reg:
                if re.search(r'\b' + k + r'\b', l.lower()) and k not in cur['noms']:
                    cur['noms'].append(k)
fichiers = {c: f'{R}/data/episodes/ep01/c{c}_jeu.json' for c in ['01', '02', '03', '04', '05']}
jeux = {c: json.load(open(p)) for c, p in fichiers.items()}
modifs = {}
for s in scenes:
    j = jeux[s['chap']]; dec = norm(s['decor'])
    present = set(); joueur = None; depart_y = None
    for zk, z in j.items():
        if isinstance(z, dict) and 'decor' in z and norm(z['decor']) == dec:
            if s['jeu'] and zk in s['noeuds']:
                joueur = z.get('personnage', 'vaskar')
            if z.get('depart'): depart_y = z['depart'][1]
            for v in list((z.get('figurants') or {}).values()) + list((z.get('props') or {}).values()):
                n = v.get('nom') if isinstance(v, dict) else v
                if isinstance(n, str): present.add(n)
    mes = j.setdefault('mises_en_scene', {})
    for n in s['noeuds']:
        for fg in (mes.get(n) or {}).get('figures', []) or []:
            if fg.get('de') is not None: present.add(fg.get('perso'))
    # Un personnage montré en hololithe dans la scène (horus_holo) n'est pas un rig.
    holos = {str(h.get('image', '')).split('_')[0] for n in s['noeuds'] for h in (mes.get(n) or {}).get('hologramme', []) or [] if h.get('image')}
    manquent = [p for p in s['noms'] if p not in present and p != joueur and p not in holos]
    if not manquent: continue
    slots = SLOTS.get(dec, [])
    pris = [tuple(fg['de']) for n in s['noeuds'] for fg in (mes.get(n) or {}).get('figures', []) if fg.get('de')]
    defaut = [(x, depart_y or 940, None) for x in (760, 1160, 560, 1360, 960)]
    libres = [sl for sl in (list(slots) if isinstance(slots, list) else []) + defaut if (sl[0], sl[1]) not in pris]
    m = mes.setdefault(s['noeuds'][0], {})
    figs = m.setdefault('figures', [])
    for p in manquent:
        if isinstance(slots, dict) and p in slots:
            x, y, h = slots[p]
        else:
            x, y, h = libres.pop(0)
        e = {'id': p, 'perso': p, 'de': [x, y], '_point': 'point de rig (GD 30/11), actif à la livraison du rig ; position à caler (LD)'}
        if h: e['_hauteur_gabarit_px'] = h
        figs.append(e)
        modifs.setdefault(s['chap'], []).append((s['noeuds'][0], dec, p, [x, y]))
for c, l in modifs.items():
    for x in l: print(f'c{c}', *x)
if ECRIRE:
    for c in modifs:
        open(fichiers[c], 'w', encoding='utf-8').write(json.dumps(jeux[c], ensure_ascii=False, indent=2) + '\n')

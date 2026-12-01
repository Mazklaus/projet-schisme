#!/usr/bin/env python3
"""Les leitmotivs de la saga (Sound Designer, 01/12, demande du GD) : trois phrases courtes, chacune
d'une mesure ou deux, qui reviendront d'épisode en épisode, déclinées sobrement (un instrument, un
registre, une note qui change), jamais en pastiche.

Chaque motif est une liste de (demi-tons depuis la tonique, durée en noires).

  LEGION   la Légion, les frères : sol – ré – do – la. La quinte qui monte, puis la ligne qui
           redescend sans conclure. C'est la tête du thème des Luna Wolves (mus_ep01_luna_wolves).
           Tonique sol. À deux cors à l'unisson quand les frères sont ensemble ; à un seul quand
           il en manque.
  HORUS    Horus : ré – la – ré – do# – ré. Noble, avec une seule note qui doute : dans sa
           variante HORUS_DOUTE, la sensible ne monte pas, elle glisse sur do naturel et y reste
           (mus_ep01_horus). Tonique ré. Cor grave et chœur.
  ARCHIVE  la mémoire et l'archive, la voix de l'archiviste : la – fa – sol – ré. La ligne
           descend et se pose ; c'est ce qui reste quand les autres se sont tus. Tonique ré
           (ré mineur, la tonalité de la saga). Harpe ou cordes seules, jamais de cuivre.

Ces trois motifs ne se superposent pas : la Légion se dit au présent, Horus au-dessus d'elle,
l'archive après coup.
"""

LEGION = [(0, 2), (7, 2), (5, 2), (2, 2)]
HORUS = [(0, 1), (7, 1), (12, 1.5), (11, 0.5), (12, 4)]
HORUS_DOUTE = [(0, 1), (7, 1), (12, 1.5), (11, 0.5), (10, 4)]
ARCHIVE = [(7, 1.5), (3, 0.5), (5, 2), (0, 4)]


def duree(motif):
    """Durée du motif en noires."""
    return sum(d for _, d in motif)

# Tiny Fury — stratégie (tenue par le directeur de jeu)

> Mis à jour par l'agent `game-director` à chaque tour de la boucle autonome (il joue lui-même via les outils, voir `docs/SOFTWARE_FACTORY.md`). Court : c'est la boussole de la factory, pas une fiche de jeu.

## Cap
Que l'enfant **veuille y rejouer seule** : chaque monde la surprend, elle finit tout sans aide, elle a une raison de revenir (étoiles, déblocages, secrets).

## Piliers et note actuelle (1-5) — tour 8, 2026-12-17
| Pilier | Note | Constat |
|---|---|---|
| Plaisir & sensations | 4 | 12 boss battus par le bot ; manette à confirmer. |
| Variété | 5 | 12 mondes, mécaniques et boss propres (rembobinage de l'Horloge). |
| Accessibilité (6 ans, seule) | 4 | 12/12 au boss, 0 chute ; #151 réglé. |
| Progression | 4 | 12 paliers, anneaux ; intérêt réel à confirmer. |
| Image & son | 4 | Cirque/Musique superbes ; sol du Cirque et fond de l'Horloge en aplat ; #111 (PC) en attente. |
| Stabilité | 4 | 444 tests verts ; Nuages « non atteint » en passage complet du bot de boss. |

## À garder
- Les décors aquarelle et les personnages détourés à contours nets.
- Zéro mot à l'écran (consigne de la famille) : uniquement pictogrammes, chiffres, signes.
- Le principe « la mécanique attend l'enfant » (radeau, liane, marée) : à appliquer partout.
- Tenir droite suffit pour avancer partout (cheminée du Volcan comprise).

## Plan en cours (tour 8, 2026-12-17)
| # | Priorité | Score | Issue |
|---|---|---|---|
| 1 | Nuages non atteint après l'Horloge dans le bot de boss (fuite d'état entre niveaux ?) | 4×2÷2 = 4 | #181 |
| 2 | Horloge : fond peint (monde le moins beau) | 3×3÷2 = 4,5 | #183 |
| 3 | Cirque : sol peint au lieu d'un aplat | 3×3÷2 = 4,5 | #182 |

Pari du tour : aucun nouveau monde ; finir la finition des 2 derniers mondes ajoutés. Mesure au tour 9 : `quality.sh boss` 12/12 et captures Cirque/Horloge sans aplat.

## Idées en attente (pas maintenant)
- Redessiner en style IA les objets encore dessinés en code (liane, radeau, drapeaux, panneaux).
- Test CI « le bot atteint le boss partout » (trop long pour chaque PR ; à envisager en tâche nocturne).

## Historique
- 2026-12-17 : tour 8 → 12/12 au boss, 0 chute ; plan #181-183 (stabilité des enchaînements, finition Cirque et Horloge).
- 2026-12-17 : tour 7 → 11 mondes au boss, sols propres réglés, reste la collision de la Musique (#151).
- 2026-12-16 : tour 6 → J3 clos (PR 139-141, 148) ; nouveau plan ci-dessus.
- 2026-12-16 : tour 5 → audit des 10 mondes, trou de progression trouvé (#135-137).
- 2026-12-12 : musique rétro, boss semblables, étoiles inutiles, rendu insuffisant → carte et étoiles (PR 54), refonte des 5 niveaux (PR 65+), style IA (PR 71-76).
- 2026-12-14 : tour 1 (`docs/playtests/2026-12-14-auto.md`) → PR 84 radeau, 85 liane, 86 signaux des boss, 87 aucun mot, 88 musique synthétisée.
- 2026-12-14 : tour 2 (`docs/playtests/2026-12-14-auto-t2.md`).
- 2026-12-15 : tour 4 (`docs/playtests/2026-12-15-auto-3.md`) → Musique et Poney revus, bulles de la Lune arrondies.
- 2026-12-15 : tour 3 (`docs/playtests/2026-12-15-auto.md`) → cheminée du Volcan à un geyser par étage (#90), raptors hors des radeaux, marée qui attend près des bouées, barre de colère lisible.

# Tiny Fury — stratégie (tenue par le directeur de jeu)

> Mis à jour par l'agent `game-director` à chaque tour de la boucle autonome (il joue lui-même via les outils, voir `docs/SOFTWARE_FACTORY.md`). Court : c'est la boussole de la factory, pas une fiche de jeu.

## Cap
Que l'enfant **veuille y rejouer seule** : chaque monde la surprend, elle finit tout sans aide, elle a une raison de revenir (étoiles, déblocages, secrets).

## Piliers et note actuelle (1-5) — tour 6, 2026-12-16
| Pilier | Note | Constat |
|---|---|---|
| Plaisir & sensations | 4 | 10 boss battus par le bot ; manette à confirmer. |
| Variété | 4 | Mécaniques et boss tous différents, mais le sol est le même partout. |
| Accessibilité (6 ans, seule) | 4 | Boss atteint partout ; chutes Plage x 7330 et Musique (arène). |
| Progression | 4 | 12 paliers jusqu'à 620/698, anneaux d'étoiles sur la carte ; intérêt réel à confirmer. |
| Image & son | 4 | Musique et Lune très beaux ; Jardin en aplats, ciel du Poney vide. |
| Stabilité | 5 | 385 tests verts, bot des boss hebdomadaire. |

## À garder
- Les décors aquarelle et les personnages détourés à contours nets.
- Zéro mot à l'écran (consigne de la famille) : uniquement pictogrammes, chiffres, signes.
- Le principe « la mécanique attend l'enfant » (radeau, liane, marée) : à appliquer partout.
- Tenir droite suffit pour avancer partout (cheminée du Volcan comprise).

## Plan en cours (tour 6, 2026-12-16)
| # | Priorité | Score | Issue |
|---|---|---|---|
| 1 | Plage : la chute à x 7330 survit à 2 tours, changer l'approche (filet/plateforme, pas un réglage) | 4×3÷1 = 12 | #149 |
| 2 | Sol propre à chaque monde (pari audacieux : tuiles de sol par thème) | 4×2÷2 = 4 | #150 |
| 3 | Musique : plus de chute à l'arène du boss (3 chutes au bot) | 3×3÷1 = 9 | #151 |
| 4 | Poney : ciel vide, décor en hauteur | 3×2÷1 = 6 | #152 |
| 5 | Volcan : niveau le plus long, 9 sauts ; ajouter un rythme | 3×2÷2 = 3 | #153 |

Mesure au tour 7 : 0 chute Plage et Musique au bot ; 10 sols différents sur les captures. #111 reste en attente (PC).

## Idées en attente (pas maintenant)
- Redessiner en style IA les objets encore dessinés en code (liane, radeau, drapeaux, panneaux).
- Test CI « le bot atteint le boss partout » (trop long pour chaque PR ; à envisager en tâche nocturne).

## Historique
- 2026-12-16 : tour 6 → J3 clos (PR 139-141, 148) ; nouveau plan ci-dessus.
- 2026-12-16 : tour 5 → audit des 10 mondes, trou de progression trouvé (#135-137).
- 2026-12-12 : musique rétro, boss semblables, étoiles inutiles, rendu insuffisant → carte et étoiles (PR 54), refonte des 5 niveaux (PR 65+), style IA (PR 71-76).
- 2026-12-14 : tour 1 (`docs/playtests/2026-12-14-auto.md`) → PR 84 radeau, 85 liane, 86 signaux des boss, 87 aucun mot, 88 musique synthétisée.
- 2026-12-14 : tour 2 (`docs/playtests/2026-12-14-auto-t2.md`).
- 2026-12-15 : tour 4 (`docs/playtests/2026-12-15-auto-3.md`) → Musique et Poney revus, bulles de la Lune arrondies.
- 2026-12-15 : tour 3 (`docs/playtests/2026-12-15-auto.md`) → cheminée du Volcan à un geyser par étage (#90), raptors hors des radeaux, marée qui attend près des bouées, barre de colère lisible.

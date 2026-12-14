# Tiny Fury — stratégie (tenue par le directeur de jeu)

> Mis à jour par l'agent `game-director` à chaque tour de la boucle autonome (il joue lui-même via les outils, voir `docs/SOFTWARE_FACTORY.md`). Court : c'est la boussole de la factory, pas une fiche de jeu.

## Cap
Que l'enfant **veuille y rejouer seule** : chaque monde la surprend, elle finit tout sans aide, elle a une raison de revenir (étoiles, déblocages, secrets).

## Piliers et note actuelle (1-5) — tour 1, 2026-12-14
| Pilier | Note | Constat |
|---|---|---|
| Plaisir & sensations | 3 | Effets présents partout ; boss sans signal clair de « quand taper ». |
| Variété | 4 | Une mécanique, une palette et un boss par monde ; décors IA distincts. |
| Accessibilité (6 ans, seule) | 2 | Bloquée à la 1re liane (Jungle) et au 1er radeau (Volcan) en tenant droite. Les 3 autres mondes : OK. |
| Progression | 3 | Carte + étoiles (50-68 par monde) ; intérêt jamais vérifié. |
| Image & son | 3 | Décors aquarelle beaux et lisibles ; objets dessinés en code plus plats ; musique en General MIDI (= « rétro »). |
| Stabilité | 4 | 271 tests verts, pas d'erreur de script. |

## À garder
- Les décors aquarelle et les personnages détourés à contours nets : lisibles et beaux.
- Banquise, Plage, Nuages : finissables sans blocage par le bot en ~40 s.

## Plan en cours (tour 1)
| # | Priorité | Score | Issue |
|---|---|---|---|
| 1 | Radeau du Volcan qui attend et retient l'héroïne | 5×3÷1 = 15 | #79 |
| 2 | Liane de la Jungle qui lâche seule vers l'avant | 5×2÷1 = 10 | #80 |
| 3 | Boss : signaux « étourdi / va attaquer » | 4×2÷2 = 4 | #81 |
| 4 | Musique : nouvelle approche (timbre moderne + musique de boss) | 4×2÷3 ≈ 2,7 | #82 |

Mesure à surveiller au tour 2 : le bot atteint le boss dans les 5 mondes (`tools/quality.sh bot`, colonne « fin »). Ce n'est qu'à ce moment-là qu'on pourra juger la suite de la Jungle et du Volcan.

## Idées en attente (pas maintenant)
- Redessiner en style IA les objets encore dessinés en code (liane, radeau, drapeaux, panneaux).
- Test CI « le bot atteint le boss partout » (trop long pour chaque PR ; à envisager en tâche nocturne).

## Historique
- 2026-12-12 : musique rétro, boss semblables, étoiles inutiles, rendu insuffisant → carte et étoiles (PR 54), refonte des 5 niveaux (PR 65+), style IA (PR 71-76).
- 2026-12-14 : tour 1 du directeur (play test auto `docs/playtests/2026-12-14-auto.md`).

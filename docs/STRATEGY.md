# Tiny Fury — stratégie (tenue par le directeur de jeu)

> Mis à jour par l'agent `game-director` à chaque tour de la boucle autonome (il joue lui-même via les outils, voir `docs/SOFTWARE_FACTORY.md`). Court : c'est la boussole de la factory, pas une fiche de jeu.

## Cap
Que l'enfant **veuille y rejouer seule** : chaque monde la surprend, elle finit tout sans aide, elle a une raison de revenir (étoiles, déblocages, secrets).

## Piliers et note actuelle (1-5) — tour 5, 2026-12-16
| Pilier | Note | Constat |
|---|---|---|
| Plaisir & sensations | 4 | Dix boss tous différents, éclats visuels partout. |
| Variété | 5 | Dix mondes, une mécanique signature et un boss original chacun. |
| Accessibilité (6 ans, seule) | 4 | Le bot atteint le boss dans les 10 mondes ; 1 chute au total (Plage, sans gravité). |
| Progression | 2 | Dernière récompense à 120 étoiles sur 698 : rien à gagner après le monde 4. |
| Image & son | 4 | Jardin, Bonbons, Lune ont un décor peint cohérent sur captures ; musique à confirmer à l'oreille. |
| Stabilité | 4 | 377 tests verts. |

## À garder
- Les décors aquarelle et les personnages détourés à contours nets.
- Zéro mot à l'écran (consigne de la famille) : uniquement pictogrammes, chiffres, signes.
- Le principe « la mécanique attend l'enfant » (radeau, liane, marée) : à appliquer partout.
- Tenir droite suffit pour avancer partout (cheminée du Volcan comprise).

## Plan en cours (tour 5, 2026-12-16)
| # | Priorité | Score | Issue |
|---|---|---|---|
| 1 | Récompenses étalées sur 698 étoiles (pari audacieux) | 5×3÷2 = 7,5 | #135 |
| 2 | Carte : anneau d'étoiles, monde complet doré | 3×2÷1 = 6 | #137 |
| 3 | Bot qui bat chaque boss (CI hebdomadaire) | 3×3÷2 = 4,5 | #136 |

Mesure à surveiller au tour 6 : dernier palier de récompense ≥ 85 % du total ; 10 boss battus par le bot. #111 gardé en attente (décors déjà peints sur captures).

## Idées en attente (pas maintenant)
- Redessiner en style IA les objets encore dessinés en code (liane, radeau, drapeaux, panneaux).
- Test CI « le bot atteint le boss partout » (trop long pour chaque PR ; à envisager en tâche nocturne).

## Historique
- 2026-12-16 : tour 5 → audit des 10 mondes, trou de progression trouvé (#135-137).
- 2026-12-12 : musique rétro, boss semblables, étoiles inutiles, rendu insuffisant → carte et étoiles (PR 54), refonte des 5 niveaux (PR 65+), style IA (PR 71-76).
- 2026-12-14 : tour 1 (`docs/playtests/2026-12-14-auto.md`) → PR 84 radeau, 85 liane, 86 signaux des boss, 87 aucun mot, 88 musique synthétisée.
- 2026-12-14 : tour 2 (`docs/playtests/2026-12-14-auto-t2.md`).
- 2026-12-15 : tour 4 (`docs/playtests/2026-12-15-auto-3.md`) → Musique et Poney revus, bulles de la Lune arrondies.
- 2026-12-15 : tour 3 (`docs/playtests/2026-12-15-auto.md`) → cheminée du Volcan à un geyser par étage (#90), raptors hors des radeaux, marée qui attend près des bouées, barre de colère lisible.

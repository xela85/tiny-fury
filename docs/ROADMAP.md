# Tiny Fury — feuille de route (pilotée par le directeur de jeu)

> Source de vérité du « quoi, dans quel ordre, pourquoi ». Tenue par `game-director` à chaque tour. `docs/STRATEGY.md` = bilan du dernier tour ; ce fichier = cap long terme. Court : max ~80 lignes.

## Vision
Une petite fille de 6 ans finit seule chaque monde à la manette, rit, et veut y rejouer. Un livre illustré aquarelle qui bouge : personnages nets, décors peints, musique moderne et fine, zéro mot.

## Piliers (mesurés à chaque tour, voir STRATEGY.md)
Plaisir & sensations · Variété · Accessibilité · Progression · Image & son · Stabilité.

## Critères de qualité (« fini » = tout vrai)
Un monde ou une fonctionnalité est **fini** quand :
1. Le bot atteint le boss (`tools/quality.sh bot`) avec ≤ 1 chute ; tests verts, aucun `SCRIPT ERROR`.
2. Aucun texte à l'écran ; tout est guidé par image ou son.
3. Décor aquarelle + personnages détourés à contours nets (pas d'aplats), même personnage dans toutes les poses.
4. Une mécanique signature et un boss originaux ; pas de game over ; checkpoints généreux.
5. Musique propre au monde ; juice (particules, tweens, sons) sur les actions clés.
6. Tout marche à la manette ; une capture de contrôle dans la galerie CI.

## Jalons
| Jalon | Contenu | Statut |
|---|---|---|
| J1 Contenu | 10 mondes jouables avec boss | fait |
| J2 Cohérence visuelle | Tous les mondes en aquarelle (Jardin, Bonbons, Lune déjà peints sur captures ; raffinement optionnel #111, PC nécessaire) ; objets codés redessinés | presque fait |
| J3 Progression | Étoiles → récompenses visibles qui donnent envie de rejouer. **Trou** : 698 étoiles au total, dernière récompense à 120 (#135) | en cours |
| J4 Finesse | Boss battus par le bot (#136), poses cohérentes, musique variée à l'oreille | à faire |
| J5 Rejouabilité | Étoiles manquantes visibles sur la carte, monde complet doré (#137), secrets | en cours |

## Arbitrage contenu / polish
- Bug bloquant ou test rouge : toujours d'abord.
- Ensuite l'écart le plus visible de qualité (un monde moins beau que les autres) avant tout nouveau contenu.
- Nouveau contenu seulement si les 10 mondes respectent les critères, ou si la progression/rejouabilité (J3, J5) en dépend.
- Un problème qui survit à un tour = changer d'approche, pas de paramètre.
- Tout chantier qui exige le PC de l'utilisatrice (ComfyUI) est groupé et annoncé, jamais bloquant pour le reste.

## Budget (sobriété en tokens)
Fils Sonnet par défaut ; Opus seulement pour nouveau monde/boss ou tour du directeur. ≤ 5 issues par tour, une PR par issue, captures gardées (2-3 par PR visuelle).

## Registre des risques et manques connus
- Récompenses d'étoiles épuisées à 120/698 : 83 % du jeu sans récompense (#135).
- Intérêt réel des étoiles jamais vérifié par l'enfant.
- Boss et musique non jugés à l'oreille/manette : toujours « à confirmer ».
- Poses (étourdie, rugissante) peu marquées sur certains personnages.

## Journal des décisions
- 2026-12-16 : le directeur pilote cette feuille de route ; il ne crée plus seulement des issues de correction, il arbitre les jalons.
- 2026-12-16 : tour 5. Audit : 10/10 mondes au boss (1 chute), 377 tests verts. Décision : J3 (récompenses étalées) avant tout nouveau contenu ; #111 non bloquant.

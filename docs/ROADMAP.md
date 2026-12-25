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
| J1 Contenu | 13 mondes jouables avec boss (Cirque, Horloge, Ménage ajoutés) | fait |
| J2 Cohérence visuelle | Tous les mondes en aquarelle (Jardin, Bonbons, Lune déjà peints sur captures ; raffinement optionnel #111, PC nécessaire) ; objets codés redessinés | presque fait |
| J3 Progression | Étoiles → récompenses visibles qui donnent envie de rejouer. 12 paliers jusqu'à 620/698 (PR 139), anneaux sur la carte (PR 140) | fait (à confirmer par l'enfant) |
| J4 Finesse | 10 boss battus par le bot, hebdo en CI (fait) ; poses cohérentes, musique à l'oreille, sol propre à chaque monde | en cours |
| J5 Rejouabilité | Étoiles manquantes sur la carte, monde doré (fait) ; secrets | en cours |

## Arbitrage contenu / polish
- Bug bloquant ou test rouge : toujours d'abord.
- Ensuite l'écart le plus visible de qualité (un monde moins beau que les autres) avant tout nouveau contenu.
- Nouveau contenu seulement si les 10 mondes respectent les critères, ou si la progression/rejouabilité (J3, J5) en dépend.
- Un problème qui survit à un tour = changer d'approche, pas de paramètre.
- Tout chantier qui exige le PC de l'utilisatrice (ComfyUI) est groupé et annoncé, jamais bloquant pour le reste.

## Budget (sobriété en tokens)
Fils Sonnet par défaut ; Opus seulement pour nouveau monde/boss ou tour du directeur. ≤ 5 issues par tour, une PR par issue, captures gardées (2-3 par PR visuelle).

## Registre des risques et manques connus
- Nuages « non atteint » après l'Horloge dans le passage complet du bot de boss (#181) ; fond de l'Horloge et sol du Cirque en aplat (#182-183).
- Chute de la Plage (x 7330) survit à 2 tours : approche à changer.
- Intérêt réel des étoiles jamais vérifié par l'enfant.
- Boss et musique non jugés à l'oreille/manette : toujours « à confirmer ».
- Poses (étourdie, rugissante) peu marquées sur certains personnages.

## Journal des décisions
- 2026-12-16 : le directeur pilote cette feuille de route ; il ne crée plus seulement des issues de correction, il arbitre les jalons.
- 2026-12-16 : tour 5. Audit : 10/10 mondes au boss (1 chute), 377 tests verts. Décision : J3 (récompenses étalées) avant tout nouveau contenu ; #111 non bloquant.
- 2026-12-16 : tour 6. J3 clos (récompenses étalées). Écart visible = sol identique partout ; la chute de la Plage survit (changer d'approche) ; Musique tombe à l'arène. Piste feuilles de sprites cohérentes (ComfyUI sur Noisette) : en attente, groupée avec #111, non bloquante.
- 2026-12-17 : tour 7. 11/11 mondes au boss, sols propres réglés. Décision : stabilité d'abord, #151 est la seule priorité (cause moteur, TileMapLayer/quadrants) ; pas de nouveau contenu tant qu'elle n'est pas close.
- 2026-12-17 : tour 8. 12/12 au boss, #151 clos. Décision : pas de nouveau monde ; stabilité des enchaînements (#181) puis finition Cirque/Horloge (#182-183).
- 2026-12-22 : tour 9. 12/12 au boss et 12/12 boss battus, 486 tests, 0 chute, aucun aplat visible. Aucun écart réel. Critère d'arrêt atteint côté mesures : prochain tour seulement après un retour de l'enfant ou un nouveau chantier.
- 2026-12-25 : tour 10. 13/13 au boss et boss battus, 501 tests, 0 chute ; Ménage conforme aux critères. Stop rule atteinte : pas de tour 11 sans retour de l'enfant (ou chantier #111 sur le PC).

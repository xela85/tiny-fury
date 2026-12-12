# Boucle d'amélioration continue de la qualité

Objectif : à chaque tour, **mesurer → choisir 2-3 problèmes (meilleur rapport impact/effort) → corriger en PR courte → re-mesurer**.
Critères de la joueuse : rendu peint à trait fin (pas rétro), musique moderne et variée, chaque niveau et chaque boss original, progression motivante, facile et fun à la manette pour une enfant de 6 ans.

## Outils
- `tools/quality.sh bot [monde]` : un bot « enfant » (court à droite, saute aux murs, trous, pièges, ennemis) joue chaque monde sans interface (`tools/bot_run.gd`). Sortie : `build/quality/bot.md` (durée, chutes, coups, sauts, étoiles, endroits où il reste bloqué ou tombe).
- `tools/quality.sh shots` : une capture par monde (début + milieu) dans `build/quality/shots/` (à regarder avec Read).
- `tools/quality.sh all` : les deux.
- Les tests (`tools/test.sh`) restent la porte de fusion ; les boss ont leurs propres tests (`test_boss_mechanics.gd`).

## Lire les mesures
- **Chutes** au même x plusieurs fois = trou ou saut trop dur *ou* limite du bot : vérifier à la main avant de corriger (le bot ne sait pas utiliser les nuages rebondissants ni les geysers).
- **Coups** > 0 sur un parcours simple = piège injuste ou mal signalé.
- **Durée** cible : 1,5-3 min par monde pour un enfant ; le bot, lui, va 2-3 × plus vite.
- **Étoiles** : au moins ~30 ramassables par monde (progression de la carte).

## Checklist de revue (captures)
1. Lisibilité : héroïne, ennemis et pièges se distinguent du décor ? Le trou est-il visible ?
2. Style : trait fin, aquarelle, pas de bloc de couleur plate ni d'aspect rétro ?
3. Originalité : le monde et son boss ont-ils chacun leur silhouette, palette, mécanique ?
4. Retour : chaque action (saut, coup, étoile, victoire) a particules / son / secousse ?
5. Manette : tout se fait avec stick + A/B/X, aucune précision au pixel ?

## Ne se juge qu'à l'écoute ou à la manette
Musique (moderne, variée, pas répétitive), sensation des sauts, fun des boss, confort des délais : à faire valider par la joueuse ; les rapports de tour le signalent.

## Journal des tours
Un tour = une ligne ici (date, mesure, problèmes choisis, PR, résultat).

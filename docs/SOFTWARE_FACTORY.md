# Software factory multi-agents

Le jeu est fabriqué par une équipe d'agents Claude spécialisés, coordonnés par une session Claude courte par issue. Tout passe par GitHub : issues, branches, pull requests, CI.

## Les rôles

| Agent | Fichier | Rôle |
|---|---|---|
| Session d'issue | (session Claude dédiée) | Prend une issue, la code, ouvre la PR, fusionne quand la CI est verte |
| Directeur de jeu | `.claude/agents/game-director.md` | Joue le jeu par outils à chaque tour, priorités dans `docs/STRATEGY.md`, issues par rôle |
| Game designer | `.claude/agents/game-designer.md` | Transforme les idées et retours en issues précises |
| Dev gameplay | `.claude/agents/gameplay-dev.md` | Héroïne, ennemis, pouvoirs, niveaux, tests |
| Dev effets & sons | `.claude/agents/fx-audio-dev.md` | Explosions, confettis, secousses, sons et musiques générés |
| Artiste | `.claude/agents/artist.md` | Sprites et décors en SVG dessinés à la main |
| Testeur | `.claude/agents/qa-tester.md` | Tests auto, captures d'écran, difficulté, export Windows |
| Relecteur | `.claude/agents/reviewer.md` | Relit les PR à risque et donne un verdict avant fusion |

## Le cycle d'une issue (mode économe, par défaut)

Une issue = **une session Claude courte**, ouverte pour cette issue seulement, puis fermée. Pas de long fil orchestrateur qui grossit à chaque vague : c'est ce qui a coûté le plus cher au jalon M1.

```
idée / retour de jeu
   └─> game-designer : issue courte et autosuffisante + label role:*
         └─> session dédiée à l'issue : la session code elle-même
               (branche <n°>-<slug>, code + tests, tools/test.sh)
                     └─> PR « Closes #n »
                           └─> CI GitHub (import Godot + tests + captures)
                                 ├─ PR à risque → reviewer (Haiku), une passe
                                 └─ CI verte → fusion (squash), fin de session
```

## Boucle autonome d'amélioration (directeur de jeu)
Aucun retour humain n'est nécessaire : le directeur de jeu fait lui-même le play test.
1. **Tour du directeur** : une session courte, consigne « Lance un tour du directeur de jeu ». Il joue le jeu par outils (`tools/test.sh`, `tools/quality.sh bot` et `shots`, `tools/level_stats.gd`), regarde les captures, consigne ses observations dans `docs/playtests/AAAA-MM-JJ-auto.md`, met à jour `docs/STRATEGY.md` et crée au plus 5 issues (labels `role:*`, `type:*`, `from:director`). Il fusionne sa PR de docs.
2. **Exécution** : chaque issue suit le cycle ci-dessous, une à la fois, dans l'ordre des priorités. Les gros sujets passent d'abord par le game designer (`role:design`).
3. **Tour suivant** quand toutes les issues `from:director` du tour sont fermées. Un problème qui survit à un tour change d'approche, pas seulement de réglages.
4. **Arrêt** : le directeur propose d'arrêter la boucle quand tous les piliers sont à 4/5 ou plus.

Retours humains (facultatifs, prioritaires quand ils existent) : issue avec le modèle « Retour de play test » (label `playtest`) ou fichier `docs/playtests/AAAA-MM-JJ.md` copié de `MODELE.md`.

Modèle : `opus` pour le tour du directeur (une passe par tour, c'est là qu'un bon jugement évite le plus de travail inutile), `sonnet` pour les issues.

## Règles d'économie de tokens
- **Pas de sous-agent par défaut.** La session de l'issue fait le travail elle-même : un sous-agent repart de zéro et relit tout. On lance un sous-agent de rôle seulement pour un travail spécialisé et isolé (ex. un lot de SVG), avec le modèle prévu dans son fichier (`model: sonnet`, relecteur `model: haiku`).
- **Un agent à la fois.** Au plus 2 en parallèle, et seulement sur des fichiers disjoints. Plus de vague de 3 agents + relecteur.
- **Brief court** (≤ 10 lignes) : numéro d'issue, branche, fichiers à toucher, commande de test. L'issue contient le reste ; ne pas recopier `CLAUDE.md` ni la fiche de jeu.
- **Relecture légère.** Le relecteur ne passe que sur une PR à risque : plus de ~300 lignes, ou qui touche `scripts/player/`, `scripts/autoload/`, `project.godot` ou la CI. Il lit le diff, ne relance pas les tests. Sinon la CI verte suffit pour fusionner.
- **La CI vérifie, pas l'agent.** En local, un seul `tools/test.sh` (sortie filtrée : échecs + résumé) avant le push. Ne pas relancer la suite complète pour revérifier ; attendre la CI via l'abonnement aux événements de la PR, sans boucle d'attente.
- **Captures avec parcimonie.** Seulement si l'issue est visuelle : 2-3 images max, lues une fois. Pour le reste, les captures de la CI suffisent : chaque PR reçoit automatiquement un commentaire avec les captures du jeu (titre, carte, un niveau par monde), et le README affiche celles de `main`. Un nouveau monde ou écran doit être ajouté à `tools/gallery.sh`.
- **Lire peu.** `Grep` avant `Read`, lire les fichiers touchés et leurs appelants directs, jamais de logs complets.
- **Rapports courts** : 5 lignes (quoi, comment tester à la manette, reste à faire).
- **Choisir le bon modèle pour la session** : Sonnet suffit pour la plupart des issues ; garder Opus pour un problème difficile (boss, physique délicate, bug introuvable).

## Règles de travail
- **Dépendances** : une issue bloquée par une autre l'indique dans son corps (`Dépend de #n`) ; on ne la lance qu'après la fusion de la dépendance.
- **Petites PR** : une issue = une PR, idéalement moins de 400 lignes.
- **Qualité** : pas de fusion sans CI verte (plus le verdict `APPROVE` du relecteur pour une PR à risque).
- **Jalons** : chaque jalon (milestone GitHub) se termine par une passe du testeur et un exécutable Windows téléchargeable depuis la release GitHub `latest` (republiée par la CI à chaque push sur `main`).

## Labels
- Rôle : `role:design`, `role:gameplay`, `role:fx-audio`, `role:art`, `role:qa`
- Type : `type:feature`, `type:bug`, `type:polish`
- État : `status:blocked` (attend une autre issue)
- Play test : `playtest` (retour brut à analyser), `from:director` (issue créée par le directeur de jeu)

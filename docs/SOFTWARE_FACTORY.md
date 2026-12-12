# Software factory multi-agents

Le jeu est fabriqué par une équipe d'agents Claude spécialisés, coordonnés par un agent **orchestrateur** (la session Claude principale). Tout passe par GitHub : issues, branches, pull requests, CI.

## Les rôles

| Agent | Fichier | Rôle |
|---|---|---|
| Orchestrateur | (session principale) | Choisit les issues, lance les agents en parallèle, fusionne les PR |
| Game designer | `.claude/agents/game-designer.md` | Transforme les idées et retours en issues précises |
| Dev gameplay | `.claude/agents/gameplay-dev.md` | Héroïne, ennemis, pouvoirs, niveaux, tests |
| Dev effets & sons | `.claude/agents/fx-audio-dev.md` | Explosions, confettis, secousses, sons et musiques générés |
| Artiste | `.claude/agents/artist.md` | Sprites et décors en SVG dessinés à la main |
| Testeur | `.claude/agents/qa-tester.md` | Tests auto, captures d'écran, difficulté, export Windows |
| Relecteur | `.claude/agents/reviewer.md` | Relit chaque PR et donne un verdict avant fusion |

## Le cycle d'une issue

```
idée / retour de jeu
   └─> game-designer : issue avec critères d'acceptation + label role:*
         └─> orchestrateur : lance l'agent du rôle dans un worktree git isolé
               └─> agent : branche <n°>-<slug>, code + tests, commit
                     └─> orchestrateur : push + PR « Closes #n »
                           └─> CI GitHub (import Godot + tests)
                                 └─> reviewer : APPROVE ou CHANGES_REQUESTED
                                       ├─ changes → l'agent corrige, on reboucle
                                       └─ approve + CI verte → fusion (squash)
```

## Règles d'orchestration
- **Parallélisme** : jusqu'à 3 agents à la fois, sur des issues qui ne touchent pas les mêmes fichiers. Chaque agent travaille dans son propre worktree (`isolation: worktree`).
- **Dépendances** : une issue bloquée par une autre l'indique dans son corps (`Dépend de #n`) ; l'orchestrateur ne la lance qu'après la fusion de la dépendance.
- **Petites PR** : une issue = une PR, idéalement moins de 400 lignes.
- **Qualité** : pas de fusion sans CI verte et verdict `APPROVE` du relecteur.
- **Jalons** : chaque jalon (milestone GitHub) se termine par une passe du testeur et un exécutable Windows téléchargeable depuis les artefacts de la CI.

## Labels
- Rôle : `role:design`, `role:gameplay`, `role:fx-audio`, `role:art`, `role:qa`
- Type : `type:feature`, `type:bug`, `type:polish`
- État : `status:blocked` (attend une autre issue)

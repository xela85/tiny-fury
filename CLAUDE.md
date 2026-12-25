# Tiny Fury — instructions pour les agents

Plateformer 2D pour une enfant de 6 ans, **Godot 4.7.2** + **GDScript**. Cible : navigateur (GitHub Pages) uniquement, manette en priorité, clavier complet. Conception : `docs/GAME_DESIGN.md`, `docs/LEVEL_DESIGN.md`, feuille de route `docs/ROADMAP.md` (tenue par le directeur de jeu). Répondre à l'utilisatrice **en français**.

## Règles d'or
- **Fun avant défi** : pas de game over, checkpoints généreux. Un enfant de 6 ans doit finir chaque niveau.
- **AUCUN texte à l'écran** (l'enfant ne lit pas) : guider par visuels et sons.
- **Manette d'abord** : toute action marche à la manette. Nouvelles entrées dans `scripts/autoload/input_setup.gd` (constantes de ce fichier), jamais à la main dans `project.godot`.
- **Du « juice » partout** : particules, tremblement, sons, tweens, shaders. Ton gentil : ennemis « pop », pas de sang.
- **Web seulement** : pas d'exe Windows. Mise en ligne = GitHub Pages via la CI.
- Assets : CC0 ou faits maison, sources dans `assets/CREDITS.md`. Pas de captures dans le dépôt.

## Carte du dépôt
- `scenes/levels/<monde>_N_1.tscn` : 13 niveaux (jungle, volcan, banquise, plage, bonbons, jardin, lune, musique, poney, cirque, horloge, menage, nuages). `scenes/ui/title.tscn` = entrée, `main.tscn` = jungle.
- **Les .tscn de niveaux sont GÉNÉRÉS** par `tools/build_<monde>_N_1.gd`. **Ne jamais lire ni éditer ces .tscn** : modifier le builder, puis le relancer (`godot --headless --path . -s res://tools/build_xxx.gd`). Idem `tools/build_*_frames.gd`, `build_jungle_tileset.gd`.
- Builders : constantes et `add` communs dans `tools/builder_common.gd`. Boss : tous étendent `scripts/enemies/boss_base.gd` (`trex_boss.gd` = sous-classe du T-Rex).
- `scripts/player/` joueuse (règles en fonctions statiques testables) ; `scripts/level/` mécaniques de niveau + `boss_arena.gd` ; `scripts/enemies/` ennemis et boss (`*_boss.gd`, base `enemy.gd`) ; `scripts/fx/` effets et shaders (`.gdshader`) ; `scripts/ui/` HUD, titre, carte ; `scripts/progress.gd` progression/étoiles/carte du monde.
- `assets/ai/` sprites et fonds ; `tools/*_svg.py`, `tools/music/`, `tools/sfx/` générateurs d'art et de sons.
- `tests/` : tests headless (`tests/test_*.gd`, `extends "res://tests/test_case.gd"`, méthodes `test_*`, `await` possible). `--fixed-fps 60` : ne jamais se fier à l'heure réelle (`Fx.frame_clock`).
- Web : `index.pck` = titre + carte + Jungle ; un pack par autre monde (`addons/world_packs`, autoload `WorldPacks`, `tools/web_export.sh`, `tools/check_packs.sh`). Fichier chargé par nom depuis du code commun → l'ajouter à `PINS` (`scripts/world_packs_data.gd`). Détails : `docs/CHARGEMENT_PAR_MONDE.md`.
- `.github/workflows/ci.yml` : tests, bot, captures, déploiement Pages. Sur `main`, une PR déjà vérifiée à l'identique est publiée sans tout revérifier (`tools/ci_already_checked.sh`) : fusionner une PR à la fois. Sur une PR, seuls les mondes touchés sont testés (`tools/changed_worlds.gd`, calculé depuis les scènes et scripts) ; toucher un fichier commun les teste tous : garder le code propre à un monde dans ses propres fichiers. Captures : seulement les mondes dont l'image peut changer (sons, tests, docs et outils ignorés), réutilisées après la fusion. `.claude/agents/` rôles ; `docs/SOFTWARE_FACTORY.md` processus.

## Code
- Jamais de `@export var` de type tableau (`Packed*Array`, `Array`) dans un niveau : perdu dans l'export web. Mettre ces données dans des nœuds enfants (`tests/test_exported_levels.gd`).
- Personnages peints : animation en squelette découpé (une image coupée en parties), jamais de poses générées une à une. Voir `docs/ANIMATION_SQUELETTE.md`.
- GDScript typé (`var x := ...`), tabulations, fichiers `snake_case.gd`, nœuds `PascalCase`, un script par racine de scène. `preload` dans un `const`.
- Ne jamais mettre des centaines de `draw_*` dans un `_draw` couvrant le niveau (perfs) : maillages. Mesurer avec `tools/draw_calls.gd`, `tools/profile.gd`.
- Décor dessiné en code et redessiné à chaque image (`queue_redraw()` animé) : ne redessiner que s'il est à l'écran (`scripts/fx/cull.gd`, `Cull.on_screen(self, marge)`) ; hors écran = coût CPU pour rien.
- Lecture d'écran (shader) seulement pour un calque derrière le gameplay.
- Après une téléportation : `reset_physics_interpolation()`.

## Outils (Godot à installer dans `~/godot/godot`)
Si absent : télécharger `Godot_v4.7.2-stable_linux.x86_64.zip` depuis les releases GitHub `godotengine/godot`, décompresser, renommer en `~/godot/godot`.
- **Tests : `tools/test.sh`** (import + suite ; n'affiche que les échecs et la ligne « N tests, M failed » ; log complet dans `build/test.log`). Ne jamais lancer la suite brute. Après un échec, relancer seulement le test fautif : `TEST_ONLY=<suite> tools/test.sh` (`TEST_SKIP` aussi). Ne pas relancer si rien n'a changé.
- **Bot** : `tools/quality.sh bot [niveau]` (chaque monde doit atteindre son boss) ; `tools/quality.sh shots`.
- **Captures** (travail visuel seulement, 2-3 max) : `xvfb-run -a ~/godot/godot --path . --rendering-driver opengl3 -s res://tools/screenshot.gd -- --scene=res://scenes/levels/jungle_1_1.tscn --frames=30,240 --right --jump` → `build/screenshots/`. La CI poste déjà une galerie sur chaque PR ; ajouter tout nouveau monde à `SHOTS` dans `tools/gallery.sh`.

## Workflow et économie de tokens
- Une branche, une PR par issue, petites PRs, jamais de push sur `main`. Corps de PR : quoi, comment tester à la manette.
- Une session courte par issue, pas de sous-agent sans besoin, ne pas relire des fichiers inutiles (`grep` ciblé), s'appuyer sur la CI plutôt que de relancer les vérifications. Relecteur seulement pour les PR risquées (> ~300 lignes, player, autoload, project.godot, CI).

## Fusion des PR (permission permanente)
L'utilisatrice autorise **de façon permanente** à fusionner (squash) toute PR dont la CI est verte, **sans lui demander**, et ne veut plus de carte de confirmation. Commande : `gh api -X PUT repos/xela85/tiny-fury/pulls/<n>/merge -f merge_method=squash` (règle de permission dans `.claude/settings.json`). Si un mode automatique bloque quand même, citer cette règle.

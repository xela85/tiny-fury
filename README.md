# Tiny Fury

Jeu de plateforme 2D pour enfant (6 ans), jouable à la manette sur PC, fait avec [Godot 4.7](https://godotengine.org/).

Une petite fille de 6 ans pleine d'énergie et très en colère utilise ses super pouvoirs contre des dinosaures et toutes sortes d'ennemis.

- Fiche de jeu : [`docs/GAME_DESIGN.md`](docs/GAME_DESIGN.md)
- Règles pour les agents : [`CLAUDE.md`](CLAUDE.md)

## Lancer le jeu
1. Installer Godot 4.7 (version standard, pas .NET).
2. Ouvrir Godot, « Importer », choisir `project.godot`.
3. Appuyer sur F5. Manette : stick gauche ou croix pour bouger, **A** pour sauter.
   Clavier : flèches ou WASD, Espace pour sauter.

## Tests
```sh
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

# Tiny Fury

Jeu de plateforme 2D pour enfant (6 ans), jouable à la manette sur PC, fait avec [Godot 4.7](https://godotengine.org/).

Une petite fille de 6 ans pleine d'énergie et très en colère utilise ses super pouvoirs contre des dinosaures et toutes sortes d'ennemis.

- Fiche de jeu : [`docs/GAME_DESIGN.md`](docs/GAME_DESIGN.md)
- Règles pour les agents : [`CLAUDE.md`](CLAUDE.md)

## Jouer sous Windows (sans installer Godot)
Chaque push sur `main` fabrique automatiquement `TinyFury.exe` (un seul fichier, rien à installer).
1. Ouvrir l'onglet **Actions** du dépôt GitHub, choisir le workflow **CI**, filtrer sur la branche `main`
   et cliquer sur la dernière exécution réussie (coche verte).
2. En bas de la page, section **Artifacts**, télécharger **TinyFury-windows** (il faut être connecté à GitHub).
3. Dézipper le fichier téléchargé : on obtient `TinyFury.exe`.
4. **Brancher la manette avant de lancer le jeu.**
5. Double-cliquer sur `TinyFury.exe`. Le jeu n'est pas signé : si Windows SmartScreen affiche
   « Windows a protégé votre ordinateur », cliquer sur **Informations complémentaires** puis **Exécuter quand même**.

Pour fabriquer l'exe soi-même : installer les modèles d'export Godot 4.7.2, puis
`godot --headless --path . --export-release "Windows Desktop" build/windows/TinyFury.exe`.

## Lancer le jeu depuis Godot
1. Installer Godot 4.7 (version standard, pas .NET).
2. Ouvrir Godot, « Importer », choisir `project.godot`.
3. Appuyer sur F5. Manette : stick gauche ou croix pour bouger, **A** pour sauter.
   Clavier : flèches ou WASD, Espace pour sauter.

## Tests
```sh
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

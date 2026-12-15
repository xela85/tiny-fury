# Tiny Fury

Jeu de plateforme 2D pour enfant (6 ans), jouable à la manette sur PC, fait avec [Godot 4.7](https://godotengine.org/).

Une petite fille de 6 ans pleine d'énergie et très en colère utilise ses super pouvoirs contre des dinosaures et toutes sortes d'ennemis.

- Fiche de jeu : [`docs/GAME_DESIGN.md`](docs/GAME_DESIGN.md)
- Règles pour les agents : [`CLAUDE.md`](CLAUDE.md)

## Captures du jeu
Mises à jour automatiquement à chaque fusion sur `main` (CI, `tools/gallery.sh`, images sur la branche `screenshots`).
Chaque PR reçoit aussi un commentaire avec ses propres captures.

| | |
|---|---|
| <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/01_titre.jpg?raw=true" width="400" alt="Titre"> | <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/02_carte.jpg?raw=true" width="400" alt="Carte du monde"> |
| <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/03_jungle.jpg?raw=true" width="400" alt="Jungle"> | <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/04_volcan.jpg?raw=true" width="400" alt="Volcan"> |
| <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/05_banquise.jpg?raw=true" width="400" alt="Banquise"> | <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/06_plage.jpg?raw=true" width="400" alt="Plage"> |
| <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/07_jardin.jpg?raw=true" width="400" alt="Jardin géant"> | <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/08_bonbons.jpg?raw=true" width="400" alt="Pays des Bonbons"> |
| <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/09_lune.jpg?raw=true" width="400" alt="Lune"> | <img src="https://github.com/xela85/tiny-fury/blob/screenshots/main/10_nuages.jpg?raw=true" width="400" alt="Nuages"> |

## Jouer sous Windows (sans installer Godot)
Chaque push sur `main` fabrique automatiquement `TinyFury.exe` (un seul fichier, rien à installer).
1. Télécharger la dernière version (il faut être connecté à GitHub, le dépôt est privé) :
   **https://github.com/xela85/tiny-fury/releases/latest/download/TinyFury.exe**
   (ou page [Releases](https://github.com/xela85/tiny-fury/releases/latest)). Seule la dernière version est gardée.
2. **Brancher la manette avant de lancer le jeu.**
3. Double-cliquer sur `TinyFury.exe`. Le jeu n'est pas signé : si Windows SmartScreen affiche
   « Windows a protégé votre ordinateur », cliquer sur **Informations complémentaires** puis **Exécuter quand même**.

Pour fabriquer l'exe soi-même : installer les modèles d'export Godot 4.7.2, puis
`godot --headless --path . --export-release "Windows Desktop" build/windows/TinyFury.exe`.

## Jouer dans le navigateur (clavier ou manette)
**https://xela85.github.io/tiny-fury/** (mis à jour à chaque push sur `main`, job `pages`).

Le job CI `web-export` fabrique la version navigateur (export Web sans threads, rendu compatibilité) :
`TinyFury-web.zip` est joint à la release « latest » ; l'artefact `TinyFury-web-split` est la même version
découpée en fichiers de moins de 30 Mo (`tools/web_split.py`) pour les hébergeurs qui limitent la taille.
Clavier : flèches ou ZQSD pour bouger, Espace pour sauter, J (ou Maj) pour le pouvoir, Entrée pour valider,
Échap pour la pause. Les panneaux montrent les touches du clavier dès qu'on joue au clavier.
Pour tester en local : `python3 -m http.server -d build/web` puis ouvrir http://localhost:8000.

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

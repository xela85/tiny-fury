# Animation des personnages en squelette découpé

**Approche retenue (16/12/2026) pour tous les personnages peints : une seule image par personnage, découpée en parties qui pivotent autour de leurs articulations.**

## Pourquoi
On a essayé de générer chaque pose avec un modèle d'image (FLUX.2 klein en local : feuilles 2×2, puis une retouche par image). Le personnage change d'une image à l'autre (tête, côté, cape, couleurs), les cycles ne bouclent pas et il faut tout relire à la main. Avec le squelette, le dessin ne change jamais : seul le mouvement change, et on le règle en quelques secondes. Ne pas revenir aux poses générées.

## Comment
- L'héroïne : `scripts/player/heroine_rig.gd` (déjà dans le jeu), découpe `tools/cut_heroine_rig.py`.
- Les ennemis : `tools/enemy_rigs.json` décrit, pour chaque image, le polygone du corps et ceux des parties : `[nom, rôle, phase, "back"|"front", articulation, polygone]`, en pixels de l'image d'origine. Rôles : `head`, `leg`, `arm`, `tail`, `wing`, `claw`, `trunk`, `ear`, `crown`.
- `python tools/preview_enemy_rigs.py build/rig [nom ...]` découpe les parties (`build/rig/parts/`) et produit les GIF marche, saut et attaque. Il faut Pillow, numpy et OpenCV (le Python de ComfyUI les a).

## Règles de mouvement
- Saut et attaque : **beaucoup d'élan**. Longue anticipation (tassement ou recul), geste très rapide, écrasement à l'impact, petit rebond. Les temps sont inégaux (`track` dans le script), pas une sinusoïde.
- L'élan vient surtout du personnage entier (position, écrasement, inclinaison). Les bras tournent peu : plus ils tournent, plus le raccord sous le bras se voit.
- Une partie « front » laisse un trou dans le corps : il est rempli avec la couleur voisine. Garder le polygone du corps au plus juste.
- Un personnage qui vole n'a pas de saut.

## Ennemis créés en code
- `scripts/fx/painted.gd` crée le sprite et son squelette pour les personnages sans scène (hamster, boss Bonbons, Jardin, Lune, Musique, Poney). La soucoupe reste une image entière qui penche.

## Dans le jeu
- `python tools/export_enemy_rigs.py` écrit les parties (`assets/ai/<nom>/rig/`) et `scripts/enemies/rig_data.gd`. Le relancer après toute retouche de `tools/enemy_rigs.json`.
- `scripts/fx/enemy_rig.gd` (créé par `sprite_juice.gd`) dessine marche, attente, saut (quand l'ennemi quitte le sol) et attaque (cri, aboiement, flexion). Les poses sonné, câlin, pleurs et aplati restent des images peintes.
- Les mêmes mouvements sont dans l'aperçu Python : changer les deux ensemble.
- `tools/rig_fill/<nom>.png` : le personnage repeint sans ses bras (ou trompe, ou pattes avant) par FLUX.2 klein en local, pour boucher proprement le corps sous ces parties.

`assets/ai/krakoukass/rig_source.png` remplace, pour la découpe, l'image du jeu qui avait perdu le corps blanc au détourage (générée en local avec FLUX.2 klein 4B, Apache 2.0, à partir de `fly_1.png`).

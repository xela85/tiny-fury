# Tiny Fury : images générées par IA (jungle)

Générées en local sur une RTX 4070 avec ComfyUI v0.48.0 (portable Windows), sans service en ligne.

## Contenu
- `heroine/` : idle (370×523, pieds sur la ligne du bas). `heroine/rig/` : la même image découpée en morceaux (cape, jambes, corps, tête ; trous derrière comblés par inpainting OpenCV) pour l'animation découpée de `scripts/player/heroine_rig.gd`. `heroine/rig_side/` : l'ancienne image de course (profil) découpée de la même façon (cape, jambes, bras, corps, tête ; `tools/cut_heroine_rig.py` + `tools/heroine_rig_side.json`) pour la course, le saut et la chute.
- `raptor/` : idle, walk, hit. PNG transparents de 373×392, tourné vers la gauche, même échelle partout (idle = 384 px).
- `background/` : jungle_far.jpg, jungle_mid.jpg (2084×960, raccordés pour boucler à l'horizontale) et jungle_near.png (premier plan transparent, bas de l'écran).
- Volcan : `sausage_dog/` (walk, bark, squashed), `pterodactyl/` (fly, squashed), `ankylosaure/` (idle, walk, roar, dizzy, hug), tous tournés vers la gauche ; `background/volcan_far.jpg`, `volcan_mid.png` (ciel fondu en transparence pour laisser voir le couchant) et `volcan_near.png`. Les poses « squashed » sont l'image de base écrasée par script.
- Banquise : `glacier/` (mammouth : idle, walk, roar, dizzy, hug) ; `background/banquise_far.jpg`, `banquise_mid.png`, `banquise_near.png`.
- Plage : `crab/`, `bodybuilder/`, `bodybuilder_boss/` ; `background/plage_far.jpg`, `plage_mid.png`.
- Nuages : `krakoukass/`, `nuagosaure/` ; `background/nuages_far.jpg`, `nuages_mid.png`, `nuages_near.png`.
- Boss hors des mondes : `trex/` (jungle) et `crab_king/`.

## Chaîne de production
1. SDXL base 1.0 : texte vers image, 30 étapes, dpmpp_2m karras, CFG 6 à 6,5, graines fixes.
2. IP-Adapter Plus SDXL (ViT-H) : garde le même personnage d'une image à l'autre (poids 0,45 à 0,65).
3. ControlNet OpenPose SDXL (xinsir) : impose les poses à partir de squelettes dessinés par script.
4. BiRefNet (variante toonout, via ComfyUI-RMBG) : détourage, puis nettoyage des zones pâles qui touchent le bord.
5. Visage de la pose scream : régénération ciblée de la tête (inpainting) quand il fallait.

## Modèles et licences
| Modèle | Source | Licence |
|---|---|---|
| SDXL base 1.0 | huggingface.co/stabilityai/stable-diffusion-xl-base-1.0 | CreativeML Open RAIL++-M |
| IP-Adapter Plus SDXL ViT-H + CLIP-ViT-H-14 | huggingface.co/h94/IP-Adapter | Apache 2.0 (encodeur d'image : MIT, LAION) |
| ControlNet OpenPose SDXL | huggingface.co/xinsir/controlnet-openpose-sdxl-1.0 | Apache 2.0 |
| BiRefNet | github.com/ZhengPeng7/BiRefNet via github.com/1038lab/ComfyUI-RMBG | MIT (modèle) / GPL-3.0 (nœud ComfyUI, non distribué ici) |
| ComfyUI, ComfyUI_IPAdapter_plus | github.com/comfyanonymous/ComfyUI, github.com/cubiq/ComfyUI_IPAdapter_plus | GPL-3.0 (outils, non distribués ici) |

Seules les images générées sont dans le dépôt, aucun modèle ni outil.

*/rig/ : parties découpées des images ci-dessus (tools/export_enemy_rigs.py) ; tools/rig_fill/ : retouches locales avec FLUX.2 klein 4B pour boucher le corps.
krakoukass/rig_source.png : retouche locale de fly_1.png avec FLUX.2 klein 4B (huggingface.co/black-forest-labs/FLUX.2-klein-4b-fp8, Apache 2.0).
hamster/, baby_glouton/, taupinosaure/, saucer/, maestro/, diplo/ : images générées en local avec FLUX.2 klein 4B (huggingface.co/black-forest-labs/FLUX.2-klein-4b-fp8, Apache 2.0), détourées par script.
props/ (décors) et assets/sprites/tiles/{bonbons,jardin,lune,musique,poney}/painted/ (fonds) : générés en local avec FLUX.2 klein 4B (Apache 2.0), détourés et raccordés par script. Ne pas relancer les anciens générateurs de ces fonds (tools/paint/), ils les écraseraient.
Cirque : seal/, triclown/, props/{tent,drum,bunch,popcorn,hoop,barrel,carriage}.png et assets/sprites/tiles/cirque/painted/bg_*.png, générés en local avec FLUX.2 klein 4B (Apache 2.0).
penguin/, gummy/, ladybug/, alien/, frog/, goose/, monkey/, sheep/, owl/, bee/, bat/, songbird/, spiky/ : générés en local avec FLUX.2 klein 4B (Apache 2.0), détourés et découpés en squelette.
- `objets/fruit_*.png` (banane, ananas, pastèque du combat du T-Rex) : dessinés en SVG pour Tiny Fury par `tools/jungle/fruits.mjs`, CC0.
- `glacier/race/*.png` (luge, sapin, bonhomme de neige et drapeau de la course du Yéti) : dessinés en SVG pour Tiny Fury par `tools/banquise/sled_race.mjs`, CC0.

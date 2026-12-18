> **Désactivé** : le jeu web charge de nouveau tout au démarrage (un seul index.pck, tous les mondes) : les gels et échecs de téléchargement sur téléphone coûtaient plus que les ~70 Mo. L'export de base garde tous les fichiers (ddons/world_packs/exporter.gd), 	ools/web_export.sh ne fabrique plus de packs et le job pack-check est retiré. Le reste de ce document décrit l'ancien système (à réactiver en rétablissant ces trois points).

# Chargement par monde (version web)

Avant : un seul `index.pck` de 70 Mo (les 12 mondes). Maintenant : `index.pck`
≈ 27 Mo (titre, carte, Jungle, ce que tous les mondes partagent) + un
`world_<monde>.pck` de 3,5 à 7 Mo par autre monde, téléchargé en arrière-plan.

## Comment ça marche
- **Export** : `tools/web_export.sh` exporte le préréglage « Web » (base) puis un préréglage
  « Pack <monde> » par monde (`custom_features="pack_<monde>"`). Le plugin
  `addons/world_packs` (activé dans `project.godot`) saute dans chaque pack les fichiers qui ne sont pas à ce monde.
- **Qui possède quoi** : `scripts/world_packs_data.gd` (`compute_owners`) : dépendances de la scène du
  niveau, scripts qui chargent par chemin, dossiers de personnages/musiques cités par un seul monde,
  dossiers de tuiles et fonds nommés d'après le monde. Ce qui est partagé ou introuvable reste dans la base
  (par défaut sûr). `PINS` force dans la base ce qui est chargé par nom depuis du code commun.
- **Chargeur** : l'autoload `WorldPacks` (`scripts/autoload/world_packs.gd`) télécharge les packs un par
  un (3 s après le lancement, en partant du monde où elle en est sur la carte), les monte avec
  `ProjectSettings.load_resource_pack`, réessaie toutes les 5 s en cas d'échec. Hors web (éditeur, tests, bot) tout est déjà là : `is_ready` est vrai partout.
- **Carte** : tant qu'un monde n'est pas arrivé, la carte affiche ses aperçus (`assets/ui/map/`, générés par
  `tools/map_previews.py` en tiers de taille) ; l'art plein format les remplace à l'arrivée du pack.
  Si elle choisit un monde pas encore prêt : anneau doré qui se remplit + points qui tournent (aucun texte), puis le niveau démarre tout seul.

## Vérifier
- `tools/check_packs.sh` (CI : job `pack-check`) : le bot joue chaque monde, boss compris, avec `--verbose` ;
  toute ressource chargée doit être dans la base ou dans le pack du monde. En cas de manque : ajouter le chemin à `PINS`.
- `tools/world_deps.gd` : ce qui reste dans la base. `tools/pck_list.py fichier.pck` : contenu d'un pack.
- Navigateur : ouvrir la page avec `#packtest` ; une fois tous les packs montés, la console affiche `PACKTEST <monde> ok` pour chaque niveau.

## Nouveau monde
Ajouter le monde à `GameProgress.LEVELS`, un préréglage « Pack <id> » (copie d'un autre, changer `name`, `custom_features`, `export_path`) dans `export_presets.cfg`, ses aperçus (`python3 tools/map_previews.py`), puis lancer `tools/check_packs.sh <id>`.

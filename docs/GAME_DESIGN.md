# Tiny Fury — fiche de jeu

> Document vivant : à modifier au fil des retours de la joueuse.
> Plan de refonte des niveaux (une mécanique signature par monde) : `docs/LEVEL_DESIGN.md`.

## En une phrase
Un jeu de plateforme à défilement horizontal où une petite fille de 6 ans, pleine d'énergie et facilement en colère, transforme sa colère en super pouvoirs pour faire « pop » des dinosaures et des ennemis farfelus.

## Public et principes
- **Joueuse** : 6 ans, sur PC avec une manette.
- **Pas de game over.** Quand l'héroïne est touchée, elle recule et clignote ; si elle tombe, elle réapparaît au dernier drapeau, sans rien perdre.
- **Peu de boutons** : bouger, sauter (A), pouvoir (X). Pause (Start).
- **Effets partout** : explosions de confettis, secousses d'écran, étoiles, sons rigolos. Chaque action doit être satisfaisante.
- **Niveaux courts** (2 à 4 minutes), un drapeau de checkpoint au milieu.
- **Ton** : drôle et bienveillant. Sa colère est sa force, jamais un défaut ; les ennemis sont des cartoons qui éclatent en confettis.

## L'héroïne
- 6 ans, cheveux rouges en pétard, sourcils froncés, robe violette (formes provisoires dessinées en code).
- Toujours en mouvement : animation d'attente qui trépigne, tape du pied, souffle sur sa mèche.
- **Jauge de colère** : se remplit quand elle saute sur des ennemis, ramasse des éclairs ou se fait toucher. Pleine, elle déclenche une **super colère** (quelques secondes d'invincibilité, tout explose à son contact).
- Nom : *à choisir* (pourquoi pas le prénom de votre enfant ?).

## Pouvoirs : une touche = un pouvoir (en vigueur)
| Pouvoir | Manette / clavier | Quand il est nécessaire |
|---|---|---|
| Saut | A / Espace | Pop des ennemis ordinaires en leur sautant dessus |
| **Hurlement** | X / J | Toujours dispo, gratuit. Seul moyen de faire pop les **raptors à casque à pointes** (sauter dessus fait juste rebondir, sans dégât) ; casse aussi la glace de la Banquise |
| **Colère** | B / K | Jauge pleine. Seul moyen de briser les **murs de gros rochers** ; un **cristal de colère** juste avant remplit la jauge d'un coup (jamais de blocage). Le mur dépense la colère (elle s'éteint ~0,6 s après) |

Apprentissage sans texte : la 1re fois, une bulle avec le pictogramme de la touche flotte au-dessus du casque ou du mur, jusqu'à ce que le pouvoir soit utilisé. La jauge pleine affiche la touche B. Placement automatique dans les 10 builders par `tools/power_props.gd` (un raptor sur deux est à pointes ; 1 à 2 murs sur sol plat, loin des pièges). Le bot (`tools/power_bot.gd`) hurle et déclenche la colère.

## Pouvoirs envisagés (anciennes idées)
| Pouvoir | Bouton | Effet |
|---|---|---|
| Saut rebond | A sur un ennemi | Écrase l'ennemi, rebondit plus haut |
| Hurlement sonique | X | Onde de choc devant elle qui repousse et fait éclater les ennemis |
| Piétinement furieux | Bas + A en l'air | Plonge au sol, onde de choc et secousse d'écran |
| Tornade de colère | X maintenu | Tourne sur elle-même, plane un peu et renvoie les projectiles |

## Mondes et ennemis
1. **Jungle des dinos** : bébés raptors qui trottinent, ptérodactyles qui planent, tricératops qui chargent. Boss : T-Rex grognon qui a perdu son doudou.
2. **Volcan rigolo** : dinos de lave, rochers qui roulent, geysers qui servent de tremplins. Boss : le Bouchon, un ankylosaure dodu qui s'assoit sur les geysers pour les boucher ; on le chatouille (saut ou cri), le geyser l'éjecte comme un bouchon, il retombe sur le dos et on saute sur son ventre (3 fois).
   Puis la **Banquise** (niveau 3) : sol de glace qui glisse un peu, neige, raptors givrés, pointes de glace. Boss : course de luge contre le Yéti sur une piste à bosses et à rampes ; les rampes et ses blocs de glace renvoyés (cri ou saut) permettent de le rattraper, puis on lui saute sur la tête (3 fois).
3. **Chambre des jouets en folie** : robots, petites voitures, peluches grincheuses. Boss : Méga-réveil qui veut l'envoyer au lit.
4. **Espace** : dinos astronautes, aliens gélatineux, gravité réduite. Boss : Dino-ovni.

## Objets
- **Étoiles** : une trentaine par niveau, toujours gardées (jamais perdues). Voir « Progression » ci-dessous.
- **Éclairs** : remplissent la jauge de colère.
- **Cœurs** : 3 cœurs ; à zéro, retour au drapeau.

## Progression (étoiles)
- **Carte du monde** après le titre : les 5 niveaux sur un chemin, gauche/droite pour choisir, A pour jouer, B pour revenir au titre. Chaque niveau affiche « x / 30 » étoiles ; un niveau s'ouvre quand le précédent est fini, les niveaux finis se rejouent pour trouver les étoiles manquantes (le meilleur score est gardé, jamais de punition).
- **Compteur total** d'étoiles, sauvegardé (`user://progress.cfg`, `scripts/progress.gd`). Un bandeau en bas de la carte montre les 5 récompenses et « Encore N ★ » pour la prochaine.
- **Récompenses** (fête + confettis au moment où on les gagne en jouant) :
  | Étoiles | Récompense | Effet |
  |---|---|---|
  | 15 | Chapeau étoilé | visible sur l'héroïne |
  | 35 | Cape de super-héroïne | visible, flotte plus vite quand elle court |
  | 50 | Traînée de cœurs | traînée de particules derrière elle |
  | 60 | Hurlement géant | l'onde porte 1,5× plus loin |
  | 75 | Traînée arc-en-ciel | idem |
  | 90 | Colère express | la jauge de colère se remplit 1,5× plus vite |
  | 105 | Traînée d'étoiles | idem |
  | 120 | Couronne en or | remplace le chapeau |
- Sur la carte, haut/bas choisit la traînée portée (aucune, cœurs, arc-en-ciel, étoiles).
- À venir : niveaux bonus.

## Commandes
| Action | Manette | Clavier |
|---|---|---|
| Bouger | Stick gauche / croix | Flèches / WASD |
| Sauter | A (Croix PS) | Espace |
| Pouvoir | X (Carré PS) | J / Maj |
| Pause | Start | Échap / P |

## Technique
- Godot 4.7, GDScript, rendu Forward+, 1920×1080, physique à 120 Hz.
- Graphismes : formes dessinées en code au début, puis assets libres CC0 ou générés, crédités dans `assets/CREDITS.md`.
- Export Web (navigateur, GitHub Pages) ; l'exe Windows a été abandonné (2026-12-15).

## Feuille de route
1. ✅ Fondations : repo, projet Godot, manette, tests, CI.
2. Software factory multi-agents (rôles, issues, PR).
3. Premier niveau jouable de la jungle des dinos avec effets et sons, exécutable Windows.
4. Itérations selon les retours de la joueuse.

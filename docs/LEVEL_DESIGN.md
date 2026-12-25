# Tiny Fury — refonte des 5 niveaux (plan de level design)

> Document de travail du game designer (`.claude/agents/game-designer.md`). Une PR par monde, dans l'ordre ci-dessous.
> Les sprites et décors peints ne sont pas touchés (chantier art séparé) : les nouveaux objets sont dessinés en code.

## 1. Diagnostic des niveaux actuels
Mesuré dans `tools/build_*.gd` et `tools/level_stats.gd` :
- **Même gabarit partout** : sol plat à la ligne 12, trous de 2-3 cases, petites plateformes, buissons piquants, raptors teintés, ptérodactyles, arcs d'étoiles, arène de boss en fin. Seule la couleur change.
- **Même « gadget » trois fois** : geyser (Volcan), coquillage (Plage), nuage rebond (Nuages) sont le même trampoline. Seules la glace (Banquise) et les nuages mobiles (Nuages) changent un peu le jeu.
- **Aucune verticalité** : la caméra ne monte jamais, 16 lignes de haut pour tous les niveaux.
- **Pas de surprise ni de secret** : tout est visible, rien ne récompense la curiosité ; les étoiles sont toutes sur le chemin.
- **Pas d'apprentissage** : ennemis et pièges arrivent sans mise en scène ; le hurlement (X) n'est jamais *nécessaire* ni mis en valeur.

## 2. Principes retenus (bonnes pratiques modernes)
1. **Une mécanique signature par monde**, explorée en **4 actes (kishōtenketsu)** : *introduire* sans danger → *développer* → *twist* (retournement) → *conclure* (tour d'honneur + boss).
2. **Rythme tension / repos** : après chaque défi, une zone calme avec étoiles et drapeau.
3. **Formes variées** : course, montée verticale, descente, trajet « manège », arène.
4. **Apprentissage sans texte** : pictogrammes de boutons sur des panneaux, première rencontre toujours sans risque, traînées d'étoiles qui montrent le saut.
5. **Indulgent** : drapeau au début de chaque acte et avant chaque nouveauté (≤ 25 colonnes d'écart), chemin principal facile, difficulté seulement dans les secrets.
6. **Secrets et rejouabilité** : 3 **grandes étoiles** (valent 5) cachées et suggérées par niveau ; la carte affiche `étoiles / max` pour donner envie de revenir.
7. **Repères** : un grand élément de décor par acte pour savoir où l'on est.
8. Durée cible : 3-4 min pour l'enfant, ~260-320 colonnes.

## 3. Briques communes (livrées avec le premier niveau qui en a besoin)
| Brique | Description | Réglages |
|---|---|---|
| Grande étoile | `star.tscn` avec `value` (1 par défaut, 5 pour la grande, plus grosse, scintille, son plus riche) | rayon ×2, valeur 5 |
| Mur secret | Zone `SecretArea` : en entrant, une couche de tuiles de premier plan (`Foreground`) s'efface en fondu et révèle une salle | fondu 0,4 s, petit son « tadaa » |
| Panneau pictogramme | `HintSign` dessiné en code : un bouton (A, X, bas+A) et une flèche, pas de texte | apparaît au début d'un acte |
| Niveaux plus hauts | la caméra suit en vertical si le niveau dépasse 16 lignes (déjà possible via `Level.camera_limits`) ; à faire avec le Volcan (le ciel peint doit couvrir la hauteur) | GY reste la ligne du bas |
| Étoiles max | `GameProgress.LEVELS[*].stars` mis à jour pour chaque niveau refait | ≈ 45 |

## 4. Plan par monde

### Monde 1 — Jungle : les **lianes** (tutoriel des verbes de base)
Mécanique : liane qui se balance toute seule. Au contact en l'air, l'héroïne s'accroche ; A la lâche avec l'élan du balancement (vers l'avant de préférence). Bas lâche sans élan.
Réglages : amplitude 35°, période 2,4 s, longueur 3,5-4,5 cases, accroche si sa main est à < 72 px de la moitié basse de la liane, A = élan vers l'avant (au moins 300 px/s, plus si la liane va dans son sens) + saut. Fichier `scripts/level/vine.gd`.
| Acte | Colonnes | Contenu | Repère |
|---|---|---|---|
| Ki | 0-62 | courir, sauter, 1er raptor seul sur terrain plat ; panneau A ; 1re liane au-dessus du sol (aucun trou) ; panneau X avant le premier buisson | palmiers |
| Shō | 63-130 | lianes au-dessus de fosses de 5 cases (le sol revient juste après) ; deux lianes d'affilée avec un îlot ; 1er ptérodactyle haut et lent | marches de pierre |
| Ten | 131-200 | **la canopée** : une grande liane mène à un plateau en hauteur (inaccessible sans elle), puis une chaîne de lianes redescend | plateau de la canopée |
| Ketsu | 200-229 + arène 230-259 | liane d'honneur au-dessus du sol, sprint sur traînée d'étoiles, puis T-Rex | doudou du T-Rex |
Boss : **le T-Rex aux bras trop courts** (`scripts/enemies/trex_boss.gd`, lianes `trex/fruit_vine.gd`). Pas de charge, pas de saut sur la tête : son premier rugissement déroule trois lianes, chacune avec un fruit géant (bananes, ananas, pastèque). Il la suit à pas lourds (150 → 210 px/s, elle court à 420) ; elle saute sur une liane qui la hisse hors d'atteinte ; il trotte dessous et sautille en agitant ses petits bras. A clignote : elle saute, la branche se détend et le fruit lui tombe sur la tête. Les fruits s'empilent sur sa tête (c'est le score) ; au 3e il est emmêlé dans la liane et le doudou tombe. Indulgent : flèche vers la liane la plus proche, sa tête est un trampoline, un hurlement le fait reculer, lâcher trop tôt ne coûte rien, et si elle reste accrochée ses bonds finissent par décrocher le fruit. Le toucher coûte 1 cœur, puis il s'arrête pour rugir. Bot : `tools/boss_bot.gd` `_trex_boss`.
Secrets (fait, PR Jungle) : grande étoile au-dessus de la 1re liane (traînée d'étoiles qui monte), **cave cachée** sous un faux sol (elle tombe dedans, 2 cases, et ressort), grande étoile cachée derrière les feuillages au bout gauche de la canopée.
Bilan : 43 étoiles + 3 grandes (max 58), 12 drapeaux (≤ 25 colonnes d'écart), le bot finit en ~50 s.

### Monde 2 — Volcan : les **radeaux de roche** et les **geysers rythmés**
Mécanique : rochers plats qui dérivent sur une rivière de lave (plateformes mobiles horizontales, aspect roche) ; geysers qui crachent au rythme (gonflent et fument 1 s avant).
Réglages : radeau 3 cases, 90 px/s, aller-retour, départ et arrivée collés aux berges ; geyser actif 1,5 s / repos 1,5 s, bulle d'annonce 1 s.
| Acte | Colonnes | Contenu | Repère |
|---|---|---|---|
| Ki | 0-62 | 1er radeau sur une lave de 11 cases avec une berge de chaque côté ; 1er chien saucisse seul sur terrain plat (col. 14) ; panneau A | chute de lave (rocher + cascade) |
| Shō | 63-136 | radeaux en relais (8 + 9 cases de lave, îlot au milieu), puis deux geysers rythmés (col. 92 et 101) comme ascenseurs vers des plateformes d'étoiles, un court radeau (6 cases) | colonnes de geysers |
| Ten | 137-152 | **la cheminée** : 5 geysers rythmés en zigzag (corniches tous les 5 rangs, du rang 12 au rang -13), drapeaux sur les corniches 2 et 4 et au sommet ; la caméra monte jusqu'au rang -21 ; un dégradé de ciel couvre le ciel peint au-dessus | sommet fumant (fumée) |
| Ketsu | 153-227 + arène 228-257 | toboggan de roche (escalier de 21 marches qui descend), course, radeau d'honneur (10 cases), puis le Bouchon (boss des geysers) | |
Réglages réalisés : radeau 3 cases, vitesse moyenne 90 px/s (`LavaRaft.period_for_speed`), départ et arrivée collés aux berges (`LavaRaft.trip_between`) ; geyser `rhythm_period` 3 s = actif 1,5 s, repos 0,5 s, **annonce 1 s** (bulles, fumée, tremblement, anneau qui se remplit) ; il ne lance que s'il est actif (`Geyser.state_at`). `rhythm_period` = 0 garde l'ancien geyser toujours actif.
Secrets (fait) : grande étoile dans la **grotte sous la chute de lave** (faux sol `Foreground` + `SecretArea`, traînée d'étoiles au-dessus) ; grande étoile **au-dessus de la cheminée** (geyser optionnel au sommet) ; grande étoile sur un **radeau secret** (4 cases, 2,7 cases plus haut) qui va dans l'autre sens au-dessus du 2e radeau du relais.
Bilan : 43 étoiles + 3 grandes (max 58), 16 drapeaux (≤ 25 colonnes d'écart), 262 colonnes, le bot finit en ~65 s (`tests/test_playthrough_volcan_2_1.gd` : attend et monte sur les radeaux, attend les geysers de la cheminée).

### Monde 3 — Banquise : **blocs de glace cassables** et grande glissade
Mécanique : blocs de glace fissurés qui éclatent au **hurlement (X)** ou en sautant dessus par le dessous ; ils bloquent des passages, des ponts de glace, des secrets. La glace qui glisse reste le fond du monde.
Réglages : bloc 1 case, éclate en éclats + son cristallin ; fissure bien visible ; jamais obligatoire de hurler à moins de 2 cases d'un trou.
| Acte | Colonnes | Contenu | Repère |
|---|---|---|---|
| Ki | 0-60 | mur de glace fissuré sur le sol plat, panneau X ; derrière, des étoiles | igloo |
| Shō | 60-130 | murs plus épais, blocs dans les hauteurs (étoiles prisonnières), raptors givrés derrière un mur | bonhomme de neige géant |
| Ten | 130-200 | **la grande glissade** : longue descente en escalier de glace, elle file toute seule, traînée d'étoiles à attraper en sautant ; un pingouin-pont : une rangée de blocs à casser *par le dessous* pour se faire un chemin en haut | aurore boréale |
| Ketsu | 200-235 + arène | tour d'honneur sur la glace, puis la course de luge contre le Yéti (`glacier_boss.gd`, `sled_track.gd` : la neige défile avec bosses et rampes ; chaque rampe prise et chaque bloc renvoyé, au cri ou en sautant dessus, le rapproche ; un bonhomme de neige percuté le laisse filer un peu ; rattrapé, on lui saute sur la tête, 3 fois) | |
Secrets : igloo caché derrière un mur de glace (grande étoile), blocs du plafond qui cachent un passage en hauteur, une sous la glissade (sortir au bon moment).
Fait (PR Banquise) : `scripts/level/ice_block.gd` (bloc fissuré dessiné en code ; hurlement devant elle ou coup de tête par en dessous ; les blocs d'un même `chain` éclatent ensemble en cascade ; éclats, étincelles, petite secousse, son `ice_break`), `scripts/level/ice_slide.gd` (zone qui la porte à droite à 600 px/s au moins, gerbe de neige). Repères dessinés en code : igloo, bonhomme de neige géant, aurore boréale. Secrets : igloo sur une étagère derrière une porte de glace de 4 blocs (X), étagère haute derrière un plafond de glace à casser d'un coup de tête, corniche au-dessus de la fin de la glissade (sauter au bon moment). Le pingouin-pont n'est pas fait (remplacé par les étoiles prisonnières de la glace, à casser par en dessous).
Bilan : 55 étoiles + 3 grandes (max 70), 33 blocs, 13 drapeaux (≤ 25 colonnes d'écart), le bot finit en ~38 s sans chute ni coup.

### Monde 4 — Plage : la **marée**
Mécanique : la mer monte et descend lentement (cycle 10 s, amplitude 3 cases). À marée basse, un chemin de sable et des étoiles apparaissent ; à marée haute, des **bouées** flottent et emmènent l'héroïne vers le haut. Tomber dans l'eau = « plouf », retour au drapeau sans perte. Un coquillage qui s'éclaire annonce le changement de marée 2 s avant.
Réglages : niveau de l'eau = sinus lissé, plateau 3 s en haut et en bas ; bouée 2 cases, suit l'eau.
| Acte | Colonnes | Contenu | Repère |
|---|---|---|---|
| Ki | 0-60 | plage sûre où la marée lèche juste le sable ; une bouée qui monte vers des étoiles ; 1er bodybuilder seul | parasol géant |
| Shō | 60-130 | bancs de sable à marée basse, bouées à marée haute, il faut attendre la bonne marée (moment de repos) | phare |
| Ten | 130-200 | **la jetée** : on court sur les bouées *pendant* que la marée monte, les bodybuilders font leurs poses sur des bouées | bateau échoué |
| Ketsu | 200-235 + arène | sable sec, traînée d'étoiles, puis le Champion en deux manches : tirer son élastique à fond (x2), puis le lâcher (A) quand il lève les bras (x3 ; gris acier = ça rebondit) | |
Secrets : grotte qu'on n'atteint qu'à marée basse, nid de mouette au sommet du phare, coffre dans le bateau échoué (mur secret).
Fait (PR Plage) : `scripts/level/tide.gd` (cycle 10 s, repos 3 s, 4 cases d'amplitude, « Plouf ! » = retour au drapeau), `buoy.gd` (flotte ou se pose sur le banc), `tide_shell.gd` (coquillage qui brille 2 s avant avec une flèche haut/bas), repères dessinés en code (`beach_prop.gd` : parasol, phare, bateau, cabine). Sable sec toujours hors d'eau ; le banc large du Shō a aussi des bouées pour ne jamais bloquer l'enfant. Les bodybuilders posent sur des bouées de 3 cases dans la jetée. Grotte sous l'île du phare (on revient vers la gauche sur le banc), étoile au sommet du phare (3 balcons), cabine du bateau (mur secret).
Bilan : 48 étoiles + 3 grandes (max 63), 10 drapeaux (≤ 25 colonnes), le bot atteint le Champion en ~45 s avec 3 plongeons.

### Monde 6 (joué en 5e, avant le final des Nuages) — Pays des Bonbons : **tapis roulants** et **leviers-sucettes**
Mécanique : tapis roulants en chocolat (`scripts/level/conveyor_belt.gd`) qui la portent ; des chevrons défilent dans le sens du tapis. Toujours plus lents que sa course (170 px/s, express 300) : un tapis à l'envers se traverse en marchant. Un **levier-sucette** (`candy_lever.gd`) penche et montre une flèche dans le sens de ses tapis ; un hurlement (X) ou un simple contact le bascule et retourne tous les tapis de sa `chain`.
| Acte | Colonnes | Contenu |
|---|---|---|
| Ki | 0-54 | tapis au-dessus de tranchées sans danger (un aide, un va contre elle), puis un tapis au-dessus d'un vrai trou ; 1er raptor en gélatine ; panneau A |
| Shō | 55-120 | 1er levier (panneau X) qui retourne le tapis suivant ; marches de tapis ; un levier pour deux tapis ; ptérodactyle guimauve |
| Ten | 121-185 | escalier de gâteaux coiffés de tapis jusqu'au plateau, puis l'**express** (20 cases au-dessus du vide) qui part à l'envers tant qu'elle n'a pas tiré le levier |
| Ketsu | 186-205 + arène 206-235 | descente, puis le boss |
Ennemis : raptors en gélatine fraise et ptérodactyles guimauve (même image de référence, matériau `scripts/fx/jelly.gdshader` : translucide, brillant, qui tremblote). Secrets : grande étoile dans la tranchée sous le 1er tapis, au-dessus du haut de l'escalier, et en sautant depuis l'express. Bilan : 51 étoiles + 3 grandes (max 66), 13 drapeaux, le bot atteint l'arène en ~33 s.
Boss : **le Bébé Glouton** (`scripts/enemies/baby_boss.gd`, dessin `baby_art.gd`), un bébé dino qui pleure de faim dans sa chaise haute. Pas de charge, pas d'étourdissement, pas de saut sur la tête : on gagne en le **nourrissant**. Un bocal de bonbons s'allume (flèche vers le haut) ; un coup de tête dessous ou un hurlement fait tomber un bonbon géant sur le tapis, qui l'amène à sa bouche. Pendant ce temps il lance des choux à la crème (« ! » rouge 1,2 s, anneau rose là où ils tombent). Avant le 3e bonbon il boude : le tapis repart à l'envers jusqu'à ce qu'elle tire le levier-sucette (la mécanique du monde). Trois bonbons : rot, bâillement, dodo, et le doudou tombe.

### Monde 7 (joué en 5e, entre la Plage et les Bonbons) — Jardin géant : les **graines magiques**
Mécanique : une grosse graine qui brille dans une petite butte (`scripts/level/magic_seed.gd`). Elle marche dessus (ou hurle, X) : la plante pousse. **Tige** : un haricot géant monte tout droit et sa feuille du haut l'emporte comme un ascenseur (1,6 s) jusqu'en haut d'une falaise trop haute pour sauter ; des feuilles le long de la tige restent comme une échelle si elle retombe. **Pont** : une liane se déroule vers la droite (1 300 px/s) au ras du sol au-dessus d'un trou. Une plante poussée le reste. Un fantôme en pointillés (flèche vers le haut ou vers la droite) montre ce que la graine va faire, sans texte.
| Acte | Colonnes | Contenu |
|---|---|---|
| Ki | 0-46 | 1re tige au pied d'une pelouse haute (rien où tomber), panneau A ; 1er raptor violet seul |
| Shō | 47-128 | pont au-dessus d'une tranchée sans danger, puis d'un vrai trou ; une tige puis un pont en hauteur ; krakoukass |
| Ten | 129-210 | **le grand haricot** : trois tiges d'affilée jusqu'au jardin suspendu (15 cases de haut, caméra verticale), long pont de 12 cases, puis marches qui redescendent |
| Ketsu | 211-235 + arène 236-265 | pelouse, puis le Taupinosaure |
Décor : tournesols, arrosoir, champignon, clôture, escargot (`world_prop.gd`) ; carottes, vers de terre, racines et gemmes dessinés devant la terre des hautes falaises. Secrets : grande étoile dans la tranchée sous le 1er pont, au sommet d'une tige secrète du jardin suspendu, au sommet d'une tige secrète avant l'arène. Bilan : 54 étoiles + 3 grandes (max 69), 16 drapeaux, le bot atteint l'arène en ~41 s sans chute.
Boss : **le Taupinosaure** (`scripts/enemies/mole_boss.gd`, dessin `mole_art.gd`), une taupe-dino qui joue à **cache-cache** dans ses taupinières. Pas de charge, pas d'étourdissement, pas de saut sur la tête : la butte où il se cache tremble, des cailloux volent et son nez-étoile rose dépasse ; elle la touche (ou hurle) et il surgit, surpris, rigole et creuse vers une autre (une bosse de terre court sous la pelouse). La 3e fois il se cache sur un pot de fleurs géant trop haut : elle fait pousser la graine à son pied (la mécanique du monde). Pendant ce temps il lance des carottes molles (« ! » rouge 1 s, anneau orange où elles tombent). Une flèche apparaît au-dessus de la bonne butte après 5 s. Trois fois trouvé : il abandonne en riant, le doudou tombe.

### Monde 8 (joué en 7e, juste avant le final des Nuages) — la Lune : les **bulles de lune**
Mécanique : des zones de basse gravité (`scripts/level/low_gravity.gd`), bulles lilas où de la poussière d'étoiles monte doucement. Dedans, la gravité ne vaut plus que 40 % : elle saute ~2,5 fois plus haut, flotte au-dessus des cratères et retombe doucement (chute plafonnée à 520 px/s). Hors des bulles la Lune est normale, donc les bulles se lisent comme des endroits spéciaux. Chemin principal : murs de 4 cases et cratères de 8 au plus (un saut bref suffit) ; tenir A monte bien plus haut, vers les grandes étoiles.
| Acte | Colonnes | Contenu |
|---|---|---|
| Ki | 0-55 | 1re bulle au-dessus d'un sol plat (étoiles en hauteur), un mur qu'on ne monte qu'avec un saut lunaire, 1er cratère ; panneau A ↑ |
| Shō | 56-128 | piliers dans une bulle, cratères jumeaux avec un îlot ; raptors bleus, ptérodactyles |
| Ten | 129-186 | **la fusée** : une grande bulle et des murs jusqu'au pas de tir (16 cases de haut), puis un cratère à sauter tout en haut |
| Ketsu | 187-235 + arène 236-265 | **la grande descente flottante** dans une bulle, puis la soucoupe |
Secrets : grande étoile tout en haut de la 1re bulle (saut lunaire complet), dans une bulle secrète au-dessus de la fusée, et en flottant vers la droite pendant la descente. Bilan : 52 étoiles + 3 grandes (max 67), 15 drapeaux, le bot atteint l'arène en ~40 s sans chute.
Boss : **la Soucoupe** (`scripts/enemies/saucer_boss.gd`), un petit dino vert dans une soucoupe volante. Pas de charge, pas d'étourdissement, pas de saut sur la tête : un **ping-pong**. Toute l'arène est une bulle de lune. La soucoupe glisse au-dessus de l'arène, ses lumières clignotent en rouge puis elle lâche une boule de lune qui descend lentement (anneau là où elle tombera). Elle la touche en sautant (ou hurle) : la boule remonte dans la soucoupe. Trois fois : la soucoupe tousse, se pose, le pilote fait coucou et le doudou tombe. Les boules ne font jamais mal.

### Monde 9 (joué en 8e, juste avant le final des Nuages) — Pays de la Musique : **le niveau est un instrument**
Mécanique : des **touches de xylophone qui chantent** (`scripts/level/music/xylophone.gd` : chaque touche joue sa note quand elle atterrit dessus, une rangée = une gamme pentatonique, qui monte avec l'escalier et descend avec lui ; toutes les touches jouées = petit air + étincelles), des **tambours-trampolines** (`drum.gd` : « boum », ~9 cases de haut, le bouton relâché ne coupe pas le rebond, `Player.launch`) et des **notes qui dansent** (`beat_platform.gd` : doubles croches qui sautillent sur le temps de `musique_loop`, jamais plus haut que le sol d'où on y entre). Le décor bat la mesure (`music_prop.gd` : enceintes, métronomes, grand orgue, gramophone). Demandés par l'utilisatrice : des **hamsters qui dansent** (troupes qui font la vague, pirouettes) et des **animaux musiciens** (grenouille au tambour, oiseau qui chante, lapin à la trompette) dans `music_animal.gd` ; ils s'excitent quand elle approche. Shaders (demandés aussi) : rubans de son lumineux et notes de lumière dans le ciel (`scripts/fx/sound_waves.gdshader`, piloté par `music_ambience.gd`, sans lecture d'écran) et fonds peints qui s'illuminent sur chaque temps (`pulse` de `bg_sway.gdshader`).
| Acte | Colonnes | Contenu |
|---|---|---|
| Ki | 0-44 | pont de touches au-dessus d'un trou, tambour d'apprentissage (colonne d'étoiles) ; panneau A ↑ |
| Shō | 45-112 | tambour contre un mur de 6 cases, touches qui descendent (gamme descendante), pont de notes dansantes, escalier de touches contre une falaise |
| Ten | 113-172 | tambour vers le plateau du grand orgue, long pont de notes dansantes au-dessus d'une vallée (un tambour en bas ramène en haut : rien n'est perdu) |
| Ketsu | 173-235 + arène 236-265 | touches qui descendent, dernier pont chantant, scène du Maestro |
Secrets : grande étoile au sommet du rebond du 1er tambour, au-dessus du tambour de la vallée, et sous l'escalier qui descend. Bilan : 77 étoiles + 3 grandes (max 92), 13 drapeaux ; le bot atteint l'arène en ~39 s sans chute ni coup.
Boss : **le Maestro** (`scripts/enemies/maestro_boss.gd`), un dino à crête-trompette en nœud papillon, avec sa baguette. Bataille musicale façon « Simon » : 4 grands tambours (rouge-rond, jaune-étoile, vert-triangle, bleu-carré ; do-mi-sol-do) ; il joue une **série de 3 notes** (le tambour s'allume et saute, la forme apparaît dans sa bulle), puis c'est à elle : elle les répète en **atterrissant sur les tambours** (1re série de gauche à droite, avec les formes en fantôme ; ensuite au hasard). Juste : la case se remplit ; 3 justes = il est ébloui (confettis). Faux : petit « blop », il penche la tête et rejoue la même série. Si elle attend 7 s, il rejoue. Jamais de dégât. 3 séries = il salue, le doudou tombe. Pas de musique pendant le combat (les notes doivent s'entendre).

### Monde 10 (joué en 9e, juste avant le final des Nuages) — le Poney : **saut d'obstacles**
Demandé par l'utilisatrice : « un niveau cheval avec des sauts d'obstacles et l'héroïne sur un poney ». Elle monte son **poney** tout le niveau (`Level.pony` → `Player.mount_pony()` ; `scripts/player/pony.gd` : marionnette découpée d'UN seul dessin `assets/sprites/pony/*.svg`, galop, jambes repliées au-dessus des barres, queue qui fouette ; elle est assise en selle, pose `ride` du rig). Poney : ×1,35 plus rapide, saut ~4 cases de haut et ~8 de long, corps 110×170. Obstacles (`scripts/level/poney/jump_obstacle.gd`) : **barre**, **haie**, **oxer** (2 barres), **muret** de blocs peints. Jamais bloquants ni blessants : passé au-dessus = « ding », étincelles et 1 étoile (une fois) ; à travers = la barre tombe (« tonk »), rien de perdu, elle se relève quand on recule (autant d'essais qu'on veut). **Bottes de foin** solides (`hay_bale.gd`, marches de 1 à 3 balles), **ruisseaux** dans un creux d'une case (`water_ditch.gd` : grosse éclaboussure, on ressort en sautant). Décor (`poney_prop.gd`) : grange, barrières blanches, fanions, arbres, rosettes, tribunes avec spectateurs (hamsters, lapin, grenouille, oiseaux de `music_animal.gd`).

| Acte | Colonnes | Contenu |
|---|---|---|
| Ki | 0-47 | deux barres basses, une haie, une première botte de foin ; panneau A ↑ |
| Shō | 48-127 | oxer, 1er ruisseau, trou, haute pile de foin, plateau avec barre et haie devant la tribune |
| Ten | 128-200 | combinaison triple (barre, barre, oxer), muret, barre juste avant le 2e ruisseau, tour de foin, trou |
| Ketsu | 201-239 + arène 240-269 | grand parcours devant la tribune (haie, barre, muret, oxer, barre), corde à sauter de Diplo |

Secrets : grande étoile au fond du 1er ruisseau (plouf !), au-dessus de la haute pile de foin et au-dessus de la tour de foin. Bilan : 47 étoiles + 19 obstacles + 3 grandes (max 81), 15 drapeaux ; le bot atteint l'arène en ~28 s sans chute ni coup.

Boss : **Diplo** (`scripts/enemies/diplo_boss.gd`), un diplodocus sportif (bandeau rouge, poignets) qui adore la **corde à sauter** : un bout attaché à un poteau à gauche de l'arène, l'autre dans sa bouche ; il la fait tourner avec la tête. Quand elle balaie l'herbe sous le poney, il faut **sauter** : chaque saut remplit un **fer à cheval doré** (6 au-dessus de l'arène). Prise dans la corde : elle s'emmêle autour du poney, Diplo rit, la démêle et recommence ; les fers déjà gagnés restent gagnés, jamais de cœur perdu. Avertissements : ombre sur l'herbe qui fonce et « fwoo » juste avant. La corde accélère un peu après le 2e et le 4e saut (3 s → 2,6 s → 2,25 s par tour). 6 sauts : c'est LUI qui a le tournis, il s'assoit, étoiles autour de la tête, le doudou tombe.

### Monde 11 (joué en 10e, juste avant le final des Nuages) — le Cirque : **canons à confettis**
Demandé par l'utilisatrice : un nouveau monde, puis « un niveau cheval sur un autre thème ». Elle monte encore son **poney** (`Level.pony`), cette fois sous les chapiteaux, au coucher du soleil. Mécanique signature : le **canon à confettis** (`scripts/level/cirque/cannon.gd`). Elle entre dedans (au contact, très généreux), le canon gigote, sa mèche crépite, un bouton A clignote ; A la tire (ou le canon tire tout seul après 1,3 s : jamais coincée). Vol sur un arc **fixe** qui retombe toujours pile sur la cible (même gravité qu'un saut, poney qui tourne sur lui-même, traînée de confettis), intouchable pendant le vol. Variantes : canon au sol (roues), canon suspendu à des ballons (attrape au vol, chaînes de canons), canon qui **hésite entre deux visées** (le canon oscille doucement ; A quand il vise haut = secret, le tir automatique prend toujours le chemin normal).
| Acte | Colonnes | Contenu |
|---|---|---|
| Ki | 0-48 | entrée du cirque, 1er canon au-dessus d'un trou trop large pour sauter (16-29), otarie sous un cerceau |
| Shō | 49-125 | canon au pied d'une tour de 8 cases (visée haute = tambour secret, grosse étoile), canon qui oscille au-dessus d'un trou (visée haute = plateforme secrète) |
| Ten | 126-205 | chaîne : canon au sol → 3 canons suspendus à des ballons au-dessus du grand trou (129-170) ; le 2e, tiré en visée haute, fait un arc géant vers la 3e grosse étoile |
| Ketsu | 206-239 | la parade devant les tribunes (spectateurs de `music_animal.gd`), cerceaux, puis l'arène |
Ennemis : **otaries** qui jonglent (`scripts/enemies/seal_enemy.gd`, dessinées en code, ballon sur le nez, se dandinent ; on les écrase) et raptors violets. Décor (`cirque_prop.gd`) : chapiteau, tambours-podiums, grappes de ballons, chariot de pop-corn, grands cerceaux, projecteurs ; fanions et tribunes de `poney_prop.gd`. Fonds peints `tools/paint/cirque.py`, musique `cirque_loop` (si♭ majeur, 132 bpm), bruitage `cannon` (« pouf » feutré).

Boss : **Triclown** (`scripts/enemies/triclown_boss.gd`), un tricératops **funambule** dont la collerette est une fraise de clown (nez rouge, petit chapeau, ombrelle rayée). Il se promène sur un fil tendu en haut du chapiteau et ne descend jamais. Trois canons dans la piste (A seulement, pas de tir automatique ; maintenir gauche/droite fait sortir du canon) : elle tire quand il passe au-dessus → « pouet », il tourne autour du fil pendu par la queue, remonte, marche un peu plus vite (150 → 200 → 250 px/s). Il s'arrête parfois pour faire l'équilibriste (fenêtre facile). 3 « pouet » (3 nez rouges s'allument en haut) : il tombe dans le filet, rebondit, s'assoit étourdi, le doudou tombe. Il ne blesse jamais, rien n'est lancé ; un tir raté retombe dans la piste. Bot : `tools/boss_bot.gd` `_triclown_boss` (prédit sa position à l'arrivée du tir).

### Monde 12 (joué en 11e, juste avant le final des Nuages) — l'Horloge géante : **remonter le temps**
Demandé par l'utilisatrice : « un niveau où on remonte le temps (la musique remonte aussi) », lieu choisi : une horloge à coucou géante, **très verticale** (on la grimpe de bas en haut, 10 étages de 6 rangées, tour de 30 colonnes). Mécanique signature (`scripts/level/horloge/time_rewind.gd`, `Level.rewind`) : **maintenir LB ou RB (touche L)** = tout recule (elle, les ennemis, les engrenages, les balanciers, les sols-cadrans), 30 s de mémoire, ×2 après 1 s, ×3 après 3 s ; la musique joue à l'envers (pistes `*_rev.ogg` pré-calculées, `Sfx.music_rewind`) ; voile violet + grande horloge aux aiguilles qui tournent à l'envers. Les objets **dorés** ignorent le temps. Bulle pictogramme (gâchette + horloge) la première fois, et après une grosse chute.
| Étages | Contenu |
|---|---|
| 0 | **leçon du rembobinage** (forcée) : un pont-cadran cède sous elle, fosse sûre trop profonde pour sauter ; grosse bulle où LB s'enfonce tout seul + tic-tac ; au bout de 8 s le rembobinage démarre seul (`rewind_lesson.gd`) ; rembobiné, le pont reste réparé (bord doré) |
| 1-2 | marches simples, raptor, 1er balancier qui sert de pont |
| 3-4 | grande roue à planches (on monte en tournant), mur de rochers (colère) |
| 5 | **engrenage doré** sur un pont-cadran : le prendre fait s'effondrer le pont ; on rembobine, le pont revient, l'engrenage reste dans ses mains |
| 6 | **porte dorée** : l'engrenage dans la serrure l'ouvre ; cadrans qui s'effritent (rembobiner les reconstruit) |
| 7-9 | deux balanciers à enchaîner, raptors à casque, sommet |
Boss : **Coucou** (`scripts/enemies/coucou_boss.gd`), un dino-coucou à crête qui jaillit sur son ressort et lance 3 œufs. Rembobiner pendant qu'il est dehors : les œufs remontent dans son bec, il les avale, s'étourdit puis boude dans l'horloge (2,2 s) ; à partir du 3e il se fâche (4 œufs au lieu de 3) ; 5 œufs avalés = il tombe et se calme (~30 s de combat). Les œufs ne cognent qu'en tombant ; ensuite ils roulent et éclosent en poussins. Bot : `tools/route_bot.gd` (marqueurs `BotRoute`, rembobine après une chute) + `tools/boss_bot.gd` `_coucou_boss`. Musique `horloge_loop` : un **palindrome** (forme, accords X Y Y X, mélodies) qui sonne pareil à l'envers (la♭, 96 bpm, cloches, tic-tac, sans grosse caisse) ; pendant le rembobinage, bruit de cassette qui rembobine (`tape.wav`, en boucle, plus aigu quand ça accélère).

### Monde 13 (joué en 12e, juste avant le final des Nuages) — le Ménage de l'appart : **tout faire briller**
Demandé par l'utilisatrice : « un niveau basé sur le ménage de l'appart ». Elle est minuscule dans un appartement géant et sale. Mécanique signature (`scripts/level/menage/grime.gd`, `clean_house.gd`) : **marcher sur la crasse la nettoie** (notes qui montent, étincelles), le hurlement nettoie de loin ; plus une pièce est propre, plus son décor retrouve ses couleurs (`room_wall.gdshader`). À 80 % le reste part tout seul, la pièce brille et une grosse étoile vole vers elle. Jauge sans mot (tache → étoile). Quatre pièces, chacune son décor et son sol, séparées par des portes :
| Temps | Colonnes | Contenu |
|---|---|---|
| Ki | 0-55 | **salon** : crasse au sol, taches au mur (saut ou X), piles de livres |
| Shō | 56-112 | **cuisine** : éponges qui glissent sur l'eau savonneuse (`sponge_raft.gd`, attendent et reviennent), piles d'assiettes |
| Ten | 113-165 | **salle de bain** : tuyaux d'aspirateur transparents (`vacuum_tube.gd`) qui l'avalent et la recrachent, dont un looping |
| Ketsu | 166-205 | **chambre** : éponge, tuyau jusqu'au lit superposé, puis l'arène |
Ennemis : moutons de poussière et mites (dessinés pièce par pièce, `tools/enemy_rigs_ready.json`). Dessins : SVG faits main, `tools/menage/` (`render.mjs` puis `build.py`).

Boss : **Aspirosaure** (`scripts/enemies/aspiro_boss.gd`), un dino-aspirateur à long cou-tuyau. Il aspire tout (vent plus faible que sa course), une chaussette géante qui pue tombe : la pousser (il suffit d'être derrière) ou hurler dessus pour lui boucher le nez → il gonfle, violet, et éternue. 3 éternuements = calmé. Entre deux, il souffle des boules de poussière (saut ou hurlement, 1 cœur). Avalée, elle ressort par derrière sans mal ; si elle ne fait rien, le vent amène la chaussette tout seul. Bot : `tools/boss_bot.gd` `_aspiro_boss`.

### Monde 5 — Nuages : le **vent**
Mécanique : colonnes de courant ascendant (elle flotte et monte tant qu'elle est dedans, redescend doucement en sortant) ; au twist, rafales horizontales qui poussent (visibles par des traits de vent 1 s avant).
Réglages : courant ascendant 520 px/s max, chute plafonnée à 200 px/s au-dessus ; rafale 3 s active / 3 s repos, poussée 160 px/s (assez faible pour avancer contre).
| Acte | Colonnes | Contenu | Repère |
|---|---|---|---|
| Ki | 0-60 | 1er courant au-dessus du sol, aucun trou ; krakoukass seul | arc-en-ciel |
| Shō | 60-130 | courants au-dessus de trous, enchaînés avec les nuages mobiles existants | montgolfière |
| Ten | 130-200 | **la tour céleste** : grande montée verticale vers le château, courants en zigzag, rafales qui aident à droite | tour du château |
| Ketsu | 200-235 + arène | **finale du jeu** : un court medley sans danger des 4 mondes (une liane, un radeau, un bloc de glace, une bouée), puis le boss final en 3 manches, un pouvoir par manche, `scripts/enemies/nuagosaure_boss.gd` : **saut** (monter dans les courants d'air pour éclater ses 3 ballons), **hurlement** (il avale de l'air et devient lui-même un ballon qui rebondit ; hurler le dégonfle, « pfffrrt », 3 fois, de plus en plus gros), **colère** (il chevauche un orage géant ; cristal rouge, bouton B, foncer 3 fois dans l'orage qui rétrécit et fuit, puis ciel bleu et arc-en-ciel) ; seuls la grêle et les éclairs font mal, toujours annoncés au sol ; puis l'écran BRAVO | |
Secrets : nuage-coffre au sommet d'un courant caché, salle dans un nuage (mur secret), grande étoile portée par un krakoukass qui la lâche quand il éclate.
Fait (PR Nuages) : `scripts/level/updraft.gd` (montée 520 px/s, plane en haut de la colonne, vitesse latérale plafonnée à 150 px/s pour qu'un enfant qui tient juste « droite » monte quand même, chute douce 0,6 s en sortant, rattrape une chute), `gust.gd` (3 s / 3 s, traits 1 s avant, 160 px/s, seulement sur les corniches de la tour), `carried_star.gd`, repères dessinés en code (`sky_landmark.gd` : arc-en-ciel, montgolfière, château). Plan réel : Ki 0-58 (courant sur sol sûr, mur de nuage qu'on ne monte qu'avec le vent), Shō 59-128 (courants sur des trous, nuage mobile, deux courants d'affilée), Ten 129-171 (tour céleste : 4 courants en escalier, rafales qui poussent vers le courant suivant, 18 lignes de haut), Ketsu 172-231 (descente medley : liane, geyser, plaque de glace, bouée et conque, raptor / chien saucisse / bodybuilder), arène 232-261. Medley sans radeau (la bouée reste immobile, pas de marée ici).
Bilan : 59 étoiles + 3 grandes (max 74), 16 drapeaux (≤ 25 colonnes d'écart), le bot du test (tient « droite », saute aux bords) finit sans chute en ~46 s.

## 5. Ordre d'exécution (une PR à la fois, fusion CI verte)
1. **PR plan** : agent game designer approfondi + ce document.
2. **Jungle** : grande étoile, mur secret, panneau pictogramme, niveaux plus hauts, lianes, refonte du niveau.
3. **Volcan** : radeaux de roche, geysers rythmés, cheminée verticale.
4. **Banquise** : blocs de glace cassables, grande glissade.
5. **Plage** : marée et bouées.
6. **Nuages** : vent, finale medley.

Chaque PR : builder `tools/build_<niveau>.gd` refait, tests du niveau mis à jour (étoiles, drapeaux ≤ 25 colonnes, trous du chemin principal ≤ 3 cases), tests purs de la nouvelle mécanique, `tools/level_stats.gd` et bot qualité relancés, 2 captures dans la PR. Les boss ne changent pas (sauf ajout d'un écho de la mécanique, plus tard).

## 6. Checklist de validation d'un niveau
- [ ] La mécanique signature est présente dans les 4 actes, et le twist la retourne.
- [ ] Première rencontre de chaque ennemi / mécanique sans risque.
- [ ] Repos après chaque défi, drapeau au début de chaque acte, ≤ 25 colonnes entre drapeaux.
- [ ] Trous du chemin principal ≤ 3 cases, marches ≤ 2 cases, fenêtres de timing ≥ 1 s.
- [ ] 3 grandes étoiles suggérées par un indice visuel, au moins une trouvable au premier essai.
- [ ] Rien ne demande de lire.
- [ ] Le bot finit le niveau ; durée enfant estimée 3-4 min.

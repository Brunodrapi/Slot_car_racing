# GRIP — la version Godot

**Depuis la 0.57.0, la version Godot est la base de GRIP.** Ses évolutions montent la version du jeu :
`python3 godot/outils/version.py [patch|minor|major] "Ce qui change pour le joueur." …` monte le numéro
(`application/config/version`) et la date (`grip/date`) de `project.godot`, que l'écran titre et le menu
affichent, et écrit ses lignes en tête du journal des versions (`CHANGELOG.md`, à la racine). La recette
(brunodrapi.github.io/Slot_car_racing) ouvre la version Godot (`essais/godot/`, `outils/publie-web.sh`) :
`index.html` y renvoie. Le jeu web reste dans le dépôt pour l'historique — `index.html?web` l'ouvre, avec
son numéro à lui (`js/version.js`, 0.56.25). **Depuis la 0.57.8, la prod (grip-game.github.io) et
itch.io sont la version Godot** (« La prod », plus bas).

La migration du jeu web dans Godot 4.7, pour une version payante sur Steam et sur téléphone. Tout le
contenu du jeu y est, repris du code web et non réinventé :

- **la physique** de `js/car.js` et **la course** de `js/race.js`, portées ligne pour ligne en GDScript :
  - grille et départ ;
  - pilote de l'IA, aimant, dépassements, aspiration ;
  - contacts, drapeaux, pénalités ;
  - arrivée et classement ;
- **les 14 circuits** tels que `js/track.js` les calcule, et **leur décor**, capté ordre de dessin par
  ordre de dessin dans le navigateur, puis peint par la carte graphique ;
- **les 35 voitures et leurs 88 livrées** : nombres, dessin, ombre, pneus qui braquent, suspension des
  monoplaces, vignettes du menu ;
- **les modes** :
  - la course rapide, contre 1 à 11 adversaires, en cinq difficultés ;
  - le contre-la-montre ;
  - l'entraînement, avec le fantôme du pilote « difficile » et le guide de freinage ;
  - le réglage du freinage (RÉGLER, au paddock) : seul en piste, dans un contre-la-montre qui ne compte pas —
    ni record, ni tableau mondial, ni trophée ; le levier du frein en haut de l'écran (`tests/regler.tscn`) ;
- **les écrans** :
  - l'accueil, le paddock (catégorie, voiture, livrée, caractéristiques, circuit, réglages) ;
  - la pause, les résultats, les réglages, « Comment jouer » ;
  - le tableau de bord de course de `js/render.js`, avec sa version téléphone : la pastille du pouce
    qui vient sous le doigt et porte la vitesse, le classement à gauche sous la carte, les tailles
    serrées du téléphone ;
- **le son** de `js/engine-audio.js` et `js/audio.js` :
  - le moteur simulé et sa boîte, qui accordent les boucles enregistrées ;
  - les crissements, le gravier, le vent ;
  - le choc, le clac du levier, les bips ;
- **les effets** : traces de gomme, fumée, poussière, secousse au choc ;
- **la caméra** du jeu web : vue « devant, nord en haut », ou vue qui tourne avec la piste (touche C ou
  réglages), avec le recul réglable ;
- **la nuit** de `js/render.js` : phares, feux arrière, projecteurs des bacs à gravier, faite avec les
  lumières 2D de Godot ; le jour, les feux stop au freinage. À Monaco, le tunnel laisse entrer le jour côté mer et reste éclairé la nuit.
  La transition se fait sur les 20 mètres qui suivent l’entrée et précèdent la sortie ;
- **les dégâts et les stands** de l'essai du jeu web (branche `claude/degats-visuels`) — voir plus
  bas ;
- **le français et l'anglais**, avec les mots du jeu web ;
- **le multijoueur**, aux mêmes tables que le jeu web : un joueur Godot et un joueur dans le
  navigateur courent ensemble. La version Steam passe, elle, par les salons de Steam.

Le meilleur tour propre est gardé sur l'appareil, par circuit et par voiture.

**Le logo est celui de GRIP**, partout : l'écran titre (les affiches du jeu web, l'invitation sur le toit
de la voiture rouge), les menus, les bandeaux, la pause, les résultats, les réglages, l'image de
démarrage et l'icône (`Style.LOGO`). Ceux de SLOTLESS restent dans `images/interface/`
(`logo-slotless.webp`, `affiche-titre-*-slotless.webp`, `demarrage-slotless.png`), hors des exports.

**Le jeu s'appelle GRIP**, partout : le projet, la fenêtre, l'exécutable (`GRIP.exe`), l'onglet et
l'application installée. Le dossier des sauvegardes porte le nom du projet, sur ordinateur comme dans
le navigateur (`app_userdata/<nom>`) : au premier lancement sous ce nom, `App._reprise` reprend celui
de SLOTLESS (ou, plus ancien, de « GRIP — Racing the Line ») — réglages, records, palmarès, compte,
décors téléchargés. Le menu porte la version (`v0.56.25`, RECETTE en recette), comme celui du jeu web.

**L'écran titre** porte, comme celui du jeu web, le dernier devlog sur son ticket crème (il ouvre
itch.io sans entrer dans le jeu ; `Titre.DEVLOG`, à recopier de `DERNIER_DEVLOG` dans `js/ui.js` à
chaque nouveau devlog) et la version dans le coin, sur sa pastille, avec RECETTE en recette. Le numéro
est celui du jeu web (`js/version.js`) : `outils/publie-web.sh` le recopie dans le projet
(`application/config/version`, `grip/date`) avant chaque export.

## Les dégâts et les stands

Repris de l'essai du jeu web (branche `claude/degats-visuels`, fusionnée dans cette branche pour
l'export) ; une option du paddock de la course rapide, **activée par défaut**, et en ligne le
choix de l'hôte (coupée sur une table du jeu web publié, qui ne la connaît pas).

- **La physique** (`voiture.gd`, `course.gd`, et le moteur C++) : la caisse en huit zones qui
  s'enfoncent selon leur dureté (pare-chocs durs, flancs mous) ; les dommages sont la zone la plus
  enfoncée, jusqu'à 35 % de pointe et de reprise en moins, jamais d'adhérence ; le coup de flanc
  au-delà de 6 m/s ; l'**abandon** à 100 km/h droit dans un mur (en solo), classé derrière tous,
  sans points, l'arrivée des autres projetée ; la **voie des stands** de chaque circuit (`pitAt`),
  la coche STAND sous le levier, l'arrêt dans la zone et une réparation de 1,5 s + 6,5 s selon les
  dommages ; l'IA s'arrête au-delà de 45 % s'il reste trois tours.
- **Le dessin** (`degats_vue.gd`, `voiture_vue.gd`) : la tôle en anneaux tendue sur le dessin de la
  voiture, qui tremble puis se fige ; plis, creux et éraflure peints sur une copie du dessin ; les
  roues et les feux suivent la tôle, un feu qui recule de plus de 7 cm est cassé ; étincelles,
  débris qui restent 45 s, fumée au-delà de 30 % ; l'épave qui fume six secondes puis s'efface ;
  l'écran **ABANDON** façon WASTED, la caméra posée sur l'épave qui ondule.
- **Le stand** (`mecanos.gd`, `son.gd`) : six équipes de couleur, une par box marqué de blanc, qui
  courent à la voiture sans passer devant, scotchent le nez et l'arrière, s'occupent des roues, se
  dégagent et rentrent ; le scotch qui s'accumule d'un arrêt à l'autre ; les clés qui tintent, les
  pièces qu'on claque et la visseuse à chocs ; la jauge de tôle et le temps de réparation.

**La preuve** : `tests/parite.gd` rejoue une course de trois tours à Spa avec dégâts et un arrêt au
stand, enregistrée par le jeu web (`node tools/godot-exporte.js spa`) — identique en GDScript et en
C++ (positions, dommages, tours, arrêt) jusqu'à la dérive d'arrondi du sinus, après l'arrêt.
`tests/degats_photo.tscn` et `tests/stand_photo.tscn` photographient les dégâts, l'abandon et un
arrêt au stand dans le vrai écran de course.

## Le tableau mondial

`scripts/mondial.gd` (l'autoload `Mondial`) reprend `js/mondial.js`, sur la même base Supabase :

- **la lecture** est publique : le paddock montre le record du monde de la voiture sur le circuit,
  et son pilote, dans toutes les versions (y compris la version web de Godot) ;
- **l'écriture** passe par la même fonction serveur `record` que le jeu web, qui vérifie tout ;
  seuls les tours nets partent (sans le guide de freinage, hors entraînement), et seule la version
  publiée (`grip/canal = "prod"`) écrit — la recette lit, comme le jeu web ;
- **la connexion Google** (paddock ou réglages) s'ouvre dans le navigateur de l'appareil et revient
  au jeu par une adresse locale (`http://localhost:<port>`, déjà autorisée dans Supabase) : c'est le
  flux PKCE, et la session se renouvelle seule. Les tours nets d'avant la connexion sont rattrapés,
  espacés de seize secondes comme sur le web. **La version web de Godot** se connecte comme le jeu
  web : la page part chez Google et revient sur elle-même, la session dans son fragment
  (`#access_token=…`, lu au lancement puis effacé de la barre d'adresse). Cette adresse de retour doit
  être autorisée dans Supabase (Authentication → URL Configuration → Redirect URLs). **Sur itch.io**,
  le jeu tourne dans un cadre servi par `*.itch.zone`, une adresse partagée par tous les jeux d'itch.io :
  comme le jeu web, il passe par le pont de la prod (`itch.html` sur grip-game.github.io), glissé
  invisible dans la page par `web/pont-itch.js`. Le pont garde la session, la connexion Google se fait
  dans un nouvel onglet sur `itch.html`, et les temps partent par lui ; le jeu n'en sait que « connecté :
  oui ou non », et son palmarès reste sur l'appareil. La prod doit donc toujours servir `itch.html`.
  L'essai de bout en bout, sans rien envoyer sur le réseau (itch.io, le pont, Google et Supabase
  simulés) : `NODE_PATH=$(npm root -g) node godot/outils/essai-itch.cjs`. Si la page revient sans se recharger (le bouton retour, le
  navigateur intégré de l'application installée qu'on referme), l'attente s'arrête d'elle-même. Au
  téléphone, l'écran du contre-la-montre porte « Se connecter » dans sa barre du bas tant qu'on n'est
  pas connecté, comme le jeu web ; les réglages disent l'état du compte en clair (« Connecté à Google »,
  « Connexion en cours… », « La connexion a échoué ») à côté de l'action.

**La version Steam se connecte toute seule**, par le ticket Steam du joueur : la fonction
`supabase/functions/steam` le fait vérifier par Valve, donne au joueur un compte à lui (table
`comptes_steam`, `supabase/steam.sql`) et une session — après quoi tout passe par les mêmes chemins
qu'une connexion Google : la fonction `record`, inchangée, et le palmarès du compte. Un seul tableau
mondial et un seul palmarès pour le web, Godot et Steam ; rien ne change pour les joueurs Google.
Un joueur Steam qui préfère son compte Google (celui du jeu web) peut toujours se connecter avec.

À faire le jour où l'application Steam existe (rien n'est déployé avant) :
1. jouer `supabase/steam.sql` dans la base ;
2. poser les secrets `STEAM_CLE_WEB` (clé Web API d'éditeur) et `STEAM_APP_ID` dans Supabase
   (Edge Functions → Secrets) ;
3. `bash tools/deploie.sh steam --yes --no-verify-jwt` (le joueur n'a pas encore de jeton : c'est
   le ticket Steam qui le prouve), avec l'accord de Bruno ;
4. poser un tour depuis la version Steam et le voir au tableau.

`tests/mondial.tscn` vérifie le chemin de la version Steam contre le faux Supabase (un faux Steam
délivre le ticket) ; la vérification par Valve, elle, ne s'essaie qu'avec la vraie clé.

```
node godot/outils/faux-supabase.js 54321 /tmp/faux.json &        # un faux Supabase
GRIP_MONDIAL_URL=http://127.0.0.1:54321 GRIP_MONDIAL_PUBLIE=1 godot --headless --path godot tests/mondial.tscn
```

## L'essayer

| Où | Comment |
|---|---|
| Navigateur, sur ordinateur ou téléphone | la page `essais/godot/` de la recette |
| Windows | `essais/godot/GRIP-windows.zip` : décompresser, lancer `GRIP.exe` |
| Godot 4.7 | Projet > Importer > `godot/project.godot`, puis F5 |

La version web pèse 21 Mo, plus le moteur de Godot (40 Mo, mis en cache par le navigateur). La version
d'essai pour Windows n'embarque pas les décors non plus. Celui d'un circuit (3 à 6 Mo) se télécharge
la première fois qu'on y roule, puis reste sur l'appareil. Une version vendue les embarquera.

Dans le navigateur, les décors ne vont plus dans les sauvegardes de Godot (`user://`) : le navigateur
les recharge en entier à chaque ouverture de la page et les garde en mémoire tout du long (66 Mo pour
les quatorze, 5 Mo de plus par circuit couru), de quoi faire recharger la page à un téléphone en
pleine table. Ils vivent dans le cache « GRIP-decors » du service worker, que les versions se passent ;
la page ne tient que celui du circuit en cours, le temps de le construire (`Decor.telecharge`, `charge`),
et efface au démarrage ceux que les versions d'avant avaient rangés dans `user://` (`Decor.nettoieWeb`).

Les commandes :

- **Clavier** :
  - Espace pour les gaz, flèches haut et bas pour la ligne ;
  - C pour la vue, Échap ou P pour la pause, F pour le plein écran ;
  - dans les menus, les flèches, Entrée et Échap.
- **Manette** : RT pour les gaz, dosables ; le stick gauche ou la croix pour la ligne ; Start pour la
  pause ; A et B dans les menus.
- **Doigt** : le levier en bas à gauche (ou à droite, selon les réglages) pour la ligne, n'importe où
  ailleurs pour les gaz.

## Le téléphone : les écrans de la maquette

Au téléphone tenu debout, les écrans de la maquette (`essais/maquette-paddock` de la recette)
remplacent ceux d'avant ; l'ordinateur, et une tablette couchée, gardent les leurs. Tout est dans
`scripts/ui/tel/`, dessiné à l'échelle d'un téléphone de 390 points de large, avec les couleurs et
les tailles de la maquette.

Le téléphone qu'on tourne passe d'une version à l'autre, dans les deux sens (`App._tourne`) : couché,
l'écran de l'ordinateur ; remis debout, de nouveau celui du téléphone, avec ce qu'il montrait (le mode
du paddock, le podium). Avant, seuls les écrans du téléphone le faisaient : couché puis remis debout,
on restait sur ceux de l'ordinateur. `tests/rotation.tscn` tourne le paddock, le salon et le menu.

**La pause** : au doigt, elle se met à l'échelle du téléphone (`Style.echelleTactile`) — des boutons de
320 × 60 points ; avant, leur taille était en pixels, et un iPhone, qui en a trois par point, les montrait
trois fois plus petits. Elle ouvre les RÉGLAGES et COMMENT JOUER par-dessus la course, qui reste en pause
(`CourseVue.ouvreReglages`, `ouvreCommentJouer`) ; « Retour » y revient (la dernière fiche de « Comment
jouer » reprend la course), et ce qui a changé dans les réglages vaut tout de suite. Au doigt, rien n'y
prend le focus d'avance, et les boutons du jeu n'ont jamais le cadre de focus de Godot (le rectangle clair
qu'on voyait après un appui : sous le CanvasLayer de la course, le thème du jeu qui l'enlève ne
s'appliquait plus ; `Bouton` l'enlève lui-même). Le guide de freinage n'est plus un réglage : il reste à
l'entraînement. `tests/pause_photo.tscn` photographie la pause à la taille d'un iPhone, puis les réglages
et « Comment jouer » ouverts depuis elle.

**Les réglages et les statistiques publiques** sont au thème des autres écrans du jeu (« Comment jouer »,
le paddock), et non plus à celui du jeu web (fond sombre, police du système) : la barre du titre noire
(damier, bande rouge, logo) avec « ← RETOUR », le formulaire sur une carte crème bordée d'encre, dans la
police du jeu, les valeurs sur leurs pastilles noires, le choix en rouge ; au téléphone sur le papier, sur
ordinateur sur le paddock (`scripts/ui/reglages.gd`, `tests/reglages_photo.tscn`). La page des statistiques
(`analytics.html`, `css/analytics.css`, les couleurs des graphiques dans `js/analytics-dashboard.js`) a la
même barre, les mêmes cartes et la police du jeu (sous chaque camembert, chaque ligne a la couleur de sa part :
sa pastille et sa barre), et pas de « Retour au jeu » : le jeu l'ouvre à côté de lui, on la ferme pour y revenir ; les réglages l'ouvrent par un bouton du jeu (noir, à côté de celui
de Discord), celle de la recette en recette.

**Les crédits** (Réglages → CRÉDITS, `scripts/ui/credits.gd`) : tout ce que le jeu doit à d'autres, et sous
quelle licence — la musique (« Too Cool », CC BY 4.0), le moteur sonore et ses prises (engine-audio, MIT),
les tracés des circuits (© OpenStreetMap, ODbL), la police (Barlow, OFL), les drapeaux (flag-icons, MIT),
Godot (MIT) et godot-cpp, le multijoueur (webrtc-native et ses bibliothèques, le protocole PeerJS), la
version Steam (GodotSteam, Steamworks) — puis les 101 composants qu'embarque Godot, chacun avec sa licence,
lus dans le moteur (`Engine.get_copyright_info`). C'est le seul endroit du jeu qui crédite : la ligne de la
musique, au bas des réglages, en est partie. Les sons générés pour le jeu (le démarrage, les commentaires de
l'abandon) n'ont pas de crédit. Au thème des réglages, par-dessus eux (en course aussi,
depuis la pause). Le détail de ce que chaque licence exige : `LICENCES.md`. `tests/reglages_photo.tscn`
les photographie.

- **Le menu** : cinq modes, avec les symboles de Bruno (une manette pour la course rapide, la coupe
  du championnat, deux manettes pour le multijoueur) ; le championnat en cours le dit.
- **Le paddock sur un seul écran** (course rapide, contre-la-montre, entraînement) : la carte du
  circuit et son chrono (la fiche et les chronos), la voiture et ses livrées, trois pastilles, et en
  bas « Réglages » et EN PISTE. Le circuit, le garage (cinq barres sur une échelle commune aux 35
  voitures), les réglages, la difficulté et le freinage s'ouvrent en feuilles, qui se ferment par
  « Fermer », d'un geste vers le bas, en touchant le voile ou par le retour de l'appareil.
- **Le championnat**, sur le moteur du jeu (`Championnat`) : son écran de départ (la voiture, sa
  catégorie fait le barème ; le calendrier de dix courses au plus ; les séances à la minute ; la
  grille), puis son paddock (la course du calendrier, le garage limité à la catégorie, « Classement »
  en bas) ; l'arrivée montre la course puis le classement avec les places gagnées ou perdues ; après
  la dernière, le podium. À égalité de points, le plus de victoires passe devant, puis de deuxièmes
  places, etc. ; puis celui qui a fini devant l'autre à la dernière course ; puis la clé du pilote :
  le même ordre sur tous les écrans d'une table (avant, à égalité parfaite, chaque écran mettait son
  pilote devant). Les places de chaque course sont gardées dans le championnat lui-même
  (`Championnat.attribue`, `places`) ; `tests/egalites.tscn` le vérifie. Il est gardé dans
  les réglages (`championnatTel`) et survit à la fermeture du jeu.
- **Le podium, en cartes** (`scripts/ui/podium.gd`, la maquette de Bruno) : le bandeau « CHAMPIONNAT /
  CLASSEMENT FINAL » avec le drapeau du dernier circuit et le logo, puis une carte par pilote — sa
  voiture dans sa livrée (celle de la dernière course), son nom, ses points. P1 au rang rouge, plus
  grande, avec ses lauriers ; P2 et P3 dans leur onglet noir, argent et bronze ; la carte du joueur a un
  liseré doré. Les lauriers et les fonds des cartes sont les images de Bruno (`images/interface/
  lauriers.webp`, `carte-p1..3.webp`) ; un fond est coupé en trois bandes (`Podium.COUPES`) : le décor
  du haut et la bande des points gardent leurs proportions, seul le milieu crème s'étire à la hauteur
  de la carte. Les traits de vitesse partent sous la roue arrière, jamais plus bas : le bas de la roue
  arrière de chaque vignette est relevé par `outils/roues-vignettes.py` (`donnees/roues-vignettes.json`,
  à relancer quand une vignette s'ajoute). Couché (ordinateur, téléphone en paysage : `Resultats`), les
  trois côte à côte, P1 au milieu ; debout (`ResultatsTel`), P1 en haut, P2 et P3 dessous. En bas, MENU
  (à la table : la table) et CLASSEMENT COMPLET, qui revient au classement de la course et du
  championnat. Les images se chargent avant le dessin (`Podium.donnees`, `Podium.drapeau`).
  `tests/podium_photo.tscn` le photographie dans les trois cadrages.
- **Le multijoueur**, sur les mêmes tables que le jeu web : la table est le paddock, avec la barre des
  pilotes ; deux formats, la course (sans IA, c'est le format « duel » de la table) et le
  contre-la-montre ; l'hôte (★) n'a pas de « Prêt » : Départ le vaut. Le championnat de la table se
  prépare (calendrier, séances) et part au Départ ; en contre-la-montre, chaque manche est une séance
  de qualifications dont le meilleur tour fait les points (`clm` dans le championnat ; proposé
  seulement quand tous les pilotes ont la version Godot, le jeu web ne le connaissant pas).

| | ce qui est vérifié |
|---|---|
| `tests/tel_photo.tscn` | chaque écran solo photographié, et deux courses de championnat menées jusqu'au podium |
| `tests/table_tel_photo.tscn` | la table sur une salle factice (deux amis simulés) : hôte, duel, championnat de table en course et en contre-la-montre, invité |
| `tests/championnat_clm.gd` | les séances du championnat de contre-la-montre et ce qui compte au classement |

```
GRIP_TACTILE=1 xvfb-run -a -s "-screen 0 1170x1992x24" godot --path godot --resolution 1170x1992 res://tests/tel_photo.tscn -- <dossier>
GRIP_TACTILE=1 xvfb-run -a -s "-screen 0 1170x1992x24" godot --path godot --resolution 1170x1992 res://tests/table_tel_photo.tscn -- <dossier>
```

`GRIP_LANGUE=en` les fait en anglais (les images du devlog #5, `itch/devlog-5/`, en viennent). Hors de la
course, l'écran ne se redessine que s'il change (la batterie) : `tel_photo` coupe ce mode à chaque image
pour que ses photos suivent. `GRIP_TEL=0` rend les écrans d'avant au téléphone, pour leurs
essais (`tests/paddock_tel_photo.tscn`, `tests/salon_tel_photo.tscn`, `tests/paddock_doigt.tscn`…).

## La physique est la même : la preuve

```
node tools/godot-exporte.js                                   # depuis la racine du dépôt
godot --headless --path godot --script res://tests/parite.gd
```

Le jeu web enregistre trois parcours de la voiture du joueur seule, chacun avec ses commandes pas à pas :

- **propre** : 190 s, levier changé toutes les sept secondes ;
- **brutal** : 90 s pied au plancher, avec sorties, rails, moteur calé et retour en piste ;
- **hasard** : 90 s de commandes tirées au sort.

Godot rejoue les mêmes commandes et compare :

| parcours | pas | pire écart sur un pas | course libre : pire écart de position | sorties | chocs |
|---|---|---|---|---|---|
| propre | 22 800 | 1,1·10⁻¹³ | 0,36 nanomètre | 0 / 0 | 0 / 0 |
| brutal | 10 800 | 1,0·10⁻¹³ | 0,9 picomètre | 7 / 7 | 7 / 7 |
| hasard | 10 800 | 0,8·10⁻¹³ | 1,7 picomètre | 5 / 5 | 3 / 3 |

Pourquoi l'écart n'est pas tout à fait nul : Godot et le navigateur n'arrondissent pas sinus,
arc-tangente et exponentielle de la même façon. Ils diffèrent à la dernière décimale dans 3 à 18 %
des cas, mesuré sur 200 000 tirages. `Math.hypot` est, lui, reproduit exactement : celui de V8 somme
avec compensation, et un simple `sqrt(x² + y²)` différait dans un tiers des cas. Même dans la
course la plus chahutée, l'écart reste sous le milliardième de millimètre, et aucune décision ne
change : ni sortie de piste, ni choc, ni tour compté.

Puis **une course entière** : dix voitures, l'IA en difficulté normale, deux tours, contacts et
drapeaux. Le hasard est tiré d'un même générateur (xorshift32) des deux côtés, et le joueur rejoue
les commandes enregistrées. Résultat sur 27 567 pas :

- les mêmes tours, les mêmes arrivées et le même classement ;
- les temps sont les mêmes à 3·10⁻¹⁴ s près ;
- le hasard est au même point à la fin ;
- l'écart de position ne dépasse jamais 1,3 mm : les arrondis du sinus finissent par jouer dans les
  contacts, sans jamais changer une décision.

## La physique en C++

La course existe en deux langages, qui donnent la même course :

- **en GDScript** (`scripts/voiture.gd`, `scripts/course.gd`) : la référence lisible, et le
  repli quand le moteur C++ manque ;
- **en C++** (`natif/src/`, une GDExtension) : la même transcription, dans le même ordre
  d'opérations, pour l'ordinateur, le téléphone, et le navigateur.

L'écran de course prend le moteur C++ quand il est là (`CourseNative`) et revient à GDScript
sinon. La grille, le classement, les résultats et le guide restent en GDScript. Seuls les pas de
1/120 s passent en C++, et l'état des voitures est relu après chaque pas pour les écrans.

Le test de parité vérifie les deux contre le jeu web :

| | GDScript | C++ |
|---|---|---|
| une voiture seule, par pas | 136 µs | 1,2 µs |
| course à dix voitures, par pas (relais vers les écrans compris) | 1 708 µs | 71 µs |
| écarts au jeu web | ceux du tableau plus haut | les mêmes, au dernier chiffre près |

À 120 pas par seconde, une course à dix voitures prend donc moins de 1 % d'un cœur en C++, contre
12 % en GDScript.

Le C++ est compilé avec `-ffp-contract=off`. Sans cela, le compilateur fusionnerait sur les
processeurs ARM des téléphones des multiplications-additions en une seule instruction, et les
arrondis ne seraient plus ceux de GDScript ni du jeu web.

```
bash natif/construit.sh [linux|windows|android|web|tout]
```

Il compile contre l'interface que NOTRE Godot exporte (`--dump-gdextension-interface-json`,
`--dump-extension-api`, rangées dans `/root/godot/api-<version>`), pas contre celle que godot-cpp livre
avec sa branche : celle-ci avait pris de l'avance, et la bibliothèque faisait sauter la pile dès son
chargement (« stack smashing detected », dans `grip_init`).

Ce script reconstruit les bibliothèques de `natif/bin/`, qui sont gardées dans le dépôt : on n'a
besoin d'aucun outil C++ pour jouer ni pour exporter le jeu. Elles existent pour Linux, Windows
(MinGW, sans autre dépendance que les DLL système), Android arm64 (NDK r27) et le navigateur.

**Dans le navigateur**, le C++ est un module WebAssembly (`libgrip.web.template_release.wasm32.nothreads.wasm`)
chargé par le modèle d'export « dlink » de Godot (`variant/extensions_support=true` dans l'export Web) :
le moteur du jeu sort alors en deux morceaux, `index.wasm` et `index.side.wasm`. Le module doit être
construit par la version d'Emscripten qui a construit Godot (4.0.20 pour la 4.7.2 ; la console l'écrit au
lancement). Mesuré dans Chromium en iPhone émulé, dix voitures à Spa : un pas de course coûte 0,21 à
0,26 ms en C++, 2,2 à 2,4 ms en GDScript — de quoi rendre au téléphone 4 ms de chaque image à 60 i/s.
Le championnat et les courses en ligne restent en GDScript, partout. Le sinus de la bibliothèque
d'Emscripten (musl) est celui qu'utilisait déjà le GDScript du navigateur.

La version web se publie par `bash outils/publie-web.sh` (export, puis copie dans `essais/godot`).
Le script corrige au passage le service worker que Godot écrit : il remplissait son cache à travers le
cache HTTP du navigateur (dix minutes chez GitHub Pages), et un téléphone pouvait garder la page neuve
avec le moteur d'avant — « GDExtension libraries are not supported by this engine version ». Il va
maintenant chercher ses fichiers sur le réseau et remplace l'ancien dès qu'il est installé ; la page,
si elle tombe malgré tout sur ce mélange, vide ses caches et se recharge une fois.

**La version web s'installe**, comme le jeu web (une application de l'écran d'accueil, en plein écran) :
le script donne au manifeste le nom de GRIP (« GRIP Recette » en recette), sa description et ses
couleurs, ajoute l'icône de 192 que Chrome demande, et pose dans la page le titre et les balises
d'Apple (`apple-mobile-web-app-*`). Au téléphone, « Installer le jeu » ouvre l'écran du jeu web
(`scripts/ui/tel/installer_tel.gd`) : pourquoi, les étapes de l'iPhone et d'Android avec les icônes du
téléphone, et le bouton « Installer GRIP » quand Chrome propose l'installation directe. Pour le
photographier hors navigateur : `GRIP_ECRAN=installer GRIP_PLATEFORME=ios|android GRIP_INVITATION=1`
avec `tests/accueil_photo.tscn`.

**La mémoire de la page** : un iPhone recharge un onglet qui prend trop de mémoire, surtout quand on
passe dans une autre application (pour envoyer le code de la table, par exemple). `outils/essai-endurance.cjs`
fait une longue partie en ligne (un ordinateur hôte, un iPhone invité, un championnat avec l'IA en
pilote automatique) et relève toutes les 20 s le tas du moteur, les tampons et le tas JavaScript (après
le ramasse-miettes), et ce que Godot compte (textures, mémoire vidéo, objets, nœuds orphelins). Deux
fuites, et des images gardées à vie :

- **les numéros des objets WebGL** : le moteur crée et détruit quelque 2 700 objets WebGL par seconde en
  course (tampons, VAO, textures, framebuffers, fences) ; Emscripten leur donnait à chacun un numéro neuf,
  jamais repris, et ses tables JavaScript s'allongeaient d'autant — environ 2 Mo de plus par minute de
  jeu, sans fin. `outils/publie-web.sh` corrige `index.js` à la publication : les numéros des objets
  détruits resservent (OpenGL le permet). Le compteur ne bouge plus en course, le tas JavaScript non plus ;
- **les sons** : refaits à chaque course (les bruits, les bips, les prises du moteur), ils devenaient
  chacun un tampon de la Web Audio que la page ne rendait pas, environ 8 Mo par course ; ils sont faits
  une fois et repris (`Son._garde`) ;
- la course rend les vignettes (33 Mo dans la carte graphique), les images des circuits et les drapeaux
  (`Style.libereMenus`, `Paddock.libereImages`) ; le premier menu qui les veut les recharge
  (`Paddock.precharge`) : en course, 29 Mo de textures au lieu d'environ 105 ;
- les drapeaux, des SVG de 640 × 480 affichés à 36 points au plus, s'importent au quart : 0,9 Mo au
  lieu de 14 ;
- les images des circuits s'importent à 720 de côté au plus (elles s'affichent sur moins) ;
- la page dessine à deux pixels par point au plus (`html/head_include`), et ne garde plus les décors
  dans ses sauvegardes (voir plus haut).

`tests/textures_course.tscn` liste les textures du salon, de la course et du retour au salon
(`GRIP_SALON=1`).

**Le son du navigateur : par échantillons** (le réglage de Godot pour le web). Godot confie chaque son à la
Web Audio du navigateur : aucun retard. Un jour durant, le jeu a mélangé lui-même (la lecture « Stream »),
pour se garder d'un défaut de Safari sur iPhone avec les sons rejoués sans fin (godotengine/godot#116750) ;
mais le son arrivait un bon quart de seconde après l'image (« très décalé, dur à suivre », Bruno). Retour
aux échantillons, avec deux garde-fous : un même son n'est pas relancé plus d'une fois tous les 80 ms
(`Son.joue`), et les sons d'une course sont faits une fois (`Son._garde`). La boîte noire dira si Safari
recharge encore.

**La batterie** : hors de la course, le jeu ne redessine que ce qui change (`OS.low_processor_usage_mode`,
posé à chaque changement d'écran dans `App.aller`) ; un menu immobile ne coûte presque plus rien, un
défilement reste fluide. La course se redessine à chaque image, à deux pixels par point au plus.

**L'avis « La page s'est arrêtée » n'est plus montré** (0.57.5, à la demande de Bruno) : la boîte noire continue
de noter, mais le jeu ne l'affiche plus au lancement (on la lit, au besoin, dans le stockage de la page :
`grip-arrets`). **La boîte noire** (`web/boite-noire.js`, `scripts/boite_noire.gd`) : pour savoir pourquoi la page s'arrête
sur un téléphone qu'on n'a pas sous la main. Toutes les deux secondes, la page note sur l'appareil
(localStorage, rien ne part) où elle en est : au premier plan ou en arrière-plan, la mémoire du moteur, le
compteur des objets WebGL, et ce que le jeu fait (écran, course, table, textures, son, images par
seconde), avec ses derniers événements (arrière-plan, retour, fermeture, contexte WebGL perdu, erreurs).
Une fermeture normale le dit ; au lancement qui suit un arrêt net, le jeu affiche ce relevé par-dessus
tout, jusqu'au toucher (le temps d'une capture) : « arrêtée net, à l'écran, en plein jeu » (Safari l'a
relancée : mémoire ou plantage) ou « arrêtée en arrière-plan » (iOS a repris sa mémoire). Les huit derniers
restent dans `grip-arrets`. Vérifié dans Chromium en tuant le processus de la page en course, puis en
arrière-plan : les deux sont reconnus ; une page quittée normalement ne l'est pas.

**Le jeu hors ligne** (`scripts/hors_ligne.gd`, comme `js/maj.js` du jeu web) : l'écran titre propose de
tout télécharger pour jouer sans réseau, avec la taille (le moteur, environ 85 Mo, et les décors des
quatorze circuits, environ 66 Mo) ; « Non merci » ne le repropose plus, et la ligne « Jeu hors ligne »
des réglages garde le bouton pour télécharger ou supprimer. Rien ne se télécharge sans accord : le
moteur va dans le cache du service worker de Godot (`web/hors-ligne.js`, posé dans la page par
`outils/publie-web.sh`), qui ne l'y range lui-même qu'une fois l'accord donné (la marque
`grip-hors-ligne`) et le reporte d'une version à la suivante ; les décors vont dans le cache
« GRIP-decors », là où le service worker range ceux qu'une course reçoit. Accepté, le jeu se complète tout seul au lancement
suivant quand il manque quelque chose (une nouvelle version, un décor revu). Pour photographier les
états sans navigateur : `GRIP_HORS_LIGNE=absent|installation|pret|erreur|indisponible`.

La version Android n'a pas encore tourné sur un téléphone. Sa bibliothèque mathématique (bionic)
n'arrondit pas le sinus exactement comme celle de Linux : on retrouvera donc des écarts du même
ordre qu'entre Godot et le navigateur, que le test de parité montre sans effet sur la course.

## Le décor : du jeu web à la carte graphique

```
node tools/godot-exporte.js                                         # circuits, catalogue, références
NODE_PATH=$(npm root -g) node godot/outils/capture-voitures.js       # dessins des voitures
NODE_PATH=$(npm root -g) node godot/outils/capture-decor.js spa [--verifie]
node godot/outils/maille-decor.js spa
node godot/outils/sons.js                                           # boucles du moteur en Ogg
```

Cela se fait en deux étapes.

1. **La capture** (`outils/capture-decor.js`, `outils/enregistreur.js`)
   - Le jeu s'ouvre dans Chromium. Les deux passes de dessin du monde fixe sont rejouées sur un faux
     canevas qui note chaque forme remplie, chaque trait et chaque image, en mètres.
   - Ce sont les mêmes passes que `js/static-backdrop.js` découpe déjà.
   - Le texte des panneaux devient une petite image. Les images vont dans un atlas unique de 4096 × 1024.
   - Avec `--verifie`, la même vue est peinte deux fois, par le jeu puis à partir des ordres notés. Elles ne
     diffèrent que sur 0,01 % des pixels.
2. **Le maillage** (`outils/maille-decor.js`)
   - Chaque ordre devient des triangles avec la sémantique du canevas : règles de remplissage, traits
     avec jonctions et bouts, tirets (les pneus sont des tirets nuls), découpes.
   - Le tout est rangé en carreaux de 64 m, sans recouvrement. Dans un carreau, les triangles gardent
     l'ordre du peintre.
   - Les couches à part : le tablier d'un croisement (Suzuka) passe par-dessus les voitures qui roulent
     dessous, les passerelles par-dessus toutes.
   - Pour un circuit, cela donne 240 000 à 475 000 triangles, en 144 à 663 carreaux, soit 3 à 6 Mo
     compressés.
   - À l'écran, il y a environ 35 appels de dessin et 6 000 à 30 000 triangles par image.

Le résultat est le rendu du jeu web, mais peint par la carte graphique, net à tous les zooms, sans
rien redessiner image par image.

## Le multijoueur

Il y a deux réseaux, selon la version :

- **La version Steam** ouvre sa table sur les deux réseaux à la fois (`scripts/reseau/salle_pont.gd`) :
  - un salon Steam marqué du code (`salle_steam.gd`) : amis, invitations, relais de Valve ;
  - et la table de l'annuaire PeerJS sous le même code : le jeu web et les autres versions de Godot
    s'y assoient ;
  - l'hôte relaie les présences d'un réseau à l'autre ; un invité Steam qui tape un code cherche un
    salon Steam, puis une table de l'annuaire. Joueurs Steam et hors Steam courent ensemble.
- **Toutes les autres versions** (navigateur, Windows hors Steam, téléphones) s'assoient aux tables
  du jeu web (`scripts/reseau/salle_rtc.gd`) :
  - même annuaire PeerJS et même WebRTC ;
  - même code à quatre lettres, mêmes formules : course, duel, contre-la-montre.

Au-dessus du réseau, c'est le code du jeu web, transcrit ligne pour ligne :

| | |
|---|---|
| `scripts/reseau/net.gd` | la table, le salon, la grille gelée par l'hôte (js/net.js) |
| `scripts/reseau/net_link.gd` | l'aller-retour et l'horloge de l'hôte (NetLink) |
| `scripts/reseau/net_drive.gd` | la course : chacun simule sa voiture, l'hôte l'IA, les contacts, l'arrivée (NetDrive) |
| `scripts/reseau/race_broadcast.gd` | le relevé de course envoyé avec le classement |
| `scripts/reseau/binarypack.gd` | BinaryPack, le format des messages de PeerJS |
| `scripts/reseau/course_en_ligne.gd` | la course d'une table : grille des humains, IA tirée à la graine du départ |
| `scripts/ui/salon.gd` | l'écran : ouvrir, rejoindre, regarder ; réglages de l'hôte, voiture, prêt, départ |
| `scripts/spectateur.gd` | le spectateur (js/spectator.js) : cinq vues, choix du pilote, classement et chronos |

Les messages sont ceux du jeu web, octet pour octet :

- les présences et les paquets de course (protocole 4) ;
- les états de 40 octets (`driveEncode`) ;
- les drapeaux et le relevé.

La grille de l'IA est tirée au même générateur que `makeRoster`, avec la graine du coup d'envoi.

**La tôle en ligne** : l'état de 40 octets ne porte que le niveau des dégâts ; les bosses (l'enfoncement
des huit zones) et l'abandon passent avec les métadonnées de chaque voiture (`NetDrive.driveMeta` :
« enf », « ab », que le jeu web ignore) — l'écran qui pilote la voiture les envoie, l'hôte les relaie à
toute la table. Sans cela, la voiture d'un autre restait lisse, et la vie à zéro ne faisait pas
d'abandon en ligne (il était réservé au solo). Seul l'écran qui pilote une voiture décide de son
abandon ; les autres l'apprennent (`Voiture.netRemote`). La course se termine sept secondes après que
tous les pilotes humains sont arrivés ou ont abandonné.

**Fin de course** (solo comme en ligne, C++ comme GDScript) : le premier qui passe la ligne, quel qu'il
soit, lance trente secondes ; le tableau de bord montre le damier et les secondes qui restent
(`Course.resteArrivee`, `Hud._damierArrivee`), rouge et battant sur les dix dernières, avec un bip par
seconde. La course se termine à zéro, ou dès que tout le monde est arrivé (en ligne : tous les
humains). Les voitures arrivées roulent seules au ralenti (54 km/h) ; la course finie, elles roulent
encore jusqu'aux résultats (`Course._roueLibre`) au lieu de se figer. L'IA qui n'est pas arrivée voit son
arrivée projetée au rythme qu'elle tenait (avant, le reste de sa course se simulait d'un bloc et les
voitures sautaient à l'écran) ; un joueur pas arrivé reste non classé. Une voiture arrivée est classée :
un choc pendant son tour au ralenti ne la fait plus abandonner (`Voiture._abandonne`, `abandonne()` en C++).

**Retour au salon** : la course finie, chacun repasse « pas prêt » tout de suite (`App.finSession`) ;
l'hôte ne peut plus lancer la suivante pendant qu'un invité regarde encore ses résultats (il restait
« prêt » de la course d'avant, et se retrouvait coincé au salon pendant que les autres couraient). Et
si une course est malgré tout partie, l'invité qui revient le voit écrit et reprend à la suivante
(`Net.goJoue`). `outils/essai-fin.cjs` vérifie tout cela pour de vrai : bosses vues chez l'hôte,
abandon et DNF chez les deux, compte à rebours de l'arrivée, hôte bloqué tant que l'invité n'est pas
revenu, manche 2 partie avec lui. Au salon de l'ordinateur, comme au téléphone, PRÊT passe au vert,
coché, quand on l'est (avant, le bouton passait au noir en disant « PAS PRÊT ») ; et l'hôte n'en a plus :
il est prêt d'office, Départ le vaut (avant, il devait se redire prêt avant chaque course).

**Les points** : seulement en course (`Course._classe`) — ni en essais libres, ni en qualifications, ni en
séance chronométrée ; le championnat donne les siens (`Championnat.attribue`, la pole en GT, les manches
du contre-la-montre). L'invité recevait l'état « finie » de l'hôte à chaque paquet et se reclassait en
mettant les points d'une course, même après des essais libres : il garde maintenant son classement quand
l'ordre n'a pas bougé (`Course._classeRecu`).

**La table qui revient** (`scripts/reseau/reprise_table.gd`, `Net.reprend`). Une page qui recharge
en pleine table (un téléphone à court de mémoire, Safari qui relance un onglet, une application qui
plante) ne perd plus la table ni son championnat :

- chaque écran garde sa table sur l'appareil (dans le navigateur, le localStorage de la page, qui s'écrit
  tout de suite ; `user://` n'y est recopié qu'après coup, et une page morte juste après une manche
  revenait avec la table d'avant ; hors navigateur, `user://table.bin`), à chaque changement et toutes les
  cinq secondes : le code, hôte ou invité, son identité (`pid` : le championnat range ses pilotes par
  elle, et l'hôte ne relance une manche qu'avec la même grille), son nom, sa voiture ; l'hôte, les
  réglages de la table, le championnat, et les points d'une course finie qu'il n'a pas encore portés au
  classement. Quitter la table l'efface ; au-delà de dix minutes, elle ne se reprend plus ;
- au lancement, le jeu va droit au salon et la reprend : l'hôte rouvre le même code avec ses réglages
  et son championnat (il réessaie tant que l'annuaire tient encore l'ancienne page), l'invité revient
  avec la même identité et la même voiture. Trois minutes au plus ; « Abandonner » y renonce ;
- l'invité qui ne voit plus l'hôte (sa liaison fermée, ou plus un mot depuis 10 s au salon, 25 s en
  course) sort de la course, l'attend au salon (« Ta table revient ») et revient seul dès qu'il a rouvert ;
- revenu en pleine course, on attend la suivante, sa place au championnat gardée ; la course finit
  sans lui. Une course que l'hôte perd en rechargeant est recourue.

Les joueurs du jeu web n'ont pas cette reprise : si l'hôte Godot recharge, ils rentrent à nouveau le
code, et gardent leur place (leur identité ne change pas tant que leur page ne recharge pas).
`outils/essai-reprise.cjs` le vérifie pour de vrai — deux pages Godot web (un ordinateur, un iPhone),
un annuaire PeerJS local, un championnat de deux manches : l'invité recharge en pleine course, puis
l'hôte au salon ; la table, les identités et le championnat reviennent, et la manche 2 part.

**Le spectateur** (`scripts/spectateur.gd`, d'après js/spectator.js et docs/spectateur) regarde la
course sans piloter, sans rien mettre en pause. Il entre à la table quand il veut, même en pleine course
ou en pleine séance, et la regarde aussitôt ; après le drapeau, il suit l'hôte : l'hôte revenu à la
table, ou déjà reparti, il quitte les résultats de lui-même et le rejoint (`Net.suitHote`). Son
horloge suit la séance : en course, « COURSE » et le temps couru ; en essais libres ou en
qualifications, le nom de la séance et le temps qui reste, comme le tableau de bord des pilotes (avant,
« COURSE » et le temps écoulé, même en essais).
`outils/essai-spectateur.cjs` vérifie, à trois écrans, l'arrivée en pleine séance, les essais sans points,
le spectateur qui suit l'hôte, et le même classement du championnat partout. Un panneau en haut à gauche porte :

- **la vue** : Réalisateur (circuit complet, bataille suivie, duel, huit secondes chacun ; il cible
  d'abord une sortie ou un moteur coupé, sinon la bataille la plus serrée), Suivi pilote, Circuit
  complet (repères numérotés aux couleurs des pilotes, cadré à côté du panneau), Caméras fixes (la
  ligne et les virages les plus serrés), Duel (le pilote et celui qui le précède) ;
- ◀ ▶ pour changer de pilote, ou de poste en caméras fixes ; toucher un nom, un repère du circuit
  ou de la minicarte suit ce pilote ;
- le classement avec l'écart au leader ; **CHRONOS** ouvre le chronométrage : leader, précédent,
  dernier tour (× s'il est annulé), meilleur tour, tour en cours ; en portrait, le circuit complet
  l'ouvre d'office ;
- **QUITTER** quitte la table.

Au clavier : flèches et Échap (chronos) ; à la manette : LB/RB ou la croix, A (vue), X (chronos).
Les temps arrivent de l'hôte avec le relevé (`race_broadcast.gd`) ; en suivi ou en duel, le
spectateur demande le détail des voitures autour de celle qu'il regarde (`net.focus`).
`tests/spectateur_photo.tscn` en fait les photos et vérifie les touchers, sans réseau :
`GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 390x844 tests/spectateur_photo.tscn -- <dossier>`.
Le bilan de course partagé du jeu web (régularité, graphique des positions) n'est pas encore porté.

**Les essais**

| | ce qui est vérifié |
|---|---|
| `tests/binarypack.gd` | BinaryPack écrit et relit les mêmes octets que la bibliothèque de PeerJS (58 cas) |
| `tests/roster.gd` | la grille de l'IA est celle du jeu web pour la même graine |
| `tests/salle_annuaire.gd` | ouvrir une table dans un annuaire PeerJS, et le refus d'un code pris |
| `tests/salle_steam.gd` | deux Godot, un faux Steam, duel et course avec l'IA : même classement des deux côtés |
| `tests/salle_pont.gd` | l'hôte Steam (salon et table à code), un ami Steam et un joueur hors Steam : chacun voit les deux autres, même classement sur les trois écrans |
| `outils/essai-croise.js` | la version web de Godot et le jeu web dans Chromium : salon, puis duel et course avec l'IA, Godot hôte puis web hôte ; même classement au millième |
| `outils/essai-reprise.cjs` | deux pages Godot web et un championnat : l'invité puis l'hôte rechargent, la table et le championnat reviennent |
| `outils/essai-croise.js … natif:godot` | la même chose avec Godot hors navigateur, et l'extension WebRTC officielle |
| `tests/rtc_boucle.gd` | deux connexions WebRTC natives reliées à la main : le canal de données passe |

```
npx peerjs --port 9000 --host 127.0.0.1                     # un annuaire local
NODE_PATH=$(npm root -g) node godot/outils/essai-croise.js <recette> godot/exports/web <peerjs.min.js> /tmp/croise course
NODE_PATH=$(npm root -g) node godot/outils/essai-croise.js <recette> natif:godot <peerjs.min.js> /tmp/croise-natif course
```

**Ce qu'il faut ajouter**

- **Sur ordinateur et téléphone, WebRTC vient de l'extension officielle de Godot**
  (godotengine/webrtc-native 1.2.2), dans `addons/webrtc_native` : Windows, Linux et Android.
  - Godot hors navigateur a couru contre le jeu web, salon et courses, hôte et invité : même
    classement au millième.
  - `bash godot/outils/webrtc.sh` réinstalle l'extension complète (Mac, iPhone, ARM…).
- **La version Steam demande :**
  - l'extension GodotSteam 4.24 (codeberg.org/godotsteam), dans `addons/godotsteam` (Windows ; le
    Steam Deck lance la version Windows) — `bash godot/outils/godotsteam.sh` réinstalle tout ;
  - l'identifiant de l'application GRIP sur Steam (`grip/steam_app_id`, 480 en attendant, l'application d'essai de Valve) ;
  - le préréglage d'export « Steam (Windows) », qui pose l'étiquette `steam`.

  Elle n'a tourné que contre le faux Steam de `tests/salle_steam.gd`.
- **Le canal.** Les tables sont celles de la recette du jeu web (`grip/canal`). Une version vendue
  prendra « prod ».

## GRIP Rallye (branche claude/grip-rally)

Un contre-la-montre sur la terre (Bruno : « en contre-la-montre ; il faut que le terrain glisse pour
faire du drift comme en rally ; sur une piste seulement pour le moment »), devenu SLOTLESS RALLY : l'accueil
de Bruno propose RALLYE (un rallye complet contre l'IA, `scripts/rallye_complet.gd`), CONTRE-LA-MONTRE (une
spéciale) et MULTIJOUEUR ; les deux premiers passent par le garage (onze voitures de rallye en quatre
catégories, `donnees/rallye-voitures.json`) puis le choix des rallyes et des spéciales (`scripts/ui/choix_speciale.gd`,
plus bas) : les 17 vrais rallyes et les trois premières spéciales — la forêt du croquis de Bruno,
Monte-Carlo, la neige (`Rallye.SPECIALES`). Pas de paddock (« Paddock » et « Quitter » ramènent au choix
des spéciales), des records à part pour chaque spéciale, chaque voiture, le jour et la nuit
(`recordsRallye`), pas de tableau mondial, et le moteur GDScript (la terre n'est que dans Course). L'ancien
rallye (Stand de frites, `Rallye.CIRCUIT`) n'a plus de carte à l'accueil.

- **La physique de la terre** (`scripts/rallye.gd`, `Voiture.terre` ; la carte ANCIEN RALLYE) : moins d'adhérence, un pic de glissement plus
  tardif, l'arrière qui perd de sa tenue quand il patine, une adhérence qui chute moins au-delà du pic,
  plus de braquage pour contre-braquer, un frein qui ne tient pas plus que le sol ; hors de la route,
  tout est meuble, et sortir n'annule pas le tour. Réglé sans rendu (`tests/rallye.gd`, GRIP_TERRE pour
  essayer d'autres valeurs) : 106 à 108 s au tour contre 93 sur le bitume, 8° de dérive moyenne en
  virage (2,6 sur le bitume), 37 s par deux tours au-delà de 10°, sans tête-à-queue.
- **Le pivot avant le virage** (Bruno : « comme on est en dérapage, il faut que la voiture commence à
  tourner avant le virage ») : sur la terre, le braquage automatique vise plus loin (`Rallye.VISEE`) et
  anticipe la courbure qui arrive dans `Rallye.ANTICIP` secondes, avec plus de poids (`Rallye.FF`) :
  la voiture entre dans les virages tournée de 13° vers l'intérieur au lieu de 9°, des tours de 104 s
  au lieu de 111, deux fois moins de chocs (`tests/rallye.gd`, « tournée à l'entrée »).
- **La pointe aimantée** (Bruno : « au niveau pilotage ça ne fonctionne pas, on n'a pas le feeling rally, les
  épingles au frein à main… mon idée serait d'aller vers du plus slot racing, avec une aimantation de la pointe
  avant de la voiture pour forcer les gros drifts », puis, sur la première version : « on dirait que c'est
  scripté, la voiture se lance sur le côté de manière très artificielle ») : la carte RALLYE. Une voiture de
  slot en vraie physique (`Voiture._pointe`, réglages dans `scripts/rallye.gd`) : la pointe avant est tenue
  sur la trajectoire idéale comme le guide dans sa rainure, la caisse est libre derrière elle — sa masse, son
  élan, sa rotation. Le guide ne pousse que de côté, et ce qu'il retient est calculé (ce qu'il faut pour que
  la pointe suive la ligne), jamais imposé à la caisse. Plus aucun coup de pouce scripté : la dérive vient de
  la force centrifuge, qui pousse l'arrière dehors, et des pneus arrière, qui le retiennent tant qu'ils
  peuvent. Plus vite dans le virage, plus l'angle est grand (il se pose là où les pneus équilibrent la force) ;
  pied levé, le poids passe à l'avant (`TRANSFERT`) et le frein moteur prend de l'adhérence aux roues arrière
  (`FREIN_ARR`) : l'arrière part, la voiture pivote autour de son nez à l'entrée des épingles ; à fond, les
  roues arrière transmettent la poussée et tiennent moins de côté (l'ellipse d'adhérence, `TRACTION`,
  `MOTEUR`). Les roues avant suivent la trajectoire et contre-braquent d'elles-mêmes ; le pilote freine la
  rotation de la caisse (`RATTRAPE`), pour qu'elle ne balance pas d'un côté à l'autre.
- **Le virage qui vient** (Bruno : « il faut quand même prendre en compte le virage qui arrive pour préparer le
  comportement adéquat de la voiture, sinon on n'aura pas des coups de frein à main quand il faut ») : le
  pilote regarde la route sur une demi-seconde (`ANGLE_AVANCE`). Plus le virage qui vient est serré, plus il
  veut la voiture en travers, de son côté (`ANGLE` : 52° devant une épingle, rien dans un virage à plus de
  70 km/h) ; il fait tourner la caisse au rythme de la route qu'il voit venir (`ANTICIP_P`). Pied levé devant
  une épingle, il tire le frein à main (`FM_PART`, `FM_DUREE`) : un coup sec, les roues arrière bloquent et
  glissent, elles freinent dans le sens où elles glissent et ne tiennent plus de côté — c'est la force
  centrifuge qui emmène l'arrière ; il le relâche la voiture assez en travers, ou dès qu'on remet les gaz.
  Plus en travers que voulu de 15° (`ANGLE_MARGE`), dans un virage rapide pris pied levé à 190 km/h par
  exemple, il contre-braque. Tout cela passe par le volant (un couple limité, `RATTRAPE`), jamais en posant
  la caisse : si les pneus ne suivent pas, elle ne suit pas.
  En travers, les pneus qui glissent freinent et le moteur pousse de biais : trop de dérive coûte du temps.
  Le guide (les roues avant et l'aimant, `AIMANT`) a sa limite : dépassé, la pointe glisse vers l'extérieur ;
  trop loin (`LACHE`), en tête-à-queue ou dans un mur pris vite, elle décroche : la voiture glisse librement,
  puis le guide la reprend là où elle est et la ramène doucement sur la ligne. La jauge GRIP du tableau de bord
  montre ce que le guide retient.
- **La sortie de route** (Bruno : « il a tendance à "rester" en sortie de piste et ne pas revenir en normal même
  après avoir repris la piste. Si la voiture part un peu dans l'herbe pas besoin de tout de suite la
  téléporter ») : décrochée, le pilote braque vers la route (`VOLANT_LIBRE`) au lieu de filer tout droit ;
  reprise dans l'herbe, la ligne visée revient vers la route de biais et même au pas (`RAPPEL_HORS`,
  `RAPPEL_HORS_MIN`) — avant, elle ne revenait qu'à la vitesse de la voiture, qui se traînait dans l'herbe : on
  y restait jusqu'à 11 s, collé à la barrière. L'herbe freine moins (`HERBE_FREIN`) : on en ressort en remettant
  les gaz. Reprise en glissant de côté, la ligne visée part avec la pointe et freine son élan (`RAPPEL_FREIN`) au
  lieu de la tirer d'un coup (ce qui la refaisait décrocher). En travers ou à l'envers, presque arrêtée, le
  pilote la remet dans l'axe sur place, en marche arrière si l'avant regarde hors de la route
  (`MANOEUVRE`) ; un mur, il repart de l'autre côté. Plus de téléportation : seule une voiture coincée gaz
  ouverts pendant 4 s (`BLOQUE_T`) est remise sur la route par le commissaire. Frotter un mur au pas ne fait
  plus ni bruit de choc ni secousse. Loin de la route dans un virage serré, la voiture ne perd plus sa place sur
  la piste (elle se croyait encore dans l'herbe une fois revenue). Mesuré avec un pilote qui arrive 2,2 à 3,5
  fois trop vite partout : en moyenne 107 s par tour et 19 s dans l'herbe, sans aucune téléportation (avant :
  108 s et 21 s, mais jusqu'à 140 s et 58 s dans l'herbe, et 2 à 4 téléportations par tour). À une allure
  raisonnable, rien ne change (93,4 s à 1,4).
  Mesuré sans rendu (`tests/pointe.gd`, un pilote qui ne fait que lever le pied et remettre les gaz ;
  GRIP_POINTE pour d'autres réglages, GRIP_VISE pour un pilote plus ou moins osé) : prudent (1,0), 103 s,
  14° de dérive moyenne en virage, 40° au plus fort des épingles ; 1,2 : 97,6 s, 16°, 46° ; 1,4 : 93,4 s,
  17°, 51° ; le meilleur (1,7) : 89 s, 19°, 58°, toujours sans décrochage ; trop osé (2,0), trois
  décrochages et 90 s. Pareil avec une F1, une GT des années 60 ou 70, un proto : aucun décrochage à une
  allure raisonnable. L'ancienne conduite, pour comparer : 104 s, 7° de dérive moyenne.
- **Les objets du bord de la route** (Bruno : « Il faut qu'il y ait des objets sur les bords de route, arbre,
  tronc, rocher etc, et il doit y avoir de la collision avec. (Et donc ajouter les dégâts) ») : 765 arbres,
  sapins, rochers, troncs couchés et souches (`scripts/objets_rallye.gd`), posés dans l'herbe entre la route et
  les protections — jamais sur une portion de route, à 1,3 m au moins du bord, plutôt près de la route —, tirés
  d'une graine : toujours les mêmes, les records restent comparables. Vus d'en haut (`scripts/objets_vue.gd`) :
  rochers, troncs et souches au sol, sous les voitures ; la cime des arbres par-dessus tout, comme la couche du
  dessus du décor. On les percute comme une protection (`Voiture._objetContact`, la même réponse `_choc`) : le
  rebond, le moteur calé, les bosses, l'abandon au-delà de 100 km/h ; le bois ne fait pas d'étincelles, la
  pierre si. Les dégâts comptent désormais en rallye, en contre-la-montre (la jauge de tôle, la voiture qui
  perd de sa vitesse, l'abandon), sans stands sur une spéciale. Le nez contre un arbre au pas, le pilote
  recule en braquant (`RECUL`, `RECUL_CAP`) et repart de biais, l'obstacle à côté. Mesuré : à une allure
  raisonnable (jusqu'à 2 fois l'adhérence), aucun objet touché ; à 2,2 à 2,8 fois, 2 à 6 chocs par tour et
  28 à 90 % de dégâts ; à 3 fois, un arbre pris à plus de 100 km/h : l'abandon.
- **Les dégâts du rallye, moins déformants mais plus pénalisants** (Bruno : « 45/100 avec cette apparence ce
  n'est pas possible ; ça doit impacter plus la vitesse » ; « enlève l'identification des dégâts : on devrait
  le voir et le sentir sur la voiture ») : plus de jauge à l'écran. La tôle rentre moins
  (`DegatsVue.RALLYE_DOUCEUR` 0,55 et `RALLYE_COURBE` 1,2 : un enfoncement moyen reste léger, l'épave d'un
  abandon reste une épave) ; la voiture abîmée perd plus de pointe et de reprise (`Voiture.DEGATS_RALLYE`,
  0,6 au lieu de 0,35). Sur le croquis (`tests/pointe.gd`, `GRIP_ABIME`), la spéciale de 94 s coûte à
  80/100 3 s (2 avant), à 45/100 11,5 s (5 avant), à 20/100 22 s (9 avant). Les circuits ne changent pas.
  `tests/rallye_photo.tscn` (`GRIP_TOLE=0.55`, et `GRIP_DOUCE=0` pour la tôle d'avant) photographie une
  voiture abîmée d'un côté.
- **Les roues touchées changent la conduite** (Bruno : « pourraient-ils impacter aussi la conduite : le
  glissement, la capacité à tourner si la roue est impactée ») : un choc sur un coin de la caisse touche la
  roue qui y est (`Voiture.roue` : l'enfoncement de son coin, la moitié de celui de son flanc, 40 % de celui
  du nez ou de l'arrière). Dans un virage, la roue de l'extérieur porte la voiture et compte pour 70 %. Une
  roue avant touchée : le guide de la pointe tient jusqu'à 40 % de moins (`ROUE_AVANT`), la voiture tourne
  moins et part large ; une roue arrière : l'arrière tient jusqu'à 55 % de moins de côté (`ROUE_ARRIERE`),
  il glisse plus. L'avant gauche touché, ce sont les virages à droite qui passent mal. Mesuré sur le croquis
  (`tests/pointe.gd`, `GRIP_ROUE=roue:part`, `GRIP_ABIME=0.0001` pour ne pas compter la vitesse perdue) :
  à l'allure prudente (1,2), le pilote reste sous la limite et ne perd presque rien (la voiture dérive plus :
  roue arrière détruite, 15,7 s à plus de 45° au lieu de 9,6) ; à l'attaque (1,7, 86,9 s neuve), sans lever
  le pied plus tôt : l'avant droit à 60 %, 103,1 s, huit décrochages, cinq chocs ; l'avant gauche à 60 %,
  115,3 s, dix chocs (dans les droites) ; l'arrière gauche à 60 %, 91,4 s, un tête-à-queue. Avec la vitesse
  perdue en plus, l'avant droit à 45/100, à l'attaque : 97,4 s au lieu de 95,6 (et deux décrochages) ; à
  20/100, 90,7 s au lieu de 89,9. Seulement la pointe du rallye ; les circuits ne
  changent pas.
- **Les bornes** (Bruno : « les petits plots sur le côté de la route sont trop violents ») : les bornes
  blanches des routes d'asphalte (`ObjetsRallye.BORNE`, tous les 50 m) ne se percutent plus comme un mur
  (le moteur calé, la pointe décrochée, la tôle comme contre un rocher) : la voiture les fauche
  (`Voiture._fauche`). La borne tombe dans le sens où on roule — couchée dans l'herbe, le catadioptre au bout
  (`ObjetsVue` redessine son paquet), on la traverse ensuite ; la voiture y laisse 5 % de sa vitesse
  (`BORNE_ELAN`) et une éraflure (`BORNE_TOLE` : 1 % de tôle à 50 km/h, 3,5 % à 90, 5 % à 130), un « poc »
  de plastique (`Son`, « borne ») et une petite secousse. Une nouvelle course les relève
  (`ObjetsRallye.releve`). `tests/borne.gd` (headless ; la première borne d'une ligne droite où la voiture ne touche rien d'autre, ni un muret avant, ni un arbre juste derrière) la fauche à 90 km/h et compare avec un rocher (−25 %,
  18 % de tôle, moteur calé, pointe décrochée) ; `tests/rallye_photo.tscn` (`GRIP_BORNE=1`,
  `GRIP_SPECIALE=montecarlo-1`) la photographie.
- **Les congères** (Bruno : « les gros blocs de glace qui font des dégâts de fou, ça ne va pas : il faut
  qu'il ralentisse beaucoup, que ça fasse un gros splash de neige qui remplisse l'écran, mais pas de
  dégât ») : les congères des routes de neige (`ObjetsRallye.CONGERE`) ne cabossent plus, ne calent plus le
  moteur, ne décrochent plus la pointe et ne font plus abandonner (`Voiture._congere`).
  - *On la traverse et elle disparaît* (Bruno : « quand on rentre dedans, ça doit supprimer la congère ») :
    la voiture qui y arrive de biais (plus de 10°, `CONGERE_ANGLE`) y entre et la défait. Elle y laisse
    jusqu'à la moitié de sa vitesse (`CONGERE_PLONGEE` : 15 % à peine de biais, 50 % de face), et la neige
    tassée retient presque tout ce qui y entre (`CONGERE_RETIENT`, 85 %) : on ne file pas loin derrière. La
    congère tombe dans `ObjetsRallye.tombees` comme une borne fauchée : plus de collision, et `ObjetsVue` n'en
    dessine plus qu'une tache aplatie et quelques mottes poussées dans le sens où l'on roulait, qu'on
    retraverse sans rien sentir. Une nouvelle course les refait (`ObjetsRallye.releve`). Le fantôme de
    l'entraînement ne les défait pas.
  - *Frôlée, elle tient* : la voiture qui la longe est repoussée sur le côté sans rebond et glisse le long
    de la rangée, freinée tant qu'elle s'y frotte (`CONGERE_FREIN`).
  - *Le splash suit la vitesse* (Bruno : « le splash doit dépendre de la vitesse ; à faible vitesse, pas de
    splash ») : rien sous 25 km/h, le plus gros à 90 km/h (`CONGERE_SPLASH`), un peu plus de face que de
    biais. La force règle tout : la gerbe autour de la voiture (`Effets` : de 8 à 66 mottes, plus loin et
    plus grosses ; les congères suivantes de la même rangée n'en jettent que le quart), la neige plein
    l'écran (`NeigeEcran` : de 6 à 60 paquets collés, qui glissent et fondent en 1,4 s ; sous le tableau de
    bord, le chrono reste lisible), le « fouf » (`Son.joue(nom, fort)`, plus ou moins fort) et la secousse.
    Au plus un splash tous les 0,25 s le long d'une rangée (`CONGERE_NOUVELLE`), sauf s'il est bien plus
    gros (frôlée d'abord, puis prise de face).
  - Mesuré (`tests/congere.gd`, headless, la Subaru) : de biais (25°) à 94 km/h, 29 km/h 0,6 s plus tard
    (−69 %), deux congères défaites, le plus gros splash ; en frottant le long, 62 km/h (−35 %) et le splash ;
    au pas (16 km/h), elle est défaite sans splash. Toujours 0 % de tôle et le moteur qui tourne ; une
    nouvelle course les refait. À 35, 50 et 70 km/h, le splash a une force de 0,36, 0,41 et 0,76.
    `tests/rallye_photo.tscn` (`GRIP_CONGERE=1`, `GRIP_SPECIALE=neige`, `GRIP_KMH=90`) photographie le
    splash.
- **Les onze voitures de rallye revues** (Bruno : « regarde aussi les paramètres des voitures que m'a fait
  ChatGPT et corrige-les au besoin ») : les réglages de jeu se tiennent. L'adhérence, les freins, la pointe,
  la poussée, le retard du turbo (`dcLow` : la Sport quattro et la F40 creuses en bas, la S4 et sa double
  suralimentation presque pas) et la part de l'avant sur les 4×4 sont cohérents entre eux et avec les
  voitures. Trois dimensions étaient fausses. La 959 mesurait 4,50 m au lieu de 4,26 et n'avait pas
  d'empattement : le jeu lui en donnait 2,70 m (60 % de la longueur) au lieu de 2,27. L'Alpine non plus :
  2,31 m au lieu de 2,10. La M1 avait 2,60 m au lieu de 2,56. Corrigées dans `donnees/rallye-voitures.json`,
  avec les sources dans `docs/voitures-rallye-sources.md`. Mesuré (`tests/pointe.gd`, `GRIP_VOITURE`) sur
  les trois spéciales, à l'allure prudente (1,2) : aucune sortie, aucun choc, et le même ordre partout. Sur
  la terre du croquis, Delta S4 97,1 s, 205 T16 97,2, Subaru 98,8, Sport quattro 100,0, 959 101,9, F40 102,5,
  M1 103,6, M3 105,6, Stratos 105,7, Alpine 111,6, Mini 119,0. À l'attaque (1,7), les propulsions à moteur
  central (F40, M1, Stratos) sortent le plus : c'est voulu, elles décrochent plus sec (`cliff`).
- **Les dessins des onze voitures vérifiés** (Bruno : « vérifie aussi les dessins des voitures avec tes
  outils ») : le jeu étire chaque image de dessus à la longueur de la voiture et à longueur / `dessin.ratio`
  de large. Six ratios n'étaient pas ceux des images : la largeur du dessin était écrasée de 11 % (M3, F40),
  8 % (Stratos), 7 % (Subaru), 6 % (Delta S4), 5 % (205 T16, Mini) et 3 % (Alpine, Sport quattro), et les
  pastilles de numéro devenaient ovales. Les ratios sont maintenant ceux des images : rien n'est écrasé, les
  voitures sont dessinées un peu plus larges (la M3 2,55 m au lieu de 2,28, la F40 2,48 au lieu de 2,20), et
  la collision ne change pas (la largeur de caisse). Le reste concorde : les pneus tombent au centre des
  ailes dessinées (à 2 % près), les ombres épousent les silhouettes (98 %), les vignettes du garage ont les
  mêmes livrées et les mêmes numéros. Ce qui reste du style des dessins : les roues sont dessinées plus près
  du centre que les vrais essieux sur la Mini (1,65 m contre 2,04), la 205 T16 (2,10 contre 2,54) et la
  Delta S4 (2,15 contre 2,44). Seul un nouveau dessin y changerait quelque chose. Deux outils :
  `tests/dessins_rallye.gd` (headless) compare chaque image à ses données (proportion, ombre, ailes,
  vignette, empattement) et imprime « DESSINS OK » ; `tests/voitures_rallye_photo.tscn` photographie les
  onze voitures telles que le jeu les dessine, avec le cadre de collision et les essieux
  (`GRIP_RATIO=image` pour comparer). `tests/rallye_photo.tscn` prend `GRIP_VOITURE=<id>`.
- **Les catégories des voitures** (Bruno : « tu peux me faire des catégories pour les voitures ? et me dire
  s'il manque des modèles ? ») : chaque voiture de rallye a sa `categorie` et son `annee`
  (`donnees/rallye-voitures.json`). Il y a quatre catégories (`Catalogue.CATEGORIES_RALLYE`) :
  - les historiques (groupes 2 et 4, 1960–1981) : Mini Cooper S, Alpine A110, Lancia Stratos ;
  - le groupe B (1982–1986) : Sport quattro, Delta S4, 205 Turbo 16 ;
  - le groupe A et les World Rally Cars (1987–2016) : M3, Impreza ;
  - les hors-série (raid, prototypes, inédites) : M1 Procar, 959 Dakar, F40 Rallye.

  `Catalogue.voituresDe("rally")` les range par catégorie, puis par année. La Subaru reste la voiture par
  défaut (la première du fichier). Le garage met un bandeau par catégorie, avec son nom en rouge et sa
  période, et rappelle la catégorie au-dessus du nom de la voiture choisie. Le salon en ligne la montre en
  haut de la carte « TA VOITURE ». Les noms sont dans `Textes`, `rallyCat_<id>` et `rallyCat_<id>_sous`, en
  français et en anglais.

  Les modèles qui manquent sont dans `docs/voitures-rallye-manquantes.md`, avec les priorités. Les écarts
  les plus nets :
  - deux voitures pour 1987–2016 ;
  - rien après 2016, alors que les rallyes suivent le calendrier d'aujourd'hui ;
  - pas de Lancia 037 ;
  - pas de Delta Integrale ;
  - aucune gagnante du Safari pour le Kenya.

  Chaque ajout demande une vue de dessus, une vignette et ses données.
- **La corde, les paysages, les sauts, le freinage, les pneus** (Bruno, en cinq points) :
  - *La corde* (« les virages doivent être pris plus à la corde pour être moins éjectés vers l'extérieur ») :
    la trajectoire idéale (`outils/speciale.py`, courbure minimale) n'est plus tenue à 1,7 m des deux bords.
    Dans un virage, elle va jusqu'à 0,9 m du bord intérieur (`MARGE_CORDE`) et reste à 3,4 m de l'extérieur
    (`MARGE_EXT`), là où la caisse part en travers. C'est plein pour une courbure de la route, lissée sur 12 m,
    plus serrée que 1/60, et à proportion en deçà. Les lignes jaune et bleue ne changent pas.
    `tests/pointe.gd` mesure le bord extérieur en virage : la marge de la caisse au bord, au plus près, et le
    temps passé à moins de 0,5 m. Mesuré avec la Subaru, le pilote prudent (1,2) puis l'attaquant (1,7) :
    - en Corse 1, la caisse passait 29 % du temps en virage à moins de 0,5 m du bord extérieur (57 % en
      attaque), et jusqu'à 0,75 m au-delà (1,17 m en attaque) ; maintenant 2 % (17 %), et au plus près
      0,24 m en deçà (0,17 m au-delà en attaque) ;
    - en Finlande 1, Grèce 1, Monte-Carlo 1, Kenya 1 et Pologne 1, elle ne passe plus le bord ; au plus
      près, elle en reste de 0,4 à 2,6 m ;
    - les temps bougent de moins de 1,2 s ;
    - un décrochage en Grèce 1, au pilote prudent, dans une épingle, sans choc.
  - *Les paysages par zones* (« il ne faut pas que toutes les spéciales soient en forêts. Certaines (Pologne)
    doivent avoir des zones avec des champs (de fleurs notamment). D'autre des ravins (Grèce) etc ») : la
    fiche d'un rallye donne la part de la spéciale qui, d'un côté, s'ouvre sur des champs, tombe dans un
    ravin ou longe un lac (`zones`, par exemple `{"champ": 0.5, "lac": 0.12}` pour la Pologne).
    `speciale.py` les tire d'une graine (`zones`, `ZONES`) : de 110 à 420 m chacune, à 90 m au moins du
    départ et de l'arrivée, jamais deux du même côté à moins de 40 m, ni de ravin ou de lac à moins de 60 m
    d'un tremplin. Il leur faut de la place jusqu'au terrain d'un autre bout de la route : 32 m pour un
    champ, 55 pour un ravin, 50 pour un lac. Pas de raccourci par un champ, pas de ravin entre deux lacets.
    Chaque zone est écrite dans la fiche de la spéciale : `[début, fin, côté, sorte, d0, d1, graine]`.
    `Piste.zones` les lit, `Piste.zoneBord` donne où elles commencent (un ravin, un lac s'ouvrent sur 30 m
    à chaque bout).
    - Les champs : des parcelles de 55 à 150 m, un chemin d'herbe entre elles, chacune sa culture vue d'en
      haut, en rangs le long de la route (`ForetVue._culture`). Il y a le colza, le blé, les coquelicots,
      les bleuets, la lavande, les tournesols, la terre labourée, la prairie fleurie, la vigne, le thé et les
      lupins, selon le pays (`ForetVue.CHAMPS`). La forêt reste au fond du champ.
    - Les ravins : la lèvre de pierre, la pente dans l'ombre, puis la vallée tout en bas, des cimes plus
      petites dans la brume. Le long de la lèvre, des rochers et (Grèce, Corse, Sardaigne, Croatie, Mexique,
      montagne) des bouts de muret, avec des trouées.
    - Les lacs : la rive de sable, l'eau (plus claire au bord), la forêt sur la rive d'en face.
    - Les objets du bord restent entre la route et la zone.
    - On tombe dans un ravin ou un lac quand le centre de la voiture passe la lèvre de 1 m (`Piste.chute`).
      La voiture est remise sur la route, là où elle en est, à l'arrêt, et le chrono prend 10 s
      (`Course.PENALITE_CHUTE`, moins que les 30 s d'un retour demandé). Le tableau de bord annonce DANS LE
      RAVIN · +10 s ou À L'EAU · +10 s, avec un bruit sourd ou un « fouf » et une secousse.
    - Les rallyes : champs en Pologne (et lacs), Europe centrale, Lettonie, Croatie, Portugal, Chili,
      Sumatra (le thé) ; lacs en Finlande et en Norvège ; ravins en Grèce, Corse, Monte-Carlo, Sardaigne,
      Mexique, au Japon, au Kenya, au Portugal et au Chili. Sur les 87 vraies spéciales, de 10 à 53 % de la route
      pour chaque sorte : 53 % de champs et 18 % de lacs en Pologne, 26 % de lacs en Finlande, 20 % de
      ravins en Grèce. La Suède reste sous la neige et les sapins. Dans les six spéciales mesurées (plus
      haut), les deux pilotes ne tombent jamais ; `tests/pointe.gd` compte les zones et les chutes.
  - *Les sauts juste avant un virage* (« les sauts sont à placer plus proche de virage pour qu'il est une
    gestion du saut à faire », puis « saut plutôt juste avant un virage ») : un tremplin a toujours sa ligne
    droite (25 m d'élan, le vol, 8 m pour se poser). `sauts` veut maintenant un vrai virage (courbure de la
    route au-delà de 1/40) de 5 à 30 m après l'atterrissage (six points), sinon de 30 à 60 m (trois points),
    et plus jamais à la sortie d'un virage plutôt qu'avant. L'atterrissage compté est celui du vol pied levé
    (`VOL_SAGE`, 0,7 fois le vol à fond : le pilote automatique vole de 15 à 33 m quand le calcul à fond en
    donne 30 à 60) ; qui saute à fond vole plus loin et retombe dans le virage : c'est la gestion du saut.
    Sur les 39 sauts des spéciales, l'entrée du virage qui suit est à 48 m de la lèvre en médiane (66 m
    avant), 35 en ont une à moins de 60 m (14 avant), aucun à plus de 80 m (12 avant) ; un seul saut est
    encore à la sortie d'un virage (6 avant). Le pilote automatique, prudent et attaquant, passe les 34
    spéciales à sauts sans décrocher en vol ni toucher (le seul décrochage, Chili 1, est l'épingle de
    1 857 m, déjà là avant, sans saut) ; il lève le pied avant la bosse, et certains vols ne font plus que
    8 à 10 m.
  - *Le freinage* (« il faut que je puisse choisir mon niveau de freinage aussi en rally ») : au garage, le
    bouton FREINAGE passe de TRÈS DOUX à TRÈS FORT, soit 60, 80, 100, 120 ou 140 % du frein, pied levé
    (`Rallye.FREINS`, `App.reglages.freinRallye`, touche F). Plus fort, on s'arrête plus court, mais la
    voiture élargit et part en travers. La barre FREINAGE de la fiche suit. Il remplace, en rallye, le
    réglage du freinage des circuits (`ReglageFrein`), en solo comme en ligne.
  - *Les pneus* (« ce serait cool de pouvoir choisir le type de pneu (impact l'adhérence et la rapidité
    accélération) ») : au garage, le bouton PNEUS passe de TERRE à ASPHALTE à CLOUS (`Rallye.PNEUS`,
    `App.reglages.pneusRallye`, touche P). Chacun multiplie l'adhérence de chaque surface
    (`Piste.adherencePneus`, `Voiture.pneus`) et, sur certaines surfaces seulement, l'accélération
    (`Piste.facteurSol`, `Voiture.pneusAccel` ; Bruno, « 2 » : l'accélération liée à la surface) :
    - terre : partout pareils ;
    - asphalte : +10 % sur l'asphalte, −12 % sur la terre, −25 % sur la neige, −30 % sur la glace ;
      +6 % d'accélération sur l'asphalte ;
    - clous : +55 % sur la glace, +15 % sur la neige, −5 % sur la terre, −10 % sur l'asphalte ; −6 %
      d'accélération sur l'asphalte et la terre (les clous sur le dur).

    Ailleurs, l'accélération ne change que par l'adhérence : un pneu qui glisse patine (`Voiture._pointe`).
    Le garage le dit (« ACCÉLÉRATION −6 % SUR TERRE / ASPHALTE ») et sa barre ACCÉLÉRATION suit le facteur
    là où il joue (`Rallye.accelPneus`).

    Sous les boutons, une ligne dit ce que fait le dernier réglage touché (`tests/menus_rallye_photo.tscn`
    prend `GRIP_PNEUS` et `GRIP_FREIN`). Le pilote d'essai lit l'adhérence avec les pneus, comme un pilote
    qui sait ce qu'il a monté. Mesuré (`GRIP_PNEUS`,
    `GRIP_FREIN` dans `tests/pointe.gd`, la Subaru, vise 1,4) :
    - en Corse 1 : 90,9 s en asphalte, 94,2 en terre, 98,0 en clous ;
    - à Monte-Carlo 1 (le verglas du col) : 149,5 s en clous, 170,0 en terre, 195,8 en asphalte (avant
      l'accélération liée à la surface : 150,7, 170,8, 196,8 — les clous ne perdent plus rien sur la glace) ;
    - en Corse 1, le frein : 97,3 s à 60 %, 94,2 à 100 %, 93,6 à 140 %, mais 20 % du temps en virage à
      moins de 0,5 m du bord.

    Les IA d'un rallye complet ne changent pas.
  - *Les pneus à l'assistance* (Bruno, « 1 » : choisir les pneus avant chaque spéciale, en voyant la part
    de neige et de glace de la suivante) : dans un rallye complet, entre deux spéciales, le classement montre
    un cadre PNEUS POUR L'ES n (sous le tableau à l'ordinateur, entre le tableau et l'assistance au
    téléphone) : la part de chaque surface de la suivante (« ASPHALTE 45 % · GLACE 40 % · NEIGE 14 % »,
    `Rallye.partSols`, d'après l'aperçu `sols` de l'index), sa bande des surfaces dans l'ordre de la route,
    et les trois pneus côte à côte, chacun avec son adhérence moyenne sur cette spéciale, sur les pneus terre
    (`Rallye.adherenceSur` : à Monte-Carlo ES 3, clous +20 %, asphalte −11 %). Toucher un pneu (ou P au
    clavier) le choisit : c'est le réglage du garage, que prend la spéciale suivante, en ligne aussi (la
    table ne garde que l'id de la spéciale : son aperçu vient de `Rallye.infoSpeciale`). La première
    spéciale garde le choix du garage. `tests/menus_rallye_photo.tscn` touche les pneus asphalte
    (classement-pneus.png).
  - *Le frein et les pneus à la table en ligne* (Bruno : « Le salon en ligne doit offrir les mêmes
    options ») : la carte TA VOITURE de la table a, sous la voiture, les deux boutons du garage, FREINAGE et
    PNEUS (F et P au clavier), et la ligne qui dit ce que fait le dernier changé ; dessous, la carte PNEUS POUR
    L'ES n de l'assistance, pour la spéciale que la table courra ensuite — la première de l'épreuve, ou
    pendant un rallye la suivante, déjà avant que l'hôte passe à la suite (`SalonRallye._prochaine` : ses
    propres résultats, de la même graine). Pendant un rallye, la voiture reste « gardée jusqu'à l'arrivée »
    mais la carte demeure, pour le frein et les pneus ; qui REGARDE n'a pas de pneus à choisir. Chacun règle
    pour lui seul : rien ne passe sur le fil, la spéciale prend ses réglages (`CourseEnLigne`). Le garage,
    l'assistance et la table dessinent ces réglages avec le même code (`scripts/ui/reglages_rallye.gd`,
    `ReglagesRallye`). À l'ordinateur, la carte de la voiture est un peu moins haute (132 au lieu de 160) :
    à deux pilotes, tout tient au-dessus de la barre du bas ; à trois et plus, la page défile.
  - Les 90 spéciales sont refaites (la corde, les sauts, les zones) : leurs anciens records ne se comparent
    plus tout à fait.
- **La spéciale du croquis** (Bruno : « Exemple d'un tracé voir PJ », un trait à main levée, une croix verte
  au bout de droite, dans le crochet, une rouge à gauche, trois petits traits gris en chemin) : une vraie
  spéciale, point à point — départ à la croix verte, arrivée à la croix rouge, les traits gris sont les
  intermédiaires. Le trait du croquis a été suivi pixel par pixel (`outils/speciales/croquis.json`, 3,6 m
  par pixel) ; `outils/speciale.py` le lisse (une main tremble), borne ses virages (13,7 m de rayon au plus
  serré), pose dessus une route de terre de 8 m qui varie un peu, la trajectoire idéale (courbure minimale,
  comme `js/track.js`), et écrit `donnees/circuits/croquis.json/.bin` au format des circuits. 3194 m du
  départ à l'arrivée, sept épingles, 160 m après la ligne pour s'arrêter. La route ne se referme pas
  (`Piste.ouverte`) : pas de tour — le chrono part sur la ligne de départ, chaque intermédiaire s'annonce avec
  l'écart à son record (vert en avance, rouge en retard), il s'arrête sur l'arrivée ; la voiture lève le pied
  et s'arrête, puis les résultats. Le tableau de bord dit SPÉCIALE et INTER 1/3 au lieu du tour, le record de
  la spéciale dessous (aujourd'hui : la ligne d'avancée en sections, plus bas, et plus de boîte INTER) ; la minicarte montrait le
  départ en vert et l'arrivée en rouge (une spéciale n'a plus de carte). Pas de décor du jeu web :
  Godot dessine le sol (`scripts/foret_vue.gd`) — une prairie, et de chaque côté la forêt d'automne de Stand
  de frites, de sa lisière (7 à 15 m du bord, plus loin dans quelques clairières) jusqu'au terrain d'un autre
  bout de la route ; la lisière est une rangée d'arbres serrés qu'on percute (2500 de plus, 3294 objets en
  tout), et les deux bouts de la route sont fermés par un tronc et deux rochers. Mesuré
  (`GRIP_CIRCUIT=croquis tests/pointe.gd`) : 92,7 s à une allure prudente (1,2), 89,2 s à 1,4, 85,3 s à 1,7,
  sans décrochage ni choc ; trop osé (2,0), une sortie à 88 km/h dans la lisière : l'abandon.
- **Après le premier essai de la spéciale** (Bruno : « Ma voiture est repartie en sens inverse un moment »,
  « Ça lag pas mal », « Pas besoin d'avoir le tac quand on sort de la piste juste le changement de bruit de
  pneu », « Il faudrait un bouton pour revenir sur la piste si on est bloqué et ça nous ajoute +30sec »,
  « Les dégâts doivent être plutôt en haut », « Le TT tu peux le virer ») :
  - *Le sens inverse* : le nez contre un arbre, le pilote reculait en tournant encore plus loin de la route,
    et la pointe reprenait la ligne… dans l'autre sens. Le biais du recul ne l'éloigne plus de l'axe de la
    route (`Voiture._capRoute`) ; repartie encore en travers, la manœuvre continue jusqu'à l'axe ; et la
    pointe ne suit plus jamais la ligne à reculons, la voiture à l'envers : elle décroche, et le pilote la
    remet dans l'axe. Mesuré avec un pilote qui arrive 3 fois trop vite, sans dégâts (`GRIP_DEGATS=0
    GRIP_ENVERS=1 tests/pointe.gd`) : avant, 106 s à l'envers et la spéciale jamais finie ; après, 0 s
    (« à l'envers » compte désormais dans le bilan du test). Stand de frites ne change pas (93,4 s à 1,4).
  - *Le lag* : les 3294 arbres, sapins, rochers, troncs et souches étaient dessinés forme par forme — 1590
    dessins envoyés à la carte graphique à chaque image, 163 sans eux. Chaque paquet de 20 objets est
    maintenant un seul maillage (`ObjetsVue.Lot` : disques, polygones et traits en triangles), le même
    dessin : 177 dessins par image, autant qu'une course à dix à Stand de frites (170). Dans Chromium sans
    carte graphique, en téléphone debout, la spéciale passe de 10 à 17-18 images par seconde.
    `tests/banc_fluidite.tscn` mesure le rallye (GRIP_RALLYE=rally ; GRIP_SANS=objets,foret,terre).
    Et petit à petit (« Pour les objets tu ne peux pas les afficher petit à petit ? ») : au chargement,
    seulement les 34 paquets autour du départ (38 ms au lieu de 117 pour les 165, sur PC) ; en roulant,
    ceux qui arrivent à moins de 120 m de l'écran (`ObjetsVue.PORTEE`), deux par image au plus, les plus
    proches d'abord ; ceux restés à plus de 260 m derrière sont défaits (`OUBLI`) : une cinquantaine de
    paquets dessinés à la fois au lieu de 165. Mesuré sur 40 s de spéciale : aucune image n'a montré un
    paquet pas encore dessiné (le banc le compte).
  - *Sortir dans l'herbe* ne fait plus de « tac » ni de secousse en rallye : seul le bruit des pneus change
    (le gravier). Un arbre, un rocher, un mur, si.
  - *Le retour sur la piste* (`Course.remetSurPiste`) : dès que la voiture est en peine depuis une seconde
    (hors de la route, décrochée, en manœuvre ou presque arrêtée), un bouton RETOUR PISTE +30 s apparaît en
    bas à gauche — au doigt, à la souris, touche R, bouton B de la manette. La voiture est reposée sur la
    trajectoire, là où elle en est de la route, dans son axe, et le chrono prend 30 s
    (`Course.PENALITE_PISTE`). Pas avant le départ d'une spéciale ni après l'arrivée. Le commissaire qui
    remet gratuitement une voiture coincée gaz ouverts depuis 4 s reste. `tests/rallye_photo.tscn`
    (GRIP_REMISE=1) l'essaie au doigt et à la souris.
  - *Le tableau de bord* : plus de « TT » en rallye, ni de jauge des dégâts (ils se voient et se sentent sur
    la voiture), ni de minicarte (Bruno : « je ne veux plus de carte »), ni de « MEILLEUR », ni de boîte INTER
    en haut à droite (« vire le "inter" aussi » : la ligne montre déjà les sections passées). Sous le chrono
    de la spéciale, comme dans Rally Origins (« l'avancement sur une ligne juste en dessous du temps, avec le
    meilleur temps qui avance (point) en rouge et nous en noir ; divisée en un nombre de segments égal aux
    sections ») : un segment par section, tous de la même longueur (`Hud.ligneSections`) ; le point noir,
    c'est nous (`Hud.sectionDe`) ; le point rouge, le record de la spéciale avec cette voiture, mené par ses
    intermédiaires (`intersRallye`, à vitesse égale dans chaque section ; un vieux record sans eux : au
    prorata de son temps, `Hud.sectionAuTemps`). Les autres modes gardent « TT », leur cadran et leur carte.
- **L'ancienne conduite** reste au menu, la petite carte ANCIEN RALLYE à côté de « Comment jouer », pour
  comparer, sur Stand de frites : la physique de la terre ci-dessus, avec ses propres records (ceux de la
  pointe sont à part).
- **Pas de levier** (« on est que en contre-la-montre ») : la voiture reste sur la trajectoire idéale ;
  ni levier à l'écran, ni flèches du clavier, ni stick.
- **Les notes du copilote** (« il faut les flèches pour savoir les virages qui arrivent ») : peintes sur la
  route seulement — plus de panneau en haut (Bruno : « enlève la grosse fenêtre avec les flèches ; rajoute
  plus de flèches sur la route, notamment 100, 50 et juste au moment du virage, et que les flèches
  disparaissent dès que je suis passé dessus »). Les virages sont repérés sur la trajectoire idéale
  (`Rallye.virages` : là où la courbure limite une voiture sur la terre), la note vient de leur vitesse de
  passage (`Rallye.NOTES_KMH`). Pour chacun (`TerreVue.Marquages`) : la flèche au milieu de la route à 100 m
  de son entrée s'il y a la place depuis le virage d'avant, à 50 aussi, avec le chiffre, et 6 m avant lui
  sans chiffre. Une flèche passée s'efface sur les 4 m où l'on roule dessus (`Marquages.passe`, la voiture
  que suit la caméra) ; en reculant, elle revient. La flèche est celle des circuits (`Rallye.dessineFleche`,
  d'après `Renderer.paceArrow` du jeu web) ; sous 35 km/h, celle de l'épingle. Sous la ligne d'avancée
  restent les deux bandes qui préviennent : ATTENTION GLACE (ou NEIGE) et ATTENTION SAUT.
  `tests/rallye_photo.tscn` (`GRIP_NOTES=1`) photographie les trois flèches d'un virage en s'en approchant,
  et celle de 100 qui s'efface ; `GRIP_RECORD=80` pose un record, pour voir son point rouge.
- **L'image** (`scripts/terre_vue.gd`) : par-dessus la route du décor, la terre (texture de bruit calée
  sur le monde), des bas-côtés de gravier, deux ornières le long de la trajectoire, un départ à damier sur
  l'ancien rallye (une spéciale a sa signalisation de rallye, plus bas) ; les dégagements du circuit
  deviennent de l'herbe. `Effets.terre` : des traces brunes et la poussière,
  qui grossit avec la vitesse et la dérive. `tests/rallye_photo.tscn` photographie le menu et la spéciale
  (GRIP_ARRIVEE=1 : le départ, l'arrivée, l'arrêt et les résultats).
- **Plusieurs spéciales, plusieurs surfaces** (Bruno : « Il faut maintenant créer plusieurs spéciales avec
  plusieurs environnement notamment monte Carlo avec la spécial qui finie sans la glace avec moins
  d'adhérence. Pareil des spéciales dans la neige très glissantes etc ») :
  - *Les surfaces* (`Rallye.ADHERENCES`, par rapport à la terre) : la terre 1, l'asphalte 1,43, la neige
    0,62, la glace 0,42. Une spéciale dit sa surface par sections (`surfaces` dans `outils/speciales/*.json`,
    le tableau `sol` du circuit) ; `Piste.prepareSols` les fond sur 24 m (`FONDU_SOL`) et `Piste.adherenceAt`
    donne l'adhérence au point de la route. Elle multiplie l'appui des pneus et le frein (`Voiture._pointe`),
    les vitesses des notes (`Rallye.virages`) et le freinage du pilote de test. L'image suit : la route de
    chaque surface (sa texture, ses bas-côtés, ses ornières), mêlées dans le fondu ; sur l'asphalte, les
    rives blanches et la ligne du milieu en tirets, encore un peu visibles sous la glace ; sur la neige et
    la glace, une ombre bleue au pied des congères. `Effets` : pas de poussière sur l'asphalte (des traces
    de gomme), une grosse gerbe blanche sur la neige, une petite sur la glace.
  - *Monte-Carlo* (`outils/speciales/montecarlo.json`, tracée « à la tortue » : des droites et des arcs) :
    une vallée, six lacets serrés jusqu'au col, puis la descente sur la glace — l'asphalte sur 1675 m, la
    glace sur les 852 derniers (2527 m, trois intermédiaires). La montagne : un pré clairsemé de neige, des
    sapins, des murets de pierre au bord de la route, des bornes blanches et rouges tous les 50 m (qu'on
    fauche sans s'arrêter : plus bas, « Les bornes »).
  - *La neige* (`outils/speciales/neige.json`) : la forêt du Nord, toute la route en neige (2494 m, une
    chicane, une épingle), des sapins chargés, des congères allongées le long des deux bords, avec des
    trouées ; on y plonge sans casse (plus bas, « Les congères »).
  - *Le choix des spéciales* (`ChoixSpeciale`) : une carte par spéciale — son tracé coloré par surface, le
    départ en vert, les intermédiaires, l'arrivée en rouge —, son nom, son décor, sa longueur, ses surfaces,
    ton record avec ta voiture. Au doigt, à la souris, aux flèches et Entrée.
  - Mesuré (`GRIP_CIRCUIT=… GRIP_DEGATS=0 tests/pointe.gd`, allure prudente 1,2) : la forêt ne change pas
    (92,67 s) ; Monte-Carlo 100,7 s, la neige 80,5 s, sans décrochage ni choc. Plus osé (1,7) : sur
    Monte-Carlo, 7 décrochages et 5 chocs, presque tous sur la glace ; sur la neige, 5 et 3.
- **Les notes plus parlantes** (« l'affichage des prochains virage n'est pas suffisamment éclairant ») :
  en haut, la note en mots, comme un copilote (`Rallye.annonce`) — GAUCHE 3, ÉPINGLE DROITE —, en couleur
  (du rouge pour une épingle au vert pour un virage rapide, `Rallye.couleurNote`), avec ce qui la précise :
  LONG, SE FERME, S'OUVRE ; dessous, le virage d'après, précédé de ET quand il s'enchaîne (moins de 40 m)
  ou de PUIS. Une neige ou une glace à moins de 250 m : ATTENTION GLACE (ou NEIGE), qui clignote. Les
  notes tiennent compte de l'adhérence (une épingle sur la glace se lit plus tôt).
- **Le départ et l'arrivée façon rallye** (« ce n'est pas cohérent avec un rally ») : plus de damier ni de
  feux de circuit (`TerreVue.Panneaux`, placés par `Rallye.signalisation`). Le départ : une ligne blanche, les
  panneaux rouges au drapeau, la tente du chronométreur ; l'horloge du départ compte 5, 4, 3, 2, 1 en grand
  chiffre rouge, cinq lampes qui s'éteignent. L'arrivée lancée : le panneau jaune au damier 100 m avant, la
  ligne et les panneaux rouges au damier, qu'on passe à fond ; puis le STOP — le panneau jaune 90 m avant,
  le rouge, la tente bleue — où la voiture s'arrête d'elle-même (`Course._versStop`) : 150 m après
  l'arrivée sur la terre, plus loin là où l'on freine moins (242 m sur la neige, 348 m sur la glace,
  `Rallye.stop`) ; les résultats attendent qu'elle y soit arrêtée (`ARRIVEE_SPECIALE_MAX`, 18 s au plus).
  Les panneaux se lisent toujours à l'endroit ; aucun arbre ni rocher n'est posé dessus.
- **Les traits des intermédiaires** (« Sur le circuit il faut voir les trait sur les différentes
  sections ») : sur la route, un trait blanc en tirets en travers à chaque intermédiaire, avec ses panneaux
  bleus numérotés ; au tableau de bord, la ligne d'avancée a un segment par section.
- **Moins de dessins** : les panneaux et les notes peintes étaient deux calques couvrant toute la spéciale,
  redessinés en entier à chaque image ; chacun est maintenant un petit morceau (`TerreVue.Morceau`), dessiné
  seulement à l'écran. Dessins par image (`tests/banc_fluidite.tscn`, GRIP_RALLYE=rally GRIP_SPECIALE=…,
  GRIP_SANS=…,panneaux,marquages,routes) : la forêt 169 → 128, Monte-Carlo 248 → 123, la neige 275 → 153.
- **L'altitude** (Bruno : « Pour monte Carlo il faudrait une gestion de l'altitude pour monter ») : chaque
  spéciale a son profil (`outils/speciale.py`, `altitudes` : des marques droites d'une à l'autre, lissées sur
  15 m), écrit point par point avec sa pente (`alt`, `pente` ; `Piste.altAt`, `Piste.penteAt`). Monte-Carlo
  part à 1 507 m, monte à 4 % dans la vallée, à 9 % dans les lacets, passe le col à 1 607 m (son panneau
  brun, « COL 1607 m ») et redescend à 6 % sur la glace ; la forêt et la neige ondulent de 30 à 40 m. Dans
  `Voiture._pointe`, le poids de la voiture tire vers le bas de la route (g·pente, avant le guide) : la
  montée freine, la descente pousse — et le STOP de l'arrivée en tient compte (`Course._versStop`). Pas de
  profil d'altitude au tableau de bord (Bruno : « Le profil d'altitude n'est pas nécessaire ») : la montée se
  sent au volant, le col a son panneau, et l'écran des spéciales montre le sommet d'une spéciale qui grimpe
  de plus de 60 m.
- **Les sauts** (« il faudrait aussi pouvoir sauter avec des tremplins comme en rally ») : des tremplins
  posés sur le profil (`tremplins` : la route monte de 1,2 m sur 16 m, une lèvre franche, redescend sur
  14 m) — trois dans la forêt, trois dans la neige, un petit dans la vallée de Monte-Carlo. Là où la route
  tombe plus vite que la voiture ne retomberait, elle garde son élan vers le haut et décolle
  (`Voiture._decolle`) ; en l'air (`Voiture._vol`), ni adhérence, ni guide, ni frein : elle garde sa vitesse
  et sa rotation, le moteur s'emballe. Elle retombe : plus de 2,5 m/s vers la route, elle perd de l'élan
  (3 % par m/s, 25 % au plus), et retombée de travers (plus de 0,45 rad), la pointe décroche. Vue d'en haut,
  la voiture grossit en l'air et son ombre s'en détache ; la rampe est claire, la descente après la lèvre à
  l'ombre ; la retombée fait une gerbe, un bruit sourd et une secousse. Un panneau jaune (la bosse et la
  voiture qui s'envole) 70 m avant, « ATTENTION SAUT » sous les notes à 160 m, un losange orange sur la
  carte et l'écran des spéciales (« 3 SAUTS » ; ses pastilles passent à la ligne au téléphone).
  Sur la neige et la glace, l'ombre de la descente est bleutée et plus légère.
  Mesuré (`tests/pointe.gd`, qui relève chaque saut) : de 16 à 47 m de vol, jusqu'à 1,5 m de haut, retombées
  à 4,5–5,5 m/s, aucun décrochage ; la forêt en 93,96 s (92,67 à plat), la neige 81,85 s (80,54),
  Monte-Carlo 101,21 s (100,67).
- **Les vrais rallyes** (Bruno : « tu peux me refaire les rally avec les différentes spéciales. ça te donne
  aussi l'ambiance visuel des spéciales », avec les cartes Google My Maps de fans qui posent chaque spéciale
  sur ses vraies routes) : 17 rallyes, 87 spéciales de 2,5 à 3,5 km (261 km de route, pris sur 741 : voir
  *L'extrait*). Les noms sont les nôtres,
  ceux des lieux (MONTE-CARLO, KENYA, EUROPE CENTRALE… ; LA BOLLÈNE-VÉSUBIE - COL DE TURINI), sans marque ni logo.
  - *La route* (`outils/rallyes.py`) : chaque rallye a sa fiche (`outils/rallyes/<rallye>.json` : son nom en
    français et en anglais, son pays, sa phrase, son décor, sa surface, la largeur de la route, les sauts au
    kilomètre, le verglas…). `rallyes.py route <rallye> [n…]` lit la carte (KML), demande à OpenStreetMap les
    routes autour du trait (Overpass, trois serveurs essayés tour à tour), puis suit le trait de route en route
    (le plus court chemin, une route coûtant d'autant plus qu'elle s'écarte du trait). Là où OpenStreetMap n'a
    pas la route (les pistes des ranchs du Kenya, des chemins du Portugal, de Sardaigne, de Suède, presque tout le
    Chili), elle suit le trait de la carte, lissé ; un raccourci qui coupe une boucle du trait coûte 60 fois plus,
    et au moins trois fois la longueur de trait qu'il saute : les boucles de lacets (la Corse, la Croatie), dont
    les deux bras passent à 20 m l'un de l'autre, sont suivies jusqu'au bout. Seul un aller-retour dessiné deux
    fois sur la même route (ses deux brins à moins de 30 m) est coupé, et une boucle qu'OpenStreetMap n'a pas
    reste coupée (la fin de deux spéciales d'Europe centrale). L'altitude vient d'OpenTopoData (EU-DEM en
    Europe, SRTM, ASTER ailleurs ; une demande par seconde, gardées en cache), la surface des tags
    d'OpenStreetMap. La route est écrite dans
    `outils/rallyes/routes/<rallye>-<n>.json`, avec sa source ; « ← À VÉRIFIER » quand elle s'écarte du trait.
  - *La spéciale* (`outils/speciale.py <rallye>-<n>`) : la route au mètre, ses virages bornés (5 m de rayon au
    plus serré, un angle de carrefour adouci de près sans toucher au reste ; un demi-tour en V à un carrefour,
    où deux branches se rejoignent en pointe, est pris plus tôt sur une courbe de 6,5 m — « demi-tour en V à
    … m », le Mexique 2), la largeur de la fiche, le départ
    après 90 m de ligne droite, deux ou trois intermédiaires, les sauts sur les bosses, le verglas en haut des
    cols (Monte-Carlo : au-dessus de 1 150 m, de plus en plus glissant en montant), la forêt et ses clairières ;
    330 m de route après l'arrivée (480 sur la neige et le verglas) : une vraie spéciale peut finir dans une
    ligne droite à 250 km/h, et le Kenya tapait le tronc du bout. Écrite dans un format compact
    (`<id>.json` et `<id>.binz` : un point tous les 4 m, en float32 compressé, que `Piste._chargeCompact`
    rééchantillonne) : 2,9 Mo pour les 87 spéciales (7,4 avec les routes entières).
  - *L'extrait* (Bruno : « les spéciales sont trop longues, ça reste du slot racing, il faut des virages et de
    la tension », avec en exemple le Rallyman Dirt, le jeu de société — « trop extrême » — et une spéciale du
    Kenya de Rush Rally Origins, 3,3 km) : la spéciale n'est plus toute la route de la carte (4 à 16 km)
    mais son morceau le plus tortueux, de 2,5 à 3,5 km (la longueur tirée d'après le nom de la spéciale) :
    celui où la voiture type (voir *Les virages renforcés*) perd le plus de vitesse au freinage, qui part et
    finit dans une ligne droite (`extrait`). À Monte-Carlo, le morceau doit monter au verglas : de quoi y
    poser 600 m de plaques au moins (ou 70 % du plus que la route en offre) ; Monte-Carlo 1 finit ainsi au
    col de Turini, dans les lacets verglacés. L'altitude, la surface, le décor sont ceux de ce morceau-là ; le
    nom de la spéciale reste celui de la vraie. `"extrait": false` dans la fiche d'un rallye garde toute la
    route. Les trois spéciales des premières (le croquis, Monte-Carlo, la neige : 2,5 à 3,2 km) ne
    changent pas. Les records des vraies spéciales d'avant ne se comparent plus.
  - *Les virages renforcés* (Bruno : « pas mal de spéciales ne demandent que peu de freinage car les virages
    ne sont pas très importants (ex : Fordol) ; ce serait bien qu'il n'y ait pas trop de virages légers les
    uns après les autres, et en renforcer certains » ; puis « il faut des virages et de la tension ») : sur
    l'extrait, avant de poser les marques, `speciale.py` (`renforce`) roule la route avec une voiture type, la
    Subaru au pilote prudent (1,2 fois l'adhérence, celle du sol du rallye). Là où deux vrais freinages (40
    km/h perdus au moins) sont à plus de 180 m l'un de l'autre (de leur point le plus lent), un des virages
    légers (moins de 75°) devient un vrai virage ; sans virage léger, comme dans une ligne droite, la route
    elle-même, en son milieu ou plus tôt. C'est le plus proche du milieu de la portion, à 90 m au moins du
    virage d'avant : 90 à 120° (plus, jusqu'à 150°, s'il le faut pour qu'on y freine vraiment ; 70° s'il n'y
    a pas la place pour plus), 13 à 20 m de rayon au plus serré, tirés d'après le nom de la spéciale et la
    place du virage (le même à chaque génération). Les autres virages légers de la portion (200 à 340 m
    autour de lui) s'effacent en une courbe douce qui rend le cap de la route, ou, si elle devait être trop
    serrée, en un second vrai virage 40 m plus loin (ou plus tôt) au moins ; la suite de la route est décalée
    d'autant, à la même longueur. Un renforcement n'est gardé que s'il ajoute un vrai freinage, sans effacer
    de petit freinage ni rendre la spéciale plus rapide, sans toucher (à 30 m près) un virage déjà renforcé,
    et sans approcher la route à moins de 30 m d'un autre bout d'elle-même. Les vrais virages, les épingles,
    les spéciales déjà sinueuses et le verglas de Monte-Carlo (jusqu'à 40 m sous son altitude : la glace y
    fait déjà la difficulté) ne sont jamais touchés. La route n'est donc plus tout à fait celle
    d'OpenStreetMap, par endroits ; `"renforce": false` dans la fiche d'un rallye la garde telle quelle. 329
    virages renforcés sur 79 des 87 spéciales.
    Mesuré dans le jeu par `tests/freinages_speciales.gd` (headless, la Subaru au pilote prudent, toutes les
    vraies spéciales ; `GRIP_SPECIALES`, `GRIP_VISE`, `GRIP_VOITURE`, `GRIP_CSV`, `GRIP_DETAIL=1` pour chaque
    freinage) : les freinages de 20, 40 et 60 km/h au moins par km, la vitesse perdue au freinage par km, la
    plus longue portion sans freiner. En moyenne sur les 87 spéciales, des routes entières d'avant (et de
    leurs premiers renforcements) aux extraits renforcés : 3,0 km au lieu de 8,5, 1 min 57 au lieu de 4 min
    57 ; 4,85 freinages de 40 km/h et plus par km au lieu de 3,66 (3,83) ; 425 km/h perdus par km au lieu de
    354 (367) ; 203 m au plus sans freiner au lieu de 424 (406). Fordol (Norvège 2) : 2,94 km au lieu de 6,33,
    de 234 (331) à 433 km/h perdus par km, 4,76 gros freinages par km au lieu de 2,37 (3,32), 238 m au plus
    sans freiner au lieu de 506 (288) ; le Kenya 1 : de 250 (287) à 375 km/h perdus par km, 204 m au lieu de
    548 (528). La Sardaigne 5, la plus sinueuse des routes entières, garde ses 555 km/h perdus par km sans
    renforcement ; le Japon 1 monte à 617. Au pilote automatique (`tests/pointe.gd`, la Subaru), Fordol
    demande 13 s de pied levé par km au lieu de 8 (11 au lieu de 6 à l'attaque), sans un choc ; aucun choc
    non plus sur la Norvège 3, la Finlande 1, le Kenya 1, la Suède 1, la Corse 5, le Japon 1 et 2, la Lettonie
    2, l'Europe centrale 1, la Sardaigne 5, le Mexique 1 et Monte-Carlo 1 et 4, au pilote prudent comme à l'attaque, sauf
    Monte-Carlo 4 à l'attaque : 3 sorties dans les épingles verglacées (4 avec la route entière).
  - *Les sauts sur les vraies routes* : une bosse ne devient tremplin que si l'on retombe sur sa ligne. La
    vitesse qu'on y aura est estimée le long de la trajectoire (22 m/s² en travers, 6 pour accélérer, 12 pour
    freiner, 275 km/h au plus ; à 10 % près de celles du pilote automatique), le vol calculé (la lèvre, la
    pente, la gravité ; 0,8 fois le calcul, comme mesuré) : pas plus de 100 m, et sur toute sa longueur les
    trois lignes ne s'écartent pas de plus de 1,5 m de leur direction au décollage. Sinon, on retombait
    dans un virage, de travers. Le pilote automatique lit « saut, puis droite 3 » : en l'air on ne freine
    pas, il lève le pied avant la bosse pour le virage d'après.
  - *L'écran des rallyes* (`scripts/ui/choix_speciale.gd`, d'après `donnees/rallyes.json` que fait
    `rallyes.py index`) : d'abord les rallyes — la carte de leurs spéciales (à leur vraie place, ou chacune dans
    sa case quand elles sont loin les unes des autres), le pays, le nombre de spéciales et de kilomètres, la
    phrase du rallye, sa surface, tes temps ; puis les spéciales du rallye — ES 1, ES 2…, le tracé coloré par
    surface avec les intermédiaires et les sauts, la longueur, les surfaces, le sommet, les sauts, ton record.
    Au doigt, on fait défiler et on touche ; au clavier et à la manette, les flèches ; « Retour » remonte aux
    rallyes. En fin de spéciale, « Paddock » ramène aux spéciales du même rallye. Les trois spéciales d'avant
    (le croquis, l'ancienne Monte-Carlo, la neige) sont gardées dans « LES PREMIÈRES SPÉCIALES ».
  - *L'ambiance de chaque pays* (`ForetVue.DECORS`, `TerreVue.TERRES`, `ObjetsRallye.BORDS`) : le sol, la
    forêt, la couleur de la terre, la poussière et les traces, ce qui borde la route —
    Monte-Carlo, la montagne en hiver (les bornes, les murets) ; la Suède, la neige ; la Norvège, la Finlande,
    la Lettonie, la Pologne, les pins, les épicéas, les bouleaux, une terre grise ou un sable clair ; le Kenya,
    la latérite rouge, la savane d'herbe sèche, les acacias à cime plate, les buissons ; le Portugal, les
    eucalyptus bleutés ; la Sardaigne et la Corse, le maquis serré, le granit, les murets ; la Grèce, la terre
    blanche, les oliviers argentés, le calcaire ; le Mexique, l'ocre, les cactus cierges, les raquettes, les
    agaves ; le Chili, les plantations de pins sur la terre brune ; l'Europe centrale et la Croatie, les prés et
    les chênes ; le Japon, la forêt serrée de cèdres ; Sumatra, la jungle, les palmiers, la latérite. Là où il
    n'y a pas de forêt (la savane, le maquis, la Grèce, le Mexique, la Corse), des touffes semées sur le sol, et
    les objets s'écartent plus loin de la route. Les buissons sont mous (on s'y appuie, comme sur des pneus).
  - *Les flèches et les notes* (Bruno : « tu reverras les flèches parce que là c'est vraiment pas génial au
    niveau de leur pertinence par rapport aux virages ») : `Rallye.virages`, qui fait les notes du haut et les
    flèches peintes, lisait la courbure de la trajectoire point par point et fondait deux morceaux à moins de
    25 m, quel que soit leur côté. Sur une vraie route, chaque coude du tracé devenait un virage (des flèches
    pour 1 à 5°), et des lacets enchaînés n'en faisaient qu'un (la Corse 1 : 382 m gauche-droite-gauche
    annoncés « épingle gauche » ; le croquis : une épingle droite de 223° puis une gauche de 147°, une seule
    flèche « droite 1 »). Désormais la courbure est lue en moyenne sur ±8 m, un virage ne change jamais de
    côté, et un virage de moins de 15° n'est pas annoncé. La Corse 1 passe de 46 à 23 notes, le Japon 1 de
    56 à 110 (ses lacets, un par un). `tests/virages_dump.gd` (GRIP_CIRCUIT) sort les virages et la route
    en JSON pour les regarder.
  - *La nuit* (Bruno : « tu me mettras aussi les versions de nuit ! ») : sous le titre de l'écran des rallyes,
    JOUR / NUIT (ou la touche N, Y à la manette). Toutes les spéciales et le rallye complet se courent de
    nuit (`nuitRallye`, à part du jour / nuit des circuits) : la nuit du jeu (90 % d'obscurité, les phares,
    les feux), et une rampe de phares longue portée sur le capot (`Nuit.RAMPE` : 85 m sur 24 de large), sans
    laquelle les phares des circuits (36 m) n'éclairaient qu'à trois quarts de seconde à 170 km/h. La nuit a
    ses records (`…/pointe/nuit`), le bandeau passe en bleu nuit et les tracés s'assombrissent.
  - *Le garage et le classement* (Bruno : « tu m'amélioreras les menus comme avant ») : les deux écrans de
    SLOTLESS RALLY (`scripts/ui/garage_rallye.gd`) dessinés comme le choix des rallyes. Le garage : la voiture
    choisie en grand (son dessin, son nom, sa transmission — propulsion, traction, ou 4 roues motrices et la
    part à l'avant —, son empattement, quatre barres qui la placent parmi les voitures de rallye : vitesse,
    accélération, freinage, adhérence), puis toutes les voitures en cartes, rangées par catégorie (plus haut) ;
    toucher une carte la choisit, la retoucher ou le bouton rouge mène aux rallyes. Au clavier, haut et bas
    vont à la carte la plus proche de la rangée voisine, d'une catégorie à l'autre. Le classement d'un rallye complet : après quelle spéciale
    (et de nuit), le tableau — la place, la voiture, le pilote (toi en rouge), le temps de la spéciale, le
    total, l'écart —, à l'arrivée le vainqueur et sa voiture, puis SPÉCIALE SUIVANTE (et son nom) ou MENU
    PRINCIPAL. Au téléphone, une colonne qui défile, le bouton en bas. `tests/menus_rallye_photo.tscn`
    photographie le titre, l'accueil, le garage, les rallyes, les spéciales (de jour, de nuit) et le
    classement.
  - *Les crédits* : OpenStreetMap (ODbL) et OpenTopoData (EU-DEM, SRTM, ASTER) dans Réglages → CRÉDITS.
  - Mesuré (`GRIP_CIRCUIT=<rallye>-<n> GRIP_DEGATS=0 tests/pointe.gd`, le pilote prudent à 1,2) : les 87
    spéciales et les trois premières de bout en bout, sans herbe, sans choc, sans commissaire ; un seul
    décrochage, dans une épingle de 5,7 m de rayon à 19 km/h (Sumatra 4), sans quitter la route. Avec les
    voitures de rallye (GRIP_VOITURE) : la Delta S4 en Corse 1, Finlande 1, Mexique 2, Suède 1 et sur le
    croquis, la Mini en Corse 1, Finlande 1 et au Kenya 1, la Subaru à Monte-Carlo 1, la F40 en Grèce 2 —
    rien à signaler (la Mini, traction, met 255 s en Corse 1 contre 207 pour la Delta S4).
- **L'assistance entre les spéciales** (Bruno : « Dans les rallyes complet entre les spéciales, il faut pouvoir
  réparer la voiture. Cette réparation va coûter du temps en fonction d'un niveau de réparation à faire sur le
  temps total ») : la tôle d'une spéciale suit la voiture à la suivante (`EpreuveRallye.enfoncement`,
  `poseTole`). Au classement, entre deux spéciales, la carte ASSISTANCE (à gauche du tableau à l'ordinateur,
  au-dessus des boutons au téléphone) : l'état de la voiture (la part intacte, en barre), puis AUCUNE,
  PARTIELLE (la moitié des dégâts) ou COMPLÈTE, chacune avec ce qu'elle coûte et ce qu'elle laisse, et le
  total et la place qu'on aurait après. Le prix : 5 s + 80 s × la part des dégâts réparée
  (`REPARATION_BASE`, `REPARATION_PLEINE`) — la moitié d'une voiture à 65 % coûte 19 s, la remettre à neuf
  33 s ; rien si elle est intacte. Le temps s'ajoute au total (et se voit sur sa ligne : « assistance +19,0 s »),
  le classement se refait avec. Les flèches (ou le doigt) choisissent, SPÉCIALE SUIVANTE la fait.
  `tests/assistance_rallye.tscn` vérifie le prix, la réparation partielle et complète, la place, la tôle posée.
- **Le rallye à plusieurs** (Bruno : « le multijoueur doit aussi être mis à jour vis-à-vis du rallye : soit
  rallye complet, soit un choix de spéciales dans divers rallyes, un peu comme l'option championnat […] de
  jour, de nuit, etc. ») : MULTIJOUEUR mène à la table d'un rallye (`scripts/ui/salon_rallye.gd`, qui
  remplace le salon des circuits au téléphone comme à l'ordinateur ; `scripts/reseau/rallye_table.gd`).
  - *L'entrée* : OUVRIR UNE TABLE (un code de quatre lettres) ou REJOINDRE avec le code d'un ami.
  - *La table* : les pilotes (leur voiture, hôte, toi, prêt ou non) ; TA VOITURE, une voiture de rallye, ‹ ›,
    son FREINAGE et ses PNEUS (comme au garage), et PNEUS POUR L'ES n (comme à l'assistance) ;
    l'ÉPREUVE — RALLYE COMPLET (un rallye, ‹ › ou toucher sa carte pour le prendre dans la liste des rallyes ;
    ses spéciales et leurs kilomètres) ou SPÉCIALES AU CHOIX (« + AJOUTER UNE SPÉCIALE » ouvre la liste des
    rallyes, on y touche une spéciale de n'importe quel rallye, ✕ la retire ; jusqu'à 12, dans l'ordre où on les
    ajoute) — ; puis JOUR / NUIT, DÉGÂTS, ASSISTANCE. L'hôte règle, les autres voient ; il retrouve sa dernière
    table (`App.reglages.tableRallye`). En bas : PRÊT pour les invités, DÉPART ! pour l'hôte quand tout le monde
    l'est (au moins deux pilotes, tous avec cette version : `rallyeTable` sur le fil). Un invité peut aussi
    REGARDER (il sort de la grille, la carte des pilotes le range parmi les « Spectateurs ») et revenir avec
    PILOTER ; si une spéciale court déjà sans lui, la barre du bas le lui dit : REGARDER la lui montre.
  - *Une spéciale en ligne, chacun seul sur sa route* (Bruno : « il n'y aura jamais plusieurs voitures sur
    une spéciale, chacun roulera en même temps mais de son côté, seul le partage des temps sera réalisé ») :
    la formule « ghost » de la table (sans contact), sans IA ; tout le monde part en même temps de la même
    ligne, mais chaque écran ne dessine que la voiture qu'il suit (`CourseVue.seulSurLaRoute`) — pas de
    voiture des autres, ni leurs phares la nuit, ni leur poussière, leurs débris, leur fumée, ni de repère
    sur la carte ou de classement en direct au tableau de bord ; seuls les temps passent. La pointe
    aimantée, la nuit et les dégâts de la table.
  - *Le direct* (`scripts/spectateur_rallye.gd`, Bruno : « en mode spectateur ça switch entre les
    différentes voitures avec une vue de l'avancée globale de tout le monde sur la spéciale ») : le
    spectateur de la table, et le pilote arrivé (trois secondes après sa ligne ; cinq après un abandon) qui
    regarde ceux qui roulent encore. Une voiture à la fois à l'écran ; AUTO (le Réalisateur) passe à la
    suivante toutes les 10 s et quitte de lui-même une voiture arrivée ; ‹ ›, les flèches (LB/RB), ou
    toucher un nom pour choisir, Entrée (A) pour revenir à AUTO. Le panneau EN DIRECT : la voiture suivie
    (son chrono, sa vitesse, ses kilomètres) et, sous son chrono, la même ligne en sections que le pilote
    — elle en noir, le meilleur temps de la spéciale (le plus rapide déjà arrivé) en rouge ; plus de carte —,
    et L'AVANCÉE — une ligne par pilote, sa barre du départ à l'arrivée avec les
    intermédiaires, son temps (jaune à l'arrivée, ABANDON en rouge), les arrivés d'abord, puis ceux qui
    roulent, le plus avancé en tête ; « Fin dans … s » après le premier arrivé. Le pilote garde sa pause
    (MENU), le spectateur QUITTER. La voiture regardée arrive en détail (`NetDrive`, « watch » : l'hôte la
    traite comme la voisine de qui la regarde), et le temps d'assistance de chacun passe avec sa voiture
    (`pen`), pour que son chrono en direct soit juste. Le premier arrivé, l'hôte attend les autres 120 s (`Course.RALLYE_GRACE`, au
    lieu des 30 s d'un circuit ; les dix dernières bipent) ; qui n'est pas arrivé (encore en route, ou
    abandon) prend le temps forfaitaire : celui du plus lent arrivé + 30 s (`RallyeTable.FORFAIT_PLUS`), il
    reste au rallye, marqué d'un * rouge au classement. Pas de records en ligne.
  - *Le programme* (comme le championnat d'une table de circuits, `Net.table.championnat`, gardé par
    RepriseTable) : une manche par spéciale, les temps de chacun, le classement aux temps cumulés — le même
    écran que le rallye complet solo, avec RETOUR À LA TABLE et QUITTER LA TABLE. Pendant le rallye, la table
    montre « EN COURS · ES n / N » et le classement ; l'épreuve et les voitures ne changent plus jusqu'à
    l'arrivée (l'hôte peut ARRÊTER LE RALLYE). Le rallye fini, DÉPART ! en lance un nouveau.
  - *L'assistance en ligne* (la case ASSISTANCE, avec les dégâts) : chacun la choisit sur son classement ;
    sa tôle le suit d'une spéciale à l'autre sur son écran (`App.toleRallye`), et le temps des mécaniciens
    s'ajoute au chrono de sa spéciale suivante (`Voiture.penaliteDepart`, annoncé au départ, « ASSISTANCE
    +19,0 S ») : c'est ce chrono qui passe sur le fil, l'hôte le compte sans rien savoir de plus.
  - `tests/table_rallye_photo.tscn` (une salle factice, deux amis simulés ; PC, et `GRIP_TACTILE=1
    GRIP_CSS=390` au téléphone) : le calcul (les spéciales d'un rallye, le forfait, le classement, la suite,
    la fin), l'entrée, la table de l'hôte, le rallye suivant, les spéciales au choix ajoutées par la liste des
    rallyes, la nuit sans dégâts, la table gardée, un rallye en cours (rien ne change, ARRÊTER), la table d'un
    invité, PRÊT, REGARDER / PILOTER, la spéciale en cours sans lui ; FREINAGE, PNEUS et un pneu touchés à la
    table, la prochaine spéciale (la première, l'ES 3 en cours, l'ES 4 avant que l'hôte passe à la suite), et
    la page descendue (51c, 55b). `tests/rallye_en_ligne.tscn`, de bout en
    bout (et `GRIP_NUIT=1` : de nuit) : les clous choisis à la table et pris par l'ES 1, deux spéciales courues en ligne (le pilote automatique ; Léa roule,
    menée par le test), la voiture de Léa jamais dessinée, la voiture cabossée, arrivé : le direct sur Léa,
    L'AVANCÉE, › vers sa propre voiture, AUTO, le panneau du spectateur (QUITTER) ; Léa au forfait,
    l'assistance partielle, la tôle et le temps d'assistance retrouvés à la spéciale suivante, le classement
    final, la table rouverte.
- **L'essai** : `bash godot/outils/publie-web.sh --essai essais/rally` exporte la branche à côté de la
  recette (brunodrapi.github.io/Slot_car_racing/essais/rally/), avec les décors de la recette
  (`window.GRIP_DECORS`) et un cache de service worker à son nom (« GRIP-essai-sw-cache-… »). Ce nom ne
  suit pas le nom du projet : Godot le tire de `config/name`, devenu « SLOTLESS RALLY », et le script
  le ramène toujours à « GRIP-sw-cache- » (« GRIP-essai-… » pour un essai), pour que chaque version
  remplace le cache de la précédente.

## Le téléphone reste debout

Depuis la 0.57.10 (Bruno : « sur téléphone, je ne voudrais pas qu'on puisse passer en paysage, mais qu'on
reste en portrait »), un téléphone — tactile, le petit côté de l'écran sous 600 points CSS — ne passe plus
aux écrans de l'ordinateur quand on le couche : `scripts/ui/debout.gd` recouvre le jeu d'un écran « Remets
ton téléphone debout », l'écran du jeu n'est pas refait, et en course la pause s'ouvre (elle reste ouverte
une fois le téléphone redressé). Couché se lit sur l'orientation de l'écran (`screen.orientation`), pas
sur la taille de la fenêtre, que le clavier rétrécit. Un navigateur ne laisse pas verrouiller
l'orientation — Safari jamais ; Chrome sur Android en plein écran ou dans l'application installée, et le
jeu le lui demande (`Debout.verrouille`). Les tablettes tournent toujours (`tests/rotation.tscn`).
`tests/debout.tscn` (GRIP_TELEPHONE=1) vérifie l'accueil, le paddock, le salon et la course.

## La prod

Depuis la 0.57.8 (« Passer la prod sur Godot », Bruno, 30 novembre 2026), grip-game.github.io est la
version Godot, et le ZIP d'itch.io aussi :

```
bash godot/outils/publie-prod.sh ../grip-game.github.io --itch /tmp/grip-itch.zip
git -C ../grip-game.github.io push origin main
```

`outils/publie-prod.sh` exporte le jeu en canal « prod » (`publie-web.sh --prod <dossier>` : `grip/canal`
passe à « prod » le temps de l'export, puis reprend « recette ») — le tableau mondial s'écrit, les tables
sont celles de la prod, ni pastille RECETTE ni « (recette) » dans le nom de l'application —, avec ses
décors, à la racine du site. À côté, il garde du jeu web publié (`tools/build-dist.js`, minifié, canal
prod) `itch.html`, le pont d'itch.io, que le jeu d'itch.io appelle à cette adresse, et `analytics.html`,
les statistiques publiques, avec ce qu'elles chargent ; `site.webmanifest` reprend le manifeste de
l'application Godot (même identifiant, « ./ ») pour les applications déjà installées ; `version.json` dit
la version publiée. Le commit préparé dans le clone a pour message le journal des versions depuis celle
que la prod portait ; rien n'est poussé.

**La relève de l'ancien jeu web.** Le jeu web inscrivait son service worker, `sw.js`, à la racine, et
gardait toute sa page dans son cache pour ceux qui l'avaient téléchargé. La prod sert maintenant sous ce
nom `web/releve-sw.js` : le navigateur, qui revérifie `sw.js` à chaque visite, l'installe ; dès son
installation (son activation attendrait jusqu'à cinq minutes que l'ancien ait fini ses événements), il
efface le cache du jeu web et envoie à la page ouverte le message de l'ancien jeu « mise à jour prête »
(`js/maj.js`), qui la recharge : la page Godot arrive, et son propre service worker remplace celui-là.
Le service worker de la prod efface aussi ces caches s'il arrive le premier. Mesuré en local
(l'ancienne prod servie, téléchargée hors ligne, puis la nouvelle) : la page Godot en 2 s. Les sauvegardes
du jeu web ne passent pas dans la version Godot.

**Les autres pages du site.** Le service worker de Godot ne sert la page du jeu que pour elle-même (le
dossier ou index.html) : à la racine de la prod, il aurait servi le jeu à la place d'itch.html — l'onglet
de connexion d'itch.io — ou des statistiques dès que le jeu est gardé hors ligne.

**Le ZIP d'itch.io** (`--itch`) : le jeu et ses décors, sans le pont ni les statistiques (ceux de la prod),
ni le manifeste de l'application et ses icônes (on n'installe pas une page d'itch.io). Il est livré sur la
branche `itch-io` du dépôt, et GitHub refuse un fichier de plus de 100 Mio : compressé au maximum, il en
pèse 99,6 (0,43 Mo de marge en 0.57.8) ; l'outil refuse un ZIP trop lourd. L'essai de bout en bout sur ce
ZIP : `GRIP_JEU=<ZIP décompressé> NODE_PATH=$(npm root -g) node godot/outils/essai-itch.cjs`.

**Ce qui manque encore en prod** : le jeu Godot n'envoie pas de statistiques de jeu (`analytics_ingest`,
js/analytics.js) ; la page des statistiques ne montre donc plus que ce que le jeu web a envoyé.

## Ce qui n'y est pas encore

- l'identité Steam au tableau mondial est prête mais pas déployée (il faut l'application Steam et
  sa clé, voir « Le tableau mondial ») ;
- l'usure des pneus, éteinte dans le jeu web ;
- les exports Android et iPhone : le moteur C++ est compilé pour Android, il reste à faire
  l'application (SDK, signature) ; l'iPhone demande un Mac et Xcode ;
- Steamworks au-delà du multijoueur : les succès et les classements.

## Les choix techniques

- **Moteur de rendu « Mobile »** (Vulkan, Metal, Direct3D 12) sur ordinateur et téléphone. C'est
  lui qui lisse les bords des formes en 2D (MSAA ×4).
  - La version web garde « Compatibility » (WebGL 2). Elle ne lisse pas encore les bords en 2D, et
    l'image y paraît plus crénelée.
  - Le web n'est là que pour essayer vite : la version payante sera une application.
- **Physique à 120 pas par seconde**, comme `race.dt`. L'image est interpolée entre deux pas, si
  bien que le mouvement reste régulier à 60, 120 ou 144 Hz.
- **Le cadre est carré** (720 × 720). En paysage, l'écran garde l'échelle du jeu ; en portrait, la
  largeur reste lisible.

## Les fichiers

| | |
|---|---|
| `scripts/piste.gd` | le circuit et ses lectures (track.js) |
| `scripts/voiture.gd` | la physique (car.js) |
| `scripts/course.gd` | la course, l'IA, les contacts, les drapeaux, le guide (race.js, flags.js) |
| `scripts/hasard.gd` | le hasard reproductible des courses de référence |
| `scripts/catalogue.gd` | les voitures, livrées, pilotes, difficultés |
| `scripts/decor.gd` | les carreaux du décor, et leur téléchargement à la demande |
| `scripts/voiture_vue.gd` | le dessin d'une voiture |
| `scripts/course_vue.gd` | l'écran de course : boucle, caméra, commandes, guide |
| `scripts/hud.gd` | le tableau de bord |
| `scripts/son.gd`, `scripts/effets.gd` | le son, la gomme et la fumée |
| `scripts/app.gd`, `scripts/ui/` | les réglages gardés et les écrans |
| `scripts/ui/tel/` | les écrans du téléphone (la maquette) : paddock, feuilles, championnat, table, arrivée |
| `scripts/reseau/` | le multijoueur (voir plus haut) |
| `tests/parite.gd` | la preuve de la physique et de la course |
| `tests/visite.tscn` | une visite photographiée des écrans (Xvfb) |
| `tests/banc_fluidite.tscn` | le banc de fluidité de la course : images/s, physique, dessins par image (voir son en-tête) |
| `tests/mecanos_photo.tscn` | les mécaniciens de près, planche ou trait par trait, de jour ou de nuit |
| `tests/recommence_ombres.tscn` | une course qui recommence ne laisse pas d'ombre sans voiture sur la piste |
| `donnees/`, `images/`, `sons/` | tout ce que les outils sortent du jeu web |
| `outils/` | les captures, le maillage, les sons |
| `../tools/godot-exporte.js` | l'export des circuits, du catalogue et des courses de référence |

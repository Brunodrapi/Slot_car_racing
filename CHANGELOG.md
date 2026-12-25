# Journal des versions de GRIP

Ce qui change pour le joueur, version par version, en une ligne et sans détail technique ; le pourquoi
et les mesures sont dans le code et dans le README.

Depuis la 0.57.0, la version Godot (`godot/`) est la base de GRIP : chaque évolution monte son numéro et
écrit ici ses lignes (`python3 godot/outils/version.py [patch|minor] "…"`). Jusqu'à la 0.56.25, c'était le
journal du jeu web (`tools/bump.js`, et le message des publications en prod, `tools/publier.sh`), gardé
pour l'historique.

## 0.57.17
- En ligne : changer de voiture au salon entre deux courses, sans quitter la table, se voit maintenant chez tout le monde ; la course suivante ne repart plus avec les voitures de la précédente.

## 0.57.16
- Premier lancement : le jeu propose un nom de pilote tout prêt, Pilot1, Pilot2… (chaque joueur le sien) ; on le garde d'un toucher ou on tape le sien.

## 0.57.15
- Nuit : les phares ne s'éteignent plus par endroits quand on roule au milieu des autres voitures, sur tous les circuits.

## 0.57.14
- Chronos du circuit (ordinateur et téléphone) : le record du monde de chaque voiture est en lilas, comme le record du circuit, avec le nom de son pilote dessous, et non plus sous la voiture.

## 0.57.13
- Monza : la zone de freinage de l'IA de 1 024 à 1 110 m commence plus tôt et descend à 80 km/h ; plus aucune voiture ne se coince contre le mur vers 1 350 m.

## 0.57.12
- Au Mans et à Monza, les zones de freinage de l'IA reprises dans l'éditeur (freinages.html) : au Mans, des vitesses revues et trois nouvelles zones, dont une active ; à Monza, les premières zones, quatre actives et cinq désactivées.

## 0.57.11
- Stand de frites : les zones de freinage de l'IA reprises dans l'éditeur (freinages.html) — six zones plus franches (dont la première chicane, freinée plus tard), cinq désactivées.

## 0.57.10
- Au téléphone, le jeu reste en portrait : couché, un écran demande de le remettre debout (en course, la pause s'ouvre), au lieu de passer aux écrans de l'ordinateur ; remis debout, on retrouve l'écran tel qu'il était. Chrome sur Android verrouille le portrait quand il le permet (plein écran, application installée). Les tablettes tournent toujours.

## 0.57.9
- À Spa et au Mans, les zones de freinage du fantôme et des adversaires utilisent à nouveau leur vitesse cible.

## 0.57.8
- La prod passe sur la version Godot : grip-game.github.io et itch.io ouvrent le nouveau jeu ; le jeu web hors ligne laisse la place tout seul (son cache s'efface, la page se recharge sur la version Godot).
- Les autres pages du site (le pont d'itch.io, les statistiques) ne sont plus jamais remplacées par la page du jeu gardée hors ligne.

## 0.57.7
- L'écran-titre annonce le dernier devlog, le n° 5 : « The Fender Bender MEGA Update », en lien vers itch.io.

## 0.57.6
- Régler le freinage depuis la course rapide : on roule seul, en contre-la-montre qui ne compte pas (ni record, ni tableau mondial), au lieu d'une course avec l'IA.

## 0.57.5
- Plus d'avis « La page s'est arrêtée » au lancement.
- Statistiques publiques : plus de bouton « Retour au jeu » (il faisait quitter la partie) ; on ferme la page pour revenir au jeu.

## 0.57.4
- Statistiques publiques : sous chaque camembert, les barres et leur pastille prennent la couleur de leur part.

## 0.57.3
- Les crédits sont réunis sur leur écran : la ligne de la musique quitte le bas des réglages.

## 0.57.2
- Réglages : un bouton CRÉDITS ouvre la liste de tout ce que le jeu doit à d'autres, et sous quelle licence (musique, moteur sonore, circuits, police, drapeaux, Godot et ses composants, multijoueur, Steam).

## 0.57.1
- Réglages : les statistiques publiques s'ouvrent par un vrai bouton, à côté de celui de Discord.

## 0.57.0
- La nouvelle version de GRIP (Godot) devient la base du jeu : la recette l'ouvre directement ; l'ancien jeu web reste là pour l'historique (index.html?web).
- Les réglages et les statistiques publiques prennent le thème du jeu : la barre du titre, les cartes crème, la police du jeu.
- Déjà en recette depuis la 0.56.25 : le podium en cartes, 30 s au damier à l'arrivée, la pause à la taille du doigt avec les réglages et « Comment jouer », le spectateur qui suit l'hôte, les égalités départagées de la même façon partout, plus de points en essais libres.

## 0.56.25
- Pour l'instant, les voitures ne se cabossent plus (la fluidité sur téléphone d'abord) : les dégâts, ce qu'ils coûtent, la fumée, les débris, les stands et l'abandon restent.

## 0.56.24
- Plus de saccades quand ça tape : la tôle qui tremble après un choc coûte moitié moins, et l'ombre des voitures ne tremble plus avec elle.

## 0.56.23
- Course plus fluide sur téléphone avec les dégâts : une voiture cabossée ne coûte presque plus rien à dessiner, et les mécaniciens des stands ne se dessinent que quand on les voit.

## 0.56.12
- « En piste ! » : le démarrage du moteur s'entend vraiment, le moteur de la course prend le relais après lui.
- La musique part dès le menu, y compris sur iPhone.
- La pastille FREINAGE a la même taille que les autres.

## 0.56.11
- Départ au clavier : la touche ESPACE remplace les consignes ; elle devient verte, avec un V, quand on appuie.

## 0.56.10
- « En piste ! » : on entend le moteur démarrer.

## 0.56.9
- Une musique dans les menus, très bas : « Too Cool » de Kevin MacLeod (crédit aux réglages).

## 0.56.8
- Menus : chaque bouton et chaque choix fait un petit clic.

## 0.56.7
- Tunnels : de jour, la nuit tombe quand on passe sous un tunnel (Monaco), phares allumés, et le jour revient à la sortie.

## 0.56.6
- Nuit un peu moins sombre : l'obscurité passe à 90 %, le décor et les voitures se voient mieux hors des phares.

## 0.56.5
- Nuit : sombre sans être noire. Le décor se devine dans l'obscurité, teinté de bleu, comme dans la version Godot.

## 0.56.4
- Écran-titre : le lien mène au Devlog #4 (GT3, Night Racing & World Records on itch.io), qui vient de paraître sur itch.io.

## 0.56.3
- Panneaux de freinage repris à la main sur Camping Glen, Royal Air Base et Pastaga 83 : chaque virage annoncé à la bonne distance, avec la bonne flèche.

## 0.56.2
- Écran-titre : le lien du devlog suit sa nouvelle numérotation (Devlog #3).

## 0.56.1
- Kitsune Zeta 240 et Purosangue Freccia : ailes arrière pleines sur les trois livrées, pneus presque entièrement couverts ; la Freccia retrouve ses ailes larges et arrondies. Correction également disponible dans l’export itch.io 0.55.3.

## 0.56.0
- itch.io : le tableau mondial arrive. La colonne « Monde » s’affiche sans compte, et « Se connecter avec Google » ouvre un onglet pour inscrire ses temps.

## 0.55.2
- Feux avant : le feu droit est le vrai miroir du gauche et se pose sur le phare dessiné ; formes refaites d’après le dessin sur sept voitures (Moonshine Sting, Moggy Nightfall, Purosangue Freccia, McHaggis Blade 650, Howitzer K1, Stallone Furioso, Breithüft Langheck n° 16).

## 0.55.1
- Export itch.io : seule l’adresse grip-game.github.io est un bouton ; la phrase d’explication reste du texte.

## 0.55.0
- Purosangue Gran Corsa : pneus avant élargis comme les pneus arrière, sur ses trois livrées.
- Le message technique de retour Google n’apparaît plus. L’export itch.io propose les records locaux et un bouton vers grip-game.github.io pour les records mondiaux.
- Chaque voiture possède ses propres emplacements et formes de feux : optiques rondes, doubles, barrettes ou courbes. Les F1 restent sans phares avant.

## 0.54.3
- Nuit : retour des rectangles blancs des phares avant, cônes arrière plus rouges et éclairage nettement renforcé au freinage.
- Un bip de passage de tour plus net et plus audible accompagne chaque tour bouclé par le joueur, en respectant le réglage du son.

## 0.54.2
- Nuit : deux cônes par paire de phares et deux projections rouges très discrètes à l’arrière, renforcées au freinage sans rectangles lumineux. La lumière des phares et des projecteurs s’éteint plus progressivement.

## 0.54.1
- Nuit : suppression du halo autour du joueur. Des projecteurs dirigés vers les bacs à gravier remplacent les lampadaires circulaires le long de la piste ; les portions non éclairées restent sombres et les feux arrière sont visibles.

## 0.54.0
- Option Jour / Nuit avant le départ et dans les salons : lampadaires, phares des GT et prototypes, visibilité limitée dans les zones sombres. Les F1 roulent sans phares et dépendent de l’éclairage du circuit.

## 0.53.1
- Les dix GT3 portent des noms fictifs. Les marques des livrées sont remplacées, dont Donut’s avec son donut, AWG et BMT ; le donut du capot est orienté comme sur la vue isométrique.
- Les trois vues de menu de la Breithüft Apex R sont affinées, avec des phares mieux proportionnés et des jantes détaillées.

## 0.53.0
- Nouvelle catégorie GT3 : dix voitures et trente livrées choisies sur photos, dont Pink Pig, Rexy, Haribo, le dragon P1 et l’Aston vert foncé et jaune, dans les menus comme en course. Les ailes arrière restent complètes et les pneus dépassent discrètement.

## 0.52.89
- Écran-titre : « Appuie pour commencer » remonte, au centre de l'écran, juste au-dessus de la voiture rouge.

## 0.52.88
- Menu : « Faites un don » devient « Buy me a tea », avec une tasse de thé.

## 0.52.87
- Écran-titre : le lien mène au Devlog #2 (Practice Mode & Camping Glen), qui vient de paraître sur itch.io.

## 0.52.86
- Le lien du dernier devlog passe du menu à l'écran-titre, sous « Appuie pour commencer ».

## 0.52.85
- Accueil : le titre du dernier devlog, en lien vers sa page sur itch.io.

## 0.52.84
- Paddock : les autres circuits retrouvent leur illustration d'avant ; seul Camping Glen garde la sienne sous son nom.

## 0.52.83
- Paddock : l'illustration du circuit commence sous son nom au lieu d'être cachée derrière ; on en voit le haut.

## 0.52.82
- Vibreurs aux couleurs des vrais : rouges et jaunes à Stand de frites, verts, jaunes et blancs à Festival de Carnaval, orange et blancs à Windmolen.

## 0.52.81
- Camping Glen : sa nouvelle illustration dans les menus.

## 0.52.80
- Camping Glen : des vibreurs jaunes et rouges, comme les vrais.

## 0.52.79
- Le nouveau circuit américain prend son nom définitif : Camping Glen.

## 0.52.78
- Camping Glen : les bacs à gravier voisins sont reliés en grands bacs, avec un mur continu derrière.

## 0.52.77
- Nouveau circuit : Camping Glen, aux États-Unis (Watkins Glen, le grand tour avec le Boot), avec son décor de bois, de campings et de rails bleus.

## 0.52.76
- F1 : sur toutes les monoplaces, les deux roues arrière ont la même taille et dépassent autant du ponton, et les deux roues avant dépassent autant de l'aileron avant.

## 0.52.75
- Windsor 07 : la roue arrière de gauche dépasse du ponton autant que celle de droite.

## 0.52.74
- Windsor 07 : la roue avant de droite dépasse de l'aileron autant que celle de gauche, et la roue arrière de gauche a la même taille que celle de droite.

## 0.52.73
- F1 : les dessins vus de dessus et leurs roues restent ceux d'origine (une retouche essayée en recette est retirée).

## 0.52.70
- Entraînement : le paddock ne propose plus de se connecter à Google (aucun tour d'entraînement ne va au tableau mondial).
- Entraînement : l'explication du mode et la légende du guide sont passées du paddock à la pause.
- Pause : le rappel des commandes (« Poser le pouce n'importe où… », « Maintiens Espace… ») est retiré.

## 0.52.69
- Logo : la zone beige entre le P et la piste est passée en noir.

## 0.52.68
- Menu : l'entraînement a pour pictogramme une plaque « L » d'apprenti.

## 0.52.67
- Guide de l'entraînement : il fait de nouveau freiner là où le fantôme freine, Raidillon compris. Le guide et le fantôme disent la même chose.

## 0.52.66
- Guide de l'entraînement : il ne demande plus de lever dans une ligne droite après une chicane prise plus vite que prévu.
- Les enchaînements qui se passent pied au plancher (le Raidillon de Stand de frites, par exemple) ne demandent plus de freiner.

## 0.52.65
- Entraînement : nouveau guide, qui dit au doigt quoi faire. Bande rouge : lâche le bouton. Tirets rouges : dose par petits appuis. Chevrons verts : remets les gaz. Rien : plein gaz. Les zones suivent ta vitesse, et le mot de la consigne (LÂCHE, DOSE, GAZ) s'affiche près de la commande.
- L'ancien ruban vert, jaune et rouge et sa barre en travers de la piste sont retirés.

## 0.52.64
- Entraînement : le fantôme roule au niveau difficile au lieu de cauchemar. Il n'a plus d'adhérence en plus : c'est ta voiture menée à sa limite, un rythme qu'on peut suivre et battre.

## 0.52.63
- Nouveau mode Entraînement, au menu principal : un contre-la-montre avec le guide de freinage allumé et un fantôme — ta voiture, en transparence, pilotée au niveau cauchemar sur la ligne idéale, sans contact. L'écart au fantôme s'affiche en temps, comme en course.
- Les tours d'entraînement comptent pour ton record personnel, pas pour le tableau mondial.
- Correction : l'écran de départ pouvait réapparaître par-dessus la course quand les temps du monde arrivaient après « EN PISTE ».

## 0.52.60
- Appui aérodynamique à l'échelle des circuits : les virages du jeu ont environ la moitié du rayon des vrais, l'appui se calcule désormais sur la vitesse qu'aurait la voiture dans le vrai virage. Les F1 et les protos tiennent nettement mieux dans les virages moyens et rapides.
- Pneus propres à chaque catégorie : les F1 sont plus incisives et plus posées, les protos entre les deux, les GT gardent leur glisse.
- Les temps au tour baissent (F1 et protos surtout) : les records d'avant ne se comparent plus tout à fait.

## 0.52.59
- Jeu hors ligne : dans un navigateur qui ne le permet pas (sur iPhone, une page ouverte depuis une autre app plutôt que dans Safari), l'écran-titre et les réglages le disent, avec la version et la taille, au lieu de ne rien montrer.

## 0.52.58
- Recette : la ligne « Jeu hors ligne » des réglages mène à l'aperçu (apercu/), seul endroit de la recette où le téléchargement existe.

## 0.52.57
- Jeu hors ligne : il ne se télécharge plus tout seul. L'écran-titre le propose avec sa taille (51,3 Mo), « Non merci » ne le repropose plus ; les réglages permettent de le télécharger ou de le supprimer (la progression est gardée).
- La version et la taille du jeu s'affichent ensemble, téléchargé ou non : sur l'écran-titre et dans les réglages.

## 0.52.56
- Menus sur PC : les flèches des rails prennent le clic sur toute la hauteur des cartes, et plus seulement sur le petit onglet sombre ; au survol, la bande s'assombrit.

## 0.52.55
- Menus sur PC : chaque clic sur les flèches des rails (circuits, voitures) avance d'un cran, même en cliquant vite ou quand les temps du monde arrivent pendant le défilement ; la flèche s'estompe au bout du rail.
- (0.52.52 à 0.52.54 annulées en recette : numéros sautés pour ne pas resservir des fichiers en cache.)

## 0.52.51
- Stand de frites (essai) : décor d'automne — feuillus rouges, orange, moutarde et jaunes, sapins verts, prairie d'arrière-saison.

## 0.52.50
- Palmarès : un nuage dit s'il est enregistré sur ton compte (blanc) ou seulement sur cet appareil (gris), à côté du palmarès et sous un trophée qu'on vient de gagner.

## 0.52.49
- Palmarès : les médailles alignées à gauche, l'une sous l'autre.

## 0.52.48
- Palmarès : gagne une course rapide pour décrocher le trophée de son niveau, du chocolat (facile) au crâne (cauchemar), pour chaque circuit et chaque voiture ; il s'affiche sous la course rapide et peut se garder sur ton compte Google.
- La note de pilotage des voitures (les pneus) est retirée.

## 0.52.47
- Le jeu se déclare sombre : les extensions de mode sombre (Darker, Noir, Dark Reader…) n'assombrissent plus ses menus.

## 0.52.46
- Nouvelle icône : la M1 dessinée en aplats, dans l'onglet du navigateur et sur l'écran d'accueil du téléphone.

## 0.52.45
- Stallone : les trois livrées partagent le gabarit élargi à 235 px fourni pour la blanche ; roues avant et arrière recalées sur les ailes.

## 0.52.44
- Roues recalées par livrée sur les ailes et les moyeux ; pivots de braquage et ombres alignés, notamment pour les F1 et la Stallone.

## 0.52.43
- Écran de course : le tracé du circuit n'est plus caché par le nom quand celui-ci tient sur deux lignes (téléphone, salon multijoueur).

## 0.52.42
- Stallone : trois sprites de course repris à partir du modèle fourni et validé par le joueur.

## 0.52.41
- Windsor 07 et Ground 79 : suspensions avant rétablies ; pneus avant des F1 ajustés à chaque modèle, plus étroits que les pneus arrière.
- GT40 et Langheck : léger dépassement des pneus à l'avant et à l'arrière.
- Stallone : ailes arrière complètes, roues arrière avancées et aileron rapproché de la carrosserie, sur les trois livrées.

## 0.52.40
- Pneus vus strictement du dessus, sans flanc ni jante apparente : F1 restantes et Kitsune corrigées, dessin des roues mobiles harmonisé.
- Stallone : pneus arrière rentrés sous les ailes sur les trois livrées.

## 0.52.39
- Sixpence, Dodici T et Ground 79 : vue du dessus redressée ; Stallone et Kitsune : pneus arrière sans jantes visibles.
- Roues avant mieux rentrées sous les ailes des Furia 40, Stallone, Gran Corsa, Nightfall et Langheck ; pneus arrière légèrement visibles sur Longnose et Aero 62.

## 0.52.38
- GT40 : silhouette arrière corrigée, dessin plus minimaliste et pneus couverts par la carrosserie ; les trois livrées sont conservées.
- Countach : la livrée rouge est remplacée par la blanche « ludes, babe », en course et au paddock.

## 0.52.37
- Le Rocher : plus de voie des stands le long de la ligne droite, des platanes à la place.

## 0.52.36
- Le Rocher : les anciennes retouches enregistrées sur un appareil ne remplacent plus les trajectoires du circuit.

## 0.52.35
- Le Rocher : plus de garages le long de la ligne droite, des platanes à la place ; la piscine, plus grande, s'adosse à la barrière de la Piscine.
- Les trajectoires dessinées à la main se jouent au plus près du dessin : l’intérieure et l’extérieure ne sont plus redressées dans les virages serrés.

## 0.52.34
- Le Rocher : le port, la ville et ses monuments redessinés d'après une vue satellite — bassin et jetées, yachts amarrés aux pontons, piscine, Casino, Hôtel de Paris, immeubles et jardins.

## 0.52.33
- Le Rocher : nouvelles trajectoires, panneaux de freinage repris et immeubles le long du boulevard.

## 0.52.32
- Le Rocher : virages redessinés, dégagements, barrières et surfaces bitumées repris.

## 0.52.31
- Éditeur : un seul éditeur en quatre onglets — Trajectoires, Largeur de piste, Panneaux (avec la mesure), Objets.

## 0.52.30
- Éditeur : les trajectoires se modifient dans l'éditeur de circuits, sur la piste retouchée, avec le décor.

## 0.52.29
- Le Rocher : nouveaux panneaux de freinage.
- Éditeur : en tirant les bords d'un virage, on redessine son tracé, même au-delà du milieu de la piste.

## 0.52.28
- Éditeur : courbes lissées entre les points des bords de piste, avec signalement des contours qui se croisent au lieu de créer des pointes.

## 0.52.27
- Éditeur : les bords de piste peuvent suivre le contour dessiné dans les épingles, avec un bouton pour ajouter des points.

## 0.52.26
- Éditeur : redessiner les bords des virages en déplaçant, ajoutant ou retirant des points.

## 0.52.25
- Éditeur : élargir les deux côtés d’un virage en un clic, avec des largeurs gauche et droite réglables indépendamment.

## 0.52.24
- Éditeur : élargir ou rétrécir localement la piste dans un virage, choisir le côté et la longueur de la zone, puis enregistrer et exporter la retouche.

## 0.52.23.2
- Nouvelle icône : la M1 dessinée en aplats, dans l'onglet du navigateur et sur l'écran d'accueil du téléphone. Publiée seule en prod, sur la 0.52.23.1 (branche `prod-correctif-0.52.23.1`) ; la recette la porte depuis 0.52.46.

## 0.52.23.1
- Écran de course : le tracé du circuit n'est plus caché par le nom quand celui-ci tient sur deux lignes (téléphone, salon multijoueur). Correctif publié seul en prod, sur la 0.52.23 (branche `prod-correctif-0.52.23.1`) ; la recette le porte depuis 0.52.43.

## 0.52.23
- Rien ne change en jeu : un garde-fou empêche de jouer sur un circuit les trajectoires d'un autre.

## 0.52.22
- Le Rocher : les voitures retrouvent de vraies trajectoires, au lieu de longer le bord de la piste.

## 0.52.21
- Statistiques : « revenus » compte les visiteurs venus au moins deux fois.

## 0.52.20
- Statistiques : sur téléphone, la légende du graphique quotidien ne recouvre plus les dates.

## 0.52.19
- Tableau mondial : seuls les temps du jeu publié y entrent, plus ceux de la version d'essai.

## 0.52.18
- Suzuka : sous le pont, l'ombre reste au sol et seule la barrière passe sur la voiture.

## 0.52.17
- Suzuka : la voiture qui passe sous le pont ne roule plus par-dessus sa barrière.

## 0.52.16
- Sur téléphone, le tableau des résultats tient en entier, en portrait comme en paysage.

## 0.52.15
- Tableau mondial : un simple « Connecté à Google » remplace un message obscur sur les anciens records.

## 0.52.14
- Rien ne change en jeu : mise en ordre interne.

## 0.52.13
- Le bouton pause est un vrai carré.

## 0.52.12
- Le bouton pause retrouve son fond noir et ses deux barres droites.

## 0.52.11
- Le lien pour signaler un bug est aussi dans le menu pause.

## 0.52.10
- Les liens Discord mènent directement au bon salon : bugs et demandes, ou recherche de joueurs.

## 0.52.9
- Dans les réglages, un lien vers le Discord du jeu pour signaler un bug ou faire une demande.
- En multijoueur, un lien vers le Discord pour trouver des joueurs.

## 0.52.8
- Le conseil Firefox s'affiche aussi en anglais.

## 0.52.7
- Affichage du circuit plus fluide sur Chrome et Edge sur PC grâce au cache haute résolution.
- Conseil Firefox discret au lancement de la première partie sur Chrome et Edge PC.

## 0.52.6
- Nouveau bouton pause, dans le style des étiquettes du haut de l'écran.
- iPhone, jeu installé : deuxième correction de la bande noire en bas de l'écran.

## 0.52.5
- Sur iPhone, le chrono, la position et la pause remontent juste sous la Dynamic Island.
- Les réglages de mise au point (guide de freinage, télémétrie, aimant, anticipation) sont retirés.
- La difficulté — le niveau des voitures adverses — se règle sur l'écran de départ de la course.

## 0.52.4
- Sur téléphone, le logo GRIP reste entier dans le bandeau de titre, même sur « Contre-la-montre ».

## 0.52.3
- iPhone, jeu installé : les écrans de départ ne passent plus sous l'heure et la batterie, et la
  bande noire du bas disparaît.

## 0.52.2
- L'éditeur de circuits n'est plus dans le jeu publié.

## 0.52.0
- Nouvelle entrée « Comment jouer » : appuyer, relâcher et changer de ligne, chacun en animation.
- Sur téléphone, « Installez-moi » explique comment mettre GRIP sur l'écran d'accueil.
- « Faites un don » mène à la page itch.io du jeu.

## 0.51.0
- Sur ordinateur, nouveau tableau de bord : la vitesse en grand, une barre lumineuse (verte sous les
  gaz, rouge au freinage) et le voyant GRIP qui dit si la voiture tient ou glisse.

## 0.50.0
- L'usure des pneus et les dégâts sont désactivés pour le moment, le temps de les mettre au point.

## 0.49.0
- Sur ordinateur aussi, un seul bouton : Espace pour accélérer, ↑ / ↓ pour changer de ligne.
- La manette est mise de côté pour le moment.

## 0.48.0
- Tout le jeu en anglais : menus, course, spectateur, multijoueur, livrées et statistiques.
- Le choix de la langue est en tête des réglages : Français ou English, d'un toucher.

## 0.47.1
- Les livrées ne portent plus aucune marque : elles se nomment par leurs couleurs, leur numéro,
  leur pilote ou leur équipe.

## 0.47.0
- Les voitures et les circuits prennent leurs noms GRIP : Purosangue Furia 40, Breithüft Langheck,
  McHaggis Arrow 23… et Stand de frites, Le Rocher, Autoroute 11, Royal Air Base… Records,
  sauvegardes et parties en ligne sont conservés.

## 0.46.1
- Nouveau levier de ligne, façon levier de vitesse : trois crans, et un clac à chaque changement.
- Le levier ne s'arrête plus entre deux lignes : il saute dans le cran suivant.

## 0.45.0
- Changements de ligne plus fluides : la voiture traverse la piste en douceur, plus lentement quand
  elle est déjà à la limite dans un virage.
- Lignes bleue et jaune plus régulières : moins de sorties de piste, pour vous comme pour l'IA.

## 0.44.3
- Première publication : le jeu se joue hors ligne sur iPhone (Safari → Partager → Sur l'écran
  d'accueil).
- L'écran-titre dit si le jeu est à jour, hors ligne, ou propose la nouvelle version.

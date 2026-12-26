# GRIP — édition itch.io 0.57.17 (version Godot)

Cette branche `itch-io` du dépôt de recette contient le ZIP du jeu destiné à itch.io.

**[Télécharger le ZIP HTML5 prêt à charger sur itch.io](https://github.com/Brunodrapi/Slot_car_racing/raw/refs/heads/itch-io/grip-itch.zip)**

**0.57.17**, comme la prod (grip-game.github.io) : en ligne, la voiture changée au salon entre deux courses se voit
chez tout le monde à la course suivante.

**0.57.16** : au premier lancement, un nom de pilote tout prêt (Pilot1, Pilot2…) ;
la nuit, les phares ne se coupent plus au milieu des autres voitures ; le record du monde de chaque voiture
en lilas avec le nom de son pilote ; au téléphone, le jeu reste en portrait ; les zones de freinage de l'IA
reprises à Spa, au Mans, à Monza et au Stand de frites.

**0.57.8 : itch.io passe sur la version Godot**, comme la prod (grip-game.github.io) : celle que décrit le
Devlog #5, « The Fender Bender MEGA Update » (dégâts et stands, championnats, podium en cartes, nouveaux
écrans), et que l'écran-titre annonce.

Sur la page du jeu (Edit game → Uploads) : remplacer l'ancien ZIP par celui-ci et le marquer jouable
**dans le navigateur** (« This file will be played in the browser »). Le ZIP contient `index.html` à sa
racine. La taille et le plein écran restent configurés dans itch.io ; l'orientation reste sur
**Portrait**, et « SharedArrayBuffer support » doit rester **décoché** (sinon l'onglet de connexion Google
perd son lien avec le jeu). Le moteur de cette version n'utilise pas les fils d'exécution : il n'en a pas
besoin.

Le tableau mondial passe, comme avant, par le pont de la prod (`https://grip-game.github.io/itch.html`) :
« Se connecter avec Google » ouvre un onglet sur grip-game.github.io, et la connexion n'est jamais gardée
par le jeu lui-même (l'adresse d'itch.io est partagée par tous ses jeux). Les sauvegardes de l'ancienne
édition (jeu web) ne passent pas dans la version Godot.

Export reproductible depuis les sources : `bash godot/outils/publie-prod.sh <clone de la prod> --itch
grip-itch.zip` (canal prod, sans le pont ni les statistiques, ni le manifeste de l'application). GitHub
refuse un fichier de plus de 100 Mio : le ZIP en pèse 99,6 (0,43 Mo de marge), et l'outil refuse un ZIP trop lourd. Le hash
du ZIP figure dans [archive-itch.json](archive-itch.json).

Cette branche de distribution reste séparée de la branche de recette publiée et du site PROD https://grip-game.github.io/.

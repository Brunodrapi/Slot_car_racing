# GRIP — Racing the Line

*(anciennement Eyes On Line)*

Jeu de course 2D « un bouton, trois trajectoires », à mi-chemin entre *Pico Rally* et
*Ultimate Racing 2D* : de vraies courses sur des circuits inspirés de vrais tracés, avec le pilotage
slot-racing (on gère l'accélérateur et le choix de la ligne, jamais le volant).

## Jouer au jeu

Aucune dépendance, aucun build : ouvrir `index.html` dans un navigateur récent
(double-clic suffit), ou servir le dossier :

```
npx serve .        # ou : python3 -m http.server 8000
```

Fonctionne sur ordinateur (clavier, molette ou manette Xbox) et sur mobile/tablette (tactile,
à ajouter à l'écran d'accueil). Le PC dispose de menus en paysage. Les menus mobiles gardent leur
présentation portrait ; **la course accepte le portrait et le paysage**, en tournant l'appareil.

### Jour / Nuit

Dans la préparation d’une course, d’un contre-la-montre ou d’un entraînement, le bouton
**Jour / Nuit** change l’éclairage et conserve le choix sur l’appareil. Dans un salon multijoueur,
l’hôte choisit pour tous les pilotes et spectateurs. Les anciennes sauvegardes restent en Jour.

La nuit, des projecteurs espacés éclairent principalement les bacs à gravier, dans une direction
précise. La piste reste largement sombre ; les GT/GT3 et prototypes éclairent devant eux avec leurs
phares en deux faisceaux, sans halo autour de la voiture. Deux cônes rouges discrets remplacent
les rectangles des feux arrière ; leur rouge et l’éclairage du sol sont nettement renforcés au
freinage. Les deux rectangles blancs des phares avant restent visibles. Les phares et projecteurs s’éteignent progressivement. **Les F1 n’ont pas de
phares** et dépendent des projecteurs. Les parties non
éclairées restent sombres sans être noires : l’obscurité multiplie l’image par un bleu sombre
au lieu de la couvrir d’un voile, si bien que le décor s’y devine avec ses contrastes, comme dans
la version Godot. Elle est de 90 % : l’image garde un dixième de sa clarté.
De jour, la nuit tombe aussi sous un tunnel (Monaco) : quand la voiture du joueur y entre, l’écran
passe à la nuit en un tiers de seconde, phares allumés, et le jour revient à la sortie. La
minicarte garde alors ses règles de jour. Il n’y a pas de mémoire d’exploration ; les adversaires éloignés ou dans
l’obscurité disparaissent de la mini-carte du pilote. Le tracé et les commandes restent lisibles.
Le comportement des voitures, les chronos et les réglages de conduite sont identiques au jour.

Vérification : `node tools/e2e-night.js` (Playwright/Chromium), et
`node tools/e2e-net.js /tmp/grip-night-net race --night` pour le choix partagé de l’hôte.

Les optiques sont propres à chaque modèle : leur emplacement suit le dessin de la carrosserie,
avec des ronds, des doubles projecteurs, des barrettes, des signatures courbes ou des rectangles.
Les feux stop utilisent les mêmes points d’attache de jour. Les F1 gardent un feu stop central.

**Les feux avant recalés sur le dessin (0.55.2).** Une revue des 26 voitures à phares, nez agrandi,
sur toutes les livrées, a trouvé trois défauts, corrigés dans `CAR_LIGHT_PROFILES` (js/carart.js) :

- **le feu droit tourné dans le mauvais sens** (Furia 48, Fulmine, Autobahn Acht, Stern AWG, Raijin,
  Blade 650, Nightfall) : il était fait du gauche en inversant l’angle seulement, ce qui revient au
  même pour un rond ou un rectangle, pas pour une lame, une flèche ou une virgule. Il est maintenant
  retourné en miroir (`miroir`, `drawLightLens`) ;
- **le feu droit à côté du phare dessiné** : plusieurs dessins sont peints 2 à 8 px plus bas que le
  milieu de leur image, et le feu droit, mis en miroir autour du milieu, tombait trop haut.
  `lightPair(…, droite)` le descend de l’écart mesuré (l’image du phare gauche, retournée, cherchée de
  l’autre côté, sur chaque livrée) : 16 voitures, de 1 à 4 % de la hauteur du dessin ;
- **des formes qui ne suivaient pas le dessin**, relevées au pixel : les deux blocs superposés de la
  Moonshine Sting, la grosse ampoule, la petite et la barrette de la Moggy Nightfall, les deux
  ampoules de la Purosangue Freccia, la virgule de la McHaggis Blade 650 (nouvelle forme `virgule`),
  le carré de la Howitzer K1, la seule partie blanche du phare de la Stallone Furioso (sans le
  clignotant), le phare rond de la Breithüft Turbo 9 (5 px trop en avant), la capsule de la
  Breithüft Langheck, et sa livrée n° 16 dont les phares sont dessinés plus en arrière (`parDessin`).

Planches : `node tools/visual-car-lights.js` (docs/feux), contrôle `node tools/e2e-car-lights.js`.

La Purosangue Gran Corsa conserve ses points d’essieu et sa direction, avec des pneus avant élargis
pour retrouver la largeur visuelle des pneus arrière sur les trois livrées.

### Export itch.io

`npm run build:itch` fabrique une édition dédiée dans `dist-itch/` et un ZIP avec `index.html` à
sa racine. Les réglages d’affichage restent gérés par itch.io. La branche `itch-io` du dépôt de
recette contient cet export, séparé de sa branche publiée.

**Le tableau mondial sur itch.io (0.56.0).** Jusqu’à la 0.55 l’édition itch.io renvoyait vers la
version en ligne : « la connexion Google ne fonctionne pas ». Deux raisons. Sur itch.io le jeu tourne
dans un cadre servi par `html-classic.itch.zone`, et Google refuse de s’afficher dans un cadre. Et
cette adresse est **partagée par tous les jeux HTML5 d’itch.io** : un jeton que le jeu y rangerait —
il porte l’e-mail et le nom Google du joueur — serait lisible par n’importe lequel d’entre eux.

- **Lire** le tableau ne demande pas de compte : la colonne « Monde » est là comme sur le web.
- **Écrire** passe par un **pont** : `itch.html`, servi par la prod, que le jeu embarque dans un
  cadre invisible (`PONT_URL`, js/mondial.js). C’est lui qui garde la session, la rafraîchit et pose
  les temps ; le jeu lui parle par messages et n’en apprend que « connecté : oui ou non ».
- **Se connecter** ouvre un nouvel onglet sur cette même page : elle envoie chez Google, reçoit la
  session au retour et la remet au pont — un message adressé à l’origine grip-game.github.io, que le
  navigateur ne livre à aucune autre —, puis se ferme. Le jeu n’a pas rechargé ; les temps d’avant le
  compte partent (rattrapage), comme sur le web.
- La session reste dans le stockage du pont : on se connecte une fois (Chrome, Firefox ; Safari
  l’efface à la fermeture, il faudra y recliquer).

Rien n’a changé chez Supabase : toute adresse du même hôte que le « Site URL » est un retour permis
(vérifié : un refus simulé revient bien sur `itch.html`). Le palmarès, lui, reste sur l’appareil sur
itch.io : le pont ne pose que des temps.

Ce qu’un autre jeu d’itch.io peut encore faire : embarquer le pont et lui faire poser un temps au nom
du joueur connecté — rien que chacun ne puisse déjà faire avec son propre compte. Il ne peut lire ni
jeton, ni e-mail, et ne peut pas glisser sa propre session.

À savoir :
- **la prod doit porter `itch.html` avant que l’export serve** (`tools/build-dist.js` l’écrit hors du
  jeu hors ligne, et le service worker ne la sert jamais depuis son cache) ;
- sur itch.io, **ne pas cocher « SharedArrayBuffer support »** : l’onglet de connexion perdrait son
  lien avec le jeu ;
- un joueur qui a téléchargé le jeu hors ligne sur grip-game.github.io AVANT cette version verra le
  jeu s’ouvrir dans l’onglet de connexion la première fois ; le service worker se met à jour à ce
  moment-là, et le deuxième essai passe.

Essais : `npm run build:itch && node tools/e2e-itch-mondial.js` rejoue tout aux vraies adresses
(itch.io, itch.zone, la prod, de faux Google et Supabase) : la lecture sans compte, l’onglet, le
rattrapage posé par le pont, le rafraîchissement du jeton, l’absence de jeton côté jeu et côté
itch.io, un jeu voisin qui n’obtient rien, le rechargement, la déconnexion.

### Bip de passage de tour

Un bip net signale chaque tour bouclé par le joueur en course, contre-la-montre et entraînement,
y compris le dernier tour. Le signal respecte le réglage **Son** ; un meilleur tour prend une note
plus aiguë. Vérification : `node tools/e2e-lap-beep.js`.

### Drapeaux en course

Un carré près du chrono signale le bleu, le jaune ou une sanction en noir et blanc. Le damier
s’affiche dès le dernier tour du leader et reste jusqu’à la clôture. Aucun drapeau vert.
Sous bleu, la voiture devient translucide et laisse passer les autres sans collision entre
voitures ; les barrières restent actives. Après trois secondes hors piste, un secteur jaune
apparaît sur la piste et les cartes jusqu’au retour. Ces indications sont également partagées
avec les invités et les spectateurs. [Règles et captures](docs/drapeaux/README.md).

### Spectateurs multijoueurs

Rejoindre un salon avec **Regarder**, avant le départ ou pendant la course. Cinq vues sont
proposées : réalisateur automatique, suivi pilote, circuit complet, caméras fixes et duel.
Le tableau affiche les chronos et les écarts (estimés en course, chronométrés à l’arrivée).
Le premier arrivé laisse 30 secondes aux autres ; si tous les pilotes ont fini, la course se clôt
plus tôt. Un bilan partagé détaille les tours, la régularité, les positions, les vitesses maximales et les
sorties de piste. [Commandes, méthode et captures de test](docs/spectateur/README.md).

[Étude : physique locale des invités et nouvelle architecture réseau](docs/multijoueur/architecture-physique.md).

### Contrôles

**Un seul bouton, sur ordinateur comme sur téléphone (0.49).** Sur téléphone, le pouce n'importe où
accélère et le levier choisit la ligne. Sur ordinateur :

| Touche | Effet |
| --- | --- |
| `Espace` maintenu | gaz ; relâché, la voiture freine |
| `↑` / `↓` | un cran de ligne vers le jaune / vers le bleu (et la coche des stands sous le bleu, quand elle est ouverte) |
| `Échap` ou `P` | pause |
| `G` | télémétrie |

Aucune autre touche, ni le clic, ni la molette, ne fait rien en course : on ne part plus en
accélérant parce qu'un doigt a frôlé le clavier.

**Le tableau de bord du PC (0.51)**, en bas à l'opposé du levier, ne garde que ce qui se lit en
pilotant : la vitesse en très gros ; une barre de dix segments, la vitesse rapportée à la pointe de
la voiture, verte et lumineuse sous les gaz et rouge dès qu'on lâche (le feu stop) ; et la pastille
**GRIP**, l'état ressenti de la voiture sur la même échelle que la pastille du pouce sur téléphone —
bleu au calme, vert en appui, jaune à la limite, violet qui glisse, rouge en tête-à-queue — en
couleurs vives. Il remplace le panneau « ESPACE · GAZ 100 % » et ses deux lignes d'aide, que le
décompte donne au départ.

**Comment jouer, Installez-moi, Buy me a tea (0.52).** Trois entrées plus petites sous les modes de
jeu de l'accueil.

- *Comment jouer* montre les trois gestes — appuyer accélère, relâcher freine, le levier change de
  ligne — chacun avec une animation tirée du vrai jeu : au doigt sur téléphone, au clavier sur
  ordinateur, dans la langue du joueur. Sur téléphone, un geste par écran (on fait défiler, ou
  « Suivant ») ; sur ordinateur, les trois côte à côte. Le dernier bouton mène à la course rapide.
- *Installez-moi* n'apparaît que sur un téléphone où le jeu n'est pas installé. Il explique le
  chemin de l'appareil (Safari : Partager → Sur l'écran d'accueil ; Chrome Android : menu ⋮ →
  Installer l'application), l'autre restant dépliable ; quand Chrome propose l'installation
  directe (`beforeinstallprompt`, en prod), elle devient un bouton.
- *Buy me a tea* (« Faites un don » jusqu'à la 0.52.87 ; en anglais dans les deux langues, à la demande de
  Bruno, avec une tasse de thé redessinée d'après la sienne) ouvre la page itch.io du jeu (`DON_URL` dans `js/ui.js`).

Les douze animations (`art/interface/comment-jouer/`, 2,8 Mo en WebP animé) se refont avec
`node tools/comment-jouer.js` : le temps du jeu est figé et avancé image par image, les gestes passent
par les vrais écouteurs (doigt sur le canevas, touches), et un doigt ou des touches dessinés
par-dessus montrent le geste. Le freinage lève le pied là où l'IA le lèverait et ne réappuie qu'à
70 km/h, la vitesse de la courbe. Pourquoi des WebP et pas des vidéos : un iPhone en économie
d'énergie refuse de lancer une vidéo seul, et le service worker ne sert pas les requêtes par morceaux
que Safari fait pour les vidéos. Tests : `tools/e2e-comment-jouer.js`.

**La manette et la molette sont mises de côté**, pas supprimées : tout leur code reste dans
`js/controls.js` (modes, frein LT séparé, frein moteur réglable, navigation des menus à la manette)
derrière l'interrupteur `MANETTE = false`. Le passer à `true` rend le choix « Accélérateur PC » aux
réglages, au paddock et à la pause, tel qu'il était : clavier/clic, molette (gaz dosés par crans),
manette Xbox (RT dosée, LT progressif). Une sauvegarde réglée sur la manette repart au clavier en
attendant. `tools/e2e-pc.js` vérifie le jeu à un bouton et qu'une manette branchée ne fait rien ;
`tools/e2e-manette.js` attend le retour de la manette.

**La pause ne rappelle plus les commandes** (0.52.70) : « dans tous les menus pauses : supprime » le
pavé « Poser le pouce n'importe où… », et sur PC la ligne « Maintiens Espace… » qui en était le
pendant. Elles sont dans « Comment jouer », et l'aide du clavier reste dans les réglages.

Les configurations de freinage proposées au départ sont celles enregistrées pour **la voiture
et le circuit sélectionnés**. Le choix actif, y compris « Par défaut », est mémorisé pour chaque
couple. Les configurations déjà enregistrées sont conservées lors de la mise à jour.

Dans les menus, **stick ou croix** déplace le focus jaune, **A** valide et **B** revient/annule.
**LB/RB** passe d'une rubrique à l'autre, y compris les rails de voitures et de circuits. Les listes
de réglages et un clavier à l'écran permettent aussi de choisir ses options et de saisir un pseudo
ou un code de salon. **X** efface un caractère dans ce clavier. Le focus défile avec la sélection
et reste en place lors des changements de voiture, de livrée ou de réglage.

Sur mobile et tablette, poser le pouce hors du curseur pour accélérer et relâcher pour freiner.
La pastille colorée suit le pouce et exprime l'état d'adhérence ; la vitesse reste au-dessus.
Le curseur vertical choisit la trajectoire, à gauche ou à droite selon les réglages. La minicarte
reste sous la position. Le bouton pause est accessible en haut dans les deux orientations.

Une perte de focus coupe les gaz et met en pause. Une manette débranchée fait de même. Après une
connexion ou une reprise, relâcher RT avant de repartir évite un départ avec la gâchette enfoncée.
La manette utilise la Gamepad API standard du navigateur, sur HTTPS ou localhost ; appuyer une
première fois sur un bouton pour la faire reconnaître.

Captures et vérifications : [variante PC](docs/variante-pc/README.md).

### Statistiques du jeu

La page publique [`analytics.html`](analytics.html), accessible depuis les réglages sans connexion,
présente les visiteurs uniques estimés, visites,
tours, départs, temps de jeu et classements par voiture, livrée et circuit, avec filtres et export
CSV. Elle ne publie que des agrégats, sans identité ni historique individuel.
Graphiques libres Apache ECharts, données dans Supabase. La migration doit être activée avant
que les mesures commencent : [installation et aperçus](docs/analytics/README.md).

> **Version allégée.** Le jeu se limite pour l'instant à la **course rapide**, au
> **contre-la-montre**, à l'**entraînement** (voir [L'entraînement](#lentraînement-05263)) et au multijoueur, avec **trente-cinq voitures en quatre catégories** — F1, GT, GT3
> et prototypes (voir [Quatre catégories](#quatre-catégories)). La carrière reste dans le code sans être
> proposée.

Quatre vues dans les réglages, deux cadrages × deux orientations :

- **En avance, fixe** (par défaut) et **En avance, orientée piste** : la caméra ne suit plus la
  voiture mais la **ligne idéale**, posée plus loin le long du tour, et elle cadre un tiers plus
  large. Elle entre donc dans le virage avant la voiture et en montre la sortie : deux fois plus de
  piste visible devant, mesuré sur les douze circuits. Les deux variantes diffèrent comme les deux
  suivantes : l'une garde le nord en haut, l'autre tourne avec la piste ;
- **Dessus, fixe** : le nord reste en haut, la caméra ne fait que suivre ;
- **Dessus, orientée piste** : la route monte toujours vers le haut de l'écran, ce qui permet de voir
  loin devant même sur un téléphone en portrait.

Le défaut a changé : c'était « dessus, fixe ». Changer un défaut ne change que ce que voit quelqu'un
qui n'a jamais rien réglé — une sauvegarde qui porte déjà un choix le garde, et la migration des
vieilles sauvegardes traduit l'ancien interrupteur plutôt que de les pousser vers le nouveau défaut.

La vue **isométrique** a été retirée : le décor est maintenant dessiné dans toutes les vues, et le
sol incliné ne servait plus qu'à justifier les planches de rotations des voitures. Les anciennes
sauvegardes qui la gardaient basculent en « dessus, fixe » au chargement.

Aucune trajectoire n'est dessinée sur la route. Un **guide de freinage** optionnel (réglages) affiche
devant la voiture un ruban coloré par le profil de vitesse de référence du circuit (vert : plein gaz,
orange : virage moyen, rouge : virage lent) et une barre transversale à l'endroit où il faut lever à la
vitesse actuelle.

Trois trajectoires par circuit : **intérieure** (plus courte mais plus serrée, donc plus lente en
virage), **idéale** (extérieur-intérieur-extérieur) et **extérieure** (plus longue mais plus rapide).
Dépasser = changer de ligne.


## Publier la version jouable (`dist/`)

Le dépôt se joue tel quel ; la version qu'on donne à jouer se fabrique :

```
npm install          # une fois : terser et esbuild
npm run build        # écrit dist/ (option : --domaine=grip.game pour le fichier CNAME)
NODE_PATH=$(npm root -g) node tools/e2e-dist.js    # la vérifie, en ligne puis hors ligne
```

`tools/build-dist.js` ne garde que les deux pages publiques (le jeu et les statistiques) et ce
qu'elles chargent — ni docs, ni images de travail, et **aucun outil** : l'éditeur de circuits et de
décor, l'éditeur de lignes, le banc moteur et `tools/` n'existent qu'en recette (0.52.2) —, **minifie le
code** (terser : commentaires et blancs retirés, variables locales renommées) et ajoute un **service
worker** qui met tout le jeu en cache au premier lancement, environ 50 Mo. Ajouté à l'écran d'accueil
de l'iPhone (Safari → Partager → Sur l'écran d'accueil), le jeu démarre ensuite sans réseau ; le
multijoueur, le tableau mondial et les statistiques gardent besoin du réseau.

**L'iPhone, jeu installé (0.52.3).** La barre d'état est translucide (`black-translucent`) : la page
passe dessous. Les écrans du paddock se décalent de sa hauteur et gardent une bande sombre sous
l'heure. Et iOS 26 annonce en mode installé une fenêtre plus courte que l'écran de la hauteur de cette
barre (WebKit 301108) — d'où une bande noire de 59 points en bas ; la page reçoit donc la hauteur de
l'écran (`min-height` plafonné à `100lvh`, voir la fin de css/style.css). Chromium ne reproduit pas ce
défaut : il se vérifie sur un iPhone. Premier essai (0.52.3) insuffisant sur l'iPhone de Bruno : la
page gardait `overflow: hidden`, qui passe à la fenêtre, si bien qu'iOS ne la voyait jamais plus
haute que sa fenêtre courte. En mode installé, la 0.52.6 lève donc ce verrou (`overflow: visible`,
rebond bloqué par `overscroll-behavior: none`). Si la bande résiste encore, reste la barre d'état
opaque (`black`), qui supprime le défaut au prix du plein écran en haut — et qu'iOS ne lit qu'à
l'installation : il faudrait retirer le jeu de l'écran d'accueil et le remettre.

**Le bandeau de titre tient dans la largeur (0.52.4).** « CONTRE-LA-MONTRE » poussait le logo hors de
l'écran sur la plupart des iPhone. `_ajusteBandeau` (js/ui.js) mesure le bandeau après chaque écran,
chaque changement de largeur et chaque police chargée, et cède de la place dans l'ordre : le titre se
resserre jusqu'à 19 px, « ← RETOUR » devient « ← », le titre descend jusqu'à 16 px, et le logo ne
s'efface qu'en dernier recours (aucun iPhone n'y arrive). Test : `tools/e2e-bandeau.js`.

**Le HUD sous la Dynamic Island (0.52.5).** La marge sûre du haut garde déjà une dizaine de points
sous l'encoche ou l'îlot (59 points pour un îlot qui s'arrête vers 48) : quand elle vaut 40 points ou
plus, le HUD de course remonte à 6 points sous elle au lieu de 14 au-dessous. iPhone SE, iPad et
paysage ne changent pas (`_layoutHud`, js/render.js ; `tools/e2e-pause.js` vérifie le bouton pause).

**Réglages mis de côté (0.52.5 ; partout depuis la 0.52.14).** Le guide de freinage, la télémétrie
(touche G), l'aimant et l'anticipation sont des outils de mise au point. D'abord retirés de la prod
seulement, ils faisaient de la recette une autre version que la prod au lieu de sa suite : ils sont
donc retirés des deux (`REGLAGES_AVANCES = false`, js/career.js ; le code reste). Une sauvegarde qui
les avait changés revient aux valeurs d'origine à la lecture — sinon un aimant réglé un jour resterait
actif sans pouvoir s'éteindre, et le tour sortirait du tableau mondial.

**Recette = prod + ce qui vient.** La recette ne diffère de la prod que par ce qui n'a pas encore été
publié, et par l'infrastructure : le badge RECETTE, des tables de multijoueur à part (préfixe
`recette-`, pour que deux versions du code ne courent pas ensemble), des statistiques marquées
`-recette`, le code source non minifié et sans mode hors ligne (celui-ci se vérifie avec
`tools/e2e-dist.js`), et les outils (éditeurs, banc moteur, diagnostics), qui ne sont pas des écrans du
jeu. Vérifié en 0.52.8 : le build de la source au commit publié redonne la prod à l'octet près (254
fichiers, mêmes empreintes).

**La difficulté** est le niveau des voitures de l'IA (`DIFFICULTY`, js/race.js) : leur marge sur
l'adhérence et leur rythme, et pour les deux derniers niveaux un surcroît d'adhérence. Elle ne sert
qu'en course rapide (et pour l'IA qui complète une table de multijoueur) ; en contre-la-montre, on
roule seul. Elle n'est donc plus dans les réglages, seulement en pastille sur l'écran de départ de
la course.

**Les résultats sur téléphone (0.52.16).** Six colonnes ne tiennent pas dans un iPhone en portrait,
et en paysage l'écran de résultats héritait de la largeur portrait des menus : le meilleur tour était
coupé. En paysage il prend toute la largeur ; sur écran étroit, le modèle passe sous le nom du pilote,
les en-têtes vont à la ligne, et le tableau défile de côté plutôt que d'être tronqué (iPhone SE en
portrait). Test : `tools/e2e-resultats-mobile.js`.

**Discord (0.52.9).** Le serveur du jeu est proposé pour signaler un bug ou faire une demande (salon
des bugs, `DISCORD_BUGS_URL`) dans le menu pause et dans les réglages — la pause d'abord, puisque c'est
là qu'est le joueur quand le bug arrive (Game Developer, « In-Game Bug Reporter Best Practices » ; les
guides Bugnet : la pause, les réglages en repli, jamais le HUD de course) —, et au multijoueur — à l'entrée, puis dans la table tant
qu'on y est seul pilote — pour trouver des joueurs (`DISCORD_JOUEURS_URL`, js/ui.js). Deux invitations
permanentes depuis la 0.52.10.

**Le dernier devlog, sur l'affiche (0.52.85-86).** Sous « Appuie pour commencer », un ticket crème :
son numéro sur une étiquette rouge, son titre, en lien vers itch.io (Bruno : « le titre du devlog le
plus récent et un lien vers la page itch.io où on le trouve », sur l'écran d'avant le menu ; la 0.52.85
l'avait mis sur le menu). Le toucher ouvre itch.io dans un nouvel onglet SANS passer l'affiche :
l'appui qui fait entrer dans le jeu l'épargne, comme le bandeau du jeu hors ligne (js/main.js), et
Entrée sur le lien l'ouvre. Le jeu ne peut pas lire le flux d'itch.io lui-même — pas d'en-tête CORS,
et il tourne aussi hors ligne —, donc le titre est écrit dans `js/ui.js` (`DERNIER_DEVLOG`). **À chaque
nouveau billet**, une fois posté :
`curl -s https://drapiiii.itch.io/grip-racing-the-line/devlog.rss | node tools/dernier-devlog.js`
y met le numéro, le titre et l'adresse du billet le plus récent, puis version, recette, prod. Un billet
annoncé avant d'être posté mène à la page des devlogs ; l'outil ne recule pas vers un numéro plus
ancien, sauf avec `--force`, quand le billet a paru sous un autre numéro que celui annoncé (0.52.87 :
annoncé n° 3, posté n° 2). La version Godot, la base depuis la 0.57.0, recopie le même billet dans
`Titre.DEVLOG` (`godot/scripts/ui/titre.gd`) ; à la 0.57.7, le n° 5, « The Fender Bender MEGA Update », dans
les deux jeux. `tools/e2e-menu.js` vérifie, sur six écrans, le lien, qu'il ne recouvre rien, et que le toucher
laisse l'affiche.

**itch.io (`itch/`).** La page du jeu sur itch.io ne porte pas le jeu : `itch/index.html` (ou
`itch/itch-grip.zip`, la même page zippée) renvoie vers la prod. Le jeu ne doit pas tourner dans le
cadre où itch.io affiche les jeux HTML : la connexion Google y est refusée. Le renvoi emmène donc
l'onglet entier ; comme un cadre ne peut le faire qu'après un clic de l'utilisateur, la page montre
un bouton « Jouer » quand le navigateur refuse le renvoi automatique, et ouvre un nouvel onglet si
itch.io interdit aussi celui-là.

**Le jeu hors ligne, proposé et non imposé (0.52.57).** Le jeu publié pèse une cinquantaine de
mégaoctets ; il ne se télécharge plus de lui-même au premier lancement. Sans téléchargement, il se joue
en ligne comme une page ordinaire. L'écran-titre le propose, avec sa taille : **« Jouer sans réseau ?
Télécharge le jeu (51,3 Mo). »** avec **Télécharger** et **Non merci** (qui ne le repropose plus sur
l'écran-titre). Les réglages portent une ligne **Jeu hors ligne** : « Non téléchargé · version 0.52.57 ·
51,3 Mo » avec **Télécharger**, ou « Téléchargé · version 0.52.57 · 51,3 Mo » avec **Supprimer**, qui
vide le cache sans toucher à la sauvegarde. La taille suit aussi le numéro de version en bas de
l'affiche. Rien de tout cela n'apparaît en recette, qui n'a pas de mode hors ligne : pour l'essayer,
il y a l'**aperçu** (ci-dessous).

**La mise à jour.** La liste des fichiers et leur empreinte (sha-256) sont dans `manifeste.json` ;
`sw.js`, lui, ne change pas d'une publication à l'autre (il a changé une fois, en 0.52.57, pour ne plus
télécharger de lui-même), si bien que le navigateur ne lance jamais de lui-même une mise à jour. C'est
l'écran-titre qui dit où en est le jeu téléchargé, dans une pastille en haut (`js/maj.js`) :

- pas de réseau : **« Hors ligne · version 0.52.57 téléchargée · 51,3 Mo »**, et l'on joue cette version ;
- du réseau, rien de neuf : **« Jeu téléchargé et à jour · version 0.52.57 · 51,3 Mo »** ;
- du réseau, une version plus récente publiée : **« Mise à jour disponible : version 0.52.58 (120 ko) »**
  avec deux boutons, **Mettre à jour** et **Continuer avec cette version**.

Rien ne se télécharge sans réponse. Mettre à jour ne télécharge que les fichiers dont l'empreinte a
changé — les autres sont recopiés de l'ancien cache — en montrant l'avancement ; on peut lancer une
course pendant ce temps : la nouvelle version attend l'écran-titre ou les menus, jamais une course ni
un salon, puis la page se recharge pour la montrer. Si le téléchargement échoue, l'ancienne version
reste entière. Continuer avec cette version ne télécharge rien ; la question revient au lancement
suivant. `tools/e2e-dist.js` vérifie tout cela au format d'un iPhone : proposé et refusé, téléchargé
depuis les réglages, en ligne, hors ligne, une mise à jour d'un seul fichier refusée puis acceptée,
puis la suppression.

**L'aperçu en recette (`apercu/`).** La recette et son aperçu minifié proposent chacun l’installation sur
l’écran d’accueil et le téléchargement hors ligne. Une suppression ou mise à jour du téléchargement
n’agit que sur la version ouverte. L’aperçu utilise les tables du multijoueur, les records et les
statistiques de la recette. `npm run apercu` reconstruit sa distribution et les manifestes hors ligne des deux versions. Ses images
et ses sons sont les mêmes fichiers que ceux du dépôt, que git ne stocke qu'une fois : un aperçu coûte
au dépôt le code minifié, quelques centaines de kilo-octets. L'éditeur n'y est pas, comme en prod.

**Les essais jouables (`essais/`).** Un essai vit sur sa propre branche ; GitHub Pages ne sert que la
recette, et une autre branche n'a donc pas d'adresse où jouer. On en pose une copie compilée, comme
l'aperçu, dans un sous-dossier de la recette — tout reste sur ce dépôt, sans service tiers. Le jeu de la
recette n'en est pas changé, et ni la prod ni l'aperçu ne l'emportent : la fabrication ne copie que ce
que les pages chargent. Même canal RECETTE, même sauvegarde que la recette (même adresse) ; le service
worker de l'essai ne couvre que son dossier.

- Les dégâts font partie du jeu principal de la recette. L'ancien lien `essais/degats/` y renvoie.
- `essais/godot/` — l’export du projet `godot/` de la recette : les 14 circuits, les 35 voitures et
  leurs livrées, l'IA, la course rapide, le contre-la-montre et l'entraînement (fantôme et guide), les
  menus, le son et les effets, la nuit, le français et l'anglais, le multijoueur aux mêmes tables que
  la recette (un joueur Godot et un joueur du jeu web à la même table) ; la physique et la course du jeu web
  portées en GDScript et en C++ (la version Windows prend le C++), et prouvées identiques. Ce n'est pas une copie du jeu web mais l'export web de Godot (WebGL 2) :
  brunodrapi.github.io/Slot_car_racing/essais/godot/. Le décor d'un circuit (`decors/`) se télécharge
  la première fois qu'on y roule. La version Godot s'appelle SLOTLESS (le nom de la future version Steam et iOS) : ses affiches à l'écran titre « Appuie pour commencer », son logo dans les menus. La version Windows est à côté, `essais/godot/SLOTLESS-windows.zip` : elle
  a en plus le multijoueur hors navigateur (l'extension WebRTC de Godot) et la connexion Google par le
  navigateur de l'ordinateur ; les dégâts, les stands et le palmarès sont dans les deux. Le
  détail est dans `godot/README.md` de la branche ; le refaire : `godot --headless --path godot
  --export-release Web` (et `Windows`), puis remplacer le dossier, décors compris
  (`godot/donnees/circuits/*-decor.*` dans `decors/`).

Refaire un essai après un changement de sa branche : sur la branche, `node tools/build-dist.js
--sortie=/tmp/essai --canal=recette` ; puis sur la recette, remplacer `essais/<nom>/` par `/tmp/essai`
et pousser. Le retirer : supprimer son dossier.

**Recette, puis prod.** Deux dépôts, deux publics :

| | adresse | ce qui est servi | dépôt | nom sur l'iPhone |
|---|---|---|---|---|
| recette | https://brunodrapi.github.io/Slot_car_racing/ | le code source, commenté, tel quel | ce dépôt-ci | GRIP Recette |
| prod | https://grip-game.github.io | la version Godot publiée (canal prod), jouable hors ligne | `GRIP-game/grip-game.github.io` | GRIP |

La recette n'a rien à fabriquer : chaque commit poussé ici y est en ligne une minute plus tard. Elle se
reconnaît à une pastille **RECETTE** à côté du numéro de version (`APP_CANAL`, js/version.js), et ses
tables de multijoueur ne croisent pas celles de la prod ; les statistiques marquent ses parties
(`0.45.0-recette`), le tableau mondial est commun. Les deux adresses sont des domaines différents :
chacune a sa sauvegarde, et jouer à l'une ne touche jamais l'autre.

Quand une version est validée en recette, on la passe en prod. **Depuis la 0.57.8, la prod est la
version Godot** (`godot/outils/publie-prod.sh`, détaillé dans `godot/README.md`, « La prod ») ; le ZIP
d'itch.io sort de la même commande :

```
git clone https://github.com/GRIP-game/grip-game.github.io ../grip-game.github.io   # une fois
bash godot/outils/publie-prod.sh ../grip-game.github.io --itch /tmp/grip-itch.zip && git -C ../grip-game.github.io push origin main
```

Jusqu'à la 0.56.4, la prod était le jeu web : `tools/publier.sh` (dist/, minifié) la publiait, et reste
là pour l'historique. La prod Godot garde du jeu web `itch.html` (le pont d'itch.io) et la page des
statistiques, minifiées par `tools/build-dist.js`, et remplace son `sw.js` par une relève qui efface son
cache hors ligne et recharge la page sur la version Godot (`godot/web/releve-sw.js`).

**En prod, les commits sont un journal des versions, pas du code.** Leur message est tiré de
`CHANGELOG.md` — une ligne par changement visible, sans détail technique — pour toutes les versions
publiées depuis celle que la prod porte encore. `publie-prod.sh` (comme `tools/publier.sh`) refuse une version qui n'a pas son
entrée au journal, et un dépôt où une modification n'est pas encore dans un commit. GitHub Pages sert
`grip-game.github.io` à la racine du domaine parce que le dépôt porte ce nom.

La minification gêne la lecture, elle ne l'empêche pas : un navigateur exécute ce qu'il reçoit. Ce qui
protège vraiment le travail, c'est de garder ce dépôt-ci privé et de ne publier que `dist/`.

## À plusieurs

Une table, un code de quatre lettres. L'un ouvre la table et dicte son code, les autres le
saisissent ; jusqu'à huit pilotes. Chacun choisit sa voiture, se déclare prêt, et l'hôte lâche le
drapeau. Après l'arrivée on retombe sur la table, prêts à repartir.

| Format | Sur la piste | Contacts |
| --- | --- | --- |
| **Course** | tout le monde sur la grille, complétée par des IA | oui |
| **Duel** | les humains et personne d'autre | oui |
| **Contre-la-montre** | les humains, chacun son tour | non, les voitures se traversent |

**Chaque pilote simule sa voiture localement.** Gaz, petites pulsations, freinage, dérapages et
barrières réagissent sans attendre un aller-retour réseau. L’hôte simule les IA, arbitre les contacts
et rassemble les tours, pénalités et résultats. Les voitures proches reçoivent des états détaillés
à environ 30 Hz, les éloignées une progression simplifiée à 5 Hz ; un freinage ou changement de
commande important est relayé immédiatement. Les adversaires sont extrapolés brièvement (150 ms
maximum), avec retour anticipé au détail selon la distance, la caméra et le rapprochement.

Le **ping aller-retour vers l’hôte** est mesuré chaque seconde, dans le salon et pendant la course.
L’hôte voit la plage des pings de ses invités. Ce ping n’est pas le délai complet entre deux
invités : leurs deux trajets via l’hôte s’additionnent. Une valeur absente ou périmée affiche « — ».
Tous les pilotes doivent recharger la version **0.35.0** ou suivante pour utiliser ce protocole.

Les paquets portent une course, une séquence ou un horodatage ; les anciens états sont ignorés.
Les contacts décidés par l’hôte sont identifiés et acquittés pour ne s’appliquer qu’une fois.
Les contacts trop incertains sont ignorés plutôt que d’imposer une poussée invisible. La course
continue pendant l’ouverture du menu de pause en ligne. La clôture intervient au plus tard trente
secondes après le premier arrivé, plus tôt quand tous les pilotes ont terminé.

Voir [l’architecture et les vérifications](docs/multijoueur/architecture-physique.md).

**Rien ne passe par un serveur de jeu.** Les données vont directement d'un appareil à l'autre en
WebRTC ; un annuaire public (le courtier PeerJS) ne sert qu'à présenter les deux navigateurs l'un à
l'autre au moment de rejoindre, et ne voit jamais une seule image de course. Rien n'est conservé :
fermer la page ferme la table. Deux limites en découlent — l'annuaire est un service gratuit, il peut
être lent ou indisponible, et faute de serveur de relais deux réseaux très fermés peuvent ne jamais
se joindre. Le jeu le dit alors au lieu d'attendre. Pour pointer son propre serveur de signalisation :

```html
<script>window.SLOT_RACER_RTC = { peer: { host: 'exemple.net', port: 443, path: '/', secure: true } };</script>
```

Le transport vient de *Botminton*, où la même surface sert aussi de secours à la capacité `room` de
claude.ai.

## Voitures dessinées

Un modèle peut fournir un **dessin de la vraie voiture vue à la verticale** (`top` dans
`js/cars.js`), qui remplace alors la silhouette vectorielle : ce sont des voitures précises dans
leurs couleurs, pas une forme à peindre. L'ombre suit leur contour au lieu
d'être un rectangle posé dessous — la silhouette est remplie de noir une fois et gardée.

`tools/topcar.py <image> <id du modèle> [--nose=left] [--tol=14] [--peel=0]` prépare une
illustration. Le fond est retiré par **remplissage depuis le bord** et non par seuil de couleur :
une M1 Procar est blanche sur fond blanc, et un seuil la mangerait entière — le trait sombre qui
entoure la carrosserie arrête le remplissage, le blanc intérieur est conservé.

`--tol` se règle **sur la voiture, pas sur le fond** : il doit rester sous l'écart qui sépare le
fond du bord le plus clair de la carrosserie. Quatorze pour une M1 blanche, quarante-cinq pour une
Countach noire. Trop serré sur celle-ci, il laisse un liséré blanc tout autour. L'image est ensuite redressée
(l'axe long de la voiture est mesuré et ramené à l'horizontale, ce qui a valu un tiers de degré à la
F40) puis tournée pour que l'avant pointe vers la droite, ce que le jeu attend.

Une **photographie** demande un réglage de plus. Une illustration à plat s'arrête sur un trait net,
mais une photo pose une ombre douce sous la voiture : elle s'enfonce dans le blanc, le remplissage
s'arrête là où elle devient trop grise, et il reste un liséré. `--peel=6` l'épluche, couche par
couche, en ne retirant que les pixels du pourtour encore presque blancs — sur une épaisseur bornée,
pour qu'un reflet clair de la carrosserie ne serve jamais de porte d'entrée vers l'intérieur. Le
liséré ne fait que trois millièmes de la surface, mais c'est lui qu'on voit : en réduisant l'image
à quatre cents pixels, il se fond en un halo gris tout autour de la voiture.

Le dessin est mis à l'échelle sur la **longueur** de la voiture, en gardant ses proportions : une
illustration inclut les rétroviseurs et l'aileron, elle sort donc un peu plus large que la boîte de
collision.

## Changer un réglage ne renvoie plus la page en haut

Chaque choix de l'écran de départ — le nombre de tours, le circuit, la voiture, la difficulté —
reconstruit l'écran entier. Or remplacer le contenu d'un conteneur remet son défilement à zéro : on
choisissait ses tours en bas de page et on se retrouvait en haut, à devoir redescendre pour le
réglage suivant. Mesuré, la page sautait de **1677 pixels**.

Le défilement est conservé quand l'écran redessiné est **le même**, reconnu par une clé que chaque
écran se donne — `depart:race`, `salon`, `coupe:<id>`, `atelier`. Se fier à la seule classe CSS ne
suffirait pas : plusieurs écrans partagent `scroll`, et on arriverait sur le second à la hauteur où
l'on avait laissé le premier. Sans clé, on repart du haut, ce qui est le bon comportement quand on
change d'écran.

`tools/e2e-menu.js` fait ce que fait le joueur : il descend, il clique sur un réglage, il regarde où
il est. Il vérifie aussi l'autre moitié de la règle — revenir au menu puis rouvrir l'écran doit
repartir du haut — sans quoi le remède serait pire que le mal. Et il commence par s'assurer que
l'écran défile vraiment : sur une page trop courte pour défiler, l'essai passerait sans rien prouver.

## Les trois trajectoires

La trajectoire idéale n'est pas devinée, elle est **résolue**. On écrit la ligne comme un décalage
latéral `a(i)` à chaque mètre du circuit — le point vaut alors `C(i) + n(i)·a(i)` — et on cherche les
décalages qui font que le chemin plie le moins possible :

> minimiser Σ |P(i-1) − 2·P(i) + P(i+1)|², la ligne devant rester sur la route

C'est la trajectoire de courbure minimale, et elle produit le **extérieur-corde-extérieur** toute
seule : le solveur découvre qu'entrer large permet de prendre le virage sur un plus grand rayon, et
que le virage suivant décide du côté de sortie. Rien sur les virages n'est écrit nulle part — la
forme de la route et sa largeur suffisent.

Elle est résolue par relaxation, sur une **échelle de portées**. Faite au mètre seulement, la
relaxation ne finit jamais : une passe ne transporte un changement que d'un échantillon, si bien
qu'au bout de six cents passes le bout d'une ligne droite ignore encore le virage vers lequel elle
mène — alors qu'une trajectoire idéale, c'est précisément le virage qui remonte la ligne droite.
On mesure donc d'abord le pli entre des points distants de soixante-quatre mètres, ce qui trouve la
forme d'ensemble, puis on resserre jusqu'au mètre.

Les deux autres lignes sont des décalages par rapport à la rapide, et non des lignes à part
entière : l'intérieure ferme la porte, l'extérieure passe autour.

### L'intérieure était à l'extérieur

Elle y était **99 % du temps**, mesuré. Le fichier portait d'ailleurs deux commentaires
contradictoires sur le sens d'une courbure positive, l'un disant à droite et l'autre à gauche : une
convention de signe qui n'est écrite qu'en prose finit toujours par se retourner.

La question se tranche par la géométrie. La dérivée seconde de l'axe pointe vers le centre de
courbure ; projetée sur la normale, elle dit de quel côté ce centre se trouve, donc où est
l'intérieur du virage. Ouverte sur quinze mètres, parce que sur un seul pas elle ne pèse que
quelques millimètres pour un virage de 250 m de rayon et que sa direction n'est alors que du bruit.

`tools/cotes.js` mesure le résultat, et surtout il porte un contrôle qui ne dépend d'aucune
convention : **la longueur**. Une ligne qui prend l'intérieur des virages est plus courte que la
ligne de course, une qui prend l'extérieur plus longue. C'est vrai quel que soit le sens des
normales, et ça ne se laisse pas tromper par le point de corde — là où la rapide touche déjà le bord
intérieur, l'intérieure n'a nulle part où aller, et une mesure point par point la déclarerait
fautive alors qu'elle n'a rien fait de mal.

| | avant | après |
|---|---|---|
| intérieure du bon côté, en virage | 1 % | **94 %** |
| intérieure du bon côté, **à l'approche** | — | **86 %** |
| longueurs cohérentes | 3 circuits sur 12 | **12 sur 12** |
| écart des lignes en ligne droite | 3,5 m | **7,8 m** |
| tour où les lignes se confondent | 13 % | 4 % |
| sorties de piste de l'IA, douze circuits | 119 | **104** |

### La mesure ne regardait pas où le joueur regarde

Premier verdict : 91 % en virage, affaire classée. Puis, sur Monza, la ligne intérieure passait
visiblement à l'extérieur d'un virage. Les deux ne se contredisaient pas — la mesure ne comptait que
les échantillons **en** virage, alors qu'une ligne intérieure n'est pas d'abord une ligne de virage :
c'est celle qui **arrive** du côté intérieur du virage qui vient, cent mètres avant le point de
corde. C'est là qu'elle ferme la porte, et c'est là qu'elle se voit.

Mesurée sur l'approche — les quatre-vingts mètres avant l'entrée — elle n'était du bon côté que
**71 %** du temps, et 55 % au Nürburgring. La règle partageait chaque ligne droite en deux, moitié au
sens du virage précédent : sur cette première moitié, l'intérieure longeait encore le côté du virage
d'avant, donc l'extérieur de celui qu'elle abordait. Le sens du virage précédent n'est désormais tenu
que le temps de se déplier, une trentaine de mètres, et toute la suite de la droite appartient au
virage qui vient.

### Un seuil relatif se trompe sur les tracés contrastés

Le défaut que Monza montrait encore. Décider s'il y a « assez de virage pour choisir un côté » avec
un seuil relatif au virage le plus serré du circuit marche sur un tracé homogène et pas ailleurs : à
Monza les chicanes font 22 m de rayon, si bien qu'une grande courbe de 234 m tombait sous 18 % du
maximum, était classée ligne droite, et héritait du sens de ses voisines — les deux lignes s'y
retrouvaient inversées sur cinq mètres d'écart, dans exactement le genre de virage rapide où le choix
de ligne décide d'un dépassement.

Le seuil est maintenant d'abord absolu, et dit la chose physique : en deçà de 400 m de rayon, il y a
un côté à choisir. Le seuil relatif reste comme plafond, pour qu'un tracé sans aucun virage serré
laisse quand même ses grandes courbes décider.

### Des voies séparées dans les lignes droites

Trois lignes qui se confondent dès que la route est droite ne laissent aucune place pour doubler.
Elles se confondaient sur 13 % du tour, parce que le sens venait de la courbure locale : nulle en
ligne droite, donc les trois lignes au même endroit.

Deux exigences tirent en sens contraire. Chaque virage doit imposer son vrai sens, sinon l'intérieure
repart à l'extérieur ; et les lignes doivent rester écartées là où la route est droite. Un lissage ne
peut pas les satisfaire toutes les deux : large, il écrase les virages courts ; étroit, il laisse les
lignes se rejoindre. Les deux premières tentatives ont échoué exactement là — la seconde donnait 98 %
à l'extérieure mais retombait à 57 % sur l'intérieure.

La sortie est de ne pas moyenner du tout. Chaque virage décide de son sens, franchement ; entre deux
virages, le sens est **tenu** plutôt qu'interpolé. Deux virages de même main laissent donc les lignes
écartées d'un bout à l'autre de la droite qui les sépare, et deux virages de mains opposées se
partagent la droite en deux, le croisement tombant au milieu. C'est l'idée reprise des tracés à voies
commutées : des voies qui restent séparées et se croisent à des **endroits choisis**, plutôt qu'un
fondu qui les colle l'une à l'autre sur des centaines de mètres.

### Vérifier le curseur en conduisant, pas en relisant

Le curseur de ligne a l'air juste dans le code : en bas il vaut −1, il est étiqueté « intérieur », et
`targetLat` renvoie alors la ligne intérieure. Mais ce fichier a déjà eu l'air juste alors qu'il ne
l'était pas. `tools/curseur.js` conduit donc : curseur à fond d'un côté, voiture seule, un tour
lancé, et on relève sa position réelle virage par virage. La chaîne éprouvée va du curseur aux roues
— `input.sel`, `race.update`, `car.sel`, `targetLat`, le pilote automatique, la position.

**Verdict : pousser le curseur vers l'intérieur place bien la voiture à l'intérieur, dans 95 % des
virages.** Le câblage est juste.

Deux pièges se sont présentés en chemin, et aucun n'aurait été visible en relisant le code.

Le premier essai conduisait avec le pilote automatique. Or, sans personne à dépasser, celui-ci remet
la sélection à zéro à chaque pas : le curseur du joueur n'arrivait jamais aux roues. La mesure
donnait le même écart moyen au centimètre près pour les deux positions du curseur — elle ne mesurait
rien, et elle annonçait pourtant un défaut.

Le second demandait « la voiture est-elle du côté intérieur du virage ». Cette question n'a pas de
réponse au point de corde : la ligne de course y touche déjà le bord intérieur, la ligne intérieure
aussi, les deux se confondent légitimement et le signe de leur écart ne veut rien dire. La mesure
plafonnait à 46 % en comptant du bruit. La bonne question est celle que le joueur pose, et elle est
relative : en poussant vers l'intérieur plutôt que vers l'extérieur, est-ce que je me retrouve plus
à l'intérieur ?

### Le curseur est asymétrique, et c'est de la géométrie

Ce qui se ressent comme un défaut reste vrai, et se mesure. L'écart à la ligne de course, en médiane :

| | en virage | à l'approche | en ligne droite |
|---|---|---|---|
| intérieure | 0,7 m | 3,8 m | 7,2 m |
| extérieure | 6,5 m | 3,5 m | 1,2 m |

Les deux lignes se séparent dans des **zones opposées**, et c'est juste : on ferme la porte *avant*
le virage, on passe autour *pendant*. Mais en virage, pousser vers l'extérieur déplace la voiture de
six mètres et pousser vers l'intérieur de moins d'un — d'où l'impression que le curseur n'a qu'un
côté.

La cause n'est pas un réglage : **la ligne de course prend déjà la corde**. Elle est la trajectoire
de courbure minimale, elle vient toucher le bord intérieur à chaque apex, et il n'existe donc aucune
place « plus à l'intérieur » dans un virage. Symétriquement, en ligne droite elle se place déjà du
côté extérieur du virage qui vient, et il n'y a rien de plus à l'extérieur.

Deux constructions ont été essayées pour corriger l'asymétrie, mesurées, et écartées. Viser
franchement les deux bords au lieu d'une fraction de la place restante : **217 sorties de piste** sur
les douze circuits contre 94, sans gagner un point sur le curseur. Faire de l'intérieure le chemin le
plus court du couloir — le fil tendu, qui est la vraie ligne défensive et serre tous les apex :
**228 sorties**, parce que la plus courte est aussi celle de plus petit rayon et que les voitures ne
la tiennent pas. La construction en place reste la meilleure des trois sur les deux tableaux.

### Les bords de piste disent de quel côté est la corde

Les deux lignes blanches de part et d'autre de la route ne disaient rien. Elles portent maintenant le
côté du virage : **froid vers l'intérieur, chaud vers l'extérieur**, avec les couleurs mêmes du
curseur de ligne, pour que le lien se fasse sans légende. Là où les deux lignes de conduite se
croisent, les teintes des bords s'échangent aussi — le croisement se voit donc sur la route, à
l'endroit où il se produit.

Chaque bord est découpé en tronçons plutôt que teinté d'un bloc : un raccord de rendu fait soixante
mètres et traverse parfois un changement de main, si bien qu'une couleur unique mentirait sur la
moitié de sa longueur. Le point de bascule appartient aux deux tronçons, faute de quoi un trou blanc
apparaîtrait entre eux.

Le sens qui les teinte est la donnée même qui construit les lignes, et non une seconde estimation qui
pourrait en diverger. `tools/cotes.js` le vérifie contre la géométrie du tracé : **juste dans 99 %
des virages**. Un bord teinté à l'envers dirait au joueur le contraire de ce qu'il voit, ce qui est
pire que de ne rien dire.

### Le limiteur rabattait l'intérieure

Le défaut qui restait après tout cela, et le plus instructif. Le limiteur de pente s'appliquait à la
**position** de chaque ligne : 0,07 m par mètre pour les deux secondaires, 0,30 pour la rapide. Or la
rapide se déporte donc quatre fois plus vite que les autres ne peuvent la suivre. Dans une entrée de
virage, l'intérieure ne pouvait pas l'accompagner et se faisait littéralement rabattre — les deux
lignes ne se trouvaient de part et d'autre de la rapide que **60 % du temps**.

Le limiteur porte maintenant sur l'**écart à la ligne de course**, pas sur la position. C'est ce qui
a un sens : une voiture sur la ligne intérieure roule sensiblement parallèle à la rapide et ne s'en
écarte que progressivement. Les deux lignes sont désormais de part et d'autre 85 % du temps, et c'est
ce seul changement qui a fait passer l'intérieure de 57 à 91 %.

Sa valeur est mesurée et non choisie, parce qu'elle arbitre deux choses opposées : trop basse, la
ligne intérieure n'a pas le temps de traverser la piste avant le virage ; trop haute, elle traverse
plus vite que les voitures ne savent suivre. Balayée sur les douze circuits, avec d'un côté la part
de l'approche réussie et de l'autre les sorties de piste en course :

| pente | approche juste | sorties de piste |
|---|---|---|
| 0,07 | 82 % | 98 |
| **0,10** | **84 %** | **97** |
| 0,12 | 85 % | 109 |
| 0,18 | 86 % | 147 |

Le coude est à 0,10 : au-delà on gagne un point d'approche et on paie douze sorties.

**Ce chiffre vaut pour les lignes calculées, pas pour celles qu'on dessine (0.52.35).** Appliqué aux
trajectoires tracées à la main, il réécrivait l'intérieure et l'extérieure dans chaque virage serré :
à Monaco, 17 % du tour à plus d'un mètre du dessin, jusqu'à 5,6 m, justement dans les virages que
Bruno venait de reprendre — il ne retrouvait pas ses lignes en course. Un circuit qui porte ses
lignes (`def.lines`) leur laisse donc la liberté de l'idéale, 0,30 m par mètre : 6 % du tour à plus
d'un mètre du dessin. Sans aucun limiteur on ne gagne qu'un point (5 %) et l'IA sort davantage en
course ; à 0,30, une sortie en quatre courses de 400 s à Monaco, comme à 0,10, et aucune en forçant
trois voitures sur chacune des trois lignes pendant 200 s sur les cinq circuits à lignes dessinées.
Ce qui reste d'écart est surtout l'endroit où l'idéale dessinée sort de l'enveloppe
intérieure/extérieure : la ligne de côté s'y range sur l'idéale, sinon le levier reculerait.

**Ce qui la retenait au milieu de la piste**, avant, n'était pas seulement la formule qu'elle
remplace : un limiteur bornait le déplacement latéral à sept centimètres par mètre parcouru. À ce
rythme, traverser sept mètres de route demande cent mètres — la ligne n'atteignait jamais
l'extérieur avant un virage. La trajectoire résolue a droit à trente centimètres par mètre ; sa
courbure est déjà la plus faible que la route autorise, un plafond de pente ne peut que la
réaplatir vers le centre.

Au banc d'essai (`tools/step.js`, une voiture seule à 95 % de la limite), les douze circuits gagnent
entre une et quatre secondes au tour, sans une seule sortie de piste, et la demande d'adhérence
reste au niveau d'avant. En course l'IA est aussi plus propre : soixante sorties sur les douze
circuits contre près de deux cents.

Et les trois lignes veulent enfin dire quelque chose. Avant, le tour idéal de l'intérieure, de la
rapide et de l'extérieure tenait en une seconde d'écart à Monza — autant tirer au sort. Maintenant
la rapide est à 61 s, les deux autres à 73 et 74.

## Physique

La ligne est une **intention de trajectoire**, jamais une position imposée : le pilote automatique ne
fournit qu'un angle de braquage, tout le reste sort de la physique. La voiture est un corps libre, avec
une direction (là où elle pointe) et une vitesse (là où elle va) qui ne coïncident que tant que les
pneus ont de la marge.

```
ligne visée → braquage désiré → forces des deux trains → rotation (lacet) + glissement → position
```

- **Deux trains, deux angles de dérive.** Chaque essieu calcule la vitesse latérale de ses roues divisée
  par la vitesse de roulement : c'est son angle de dérive. La force latérale monte linéairement jusqu'à
  un angle de dérive optimal (`slipPeak`, propre à chaque catégorie) puis sature — au-delà, le pneu ne
  donne plus rien de plus et la voiture glisse. Un temps de relaxation empêche les forces d'apparaître
  d'un coup.
- **Sous-virage d'abord.** Trop vite en entrée de virage, l'avant sature : la voiture tourne moins que
  demandé et va au large, sans jamais partir brutalement. C'est le comportement par défaut sur un simple
  excès de vitesse.
- **Survirage sur grosse perte.** Si l'arrière sature avant l'avant (voiture instable, choc, gravier d'un
  seul côté), l'arrière s'ouvre, l'angle de dérive de la caisse monte, et le pilote applique
  naturellement du contre-braquage : le correcteur travaille sur la **vitesse de lacet**, donc dès que la
  voiture tourne plus vite que la ligne ne le demande, le braquage s'inverse tout seul.
- **Retour progressif.** L'adhérence revient quand les angles de dérive redescendent. Rien n'est jamais
  recollé à la ligne, ni sur la route ni dans le bac à gravier : la voiture y entre et en sort sur sa
  vraie trajectoire, avec sa vraie vitesse.
- Résultat visé : un **drift quatre roues** visible à la limite, sans le moindre coup de volant du joueur.
- **L'appui est à l'échelle des circuits (0.52.60).** Voitures et routes sont à taille réelle, mais les
  circuits n'ont qu'environ la moitié de leur longueur (médiane 0,56) : les virages ont la moitié de leur
  rayon, on y passe 0,75 fois moins vite, et l'appui, qui va comme le carré de la vitesse, n'apportait
  presque plus rien (16 à 25 % de l'adhérence d'une F1 en virage, 87 % du temps en virage sous 150 km/h).
  `APPUI_ECHELLE = 1,8` (js/cars.js) calcule l'appui sur la vitesse qu'aurait la voiture dans le vrai
  virage ; le plafond (1,8 fois l'adhérence mécanique) ne bouge pas.
- **Des pneus par catégorie (0.52.60).** Les F1 atteignent leur pic plus tôt (`slipPeak` 0,08 rad), ont
  l'arrière plus tenu et un décrochage plus doux ; les protos sont entre les deux ; les GT gardent leur
  glisse. Dérive au 95e centile en virage, au pilote automatique sur six circuits : F1 3,2 à 4,8° (6,4 à
  9,0° avant), protos 4,9 à 6,7°, GT vers 8,6°, sans aucune sortie de plus. Les mesures :
  `docs/appui/README.md`.
- **Hors piste**, l'herbe et le gravier freinent le vecteur vitesse entier : une voiture qui arrive en
  travers est ralentie en travers. Après 8 secondes d'ensablement, les commissaires la remettent au bord
  de la piste, dans le bon sens et au pas.

Les changements de trajectoire sont eux aussi progressifs : déplacer le curseur déplace l'intention, pas
la voiture.

### En glissade : rattraper la voiture d'abord, la ligne ensuite (0.44)

La visée compare la position à la ligne à chaque image, glissade comprise. Une voiture qui glisse vers
l'extérieur s'écarte de sa ligne, et la visée réclamait alors un virage **plus serré que la ligne** pour
la rattraper — plus de rotation, demandée à des pneus qui n'en donnaient déjà plus. Mesuré sur une
voiture qui entre trop vite : dans un tiers des images où l'arrière glisse, la demande dépassait la
courbe de la ligne elle-même. (Les glissades sont d'ailleurs surtout à l'arrière : 93 % du temps de
glisse, sur la voiture du joueur sans aimant.)

Les pilotes font l'inverse — stabiliser d'abord, passer large ensuite — et les voitures de course
autonomes de Stanford aussi : leur enveloppe de stabilité passe avant le suivi de trajectoire. Deux
règles en découlent, dans `js/car.js` (`GLISSADE`) :

- **Tant qu'un essieu est au-delà du pic de ses pneus, la courbe demandée ne dépasse pas celle de la
  ligne.** Plus ouverte ou de l'autre côté, elle passe toujours : le contre-braquage n'est pas bridé.
- **En travers (dérive au-delà de 0,15 rad), le freinage automatique pied levé ne garde que 30 % de sa
  force.** Lever et freiner en pleine glissade déleste l'arrière : c'est le geste que toutes les écoles
  de pilotage interdisent. Le frein manuel d'une manette n'est pas touché.

`tools/glissade-banc.js` le mesure (six circuits × trois catégories, deux tours, aimant coupé, deux
tirages) :

| Allure | Moteur | Sorties | Tête-à-queue | Temps total |
| --- | --- | --- | --- | --- |
| Trop vite (marge 1,15) | avant | 39,5 | 96 | 3 373 s |
| Trop vite (marge 1,15) | après | 19 | 28,5 | 3 145 s |
| À la limite (marge 1,00) | avant | 0 | 2,5 | 3 184 s |
| À la limite (marge 1,00) | après | 0 | 0 | 3 157 s |

À la limite, la voiture s'écarte un peu plus de sa ligne en moyenne (0,77 m au lieu de 0,65) : elle
passe large au lieu de forcer. Trois fausses pistes, essayées et écartées : viser depuis la direction de
la vitesse plutôt que du cap de la caisse (188 sorties, 267 tête-à-queue — le résultat de Kapania et
Gerdes, retrouvé), abaisser le plafond de dérive avant au pic (rien à gagner), et garder la retenue une
demi-seconde après la glissade (la voiture ne revient plus sur sa ligne et sort). Le rapport complet,
avec la littérature du pilotage : « GRIP — Garder le contrôle d'une voiture en dérapage ».

**Comparé, et gardé (0.52.1 – 0.52.2).** La recette est revenue un temps au comportement d'avant
la 0.44 pour que Bruno compare les deux ressentis (au banc, trop vite : 39,5 sorties et 96
tête-à-queue sans ces corrections, 19 et 28,5 avec). Verdict : « c'est mieux avec la modif qu'avant,
donc on garde le tout ». Les deux corrections tiennent à un interrupteur, `GLISSADE.rattrapage`
(js/car.js), resté à `true`.

Les notes de difficulté des GT (`diff`, `js/cars.js`) n'ont pas été recalculées. `tools/difficulte.js`
donne maintenant un autre classement (Countach 3 → 0, M1 3 → 1, 240Z 3 → 2, 911 Turbo 5 → 4, Type E
1 → 2), en partie parce que son critère de reprise — revenir à trente centimètres de la trajectoire
d'origine en cinq secondes — compte comme un échec la voiture qui passe large exprès.


### Le jeu en anglais (0.48)

Tout ce qu'un joueur voit existe en français et en anglais. Le choix est **en tête des réglages** :
deux boutons, « Français » et « English », sous l'intitulé « Langue · Language » qui se lit dans les
deux langues — c'est justement quand on ne comprend pas l'écran qu'on cherche ce réglage. Le choix
bascule l'écran à l'instant et se garde dans la sauvegarde ; au premier lancement, le jeu prend
l'anglais si le navigateur est en anglais, le français sinon.

- **Le dictionnaire** est `I18N` dans `js/ui.js` (`t(clé)` dans l'interface). Ce qui vit hors de
  l'interface — le spectateur et son bilan de course, le salon, le canevas — passe par
  `traduit(clé)`, qui lit le même dictionnaire. Les erreurs du réseau naissent en français dans
  `net.js` et `room-rtc.js` et sont dites dans la langue du joueur au moment de l'affichage
  (`netErreur`).
- **Les livrées** portent leur nom anglais à côté du français (`en` dans `js/cars.js`) quand elles
  se décrivent : « Noir et or · Andretti · 1978 » → « Black and gold · Andretti · 1978 ».
  `nomLivree(livrée, langue)` choisit. Les noms propres (voitures, circuits, pilotes, équipes) ne
  changent pas.
- **La page des statistiques** prend la langue de la sauvegarde ; son HTML garde le français et
  chaque texte a sa clé (`data-i18n`).
- Les outils de création — éditeur de circuits, éditeur de lignes, banc moteur — restent en
  français : aucun écran du jeu n'y mène.

`tools/e2e-anglais.js` règle le jeu en anglais et passe par tous les écrans, sur iPhone et sur
ordinateur — titre, nom, accueil, réglages, préparation et records, carrière, coupe, atelier, salon,
course (y compris ce que le canevas dessine), pause, résultats, spectateur, statistiques — à la
recherche du moindre mot français ; il vérifie aussi le bouton « English » des réglages.

### Les noms affichés : voitures, constructeurs et circuits (0.47)

Les 25 voitures et les 13 circuits portent des noms fictifs, arrêtés dans `tools/noms-affichage.json`
(la source de vérité de la correspondance). Seul le champ `name` du registre a changé
(`js/cars.js`, `js/tracks.js`), voiture par voiture et circuit par circuit, par identifiant : les
`id`, les sprites, les sons, les livrées, les tracés et la physique sont intacts, si bien que les
records (`circuit|catégorie|voiture`), les sauvegardes, les réglages et le multijoueur, qui ne
transportent que des identifiants, retrouvent tout. Les noms sont identiques en français et en
anglais. Les livrées qui portaient le nom de la voiture le suivent (Stallone Furioso, Moonshine
Sting, Breithüft Langheck, Kaminari Hayate), et **aucune livrée ne nomme plus de marque**, ni
constructeur ni sponsor (0.47.1) : « JPS · Andretti · 1978 » devient « Noir et or · Andretti ·
1978 », « Martini » devient « Blanc rayé · 46 » — la couleur du dessin, le numéro, le pilote ou
l'équipe. Les 31 livrées renommées sont dans la même table ; leurs `id` et leurs fichiers ne
changent pas, si bien que la livrée choisie dans une ancienne sauvegarde est retrouvée. Les dessins
eux-mêmes n'ont pas été retouchés. Les commentaires du code et cette documentation
continuent de nommer les vrais modèles et circuits quand ils servent à les identifier.

`tools/e2e-noms.js` le vérifie : les 25 + 13 noms de la table, les livrées, aucune marque dans leurs noms, les menus identiques en français et
en anglais, trois voitures sur quatre circuits (dessin, caractéristiques, mini-carte), un ancien
record retrouvé par identifiants, une grille en ligne reçue par identifiants. Avec
`--reference=<commit>`, il compare aussi tout le reste des registres à un état antérieur.

### Le levier de ligne : des crans, et un clac (0.46)

Le levier se dessine comme une grille de levier de vitesse : une fente, un creux à chaque cran cerclé
de la couleur de sa ligne (jaune, idéale, bleue, et la coche des stands quand elle est ouverte), et un
pommeau qui prend la couleur du cran choisi. **Il n'a que ses crans.** Le doigt peut glisser où il
veut : la poignée reste dans son cran jusqu'à ce qu'il ait passé le milieu vers le suivant (de 12 %
de l'écart, pour ne pas battre sur la frontière), puis elle y saute d'un coup — la voiture ne vise
plus jamais un mélange de deux lignes. Chaque changement de cran fait un **clac**, au doigt, au clavier
et à la manette : un claquement de métal et un coup sourd, un peu plus aigu en montant. Le son est
fabriqué par le jeu (`clac`, js/audio.js), sans fichier. `tools/e2e-levier.js` fait glisser le doigt
pixel par pixel sur toute la course du levier et vérifie les trois crans, les franchissements et les
clacs.

**La touche ESPACE au départ (0.56.11).** Au clavier, les feux ne portent plus de consignes écrites
(« Maintiens Espace pour accélérer », « ↑ / ↓ : trajectoire ») : à la place, la touche ESPACE des
animations de « Comment jouer », beige, qui respire tant qu'on n'y a pas touché et devient verte, avec
un V dans un rond à côté, quand on la tient (`_toucheEspace`, js/render.js). Au doigt, à la molette et à
la manette, les consignes restent. `tools/e2e-espace.js` le vérifie et la photographie.

**Le moteur démarre sur « En piste » (0.56.10).** Le démarreur, le moteur qui prend, deux coups de gaz
et le ralenti, cinq secondes et demie (`sounds/effets/demarrage.mp3`, le silence du début ôté) : il
part au clic, couvre le chargement de la course et s'éteint quand le moteur du jeu prend le relais
(`demarre`, js/audio.js). Chargé dès que le son s'ouvre, pour partir sans attendre.
`tools/e2e-demarrage.js` le vérifie, servi en http.
En 0.56.12 (« je n'entends pas le moteur, juste le clic ») : il jouait, mais les boucles du moteur de la
course partaient au ralenti une seconde plus tard et le couvraient. Le fichier est remonté (crête à
-1,6 dB) et le moteur de la course se tait 3,6 s, puis prend le relais en 1,4 s (`partMoteur`).

**La musique dès le menu, et la pastille FREINAGE (0.56.12).** La musique ne venait qu'après le menu :
son fichier ne se chargeait qu'au premier son, et un iPhone ne laisse partir une balise audio que dans
le geste du joueur. Elle se précharge à l'ouverture du jeu (64 kb/s, 1,4 Mo) et démarre dans le geste
qui quitte l'affiche ou prend un bouton. La liste du FREINAGE est dessinée comme les autres valeurs
vertes (`appearance:none`, la flèche en SVG) : un iPhone la dessinait à sa façon, plus haute.

**La musique des menus (0.56.9).** « Too Cool », de Kevin MacLeod (incompetech.com), sous licence
Creative Commons BY 4.0 — le crédit est en bas des réglages. Elle boucle à l'accueil, au paddock, aux
réglages, au salon et aux résultats, très bas (0,12 sous le volume général de 0,5), monte et descend en
fondu, se tait en course et suit le réglage du son (`musique`, js/audio.js). Elle passe par le contexte
audio : sur iPhone, le volume d'une balise audio ne se règle pas. Réencodée à 96 kb/s
(`sounds/musique/too-cool.mp3`, 2,2 Mo). `tools/e2e-musique.js` la vérifie au menu, en course, au retour
et son coupé.

**Les menus cliquent (0.56.8).** Chaque bouton des menus, et chaque choix d'une liste des réglages,
fait un petit clic sec, de la famille du clac mais deux fois plus court et plus discret (`clic`,
js/audio.js) ; à la souris, au doigt, au clavier et à la manette, puisque tout passe par `_act`. Le
même son dans la version Godot. `tools/e2e-clics.js` compte un clic par geste et vérifie qu'il se tait
quand le son est coupé.

### Changer de ligne sans se mettre en travers (0.45)

Changer de ligne au levier faisait-il sortir la voiture ? `tools/changement-ligne-banc.js` le mesure :
six circuits × trois catégories, un changement de ligne tiré toutes les 120 à 300 m, et un pilote
« humain » qui freine aux bons endroits mais garde les gaz en grand partout ailleurs — le joueur à un
bouton. Sur 151 km :

| Pilote humain | Sorties | Tête-à-queue |
| --- | --- | --- |
| toujours sur la ligne idéale | 34 | 26 |
| toujours sur la bleue | 86 | 8 |
| toujours sur la jaune | 108 | 18 |
| en changeant de ligne | 90 | 22 |

**Ce n'est pas la manœuvre qui fait sortir, ce sont les lignes de côté.** En changeant, on sort
autant que la moyenne des lignes empruntées. Les sorties ont presque toutes lieu au même endroit :
en sortie de virage, pleins gaz, l'arrière qui décroche (dérive de 15 à 30°) et la voiture qui passe
le bord. Les lignes bleue et jaune y sont plus serrées que l'idéale et plus près du bord. L'IA, qui
dose les gaz, n'y sort presque jamais.

Deux corrections, qui retirent ce que les lignes et la manœuvre ajoutaient de brutal :

- **Les lignes de côté sont lissées contre leurs bornes** (`_clampLines`, `js/track.js`). Elles étaient
  collées au bord et à l'idéale APRÈS le lissage, ce qui laissait des coudes : leur courbure variait
  deux fois plus vite que celle de l'idéale, jusqu'à dix fois plus aux pires endroits (Spa, Suzuka).
  Lissage et bornes alternent maintenant, et elles sont aussi régulières que l'idéale, sans avoir
  rétréci (`tools/curseur.js` : 2,59 m vers l'intérieur au lieu de 2,58).
- **La traversée suit l'adhérence libre** (`_versLigne`, `js/car.js`). La ligne visée glissait à
  vitesse fixe, 0,7 cran par seconde, d'un coup et quoi que fasse la voiture. Elle accélère et freine
  maintenant sur le côté pour se poser sur la nouvelle ligne, avec la moitié de l'adhérence que ni le
  virage ni la motricité n'occupent : vive en ligne droite, lente à la limite dans un virage, et
  jamais plus serrée que ce que les pneus tiennent.

Ensemble, sur trois tirages, le pilote humain qui change de ligne passe de 267 sorties et 63
tête-à-queue à 254 et 52. En course à dix voitures IA (`tools/courses-banc.js`, 36 courses), 75
sorties et 5 tête-à-queue deviennent 37 et 2, pour autant de dépassements (2 355 contre 2 395).

Reste l'essentiel : sur une ligne de côté, **la sortie de virage demande de doser les gaz**. C'est
le prix d'une ligne de dépassement ou de défense, comme en vrai.
### Cadrage de la caméra

La caméra cadre une **distance fixe** plutôt qu'une surface fixe, pour qu'un téléphone en portrait
et une fenêtre de bureau montrent la même chose : en vue de dessus, un nombre de mètres en travers
du petit côté de l'écran.

Ce nombre suit la vitesse. **Vingt mètres à l'arrêt, cinquante à la vitesse maximale de la
voiture.** La caméra fait donc elle-même le travail que le joueur faisait à la main : assez près
sur la grille pour voir la voiture, assez loin en vitesse pour voir ce qui arrive. Elle lit la
vitesse comme une fraction du maximum de *cette* voiture-là, donc une GT lente et un prototype
rapide parcourent tous les deux toute la plage — c'est d'ailleurs pour cela que le facteur de zoom
par catégorie a disparu, il résolvait deux fois le même problème.

| Vitesse | Largeur visible |
| --- | --- |
| à l'arrêt | 20 m |
| 30 % | 29 m |
| 55 % | 37 m |
| 85 % | 45 m |
| maximum | 50 m |

L'avance de la caméra sur la voiture suit le cadrage plutôt qu'un nombre de mètres fixe : ce qui
compte est l'endroit où la voiture se trouve **à l'écran**, et cela ne veut rien dire sans savoir
ce que l'écran montre. Rien à l'arrêt — la voiture reste centrée sur la grille — jusqu'à la moitié
du cadre à pleine vitesse, ce qui la place au quart inférieur.

#### Les vues « en avance »

Les deux vues d'origine posent la caméra **le long du cap de la voiture**, à tant de mètres droit
devant. En ligne droite c'est la même chose ; dans un virage, non : droit devant, c'est l'extérieur
du virage, c'est-à-dire le décor. Plus on va vite, plus on regarde loin — et plus on regarde à côté,
exactement au moment où on aurait besoin de voir la suite.

Les vues « en avance » posent la caméra sur la **ligne idéale**, plus loin *le long du tour*. Elle
prend donc le virage avant la voiture et montre la sortie pendant qu'on est encore à l'entrée.

- **Adhérence parfaite, et gratuitement.** Ce point n'est pas simulé, il est calculé : il se pose sur
  la ligne à l'abscisse voulue, donc il ne glisse jamais, ne sous-vire ni ne survire, et ne tremble
  pas quand la voiture tremble. La caméra ne reproduit pas les erreurs du joueur.
- **Mesurée le long du tour, pas à vol d'oiseau.** Dans une épingle, cinquante mètres de piste ne
  font que vingt mètres en ligne droite : la caméra se rapproche d'elle-même là où le circuit se
  replie, ce qui est précisément là où on ne veut pas qu'elle parte loin.
- **Un cap pris sur une corde, pas sur une tangente.** La ligne idéale ondule au mètre près et la
  caméra se mettrait à osciller. On prend donc le cap de la corde entre deux points distants d'un
  cinquième du cadre de part et d'autre : un lissage purement géométrique, qui ne coûte rien et, ne
  dépendant pas du temps, n'ajoute aucun retard.

#### Ce qu'on voit devant, et ce qui le décide

La bonne mesure n'est pas où la voiture se tient à l'écran, c'est **combien de mètres de piste
tiennent dans le cadre devant elle, sans interruption**. Une voiture au bord d'un écran qui ne montre
rien ne sert à rien. `tools/camera.js` avance le long du tour par pas de cinq mètres jusqu'à sortir
du cadre, à chaque image des douze circuits.

La première version a été publiée sans cette mesure, et elle était mauvaise : **25 à 35 mètres de
préavis, 5 au pire**. À 200 km/h, une demi-seconde. La cause n'est pas l'avance : sur un téléphone en
portrait le cadre ne faisait qu'une trentaine de mètres **en largeur**, et un virage sort de cette
bande en quelques dizaines de mètres. Descendre la voiture en bas de l'écran ne gagne rien là-dessus
— ça libère de la **hauteur**, et ce qui manquait était la **largeur**.

Deux changements, mesurés l'un après l'autre :

| | piste vue devant (médiane sur 12 circuits) |
| --- | --- |
| point sur la ligne, cadre d'origine | 25 – 35 m |
| barycentre, cadre d'origine | 35 – 45 m |
| point sur la ligne, cadre × 1,35 | 45 – 55 m |
| **barycentre, cadre × 1,35** | **45 – 55 m, et 35 – 40 en vue fixe** |

**Le barycentre de la piste à venir, pas un point dessus.** Viser un point `avance` mètres plus loin
met ce point au milieu de l'écran — donc met le virage au *bord* du cadre, moitié dedans moitié
dehors. En visant le centre de gravité du morceau de ligne à venir, l'entrée et la sortie y tiennent
ensemble : c'est ce que fait un cameraman qui cadre une action, pas un point mais l'étendue qu'elle
occupe. Dans une ligne droite le barycentre retombe sur la ligne, à la moitié de la fenêtre ; dans un
virage il tombe du côté de la corde, ce qui rapproche la caméra — là encore là où il le faut.

**Un tiers de cadre en plus**, et c'est le levier principal. Un demi-cadre donnerait 65 m, mais la
voiture devient petite et la vue cesse d'être une vue de course ; un tiers est le point où les deux
tiennent encore ensemble. Le plafond, lui, ne joue sur rien : mesuré de 0,56 à 0,74 de demi-écran, la
piste vue ne bouge pas d'un mètre. C'est bien le cadre qui fait tout, et c'est pour ça qu'il avait
fallu deux versions pour trouver.

#### Le lissage porte sur l'écart, pas sur la position

C'est ce qui rend l'avance réelle, et c'est le point qui a fait rater la première version.

Un filtre du premier ordre qui poursuit une **position** traîne derrière une cible qui avance : à
vitesse constante `v`, le retard s'installe à `v / k` mètres. Avec `k = 4`, ça fait dix-sept mètres à
250 km/h — alors que l'avance demandée en valait vingt-quatre. Le lissage en mangeait les trois
quarts, et la voiture restait au milieu de l'écran quoi qu'on demande. Pire : les deux réglages se
battaient, puisque lisser davantage revenait à réduire l'avance.

En lissant l'**écart** voiture-caméra, le déplacement de la voiture est suivi exactement et seul le
*changement* d'écart est amorti. Le retard de vitesse disparaît, l'avance demandée est l'avance
obtenue, et on peut alors lisser beaucoup plus fort sans rien perdre : les vues en avance tournent à
`k = 2` là où les anciennes sont à 4. Celles-ci gardent leur lissage absolu — leur comportement est
connu, et le retard y tient lieu d'amortisseur.

#### La vue fixe prend une avance plus courte

Le nord y reste en haut, donc la voiture ne descend pas : elle part dans la **direction où elle
roule**, c'est-à-dire n'importe où, y compris dans les quatre coins — où vivent le classement, le
chrono et le levier de ligne. Mesurée à Zandvoort avec la même fenêtre que l'autre vue, elle finissait
derrière le panneau de classement, invisible. En vue orientée piste la question ne se pose pas :
« devant » est toujours le haut de l'écran, et le haut est vide.

La vue fixe prend donc une fenêtre plus courte et un plafond plus serré, et reste dans la bande
centrale. Elle y perd cinq mètres de piste vue et rien d'autre : c'est le cadre élargi, pas la place
de la voiture, qui lui fait voir le virage.

| Vue | Piste vue devant | Voiture à l'écran | Écart au centre |
| --- | --- | --- | --- |
| dessus, orientée piste | 20 – 25 m | 56 % de la hauteur | 15 % |
| **en avance, orientée piste** | **40 – 50 m** | 77 % (81 % à pleine charge) | 55 % |
| dessus, fixe | 20 – 25 m | 50 % | 5 % |
| **en avance, fixe** | **35 – 40 m** | 50 % | 33 % |

Dans les vues « fixe », le nord reste en haut : la voiture se décale dans la direction où elle roule,
donc sa hauteur moyenne à l'écran reste 50 % par construction. C'est l'écart au centre qui dit si la
caméra prend de l'avance.

#### Le cadran d'accélérateur ne bouge pas

Descendre la voiture en bas de l'écran la met derrière la carte de vitesse du cadran
d'accélérateur, qui se repose en bas au centre et monte jusqu'aux deux tiers de la hauteur. Ranger
le cadran dans un coin dans ces deux vues a été essayé et retiré : le cadran **suit le pouce**, donc
le joueur le déplace lui-même s'il le gêne, et une commande qui change de place selon la caméra
coûte plus qu'elle ne rend.

#### Le plafond

Suivre la ligne idéale met la caméra où il faut, mais rien ne garantit que la voiture tienne encore
dans le cadre : dans un virage le point visé part de côté. L'écart voiture-caméra est donc **borné
dans le repère de l'écran**, chaque axe contre sa propre moitié — ce qui garde toute l'avance vers le
haut, où il y a de la place, tout en coupant l'excursion latérale, où il n'y en a pas. Un plafond
rond sur la distance aurait rogné les deux, donc l'avance en ligne droite aussi.

Vers l'avant il y a tout l'écran à gagner, vers l'arrière il n'y a rien à voir : dans la vue en
avance orientée piste, la borne est donc **asymétrique**, large devant et serrée derrière.
L'asymétrie n'a de sens que dans un repère écran : sans rotation, cet axe est le nord-sud du *monde*,
et une borne asymétrique y pencherait la caméra vers le nord. La vue « en avance, fixe » garde donc
un plafond symétrique.

Il porte sur la **caméra**, pas sur sa cible, et c'est tout le sujet : l'excursion ne vient pas de
l'endroit visé mais du **retard** de la caméra, qui rejoint sa cible en un quart de seconde pendant
qu'une voiture traverse la piste. Borner la cible ne changeait rien. L'écart borné est réinjecté dans
le filtre, sinon celui-ci continue d'intégrer contre le plafond et la caméra y reste collée bien
après le virage.

#### Le banc

`tools/camera.js` pilote la vraie `updateCamera`, rejoue la transformation de `draw()` et mesure, sur
deux tours de chacun des douze circuits et dans les quatre vues : la piste vue devant, où la voiture
se tient, et si elle sort de l'écran. Écrit pour les deux nouvelles vues, il a trouvé le même défaut
de sortie d'écran dans la plus ancienne, que personne n'avait vu parce que ça dure deux images au
point de corde d'un virage rapide et qu'on joue rarement en portrait. Le plafond s'applique donc aux
quatre vues.

Deux erreurs de méthode, les deux du même genre — le banc ne voyait pas ce qu'il prétendait mesurer :

- Il appelait le pilote automatique avec une marge d'adhérence de **0,06 au lieu de 0,96**, soit une
  voiture roulant à 6 % de la vitesse que les pneus permettent. Elle avançait à 13 km/h de moyenne, et
  tous les chiffres d'un premier passage ont été publiés dans cet état. Une caméra ne se mesure
  qu'avec une voiture qui roule — c'est le *retard* qui distingue les vues, et une voiture à l'arrêt
  n'en produit aucun. La même erreur vaut pour les captures : figer la voiture donne les quatre vues
  au même endroit.
- Il mesurait **où la voiture se tient**, ce qui n'est qu'un moyen, au lieu de **ce qu'on voit
  devant**, qui est la fin. Les deux premières versions ont donc été jugées bonnes alors qu'elles ne
  montraient que trente mètres de piste.

### Les indications d'un circuit : une par freinage, pas une par virage

    node tools/notes.js                      → ce que ça donnerait, sans rien écrire
    node tools/notes.js --ecrire             → remplace les blocs `panneaux:` de js/tracks.js
    node tools/notes.js spa --amplitudes     → ne reprend que les notes d'une liste existante

**Ce qu'une indication sert à savoir, c'est quand freiner.** Tout découle de là, et la première
version l'avait manqué : elle posait un triplet par **virage**, ce qui donnait vingt-six jeux de
flèches à Monaco — « des flèches partout mais rarement celles qui servent ». Un virage qu'on prend à
plein gaz n'a rien à annoncer, et deux virages enchaînés qu'on freine une seule fois n'ont qu'une
annonce à faire : celle du plus dur.

#### On cherche des freinages, pas des virages

Dans le **profil de vitesse de référence** — celui-là même qui sert au guide de freinage, donc la
vérité du jeu et pas une approximation de la géométrie. Chaque minimum local est un ralentissement ;
ce qui le rend digne d'une annonce est la **distance de freinage** qu'il exige, `(v² − v'²) / 2a`,
qui est une longueur et se compare donc d'un circuit à l'autre.

Un seuil en pourcentage de chute ne le permettait pas : Monza et Monaco n'ont pas la même plage de
vitesse, et le même pourcentage y comptait cinq freinages à l'un et seize à l'autre.

#### Deux raisons d'annoncer, pas une

**Le Zandvoort noté à la main est la référence**, et un premier seuil à vingt mètres de freinage en a
mangé trois des treize. Chacun des trois a appris quelque chose :

| virage | freinage exigé | pourquoi il manquait |
| --- | --- | --- |
| 869 m | 18 m | le seuil était simplement trop haut |
| **1729 m** | **3 m** | l'épingle gauche à 159° qui suit le carré droit : on y arrive **déjà lent**, tout le freinage a été fait pour le virage d'avant |
| 2021 m | 11 m | le dernier virage — on sort si on ne lève pas |

La distance de freinage mesure ce qu'on **perd**, pas ce qu'il faut **savoir**. Un virage s'annonce
donc s'il exige un vrai ralentissement (**dix mètres** de freinage, soit un lever de pied franc)
**ou** s'il se prend lentement — mais la clause de rattrapage exige **les deux** : lent *et* gros
(au-delà de 120° de changement de cap).

Avec « lent » seul, Monaco passait de dix à **vingt-trois** annonces, c'est-à-dire exactement le plat
de spaghetti qu'on venait d'enlever : Monaco est lent partout, et chaque kink d'un complexe
déclenchait la clause. Elle n'existe que pour un cas, et il faut le dire précisément : un virage
**majeur** qu'on aborde **déjà freiné**, donc sans freinage propre à mesurer.

#### Deux virages collés ne font qu'une annonce

Sauf s'ils sont gros tous les deux. Lu dans le Monaco posé à la main : le petit virage d'entrée du
Casino (40°) juste avant l'épingle (151°) n'est pas annoncé — c'est l'épingle qu'on freine. Pareil
avant Sainte-Dévote, pareil avant l'épingle du Grand Hôtel. À chaque fois le plus petit disparaît.

Mais à Zandvoort, le carré droit à 92° suivi vingt-cinq mètres plus loin de l'épingle gauche à 159°
porte **deux** annonces, et il a raison : ce sont deux gestes, pas un. La différence n'est pas la
distance mais la taille, et le seuil tombe à **90°** — la piscine de Monaco enchaîne 76° et 78° et ne
porte qu'une annonce.

Deux défauts trouvés là : la liste était triée par **creux de vitesse** et non par entrée de virage,
or les deux ne sont pas dans le même ordre — à Monaco, le creux du virage de 1769 m tombe avant celui
du virage de 1736 m. La fusion comparait des voisins qui n'en sont pas et laissait passer la paire
qu'elle devait réduire. Et le seuil de « gros » pour la clause de rattrapage était à 120°, ce qui
faisait disparaître le virage de 605 m que Monaco annonce : il est descendu à 75°.

#### Ce que la règle retrouve

| | posé à la main | retrouvé | identiques |
| --- | --- | --- | --- |
| **zandvoort** (13 virages) | 13 | 13 | **13** |
| **monaco** (14 virages) | 14 | 15 | **13** |

Les deux écarts de Monaco : le virage de 1341 m, en sortie de tunnel, que la règle annonce (cinquante
mètres de freinage, de 43 à 19 m/s) et que la version à la main ignore ; et la piscine, où la règle
garde le second des deux virages là où la main garde le premier.

Les **notes**, elles, ne concordent que deux fois sur treize à Monaco, contre dix sur treize à
Zandvoort. C'est attendu et c'est dit : les amplitudes de Monaco ont été posées à l'œil, et c'est
Zandvoort qui a servi de calibration. Le détail le montre — 141° y est appelé « épingle » et 204°
« aigu », alors que c'est l'inverse que dit la géométrie.

#### Le creux appartient au virage qui le contient

Et à rien d'autre. Une version qui prenait « le plus fermé à quatre-vingts mètres devant » laissait
une épingle happer le creux du virage d'avant : à Zandvoort, le virage de 348 m s'est fait manger par
l'épingle de 416 et a disparu des annonces. Ce n'est que si le creux tombe **entre** deux virages — le
profil encore en descente, ce qui arrive dans un kink de Monaco — qu'on cherche le plus fermé à
portée.

On groupe par **virage**, jamais par distance : un complexe produit plusieurs creux dans le même
virage, c'est un seul événement ; deux virages opposés à vingt mètres sont deux événements, et une
fusion sur la distance écrasait le carré-droite-puis-épingle-gauche.

| | virages | freinages |
| --- | --- | --- |
| **zandvoort** | 13 | **13** — les treize posés à la main, aucun manquant |
| monaco | 26 | 18 |
| monza | 10 | 8 |

L'ordre compte : on **filtre avant de grouper**. Un complexe de virages produit un vrai freinage
suivi de plusieurs micro-creux de un à dix mètres ; groupés d'abord, le creux le plus lent l'emportait
et emportait avec lui sa distance minuscule — Monza tombait à un seul freinage au lieu de sept.

#### Le virage annoncé est celui qui fait freiner

Pas le premier rencontré : « ce premier virage n'est indiqué que par une flèche légère puis une
flèche dure, alors que c'est la flèche dure qu'on voudrait connaître deux cents mètres avant ».

Et pas non plus celui qui contient le point le plus lent : à Monaco, un freinage de cinquante mètres
s'est retrouvé annoncé « note 5 » — un décroché de neuf degrés — parce que le creux de vitesse
tombait dans un kink entre deux virages, le profil étant encore en descente. **On ne freine pas pour
l'endroit où on est lent, on freine pour ce qui rend lent.** On prend donc, autour du freinage, le
virage le plus fermé à portée : quatre-vingts mètres devant, vingt derrière.

#### Le chiffre dit à quel point il faut ralentir

C'est la correction la plus importante, et elle vient du même reproche. Un virage court mais serré de
Monaco obligeait à passer de 43 à 19 m/s et recevait la note **5** — « à peine un décroché » — parce
que son rayon le plus fermé ne durait que huit mètres. Le rayon décrit la **forme** ; ce qu'on veut
annoncer, c'est l'**effort**.

Le chiffre vient donc de la vitesse de passage rapportée à la vitesse maximale de la voiture, lue
dans le profil de référence. Les seuils sont calés sur les treize virages notés à la main :

| | notes identiques | à un cran |
| --- | --- | --- |
| par le rayon | 7 / 13 | 4 |
| **par la vitesse** | **10 / 13** | 1 |

Les trois **noms** restent géométriques, parce qu'ils décrivent une forme et non un effort : un carré
est un quatre-vingt-dix qu'on prend lentement, une épingle vous renvoie d'où vous venez. Leurs seuils
de rayon sont en rayon réel, et les circuits sont dessinés plus petits — Monza fait 2 900 m pour
5 793 en vrai, échelle moyenne **0,56** sur les douze — donc le rayon est remis à l'échelle avant
d'être jugé. L'angle, lui, ne s'échelonne pas : un virage à 180° tourne de 180° qu'on le dessine grand
ou petit, seules les longueurs rétrécissent.

Sans vitesse — un circuit dessiné dans l'éditeur, qui n'a pas encore de profil — on retombe sur le
rayon. C'est moins juste, et c'est dit.

#### Le reste vient de Zandvoort

Lu dans ce que Bruno y a posé à la main, et inchangé :

1. **Un triplet par freinage** : 100 m, 50 m, puis une flèche **sans chiffre posée sur l'entrée**.
2. **Un 200 m en plus** quand la ligne droite qui précède en laisse la place.
3. **Même note et même sens sur tout le triplet.**

#### Deux façons de grouper, parce qu'il y a deux questions

Pour le **freinage**, une chicane est un seul événement : on freine une fois pour les trois virages
qui la composent, donc on les groupe sur la distance, sens ou pas.

Pour une **indication**, non. `zonesVirages(gap, memeSens)` ne fusionne alors que des virages qui
tournent du même côté — ce qui recolle les morceaux d'un même virage sans jamais souder deux virages
opposés. Un carré à droite suivi trois mètres plus loin d'une épingle à gauche, c'est un seul freinage
mais deux gestes.

#### Le banc accusait des flèches qui avaient raison

Avec le groupement par distance, il jugeait les flèches du second virage d'une paire contre le
**premier**, qui tourne à l'envers. Il a ainsi déclaré cinq flèches fausses à Zandvoort — elles
étaient toutes justes, et c'est l'auteur qui l'a vu avant le banc.

Il reste un cas que la distance ne tranche pas : quand la cible d'un panneau tombe à sept mètres d'un
virage et dix-huit du virage opposé juste derrière. Le sens du panneau dirait lequel il vise, mais
c'est précisément ce que ce banc vérifie — s'en servir reviendrait à lui donner la réponse. Ces cas
sont marqués **ambigus** et ne sont pas comptés.

#### L'outil écrasait le circuit suivant

Première version de l'écriture : chercher `panneaux: [` après `id: 'monza'`. **Sept circuits sur
douze n'en avaient pas** — et `indexOf` ne rend pas « rien », il rend le bloc du circuit *suivant*,
qui s'est donc fait écraser. Le compteur disait « 1 bloc réécrit » à chaque fois, parce qu'il avait
bien réécrit un bloc : le mauvais.

Un `indexOf` sans borne trouve toujours quelque chose, et c'est exactement ce qui le rend dangereux.
La recherche est maintenant **bornée à l'entrée du circuit**, d'un `id:` au suivant, et quand il n'y
a pas de bloc l'outil en **insère** un au lieu d'aller en chercher un ailleurs.

### Télémétrie (touche `G`, ou réglages)

Quatre valeurs suffisent à lire le comportement de la voiture :

| Valeur | Ce qu'elle dit |
| --- | --- |
| `speed` | vitesse réelle (norme du vecteur vitesse, pas la vitesse longitudinale) |
| `slipAngle` | angle entre la direction de la caisse et sa trajectoire réelle |
| `lateralVel` | vitesse latérale en m/s (positive vers la gauche) |
| `gripUsage` | accélération latérale demandée / adhérence disponible |

`gripUsage` se lit ainsi : **0 – 0,7** stable · **0,7 – 1,0** chargé · **1,0 – 1,2** léger drift ·
**1,2 – 1,5** vraie glisse · **au-delà** perte d'adhérence. La jauge d'adhérence du HUD utilise les mêmes
seuils et les mêmes couleurs. Les deux angles de dérive (avant / arrière) et le braquage sont affichés en
dessous : avant > arrière = sous-virage, arrière > avant = survirage.

### L'adhérence est-elle bien dosée ?

`cornerSpeedFor` n'est que de l'arithmétique sur `grip` : elle promet une vitesse de passage. Rien ne
garantit que le modèle à deux trains la tienne, une fois les angles de dérive et le lacet passés par
là. `tools/corner.js` vérifie la promesse virage par virage, sur les douze circuits, en lisant la
force latérale que les pneus produisent vraiment — leur somme **est** l'accélération latérale, c'est
la seule force en jeu.

Verdict, en GT à marge 1 (le pilote automatique au maximum), 75 virages :

| Mesure | Médiane | 1er décile | 9e décile |
| --- | --- | --- | --- |
| vitesse réelle / théorique | 100 % | 88 % | 112 % |
| adhérence employée | 101 % | 75 % | 102 % |
| rayon suivi / rayon du tracé | 93 % | 76 % | 131 % |

L'adhérence employée ne dépasse jamais **103 %**, et ce plafond n'est pas un hasard : la grip d'un
essieu vaut `gripAt(v) × 0,5`, celle de l'autre la même chose multipliée par `rearBias`, donc une
voiture légèrement sous-vireuse dispose d'un pour cent de rab au total. Les deux chiffres sont donc
d'accord : une voiture passe bien les virages à la vitesse que l'arithmétique lui annonce.

La marge de difficulté se lit aussi comme elle se lit : 0,85 donne 81 % de la vitesse théorique,
0,90 donne 89 %, 0,95 donne 94 %. Ce n'est pas un bouton flou, c'est la fraction annoncée.

En g, pour juger sur pièces : le plateau tient 1,43 g de latéral à l'arrêt et 2,15 g à 247 km/h,
et freine à 1,78 g. (Les trois catégories retirées allaient de 1,17 g pour les F1 classiques à
5,42 g pour les F1 modernes à 349 km/h — le modèle les portait sans broncher.)

## Style

### Chaque circuit chez lui

Les douze circuits ont chacun leur **thème** (`theme` dans `js/tracks.js`), qui remplace la palette
entière plutôt que de la teinter.

Ce qu'ils partagent, c'est la route : un **gris violacé** et non un anthracite neutre. C'est ce qui
tient la famille ensemble quoi que fasse le sol autour. Ce qu'ils ne partagent pas, c'est justement
ce sol, la couleur des vibreurs, et ce qui pousse au bord.

| thème | circuit | sol | vibreurs |
| --- | --- | --- | --- |
| `park` | Monza | vert d'eau pâle du parc royal | rouge et blanc |
| `forest` | Spa, Nürburgring | vert sombre et humide, sapins | rouge et blanc |
| `autumn` | Silverstone | chaume pâle, terre ocre, arbres roux | bleu et blanc |
| `riviera` | Monaco | pierre claire, roche, **la mer et son village** | rouge et blanc |
| `dunes` | Zandvoort | sable et oyats | **orange** et blanc |
| `california` | Laguna Seca | herbe dorée, chênes secs | bleu et blanc |
| `tropical` | Interlagos | vert saturé, palmiers | jaune et vert |
| `japan` | Suzuka | vert frais, sapins | rouge et blanc |
| `bush` | Mount Panorama | kaki sur terre rouge | rouge et blanc |
| `alpine` | Red Bull Ring | prairie très verte | rouge et blanc |
| `lemans` | Le Mans | bas-côtés secs de juin | bleu et blanc |

Un thème règle aussi trois choses au-delà des couleurs. `props` repondère ce qui est semé — pas de
sapin dans une dune, pas de palmier dans les Ardennes. Un type qui n'appartient à aucun endroit en
particulier porte un poids de base nul (les palmiers, les maisons des Cyclades, la chapelle) : pour
ceux-là le nombre du thème n'est pas un facteur mais le poids lui-même, puisque multiplier zéro les
tiendrait hors du seul endroit pour lequel ils ont été dessinés. `patches` dit combien de sol nu
perce sous l'herbe. Enfin `centre` est le marquage au milieu de la route, absent partout sauf à
Monaco : **un circuit n'a pas de ligne médiane**, seule une route en a une.

### La mer

Un circuit au bord de l'eau reçoit une **baie**, pas un étang : elle suit une portion du tour d'un
côté, et se referme en fuseau aux deux bouts, de sorte qu'elle se lise comme un littoral et non
comme une dalle bleue posée à côté de la route. Le rivage ondule, parce qu'une courbe parallèle à
distance constante ressemble à un canal.

Trois bandes plutôt qu'un bleu uni : l'eau libre, un haut-fond plus clair près du bord, et un trait
d'écume à la rencontre de la terre. Une seule couleur se lit comme un trou dans le sol.

Des **bateaux** y mouillent — voiliers, vedettes, barques de pêche — couchés à peu près dans l'axe
du rivage, et tirés vers le quai plutôt que répartis au hasard sur le plan d'eau, parce qu'un
mouillage se serre près du bord.

`water: { from, to, side, gap, out }` dans le thème décrit la baie : la portion du tour, le côté, la
distance à la route et la largeur au large.

Les champs qu'un thème ne nomme pas viennent de `THEME_BASE`, au début de `js/render.js`.

### Une retouche du poste plus ancienne que le fichier ne compte plus (0.52.36)

Une retouche enregistrée dans le navigateur — décor, trajectoires, panneaux — passe devant
`js/tracks.js` : c'est ce qui permet d'essayer avant de publier. Mais quand le fichier de Bruno est
repris dans le dépôt, ses retouches d'avant restent dans chaque navigateur où il les avait
enregistrées et continuent d'écraser le fichier. À Monaco, son téléphone montrait la trace de gomme
de l'idéale collée à l'îlot de l'épingle et au vibreur du Portier, alors que l'idéale du fichier
passe trois mètres plus au large : le jeu y jouait d'autres trajectoires que les siennes.

Un circuit repris d'un fichier porte maintenant sa date, `revision`. Une retouche enregistrée avant
cette date ne s'applique plus, ni dans le jeu, ni dans les éditeurs, ni dans « Fabriquer
tracks.js » ; l'éditeur de circuits le dit (« retouches de ce poste plus anciennes que le fichier,
ignorées ») et « Revenir au fichier » les efface. Une retouche enregistrée après s'applique comme
avant. À chaque reprise d'un fichier, on avance `revision`. Essai : `tools/e2e-retouches-perimees.js`.

### Les vibreurs aux couleurs des vrais (0.52.82)

« Fais une petite recherche pour adapter les vibreurs aux différentes couleurs réelles des circuits. »
Le profil graphique des circuits (`CIRCUIT_STYLES`, js/tracks.js) les peignait tous en rouge et blanc,
par-dessus les couleurs de drapeau de `DRAPEAUX` ; une ligne peut maintenant nommer les siennes
(`kerb`), et seuls les circuits dont les vrais vibreurs ont d'autres couleurs le font :

| circuit | vibreurs | d'après |
|---|---|---|
| Parco Reale (Monza) | vert, blanc, rouge | déjà en place ; aux couleurs de l'Italie |
| Stand de frites (Spa) | rouge et jaune | [Flow Racers](https://flowracers.com/blog/why-f1-tracks-have-kerbs/) |
| Festival de Carnaval (Interlagos) | vert, jaune et blanc | [Flow Racers](https://flowracers.com/blog/why-f1-tracks-have-kerbs/) |
| Windmolen (Zandvoort) | orange et blanc | [Motor Sport Magazine](https://www.motorsportmagazine.com/articles/single-seaters/f1/zandvoorts-all-about-big-bks-not-drs-passes-says-circuit-designer) |
| Camping Glen (Watkins Glen) | jaune et rouge | Bruno (les sources trouvées ne disent rien de sûr) |

Les autres gardent le rouge et blanc : c'est ce que disent les sources pour Monaco, Suzuka, Le Mans, le
Red Bull Ring (ses « saucisses » jaunes ne sont pas dessinées), Laguna Seca (du bleu et blanc au seul
Corkscrew) et Paul Ricard, dont le bleu et le rouge célèbres sont ceux des DÉGAGEMENTS, pas des
vibreurs ; Silverstone, bleu et blanc dans les années 1990 selon des souvenirs de forum, est rouge et
blanc aujourd'hui ([guides de pilotage](https://www.tracktitan.io/post/silverstone-track-guide-sector-1-f1-2021)).
Pour le Nürburgring et Bathurst, rien de sûr : on garde le défaut. Seule la couleur change — ni la
largeur des vibreurs, ni la physique.

### L'illustration du circuit sous son nom, au paddock (0.52.83)

« Baisse le visuel sur la vue du dessus pour mieux en voir le haut, ou dézoome-le. » Dans l'aperçu du
circuit choisi (`trackPreview`, js/ui.js), l'illustration était le fond de toute la boîte et le
bandeau du nom, opaque, en cachait le tiers du haut : la tour et le ciel de Camping Glen, le haut des
tribunes ailleurs. Elle est maintenant dans son propre cadre (`.paddock-art`), qui commence sous le
bandeau ; `cover` la rogne encore un peu selon l'écran, et le cadrage `50% 30%` garde plutôt le haut
que le bas (la piste, au premier plan, reste visible).

**Camping Glen seul (0.52.84).** La 0.52.83 l'avait appliqué à tous les circuits ; Bruno ne l'avait
demandé que pour celui-là. La liste `ART_SOUS_LE_NOM` (js/ui.js) nomme les circuits concernés —
`watkins` seul — et les autres sont rendus exactement comme en 0.52.82 (captures identiques au pixel).

### Monaco relevé sur une vue satellite (0.52.34)

Le Rocher n'a plus de baie calculée : son port, sa ville et ses monuments sont **relevés sur une
vue satellite du Port Hercule**, calée sur le tracé du jeu. Le calage est une similitude (échelle,
rotation, translation) fixée par deux virages faciles à reconnaître de haut — Sainte-Dévote et la
Rascasse — et il tient à quelques mètres près sur tout le tour : la piscine tombe entre la ligne
droite et la Piscine, l'épingle du Grand Hôtel sur la vraie épingle.

- **L'eau** (`water.polygone`) est un seul contour en mètres du circuit : le bassin, la jetée
  centrale, la jetée nord, la plateforme du quai Rainier-III, la digue et la mer. L'eau de la photo
  est reconnue à sa couleur, le bassin et ses jetées relevés à la main (les bateaux amarrés cachent
  le quai), puis tout ce qui tombe à moins de la protection + 4,5 m de la piste est rendu à la
  terre : le quai suit la piste du jeu, pas celle de la photo. Dessin : l'ombre des murs de quai
  sur l'eau et une margelle claire, sans plage ni ressac.
- **Les bateaux** s'amarrent en épi, l'arrière contre le quai, le long des 23 pontons et quais de
  `water.amarrages` (segment, côté, fourchette de longueurs) ; un bateau dont la coque sortirait de
  l'eau ou mordrait sur un voisin n'est pas posé. Les trois plus gros sont posés à la main
  (`water.navires`). Vedettes et superyachts sont dessinés à leur longueur dans le monde, pas cuits
  en vignette.
- **La ville** (`ville.batis`) : les terrains bâtis entre la piste, l'eau et la végétation de la
  photo sont découpés en îlots — par les grands axes relevés à la Condamine, et ailleurs selon
  l'orientation des façades mesurée sur la photo —, puis bâtis sur leur pourtour avec une cour au
  milieu. Toits de tuiles là où la photo est orange (la Condamine, le Rocher), toits plats ailleurs.
- **Les jardins** (`ville.jardins`) sont les masses vertes de la photo, plantées au chargement.
- **Les repères** (`ville.reperes`) sont posés à la main et vérifiés hors de la chaussée : le
  stade nautique, le Casino et ses toits de cuivre, l'Hôtel de Paris, le jardin rond de la place,
  le toit hexagonal de l'auditorium.

L'implantation de Monaco ne garde que ce qui tient au circuit : la tribune de la Piscine et le
parking de la chicane. Le semis de maisons du thème n'y pousse plus. Plus de voie des stands
(`pitLane: false`, 0.52.37 : l'usure est coupée, la voie n'était qu'un décor) : la protection côté
stands est rapprochée de la ligne droite (`barrierCloseZones`) et, à la place de la voie, deux
rangées de platanes (`ville.alignements`, une rangée d'arbres le long du tour à quelques mètres de
la protection) ; une troisième borde la ligne droite côté Condamine. Rallumer l'usure demandera de
redonner une voie à ce circuit. *(Dans la recette, les stands réparent les dégâts,
et la voie est revenue : une rangée de platanes entre la piste et la voie — voir « Les dégâts
visibles ».)* La piscine fait 68 × 17 m et
s'adosse à la barrière de la Piscine, dans son axe. Tout reste
retouchable dans l'éditeur (onglet Objets) : un immeuble de la ville se retire ou se déplace comme
un autre objet. `tools/marina-banc.js` vérifie qu'aucune eau ne touche la piste, qu'aucun
bâtiment n'est dans l'eau, sur une barrière ou en deçà des protections, et qu'aucun bateau n'est à
terre ou sur un autre.

### Les flaques

**Spa** et **Silverstone** ont de l'eau sur la piste. Elle se pose là où une route se vide : le long
des bords, à l'intérieur de la ligne blanche, et dans les creux juste hors bitume. Jamais au milieu
de la route — une flaque sur la trajectoire idéale transformerait le circuit en loterie.

Une flaque est étirée dans l'axe de la route, parce qu'une flaque de bord de piste prend la forme de
l'arête contre laquelle elle s'amasse ; une mare ronde au milieu d'une ligne droite ressemble à un
trou. Trois aplats et aucun dégradé, comme tout le reste ici : le sombre de l'eau, une lèvre claire
là où la lumière prend le bord, et une nappe de ciel à l'intérieur.

Une voiture qui en accroche une lève une **gerbe** et **repart avec l'eau** : les pneus mouillés
impriment deux traces sombres sur le bitume sec pendant quelques dizaines de mètres, jusqu'à ce
qu'il n'en reste plus. La trace se pose **au mètre et non à l'image** — à deux cents à l'heure une
image fait trois mètres, au pas quelques centimètres, et les marquer pareil donnerait soit des
pointillés soit une liste de miettes invisibles.

`puddles: 0.5` sur la définition du circuit dit à quelle fréquence, `0` (par défaut) pour un circuit sec.

Le décor vise un rendu **cartoon isométrique** : bitume sombre et plat, contour foncé marqué autour de
la route, ligne jaune discontinue au milieu, marquages blancs sur les bords, herbe saturée à taches
carrées alignées sur une grille de pixels.

Les **vibreurs** sont des quadrilatères pleins, alternés, encadrés d'un trait foncé des deux côtés,
posés juste à l'extérieur de la ligne blanche. Ils étaient auparavant tracés au trait pointillé, ce
qui prenait l'embout de ligne arrondi que ce style emploie partout ailleurs : les blocs sortaient en
gélules. Une forme pleine n'a pas d'embout, donc les arêtes restent franches à tous les zooms. Et le
fait de les décaler de la ligne blanche compte autant : à cheval dessus, les blocs blancs
disparaissaient dans la peinture et le vibreur se lisait comme une file de tirets bleus. Les voitures venant d'une
planche sont dessinées **sans lissage**, pour que le pixel art reste net.

### La gomme

Les traces de pneus **restent toute la course**. Elles étaient auparavant une liste plate de
segments, chacun tracé pour son compte et les plus anciens jetés passé neuf cents — environ un
demi-tour d'une course à dix voitures, de sorte que le premier virage était de nouveau propre quand
on y revenait. La gomme ne disparaît pas, donc plus rien n'est jeté.

Garder des dizaines de milliers de petits traits abordable demande deux choses. Ils entrent dans
**un chemin par parcelle de terrain**, si bien qu'une parcelle coûte un tracé quelle que soit la
gomme qu'elle porte ; et chaque parcelle porte sa boîte englobante, de sorte que seule la poignée
sous la caméra est dessinée. L'écran montre une cinquantaine de mètres, un tour en fait trois mille
— à chaque image, c'est une poignée de parcelles sur la cinquantaine qu'une course à Monza finit
par en compter.

Trois intensités plutôt qu'une valeur par trace, parce qu'un chemin se trace à une seule opacité :
une éraflure, une vraie glisse, un blocage de roues. Les traces d'une même parcelle et d'une même
intensité se joignent en un seul chemin, ce qui veut dire aussi que repasser au même endroit ne
noircit pas : la gomme s'accumule sur un vrai circuit, mais une trace qui double à chaque tour
finit en trou noir.

Mesuré à Monza, dix voitures, **280 secondes de course d'affilée** (vingt-huit relevés) :
**60 images par seconde d'un bout à l'autre**, cinquante et une parcelles en mémoire à l'arrivée,
et pas une trace jetée.

### La fumée

Les pneus fument en glisse **et à la remise des gaz** : à pleine charge sous les 30 % de la vitesse
maximale, les roues arrière demandent plus qu'elles ne tiennent, et la fumée le dit — la plus épaisse
au départ arrêté, disparue dès que la voiture avance vraiment.

Un dessin animé dessine la fumée comme une poignée de **boules distinctes**, pas comme une nappe.
Elles doivent donc rester assez peu nombreuses pour se distinguer les unes des autres : au-delà, elles
fusionnent en un drap gris et la voiture disparaît dedans. D'où une bouffée ou deux par image, jamais
plus de 240 à l'écran, des tailles volontairement très dispersées — une file de boules égales se lit
comme une chenille — et un tracé **sous les voitures**, parce qu'une voiture avalée par sa propre
fumée est une voiture que le pilote a perdue de vue.

### Indications de freinage, peintes sur la piste

Sur l'approche de chaque virage, trois indications **peintes au sol** annoncent la distance — **200,
100, 50 mètres** — et, au-dessus du chiffre, le **symbole des notes de rallye** : une tige droite
qui se coude près du sommet, d'autant plus que le virage est fermé, et qui pointe du côté où la
route tourne. Un coup d'œil donne les deux choses à la fois, à quelle distance et à quel point
c'est serré.

#### Pourquoi au sol et non sur un panneau au bord

C'étaient des panneaux plantés au bas-côté, et ils avaient un défaut qu'aucun réglage de caméra ne
répare : **ils sont là où on ne regarde pas**. Le regard suit la route ; un panneau est, par
construction, à côté d'elle — et sur un téléphone en portrait, souvent hors du cadre au moment exact
où il servirait. Quatre caméras ont été écrites et mesurées pour élargir ce cadre (axe principal du
morceau à venir, zoom piloté par la géométrie, rail précalculé hors ligne, saut de virage à virage) ;
aucune n'a rendu les panneaux lisibles, et toutes ont été retirées. Le problème n'était pas le champ
de vision, c'était l'endroit de l'information.

Peinte au sol, elle est dans l'axe du regard et elle arrive **sous** la voiture : on ne peut pas la
manquer. C'est aussi ce que fait la route réelle, et pour la même raison — chevrons, flèches de
rabattement, chiffres de distance sont au sol. On reprend donc leur grammaire : pas de cadre, pas de
fond, de la peinture claire usée par le passage, un marquage **étiré dans le sens de la marche**
parce qu'il se lit en l'abordant, et un liseré sombre sous les chiffres, sans quoi la peinture claire
bave sur le bitume sombre au moment où on roule dessus.

Le marquage est dimensionné sur la **largeur de la piste**, jamais en mètres fixes : une épingle
étroite de Monaco et la ligne droite du Mans n'ont pas la même échelle, et une taille constante
déborderait sur l'une en disparaissant sur l'autre.

#### Blanc, et plus épais

Le dégradé vert-rouge des notes disait la sévérité une deuxième fois, après le pliage de la flèche
qui la dit déjà. Sur la route, il la faisait surtout ressembler à un pictogramme posé là : une route
n'a pas de peinture verte. En **blanc**, et plus épaisse, elle se lit comme ce qu'elle prétend être —
du marquage au sol. Le choix de la note garde ses couleurs dans l'éditeur, sur les **boutons**, là où
elles servent à choisir plutôt qu'à décorer.

#### Un marquage sans chiffre

Quand deux virages s'enchaînent, le second est à moins de cinquante mètres du premier : annoncer une
distance y serait faux, et l'arrondir à 50 mentirait. L'indication se réduit alors à ce qu'elle a de
vrai — **le sens et la sévérité**, rien d'autre — et le marquage **se resserre autour de la flèche**
au lieu de garder un vide là où le chiffre aurait dû être. Un blanc réservé à rien se lit comme un
défaut.

Dans les données c'est une distance de **zéro**, plutôt que `null` : la liste voyage en tableau de
nombres jusque dans `tracks.js`, et un panneau qui annoncerait vraiment « 0 m » n'a aucun sens, donc
la valeur est libre.

Les notes vont de **6** (à peine un décroché) à **1** (extrêmement fermé), avec un dégradé du vert
au rouge, plus trois virages nommés qui ont leur propre dessin et leurs initiales, comme sur une
charte de copilote :

| note | dessin | couleur |
| --- | --- | --- |
| 6 → 1 | tige qui se coude de 20° à 135° | vert → orange |
| **SQ** carré | angle droit net | orange |
| **HP** épingle | demi-tour arrondi | orange foncé |
| **AC** aigu | repli en V | rouge |

Le nom ne vient pas du rayon seul : c'est l'angle total dont la route tourne qui décide. Une
parabolique de 180° au rayon large reste une note 3, pas une épingle.

Tout est déduit de la géométrie, aucun circuit n'est annoté à la main. Les virages sont d'abord
regroupés en **zones de freinage** : une chicane ou une suite d'esses, c'est un seul freinage, pas
trois, et poser des panneaux devant chacun de ses virages ne ferait qu'encombrer l'approche. La
sévérité vient du rayon le plus serré de la zone, la direction de la flèche du **premier** virage —
dans une chicane, c'est le premier côté qui compte. Une courbe trop ouverte pour demander un
freinage n'a pas de panneau, un panneau qui tomberait dans un autre virage est abandonné, et deux
panneaux trop proches, ce sont deux panneaux illisibles : on garde celui du virage le plus proche.

Le panneau est peint à plat, tourné avec la piste, donc il se lit à l'endroit quand on arrive. Il se
tient à l'extérieur du virage, où il y a de la place et où il reste loin de la corde.

`node tools/arrow.js <circuit>` capture chaque flèche réellement dessinée et compare le sens dans
lequel elle se coude à celui dans lequel la route tourne vraiment. C'est ce contrôle qui a rattrapé
les deux erreurs de signe de la première version : les panneaux étaient à l'intérieur du virage et
les flèches à l'envers, ce qui ne se voit pas sur une vignette.

Le symbole est mesuré puis ajusté à la boîte qu'on lui donne, en **deux passes** : la pointe fait
une taille fixe sur le panneau et non une fraction du dessin, sans quoi elle disparaît sur les notes
ouvertes, dessinées bien plus petit qu'une épingle — il ne reste alors qu'une barre sans direction.

### Décor

Deux décors, pour deux façons de regarder le monde.

En **vue de dessus**, `js/props.js` dessine des objets **vus à la verticale** : un arbre y est une
couronne et son ombre, pas un tronc. Feuillus, sapins en rosette, buissons, rochers, piles de rondins
et bottes de paille, tous tracés dans la palette du circuit puis cuits une fois en image. Ils se
posent plus près de la piste que les panneaux publicitaires : vu du ciel il n'y a pas d'horizon à
remplir, et un arbre planté trop loin n'entre jamais dans le cadre. S'y ajoutent des **plaques de
terre nue** sous le bitume, comme un circuit en use autour de ses virages.

Le semis est **déterministe** : un circuit retrouve toujours le même décor, d'une partie à l'autre.
Chaque type indique la bande dans laquelle il aime se poser, mesurée depuis le bord de la piste. Ces
bandes sont serrées parce que la caméra ne montre qu'environ vingt-cinq mètres de chaque côté de la
voiture ; plus loin, un objet existe mais n'apparaît jamais. Un candidat est refusé s'il tombe trop
près d'un morceau quelconque du circuit — ce qui compte là où le tracé se replie — ou trop près d'un
objet déjà posé.

## Ce qui part avec l'isométrique

Elle avait été essayée comme vue par défaut, puis écartée en gardant son réglage — « la vue
isométrique reste dans les réglages, et le décor avec elle ». C'est fini : il n'y a plus que la vue
de dessus. Ce qui disparaît avec elle, et pourquoi il valait mieux que ça disparaisse :

- **Les deux façons de donner du volume à une voiture.** Une planche de rotations par modèle (un
  dossier de `v0.png`…`vN-1.png`, trois voitures converties sur neuf) et, à défaut, un empilement de
  la silhouette vue de dessus à des hauteurs croissantes. La première demandait plus de travail de
  dessin que le jeu peut en porter — c'est la raison qui l'avait déjà écartée du défaut.
- **Le second jeu de décor.** Vingt-cinq sprites en trois quarts découpés d'une planche, qui
  n'avaient de sens que sous une caméra inclinée. Ils partaient au réseau à CHAQUE course, y compris
  en vue de dessus, où personne ne les regardait : un mégaoctet téléchargé pour rien, sur l'écran qui
  fait déjà attendre le joueur. Le décor vu de dessus, lui, n'est pas téléchargé du tout — il est
  peint dans la palette du circuit.
- **Le tri en profondeur**, qui mêlait décor et voitures par leur position à l'écran, et
  l'écrasement vertical de la caméra. Vu du dessus, il n'y a ni devant ni derrière.

Ce qui a été mesuré avant d'être jeté : l'empilement coûtait **dix fois** le dessin à plat — 0,36 ms
par voiture contre 0,04 sur une machine bridée au quart, soit 3,6 ms par image à dix voitures. Le
tableau complet est plus bas, dans « Deux dessins sous une voiture ».

**Ce qui reste utile ailleurs** ne part pas : la silhouette d'ombre, le cerne du joueur, le semis
déterministe du décor. **Ce qui est supprimé pour de bon** : `sprites/env/` et les quatre dossiers de
planches, `tools/sheet.py`, `tools/env.py`, `tools/propdbg.js`, les champs `sheet*` de `js/cars.js`,
et l'option « Isométrique » des réglages — une sauvegarde qui la portait encore est ramenée à la vue
de dessus **à chaque lecture**, et pas une fois : c'est une valeur qui n'existe plus, pas une
préférence à migrer. La planche d'origine du décor (`sprites/environnement/`) est gardée : c'est du
dessin, pas du code mort. La branche `isometric` garde l'essai complet.

## Contenu

- **9 voitures GT** : *M1 Procar*, *F40*, *Countach LP500*, *911 Turbo*, *GT40 Mk II*,
  *935*, *Corvette*, *787B*, *3.0 CSL*.
  On choisit sa voiture, et rien d'autre : plus de livrée à régler. En ligne, la place à la table
  donne la couleur, si bien que deux pilotes ne se ressemblent jamais sans avoir eu à en discuter.
  Toutes les neuf sont représentées d'après la vraie voiture : une vue de dessus pour la piste et
  une illustration en trois quarts pour le menu de sélection. Plus aucune silhouette vectorielle
  sur la grille. Deux d'entre elles — la 3.0 CSL et la F40 — ont trois livrées chacune.
- **12 circuits** inspirés de vrais tracés : Monza, Spa-Francorchamps, Monaco, Silverstone, Suzuka
  (avec son pont), Interlagos, Laguna Seca, Nürburgring GP, Le Mans, Mount Panorama, Red Bull Ring,
  Zandvoort. Sept d'entre eux portent les **passerelles piétonnes** relevées au-dessus de leur piste
  — quinze en tout, dont la Passerelle Porsche et la Passerelle Goodyear au Mans — et les voitures
  passent dessous.
- **Un seul plateau**, celui des neuf voitures ci-dessus. Son identifiant reste `gt` — les records
  de tour sont rangés sous `circuit|catégorie` et `circuit|catégorie|voiture` dans la sauvegarde,
  et le changer effacerait ceux des joueurs — mais son nom ne pouvait plus être « GT » avec une
  935 et une 787B sur la grille.
- **Course rapide** et **contre-la-montre** (records par circuit et par voiture), 5 niveaux de difficulté (usure et dommages : mis de côté pour l'instant).
- Une **carrière** existe dans le code, actuellement masquée. Elle n'a plus qu'une coupe : les
  trois autres couraient dans les catégories retirées.
- IA qui freine selon son talent, choisit sa ligne pour dépasser, aspire dans le sillage, se touche.
- Français / anglais, son procédural, sauvegarde locale.

## Éditeur de lignes et de panneaux (`lignes.html`)

Le jeu résout lui-même sa corde : il cherche le chemin qui plie le moins en restant sur la piste, ce
qui produit l'entrée large, le point de corde et la sortie large sans que rien de tout cela soit
écrit nulle part. C'est bon la plupart du temps, et quand ça ne l'est pas — un enchaînement où le
solveur sacrifie le second virage, une chicane qu'il prend trop droit — aucun réglage ne rattrape une
trajectoire : il faut la dessiner.

**Comment y aller : par son adresse**, `lignes.html`, et pas depuis le jeu. C'est un outil d'auteur,
pas une fonction du jeu — l'entrée avait été retirée du menu avec celle de l'atelier circuits, et
elle y reste retirée. Un lien « Retour au jeu » referme quand même la boucle, parce qu'un aller sans
retour n'est pas une page mais un cul-de-sac.

Cette page, qui n'est pas dans le jeu, charge un **circuit intégré**, affiche ses trois lignes telles
que le jeu les calcule, les rend déplaçables point par point, et produit le bloc `lines` à coller
dans `js/tracks.js` à côté de `pts`. Dès qu'un circuit porte ce bloc, le solveur ne tourne plus pour
lui et c'est le dessin qui fait foi.

Glisser un point le déplace, la molette zoome, glisser le fond déplace la vue, le clic droit sur un
point le ramène sur la ligne calculée. Quatre boutons : revenir au calcul (une ligne ou les trois),
lisser, ramener dans la piste. Le nombre de points de contrôle se change sans perdre la forme —
la ligne courante est rééchantillonnée, pas recalculée.

### Au doigt

La page se tenait à la souris, et sur un téléphone il n'en restait rien : pas de molette donc pas de
zoom, pas de clic droit, et un panneau de trois cent vingt pixels qui prenait la moitié de l'écran.

- **Le panneau est devenu un tiroir** au ras du bas, replié à l'ouverture : on ouvre un éditeur de
  tracé pour voir le tracé. Replié, il ne montre que sa tête — poignée, circuit, choix du mode. Le
  repli se fait en cachant tout ce qui n'est pas la tête, et non en bornant une hauteur : la hauteur
  dépend de la police et de la langue, le reste ne dépend de rien.
- **Déplier décale la vue** de la moitié de ce que le tiroir vient de prendre. Sans ça, le circuit —
  centré sur toute la toile — disparaissait derrière. Recadrer aurait été plus simple et aurait perdu
  l'endroit où on travaillait.
- **Le zoom se fait à deux doigts**, et le point sous le milieu des doigts y reste, exactement comme
  la molette garde celui sous le curseur. Mesuré sur un pincement qui double l'écartement : **0,1 px**
  de dérive.
- **L'appui long remplace le clic droit** sur un point de contrôle. C'était la seule façon de dire
  « reprends le calcul pour celui-ci » sans ajouter un mode.
- **Les cibles sont dimensionnées pour un doigt** : on vise un point à 12 px à la souris, il en faut
  22 au doigt. Et le rayon d'un point suit l'écartement à l'écran — posé à huit pixels, il donnait un
  collier de perles dès qu'on dézoomait, puisque quarante-huit points sur un circuit qui tient dans
  trois cents pixels sont à six pixels l'un de l'autre. On ne peut pas viser ce qu'on ne distingue pas.
- **Un point de contrôle tous les vingt mètres**, et non quarante-huit pour tous les circuits (0.52.22).
  À 48, la courbe passait à 48 m d'un point au suivant à Monaco, à 87 m au Mans : elle coupait les
  épingles et les chicanes, et sa projection sur la piste partait au loin. Mesuré en reprenant les
  lignes **calculées** : à 48 points, l'aperçu sortait de la chaussée sur les treize circuits — 3 964
  stations à Monaco, jusqu'à 360 m de la piste. C'est ce que Bruno a vu (« le gros bordel »). À un
  point tous les 20 m (116 à Monaco, 212 au Mans), plus aucune station ne sort, et l'écart au calcul
  tombe sous 4 m.
- **Monaco ne porte plus de lignes reprises : c'étaient celles de Spa.** Bruno l'a vu sur la carte —
  posées sur Spa, elles ne sortent de la chaussée que sur 8 % des stations, sur 70 à 100 % partout
  ailleurs. L'ancien export de l'éditeur lisait les apostrophes des commentaires (« l'épingle ») comme
  des chaînes ; la découpe de la définition de Spa débordait sur celle de Monaco, et le bloc s'est
  posé à la fin de Monaco. C'est dans le tout premier état du dépôt, et `finObjet` saute les
  commentaires depuis : l'export pose aujourd'hui chaque ligne chez son circuit, sur les treize.
  Bornées à la chaussée de Monaco, ces lignes collaient au bord sur tout le tour — l'idéale et la
  bleue sur 100 % des stations, en recette comme en prod. Le jeu y joue donc le calcul.
- **Des lignes qui ne suivent pas leur circuit sont ignorées** (`Track._partHorsPiste`). Celles d'un
  circuit sortent de la chaussée sur 8 à 14 % des stations au pire, une ligne ratée sur la moitié ;
  celles d'un autre, sur 70 à 100 %. Au-delà de 60 % en moyenne, le jeu reprend le calcul et le dit
  dans la console. Le même garde-fou vaut pour une reprise enregistrée dans le navigateur.
  `tools/e2e-lignes.js` le vérifie dans les deux sens.
- **La ligne intérieure de Suzuka** mériterait d'être reprise : elle change de branche près de
  l'épingle, et la jaune y longe le bord sur 56 % du tour. Elle reste sous le seuil, et c'est voulu :
  le garde-fou écarte les lignes d'un autre circuit, pas une ligne mal dessinée.

### Les panneaux

Les panneaux de freinage sont déduits de la géométrie : la flèche montre le sens du **premier** virage
d'une zone, son pliage vient du **plus serré**. Ça marche partout — sauf quand une amorce molle précède
le vrai virage dans l'autre sens, et l'annonce part alors du mauvais côté. Aucun réglage ne rattrape
ça, pas plus que pour une trajectoire : il faut le dire.

Le mode « Panneaux » les affiche sur la carte, **dessinés par le code du jeu** — `Renderer.paceArrow`,
celle-là même qui les trace en course, ce pour quoi cette page charge `js/render.js`. Redessiner un
glyphe approchant aurait coûté moins cher et aurait menti : on règle une annonce à ce qu'elle a l'air,
et deux dessins différents divergent au premier changement.

Toucher un panneau l'ouvre : **sens** (gauche / droite), **intensité** (1 à 6, ou SQ, HP, AC, CH) et
**valeur** (200, 100, 50 m, ou **« — »** pour n'afficher que la flèche quand le virage suivant est à
moins de cinquante mètres), plus un bouton pour le supprimer et un autre pour en ajouter. Le toucher
**déplie le tiroir** et fait glisser la vue juste assez pour que le panneau choisi reste au-dessus de
lui : sans ça, le panneau s'entourait bien de vert et ses réglages restaient cachés dessous — un
choix sans suite n'est pas un choix. Le banc le vérifie à l'écran et pas seulement dans le document,
parce qu'un élément présent et invisible passe tous les contrôles naïfs. Chaque
entrée tient dans `[fraction de tour, distance, note, sens]` — une fraction et non une station, comme
pour les passerelles, parce qu'elle survit au changement de longueur déclarée.

#### L'éditeur ouvre sur ce que le jeu joue

Il partait toujours **du calcul**. Pour les cinq circuits dont `tracks.js` porte une liste reprise à
la main, il montrait donc autre chose que la course : six panneaux de moins à Monaco, deux au Mans,
trois de trop à Zandvoort, et à Silverstone le même nombre mais pas les mêmes. C'est le symptôme
rapporté — « des panneaux en plus apparaissent en jeu ».

Et ce n'était pas un défaut d'affichage. **Enregistrer depuis cet état aurait remplacé la liste
reprise par le calcul**, sans prévenir. La reprise locale, elle, n'était rechargée que si on cliquait
« Reprendre ici » : qui ne voyait pas le lien repartait du calcul, et son premier enregistrement
effaçait son travail précédent.

L'éditeur suit maintenant l'ordre du jeu — reprise locale, puis liste du fichier, puis calcul — et la
reprise locale s'applique **toute seule**, sans attendre un clic, à condition que rien n'ait été
touché depuis le chargement et que le circuit affiché soit encore celui demandé (la base est
asynchrone). `panModif` dit d'où la liste vient : vrai pour une reprise, qu'il faut réenregistrer
telle quelle, faux pour le calcul, que le jeu refera tout seul.

`tools/e2e-mesure.js` compare maintenant, **circuit par circuit**, la liste que l'éditeur affiche à
celle que le jeu construit. Sur le code d'avant : cinq circuits en faute. La comparaison porte sur la
**station**, pas sur la fraction — un panneau se pose sur une station, la fraction n'est que la façon
de l'écrire, et le fichier et le jeu ne l'arrondissent pas pareil au quatrième chiffre. Une première
version comparait les fractions et accusait Monaco d'un écart qui n'existait pas ; une version qui
n'aurait compté que les panneaux aurait laissé passer Silverstone.

#### « Posé dans le virage » : la distance est signée

La fiche donnait la distance jusqu'à la **prochaine** entrée de virage, devant. Pour un panneau posé
un peu *après* une entrée — c'est-à-dire déjà dans le virage, la faute la plus courante — elle sautait
à l'entrée suivante et annonçait deux cents mètres d'écart là où il n'y en avait que dix de trop :
elle accusait de loin ce qui était tout près, du mauvais côté.

Elle prend donc l'entrée **la plus proche, devant ou derrière**, et garde le signe. La fiche dit alors
« annoncé 50 m · posé 20 m **DANS** le virage », qui est la seule chose utile à savoir dans ce cas.

#### Le banc des flèches ne regardait que l'endroit sûr

`tools/arrow.js` compare la flèche **dessinée** au sens dont la route tourne vraiment. Il lisait
`from`/`to` sur le panneau — deux champs que seul le **calcul** pose, parce qu'une liste reprise à la
main ne dit pas de quelle zone elle parle. Sur les cinq circuits dont `tracks.js` porte une liste
reprise, la boucle ne tournait donc pas du tout, l'angle restait à zéro, et `Math.sign(0)` ne valant
aucun des deux sens, **tous** les panneaux étaient comptés « à l'envers ». Le banc annonçait 100 % de
fautes là où il ne vérifiait rien.

Et son défaut était `monza` — le seul des douze dont la liste est calculée. Il tournait sur le cas qui
ne pouvait pas échouer et laissait les cinq autres hors de portée. Sans argument, il passe maintenant
sur **les douze**, et pour une liste reprise il retrouve la zone comme l'éditeur : l'entrée la plus
proche de `station + distance annoncée`, c'est-à-dire du virage que le panneau **annonce** — et non
du plus proche de lui, qui pour une annonce à 200 m est souvent le précédent.

Un banc qui ne regarde que l'endroit sûr est un banc qui dit toujours oui.

#### Le viseur, les pas fins et la règle

Trois manques se sont vus dès qu'on a voulu poser une indication **à l'endroit exact** plutôt
qu'approximativement.

**Le viseur.** Un panneau neuf se posait « au milieu de la vue » — la seule façon d'en placer un, et
elle ne dit rien : le milieu de la vue dépend du zoom, du déplacement, de la hauteur du tiroir. Pour
annoncer un virage à cent mètres, il faut désigner une **station**, pas une région. Un appui qui ne
glisse pas pose donc un viseur sur la station la plus proche, collé à l'axe de la piste puisque c'est
le long de l'axe que tout se mesure, et « Ajouter » y pose le panneau. Pas de mode supplémentaire
pour ça : la différence entre un appui qui glisse et un appui qui ne glisse pas est déjà dans le
geste.

**Les pas fins.** Une fois posé, un panneau ne bougeait plus. Le glisser à l'écran aurait été le
geste évident et le mauvais outil : à l'échelle d'un circuit entier, un pixel vaut plusieurs mètres,
et on ne vise pas au mètre ce qu'on ne distingue pas. Quatre pas fixes — **−10, −1, +1, +10 m** — font
ce qu'un glissement ne peut pas, et font la même chose sur un téléphone et sur un écran de bureau.

**La règle**, dans son propre volet, donne **deux** distances entre les deux points touchés, et dit
laquelle est laquelle : *le long du tour* (ce qu'un panneau annonce et ce qu'une voiture parcourt),
*dans l'autre sens*, et *à vol d'oiseau* (ce que l'œil croit lire sur la carte). Dans une épingle les
deux premières vont du simple au double ; une règle qui n'en donnerait qu'une tromperait une fois sur
deux. La mesure **reste affichée dans les autres volets**, en plus discret : on mesure *pour* placer
un panneau, et une règle qui s'efface au changement de volet oblige à retenir le nombre.

**L'annonce contre la réalité.** Un panneau dit « 100 m » ; la seule question qui compte est s'il est
vraiment à cent mètres de l'entrée du virage. Les panneaux calculés le sont par construction — c'est
exactement pour ça que l'écart ne se voyait pas, et que ceux repris à la main pouvaient dériver sans
que rien ne proteste. La fiche affiche donc `annoncé 100 m · réel 83 m (−17)`, l'entrée du virage
étant lue du **même découpage** que le jeu utilise pour ses propres panneaux (`Track.zonesVirages`,
sorti en méthode plutôt que dupliqué) : vérifier une annonce contre une autre définition que celle
qui l'a produite ne vérifierait rien.

`tools/e2e-mesure.js` conduit la page et mesure l'ensemble : que le viseur se pose là où le doigt
touche et pas ailleurs, qu'un appui qui glisse déplace la carte sans rien poser, que « +10 m »
déplace de dix mètres et non de dix stations, que l'aller et le retour de la règle font le tour
complet, que la corde est forcément plus courte que le trajet — et que la valeur vide survit à
l'aller-retour par le fichier, c'est-à-dire que le jeu relit ce zéro sans en faire un `NaN`.

**La chicane est une forme, pas une sévérité.** Les six chiffres disent « plus ou moins serré » ; une
chicane dit « d'un côté puis de l'autre », ce qui n'est pas la même question. Elle a donc son glyphe
en S — un second pli dans `paceArrow`, qui repart du point et du cap où le premier arrive — et une
couleur hors du dégradé vert-rouge des notes, pour qu'on ne la lise pas comme un degré. Les virages
nommés sont sur leur propre rangée, sous les chiffres, pour la même raison.

Il n'y a **pas** deux entrées « chicane gauche » et « chicane droite » : gauche ou droite se lit du
premier pli, et c'est le réglage de sens qui le porte — le même que pour les neuf autres notes.
Deux entrées auraient créé une ambiguïté (que voudrait dire « droite » sur une « chicane gauche » ?).
Les libellés du sens disent en toutes lettres de quoi ils parlent quand une chicane est choisie :
« gauche-droite » et « droite-gauche » au lieu de « gauche » et « droite ».

**Une liste vide est une liste vide.** Dès qu'un circuit porte `panneaux`, le générateur ne tourne
plus pour lui : c'est ce qui permet de tous les enlever, et c'est ce que `tools/e2e-panneaux.js`
vérifie en propre — sinon « supprimer le dernier » aurait fait réapparaître les dix-huit.

**Ce qui est affiché est ce que le jeu jouera, parce que c'est le code du jeu qui le calcule.** La
ligne dessinée n'est pas la spline qui passe par les points de contrôle : c'est la ligne d'un objet
`Track` construit avec eux, exactement comme au chargement d'une partie. La nuance n'est pas
théorique, et le premier jet s'y est trompé. Après projection, le jeu **limite la vitesse à laquelle
une trajectoire peut traverser la piste** — un pilote ne se déporte pas de trois mètres en cinq — si
bien qu'un point tiré de deux mètres n'en donne que 0,89 une fois rejoué. Un éditeur qui afficherait
la spline brute montrerait une ligne que le jeu n'accepte pas : on réglerait à côté en croyant
régler. Ici la ligne résiste quand on lui demande l'impossible, et c'est une information.

**Deux boutons pour enregistrer, et ils ne servent pas à la même chose.** « Enregistrer pour le jeu » pose la
ligne dans la base du navigateur, à côté des circuits perso : le circuit est modifié dès la partie
suivante, sur ce poste, sans rien publier, et « Essayer » ouvre le jeu dessus dans la foulée.
« Enregistrer `js/tracks.js` » est l'autre : lui seul fait qu'une ligne vaut pour tout le monde et
survit à un autre navigateur. La distinction est écrite dans la page plutôt que laissée à deviner —
les deux se ressemblent à l'usage, et découvrir six mois plus tard qu'une trajectoire n'existait que
dans un navigateur coûte cher.

Une page servie par GitHub Pages ne peut pas écrire dans `js/tracks.js` : il n'y a pas de serveur au
bout, seulement des fichiers. Elle peut en revanche **fabriquer le fichier** — relire celui qui est
servi, y poser les lignes au bon endroit, et le rendre à télécharger. Il ne reste qu'à le remettre
dans `js/` et à publier, sans copier-coller et sans risque de coller au mauvais endroit. Toutes les
lignes enregistrées y passent d'un coup, sinon retoucher trois circuits demanderait trois
téléchargements dont chacun repartirait du fichier servi et effacerait les deux autres.

La découpe se fait au comptage d'accolades, en sautant ce qui est entre guillemets : une définition
de circuit est un objet littéral, et chercher la fin d'un objet à l'expression régulière marche
jusqu'au jour où ça ne marche plus. Repasser sur un circuit qui porte déjà un bloc le remplace au
lieu d'en ajouter un second.

**Et en sautant les commentaires**, ce qui n'est pas un raffinement. Le fichier est commenté en
français : « ce qu'on », « l'assombrissement », « n'est pas ». Chaque apostrophe était lue comme une
ouverture de chaîne, et une seule de trop décalait tout ce qui suit — le compteur d'accolades ne
trouvait plus la fin de la définition et le bloc se posait n'importe où. Un commentaire ajouté
ailleurs dans `js/tracks.js` cassait donc cette page, sans rapport visible. C'est le banc qui l'a
dit, en échouant sur Suzuka le jour où on a commenté son tunnel.

La reprise locale se pose au seul endroit par lequel toute définition de circuit passe, `allTracks()`.
Un circuit intégré qui en porte une garde tout le reste — tracé, largeur, décor — et voit seulement
ses trois lignes remplacées ; le solveur ne tourne alors plus pour lui, puisqu'un circuit qui porte
ses lignes ne le réveille pas.

`tools/e2e-lignes.js` vérifie précisément cela : il déplace un point, exporte le bloc, reconstruit le
circuit comme le jeu le fait, et compare. L'écart est de **0,00 m**, et un aller-retour export/relecture
retombe à 0,003 m près — l'arrondi de l'export, et rien d'autre. Il vérifie aussi que les trois lignes
restent distinctes et dans la piste, et que les douze circuits se chargent.

Puis il fait la seule vérification qui compte pour l'enregistrement local : il pose une ligne
franchement décalée, ouvre **le jeu** dans le même navigateur, et relit la trajectoire qu'il conduit.
L'écart est de **0,002 m**, et « oublier » rend bien la main à la ligne calculée. Le premier jet de
cet essai annonçait un défaut qui n'existait pas : `browser.newPage()` ouvre un contexte neuf à
chaque appel, donc une autre base, et l'éditeur posait sa ligne là où le jeu ne la lirait jamais.

Et pour le fichier fabriqué, trois vérifications et pas une de moins, parce qu'un patch textuel qui
produit un fichier « presque » correct casse le jeu au chargement suivant : le fichier **s'évalue**,
il garde ses **douze circuits**, et le circuit repris porte bien la **ligne dessinée** — à 0,005 m —
et non celle que le solveur aurait proposée.

Deux détails qui viennent de la même exigence. Les coordonnées exportées sont dans les unités de
`pts`, pas en mètres : un circuit intégré est décrit dans une unité arbitraire puis redimensionné pour
tomber sur sa longueur annoncée. Et « lisser » agit sur l'écart à l'axe, jamais sur les points
eux-mêmes — moyenner des coordonnées rétrécit une boucle, comme un cercle dont on moyenne les points
voisins, ce qui décollerait la ligne de la piste à chaque passage.

Au passage, un défaut latent que cet outil a révélé : `_projectLines` recevait `def.scale`, qui vaut 1
pour un circuit intégré, alors que sa ligne centrale est redimensionnée après coup. Des lignes
explicites sur un circuit intégré auraient été projetées à côté de la piste.

## Éditeur de circuits (`editor.html`)

1. Charger une image de fond (plan, vue satellite, capture d'un circuit Ultimate Racing 2D…).
2. Tracer la **ligne idéale** point par point (clic = ajouter, glisser = déplacer, clic droit = supprimer,
   Maj+clic = insérer, molette = zoom, bouton du milieu / Espace+glisser = déplacer la vue, Ctrl+Z = annuler).
3. Tracer les lignes **intérieure** et **extérieure**, ou les dériver automatiquement de l'idéale.
4. Placer le départ sur un point de l'idéale, vérifier le sens (flèches), donner la longueur du tour en mètres.
5. Sauvegarder (stockage local du navigateur), exporter/importer en JSON, ou « Tester dans le jeu ».

La route est calculée autour des trois lignes (largeur variable, asphalte, vibreurs, graviers). Si
l'image contient déjà la piste, décocher « dessiner la route ».

### Mode Décor — retoucher tout ce qui est dessiné (0.42.0)

Le bouton **Décor** en haut du panneau ouvre n'importe quel circuit — les treize du jeu comme les
circuits perso — dans le moteur de rendu du jeu, et en fait retoucher le décor : chaque arbre,
rocher, tas de bois, voiture garée, camping-car ou bâtiment (choisir, déplacer, tourner, changer,
supprimer, ajouter, gommer), les zones de hors-piste en bitume, gravier ou herbe, les surfaces
bitumées, les barrières (tracer, reprendre, couper), les zones d'implantation (bois, tribunes,
stands, hangars, parkings, camping, vide) et la voie des stands. « Enregistrer » vaut pour ce
navigateur, « Fabriquer tracks.js » produit le fichier à remettre dans `js/` — de préférence avec
`node tools/reporter-decor.js tracks.js`, qui n'en reprend que le décor et laisse intact ce qui a
changé dans le dépôt depuis. Mode d'emploi et captures : [docs/editeur-decor](docs/editeur-decor/README.md).
Lien direct : `editor.html?decor=spa`.

## Atelier voitures (menu → Atelier voitures)

Ajoute tes propres voitures 2D :
- une **image PNG unique** vue de dessus, avant vers la droite, fond transparent ;
- ou un **dossier de sprites Ultimate Racing 2D 2** tel qu'exporté par son éditeur de voitures :
  `car_base.png`, `car_color.png` (ou `main_color.png`) et `car_1.png`…`car_10.png`. Le calque
  « color » est teinté avec la couleur du pilote, comme dans UR2D.

Chaque voiture est rattachée à une catégorie (elle en prend la physique) et apparaît dans les menus.

### Ultimate Racing 2D et les circuits

Le format de fichier des circuits d'UR2D 2 n'est pas documenté publiquement (l'éditeur du jeu
travaille dans `AppData/Local/Ultimate_Racing_2D_2`). L'import se fait donc via l'image : capture ou
`ground.png` du circuit dans l'éditeur ci-dessus, puis tracé des trois lignes. Les voitures, elles,
s'importent directement.

## Structure

```
index.html / editor.html   pages du jeu et de l'éditeur
css/style.css              menus
js/util.js                 helpers
js/tracks.js               points de contrôle des circuits intégrés
js/track.js                spline, courbure, largeur variable, trois lignes (auto ou dessinées), croisements, panneaux de freinage
js/cars.js                 catégories, modèles, livrées, noms des pilotes
js/props.js                décor autour de la piste (types, semis déterministe)
js/carart.js               dessins vectoriels des modèles + rendu des sprites perso (calques UR2D)
sprites/top/               voitures dessinées vues à la verticale, une par livrée
sprites/pick/              illustrations en trois quarts pour le menu, une par livrée
js/car.js                  physique (corps libre, deux trains), pilote automatique, profil de vitesse, IA de freinage et de choix de ligne, collisions
js/race.js                 grille, départ, tours, classement, résultats, instantanés pour le jeu en ligne
js/room-rtc.js             le transport : un tableau de présences au-dessus de WebRTC
js/net.js                  jeu en ligne : table, formats, boucle de l'hôte et des invités
js/career.js               coupes, déblocages, sauvegarde
js/store.js                IndexedDB (circuits et voitures perso)
js/render.js               rendu canvas (image de fond ou herbe, route, lignes, voitures, HUD, curseur)
js/audio.js                moteur et effets (WebAudio)
js/ui.js                   écrans (menus, sélection, carrière, atelier, résultats), textes FR/EN
js/editor.js               éditeur de circuits
js/main.js                 boucle de jeu, entrées, enchaînement
tools/                     scripts de développement (simulation IA headless, diagnostics physique, tests Playwright)
```

## Lancer tous les tests (`tools/e2e-*.js`)

Les 66 essais Playwright se lancent un par un : `NODE_PATH=$(npm root -g) node tools/e2e-<nom>.js`.
Pour toute la série, il faut d'abord :

- **trois serveurs locaux à la racine du dépôt** — certains essais visent une adresse fixe :
  `python3 -m http.server 8765 --bind 127.0.0.1` (et de même 8770, 8771) ;
- **le rapport de test des statistiques**, produit par la vraie migration SQL dans une base
  PostgreSQL embarquée, avant `e2e-analytics.js` :
  `npm install --prefix /tmp/slot-analytics-test @electric-sql/pglite` puis
  `NODE_PATH=/tmp/slot-analytics-test/node_modules node tools/analytics-test.js` ;
- Chromium : `/usr/bin/chromium` (ou `CHROMIUM_PATH`) quand il existe, sinon celui de Playwright.

Plusieurs essais **réécrivent leurs captures dans `docs/`** (drapeaux, ancrages des roues, essieux…) :
après une série lancée pour vérifier, `git checkout -- docs` remet les captures publiées. Lancés à
plus de deux en parallèle, les essais multijoueurs et ceux qui mesurent du temps réel ralentissent
assez pour échouer ; deux à la fois tiennent.

**Remis à jour sur le jeu actuel (16 novembre 2026).** Quinze essais décrivaient un jeu d'avant : 3 modes
au menu (4 depuis l'entraînement), 25 voitures (35 avec les GT3), l'ancien message de retour Google
(retiré en 0.55.0), l'ancienne barre du haut en course, la planche des circuits devenue penchée,
`.screen.poster .mi` (l'ancien menu), l'ancien faux réseau sans canal de messages (`e2e-charge` reprend
celui de `e2e-duo`), un hôte « lent » simulé à un endroit par où il n'envoie plus rien
(`hostTick` → `NetDrive.afterFrame`), une touche envoyée à `window` (le jeu lit `e.target.closest`),
une manette mise de côté (`MANETTE = false` : l'essai vérifie qu'une manette branchée ne prend pas la
main), un circuit qui téléchargeait encore son fond, 10 s réelles pour 3 s de course à trois pages, et
des délais comptés trop tôt ou trop courts sur une machine chargée (le silence de l'hôte part de sa
première image de course, les captures des drapeaux ont 90 s). Série complète, deux à la fois :
64 essais sur 66 passent.
Les 404 de `sw.js` et `manifeste.json`, absents du dépôt, ne comptent plus comme des erreurs. Aucun
essai n'a été affaibli sur ce qu'il vérifie ; deux exceptions sont nommées : le pivot des roues avant
des Boomerang Fan 46 et Somua Turbo 10, juste au-delà de la suspension dessinée depuis la 0.52.76 (caché
sous le pneu).

**Deux essais restent rouges sur de vrais écarts du jeu**, en attendant une décision :
`e2e-gauges` (le cadran G est plein pour les F1 à effet de sol, 2,7 à 2,9 g, au-delà du haut de
l'échelle, 2,6 g) et `e2e-essieux-ailes` (au neutre, le pneu avant gauche de la Langheck Lemon
Computer 71 est entièrement couvert par le contour de son dessin).

## L'écran-titre (0.44.1)

Le jeu s'ouvre sur l'affiche de Montmartre — la rue Lepic, la Ford GT et la Ferrari sur les pavés,
et *GRIP — Racing the Line* peint sur le mur. Elle existe en deux formats, choisis par l'orientation
de l'écran (`<picture>`) : `art/affiche-titre-portrait.webp` en 9:16 pour un téléphone tenu debout,
`art/affiche-titre-paysage.webp` en 16:9 pour un ordinateur ou un téléphone couché.

L'affiche **remplit l'écran** (`object-fit: cover`) et il ne reste presque rien à rogner.
`object-position` dit où rogner ce qui reste : `65% 60%` debout, `60% 10%` couché — le nom peint et
les deux voitures restent dans le cadre. Couchée, l'affiche a la Ford au milieu du bas : les commandes
et le dernier devlog se posent à gauche, sur les pavés.

**L'invitation** — « Appuie pour commencer », *Press any button to start* au clavier ou *Tap to
start* au doigt en anglais — se pose **au centre de la largeur, juste au-dessus de la voiture
rouge** (0.52.89 ; en bas jusque-là, à gauche couché), dans le lettrage du jeu, jaune cerné de noir.
Bruno : « relève Appuie pour commencer et mets-le au centre de la page », puis « trop haut, mets-le
juste au-dessus de la voiture rouge ». L'affiche étant rognée différemment selon l'écran,
`placeInvitation` (js/ui.js) refait le calcul de `object-fit: cover` pour trouver le toit de la
Ferrari (y = 523 px sur l'affiche couchée, 1030 sur la debout), au chargement de l'image et à chaque
changement de taille. Elle **clignote** comme une enseigne d'arcade,
longtemps allumée et brièvement éteinte, sans disparaître tout à fait ; sous
`prefers-reduced-motion`, elle reste allumée. Un téléphone en paysage n'a que 350 px de haut :
l'invitation y rapetisse.

N'importe quelle touche, n'importe quel appui, n'importe où passe l'écran — et ne fait que ça :
le menu apparaît dès l'enfoncement, et le clic qui suit au relâchement tombait sur le bandeau
apparu sous le doigt, si bien que toucher le milieu de l'affiche ouvrait le multijoueur. Ce clic-là
est avalé, et `tools/e2e-splash.js` le vérifie. C'est aussi le geste qui autorise le son : un
navigateur ne joue rien tant que personne n'a touché la page.

Un lien qui nomme un circuit (`?track=…`) est quelqu'un qui sait déjà où il va : l'affiche
s'efface pour lui. Les scripts de test passent l'écran comme un joueur, par une touche, et
`tools/e2e-splash.js` le vérifie sur les deux formats.

L'ancienne affiche, le casque peint (`art/title.webp`) et la découpe de son invitation
(`art/press-start-source.png`), restent dans `art/` : elles portaient le nom *Eyes On Line*.

## L'entraînement (0.52.63)

> « L'entraînement est comme un contre-la-montre sauf que : 1/ l'option guide est activée. 2/ la même
> voiture que nous mais avec le sprite semi-transparent (le fantôme) joue en mode cauchemar. Le fantôme
> part du même emplacement que nous, n'a pas de collision avec nous, prend la ligne idéale. 3/ ça
> affiche comme en course rapide le temps contre ce fantôme. » — Bruno

Quatrième entrée du menu principal. Pour le moteur de course c'est un contre-la-montre (pas de tours
comptés, pas de contact, « Terminer la session » à la pause) lancé avec `entrainement: true`
(`startQuick('training', …)`, js/main.js) :

- **Le guide** est allumé pour la manche (`renderer.showLines`), quel que soit le réglage. Il dit au
  doigt quoi faire — voir [Le guide](#le-guide--ce-que-le-doigt-doit-faire-05265) ci-dessous.
- **Le fantôme** (`FANTOME`, `Race._poseFantome`, js/race.js) est une vraie voiture de l'IA, pas un
  enregistrement : le modèle et la livrée du joueur, le pilote **difficile** (depuis la 0.52.64 ;
  aucune triche d'adhérence à ce niveau), le même emplacement de départ. Il est peint à 42 % d'opacité, sous la voiture du joueur.
  Il n'existe pour personne : ni contact, ni aspiration, ni gêne, ni drapeau jaune quand il sort, ni
  gomme ni fumée. Il ne voit personne non plus — il garde la ligne idéale et ne lève pour personne — et
  n'a pas d'élastique : c'est une référence, il roule son rythme. Sa course est identique au centimètre
  que le joueur reste sur la grille ou roule dans ses roues (`tools/e2e-entrainement.js`).
- **L'écart** s'affiche comme en course : « P 2/2 » en haut à gauche, et le tableau « 1 FANTÔME +1.2 s /
  2 TOI ». Il est mesuré en temps dès le départ (`Race.ecartFantome`) : le temps écoulé depuis que celui
  de devant est passé là où se trouve celui de derrière, lu dans un sillage échantillonné tous les
  dixièmes de seconde — et non la distance convertie au rythme du meilleur tour, qui donne des mètres
  tant qu'aucun tour n'est bouclé.
- **Les records** : un tour d'entraînement compte pour le record personnel, jamais pour le tableau
  mondial (`tourNet`, js/career.js) — il est couru avec le guide. La pause le dit, et le
  contre-la-montre l'explique après (« couru à l'entraînement… bats-le en contre-la-montre »). Le
  paddock de l'entraînement n'affiche donc ni « Se connecter avec Google » ni l'état du tableau
  mondial, ni ses refus (0.52.70 : « la connexion Google ne sert à rien ») ; il garde la colonne du
  monde, qui est le temps à viser.
- **La pause** dit ce qu'est le mode et donne la légende du guide, sur un papier (`.pause-entrainement`) :
  elles étaient au paddock jusqu'à la 0.52.69 ; « n'a pas lieu d'apparaître ici, mets-le dans le menu
  pause en entraînement ». C'est en roulant qu'on se demande ce que veut dire une bande rouge.
- **Les résultats** donnent le meilleur tour du fantôme sous celui du joueur, avec l'écart, et ses
  tours en face de ceux du joueur.

**Ce que vaut le fantôme** (`node tools/fantome-banc.js`, seul en piste, six circuits, quatre tours).
Il a d'abord roulé au niveau cauchemar, comme demandé : 10 à 12 % plus vite que le pilote automatique
mené à la limite de la même voiture sans la triche d'adhérence (Bumblebee Ground 79 : 446,8 s contre
495,4 ; Howitzer K1 : 499,0 contre 570,2), avec des vitesses de passage hors de portée de la voiture du
joueur. « Niveau cauchemar c'est trop je pense. Mets-le en difficile plutôt » : depuis la 0.52.64 il
roule au niveau **difficile**, sans aucune triche — c'est la voiture du joueur menée à sa limite. Mêmes
circuits, au talent médian retenu (0,5) : 500,1 s pour la Bumblebee Ground 79 (495,4 au pilote
automatique à la limite), 524,6 pour la Breithüft Aero 62 (520,1), 571,3 pour la Howitzer K1 (570,2),
sans une sortie. Il montre la ligne et un rythme qu'on peut battre. Changer de niveau tient en une
ligne (`FANTOME.niveau`), et le banc en essaie un autre sans toucher au code (quatrième argument).

Les statistiques comptent l'entraînement comme un contre-la-montre (la table n'accepte que quatre
modes). Le pictogramme du menu est une plaque « L » d'apprenti (`art/interface/plaque-l.svg`, 0.52.68 ;
un plot de chantier avant) : « mettre une L plate qui montre le côté apprentissage ». Un dessin
vectoriel dans la palette des autres — encre, crème, rouge —, qui se remplace par une illustration du
même nom.

### Le guide : ce que le doigt doit faire (0.52.65)

> « Je ne comprends ni le sens de la couleur de la ligne, ni le sens des barres qui s'affichent.
> Explique. Mais surtout trouve mieux vis-à-vis de l'état de l'art. En gardant à l'esprit que c'est du
> slot racing dans l'esprit. » — Bruno

**Ce que faisait le premier guide.** Un ruban sur la ligne choisie, colorié selon la *vitesse de
référence de l'endroit* rapportée à la pointe de la voiture — vert au-dessus de 88 %, jaune de 62 à
88 %, rouge en dessous — et une barre en travers de la piste là où il fallait lever *à la vitesse du
moment* : blanche à plus de 25 m, jaune en dessous, rouge clignotante quand c'était trop tard. Deux
codes de couleur qui se recouvrent, l'un décrivant le circuit (et ne changeant jamais), l'autre le
joueur (et sautant d'un virage au suivant). Ni l'un ni l'autre ne disait quoi faire.

**L'état de l'art.** Les jeux de référence colorent l'ACTION, pas la vitesse, et la calculent sur le
joueur : la ligne de Forza passe au bleu quand il faut accélérer et au rouge quand il faut ralentir,
et son mode « freinage seul » ne peint que le rouge ; la « zone de freinage » de Gran Turismo 7 est
une zone rouge dont la taille suit la vitesse d'entrée, doublée d'un témoin au compteur qui rougit puis
clignote ; Forza Motorsport ajoute des signaux sonores (quand freiner, et combien). En slot, où il n'y a
pas de frein, tout se joue au doigt : on pose des repères au bord de la piste pour savoir où lever, et
d'autres pour savoir où remettre du courant.

**Le guide.** Le jeu se joue à un bouton : la seule question est « appuyer ou lâcher ». Trois signes
peints sur la ligne choisie, un seul sens chacun (`Renderer._drawGuide`) :

| signe | consigne | mot affiché |
|---|---|---|
| bande rouge pleine | lâche le bouton : la voiture freine seule | LÂCHE |
| tirets rouges | dose par petits appuis : on tient la vitesse dans le virage | DOSE |
| chevrons verts, à la sortie d'une zone | remets les gaz | GAZ |
| rien | plein gaz | GAZ |

Le rouge et le vert ne se distinguent pas que par la couleur (une bande, des tirets, des chevrons). Le
mot de la consigne s'affiche près de la commande — au-dessus de la vitesse — et sert de légende : on
voit le rouge arriver sous la voiture et le mot changer au même instant. Quand le joueur appuie dans le
rouge plein, la bande bat. La pause de l'entraînement en donne la légende.

**Comment c'est calculé** (`Race.guide`, js/race.js — de la logique pure, sans dessin). On part de la
vitesse réelle de la voiture et on fait rouler devant elle, par pas de 3 m sur 261 m, un pilote à un
bouton : il accélère tant que la cible le permet, lève quand il la dépasse, dose quand le virage prend
déjà l'adhérence ou que la cible demande moins que les pleins gaz. La cible est la vitesse de passage
de chaque station à 95 % de la limite (`GUIDE.marge` ; le fantôme roule à 96 %), repassée par le frein
du joueur, son réglage compris. Qui arrive moins vite voit la zone commencer plus tard ; qui arrive trop
vite la voit commencer sous ses roues. Les zones sont avancées de 200 ms de trajet (`GUIDE.reaction`),
pour que lever en voyant le rouge arriver sous le nez soit lever à temps. La grille est calée sur le
circuit, pas sur la voiture : les zones ne frémissent pas. Le mot, lui, se lit sur les 18 m devant et
tient un quart de seconde, sans quoi il clignoterait au rythme du dosage.

**La vitesse de passage** (`Race._limitesGuide`). C'est celle que vise l'IA, donc le fantôme : la
limite de la courbure de la ligne, à 95 % de l'adhérence — la règle même de `aiThrottle`. Le guide et le
fantôme disent la même chose : calculé pour la voiture du fantôme, le guide annonce par une zone rouge
47 de ses 50 freinages sur un tour de Stand de frites, et la zone commence en moyenne 14 m avant que le
fantôme lève (c'est l'avance de 200 ms pour réagir).

Deux corrections, à Stand de frites :

- *0.52.66 — la ligne droite.* « Ça demande de freiner dans la ligne droite après la première
  chicane. » Le premier calcul reprenait le profil de vitesse de l'IA tel quel, qui plafonne aussi la
  vitesse par ce que le moteur sait reprendre en sortant du virage. Ce n'est pas une limite, c'est une
  prévision, et l'IA ne s'en sert pas pour lever. Retirée : qui sort plus vite que prévu n'a rien à
  lever. Il reste un coup de pied levé au pli de la ligne au milieu de cette ligne droite, là où le
  fantôme lève aussi.
- *0.52.67 — le Raidillon.* « Le freinage est trop fort dans la chicane où on peut quasiment passer à
  fond. » C'est vrai : la ligne y ondule (rayons de 52 à 94 m, de quoi demander 100 à 130 km/h) et
  toutes les voitures y passent pied au plancher, la Howitzer K1 à 225-247 km/h avec 0,7 m de marge au
  bord. La 0.52.66 laissait donc le guide à fond dans les enchaînements de ce genre. Mais le fantôme,
  qui roule comme l'IA, y freine : « ça crée une incohérence entre ce que fait le fantôme et le guide.
  Remets les lignes de freinage comme ce que fait l'IA, tant pis. » C'est fait, sur tous les circuits.
  Le jour où l'IA apprendra à passer ces enchaînements à fond, le guide suivra : il n'y a qu'une règle.

**Tient-il ce qu'il dit ?** `node tools/guide-banc.js` fait rouler un pilote qui ne sait que lire la
consigne à l'endroit de sa voiture, avec un retard de réaction et sans geste de moins de 80 ms. Les
treize circuits, trois voitures (Bumblebee Ground 79, Breithüft Aero 62, Howitzer K1), deux tours
lancés chacun : aucune sortie, à 0, 150 comme à 300 ms de retard, et 2 à 4,5 % derrière le fantôme.
Le détail, et les réglages essayés puis écartés, sont dans `docs/guide/README.md`.

## Les menus de sélection (0.37.0)

Le menu principal utilise quatre cartes DOM illustrées : course rapide, contre-la-montre,
entraînement (depuis la 0.52.63 ; la hauteur des cartes suit celle de l'écran pour que « Réglages » et
le pilote restent visibles sans défiler) et multijoueur. Le nom de chaque mode reste visible. Les états repos, survol et focus partagent
la même géométrie ; une ouverture visuelle du fond remplace la superposition des anciens
bandeaux peints. Le clic lance immédiatement le mode. Les anciens dessins sont conservés
comme sources, mais ne servent plus de cibles interactives.

La préparation propose un aperçu voiture/circuit, deux sélecteurs illustrés, un groupe de
réglages, le freinage propre au couple voiture/circuit et une barre de départ persistante.
Sur PC, les sélecteurs sont côte à côte ; sur mobile, ils sont empilés. Les rails gardent leur
position après sélection. Les coches et `aria-pressed` complètent les couleurs.

La page de titre PC associe l'affiche originale à une composition typographique paysage.
La page de titre tactile garde son affiche. Les menus tactiles restent en colonne même en
orientation paysage, tandis que la course utilise tout l'écran.

[Analyse ergonomique, références et captures](docs/menus/README.md).
`tools/e2e-menu.js` vérifie les destinations, l'alignement, les sélections, les langues et le
maintien du défilement sur cinq formats. Les parcours PC et manette complètent ces vérifications.

## Quitter une course

Au clavier, Échap et P mettent en pause depuis toujours. Au doigt il n'y avait rien : une course
commencée ne se quittait plus. Le HUD est entièrement dessiné sur le canvas, donc le bouton l'est
aussi — il est posé par `_layoutHud` et testé au clic par `pauseHitAt`, exactement comme le curseur
de ligne.

Il se glisse entre les deux panneaux du haut, le seul endroit que rien n'occupe. Cet espace n'est
pas le même partout : 62 px sur un iPhone 13, 47 sur un SE, plus de 400 en paysage et sur un
écran d'ordinateur. Une taille posée en dur passerait donc sous le chrono sur les écrans étroits,
et sa taille suit la place — 46 px quand il y en a, 37 au plus serré. Les mesures des deux panneaux
ont remonté dans `_layoutHud` au passage : deux jeux de constantes qui doivent rester d'accord
finissent toujours par ne plus l'être.

Le temps au tour s'affiche maintenant sous le bouton et non plus à 12 % de la hauteur. En paysage
sur un téléphone, 12 % de 390 px tombait pile dessus.

**Le vrai risque n'est pas que le bouton manque, c'est qu'il accélère.** En course, tout appui qui
n'est pas le curseur de ligne est de l'accélérateur : un bouton mal branché mettrait en pause *et*
donnerait les gaz, qu'on retrouverait collés à la reprise. Le test se fait donc avant cette
branche, et sort sans rien inscrire dans `pointers`, si bien que le relâchement n'a rien à défaire.

### L'encoche, que rien ne voyait

Le bouton était bien là sur mobile, et pourtant il manquait. Le canvas est en
`position: fixed; inset: 0` avec `viewport-fit=cover` : il couvre l'écran **entier**, encoche et
barre d'accueil comprises. Les écrans en DOM respectent `env(safe-area-inset-*)` depuis toujours —
mais le HUD est dessiné, et un dessin ne connaît pas le CSS. Il posait donc ses quatorze pixels
depuis le bord *physique* de l'écran. En portrait sur un iPhone, le bouton pause allait de 14 à 60,
sous une barre d'état haute de 47 : aux trois quarts caché, et intouchable.

Le même écart valait pour le reste du HUD — le cadran d'accélérateur passait sous la barre
d'accueil, et en paysage les panneaux du haut passaient sous l'encoche. Tout le HUD se mesure
maintenant depuis le bord **sûr** : `_layoutHud` calcule un écart par côté, `14 + l'encoche`, et
tout le reste s'y réfère.

`env()` ne se lit pas depuis JavaScript : la valeur calculée d'une propriété personnalisée n'est
pas résolue, on récupérerait le texte `env(...)`. Le moteur de rendu passe donc par une sonde — un
élément qui porte ces quatre valeurs en marge intérieure, ce qui, lui, se résout en pixels — relue
à chaque mise en page, parce que tourner le téléphone déplace les encoches.

`tools/e2e-pause.js` vérifie les trois choses sur quatre formats — SE, iPhone 13, paysage, bureau :
que le bouton ne passe pas sous un panneau, qu'il met en pause, et qu'il laisse l'accélérateur
tranquille. **Aucun des quatre ne pouvait voir l'encoche** : l'émulation de Chromium résout `env()`
à zéro, et quatre formats qui passent ne disent rien d'un défaut qu'aucun d'eux ne reproduit. Un
cinquième cas force donc la sonde, et seulement elle, aux valeurs d'un iPhone 13 en portrait — 47
en haut, 34 en bas. Tout le reste du chemin est le vrai. Débrancher la lecture des encoches fait
réapparaître le symptôme mot pour mot : « bouton passé de y=14 à y=14 ».

Sa première version tapait puis mesurait, et **ne pouvait pas voir ce qu'elle prétendait
vérifier** : le relâchement avait déjà remis l'accélérateur à zéro, donc elle lisait « éteint »
même avec le bouton débranché. Elle garde maintenant l'appui pendant la mesure. Pour le tactile,
dont le chemin est différent, elle regarde en plus si le cadran d'accélérateur a sauté sous le
doigt — c'est la trace que laisserait un appui mal aiguillé, et elle, elle survit au relâchement.
Débrancher le bouton fait bien échouer l'essai, sur les quatre formats.

## Nombre de tours

En course rapide, la longueur se choisit : **Auto / 1 / 2 / 3 / 5 / 10** tours, à côté de la
difficulté. « Auto » garde la proposition du circuit, que `lapsFor` calcule pour tenir autour de
trois ou quatre minutes selon la vitesse de la catégorie.

Les courses de championnat gardent leur longueur : elle fait partie du championnat, pas des
réglages.

## Choisir sa voiture

Le menu de sélection montre une **illustration en trois quarts** ; treize des vingt-cinq voitures en
ont une, les douze ajoutées avec les catégories montrent encore leur vue de dessus.
La vue de dessus dit comment la voiture se pose sur la piste, ce qui est le sujet une fois en
course, mais on ne choisit pas une voiture par son toit : de face, on reconnaît la calandre,
l'aileron, la posture.

`python3 tools/pickcar.py <image> <id>` prépare ces illustrations. C'est un cousin de
`topcar.py`, à une différence près qui compte : **rien n'est tourné ni redressé**. Une vue de
dessus doit pointer vers la droite et son axe long se mesure ; une vue en trois quarts est cadrée
par le dessinateur, et la redresser ne ferait que la coucher de travers.

Ces illustrations portent en général une ombre douce au sol, qui n'est pas du fond : le
remplissage depuis le bord s'y arrête et il reste un halo gris autour des roues. `--peel` retire
les pixels du pourtour restés presque blancs, sur une épaisseur bornée pour qu'un reflet clair de
la carrosserie ne serve jamais de porte d'entrée vers l'intérieur.

### Une série se parcourt, elle ne s'empile pas

Les neuf voitures et les douze circuits étaient posés en grille. Sur un téléphone, chaque grille
fait un écran de haut : on choisissait en faisant défiler la page, donc en perdant de vue tout ce
qu'on ne choisissait pas. C'est l'inverse de ce que sert un écran de sélection — comparer.

Les deux sont maintenant des **rails** qui défilent de gauche à droite, une seule ligne chacun. La
carte suivante dépasse du bord : c'est elle qui dit que ça se pousse, et aucune autre marque n'est
nécessaire. Les deux flèches ne s'affichent qu'à la souris (`@media (hover: hover) and (pointer:
fine)`) : au doigt on pousse le rail, et deux boutons posés par-dessus les cartes mangeraient la
place des cartes sur un écran étroit.

**Le calage, qui est tout le problème.** Choisir une voiture repeint l'écran entier. Sans rien de
plus, taper la neuvième carte ramène le rail à la première : on se retrouve devant la M1 après
avoir choisi la CSL, avec la marque de sélection hors champ. Le réglage aurait marché et l'écran
aurait dit le contraire. `show()` relit donc le `scrollLeft` de chaque rail avant de remplacer le
HTML et le repose après, exactement comme il le fait déjà pour le défilement de la page. À la
**première** ouverture, où il n'y a rien à reposer, le rail se centre sur la carte déjà choisie
plutôt que de partir du début.

`scroll-snap-type: x proximity` et non `mandatory` : « mandatory » recale le rail sur une carte à
chaque arrêt, y compris quand on ne voulait que jeter un œil à la suivante, et le rail semble
alors résister au doigt.

### Les circuits perso quittent l'écran de sélection

La zone « Circuits perso » est retirée, comme le lien vers l'éditeur l'avait été avant elle. Elle
n'était plus alimentée par rien : l'atelier n'est plus accessible depuis le menu, si bien que la
liste était soit vide, soit le musée des essais d'un ancien réglage. Les tracés enregistrés ne
sont pas effacés — ils restent dans la base du navigateur, et `editor.html` y mène encore par son
adresse.

Le piège n'était pas la liste, c'était le **garde-fou**. Il acceptait un circuit perso comme
sélection valide ; retirer la liste sans y toucher aurait laissé un circuit perso sélectionné chez
qui en avait un, plus aucune carte n'aurait porté la marque, et la course serait partie sur un
tracé absent de l'écran. On retombe donc sur le premier circuit ouvert.

**Sauf celui qu'un lien nomme.** Le bouton « Essayer » de l'éditeur ouvre `index.html?track=…` et
pose directement l'identifiant dans l'écran de sélection. Écarter tous les circuits perso cassait
donc l'aller-retour éditeur → jeu, qui est le seul moyen de voir un tracé qu'on vient de dessiner :
la course partait sur Monza sans qu'un mot le dise, et `tools/e2e-editor.js` l'imprimait sans
broncher parce qu'il se contentait d'afficher le circuit sélectionné au lieu de l'exiger. Ce
circuit-là garde donc sa carte, ajoutée en fin de rail — pas de titre, pas de catalogue, seulement
celui qu'on a demandé — et l'essai refuse désormais tout autre nom que celui qu'il vient
d'enregistrer.

### Sous un circuit : son nom, puis son drapeau et sa longueur

La carte portait « drapeau + nom » sur la première ligne et « N tours · longueur » sous elle. Le
nombre de tours est parti : c'était la **proposition** du circuit, alors que la course se court sur
le nombre choisi juste en dessous, si bien qu'une carte pouvait annoncer « 4 tours » pendant que le
réglage disait 5. Le drapeau est descendu d'une ligne, auprès de la longueur : le nom tient seul en
tête, et tout ce qui le qualifie vit sur la ligne d'en dessous.

La longueur passe par une seule fonction, `longueur(tr)`, parce qu'elle n'est pas rangée au même
endroit selon l'origine du circuit : un circuit intégré la porte en clair dans `length`, un circuit
de l'éditeur la range sous `editor.lengthM` — le chiffre tapé par l'auteur, dont toute son échelle
découle. Lire seulement `length` aurait laissé la carte d'un tracé dessiné sans rien sous son nom.

### La page glissait de côté, et ce n'était pas nouveau

`overflow-y: auto` seul ne veut pas dire ce qu'on croit : dès qu'un axe passe à `auto`, l'autre ne
peut plus rester `visible` et devient `auto` lui aussi. Les écrans défilants étaient donc
scrollables **horizontalement** depuis toujours — 869 px de glissement mesurés sur un iPhone 13,
395 px sur un bureau. Inoffensif tant que rien ne débordait ; avec les rails, une inflexion du
pouce emportait la page entière de côté et laissait une bande vide à l'écran.

L'axe horizontal est fermé explicitement : c'est au rail de défiler, pas à l'écran. Les boîtes de
rail reçoivent aussi `min-width: 0`, sans quoi leur plancher de largeur, dans une colonne flexible,
se calerait sur la somme des cartes.

**L'essai balaie pour de vrai**, ailleurs que sur un rail. Lire la propriété CSS ne suffisait pas :
avec `overflow-x: hidden`, `scrollLeft` reste modifiable par programme, et une mesure qui se
contente de l'écrire puis de le relire retrouve sa valeur — elle aurait conclu que rien n'était
corrigé. C'est le geste qui doit rester sans effet, donc c'est le geste qu'on fait.

### Le palmarès : du chocolat au crâne (0.52.48)

La note de pilotage des voitures (les cinq pneus) est retirée : elle disait ce qu'une voiture coûte
à conduire, sans rien donner à faire. À la place, un but par circuit et par voiture : **finir
premier**, au plus haut niveau possible. Chaque niveau a son trophée — chocolat (facile), bronze
(normal), argent (difficile), or (extrême), crâne (cauchemar) — dessiné en SVG dans
`js/palmares.js`, lisible de 16 à 72 px sur tous les fonds.

- **Ce qui compte** : la course rapide seulement (ni contre-la-montre, ni multijoueur, ni
  championnat, ni séance de réglage), premier après pénalités, **trois tours au moins** (une
  course d'un tour se gagne au départ). Les aides sont permises : on ne compare personne.
- **On garde le meilleur** : gagner en normal après l'or laisse l'or.
- **Où on le voit** : sous la course rapide, à la place des records du contre-la-montre, une ligne
  par voiture de la catégorie avec son trophée sur ce circuit, rangées du crâne aux vierges ; sur
  l'écran des résultats, « Nouveau trophée : Or (Extrême) ! » en grand, ou une ligne qui dit qu'il
  était déjà gagné, ou qu'une victoire en moins de trois tours ne rapporte rien.
- **Où il vit** : dans la sauvegarde de l'appareil (`save.palmares`, `circuit|voiture` → 0 à 4).
  Connecté avec Google, il est fusionné avec celui du compte par `synchro_palmares`
  (`supabase/palmares.sql`) : un appel envoie ce que l'appareil a de mieux et rend tout le palmarès
  du compte, gagné ici ou ailleurs, au démarrage et à chaque nouveau trophée. Ce n'est pas un
  tableau mondial : chacun ne lit que le sien, d'où une fonction de la base bornée à `auth.uid()`
  plutôt qu'une fonction serveur. Recette et prod ont chacune leur palmarès (`canal`). Tant que la
  base n'a pas la fonction, l'écran dit que le palmarès reste sur l'appareil, et rien ne casse.
- **Le nuage, comme OneDrive** (0.52.50) : à côté du titre « Ton palmarès » et sous un trophée
  qu'on vient de gagner, un nuage dit où vit le palmarès — gris « Sur cet appareil » (pas connecté,
  avec le bouton Google), blanc avec deux flèches qui tournent « Enregistrement… », blanc
  « Enregistré sur ton compte », blanc marqué d'un « ! » rouge « Pas enregistré en ligne ». Sur
  l'écran des résultats il change tout seul quand l'envoi aboutit, sans repeindre l'écran.

`tools/e2e-palmares.js` vérifie les règles, une fin de course gagnée, les deux écrans et la
synchronisation contre un serveur simulé.

### Les records, une ligne par voiture

L'écran du contre-la-montre n'affichait qu'un chiffre : le meilleur tour du circuit, toutes
voitures confondues. C'est le moins utile des deux — il dit qu'on a déjà tourné vite ici, sans
dire avec quoi, donc sans rien donner à battre. Il y a maintenant **une ligne par voiture**,
vignette à gauche, nom, temps à droite à chasse fixe. Rangées par temps, les vierges à la fin :
un classement, pas un catalogue. La vignette parce qu'une liste de noms se lit, là où une liste de
voitures se reconnaît.

La sauvegarde écrit désormais **deux clés** pour un même tour : `circuit|catégorie` et
`circuit|catégorie|voiture`. La première reste, et c'est elle qui décide du « Nouveau record ! » :
un meilleur tour toutes voitures confondues. Sans cela, le premier tour bouclé avec chaque nouvelle
voiture aurait déclenché la bannière, y compris à dix secondes du meilleur temps du joueur — une
félicitation qui félicite tout le monde ne dit plus rien.

Les anciennes sauvegardes gardent leurs clés à deux morceaux. Rien n'est perdu, et rien n'est
inventé non plus : on ne sait pas avec quelle voiture ces tours ont été signés, donc on ne les
attribue à aucune, et la liste par voiture se remplit à partir des prochaines sorties.

**Une collision de noms, trouvée en mesurant.** Les lignes se sont d'abord appelées `.rec` — déjà
pris par la pastille « Nouveau record ! » de l'écran de fin. Mes règles, écrites plus bas dans la
feuille, passaient par-dessus les siennes : un bout de phrase en ligne devenait une grille pleine
largeur, avec un fond de carte et une colonne de 76 px pour une vignette qu'elle n'a pas. Deux
écrans éloignés, une classe commune, et rien pour le signaler. Les lignes s'appellent `.rline`, et
`tools/e2e-rails.js` vérifie que la pastille reste `display: inline` sans fond.

`tools/e2e-rails.js` couvre les trois changements sur téléphone et sur bureau : le circuit fantôme
rapatrié, le débordement réel des rails (si les cartes reviennent à la ligne, `scrollWidth` vaut
`clientWidth` et il n'y a plus rien à faire défiler — l'écran a l'air correct et le geste ne sert
à rien), le calage conservé après un choix fait à l'autre bout du rail, l'ordre et les vignettes
de la table des records, et l'écriture de la clé par voiture en fin de course.

### Les quatre cadrans

Sous chaque voiture, quatre jauges circulaires : **accélération**, **vitesse de pointe**,
**freinage**, **adhérence**.

Aucun de ces chiffres n'est une note attribuée à la main. Chacun s'obtient en appliquant au modèle
la loi que le jeu applique vraiment en course, dans `perfOf` :

| cadran | ce qu'il montre | d'où il sort |
|---|---|---|
| accélération | secondes de 0 à 100 km/h | intégration de `a(v) = accel · (1 − (v/vmax)^2,5)`, la formule de `car.js` |
| vitesse | km/h | `vmax`, tel quel |
| freinage | mètres de 100 km/h à l'arrêt | `v²/2a` avec la décélération de `car.js`, `1,5 + brake` |
| adhérence | g en virage à 180 km/h | `grip + appui × 2500`, appui aérodynamique compris — celui de la vraie voiture sur un vrai circuit, sans `APPUI_ECHELLE` |

L'intérêt de passer par les lois plutôt que par un second jeu de valeurs : retoucher un `mul` se
lit aussitôt sur les cadrans, et il n'y a jamais deux vérités à tenir d'accord.

**Les bornes sont absolues et hors d'atteinte**, dans `PERF_RANGE` :

```
a100  [5, 2.5]      5 s une routière rapide, 2,5 s hors d'atteinte
vmax  [150, 350]    km/h
b100  [30, 12]      30 m une routière, 12 m hors d'atteinte
gripG [1, 2.6]      1 g ce que tient une bonne routière, 2,6 g hors d'atteinte
```

**Aucune borne basse n'est zéro.** Une voiture de ce plateau ne roule pas à 40 km/h et ne tient pas
0,2 g : ce bas d'arc n'aurait servi qu'à écraser les écarts. Elles valent toutes ce que tient une
bonne routière — 5 s, 150 km/h, 30 m, 1 g.

Le premier chiffre est l'arc vide, le second l'arc plein : pour un temps et une distance ils sont
décroissants, puisque plus court vaut mieux, ce qui évite d'avoir à écrire ailleurs dans quel sens
lire. Aucune voiture du plateau ne remplit un cadran — la meilleure monte à 79 % — et c'est
voulu : un arc plein dirait « le maximum possible », ce qu'aucune voiture n'a à afficher. Une
voiture ajoutée plus tard peut se placer au-dessus des neuf actuelles sans qu'on retouche
l'échelle.

Le point à surveiller quand on touche à ces bornes : **elles ne règlent pas seulement l'étalement,
elles règlent aussi le niveau de remplissage moyen de chaque cadran**, et donc l'impression que
donne une carte. Des bornes dépareillées font paraître une même voiture excellente sur un cadran
et médiocre sur un autre, alors que c'est le choix des bornes qui parle et non la voiture — avec
`[8, 2]` sur l'accélération et `[1, 3]` sur l'adhérence, le plateau occupait 72 à 77 % du premier
arc contre 34 à 46 % du second, et chaque carte racontait « rapide au départ, molle en virage ».
Les quatre bornes actuelles partent toutes du même niveau de routière, d'où quatre cadrans
comparables :

| cadran | bornes | arc du plateau | étalement |
|---|---|---|---|
| accélération | `[5, 2.5]` | 53 → 66 % | 12 points |
| vitesse | `[150, 350]` | 45 → 64 % | 19 points |
| freinage | `[30, 12]` | 43 → 55 % | 12 points |
| adhérence | `[1, 2.6]` | 42 → 57 % | 15 points |

**L'arc suit le chiffre affiché, pas la valeur brute.** L'invariant tient en une phrase : deux
voitures qui montrent le même nombre montrent le même arc. Il se casse tout seul dès qu'on
arrondit le texte sans arrondir aussi la valeur qui pilote l'arc, et c'est exactement ce qui est
arrivé — la 787B s'arrête en 20,118 m et la CSL en 20,298 m, toutes deux affichées « 20 » au mètre
près, avec deux arcs différents ; le même écart séparait la Countach et la GT40 à « 1,69 » g. Le
cadran part donc de la valeur arrondie à ce qu'il écrit. Le freinage garde en plus une décimale :
au mètre près, neuf voitures ne prennent que trois valeurs distinctes et l'essentiel des écarts
disparaît de l'écran.

`NODE_PATH=$(npm root -g) node tools/e2e-gauges.js` relit les neuf cartes dans le navigateur et
tient les deux propriétés : aucune paire chiffre/arc incohérente, aucun cadran plein.

Deux détails qui coûtent une heure si on ne les sait pas. L'arc est tracé au `stroke-dasharray`,
dont la longueur passe par une **variable CSS et non par l'attribut du SVG** : une déclaration CSS
l'emporte toujours sur un attribut de présentation, et écrire la valeur dans la balise ne donne
qu'un anneau vide. Et les pictogrammes sont des **tracés, pas des émojis** : un émoji change de
dessin d'un téléphone à l'autre et arrive parfois en couleur par-dessus celle du cadran.

Sur la couleur, un arbitrage assumé. Quatre teintes dont un rouge et un vert ne se distinguent pas
toujours en vision des couleurs déficiente : l'écart mesuré tombe à 7 sur 100 en deutéranopie.
Les rendre conformes demanderait de les assombrir, ce qui dégrade l'écart au lieu de l'améliorer —
le jeu de couleurs sombres tombe à 2,7. On garde donc les teintes vives, et **aucune information
ne repose sur la couleur seule** : chaque cadran porte son pictogramme et son unité écrite, et les
quatre ne se comparent jamais entre eux — ce sont quatre mesures séparées, pas une série. Le
chiffre, lui, est en blanc et non de la couleur de l'arc : en petit corps gras sur une carte
sombre, une couleur saturée passerait sous le seuil de contraste.

Les voitures sans illustration gardent leur vue de dessus : les deux voies cohabitent le temps que
la série soit complète.

La boîte de la vignette est en 4/3 et le dessin y tient en `contain` : les illustrations ne sont
pas cadrées pareil d'une voiture à l'autre — la CSL arrive en 1,06 de rapport, la Corvette en 1,58
— et les forcer au même cadre les déformerait. Le prix est que la voiture n'occupe pas tout à fait
la même surface d'une carte à l'autre.

### La 935 remplace la 917 K, identifiant compris

Elle prend un identifiant NEUF, `935`, et pas celui de la voiture qu'elle remplace. L'identifiant
est la clé sous laquelle sont rangés les records — locaux comme mondiaux — et les planchers du
serveur. Le garder aurait fait hériter la 935 des temps signés avec un prototype douze cylindres :
des records qu'elle n'a pas faits, sur une voiture qui n'existe plus. Les anciennes lignes `917k`
restent dans la sauvegarde sans plus s'afficher ; rien n'est effacé, rien n'est attribué à tort.

Trois conséquences, toutes traitées, et dont deux ne se voient pas à l'écran.

**Les planchers du serveur**, à l'époque où il y en avait un par couple. Il n'y en avait aucun pour
`935`, et la fonction serveur refusait un couple qu'elle ne connaissait pas — volontairement, puisque
accepter par défaut ouvrait la porte à un identifiant inventé. Sans régénération, **tout temps en 935
aurait été rejeté**, sans que rien ne le signale. C'est l'une des raisons pour lesquelles le plancher
est devenu une constante : il reste une liste d'identifiants à tenir à jour, mais plus de mesure à
refaire, et une liste oubliée se voit à la lecture du fichier.

**Le classement de difficulté est RELATIF**, donc l'arrivée d'une voiture le déplace tout entier.
`tools/difficulte.js` place la 935 en tête (score 0,93, la plus dure du plateau), ce qui repousse la
Corvette et la 911 Turbo de cinq pneus à quatre. On applique la table mesurée en entier, pas la
seule ligne nouvelle : garder les anciennes valeurs à côté d'une mesure fraîche aurait mis l'écran
en désaccord avec elle.

**Le son.** La 917 K jouait le jeu de prises `bac_mono`. La 935 est un flat-6 turbo, donc la même
famille que la 930 d'à côté : elle passe sur `procar`, rupteur à 8000, avec l'étagement court
d'une silhouette de Groupe 5.

**Son illustration de menu** est passée par `tools/pickcar.py` comme les huit autres. La source
faisait 1536×1024 et 1,8 Mo ; les cartes du menu en affichent 420 de large. Posée telle quelle,
elle aurait coûté dix fois le poids des voitures voisines pour le même résultat à l'écran — sur
un téléphone en 4G, c'est l'écran de sélection qui attend. L'outil la ramène à 420×271 et 180 Ko,
dans la fourchette des autres (176 à 343 Ko), avec les mêmes 40 % de transparence.

### Plusieurs livrées par voiture, et le clic qui les fait tourner

Une livrée n'est pas une couleur ici. Les neuf voitures portent une illustration, et l'illustration
remplace le dessin vectoriel **et** la teinte : la palette `LIVERIES` ne se voit plus sur aucune
d'elles. Changer de livrée, c'est donc changer de fichier. La 3.0 CSL en a trois — Motorsport,
Castrol, Calder.

Deux voitures en ont trois : la 3.0 CSL (Motorsport, Castrol, Calder) et la F40 (Pilot, Rosso,
Crawford). Les livrées sont nommées d'après ce qui est écrit sur la voiture plutôt que d'après sa
couleur — « Pilot » et « Crawford » se lisent sur les flancs — parce que ces noms s'affichent tels
quels dans les deux langues du jeu et qu'un nom de couleur, lui, demanderait une traduction.

Un modèle déclare ses livrées dans `js/cars.js`, et **les chemins se déduisent de l'identifiant** :
`castrol` donne `sprites/top/csl_castrol.png` et `sprites/pick/csl_castrol.png`, un identifiant vide
garde les fichiers sans suffixe pour que la livrée d'origine n'ait pas à être renommée. Déduire
plutôt qu'écrire les six chemins à la main tient le fichier lisible, mais surtout ça empêche la
vignette du menu et la vue de dessus de désigner deux livrées différentes — un écart qui ne se
verrait qu'en comparant le menu et la piste.

Un modèle qui ne déclare rien reçoit **une** livrée bâtie sur ses propres fichiers. Tout le reste du
jeu lit donc la même liste, qu'un modèle en ait trois ou une : il n'y a nulle part un cas
particulier « ce modèle n'a pas de variantes », qui serait précisément celui qu'on oublie dans une
des cinq fonctions qui dessinent une voiture.

**Le premier appui choisit, les suivants font tourner.** Choisir une voiture ne doit pas repeindre
au passage celle qu'on vient de prendre ; une fois choisie, la carte devient le sélecteur de livrée.
Le repère `2/3 Castrol` n'apparaît que sur les modèles qui en ont plusieurs : une pastille « 1/1 »
sur huit cartes sur neuf promettrait un choix qui n'existe pas. Il est donc le mode d'emploi en même
temps que l'état — on ne devine pas qu'une carte déjà choisie se re-clique, mais on lit `2/3`.

Le choix est rangé **par voiture** (`save.livrees[modelId]`) : revenir à la CSL après un détour par
la 935 rend la Castrol. Il voyage aussi dans le salon en ligne, sinon chaque écran dessinerait la
voiture d'un autre dans la peinture qu'il a lui-même choisie. Et les pilotes de l'IA tirent la leur
au même générateur que leur nom et leur talent : sans ce tirage, trois CSL sur la grille portaient
la même peinture alors que le jeu en a trois — on aurait dessiné des variantes pour ne les voir
qu'une à la fois. Le tirage suit la graine, donc une manche de championnat rejouée présente la même
grille.

Une vignette manquante retombe sur celle d'origine, et le repli est posé **en attribut** et non
branché par script : un gestionnaire ajouté après coup arrive après le chargement, et si l'image a
déjà échoué l'événement est passé. Une illustration de dessus manquante retombe sur le dessin
vectoriel, sans retenir la barrière de chargement — un fichier absent ne viendra pas.

`tools/e2e-livree.js` ne vérifie pas que l'écran a changé d'aspect mais que **le bon fichier a été
servi** : il note chaque chemin demandé et chaque chemin réellement rendu. Il **demande au jeu** la
liste des voitures à plusieurs livrées au lieu de la porter en dur — un essai qui nomme la CSL ne
dirait rien de la F40 ajoutée le lendemain, et surtout il continuerait à passer. Il exige en retour
d'en trouver au moins une, et une à dessin unique : une liste vide traverserait toutes les boucles
sans rien contrôler. Chaque voiture fait un tour complet, qui doit revenir à la première — un cycle
qui s'arrête au dernier cran ne montre jamais qu'il reboucle. Les deux ne se valent
pas — un chemin mal formé est demandé comme un autre, et comme une vignette absente retombe
proprement sur la livrée d'origine, un essai qui regarderait la demande seule verrait tout au vert
devant un fichier introuvable. Vérifié en retirant un fichier : deux contrôles tombent. Et il
interroge le tirage de l'IA directement, parce que la course jouée ne comptait qu'une CSL : le
contrôle « elles ne portent pas toutes la même » y passait sans rien prouver.

### Cinq images brutes, neuf mégaoctets

Les six illustrations livrées — les deux CSL, la vue de dessus reprise de la CSL, la vignette de la
Corvette — arrivaient en rendu brut : 1627 à 1699 px de large, 1,6 à 2,1 Mo pièce, là où les cartes
du menu en affichent 420 et où les autres voitures tiennent entre 158 et 343 ko. Neuf mégaoctets que
le téléphone télécharge pour les réduire à l'affichage, sur l'écran de sélection puis sur la grille
de départ — c'est-à-dire exactement ce que la barrière de chargement fait attendre.

Elles étaient en revanche **déjà détourées**, alpha propre et cadrage voulu : refaire le travail de
`topcar.py` ou `pickcar.py` n'aurait pu que les abîmer — un remplissage de fond n'a rien à mordre
sur une image transparente, et redresser une vue en trois quarts la couche de travers. D'où
`tools/calibre.py`, qui ne fait que la dernière étape : rogner sur l'alpha, puis ramener à 420 px.
Un rendu brut porte souvent une marge vide, et réduire avec la marge donnerait une voiture plus
petite que les autres à largeur égale.

| | avant | après |
|---|---|---|
| six illustrations (CSL, Corvette) | 10,6 Mo | 839 ko |
| deux vignettes de F40 | 3,5 Mo | 289 ko |
| **en tout** | **14,1 Mo** | **1,1 Mo** |

L'original part dans `<dossier>-src`, parce qu'une réduction ne se remonte pas — et si une source du
même nom est déjà là, l'outil ne l'écrase pas et le DIT : un rendu remplacé par un autre laisserait
sinon l'ancienne source à côté de la nouvelle illustration, sous le bon nom, impossible à
distinguer de la bonne.

## Le son des voitures

Le moteur vient de [markeasting/engine-audio](https://github.com/markeasting/engine-audio), sous
licence MIT, porté en JavaScript dans `js/engine-audio.js`. La notice et le copyright de l'auteur
sont en tête du fichier, et la licence accompagne ses prises dans `sounds/engine-audio/LICENSE`.

Le principe. Le régime n'est plus déduit de la vitesse : c'est un **volant d'inertie** qu'on
intègre vingt fois par image. Un couple le pousse, un frein moteur le retient, un embrayage le
relie à une transmission, et les roues imposent leur vitesse à cette transmission. Le son sort de
là au lieu d'être plaqué dessus. Par-dessus, quatre boucles stationnaires — pied dedans en bas et
en haut, pied levé en bas et en haut — mélangées par deux fondus à puissance constante, l'un sur le
régime, l'autre sur l'accélérateur, chacune désaccordée de `(régime − son propre régime) × 0,2`
cent.

### Ce qui a été jeté, et pourquoi

Un oscillateur unique muni d'une `PeriodicWave` dont les coefficients étaient les ordres moteur,
filtré en échappement et en admission, plus un souffle, un clapot de ralenti modulé en anneau et un
sifflement de turbo ; puis, par-dessus, un lecteur granulaire qui se déplaçait dans une montée
enregistrée sans jamais la transposer.

Le raisonnement tenait, et il était vérifié : un quatre-temps allume cyl/2 fois par tour, donc une
octave sépare un six en ligne d'un V12 sans rien avoir à enregistrer, et les pics mesurés tombaient
à un demi pour cent de l'allumage attendu sur les neuf voitures. Le granulaire, lui, ne transposait
jamais — ce qui était le bon principe et reste vrai.

**Ce qui lui manquait n'était pas la justesse, c'était le répertoire.** Un régime déduit de la
vitesse par une règle de trois ne sait faire qu'une chose : monter et descendre. Pas de trou au
passage de rapport, pas de rebond contre le rupteur, pas de frein moteur qui retient, pas
d'embrayage qui patine au départ. Une montée enregistrée, si juste soit-elle, ne sait rien faire
d'autre que monter.

La contrepartie est assumée : **il y a de la transposition maintenant**, ce qu'on avait
explicitement écarté. Ce qui la rend tenable, c'est qu'elle est partielle — chaque prise ne
s'écarte que de trois ou quatre demi-tons du sien, là où une boucle unique étirée sur toute la
plage en demandait dix-neuf, et le reste du chemin est fait par le fondu vers la prise voisine.

### Trois écarts avec l'original

1. **`rpm` était faux d'un facteur π².** `(60 * omega) / 2 * Math.PI` se lit `((60·ω)/2)·π`, soit
   94,2·ω, là où des tours par minute valent 60·ω/(2π) = 9,55·ω. Chez l'auteur c'est sans
   conséquence : tout son réglage vit dans cette unité gonflée et reste cohérent avec lui-même.
   Chez nous les rupteurs sont réels et le HUD les affiche.
2. **Le passage de rapport ne passe plus par `setTimeout`**, qui ignore la pause du jeu et dépend
   de la charge de la machine. Il est daté sur l'horloge du jeu.
3. **L'accélérateur n'est plus écrasé à chaque sous-pas.** L'original le multiplie vingt fois par
   image, ce qui revient au bon résultat — mais seulement parce qu'il y a vingt sous-pas.

### Et trois ajouts, parce que son banc ne tire rien

Son démonstrateur est un banc d'essai : on y passe les rapports au clavier et rien ne relie le
moteur aux roues — l'inertie de charge y est même multipliée par zéro. Chez nous la vitesse de la
voiture est souveraine, elle sort de la physique du jeu, et le son doit la suivre.

- **Un embrayage.** Sans lui, à l'arrêt les roues tiennent le moteur à zéro et la voiture cale au
  départ d'une course.
- **Une raideur d'embrayage de 180 au lieu de 12.** À 12, sous couple constant, le moteur se
  stabilise `couple / (amortissement · inertie)` au-dessus des roues, soit près de 600 tr/min : un
  embrayage qui patine en permanence. Invisible sur un banc à vide, faux dès qu'un compte-tours
  affiche le régime.
- **Une hystérésis sur le choix du rapport**, sans quoi la boîte claque plusieurs fois par seconde
  autour de la vitesse de passage.

### Le pont se calcule, il ne se devine pas

Le rupteur ne peut rien contre une mauvaise démultiplication. Il coupe les gaz, mais en prise ce
sont les **roues** qui imposent le régime : si le dernier rapport donne 8210 tr/min à la vitesse
maximale d'une voiture qui coupe à 7000, elle y monte quand même et y reste.

C'est exactement ce qui est arrivé avec les rapports posés à la main — la 911 Turbo à 8210 pour un
rupteur à 7000, la GT40 à 6502 pour 6200, la Corvette à 6733 pour 6000. Trois voitures sur neuf, et
à l'oreille cela ne s'entend que comme « ça sonne trop haut », sans dire pourquoi.

Une vraie voiture est démultipliée pour que le dernier rapport atteigne le rupteur exactement à sa
vitesse maximale. `accordeBoite` calcule donc le pont au lieu de le deviner, ce qui est juste par
construction pour les neuf voitures et pour celles de l'atelier.

### Quelle voiture joue quel jeu de prises

`sounds/engine/voitures.json` fait l'aiguillage. Les trois jeux — procar, BAC Mono, 458 — sont
repris de `src/configurations.ts` sans y toucher : mêmes fichiers, mêmes régimes, mêmes volumes,
mêmes inerties et temps de passage.

| jeu | voitures |
|---|---|
| procar | M1 Procar, 911 Turbo, Countach LP500, GT40 Mk II, Corvette |
| BAC Mono | 787B |
| 458 | F40, 3.0 CSL |

Chaque voiture n'impose que trois choses par-dessus : son **rupteur**, son **ralenti** et sa
**boîte**. Le HUD affiche ce régime, et la boîte doit correspondre à la vitesse réelle de la
voiture. Une voiture absente du catalogue — celles de l'atelier — joue le jeu de la M1 avec son
propre rupteur : aucune voiture ne reste muette.

Un **niveau par jeu** a dû être ajouté. Les volumes de l'auteur décrivent l'équilibre entre ses
quatre boucles — 2,5 sur la voie haute du 458, 1,6 sur sa voie levée — et chez lui une sortie
maîtresse ramenait le tout. Chez nous ils arrivaient tels quels sur le compresseur et saturaient.
On ne touche pas à son équilibre, on ne descend que la sortie du jeu entier : 0,4 pour le 458.

### Boucler sans réencoder

`AudioBufferSourceNode` accepte `loopStart` et `loopEnd`, donc `tools/boucles.py` ne cherche que
deux instants et les range dans la configuration. Aucune prise n'est réencodée.

Cet outil s'est trompé deux fois sur la même question — un raccord de boucle s'entend-il ?

1. L'écart quadratique sur trente millisecondes rapporté au niveau de la prise. Il condamnait les
   six fichiers, de −1,7 à −13 dB. Il mesurait surtout le **bruit** — souffle, route, cylindres
   déphasés — qui ne coïncide jamais d'un tour à l'autre et ne s'entend pas pour autant.
2. La marche entre les deux échantillons du raccord, rapportée au RMS : 0,8 à 1,4, ce qui paraissait
   énorme. Mais le RMS est un niveau **moyen**, pas une vitesse ; il ne dit rien de ce qu'une forme
   d'onde a le droit de faire entre deux échantillons.

Rapportée à la plus grande pente que la prise contient **déjà**, la marche vaut 0,07 à 0,76. Le
raccord se perd dans ce que la prise fait de toute façon. Pas de machine à fondu pour un défaut
qu'on n'a pas su démontrer.

### Ce qui se mesure, et ce qui s'écoute

`tools/moteur-banc.js` mesure le volant sans une seule note : ralenti tenu, temps du ralenti au
rupteur, rupteur sans dépassement, régime à 0,1 % de ce que la boîte impose, une chute par passage,
frein moteur, aucun NaN sous secousses. Il a trouvé trois fautes, toutes de moi, toutes invisibles
à l'œil — dont un couplage aux roues qui avançait l'angle deux fois et faisait tourner la
transmission à 6,6 × 10³⁰¹ rad/s avant de tout passer en NaN.

`tools/e2e-moteur.js` mesure le moteur **dans le jeu** : que chaque voiture trouve un jeu de prises
et que chaque fichier cité existe, que les prises arrivent, que le régime monte au rupteur de la
voiture et non à celui du jeu, que le mélangeur bascule avec l'accélérateur, et que rien ne sature.
Il remplace `e2e-sample.js` et `e2e-audio.js`, qui mesuraient un moteur qui n'existe plus.

`moteur.html` est le banc d'écoute : un sélecteur de voiture, une vitesse, une pédale, et l'état du
mélangeur en direct — gain et désaccord par voie. Il ne sert à rien au joueur ; il sert à régler,
parce qu'aucun chiffre ne dit si un moteur sonne bien.

### Tenir soixante images par seconde sur un téléphone

Mesuré en bridant le processeur d'un facteur quatre, ce qui approche un téléphone de milieu de
gamme : le jeu tombait à **dix-sept images par seconde**. En désactivant le dessin, il remontait à
soixante — tout le coût est donc dans le rendu, et la physique, la caméra, les effets et le son
réunis ne pèsent pas deux millisecondes.

Deux choses en sont sorties.

**Le coût est exactement proportionnel au nombre de pixels** : 1,32 Mpx coûtent 57 ms, 0,33 Mpx en
coûtent 19. Le jeu est limité par le remplissage. La résolution s'adapte donc à ce que la machine
tient : on mesure la durée réelle des images, on descend d'un cran au-delà de 20 ms, on remonte en
dessous de 13. La marge entre les deux seuils évite l'accordéon, et une seconde de délai entre deux
changements évite de payer le redimensionnement plus souvent qu'il ne rapporte. Résultat : une
machine capable reste à pleine résolution et 60 im/s, et à quatre fois moins de processeur le jeu
descend à un pixel par point et tient **46 im/s** au lieu de 17.

**La piste était dessinée en entier à chaque image.** Un circuit fait plusieurs kilomètres, la
caméra en montre cinquante mètres, et le rasteriseur traitait tous les segments. Les tracés sont
désormais découpés en tronçons d'une soixantaine de mètres, chacun avec sa boîte englobante, et
seuls les tronçons en vue sont dessinés — de 11,4 ms à 5,7 ms. Deux détails qui comptent : les
tronçons se chevauchent d'un pas, sans quoi une ligne claire apparaît au raccord ; et le liséré
sombre de la piste est obtenu en traçant ses deux bords plutôt que le contour du ruban, faute de
quoi il apparaîtrait en travers de la route à chaque raccord.

`tools/perf.js` mesure tout cela, sur une course servie en HTTP et non en `file://` — sous
`file://` la rampe du moteur ne se charge pas, et un essai qui ne voit pas ce qu'on veut mesurer ne
mesure rien. Il ne regarde pas la moyenne mais la queue de la distribution : soixante images à
16 ms et une à 200 ms font encore 55 im/s de moyenne, et pourtant ça se voit.

**Les chiffres ci-dessus ne se comparent qu'entre eux.** Ils viennent d'une machine, un jour donné ;
la même mesure rejouée ailleurs donne 23 im/s à bridage égal, pour un code identique — vérifié en
rejouant le banc sur une version antérieure, qui rend le même chiffre. Un écart entre deux versions
ne veut donc rien dire s'il n'a pas été mesuré **dos à dos, dans la même session**.

### Le retrait de l'isométrique fait-il gagner des images par seconde ? Non

La question méritait d'être posée et il a fallu la mesurer plutôt que d'y répondre d'instinct. Trois
versions passées au banc dos à dos, processeur bridé quatre fois :

| | durée d'image médiane |
|---|---|
| avant le retrait (deux essais) | 36,1 et 36,3 ms |
| après le retrait (deux essais) | 36,0 et 37,8 ms |

**L'écart entre deux essais de la même version est plus grand que l'écart entre les versions.** C'est
attendu : le code retiré ne s'exécutait jamais en vue de dessus. On ne gagne pas ce qu'on ne dépensait
pas.

Ce qui change est ailleurs, et `tools/reseau.js` le mesure — les octets qu'une course télécharge, et
le temps que le joueur attend devant, à débit bridé comme sur un téléphone :

| | avant | après |
|---|---|---|
| téléchargé pour une course | 10 404 ko | **9 877 ko** |
| dont décor en trois quarts | 550 ko | — |
| barrière de chargement | 7,4 s | 6,5 s |
| du lancement au feu vert | 15,7 s | **15,7 s** |

Cinq pour cent de moins, et pourtant **le joueur attend exactement aussi longtemps**. La bande
passante libérée est reprise par ce qui bloquait déjà : les prises de moteur. La barrière raccourcit,
le total ne bouge pas.

**Où est vraiment le poids**, pour une course de dix voitures :

| | |
|---|---|
| prises de moteur d'UNE voiture | 5 870 ko (59 %) |
| affiche, fonds de carte, halle des stands | 2 476 ko |
| voitures vues de dessus | 1 013 ko |
| code et feuilles de style | 512 ko |

Les quatre prises du jeu `procar` sont des WAV bruts et pèsent à elles seules plus que tout le reste.
Et `art/Pitstop.png` fait 1 116 ko pour 1310 px de large, alors que la halle est dessinée entre 185 et
312 px sur un téléphone — mesuré, pas supposé.

### Six mégaoctets de moins, sans toucher à un son

Trois choses, dont aucune n'est un compromis sur la qualité.

**La halle des stands**, ramenée à 880 px — la taille maximale à laquelle elle est dessinée, mesurée
sur la caméra réelle : 185 à 312 px sur un téléphone, 389 à 858 px sur un écran de bureau au zoom le
plus serré. 1 116 → 463 ko. Le rapport de la halle (`PROF = LARGE * 287 / 880`) suit le fichier :
laissé à 429/1310, il aurait étiré le dessin de quelques pour cent sans que rien ne le signale.

**Les prises de moteur étaient en VIRGULE FLOTTANTE 32 bits.** Quatre octets par échantillon et par
canal, le format d'un atelier de montage — une dynamique de 1500 dB dont aucune n'est utilisée, les
pics mesurés tenant entre 0,17 et 0,87. En entier 16 bits c'est deux fois moins lourd pour 96 dB de
dynamique, et `tools/prises.py` mesure ce que la requantification coûte : **le bruit reste 75 à 89 dB
sous le signal**. 15,9 → 7,9 Mo sur l'ensemble des jeux de prises.

**Et pourquoi pas du MP3**, puisque la question s'est posée. Ces prises bouclent en permanence, bout
à bout, et un encodeur MP3 ajoute un délai au début et un remplissage à la fin : le raccord n'est
plus au bon échantillon, et un moteur à 6000 tours repasse par ce raccord plusieurs fois par seconde.
Le 16 bits ne touche à rien de tout cela — pas de codec, pas de délai, les boucles se raccordent au
même échantillon qu'avant. Si un jour il faut aller plus loin, c'est Opus qu'il faudra regarder, et
en mesurant la couture.

**Les cinq prises descendaient l'une après l'autre.** `EASampler.charge` attendait chaque fichier
avant de demander le suivant : cinq transferts en série pour le plus gros poste du jeu, le seul à ne
pas profiter du parallélisme que le navigateur offre gratuitement. À 1,5 Mbit/s, les derniers
n'arrivaient tout simplement jamais avant que la course ne parte sans eux — le banc ne voyait
descendre que 1 269 ko de son sur 2 958. Elles partent ensemble, et les voix ne sont branchées
qu'une fois tout arrivé : les brancher au fil de l'eau ferait entrer le moteur voix par voix, ce qui
s'entend bien plus qu'un démarrage un peu plus tard.

| à 4 Mbit/s, même banc | téléchargé | jusqu'au feu vert |
|---|---|---|
| avant le retrait de l'isométrique | 10 404 ko | 15,7 s |
| après le retrait | 9 877 ko | 15,7 s |
| **après la halle, le 16 bits et le parallèle** | **6 308 ko** | **13,9 s** |

**Le banc a menti une fois de plus, et toujours dans le sens qui arrange.** Son silence se mesurait
au nombre de requêtes parties : deux secondes sans nouvelle requête, et il comptait. Sur un lien lent
c'est faux — un fichier d'un mégaoctet met cinq secondes à descendre en 1,5 Mbit/s, pendant
lesquelles aucune requête nouvelle ne part. Il concluait au silence au milieu du téléchargement et
annonçait un jeu d'autant plus léger que le réseau est mauvais. Il suit maintenant les requêtes **en
cours**, pas seulement leur nombre.

### L'invité ne saute plus

Dans une course en ligne, l'hôte simule et publie l'état trente fois par seconde ; l'invité ne
simule rien, il rejoue. Entre deux instantanés il avance les voitures à leur vitesse, et cette
avance ne tombe jamais exactement juste — poser d'autorité la position reçue faisait sauter la
voiture trente fois par seconde.

Mesuré des deux côtés par `tools/e2e-duo.js`, en variation de variation de position d'une image à
l'autre : **0,173 m au 95ᵉ centile chez l'invité contre 0,003 m chez l'hôte**, cinquante-huit fois
pire. L'écart est maintenant gardé comme une dette d'affichage et remboursé en glissant, au lieu
d'être posé d'autorité. Au-delà de six mètres — un accrochage, un retour sur la piste — il n'y a
plus rien à lisser et la voiture est reposée d'un coup.

Ce qui crée cet écart n'est pas une erreur de trajectoire mais une **erreur d'horloge** : l'invité
avance les voitures du temps réellement écoulé chez lui, alors que l'instantané suivant rend compte
du temps écoulé chez l'hôte. Un instantané qui arrive dix millisecondes tard, à deux cent trente à
l'heure, ce sont soixante centimètres d'avance à reprendre — sans que personne ait mal conduit.

D'où la seule question qui compte : sur combien de temps l'étaler. La durée est mesurée, pas
choisie, deux écrans et dix voitures lancées à pleine vitesse : à 0,09 s l'invité accuse **0,18 m** de saut
d'une image à l'autre, à 0,18 s **0,07 m**, à 0,28 s **0,05 m** — pour un hôte à 0,003. Le prix est
le décalage d'affichage lui-même, qui passe de 0,57 à 0,71 m au 95ᵉ centile : deux millisecondes de
trajet de plus, et sans moyenne — l'avance tombe tantôt trop loin, tantôt trop court. L'essai relève
les deux, pour que le marché se voie au lieu de se deviner. On s'arrête à 0,28 s parce que le gain
suivant est mince et qu'une correction vraie mettrait d'autant plus longtemps à se résorber.

Et l'appui de l'invité part désormais tout de suite au lieu d'attendre le prochain envoi : jusqu'à
trente-trois millisecondes gagnées là où le joueur les sent le plus. Le reste du temps le rythme
ordinaire suffit, puisque répéter la même chose n'apprend rien à l'hôte.

`tools/e2e-duo.js` ouvre deux écrans et leur fait jouer une vraie course. Le transport réel passe
par un annuaire public WebRTC, qu'on ne peut ni exiger ni reproduire dans un essai : il lui
substitue un double sur `BroadcastChannel`, de même surface. Tout le jeu au-dessus du transport est
donc éprouvé — le salon, les étiquettes, le gel de la liste au départ, la simulation chez l'hôte et
la reprise chez l'invité.

### À qui profite un appui

Un symptôme rapporté — « quand un autre joueur appuie, toutes les voitures bougent sauf celle de
l'hôte » — décrit une commande mal aiguillée. `tools/e2e-duo.js` le vérifie directement : un seul
pilote appuie, et on relève ce que **chaque écran** voit bouger. Mesuré jusqu'à huit écrans, dans
les deux sens, seule la voiture de celui qui appuie avance — treize mètres contre zéro — et les huit
écrans s'accordent au décimètre près, chiffre pour chiffre.

Trois précautions, apprises en se trompant. La mesure attend la fin du **décompte** : pendant, la
course ne simule rien et tout le monde reste à zéro, ce qui ferait conclure à tort qu'aucune
commande ne passe. Elle attend l'**arrêt complet** entre deux essais : dans ce jeu relâcher veut
dire freiner, une voiture qui finit de ralentir parcourt encore quatre mètres, et on accuserait la
commande d'un autre pilote d'un simple reste d'élan. C'est exactement le faux positif qu'on a
d'abord obtenu.

Et elle ne relève les positions que **voitures arrêtées**, avant comme après. Les écrans sont
interrogés l'un après l'autre, et sous huit onglets chaque aller-retour coûte ses dizaines de
millisecondes : relever pendant que ça roule, c'est comparer des instants différents. À douze mètres
par seconde, le temps de faire le tour des huit écrans affichait jusqu'à **quatre mètres d'« écart
avec l'hôte »** là où les écrans étaient parfaitement d'accord. À l'arrêt, il n'y a plus d'instant à
choisir.

### La grille doit être la même sur tous les écrans

Un pilote dont le modèle est inconnu du poste recevait la voiture **du joueur local**. Le repli
dépendait donc de qui regardait : chaque écran voyait une grille différente, et celui qui regardait
voyait tous les autres rouler dans sa propre voiture. Le cas n'est pas théorique — une voiture
d'atelier que les autres n'ont pas, une présence encore incomplète au coup d'envoi — et il devient
d'autant plus probable qu'on est nombreux.

Le repli ne dépend plus que de la place sur la grille, donc il est le même partout.
`tools/e2e-duo.js` ouvre autant d'écrans qu'on veut, leur fait choisir des voitures différentes et
vérifie que **tous voient la même grille**, qu'aucune voiture ne se superpose, et que chacun a bien
sa livrée.

### L'hôte compose la grille, personne ne la recompose

Un second symptôme, à plus de deux : « les invités, lorsque l'un d'eux appuyait, voyaient toutes les
voitures avancer » — et l'hôte, lui, n'avait rien. Chaque écran composait sa propre liste de pilotes
au coup d'envoi, à partir de ce qu'il voyait à cet instant. Or un pair resté silencieux quelques
secondes est écarté : l'écran qui en rate un se retrouve avec une liste plus courte, donc un
décalage de toutes les places qui suivent.

Le décalage ne se voit pas tout de suite — la grille se construit, la course part. Mais l'instantané
de l'hôte est une suite de voitures dans **son** ordre, appliquée chez l'invité dans **le sien** :
chaque voiture reçoit l'état d'une autre, et un seul pilote qui appuie fait bouger tout l'écran. À
deux, l'ordre ne peut pas diverger, ce qui explique que rien ne se voyait à deux, et que l'hôte —
dont la liste est la référence — n'était jamais touché.

L'hôte compose donc la grille et la publie ; tout le monde l'adopte telle quelle. Publier les places
seules n'aurait pas suffi : un écran qui ne connaît pas encore un pilote garde bien sa place mais
lui donne un nom par défaut et une voiture de repli, et la grille diffère quand même. La grille
porte le **nom et le modèle** de chacun, et l'écran n'a plus rien à deviner. Elle ne part que de
l'hôte, reconnaissable à ce qu'il est le seul à publier les réglages — un invité qui la relaierait
pourrait en répandre une version périmée.

`tools/e2e-duo.js --perte` reproduit précisément le cas : au moment du coup d'envoi, un écran ne voit
pas l'un des pilotes. Avant, il partait avec une place de décalage ; maintenant les quatre écrans
affichent la même grille, nom et voiture compris, et un appui ne profite qu'à celui qui appuie.

Ce que la mesure à huit écrans apprend aussi : au-delà de quatre, c'est la machine qui lâche avant
la liaison. Le seuil de l'essai en tient compte, et de deux façons. Un plancher absolu d'un dixième
de mètre d'abord. Puis, relevé par ce que **l'irrégularité des images explique à elle seule** —
vitesse × écart de durée d'une image à l'autre : une image qui arrive en retard fait avancer la
voiture d'autant, sans qu'il y ait rien à reprocher à la liaison. À huit écrans sur la même machine,
l'invité mesure 1,16 m et ses seules images en expliquent 0,93 ; quand la machine respire, il
retombe à 0,05 m contre 0,01 de plancher.

Cette durée d'image se prend sur **l'horloge que rAF passe au jeu**, celle dont il se sert pour
avancer les voitures, et non sur `performance.now()` lu dans la fonction, qui y ajoute le retard
d'ordonnancement. La différence n'est pas académique : mesuré au mauvais endroit, le plancher
annonçait 0,30 m chez un hôte qui n'en faisait que 0,002.

Et une garde, apprise en se trompant une fois de plus : **une voiture immobile ne saute pas**. Les
essais d'appui laissent chaque voiture là où elle s'est arrêtée, et l'invité finissait le nez contre
la voiture immobile de la place précédente ; huit secondes de plein gaz contre un pare-chocs, et la
mesure annonçait un mouvement parfaitement lisse. L'essai vérifie donc que la voiture a bien roulé
avant de conclure quoi que ce soit — et il fait rouler tout le monde pendant la mesure, pour libérer
la piste.

## Quatre catégories

Trente-cinq voitures en quatre catégories, chacune avec son propre plateau :

| F1 | GT | GT3 | Proto |
| --- | --- | --- | --- |
| Tyrrell P34, Ferrari 312T, McLaren M23, Lotus 79, **Lotus 72**, **Brabham BT46B**, **Williams FW07**, **Ligier JS11**, **Renault RS10** | M1 Procar, 3.0 CSL, 911 Turbo, F40, Countach, Corvette, **250 GTO**, **Type E**, **240Z** | Porsche 911 GT3 R (991), Ferrari 488 GT3, Lamborghini Huracán GT3, Audi R8 LMS, Mercedes-AMG GT3, BMW M6 GT3, Bentley Continental GT3, Nissan GT-R Nismo GT3, McLaren 650S GT3, Aston Martin V12 Vantage GT3 | GT40 Mk II, 935, 787B, **Porsche 962** (Rothmans, Shell), **XJR-9** (Silk Cut), **330 P4** (rouge, jaune), **Ford P68** |

En gras, les douze voitures ajoutées avec les catégories historiques.

Les dix GT3 (0.53.0) ont chacune trois livrées inspirées de décorations emblématiques, dont la
Porsche Pink Pig rose à pointillés rouges. Les vues de course gardent leurs ailes complètes et
laissent dépasser les pneus arrière de quelques pixels seulement.
[Choix des livrées, planche et contrôles](docs/gt3/README.md).

### Ce que la catégorie décide

**Contre qui l'on court.** En course rapide, l'IA roule dans la catégorie de la voiture choisie :
une F1 part avec des F1, une GT avec des GT. C'est la **voiture** qui porte la catégorie, pas
l'écran : `Race` la déduit du modèle et non du `classId` qu'on lui passe, si bien qu'aucun écran
qui garderait une catégorie périmée ne peut envoyer une F1 contre un plateau de GT.

**Ce que montre le menu.** Un filtre au-dessus du rail des voitures — Toutes, F1, GT, GT3, Proto. Il
ne fait que restreindre le rail ; la catégorie, elle, suit la voiture choisie. Filtrer sur une
catégorie qui ne contient pas la voiture du moment y reprend la dernière voiture choisie dans
celle-ci, sans quoi la marque de sélection serait hors du rail et l'écran annoncerait au départ une
voiture qu'on ne voit nulle part. Sous « Toutes », chaque carte porte une étiquette de couleur :
c'est elle qui dit contre qui on va courir.

Un détail qui n'en était pas un : « déjà choisie », c'est la voiture **affichée** comme choisie.
Le second appui sur une carte fait tourner sa livrée ; avec le rail de toutes les catégories, une
F1 retenue la dernière fois qu'on courait en F1 n'est pas la voiture choisie quand on court en GT,
et un appui doit la choisir, pas repeindre une voiture qu'on n'a pas.

**En ligne, l'hôte peut réserver la table.** Une ligne « Catégorie » dans le salon, que seul l'hôte
change. Sur « Toutes », chacun prend la voiture qu'il veut. Sur une catégorie, chaque écran ne
montre plus que ses voitures ; celui dont la voiture en sort la voit changer d'elle-même pour la
dernière choisie dans la catégorie imposée, et repasse « pas prêt » — pour voir ce qu'on a changé
sous lui avant le départ plutôt que de le découvrir sur la grille. `canStart()` ferme l'instant où
une présence porte encore l'ancienne voiture.

L'IA d'une table en ligne roule dans la catégorie imposée, ou dans celle de l'hôte quand la table
est ouverte à toutes. Et elle est maintenant **la même sur tous les écrans** : chacun la tire avec
la graine du coup d'envoi, que tous reçoivent de l'hôte. Avant, chaque écran tirait ses modèles et
ses noms au hasard — invisible tant que tout le monde courait dans le même plateau et qu'un modèle
en valait un autre à l'œil, flagrant dès qu'une table ouverte mêle F1 et GT.

### Deux équilibres, qui ne sont pas le même

**Dans une catégorie, les voitures se valent au tour et diffèrent par le caractère.** C'est la règle
de la section suivante, qui n'a pas changé. **Entre catégories, l'écart est voulu** : une F1 ou un
prototype va plus vite qu'une GT, et c'est ce qu'on attend d'eux.

Les deux se règlent séparément. La `base` de chaque catégorie, dans `js/cars.js`, porte le rang ;
les `mul` de chaque voiture ne portent que son caractère, autour de 1. La largeur de route et le
cadrage sont les mêmes pour les trois : la largeur de route décide où passent les trois
trajectoires, et les panneaux de freinage, les lignes reprises à la main et les bancs des circuits
sont calés dessus — une catégorie qui la changerait roulerait sur un autre circuit que celui qu'on a
dessiné.

**Le rang.** Mesuré à l'autopilote sur sept circuits, temps moyen rapporté aux GT :

| | Monza | Spa | Suzuka | Zandvoort | Interlagos | Silverstone | Le Mans | moyenne |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| F1 | −7,7 % | −9,4 % | −8,8 % | −8,4 % | −9,1 % | −8,3 % | −7,5 % | **−8,5 %** |
| Proto | −5,9 % | −6,4 % | −6,0 % | −5,8 % | −7,0 % | −5,8 % | −5,7 % | **−6,1 %** |

Les F1 gagnent au freinage et en virage, les prototypes en ligne droite : l'écart entre les deux se
resserre sur les circuits rapides — Monza, Le Mans — et s'ouvre sur les sinueux.

**L'équilibre interne initial (0.30.1).** Écart de chaque voiture à la moyenne de sa catégorie, sur les mêmes sept
circuits : toutes tiennent dans **0,6 %** en F1, **0,2 %** en GT et **0,6 %** en Proto. C'est en moyenne ;
circuit par circuit, chacune a ses terrains, et c'est ce qui fait un choix plutôt qu'un classement —
la Ferrari 312T gagne un point à Monza et au Mans et en perd presque deux à Interlagos, la Brabham
et la Tyrrell se plaisent dans le sinueux de Zandvoort et d'Interlagos, et la 250 GTO comme la Type
E, sans appui mais avec de l'adhérence, y sont plus à l'aise qu'à Monza, où la F40 et ses 368 km/h
reprennent l'avantage.

| F1 | pointe | 0-100 | 100-0 | g à 180 | caractère |
| --- | --- | --- | --- | --- | --- | --- |
| Tyrrell P34 | 290 km/h | 3,12 s | 18,0 m | 2,33 | six roues : freinage et adhérence mécanique, peu de pointe |
| Ferrari 312T | 310 | 2,93 | 19,2 | 2,45 | le flat-12 : la pointe et les reprises, un arrière à doser |
| McLaren M23 | 300 | 3,02 | 19,2 | 2,49 | le compromis |
| Lotus 79 | 295 | 3,21 | 19,2 | 2,90 | l'effet de sol : l'appui prend l'avantage avec la vitesse |
| Lotus 72 | 295 | 2,88 | 18,7 | 2,21 | légère et vive, peu d'appui |
| Brabham BT46B | 292 | 3,21 | 19,2 | 2,21 | le ventilateur : forte accroche lente et arrière stable |
| Williams FW07 | 300 | 3,05 | 18,8 | 2,80 | effet de sol et motricité |
| Ligier JS11 | 298 | 3,14 | 17,9 | 2,70 | effet de sol, le meilleur freinage |
| Renault RS10 | 315 | 3,55 | 19,6 | 2,59 | départ doux, poussée progressive et reprises fortes à vitesse élevée |

La version 0.30.3 affine les caractères de la Brabham et de la Renault.
[Réglages, chronos avant/après et validation du dosage](docs/caracteres-f1/README.md).

| GT | pointe | 0-100 | 100-0 | g à 180 | caractère |
| --- | --- | --- | --- | --- | --- |
| M1 Procar | 310 km/h | 3,33 s | 20,3 m | 1,71 | équilibrée et saine |
| F40 | 368 | 3,14 | 20,9 | 1,86 | turbo et appui |
| Countach | 300 | 3,22 | 21,9 | 1,71 | le V12 : les reprises, et un freinage long |
| 911 Turbo | 295 | 3,25 | 20,9 | 1,79 | l'arrière qui pousse |
| Corvette | 346 | 3,32 | 21,9 | 1,76 | le couple, et la glisse |
| 3.0 CSL | 270 | 3,49 | 20,3 | 1,86 | la voiture de virages |
| 250 GTO | 282 | 3,66 | 21,9 | 1,59 | la douceur, presque pas d'appui |
| Type E | 270 | 3,75 | 22,3 | 1,62 | le capot le plus long, peu de frein ni d'appui |
| 240Z | 251 | 3,51 | 19,9 | 1,69 | légère, freine fort, peu de pointe |

| Proto | pointe | 0-100 | 100-0 | g à 180 | caractère |
| --- | --- | --- | --- | --- | --- |
| GT40 Mk II | 338 km/h | 3,06 s | 20,6 m | 2,13 | le gros V8 : reprises, peu d'appui |
| 935 | 366 | 3,27 | 21,0 | 2,28 | la silhouette du Groupe 5, la queue dehors |
| 787B | 350 | 3,15 | 19,1 | 2,38 | appui et freinage |
| Porsche 962 | 350 | 3,27 | 19,6 | 2,36 | la référence du Groupe C, stable |
| XJR-9 | 386 | 3,40 | 20,8 | 2,34 | la pointe des Hunaudières, lourde |
| 330 P4 | 320 | 3,13 | 19,3 | 2,04 | légère et vive, peu d'appui |
| Ford P68 | 349 | 3,31 | 20,6 | 2,06 | la plus profilée, et un arrière nerveux |

**Comment c'est réglé.** Chaque voiture a sa vraie vitesse de pointe (voir ci-dessous), puis un
caractère — accélération, freinage, appui, glisse — choisi à la main. Le rythme se règle ensuite sur **une seule** valeur,
l'adhérence mécanique, en boucle contre l'autopilote : c'est le levier qui agit partout, et le seul
qui ne fausse pas le caractère. Deux constats de mesure ont décidé de ce choix. Ajouter de
l'accélération **ralentit** les voitures qui glissent — +4 % de puissance coûte 2,8 % au tour à la
911 Turbo, la motricité sature —, donc on ne paie pas un déficit de rythme en puissance. Et
l'adhérence vaut deux fois plus pour une voiture qui glisse que pour une voiture saine (−3 % au tour
pour +4 % contre −1,3 %) : elle compense aussi ce qu'elle perd en travers.

`node tools/plateau-banc.js` mesure tout cela. Sans option il résout le tour idéal sur les treize
circuits, en quelques secondes ; avec `--sim` il fait rouler l'autopilote, une minute pour le
plateau entier sur quatre cœurs. `--patch='{"962":{"grip":1.01}}'` essaie un réglage sans toucher à
`js/cars.js`, `--patch='{"@proto":{"vmax":80}}'` une base de catégorie. Il garde le meilleur tour
**brut** : à Monaco l'autopilote pose une roue dehors à chaque tour avec toutes les voitures, le
meilleur tour propre y vaut « aucun », et `tools/models.js` comptait alors 999 secondes qu'il
moyennait avec les autres circuits — 275 s de tour moyen, et un classement qui ne disait plus rien.
Les mesures de cette version sont dans [`docs/categories/`](docs/categories/).

Les pneus de difficulté se lisent maintenant sur **une seule échelle pour les trois catégories**,
pour qu'une F1 à trois pneus soit aussi exigeante qu'une GT à trois, y compris dans le rail
« Toutes ». Ils sortent du même banc : `--sim` mesure aussi la **dérive** que chaque voiture atteint
en roulant proprement (95ᵉ centile) et le **prix du caractère** (tour de l'autopilote rapporté au
tour idéal), les range sur le plateau entier et en tire de zéro à cinq pneus. Les F1 à effet de sol
sont les plus dociles, collées par leur appui ; la 911 Turbo et la Corvette restent les plus
exigeantes, à sept degrés de dérive là où les F1 à effet de sol tiennent sous quatre.

`tools/difficulte.js`, qui faisait ce travail, ne le fait plus — et ce n'est pas ce changement qui
l'a cassé : sur la version d'avant les catégories, son coup de lacet n'est déjà encaissé par presque
aucune voiture (0,00 rad/s) et sa dérive sature à 34° pour la moitié du plateau. Ses pneus ne
correspondaient d'ailleurs plus à ceux de `js/cars.js`. Il est laissé tel quel.

### Les vraies vitesses de pointe

Chaque voiture reçoit une **pointe historique indicative selon configuration** : 386 km/h pour la XJR-9 aux
Hunaudières en 1988, 368 pour la F40 LM, 366 pour la 935 « Moby Dick », 251 pour la 240Z de BRE.
La `vmax` de base de chaque catégorie est celle de sa voiture la plus rapide, et le `mul.vmax` de
chaque voiture le rapport de sa pointe à celle-là. Les neuf F1 restent des estimations, comme
le précise le fichier de sources. `node tools/fiches.js` met le jeu et les fiches côte à côte ; il
vérifie leur cohérence interne, sans revalider les sources externes.

C'est le désaccord que la section [Et rien ne les comparait aux vraies voitures](#et-rien-ne-les-comparait-aux-vraies-voitures)
laissait ouvert — « donner à chacune sa vraie pointe, c'est renoncer au plateau équilibré » — et il
se dénoue pour deux raisons. Les catégories d'abord : une 240Z ne court plus contre une 787B. Et
surtout, les pointes théoriques restent rarement atteintes sur ces circuits raccourcis. Le banc
initial sur sept circuits atteint 291 km/h avec la XJR-9 à Monza ; le contrôle indépendant atteint
**328,6 km/h au Castellet**. Les 290 km/h ne sont donc pas une limite du jeu.
La pointe agit aussi sur les reprises à haute vitesse — la poussée retombe en `1 − (v/vmax)^2,5`,
donc une voiture taillée pour 386 tire encore fort à 250 — bien plus que sur le chiffre au
compteur. Mesuré : avec les vraies pointes et avant toute retouche, chaque voiture restait à moins
de 0,7 % de sa catégorie. Le réglage d'adhérence a repris ce qui restait ; au bout du compte, avec
117 km/h de pointe en moins, la 240Z ne rend que 1,7 % à la F40 à Monza, et la lui reprend à
Zandvoort.

| | pointe en jeu | atteinte à Monza | atteinte au Mans |
| --- | --- | --- | --- |
| XJR-9 | 386 km/h | 291 | 264 |
| F40 | 368 | 285 | 262 |
| Renault RS10 | 315 | 275 | 256 |
| 240Z | 251 | 237 | 227 |

**Ce qui est sûr et ce qui ne l'est pas.** `tools/fiches.json` porte, pour chaque voiture, sa source
et ce qu'elle vaut : *constructeur* (BMW pour la M1 Procar, Porsche pour la 935 et la 962, Ferrari
pour la 250 GTO), *mesure* (une vitesse relevée en course et rapportée par la presse : la XJR-9, la
Corvette Greenwood, la GT40), *secondaire* (un site spécialisé) ou *estimation*. Les F1 sont toutes
des estimations : aucune pointe n'a pu être trouvée voiture par voiture pour ces années-là. Elles
partent de l'ordre de grandeur des DFV, au-delà de 300 km/h selon le circuit, et de l'écart de 10 à
15 km/h que la Renault turbo prenait aux autres au piège de Monza (Autosport). La 787B garde les
350 km/h que Bruno avait relevés, Mazda ne publiant que sa moyenne de course.

**Ce qui se règle sur la vitesse a dû suivre.** Le recul de la caméra et les couleurs du guide de
freinage se lisent en fraction de la vitesse de pointe. Rapportés à 386 km/h qu'on n'atteint
jamais, la caméra ne reculait plus jamais tout à fait et le guide ne passait jamais au vert. Ils se
règlent maintenant sur `vitesseEcran` : la pointe de la voiture, plafonnée au repère d'affichage de
290 km/h. Ce repère ne limite pas sa vitesse physique. Une voiture plus lente garde sa
propre pointe. Un plafond par circuit aurait aussi marché, mais il aurait reculé la caméra à Monaco
bien plus qu'avant, et ce n'était pas le sujet. Les cadrans du menu vont désormais jusqu'à
400 km/h, et la longueur de course proposée ne se déduit plus de la `vmax` de base, qui ne dit plus
rien du rythme.

### Les dessins des nouvelles voitures

Les douze nouvelles voitures ont maintenant des illustrations générées dans le style du plateau :
une vue de dessus pour la course et une vue en trois quarts pour la sélection. Chaque nouvelle GT
et chaque nouveau prototype propose trois livrées aux couleurs distinctes, historiques ou inspirées
de décorations historiques. Les cinq nouvelles F1 gardent chacune leur livrée d'époque.
Les F1 et les trois peintures de la XJR‑9 sont élargies transversalement par transformation des
dessins existants : +10 % pour la Lotus 79 et la Jaguar, +25 % pour les autres F1, pour le style plus
trapu demandé par Bruno. Les sources
avant transformation et les planches avant/après sont conservées dans le dossier de revue.

Les variantes sont générées sur les sprites de base en noir et blanc. Le contrôle porte sur les
dimensions, le rectangle occupé et le recouvrement des silhouettes, séparément en course et au menu.
[Aperçus, références et mesures](docs/nouvelles-voitures/README.md). Les anciennes esquisses SVG dans
`art-src/voitures/` restent disponibles ; `tools/dessins-voitures.js` conserve les PNG illustrés
existants, sauf demande explicite `--force-vector`.

La Datsun est la **240Z** : il n'a jamais existé de « 250Z », et la 240Z est celle qui a couru, en
particulier sous les couleurs de BRE.

### Ce qui suit les voitures dans la sauvegarde

Tout était rangé sous `gt`. Les F1 et les prototypes changent de catégorie et emportent leurs
records — `circuit|gt|tyrrellp34` devient `circuit|f1|tyrrellp34` —, et la voiture choisie suit la
sienne : le joueur retrouve au menu celle qu'il avait laissée, même si c'est maintenant une F1. Le
record de catégorie à deux morceaux est recalculé, puisque sous `gt` il pouvait porter un tour de
F1 qu'aucune GT ne battrait plus. Un circuit qui n'a qu'un ancien record sans voiture connue le
garde : on ne sait pas qui l'a signé. Une fois, au premier chargement, comme les autres reprises —
`tools/e2e-categories.js` vérifie qu'elle ne se rejoue pas.

**Les temps déjà posés l'ont été avec les anciens réglages.** Ils restent, rien n'est effacé ; mais
une F1 ou un prototype va maintenant plus vite qu'avant, et un ancien record de GT peut être plus
facile ou plus dur à battre qu'il ne l'était. Remettre les temps à zéro est un choix qui reste à
faire, comme il l'a été quand les circuits ont changé de forme.

**Le serveur des records** connaît les vingt-cinq voitures et les treize circuits
(`supabase/functions/record/index.ts`, déployée). Il lui manquait plus que les nouvelles voitures :
les quatre F1 de la version précédente et Paul Ricard n'y étaient pas, et leurs tours étaient
refusés comme « inconnus » pendant que l'écran des records affichait des tirets. La base, elle, n'a
aucune liste : c'est la fonction qui filtre. Ses listes sont recopiées à la main, faute de pouvoir
importer `js/cars.js` dans une fonction Deno, et c'est ainsi qu'elles avaient dérivé sans un bruit ;
`node tools/serveur-listes.js` les compare maintenant à celles du jeu, dans les deux sens. Le tour le
plus rapide du plateau, une Lotus 72 au tour idéal de Red Bull Ring, fait 68 s : le plancher de
trente secondes n'est pas en cause.

**Et les tours déjà refusés repartent.** Le jeu ne renvoie pas à chaque ouverture un tour que le
serveur a refusé comme « inconnu » — c'est voulu, sinon il le reproposerait indéfiniment. Mais il le
rangeait avec les tours réellement envoyés, pour de bon : corriger le serveur n'aurait rien changé
pour les tours déjà posés en F1 ou à Paul Ricard. Ces refus sont maintenant rangés à part et datés
de `LISTES_SERVEUR` (`js/mondial.js`), **à relever chaque fois qu'on ajoute une voiture ou un circuit
au serveur** : ils repartent alors d'eux-mêmes au prochain rattrapage. Les anciens refus, mêlés aux
envois, en sont retirés une fois : tout couple hors des listes d'avant n'a jamais pu être accepté.
`tools/e2e-mondial.js` le vérifie.

`node tools/e2e-categories.js` vérifie le tout de bout en bout : le filtre et ses vingt-cinq cartes,
la grille de l'IA, la reprise d'une ancienne sauvegarde, et une table en ligne que l'hôte réserve aux
prototypes — la voiture de l'invité qui change, le départ qui attend, et la même grille, IA comprise,
sur les deux écrans.

## L'équilibre entre les voitures

*Cette section date du plateau unique ; l'équilibre par catégorie est décrit dans
[Quatre catégories](#quatre-catégories), et `tools/plateau-banc.js` y remplace `tools/models.js`.*

Une différence de caractère est un choix offert au joueur ; cinq secondes au tour n'en est pas un,
c'est un piège. `node tools/models.js [catégorie]` met chaque voiture seule en piste sur cinq
circuits et donne deux colonnes à lire ensemble : le **tour idéal**, ce que la voiture vaut sur le
papier une fois le profil de vitesse résolu, et le **tour réel**, ce qu'un pilote en tire. L'écart
entre les deux est le prix du caractère.

La Corvette est arrivée à **7,1 %** du rythme quand les six voitures d'alors tenaient dans quatre —
adhérence et appui coupés trop fort. Réglée, elle rentre dans le peloton, et surtout son tour
*idéal* est désormais meilleur que celui de la 911 Turbo : elle est rapide sur le papier et perd
son avance en pilotage, là où les autres ne cèdent que trois à quatre pour cent. C'est sa glisse
qu'elle paie, et c'est autre chose qu'être lente. Les neuf tiennent aujourd'hui dans **3,9 %**.

Le même outil sert à vérifier qu'un caractère annoncé existe vraiment. La 3.0 CSL est censée être
une voiture de virages : son écart à la 917 K — depuis remplacée par la 935 — allait de **0,4 % à Zandvoort** et 0,6 % à Monaco, sinueux,
à **2,3 % à Monza**, rapide. Ce n'est donc pas une affirmation de présentation, c'est dans les
chiffres.

Rien ne comparait les modèles entre eux jusque-là, ce qui explique qu'une voiture bancale ait pu
être livrée sans qu'on la voie.

### Et rien ne les comparait aux vraies voitures

Les multiplicateurs de `js/cars.js` ont été réglés pour l'équilibre entre voitures. Personne n'avait
confronté le résultat à la voiture réelle, et ça se voit : la Mazda 787B plafonne à **257 km/h** dans
le jeu, soit **0,73 fois** les 350 km/h de sa fiche, et elle n'est que **sixième des neuf** en vitesse
de pointe — derrière une Countach et une Corvette. `node tools/fiches.js` met les deux colonnes côte
à côte.

**Ce n'est pas qu'une étiquette.** Mesuré : sur le plus long tracé du jeu, chaque voiture atteint
**98 à 99 %** de sa vitesse déclarée. `vmax` est donc une contrainte qui mord à chaque tour, et la
corriger change la course, pas seulement la fiche.

**Et c'est là que les deux objectifs se heurtent.** Tout en haut de cette section : « une différence
de caractère est un choix offert au joueur ; cinq secondes au tour n'en est pas un, c'est un piège ».
Les neuf voitures tiennent dans 3,9 % au tour parce qu'on l'a voulu. Leurs vitesses de pointe
s'étalent sur 12,6 % quand la réalité en demande bien davantage — un prototype du Mans contre une
berline de tourisme des années soixante-dix. Donner à chacune sa vraie pointe, c'est renoncer au
plateau équilibré ; garder le plateau, c'est afficher des chiffres qui ne sont pas ceux des voitures.
C'est un choix de jeu, pas un réglage, et il appartient à Bruno. *Il l'a fait avec les catégories :
voir [Les vraies vitesses de pointe](#les-vraies-vitesses-de-pointe).*

**Une valeur sans source n'est pas une valeur.** `tools/fiches.json` porte, pour chaque voiture, le
chiffre, sa source et la configuration à laquelle il correspond — un prototype du Mans a une boîte
courte et une longue, et sa pointe n'est pas la même. Ce qui n'est pas rempli s'affiche comme non
vérifié plutôt que de se fondre dans le tableau. Au moment d'écrire, une seule ligne sur neuf est
renseignée : Wikimedia limite le débit depuis cette machine, et inventer les huit autres de mémoire
pour les présenter comme vérifiées serait exactement le contraire du travail demandé. *Elles le sont
toutes les vingt-cinq aujourd'hui, avec la fiabilité de chaque source.*

## Les cinq difficultés

Elles tenaient entre 0,78 et 0,90 de la vitesse de passage que l'adhérence autorise, ce qui mettait
à peine **sept pour cent** de rythme de course entre le réglage le plus facile et le plus dur. Un
joueur ne pouvait pas sentir la différence — et c'est la seule chose à quoi sert un réglage de
difficulté. Elles vont maintenant de 0,70 à 0,93, et de douze pour cent.

Mesuré avec `tools/diff.js` sur le **rythme de course** (temps total ÷ tours, fautes comprises) et
non sur le meilleur tour, en GT, sur les douze circuits :

| | avant | après | sorties de piste, après |
| --- | --- | --- | --- |
| Facile | 89,5 s | **93,4 s** | 0,1 |
| Moyen | 85,9 s | **86,8 s** | 2,3 |
| Difficile | 83,4 s | **82,1 s** | 10,3 |
| écart facile → difficile | 6,9 % | **12,1 %** | |

Le niveau difficile fait plus de fautes qu'avant, et c'est le marché : un peloton qui roule aussi
près de la limite dans le trafic pose une roue dans l'herbe. Il tourne tout de même cinq secondes
plus vite que le niveau moyen, donc les fautes sont payées plusieurs fois — et ce sont elles qui
donnent au joueur un moyen de passer.

L'élastique (qui freine une IA très détachée et aide un retardataire) n'a presque aucune part dans
tout cela : en le retirant, l'écart passait de 6,7 à 7,3 %. Six dixièmes de point. C'est une piste
qu'il valait mieux mesurer que suivre.

### Extrême : l'IA triche, et il n'y avait pas d'autre moyen

Les trois premiers niveaux ne règlent qu'une chose : à quelle fraction de **sa** limite l'IA
conduit. Difficile est déjà à 0,99, et le plafond est à 0,98 — le levier est au bout de sa course.
Monter la marge plus haut ne donne pas un tour plus rapide, cela donne une sortie de piste, parce
qu'au-dessus de 1 on demande une courbe que la voiture ne peut pas prendre.

Le seul levier restant est la limite elle-même. `grip` multiplie l'adhérence **mécanique** des
voitures de l'IA, et d'elles seules — la voiture du joueur n'est jamais touchée. L'appui (`df`) n'y
touche pas non plus : l'appui ne servirait qu'en courbe rapide, l'adhérence sert partout.

**Deux idées fausses, corrigées par la mesure.**

La première : qu'il suffirait d'en donner. Balayé de ×1,08 à ×1,32, le résultat va à l'envers de
l'intuition — plus d'adhérence rend le peloton plus rapide **et plus propre**.

| adhérence | rythme vs difficile | sorties par course |
| --- | --- | --- |
| ×1,08 | −1,8 % | 3,8 |
| ×1,16 | −4,1 % | 3,3 |
| ×1,24 | −5,3 % | 1,5 |
| ×1,32 | −7,2 % | 0,9 |

Un peloton qui ne se trompe jamais ne laisse **aucune ouverture**. La seule façon de doubler
disparaîtrait à mesure que le niveau monte : plus dur ne doit pas vouloir dire imprenable.

La seconde : que relever le plafond de `aiThrottle` rendrait les fautes. De 0,98 à 1,16, les
sorties passent de 1,7 à 1,6 et le rythme ne bouge pas. Le plafond était **inerte**, simplement
parce que `0,93 + 0,06·talent + bruit` ne l'atteignait jamais. C'est `marginBase` qu'il fallait
déplacer.

**Ce que chaque réglage achète.** Avec `marginBase` à 1,00, remettre le plafond à 0,98 laisse le
rythme identique — 75,34 s contre 75,29 — et fait tomber les sorties de 7,0 à 3,4. Toute la vitesse
vient donc de l'adhérence ; le plafond relevé n'achète pas de la vitesse, il achète **de quoi
doubler**.

| | difficile | extrême |
| --- | --- | --- |
| rythme de course | 82,40 s | **75,29 s** (−8,6 %) |
| meilleur tour | 79,95 s | **73,39 s** |
| sorties par course | 5,8 | **7,0** |

### Extrême et cauchemar, et l'ordre qui s'était inversé

Deux niveaux plutôt qu'un : extrême avec une adhérence moyennement gonflée, cauchemar avec
davantage. La première grille mesurée avait un défaut que seule la mesure pouvait montrer —
**extrême faisait plus de sorties que cauchemar**, 11,4 contre 8,8. Le niveau intermédiaire était
le plus brouillon des deux, ce qui n'a aucun sens. Moins d'adhérence avec la même audace, c'est
simplement en demander trop plus souvent. La marge d'extrême est redescendue de 1,00 à 0,98, et
l'échelle est redevenue monotone dans les deux sens.

| niveau | rythme de course | sorties par course | adhérence |
| --- | --- | --- | --- |
| facile | 92,97 s | 0,2 | — |
| moyen | 86,84 s | 1,9 | — |
| difficile | 82,22 s | 5,8 | — |
| extrême | 77,25 s | 7,5 | ×1,14 |
| cauchemar | 73,08 s | 8,8 | ×1,30 |

Chaque palier vaut cinq à six pour cent, soit l'écart qui séparait déjà moyen de difficile.

## Programme de course

La Course rapide et les tables multijoueurs en Course ou en Duel proposent le programme dans
le paddock ou au bas du salon. Réglez la durée des essais et des qualifications en minutes
(0 désactive la séance), choisissez les circuits dans l’ordre et, si besoin, imposez des places
sur la grille. Les essais et les qualifications se courent sans contact entre les voitures.

Les résultats et les points s’affichent après chaque séance. Les barèmes F1, GT Sprint et
Le Mans suivent la catégorie. Dans une table ouverte, la voiture de l’hôte détermine le barème.
Le jeu web et Godot utilisent le même programme pour les tables partagées.

## Les dégâts visibles

La Course rapide propose les dégâts dans le paddock. En multijoueur, l’hôte les règle pour la
table. Les bases du rendu sont dans `js/degats.js`, les effets dans `js/render.js`, et les dégâts
mécaniques dans `js/car.js`. Vérification avec `tools/e2e-degats.js`.

La demande : que les contacts abîment les voitures **à l'écran**, en plus de leur coûter des
performances, sans compliquer.

### Ce qui se fait ailleurs

- **[Destructor2D](https://store.steampowered.com/app/4660070)** (sur Steam, sortie prévue en 2028), que Bruno a montré : ses voitures vues de dessus
  se froissent. Sa vue de mise au point trace autour de chaque voiture un **anneau de points** (une
  carrosserie en « corps mou », roues comprises), et le dessin est tendu sur cet anneau. Dans sa vidéo,
  la voiture qui a tapé a le nez raccourci, un bord de tôle clair et froissé, et le compartiment moteur
  sombre à la place du capot. Il y a aussi de la fumée, des débris qui restent au sol et des traces.
- **GTA 2** peignait à la main des vignettes de bosses (ses *deltas*, [wikigta](https://en.wikigta.org/wiki/Creating_vehicles_(GTA2))) pour chaque coin de chaque
  voiture, posées par-dessus le dessin. Avec 35 voitures et leurs livrées, c'est hors de portée.
- **Un vrai corps mou** ([JellyCar](https://gamedeveloper.com/programming/deep-dive-the-soft-body-physics-of-jelly-car-explained) : des masses reliées par des ressorts) changerait la conduite et les
  collisions, pas seulement l'image.
- **La déformation par distance** (forums [Unity](https://discussions.unity.com/t/now-with-source-mesh-deformation-on-impact/414788)
  et [Construct](https://construct.net/en/forum/construct-classic/help-support-using-construct-38/deforming-car-impact-39878),
  article [*Scalable Real-Time Vehicle Deformation*](https://arxiv.org/pdf/2304.05045)) : on recule les sommets proches du point d'impact, d'autant plus qu'ils sont près.

### Ce qui est retenu

L'anneau de Destructor2D, mais **pour le dessin seulement** : la conduite et les collisions restent un
rectangle rigide. Trois rectangles emboîtés de 32 sommets (le bord du dessin, puis 0,42 m et 0,9 m à
l'intérieur) ; le dernier ne bouge jamais, et l'habitacle et le numéro restent nets. Chaque choc
au-delà de 3,5 m/s :

- **enfonce** les sommets proches, avec un peu de hasard pour que le bord se froisse au lieu de rentrer
  d'un bloc, et la tôle **tremble** une demi-seconde avant de se figer ;
- **peint** sur une copie du dessin, propre à la voiture, un creux sombre et des plis en travers de la
  poussée — c'est l'équivalent générique du capot arraché de Destructor2D ;
- fait tomber des **débris** (la couleur de la carrosserie, prise sous le point touché, du carbone, du
  verre) qui restent 45 s sur la piste ;
- **casse les feux** qui ont reculé de plus de 7 cm : de nuit le phare s'éteint, de jour le feu stop ne
  s'allume plus. Le recul se lit exactement là où le feu est dessiné, dans le triangle du maillage
  qui le contient ; une moyenne des sommets voisins, essayée d'abord, le sous-estimait des deux tiers.

**Des voitures résistantes.** « Le cabossage est trop fort : les voitures ne vont pas être détruites, ce
n'est pas Destruction Derby. » La première version enfonçait 4,5 cm de tôle par m/s au-delà du seuil,
jusqu'à 75 cm : un accrochage à 30 km/h d'écart froissait tout un nez. Il en faut maintenant trois fois
plus (1,5 cm par m/s), et un coin ne perd jamais plus de 30 cm. Les plis et le creux sombre sont plus
discrets, les débris plus rares (au-delà de 5 m/s au-dessus du seuil, huit au plus).

**L'abandon.** « Par contre si une voiture fonce à 100 km/h droit dans un mur, elle n'a plus de capot :
elle ne démarre plus et ça fait un DNF. » Ce qui compte est la vitesse qui **rentre** dans la protection
(la composante normale, comme pour la coupure moteur) : longer un rail vite n'est pas foncer dedans.
Contre des pneus, qui amortissent (×0,55), il faut 180 km/h droit dedans. Entre voitures, jamais.
`ABANDON_VITESSE` (`js/car.js`) :

- le moteur ne repart plus ; la voiture est classée derrière toutes celles qui roulent, « Abandon »
  (« DNF » en anglais), sans points ;
- à l'écran, le nez rentre aussi loin que l'habitacle le permet, le compartiment moteur paraît à la
  place du capot (le même dessin pour toutes les voitures), et le capot part en un morceau ;
- l'épave fume six secondes là où elle s'est arrêtée, puis s'efface en deux — les commissaires l'ont
  enlevée. Elle ne se touche plus dès l'abandon, et l'IA ne la voit plus dans le trafic : une voiture
  arrêtée pour de bon que l'IA prendrait pour un gêneur la ferait attendre derrière, et la course ne
  finirait plus ;
- si c'est le joueur, l'écran **ABANDON** s'affiche, **façon WASTED de GTA** : « ABANDON doit
  apparaître plus longtemps, comme le WASTED de GTA, avec un fond transparent rouge, la caméra faisant de
  petites ondulations autour de la voiture. » Un voile rouge monte sur tout l'écran, plus sombre sur les
  bords ; le mot tombe en grand avec un léger rebond, sur une bande sombre comme celle de GTA V, au-dessus
  de l'épave pour la laisser voir, avec « MOTEUR DÉTRUIT » dessous. La caméra quitte l'avance, se pose sur
  l'épave jusqu'à n'en montrer que seize mètres, et ondule autour — un roulis lent, un souffle de zoom, un
  léger flottement, posés au dessin pour ne jamais dériver. La course se termine **sept secondes** après
  le choc, et l'arrivée des autres est **projetée** au rythme moyen que chacun a tenu : finir à
  leur place un abandon au premier tour de Spa, c'est plus de dix minutes de course à calculer d'un
  bloc, l'écran figé le temps du calcul. L'ordre est celui de la piste, les écarts sont plausibles.

En ligne, pas d'abandon pour cet essai : il devrait passer par le réseau. Un choc à 100 km/h y coupe le
moteur comme avant.

Tout contact contre du métal (un rail, un mur, une autre voiture) crache des **étincelles**, même sous
le seuil, et un frottement le long d'un rail aussi. Contre des pneus, non. Une voiture abîmée à plus de
30 % **fume**, depuis l'endroit où elle a pris les coups.

### Une option

« Les dégâts doivent être une option. » Le paddock de course a son choix, **Dégâts : Activé / Coupé**, à
côté des tours, enregistré avec les autres réglages (`save.degats`, activé par défaut pour l'essai). Le
championnat suit le même choix. En ligne, c'est **l'hôte** qui choisit, dans le salon, comme Jour / Nuit :
chacun pilote sa voiture sur son propre écran, et un réglage propre à chacun laisserait l'un cabosser et
l'autre pas (`table.degats`, transmis au départ).

Coupés, il n'y a plus ni bosses, ni débris, ni fumée, ni feux cassés, ni perte de vitesse, ni abandon, ni
jauge, ni stands — rien à réparer, donc ni voie ni mécaniciens. Les étincelles restent : elles disent
qu'il y a eu contact, pas qu'il y a eu dégât. `race.degatsVisu` dit si les bosses se voient (en course
comme en contre-la-montre, où elles ne coûtent rien), `race.degats` si elles coûtent (en course).

### Ce que ça coûte en course

Les dommages vivaient avec l'usure, éteinte depuis la 0.50. Ici ils en sortent (`DEGATS_ACTIVE`), avec
le seuil de la tôle de l'usure (3,5 m/s), jamais d'adhérence, et **jusqu'à 35 % de vitesse de pointe et
de reprise en moins** sur une épave, contre 18 % pour la tôle de l'usure : « la perte de vitesse peut être
augmentée à 35 % », maintenant que les stands réparent.

**Les points de vie suivent la zone la plus enfoncée** (`ENFONCE`, `_enfonce`). « Les dégâts doivent être
proportionnels à l'enfoncement de la caisse : un petit coup à l'avant et un petit coup à l'arrière, pas
grave ; l'avant complètement enfoncé, là c'est grave. » Chaque choc ajoutait d'abord ses dommages où qu'il
tombe (0,018 par m/s au-delà du seuil) : dix petits coups répartis valaient un gros coup dans le nez. La
caisse a maintenant huit zones — le nez, les quatre coins, les deux flancs, l'arrière — et chaque choc
enfonce la sienne (et ses deux voisines, au tiers) de ce qu'enfonce la tôle dessinée, 1,5 cm par m/s,
jamais plus de 30 cm. Les dommages sont l'enfoncement de la zone la plus touchée rapporté à ces 30 cm : un
petit coup devant et un derrière ne comptent que pour le plus gros des deux, quatre au même endroit
l'enfoncent à fond, et c'est 100 %. Le calcul est fait par la physique, sans le hasard du dessin : la
course donne le même résultat avec ou sans écran. Sur 25 s de départ à Spa, la tôle moyenne passe ainsi de
2-5 % à 6-7 %, et la plus touchée de 8-19 % à 21-31 % : un choc franc pèse plus lourd, des contacts
répartis ne s'additionnent plus. **En course
seulement** : en contre-la-montre et à l'entraînement, les bosses se voient mais ne coûtent rien.

**Des pare-chocs durs, des flancs mous** (`ENFONCE.durete`). « Les tampons avant et arrière doivent faire
perdre moins de points de vie, c'est quand même assez régulier : les voitures doivent être plus dures à
l'avant et à l'arrière — c'est logique, il y a les pare-chocs. Pour les coups de côté, quelque chose de
plus fragile, de plus mou. » Chaque zone s'enfonce selon sa dureté : 0,3 pour le nez et l'arrière (un
pare-chocs encaisse trois fois mieux), 0,6 pour les quatre coins, 1,4 pour les flancs. La tôle dessinée
suit les mêmes duretés : un pare-chocs se cabosse moins, un flanc davantage.

Il a fallu d'abord que les tampons tombent **sur les pare-chocs**. Le choc par l'arrière prenait la
direction d'un centre à l'autre, qui penche de 20 à 40° dès que les deux voitures sont un peu décalées —
presque toujours — et le calcul le mettait au coin dès 13° : mesuré, les pare-chocs ne prenaient presque
rien, les coins presque tout. Quand les deux voitures se recouvrent sur plus de la moitié de leur largeur,
c'est maintenant pare-chocs contre pare-chocs, chacune dans son propre axe (l'axe de la piste ne suffisait
pas : dans l'épingle de La Source, les voitures sont en biais sur elle) ; décalées davantage, c'est un
coin. Sur 8 départs de 60 s à Spa, la tôle moyenne du peloton passe de 9,5 % (3 à 15 %) à 4,6 % (0,4 à
9 %), et la voiture la plus touchée de 27 % en moyenne (jusqu'à 36 %) à 11 % (jusqu'à 20 %).

**Le coup de flanc** ne cassait rien jusqu'ici. Deux voitures qui se serrent dans un virage se
rapprochent vite sur le côté rien que parce que leurs caps diffèrent de quelques degrés ; compté au même
seuil qu'un choc par l'arrière, il faisait plus de la moitié de la tôle sur 25 s de départ à Spa (26 à
30 m/s cumulés au-delà du seuil, contre 12 à 22 par l'arrière ; 6 à 7 % de tôle en moyenne). Il ne casse
donc qu'au-delà de 6 m/s (`FLANC_SEUIL`). Il coûtait d'abord, en plus, deux fois moins qu'un choc de face ;
c'est maintenant la dureté du flanc, la zone la plus molle, qui décide : rare, mais cher.

> **Une première mesure était fausse.** Elle annonçait deux voitures détruites au premier virage et des
> carambolages de 150 m/s : dans le banc, la voiture du joueur, pilotée par l'IA, recevait l'accélérateur
> au plancher en permanence — l'IA tournait le volant, pas la pédale — et sortait à chaque virage en
> emportant les autres. Le banc donne maintenant au joueur l'accélérateur que l'IA choisirait
> (`aiThrottle`), comme `tools/e2e-degats.js`.

### Les stands, pour réparer

« Remets les stands pour réparer la voiture, avec le bruit de réparation au stand : cling, clac, zout
zout. » Les stands n'existaient qu'avec l'usure ; ils reviennent avec les dégâts seuls (`race.stands`).

- **La coche du levier** ne s'ouvre que sur une voiture abîmée (plus de 2 %), après le premier tour,
  et pas deux fois dans le même passage : s'arrêter pour réparer une voiture intacte, c'est la coche
  qui ne fait rien.
- **La réparation dure selon ce qu'il y a à réparer** : 1,5 s, plus 6,5 s pour une voiture au maximum
  des dommages (`STAND.reparation`). Le temps qui reste s'affiche au-dessus de la jauge. Au bout, toutes
  les zones sont à zéro, la vitesse revient, et la carrosserie repart neuve — bosses, plis et feux cassés
  compris.
- **L'IA s'arrête d'elle-même** au-delà de 45 % de dommages, s'il reste au moins trois tours : une
  voiture abîmée à moitié perd dix-sept pour cent de pointe, plusieurs secondes au tour, et l'arrêt en
  coûte une douzaine.
- **Les bruits** : tant que la voiture est arrêtée, l'équipe travaille — des clés qui tintent (trois
  partiels inharmoniques, comme une barre de métal frappée), des pièces qu'on claque (un éclat de bruit et
  un choc sourd), et la visseuse à chocs, deux coups, une dent de scie grave hachée trente fois par
  seconde. Elle ouvre toujours le bal ; la suite est tirée au hasard. Fabriqués dans `js/audio.js`, sans
  fichier, comme le clac du levier.

**Les mécaniciens** (`js/mecanos.js`). « Des mécaniciens qui viennent autour de la voiture quand on la
répare, qui s'affairent puis qui la laissent partir, en plusieurs couleurs, chacune correspondant à un
box. » Puis : « ils doivent toujours passer par l'arrière ou les côtés pour s'écarter ; ils doivent poser
du scotch devant et derrière, et sur les côtés s'occuper des roues, et donc avoir les mains sous la
carrosserie. » La voie a six boxes de huit mètres (les trois rangées de garages, `Track.pitGarages`) —
douze d'abord, « divise par deux le nombre d'équipages » —, chacun avec sa couleur et son équipe de six, qui attend devant son garage en deux rangs de trois, tournée
vers la piste. Quand une voiture s'arrête, l'équipe du box le plus proche (ou du plus proche qui soit
libre) court à elle et se place : le scotch au nez et à l'arrière, une roue chacun pour les quatre autres,
accroupis, les mains sous la carrosserie — ceux-là sont dessinés sous la voiture, ceux du scotch
par-dessus. **Personne ne passe devant la voiture** : on longe le flanc côté garage, et l'autre flanc se
gagne par l'arrière. 0,7 s avant la fin de la réparation, tous se redressent et se dégagent — celui du
nez sur le côté, celui de l'arrière en reculant, ceux des roues en s'éloignant de la voiture —, puis ils
rentrent au box, par l'arrière pour ceux de l'autre flanc.

**Les boxes sont marqués au sol** : « indique plus clairement les zones des boxes, mets une bande blanche
tous les deux boxes ». Une bande blanche de 30 cm traverse la voie à chaque limite de box d'équipe, tous
les deux garages du dessin (huit mètres), de la première rangée de garages à la dernière ; chaque équipe
attend au milieu du sien. Seulement quand les stands servent (`showPit`), comme la voie elle-même.

**Le scotch se voit, par patchs, et s'accumule.** « Des patchs de scotch plus petits en différentes zones,
aléatoirement sur la zone réparée, et qui s'accumulent au fil des passages » ; « de l'aléa dans le
placement et dans l'apparence, sans qu'ils soient trop gros ; sur la carrosserie, l'aileron ou les phares,
pas sur les fenêtres ni les roues. » À chaque arrêt, les zones vraiment enfoncées (celles des points de
vie) reçoivent un patch, deux si elles le sont à fond, trois au plus par arrêt (`Equipes.patchs`). Tout est
tiré au hasard : l'endroit dans la zone, la forme (une bande, deux en croix, deux qui se chevauchent, trois
en éventail), l'angle, la taille (30 à 50 cm sur 12 à 16), le gris, les bouts déchirés et le pli. Chaque
patch tiré est éprouvé sur le dessin de la voiture (`ScotchMasque`) : tous les points de ses bandes doivent
tomber sur la voiture, et pas sur une **surface** sombre au milieu de l'habitacle (une vitre) ni sur les
côtés au niveau des essieux (un pneu) — un trait sombre, contour ou pointillé, ne compte pas, sans quoi les
ailes et les flancs n'en recevaient jamais. L'aileron, tout à l'arrière, et les phares, clairs, sont
permis. Les patchs apparaissent un à un pendant l'arrêt, posés par les mécaniciens du nez et de l'arrière,
et restent : au cinquième arrêt la voiture est rafistolée de partout ; au-delà de vingt, les plus vieux
partent. Le dessin de la bande vient de la planche que Bruno a mise au point avec ChatGPT
(`grip-cinq-arrets.html`). Les sept poses sont celles de la planche de Bruno ; tant que sa planche n'est
pas dans le dépôt, elles sont dessinées par le code dans le même style (`MecanoSprites`). Un mécanicien
fait 1,1 m à l'écran, un peu plus que nature, pour se lire à la distance du jeu. Le temps de réparation
qui reste s'affiche au-dessus de la jauge.

**Les stands des quatorze circuits** sont sur `docs/degats/stands-circuits.jpg` : chaque circuit en entier,
la voie en rose et la zone d'arrêt en jaune, et la voie vue de près à côté. Un circuit sans voie
(`pitLane: false`) garde ses stands fermés (`race.stands`) : la coche ne s'ouvre pas, l'IA ne s'arrête
pas. **Le Rocher** était dans ce cas — sa voie avait été retirée pour les platanes du boulevard. Elle y
est revenue, sur le boulevard, côté port, comme au vrai Monaco : « mets les arbres entre la piste et les
stands, ce n'est pas grave s'ils débordent sur les deux ». Une rangée de platanes court donc dans la
bande de 1,2 m qui sépare la piste de la voie (`ville.alignements`, `depuis: 'bord'`, mesurée depuis le
bord de la piste et non depuis la protection), le feuillage sur les deux ; la seconde rangée, côté port,
est partie avec le retour de la voie. Sept voies ont été placées à la main
(`pitAt`) ; **cinq sont placées d'office**, juste avant la ligne — Royal Air Base, Fuji Yama, Festival
de Carnaval, Bratwurst Ring et Autoroute 11. Celle de **Kangaroo Mountain**, placée d'office elle aussi,
passait dans le virage à angle droit d'avant la ligne : « ça ne va pas, il faut en ligne droite, tant pis
si ça fait passer la ligne d'arrivée ». Elle tient maintenant sur la droite de la ligne (`pitFrom`,
`pitTo`), de la sortie du virage à 216 m après la ligne, avec ses bâtiments ; une voiture abîmée y entre,
s'y fait réparer et en ressort sans rien toucher.

### La jauge

Le cadran de tôle de l'usure revient seul au-dessus du levier, sans celui des pneus : il dit combien il
reste de voiture, en pour cent, vert puis orange puis rouge.

### Ce que ça coûte au dessin

Une voiture intacte n'a pas de maillage et se dessine exactement comme avant. Une voiture touchée
découpe son dessin en triangles là où l'anneau a bougé, et seulement là. Mesuré sans précaution, dix
voitures cabossées de partout faisaient passer une image de 2 à 34 ms. La caisse déformée est donc
**gardée en cache**, à la résolution du dessin, et retendue seulement pendant la seconde où la tôle
tremble : dix voitures cabossées coûtent 1,2 ms, contre 0,7 à 1,0 ms intactes.

### Ce qui n'est pas fait

- **En ligne**, chaque écran calcule ses bosses à partir des chocs qu'il voit ; les dommages, eux,
  passent par le réseau comme avant (l'octet `damage` de `js/net-drive.js`). Deux joueurs peuvent donc
  voir des bosses un peu différentes. Non essayé à deux écrans.
- **Pas de pièce qui se détache** en dehors du capot de l'abandon : seulement des débris.

## Usure et dommages

> **Mis de côté depuis la 0.50** : la fonction n'est pas encore au point. L'interrupteur
> `USURE_ACTIVE = false` (`js/car.js`) l'éteint partout — aucune course ne s'use, quel que soit le
> réglage d'une ancienne sauvegarde, le choix disparaît du paddock, et les stands, qui n'existent
> qu'avec l'usure, ne s'ouvrent plus. Tout ce qui suit reste écrit et revient en le passant à `true`.
> Les bancs des stands et de l'usure (`tools/stands.js`, `usure.js`, `zandvoort-stands-banc.js`,
> `barrieres-banc.js`) la rallument dans leur bac à sable pour rester valables.

En option, et **en course seulement**. Un record de contre-la-montre signé sur des pneus à moitié
morts ne se compare à rien, et la table des records n'a pas de colonne pour dire dans quel état il
a été signé : mieux vaut que l'option n'existe pas là que d'avoir à l'expliquer.

### Ce qui use un pneu n'est pas ce qu'on croit

La première version faisait dépendre l'usure de la seule **glisse**, au carré, ce qui paraissait
évident. Mesuré sur une course : `slide` vaut 0,007 à 0,021 de **moyenne** selon le niveau, et sa
**médiane est zéro** — une voiture bien conduite ne glisse presque jamais. Le terme était cent à
trois cents fois trop petit pour peser, et l'usure ne dépendait donc pas du tout du pilotage.
L'outil l'a dit aussitôt : demi-usure au tour 4 ou 5, identique du niveau facile au cauchemar.

Ce qui use un pneu est le **travail de frottement**, pas le spectacle. `usage` — la demande
d'adhérence latérale rapportée à ce que les pneus peuvent donner — vaut 0,455 en facile et 0,568 en
extrême. C'est elle qui sépare un pilote propre d'un pilote qui attaque, elle est déjà calculée à
chaque pas, et elle entre au carré parce que le frottement croît comme le carré de la charge. La
glisse reste, mais comme **surcoût** : quand elle arrive, elle coûte très cher.

### Le minutage, et la mesure qui comparait la mauvaise chose

`tools/usure.js` comparait d'abord les niveaux de difficulté. C'était une erreur : un niveau change
aussi la durée du tour, et « facile » usait plus **par tour** que « difficile » simplement parce que
ses tours durent treize pour cent de plus. La mesure mélangeait le rythme d'usure et le temps passé
en piste.

Ce qui compte est le choix qu'un joueur a devant lui. On pilote donc la **même voiture sur le même
circuit** à deux marges — 0,78, bien en dessous de la limite, et 0,98, qui vit dessus :

| style | demande d'adhérence | tour de référence | demi-usure | gomme au 10ᵉ tour |
| --- | --- | --- | --- | --- |
| ménagé | 0,435 | 75,3 s | tour 9 | 43 % |
| attaqué | 0,689 | 67,8 s | tour 3 | 0 % |

Sept secondes et demie au tour contre trois fois moins de gomme : c'est l'arbitrage de Circuit
Superstars, et c'est ce qui rend un arrêt au stand intéressant plutôt qu'obligatoire. Un train usé
coûte **+3,5 %** au tour, sans quoi la jauge serait une décoration.

### Les dommages ne touchent pas l'adhérence

Ils enlèvent de la vitesse de pointe et de la reprise, jamais du grip. C'est volontaire : un dommage
qui enlèverait de l'adhérence punirait deux fois et rendrait une course irrattrapable après un seul
accrochage. Une voiture cabossée traîne, elle ne devient pas dangereuse.

Deux réglages ont dû être corrigés, tous deux sur des mesures absurdes.

**Un frottement n'est pas un choc.** Sans seuil, un peloton lent qui se tasse en épingle se
détruisait tout seul : 49 % de tôle au niveau facile contre 10 % en difficile — l'inverse de ce
qu'on attend, et uniquement parce que les voitures lentes se touchent sans arrêt. Seul ce qui
dépasse 3,5 m/s d'écart compte désormais, et la tôle en facile est tombée à 5 %.

**Une sortie de route n'est pas un accident.** À 0,004 de dommage par m/s, quitter la piste à
60 m/s coûtait 24 % de la voiture, et quatre excursions la détruisaient : un pilote qui attaque
finissait à 95 % de tôle, donc avec vingt pour cent de vitesse en moins, pour des fautes dont
aucune n'était un choc. Un passage dans l'herbe fait déjà perdre du temps ; c'est la punition.

### Les jauges

Deux barres dans le panneau du haut à gauche, qui grandit quand l'option est active plutôt que de
poser une bande ailleurs — une bande de plus serait entrée en conflit avec le classement sur un
écran d'ordinateur et avec la carte sur un téléphone, deux cas à régler au lieu d'un.

Elles ont fait apparaître deux chevauchements que personne n'aurait vus sans activer l'option : le
nom du pilote, calé sur le bas du panneau, descendait sur la jauge de tôle ; et le temps au tour,
que j'avais déjà déplacé une fois pour dégager le bouton pause, tombait dessus à son tour. Il prend
maintenant le plus bas de tout ce qui occupe le haut, et suivra tout seul le prochain élément
qu'on y ajoutera.

## Les sorties de piste : ce qui en est une, ce qu'elle annule, ce qu'elle coûte

### Le vibreur n'était pas de la piste

La piste s'arrêtait à la ligne blanche. Le vibreur était peint dans `js/render.js` avec ses propres
constantes, et la physique ne savait pas qu'il existait : poser deux roues sur la peinture valait
gravier — 0,42 d'adhérence — plus des dégâts et un passage au compteur de sorties. C'est faux au sens
le plus simple, puisqu'un vibreur est fait pour qu'on roule dessus, et ça devenait intenable le jour
où une sortie annule le tour.

La surface a donc trois zones au lieu de deux : la route, le vibreur, l'herbe. **Les mêmes constantes
servent au dessin et à la règle** (`KERB_IN`, `KERB_LARGE` dans `js/track.js`), parce que deux jeux de
nombres pour une même bande finissent toujours par se contredire, et que l'écart serait invisible — un
joueur verrait ses roues sur la peinture et son tour annulé sans savoir pourquoi.

Le vibreur ne rend pas tout : **0,88 d'adhérence**. À 1 ce seraient deux mètres de route gratuits dans
chaque virage, toutes les vitesses de passage monteraient et la mesure des planchers ne décrirait plus
le jeu ; à 0,42 ce serait du gravier, c'est-à-dire le défaut qu'on corrige. On peut s'appuyer dessus,
pas s'y installer.

**La bande s'affine en pente douce** sur neuf mètres à chaque extrémité du virage — environ deux
longueurs de voiture — suivant une courbe en S et non une droite, pour qu'il n'y ait d'angle nulle
part, pas même à la jonction avec la pleine largeur. Un vibreur ne s'arrête pas net : il s'amincit,
et c'est ce qui permet de le prendre jusqu'au bout, la roue le quittant progressivement au lieu de
tomber d'une marche.

**Et le dessin suit cet affinement, station par station.** C'était le vrai défaut : la peinture était
à largeur constante et coupée à l'équerre, tandis que la règle, elle, biseautait déjà. Aux extrémités,
la peinture promettait donc du vibreur là où rouler valait une sortie de piste — on ne pouvait pas le
suivre jusqu'à sa fin sans se voir compter une faute à l'endroit précis où la couleur s'arrêtait.
Les deux lisent maintenant le même tableau (`track.kerb`), et `tools/sortie.js` le vérifie là où ça
compte : à mi-affinement, rouler au bord extérieur de ce qui est peint ne doit jamais salir un tour.

### Un tour sali reste affiché, barré

Une sortie annule le tour en cours : il garde son chrono mais ne peut pas devenir le meilleur tour,
donc ni record local ni record mondial. Le retirer de la liste aurait été plus simple et beaucoup moins
clair — le joueur aurait vu ses tours sauter sans savoir lesquels, ni pourquoi son meilleur tour n'est
pas le plus rapide qu'il a vu passer au tableau de bord. Un chiffre barré répond aux deux questions.

Et la pastille du tour courant **change de mot à l'instant de la faute** : une sanction qu'on ne voit
pas tomber est une sanction qu'on ne peut pas éviter.

**Deux meilleurs tours cohabitent, et les confondre casse l'un ou l'autre.** `bestLap` est le meilleur
tour propre : c'est lui qui fait un record. `bestLapBrut` est le plus rapide quoi qu'il soit arrivé, et
c'est lui que `tools/plancher.js` doit lire — un plancher est le temps le plus bas que la physique
autorise, coupes comprises, sinon il refuserait des tours réels. L'IA en cauchemar sort au moins une
fois par tour : sur `bestLap` seul, elle ne rendait plus aucun temps et les 108 planchers retombaient
tous sur la borne physique, deux fois trop basse pour refuser quoi que ce soit.

### La pénalité n'est pas un nombre choisi, c'est le temps volé

Bruno voulait un malus en secondes au classement, « ça évite la triche en coupant les chicanes ».
`tools/coupe.js` dit pourquoi aucun nombre fixe ne marche. Il mesure, pour chaque paire de points de la
ligne de course, la corde contre le trajet réel — et il mesure aussi, au lieu de la supposer, la
vitesse à laquelle on traverse l'herbe : **19,4 m/s, soit 70 km/h**, contre 270 sur la piste.

| | gain maximum d'une coupe |
|---|---|
| chicane (60 m de piste) | 1,4 s |
| 150 m de piste | 3,0 s |
| traversée d'infield (400 m) | **8,9 s** à Silverstone |

Une pénalité fixe qui couvre le dernier cas condamne une course pour un appui malheureux ; une qui
ménage le premier laisse le dernier impuni.

**On mesure donc ce que la sortie a réellement rapporté, et on le reprend.** Pendant qu'une voiture est
hors piste, on compte les mètres de circuit qu'elle avale et le temps qu'elle y met ; le profil de
vitesse de la ligne de course dit ce que ces mètres coûtent sur la piste. La différence, quand elle est
positive, est du temps volé, et c'est exactement la pénalité. Une coupe ne rapporte donc rien, quelle
que soit sa taille, et un tête-à-queue qui a déjà coûté huit secondes n'est pas puni deux fois.

S'y ajoute **une seconde fixe par sortie**, pour qu'une sortie ne soit jamais tout à fait gratuite :
sans elle, une coupe parfaitement neutre serait un essai sans risque qu'on retente à chaque tour.

Mesuré sur une course de trois tours à dix voitures : **aucune sortie aux deux premières difficultés**,
douze à « difficile », vingt-cinq en « cauchemar » — et **zéro seconde reprise** dans tous les cas. Une
sortie d'IA perd du temps, elle n'en gagne pas. La pénalité ne mord que sur une coupe délibérée.

### Un nom repris en silence, et deux écrans qui ne disaient pas la même chose

Deux défauts trouvés en mesurant, dont aucun ne se serait vu en jouant.

`this.offT` existait déjà dans `js/car.js` : il mesure depuis combien de temps le pied est levé et
commande le freinage. J'ai appelé mon chronomètre de sortie du même nom. Les deux ont cohabité le temps
d'un essai : la voiture remettait le compteur à zéro à chaque coup de gaz et l'incrémentait une seconde
fois à chaque pas pied levé, si bien que la pénalité se calculait sur un temps faux — doublé dans un
cas, effacé dans l'autre. C'est `tools/sortie.js` qui l'a attrapé, en lisant 2,97 s là où 1,48 s
s'étaient écoulées.

Et l'invité ne construisait aucun classement. Il ne simule pas, donc `Race._finish` ne tourne jamais
chez lui : son `results` restait nul et l'écran des résultats le lit sans le vérifier. **Le défaut est
ancien et n'a rien à voir avec les pénalités** ; il suffisait d'une course en ligne menée jusqu'au
drapeau pour le voir, et aucun essai ne la menait. Il construit maintenant son classement à partir de
l'instantané reçu, sans rien rejouer : les sorties, le temps repris et l'heure d'arrivée voyagent dans
le bloc lent du codec, donc c'est le même calcul sur les mêmes nombres.

Ce bloc lent est désormais **forcé dès que la course n'est plus en train de rouler**. Il ne part qu'une
image sur quinze, ce qui est juste tant que ses champs ne changent qu'au passage de la ligne — mais
l'hôte envoie UNE image d'état « terminé » puis se tait. Quatorze chances sur quinze que celle-là ne
porte pas le bloc : mesuré, zéro seconde de pénalité chez l'invité là où l'hôte en comptait 3,5. Le
paquet passe de 214 à 219 octets, et la voie montante à huit joueurs de 0,54 à 0,58 Mbit/s.

### Ce que les bancs vérifient

`tools/sortie.js` : le vibreur n'est pas une sortie, au-delà si ; dans une ligne droite il n'y a pas de
vibreur peint, donc pas de tolérance ; un tour sali plus rapide ne devient pas le meilleur ; une coupe
de 150 m avalée deux fois trop vite rend exactement ce qu'elle a volé ; une sortie qui ne fait pas
avancer ne rend rien. Et deux contrôles qui existent parce que les cinq premiers ne suffisent pas : une
course entière d'IA, où les sorties sont de vraies sorties, et la **référence confrontée à une mesure
indépendante** — le tour théorique sur la ligne contre le meilleur tour réel de l'IA en cauchemar,
68 s contre 76. Sans ce dernier, un profil de vitesse deux fois trop lent aurait fait passer tous les
autres en distribuant des pénalités imméritées.

## Le plafond de marge de l'IA

`margin` multiplie la vitesse de passage que l'adhérence autorise, donc **tout ce qui dépasse 1 est
un virage que la voiture ne peut pas prendre**. Le pilote à qui on le donne ne va pas plus vite :
il sort, perd dix secondes et rend la place.

Or la marge est une somme — la base de la difficulté, l'écart de talent du pilote, un bruit, et le
terme d'élastique. En difficile, le meilleur pilote recevait 0,90 + 0,09 + 0,015 + 0,03 = **1,035**.
C'est la **somme** qui est désormais plafonnée, et non chaque terme : plafonner les parties
séparément laisse passer exactement le cas qui pose problème. Le plafond vaut 0,98 pour les trois
premiers niveaux, et se règle par la table — le niveau extrême est le seul à le relever, pour que
sa marge de 1,00 puisse passer.

`node tools/diff.js [circuit|all] [catégorie]` traduit les coefficients de `DIFFICULTY` en la seule
chose qu'un joueur ressent : la vitesse à laquelle le peloton tourne. Il donne le **rythme de
course** (temps total ÷ tours) et non le meilleur tour, parce que le rythme porte les fautes, le
trafic et les passages dans le gravier — un peloton qui signe des tours rapides et se plante deux
fois par course n'est pas un peloton difficile. `-sans-elastique` retire le terme de rubber-banding
avant de lancer, ce qui permet de distinguer une difficulté mal choisie d'une difficulté défaite en
chemin. `-table='<json>'` essaie une table candidate sans l'écrire dans le jeu.

## Le nom de pilote, et le tableau des records

### Un nom avant tout le reste

Plus de menu sans nom, lettres et chiffres uniquement. Le contrôle est posé sur `menu()` et non
sur l'écran-titre : sur le titre, il aurait laissé entrer par toutes les autres portes — un lien
`?track=`, un retour de course, un rechargement en pleine partie. Le menu est l'endroit par lequel
tout le monde repasse, donc le seul où la question se pose une fois et une seule.

Deux fonctions pour une règle, parce qu'il y a deux moments. `nomPropre` nettoie la frappe au fur
et à mesure : ce qui n'est ni lettre ni chiffre n'entre jamais dans le champ, donc il ne peut pas
contenir de valeur refusable et il n'y a aucun message d'erreur à écrire — le bouton éteint dit
tout. `nomValide` juge le résultat, ce qui reste nécessaire : un champ vide est propre et ne fait
pourtant pas un nom.

Pourquoi ce jeu de caractères : le nom part vers un tableau partagé. Accents, espaces de tête,
caractères invisibles et émojis y créent des noms qui se ressemblent à l'œil sans être égaux, et
des lignes qu'on ne sait plus attribuer. La contrainte est écrite des deux côtés, dans le jeu et
dans la base — deux fois, parce qu'une règle que seul le client applique n'est pas une règle.

**Le curseur.** Nettoyer un champ en réécrivant `value` renvoie le curseur en fin de chaîne :
corriger le milieu d'un nom déjà tapé devient impossible, chaque lettre l'expédie à la fin. On ne
décompte que ce qui a été retiré AVANT le curseur, sinon un caractère refusé plus loin dans le
champ décalerait ce qu'on écrit. Ça ne se voit sur aucune capture et sans ça le champ est
inutilisable ; `tools/e2e-nom.js` tape une lettre au milieu et vérifie où le curseur atterrit.

### Personne n'écrit depuis un navigateur

La clé publiable vit dans le code de la page : tout le monde l'a. Une table ouverte en écriture se
remplirait de tours en une milliseconde le jour où quelqu'un ouvrirait la console. Le RLS refuse
donc toute écriture sur `records`, même à un compte connecté, et une fonction serveur — seule à
porter la clé de service — est le seul chemin. C'est ce qui rend la validation incontournable
plutôt que polie.

Elle vérifie quatre choses, du moins cher au plus cher : **qui** (le jeton, présenté à Supabase
plutôt que décodé par nous), **la forme**, **le plancher**, **la cadence**. Le pseudo est pris DANS
LA BASE et jamais dans la requête : sinon n'importe qui signerait n'importe quel nom, et le tableau
attribuerait des records au hasard.

La lecture, elle, est ouverte à tous, comptes et anonymes : un tableau qu'il faut mériter de voir
ne sert à rien, c'est ce qu'on regarde avant de jouer.

### Les passerelles, et pourquoi ce ne sont pas des ponts

Le jeu savait déjà dessiner un pont : `track.crossings` trouve les endroits où la piste passe
au-dessus d'elle-même — le croisement de Suzuka — et `js/render.js` le peint comme une portion de
route, puisqu'on roule dessus.

**Le tablier n'est pas un trait épais.** Il l'a été : la ligne médiane strokée trois fois, de plus en
plus fin — l'ombre, la bordure, la surface. C'est commode, et c'est faux aux deux bouts. Un trait a
des extrémités, elles se refermaient en demi-cercle, et le pont se terminait en pastille au milieu de
la piste. Une bordure n'a de sens que sur les **côtés** d'un tablier : dans le sens de la marche on
entre dessus, il n'y a rien à border. Le tablier est donc un polygone entre ses deux bords, et seuls
ces deux bords sont tracés, chacun ouvert et à bouts francs ; la moitié intérieure de chaque trait
disparaît sous le remplissage, la moitié extérieure fait la bordure.

**Et l'ordre de dessin y mentait sur la position.** Le tablier se peignait avant TOUTES les
voitures ; celle qui passait dessous se retrouvait donc dessinée par-dessus le pont, et on la voyait
rouler sur la piste du haut sans y être. C'est le seul endroit du jeu où deux morceaux de circuit
occupent le même point de l'écran, et le seul où l'ordre de dessin porte une information plutôt
qu'une préférence. Les voitures se trient maintenant en deux : celles dont la station tombe sur le
tablier, et les autres. Les autres, puis le tablier, puis celles du dessus. Une voiture du dessous
disparaît sous le pont, comme elle doit, et ressort de l'autre côté — **1,2 s à 108 km/h**, pour un
tablier de 36 m.

**Ce qui la cache va jusqu'aux rails, et pas plus loin.** Le masque était le tablier seul, large de
la piste ; or le pont continue au-delà — sa bordure sombre, puis ses rails, à 7,4 m de l'axe et
jusqu'à 9,1 m vers la sortie, contre 6,3 m pour le bord. À Suzuka, la voiture du dessous se faisait
couper par le tablier et roulait par-dessus le rail du bord (vu sur l'iPhone de Bruno). Le masque
suit maintenant, station par station, le plus éloigné des deux : la bordure, ou l'extérieur du rail
du pont relevé à cette hauteur.

L'**ombre** du pont, deux mètres et demi de chaque côté, reste au sol : la voiture qui y entre se
voit encore, puis passe sous la barrière. Un premier essai masquait jusqu'au bout de l'ombre, et la
voiture disparaissait avant d'atteindre le rail ; Bruno a tranché — seule la barrière passe
au-dessus. `tools/e2e-resolution.js` promène la voiture sur la route du dessous, au milieu et contre
ses bords : rien ne doit être peint là où passent les rails (57 points recouverts avant), et elle
doit se voir un mètre au-delà, dans l'ombre (le premier essai échoue là).

Une passerelle piétonne est l'inverse : on passe **dessous**. Elle se peint donc après les voitures,
et c'est tout ce qui distingue les deux à l'écran. Son ombre, elle, reste avant — posée sur
l'asphalte, elle passe sous les voitures, et c'est la seule chose qui donne au tablier une hauteur.

**Leur position est relevée, pas placée à l'œil.** OpenStreetMap porte une passerelle comme n'importe
quel chemin, avec `bridge=yes`. `tools/releve.py --passerelles` les cherche toutes et garde celles qui
passent vraiment au-dessus, en **fraction de tour** — une fraction plutôt qu'une distance, parce
qu'elle survit au rééchantillonnage : `js/track.js` ne garde pas le même nombre de stations selon la
longueur déclarée.

**On ne mesure pas une distance, on cherche un croisement.** La première version gardait les ponts
dont un nœud tombait à moins de douze mètres de l'axe, puis vérifiait que les deux bouts étaient de
part et d'autre. Ça marchait à Monza, à Monaco et à Silverstone — et ça rendait **zéro** passerelle au
Mans, qui en a deux. Un pont n'est pourtant décrit que par ses deux culées : la Passerelle Porsche
porte 56 m de tablier, ses nœuds sont donc à vingt-huit mètres de l'axe, loin au-delà du seuil. Le
seuil ne mesurait pas ce que je croyais ; il ne retenait que les ponts courts. Deux segments se
croisent ou ne se croisent pas : c'est exact, sans seuil à régler, et le point de croisement donne la
station directement. Le test refait rend quinze passerelles au lieu de quatre.

**Deux passerelles restent deux.** Le relevé coupe souvent un ouvrage en morceaux — la Passerelle
Goodyear est un tablier et deux escaliers. On regroupe donc les chemins qui **partagent un nœud**. On
avait d'abord regroupé par distance, moins de vingt mètres le long du tour, et ça fondait en une les
deux passerelles de la Wellington Straight, qui sont deux ouvrages distincts à dix mètres l'un de
l'autre. Partager un nœud est un fait de la base ; vingt mètres était un seuil de mon cru.

| circuit | passerelles | | circuit | passerelles |
|---|---|---|---|---|
| Monza | 3 | | Le Mans | 2 (Goodyear, Porsche) |
| Silverstone | 3 | | Mount Panorama | 2 |
| Laguna Seca | 3 | | Monaco | 1 |
| Interlagos | 1 | | | |

Spa, Suzuka, le Nürburgring, le Red Bull Ring et Zandvoort n'en ont aucune qui enjambe la piste dans
OpenStreetMap. On n'en invente pas : une passerelle posée au jugé serait du décor, pas un relevé.

Le tablier se pose à sa largeur exacte le long de la tangente, et non en sautant d'une station à
l'autre : arrondir 1,6 m à deux stations donnait quatre mètres au lieu de trois deux, et la largeur
d'une passerelle se juge à côté d'une voiture de quatre mètres. Il déborde de sept mètres de chaque
côté de la route — une passerelle s'appuie sur des piles plantées hors piste, et un tablier arrêté
pile au bord aurait l'air posé sur les vibreurs.

### Le tunnel de Monaco, le passage couvert de Suzuka

Une entrée, une sortie, et l'asphalte plus sombre entre les deux. Vu du dessus, un tunnel ne peut pas
se montrer en cachant la voiture : le joueur perdrait la sienne pendant trois cents mètres. C'est donc
la **route** qui s'assombrit, et l'œil lit l'ombre comme un plafond ; les voitures restent éclairées.
Les deux têtes sont des ouvrages de béton posés en travers, peints **après** les voitures — même règle
que le tablier d'une passerelle : c'est ce qui dit qu'on passe dessous. Chacune porte une fente noire
du côté du tunnel, sans quoi rien ne dirait de quel côté on entre.

Et la rangée de lampes, une paire tous les seize mètres. Sans elle, la portion sombre se confond avec
une ombre portée ; avec elle, personne n'hésite. Le tunnel de Monaco est éclairé en permanence —
`lit=24/7` dans le relevé.

**Ce sont des étiquettes qui le disent, pas mon jugement.** `tools/releve.py --tunnels` relit les
voies du tour assemblé et rend deux listes séparées : `tunnel=yes` d'un côté, `covered=yes` de
l'autre. Elles se dessinent pareil mais ne se décident pas pareil — **couvert n'est pas souterrain**,
et un passage couvert fait parfois double emploi avec ce qui le couvre.

| circuit | passage | relevé | fraction de tour |
|---|---|---|---|
| Monaco | boulevard Louis II, `tunnel=yes` | 356 m | 0,4817 → 0,5883 |
| Suzuka | sous le croisement, `covered=yes` | 243 m | 0,3317 → 0,3750 |
| Monza | sous la passerelle du Serraglio, `covered=yes` | 25 m | **non dessiné** |

Monza est écarté parce que ces vingt-cinq mètres sont exactement ceux de la passerelle qu'on dessine
déjà : deux objets pour une seule chose. Suzuka est gardé pour la raison inverse — sans
l'assombrissement, rien ne disait qu'on passait **sous** le croisement plutôt que dessus.

**L'ordre de peinture y a sa part.** À Suzuka, le passage couvert EST le dessous du croisement : les
deux se superposent à l'écran. L'asphalte sombre se peint donc avant le tablier du pont, faute de quoi
la piste du dessus — celle où l'on roule — se retrouvait assombrie par le tunnel qui passe dessous.

### Remettre les temps à zéro, une fois et une seule

Les douze circuits ont changé de forme : relevés au lieu d'être dessinés, tournant dans leur vrai
sens, et partant de la ligne droite des stands. Un temps posé avant ne décrit plus le même tour. Les
meilleurs tours locaux sont donc effacés une fois, par une migration dans `loadSave`, et le tableau
mondial par `supabase/remise-a-zero.sql`.

**Le drapeau de migration se lit dans la sauvegarde BRUTE, pas dans la fusion**, et il a fallu deux
essais ratés pour en tirer la bonne conclusion. `loadSave` fusionne la sauvegarde lue par-dessus les
valeurs par défaut :

- posé à `true` dans `defaultSave` et lu dans l'objet fusionné, le drapeau est **déjà vrai** pour une
  sauvegarde qui ne le porte pas — c'est-à-dire exactement celles qu'il faut migrer. La migration
  posait son drapeau et n'effaçait rien ;
- retiré de `defaultSave`, il manque aussi aux sauvegardes **neuves**, et la migration se rejouait au
  rechargement suivant en effaçant le premier temps du joueur.

Les deux à la fois, donc : `true` dans le défaut pour qu'une sauvegarde neuve naisse migrée, et lu
dans l'objet brut pour qu'une sauvegarde d'avant le soit une seule fois. `lapsMigrated` s'en tire
sans cela parce que son action est inoffensive — reposer cinq tours sur un champ déjà à cinq ne coûte
rien ; effacer des temps, non.

`tools/e2e-remise.js` vérifie les deux défauts, et c'est lui qui les a trouvés : qu'une sauvegarde
d'avant perde bien ses temps, et qu'une sauvegarde neuve garde le premier qu'elle pose.

**Le 24 octobre 2026, le tableau seul — et la recette n'y écrit plus.** Bruno a fait vider le
tableau mondial des temps posés avant le 22 octobre (`supabase/remise-a-zero-2026-10-22.sql` :
14 effacés, 6 gardés). Ils venaient tous de la recette : la prod n'était pas ouverte avant. Les
temps locaux, eux, ne sont pas touchés — un premier essai les effaçait sur chaque appareil, faute de
date pour trier, et Bruno a proposé plus simple : **seule la prod écrit au tableau**
(`TEMPS_PUBLIES`, dans `js/mondial.js`, vrai quand `APP_CANAL` vaut « prod »). La recette le lit
encore, mais n'envoie ni le tour bouclé ni le rattrapage à la connexion, et l'écran le dit. Les
vieux temps restent sur le domaine de la recette, d'où ils ne partent plus ; la prod n'en a pas
d'avant le 22. `tools/e2e-mondial.js` vérifie que rien ne part de la recette.

**Le 30 octobre 2026, le Rocher seul.** La 0.52.47 publie en prod le Rocher repris par Bruno (bords
de piste, axe et trajectoires) : un temps posé sur l'ancien tracé ne se compare plus. Le seul qu'il
y avait — Bruno, Howitzer K1, 1:41.1, du 25 octobre — est effacé
(`supabase/remise-a-zero-monaco-2026-10-30.sql`) ; les autres circuits et les pilotes n'ont pas
bougé. À refaire ainsi chaque fois qu'un circuit change de tracé en prod.

### Le plancher : trente secondes, et un banc qui le vérifie

Le serveur refuse tout temps sous **trente secondes**, pour tous les circuits et toutes les voitures.
Un seul nombre, dans `supabase/functions/record/index.ts`.


### Déployer la fonction serveur

`tools/deploie.sh [nom]` — par défaut `record`. Le code de la fonction vit dans le dépôt, mais
l'écrire ne la met pas en ligne : tant qu'elle n'est pas déployée, c'est l'ancienne version qui
décide, et un changement de règle ne se voit nulle part. C'est arrivé avec le plancher des temps :
la constante était à 30 s dans le fichier et les anciens planchers par paire tournaient encore.

**Le jeton ne se tape pas dans le dépôt.** `SUPABASE_ACCESS_TOKEN` se pose dans les réglages de
l'environnement cloud, et une nouvelle session le reçoit. C'est un jeton **personnel** : il vaut pour
tout le compte, tous projets confondus, et Supabase n'en propose pas de plus étroit pour déployer.
Il se révoque sur la même page que celle où on le crée, ce qui est la seule chose à retenir.

Le script existe pour les trois oublis qui coûtent une minute chacun à chaque fois : le numéro de
projet, le jeton au bon endroit, et le CLI qui n'est pas installé dans le conteneur — il passe par
`npx`, parce qu'une dépendance installée dans l'image serait à remettre à jour sans que personne ne
le voie.

Ce que le déploiement ne dit pas : que la fonction accepte un vrai temps. Elle exige un jeton Google,
donc un navigateur et un vrai compte ; il faut poser un tour dans le jeu pour le vérifier.

Il y avait avant une table de 108 minimums, un par couple circuit/voiture, chacun mesuré par un banc
qui rejouait le couple trois fois. C'était plus juste, et ça coûtait vingt-cinq minutes de calcul
après tout changement de tracé, de physique ou de voiture, plus une ligne à ne pas oublier à chaque
voiture ajoutée — un oubli qui s'est déjà produit, et **tout temps en 935 était rejeté** sans que
rien ne le signale.

**Ce qu'on y gagne et ce qu'on y perd, dit franchement.** Le tour le plus rapide que la physique
autorise, sur le plus favorable des 108 couples, est de 55,8 s — au Red Bull Ring en 787B. Trente
secondes passent donc sous tout ce qui est atteignable avec 86 % de marge, et ne refuseront jamais un
tour réel, qui est le seul défaut qu'un plancher ne doit pas avoir. En échange, un plancher au plus
juste refusait un temps inventé de 60 s ; celui-ci le laisse passer. Il arrête les valeurs absurdes,
pas les valeurs plausibles.

**`tools/plancher.js` reste, et vérifie cette phrase.** Il mesure les 108 couples et dit de combien
le plus rapide passe au-dessus de la constante ; il sort en erreur si la marge disparaît. Deux bornes
par couple, on garde la plus haute : la **borne physique** (longueur / vitesse de pointe) est
incontestable mais large, la **borne mesurée** est le meilleur tour de l'IA en « cauchemar » — qui
triche déjà de 30 % d'adhérence — moins 15 %.

La liste des identifiants de circuit et de voiture reste, elle, dans la fonction serveur. La table
des planchers en tenait lieu : un couple absent était refusé. Sans elle, n'importe quelle chaîne de
quarante caractères minuscules serait devenue un circuit, et le tableau mondial se serait rempli de
lignes qu'aucun écran n'affiche.

#### Ce que le banc avait appris en route, et qui reste vrai

**Il rendait un résultat différent à chaque exécution.** Le pilote automatique part avec un décalage
tiré au hasard et porte un bruit de conduite : l'écart entre deux exécutions valait **0,34 % en
médiane et montait à 7,4 %**. Le hasard est donc reproductible — graine fixe, affichée en tête de
sortie — et chaque couple est joué trois fois, dont on garde le meilleur tour.

**Chaque couple repart de sa propre graine**, dérivée du nom du circuit et de celui de la voiture. Un
flux unique pour les 108 mesures les rendait solidaires : relever Monza décalait le tirage de tous les
circuits joués ensuite, et **106 lignes sur 108 changeaient** alors que neuf circuits n'avaient pas
bougé d'un millimètre. Regrainé par couple, le relevé du Mans n'a fait bouger que les neuf lignes du
Mans — ce qui se lit directement.

**Ce défaut était resté invisible parce que la vérification ne vérifiait rien.** Pour contrôler que
les planchers n'avaient pas bougé, je comparais les lignes commençant par `(` — alors qu'elles
commencent par deux espaces puis `(`. Le filtre ne retenait aucune ligne, et la comparaison de deux
listes vides concluait « aucune différence ». Deux fois de suite, dans la même session, j'ai annoncé
des planchers inchangés sur la foi d'un `grep` qui ne lisait rien.

**Le banc a d'abord regardé douze circuits sans qu'une voiture démarre.** `playerAI` ne fait choisir à
la machine que la LIGNE : la voiture du joueur prend toujours son accélérateur de l'entrée. Les 108
planchers sont donc tombés sur la borne physique — et le banc les a écrits comme si de rien n'était.
Il calcule maintenant `aiThrottle` lui-même, et **refuse de conclure** si un seul couple n'a pas
bouclé.

### Une consigne sans porte

Les messages de refus disaient « reconnecte-toi » et ne donnaient rien à toucher. Le bouton
d'accueil ne s'affichait que pour qui n'est PAS connecté : un pseudo manquant côté serveur — où la
session est bien vivante — laissait le joueur devant une consigne et aucune porte. Les refus dont
le remède est une reconnexion portent maintenant le bouton ; les autres ne l'ont pas, parce qu'un
bouton qui ne répond pas au problème est pire que pas de bouton.

Le bouton SORT avant d'entrer. Une session périmée encore en mémoire aurait fait revenir le joueur
sur la même session morte, et le geste n'aurait servi qu'à l'y renvoyer.

Le compte se gère aussi depuis les réglages, dans les deux sens. Sans cette ligne, se déconnecter
était impossible et changer de compte demandait de vider le navigateur.

### Changer de nom, et ce que ça déplace

Trois choses portent un nom, et elles ne le portent pas de la même façon.

**Les records locaux ne le portent pas du tout.** Ils sont rangés sous `circuit|catégorie|voiture`,
jamais sous le pseudo : un renommage ne leur fait rien, et c'est voulu — ce sont les temps de cet
appareil, pas ceux d'une étiquette.

**Le compte mondial est le compte Google, pas le nom.** La table `pilotes` a pour clé `auth.uid()`,
donc renommer déplace l'étiquette sans toucher l'identité : les records restent attribués, et le
prochain temps envoyé inscrit le nouveau nom. Un index unique sur `lower(pseudo)` garde les noms
distincts — un nom déjà pris par un autre compte renvoie `pseudo_pris`, et ce refus arrive au
moment de l'envoi d'un temps, pas au moment du renommage.

**Un renommage suit le joueur sur ses anciens records.** Le nom est recopié dans `records` à la pose
du temps, ce qui permet d'afficher le tableau mondial d'une seule lecture, sans jointure — mais une
copie se périme. Le joueur voyait son ancien pseudo sur les records déjà en base et le nouveau sur
les suivants : le même pilote sous deux noms, ce qui est pire qu'un nom dépassé, parce que ça
ressemble à deux personnes. La fonction serveur remet donc les siennes à jour, les siennes seulement
(`auteur` est l'identité vérifiée), et seulement lorsqu'elles diffèrent — donc jamais dans le cas
courant. Une erreur là n'arrête pas l'envoi : le temps compte plus que l'étiquette.

**Le champ des réglages n'écrit plus à la frappe.** Il enregistrait à chaque lettre, et le
garde-fou vivait sur `change`, qui remet le champ à la valeur sauvegardée quand la saisie ne vaut
rien — sauf que cette valeur venait d'être écrasée. Effacer son nom lettre par lettre enregistrait
le dernier morceau encore valide : « Bruno42 » devenait « Br », sans que rien ne le signale.
Effacer jusqu'au bout enregistrait le vide, et le retour au menu redemandait son nom au joueur comme
s'il venait d'arriver. Le nom s'écrit maintenant quand on QUITTE le champ, et seulement s'il en est
un ; on ne perd rien, puisque partir d'un champ c'est le quitter.

Le test ne voyait pas ce défaut parce qu'il n'envoyait qu'un `change` : un joueur ne pose pas un
champ vide d'un coup, il efface lettre par lettre, et chaque lettre envoie un `input`.
`tools/e2e-nom.js` efface donc à la touche, et vérifie aussi qu'un vrai renommage passe toujours.

### Ce qui se casse, et ce qui ne doit pas casser

`tools/e2e-mondial.js` sert les réponses lui-même. Un essai branché sur le vrai Supabase mesurerait
Supabase : il tomberait à la première coupure, dépendrait de ce que contient la base ce jour-là, et
ne saurait pas fabriquer les cas qui comptent. Il vérifie que l'écran se peint **avant** la réponse
— attendre le réseau rendrait un menu hors-ligne inutilisable — que la colonne se remplit en face
de la bonne voiture, qu'une panne laisse les temps locaux et des tirets sans rien jeter, et qu'on ne
repart pas en boucle : `records()` est rappelé à chaque rendu et l'arrivée des temps déclenche un
rendu, donc sans garde-fou la réponse relance la requête, indéfiniment.

## Le multijoueur, mesuré

### Rien ne mesurait le réseau

`tools/e2e-duo.js` remplace WebRTC par un canal de diffusion local et éprouve tout ce qui vit
AU-DESSUS du transport — le salon, les places, le gel de la grille, la reprise chez l'invité. Il ne
voit ni latence, ni gigue, ni perte, ni débit. On améliorait donc à l'aveugle le seul endroit du
jeu dont personne ne connaissait les chiffres.

`tools/net-banc.js` les donne. Le transport reste un double — on ne peut pas exiger d'un essai
qu'il trouve un annuaire public et deux NAT à traverser — mais les DÉFAUTS sont réels et imposés :
chaque message part avec un retard tiré au sort autour d'une moyenne, et une fraction est jetée.
C'est ce que fait un réseau mobile, et c'est ce qu'il fallait pouvoir faire varier.

Quatre chiffres en sortent, et chacun répond à une question qu'on se posait sans y répondre : la
**montée de l'hôte** (tient-elle dans une voie montante 4G ?), le **retard du pouce** entre l'appui
et le mouvement de sa propre voiture, la **saccade** chez l'invité qui ne simule rien, et le plus
long **silence** qu'il subit.

**Le double doit facturer comme WebRTC.** Un canal de diffusion poste une fois pour tout le monde,
là où le vrai transport boucle sur ses connexions et envoie à chacune. La première version comptait
un envoi par message : elle annonçait 0,24 Mbit/s là où le réseau en voit sept fois plus. Un banc
qui se trompe d'un facteur sept sur la seule grandeur pour laquelle il existe est pire qu'une
absence de banc, parce qu'on le croit.

### Le relais entre invités ne sert à rien en course

L'hôte renvoie la présence de chacun à tous les autres, pour que le salon soit complet partout. Une
fois la course partie, ça ne sert plus : l'hôte est seul à simuler, donc aucun invité n'a que faire
de l'accélérateur d'un autre invité. Le relais coûte pourtant en N² quand les instantanés ne
coûtent qu'en N, si bien qu'il finit par dépasser ce qu'il accompagne.

Il s'éteint donc au coup d'envoi et se rallume au drapeau. `--relais=1` rejoue l'ancien
comportement : un gain qu'on ne peut pas remettre à zéro n'est pas un gain mesuré, c'est un gain
raconté. Mesuré à 60 ms d'aller, ±20 de gigue et 2 % de perte :

| joueurs | relais allumé | relais éteint | écart |
|---|---|---|---|
| 2 | 0,16 Mbit/s | 0,16 Mbit/s | — |
| 4 | 0,71 | 0,55 | −23 % |
| 6 | 1,53 | 0,99 | −35 % |
| 8 | **2,73** | **1,56** | **−43 %** |

### Trois pièges du banc lui-même

**Le dessin fausse tout.** Huit onglets qui peignent chacun un canevas à soixante images par
seconde dans le même conteneur, ce n'est plus un banc réseau mais un banc de processeur graphique :
la première série annonçait 378 ms de retard au pouce et 8,8 m de saccade à huit joueurs, ce qui
n'avait aucun rapport avec le réseau. Le pinceau s'arrête pendant la mesure ; la simulation, la
couche réseau et l'extrapolation tournent toujours.

**Chromium bride les onglets en arrière-plan** : `requestAnimationFrame` y tombe à presque zéro, et
avec deux écrans un seul peut être devant. Trois drapeaux de lancement l'éteignent, dans le banc
comme dans `e2e-duo.js`.

**Un premier argument qui n'est pas un nombre.** Les essais du dossier prennent un dossier de
sortie ; `e2e-duo.js` prenait un nombre de secondes. Lancé dans une boucle qui passe le même
argument à tous, il recevait `NaN`, donc une boucle d'échantillonnage dont la condition d'arrêt
était vraie dès la première image : zéro mesure, et un échec qui ressemblait à une régression du
jeu. Il tombe désormais sur sa durée par défaut, et une série vide est un ÉCHEC nommé plutôt
qu'une exception obscure six lignes plus bas.

**`tools/e2e-net.js` ne passait plus depuis le nom obligatoire** : il posait le nom APRÈS
l'écran-titre, donc trop tard — le jeu avait déjà affiché l'écran du nom à la place du menu, et
l'essai attendait un bandeau qui ne viendrait jamais. Il n'était dans aucune de mes séries, ce qui
est exactement pourquoi il faut les lancer toutes.

### L'instantané en octets, et ce qui ne bouge plus

581 octets de JSON par image, trente fois par seconde, vers chacun des sept invités. `js/paquet.js`
en fait 214 — **2,71 fois moins**, mesuré sur 11 784 instantanés de vraies courses.

**La forme de l'instantané n'a pas bougé.** `Race.snapshot()` rend toujours son tableau de nombres
et `Race.applySnapshot()` le relit tel quel ; le codec ne fait que traduire. Un encodage glissé dans
la simulation aurait mêlé deux sujets — ce qu'on transmet et comment — et toute erreur de
quantification serait devenue une erreur de physique, invisible et impossible à isoler. Ici elle
reste une erreur de transport, qu'un aller-retour suffit à mesurer.

**Trois mesures ont dicté le format, aucune n'a été supposée.** Les plages réelles sur 8640
instantanés et douze circuits, qui ont montré que quatre champs débordaient l'entier court en ×100.
L'étendue du plus grand circuit, 1531 px au Mans, qui fixe l'échelle de x et y. Et la plus grande
sortie de route, 21,2 px sur douze courses complètes, qui dit que la marge de 1282 px la couvre
soixante fois.

**Une économie tentante, mesurée puis rejetée.** `track.pos(s, lat)` sait retrouver x et y, ce qui
aurait économisé quatre octets par voiture. Sur 72 992 relevés d'une voiture sur la piste, l'écart
moyen vaut 0,011 px — mais le pire monte à 8,9 px. Une voiture posée neuf pixels à côté est une
voiture dans le décor.

**Ce qui ne change plus ne repart plus à chaque image.** La présence transportait trente fois par
seconde la grille complète et les réglages de la table, figés depuis le coup d'envoi — plus
d'octets que l'instantané lui-même. Ils repartent une fois par seconde : la réparation automatique
survit, vingt-neuf envois sur trente disparaissent.

Deux pièges, tous deux attrapés par les essais. `presence()` FUSIONNE ce qu'on lui donne puis envoie
l'ensemble : omettre un champ le laisse partir quand même. Il faut le mettre à `null` pour qu'il
disparaisse — une première version se contentait d'envoyer moins et ne changeait rien sur le fil.
Et les deux premières secondes de course partent complètes sans exception : c'est la fenêtre où
chaque invité attend la grille de l'hôte pour geler la sienne, et l'alléger dès la première image
faisait geler trois grilles différentes à quatre écrans.

### « Liaison perdue » alors que personne n'avait encore rien dit

Au départ d'une course en ligne, l'invité affichait « liaison perdue avec l'hôte », puis tout se
mettait à marcher. La liaison allait très bien. L'hôte construisait son circuit, décodait ses
vignettes de voiture et téléchargeait ses prises de moteur — plusieurs secondes pendant lesquelles
il n'a rien à envoyer — et le compteur de silence de l'invité, parti au coup d'envoi, franchissait
ses deux secondes avant le premier instantané.

Un message faux coûte plus cher qu'une attente : il envoie chercher un problème de réseau là où il
n'y en a pas, et il décrédibilise le vrai message le jour où la liaison tombe pour de bon.

**Deux corrections, et la seconde seule n'aurait pas suffi.** Le silence ne se compte plus avant le
PREMIER instantané : tant que rien n'est jamais arrivé, il n'y a pas de perte à mesurer. Et le
décompte ATTEND que chaque écran ait annoncé qu'il a fini de charger — sinon la course part sans
celui qui travaille encore, et il la rejoint en retard.

Ce qu'on attend : les vignettes de voiture, qui se décodent image par image et font apparaître une
voiture au milieu de la ligne droite quand elles arrivent tard ; et les prises de moteur, plusieurs
mégaoctets, mais seulement si le son est allumé — retenir la table pour un téléchargement dont on
ne fera rien punirait un réglage que le joueur a justement coupé.

**La barrière a une sortie**, parce qu'une barrière sans échappatoire est un blocage : passé douze
secondes, on part sans celui qui n'a pas répondu. Et l'attente se compte sur la GRILLE gelée au coup
d'envoi, pas sur les présences du moment : un écran momentanément silencieux disparaîtrait de la
liste et serait compté comme prêt, ce qui reviendrait à lever la barrière pour celui-là même
qu'elle protège.

Les feux arrêtés sans un mot sont indiscernables d'un jeu bloqué : l'écran annonce donc
« Chargement… 2 / 4 prêts » à leur place.

`tools/e2e-charge.js` reproduit le défaut plutôt que de vérifier le correctif : il retarde
délibérément le premier instantané de l'hôte de cinq secondes — deux fois et demie le seuil — et
regarde ce que l'invité annonce. Il fabrique aussi un retardataire qui n'existe nulle part, sans
quoi le contrôle de l'échappatoire partirait de zéro et ne prouverait rien.

### La même barrière en solo, et l'invité qui n'en savait rien

La barrière était née du multijoueur, donc posée derrière un test `online`. En solo la course
partait pendant que les vignettes se décodaient et que les mégaoctets de prises arrivaient : on
démarrait au silence, le son s'allumait au deuxième virage. Le défaut était le même, seul le témoin
manquait — personne ne crie « liaison perdue » à un joueur seul.

Elle tient donc le décompte dans les trois cas, avec la même échappatoire de douze secondes. Et
l'invité annonce désormais SON chargement : il ne tient pas le décompte, celui de l'hôte lui arrive
tout fait, et quand l'hôte retenait, l'invité voyait des feux arrêtés sans un mot — le silence
d'avant, déplacé d'un écran.

**« Pas encore » et « jamais » devaient cesser de se ressembler.** Deux attentes pouvaient ne jamais
finir : une illustration de voiture dont le fichier manque laissait `topReady` faux pour de bon, et
un téléchargement de prises qui échoue laissait `pret` faux pour de bon. Tant que ces réponses ne
servaient qu'à choisir un dessin de repli, personne ne l'avait vu ; dès qu'un décompte s'y adosse,
les deux coûtent douze secondes d'attente à chaque course, pour un fichier qui n'arrivera pas. Une
image qui échoue se marque donc comme telle, et `audio.pretAJouer()` répond « rien à attendre »
dans les trois cas qui s'y ressemblent : son coupé, moteur jamais démarré faute de geste,
téléchargement perdu.

`tools/e2e-charge-solo.js` retient d'abord une vignette, puis **le son seul** — sans ce second
contrôle le premier ne prouve qu'une moitié, les prises ayant tout le temps d'arriver pendant que la
vignette retient la course. Il lit ensuite les textes réellement peints sur la toile, parce qu'une
barrière muette est le défaut d'avant sous un autre nom, et il vérifie qu'à l'instant où la course
passe en « racing » les prises sont chargées — c'est la demande, et c'est la seule mesure qui la
vérifie.

### Deux dessins sous une voiture, et ce qu'ils coûtent vraiment

Sous la voiture, à l'écran, on en voit une seconde : plus sombre, décalée. C'est son ombre, et la
question est légitime — deux dessins au lieu d'un, est-ce que ça pèse ?

`tools/calques.js` chronomètre `_drawCar` lui-même et compte les `drawImage` en interceptant le
contexte — une moyenne d'images par seconde diluerait dix voitures dans tout le reste de la scène.
Sur la 935, processeur bridé quatre fois pour ressembler à un téléphone :

| | dessins / voiture | ms / voiture |
|---|---|---|
| avec l'ombre | 2 | 0,043 |
| sans l'ombre | 1 | 0,044 |
| *(l'empilement isométrique, depuis retiré)* | *20* | *0,359* |

**L'ombre ne coûte rien de mesurable** : l'écart est de −0,001 ms, sous le bruit de la mesure. Sa
silhouette est gravée une fois par modèle et gardée ; la redessiner, c'est un quadrilatère texturé
de plus. Et elle n'a rien à voir avec la latence de commande, qui se joue dans la chaîne
appui → physique → affichage, pas dans le nombre de quadrilatères.

La troisième ligne est celle qui a décidé du sort de la vue inclinée : dix fois le dessin à plat,
soit 3,6 ms par image à dix voitures sur une machine bridée. Elle est gardée ici comme mesure, pas
comme état des lieux — ce chemin n'existe plus.

**Le banc a d'abord menti, et de la pire façon.** Sa première passe portait seule le prix du
démarrage — la gomme qui s'étale, les silhouettes qu'on grave, les planches qui finissent
d'arriver — et sortait 65 ms d'image médiane contre 30 pour la suivante. Le coût par voiture, lui,
ne variait que de 0,01 ms : c'était l'ordre des passes qu'on mesurait. Une passe de chauffe est donc
jetée avant les quatre autres. Sans elle, le banc attribuait trente-cinq millisecondes à l'ombre
qu'on examinait.

### La voie montante de l'hôte, d'un bout à l'autre

| | 2 | 4 | 6 | 8 joueurs |
|---|---|---|---|---|
| au départ | 0,16 | 0,71 | 1,53 | **2,73 Mbit/s** |
| relais coupé en course | 0,16 | 0,55 | 0,99 | 1,56 |
| instantané en octets | 0,10 | 0,35 | 0,70 | 1,14 |
| champs figés à 1 Hz | 0,06 | 0,20 | 0,37 | **0,54 Mbit/s** |

Cinq fois moins à huit joueurs, et confortablement sous ce qu'une 4G faible accepte en montée.

## Numéro de version

Le menu porte en bas le numéro du build et sa date — `v0.15.0 · 2026-09-23`. Ce n'est pas de la
décoration : le jeu est une poignée de fichiers statiques servis depuis une branche, et GitHub
Pages comme le navigateur en gardent des copies. Sans ce numéro, « est-ce que ce que je regarde
est bien ce qui vient d'être poussé ? » n'a pas de réponse depuis l'écran — on recharge, rien ne
bouge, et rien ne distingue un déploiement qui n'a pas eu lieu d'un cache qui n'a pas expiré.

```
node tools/bump.js [patch|minor|major]     # patch par défaut
```

Deux choses bougent ensemble, et c'est le but. Le numéro de `js/version.js` est ce que le menu
affiche, donc une capture d'écran dit de quel build elle vient. Le `?v=` ajouté à chaque script et
à la feuille de style est ce qui **force** le navigateur à aller rechercher les fichiers — sans
lui, le numéro change dans les sources et personne ne le voit jamais, ce qui est exactement la
panne que tout ceci sert à détecter.

À lancer avant de pousser une modification visible.

## Outils de développement

```
node tools/sim.js [catégorie|all] [circuit|all] [easy|medium|hard] [marge]        # courses IA sans navigateur
NODE_PATH=$(npm root -g) node tools/e2e.js <dossier> [largeur] [hauteur]          # parcours du jeu + captures
NODE_PATH=$(npm root -g) node tools/e2e-editeur-panneaux.js                     # éditeur : onglets, panneaux et règle (serveur sur 8770)
NODE_PATH=$(npm root -g) node tools/e2e-editeur-trajectoires.js                 # éditeur : trajectoires sur la piste retouchée (serveur sur 8770)
NODE_PATH=$(npm root -g) node tools/e2e-lignes.js [dossier]                       # éditeur de lignes : ce qu'on voit est ce qui se joue
NODE_PATH=$(npm root -g) node tools/e2e-panneaux.js                              # les panneaux repris a la main, de l'editeur jusqu'en course
tools/deploie.sh [record]                                                        # met la fonction serveur en ligne (jeton dans l'environnement)
node tools/plateau-banc.js [--sim]                                               # l'équilibre du plateau, et ce que chaque voiture coûte à piloter, en pneus
node tools/difficulte.js [catégorie]                                             # l'ancien banc des pneus, hors d'usage (voir « Quatre catégories »)
NODE_PATH=$(npm root -g) node tools/e2e-workshop.js <dossier>                      # import de sprites → course
node tools/step.js <circuit> <catégorie> [marge] [-v]                             # suivi de ligne d'une voiture seule
node tools/sweep.js '[{},{"yawK":4}]'                                             # balayage des réglages physiques
node tools/jump.js <circuit> <catégorie> <marge>                                  # continuité du déplacement
node tools/cotes.js [circuit|all]                                                 # les lignes sont-elles du bon côté, et écartées ?
node tools/curseur.js [circuit|all]                                              # le curseur envoie-t-il la voiture du côté annoncé ?
node tools/line.js [circuit|all] [catégorie] [-v]                                # ce que vaut une trajectoire
node tools/corner.js [circuit|all] [catégorie] [marge] [-v]                      # vitesse réelle contre vitesse théorique, virage par virage
node tools/diff.js [circuit|all] [catégorie] [-sans-elastique] [-table=…]         # ce que valent vraiment les trois difficultés
node tools/models.js [catégorie] [marge]                                          # l'ancien banc, faussé par Monaco (999 s) : préférer plateau-banc.js
NODE_PATH=$(npm root -g) node tools/e2e-moteur.js                                 # le moteur dans le jeu : prises, rupteur, mélangeur, saturation
NODE_PATH=$(npm root -g) node tools/e2e-splash.js [dossier]                       # l'écran-titre, sur téléphone et sur bureau
NODE_PATH=$(npm root -g) node tools/e2e-menu.js [dossier]                         # menus : alignement, navigation, sélections, formats
NODE_PATH=$(npm root -g) node tools/e2e-pause.js [dossier]                        # le bouton pause en course, sur quatre formats d'écran
node tools/bump.js [patch|minor|major]                                            # numéro de version + cassage du cache
node tools/net-owned-test.js [circuit]                                          # propriété locale, pertes, contacts, tours, clôture
node tools/room-message-test.js                                                 # transport adressé et congestion
NODE_PATH=$(npm root -g) node tools/e2e-local-physics.js                          # trois pilotes, ping et freinage sous latence
node tools/netsim.js <circuit> [secondes] [perte %] [format]                      # deux écrans en réseau, sans navigateur
NODE_PATH=$(npm root -g) node tools/e2e-net.js <dossier> [format]                 # deux onglets, une table, une course
NODE_PATH=$(npm root -g) node tools/e2e-duo.js [secondes] [--joueurs=8] [--perte]  # jusqu'à huit écrans : grille, aiguillage des appuis, régularité
NODE_PATH=$(npm root -g) node tools/arrow.js <circuit>                            # sens des flèches des panneaux
python3 tools/topcar.py <image> <id du modèle> [--nose=left]                      # voiture vue de dessus
python3 tools/pickcar.py <image> <id du modèle> [--tol --peel]                    # voiture en trois quarts, pour le menu
python3 tools/engineloop.py <prise.wav> <boucle.wav>                             # boucle moteur sans couture
node tools/enginedemo.js <id> <sortie.wav> [secondes] [--synthese]               # une accélération à écouter
node tools/moteur-banc.js                                                        # le volant d'inertie, sans une note de son
node tools/usure.js [circuit|all] [catégorie]                                     # ce que coûte un train de pneus, ménagé ou attaqué
python3 tools/boucles.py sounds/six-inline/*.wav                                  # où boucler dans une prise, sans réencoder
node tools/e2e-gauges.js                                                         # les cadrans : chiffre et arc d'accord, aucun plein
NODE_PATH=$(npm root -g) node tools/e2e-charge.js                                 # la barrière de chargement en ligne, et le faux « liaison perdue »
NODE_PATH=$(npm root -g) node tools/e2e-charge-solo.js                            # la même en solo : vignettes, son, sortie, message à l'écran
NODE_PATH=$(npm root -g) node tools/calques.js [voiture] [--bride=4]              # ce que coûte chaque couche dessinée sous une voiture
NODE_PATH=$(npm root -g) node tools/perf.js [voiture] [secondes] [--bride=4]      # images par seconde en course, et la queue de la distribution
NODE_PATH=$(npm root -g) node tools/reseau.js [--racine=.] [--debit=4] [--rtt=60] # ce qu'une course telecharge, et le temps jusqu'au feu vert
NODE_PATH=$(npm root -g) node tools/e2e-son-relance.js                            # le son survit-il a une deuxieme course ?
node tools/sortie.js                                                              # vibreur, tour annule, penalite : les trois etages de la regle
node tools/coupe.js [--fenetre=400]                                               # ce qu'une coupe peut rapporter, au plus
NODE_PATH=$(npm root -g) node tools/e2e-livree.js [dossier]                       # plusieurs livrees par voiture : le clic, la memoire, le fichier charge
NODE_PATH=$(npm root -g) node tools/e2e-categories.js [dossier]                  # les trois catégories : filtre, grille de l'IA, reprise de sauvegarde, table réservée
node tools/serveur-listes.js                                                     # les listes blanches du serveur des records sont-elles celles du jeu ?
NODE_PATH=$(npm root -g) node tools/dessins-voitures.js [id…] [--planche=x.png]     # les vues de dessus SVG des douze voitures ajoutées avec les catégories
python3 tools/calibre.py <fichier.png...> [--largeur=420]                         # une illustration deja detouree, ramenee a la taille affichee
python3 tools/prises.py <fichier.wav...> [--bits=16] [--essai]                    # les prises de moteur, du flottant 32 bits a l'entier 16
python3 tools/tracer.py <carte.svg> [--points=600] [--decimales=3] [--depart=auto]  # un chemin SVG vers la liste de points d'un circuit
python3 tools/releve.py --bbox=s,o,n,e --depart="<voie>" --longueur=<m> [--passerelles] [--tunnels]  # un circuit releve dans OpenStreetMap
node tools/fiches.js                                                             # les vitesses du jeu face aux vraies, et l'ordre du plateau
NODE_PATH=$(npm root -g) node tools/e2e-remise.js                                 # la remise a zero des temps : efface une fois, et une seule
```

`tools/line.js` mesure une trajectoire sans faire intervenir de pilote : sa longueur, son rayon
minimal, et le tour qu'elle donnerait à une voiture qui la suivrait exactement à la limite. C'est le
nombre qu'une trajectoire idéale existe pour abaisser, et la seule façon honnête de dire si une
modification du générateur a aidé — un temps de simulation mélange la qualité de la ligne et
l'aptitude du pilote automatique à la suivre. Avec `-v`, l'outil nomme aussi le point le plus serré
et montre les décalages autour : un vrai virage serré a des voisins qui s'accordent, un pli non.

`tools/netsim.js` et `tools/e2e-net.js` remplacent le transport WebRTC par une boucle locale —
l'annuaire public n'est pas joignable depuis une machine de test, et ce n'est pas lui qu'il faut
éprouver. Tout ce qui est au-dessus est le vrai code : le salon, la boucle de l'hôte, les
instantanés, la course. Le premier mesure l'écart entre l'écran de l'hôte et celui de l'invité en
faisant tomber une part des messages ; le second ouvre deux onglets qui se trouvent, se déclarent
prêts et courent ensemble.

`marge` multiplie la vitesse de passage en courbe visée : ≤ 1 la voiture reste sur sa ligne, 1,1–1,2 elle
glisse visiblement, au-delà elle part.

## Relever un circuit

Les douze tracés ont été posés à la main et ne ressemblaient que de loin aux vrais circuits. Deux
sources s'offrent pour faire mieux, et elles ne valent pas la même chose.

**Une carte de Wikipédia est un SCHÉMA.** `tools/tracer.py` lit la ligne médiane dans le `d` d'un
chemin SVG (m/l/h/v/c/s/z), échantillonne les Béziers, rééchantillonne à pas constant, oriente la
boucle et imprime le bloc `pts:`. Monza a d'abord été relevé ainsi. Le résultat donne la silhouette
juste et des rayons faux : la carte dessinait les quatre virages de la Variante del Rettifilo —
entrée, deux apex, sortie — avec **une seule courbe de Bézier**, dont le point le plus serré revenait
à 12 m de rayon sur le vrai circuit. L'outil reste dans le dépôt : il sert là où rien n'est relevé.

**OpenStreetMap est un RELEVÉ.** `tools/releve.py` lit l'API d'OpenStreetMap, enchaîne les voies du
circuit bout à bout et produit le même bloc `pts:`. Il se vérifie seul : la boucle doit se refermer,
et sa longueur tomber sur la longueur officielle. **5 794 m relevés contre 5 793 m annoncés** à
Monza ; l'outil affiche les deux et refuse une boucle ouverte ou un écart de plus de 2 %. Le même
Rettifilo y fait 24 m de rayon, le double de ce que le schéma donnait. `tools/traces.py` porte la
table des onze circuits relevés et refabrique `js/traces.js` d'un coup.

Trois choses ont dû être apprises, chacune après un échec :

**La relation plutôt que les voies.** On cherchait d'abord les voies une à une, par leur étiquette
`highway=raceway`, puis par leur nom de rue pour les circuits en ville. Cela demandait de deviner
d'avance le nom OSM de chaque portion — et à Mount Panorama, une version de l'outil qui prenait seule
la première voie repartant du bon point a pris Hinton Road et s'est perdue en ville. OpenStreetMap a
déjà groupé le tour dans une relation `type=circuit` : « Circuit de Monaco » porte ses 42 voies, et
« Nürburgring Grand Prix Strecke » dit lequel des quatre tracés imbriqués on veut.

**Les embranchements s'essaient, ils ne se devinent pas.** Un circuit porte presque toujours
plusieurs tracés : Silverstone en a trois, Spa a sa boucle moto, le Nürburgring quatre. À chaque
fourche, l'outil explore les deux branches, garde les boucles fermées et rend celle dont la longueur
tombe le plus près de l'officielle. C'est la longueur annoncée qui tranche, pas un jugement sur un
nom de virage allemand.

**Overpass ne répond pas, l'API si.** La première version passait par Overpass, la façon habituelle
d'extraire une sélection. Sur onze circuits d'affilée, aucune des trois instances publiques n'a
répondu : délais dépassés, 504, connexions coupées. L'API de base rend 5 Mo en deux secondes ; elle
ne sait pas filtrer, mais elle ne tombe pas, et elle refuse au-delà de 50 000 nœuds — l'outil coupe
alors la boîte en quatre et recolle, ce dont Interlagos et Monaco ont besoin.

**Le Mans a longtemps manqué, et la faute en revenait à la recherche, pas à la base.** On ne cherchait
que les relations « type=circuit », et le Circuit de la Sarthe n'en est pas une : n'étant permanent
qu'en partie — les Hunaudières sont la D338 le reste de l'année — il est décrit en « type=route,
route=raceway ». On en a conclu qu'OpenStreetMap ne connaissait pas Le Mans, et on l'a tracé sur un
fond de carte de Wikimedia faute de mieux.

La relation existait depuis toujours : cinquante voies, `distance=13.626`, et jusqu'au nœud
`raceway=start-finish` qui marque la ligne. Assemblée, elle rend 13 612 m contre 13 626 annoncés —
0,10 % d'écart, le deuxième meilleur des douze. L'outil accepte désormais les deux étiquettes.

**Ce que la carte coûtait.** La silhouette était bonne — superposée au relevé, l'écart médian vaut
7 m sur un tour de 13,6 km — mais la ligne de départ, lue sur le dessin de la voie des stands, tombait
à huit kilomètres de sa place : la grille se formait vers Indianapolis. Une silhouette juste ne dit
rien de ce qu'on y pose.

**Le passage par l'image a été essayé d'abord, et abandonné.** Masque de couleur, fermeture
morphologique, amincissement de Zhang-Suen, marche sur le squelette : chaque étape a ses réglages, et
aucune ne dit quand elle s'est trompée. Sur 6 785 points de squelette, la marche n'en suivait que 295
avant de se perdre.

### Le sens, la grille et l'orientation : trois choses qu'on croyait déduire

**Les douze circuits tournaient à l'envers.** `aire()` était documentée « positive si la boucle tourne
dans le sens horaire à l'écran » — un carré parcouru droite-bas-gauche-haut, qui *est* le sens horaire
quand y descend, lui donne **−100**. Le test qui s'appuyait sur cette phrase retournait donc chaque
boucle. La fonction porte maintenant deux assertions exécutables plutôt qu'une phrase, et le sens de
course est **déclaré** par circuit : c'est une donnée vérifiable sur n'importe quelle carte, et
Interlagos et Mount Panorama tournent à l'inverse des dix autres, ce qu'aucune règle automatique
n'aurait pu trouver.

**La ligne de départ, par ordre de ce qui la sait le mieux.** Elle a demandé trois corrections, et
chacune a appris quelque chose.

1. **Le nœud balisé**, quand OpenStreetMap en porte un : `raceway=start-finish` *est* la ligne, pas
   une déduction. C'est la meilleure source et elle a mis du temps à être vue. Cinq circuits en ont
   un sur leur tour — Monaco, Silverstone, le Nürburgring, Le Mans, Zandvoort — et il corrige **532 m
   au Nürburgring**, 383 m à Zandvoort, 196 m à Silverstone. Il ne vaut que **sur le tour** : à Spa,
   le seul nœud de la boîte appartient à la piste de karting, et il est à vingt-neuf mètres de l'axe.
   Dix mètres suffisent à trancher, et c'est une mesure, pas un avis.
2. **La voie des stands, NOMMÉE.** On la cherchait avec `pit|box|stand`, et un circuit en porte
   souvent plusieurs : Spa a sa « Support Pit Lane » de l'ancien paddock, Silverstone en a cinq, le
   Nürburgring deux. La plus longue portion longée était à Spa celle de l'ancien paddock, si bien
   que **la grille se formait à Eau Rouge, à 78 % du tour de sa place**. La bonne voie est maintenant
   déclarée circuit par circuit, comme le sens et la longueur officielle : une donnée qu'on peut
   nommer ne se devine pas.
3. **Une position déclarée à la main**, « *voie*@*fraction* », pour le seul circuit où il n'y a rien
   à déduire : Mount Panorama passe par des rues publiques, sa voie des stands n'est pas relevée et
   il n'a pas de nœud. Sa grille se formait donc au milieu de **Conrod Straight**, à un kilomètre de
   sa place. Les voies du tour, elles, sont nommées — « Pit Straight » en fait partie — et il ne
   reste qu'à dire où tomber dessus : **13,7 %**, lu sur la carte de 51gt3.com où le damier est
   dessiné. C'est la seule valeur de la table qui vienne d'un dessin, et elle est la dernière.
4. **La plus longue ligne droite**, faute de tout le reste : juste à Monza, où la plus longue *est*
   la ligne droite des stands ; faux partout ailleurs. Plus aucun des douze n'en dépend.

**Le nombre de tours n'est plus une propriété du circuit.** Chacun des douze portait son `laps`,
écrit à la main. Multiplié par sa longueur, les douze donnaient entre 8,4 et 11,6 km — moyenne
10,1 : ce nombre ne disait rien du circuit, il disait « une course fait une dizaine de kilomètres »,
et le dire douze fois laissait douze occasions de se tromper. Un circuit dont on change la longueur
gardait son compte de tours et changeait de durée sans prévenir. Il se calcule donc : la distance
visée divisée par la longueur du tour, mise à l'échelle de la vitesse de la catégorie, puisque c'est
la **durée** qu'on veut constante. 11 500 m redonne **onze des douze** comptes d'origine ; seul Monza
passe de quatre tours à trois, et c'était lui l'exception. Un circuit de l'éditeur garde le sien :
là, c'est l'auteur qui décide.

Spa portait un `pitAt: 0.10` pour corriger une zone d'arrêt tombée dans un virage, conséquence de la
même erreur. Il est retiré : avec la ligne à sa place, le défaut — juste avant la ligne — retombe sur
la vraie voie des stands. `tools/stands.js` le dit sans ambiguïté : avec l'ancien décalage l'arrêt ne
se faisait **plus du tout**, et les douze circuits s'arrêtent de nouveau.

**L'orientation se mesure, elle ne se choisit pas.** Un relevé est orienté au nord ; une carte de
circuit ne l'est presque jamais, et on reconnaît un circuit à sa silhouette posée comme on l'a
toujours vue. `tools/orientation.py` superpose le tracé relevé à la carte connue et rend la rotation
qui les fait coïncider, avec le résidu qui dit si la superposition a vraiment eu lieu :

| circuit | angle | résidu | circuit | angle | résidu |
|---|---|---|---|---|---|
| Spa | 270,2° | 0,2 % | Monaco | 14,1° | 1,7 % |
| Red Bull Ring | 0,6° | 0,5 % | Interlagos | 47,3° | 3,3 % |
| Suzuka | 119,0° | 0,7 % | Laguna Seca | 251,1° | 3,9 % |
| Silverstone | 284,0° | 1,5 % | Mount Panorama | 238,5° | 5,1 % |
| Monza | 262,7° | 1,6 % | Zandvoort | 245,0° | 5,5 % |
| Nürburgring GP | 0,9° | 0,9 % | Le Mans | 258,7° | 3,0 % |

Le résidu n'est pas décoratif : à Laguna Seca, le plus long chemin du SVG n'était pas la piste, et
ses 15,2 % l'ont dit — un autre chemin du même fichier tombe à 3,9 %. Le Mans a servi de témoin :
tant qu'il venait de cette même carte, l'outil lui mesurait **0,0° avec 0,1 % de résidu**, ce qui est
la meilleure vérification qu'on puisse avoir — il retrouvait seul l'orientation d'origine. Relevé
depuis, il demande 258,7° et retombe à 0,2 % une fois posé. Le Nürburgring, mesuré
après plusieurs heures de 429 de la part de Wikimedia, ne demande que 0,9° : sa carte est à peu de
chose près orientée au nord, et c'est le seul des douze dont l'angle ne change presque rien.

Une rotation ne change rien à la course : c'est une isométrie, les longueurs et les rayons sont les
mêmes. Elle ne change que ce qu'on voit, au menu comme en piste.

### Trois décimales, et six cents points

`js/track.js` fait passer une spline **par** les points du tracé : un point posé un demi-mètre de
travers fait tourner la route, et la courbure qu'en tire le moteur vaut environ `2e/h²` — `e`
l'erreur sur le point, `h` l'écart entre deux points. Rapprocher les points sans gagner en précision
empire donc le résultat, et au carré. Mesuré sur un cercle de 2 900 m dont la courbure exacte vaut
2,17 pour mille :

| points | écart | 1 décimale | 2 décimales | 3 décimales |
|---|---|---|---|---|
| 180 | 16,1 m | 3,123 | 0,578 | 0,060 |
| 360 | 8,1 m | 13,726 | 1,578 | 0,131 |
| 720 | 4,0 m | 20,598 | 2,167 | 0,207 |

À une décimale, **le bruit dépasse le signal**. C'est ce qui faisait serpenter les lignes droites de
Monza et zigzaguer la ligne de freinage, qui se calcule sur la courbure. Les deux outils écrivent
donc six cents points à trois décimales : un virage de vingt mètres de rayon en reçoit une douzaine,
et le bruit reste dix fois sous la plus douce courbure d'un circuit. Sur le tour de Monza, le
serpentement des portions droites tombe de 0,58 à 0,27 pour mille.

### Un virage ne peut pas être plus court que la route n'est large

Les circuits du jeu font environ la moitié de leur taille réelle, alors que les voitures sont à
l'échelle 1. Une chicane de 12 m de rayon à Monza n'en fait donc plus que 6 ici, pour une route
restée large de 15 m : le bord intérieur passe de l'autre côté du centre de courbure et **se replie
sur lui-même**. Le rendu dessine une boucle, la physique lit une piste qui se retourne. Tant que les
tracés étaient dessinés à la main le défaut ne se voyait pas — personne ne dessine un virage aussi
serré. Un relevé, lui, rapporte la vraie chicane.

`Track.desserre` rouvre les virages plus courts que `demi-largeur / PLI_MAX` (0,85), et eux seuls :
un flot de raccourcissement de courbe pondéré par le dépassement, arrêté dès que la contrainte est
satisfaite. Il rogne l'apex et ne touche à rien d'autre. **Neuf circuits sur douze ne bougent pas
d'un millimètre**, leurs virages étant déjà plus larges que leur route ; les trois autres :

Sur les tracés relevés, qui rapportent les vrais rayons, il intervient sur onze circuits — et le
rayon minimal de chacun remonte juste au-dessus de ce que sa route autorise :

| circuit | rayon le plus court | demi-largeur |
|---|---|---|
| Monza | 9,2 m | 7,5 m |
| Spa-Francorchamps | 8,0 m | 7,0 m |
| Monaco | 7,2 m | 5,5 m |
| Zandvoort | 8,7 m | 6,5 m |
| Red Bull Ring | 9,0 m | 7,5 m |

Aucun des douze circuits n'a plus un seul mètre de bord replié.

### Ce que Monza a coûté

Sa géométrie vit dans `js/traces.js`, un fichier à elle, parce que c'est elle qui porte la licence de
la source et qu'une obligation qu'on ne sait pas délimiter finit par être soit ignorée, soit étendue
à tort. `LICENCES.md` dit d'où vient quoi et ce que ça exige — les données d'OpenStreetMap sont sous
ODbL : citer les contributeurs, et laisser `js/traces.js`, lui seul, sous la même licence.

La longueur reste celle du jeu, 2 900 m contre 5 793 m en vrai : c'est la FORME qui est juste, pas la
taille. Ce qui en dépend a suivi : les trois trajectoires et les panneaux de freinage sont regénérés
d'office, et les planchers ont été remesurés. Le tour de référence passe de 80,5 à 81,6 s — les
vraies chicanes sont plus lentes que le schéma. **Les records de tour de Monza ne veulent plus rien
dire** : ils ont été faits sur un autre tracé.

## Ajouter un circuit intégré

Ajouter une entrée dans `js/tracks.js` : une liste de points `[x, y]` formant une boucle fermée
(y vers le bas, le premier point sur la ligne droite de départ), la longueur cible en mètres, la largeur
et le nombre de tours de référence. Les trois trajectoires sont générées automatiquement. Un circuit
dessiné dans l'éditeur peut aussi être exporté en JSON et copié dans ce fichier.

La marche suivie pour Watkins Glen (0.52.77), le quatorzième :

1. **Le tracé**, relevé dans OpenStreetMap : une ligne dans la table de `tools/traces.py` (boîte,
   relation, longueur officielle, sens, angle, départ), puis `python3 tools/traces.py --insere <id>`,
   qui place ce seul circuit dans `js/traces.js` sans relire les autres — les relire prendrait
   OpenStreetMap tel qu'il est aujourd'hui, et un virage retouché depuis par un contributeur changerait
   des records. Le relevé doit tomber sur la longueur officielle (5473 m pour 5472) ; ajouter la ligne
   à `LICENCES.md`.
2. **L'entrée** de `js/tracks.js` : thème, vibreurs (`DRAPEAUX`), longueur du jeu (environ 0,55 de la
   vraie), largeur, voie des stands (`pitFrom`, `pitTo`, `pitAt`), décor (`implantation`,
   `passerelles`), et une ligne dans `CIRCUIT_STYLES`. Panneaux et bacs se calculent tout seuls.
3. **Le fond de la carte**, `art/interface/circuits/<id>.webp`, 960 × 640.
4. **Le serveur des records** : l'identifiant dans `supabase/functions/record/index.ts`
   (`node tools/serveur-listes.js` le vérifie), `LISTES_SERVEUR` relevé dans `js/mondial.js`, et la
   fonction redéployée (`tools/deploie.sh`) AVANT la publication en prod qui porte le circuit.
5. **Le nom**, dans `tools/noms-affichage.json` ; `tools/e2e-noms.js` compte les circuits.
6. **Les bancs** : `node tools/decor-banc.js <id>` (pas d'arbre sur la piste ni dans un bac),
   `node tools/niveaux-banc.js . medium <id>` (l'IA boucle sans sortir), `node tools/guide-banc.js`.

### Watkins Glen (0.52.77)

Le grand tour, avec le Boot et l'Inner Loop, relevé sur la relation « Watkins Glen Long Course » :
5473 m pour 3,4 miles. La carte de référence (LapMeta, fournie par Bruno) est orientée au nord, et le
relevé s'y superpose sans rotation. Ramené à 3000 m de jeu, 12 m de large, sens horaire.

**Le départ est déclaré** (`--depart-point`, nouvelle option de `tools/releve.py`) : la ligne droite
des stands porte le même nom que cinq autres voies du tour, et la voie des stands ressort après
The Ninety — déduite d'elle, la grille se formait entre le premier et le deuxième virage. Le damier de
la carte est à 43 % de la ligne droite en partant du virage 1. **La voie des stands** longe la ligne
droite par l'intérieur, de l'entrée relevée à 0,947 du tour jusqu'avant The Ninety : la vraie passe à
l'intérieur du 90°, qu'une voie parallèle ne sait pas suivre sans se replier.

**Le décor** vient d'OpenStreetMap là où il y est — tribunes en face des stands, au virage 1, dans les
Esses et au Fast Lefthander ; parkings de l'intérieur ; hangars ; la passerelle qui enjambe la ligne
droite — et des photos de Bruno pour le reste : des bois tout autour, le Boot au milieu des arbres, et
des camping-cars partout, le Glen étant célèbre pour ça. Un thème à lui (`glen`, js/render.js) : une
herbe d'un vert franc et des feuillus d'été, entre le parc pâle de Monza et le sous-bois des Ardennes.
Bancs : 1410 arbres, aucun sur la piste ni dans un bac ; l'IA en course (moyen et difficile, trois
catégories) sans une sortie ni un tête-à-queue ; le guide suivi à 0, 150 et 300 ms sans sortie.

**Le fond de la carte** est l'illustration générée par Bruno (0.52.81) : un virage bordé de vibreurs
jaunes et rouges et de rails bleus, la tour rouge, et le panneau « Camping Glenn — Virages inclus ! ».
L'original (1536 × 1024) est dans `art-src/circuits/watkins.png`, réduit en 960 × 640 dans
`art/interface/circuits/watkins.webp`. Le fond provisoire qui l'a précédé, dessiné en vectoriel par
`tools/fond-watkins.py` (source `art-src/circuits/watkins.svg`), reste dans le dépôt ; le script
n'écrit plus dans `art/interface/`.

**Les bacs à gravier reliés (0.52.78).** Les bacs tirés des virages s'y morcelaient : l'Outer Loop,
le haut du Boot et le Heel donnaient trois ou quatre lobes de sable séparés de quelques mètres, chacun
avec son bout de mur. « Relie-les pour faire de grands bacs à gravier » : `runoffJoinGap: 70`, la
fermeture de Monaco et de Bathurst, qui comble les creux de moins de 70 m entre deux bacs d'un même
côté. Elle ne touchait que les zones déclarées ; elle s'applique maintenant aussi aux bacs calculés
(`Track._joinRunoffs`), ce qui ne change rien aux autres circuits — aucun n'a l'option sans zones.

**Les vibreurs sont jaunes et rouges (0.52.80)**, comme les vrais — Bruno. Le profil graphique des
circuits (`CIRCUIT_STYLES`) imposait le rouge et blanc partout ; une ligne peut maintenant nommer
ses couleurs (`kerb`), et seul Camping Glen le fait.

**Le nom** : « Camping Glen », choisi par Bruno parmi six propositions (0.52.79) — le Glen est célèbre
pour ses campings autant que pour sa course.

### Voitures nettes sur écran Retina

Depuis la version 0.22.0, la résolution adaptative concerne le décor. Les voitures
sont dessinées à la densité native de l'écran, y compris ×3 sur un iPhone, puis composées par-dessus.
Les images de voitures, leur taille, le cadrage, la physique et les commandes sont conservés.
Les ponts et tunnels continuent de masquer les voitures qui passent dessous.

`node tools/e2e-resolution.js /tmp/slot-resolution` vérifie que les voitures restent identiques
pixel par pixel lorsque le décor passe de ×2 à ×1, sur téléphone Retina et sur bureau. Il vérifie
aussi la rotation et le passage sous/sur le croisement de Suzuka.

Le rendu Retina a un coût : dans le banc Chromium à densité ×3 et processeur ralenti ×4,
la mesure est d'environ 29 im/s contre 41 pour le rendu précédent. Ce banc simule la charge ;
il ne mesure pas Safari sur un iPhone réel.


### Élargir la chaussée dans un virage (éditeur recette, 0.52.24)

Dans `editor.html`, ouvrir **Décor → Largeur de piste**, choisir le circuit, puis **+ Élargir un virage**. Cliquer du côté à élargir dans le virage. Régler la largeur ajoutée en mètres (valeur négative pour rétrécir), la longueur de la zone et le côté gauche/droit dans le sens de circulation. Les transitions rejoignent la chaussée progressivement. La liste permet de reprendre aussi les élargissements déjà présents, notamment à Zandvoort.

**Enregistrer** applique la retouche sur ce navigateur ; **Fabriquer tracks.js** l'exporte pour l'intégrer au dépôt. Annuler et supprimer fonctionnent comme pour les autres outils. Le centre de piste et les trajectoires sauvegardées ne sont pas déplacés. Les barrières et dégagements calculés sont reconstruits ; les objets ou protections placés manuellement peuvent nécessiter une retouche si la chaussée élargie les rejoint. Les variantes locales restent hors records mondiaux.

Les élargissements `roadWidenings` font désormais partie des reprises enregistrées. Pour les circuits personnalisés, ils s'appliquent après la largeur déduite des trajectoires, afin de ne plus être écrasés par celle-ci. Contrôles : modification depuis l'interface, conservation du bord opposé, longueur de zone, rechargement, export, suppression/annulation, passage de la ligne de départ et circuit personnalisé. Le test complet des autres outils de décor passe également.


Depuis 0.52.25, **Élargir des deux côtés** crée deux zones pour le même virage. Choisir ensuite chacune dans la liste pour régler indépendamment sa largeur et sa longueur (par exemple +4 m à gauche et +7 m à droite). Pour une zone déjà créée, **Ajouter aussi le côté opposé** conserve la première et sélectionne l'autre ; si son pendant existe déjà sur le même secteur, il est sélectionné sans ajouter un doublon. Les deux côtés sont sauvegardés et exportés comme les autres élargissements.


Depuis 0.52.26, l'outil **Largeur de piste** permet de glisser les points de chaque bord de zone. Les points intérieurs changent la largeur et leur position le long du virage ; D/F règlent les extrémités en conservant un raccord à la largeur d'origine. **Maj+clic** dans la zone sélectionnée insère un point ; **Alt+clic** ou clic droit sur un point intérieur le supprime (au moins trois points conservés). Les points restent ordonnés pour éviter un contour replié. Le contour de contrôle suit le geste, la chaussée et son décor sont reconstruits au relâchement. Les points du côté opposé sont conservés ; Ctrl+Z annule le geste. Tests souris : déplacement, annulation, insertion et suppression.


### Contours des épingles — 0.52.27

Dans **Largeur de piste**, activer **Suivre le contour dessiné** sur une zone déjà enregistrée. Ce mode s'active aussi lorsqu'on déplace ou ajoute un point. Le calcul intersecte les normales de la piste avec les segments du contour : le bord ne se contente plus d'interpoler des décalages autour de l'ancien axe, qui pouvaient former une boucle dans une épingle. Les largeurs obtenues sont partagées par le rendu et la physique. Les anciens profils non retouchés conservent leur comportement.

**Ajouter un point sur ce bord** permet de cliquer entre deux points sans clavier ; glisser ensuite le nouveau point pour affiner la forme. Le raccourci Maj+clic reste disponible. Traiter gauche et droite séparément pour dessiner la chaussée entre les deux contours. Pour un contour qui traverse l'axe ou ne rencontre pas certaines normales du secteur, l'éditeur affiche un avertissement : des points intermédiaires ou un contour ajusté sont nécessaires ; les stations non représentables gardent le profil de largeur précédent. La largeur minimale par côté reste 2,5 m. Il ne s'agit pas d'un déplacement de l'axe central.

Validation géométrique sur les deux côtés du virage le plus serré de Monaco : toutes les stations testées se trouvent sur le contour dessiné à moins d'un centimètre, sans station manquante. Tests du bouton d'insertion, du glissement, de la sauvegarde et de l'export. Le dessin spécifique montré en capture est une retouche locale du navigateur : elle doit être rechargée dans l'éditeur puis passée en mode contour, elle n'a pas été remplacée dans le fichier des circuits.


### Lissage des bords — 0.52.28

**Courbe lissée**, dans Largeur de piste, arrondit le contour entre les points sans les supprimer. Le contrôle et la piste utilisent la même courbe. Un contour qui boucle ou qui ne peut pas être représenté sur l'axe actuel est affiché en rouge et n'est pas appliqué à la chaussée ; les points restent modifiables. Cela remplace le repli partiel sur les anciennes largeurs qui produisait des triangles. Voir [la reproduction sur le fichier Monaco fourni](docs/monaco-contours/README.md).

### Redessiner le tracé d'un virage — 0.52.29

Bruno voulait « modifier directement le tracé du virage en bougeant les points », et pas seulement
l'élargir. Jusqu'ici un bord dessiné se posait sur l'**axe d'origine** : chaque station cherchait,
le long de sa normale, où le contour la coupait. Un contour qui passait de l'autre côté de l'axe —
l'intérieur d'une épingle ramené vers l'extérieur — ne se laissait plus rencontrer dans l'ordre, et
la retouche était refusée. On ne pouvait qu'élargir.

**Les deux bords font maintenant la chaussée, et l'axe passe entre eux** (`Track._recentreBords`).
Les zones à contour qui se chevauchent forment un virage ; chaque côté y a un bord — le contour
dessiné là où il y en a un, le bord d'origine ailleurs. Les deux bords sont parcourus à la même
allure, l'axe passe entre les points appariés (exactement sur l'axe d'origine aux deux bouts, pour
se raccorder sans marche), puis trois passes le redressent : on reprend les bords le long de ses
normales, on le remet au milieu. Là où il tourne plus serré que la demi-largeur intérieure, on
l'adoucit jusqu'à ce que ses normales n'aient plus à se croiser avant le bord — sans quoi le coin
vif d'une épingle repartait en boucle. La boucle est rééchantillonnée au mètre ; trajectoires,
vibreurs, dégagements et barrières, construits après, suivent d'eux-mêmes.

- **Fidélité** : le bord construit suit le dessin à quelques centimètres sur une courbe douce, à
  17 cm au coin vif du contour Monaco fourni, à 33 cm sur une épingle redessinée de dix mètres.
- **Refus** : un virage dont les bords se recoupent pour de bon (boucle de plus de 2,5 m), ou dont
  la chaussée ne peut pas suivre le dessin à 1,5 m près — le contour Monaco reporté à l'intérieur,
  qui boucle sur lui-même — est refusé, le contour devient rouge et l'éditeur dit pourquoi. La
  chaussée précédente reste, et les autres virages retouchés aussi.
- **Les points restent posés sur l'axe d'origine** (`axeBase`), en fraction de tour et en écart au
  bord, et l'éditeur convertit ce qu'on déplace sur lui : sinon la poignée fuirait sous la souris,
  puisque déplacer un point déplace l'axe. Un point de contour peut passer jusqu'à 60 m de l'autre
  côté de cet axe ; le plancher de 2,5 m ne vaut plus que pour un simple élargissement.
- **Le tour change un peu de longueur**, et ce qui se repère en fraction de tour (panneaux,
  dégagements) glisse d'autant au pire : quelques mètres pour une épingle retouchée.
- **Sans contour, rien ne bouge** : les treize circuits sont identiques à l'octet près.

`tools/e2e-epingle-redessinee.js` prend l'épingle la plus serrée de Monaco, ramène son bord intérieur
quatre mètres au-delà de l'axe et écarte l'extérieur de six : retouche acceptée, axe déplacé de
5,6 m, bords à 9 et 33 cm du dessin, trajectoires dans la chaussée ; dans l'éditeur, un point tiré
deux mètres plus loin reste sous la souris ; en course, les neuf voitures de l'ordinateur bouclent
leur tour sans une sortie de piste.

### Les trajectoires dans l'éditeur de circuits — 0.52.30

« Je ne peux pas modifier les lignes sur le même tracé que l'éditeur pour tout modifier d'un coup. »
Les trajectoires avaient leur outil à part, `lignes.html`, qui construit le circuit du fichier sans
la reprise du décor : un virage redessiné dans « Largeur de piste » y gardait son ancien tracé, et
il fallait passer d'un outil à l'autre, chacun avec son enregistrement et son fichier.

**Le mode Décor de `editor.html` a maintenant un outil « Trajectoires ».** Corde, intérieure et
extérieure s'y modifient point par point, sur la piste que le jeu dessine — virages redessinés
compris : glisser un point, Maj+clic pour en ajouter un sur le segment le plus proche, Alt+clic ou
clic droit pour en retirer un, « Revenir au calcul » pour une ligne ou les trois. Les trois
trajectoires du jeu sont dessinées, celle qu'on modifie par-dessus avec ses points.

- **Mêmes données, même place** : trois listes de points de contrôle en unités de `pts`, rangées
  dans la base `lines` que le jeu et `lignes.html` relisent. À l'ouverture, l'outil prend celles
  du poste, sinon celles du fichier, sinon le calcul ; un point tous les vingt mètres.
- **Tant qu'on n'y a pas touché, ce sont celles du calcul** : elles suivent la piste retouchée — un
  virage redessiné les emporte avec lui. Le premier point déplacé les fixe.
- **Un seul « Annuler », un seul « Enregistrer », un seul « Fabriquer tracks.js »** pour le décor et
  les trajectoires ; « Revenir au fichier » oublie les deux.
- `lignes.html` reste pour les panneaux de freinage et la règle ; il ne voit pas la reprise du décor.

`tools/e2e-editeur-trajectoires.js` le vérifie à Monaco, par l'interface : virage redessiné et
trajectoires calculées qui le suivent ; un point glissé de trois mètres déplace la corde jouée ;
annulation, enregistrement, rechargement ; le jeu joue le virage et ses trajectoires ; le fichier
fabriqué porte les deux ; l'oubli efface les deux.

### Un seul éditeur, en quatre onglets — 0.52.31

À la demande de Bruno, `editor.html` n'a plus de mode « Tracé » — celui qui dessinait un circuit
perso à partir de rien (`js/editor.js`, retiré avec son test `tools/e2e-editor.js`). La page s'ouvre
directement sur l'éditeur, et tout ce qui se reprend sur un circuit y est rangé en quatre onglets,
sur la même piste, celle que le jeu dessine :

| Onglet | Ce qu'on y reprend |
|---|---|
| **Trajectoires** | la corde, l'intérieure et l'extérieure, point par point (ex-`lignes.html`) |
| **Largeur de piste** | élargir un virage, ou le redessiner en tirant ses bords |
| **Panneaux** | les panneaux de freinage, et la **Mesure** (la règle) |
| **Objets** | Objets, Hors-piste, Barrières, Zones et Stands |

**Panneaux.** Les 35 panneaux de Monaco s'affichent comme le jeu les peint — `Renderer.paceArrow`,
en carte qui garde sa taille à l'écran. Toucher un panneau le choisit : sens (gauche, droite ;
gauche-droite pour une chicane), intensité (1 à 6, SQ, HP, AC, CH), valeur annoncée (200, 100, 50 ou
sans chiffre), et la vérification « annoncé 50 m · réel 15 m (−35) » contre l'entrée de virage que
le jeu découpe. Le glisser le fait courir le long du tour ; ±1 et ±10 m le placent au mètre. Un appui
sans glisser pose le viseur ; « Ajouter au viseur » y pose un panneau ; « Revenir au calcul » reprend
la liste que le jeu calcule sur la piste retouchée. **Mesure** : deux appuis, et la règle donne la
distance le long du tour, dans l'autre sens et à vol d'oiseau ; elle reste affichée, plus discrète,
dans les autres onglets.

Les données ne changent pas de place : la liste `[fraction, distance, note, sens]` dans la base
`panneaux`, que le jeu relit, et sous `panneaux` dans `js/tracks.js`. Tant qu'on n'y a pas touché, le
jeu calcule ; la première retouche fige la liste. Un seul « Annuler », « Enregistrer », « Fabriquer
tracks.js » et « Revenir au fichier » pour le décor, les trajectoires et les panneaux.

Un circuit perso déjà enregistré s'ouvre toujours, et garde décor, trajectoires et panneaux avec
lui. `lignes.html` reste en place mais ne voit pas la reprise du décor.

`tools/e2e-editeur-panneaux.js` le vérifie à Monaco, par l'interface : quatre onglets et plus de
« Tracé » ; les 35 panneaux du fichier ; choisir, changer sens et valeur (la piste construite les
peint), glisser de vingt mètres ; viseur, ajout, annulation ; la règle ; enregistrement, rechargement
et course ; le fichier fabriqué ; l'oubli.


### GT3 : noms fictifs et décors retouchés (0.53.1)

Les dix nouvelles voitures rejoignent les familles de noms fictifs du jeu. Les livrées utilisent
Donut’s et son donut, AWG, BMT et les autres sponsors fictifs du [dossier GT3](docs/gt3/README.md).
Le donut du capot est tourné d’un quart de tour pour correspondre à la vue isométrique.
Les trois vues de menu de la Breithüft Apex R sont affinées sans modifier ses vues de course.
Les identifiants, sauvegardes et caractéristiques des voitures sont conservés.

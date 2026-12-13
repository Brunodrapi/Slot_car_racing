# Voitures de rallye : les catégories et les modèles qui manquent

Bruno : « Tu peux me faire des catégories pour les voitures ? Et me dire s'il manque des modèles ? »

Les onze voitures de rallye ont maintenant une catégorie (`categorie` dans `godot/donnees/rallye-voitures.json`)
et une année (`annee`, pour les ranger). Le garage les montre par catégorie, et dans l'ordre des années.

| Catégorie | Période | Dans le jeu |
|---|---|---|
| Les historiques | groupes 2 et 4, 1960–1981 | Mini Cooper S (1964), Alpine A110 (1969), Lancia Stratos HF (1974) |
| Groupe B | 1982–1986 | Audi Sport quattro (1984), Lancia Delta S4 (1986), Peugeot 205 Turbo 16 (1986) |
| Groupe A et World Rally Cars | 1987–2016 | BMW M3 (1987), Subaru Impreza WRC (2001) |
| Hors-série | raid, prototypes, voitures inédites | BMW M1 Procar Rallye (1979), Porsche 959 Dakar (1986), Ferrari F40 Rallye (1987) |

## Les déséquilibres

- **Groupe A et World Rally Cars : deux voitures pour trente ans.** Entre 1987 et 2016, il n'y a que la M3
  et la Subaru. La Lancia Delta Integrale (six titres des constructeurs de suite) n'y est pas, ni aucune
  Toyota, Mitsubishi, Citroën, Peugeot, Ford ou Volkswagen.
- **Rien après 2016.** Les 17 rallyes du jeu suivent le calendrier d'aujourd'hui (Croatie, Lettonie, Chili,
  Europe centrale, Japon…), mais la plus récente des voitures date de 2001. Il faudrait une cinquième
  catégorie (World Rally Cars 2017–2021, puis Rally1 et Rally2) ; elle n'est pas créée tant qu'elle n'a pas
  de voiture.
- **Le groupe B sans la Lancia 037.** C'est la championne des constructeurs 1983, et la dernière propulsion à
  avoir gagné ce titre. Les trois groupe B du jeu sont des quatre roues motrices.
- **Les historiques s'arrêtent en 1974.** La fin des années 1970 manque (Ford Escort, Fiat 131 Abarth).
- **Le Kenya n'a pas sa voiture.** Aucune des onze n'a gagné le Safari.

## Les modèles qui manquent

En gras : les priorités.

**Les historiques (1960–1981)**
- **Ford Escort RS1800** : championne des constructeurs 1979, titres pilotes 1979 (Waldegård) et 1981
  (Vatanen). Une propulsion des années 1970.
- **Fiat 131 Abarth** : championne des constructeurs 1977, 1978 et 1980, Röhrl champion en 1980.
- Lancia Fulvia HF : Monte-Carlo 1972, championnat international des marques 1972.
- Porsche 911 : Monte-Carlo 1968, 1969 et 1970.
- Datsun 240Z, Peugeot 504, Mitsubishi Lancer 1600 GSR : les voitures du Safari dans les années 1970.
- Renault 5 Turbo (Monte-Carlo 1981), Talbot Sunbeam Lotus (constructeurs 1981), Opel Ascona 400
  (Röhrl champion en 1982).

**Groupe B (1982–1986)**
- **Lancia 037 Rally** : championne des constructeurs 1983, en propulsion.
- **Toyota Celica Twin-Cam Turbo** : trois Safari de suite (1984, 1985, 1986), la voiture du Kenya.
- Ford RS200, MG Metro 6R4, Renault 5 Maxi Turbo, Opel Manta 400.
- Audi Sport quattro S1 E2 (la version à aileron de 1985) et Peugeot 205 T16 E1 : des variantes de voitures
  déjà dans le jeu.
- Citroën BX 4TC : une curiosité.

**Groupe A et World Rally Cars (1987–2016)**
- **Lancia Delta HF Integrale** : six titres des constructeurs, de 1987 à 1992.
- **Toyota Celica GT-Four** : Sainz champion en 1990 et 1992, Kankkunen en 1993, Auriol en 1994.
- **Peugeot 206 WRC** (constructeurs 2000–2002) ou **Citroën Xsara WRC** (constructeurs 2003–2005).
- Mitsubishi Lancer Evolution : Mäkinen champion de 1996 à 1999.
- Ford Escort RS Cosworth, Toyota Corolla WRC, Ford Focus RS WRC.
- Citroën C4 WRC et DS3 WRC : les années Loeb.
- Volkswagen Polo R WRC : quatre titres de 2013 à 2016.
- Subaru Impreza 555 : McRae champion en 1995, une variante de la Subaru du jeu.

**Rally1 et Rally2 (2017 à aujourd'hui), une catégorie à créer**
- **Toyota GR Yaris Rally1**.
- Hyundai i20 N Rally1, Ford Puma Rally1.
- Avant : Toyota Yaris WRC, Hyundai i20 Coupe WRC, Ford Fiesta WRC, Citroën C3 WRC (2017–2021).
- Rally2 : Škoda Fabia RS Rally2, Hyundai i20 N Rally2, Toyota GR Yaris Rally2. Ce sont les voitures des
  privés, plus lentes que les Rally1.

**Hors-série**
- Peugeot 205 T16 Grand Raid (Dakar 1987 et 1988), Peugeot 405 T16 Grand Raid (Dakar 1989 et 1990,
  Pikes Peak 1988).
- Range Rover (Dakar 1979 et 1981), Mercedes Classe G (Dakar 1983), Mitsubishi Pajero, Citroën ZX Rallye Raid.
- Le groupe S, des prototypes qui n'ont jamais couru : Lancia ECV, Toyota 222D, Audi RS 002.
- Pikes Peak : Suzuki Escudo, Audi Sport quattro S1 E2.

## Pour en ajouter une

Chaque nouvelle voiture demande :
- une vue de dessus (`godot/images/voitures/<id>-0.png` et son ombre `<id>-0-ombre.png`) ;
- une vignette pour le garage (`godot/images/vignettes/<id>-0.png`) ;
- sa ligne dans `godot/donnees/rallye-voitures.json` : catégorie, année, pointe, accélération, freins,
  adhérence, longueur, empattement, part de l'avant, turbo, et les repères du dessin.

Pour vérifier :
- `godot/tests/dessins_rallye.gd` compare le dessin aux données ;
- `godot/tests/pointe.gd` la place parmi les autres sur les spéciales ;
- les sources des dimensions vont dans `docs/voitures-rallye-sources.md`.

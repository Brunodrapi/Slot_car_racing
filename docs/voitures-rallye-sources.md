# Références des voitures de rallye

Dans les spéciales Godot, `wheelbase` donne la distance entre les essieux en mètres. Le modèle place encore le centre de masse à mi-empattement. `frontDrive` donne la fraction de poussée demandée à l'avant. Les quatre roues motrices sont modélisées avec une répartition fixe. Les différentiels, les rapports de boîte et les transferts de couple propres à chaque préparation restent simplifiés.

| Voiture | Données retenues et limites | Référence consultée |
|---|---|---|
| Subaru Impreza WRC2001 | 4×4, empattement 2,525 m, longueur 4,405 m. Les 50 % à l'avant sont une hypothèse. | [juwra, WRC2001](https://www.juwra.com/subaru_impreza_wrc2001.html) |
| Lancia Stratos HF | Propulsion à moteur central, empattement court de 2,180 m. | [juwra, Stratos](https://www.juwra.com/lancia_stratos.html), [architecture](https://en.wikipedia.org/wiki/Lancia_Stratos) |
| Mini Cooper S | Traction à moteur transversal. Empattement de 2,036 m repris de la Mini berline classique. | [Mini, architecture et dimensions](https://en.wikipedia.org/wiki/Mini) |
| Alpine A110 1969 | Moteur arrière et propulsion. La référence couvre plusieurs versions et donne plusieurs empattements. Le jeu conserve son estimation pour la Berlinette de 1969. | [Alpine A110](https://en.wikipedia.org/wiki/Alpine_A110) |
| Audi Sport quattro 1984 | 4×4 turbo, empattement 2,224 m, largeur 1,790 m. La fiche de la Sport quattro est distincte de celle de la S1 de 1985. Répartition 50/50 estimée. | [juwra, Sport quattro](https://www.juwra.com/audi_quattro_sport.html) |
| Lancia Delta S4 | 4×4, empattement 2,440 m. Compresseur à bas régime et turbo à haut régime. La plage documentée en compétition est de 60 à 75 % à l'arrière. Le jeu en retient 70 %. | [juwra, Delta S4](https://www.juwra.com/lancia_delta_s4.html), [transmission et double suralimentation](https://en.wikipedia.org/wiki/Lancia_Delta_S4) |
| Peugeot 205 Turbo 16 Evo 2 | 4×4 turbo, empattement 2,540 m, longueur 3,825 m, largeur 1,674 m. La fiche ne précise pas la répartition des essieux. Les 35 % à l'avant restent une estimation. | [juwra, Evo 2](https://www.juwra.com/peugeot_205t16e2.html) |
| BMW M3 E30 1987 | Propulsion, moteur avant, empattement E30 de 2,562 m. Son succès au Tour de Corse 1987 documente son efficacité sur asphalte. | [BMW M3, E30 et compétition](https://en.wikipedia.org/wiki/BMW_M3) |
| BMW M1 Procar Rallye | La conversion de la Procar par BMW France est documentée. Moteur central atmosphérique, propulsion. L'empattement de 2,600 m vient de la M1 de base. | [BMW M1, dimensions et compétition](https://en.wikipedia.org/wiki/BMW_M1) |
| Ferrari F40 Rallye | La F40 de série fournit la base à moteur central biturbo et propulsion, avec un empattement de 2,450 m et une longueur de 4,430 m. Sa préparation terre dans le jeu est fictive. | [Ferrari, F40](https://www.ferrari.com/en-EN/auto/f40), [dimensions de la F40](https://en.wikipedia.org/wiki/Ferrari_F40) |
| Porsche 959 Dakar | 4×4 à moteur arrière, victorieuse au Dakar 1986. Les 40 % à l'avant sont une hypothèse de jeu. La description générale du système PSK de la 959 ne suffit pas à établir le réglage de la voiture du Dakar. | [Porsche 959, Paris–Dakar Rally](https://en.wikipedia.org/wiki/Porsche_959) |

L'adhérence des pneus par surface, le seuil de décrochement, les freins, la poussée et la vitesse maximale en spéciale restent des réglages de jeu. La courbe de poussée dépend de la vitesse de la voiture et représente grossièrement la disponibilité du moteur. Une simulation avec le pilote automatique vérifie le passage de la spéciale. Une validation historique du comportement demanderait notamment des relevés comparables de vitesse, de régime, de pneus et de surface.

## GRIP RALLYE (branche claude/grip-rally) : un contre-la-montre sur la terre.
##
## Le circuit est Stand de frites, la forêt des Ardennes : son décor reste, et une bande de terre
## recouvre la route (TerreVue). La voiture y roule avec la physique de la terre (Voiture.terre) :
##   - moins d'adhérence (GRIP, par gripBoost : la vitesse de passage en virage la suit) ;
##   - un pic de glissement plus tardif (PIC) : la voiture tient en travers sous un plus grand angle ;
##   - la motricité (MOTRICITE) rattrape une part de l'adhérence perdue : à l'accélération les roues
##     patinent sans clouer la voiture sur place, et l'arrière, qui patine, perd un peu de sa tenue
##     (PERTE) : il part, et le braquage automatique contre-braque — c'est la dérive ; ARRIERE règle
##     l'équilibre (1 : celui du bitume) ;
##   - des roues avant qui braquent plus (BRAQUAGE) : de quoi tenir le contre-braquage sans partir
##     en tête-à-queue ;
##   - sur la terre, le frein ne tient pas plus que le sol : on glisse plus loin avant le virage ;
##   - au-delà du pic, l'adhérence chute moins que sur le bitume (CHUTE) : on tient en travers ;
##   - hors de la route, l'herbe et le gravier gardent leur adhérence d'un circuit (HORS_ROUTE).
## Le mode du menu : App.reglages.mode == "rally" (un contre-la-montre sur CIRCUIT).
## Réglé sans rendu (tests/rallye.gd, deux tours de Stand de frites, un pilote qui dose le gaz) : sur le
## bitume 93 s au tour, 2,6° de dérive moyenne en virage, 2 s au-delà de 10° ; sur la terre 106 à 108 s,
## 8° de dérive moyenne (42° au plus), 37 s au-delà de 10°, sans tête-à-queue.
class_name Rallye
extends RefCounted

const CIRCUIT := "spa"
static var GRIP := 0.70
static var PIC := 2.0
static var MOTRICITE := 1.8
static var PERTE := 0.25
static var ARRIERE := 1.0
static var CHUTE := 0.2          # ce qui reste de la chute d'adhérence au-delà du pic : on tient en travers
static var BRAQUAGE := 0.75       # le braquage maximal des roues avant (rad ; 0,5 sur le bitume) : de quoi contre-braquer
const HORS_ROUTE := 0.42        # l'adhérence absolue hors de la route, comme sur un circuit

## GRIP_TERRE="adhérence,pic,motricité,perte,arrière,chute,braquage" : d'autres réglages, pour les essais (tests/rallye.gd).
static func regle(valeurs: String) -> void:
	var v := valeurs.split(",")
	if v.size() != 7: return
	GRIP = float(v[0]); PIC = float(v[1]); MOTRICITE = float(v[2]); PERTE = float(v[3]); ARRIERE = float(v[4]); CHUTE = float(v[5]); BRAQUAGE = float(v[6])

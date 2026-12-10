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
# LE PIVOT AVANT LE VIRAGE (Bruno : « comme on est en dérapage, il faut que la voiture commence à tourner
# avant le virage ») : sur la terre, le braquage automatique vise plus loin (VISEE, sur la distance de
# visée du bitume) et anticipe la courbure qui arrive dans ANTICIP secondes, avec plus de poids (FF ;
# 0,3 sur le bitume) : la voiture tourne avant le virage, l'arrière part, elle y entre en travers.
# Mesuré (tests/rallye.gd) : tournée de 13° vers l'intérieur à l'entrée des virages au lieu de 9°, des tours
# de 104 s au lieu de 111, deux fois moins de chocs.
static var VISEE := 1.5
static var ANTICIP := 0.5
static var FF := 0.8

## GRIP_TERRE="adhérence,pic,motricité,perte,arrière,chute,braquage[,visée,anticipation,ff]" : d'autres réglages,
## pour les essais (tests/rallye.gd).
static func regle(valeurs: String) -> void:
	var v := valeurs.split(",")
	if v.size() != 7 and v.size() != 10: return
	GRIP = float(v[0]); PIC = float(v[1]); MOTRICITE = float(v[2]); PERTE = float(v[3]); ARRIERE = float(v[4]); CHUTE = float(v[5]); BRAQUAGE = float(v[6])
	if v.size() == 10: VISEE = float(v[7]); ANTICIP = float(v[8]); FF = float(v[9])


## LES NOTES DU COPILOTE : les virages de la spéciale, sur la trajectoire idéale, dans l'ordre de la piste.
## Chacun : { debut, fin (m), sens (1 : à droite, -1 : à gauche), note (1 : épingle … 6 : rapide), kmh }.
## Un virage, c'est là où la courbure limite la voiture (une Porsche 911 GT3 R sur la terre, sous
## VIRAGE_KMH) ; deux morceaux à moins de FUSION mètres n'en font qu'un.
const VIRAGE_KMH := 185.0
const FUSION := 25.0
const NOTES_KMH := [40.0, 60.0, 80.0, 105.0, 135.0]      # en dessous : 1, 2, 3, 4, 5 ; au-dessus : 6

static func virages(T: Piste) -> Array:
	var m := Catalogue.modele("porsche991gt3r")
	var lk: PackedFloat64Array = T.lineK["racing"]
	var dedans := []
	for i in T.n:
		dedans.append(Voiture.cornerSpeedFor(m, absf(lk[i]), GRIP) * 3.6 < VIRAGE_KMH)
	# on part d'un point hors virage, pour ne pas couper en deux celui qui passe la ligne
	var depart := dedans.find(false)
	if depart < 0: return []
	var liste := []
	var cur := {}
	for q in T.n:
		var i := (depart + q) % T.n
		if not dedans[i]: continue
		var s := i * T.ds
		var vc := Voiture.cornerSpeedFor(m, absf(lk[i]), GRIP) * 3.6
		if not cur.is_empty() and T.diff(cur.fin, s) <= FUSION:
			cur.fin = s; cur.somme += lk[i]; cur.kmh = minf(cur.kmh, vc)
		else:
			if not cur.is_empty(): liste.append(cur)
			cur = { debut = s, fin = s, somme = lk[i], kmh = vc }
	if not cur.is_empty(): liste.append(cur)
	for v in liste:
		v.sens = 1 if v.somme > 0 else -1
		var note := 6
		for k in NOTES_KMH.size():
			if v.kmh < NOTES_KMH[k]:
				note = k + 1
				break
		v.note = note
		v.erase("somme")
	return liste


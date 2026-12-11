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


## LA POINTE AIMANTÉE (Voiture._pointe ; Bruno : « aller vers du plus slot racing, avec une aimantation de la
## pointe avant de la voiture pour forcer les gros drifts ») : le mode « rally » du menu. La pointe avant suit
## la trajectoire idéale, la caisse pivote derrière elle ; lever le pied fait partir l'arrière (le frein à
## main), le gaz le fait dériver puis redresse la voiture en sortie. L'ancienne conduite reste au menu
## (« rallyold ») pour comparer.
static var NEZ := 0.42            # de la pointe au centre de la voiture, en longueurs de voiture
static var AIMANT := 0.75         # ce que l'aimant retient, sur l'adhérence de la voiture : au-delà, la pointe décroche
static var TRACTION := 1.8        # ce que les roues arrière transmettent, sur leur adhérence latérale
static var MOTEUR := 0.5          # l'adhérence latérale que l'arrière perd quand les roues patinent à fond
static var FREIN_MAIN := 0.4      # celle qu'il perd pied levé : le frein à main
static var FLICK := 0.6           # le coup de reins : pied levé, la caisse tourne vers le virage qui arrive…
static var ANTICIP_P := 0.45      # … dans tant de secondes
static var AMORTI := 2.0          # ce qui calme les balancements de la caisse (1/s)
static var RACLE := 1.0           # ce que l'arrière qui glisse coûte en vitesse
static var PORTEFEUILLE := 0.3    # ce que le freinage fait passer l'arrière devant (1 : une remorque, qui se met en portefeuille)
static var REDRESSE := 2.0        # ce que l'accélération redresse la voiture derrière la pointe
static var DERIVE_MAX := 1.45     # la caisse ne tourne pas plus en travers (rad, 83°)
static var TETE_A_QUEUE := 2.0    # au-delà, c'est le tête-à-queue : la pointe décroche
const RAPPEL := 0.35              # la pointe revient sur la ligne en tant de secondes…
const RAPPEL_V := 5.0             # … sans aller plus vite (m/s en travers)
static var ELARGIT := 1.0         # l'aimant dépassé, la pointe glisse vers l'extérieur et la voiture freine (sur l'excès)
const BORD := 0.5                 # la pointe à tant du bord de la route (vibreur compris) : elle décroche
const FROTTE := 0.8               # décrochée, la voiture glisse sur la terre (sur son adhérence)
const DECROCHE_MIN := 0.6         # décrochée au moins tant de secondes…
const DECROCHE_MAX := 1.5         # … au plus tant
const RACCROCHE_V := 10.0         # elle se raccroche quand elle est retombée sous cette vitesse

## GRIP_POINTE="aimant,traction,moteur,frein à main,coup de reins,anticipation,amorti,racle[,portefeuille,redresse,élargit]" : d'autres réglages.
static func reglePointe(valeurs: String) -> void:
	var v := valeurs.split(",")
	if v.size() < 8: return
	AIMANT = float(v[0]); TRACTION = float(v[1]); MOTEUR = float(v[2]); FREIN_MAIN = float(v[3]); FLICK = float(v[4])
	ANTICIP_P = float(v[5]); AMORTI = float(v[6]); RACLE = float(v[7])
	if v.size() > 8: PORTEFEUILLE = float(v[8])
	if v.size() > 9: REDRESSE = float(v[9])
	if v.size() > 10: ELARGIT = float(v[10])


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


## LA FLÈCHE DE NOTE, celle des circuits (js/render.js, Renderer.paceArrow et ARROWS) : une tige qui monte,
## un arc qui tourne du côté du virage d'autant plus que la note est basse, une queue, une pointe. Note 0 :
## l'épingle, qui fait demi-tour. [tige, pli (°), rayon, queue], en unités de la flèche.
const FLECHES := {
	0: [0.9, 180.0, 0.62, 0.5],
	1: [1.0, 135.0, 0.7, 0.3], 2: [1.2, 105.0, 0.8, 0.3], 3: [1.4, 80.0, 0.9, 0.3],
	4: [1.6, 56.0, 1.0, 0.3], 5: [1.8, 36.0, 1.1, 0.3], 6: [2.0, 20.0, 1.2, 0.3],
}
const EPINGLE_KMH := 35.0      # plus lent : la flèche de l'épingle (le chiffre reste 1)

## La flèche d'un virage (Rallye.virages) : celle de l'épingle s'il est assez lent.
static func glyphe(v: Dictionary) -> int:
	return 0 if float(v.kmh) < EPINGLE_KMH else int(v.note)


## Dessine la flèche `glyphe` (sens : 1 à droite, -1 à gauche ; le haut est l'avant) dans la boîte
## centrée en `centre`, de largeur `w` et de hauteur `h`, d'un trait `epais` ; `ombre` : un trait plus
## large dessous (alpha 0 : sans).
static func dessineFleche(ci: CanvasItem, centre: Vector2, w: float, h: float, glyphe: int, sens: int, couleur: Color, epais: float, ombre := Color(0, 0, 0, 0)) -> void:
	var spec: Array = FLECHES[clampi(glyphe, 0, 6)]
	var tige: float = spec[0]
	var pli := deg_to_rad(spec[1])
	var r: float = spec[2]
	var a0 := PI if sens > 0 else 0.0
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(0, -tige)])
	for i in range(1, 19):
		var a := a0 + sens * pli * i / 18.0
		pts.append(Vector2(sens * r + r * cos(a), -tige + r * sin(a)))
	var cap := a0 + sens * pli + sens * PI / 2
	var dir := Vector2(cos(cap), sin(cap))
	pts.append(pts[pts.size() - 1] + dir * float(spec[3]))
	# la pointe a une taille fixe à l'arrivée : on l'ajoute après la mise à l'échelle
	var bb := Rect2(pts[0], Vector2.ZERO)
	for q in pts: bb = bb.expand(q)
	var tete := epais * 2.3
	var sc := minf((w - tete) / maxf(0.01, bb.size.x + 0.3), (h - tete) / maxf(0.01, bb.size.y + 0.3))
	var trace := PackedVector2Array()
	for q in pts: trace.append(centre + (q - bb.get_center()) * sc)
	var fin: Vector2 = trace[trace.size() - 1]
	var nrm := Vector2(-dir.y, dir.x)
	var pointe := PackedVector2Array([fin + dir * tete, fin - nrm * tete * 0.55, fin + nrm * tete * 0.55])
	if ombre.a > 0:
		ci.draw_polyline(trace, ombre, epais + maxf(2, epais * 0.5), true)
		ci.draw_colored_polygon(PackedVector2Array([fin + dir * (tete + epais * 0.3), fin - nrm * (tete * 0.55 + epais * 0.3), fin + nrm * (tete * 0.55 + epais * 0.3)]), ombre)
	ci.draw_polyline(trace, couleur, epais, true)
	ci.draw_colored_polygon(pointe, couleur)


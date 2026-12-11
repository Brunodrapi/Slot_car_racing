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
# LA SPÉCIALE (Bruno : « Exemple d'un tracé voir PJ ») : une route point à point tirée de son croquis
# (outils/speciale.py, outils/speciales/croquis.json), le mode « rally » du menu
const SPECIALE := "croquis"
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
## pointe avant de la voiture pour forcer les gros drifts ») : le mode « rally » du menu. La pointe tenue sur
## la trajectoire idéale comme le guide d'une voiture de slot, la caisse libre derrière elle : la dérive vient
## de la force centrifuge et des pneus arrière. Le pilote, lui, regarde le virage qui vient (« il faut quand même
## prendre en compte le virage qui arrive… sinon on n'aura pas de coups de frein à main quand il faut ») : il
## veut la voiture en travers devant une épingle, tire le frein à main, contre-braque quand elle en fait trop —
## à la force du volant, jamais en poussant la caisse. L'ancienne conduite reste au menu (« rallyold »).
static var NEZ := 0.42            # du centre de la voiture à sa pointe, en longueurs de voiture
static var AIMANT := 0.6          # ce que l'aimant ajoute aux roues avant pour tenir la pointe, sur l'adhérence
static var GUIDE_LENT := 1.0      # ce qu'il gagne à l'arrêt (sur l'adhérence), et perd jusqu'à 36 km/h
static var TENUE := 12.0          # la pointe ramenée sur la ligne à ce rythme (rad/s), dans la limite du guide
static var TRACTION := 2.0        # ce que les roues transmettent en long (poussée, frein), sur leur adhérence
static var MOTEUR := 0.5          # l'adhérence de côté que l'arrière perd encore quand ses roues patinent ou bloquent
static var TRANSFERT := 0.3       # pied levé, la part du poids qui passe de l'arrière à l'avant
static var FREIN_ARR := 0.25      # la part du freinage sur les roues arrière (le frein moteur)
static var RATTRAPE := 2.5        # le pilote freine la rotation de la caisse par rapport à la trajectoire (1/s)
static var ANTICIP_P := 0.25      # … et la fait tourner au rythme de la route qu'il verra dans tant de secondes
static var ANGLE_AVANCE := 0.5    # LE VIRAGE QUI VIENT : le pilote regarde la route sur tant de secondes…
static var ANGLE := 0.9           # … et veut la voiture en travers de tant (rad) devant une épingle…
const ANGLE_K0 := 0.03            # … rien dans un virage plus large que cela (courbure, 1/m : 70 km/h sur la terre)…
const ANGLE_K1 := 0.15            # … tout dans un plus serré (une épingle, 30 km/h)
static var ANGLE_G := 2.5         # il l'y met à ce rythme (1/s), dans la limite de RATTRAPE
static var ANGLE_MARGE := 0.26    # plus en travers que cela au-delà de ce qu'il veut (rad), de n'importe quel côté : il contre-braque
static var FM_PART := 0.6         # LE FREIN À MAIN : pied levé, quand il veut au moins cette part de l'angle (les épingles)…
static var FM_DUREE := 0.35       # … un coup sec, jamais plus de tant de secondes
static var FM_GLISSE := 0.85      # les roues bloquées glissent : ce qu'elles tiennent encore, sur leur adhérence
const FM_V := 6.0                 # pas en dessous de cette vitesse (m/s)
static var BRAQUAGE_P := 0.75     # les roues avant ne braquent pas plus (rad) pour suivre la trajectoire
static var TETE_A_QUEUE := 2.0    # au-delà (rad), c'est le tête-à-queue : la pointe décroche
const LACHE := 2.5                # la pointe a glissé de plus de tant de mètres hors de la ligne : elle décroche
const RAPPEL := 1.2               # après une glissade ou une reprise, la ligne visée revient sur la trajectoire en tant de secondes…
const RAPPEL_V := 2.5             # … sans aller plus vite (m/s en travers)…
const RAPPEL_A := 4.0             # … ni accélérer plus (m/s²)
const RAPPEL_HORS := 0.7         # hors de la route, la ligne visée y revient de biais : tant de m/s en travers par m/s d'avance…
const RAPPEL_HORS_MIN := 2.0      # … jamais moins vite (m/s), même au pas : la voiture ne reste pas dans l'herbe
const RAPPEL_FREIN := 0.6         # reprise en glissant de côté : la ligne visée suit la pointe et freine son élan (sur l'adhérence)
const HERBE_FREIN := 1.5          # l'herbe freine la voiture de tant (m/s²)…
const HERBE_FREIN_V := 0.05       # … plus tant par m/s : on en ressort en remettant les gaz
const DECROCHE_MIN := 0.6         # décrochée au moins tant de secondes…
const DECROCHE_MAX := 1.5         # … au plus tant
const VOLANT_LIBRE := 0.45        # décrochée, le pilote braque vers la route (rad au plus)
const MANOEUVRE := 1.0            # plus en travers que cela (rad) au moment de la reprendre : il la remet dans l'axe…
const MANOEUVRE_W := 2.2          # … sur place, en marche arrière ou avant, à ce rythme (rad/s)
const MANOEUVRE_ROUTE := 0.5      # hors de la route, il la remet le nez tourné vers elle de tant (rad)
const RECUL := 0.9                # le nez contre un arbre, un rocher, un mur, au pas : il recule tant de secondes…
const RECUL_CAP := 0.8            # … en tournant de tant (rad), et repart de biais
const BLOQUE_T := 4.0             # coincée (un mur, un arbre) gaz ouverts tant de secondes : le commissaire la remet sur la route
const CHOC_V := 6.0               # un mur touché plus vite (m/s) fait décrocher la pointe
const RACCROCHE_V := 10.0         # il la reprend quand elle est retombée sous cette vitesse

## GRIP_POINTE="aimant,traction,moteur,transfert[,freinArr,tenue,nez,rattrape,anticip,angle,angleG,fmPart,fmDuree,angleAvance,angleMarge]" : d'autres réglages.
static func reglePointe(valeurs: String) -> void:
	var v := valeurs.split(",")
	if v.size() < 4: return
	AIMANT = float(v[0]); TRACTION = float(v[1]); MOTEUR = float(v[2]); TRANSFERT = float(v[3])
	if v.size() > 4: FREIN_ARR = float(v[4])
	if v.size() > 5: TENUE = float(v[5])
	if v.size() > 6: NEZ = float(v[6])
	if v.size() > 7: RATTRAPE = float(v[7])
	if v.size() > 8: ANTICIP_P = float(v[8])
	if v.size() > 9: ANGLE = float(v[9])
	if v.size() > 10: ANGLE_G = float(v[10])
	if v.size() > 11: FM_PART = float(v[11])
	if v.size() > 12: FM_DUREE = float(v[12])
	if v.size() > 13: ANGLE_AVANCE = float(v[13])
	if v.size() > 14: ANGLE_MARGE = float(v[14])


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
	# on part d'un point hors virage, pour ne pas couper en deux celui qui passe la ligne (une spéciale
	# ne boucle pas : on part de son début)
	var depart := 0 if T.ouverte else dedans.find(false)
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


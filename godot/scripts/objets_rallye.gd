## GRIP RALLYE : ce qui borde la spéciale (Bruno : « Il faut qu'il y ait des objets sur les bords de route,
## arbre, tronc, rocher etc, et il doit y avoir de la collision avec. (Et donc ajouter les dégâts) ») —
## des arbres, des sapins, des troncs couchés, des rochers, des souches, posés dans l'herbe entre la route et
## les protections, là où une voiture qui sort de la route peut aller. On les percute comme une protection
## (Voiture._objetContact) : le choc, les bosses, le moteur calé, l'abandon au-delà de 100 km/h.
## Tirés d'une graine : toujours les mêmes pour une spéciale, les records restent comparables.
class_name ObjetsRallye
extends RefCounted

enum { ARBRE, SAPIN, ROCHER, TRONC, SOUCHE, MURET, BORNE, CONGERE, BUISSON, CACTUS, PALMIER }
const CASE := 8.0                 # la grille qui range les objets (m) : on ne regarde que les cases voisines
const PAS_MIN := 3.5              # d'un objet au suivant, le long d'un bord (m)…
const PAS_MAX := 10.0
const BORD_MIN := 1.3             # … pas plus près du bord de la route (m, du bord de l'objet)…
const PROFOND := 8.0              # … ni beaucoup plus loin (ce qu'on ajoute au plus, plutôt près de la route)…
const PROTECTION := 1.0           # … ni plus près d'une protection
const ECART := 1.6                # entre deux objets
# LA SPÉCIALE (Piste.ouverte) : la forêt commence à sa lisière (Piste.foret) ; les objets du bord restent en deçà,
# et la lisière elle-même est une rangée d'arbres serrés, qu'une voiture ne traverse pas
const LISIERE_PAS := [2.3, 3.1]   # d'un arbre de la lisière au suivant (m)
const LISIERE_ECART := 0.7        # entre deux arbres de la lisière (au lieu d'ECART)
const BOUT := 6.0                 # aux deux bouts de la route, une barrière de troncs et de rochers
# SELON LE DÉCOR DE LA SPÉCIALE (Piste.decor) : ce qu'on trouve au bord (la part de chaque sorte, dans l'ordre
# de SORTES), la part de sapins et de palmiers dans la lisière, jusqu'où les objets s'éloignent de la route
# là où il n'y a pas de forêt (PROFONDS, m, au lieu de PROFOND : la savane, le maquis) ; la montagne et les
# routes d'asphalte ont leurs bornes blanches tous les BORNE_PAS mètres (BORNES), la neige ses congères le
# long de la route (CONGERES)
const SORTES := [ARBRE, SAPIN, ROCHER, TRONC, SOUCHE, MURET, CONGERE, BUISSON, CACTUS, PALMIER]
const BORDS := {
	"montagne": [0.0, 0.30, 0.36, 0.08, 0.06, 0.20, 0.0],
	"neige": [0.0, 0.50, 0.14, 0.10, 0.04, 0.0, 0.22],
	"norvege": [0.12, 0.38, 0.22, 0.14, 0.08, 0.0, 0.0, 0.06],
	"savane": [0.30, 0.0, 0.22, 0.04, 0.06, 0.0, 0.0, 0.38],
	"eucalyptus": [0.34, 0.14, 0.16, 0.18, 0.10, 0.0, 0.0, 0.08],
	"maquis": [0.14, 0.0, 0.26, 0.02, 0.04, 0.10, 0.0, 0.44],
	"plaine": [0.24, 0.28, 0.12, 0.18, 0.10, 0.0, 0.0, 0.08],
	"pinede": [0.12, 0.42, 0.12, 0.18, 0.10, 0.0, 0.0, 0.06],
	"finlande": [0.14, 0.40, 0.22, 0.12, 0.08, 0.0, 0.0, 0.04],
	"grece": [0.22, 0.0, 0.36, 0.02, 0.04, 0.12, 0.0, 0.24],
	"chili": [0.28, 0.30, 0.14, 0.16, 0.08, 0.0, 0.0, 0.04],
	"centrale": [0.36, 0.18, 0.12, 0.10, 0.06, 0.06, 0.0, 0.12],
	"japon": [0.30, 0.40, 0.14, 0.08, 0.04, 0.0, 0.0, 0.04],
	"corse": [0.14, 0.0, 0.26, 0.02, 0.02, 0.24, 0.0, 0.32],
	"mexique": [0.16, 0.0, 0.24, 0.02, 0.04, 0.0, 0.0, 0.28, 0.26],
	"jungle": [0.30, 0.0, 0.08, 0.10, 0.04, 0.0, 0.0, 0.22, 0.0, 0.26],
	"croatie": [0.30, 0.10, 0.18, 0.06, 0.04, 0.20, 0.0, 0.12],
}
const LISIERE_SAPINS := { "foret": 0.45, "montagne": 1.0, "neige": 1.0, "norvege": 0.8, "eucalyptus": 0.3, "plaine": 0.7,
	"pinede": 0.85, "finlande": 0.75, "chili": 0.55, "centrale": 0.4, "japon": 0.7, "croatie": 0.2, "jungle": 0.0 }
const LISIERE_PALMIERS := { "jungle": 0.5 }
const PROFONDS := { "savane": 24.0, "maquis": 12.0, "grece": 18.0, "corse": 12.0, "mexique": 20.0 }
const BORNES := ["montagne", "croatie", "centrale", "japon"]
const BORNE_PAS := 50.0
# une borne ne se percute pas comme un mur (Bruno : « les petits plots sur le côté de la route sont trop
# violents ») : la voiture la fauche (Voiture._fauche) — elle tombe, et ne coûte qu'un peu d'élan et de tôle
const BORNE_ELAN := 0.05          # la part de la vitesse qu'elle prend
const BORNE_TOLE := 0.06          # ce qu'elle enfonce : tant de fois la vitesse (m/s), sans seuil (Voiture._enfonce)
const CONGERES := [1.8, 2.8]      # d'une congère à la suivante, le long du bord (m)
# une congère ne casse rien (Bruno : « il faut qu'il ralentisse beaucoup, que ça fasse un gros splash de neige qui
# remplisse l'écran, mais pas de dégât ») : on y entre (Voiture._congere), sans rebond, sans tôle, sans caler, et
# elle est défaite (Bruno : « quand on rentre dedans, ça doit supprimer la congère ») : il n'en reste qu'un peu
# de neige éparpillée, qu'on retraverse sans rien sentir. À peine écornée, elle tient : on glisse le long.
const CONGERE_ANGLE := deg_to_rad(10.0)   # on y entre (et on la défait) en y arrivant plus de biais que ça…
const CONGERE_PLONGEE := 0.5      # … on y laisse jusqu'à tant de sa vitesse (de face ; 15 % à peine de biais)…
const CONGERE_RETIENT := 0.85     # … et elle retient tant de ce qui y entre (on ne file pas loin derrière)
# frôlée, elle tient : la voiture glisse le long de la rangée…
const CONGERE_FREIN := 2.5        # … et la vitesse fond en exp(-CONGERE_FREIN·t) tant qu'elle s'y frotte
const CONGERE_SPLASH := [25.0, 90.0]   # km/h : en dessous, pas de splash (Bruno : « à faible vitesse, pas de splash ») ; au-dessus, le plus gros
const CONGERE_NOUVELLE := 0.25    # la neige plein l'écran et le « fouf » : au plus une fois en tant (s), le long d'une rangée
const CONGERES_TROU := [0.05, 18.0, 45.0]   # par mètre, la chance d'une trouée, et sa longueur (m)

var sorte := PackedInt32Array()
var x := PackedFloat64Array()     # le centre (le milieu d'un tronc)
var y := PackedFloat64Array()
var r := PackedFloat64Array()     # le rayon de ce qu'on percute
var ax := PackedFloat64Array()    # un tronc couché : la demi-longueur, en x et y (0 sinon)
var ay := PackedFloat64Array()
var taille := PackedFloat64Array()  # ce qui se voit : la cime d'un arbre, le rocher
var angle := PackedFloat64Array()
var graine := PackedInt32Array()  # chacun dessiné à sa façon
var s := PackedFloat64Array()     # où il est le long de la spéciale
var grille := {}                  # Vector2i → PackedInt32Array
var tombees := {}                 # les bornes fauchées, les congères défaites : objet → l'angle où la voiture l'a poussée (on la traverse)
var aRedessiner: Array[int] = []  # celles qui viennent de tomber, ou de se relever (ObjetsVue redessine leur paquet)
# la signalisation de la spéciale (Rallye.signalisation) : rien n'y est posé, on voit les panneaux et les tentes
const PANNEAU_LIBRE := 1.7        # autour d'un panneau (m, en plus de ce qu'on voit de l'objet)
const TENTE_LIBRE := 3.0          # autour d'une tente
var libres: Array = []            # [Vector2, rayon]


## Les objets de la spéciale, posés une fois pour toutes sur la piste.
static func de(T: Piste) -> ObjetsRallye:
	if T.objets == null: T.objets = ObjetsRallye.pose(T)
	return T.objets


static func pose(T: Piste, g: int = 11) -> ObjetsRallye:
	var o := ObjetsRallye.new()
	var h := Hasard.new(g)
	# la route, rangée par cases : un objet ne se pose jamais dessus, même près d'une autre portion
	var route := {}
	for j in range(0, T.n, 2):
		var k := Vector2i(floori(T.xs[j] / 12.0), floori(T.ys[j] / 12.0))
		if not route.has(k): route[k] = PackedInt32Array()
		route[k].append(j)
	# la spéciale : sa signalisation laissée libre, la lisière (les arbres serrés de la forêt), puis la
	# barrière des deux bouts
	if T.ouverte:
		var sig := Rallye.signalisation(T)
		for m in sig.panneaux: o.libres.append([m.pos, PANNEAU_LIBRE + (0.65 if m.sorte == "col" else 0.0)])
		for m in sig.tentes: o.libres.append([m.pos, TENTE_LIBRE])
		for cote in [1.0, -1.0]:
			var sc := h.random() * LISIERE_PAS[1]
			while sc < T.length - 1:
				var i := T.idx(sc)
				var E := o._lisiere(T, i, cote)
				if E > 0:
					var t := h.random()
					var sapins := float(LISIERE_SAPINS.get(T.decor, 0.45))
					var so := SAPIN if t < sapins else (PALMIER if t < sapins + float(LISIERE_PALMIERS.get(T.decor, 0.0)) else ARBRE)
					var rr := (0.5 + 0.15 * h.random()) if so == SAPIN else (0.55 + 0.2 * h.random())
					var vu := (1.6 + 0.8 * h.random()) if so == SAPIN else (1.9 + 1.0 * h.random())
					if so == PALMIER: rr = 0.35 + 0.08 * h.random(); vu = 2.6 + 0.9 * h.random()
					var P := T.pos2(sc, cote * (E + rr + 0.4 + 1.4 * h.random()))
					o._ajoute(T, route, so, P, rr, vu, 0.0, h.random() * TAU, sc, h, LISIERE_ECART)
				sc += LISIERE_PAS[0] + h.random() * (LISIERE_PAS[1] - LISIERE_PAS[0])
		for bout in [2.0, T.length - 3.0]:
			var i := T.idx(bout)
			var cap := T.headingAt(bout)
			var large := T.hwL[i] + T.hwR[i] + 4.0
			# un grand tronc en travers, et des rochers de part et d'autre
			var P := T.pos2(bout, (T.hwL[i] - T.hwR[i]) / 2)
			o._ajoute(T, {}, TRONC, P, 0.45, 0.45, large / 2, cap + PI / 2, bout, h, 0.0)
			for cote in [1.0, -1.0]:
				var Q := T.pos2(bout, cote * (large / 2 + 1.2))
				o._ajoute(T, {}, ROCHER, Q, 1.1, 1.3, 0.0, h.random() * TAU, bout, h, 0.0)
	# les ravins : des rochers, des bouts de muret le long de la lèvre
	if not T.zones.is_empty(): o._levres(T, route, h)
	var fin := T.length - (BOUT + 2 if T.ouverte else 2.0)
	# la neige : les congères le long des deux bords, molles (on s'y appuie), avec des trouées ; la montagne :
	# ses bornes blanches
	if T.decor == "neige": o._congeres(T, route, h, fin)
	if T.decor in BORNES: o._bornes(T, route, h, fin)
	var parts: Array = BORDS.get(T.decor, [])
	for cote in [1.0, -1.0]:
		var sc := h.random() * PAS_MAX + (BOUT if T.ouverte else 0.0)
		while sc < fin:
			var i := T.idx(sc)
			var edge: float = (T.hwL[i] if cote > 0 else T.hwR[i]) + T.kerb[i]
			var t := h.random()
			var so := ARBRE if t < 0.30 else (SAPIN if t < 0.52 else (ROCHER if t < 0.74 else (TRONC if t < 0.9 else SOUCHE)))
			if not parts.is_empty(): so = o._tire(parts, t)
			var rr := 0.0
			var vu := 0.0
			var demi := 0.0
			var an := h.random() * TAU
			match so:
				ARBRE: rr = 0.55 + 0.2 * h.random(); vu = 1.7 + 0.9 * h.random()
				SAPIN: rr = 0.5 + 0.15 * h.random(); vu = 1.4 + 0.7 * h.random()
				ROCHER: vu = 0.75 + 0.75 * h.random(); rr = vu * 0.85
				TRONC: demi = 1.1 + 0.9 * h.random(); rr = 0.32 + 0.12 * h.random(); vu = rr; an = T.headingAt(sc) + (h.random() - 0.5) * 0.9
				SOUCHE: rr = 0.4 + 0.16 * h.random(); vu = rr
				MURET: demi = 1.4 + 1.6 * h.random(); rr = 0.32; vu = rr; an = T.headingAt(sc) + (h.random() - 0.5) * 0.12
				CONGERE: rr = 0.8 + 0.5 * h.random(); vu = rr * 1.15
				BUISSON: vu = 0.8 + 0.6 * h.random(); rr = vu * 0.8
				CACTUS: rr = 0.4 + 0.15 * h.random(); vu = 1.2 + 0.5 * h.random()
				PALMIER: rr = 0.35 + 0.08 * h.random(); vu = 2.4 + 0.9 * h.random()
			# ce qu'il prend en travers de la route (un tronc, selon son angle)
			var travers := rr + demi * absf(sin(an - T.headingAt(sc)))
			# la spéciale : en deçà de la lisière, là où la forêt commence
			var profond: float = PROFONDS.get(T.decor, PROFOND)
			var E := o._lisiere(T, i, cote)
			if E > 0: profond = clampf(E - edge - BORD_MIN - travers - 1.0, 0.0, PROFOND)
			var gap := BORD_MIN + travers + pow(h.random(), 1.6) * profond
			# un muret borde la route, il n'est pas dans le pré
			if so == MURET: gap = BORD_MIN + travers + 0.2
			# une zone (Piste.zones) : rien dans le champ, le ravin, le lac ; au bord seulement
			var libre := o._zoneBord(T, sc, cote) - 0.3 - edge - travers
			if libre < BORD_MIN + travers:
				sc += PAS_MIN + h.random() * (PAS_MAX - PAS_MIN)
				continue
			gap = minf(gap, libre)
			var P := T.pos2(sc, cote * (edge + gap))
			var pas := PAS_MIN + h.random() * (PAS_MAX - PAS_MIN)
			o._ajoute(T, route, so, P, rr, vu, demi, an, sc, h, ECART, travers)
			sc += pas
	return o


## La sorte tirée, d'après les parts de BORDS (t entre 0 et 1).
func _tire(parts: Array, t: float) -> int:
	var cumul := 0.0
	for k in parts.size():
		cumul += parts[k]
		if t < cumul: return SORTES[k]
	# (t au-delà de la somme arrondie : la dernière sorte du décor)
	for k in range(parts.size() - 1, -1, -1):
		if parts[k] > 0: return SORTES[k]
	return SAPIN


## Les congères de la neige : des bosses de neige serrées le long des deux bords, au ras de la route, avec
## des trouées (un chemin, un champ).
func _congeres(T: Piste, route: Dictionary, h: Hasard, fin: float) -> void:
	for cote in [1.0, -1.0]:
		var sc := BOUT + h.random() * CONGERES[1]
		while sc < fin:
			if h.random() < CONGERES_TROU[0] * CONGERES[0]:
				sc += CONGERES_TROU[1] + h.random() * (CONGERES_TROU[2] - CONGERES_TROU[1])
				continue
			var i := T.idx(sc)
			var edge: float = (T.hwL[i] if cote > 0 else T.hwR[i]) + T.kerb[i]
			var rr := 0.85 + 0.45 * h.random()
			var P := T.pos2(sc, cote * (edge + 0.7 + rr * 0.7 + 0.4 * h.random()))
			# (elles se chevauchent : un bourrelet continu ; mais jamais sur une autre portion de la route)
			_ajoute(T, route, CONGERE, P, rr, rr * 1.15, 0.0, T.headingAt(sc) + (h.random() - 0.5) * 0.3, sc, h, -10.0, 0.0)
			sc += CONGERES[0] + h.random() * (CONGERES[1] - CONGERES[0])


## Les bornes de la montagne et des routes d'asphalte (BORNES) : un poteau blanc tous les BORNE_PAS mètres, de chaque côté, au bord de la route.
func _bornes(T: Piste, route: Dictionary, h: Hasard, fin: float) -> void:
	for cote in [1.0, -1.0]:
		var sc := BOUT + h.random() * BORNE_PAS
		while sc < fin:
			var i := T.idx(sc)
			var edge: float = (T.hwL[i] if cote > 0 else T.hwR[i]) + T.kerb[i]
			_ajoute(T, route, BORNE, T.pos2(sc, cote * (edge + 1.2)), 0.16, 0.16, 0.0, 0.0, sc, h, 0.0, 0.0)
			sc += BORNE_PAS


const MURETS_LEVRE := ["grece", "corse", "maquis", "croatie", "montagne", "mexique"]


## Les ravins (Piste.zones) : le long de la lèvre, des rochers et (là où le pays en a, MURETS_LEVRE) des bouts de
## muret, à cheval sur le bord, avec des trouées — là, on tombe.
func _levres(T: Piste, route: Dictionary, h: Hasard) -> void:
	for z in T.zones:
		if z[3] != "ravin": continue
		var cote := float(z[2])
		var sc := float(z[0]) + h.random() * 6.0
		while sc < float(z[1]):
			var zb := Piste.zoneBord(z, sc)
			if h.random() < 0.6:
				if T.decor in MURETS_LEVRE and h.random() < 0.4:
					_ajoute(T, route, MURET, T.pos2(sc, cote * (zb - 0.1)), 0.32, 0.32, 1.2 + 1.4 * h.random(), T.headingAt(sc) + (h.random() - 0.5) * 0.1, sc, h, ECART)
				else:
					var vu := 0.6 + 0.5 * h.random()
					_ajoute(T, route, ROCHER, T.pos2(sc, cote * (zb - 0.2)), vu * 0.85, vu, 0.0, h.random() * TAU, sc, h, ECART)
			sc += 5.0 + 9.0 * h.random()


## Où commence une zone (Piste.zones) de ce côté, en sc, du centre de la route ; INF s'il n'y en a pas.
func _zoneBord(T: Piste, sc: float, cote: float) -> float:
	var res := INF
	for z in T.zones:
		if float(z[2]) == cote: res = minf(res, Piste.zoneBord(z, sc))
	return res


## Où commence la forêt d'une spéciale (Piste.foret), du centre de la route, à ce point et de ce côté ;
## 0 : pas de forêt là (une clairière, l'intérieur d'une épingle), ou pas une spéciale.
func _lisiere(T: Piste, i: int, cote: float) -> float:
	var c := "L" if cote > 0 else "R"
	if not T.foret.has("E_" + c): return 0.0
	var E: float = T.foret["E_" + c][i]
	return E if T.foret["G_" + c][i] > E + 2.0 else 0.0


## Pose un objet si la place est libre (_place ; sans `route`, partout).
func _ajoute(T: Piste, route: Dictionary, so: int, P: PackedFloat64Array, rr: float, vu: float, demi: float, an: float, sc: float, h: Hasard, ecart: float, travers := -1.0) -> void:
	if travers < 0: travers = rr + demi
	if not route.is_empty() and not _place(T, route, P[0], P[1], rr, demi, an, travers, ecart): return
	# sur un panneau, une tente : pas posé (mais sa graine tirée quand même : les objets d'après restent
	# ceux qu'ils étaient)
	for z in libres:
		if Vector2(P[0], P[1]).distance_to(z[0]) < z[1] + maxf(vu, rr + demi) + 0.3:
			h.random()
			return
	sorte.append(so); x.append(P[0]); y.append(P[1]); r.append(rr)
	ax.append(cos(an) * demi); ay.append(sin(an) * demi)
	taille.append(vu); angle.append(an); graine.append(int(h.random() * 1e6)); s.append(sc)
	var id := x.size() - 1
	var cle := Vector2i(floori(P[0] / CASE), floori(P[1] / CASE))
	if not grille.has(cle): grille[cle] = PackedInt32Array()
	grille[cle].append(id)


## La place est-elle libre : hors de toute portion de route, loin des protections et des autres objets ?
func _place(T: Piste, route: Dictionary, px: float, py: float, rr: float, demi: float, an: float, travers: float, ecart := ECART) -> bool:
	var k0 := Vector2i(floori(px / 12.0), floori(py / 12.0))
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			for j in route.get(k0 + Vector2i(dx, dy), PackedInt32Array()):
				var ex := px - T.xs[j]
				var ey := py - T.ys[j]
				var le := absf(ex * cos(T.th[j]) + ey * sin(T.th[j]))
				var la := ex * T.nx[j] + ey * T.ny[j]
				if le < 1.2 and la < T.hwL[j] + T.kerb[j] + travers + BORD_MIN - 0.2 and la > -(T.hwR[j] + T.kerb[j] + travers + BORD_MIN - 0.2):
					return false
	var portee := rr + demi + PROTECTION
	for b in T.barrierCandidates(px, py, px, py, portee):
		var vx := T.b_bx[b] - T.b_ax[b]
		var vy := T.b_by[b] - T.b_ay[b]
		var u := clampf(((px - T.b_ax[b]) * vx + (py - T.b_ay[b]) * vy) / maxf(1e-9, vx * vx + vy * vy), 0, 1)
		var qx := T.b_ax[b] + vx * u - px
		var qy := T.b_ay[b] + vy * u - py
		if qx * qx + qy * qy < portee * portee: return false
	for id in voisins(px, py):
		var d := Piste.hypot(px - x[id], py - y[id])
		if d < rr + r[id] + demi + Piste.hypot(ax[id], ay[id]) + ecart: return false
	return true


func voisins(px: float, py: float) -> PackedInt32Array:
	var res := PackedInt32Array()
	var cx := floori(px / CASE)
	var cy := floori(py / CASE)
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var l: PackedInt32Array = grille.get(Vector2i(cx + dx, cy + dy), PackedInt32Array())
			if l.size(): res.append_array(l)
	return res


## Une borne fauchée, une congère défaite : elle tombe (ou la neige part) dans le sens où la voiture l'a poussée.
func fauche(id: int, an: float) -> void:
	if tombees.has(id): return
	tombees[id] = an
	aRedessiner.append(id)


## Une nouvelle course : les bornes fauchées par la précédente se relèvent, les congères sont refaites.
func releve() -> void:
	for id in tombees: aRedessiner.append(id)
	tombees.clear()


## La voiture touche-t-elle un objet ? La voiture : trois disques le long de son axe, comme contre les
## protections (Piste.barrierHit). Rend [nx, ny, enfoncement, objet] (la normale, de l'objet vers la voiture)
## pour le plus enfoncé, ou rien.
func contact(cx: float, cy: float, cth: float, longueur: float, largeur: float) -> PackedFloat64Array:
	var cand := voisins(cx, cy)
	if cand.is_empty(): return PackedFloat64Array()
	var rr := largeur / 2
	var arm := maxf(0, longueur / 2 - rr)
	var cs := cos(cth)
	var sn := sin(cth)
	var best := PackedFloat64Array()
	var pire := 0.0
	for id in cand:
		if tombees.has(id): continue
		var portee := arm + rr + r[id] + absf(ax[id]) + absf(ay[id])
		if absf(cx - x[id]) > portee or absf(cy - y[id]) > portee: continue
		for d: float in [-arm, 0.0, arm]:
			var px := cx + cs * d
			var py := cy + sn * d
			var qx := x[id]
			var qy := y[id]
			if ax[id] != 0.0 or ay[id] != 0.0:
				var l2 := 4 * (ax[id] * ax[id] + ay[id] * ay[id])
				var u := clampf(((px - x[id] + ax[id]) * 2 * ax[id] + (py - y[id] + ay[id]) * 2 * ay[id]) / l2, 0, 1)
				qx = x[id] - ax[id] + 2 * ax[id] * u
				qy = y[id] - ay[id] + 2 * ay[id] * u
			var ex := px - qx
			var ey := py - qy
			var dist := Piste.hypot(ex, ey)
			var p := rr + r[id] - dist
			if p > pire:
				pire = p
				if dist < 1e-6:
					ex = cx - x[id]; ey = cy - y[id]; dist = maxf(1e-6, Piste.hypot(ex, ey))
				best = PackedFloat64Array([ex / dist, ey / dist, p, id])
	return best


## Le bois et la neige ne font pas d'étincelles (Voiture._marque) ; la pierre, si.
func matiere(id: int) -> String:
	match sorte[id]:
		ROCHER, MURET: return "rail"
		CONGERE: return "tyres"
	return "bois"


## Un buisson est mou : on le percute comme une pile de pneus (Voiture._choc). (Une congère aussi, mais la
## voiture n'y va plus : elle la traverse, Voiture._congere.)
func mou(id: int) -> bool:
	return sorte[id] == CONGERE or sorte[id] == BUISSON

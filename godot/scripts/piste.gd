## Le circuit, tel que le jeu web le calcule (js/track.js).
##
## Rien n'est recalculé ici : les tableaux sortent de `tools/godot-exporte.js`, qui construit le
## circuit avec le code du jeu, puis les écrit en flottants 64 bits. Ce fichier ne porte que les
## LECTURES dont la physique a besoin — interpolations, projection, protections — avec les mêmes
## noms que dans track.js, pour qu'on puisse relire les deux côte à côte.
class_name Piste
extends RefCounted

var id: String
var nom: String
var n: int
var ds: float
var length: float
var freinagesIA := PackedFloat32Array()
var halfWidth: float
var barrierCell: float

var xs: PackedFloat64Array
var ys: PackedFloat64Array
var th: PackedFloat64Array
var nx: PackedFloat64Array
var ny: PackedFloat64Array
var k: PackedFloat64Array
var hwL: PackedFloat64Array
var hwR: PackedFloat64Array
var kerb: PackedFloat64Array
var lines := {}        # racing, jaune, bleu : la position latérale de chaque ligne
var lineK := {}        # leur courbure
var asphaltW := {}     # L, R : la largeur de dégagement en bitume
var bacW := {}         # L, R : la largeur de bac à gravier
var crossings: PackedFloat64Array

# Les protections, en tableaux parallèles (un indice par segment).
var b_ax: PackedFloat64Array
var b_ay: PackedFloat64Array
var b_bx: PackedFloat64Array
## La boîte de chaque protection, épaisseur comprise : un tri rapide avant le balayage (barrierHit).
var b_x0: PackedFloat64Array
var b_x1: PackedFloat64Array
var b_y0: PackedFloat64Array
var b_y1: PackedFloat64Array
var b_by: PackedFloat64Array
var b_tx: PackedFloat64Array
var b_ty: PackedFloat64Array
var b_nx: PackedFloat64Array
var b_ny: PackedFloat64Array
var b_len: PackedFloat64Array
var b_half: PackedFloat64Array
var b_s: PackedFloat64Array
var b_side: PackedFloat64Array
var b_level: PackedFloat64Array
var b_pneus: PackedByteArray
var nBarrieres: int = 0
var barrierGrid := {}  # Vector2i -> PackedInt32Array, dans l'ordre de track.js

var width: float
var tunnels: Array = []    # [premier point, nombre de points]
var lumiereTunnel := {}
## La voie des stands (track.pit) : vide si le circuit n'en a pas. entree, boite, sortie, long,
## separation (bande neutre), largeur, zone (demi-longueur de la zone d'arrêt).
var pit := {}
var asphalte := true    # faux : le circuit n'a pas de dégagement bitumé (asphaltW absent)
var tours := 3
var pays := ""
var drapeau := ""
var theme := ""
# Les plaques posées à la main (track.pads) : surface (0 bitume, 1 gravier), boîte, polygone.
var plaques: Array = []
var objets: ObjetsRallye = null   # GRIP RALLYE : les arbres, rochers, troncs du bord de la spéciale (posés à la demande)
# GRIP RALLYE, UNE SPÉCIALE POINT À POINT (outils/speciale.py) : la route ne se referme pas — le dernier point
# ne mène pas au premier, s reste entre 0 et (n - 1)·ds. On part de `depart`, on s'arrête après `arrivee`,
# les `intermediaires` donnent les temps en route. `foret` : la lisière de la forêt de chaque côté
# (E_L, E_R : sa distance au centre de la route ; G_L, G_R : jusqu'où elle s'étend).
var ouverte := false
var depart := 0.0
var arrivee := 0.0
var intermediaires := PackedFloat64Array()
var foret := {}
# LES SURFACES D'UNE SPÉCIALE (outils/speciale.py, surfaces) : celle de chaque point (sol : Rallye.TERRE,
# ASPHALTE, NEIGE, GLACE), et ce qu'elles donnent, fondues d'une section à l'autre sur Rallye.FONDU_SOL
# mètres : poids[surface] (de 0 à 1, pour le dessin) et adherence (sur celle de la terre, pour la
# physique et les notes). Sans surfaces (les circuits) : de la terre partout, adherence vide (1).
var decor := ""          # le décor d'une spéciale : "foret", "montagne", "neige"
var lieu := ""
var sol := PackedFloat64Array()
var poids := {}          # surface → PackedFloat64Array
var adherence := PackedFloat64Array()
# L'ALTITUDE D'UNE SPÉCIALE (outils/speciale.py, altitudes, tremplins) : celle de chaque point (alt, en
# mètres) et sa pente (pente, en m par m) ; les tremplins (leur lèvre, en mètres). Sans altitude (les
# circuits) : tout à plat.
var alt := PackedFloat64Array()
var pente := PackedFloat64Array()
var tremplins := PackedFloat64Array()
# LES PAYSAGES PAR ZONES (outils/speciale.py, zones ; Bruno : « il ne faut pas que toutes les spéciales soient en
# forêts. Certaines (Pologne) doivent avoir des zones avec des champs (de fleurs notamment). D'autre des ravins
# (Grèce) etc ») : [début, fin (m), côté (1 : la gauche, +lat ; -1 : la droite), sorte (« champ », « ravin »,
# « lac »), d0, d1, graine] — d0 : où elle commence, du centre de la route (zoneBord : plus loin aux deux bouts
# d'un ravin ou d'un lac, qui s'ouvrent sur ZONE_BOUT mètres) ; d1 : où elle finit. ForetVue les dessine ; un
# ravin, un lac, on y tombe (chute)
var zones: Array = []
const ZONE_BOUT := 30.0
const ZONE_EVASE := 40.0
const CHUTE := 1.0        # on tombe quand le centre de la voiture passe la lèvre (la rive) de tant de mètres


static func charge(chemin: String) -> Piste:
	var p := Piste.new()
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(chemin + ".json"))
	if meta.has("compact"): return p._chargeCompact(meta, chemin)
	var blob := FileAccess.get_file_as_bytes(chemin + ".bin").to_float64_array()
	var lit := func(cle: String) -> PackedFloat64Array:
		var r: Array = meta.index[cle]
		return blob.slice(int(r[0]), int(r[0]) + int(r[1]))
	p.id = meta.id
	p.nom = meta.nom
	p.tours = int(meta.tours)
	p.pays = meta.get("pays", "")
	p.drapeau = meta.get("drapeau", "")
	p.theme = meta.get("theme", "")
	p.asphalte = meta.get("asphalte", true)
	p.tunnels = meta.get("tunnels", [])
	p.lumiereTunnel = meta.get("lumiereTunnel", {})
	var sc: PackedFloat64Array = lit.call("scalaires")
	p.n = int(sc[0]); p.ds = sc[1]; p.length = sc[2]; p.halfWidth = sc[3]; p.barrierCell = sc[4]; p.width = sc[5]
	p.xs = lit.call("xs"); p.ys = lit.call("ys"); p.th = lit.call("th")
	p.nx = lit.call("nx"); p.ny = lit.call("ny"); p.k = lit.call("k")
	p.hwL = lit.call("hwL"); p.hwR = lit.call("hwR"); p.kerb = lit.call("kerb")
	for l in ["racing", "jaune", "bleu"]:
		p.lines[l] = lit.call("ligne_" + l)
		p.lineK[l] = lit.call("lineK_" + l)
	for c in ["L", "R"]:
		p.asphaltW[c] = lit.call("asphaltW_" + c)
		p.bacW[c] = lit.call("bacW_" + c)
	p.crossings = lit.call("croisements")
	if (meta.index as Dictionary).has("stands"):
		var st: PackedFloat64Array = lit.call("stands")
		if st.size() == 7:
			p.pit = { entree = st[0], boite = st[1], sortie = st[2], long = st[3], separation = st[4], largeur = st[5], zone = st[6] }
	var pl: PackedFloat64Array = lit.call("plaques")
	var o := 0
	while o < pl.size():
		var nb := int(pl[o + 1])
		p.plaques.append({ gravier = pl[o] == 1, bbox = [pl[o + 2], pl[o + 3], pl[o + 4], pl[o + 5]], poly = pl.slice(o + 6, o + 6 + nb * 2) })
		o += 6 + nb * 2
	p._chargeBarrieres(lit.call("barrieres"), (meta.barriere.champs as Array).size())
	p.freinagesIA = ZonesFreinage.prepare(p, meta.get("freinagesIA", []))
	if meta.get("ouverte", false):
		p.ouverte = true
		p.depart = float(meta.depart); p.arrivee = float(meta.arrivee)
		p.intermediaires = PackedFloat64Array(meta.get("intermediaires", []))
		for c in ["E_L", "G_L", "E_R", "G_R"]:
			if (meta.index as Dictionary).has("foret_" + c): p.foret[c] = lit.call("foret_" + c)
		p.decor = meta.get("decor", "foret")
		p.lieu = meta.get("lieu", "")
		if (meta.index as Dictionary).has("sol"): p.sol = lit.call("sol")
		p.prepareSols()
		if (meta.index as Dictionary).has("alt"):
			p.alt = lit.call("alt"); p.pente = lit.call("pente")
		p.tremplins = PackedFloat64Array(meta.get("tremplins", []))
		p.zones = meta.get("zones", [])
	return p


## LE FORMAT COMPACT des vraies spéciales (outils/speciale.py, compacte) : un point tous les `pas` mètres de
## chaque champ, en flottants 32 bits compressés (.binz). On les remet au mètre — la route par une courbe de
## Catmull-Rom, le reste en ligne droite, la surface au plus proche — puis on recalcule ce que le fichier
## n'a pas, comme outils/speciale.py le calcule : le cap et la courbure (cap_courbure), les normales, la
## courbure des lignes (courbure_ligne), la pente.
func _chargeCompact(meta: Dictionary, chemin: String) -> Piste:
	var c: Dictionary = meta.compact
	var pas := int(c.pas)
	var M := int(c.n)
	var q := int(c.points)
	var f := FileAccess.get_file_as_bytes(chemin + ".binz").decompress_dynamic(-1, FileAccess.COMPRESSION_DEFLATE).to_float32_array()
	var champs := {}
	var o := 0
	for champ in c.champs:
		champs[champ] = f.slice(o, o + q)
		o += q
	var auMetre := func(v: PackedFloat32Array, mode: int) -> PackedFloat64Array:
		var r := PackedFloat64Array()
		r.resize(M)
		for i in M:
			var j := int(i / pas)
			var t := float(i % pas) / pas
			if j >= q - 1:
				r[i] = v[q - 1]; continue
			if mode == 2:
				r[i] = v[j] if t < 0.5 else v[j + 1]
			elif mode == 1:
				var a := v[maxi(0, j - 1)]
				var b := v[j]
				var cc := v[j + 1]
				var d := v[mini(q - 1, j + 2)]
				var t2 := t * t
				r[i] = 0.5 * (2.0 * b + (cc - a) * t + (2.0 * a - 5.0 * b + 4.0 * cc - d) * t2 + (3.0 * b - a - 3.0 * cc + d) * t2 * t)
			else:
				r[i] = v[j] + (v[j + 1] - v[j]) * t
		return r
	id = meta.id
	nom = meta.nom
	tours = 1
	pays = meta.get("pays", "")
	theme = meta.get("theme", "forest")
	asphalte = false
	n = M; ds = 1.0; length = float(M)
	halfWidth = float(c.demi); barrierCell = 16.0; width = 2.0 * halfWidth
	xs = auMetre.call(champs.xs, 1); ys = auMetre.call(champs.ys, 1)
	hwL = auMetre.call(champs.hwL, 0); hwR = auMetre.call(champs.hwR, 0)
	# le cap (np.gradient, déroulé), la courbure (sa dérivée, lissée sur ±2), les normales
	var cap := PackedFloat64Array()
	cap.resize(n)
	for i in n:
		var a := maxi(0, i - 1)
		var b := mini(n - 1, i + 1)
		cap[i] = atan2(ys[b] - ys[a], xs[b] - xs[a])
		if i > 0: cap[i] = cap[i - 1] + wrapf(cap[i] - cap[i - 1], -PI, PI)
	var dk := PackedFloat64Array()
	dk.resize(n)
	for i in n:
		var a := maxi(0, i - 1)
		var b := mini(n - 1, i + 1)
		dk[i] = (cap[b] - cap[a]) / (b - a)
	k = _lisseOuvert(dk, 2)
	th.resize(n); nx.resize(n); ny.resize(n)
	for i in n:
		th[i] = wrapf(cap[i], -PI, PI)
		nx[i] = sin(th[i]); ny[i] = -cos(th[i])
	kerb = PackedFloat64Array(); kerb.resize(n)
	for l in ["racing", "jaune", "bleu"]:
		lines[l] = auMetre.call(champs["ligne_" + l], 0)
		lineK[l] = _courbureLigne(lines[l])
	for cote in ["L", "R"]:
		var z := PackedFloat64Array(); z.resize(n)
		asphaltW[cote] = z; bacW[cote] = z.duplicate()
	crossings = PackedFloat64Array()
	_chargeBarrieres(PackedFloat64Array(), 14)
	freinagesIA = ZonesFreinage.prepare(self, [])
	ouverte = true
	depart = float(meta.depart); arrivee = float(meta.arrivee)
	intermediaires = PackedFloat64Array(meta.get("intermediaires", []))
	for cc in ["E_L", "G_L", "E_R", "G_R"]: foret[cc] = auMetre.call(champs["foret_" + cc], 0)
	decor = meta.get("decor", "foret")
	lieu = meta.get("lieu", "")
	sol = auMetre.call(champs.sol, 2)
	prepareSols()
	alt = auMetre.call(champs.alt, 0)
	pente.resize(n)
	for i in n:
		var a := maxi(0, i - 1)
		var b := mini(n - 1, i + 1)
		pente[i] = (alt[b] - alt[a]) / (b - a)
	tremplins = PackedFloat64Array(meta.get("tremplins", []))
	zones = meta.get("zones", [])
	return self


## Où commence une zone, du centre de la route, en s (outils/speciale.py, zone_bord) : d0, plus loin aux deux
## bouts d'un ravin ou d'un lac ; INF hors de la zone.
static func zoneBord(z: Array, s_: float) -> float:
	var u := minf(s_ - float(z[0]), float(z[1]) - s_)
	if u < 0: return INF
	if z[3] == "champ": return float(z[4])
	var f := minf(1.0, u / ZONE_BOUT)
	return float(z[4]) + (1 - f) * (1 - f) * ZONE_EVASE


## La voiture (en s, à lat du centre de la route) est-elle tombée dans un ravin, ou à l'eau ? Rend la sorte de la
## zone (« ravin », « lac »), ou "".
func chute(s_: float, lat_: float) -> String:
	for z in zones:
		if z[3] == "champ" or s_ < float(z[0]) or s_ > float(z[1]): continue
		if signf(lat_) != float(z[2]): continue
		if absf(lat_) > zoneBord(z, s_) + CHUTE: return z[3]
	return ""


## Une moyenne glissante sur ±w (outils/speciale.py, lisse_ouvert) : la fenêtre se resserre aux bouts.
static func _lisseOuvert(a: PackedFloat64Array, w: int) -> PackedFloat64Array:
	var m := a.size()
	var cumul := PackedFloat64Array()
	cumul.resize(m + 1)
	for i in m: cumul[i + 1] = cumul[i] + a[i]
	var r := PackedFloat64Array()
	r.resize(m)
	for i in m:
		var lo := maxi(0, i - w)
		var hi := mini(m, i + w + 1)
		r[i] = (cumul[hi] - cumul[lo]) / (hi - lo)
	return r


## La courbure d'une ligne (outils/speciale.py, courbure_ligne) : le cercle par trois points, lissé sur ±2.
func _courbureLigne(lat: PackedFloat64Array) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	out.resize(n)
	for i in range(1, n - 1):
		var ax := xs[i] + nx[i] * lat[i] - xs[i - 1] - nx[i - 1] * lat[i - 1]
		var ay := ys[i] + ny[i] * lat[i] - ys[i - 1] - ny[i - 1] * lat[i - 1]
		var bx := xs[i + 1] + nx[i + 1] * lat[i + 1] - xs[i] - nx[i] * lat[i]
		var by := ys[i + 1] + ny[i + 1] * lat[i + 1] - ys[i] - ny[i] * lat[i]
		var la := sqrt(ax * ax + ay * ay)
		var lb := sqrt(bx * bx + by * by)
		if la < 1e-4 or lb < 1e-4: continue
		out[i] = 2.0 * wrapf(atan2(by, bx) - atan2(ay, ax), -PI, PI) / (la + lb)
	out[0] = out[1]; out[n - 1] = out[n - 2]
	return _lisseOuvert(out, 2)


## Les poids de chaque surface (fondus), et l'adhérence qui en vient (Rallye.ADHERENCES).
func prepareSols() -> void:
	poids.clear()
	adherence = PackedFloat64Array()
	if sol.size() != n: return
	var r := int(Rallye.FONDU_SOL / ds / 2)
	for code in Rallye.SOLS:
		var brut := PackedFloat64Array()
		brut.resize(n)
		var present := false
		for i in n:
			if int(sol[i]) == code:
				brut[i] = 1.0; present = true
		if not present: continue
		# une moyenne glissante (sommes cumulées) : la surface change en douceur
		var cumul := PackedFloat64Array()
		cumul.resize(n + 1)
		for i in n: cumul[i + 1] = cumul[i] + brut[i]
		var w := PackedFloat64Array()
		w.resize(n)
		for i in n:
			var a := maxi(0, i - r)
			var b := mini(n, i + r + 1)
			w[i] = (cumul[b] - cumul[a]) / (b - a)
		poids[code] = w
	adherence.resize(n)
	for i in n:
		var t := 0.0
		for code in poids: t += poids[code][i] * float(Rallye.ADHERENCES[code])
		adherence[i] = t


## L'adhérence de la route en s, sur celle de la terre (1 sans surfaces).
func adherenceAt(s: float) -> float:
	if adherence.is_empty(): return 1.0
	return adherence[idx(s)]


## L'adhérence de la route en s avec ces pneus (Rallye.PNEUS : surface → facteur) : chaque surface pèse ce qu'elle
## pèse dans le fondu (poids) ; sans surfaces, la terre.
func adherencePneus(s: float, pneus: Dictionary) -> float:
	if pneus.is_empty(): return adherenceAt(s)
	if adherence.is_empty(): return float(pneus.get(Rallye.TERRE, 1.0))
	var i := idx(s)
	var t := 0.0
	for code in poids: t += poids[code][i] * float(Rallye.ADHERENCES[code]) * float(pneus.get(code, 1.0))
	return t


## Un facteur par surface (les pneus : Rallye.PNEUS[…].accel), mêlé comme le sol au point s (poids).
func facteurSol(s: float, f: Dictionary) -> float:
	if f.is_empty(): return 1.0
	if adherence.is_empty(): return float(f.get(Rallye.TERRE, 1.0))
	var i := idx(s)
	var t := 0.0
	for code in poids: t += poids[code][i] * float(f.get(code, 1.0))
	return t


## La surface qui domine en s (Rallye.TERRE sans surfaces).
func solAt(s: float) -> int:
	if sol.is_empty(): return Rallye.TERRE
	return int(sol[idx(s)])


## L'altitude de la route en s (m), entre deux points ; 0 sans altitude.
func altAt(s: float) -> float:
	return _entre(alt, s)


## La pente de la route en s (m par m : 0,09 pour 9 %, > 0 en montée), entre deux points ; 0 sans altitude.
func penteAt(s: float) -> float:
	return _entre(pente, s)


func _entre(a: PackedFloat64Array, s: float) -> float:
	if a.is_empty(): return 0.0
	var f := clampf(s / ds, 0.0, n - 1.0)
	var i := mini(int(f), n - 2)
	var t := f - i
	return a[i] * (1 - t) + a[i + 1] * t


func _chargeBarrieres(a: PackedFloat64Array, largeur: int) -> void:
	nBarrieres = a.size() / largeur
	for arr in ["b_ax", "b_ay", "b_bx", "b_by", "b_tx", "b_ty", "b_nx", "b_ny", "b_len", "b_half", "b_s", "b_side", "b_level"]:
		var v := PackedFloat64Array()
		v.resize(nBarrieres)
		set(arr, v)
	b_pneus.resize(nBarrieres)
	for i in nBarrieres:
		var o := i * largeur
		b_ax[i] = a[o]; b_ay[i] = a[o + 1]; b_bx[i] = a[o + 2]; b_by[i] = a[o + 3]
		b_tx[i] = a[o + 4]; b_ty[i] = a[o + 5]; b_nx[i] = a[o + 6]; b_ny[i] = a[o + 7]
		b_len[i] = a[o + 8]; b_half[i] = a[o + 9]; b_s[i] = a[o + 10]; b_side[i] = a[o + 11]
		b_level[i] = a[o + 12]; b_pneus[i] = int(a[o + 13])
	for arr in ["b_x0", "b_x1", "b_y0", "b_y1"]:
		var v := PackedFloat64Array()
		v.resize(nBarrieres)
		set(arr, v)
	for i in nBarrieres:
		var h := b_half[i]
		var ex := b_ax[i] + b_tx[i] * b_len[i]
		var ey := b_ay[i] + b_ty[i] * b_len[i]
		b_x0[i] = minf(minf(b_ax[i], b_bx[i]), ex) - h; b_x1[i] = maxf(maxf(b_ax[i], b_bx[i]), ex) + h
		b_y0[i] = minf(minf(b_ay[i], b_by[i]), ey) - h; b_y1[i] = maxf(maxf(b_ay[i], b_by[i]), ey) + h
	# La grille se reconstruit exactement comme dans track.js : même parcours, même ordre.
	var C := barrierCell
	for id in nBarrieres:
		var h := b_half[id]
		for x in range(int(floorf((minf(b_ax[id], b_bx[id]) - h) / C)), int(floorf((maxf(b_ax[id], b_bx[id]) + h) / C)) + 1):
			for y in range(int(floorf((minf(b_ay[id], b_by[id]) - h) / C)), int(floorf((maxf(b_ay[id], b_by[id]) + h) / C)) + 1):
				var cle := Vector2i(x, y)
				if not barrierGrid.has(cle):
					barrierGrid[cle] = PackedInt32Array()
				var l: PackedInt32Array = barrierGrid[cle]
				l.append(id)
				barrierGrid[cle] = l


# ---------- les mêmes aides que js/util.js ----------
static func clamp_(v: float, a: float, b: float) -> float:
	return a if v < a else (b if v > b else v)


## Math.hypot de V8 : normalisé par le plus grand, sommé avec compensation de Kahan. Le
## sqrt(x*x + y*y) naïf diffère de lui dans un tiers des cas, à la dernière décimale.
static func hypot(a: float, b: float) -> float:
	var x := absf(a)
	var y := absf(b)
	var m := x if x > y else y
	if m == 0.0:
		return 0.0
	var n1 := x / m
	var somme := n1 * n1
	var comp := (somme - 0.0) - somme
	var n2 := y / m
	var terme := n2 * n2 - comp
	somme = somme + terme
	return sqrt(somme) * m


# ---------- les lectures de track.js ----------
func wrap_(s: float) -> float:
	# une spéciale ne boucle pas : on reste sur la route, entre ses deux bouts
	if ouverte: return clampf(s, 0.0, (n - 1) * ds)
	s = fmod(s, length)
	return s + length if s < 0.0 else s


func idx(s: float) -> int:
	return int(floorf(wrap_(s) / ds)) % n


func _lerp(arr: PackedFloat64Array, s: float) -> float:
	var w := wrap_(s) / ds
	var fl := floorf(w)
	var i := int(fl) % n
	var j := (i + 1) % n
	return arr[i] + (arr[j] - arr[i]) * (w - fl)


func curvAt(s: float) -> float:
	return _lerp(k, s)


func headingAt(s: float) -> float:
	var w := wrap_(s) / ds
	var fl := floorf(w)
	var i := int(fl) % n
	var j := (i + 1) % n
	var d := th[j] - th[i]
	while d > PI: d -= 2 * PI
	while d < -PI: d += 2 * PI
	return th[i] + d * (w - fl)


func curvAtLat(s: float, lat: float) -> float:
	var kk := curvAt(s)
	return kk / maxf(0.25, 1 + kk * lat)


func kerbAt(s: float) -> float:
	return _lerp(kerb, s)


func hwLeftAt(s: float) -> float:
	return _lerp(hwL, s)


func hwRightAt(s: float) -> float:
	return _lerp(hwR, s)


## Où viser pour la position de levier demandée : de -1 (corde) à +1 (extérieur), et au-delà de
## -1 la voie des stands, mêlée à la ligne intérieure pour un rabattement progressif (track.js).
func targetLat(s: float, sel: float) -> float:
	var r := _lerp(lines.racing, s)
	if sel >= 0:
		return r + (_lerp(lines.jaune, s) - r) * minf(1, sel)
	var dedans := r + (_lerp(lines.bleu, s) - r) * minf(1, -sel)
	if sel > -1: return dedans
	var p := pitAt(s)
	if p.is_empty(): return dedans
	return dedans + (float(p.lat) - dedans) * minf(1, -sel - 1)


## Où est la voie des stands à cette abscisse (track.js, pitAt) : vide hors de la voie. Une voie
## parallèle au bord droit de la piste, avec deux courtes bretelles ; `boite` est la distance signée
## à la zone d'arrêt, `dansZone` dit qu'on y est.
func pitAt(s: float) -> Dictionary:
	if pit.is_empty(): return {}
	var p := pit
	var span := wrap_(float(p.sortie) - float(p.entree))
	var d := wrap_(s - float(p.entree))
	if d > span: return {}
	var u := d / span
	var ecart := minf(1, minf(u / 0.12, (1 - u) / 0.14))
	var dBoite := wrap_(s - float(p.boite))
	var bord := hwRightAt(s)
	var interne := -(bord + float(p.separation) * ecart)
	var externe := interne - float(p.largeur) * (0.4 + 0.6 * ecart)
	var boite := dBoite - length if dBoite > length / 2 else dBoite
	return { u = u, ecart = ecart, interne = interne, externe = externe, lat = (interne + externe) / 2,
		boite = boite, dansZone = absf(boite) < float(p.zone) }


## Les garages (track.pitGarages) : trois, au fond de la voie, centrés sur la boîte.
func pitGarages() -> Array:
	if pit.is_empty(): return []
	var w := 16.0
	var h := w * 287 / 880
	var out := []
	for dec in [-w, 0.0, w]:
		var ss := wrap_(float(pit.boite) + dec)
		var z := pitAt(ss)
		if z.is_empty(): continue
		var c := pos2(ss, float(z.externe) - h / 2)
		out.append({ x = c[0], y = c[1], a = headingAt(ss) + PI, w = w, h = h, s = ss })
	return out


func lineCurv(s: float, sel: float) -> float:
	var r := _lerp(lineK.racing, s)
	if sel < 0:
		return r + (_lerp(lineK.bleu, s) - r) * minf(1, -sel)
	return r + (_lerp(lineK.jaune, s) - r) * minf(1, sel)


## Le point de la ligne centrale le plus proche, cherché dans une fenêtre autour de `nearS`.
## Rend [s, i, lat].
func project(x: float, y: float, nearS: float, window: int = 8) -> PackedFloat64Array:
	var N := n
	var W := window
	var i0 := idx(nearS)
	var best := i0
	var bd := INF
	for d in range(-W, W + 1):
		var i := ((i0 + d) % N + N) % N
		if ouverte and (i0 + d < 0 or i0 + d >= N): continue
		var dx := x - xs[i]
		var dy := y - ys[i]
		var dd := dx * dx + dy * dy
		if dd < bd:
			bd = dd; best = i
	var i := best
	var j := (i + 1) % N
	var h := (i - 1 + N) % N
	if ouverte:
		j = mini(i + 1, N - 1); h = maxi(i - 1, 0)
	var bi := i
	var t := 0.0
	for k in 2:
		var a := h if k == 0 else i
		var b := i if k == 0 else j
		var ax := xs[a]
		var ay := ys[a]
		var vx := xs[b] - ax
		var vy := ys[b] - ay
		var l2 := vx * vx + vy * vy
		if l2 == 0.0: l2 = 1e-9
		var u := clamp_(((x - ax) * vx + (y - ay) * vy) / l2, 0, 1)
		var px := ax + vx * u
		var py := ay + vy * u
		var dd := (x - px) * (x - px) + (y - py) * (y - py)
		if dd < bd:
			bd = dd; bi = a; t = u
	var sOut := (bi + t) * ds
	return PackedFloat64Array([sOut, bi, (x - xs[bi]) * nx[bi] + (y - ys[bi]) * ny[bi]])


func pos(s: float, lat: float) -> Vector2:
	# Vector2 est en simple précision : on ne s'en sert que pour dessiner. La physique lit pos2.
	var p := pos2(s, lat)
	return Vector2(p[0], p[1])


func pos2(s: float, lat: float) -> PackedFloat64Array:
	var w := wrap_(s) / ds
	var fl := floorf(w)
	var i := int(fl) % n
	var j := (i + 1) % n
	var f := w - fl
	var x := xs[i] + (xs[j] - xs[i]) * f
	var y := ys[i] + (ys[j] - ys[i]) * f
	var nnx := nx[i] + (nx[j] - nx[i]) * f
	var nny := ny[i] + (ny[j] - ny[i]) * f
	return PackedFloat64Array([x + nnx * lat, y + nny * lat])


func diff(a: float, b: float) -> float:
	var d := wrap_(b) - wrap_(a)
	if ouverte: return d
	var L := length
	if d > L / 2: d -= L
	if d <= -L / 2: d += L
	return d


## La surface hors de la chaussée (track.runoffSurfaceAt) : asphalt, gravel ou grass.
func surfaceAt(s: float, lat: float) -> String:
	var gauche := lat >= 0
	var d := absf(lat) - (hwLeftAt(s) if gauche else hwRightAt(s))
	if d <= 0: return "asphalt"
	if not plaques.is_empty():
		var q := pos2(s, lat)
		var sur := padAt(q[0], q[1])
		if sur != "": return sur
	var c := "L" if gauche else "R"
	if asphalte and d <= _lerp(asphaltW[c], s): return "asphalt"
	if d <= _lerp(bacW[c], s): return "gravel"
	return "grass"


## Sous un tunnel (les mêmes bornes que le décor et les projecteurs du jeu web).
func sousTunnel(s: float) -> bool:
	var k := idx(s)
	for t in tunnels:
		if ((k - int(t[0])) % n + n) % n < int(t[1]): return true
	return false


## car.runoffAsphalt : un dégagement où l'on garde de l'adhérence.
func runoffAsphaltAt(s: float, lat: float) -> bool:
	if not asphalte: return false
	return surfaceAt(s, lat) == "asphalt"


func padAt(x: float, y: float) -> String:
	for k in range(plaques.size() - 1, -1, -1):
		var p: Dictionary = plaques[k]
		var b: Array = p.bbox
		if x < b[0] or x > b[1] or y < b[2] or y > b[3]: continue
		var poly: PackedFloat64Array = p.poly
		var m := poly.size() / 2
		var dedans := false
		var j := m - 1
		for i in m:
			var xi := poly[i * 2]
			var yi := poly[i * 2 + 1]
			var xj := poly[j * 2]
			var yj := poly[j * 2 + 1]
			if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
				dedans = not dedans
			j = i
		if dedans: return "gravel" if p.gravier else "asphalt"
	return ""


# ---------- les protections ----------
func barrierLevelAt(s: float) -> int:
	for over in crossings:
		if absf(diff(s, over * ds)) < 24:
			return 1
	return 0


func barrierCandidates(x0: float, y0: float, x1: float, y1: float, pad: float) -> PackedInt32Array:
	# l'ordre de la première rencontre, comme le Set de track.js
	var ids := PackedInt32Array()
	if nBarrieres == 0:
		return ids
	var C := barrierCell
	for x in range(int(floorf((minf(x0, x1) - pad) / C)), int(floorf((maxf(x0, x1) + pad) / C)) + 1):
		for y in range(int(floorf((minf(y0, y1) - pad) / C)), int(floorf((maxf(y0, y1) + pad) / C)) + 1):
			var l: PackedInt32Array = barrierGrid.get(Vector2i(x, y), PackedInt32Array())
			for id in l:
				if not ids.has(id): ids.append(id)
	return ids


## Balayage continu d'un disque contre un segment épaissi : corps et extrémités.
## Rend [t, nx, ny, depth], ou un tableau vide.
func sweepBarrier(x: float, y: float, dx: float, dy: float, b: int, r: float) -> PackedFloat64Array:
	r += b_half[b]
	var tx := b_tx[b]
	var ty := b_ty[b]
	var ln := b_len[b]
	var u := (x - b_ax[b]) * tx + (y - b_ay[b]) * ty
	var v := (x - b_ax[b]) * -ty + (y - b_ay[b]) * tx
	var du := dx * tx + dy * ty
	var dv := dx * -ty + dy * tx
	var best := PackedFloat64Array()
	var q := clamp_(u, 0, ln)
	var ex := u - q
	var dist := hypot(ex, v)
	if dist < r:
		var nnx := (ex * tx - v * ty) / dist if dist > 1e-8 else b_nx[b]
		var nny := (ex * ty + v * tx) / dist if dist > 1e-8 else b_ny[b]
		best = _accepte(best, 0, nnx, nny, r - dist, dx, dy)
	if absf(dv) > 1e-10:
		for k in 2:
			var sgn := -1.0 if k == 0 else 1.0
			var t: float = (sgn * r - v) / dv
			var along := u + du * t
			if along >= 0 and along <= ln:
				best = _accepte(best, t, -ty * sgn, tx * sgn, 0, dx, dy)
	var aa := dx * dx + dy * dy
	if aa > 1e-12:
		for k in 2:
			var e2: float = u - (0.0 if k == 0 else ln)
			var bb := 2 * (e2 * du + v * dv)
			var cc := e2 * e2 + v * v - r * r
			var disc := bb * bb - 4 * aa * cc
			if disc < 0:
				continue
			var t := (-bb - sqrt(disc)) / (2 * aa)
			var px := e2 + du * t
			var py := v + dv * t
			best = _accepte(best, t, (px * tx - py * ty) / r, (px * ty + py * tx) / r, 0, dx, dy)
	return best


static func _accepte(best: PackedFloat64Array, t: float, nnx: float, nny: float, depth: float, dx: float, dy: float) -> PackedFloat64Array:
	if t < 0 or t > 1 or dx * nnx + dy * nny >= -1e-9:
		return best
	if best.is_empty() or t < best[0]:
		return PackedFloat64Array([t, nnx, nny, depth])
	return best


## Le premier contact des trois disques de la carrosserie (nez, habitacle, arrière) entre la
## position `from` et la position actuelle. Rend [t, nx, ny, depth, barriere], ou vide.
func barrierHit(car, fx: float, fy: float, fth: float) -> PackedFloat64Array:
	var pad: float = car.cls.length / 2 + car.cls.width / 2
	var cand := barrierCandidates(fx, fy, car.x, car.y, pad)
	if cand.is_empty():
		return PackedFloat64Array()
	var r: float = car.cls.width / 2
	var arm := maxf(0, car.cls.length / 2 - r)
	var best := PackedFloat64Array()
	var niveau := barrierLevelAt(car.s)
	# Les seules protections qu'un disque peut toucher : celles dont la boîte croise la boîte du
	# trajet des trois centres, élargie du rayon. Les autres ne rendraient rien ; l'ordre est gardé,
	# le résultat est le même, sans les quelque 1 500 balayages par image que coûtait le GDScript.
	var m := arm + r + 0.05
	var x0 := minf(fx, car.x) - m
	var x1 := maxf(fx, car.x) + m
	var y0 := minf(fy, car.y) - m
	var y1 := maxf(fy, car.y) + m
	var proches := PackedInt32Array()
	for b in cand:
		if int(b_level[b]) != niveau or b_x1[b] < x0 or b_x0[b] > x1 or b_y1[b] < y0 or b_y0[b] > y1:
			continue
		proches.append(b)
	if proches.is_empty():
		return best
	for d in [-arm, 0.0, arm]:
		var x: float = fx + cos(fth) * d
		var y: float = fy + sin(fth) * d
		var dx: float = car.x + cos(car.th) * d - x
		var dy: float = car.y + sin(car.th) * d - y
		for b in proches:
			var hit := sweepBarrier(x, y, dx, dy, b, r)
			if not hit.is_empty() and (best.is_empty() or hit[0] < best[0]):
				best = hit
				best.append(b)
	return best


func lineLat(nomLigne: String, s: float) -> float:
	return _lerp(lines[nomLigne], s)



## Tout ce que le moteur C++ (natif/) doit connaître du circuit.
func pourNatif() -> Dictionary:
	var b := PackedFloat64Array()
	b.resize(nBarrieres * 14)
	for i in nBarrieres:
		var o := i * 14
		b[o] = b_ax[i]; b[o + 1] = b_ay[i]; b[o + 2] = b_bx[i]; b[o + 3] = b_by[i]; b[o + 4] = b_tx[i]; b[o + 5] = b_ty[i]
		b[o + 6] = b_nx[i]; b[o + 7] = b_ny[i]; b[o + 8] = b_len[i]; b[o + 9] = b_half[i]; b[o + 10] = b_s[i]; b[o + 11] = b_side[i]
		b[o + 12] = b_level[i]; b[o + 13] = b_pneus[i]
	var pl := PackedFloat64Array()
	for p in plaques:
		pl.append(1.0 if p.gravier else 0.0); pl.append(p.poly.size() / 2)
		for q in p.bbox: pl.append(q)
		pl.append_array(p.poly)
	var st := PackedFloat64Array()
	if not pit.is_empty():
		st = PackedFloat64Array([pit.entree, pit.boite, pit.sortie, pit.long, pit.separation, pit.largeur, pit.zone])
	return { n = n, ds = ds, length = length, halfWidth = halfWidth, barrierCell = barrierCell, asphalte = asphalte, stands = st,
		xs = xs, ys = ys, th = th, nx = nx, ny = ny, k = k, hwL = hwL, hwR = hwR, kerb = kerb,
		ligne_racing = lines.racing, ligne_jaune = lines.jaune, ligne_bleu = lines.bleu,
		lineK_racing = lineK.racing, lineK_jaune = lineK.jaune, lineK_bleu = lineK.bleu,
		asphaltW_L = asphaltW.L, asphaltW_R = asphaltW.R, bacW_L = bacW.L, bacW_R = bacW.R,
		croisements = crossings, barrieres = b, plaques = pl }

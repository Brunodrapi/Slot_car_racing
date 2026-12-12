## GRIP RALLYE : LE CHOIX DU RALLYE, PUIS DE LA SPÉCIALE (Bruno : « tu peux me refaire les rally avec les
## différentes spéciales. ça te donne aussi l'ambiance visuelle des spéciales ») — la carte RALLYE du menu y
## mène. D'abord les rallyes (Rallye.rallyes : donnees/rallyes.json, outils/rallyes.py) : une carte par
## rallye, à sa couleur, avec la carte de ses spéciales à leur vraie place, son nom, son pays, sa phrase (la
## route, le décor), le nombre de spéciales et de kilomètres, tes temps. On en touche un : ses spéciales,
## une carte chacune — son tracé coloré par surface (la terre, l'asphalte, la neige, la glace), le départ en
## vert, l'arrivée en rouge, les intermédiaires en travers, les sauts ; son nom, sa longueur, ses surfaces,
## son sommet, ton record avec ta voiture. On la touche (ou Entrée), on part. RETOUR (ou Échap) remonte
## d'un cran ; au retour d'une spéciale, on retrouve les spéciales de son rallye.
## Sous le titre, JOUR / NUIT (Bruno : « tu me mettras aussi les versions de nuit ») : toutes les spéciales,
## et le rallye entier, de nuit (App.reglages.nuitRallye ; la touche N) ; la nuit a ses records à part.
## Tout vient de l'index : l'écran ne charge aucune spéciale. La page défile (le doigt, la molette, les
## flèches). Dessiné d'un bloc, à l'échelle d'un téléphone de 390 points de large debout, ou d'un écran de
## 720 de haut.
class_name ChoixSpeciale
extends Control

const FOND := Color("#1b201c")
# la couleur de chaque décor : [le fond de la carte, son encre]
const COULEURS := {
	"foret": [Color("#2f4a2c"), Color("#f6eacf")], "montagne": [Color("#3f4a56"), Color("#f6eacf")],
	"neige": [Color("#dfe9f1"), Color("#14202c")], "savane": [Color("#8a4f2a"), Color("#fbe9cf")],
	"maquis": [Color("#5b6a3c"), Color("#f6eacf")], "eucalyptus": [Color("#3d5a4a"), Color("#f6eacf")],
	"plaine": [Color("#5f6f34"), Color("#f6eacf")], "pinede": [Color("#3a4f33"), Color("#f6eacf")],
	"finlande": [Color("#2b4a3f"), Color("#f6eacf")], "grece": [Color("#c9b994"), Color("#2a2418")],
	"chili": [Color("#4d5a2f"), Color("#f6eacf")], "centrale": [Color("#3b5233"), Color("#f6eacf")],
	"japon": [Color("#2c4f47"), Color("#f6eacf")], "corse": [Color("#6a6446"), Color("#f6eacf")],
	"mexique": [Color("#a3683a"), Color("#fff1d9")], "jungle": [Color("#1e4a2b"), Color("#f6eacf")],
	"norvege": [Color("#2c4553"), Color("#f6eacf")], "croatie": [Color("#485c38"), Color("#f6eacf")],
}
const SOL_COULEUR := { Rallye.TERRE: Color("#b8875a"), Rallye.ASPHALTE: Color("#3b3d41"), Rallye.NEIGE: Color("#ffffff"), Rallye.GLACE: Color("#7cc8ff") }
# (le tracé de l'aperçu : l'asphalte en gris clair, pour se voir sur les cartes sombres)
const SOL_TRACE := { Rallye.TERRE: Color("#c99a68"), Rallye.ASPHALTE: Color("#a4a9b0"), Rallye.NEIGE: Color("#ffffff"), Rallye.GLACE: Color("#7cc8ff") }
const SOL_NOM := { Rallye.TERRE: "solTerre", Rallye.ASPHALTE: "solAsphalte", Rallye.NEIGE: "solNeige", Rallye.GLACE: "solGlace" }

var niveau := 0                  # 0 : les rallyes ; 1 : les spéciales de `rallye`
var rallye: Dictionary = {}
var liste: Array = []            # ce que montrent les cartes : des rallyes, ou les spéciales de `rallye`
var cartes: Array[Rect2] = []    # (dans la page, avant défilement)
var retour := Rect2()
var hj := 52.0                   # le bandeau JOUR / NUIT, sous le titre (il ne défile pas)
var segJour := Rect2()
var segNuit := Rect2()
var choix := 0
var k := 1.0
var W := 390.0
var H := 720.0
var hb := 64.0
var tel := false
var defile := 0.0
var defileMax := 0.0
var _doigt := {}                 # le doigt posé : départ, a-t-il glissé, sa vitesse
var _elan := 0.0                 # la page qui file encore (points par seconde)
var _voirChoix := true           # la prochaine mise en page amène la carte choisie à l'écran


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	set_process(false)
	var id := Rallye.speciale(App.reglages)
	var r := Rallye.rallyeDe(id)
	# au retour d'une spéciale (App.aller : « Quitter », « Paddock »), les spéciales de son rallye
	if bool(App.ecranOpts.get("retour", false)) and not r.is_empty():
		_ouvre(r)
		choix = maxi(0, _rang(liste, id))
	else:
		_rallyes()
		choix = maxi(0, liste.find(r))
	resized.connect(queue_redraw)
	grab_focus.call_deferred()


func _rallyes() -> void:
	niveau = 0
	rallye = {}
	liste = Rallye.rallyes()
	defile = 0.0
	_voirChoix = true


func _ouvre(r: Dictionary) -> void:
	niveau = 1
	rallye = r
	liste = r.speciales
	choix = 0
	defile = 0.0
	_voirChoix = true


static func _rang(l: Array, id: String) -> int:
	for i in l.size():
		if l[i].id == id: return i
	return -1


func _couleurs(decor: String) -> Array:
	return COULEURS.get(decor, COULEURS["foret"])


# ---------- le dessin ----------
func _draw() -> void:
	tel = Tel.actif()
	k = size.x / 390.0 if tel else clampf(size.y / 720.0, 0.75, 2.0)
	W = size.x / k
	H = size.y / k
	hb = 64.0 if tel else 65.0
	hj = 52.0 if tel else 58.0
	_place()
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	draw_rect(Rect2(0, 0, W, H), Paddock.PC_FEUILLE)
	# les cartes, sous la barre du titre
	draw_set_transform(Vector2(0, -defile * k), 0, Vector2(k, k))
	for i in liste.size():
		var r := cartes[i]
		if r.end.y < defile + hb + hj or r.position.y > defile + H: continue
		if niveau == 0: _carteRallye(i, r)
		else: _carteSpeciale(i, r)
	draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	_bandeau()
	# la barre du titre et son retour
	var titre := Textes.t("rallyesTitle") if niveau == 0 else Rallye.nomRallye(rallye)
	if tel: BarreTitre.tel(self, Rect2(0, 0, W, hb), titre)
	else: BarreTitre.pc(self, Rect2(0, 0, W, hb), titre)
	retour = Rect2(0, 0, 73 if tel else 119, hb)
	if tel:
		BarreTitre.fleche(self, Vector2(21.5, 33), Vector2(12.5, 33), BarreTitre.TEXTE, 1.4, 3.5)
		Style.texte(self, Textes.t("backWord").to_upper(), Vector2(24, 37.3), 14, BarreTitre.TEXTE)
	else:
		BarreTitre.fleche(self, Vector2(36, 34), Vector2(20, 34), BarreTitre.TEXTE, 2.0, 5.0)
		Style.texte(self, Textes.t("backWord").to_upper(), Vector2(40, 42), 22, BarreTitre.TEXTE)
	# l'ascenseur, quand la page défile
	if defileMax > 0:
		var hv := H - hb - hj
		var hp := maxf(30.0, hv * hv / (hv + defileMax))
		draw_rect(Rect2(W - 5, hb + hj + (hv - hp) * defile / defileMax, 3, hp), Color(Paddock.PC_ENCRE, 0.25))
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)


## Le bandeau JOUR / NUIT, sous le titre : ce qu'on court à gauche, les deux boutons à droite (celui qui
## est choisi, plein : le jour en jaune, la nuit en bleu nuit).
func _bandeau() -> void:
	var nuit := _nuit()
	var r := Rect2(0, hb, W, hj)
	draw_rect(r, NUIT_FOND if nuit else Paddock.PC_FEUILLE)
	draw_line(Vector2(0, r.end.y - 1), Vector2(W, r.end.y - 1), Paddock.PC_BORD, 2)
	var marge := 14.0 if tel else 24.0
	var hs := 34.0 if tel else 38.0
	var ws := 92.0 if tel else 120.0
	var y := hb + (hj - hs) / 2
	segNuit = Rect2(W - marge - ws, y, ws, hs)
	segJour = Rect2(segNuit.position.x - ws - 4, y, ws, hs)
	var fS := 14 if tel else 18
	for seg in [[segJour, false], [segNuit, true]]:
		var q: Rect2 = seg[0]
		var actif: bool = seg[1] == nuit
		var fond: Color = (NUIT_BOUTON if seg[1] else Style.LIGNE_JAUNE) if actif else Color(0, 0, 0, 0)
		var encre: Color = (Paddock.PC_CREME if seg[1] else Paddock.PC_ENCRE) if actif else (Color(Paddock.PC_CREME, 0.6) if nuit else Color(Paddock.PC_ENCRE, 0.55))
		Style.biseau(self, q, fond)
		if not actif: draw_rect(q.grow(-1), Color(encre, 0.35), false, 1.5)
		var mot := Textes.t("night" if seg[1] else "day")
		var lw := Style.largeur(mot, fS)
		var ic := 7.0 if tel else 8.0
		var x0 := q.position.x + (q.size.x - lw - ic * 2 - 8) / 2
		var c := Vector2(x0 + ic, q.get_center().y)
		if seg[1]: _lune(c, ic, encre, fond if actif else (NUIT_FOND if nuit else Paddock.PC_FEUILLE))
		else: _soleil(c, ic, encre)
		Style.texte(self, mot, Vector2(x0 + ic * 2 + 8, q.get_center().y + fS * 0.36), fS, encre)
	# à gauche : ce qu'on court (et, à l'ordinateur, une phrase)
	var fT := 15 if tel else 20
	var titre := Textes.t("stagesNight" if nuit else "stagesDay")
	var encre := Paddock.PC_CREME if nuit else Paddock.PC_ENCRE
	var place := segJour.position.x - 12 - marge
	if tel:
		Style.texte(self, titre, Vector2(marge, hb + hj / 2 + fT * 0.36), fT, encre, HORIZONTAL_ALIGNMENT_LEFT, place)
	else:
		Style.texte(self, titre, Vector2(marge, hb + hj / 2 + fT * 0.36), fT, encre)
		var x := marge + Style.largeur(titre, fT) + 14
		var phrase := Textes.t("stagesNightHint" if nuit else "stagesDayHint")
		if x + Style.largeur(phrase, 15) < place + marge:
			Style.texte(self, phrase, Vector2(x, hb + hj / 2 + 15 * 0.36), 15, Color(encre, 0.6))


const NUIT_FOND := Color("#1a2238")
const NUIT_BOUTON := Color("#2d3f6e")


func _soleil(c: Vector2, r: float, couleur: Color) -> void:
	draw_circle(c, r * 0.5, couleur)
	for j in 8:
		var a := j * TAU / 8
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * r * 0.72, c + d * r, couleur, maxf(1.5, r * 0.2), true)


func _lune(c: Vector2, r: float, couleur: Color, fond: Color) -> void:
	draw_circle(c, r * 0.85, couleur)
	draw_circle(c + Vector2(r * 0.45, -r * 0.3), r * 0.7, fond)


func _nuit() -> bool:
	return bool(App.reglages.get("nuitRallye", false))


func _basculeNuit(nuit: bool) -> void:
	if nuit == _nuit(): return
	App.reglages.nuitRallye = nuit
	App.sauve()
	queue_redraw()


## La place des cartes : une colonne au téléphone ; à l'ordinateur trois colonnes de rallyes (deux sur un
## écran étroit), deux colonnes de spéciales (une seule s'il y en a peu).
func _place() -> void:
	var marge := 14.0 if tel else 24.0
	var ecart := 12.0
	var cols := 1
	var hc := 0.0
	if niveau == 0:
		cols = 1 if tel else (3 if W >= 1000 else 2)
		hc = 128.0 if tel else 150.0
	else:
		cols = 1 if tel or liste.size() <= 3 else 2
		var lignes := ceili(liste.size() / float(cols))
		hc = 136.0 if tel else clampf((H - hb - hj - 2 * marge - (lignes - 1) * ecart) / maxf(1, lignes), 150.0, 210.0)
	var lw := minf(W - 2 * marge, 1240.0 if cols > 1 else 820.0)
	var wc := (lw - (cols - 1) * ecart) / cols
	var x0 := (W - lw) / 2
	cartes.clear()
	for i in liste.size():
		cartes.append(Rect2(x0 + (i % cols) * (wc + ecart), hb + hj + marge + (i / cols) * (hc + ecart), wc, hc))
	var bas := (cartes[-1].end.y + marge) if cartes.size() else 0.0
	defileMax = maxf(0.0, bas - H)
	if _voirChoix and choix < cartes.size():
		_voirChoix = false
		_montre(cartes[choix])
	defile = clampf(defile, 0.0, defileMax)


## La page défile juste assez pour montrer la carte `r`.
func _montre(r: Rect2) -> void:
	if r.position.y - 10 < defile + hb + hj: defile = r.position.y - 10 - hb - hj
	elif r.end.y + 10 > defile + H: defile = r.end.y + 10 - H
	defile = clampf(defile, 0.0, defileMax)


func _carteRallye(i: int, r: Rect2) -> void:
	var R: Dictionary = liste[i]
	var c := _couleurs(String(R.get("decor", "foret")))
	var encre := Paddock.PC_ENCRE
	_cartePaddock(r, i == choix)
	# la carte du rallye : ses spéciales à leur vraie place
	var m := r.size.y - 20
	var carre := Rect2(r.position.x + 12, r.position.y + 10, m, m)
	draw_rect(carre, c[0])
	if _nuit(): draw_rect(carre, Color(NUIT_FOND, 0.6))
	carteDesSpeciales(self, R, carre.grow(-7), c[1])
	var x := carre.end.x + 14
	var place := r.end.x - 14 - x
	var fN := 24 if tel else 32
	var nom := Rallye.nomRallye(R)
	while fN > 14 and Style.largeur(nom, fN) > place: fN -= 1
	var yy := r.position.y + 8 + fN
	Style.texte(self, nom, Vector2(x, yy), fN, encre)
	# le pays, les spéciales, les kilomètres
	var km := 0.0
	var temps := 0
	for s in R.speciales:
		km += float(s.km)
		if _record(String(s.id)) > 0: temps += 1
	var fL := 13 if tel else 16
	var ligne := Textes.t("rallyStages" if R.speciales.size() > 1 else "rallyStage", R.speciales.size()) + " · %.0f KM" % km
	var pays := Rallye.paysRallye(R)
	if pays != "": ligne = pays.to_upper() + " · " + ligne
	yy += fL + 6
	Style.texte(self, ligne, Vector2(x, yy), fL, Color(encre, 0.9), HORIZONTAL_ALIGNMENT_LEFT, place)
	# la phrase du rallye (la route, le décor), sur deux lignes au plus
	var fP := 12 if tel else 15
	var hp := 22.0 if tel else 26.0
	var bas := r.end.y - 12 - hp - 4
	for l in _lignes(Rallye.lieuRallye(R), fP, place).slice(0, 2):
		if yy + fP + 4 > bas: break
		yy += fP + 4
		Style.texte(self, l, Vector2(x, yy), fP, Color(encre, 0.75))
	# en pastilles : la surface du rallye, tes temps
	var pastilles := []
	var sol: int = { "terre": Rallye.TERRE, "asphalte": Rallye.ASPHALTE, "neige": Rallye.NEIGE, "glace": Rallye.GLACE }.get(String(R.get("surface", "terre")), Rallye.TERRE)
	var fs: Color = SOL_COULEUR[sol]
	pastilles.append([Textes.t(SOL_NOM[sol]), fs, Color("#14202c") if fs.get_luminance() > 0.5 else Color.WHITE])
	if temps > 0: pastilles.append([Textes.t("rallyTimes", [temps, R.speciales.size()]), Style.LIGNE_JAUNE, Color("#2a2200")])
	_pastilles(pastilles, x, r.end.y - 12 - hp, r.end.x - 10, r.end.y - 10)


func _carteSpeciale(i: int, r: Rect2) -> void:
	var S: Dictionary = liste[i]
	var id := String(S.id)
	var c := _couleurs(String(S.get("decor", rallye.get("decor", "foret"))))
	var encre := Paddock.PC_ENCRE
	_cartePaddock(r, i == choix)
	# le tracé, à gauche, dans un carré
	var m := r.size.y - 20
	var carre := Rect2(r.position.x + 12, r.position.y + 10, m, m)
	draw_rect(carre, c[0])
	if _nuit(): draw_rect(carre, Color(NUIT_FOND, 0.6))
	_trace(S, carre.grow(-8))
	var x := carre.end.x + 14
	var place := r.end.x - 14 - x
	# au-dessus du nom : la phrase des premières spéciales, le numéro des autres dans leur rallye (ES 1…)
	var fL := 13 if tel else 16
	var yy := r.position.y + 10 + fL
	var premieres := String(rallye.get("id", "")) == "premieres"
	Style.texte(self, Textes.t("stage_" + id + "_lieu") if premieres else Textes.t("stageNum", i + 1), Vector2(x, yy), fL, Color(encre, 0.75), HORIZONTAL_ALIGNMENT_LEFT, place)
	var fN := 24 if tel else 34
	var nom := Rallye.nomSpeciale(id)
	var lignes := [nom]
	while fN > 16 and Style.largeur(nom, fN) > place: fN -= 1
	# (trop long même petit : sur deux lignes)
	if Style.largeur(nom, fN) > place:
		fN = 20 if tel else 26
		lignes = _lignes(nom, fN, place).slice(0, 2)
	for l in lignes:
		yy += fN + 2
		Style.texte(self, l, Vector2(x, yy), fN, encre, HORIZONTAL_ALIGNMENT_LEFT, place)
	# la longueur, les surfaces, le sommet, les sauts, en pastilles
	var pastilles := [["%.1f km" % float(S.km), Color(0, 0, 0, 0.3), encre]]
	for sol in _surfaces(S):
		var f: Color = SOL_COULEUR[sol]
		pastilles.append([Textes.t(SOL_NOM[sol]), f, Color("#14202c") if f.get_luminance() > 0.5 else Color.WHITE])
	if int(S.get("denivele", 0)) > 60: pastilles.append([Textes.t("stageSummit", Hud._metres(int(S.sommet))), Color(0, 0, 0, 0.3), encre])
	var nb: int = S.sauts.size()
	if nb > 0: pastilles.append([Textes.t("stageJumps" if nb > 1 else "stageJump", nb), Hud.SAUT, Color("#2a1600")])
	var fR := 14 if tel else 18
	_pastilles(pastilles, x, yy + 10, r.end.x - 10, r.end.y - 12 - fR - 6)
	# le record de cette spéciale avec ta voiture
	var rec := _record(id)
	var txt := Textes.t("stageRecord", Style.temps(rec)) if rec > 0 else Textes.t("stageNoRecord")
	Style.texte(self, txt, Vector2(x, r.end.y - 12), fR, Paddock.PC_ROUGE if rec > 0 else encre)


## Le record de la spéciale `id` avec ta voiture (-1 : pas de temps).
func _record(id: String) -> float:
	var cle := "%s/%s/pointe" % [id, Catalogue.rallyeChoisi(App.reglages)] + ("/nuit" if _nuit() else "")
	return float(App.reglages.get("recordsRallye", {}).get(cle, -1.0))


## Des pastilles [texte, fond, encre] à partir de (x, y) ; à la ligne quand la place manque, tant qu'on
## reste au-dessus de `basMax`.
func _pastilles(l: Array, x: float, y: float, droite: float, basMax: float) -> void:
	var xp := x
	var hp := 22.0 if tel else 26.0
	var fP := 12 if tel else 15
	for t in l:
		var wp := Style.largeur(t[0], fP) + 16
		if xp + wp > droite:
			if xp == x or y + 2 * hp + 6 > basMax: break
			xp = x; y += hp + 6
		if y + hp > basMax: break
		Style.biseau(self, Rect2(xp, y, wp, hp), t[1])
		Style.texte(self, t[0], Vector2(xp + 8, y + hp * 0.5 + fP * 0.36), fP, t[2])
		xp += wp + 6


## Le cadre jaune de la carte choisie, au biseau de la carte (Style.biseau).
func _cartePaddock(r: Rect2, selection: bool) -> void:
	draw_rect(r, Paddock.PC_CREME)
	draw_rect(r, Paddock.PC_ROUGE if selection else Paddock.PC_BORD, false, 3 if selection else 2)
	if selection:
		draw_rect(Rect2(r.position.x + 2, r.end.y - 6, r.size.x - 4, 4), Paddock.PC_ROUGE)


## `txt` coupé aux espaces en lignes d'au plus `place` points de large.
func _lignes(txt: String, f: int, place: float) -> Array:
	var res := []
	var cour := ""
	for mot in txt.split(" "):
		var essai := mot if cour == "" else cour + " " + mot
		if cour != "" and Style.largeur(essai, f) > place:
			res.append(cour)
			cour = mot
		else: cour = essai
	if cour != "": res.append(cour)
	return res


## Les surfaces de la spéciale, chacune une fois, dans l'ordre où la route les rencontre (l'aperçu de
## l'index : une surface par tronçon).
func _surfaces(S: Dictionary) -> Array:
	if S.has("surfaces"): return S.surfaces.map(func(x): return int(x))
	var vus := []
	var sols := String(S.get("sols", "0"))
	for j in sols.length():
		var c := int(sols[j])
		if not c in vus: vus.append(c)
	return vus


## Les points de l'aperçu d'une spéciale (en mètres), décalés de `o`.
static func _points(S: Dictionary, o := Vector2.ZERO) -> PackedVector2Array:
	var t: Array = S.trace
	var pts := PackedVector2Array()
	for j in range(0, t.size() - 1, 2): pts.append(o + Vector2(t[j], t[j + 1]))
	return pts


## La carte d'un rallye dans `r` : toutes ses spéciales à leur vraie place (S.o), à l'encre du rallye, leur
## départ en vert. Les premières spéciales n'ont pas de place sur une carte : chacune dans sa case. (La table
## en ligne, SalonRallye, la dessine aussi.)
static func carteDesSpeciales(ci: CanvasItem, R: Dictionary, r: Rect2, encre: Color) -> void:
	var sp: Array = R.speciales
	if sp.is_empty(): return
	var cases := []
	# à leur vraie place ; mais des spéciales loin les unes des autres (Monte-Carlo, la Suède) n'y seraient
	# que des points : alors chacune dans sa case
	var tous := []
	if sp[0].has("o"):
		var tout := Rect2()
		var grande := 0.0
		for s in sp:
			var pts := _points(s, Vector2(s.o[0], s.o[1]))
			tous.append(pts)
			var b := Rect2(pts[0], Vector2.ZERO)
			for q in pts: b = b.expand(q)
			grande = maxf(grande, maxf(b.size.x, b.size.y))
			tout = b if tous.size() == 1 else tout.merge(b)
		if grande < 0.3 * maxf(tout.size.x, tout.size.y): tous = []
	if not tous.is_empty():
		cases.append([tous, r])
	else:
		var n := ceili(sqrt(sp.size()))
		var w := r.size.x / n
		for j in sp.size():
			cases.append([[_points(sp[j])], Rect2(r.position + Vector2((j % n) * w, (j / n) * w), Vector2(w, w)).grow(-3)])
	for cs in cases:
		var traces: Array = cs[0]
		var rc: Rect2 = cs[1]
		var b := Rect2(traces[0][0], Vector2.ZERO)
		for pts in traces:
			for q in pts: b = b.expand(q)
		var sc := minf(rc.size.x / maxf(1, b.size.x), rc.size.y / maxf(1, b.size.y))
		var o := rc.position + (rc.size - b.size * sc) / 2
		for pts in traces:
			var p := PackedVector2Array()
			for q in pts: p.append(o + (q - b.position) * sc)
			ci.draw_polyline(p, Color(0, 0, 0, 0.5), 4, true)
			ci.draw_polyline(p, Color(encre, 0.9), 2, true)
		for pts in traces: ci.draw_circle(o + (pts[0] - b.position) * sc, 3, Color("#3cc84b"))


## Le tracé de la spéciale dans `r`, coloré par surface : le départ, les intermédiaires, les sauts, l'arrivée.
func _trace(S: Dictionary, r: Rect2) -> void:
	var pts := _points(S)
	if pts.size() < 2: return
	var b := Rect2(pts[0], Vector2.ZERO)
	for q in pts: b = b.expand(q)
	var sc := minf(r.size.x / maxf(1, b.size.x), r.size.y / maxf(1, b.size.y))
	var o := r.position + (r.size - b.size * sc) / 2
	var P := PackedVector2Array()
	for q in pts: P.append(o + (q - b.position) * sc)
	draw_polyline(P, Color(0, 0, 0, 0.55), 6, true)
	var sols := String(S.get("sols", ""))
	var cour := PackedVector2Array([P[0]])
	var sol := int(sols[0]) if sols.length() else 0
	for j in range(1, P.size()):
		cour.append(P[j])
		var suivant := int(sols[j]) if j < sols.length() else sol
		if suivant != sol or j == P.size() - 1:
			draw_polyline(cour, SOL_TRACE.get(sol, SOL_TRACE[Rallye.TERRE]), 3, true)
			cour = PackedVector2Array([P[j]])
			sol = suivant
	for j in S.inters:
		var a := P[maxi(0, j - 1)]
		var c := P[mini(P.size() - 1, j + 1)]
		var nrm := (c - a).normalized().orthogonal() * 6
		draw_line(P[j] - nrm, P[j] + nrm, Color("#c9ccd1"), 2)
	for j in S.sauts:
		var c := P[j]
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(5, 0), c + Vector2(0, 5), c + Vector2(-5, 0)]), Hud.SAUT)
	draw_circle(P[0], 5, Color("#3cc84b"))
	draw_circle(P[-1], 5, Color("#e0342c"))


# ---------- les gestes ----------
func _choisit(i: int) -> void:
	# ouvert depuis la table en ligne (SalonRallye, App.choixTable) : le rallye de la table, ou une spéciale de
	# plus à son programme ; puis on y retourne
	if App.choixTable == "rallye" and niveau == 0:
		_pourLaTable({ id = String(liste[i].id) })
		return
	if App.choixTable == "speciale" and niveau == 1:
		var l: Array = (Reseau.net.settings().get("rallye", {}).get("speciales", []) as Array).duplicate()
		l.append(String(liste[i].id))
		_pourLaTable({ speciales = l })
		return
	if niveau == 0:
		if App.rallyeEntier and App.choixTable == "":
			App.epreuveRallye = preload("res://scripts/rallye_complet.gd").new(liste[i], App.reglages.nom, Catalogue.rallyeChoisi(App.reglages))
			App.epreuveRallye.depart()
			return
		_ouvre(liste[i])
		queue_redraw()
		return
	App.reglages.speciale = String(liste[i].id)
	App.reglages.mode = "rally"
	App.sauve()
	App.aller("course")


func _recule() -> void:
	if niveau == 1:
		var r := rallye
		_rallyes()
		choix = maxi(0, liste.find(r))
		queue_redraw()
	elif App.choixTable != "": App.aller("salon")
	else: App.aller("garageRallye")


## Le choix fait pour la table : l'hôte le pose sur la table (SalonRallye.regle), et retourne au salon.
func _pourLaTable(patch: Dictionary) -> void:
	SalonRallye.regle(patch)
	App.aller("salon")


## Le doigt (et la souris, que le jeu change aussi en doigt) : un appui sans glisser choisit ce qu'il
## touche ; un glissé fait défiler la page, qui file encore un peu une fois lâchée.
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and (e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP):
		_elan = 0.0
		_defile(60.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -60.0)
		accept_event()
	elif e is InputEventScreenTouch:
		accept_event()
		if e.pressed:
			_elan = 0.0
			_doigt = { depart = e.position, glisse = false, t = Time.get_ticks_usec(), v = 0.0 }
		elif not _doigt.is_empty():
			var d := _doigt
			_doigt = {}
			if d.glisse:
				_elan = float(d.v) if Time.get_ticks_usec() - int(d.t) < 100000 else 0.0
				set_process(_elan != 0.0)
			else: _touche(e.position / k)
	elif e is InputEventScreenDrag and not _doigt.is_empty():
		accept_event()
		if not _doigt.glisse and (e.position - _doigt.depart).length() < 8.0 * k: return
		_doigt.glisse = true
		var maintenant := Time.get_ticks_usec()
		var dt := maxf(0.004, (maintenant - int(_doigt.t)) / 1e6)
		_doigt.t = maintenant
		_doigt.v = lerpf(float(_doigt.v), -e.relative.y / k / dt, 0.6)
		_defile(-e.relative.y / k)


func _touche(p: Vector2) -> void:
	if retour.has_point(p):
		_recule()
		return
	if segJour.grow(4).has_point(p):
		_basculeNuit(false)
		return
	if segNuit.grow(4).has_point(p):
		_basculeNuit(true)
		return
	if p.y < hb + hj: return
	var q := p + Vector2(0, defile)
	for i in cartes.size():
		if cartes[i].has_point(q):
			choix = i
			_choisit(i)
			return


func _defile(d: float) -> void:
	var avant := defile
	defile = clampf(defile + d, 0.0, defileMax)
	if defile != avant: queue_redraw()
	elif d != 0.0: _elan = 0.0


func _process(dt: float) -> void:
	if _elan == 0.0:
		set_process(false)
		return
	_defile(_elan * dt)
	_elan *= pow(0.135, dt)
	if absf(_elan) < 20: _elan = 0.0


func _unhandled_input(e: InputEvent) -> void:
	if liste.is_empty() and not e.is_action_pressed("ui_cancel"): return
	# (les colonnes : les cartes de la première ligne)
	var cols := 0
	for r in cartes:
		if r.position.y == cartes[0].position.y: cols += 1
	cols = maxi(1, cols)
	if (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_N) or (e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_Y):
		_basculeNuit(not _nuit())
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("ui_cancel"):
		_recule()
	elif e.is_action_pressed("ui_down"):
		if choix + cols < liste.size(): choix += cols
	elif e.is_action_pressed("ui_up"):
		if choix - cols >= 0: choix -= cols
	elif e.is_action_pressed("ui_right"):
		choix = (choix + 1) % liste.size()
	elif e.is_action_pressed("ui_left"):
		choix = (choix - 1 + liste.size()) % liste.size()
	elif e.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_choisit(choix)
		return
	else: return
	_voirChoix = true
	queue_redraw()
	get_viewport().set_input_as_handled()

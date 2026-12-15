## LE FREINAGE ET LES PNEUS DU RALLYE, dessinés pareil partout où on les choisit : au garage (GarageRallye),
## à l'assistance entre deux spéciales (le classement d'un rallye complet) et à la table d'un rallye en ligne
## (SalonRallye ; Bruno : « le salon en ligne doit offrir les mêmes options »). Les choix vont aux réglages
## (App.reglages.freinRallye, .pneusRallye), que prend la spéciale suivante, seul ou en ligne
## (CourseVue, CourseEnLigne).
class_name ReglagesRallye


# ---------- les deux boutons : FREIN et PNEUS ----------

## La hauteur des deux boutons et des deux lignes d'aide dessous (`fD` : la taille de l'aide).
static func hauteur(fD: int, tel: bool) -> float:
	return (26.0 if tel else 30.0) + 8 + 2 * (fD + 4)


## (Bruno : « il faut que je puisse choisir mon niveau de freinage aussi en rally », « ce serait cool de
## pouvoir choisir le type de pneu ») Deux boutons qui passent au choix suivant (au clavier, F et P) ; dessous,
## ce que fait `aide` (« frein » ou « pneus » : le dernier changé). Rend les boutons : [Rect2, « frein » ou
## « pneus »].
static func boutons(ci: CanvasItem, r: Rect2, fD: int, tel: bool, aide: String) -> Array:
	var R := App.reglages
	var hp := 26.0 if tel else 30.0
	var fP := 12 if tel else 15
	var l := [["frein", Textes.t("rallyBrake"), Textes.t("rallyBrake_%d" % Rallye.freinChoisi(R))],
		["pneus", Textes.t("rallyTyres"), Textes.t("rallyTyre_" + Rallye.pneusChoisis(R))]]
	var out := []
	var xb := r.position.x
	var wb := (r.size.x - 8) / 2
	for b in l:
		var rb := Rect2(xb, r.position.y, wb, hp)
		out.append([rb, b[0]])
		Style.biseau(ci, rb, Paddock.PC_ENCRE if aide != b[0] else Paddock.PC_ROUGE)
		var lab := String(b[1]) + " · "
		var fp := fP
		while fp > 9 and Style.largeur(lab + String(b[2]), fp) + 34 > wb: fp -= 1
		Style.texte(ci, lab, Vector2(rb.position.x + 10, rb.get_center().y + fp * 0.36), fp, Color(Paddock.PC_CREME, 0.7))
		Style.texte(ci, String(b[2]), Vector2(rb.position.x + 10 + Style.largeur(lab, fp), rb.get_center().y + fp * 0.36), fp, Paddock.PC_CREME)
		# la petite flèche : on passe au suivant
		var cx := rb.end.x - 14
		var cy := rb.get_center().y
		ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 3, cy - 5), Vector2(cx + 3, cy), Vector2(cx - 3, cy + 5)]), Paddock.PC_CREME)
		xb += wb + 8
	var txt := Textes.t("rallyBrake_sous", roundi(Rallye.frein(R) * 100)) if aide == "frein" else aidePneus(Rallye.pneusChoisis(R))
	var y := r.position.y + hp + 8 + fD
	for ligne in Paddock._lignes(txt, fD, r.size.x).slice(0, 2):
		Style.texte(ci, ligne, Vector2(r.position.x, y), fD, Paddock.PC_MUET)
		y += fD + 4
	return out


## Passer au frein ou aux pneus suivants, et le garder.
static func change(quoi: String) -> void:
	var R := App.reglages
	if quoi == "frein": R.freinRallye = (Rallye.freinChoisi(R) + 1) % Rallye.FREINS.size()
	else: R.pneusRallye = Rallye.PNEUS_ORDRE[(Rallye.PNEUS_ORDRE.find(Rallye.pneusChoisis(R)) + 1) % Rallye.PNEUS_ORDRE.size()]
	App.sauve()


## Ce que font ces pneus, surface par surface (sur les pneus terre), et sur l'accélération.
static func aidePneus(p: String) -> String:
	if p == "terre": return Textes.t("rallyTyre_terre_sous")
	var d: Dictionary = Rallye.PNEUS[p]
	var noms := { Rallye.TERRE: "solTerre", Rallye.ASPHALTE: "solAsphalte", Rallye.NEIGE: "solNeige", Rallye.GLACE: "solGlace" }
	var morceaux := []
	var ordre := Rallye.SOLS.duplicate()
	ordre.sort_custom(func(a, b): return float(d.adh[a]) > float(d.adh[b]))
	for code in ordre:
		morceaux.append("%s %s" % [Textes.t(noms[code]), pourcent(float(d.adh[code]))])
	# l'accélération, et les surfaces où elle change : « ACCÉLÉRATION +6 % SUR ASPHALTE »
	var ac := Rallye.accelPneus(p)
	if float(ac[0]) != 1.0:
		var ou: Array = ac[1].map(func(code): return Textes.t(noms[code]))
		morceaux.append("%s %s %s" % [Textes.t("rallyTyreAccel"), pourcent(float(ac[0])), Textes.t("rallyTyreOn", " / ".join(ou))])
	return " · ".join(morceaux)


## « +6 % », « −11 % » (rien : « +0 % »).
static func pourcent(f: float) -> String:
	var p := roundi((f - 1.0) * 100)
	return ("+%d %%" % p) if p >= 0 else ("−%d %%" % -p)


# ---------- les pneus d'une spéciale ----------

## La part de chaque surface de `S`, de la plus longue à la plus courte : « ASPHALTE 45 % · GLACE 40 % ».
static func parts(S: Dictionary) -> String:
	var p := Rallye.partSols(S)
	var codes := p.keys()
	codes.sort_custom(func(a, b): return float(p[a]) > float(p[b]))
	return " · ".join(codes.map(func(c): return "%s %d %%" % [Textes.t(ChoixSpeciale.SOL_NOM[c]), roundi(float(p[c]) * 100)]))


## Les parts sous le titre (pas assez de place à côté) : au téléphone, ou dans une carte étroite.
static func _dessous(S: Dictionary, num: int, w: float, tel: bool) -> bool:
	if tel: return true
	return Style.largeur(Textes.t("rallyTyresFor", num), 19) + 24 + Style.largeur(parts(S), 15) > w - 32


## La hauteur de la carte des pneus de `S` dans une largeur `w`.
static func hauteurCarte(S: Dictionary, num: int, w: float, tel: bool) -> float:
	if tel: return 118.0
	return 140.0 + (20.0 if _dessous(S, num, w, tel) else 0.0)


## LES PNEUS DE LA SPÉCIALE `S` (Bruno : choisir les pneus avant chaque spéciale « en voyant la part de neige et
## de glace de la spéciale suivante ») : la carte, son titre (PNEUS POUR L'ES `num`), la part de chaque surface,
## sa bande des surfaces dans l'ordre de la route, et les trois pneus, chacun avec son adhérence moyenne sur
## elle (sur les pneus terre, à la longueur : Rallye.adherenceSur), le choisi en rouge. Rend les pneus à
## toucher : [Rect2, pneus].
static func carte(ci: CanvasItem, r: Rect2, S: Dictionary, num: int, tel: bool) -> Array:
	ci.draw_rect(r, Paddock.PC_CREME)
	ci.draw_rect(r, Paddock.PC_BORD, false, 2)
	var x := r.position.x + (12.0 if tel else 16.0)
	var w := r.size.x - (24.0 if tel else 32.0)
	var y := r.position.y + (22.0 if tel else 26.0)
	var fT := 16 if tel else 19
	Style.texte(ci, Textes.t("rallyTyresFor", num), Vector2(x, y), fT, Paddock.PC_ENCRE)
	var fS := 12 if tel else 15
	var dessous := _dessous(S, num, r.size.x, tel)
	if dessous: y += 20
	Style.texte(ci, parts(S), Vector2(x, y), fS, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT if dessous else HORIZONTAL_ALIGNMENT_RIGHT, w)
	# la bande : les surfaces dans l'ordre où la route les rencontre
	y += 8.0 if tel else 12.0
	var hBande := 6.0 if tel else 8.0
	var sols := String(S.get("sols", ""))
	var n := maxi(1, sols.length())
	for j in sols.length():
		ci.draw_rect(Rect2(x + w * j / n, y, w / n + 0.6, hBande), ChoixSpeciale.SOL_COULEUR.get(int(sols[j]), ChoixSpeciale.SOL_COULEUR[Rallye.TERRE]))
	if sols.is_empty(): ci.draw_rect(Rect2(x, y, w, hBande), ChoixSpeciale.SOL_COULEUR[Rallye.TERRE])
	ci.draw_rect(Rect2(x, y, w, hBande), Paddock.PC_BORD, false, 1.0)
	y += hBande + (6.0 if tel else 10.0)
	# les trois pneus, côte à côte
	var pa := Rallye.partSols(S)
	var choisis := Rallye.pneusChoisis(App.reglages)
	var nP: int = Rallye.PNEUS_ORDRE.size()
	var wo := (w - 8.0 * (nP - 1)) / nP
	var ho := 46.0 if tel else 52.0
	var out := []
	for i in nP:
		var p: String = Rallye.PNEUS_ORDRE[i]
		var ro := Rect2(x + i * (wo + 8), y, wo, ho)
		var choisi := p == choisis
		ci.draw_rect(ro, Paddock.PC_CREME if choisi else Color(0, 0, 0, 0.035))
		ci.draw_rect(ro, Paddock.PC_ROUGE if choisi else Paddock.PC_BORD, false, 3 if choisi else 1.5)
		var fN := 14 if tel else 18
		Style.texte(ci, Textes.t("rallyTyre_" + p), Vector2(ro.position.x, ro.position.y + (20 if tel else 23)), fN, Paddock.PC_ROUGE if choisi else Paddock.PC_ENCRE, HORIZONTAL_ALIGNMENT_CENTER, ro.size.x)
		var grip := Textes.t("rallyTyreGrip", pourcent(Rallye.adherenceSur(p, pa)))
		Style.texte(ci, grip, Vector2(ro.position.x, ro.position.y + (38 if tel else 44)), 12 if tel else 14, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_CENTER, ro.size.x)
		out.append([ro, p])
	if not tel:
		Style.texte(ci, Textes.t("rallyTyreKey"), Vector2(x, y + ho + 18), 13, Paddock.PC_MUET, HORIZONTAL_ALIGNMENT_LEFT, w)
	return out


## Choisir ces pneus (« » : les suivants), et les garder.
static func choisit(p := "") -> void:
	var R := App.reglages
	if p == "": p = Rallye.PNEUS_ORDRE[(Rallye.PNEUS_ORDRE.find(Rallye.pneusChoisis(R)) + 1) % Rallye.PNEUS_ORDRE.size()]
	R.pneusRallye = p
	App.sauve()

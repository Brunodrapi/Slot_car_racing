## GRIP RALLYE, la pointe aimantée (Voiture._pointe), mesurée sans rendu : un pilote qui ne fait que
## lever le pied et remettre les gaz, comme le joueur, fait GRIP_TOURS tours (2) de la spéciale.
## Il lève le pied pour arriver à chaque virage sous la vitesse que l'aimant tient d'après lui
## (GRIP_VISE : ce qu'il croit que l'aimant retient, sur l'adhérence ; 2,0 par défaut : l'arrière et le moteur
## en travers l'aident, et la limite réelle est vers 2,6).
## Pour chaque tour : le temps ; puis la dérive (l'angle de la caisse sur la trajectoire) en virage, le temps
## passé au-delà de 25 et 45°, la dérive la plus forte dans les virages lents (épingles), à l'entrée et au
## plus fort, les décrochages, les chocs.
##   godot --headless --path godot --script res://tests/pointe.gd
##   GRIP_POINTE="0.75,1.8,0.5,0.55,0.6,0.45,1.5,1.0" … : d'autres réglages (Rallye.reglePointe)
extends SceneTree


func _init() -> void:
	quit.call_deferred()
	Catalogue.charge()
	if OS.get_environment("GRIP_POINTE") != "": Rallye.reglePointe(OS.get_environment("GRIP_POINTE"))
	var tours := int(OS.get_environment("GRIP_TOURS")) if OS.get_environment("GRIP_TOURS") != "" else 2
	var vise := float(OS.get_environment("GRIP_VISE")) if OS.get_environment("GRIP_VISE") != "" else 2.0
	var mid := OS.get_environment("GRIP_VOITURE") if OS.get_environment("GRIP_VOITURE") != "" else "porsche991gt3r"
	var piste := Piste.charge("res://donnees/circuits/" + Rallye.CIRCUIT)
	var h := Hasard.new(3)
	var cat: String = Catalogue.voiture(mid).cat
	var course := Course.new(piste, { modele = Catalogue.modele(mid), difficulte = Catalogue.difficulte("medium"), mode = "timetrial", laps = tours,
		difficultes = Catalogue.donnees.difficultes, nCars = 1, roster = Catalogue.roster(2, 0, cat, h), rallye = true, pointe = true,
		modeleDe = func(id, i): return Catalogue.modele(id) }, h)
	var p := course.player
	var c := p.cls
	var virages := Rallye.virages(piste)
	var lents := virages.filter(func(vg): return float(vg.kmh) < 80)
	var virage := 0.0
	var derive := 0.0
	var t25 := 0.0
	var t45 := 0.0
	var maxi := 0.0
	var herbe := 0.0
	var leve := 0.0
	var ecartMax := 0.0
	var entree := []
	var auPlus := {}
	var sAvant := -1.0
	var trace := OS.get_environment("GRIP_TRACE") != ""
	var n := 0
	var dAvant := 0
	var etat := ""
	for k in 120 * 60 * 8:
		var gaz := 1.0 if pilote(p, vise) else 0.0
		course.step(gaz)
		if course.state != "racing": continue
		n += 1
		if p.decroches > dAvant and trace:
			print("  DÉCROCHE à s %.0f — avant : %s" % [p.s, etat])
		dAvant = p.decroches
		etat = "v %.1f gaz %d dérive %+.1f° charge %.2f k %+.4f w %+.2f" % [p.v, gaz, rad_to_deg(p.derive), p.usage, piste.lineCurv(p.s, 0), p.w]
		if gaz == 0.0: leve += course.dt
		var b := absf(rad_to_deg(p.derive))
		if absf(piste.lineCurv(p.s, 0)) > 0.004 and p.v > 8 and p.decroche == 0:
			virage += course.dt; derive += b * course.dt
		if b > 25: t25 += course.dt
		if b > 45: t45 += course.dt
		maxi = maxf(maxi, b)
		if p.herbe: herbe += course.dt
		ecartMax = maxf(ecartMax, absf(p.ecartPointe))
		for i in lents.size():
			var vg: Dictionary = lents[i]
			if sAvant >= 0 and piste.diff(sAvant, vg.debut) > 0 and piste.diff(p.s, vg.debut) <= 0:
				entree.append(rad_to_deg(p.derive) * vg.sens)
			if piste.diff(vg.debut, p.s) >= 0 and piste.diff(p.s, vg.fin) >= 0:
				auPlus[i] = maxf(auPlus.get(i, 0.0), rad_to_deg(p.derive) * vg.sens)
		if trace and n % 12 == 0 and p.lap == 0 and OS.get_environment("GRIP_TRACE") == "2":
			print("  s %6.0f v %5.1f km/h %4.0f gaz %d dérive %+5.1f° charge %4.2f k %+.4f%s" % [p.s, p.v, p.v * 3.6, gaz, rad_to_deg(p.derive), p.usage, piste.lineCurv(p.s, 0), " DÉCROCHÉE" if p.decroche > 0 else ""])
		sAvant = p.s
		if p.lap >= tours: break
	var tps := ", ".join(p.lapTimes.map(func(t): return "%.2f" % t))
	var e := 0.0
	for x in entree: e += x
	var m := 0.0
	for x in auPlus.values(): m += x
	print("pointe %s · vise %.2f · tours %s s · dérive en virage %4.1f° (max %4.1f°) · >25° %5.1f s, >45° %4.1f s · épingles (%d) : %+4.1f° à l'entrée, %+4.1f° au plus fort · élargi %4.1f s (%.1f m au plus) · décrochages %d · chocs %d · herbe %4.1f s · pied levé %4.1f s" % [
		[Rallye.AIMANT, Rallye.TRACTION, Rallye.MOTEUR, Rallye.FREIN_MAIN, Rallye.FLICK, Rallye.ANTICIP_P, Rallye.AMORTI, Rallye.RACLE, Rallye.PORTEFEUILLE, Rallye.REDRESSE, Rallye.ELARGIT], vise, tps,
		derive / maxf(1e-3, virage), maxi, t25, t45, lents.size(), e / maxf(1, entree.size()), m / maxf(1, auPlus.size()), p.large, ecartMax, p.decroches, p.barrierHits, herbe, leve])


## Le pilote : le gaz tant que la voiture est sous la vitesse que l'aimant tient (vise × Rallye.AIMANT de
## l'adhérence) au virage qui vient, compte tenu de la distance pour y freiner.
static func pilote(p: Voiture, vise: float) -> bool:
	var piste := p.track
	var vp := maxf(0, p.v)
	var frein := p.cls.brake * Rallye.GRIP * 0.85
	var permis := INF
	var d := 0.0
	while d < vp * vp / (2 * frein) + 30:
		var kk := absf(piste.lineCurv(p.s + d, 0))
		if kk > 1e-4:
			var vc := sqrt(vise * Rallye.AIMANT * p.gripAt(vp) / kk)
			permis = minf(permis, sqrt(vc * vc + 2 * frein * d))
		d += 2
	return vp < permis - 0.3

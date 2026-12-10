## GRIP RALLYE : la physique de la terre, mesurée sans rendu. Le pilote automatique (la règle de l'IA en
## difficulté difficile) fait GRIP_TOURS tours (3) de Stand de frites, sur le bitume puis sur la terre ; pour
## chacun : les tours, la dérive en virage (l'angle entre le cap de la voiture et sa trajectoire), le temps
## passé en travers au-delà de 10 et de 25°, l'herbe, les chocs, et le patinage.
##   godot --headless --path godot --script res://tests/rallye.gd
##   GRIP_TERRE="0.70,2.0,1.8,0.25,1.0,0.2,0.75[,1.0,0.0,0.3]" … : d'autres réglages de la terre (Rallye.regle)
##   GRIP_VOITURE=porsche991gt3r : une autre voiture
extends SceneTree


func _init() -> void:
	quit.call_deferred()
	Catalogue.charge()
	if OS.get_environment("GRIP_TERRE") != "": Rallye.regle(OS.get_environment("GRIP_TERRE"))
	var tours := int(OS.get_environment("GRIP_TOURS")) if OS.get_environment("GRIP_TOURS") != "" else 3
	var mid := OS.get_environment("GRIP_VOITURE") if OS.get_environment("GRIP_VOITURE") != "" else "porsche991gt3r"
	var piste := Piste.charge("res://donnees/circuits/" + Rallye.CIRCUIT)
	var dur := Catalogue.difficulte("hard")
	print("terre : %.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f (adhérence, pic, motricité, perte, arrière, chute, braquage) · %s" % [Rallye.GRIP, Rallye.PIC, Rallye.MOTRICITE, Rallye.PERTE, Rallye.ARRIERE, Rallye.CHUTE, Rallye.BRAQUAGE, mid])
	for rallye in ([true] if OS.get_environment("GRIP_SEULE") == "1" else [false, true]):
		var h := Hasard.new(3)
		var cat: String = Catalogue.voiture(mid).cat
		var course := Course.new(piste, { modele = Catalogue.modele(mid), difficulte = Catalogue.difficulte("medium"), mode = "timetrial", laps = tours,
			difficultes = Catalogue.donnees.difficultes, nCars = 1, roster = Catalogue.roster(2, 0, cat, h), rallye = rallye,
			modeleDe = func(id, i): return Catalogue.modele(id) }, h)
		var p := course.player
		var virage := 0.0
		var derive := 0.0
		var t10 := 0.0
		var t25 := 0.0
		var maxi := 0.0
		var herbe := 0.0
		var patine := 0.0
		# à l'entrée de chaque virage (Rallye.virages) : de combien la voiture est déjà tournée vers l'intérieur
		var virages := Rallye.virages(piste)
		var entrees := []
		var sAvant := -1.0
		for k in 120 * 60 * 6:
			# comme un joueur : le gaz jusqu'à la vitesse que permet le virage (la règle de l'IA, sans
			# qu'elle lève le pied quand les roues patinent : lever le pied, c'est freiner)
			# GRIP_PILOTE=dose : il dose comme l'IA (lève le pied quand l'arrière part), sauf au démarrage
			var ia := Course.aiThrottle(p, course.cars, course.dt, dur)
			var gaz := 1.0 if p.v < p.aiAllow - 0.3 else 0.0
			if OS.get_environment("GRIP_PILOTE") == "dose" and p.v > 12: gaz = 1.0 if ia else 0.0
			course.step(gaz)
			if course.state != "racing": continue
			if sAvant >= 0 and p.v > 5:
				for vg in virages:
					if piste.diff(sAvant, vg.debut) > 0 and piste.diff(p.s, vg.debut) <= 0:
						entrees.append(rad_to_deg(Voiture.wrapAngle(p.th - piste.headingAt(p.s))) * vg.sens)
			sAvant = p.s
			var b := absf(rad_to_deg(p.beta))
			if absf(piste.lineCurv(p.s, p.selS)) > 0.004 and p.v > 8:
				virage += course.dt; derive += b * course.dt
			if b > 10: t10 += course.dt
			if b > 25: t25 += course.dt
			maxi = maxf(maxi, b)
			if p.herbe: herbe += course.dt
			patine += p.patineFx * course.dt
			if p.lap >= tours: break
		var tps := ", ".join(p.lapTimes.map(func(t): return "%.2f" % t))
		var tourne := 0.0
		for e in entrees: tourne += e
		print("  %-7s tours %s s · dérive en virage %4.1f° (max %4.1f°) · en travers >10° %5.1f s, >25° %4.1f s · herbe %4.1f s · chocs %d · patinage %4.1f s · tournée à l'entrée %+4.1f° (%d virages)" % [
			"terre" if rallye else "bitume", tps, derive / maxf(1e-3, virage), maxi, t10, t25, herbe, p.barrierHits, patine, tourne / maxf(1, entrees.size()), entrees.size()])

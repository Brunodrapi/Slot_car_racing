## Les zones de freinage de l'IA (js/tracks.js, freinagesIA, exportées dans donnees/circuits) : une course
## de GRIP_TOURS tours (2) sans rendu, huit voitures menées par l'IA (le joueur aussi, en difficulté
## difficile, comme l'essai de l'éditeur), sans dégâts. Pour chaque voiture : son meilleur tour, ses chocs,
## ses sorties, le temps passé à l'arrêt et où elle tape le mur ; et, zone par zone, la vitesse d'entrée et le minimum atteint
## par la voiture du joueur.
##   GRIP_CIRCUIT=spa [GRIP_ZONES=autres.json] [GRIP_GRAINE=7] godot --headless --path godot --script res://tests/zones_ia.gd
extends SceneTree


func _init() -> void:
	quit.call_deferred()          # même si une erreur arrête le script, Godot ne reste pas ouvert
	Catalogue.charge()
	var cid := OS.get_environment("GRIP_CIRCUIT") if OS.get_environment("GRIP_CIRCUIT") != "" else "spa"
	var tours := int(OS.get_environment("GRIP_TOURS")) if OS.get_environment("GRIP_TOURS") != "" else 2
	var piste := Piste.charge("res://donnees/circuits/" + cid)
	# GRIP_ZONES : d'autres zones (un fichier JSON, la liste freinagesIA), pour comparer deux réglages
	if OS.get_environment("GRIP_ZONES") != "":
		piste.freinagesIA = ZonesFreinage.prepare(piste, JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("GRIP_ZONES"))))
	# GRIP_GRAINE : un autre tirage (la grille, les écarts de l'IA)
	var h := Hasard.new(int(OS.get_environment("GRIP_GRAINE")) if OS.get_environment("GRIP_GRAINE") != "" else 7)
	var mid := "porsche991gt3r"
	var cat: String = Catalogue.voiture(mid).cat
	var dif := Catalogue.difficulte(OS.get_environment("GRIP_DIFFICULTE") if OS.get_environment("GRIP_DIFFICULTE") != "" else "medium")
	var course := Course.new(piste, { modele = Catalogue.modele(mid), difficulte = dif, mode = "race", laps = tours, degats = false,
		difficultes = Catalogue.donnees.difficultes, nCars = 8, roster = Catalogue.roster(8, 0, cat, h),
		modeleDe = func(id, i): return Catalogue.modele(id) if id != "" else Catalogue.modele(Catalogue.voituresDe(cat)[i % Catalogue.voituresDe(cat).size()].id) }, h)
	var p := course.player
	var dur := Catalogue.difficulte("hard")
	var arret := {}
	var ouChocs := {}             # où chaque voiture tape (mètres depuis la ligne, à 10 m près)
	var chocsAvant := {}
	var horsPiste := {}
	var zones: Array = []          # [debut, fin, cible km/h] des zones actives, lues dans la piste
	var dedans := -1
	var i := 0
	while i < piste.n:
		var c := piste.freinagesIA[i] if not piste.freinagesIA.is_empty() else INF
		if is_inf(c): i += 1; continue
		var j := i
		while j + 1 < piste.n and absf(piste.freinagesIA[j + 1] - c) < 1e-3: j += 1
		zones.append([i * piste.ds, j * piste.ds, roundi(c * 3.6), -1, 999])
		i = j + 1
	for k in 120 * 60 * 8:
		var gaz := 1.0 if Course.aiThrottle(p, course.cars, course.dt, dur) else 0.0
		course.step(gaz)
		for car in course.cars:
			if car.barrierHits != int(chocsAvant.get(car, 0)):
				chocsAvant[car] = car.barrierHits
				var m := roundi(car.s / 10.0) * 10
				var l: Array = ouChocs.get(car, [])
				if not l.has(m): l.append(m)
				ouChocs[car] = l
			if course.state == "racing" and not car.finished and car.v < 1.0: arret[car] = float(arret.get(car, 0.0)) + course.dt
			if car.herbe: horsPiste[car] = float(horsPiste.get(car, 0.0)) + course.dt
		# la voiture du joueur, zone par zone, au premier tour lancé (le deuxième)
		if p.lap == 1:
			var ici := -1
			for z in zones.size():
				if ZonesFreinage.contient(p.s, zones[z][0], zones[z][1] + piste.ds, piste.length): ici = z
			if ici >= 0:
				var kmh := roundi(maxf(0, p.v) * 3.6)
				if ici != dedans: zones[ici][3] = kmh
				zones[ici][4] = mini(zones[ici][4], kmh)
			dedans = ici
		if course.state == "finished" or (course.state == "finishing" and course.cars.all(func(c): return c.finished or c.abandon)): break
	print("%s, %d tours, %d zones actives, difficulté %s, fin : %s à %.1f s" % [cid, tours, zones.size(), OS.get_environment("GRIP_DIFFICULTE") if OS.get_environment("GRIP_DIFFICULTE") != "" else "medium", course.state, course.time])
	for car in course.cars:
		print("  %-14s %-8s meilleur tour %7.2f s  tours %d  chocs %2d  sur l'herbe %5.1f s  à l'arrêt %5.1f s" % [
			String(car.nom).substr(0, 14), "JOUEUR" if car.isPlayer else "IA", car.bestLap, car.lap, car.barrierHits, horsPiste.get(car, 0.0), arret.get(car, 0.0)]
			+ ("  chocs à %s m" % ", ".join(ouChocs[car].map(func(x): return str(x))) if ouChocs.has(car) else ""))
	for z in zones:
		print("  zone %5d–%5d m, cible %3d km/h : entrée %3d, minimum %3d" % [roundi(z[0]), roundi(z[1]), z[2], z[3], z[4]])

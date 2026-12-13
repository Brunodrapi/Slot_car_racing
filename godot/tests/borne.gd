## GRIP RALLYE : une borne fauchée (ObjetsRallye.BORNE, Voiture._fauche) ne fait pas mur — Bruno : « les
## petits plots sur le côté de la route sont trop violents ». Sur une spéciale de montagne (bornes tous les
## 50 m), la voiture lancée à GRIP_KMH (90) est posée sur la rangée de bornes, 8 m avant l'une d'elles, et
## roule : la borne doit tomber (on la traverse ensuite), la voiture perdre un peu d'élan et de tôle, sans
## caler, sans que la pointe décroche ; une nouvelle course relève les bornes. Puis, pour comparer, la même
## chose contre un rocher.
##   godot --headless --path . --script res://tests/borne.gd
extends SceneTree


func _init() -> void:
	var circuit := OS.get_environment("GRIP_CIRCUIT") if OS.get_environment("GRIP_CIRCUIT") != "" else "montecarlo-1"
	var kmh := float(OS.get_environment("GRIP_KMH")) if OS.get_environment("GRIP_KMH") != "" else 90.0
	var piste := Piste.charge("res://donnees/circuits/" + circuit)
	var ok := true
	for sorte in [ObjetsRallye.BORNE, ObjetsRallye.ROCHER]:
		# (le premier objet de la sorte où la voiture n'a rien touché d'autre avant d'y arriver)
		var r := _essai(piste, sorte, kmh / 3.6)
		var saute := 0
		while not r.is_empty() and r.malPlace and saute < 8:
			saute += 1
			r = _essai(piste, sorte, kmh / 3.6, saute)
		if r.is_empty() or r.malPlace:
			print("PAS D'OBJET de cette sorte au bord de la route"); ok = ok and sorte != ObjetsRallye.BORNE; continue
		print("%s à %.0f km/h : %s" % ["BORNE" if sorte == ObjetsRallye.BORNE else "ROCHER (pour comparer)", kmh, r.texte])
		if sorte == ObjetsRallye.BORNE:
			var attendu: bool = r.tombee and r.traversee and not r.cale and r.decroches == 0 and r.perte > 0.02 and r.perte < 0.12 and r.degats < 0.12 and r.son
			if not attendu: ok = false; print("  ÉCHEC : la borne devait tomber sans faire mur")
			# une nouvelle course : elle se relève
			Course.new(piste, _opts(), Hasard.new(3))
			if piste.objets.tombees.size() != 0: ok = false; print("  ÉCHEC : la nouvelle course n'a pas relevé les bornes")
			else: print("  nouvelle course : les bornes relevées")
	print("BORNE OK" if ok else "BORNE ÉCHEC")
	quit(0 if ok else 1)


func _opts() -> Dictionary:
	var mid := "porsche991gt3r"
	var h := Hasard.new(3)
	return { modele = Catalogue.modele(mid), difficulte = Catalogue.difficulte("medium"), mode = "timetrial", laps = 1,
		difficultes = Catalogue.donnees.difficultes, nCars = 1, roster = Catalogue.roster(2, 0, Catalogue.voiture(mid).cat, h), rallye = true, pointe = true, degats = true,
		modeleDe = func(id, i): return Catalogue.modele(id) }


## La voiture lancée droit sur le premier objet de cette sorte, après le départ, au bord d'une portion
## droite de la route (le `saute`-ième après celui-là) ; ce qu'il en reste 1,5 s plus tard. `malPlace` : la
## voiture a touché autre chose avant d'y arriver (un muret au bord de la route, là), ou, pour une borne, un
## autre objet (l'arbre juste derrière) : l'essai ne dit rien.
func _essai(piste: Piste, sorte: int, v0: float, saute := 0) -> Dictionary:
	var course := Course.new(piste, _opts(), Hasard.new(3))
	var p := course.player
	var O := piste.objets
	var n := 0
	while course.state != "racing" and n < 60 * 30:
		course.step(0.0); n += 1
	# l'objet : après le départ, là où la route est droite sur 30 m avant lui, pas trop loin du bord
	var id := -1
	for k in O.x.size():
		if O.sorte[k] != sorte or O.s[k] < piste.depart + 200: continue
		var pr := piste.project(O.x[k], O.y[k], O.s[k], 30)
		var bord: float = piste.hwLeftAt(pr[0]) if pr[2] > 0 else piste.hwRightAt(pr[0])
		if absf(pr[2]) - bord > (3.0 if sorte == ObjetsRallye.BORNE else 9.0): continue
		var droit := true
		for d in range(0, 40, 4):
			if absf(piste.lineCurv(pr[0] - d, 0)) > 0.003: droit = false
		if droit:
			if saute == 0: id = k; break
			saute -= 1
	if id < 0: return {}
	var pr := piste.project(O.x[id], O.y[id], O.s[id], 30)
	p.place(pr[0] - 8, pr[2], v0)
	p.posePointe()
	p.ecartPointe = pr[2] - p._latLigne(p.s)
	var avant := { v = p.v, degats = p.damage, chocs = p.barrierHits, decroches = p.decroches, objets = p.objetsTouches }
	var son := false
	var vAvant := p.v
	var vApres := -1.0
	var malPlace := false
	var trace := OS.get_environment("GRIP_TRACE") != ""
	# jusqu'à 4 m après l'objet (plus loin, dans l'herbe, il y a autre chose)
	for k in 90:
		var b0 := p.bornesFauchees
		var h0 := p.barrierHits
		var v0_ := p.v
		course.step(1.0)
		for e in course.evenements: if e.type == "borne": son = true
		if p.barrierHits != h0 and p.s < pr[0] - 3.5: malPlace = true
		# (une borne : rien d'autre ne doit être touché, pas même l'arbre juste derrière)
		if sorte == ObjetsRallye.BORNE and p.objetsTouches != avant.objets: malPlace = true
		if vApres < 0 and (p.bornesFauchees != b0 or p.barrierHits != h0): vAvant = v0_; vApres = p.v
		if trace: print("  %2d s %+.1f lat %+.2f v %.1f chocs %d objets %d bornes %d décroche %.2f" % [k, p.s - pr[0], p.lat, p.v * 3.6, p.barrierHits, p.objetsTouches, p.bornesFauchees, p.decroche])
		if p.s > pr[0] + 4 or p.engineStopped: break
	if vApres < 0: vApres = p.v
	var tombee: bool = O.tombees.has(id)
	var r := { tombee = tombee, traversee = p.s > pr[0] + 2, cale = p.engineStopped, decroches = p.decroches - avant.decroches,
		perte = 1.0 - vApres / maxf(0.1, vAvant), degats = p.damage - avant.degats, son = son, malPlace = malPlace }
	r.texte = "%s · vitesse %.0f → %.0f km/h (−%.0f %%) · tôle +%.1f %% · %s · pointe décrochée %d fois · chocs %d%s" % [
		"tombée" if tombee else ("percuté" if sorte != ObjetsRallye.BORNE else "debout"), vAvant * 3.6, vApres * 3.6, r.perte * 100, r.degats * 100,
		"moteur calé" if r.cale else "moteur tourne", r.decroches, p.barrierHits - avant.chocs, " · son de la borne" if son else ""]
	return r

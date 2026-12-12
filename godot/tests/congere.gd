## GRIP RALLYE : une congère (ObjetsRallye.CONGERE, Voiture._congere) ne casse rien — Bruno : « les gros
## blocs de glace qui font des dégâts de fou, ça ne va pas ; il faut qu'il ralentisse beaucoup, que ça fasse
## un gros splash de neige qui remplisse l'écran, mais pas de dégât », puis « le splash doit dépendre de la
## vitesse ; à faible vitesse, pas de splash ; quand on rentre dedans, ça doit supprimer la congère ». Sur la
## spéciale de la neige :
##   - lancée à GRIP_KMH (90), de biais (GRIP_ANGLE, 25°) droit dans la rangée de congères : elle doit y
##     perdre beaucoup de vitesse, sans tôle, sans caler, sans abandon, avec un gros splash (l'événement
##     « neige »), et les congères traversées sont défaites (on ne les touche plus) ;
##   - lancée le long de la rangée, en la frottant : les congères écornées tiennent, la voiture glisse le long
##     et ralentit, toujours sans tôle ;
##   - au pas (GRIP_PAS, 15 km/h), de biais : la congère est défaite aussi, mais pas de splash ;
##   - une nouvelle course : les congères sont refaites.
## GRIP_GAZ=0 : pied levé (gaz ouverts sinon).
##   godot --headless --path . --script res://tests/congere.gd
extends SceneTree

var gaz := 1.0

func _init() -> void:
	var circuit := OS.get_environment("GRIP_CIRCUIT") if OS.get_environment("GRIP_CIRCUIT") != "" else "neige"
	var kmh := float(OS.get_environment("GRIP_KMH")) if OS.get_environment("GRIP_KMH") != "" else 90.0
	var pas := float(OS.get_environment("GRIP_PAS")) if OS.get_environment("GRIP_PAS") != "" else 15.0
	gaz = float(OS.get_environment("GRIP_GAZ")) if OS.get_environment("GRIP_GAZ") != "" else 1.0
	var angle := deg_to_rad(float(OS.get_environment("GRIP_ANGLE")) if OS.get_environment("GRIP_ANGLE") != "" else 25.0)
	var piste := Piste.charge("res://donnees/circuits/" + circuit)
	var ok := true
	for cas in ["de biais", "en frottant", "au pas"]:
		var v0 := (pas if cas == "au pas" else kmh) / 3.6
		var r := _essai(piste, v0, 0.0 if cas == "en frottant" else angle, 0.8 if cas == "au pas" else 2.0, 0.15 if cas == "au pas" else gaz)
		if r.is_empty(): print("PAS DE CONGÈRE au bord d'une portion droite"); ok = false; break
		print("%s à %.0f km/h : %s" % [cas.to_upper(), v0 * 3.6, r.texte])
		var attendu: bool = r.degats < 0.001 and not r.cale and not r.abandon and r.retouchees == 0
		if cas == "au pas": attendu = attendu and not r.splash and r.defaites > 0
		elif cas == "de biais": attendu = attendu and r.splash and r.perte > 0.35 and r.defaites > 0
		else: attendu = attendu and r.splash and r.perte > 0.2
		if not attendu:
			ok = false
			print("  ÉCHEC : " + ("au pas, la congère devait être défaite, sans splash ni dégât" if cas == "au pas" else
				"la congère devait beaucoup ralentir, sans dégât, avec un splash (et, prise de biais, être défaite)"))
	# une nouvelle course : les congères défaites sont refaites
	Course.new(piste, _opts(), Hasard.new(3))
	if not piste.objets.tombees.is_empty(): ok = false; print("ÉCHEC : les congères ne sont pas refaites à la course suivante")
	else: print("NOUVELLE COURSE : les congères sont refaites")
	print("CONGÈRE OK" if ok else "CONGÈRE ÉCHEC")
	quit(0 if ok else 1)


func _opts() -> Dictionary:
	var mid := "subaru-impreza-wrc-2001"
	var h := Hasard.new(3)
	Catalogue.charge()
	return { modele = Catalogue.modele(mid), difficulte = Catalogue.difficulte("medium"), mode = "timetrial", laps = 1,
		difficultes = Catalogue.donnees.difficultes, nCars = 1, roster = Catalogue.roster(2, 0, "rally", h), rallye = true, pointe = true, degats = true,
		modeleDe = func(id, i): return Catalogue.modele(id) }


## La voiture posée sur la route, à 2 m de la rangée de congères (ou dessus, `angle` 0), tournée vers elle
## de `angle`, lâchée (la pointe décrochée : elle va droit) ; ce qu'il en reste 0,6 s après le premier contact.
func _essai(piste: Piste, v0: float, angle: float, loin: float, g: float) -> Dictionary:
	var course := Course.new(piste, _opts(), Hasard.new(3))
	var p := course.player
	var O := piste.objets
	var n := 0
	while course.state != "racing" and n < 60 * 30:
		course.step(0.0); n += 1
	var id := -1
	for k in O.x.size():
		if O.sorte[k] != ObjetsRallye.CONGERE or O.s[k] < piste.depart + 150: continue
		var droit := true
		for d in range(-30, 30, 4):
			if absf(piste.lineCurv(O.s[k] + d, 0)) > 0.004: droit = false
		if droit: id = k; break
	if id < 0: return {}
	var pr := piste.project(O.x[id], O.y[id], O.s[id], 30)
	var cote := signf(pr[2])
	var bord := absf(pr[2]) - O.r[id] - p.cls.width / 2
	var lat0: float = cote * (bord - (loin if angle > 0 else -0.25))
	var s0: float = pr[0] - (loin / tan(angle) if angle > 0 else 6.0)
	p.place(s0, lat0, v0)
	p.posePointe()
	p.th = piste.headingAt(s0) - cote * angle      # (lat > 0 : à gauche ; tourner à gauche fait décroître le cap)
	p.v = v0; p.vl = 0; p.w = 0
	p.decroche = 1e-3
	var avant := { degats = p.damage, chocs = p.barrierHits, n = p.neiges }
	var defaites := {}
	var retouchees := 0
	var splash := false
	var force := 0.0
	var vAvant := v0
	var t0 := -1
	for k in 240:
		var vk := Piste.hypot(p.v, p.vl)
		# une congère défaite ne se touche plus : la voiture ne doit plus jamais la rencontrer
		var deja := O.contact(p.x, p.y, p.th, p.cls.length, p.cls.width)
		if not deja.is_empty() and defaites.has(int(deja[3])): retouchees += 1
		course.step(g)
		for k2 in O.tombees: if O.sorte[k2] == ObjetsRallye.CONGERE: defaites[k2] = true
		for e in course.evenements:
			if e.type == "neige": splash = true; force = maxf(force, float(e.force))
		if t0 < 0 and p.neiges > avant.n: t0 = k; vAvant = vk
		if t0 >= 0 and k - t0 >= 72: break
	var vApres := Piste.hypot(p.v, p.vl)
	var r := { splash = splash, degats = p.damage - avant.degats, cale = p.engineStopped, abandon = p.abandon,
		perte = 1.0 - vApres / maxf(0.1, vAvant), defaites = defaites.size(), retouchees = retouchees }
	r.texte = "%s · vitesse %.0f → %.0f km/h en 0,6 s (−%.0f %%) · tôle +%.1f %% · %s%s · chocs %d · splash %s (force %.2f) · %d défaite(s), retouchée(s) %d" % [
		"dans la congère" if t0 >= 0 else "PAS TOUCHÉE", vAvant * 3.6, vApres * 3.6, r.perte * 100, r.degats * 100,
		"moteur calé" if r.cale else "moteur tourne", " · ABANDON" if r.abandon else "", p.barrierHits - avant.chocs, "oui" if splash else "non", force,
		r.defaites, retouchees]
	return r

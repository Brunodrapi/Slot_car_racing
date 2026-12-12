## L'assistance entre les spéciales d'un rallye complet (EpreuveRallye) : ce que coûte chaque niveau, la tôle
## qu'il laisse, le total et la place d'après, et la voiture qui repart avec la tôle d'avant au départ de la
## spéciale suivante (poseTole).
##   godot --headless --path godot tests/assistance_rallye.tscn
extends Node

const Epreuve := preload("res://scripts/rallye_complet.gd")


func _ready() -> void:
	var ok := true
	var r: Dictionary = Rallye.rallyes()[0]
	var e = Epreuve.new(r, "T", "lancia-delta-s4-1986")
	for i in e.classe.size():
		e.classe[i].total = 500.0 + 10.0 * i
		e.classe[i].temps = e.classe[i].total
	e.etape = 1
	# la voiture neuve : rien ne coûte
	e.enfoncement = PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
	ok = _verifie(ok, "neuve", e.etat() == 0.0 and e.cout(2) == 0.0)
	# 35 % de dégâts (la zone la plus enfoncée : 0,105 m sur 0,3)
	e.enfoncement = PackedFloat32Array([0.05, 0.1, 0.105, 0.03, 0.0, 0.0, 0.02, 0.01])
	ok = _verifie(ok, "état 35 %", absf(e.etat() - 0.35) < 1e-4)
	ok = _verifie(ok, "aucune : 0 s", e.cout(0) == 0.0 and absf(e.resteApres(0) - 0.35) < 1e-4)
	ok = _verifie(ok, "partielle : 5 + 80 × 0,175 = 19 s", absf(e.cout(1) - 19.0) < 1e-3 and absf(e.resteApres(1) - 0.175) < 1e-4)
	ok = _verifie(ok, "complète : 5 + 80 × 0,35 = 33 s", absf(e.cout(2) - 33.0) < 1e-3 and e.resteApres(2) == 0.0)
	# le joueur est premier (500 s) ; avec 33 s il passe derrière les 510, 520, 530 → 4e
	ok = _verifie(ok, "place après la complète : 4e", e.placeApres(2) == 4 and e.placeApres(0) == 1)
	# la partielle faite : la moitié de chaque zone, 19 s au total (519 : derrière les 510, 2e)
	e.reparation = 1
	e._assistance()
	var moi: Dictionary = e.classe.filter(func(l): return l.joueur)[0]
	ok = _verifie(ok, "partielle faite", absf(float(moi.total) - 519.0) < 1e-3 and absf(float(moi.assistance) - 19.0) < 1e-3 \
		and absf(e.enfoncement[2] - 0.0525) < 1e-6 and e.reparation == 0 and e.classe.find(moi) == 1)
	# la spéciale suivante : la voiture repart avec cette tôle
	var piste := Piste.charge("res://donnees/circuits/" + String(r.speciales[0].id))
	var h := Hasard.new(3)
	var course := Course.new(piste, { modele = Catalogue.modele("lancia-delta-s4-1986"), difficulte = Catalogue.difficulte("medium"), mode = "timetrial",
		laps = 1, difficultes = Catalogue.donnees.difficultes, nCars = 1, roster = Catalogue.roster(2, 0, "rally", h), rallye = true, pointe = true,
		degats = true, modeleDe = func(id, _i): return Catalogue.modele(id) }, h)
	e.poseTole(course.player)
	ok = _verifie(ok, "la tôle au départ", absf(course.player.damage - 0.175) < 1e-4 and absf(course.player.enfoncement[1] - 0.05) < 1e-6 \
		and absf(course.player.damageFactor() - (1.0 - float(Voiture.DEGATS_RALLYE.vmax) * 0.175)) < 1e-4)
	# sans dégâts (le réglage coupé) : la tôle ne passe pas
	var sans := Course.new(piste, { modele = Catalogue.modele("lancia-delta-s4-1986"), difficulte = Catalogue.difficulte("medium"), mode = "timetrial",
		laps = 1, difficultes = Catalogue.donnees.difficultes, nCars = 1, roster = Catalogue.roster(2, 0, "rally", h), rallye = true, pointe = true,
		degats = false, modeleDe = func(id, _i): return Catalogue.modele(id) }, h)
	e.poseTole(sans.player)
	ok = _verifie(ok, "sans dégâts", sans.player.damage == 0.0)
	print("ASSISTANCE OK" if ok else "ÉCHEC")
	get_tree().quit(0 if ok else 1)


func _verifie(ok: bool, quoi: String, vrai: bool) -> bool:
	print(("  ok  " if vrai else "  NON ") + quoi)
	return ok and vrai

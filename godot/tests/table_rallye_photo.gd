## La table du rallye en ligne (scripts/ui/salon_rallye.gd, RallyeTable), sur une salle factice sans réseau
## où deux amis simulés sont assis : l'entrée, la table de l'hôte (rallye complet, puis spéciales au choix
## prises par le choix des rallyes, la nuit, sans dégâts), un rallye en cours et son classement, la table
## d'un invité ; ton frein et tes pneus à la table (touchés comme au garage, et les pneus de la prochaine
## spéciale, avant et pendant un rallye). Et le calcul : les temps d'une spéciale (le forfait de qui n'arrive pas), le classement,
## la spéciale suivante, la fin du rallye.
##
##   xvfb-run -a godot --path godot --resolution 1280x720 res://tests/table_rallye_photo.tscn -- <dossier>
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a -s "-screen 0 1170x2532x24" godot --path godot --resolution 1170x2532 res://tests/table_rallye_photo.tscn -- <dossier>
extends Node

const Salle := preload("res://tests/table_tel_photo.gd")


static func ami(label: String, pid: String, nom: String, voiture: String, pret: bool) -> Dictionary:
	var a := Salle.ami(label, pid, nom, voiture, pret)
	a.q.rallyeTable = 1
	return a


var dossier := "user://"
var echecs := 0


func _verifie(ok: bool, quoi: String) -> void:
	if not ok: echecs += 1
	print("  " + ("ok      " if ok else "ÉCHEC   ") + quoi)


func _photo(nom: String) -> void:
	await get_tree().create_timer(0.5).timeout
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dossier, nom])
	print("photo ", nom)


## Une voiture arrivée (ou non) d'une spéciale, et la course qui les tient : ce que RallyeTable.attribue lit.
class VoitureFausse:
	var human := 0
	var finished := true
	var abandon := false
	var lapTimes: Array = []
	var nom := ""
	var cls := { id = "lancia-delta-s4-1986" }


class CourseFausse:
	var cars: Array = []
	var humans: Array = []
	var time := 0.0


static func course(temps: Array) -> CourseFausse:
	var c := CourseFausse.new()
	var noms := ["Bruno", "Léa", "Marco"]
	var pids := ["moi", "lea", "marco"]
	for i in temps.size():
		var v := VoitureFausse.new()
		v.human = i
		v.nom = noms[i]
		v.finished = temps[i] > 0
		if temps[i] > 0: v.lapTimes = [temps[i]]
		c.cars.append(v)
		c.humans.append({ pid = pids[i] })
		c.time = maxf(c.time, absf(temps[i]))
	return c


func _calcul() -> void:
	print("le calcul du rallye en ligne :")
	var r := { format = "complet", id = "montecarlo", speciales = [], nuit = true, degats = true, assistance = true }
	var ids := RallyeTable.speciales(r)
	_verifie(ids.size() == Rallye.rallyeDe("montecarlo-1").speciales.size() and ids[0] == "montecarlo-1", "rallye complet : ses spéciales dans l'ordre (%d)" % ids.size())
	var choix := { format = "choix", speciales = ["suede-1", "inconnue", "kenya-2"] }
	_verifie(RallyeTable.speciales(choix) == ["suede-1", "kenya-2"], "spéciales au choix : une spéciale inconnue est écartée")
	var p := RallyeTable.programme(r, 42)
	_verifie(p.manches.size() == ids.size() and p.nuit == true and Championnat.manche(p).circuit == "montecarlo-1", "le programme : une manche par spéciale, de nuit")
	# ES 1 : Bruno 300 s, Léa 290 s, Marco n'arrive pas (forfait : 300 + 30)
	p = RallyeTable.attribue(p, course([300.0, 290.0, -1.0]))
	_verifie(is_equal_approx(p.temps.marco, 330.0) and p.forfaits.marco == [true], "qui n'arrive pas : le plus lent arrivé + %d s" % int(RallyeTable.FORFAIT_PLUS))
	var l := RallyeTable.classe(p, "moi")
	_verifie(l[0].pid == "lea" and l[1].pid == "moi" and l[1].joueur and l[2].forfait, "le classement après ES 1 : Léa, Bruno, Marco (forfait)")
	p = RallyeTable.suivant(p)
	_verifie(p.index == 1 and not RallyeTable.fini(p) and Championnat.manche(p).circuit == ids[1], "la spéciale suivante")
	# ES 2 : Bruno 280 (+ 19 s d'assistance comptés dans son chrono), Léa 310, Marco 250 ; Léa abandonne pas
	p = RallyeTable.attribue(p, course([299.0, 310.0, 250.0]))
	l = RallyeTable.classe(p, "moi")
	_verifie(is_equal_approx(l[0].total, 580.0) and l[0].pid == "marco" and is_equal_approx(l[1].total, 599.0), "les temps cumulés : Marco 580, Bruno 599, Léa 600")
	_verifie(p.faites == 2 and p.etapes.moi.size() == 2, "deux spéciales faites")
	# un pilote absent d'une spéciale prend le forfait aussi
	var sans := course([270.0, 265.0])
	p = RallyeTable.attribue(RallyeTable.suivant(p), sans)
	_verifie(is_equal_approx(float(p.etapes.marco[-1]), 300.0) and p.forfaits.marco[-1] == true, "un pilote absent de la spéciale : le forfait")
	var q := p.duplicate(true)
	for i in ids.size(): q = RallyeTable.suivant(q)
	_verifie(RallyeTable.fini(q), "après la dernière spéciale : le rallye est fini")


func _ready() -> void:
	get_tree().create_timer(150.0).timeout.connect(func(): print("ÉCHEC : trop long"); get_tree().quit(1))
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	_calcul()
	var rg: Dictionary = App.reglages
	rg.langue = "fr"; rg.nom = "Bruno"; rg.voitureRallye = "lancia-delta-s4-1986"; rg.erase("tableRallye")
	rg.pneusRallye = "terre"; rg.freinRallye = 1
	await get_tree().create_timer(0.4).timeout
	App.aller("salon")
	await get_tree().create_timer(0.6).timeout
	_verifie(App.ecran is SalonRallye, "MULTIJOUEUR mène à la table du rallye")
	await _photo("50-entree")
	# l'hôte, avec Léa et Marco
	var salle := Salle.SalleFausse.new()
	salle.autres = [ami("1-a", "lea", "Léa", "subaru-impreza-wrc-2001", true), ami("2-b", "marco", "Marco", "audi-sport-quattro-1984", false)]
	Reseau.net.fabriqueSalle = func(): return salle
	var e: SalonRallye = App.ecran
	await e._ouvre(true)
	await get_tree().create_timer(0.4).timeout
	var t: Dictionary = Reseau.net.table
	_verifie(RallyeTable.est(t) and t.mode == "ghost" and int(t.aiCount) == 0 and t.cat == "rally", "la table : un rallye, tous ensemble sans contact, sans IA")
	_verifie(bool(Reseau.net.mine.ready) and Reseau.net.mine.car.modelId == "lancia-delta-s4-1986", "l'hôte : prêt d'office, sa Delta S4 sur le fil")
	_verifie(not Reseau.net.canStart(), "Marco pas prêt : pas de départ")
	await _photo("51-table-hote")
	# ton frein et tes pneus, comme au garage ; les pneus de la première spéciale, comme à l'assistance
	var l1 := RallyeTable.speciales(Reseau.net.table.rallye)
	_verifie(e._prochaine() == [1, String(l1[0])], "la prochaine spéciale : la première de l'épreuve (%s)" % str(e._prochaine()))
	var touche := func(methode: String, arg: String) -> bool:
		for z in e.zones:
			if (z[1] as Callable).get_method() == methode and (z[1] as Callable).get_bound_arguments() == [arg]:
				z[1].call()
				return true
		return false
	var frein0 := Rallye.freinChoisi(App.reglages)
	_verifie(touche.call("_changeReglage", "frein") and Rallye.freinChoisi(App.reglages) != frein0, "FREIN touché : le freinage suivant (%d → %d)" % [frein0, Rallye.freinChoisi(App.reglages)])
	_verifie(touche.call("_choisitPneus", "neige") and Rallye.pneusChoisis(App.reglages) == "neige", "un pneu touché dans la carte de la spéciale : les clous")
	_verifie(touche.call("_changeReglage", "pneus") and Rallye.pneusChoisis(App.reglages) == "terre", "PNEUS touché : les suivants (terre)")
	touche.call("_choisitPneus", "neige")
	await _photo("51b-table-reglages")
	# (au téléphone, ta voiture et les pneus sont en bas de la page : on y descend)
	e.defile = e.defileMax
	e.queue_redraw()
	await _photo("51c-table-reglages-bas")
	e.defile = 0.0
	e.queue_redraw()
	e._rallyeDecale(1)
	_verifie(Reseau.net.table.rallye.id == "suede", "› : le rallye suivant (la Suède)")
	salle.autres[1].q.ready = true
	salle.presence({})
	_verifie(Reseau.net.canStart(), "tout le monde prêt : départ possible")
	await _photo("52-table-prete")
	# spéciales au choix, prises dans le choix des rallyes
	e.regle({ format = "choix", speciales = ["kenya-2"] })
	e._ouvreChoix("speciale")
	await get_tree().create_timer(0.5).timeout
	var c: ChoixSpeciale = App.ecran
	_verifie(c != null and App.choixTable == "speciale", "+ AJOUTER : le choix des rallyes")
	c._choisit(Rallye.rallyes().map(func(x): return x.id).find("finlande"))
	await _photo("53-choix-speciales")
	c._choisit(2)
	await get_tree().create_timer(0.6).timeout
	e = App.ecran
	_verifie(e is SalonRallye and Reseau.net.table.rallye.speciales == ["kenya-2", "finlande-3"], "la spéciale choisie s'ajoute, retour à la table")
	e.regle({ speciales = ["kenya-2", "finlande-3", "corse-1"], nuit = true, degats = false })
	await _photo("54-table-choix-nuit")
	_verifie(App.reglages.tableRallye.format == "choix" and App.reglages.tableRallye.nuit == true, "la table de l'hôte gardée pour la prochaine fois")
	# un rallye en cours : après ES 2 de Monte-Carlo
	e.regle({ format = "complet", id = "montecarlo", nuit = false, degats = true })
	var p := RallyeTable.programme(Reseau.net.table.rallye, 7)
	p.pilotes = Reseau.net.members().map(func(m): return [m.pid, m.car])
	p = RallyeTable.suivant(RallyeTable.attribue(p, course([301.2, 297.8, -1.0])))
	p = RallyeTable.suivant(RallyeTable.attribue(p, course([288.4, 295.1, 279.9])))
	for x in p.noms: p.noms[x] = { moi = "Bruno", lea = "Léa", marco = "Marco" }.get(x, x)
	p.temps[Reseau.net.pid] = p.temps.moi; p.noms[Reseau.net.pid] = "Bruno"; p.etapes[Reseau.net.pid] = p.etapes.moi; p.forfaits[Reseau.net.pid] = p.forfaits.moi
	p.temps.erase("moi")
	Reseau.net.setTable({ championnat = p })
	await get_tree().create_timer(0.3).timeout
	_verifie(SalonRallye.enCours(Reseau.net.table.championnat), "rallye en cours")
	e.regle({ id = "kenya" })
	e._voiture(1)
	_verifie(Reseau.net.table.rallye.id == "montecarlo" and Reseau.net.mine.car.modelId == "lancia-delta-s4-1986", "en cours : l'épreuve et la voiture ne changent plus")
	_verifie(e._prochaine() == [3, String(p.manches[2].circuit)], "en cours : les pneus de l'ES 3 (%s)" % str(e._prochaine()))
	# ses résultats de l'ES 3 arrivés, l'hôte pas encore passé à la suite : déjà l'ES 4
	App.championnatResultats = RallyeTable.attribue(p, course([280.0, 281.0, 282.0]))
	_verifie(e._prochaine() == [4, String(p.manches[3].circuit)], "sa spéciale finie, avant l'hôte : les pneus de l'ES 4")
	App.championnatResultats = {}
	e.queue_redraw()
	await _photo("55-rallye-en-cours")
	e.defile = e.defileMax
	e.queue_redraw()
	await _photo("55b-rallye-en-cours-bas")
	e.defile = 0.0
	e.queue_redraw()
	e._arrete()
	_verifie((Reseau.net.table.championnat as Dictionary).is_empty(), "ARRÊTER LE RALLYE")
	Reseau.net.leave()
	await get_tree().create_timer(0.3).timeout
	# un invité : Marco est l'hôte (spéciales au choix, de nuit), Léa est prête
	App.aller("salon")
	await get_tree().create_timer(0.5).timeout
	var salle2 := Salle.SalleFausse.new()
	var hote := ami("0-h", "marco", "Marco", "audi-sport-quattro-1984", true)
	hote.q.t = { timeOfDay = "night", mode = "ghost", trackId = "sardaigne-1", laps = 1, difficulty = "medium", cat = "rally", go = 0, aiCount = 0, degats = true,
		rallye = { format = "choix", speciales = ["sardaigne-1", "grece-2", "japon-1", "chili-1"], nuit = true, degats = true, assistance = false } }
	salle2.autres = [hote, ami("1-a", "lea", "Léa", "lancia-stratos", true)]
	Reseau.net.fabriqueSalle = func(): return salle2
	e = App.ecran
	e.code.text = "XK7P"
	await e._ouvre(false)
	await get_tree().create_timer(0.4).timeout
	_verifie(not e._libre(), "l'invité ne règle pas l'épreuve")
	await _photo("56-table-invite")
	e._pret()
	_verifie(bool(Reseau.net.mine.ready), "PRÊT")
	await _photo("57-invite-pret")
	# REGARDER : il quitte la grille (pas prêt), la table le compte parmi les spectateurs ; PILOTER l'y ramène
	e._basculeRegarde()
	await get_tree().create_timer(0.3).timeout
	_verifie(bool(Reseau.net.mine.get("spectator", false)) and not bool(Reseau.net.mine.ready) and e._pilotes().size() == 2 and e._spectateurs().size() == 1,
		"REGARDER : spectateur, hors de la grille (2 pilotes, 1 spectateur)")
	_verifie(e._statut() == Textes.t("rallyWatching"), "REGARDER : « tu regardes »")
	_verifie(not e.zones.any(func(z): return (z[1] as Callable).get_method() == "_choisitPneus"), "REGARDER : pas de pneus à choisir")
	await _photo("58-invite-regarde")
	# une spéciale part sans lui pendant qu'il est pilote : on lui dit qu'il peut la regarder
	e._basculeRegarde()
	await get_tree().create_timer(0.3).timeout
	_verifie(not bool(Reseau.net.mine.get("spectator", false)) and e._pilotes().size() == 3, "PILOTER : de retour sur la grille")
	hote.q.t.go = 12345
	await get_tree().create_timer(0.3).timeout
	_verifie(e._statut() == Textes.t("rallyRunning"), "une spéciale en cours sans lui : REGARDER pour la suivre")
	await _photo("59-invite-speciale-en-cours")
	Reseau.net.leave()
	print("fini" if echecs == 0 else "ÉCHECS : %d" % echecs)
	get_tree().quit(0 if echecs == 0 else 1)

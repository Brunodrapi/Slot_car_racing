## Les menus de SLOTLESS RALLY en photos : le titre (titre.png), l'accueil (accueil.png), le garage
## (garage.png), les rallyes (rallyes.png), les spéciales d'un rallye (speciales.png), et le classement d'un
## rallye complet après deux spéciales, l'assistance d'une voiture cabossée à 35 % (classement.png), puis à
## l'arrivée (classement-fin.png). Entre les deux, les pneus de la spéciale suivante touchés au doigt : les pneus
## asphalte (classement-pneus.png).
## GRIP_ECRANS="speciales-nuit,rallyes-nuit,…" : d'autres écrans (de nuit), ou moins, dans cet ordre.
## GRIP_PNEUS=neige, GRIP_FREIN=3 : les pneus et le freinage choisis au garage (Rallye.PNEUS, Rallye.FREINS).
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/menus_rallye_photo.tscn -- <dossier>
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 1170x2532 tests/menus_rallye_photo.tscn -- <dossier>
extends Node

var dossier := "user://"


func _ready() -> void:
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	var R: Dictionary = App.reglages
	R.nomChoisi = true; R.nom = "BRUNO"; R.mode = "rally"
	if OS.get_environment("GRIP_LANGUE") != "": R.langue = OS.get_environment("GRIP_LANGUE")
	R.speciale = "montecarlo-1"
	R.voitureRallye = "lancia-delta-s4-1986"
	if OS.get_environment("GRIP_PNEUS") != "": R.pneusRallye = OS.get_environment("GRIP_PNEUS")
	if OS.get_environment("GRIP_FREIN") != "": R.freinRallye = int(OS.get_environment("GRIP_FREIN"))
	if not R.has("recordsRallye"): R.recordsRallye = {}
	R.recordsRallye["montecarlo-1/lancia-delta-s4-1986/pointe"] = 514.44
	get_tree().create_timer(90.0, true, false, true).timeout.connect(func(): print("trop long"); get_tree().quit(1))
	await get_tree().create_timer(0.8).timeout
	for ecran in (OS.get_environment("GRIP_ECRANS") if OS.get_environment("GRIP_ECRANS") != "" else "titre,accueil,garage,rallyes,speciales,classement").split(","):
		match ecran:
			"titre", "accueil":
				App.aller(ecran)
			"garage":
				App.rallyeEntier = true
				App.aller("garageRallye")
			"rallyes":
				R.nuitRallye = false
				App.aller("speciales")
			"speciales", "speciales-nuit", "rallyes-nuit":
				R.nuitRallye = ecran.ends_with("nuit")
				App.aller("speciales")
				await get_tree().create_timer(0.5).timeout
				var r := Rallye.rallyes()
				for j in r.size():
					if ecran != "rallyes-nuit" and r[j].id == (OS.get_environment("GRIP_RALLYE") if OS.get_environment("GRIP_RALLYE") != "" else "montecarlo"):
						App.rallyeEntier = false
						App.ecran._choisit(j)
			"classement":
				var r: Dictionary = Rallye.rallyes()[0]
				var e = preload("res://scripts/rallye_complet.gd").new(r, "BRUNO", "lancia-delta-s4-1986")
				# deux spéciales courues (des temps inventés, le joueur deuxième)
				var temps := [[512.3, 498.1, 530.7, 545.2, 560.9, 571.4], [430.2, 441.8, 428.5, 470.0, 455.3, 480.6]]
				for t in temps:
					for i in e.classe.size(): e.classe[i].total += t[i]; e.classe[i].temps = t[i]
					e.etape += 1
				e.classe.sort_custom(func(a, b): return a.total < b.total)
				# la voiture cabossée (35 % de dégâts) : l'assistance, la réparation partielle choisie
				e.enfoncement = PackedFloat32Array([0.05, 0.1, 0.105, 0.03, 0.0, 0.0, 0.02, 0.01])
				e.reparation = 1
				App.epreuveRallye = e
				App.aller("classementRallye")
				await get_tree().create_timer(1.0).timeout
				await _photo("classement")
				# les pneus de la spéciale suivante, touchés au doigt : les pneus asphalte (classement-pneus.png)
				var o: Array = App.ecran.pneusOpts
				if o.size() == Rallye.PNEUS_ORDRE.size():
					App.ecran._touche(o[1][0].get_center())
					print("pneus touchés à l'assistance : %s" % Rallye.pneusChoisis(App.reglages))
					await _photo("classement-pneus")
				e.etape = r.speciales.size()
				e.termine = true
				App.aller("classementRallye")
				ecran = "classement-fin"
		await get_tree().create_timer(1.0).timeout
		await _photo(ecran)
	get_tree().quit()


func _photo(nom: String) -> void:
	OS.low_processor_usage_mode = false
	if App.ecran: App.ecran.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	print("photo ", nom)

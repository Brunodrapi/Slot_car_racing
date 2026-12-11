## L'écran de choix du rallye puis de la spéciale (ChoixSpeciale) en photos : les rallyes (rallyes.png), la
## page défilée en bas (rallyes-bas.png), les spéciales d'un rallye (GRIP_RALLYE, montecarlo par défaut :
## speciales.png), et le retour d'une spéciale (retour.png : les spéciales de son rallye).
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/choix_photo.tscn -- <dossier>
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 1170x2532 tests/choix_photo.tscn -- <dossier>
extends Node

var dossier := "user://"


func _ready() -> void:
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	var R: Dictionary = App.reglages
	R.nomChoisi = true; R.voiture = "porsche991gt3r"; R.mode = "rally"
	if OS.get_environment("GRIP_LANGUE") != "": R.langue = OS.get_environment("GRIP_LANGUE")
	R.speciale = "montecarlo-1"
	if not R.has("recordsRallye"): R.recordsRallye = {}
	R.recordsRallye["montecarlo-1/porsche991gt3r/pointe"] = 514.44
	get_tree().create_timer(60.0, true, false, true).timeout.connect(func(): print("trop long"); get_tree().quit(1))
	await get_tree().create_timer(0.8).timeout
	App.aller("speciales")
	await get_tree().create_timer(1.0).timeout
	await _photo("rallyes")
	var e = App.ecran
	e._defile(10000.0)
	await get_tree().create_timer(0.3).timeout
	await _photo("rallyes-bas")
	var r := Rallye.rallyes()
	var i := 0
	for j in r.size():
		if r[j].id == (OS.get_environment("GRIP_RALLYE") if OS.get_environment("GRIP_RALLYE") != "" else "montecarlo"): i = j
	e._choisit(i)
	await get_tree().create_timer(0.3).timeout
	await _photo("speciales")
	App.aller("paddock", { mode = "rally" })
	await get_tree().create_timer(0.5).timeout
	await _photo("retour")
	get_tree().quit()


func _photo(nom: String) -> void:
	OS.low_processor_usage_mode = false
	App.ecran.queue_redraw()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	print("photo ", nom)

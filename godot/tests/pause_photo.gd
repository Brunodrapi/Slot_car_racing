## La pause d'une course, au téléphone (à la taille d'un iPhone : trois pixels par point), puis les réglages
## ouverts depuis la pause, le retour à la pause, et « Comment jouer » avec son bouton des réglages.
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 1170x2532 tests/pause_photo.tscn -- <dossier>
extends Node

var dossier := "user://"


func _ready() -> void:
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	var R: Dictionary = App.reglages
	R.nomChoisi = true
	R.mode = "timetrial"; R.circuit = "monza"; R.voiture = "porsche991gt3r"; R.nuit = false
	await get_tree().create_timer(0.5).timeout
	App.aller("course")
	await get_tree().create_timer(2.5).timeout
	var jeu = App.ecran
	jeu.basculePause()
	await _photo("1-pause")
	var b: Array = jeu.pause.boutons
	print("pause : %d boutons de %s pixels (%s points)" % [b.size(), b[0].size, b[0].size / Style.echelleTactile(jeu.pause.size)])
	jeu.ouvreReglages()
	await get_tree().create_timer(0.5).timeout
	await _photo("2-reglages-depuis-la-pause")
	print("réglages ouverts : %s, pause cachée : %s, en pause : %s" % [jeu.reglages != null, not jeu.pause.visible, jeu.enPause])
	jeu.reglages.call("_retour")
	await get_tree().create_timer(0.3).timeout
	await _photo("3-retour-a-la-pause")
	print("retour : réglages fermés %s, pause visible %s, en pause %s" % [jeu.reglages == null, jeu.pause.visible, jeu.enPause])
	App.aller("comment")
	await get_tree().create_timer(1.0).timeout
	await _photo("4-comment-jouer")
	App.ecran.reglages.pressed.emit()
	await get_tree().create_timer(0.6).timeout
	print("depuis « Comment jouer » : %s, retour vers %s" % [App.ecran.get_script().resource_path.get_file(), App.ecran.retourVers])
	App.ecran.call("_retour")
	await get_tree().create_timer(0.6).timeout
	print("retour : %s" % App.ecran.get_script().resource_path.get_file())
	get_tree().quit()


func _photo(nom: String) -> void:
	OS.low_processor_usage_mode = false
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	if Style.tactile(): im.resize(im.get_width() / 3, im.get_height() / 3)
	im.save_png(dossier.path_join(nom + ".png"))

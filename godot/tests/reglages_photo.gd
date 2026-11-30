## Les réglages, photographiés (au thème du jeu) : debout, couché ou sur ordinateur.
##   GRIP_TACTILE=1 GRIP_CSS=390 GRIP_HORS_LIGNE=1 xvfb-run -a godot --path godot --resolution 390x844 tests/reglages_photo.tscn -- <dossier>
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/reglages_photo.tscn -- <dossier>
extends Node


func _ready() -> void:
	var dossier := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "user://"
	App.reglages.nomChoisi = true
	await get_tree().create_timer(0.5).timeout
	App.aller("reglages")
	await get_tree().create_timer(1.0).timeout
	OS.low_processor_usage_mode = false
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join("reglages.png"))
	# le bas, au téléphone (la page défile)
	App.ecran.call("_defile", 9999.0)
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join("reglages-bas.png"))
	# les crédits, ouverts par leur bouton, puis leur bas
	App.ecran.L.credits.pressed.emit()
	await get_tree().create_timer(0.5).timeout
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join("credits.png"))
	var cr = App.ecran.L.ecranCredits
	cr.call("_defile", 9999.0)
	for i in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join("credits-bas.png"))
	print("crédits : %d cartes, %d composants de Godot, hauteur %d" % [cr._cartes.size(), Credits.composantsGodot().size(), cr.hauteur])
	cr.ferme()
	await get_tree().create_timer(0.3).timeout
	print("fermés : retour aux réglages %s" % [not App.ecran.call("_creditsOuverts")])
	get_tree().quit()

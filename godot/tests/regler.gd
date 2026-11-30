## « Régler » depuis la course rapide : seul en piste, en contre-la-montre, et ses tours ne comptent pas.
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/regler.tscn
extends Node


func _ready() -> void:
	var R: Dictionary = App.reglages
	R.nomChoisi = true
	R.mode = "race"; R.circuit = "redbullring"; R.voiture = "porsche991gt3r"; R.adversaires = 5; R.nuit = false
	R.records = {}
	await get_tree().create_timer(0.5).timeout
	Reseau.autopilote = true
	App.aller("course", { reglage = true })
	await get_tree().create_timer(2.0).timeout
	var c: Course = App.ecran.course
	print("régler : mode %s, %d voiture(s), réglage %s, entraînement %s" % [c.mode, c.cars.size(), c.reglage, c.entrainement])
	OS.low_processor_usage_mode = false
	await RenderingServer.frame_post_draw
	var dossier := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else ""
	if dossier != "": get_viewport().get_texture().get_image().save_png(dossier.path_join("regler.png"))
	Engine.time_scale = 6.0
	var t0 := Time.get_ticks_msec()
	while c.player.lapTimes.size() < 2 and Time.get_ticks_msec() - t0 < 120000: await get_tree().process_frame
	Engine.time_scale = 1.0
	await get_tree().create_timer(0.3).timeout
	print("tours faits : %d, records gardés : %d (attendu 0)" % [c.player.lapTimes.size(), (R.records as Dictionary).size()])
	App.ecran.quitte()
	await get_tree().create_timer(0.5).timeout
	print("quitter : retour à %s (mode %s)" % [App.ecran.get_script().resource_path.get_file(), App.reglages.mode])
	get_tree().quit()

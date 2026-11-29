## Le podium du championnat fini, en cartes : sur l'écran des résultats de l'ordinateur (et du téléphone
## couché), et sur celui du téléphone tenu debout.
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/podium_photo.tscn -- <dossier>
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 390x844 tests/podium_photo.tscn -- <dossier>
extends Node


func _ready() -> void:
	var dossier := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "user://"
	var R: Dictionary = App.reglages
	R.mode = "race"; R.circuit = "monza"; R.voiture = "porsche991gt3r"; R.adversaires = 3; R.nuit = false
	await get_tree().create_timer(0.5).timeout
	App.aller("course")
	await get_tree().create_timer(2.0).timeout
	App.derniereCourse = App.ecran.course
	# les points rangés par les clés des voitures de la course (Championnat.cle) : le podium y retrouve leurs livrées
	var c: Course = App.ecran.course
	var totaux := [43.0, 50.0, 37.5, 20.0]
	var points := {}
	for i in c.cars.size():
		points[Championnat.cle(c, i)] = { nom = "Bruno" if c.cars[i].isPlayer else String(c.cars[i].nom), total = totaux[i % totaux.size()] if not c.cars[i].isPlayer else 43.0 }
	var prog := { index = 0, manches = [{ phase = "course", circuit = "monza", tours = 3 }], points = points }
	App.championnatResultats = prog
	# le championnat du téléphone : le même, fini
	R.modeTel = "champ"
	R.championnatTel = { actif = false, etat = prog, cat = "gt3" }
	App.aller("resultats", { podium = true })
	await get_tree().create_timer(1.5).timeout
	# hors de la course, l'écran ne se redessine que s'il change (la batterie) : la photo force une image
	OS.low_processor_usage_mode = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join("podium.png"))
	get_tree().quit()

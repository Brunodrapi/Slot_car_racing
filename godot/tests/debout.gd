## Le téléphone reste debout (ui/debout.gd) : couché, l'écran « remets ton téléphone debout » recouvre le jeu,
## l'écran du jeu n'est pas refait (ni écrans de l'ordinateur), et en course la pause s'ouvre ; remis debout,
## on retrouve le même écran. Une tablette (sans GRIP_TELEPHONE), elle, tourne toujours (tests/rotation).
##   GRIP_TELEPHONE=1 GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 390x844 tests/debout.tscn -- <dossier>
extends Node

var dossier := ""
var ok := true


func _ready() -> void:
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	App.reglages.nomChoisi = true
	App.reglages.mode = "race"; App.reglages.circuit = "monza"; App.reglages.adversaires = 3; App.reglages.tours = 2
	await get_tree().create_timer(0.5).timeout
	verifie("un téléphone", Debout.telephone())
	for e in [["accueil", {}], ["paddock", { mode = "race" }], ["salon", {}]]:
		App.aller(e[0], e[1])
		await attends()
		var avant := App.ecran
		await tourne(Vector2i(844, 390))
		verifie("%s couché : l'écran debout le recouvre" % e[0], App.debout.visible)
		verifie("%s couché : l'écran du jeu n'est pas refait" % e[0], App.ecran == avant)
		await photo("%s-couche" % e[0])
		await tourne(Vector2i(390, 844))
		verifie("%s remis debout : l'écran debout s'en va" % e[0], not App.debout.visible)
		verifie("%s remis debout : le même écran, celui du téléphone" % e[0], App.ecran == avant and Tel.actif())
		await photo("%s-debout" % e[0])
	App.aller("course")
	await get_tree().create_timer(4.0).timeout
	var course := App.ecran
	verifie("en course, pas en pause", not bool(course.get("enPause")))
	await tourne(Vector2i(844, 390))
	verifie("course couchée : l'écran debout, et la pause ouverte", App.debout.visible and bool(course.get("enPause")))
	await photo("course-couchee")
	await tourne(Vector2i(390, 844))
	verifie("course remise debout : la pause reste ouverte, le même écran", not App.debout.visible and bool(course.get("enPause")) and App.ecran == course)
	await photo("course-debout")
	print("TOUT BON" if ok else "ÉCHEC")
	get_tree().quit(0 if ok else 1)


func attends() -> void:
	for i in 20: await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout


func tourne(taille: Vector2i) -> void:
	get_tree().root.size = taille
	await attends()


func photo(nom: String) -> void:
	if dossier == "": return
	OS.low_processor_usage_mode = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))


func verifie(quoi: String, vrai: bool) -> void:
	ok = ok and vrai
	print("  %s  %s" % ["ok  " if vrai else "FAUX", quoi])

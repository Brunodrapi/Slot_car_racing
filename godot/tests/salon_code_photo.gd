## Le code d'une table, au doigt : le pavé du jeu (SalonTel._ouvreClavier), deux caractères tapés, puis
## l'écran une fois le quatrième tapé (la feuille fermée, Rejoindre et Regarder allumés).
##   GRIP_TACTILE=1 xvfb-run -a -s "-screen 0 1170x1992x24" godot --path godot --resolution 1170x1992 tests/salon_code_photo.tscn -- <dossier>
extends Node


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var dossier := args[0] if args.size() else "user://"
	DirAccess.make_dir_recursive_absolute(dossier)
	App.reglages.langue = OS.get_environment("GRIP_LANGUE") if OS.get_environment("GRIP_LANGUE") != "" else "fr"
	await get_tree().create_timer(0.6).timeout
	App.aller("salon")
	await get_tree().create_timer(1.0).timeout
	var s = App.ecran
	get_viewport().get_texture().get_image().save_png(dossier.path_join("code-0.png"))
	s._ouvreClavier()
	await get_tree().create_timer(0.8).timeout
	s._tape("K")
	s._tape("7")
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(dossier.path_join("code-1.png"))
	s._tape("Q")
	s._tape("M")
	await get_tree().create_timer(1.0).timeout
	get_viewport().get_texture().get_image().save_png(dossier.path_join("code-2.png"))
	print("code : ", s.codeSaisi, " · feuilles ouvertes : ", s.pile.size())
	get_tree().quit()

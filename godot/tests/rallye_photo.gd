## GRIP RALLYE en photos : le menu (la carte RALLYE), puis la spéciale, le pilote automatique au gaz jusqu'à
## la vitesse des virages ; une photo au départ, puis chaque fois que la voiture passe en travers
## (au-delà de 12°), espacées d'au moins 4 s, jusqu'à GRIP_PHOTOS (6).
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/rallye_photo.tscn -- <dossier>
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 1170x2532 tests/rallye_photo.tscn -- <dossier>
extends Node

var dossier := "user://"
var photos := 0
var derniere := -100.0
var t := 0.0
var maxi := 6


func _ready() -> void:
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	if OS.get_environment("GRIP_PHOTOS") != "": maxi = int(OS.get_environment("GRIP_PHOTOS"))
	var R: Dictionary = App.reglages
	R.nomChoisi = true; R.nuit = false; R.voiture = "porsche991gt3r"; R.livree = 0; R.tours = 3
	get_tree().create_timer(300.0, true, false, true).timeout.connect(func(): print("trop long"); get_tree().quit(1))
	await get_tree().create_timer(0.8).timeout
	App.aller("accueil")
	await get_tree().create_timer(2.0).timeout
	await _photo("menu")
	R.mode = "rally"
	App.aller("course")


func _photo(nom: String) -> void:
	OS.low_processor_usage_mode = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	print("photo ", nom)


func _process(dt: float) -> void:
	var jeu = App.ecran
	if not (jeu is Node2D) or not ("course" in jeu) or jeu.course == null: return
	var c: Course = jeu.course
	var p: Voiture = c.player
	t += dt
	Course.aiThrottle(p, c.cars, c.dt, Catalogue.difficulte("hard"))
	if p.v < p.aiAllow - 0.3: Input.action_press("gaz")
	else: Input.action_release("gaz")
	if c.state != "racing": return
	if photos == 0 and p.v > 25:
		photos = 1; derniere = t
		_photo("rallye-1")
		return
	if photos >= 1 and photos < maxi and t - derniere > 4 and absf(rad_to_deg(p.beta)) > 12:
		photos += 1; derniere = t
		print("  dérive %.0f° à %.0f km/h, %d m" % [rad_to_deg(p.beta), p.v * 3.6, p.s])
		_photo("rallye-%d" % photos)
		if photos >= maxi: get_tree().create_timer(0.5).timeout.connect(func(): get_tree().quit())

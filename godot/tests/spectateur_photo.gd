## Le spectateur, sans réseau : une course de huit voitures toutes menées par l'IA, regardée comme
## un spectateur de table (le test fait avancer la course, que l'écran d'un spectateur ne simule pas).
## Une photo par vue : circuit complet (avec les chronos en portrait), suivi, duel, caméras fixes,
## puis le Réalisateur, le classement touché, et le menu des vues ouvert.
##
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 390x844 tests/spectateur_photo.tscn -- <dossier>
extends Node

var dossier := "user://"
var jeu
var course: Course
var pret := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size(): dossier = args[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	var R: Dictionary = App.reglages
	R.mode = "race"
	R.circuit = OS.get_environment("GRIP_CIRCUIT") if OS.get_environment("GRIP_CIRCUIT") != "" else "monza"
	R.voiture = "porsche991gt3r"
	R.adversaires = 7
	R.tours = 3
	R.nuit = false
	R.natif = false
	R.difficulte = "normal"
	await get_tree().create_timer(0.5).timeout
	App.aller("course")
	await get_tree().create_timer(2.0).timeout
	jeu = App.ecran
	course = jeu.course
	course.player.isPlayer = false        # plus de joueur : l'IA mène toutes les voitures
	course.spectator = true
	jeu.hud.queue_redraw()
	jeu.spectateur.visible = true
	jeu.spectateur.commence(course)
	Engine.time_scale = 3.0
	pret = true
	var S: Spectateur = jeu.spectateur
	await _attends(40.0)
	S.mode = "full"
	await _photo("1-complet")
	S.basculeChronos()
	await _photo("2-complet-classement")
	S.basculeChronos()
	S.choisit(course.cars.find(course.standings()[2]))
	await _photo("3-suivi")
	S.mode = "duel"
	await _photo("4-duel")
	S.mode = "fixed"
	S.pas(1)
	await _photo("5-fixe")
	S.mode = "follow"
	S.basculeChronos()
	await _photo("6-suivi-chronos")
	S.basculeChronos()
	S.mode = "auto"
	S.menuOuvert = true
	await _photo("7-menu")
	S.menuOuvert = false
	await _touchers(S)
	print("fini")
	get_tree().quit()


func _physics_process(_dt: float) -> void:
	if pret and course.state != "finished": course.step(0.0)


func _attends(s: float) -> void:
	var fin := course.time + s
	while course.time < fin: await get_tree().process_frame


func _photo(nom: String) -> void:
	await _attends(1.5)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(dossier.path_join(nom + ".png"))
	print("photo ", nom, " : ", jeu.spectateur.vue, " ", course.cars[jeu.spectateur.index].nom)


## Les touchers, comme au doigt : un repère du circuit complet, une ligne du classement, le menu des
## vues, la flèche. Chaque vérification s'imprime « ok » ou « ÉCHEC ».
func _touchers(S: Spectateur) -> void:
	S.mode = "full"
	S.chronosCompacts = true
	await _attends(1.0)
	var cible := course.standings()[3]
	await _tape(S._surEcran(cible) * S._k)
	_verifie("repère touché → suivi de ce pilote", S.mode == "follow" and course.cars[S.index] == cible)
	await _attends(0.6)
	var r: Rect2 = S.M.lignes[1]
	var attendu: int = S._texte.lignes[1].i
	await _tape(r.get_center() * S._k)
	_verifie("ligne du classement touchée", S.index == attendu)
	await _tape((S.M.vue as Rect2).get_center() * S._k)
	_verifie("menu des vues ouvert", S.menuOuvert)
	await _tape((S.M.menu[4] as Rect2).get_center() * S._k)
	_verifie("duel choisi dans le menu", S.mode == "duel" and not S.menuOuvert)
	var avant := S.index
	await _tape((S.M.suiv as Rect2).get_center() * S._k)
	_verifie("flèche : pilote suivant", S.index == (avant + 1) % course.cars.size())
	await _tape((S.M.chronos as Rect2).get_center() * S._k)
	_verifie("CHRONOS ouvre le chronométrage", S._montreChronos())
	await _photo("8-apres-touchers")


## `p` : en pixels du jeu (la fenêtre étirée en 720 de base) ; l'événement veut ceux de la fenêtre.
func _tape(pJeu: Vector2) -> void:
	var p := get_tree().root.get_final_transform() * pJeu
	for appui in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = appui
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().process_frame


func _verifie(quoi: String, ok: bool) -> void:
	print(("ok      " if ok else "ÉCHEC   ") + quoi)

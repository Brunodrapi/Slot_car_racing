## La mémoire au fil des courses, comme un championnat : une course sur un circuit, retour au menu,
## la suivante sur un autre. Après chaque retour, ce que le moteur garde : si ça monte de course en
## course, quelque chose n'est pas rendu (un téléphone finit par recharger la page).
##
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/memoire_courses.tscn
extends Node

const CIRCUITS := ["monza", "spa", "bathurst", "monaco", "suzuka", "monza", "spa", "bathurst", "monaco", "suzuka"]


func _ready() -> void:
	var R: Dictionary = App.reglages
	R.mode = "race"; R.voiture = "porsche991gt3r"; R.adversaires = 11; R.tours = 3; R.nuit = false; R.difficulte = "normal"
	await get_tree().create_timer(0.5).timeout
	_mesure("départ")
	for i in CIRCUITS.size():
		R.circuit = CIRCUITS[i]
		App.aller("course")
		await get_tree().create_timer(6.0).timeout
		App.aller("accueil")
		for k in 3: await get_tree().process_frame
		await get_tree().create_timer(1.0).timeout
		_mesure("%d %s" % [i + 1, R.circuit])
	get_tree().quit()


func _mesure(quoi: String) -> void:
	var Mo := 1024.0 * 1024.0
	print("%-14s statique %6.1f Mo · textures %6.1f Mo · vidéo %6.1f Mo · objets %6d · nœuds %5d · ressources %5d" % [quoi,
		Performance.get_monitor(Performance.MEMORY_STATIC) / Mo, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / Mo,
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / Mo, Performance.get_monitor(Performance.OBJECT_COUNT),
		Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)])

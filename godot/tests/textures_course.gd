## Les textures d'une course, une par une (RenderingServer.texture_debug_usage) : laquelle pèse quoi
## dans la carte graphique. Huit voitures, dégâts, Red Bull Ring.
##
##   xvfb-run -a godot --path godot --resolution 1170x2532 tests/textures_course.tscn
extends Node


func _ready() -> void:
	var R: Dictionary = App.reglages
	R.mode = "race"; R.circuit = OS.get_environment("GRIP_CIRCUIT") if OS.get_environment("GRIP_CIRCUIT") != "" else "redbullring"
	R.voiture = "porsche991gt3r"; R.adversaires = 7; R.tours = 3; R.nuit = false; R.degats = true
	await get_tree().create_timer(0.5).timeout
	_liste("menu")
	# le parcours d'un joueur en ligne : le salon (ses vignettes, ses circuits), la course, le salon
	if OS.get_environment("GRIP_SALON") == "1":
		App.aller("salon")
		await get_tree().create_timer(3.0).timeout
		_liste("salon")
		App.aller("course")
		await get_tree().create_timer(8.0).timeout
		_liste("course")
		App.aller("salon")
		await get_tree().create_timer(3.0).timeout
		_liste("salon, au retour")
		get_tree().quit()
		return
	App.aller("course")
	await get_tree().create_timer(8.0).timeout
	_liste("course")
	get_tree().quit()


func _liste(quoi: String) -> void:
	var vues := {}                       # RID -> [octets, étiquette]
	var groupes := {}
	var ajoute := func(cle: String, rid: RID, octets: int) -> void:
		if not rid.is_valid() or vues.has(rid): return
		vues[rid] = true
		if not groupes.has(cle): groupes[cle] = [0, 0]
		groupes[cle][0] += 1; groupes[cle][1] += octets
	var pile: Array[Node] = [get_tree().root]
	while pile.size():
		var n: Node = pile.pop_back()
		pile.append_array(n.get_children(true))
		if n is SubViewport:
			var sv := n as SubViewport
			ajoute.call("sous-viewport %s (%dx%d)" % [sv.get_parent().get_class(), sv.size.x, sv.size.y], sv.get_viewport_rid(), sv.size.x * sv.size.y * 4)
		for prop in ["texture", "normal_map"]:
			if prop in n:
				var t = n.get(prop)
				if t is Texture2D:
					var chemin := String(t.resource_path)
					var cle := chemin.get_base_dir() if chemin != "" else "%s %s" % [n.get_class(), t.get_class()]
					ajoute.call(cle, t.get_rid(), t.get_width() * t.get_height() * 4)
	for k in Style._textures:
		var t = Style._textures[k]
		if t is Texture2D: ajoute.call("cache Style : " + String(k).get_base_dir(), t.get_rid(), t.get_width() * t.get_height() * 4)
	for id in Paddock._infos:
		var t = Paddock._infos[id].get("image")
		if t is Texture2D: ajoute.call("cache Paddock : circuits", t.get_rid(), t.get_width() * t.get_height() * 4)
	if Mecanos.planche: ajoute.call("Mecanos.planche", Mecanos.planche.get_rid(), Mecanos.planche.get_width() * Mecanos.planche.get_height() * 4)
	var total := 0
	for k in groupes: total += groupes[k][1]
	print("== %s : %.1f Mo repérés ; textures %.1f Mo, vidéo %.1f Mo (moteur)" % [quoi, total / 1048576.0,
		Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	var g := groupes.keys()
	g.sort_custom(func(x, y): return groupes[x][1] > groupes[y][1])
	for k in g.slice(0, 16): print("   %6.1f Mo  %3d × %s" % [groupes[k][1] / 1048576.0, groupes[k][0], k])

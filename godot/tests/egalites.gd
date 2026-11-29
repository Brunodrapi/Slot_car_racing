## Le départage des égalités d'un championnat (ChampTel.classement) : le même ordre, d'où qu'on le regarde.
##   godot --headless --path godot tests/egalites.tscn
extends Node


func _ready() -> void:
	var ok := true
	var cas := [
		["plus de victoires", { a = { nom = "A", total = 43.0 }, b = { nom = "B", total = 43.0 } }, { a = [2, 2], b = [1, 3] }, ["b", "a"]],
		["mêmes places, devant à la dernière", { a = { nom = "A", total = 43.0 }, b = { nom = "B", total = 43.0 } }, { a = [1, 2], b = [2, 1] }, ["b", "a"]],
		["sans places (table du jeu web)", { zz = { nom = "Z", total = 10.0 }, aa = { nom = "A", total = 10.0 } }, {}, ["aa", "zz"]],
		["les points d'abord", { a = { nom = "A", total = 30.0 }, b = { nom = "B", total = 43.0 } }, { a = [1, 1], b = [3, 3] }, ["b", "a"]],
	]
	for c in cas:
		var prog := { manches = [{ phase = "course" }], index = 0, points = c[1], places = c[2] }
		for moi in c[1].keys() + [""]:
			var ordre := ChampTel.classement(prog, moi).map(func(l): return String(l.cle))
			var bon: bool = ordre == c[3]
			ok = ok and bon
			print("%s, vu de « %s » : %s %s" % [c[0], moi, str(ordre), "ok" if bon else "FAUX"])
	print("TOUT BON" if ok else "ÉCHEC")
	get_tree().quit()

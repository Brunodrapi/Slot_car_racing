## La tablette qu'on tourne : debout, l'écran du téléphone ; couché, celui de l'ordinateur ; remis debout, de
## nouveau celui du téléphone (avant, on restait sur celui de l'ordinateur). Un téléphone, lui, reste debout
## (GRIP_TELEPHONE=1, tests/debout.tscn).
##   GRIP_TACTILE=1 GRIP_CSS=390 xvfb-run -a godot --path godot --resolution 390x844 tests/rotation.tscn
extends Node


func _ready() -> void:
	App.reglages.nomChoisi = true
	await get_tree().create_timer(0.5).timeout
	var ok := true
	for e in [["paddock", { mode = "race" }], ["salon", {}], ["accueil", {}]]:
		App.aller(e[0], e[1])
		var vus := []
		for taille in [Vector2i(390, 844), Vector2i(844, 390), Vector2i(390, 844)]:
			get_tree().root.size = taille
			for i in 20: await get_tree().process_frame
			await get_tree().create_timer(0.3).timeout
			vus.append("%s %s" % [App.ecran.get_script().resource_path.get_file().get_basename(), "debout" if Tel.actif() else "couché"])
		var tel: bool = vus[0].contains("debout") and vus[1].contains("couché") and vus[2].contains("debout")
		var change: bool = e[0] == "accueil" or (vus[0].split(" ")[0] != vus[1].split(" ")[0] and vus[2].split(" ")[0] == vus[0].split(" ")[0])
		ok = ok and tel and change
		print("%s : %s  %s" % [e[0], " → ".join(vus), "ok" if tel and change else "FAUX"])
	print("TOUT BON" if ok else "ÉCHEC")
	get_tree().quit()

extends SceneTree
## Les virages d'une spéciale, tels que les notes et les flèches peintes les voient (Rallye.virages),
## et la route (centre, courbure, ligne idéale) pour les regarder de près : GRIP_CIRCUIT=<id>, sortie JSON
## sur la sortie standard.

func _init() -> void:
	quit.call_deferred()
	Catalogue.charge()
	var piste := Piste.charge("res://donnees/circuits/" + OS.get_environment("GRIP_CIRCUIT"))
	var v: Array = Rallye.virages(piste)
	for c in v: c.glyphe = Rallye.glyphe(c)
	var xs := []
	var ys := []
	var rx := []
	var ry := []
	for i in piste.n:
		var p := piste.pos(i * piste.ds, 0.0)
		xs.append(snappedf(p.x, 0.1)); ys.append(snappedf(p.y, 0.1))
	print(JSON.stringify({ ds = piste.ds, n = piste.n, k = Array(piste.k), lk = Array(piste.lineK["racing"]), x = xs, y = ys, virages = v }))

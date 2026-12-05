## Courses entières à Stand de frites avec les zones de freinage éditées :
## repère toute voiture IA quasi arrêtée hors des stands, et toute voiture qui ne finit pas.
extends SceneTree

const CIRCUIT := "spa"
const DIFFS := ["easy", "medium", "hard"]
const GRAINES := [1, 2, 3, 4]

func _init() -> void:
	var piste := Piste.charge("res://donnees/circuits/" + CIRCUIT)
	var zones: Array = []
	var meta = JSON.parse_string(FileAccess.get_file_as_string("res://donnees/circuits/" + CIRCUIT + ".json"))
	zones = meta.get("freinagesIA", [])
	print("zones : ", zones.size(), " ; longueur ", snappedf(piste.length, 0.1), " m")
	var echecs := 0
	for diff in DIFFS:
		for g in GRAINES:
			echecs += _course(piste, zones, diff, g)
	print("BILAN : ", "aucun arrêt, toutes les voitures finissent" if echecs == 0 else str(echecs) + " problème(s)")
	quit(1 if echecs else 0)


func _zoneDe(zones: Array, s: float, L: float) -> String:
	for z in zones:
		if z.get("desactive", false): continue
		if ZonesFreinage.contient(s, z.debut, z.fin, L): return "zone %d–%d à %d km/h" % [z.debut, z.fin, z.vitesse]
	return "hors zone éditée"


func _course(piste: Piste, zones: Array, diff: String, graine: int) -> int:
	var h := Hasard.new(graine)
	var course := Course.new(piste, {
		modele = Catalogue.modele("porsche991gt3r"), difficulte = Catalogue.difficulte(diff), mode = "race", laps = 3,
		nCars = 10, modeleDe = func(id, _i): return Catalogue.modele(id) }, h)
	course.player.isPlayer = false   # le joueur aussi conduit par l'IA
	var dt: float = course.dt
	var lent := {}       # voiture -> secondes sous 1 m/s
	var vus := {}        # voiture -> premier arrêt signalé
	var mins := {}       # zone -> vitesse min vue
	var t := 0.0
	var pb := 0
	while course.state != "finished" and t < 900:
		course.step(0.0)
		if course.state == "countdown": continue
		t += dt
		for c in course.cars:
			if c.finished or c.abandon or c.inPit or c.pitState != "": lent.erase(c); continue
			if c.v < 1.0:
				lent[c] = lent.get(c, 0.0) + dt
				if lent[c] > 2.0 and not vus.has(c):
					vus[c] = true
					pb += 1
					print("  ARRÊT  %s/%d  n°%d %s  tour %d  s=%.0f m  (%s)  t=%.1f s  moteur coupé %s" % [diff, graine, c.numero, c.nom, c.lap, c.s, _zoneDe(zones, c.s, piste.length), t, c.engineStopped])
			else:
				lent.erase(c)
			var zn := _zoneDe(zones, c.s, piste.length)
			if zn != "hors zone éditée": mins[zn] = minf(mins.get(zn, INF), c.v * 3.6)
	var finis := course.cars.filter(func(c): return c.finished).size()
	if finis < course.cars.size():
		pb += 1
		for c in course.cars:
			if not c.finished: print("  NON FINIE  %s/%d  n°%d %s  tour %d  s=%.0f m  abandon %s" % [diff, graine, c.numero, c.nom, c.lap, c.s, c.abandon])
	var vainqueur = course.results[0] if course.results.size() else null
	print("%-6s graine %d : %d/%d à l'arrivée, état %s, %.1f s%s" % [diff, graine, finis, course.cars.size(), course.state, t,
		"" if vainqueur == null else ", vainqueur n°%d en %.1f s" % [vainqueur.car.numero, vainqueur.temps]])
	if graine == GRAINES[0]:
		var noms := mins.keys(); noms.sort()
		for zn in noms: print("      plus basse vitesse vue  %s : %.0f km/h" % [zn, mins[zn]])
	return pb

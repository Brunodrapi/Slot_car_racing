## Départs séparés. Chaque IA parcourt un profil de vitesse calculé sur les virages et
## les surfaces de l'étape, avec freinage en amont et accélération entre les virages.
extends RefCounted

var rallye: Dictionary
var etape := 0
var classe := []
var termine := false

func _init(r: Dictionary, joueur: String, voiture: String) -> void:
	rallye = r
	classe.append({nom = joueur, voiture = voiture, joueur = true, total = 0.0, temps = 0.0, abandon = false})
	var autos := Catalogue.voituresDe("rally")
	autos.shuffle()
	var noms := ["M. Laurent", "A. Rossi", "S. Lind", "K. Evans", "J. Costa"]
	for i in noms.size():
		classe.append({nom = noms[i], voiture = autos[i].id, joueur = false, total = 0.0,
			temps = 0.0, abandon = false, allure = 0.75 + 0.045 * i})

func depart() -> void:
	App.reglages.speciale = rallye.speciales[etape].id
	App.reglages.mode = "rally"
	App.sauve()
	App.aller("course")

func arrivee(course: Course) -> void:
	var p := course.player
	for ligne in classe:
		if ligne.joueur:
			ligne.abandon = p.abandon or p.lapTimes.is_empty()
			ligne.temps = 0.0 if ligne.abandon else p.lapTimes[-1]
			if ligne.abandon: termine = true
		else:
			ligne.temps = _chrono(course.track, Catalogue.modele(ligne.voiture), ligne.allure)
		ligne.total += ligne.temps
	classe.sort_custom(func(a, b):
		if a.abandon != b.abandon: return not a.abandon
		return a.total < b.total)
	etape += 1
	termine = termine or etape >= rallye.speciales.size()

func _chrono(t: Piste, m: Voiture.Modele, allure: float) -> float:
	var n := maxi(1, ceili((t.arrivee - t.depart) / 12.0))
	var pas := (t.arrivee - t.depart) / n
	var vitesses := PackedFloat64Array()
	vitesses.resize(n + 1)
	for i in range(n, -1, -1):
		var s := t.depart + pas * i
		var sol := t.adherenceAt(s) * Rallye.GRIP
		var vmax := minf(m.vmax, sqrt(m.grip * sol / maxf(0.0001, absf(t.lineCurv(s, 0))))) * allure
		if i < n: vmax = minf(vmax, sqrt(vitesses[i+1] ** 2 + 2.0 * m.brake * sol * pas))
		vitesses[i] = vmax
	var v := 0.0
	var temps := 0.0
	for i in n:
		var accel := m.accel * m.driveFactor(v) * maxf(0.05, 1.0 - (v / m.vmax) ** 2.5)
		var sol := t.adherenceAt(t.depart + i * pas) * Rallye.GRIP
		var suivant := minf(vitesses[i+1], sqrt(v*v + 2.0 * minf(accel, m.grip * sol) * pas))
		temps += 2.0 * pas / maxf(0.1, v + suivant)
		v = suivant
	return temps

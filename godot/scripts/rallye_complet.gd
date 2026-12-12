## Départs séparés. Chaque IA parcourt un profil de vitesse calculé sur les virages et
## les surfaces de l'étape, avec freinage en amont et accélération entre les virages.
extends RefCounted

var rallye: Dictionary
var etape := 0
var classe := []
var termine := false

# L'ASSISTANCE ENTRE LES SPÉCIALES (Bruno : « dans les rallyes complets, entre les spéciales, il faut pouvoir
# réparer la voiture. Cette réparation va coûter du temps en fonction d'un niveau de réparation, sur le temps
# total ») : la tôle de la voiture du joueur passe d'une spéciale à l'autre (`enfoncement`, ses huit zones,
# comme Voiture.enfoncement), et entre deux spéciales on choisit d'en réparer rien, la moitié ou tout. Le
# temps des mécaniciens s'ajoute au total : REPARATION_BASE pour ouvrir le capot, plus REPARATION_PLEINE pour
# une épave remise à neuf, à proportion de ce qu'on répare (35 % de dégâts réparés en entier : 33 s).
const REPARATIONS := [0.0, 0.5, 1.0]       # la part des dégâts réparée : aucune, partielle, complète
const REPARATION_BASE := 5.0
const REPARATION_PLEINE := 80.0
var enfoncement := PackedFloat32Array()    # la tôle du joueur à l'arrivée de la dernière spéciale (vide : neuve)
var reparation := 0                        # le niveau choisi pour la prochaine assistance
var table := false                         # le rallye en ligne (RallyeTable) : le classement vient de la table

func _init(r: Dictionary, joueur: String, voiture: String, ia := true) -> void:
	rallye = r
	if not ia: return
	classe.append({nom = joueur, voiture = voiture, joueur = true, total = 0.0, temps = 0.0, abandon = false})
	var autos := Catalogue.voituresDe("rally")
	autos.shuffle()
	var noms := ["M. Laurent", "A. Rossi", "S. Lind", "K. Evans", "J. Costa"]
	for i in noms.size():
		classe.append({nom = noms[i], voiture = autos[i].id, joueur = false, total = 0.0,
			temps = 0.0, abandon = false, allure = 0.75 + 0.045 * i})

## Les dégâts de la voiture du joueur, de 0 (neuve) à 1 (l'épave) : sa zone la plus enfoncée.
func etat() -> float:
	var m := 0.0
	for z in enfoncement: m = maxf(m, z)
	return clampf(m / Voiture.ENFONCE_max, 0.0, 1.0)


## Ce que coûte le niveau de réparation `n` (s), et les dégâts qui resteront après.
func cout(n: int) -> float:
	var part: float = REPARATIONS[n]
	if part <= 0.0 or etat() <= 0.0: return 0.0
	return REPARATION_BASE + REPARATION_PLEINE * etat() * part


func resteApres(n: int) -> float:
	return etat() * (1.0 - float(REPARATIONS[n]))


## La place qu'aurait le joueur au classement, son total augmenté de l'assistance `n`.
func placeApres(n: int) -> int:
	var moi: Dictionary = {}
	for l in classe:
		if l.joueur: moi = l
	if moi.is_empty() or moi.abandon: return 0
	var t := float(moi.total) + cout(n)
	var place := 1
	for l in classe:
		if not l.joueur and not l.abandon and float(l.total) < t: place += 1
	return place


## L'assistance faite : son temps au total du joueur, la tôle réparée d'autant (chaque zone).
func _assistance() -> void:
	var c := cout(reparation)
	if c > 0.0:
		var part: float = REPARATIONS[reparation]
		for i in enfoncement.size(): enfoncement[i] *= 1.0 - part
		for l in classe:
			if l.joueur:
				l.total += c
				l.assistance = float(l.get("assistance", 0.0)) + c
		classe.sort_custom(_avant)
	reparation = 0


## La voiture du joueur au départ d'une spéciale : la tôle qu'elle avait en finissant la précédente.
func poseTole(car: Voiture) -> void:
	if car.degats.is_empty() or enfoncement.size() != Voiture.ENFONCE_zones: return
	car.enfoncement = enfoncement.duplicate()
	var m := 0.0
	for z in car.enfoncement: m = maxf(m, z)
	car.damage = clampf(m / Voiture.ENFONCE_max, 0.0, 1.0)


## LE RALLYE EN LIGNE, vu de cet écran après une spéciale : le classement aux temps cumulés de la table
## (RallyeTable.attribue), la tôle de sa voiture (App.toleRallye) pour l'assistance.
func depuisTable(p: Dictionary, r: Dictionary, moi: String) -> void:
	table = true
	var sp := (p.get("manches", []) as Array).map(func(m): return { id = String(m.circuit) })
	var nom := RallyeTable.nom(r)
	rallye = { id = String(r.get("id", "")), nom = nom, nom_en = nom, speciales = sp }
	etape = int(p.get("faites", 0))
	termine = etape >= sp.size()
	classe = RallyeTable.classe(p, moi)
	var assiste: bool = bool(r.get("assistance", true)) and bool(r.get("degats", true))
	enfoncement = App.toleRallye.duplicate() if assiste else PackedFloat32Array()
	reparation = 0


func depart() -> void:
	# en ligne : l'assistance choisie va au chrono de la spéciale suivante (Voiture.penaliteDepart), puis
	# retour à la table, où l'hôte donnera le départ
	if table:
		App.penaliteRallye = cout(reparation) if not termine else 0.0
		# (sans assistance, la tôle repart telle quelle : App.toleRallye, gardée par App.finSession)
		if not termine and enfoncement.size():
			var part: float = REPARATIONS[reparation]
			for i in enfoncement.size(): enfoncement[i] *= 1.0 - part
			App.toleRallye = enfoncement.duplicate()
		App.sessionSuivante()
		return
	if etape > 0: _assistance()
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
			enfoncement = p.enfoncement.duplicate() if not p.degats.is_empty() else PackedFloat32Array()
		else:
			ligne.temps = _chrono(course.track, Catalogue.modele(ligne.voiture), ligne.allure)
		ligne.total += ligne.temps
	classe.sort_custom(_avant)
	reparation = 0
	etape += 1
	termine = termine or etape >= rallye.speciales.size()

static func _avant(a: Dictionary, b: Dictionary) -> bool:
	if a.abandon != b.abandon: return not a.abandon
	return a.total < b.total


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

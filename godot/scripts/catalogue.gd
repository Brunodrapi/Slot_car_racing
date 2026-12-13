## Le catalogue du jeu web (godot/donnees/catalogue.json et .bin) : catégories, voitures et leurs
## nombres, livrées, pilotes de l'IA, difficultés, circuits.
class_name Catalogue
extends RefCounted

static var donnees: Dictionary
static var _modeles := {}       # id -> Voiture.Modele
static var rallyes := {}
static var _dessins: Dictionary


static func charge() -> void:
	if not donnees.is_empty(): return
	donnees = JSON.parse_string(FileAccess.get_file_as_string("res://donnees/catalogue.json"))
	var nombres := FileAccess.get_file_as_bytes("res://donnees/catalogue.bin").to_float64_array()
	var champs: Array = donnees.champsNombres
	var voitures: Array = donnees.voitures
	for i in voitures.size():
		var v: Dictionary = voitures[i]
		var d := { id = v.id, nom = v.nom, cat = v.cat }
		for j in champs.size():
			d[champs[j]] = nombres[i * champs.size() + j]
		_modeles[v.id] = Voiture.Modele.depuis(d)
	_dessins = JSON.parse_string(FileAccess.get_file_as_string("res://donnees/dessins.json"))

	var profils: Array = JSON.parse_string(FileAccess.get_file_as_string("res://donnees/rallye-voitures.json"))
	for v in profils:
		v.merge({cat = "rally", df = 0.0007, slide = 0.6, laneK = 6, rearBias = 1, zoom = 1.15, livrees = [{}]})
		rallyes[v.id] = v
		_modeles[v.id] = Voiture.Modele.depuis(v)
		# Proportions illustrées et centres des ailes, indépendants du châssis physique.
		var largeur := float(v.length) / float(v.dessin.ratio)
		var avant := []
		var arriere := []
		var feux := {avant = [], arriere = [], freinSeul = false}
		for cote in [-1, 1]:
			var y := largeur * 0.34 * float(cote)
			avant.append(_roueRallye(v.length, largeur, v.dessin.avant, cote))
			arriere.append(_roueRallye(v.length, largeur, v.dessin.arriere, cote))
			feux.avant.append({x = v.length * 0.43, y = y, angle = 0.4 * cote, verre = []})
			feux.arriere.append({x = -v.length * 0.46, y = y})
		_dessins.dessins[v.id + "/0"] = {
			w = v.length, h = largeur, dessus = false, avant = avant, arriere = arriere,
			feux = feux, vignette = v.id + "-0.png"
		}


# La bande extérieure dépasse de 2 % de la largeur à roues droites.
static func _roueRallye(longueur: float, largeur: float, centre: float, cote: int) -> Dictionary:
	return {
		x = (centre - 0.5) * longueur, y = cote * largeur * 0.46,
		longueur = longueur * 0.145, largeur = largeur * 0.12
	}


static func rallyeChoisi(reglages: Dictionary) -> String:
	charge()
	var id := String(reglages.get("voitureRallye", ""))
	return id if rallyes.has(id) else String(rallyes.keys()[0])


static func modele(id: String) -> Voiture.Modele:
	charge()
	return _modeles.get(id)


static func voiture(id: String) -> Dictionary:
	charge()
	if rallyes.has(id): return rallyes[id]
	for v in donnees.voitures:
		if v.id == id: return v
	return {}


## Les catégories des voitures de rallye (leur `categorie` dans rallye-voitures.json), dans l'ordre où le garage
## les montre : les historiques (groupes 2 et 4, 1960–1981), le groupe B (1982–1986), le groupe A et les World
## Rally Cars (1987–2016), les hors-série (le raid, les prototypes, les inédites). Leurs noms : Textes,
## « rallyCat_<id> » et « rallyCat_<id>_sous ».
const CATEGORIES_RALLYE := ["historique", "groupeB", "groupeA", "horsSerie"]


static func voituresDe(cat: String) -> Array:
	charge()
	if cat == "rally":
		# (rangées par catégorie, puis par année — leur `annee` —, puis dans l'ordre du fichier)
		var v: Array = rallyes.values()
		var rang := {}
		for i in v.size(): rang[v[i].id] = CATEGORIES_RALLYE.find(String(v[i].get("categorie", "horsSerie"))) * 10000000 + int(v[i].get("annee", 0)) * 1000 + i
		v.sort_custom(func(a, b): return rang[a.id] < rang[b.id])
		return v
	return donnees.voitures.filter(func(v): return v.cat == cat)


static func categories() -> Array:
	charge()
	return donnees.categories


static func circuits() -> Array:
	charge()
	return donnees.circuits


static func difficulte(id: String) -> Dictionary:
	charge()
	return donnees.difficultes.get(id, donnees.difficultes.medium)


## Le dessin d'une livrée (livreeDe : l'indice tourne sur la liste).
static func dessin(id: String, livree: int) -> Dictionary:
	charge()
	var v := voiture(id)
	var n: int = maxi(1, (v.livrees as Array).size()) if not v.is_empty() else 1
	var li := ((livree % n) + n) % n
	var d: Dictionary = _dessins.dessins.get("%s/%d" % [id, li], {})
	d = d.duplicate()
	d.id = id; d.livree = li
	d.ombre_ = _dessins.ombre; d.ombreAlpha = _dessins.ombreAlpha; d.feuStop = _dessins.get("feuStop", {})
	return d


## makeRoster (js/race.js) : les pilotes de l'IA, tirés au sort.
static func roster(count: int, liveryJoueur: int, cat: String, h: Hasard) -> Array:
	charge()
	var noms: Array = donnees.pilotes.duplicate()
	var livs: Array = []
	for i in (donnees.livreries as Array).size():
		if i != liveryJoueur: livs.append(i)
	for i in range(noms.size() - 1, 0, -1):
		var j := int(floor(h.random() * (i + 1)))
		var t = noms[i]; noms[i] = noms[j]; noms[j] = t
	for i in range(livs.size() - 1, 0, -1):
		var j := int(floor(h.random() * (i + 1)))
		var t = livs[i]; livs[i] = livs[j]; livs[j] = t
	var modeles := voituresDe(cat)
	var out := []
	for i in count:
		var skill := (float(i) / maxi(1, count - 1)) * 0.8 + h.random() * 0.2
		var m: String = modeles[int(floor(h.random() * modeles.size()))].id if modeles.size() else ""
		var lv := int(floor(h.random() * 64))
		out.append({ nom = noms[i % noms.size()], livery = livs[i % livs.size()], skill = skill, modele = m, livree = lv })
	return out

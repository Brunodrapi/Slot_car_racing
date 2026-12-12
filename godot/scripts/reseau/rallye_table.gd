## LE RALLYE EN LIGNE (Bruno : « le multijoueur doit aussi être mis à jour vis-à-vis du rallye : soit
## rallye complet, soit un choix de spéciales dans divers rallyes, un peu comme l'option championnat qu'on a
## actuellement où on peut choisir si on fait la course de jour, de nuit, etc. »).
##
## La table (Net.table.rallye) : { format = "complet" | "choix", id = le rallye (complet), speciales = les
## spéciales choisies (choix), nuit, degats, assistance }. Au départ, l'hôte en tire un programme
## (Net.table.championnat, comme le championnat d'une table de circuits : il passe sur le fil avec la table,
## survit au rechargement avec RepriseTable) : une manche par spéciale, et les temps de chacun.
##
## Une spéciale en ligne : tout le monde part en même temps de la même ligne, sans contact (la formule
## « ghost » de Net), chacun sa pointe aimantée — et chacun seul sur sa route : on ne voit que sa voiture
## (CourseVue.seulSurLaRoute), seuls les temps se partagent. Arrivé, on regarde les autres
## (SpectateurRallye), comme le spectateur de la table. Le classement est aux temps cumulés. Qui n'arrive pas (l'abandon, ou encore en route quand l'hôte clôt la spéciale,
## Course.RALLYE_GRACE après le premier arrivé) prend le temps forfaitaire : celui du plus lent arrivé, plus
## FORFAIT_PLUS — il reste au rallye, loin derrière.
##
## L'assistance (les dégâts en marche, et la case ASSISTANCE de la table) : la tôle de sa voiture suit chacun
## d'une spéciale à l'autre sur son écran (App.toleRallye), il choisit sa réparation entre deux spéciales
## (le classement, EpreuveRallye), et le temps des mécaniciens s'ajoute au chrono de la spéciale suivante
## (Voiture.penaliteDepart) : c'est lui qui passe sur le fil, l'hôte le compte sans rien savoir de plus.
class_name RallyeTable
extends RefCounted

const FORFAIT_PLUS := 30.0


## La table d'un rallye neuve : le premier rallye, complet, de jour, dégâts et assistance.
static func neuve() -> Dictionary:
	var r := Rallye.rallyes()
	return { format = "complet", id = String(r[0].id) if r.size() else "", speciales = [], nuit = false, degats = true, assistance = true }


static func est(t: Dictionary) -> bool:
	return t.get("rallye") is Dictionary and not (t.rallye as Dictionary).is_empty()


## Les spéciales qu'on courra, dans l'ordre.
static func speciales(r: Dictionary) -> Array:
	if String(r.get("format", "complet")) == "complet":
		for x in Rallye.rallyes():
			if x.id == r.get("id", ""): return (x.speciales as Array).map(func(s): return String(s.id))
		return []
	return (r.get("speciales", []) as Array).filter(func(id): return not Rallye.infoSpeciale(String(id)).is_empty())


## Le nom de l'épreuve : le rallye, ou « SPÉCIALES AU CHOIX ».
static func nom(r: Dictionary) -> String:
	if String(r.get("format", "complet")) == "complet":
		for x in Rallye.rallyes():
			if x.id == r.get("id", ""): return Rallye.nomRallye(x)
	return Textes.t("rallyPick")


static func km(r: Dictionary) -> float:
	var t := 0.0
	for id in speciales(r): t += float(Rallye.infoSpeciale(String(id)).get("km", 0.0))
	return t


## Le programme qu'on court : une manche par spéciale, et ce que chacun y a fait.
static func programme(r: Dictionary, graine: int) -> Dictionary:
	var manches := speciales(r).map(func(id): return { circuit = String(id), phase = "course", duree = 0, tours = 1 })
	return { rallye = true, manches = manches, index = 0, points = {}, pole = [], positions = {}, graine = graine, bareme = "gt",
		temps = {}, etapes = {}, forfaits = {}, noms = {}, voitures = {}, nuit = bool(r.get("nuit", false)) }


static func du(p: Dictionary) -> bool:
	return bool(p.get("rallye", false))


## La spéciale finie : son temps à chacun (ou le forfait), ajouté à son total.
static func attribue(p: Dictionary, course) -> Dictionary:          # course : la Course finie (ou sa copie, aux essais)
	var r := p.duplicate(true)
	var faits := {}
	var lent := -1.0
	for car in course.cars:
		if car.human < 0 or course.humans == null: continue
		var pid := String(course.humans[car.human].get("pid", car.human))
		var t := float(car.lapTimes[-1]) if car.finished and not car.abandon and car.lapTimes.size() else -1.0
		faits[pid] = t
		lent = maxf(lent, t)
		r.noms[pid] = car.nom
		r.voitures[pid] = car.cls.id
	var forfait := lent + FORFAIT_PLUS if lent > 0 else maxf(course.time, 1.0)
	# (un pilote du rallye absent de cette spéciale : le forfait aussi, son total ne doit pas fondre)
	for pid in r.temps:
		if not faits.has(pid): faits[pid] = -1.0
	for pid in faits:
		var hors: bool = faits[pid] < 0
		var t: float = forfait if hors else faits[pid]
		r.temps[pid] = float(r.temps.get(pid, 0.0)) + t
		var e: Array = (r.etapes.get(pid, []) as Array).duplicate()
		e.append(t)
		r.etapes[pid] = e
		var f: Array = (r.forfaits.get(pid, []) as Array).duplicate()
		f.append(hors)
		r.forfaits[pid] = f
	r.faites = int(r.index) + 1
	return r


## Après le classement : la spéciale suivante, ou le rallye fini (gardé, pour son classement).
static func suivant(r: Dictionary) -> Dictionary:
	var n := r.duplicate(true)
	if Championnat.suite(n): n.index = int(n.index) + 1
	else: n.fini = true
	return n


static func fini(p: Dictionary) -> bool:
	return bool(p.get("fini", false))


## Le classement du programme, pour l'écran (EpreuveRallye.classe) : le plus petit total d'abord.
static func classe(p: Dictionary, moi: String) -> Array:
	var l := []
	for pid in p.get("temps", {}):
		var e: Array = p.etapes.get(pid, [])
		var f: Array = p.forfaits.get(pid, [])
		l.append({ pid = pid, nom = String(p.noms.get(pid, "?")), voiture = String(p.voitures.get(pid, "")), joueur = pid == moi,
			total = float(p.temps[pid]), temps = float(e[-1]) if e.size() else 0.0, forfait = bool(f[-1]) if f.size() else false, abandon = false })
	l.sort_custom(func(a, b): return a.total < b.total if a.total != b.total else a.nom < b.nom)
	return l

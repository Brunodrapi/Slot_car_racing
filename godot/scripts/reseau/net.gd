## Courir ensemble : `js/net.js`, ligne pour ligne.
##
## Tout repose sur le tableau des présences de la salle (SalleRTC, ou la salle Steam) : chaque
## écran publie un objet et voit ceux des autres. Rien n'est gardé nulle part : quitter ferme la
## table.
##
## LA TABLE QUI REVIENT (RepriseTable) : l'écran garde sa table sur l'appareil. Qu'une page recharge
## (un téléphone à court de mémoire, Safari qui relance un onglet), et au lancement suivant l'hôte rouvre
## le même code avec ses réglages et son championnat, l'invité revient avec la même identité et la même
## voiture (`reprend`). Un invité qui ne voit plus l'hôte l'attend et revient seul dès qu'il a rouvert.
## Celui qui revient en pleine course attend la suivante, sa place au championnat gardée.
##
## Les pilotes simulent leur propre voiture ; NetDrive relaie des états horodatés et l'hôte arbitre
## les contacts et les résultats. NetLink mesure l'aller-retour et aligne les horloges.
##
## Trois formules, un salon :
##   race   — tout le monde sur la grille, complétée par l'IA, contacts
##   duel   — les humains et personne d'autre
##   ghost  — le même circuit, chacun son tour, les voitures se traversent
##
## Les noms des champs sont ceux du jeu web, à la lettre : ce sont eux qui passent sur le fil, et un
## joueur Godot s'assoit à la même table qu'un joueur dans le navigateur.
class_name Net
extends RefCounted

const NET_HZ := 30
const NET_CODE := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"   # ni I, ni O, ni 0, ni 1 : ils se lisent à voix haute
const NET_MODES := ["race", "duel", "ghost"]
const NET_SEATS := 8
const NET_STALE := 6000.0
const NET_CHARGE_MAX := 12000.0
const DRIVE_PROTOCOL := 4

var room = null                   # SalleRTC (ou SalleSteam) : presence, peers, message, onPeers, onMessage
var state := "off"                # off | lobby | playing
var code := ""
var pid := Net.netPid()
var creator := false
var error := ""
var busy := false
var mine := { pid = "", name = "", car = null, ready = false }
var table := { timeOfDay = "day", mode = "race", trackId = "monza", laps = 3, difficulty = "medium", cat = "all", go = 0 }
var grid = null                   # gelée au coup d'envoi par l'hôte : [{p, n, m, l}, …], l'hôte d'abord
var roster = null                 # la même liste, les pid seuls
var seat := -1
var peers: Array = []
var completedGo := 0
var goJoue := 0                   # le départ de la course que cet écran court (pump), 0 au salon
var link: NetLink = null
var drive = null                  # NetDrive
var playingAt := 0.0
var presenceFullAt := 0.0
var snapAt := 0.0
var lastSeq := -1
var onPeers: Callable = func() -> void: pass
var onStart: Callable = func(_cfg: Dictionary) -> void: pass
var onHotePerdu: Callable = func() -> void: pass       # l'invité ne voit plus l'hôte : l'écran va au salon
var reprise := {}                 # la reprise en cours : { code, hote, depuis, essais, motif } ; {} sinon
var avis := ""                    # une nouvelle à montrer au salon (« courseEnCours »)
var _repriseN := 0                # change à chaque reprise ou abandon : une boucle d'avant s'arrête
var _repriseSaute := false        # l'invité revenu : une course déjà lancée n'est pas la sienne
var _sansHote := 0.0              # depuis quand l'invité ne voit plus l'hôte
var _veille := 0.0
const REPRISE_MAX := 180.0        # trois minutes pour rouvrir ou retrouver la table
const SANS_HOTE_SALON := 10.0     # l'hôte muet depuis tant de secondes est parti (au salon)
const SANS_HOTE_COURSE := 25.0    # en course, on lui laisse plus de temps (un onglet mis de côté)
var focus: Callable = func(): return null
var viewRadius: Callable = func(): return 110
## Fabrique la salle : SalleRTC pour les tables du jeu web, la salle Steam dans la version Steam.
## La version Steam porte aussi WebRTC : elle ouvre les deux à la fois (SallePont), si bien que ses
## joueurs courent avec leurs amis Steam ET avec le jeu web, à la même table.
var fabriqueSalle: Callable = func():
	if SalleSteam.active(): return SallePont.new() if SalleRTC.available() else SalleSteam.new()
	return SalleRTC.new()


static func netCode() -> String:
	var s := ""
	for i in 4: s += NET_CODE[randi() % NET_CODE.length()]
	return s


## Une identité que l'écran se donne lui-même (comme Math.random().toString(36).slice(2, 10)).
static func netPid() -> String:
	return SalleRTC._hasard(8)


## performance.now()
static func now() -> float:
	return Time.get_ticks_usec() / 1000.0


func available() -> bool:
	return SalleSteam.active() or SalleRTC.available()


func isHost() -> bool:
	return seat == 0 if roster != null else creator


# ---------------------------------------------------------------- la table

## `r` : la table gardée (RepriseTable), pour la rouvrir telle qu'elle était — même code pour l'hôte,
## avec ses réglages et son championnat ; même identité et même voiture pour tous.
func open(nom: String, asHost: bool, code_: String = "", spectator := false, r: Dictionary = {}) -> bool:
	busy = true; error = ""
	room = fabriqueSalle.call()
	code = (String(r.code) if r.size() else Net.netCode()) if asHost else code_.to_upper().strip_edges()
	var valide := RegEx.create_from_string("^[A-Z0-9]{4}$").search(code) != null
	if not asHost and not valide:
		error = "code à quatre lettres"
		leave(false)
	else:
		creator = asHost
		completedGo = 0
		_repriseSaute = r.size() > 0 and not asHost and not spectator
		avis = ""
		# Une nouvelle table part sans départ donné. (Le jeu web garde l'heure du départ de la course
		# précédente quand on quitte la table puis qu'on en rouvre une : la nouvelle partait alors dès
		# qu'un second pilote s'asseyait.)
		if asHost and r.get("table") is Dictionary:
			table = (r.table as Dictionary).duplicate(true)
			# les points de la course finie que l'hôte n'avait pas encore portés au classement
			if r.get("resultats") is Dictionary and not (r.resultats as Dictionary).is_empty():
				table.championnat = App.championnatSuivant(r.resultats, table.get("championnat", {}))
			table.go = 0
		elif asHost:
			table.go = 0
			table.championnat = {}
		mine = { pid = pid, protocol = DRIVE_PROTOCOL, grilleIA = true, programmeCourse = 2, championnatClm = 1, rallyeTable = 1, name = nom if nom != "" else "Pilote", car = null, ready = false,
			spectator = not asHost and spectator }
		room.onPeers(func(_p) -> void: peers = room.peers(); pump())
		var err: String = await room.claim(code, asHost)
		if err != "":
			error = err
			leave(false)
		else:
			state = "lobby"
			link = NetLink.new(self)
			post()
			RepriseTable.garde(self)
	busy = false
	onPeers.call()
	return error == ""


## `oublier` : on quitte la table pour de bon — la table gardée s'efface et une reprise s'arrête. Les
## départs subis (un code refusé, l'hôte perdu) la gardent.
func leave(oublier := true) -> void:
	if oublier:
		_repriseN += 1
		reprise = {}
		_repriseSaute = false
		avis = ""
		RepriseTable.oublie()
	busy = false
	_sansHote = 0.0
	if link: link.close()
	link = null; drive = null
	if room: room.close()
	room = null
	state = "off"
	code = ""
	grid = null
	roster = null
	seat = -1
	peers = []
	creator = false
	onPeers.call()


## À chaque image : la salle, et le battement d'une seconde de NetLink ; la table gardée toutes les
## cinq secondes ; l'invité guette l'hôte.
func poll(delta: float) -> void:
	if room: room.poll(delta)
	if link: link.poll(delta)
	_veille += delta
	if _veille >= 0.5:
		_surveille(_veille)
		_veille = 0.0


var _garde := 0.0

func _surveille(dt: float) -> void:
	if state == "off" or not reprise.is_empty():
		_sansHote = 0.0
		return
	_garde += dt
	if _garde >= 5.0:
		_garde = 0.0
		RepriseTable.garde(self)
	# l'hôte, vu de l'invité : sa liaison fermée, ou plus un mot depuis longtemps
	if creator or not (room is SalleRTC): return
	var perdu: bool = room.error != "" and not room.open
	if not perdu:
		var vu := members().any(func(m): return String(m._label).begins_with("0-"))
		_sansHote = 0.0 if vu else _sansHote + dt
		perdu = _sansHote > (SANS_HOTE_COURSE if state == "playing" else SANS_HOTE_SALON)
	if perdu: _hotePerdu()


## L'invité a perdu l'hôte : il garde sa table, sort de la course, et l'attend.
func _hotePerdu() -> void:
	var r := RepriseTable.etat(self)
	RepriseTable.ecrit(r.duplicate())
	leave(false)
	onHotePerdu.call()
	reprend(r, "hote")


## Rouvrir la table gardée : l'hôte la rouvre sous son code (l'annuaire peut tenir encore l'ancienne
## page une minute : on réessaie), l'invité la rejoint (l'hôte n'est peut-être pas encore revenu : on
## réessaie). Trois minutes, puis on renonce.
func reprend(r: Dictionary, motif := "relance") -> void:
	_repriseN += 1
	var n := _repriseN
	pid = String(r.pid)
	reprise = { code = String(r.code), hote = bool(r.hote), depuis = Net.now(), essais = 0, motif = motif }
	error = ""
	var nom := String(r.get("nom", ""))
	if nom == "": nom = str(App.reglages.nom)
	while n == _repriseN:
		reprise.essais += 1
		RepriseTable.ecrit(r.duplicate())         # la table gardée reste fraîche pendant l'attente
		onPeers.call()
		var ok := await open(nom, bool(r.hote), String(r.code), bool(r.get("spectateur", false)), r)
		if n != _repriseN:
			if ok: leave()                          # abandonnée entre-temps
			return
		if ok:
			reprise = {}
			error = ""
			setMine({ car = r.get("voiture"), ready = bool(r.hote) })
			RepriseTable.garde(self)
			onPeers.call()
			return
		if Net.now() - float(reprise.depuis) > REPRISE_MAX * 1000.0:
			var c := String(r.code)
			leave()
			error = "reprise impossible"
			code = c
			onPeers.call()
			return
		error = ""
		await Engine.get_main_loop().create_timer(3.0).timeout


## Ce que montre le salon pendant une reprise.
func messageReprise() -> String:
	if reprise.is_empty(): return ""
	var cle := "repriseHote" if reprise.hote else ("hotePerdu" if reprise.motif == "hote" else "repriseInvite")
	var reste := maxi(0, int(REPRISE_MAX - (Net.now() - float(reprise.depuis)) / 1000.0))
	return Textes.t(cle, reprise.code) + " " + Textes.t("repriseEssai", [int(reprise.essais), reste / 60, reste % 60])


## Ce que montre le salon d'autre : la course qu'on a manquée.
func messageAvis() -> String:
	return Textes.t("netRaceRunning") if avis == "courseEnCours" else ""


## La table telle que l'hôte la publie, ou null tant qu'on ne l'a pas reçue.
func _tableHote():
	for p in peers:
		var q = p.presence
		if q is Dictionary and q.get("t") is Dictionary: return q.t
	return null


## La présence, envoyée entière — mais pas tout, trente fois par seconde (voir net.js, post).
func post(extra: Dictionary = {}) -> void:
	if not room: return
	var t := Net.now()
	var course := state == "playing" and t - playingAt > 2000
	var complet := not course or t - presenceFullAt >= 900
	if complet: presenceFullAt = t
	var p := mine.duplicate()
	for k in extra: p[k] = extra[k]
	if complet:
		if creator: p.t = table                   # seule la copie de l'hôte compte
		if creator and grid != null: p.gr = grid
	else:
		# On RETIRE les champs figés : `presence()` fusionne, `null` supprime pour de bon.
		p.t = null; p.gr = null; p.report = null; p.name = null; p.car = null; p.ready = null
		p.ch = mine.get("ch")
	if extra.has("report") and extra.report != null: p.report = extra.report
	room.presence(p)


## Tout le monde à la table, l'hôte d'abord, sans les écrans muets.
func members() -> Array:
	var t := SalleRTC.maintenant()
	var out := []
	for p in peers:
		var q: Dictionary = p.presence if p.presence is Dictionary else {}
		if not q.get("pid"): continue
		if not p.isMe and p.updatedAt and t - float(p.updatedAt) > NET_STALE: continue
		out.append({ pid = String(q.pid), name = String(q.get("name", "")) if q.get("name") != null else "",
			car = q.get("car"), ready = bool(q.get("ready", false)) if q.get("ready") != null else false,
			isMe = bool(p.isMe), q = q, _label = String(p.peer) })
	# L'étiquette de l'hôte commence par 0 : le tri le met en tête, sur tous les écrans pareil.
	out.sort_custom(func(a, b): return a._label < b._label)
	for i in out.size():
		if out[i].name == "": out[i].name = Textes.t("driverN") % (i + 1)
	return out


func settings() -> Dictionary:
	if creator: return table
	for p in peers:
		var q = p.presence
		if q is Dictionary and q.get("t") is Dictionary:
			table = q.t
			return table
	return table


func setTable(patch: Dictionary) -> void:
	if not creator: return
	for k in patch: table[k] = patch[k]
	post()
	RepriseTable.garde(self)
	onPeers.call()


func setMine(patch: Dictionary) -> void:
	for k in patch: mine[k] = patch[k]
	post()
	RepriseTable.garde(self)
	onPeers.call()


func grilleCompatible(t: Dictionary) -> bool:
	var supporteIA: bool = t.get("mode") != "race" or int(t.get("aiCount", -1)) < 0 or members().all(func(m): return m.q.get("grilleIA", false))
	var programme: bool = not t.get("championnat", {}).is_empty() or (t.get("mode") in ["race", "duel"] and Championnat.actif(t.get("programme", {}))) \
		or (t.get("mode") == "ghost" and bool(t.get("programme", {}).get("clm", false)))
	# le championnat de contre-la-montre n'est connu que de la version Godot : tous les pilotes doivent l'avoir
	var clm: bool = bool(t.get("championnat", {}).get("clm", false)) or (t.get("mode") == "ghost" and bool(t.get("programme", {}).get("clm", false)))
	# une table de rallye (RallyeTable) : seuls ceux qui ont les rallyes s'y assoient
	var rallye := RallyeTable.est(t)
	return supporteIA and (not programme or members().all(func(m): return int(m.q.get("programmeCourse", 0)) >= 2)) \
		and (not clm or members().all(func(m): return int(m.q.get("championnatClm", 0)) >= 1)) \
		and (not rallye or members().all(func(m): return int(m.q.get("rallyeTable", 0)) >= 1))


func canStart() -> bool:
	var m := members().filter(func(x): return not x.q.get("spectator", false)).slice(0, NET_SEATS)
	var t := settings()
	var cat := String(t.get("cat", "all"))
	var conforme := func(x) -> bool:
		if cat == "" or cat == "all": return true
		var mod: Dictionary = Catalogue.voiture(String(x.car.get("modelId", ""))) if x.car is Dictionary else {}
		return mod.is_empty() or mod.cat == cat
	var pilotes := m.map(func(x): return [x.pid, x.car])
	var programme: Dictionary = t.get("championnat", {})
	# (un rallye fini : le suivant part avec qui est là)
	var memeGrille: bool = programme.is_empty() or RallyeTable.fini(programme) or programme.get("pilotes", pilotes) == pilotes
	var epreuve: bool = not RallyeTable.est(t) or RallyeTable.speciales(t.rallye).size() > 0
	return creator and m.size() >= 2 and memeGrille and epreuve and grilleCompatible(t) and m.all(func(x): return x.ready and x.car is Dictionary \
		and int(x.q.get("protocol", 0)) == DRIVE_PROTOCOL and conforme.call(x))


## L'hôte donne le départ ; tout le monde gèle la même liste, dans le même ordre, à cet instant.
func start() -> void:
	if not canStart(): return
	var options: Dictionary = table.get("programme", {})
	var programme: Dictionary = table.get("championnat", {})
	var go := int(SalleRTC.maintenant())
	var clm: bool = table.mode == "ghost" and bool(options.get("clm", false))
	# le rallye : son programme (une manche par spéciale), neuf au premier départ ou après un rallye fini
	if RallyeTable.est(table):
		if programme.is_empty() or RallyeTable.fini(programme):
			programme = RallyeTable.programme(table.rallye, go % 100000)
			programme.pilotes = members().filter(func(m): return not m.q.get("spectator", false)).slice(0, NET_SEATS).map(func(m): return [m.pid, m.car])
		setTable({ go = go, championnat = programme })
		return
	if programme.is_empty() and ((table.mode in ["race", "duel"] and Championnat.actif(options)) or clm):
		var categorie := Championnat.categorieTable(table, String(mine.car.get("modelId", "")))
		programme = Championnat.programme(options, String(table.trackId), int(table.laps), go % 100000, categorie)
		programme.pilotes = members().filter(func(m): return not m.q.get("spectator", false)).slice(0, NET_SEATS).map(func(m): return [m.pid, m.car])
	setTable({ go = go, championnat = programme })


func hostGrid():
	for p in peers:
		var q = p.presence
		if q is Dictionary and q.get("t") != null and q.get("gr") is Array and (q.gr as Array).size() >= 2:
			return q.gr
	return null


## Le coup d'envoi, et la grille qui va avec : l'hôte seul la compose (voir net.js, pump).
func pump() -> void:
	onPeers.call()
	if state != "lobby": return
	var t := settings()
	var go := int(t.get("go", 0)) if t.get("go") != null else 0
	# l'invité revenu (RepriseTable) : une course déjà partie n'est plus la sienne, il attend la suivante
	if _repriseSaute and not creator and _tableHote() != null:
		_repriseSaute = false
		if go != 0 and go != completedGo:
			completedGo = go
			avis = "courseEnCours"
			onPeers.call()
	if go == 0: avis = ""
	if go == 0 or go == completedGo: return
	avis = ""
	var g = null
	if creator:
		var m := members().filter(func(x): return not x.q.get("spectator", false)).slice(0, NET_SEATS)
		if m.size() < 2: return
		g = m.map(func(x): return { p = x.pid, n = x.name,
			m = String(x.car.get("modelId", "")) if x.car is Dictionary and x.car.get("modelId") != null else null,
			l = int(x.car.get("livree", 0)) if x.car is Dictionary and x.car.get("livree") != null else 0 })
	else:
		g = hostGrid()
		if g == null: return                     # l'invité attend la grille de l'hôte
	var r: Array = (g as Array).map(func(x): return String(x.p))
	var s := r.find(pid)
	if not creator:
		var hote = members().filter(func(m): return m.pid == r[0])
		if hote.is_empty() or int(hote[0].q.get("protocol", 0)) != DRIVE_PROTOCOL:
			error = "Version multijoueur différente : tous les pilotes doivent recharger le jeu."
			return
	if s < 0 and not mine.get("spectator", false): return
	grid = g
	roster = r
	seat = s
	state = "playing"
	goJoue = go
	# Le relais s'éteint ici, et ne se rallume qu'au drapeau (voir net.js).
	if room: room.relayer = false
	lastSeq = -1
	playingAt = Net.now()
	mine.ch = false                            # chacun repart « pas encore prêt » à chaque course
	snapAt = Net.now()
	post()
	var humans := []
	for i in (g as Array).size():
		var x: Dictionary = g[i]
		humans.append({ pid = String(x.p), name = String(x.n) if x.get("n") else Textes.t("driverN") % (i + 1),
			modelId = x.m if x.get("m") != null else null, livree = int(x.get("l", 0)) if x.get("l") != null else 0,
			livery = i, local = x.p == pid })
	var programme: Dictionary = t.get("championnat", {})
	var manche := Championnat.manche(programme)
	# le rallye : sa nuit et ses dégâts à lui (RallyeTable)
	var rallye: Dictionary = t.rallye if RallyeTable.est(t) else {}
	var nuit: bool = bool(rallye.get("nuit", false)) if rallye.size() else t.get("timeOfDay") == "night"
	onStart.call({ mode = t.get("mode", "race"), trackId = manche.get("circuit", t.get("trackId", "monza")),
		laps = manche.get("tours", t.get("laps", 3)), championnat = programme.duplicate(true), rallye = rallye.duplicate(true),
		difficulty = t.get("difficulty", "medium"), timeOfDay = "night" if nuit else "day",
		degats = bool(rallye.get("degats", true)) if rallye.size() else t.get("degats", false) == true, aiCount = int(t.get("aiCount", -1)),
		cat = t.get("cat", "all") if t.get("cat") else "all", go = go, spectator = bool(mine.get("spectator", false)),
		humans = humans })


## Le spectateur aux résultats : l'hôte est-il revenu à la table, ou reparti dans une autre course ?
func suitHote() -> bool:
	if state != "playing" or creator: return false
	var go := int(settings().get("go", 0)) if settings().get("go") != null else 0
	return go == 0 or (goJoue != 0 and go != goJoue)


## Retour au salon après le drapeau, la table reste ouverte.
func backToLobby() -> void:
	if state != "playing": return
	# la course qu'on vient de courir, et elle seule : si l'hôte en a déjà lancé une autre (on était encore
	# aux résultats), elle n'est pas « déjà courue » — on le dit, et on reprend à la suivante (avant, l'écran
	# la marquait finie et restait au salon, sans un mot, pendant que les autres couraient)
	var go := int(settings().get("go", 0))
	completedGo = goJoue if goJoue != 0 else go
	if not creator and go != 0 and go != completedGo:
		completedGo = go
		avis = "courseEnCours"
	goJoue = 0
	state = "lobby"
	drive = null
	if room: room.relayer = true
	grid = null
	roster = null
	seat = -1
	if creator: table.go = 0
	mine.ready = false
	post({ s = null, report = null })
	RepriseTable.garde(self)
	onPeers.call()


## Depuis quand rien n'est arrivé de l'hôte (l'écran grise au-delà de deux secondes).
func silence() -> float:
	if state != "playing" or isHost(): return 0.0
	if lastSeq < 0: return 0.0
	return (Net.now() - snapAt) / 1000.0


func setCharge(ok: bool) -> void:
	if bool(mine.get("ch", false)) == ok: return
	mine.ch = ok
	post()


## Qui n'a pas encore annoncé qu'il était prêt (l'hôte seul s'en sert).
func attendus() -> Dictionary:
	if roster == null: return { reste = 0, total = 0 }
	var vus := {}
	for p in peers:
		var q = p.presence
		if q is Dictionary and q.get("pid") and (mine.get("ch", false) if p.isMe else q.get("ch", false)):
			vus[String(q.pid)] = true
	var total: int = (roster as Array).size()
	var prets := (roster as Array).filter(func(x): return vus.has(x)).size()
	var trop := Net.now() - playingAt > NET_CHARGE_MAX
	return { reste = 0 if trop else total - prets, total = total, prets = prets, trop = trop }

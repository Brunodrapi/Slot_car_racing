## L'application : les réglages du joueur (gardés d'une partie à l'autre), et le passage d'un écran à
## l'autre — accueil, paddock, course, résultats.
extends Node

const FICHIER := "user://grip.json"
var reglages := {
	nom = "", mode = "race", cat = "gt3", voiture = "porsche991gt3r", livree = 0,
	circuit = "spa", difficulte = "medium", tours = 3, vue = "avanceFixe", adversaires = 10,
	son = true, volume = 0.8, recul = 1.0, cote = "left", guide = false, nuit = false,
	langue = "",
	# l'affichage de la version de bureau : "plein" (plein écran) ou "fenetre", et la taille de la
	# fenêtre, "" pour celle de l'écran
	affichage = "plein", resolution = "",
}
var ecran: Node = null
var ecranNom := ""                     # l'écran demandé à `aller`, et ses options : la rotation le refait
var ecranOpts := {}
var _telVu := false                    # l'écran a été fait pour le téléphone tenu debout (Tel.actif)
var debout: Debout                     # un téléphone couché : « remets ton téléphone debout » (ui/debout.gd)
var rallyeEntier := false
const EpreuveRallye := preload("res://scripts/rallye_complet.gd")
var epreuveRallye: EpreuveRallye
var derniereCourse: Course = null      # pour l'écran des résultats
var dernierTrophee := {}               # ce que la dernière course a rapporté au palmarès (Palmares.attribue)
var programmeActif := false
var championnatSolo := {}
var championnatResultats := {}
var enLigne = null                     # la course de la table en ligne (Net.onStart), ou null
var resultatsGo := 0                   # en ligne : la course (son départ) dont championnatResultats tient les points
# LE RALLYE EN LIGNE (RallyeTable) : la tôle de sa voiture d'une spéciale à l'autre, le temps de l'assistance
# à compter dans la spéciale suivante ; et le choix d'un rallye ou d'une spéciale pour la table (ChoixSpeciale
# ouvert depuis la table : « rallye » ou « speciale », vide sinon)
var toleRallye := PackedFloat32Array()
var penaliteRallye := 0.0
var choixTable := ""


func _ready() -> void:
	# la version web s'appelle GRIP (outils/publie-web.sh pose le nom dans la page) : au démarrage, Godot
	# remettait celui du projet dans l'onglet, après le démarrage des scripts : on le change après lui
	if OS.has_feature("web"):
		var nomPage := String(JavaScriptBridge.eval("(document.querySelector('meta[name=\"apple-mobile-web-app-title\"]') || {}).content || ''", true))
		if nomPage != "":
			DisplayServer.window_set_title.call_deferred(nomPage)
			get_tree().create_timer(1.0).timeout.connect(func(): DisplayServer.window_set_title(nomPage))
	_reprise()
	Decor.nettoieWeb()
	get_tree().root.size_changed.connect(_tourne)
	# un téléphone reste debout (ui/debout.gd) : déjà couché au lancement, l'écran le dit tout de suite
	debout = Debout.new()
	add_child(debout)
	if Debout.telephone():
		Debout.verrouille()
		debout.montre(Debout.couche())
	Catalogue.charge()
	if FileAccess.file_exists(FICHIER):
		var lu = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
		if lu is Dictionary:
			for k in lu: reglages[k] = lu[k]
	# La langue : celle de l'appareil au premier lancement, le français ou l'anglais.
	if reglages.langue == "": reglages.langue = "fr" if OS.get_locale_language() == "fr" else "en"
	# Le nom est-il choisi ? Un nom à soi, qui suit la règle du jeu web, l'est ; le nom donné d'office
	# (« Pilote ») ne l'est pas : le menu demandera le nom une fois (EcranNom), comme le jeu web.
	if not reglages.has("nomChoisi"):
		reglages.nomChoisi = nomValide(String(reglages.nom)) and not String(reglages.nom) in ["Pilote", "Driver"]
	if reglages.nom == "": reglages.nom = "Pilote" if reglages.langue == "fr" else "Driver"
	# le guide de freinage n'est plus un réglage (il reste à l'entraînement) : celui qui l'avait allumé ne le
	# garderait plus jamais, et ses tours seraient refusés au tableau mondial
	reglages.guide = false
	# Le JSON rend des nombres décimaux : les réglages entiers redeviennent entiers.
	for k in ["livree", "tours", "adversaires"]: reglages[k] = int(reglages[k])
	appliqueSon()
	appliqueAffichage()
	if Catalogue.voiture(reglages.voiture).is_empty(): reglages.voiture = "porsche991gt3r"
	RenderingServer.set_default_clear_color(Color("#17171c"))
	get_tree().root.theme = Style.theme()
	# une table gardée (la page a rechargé en pleine table, RepriseTable) : droit au salon, on la reprend ;
	# sinon, l'écran titre « Appuie pour commencer » (js/ui.js, splash), puis les menus
	var table := RepriseTable.lit()
	if not table.is_empty():
		var car = table.get("voiture")
		if car is Dictionary and not Catalogue.voiture(String(car.get("modelId", ""))).is_empty():
			reglages.voiture = String(car.modelId)
			reglages.livree = int(car.get("livree", 0))
		aller.call_deferred("salon")
		Reseau.net.reprend.call_deferred(table)
	else:
		aller.call_deferred("titre")


# L'annonce se termine pendant le classement, même après la libération de la scène de course.
var _commentaire: AudioStreamPlayer


func joueAbandon(grosChoc: bool) -> void:
	if _commentaire == null:
		_commentaire = AudioStreamPlayer.new()
		_commentaire.volume_db = linear_to_db(0.5)
		add_child(_commentaire)
	_commentaire.stream = preload("res://sons/big_shock.mp3") if grosChoc else preload("res://sons/too_much_hits.mp3")
	_commentaire.play()


func arreteCommentaire() -> void:
	if _commentaire != null: _commentaire.stop()


## Les chronos des bancs d'essai (tests/banc_fluidite) : vide en jeu, rien n'est mesuré.
var chronos := {}

## LE CLIC DES MENUS. « Il faut, dans les deux versions, des clics dans les menus. » (Bruno) Chaque
## Bouton le joue quand on le prend (souris, doigt, clavier, manette) ; le même son que le jeu web
## (Son._synthClic). Il passe par le bus Master : le son coupé le coupe aussi.
var _clic: AudioStreamPlayer
var clics := 0                        # combien, depuis le lancement (les essais le comptent)


func clic() -> void:
	clics += 1
	if _clic == null:
		_clic = AudioStreamPlayer.new()
		_clic.stream = Son._synthClic()
		_clic.volume_db = linear_to_db(0.5)       # le volume général du jeu web (master.gain = 0,5)
		_clic.max_polyphony = 3
		add_child(_clic)
	_clic.play()


## LA MUSIQUE DES MENUS (js/audio.js, MUSIQUE). « Ajoute cette musique dans les menus avec un niveau
## sonore très faible. » « Too Cool », Kevin MacLeod (incompetech.com), licence Creative Commons BY 4.0 :
## le crédit est aux réglages. Elle boucle dans tous les écrans sauf la course, en fondu, très bas
## (0,06 : le 0,12 du jeu web sous son volume général de 0,5), par le bus Master : le son coupé la coupe.
const MUSIQUE_VOLUME := 0.06
var _musique: AudioStreamPlayer
var _fonduMusique: Tween


func musique(veut: bool) -> void:
	if DisplayServer.get_name() == "headless": return
	if _musique == null:
		if not veut: return
		var flux = load("res://sons/musique-too-cool.ogg")
		if flux == null: return
		flux.loop = true
		_musique = AudioStreamPlayer.new()
		_musique.stream = flux
		_musique.volume_db = -60.0
		add_child(_musique)
	if _fonduMusique: _fonduMusique.kill()
	_fonduMusique = create_tween()
	if veut:
		if not _musique.playing: _musique.play()
		_fonduMusique.tween_property(_musique, "volume_db", linear_to_db(MUSIQUE_VOLUME), 1.2).set_trans(Tween.TRANS_SINE)
	else:
		_fonduMusique.tween_property(_musique, "volume_db", -60.0, 0.4)
		_fonduMusique.tween_callback(_musique.stop)


## LE MOTEUR QUI DÉMARRE (js/audio.js, DEMARRAGE). « En piste : je veux un son de moteur qui démarre. »
## Le démarreur, le moteur qui prend, deux coups de gaz et le ralenti, cinq secondes et demie : il part
## sur « En piste », couvre le chargement de la course et s'éteint quand le moteur du jeu prend le relais.
var _demarrage: AudioStreamPlayer
var demarrages := 0
## « Je n'entends pas le moteur, juste le clic » (js/audio.js, partMoteur) : les boucles du moteur de la
## course partaient au ralenti et le couvraient. Le fichier est remonté, et le moteur de la course se tait
## 3,6 s puis prend le relais en 1,4 s.
const DEMARRAGE_TIENT := 3.6
const DEMARRAGE_RELAIS := 1.4
var demarrageT0 := -1.0


## La part du moteur de la course pendant le démarrage : rien, puis le relais en fondu.
func partMoteur() -> float:
	if demarrageT0 < 0: return 1.0
	return clampf((Time.get_ticks_msec() / 1000.0 - demarrageT0 - DEMARRAGE_TIENT) / DEMARRAGE_RELAIS, 0, 1)


func demarre() -> void:
	demarrages += 1
	demarrageT0 = Time.get_ticks_msec() / 1000.0
	if DisplayServer.get_name() == "headless": return
	prepareDemarrage()
	_demarrage.play()


## Le son du démarrage, prêt d'avance (le paddock l'appelle) : dans un navigateur, Godot le décode et le
## confie à la Web Audio la première fois qu'on le joue ; sur un téléphone, ce travail tombait sur le
## toucher de « En piste », au moment où la course se charge, et le son partait mal.
func prepareDemarrage() -> void:
	if _demarrage != null or DisplayServer.get_name() == "headless": return
	_demarrage = AudioStreamPlayer.new()
	_demarrage.stream = load("res://sons/demarrage.ogg")
	_demarrage.volume_db = linear_to_db(0.5 * 0.9)     # sous le volume général du jeu web (0,5)
	add_child(_demarrage)
	if Son.echantillons() and AudioServer.has_method("register_stream_as_sample"):
		AudioServer.register_stream_as_sample(_demarrage.stream)


## LE DOSSIER DES SAUVEGARDES porte le nom du projet, sur ordinateur comme dans le navigateur
## (/userfs/godot/app_userdata/<nom>, dans la base du site). Le jeu s'est appelé « GRIP — Racing the
## Line », puis SLOTLESS, et s'appelle GRIP : au premier lancement sous ce nom, on reprend ce que le
## dossier le plus récent gardait — réglages, records, palmarès, compte, décors téléchargés — pour ne
## rien perdre. Les shaders compilés ne suivent pas : le moteur les refait.
const ANCIENS_NOMS := ["SLOTLESS", "GRIP — Racing the Line"]     # du plus récent au plus ancien


static func _reprise() -> void:
	if FileAccess.file_exists(FICHIER): return
	var neuf := OS.get_user_data_dir()
	for nom in ANCIENS_NOMS:
		var ancien := neuf.get_base_dir().path_join(nom)
		if ancien == neuf or not DirAccess.dir_exists_absolute(ancien): continue
		if not FileAccess.file_exists(ancien.path_join(FICHIER.get_file())): continue
		_copieDossier(ancien, neuf)
		return


static func _copieDossier(de: String, vers: String) -> void:
	DirAccess.make_dir_recursive_absolute(vers)
	var d := DirAccess.open(de)
	if d == null: return
	for f in d.get_files(): DirAccess.copy_absolute(de.path_join(f), vers.path_join(f))
	for sd in d.get_directories():
		if not sd.begins_with(".") and sd != "shader_cache" and sd != "vulkan": _copieDossier(de.path_join(sd), vers.path_join(sd))


## LE NOM DU PILOTE (js/ui.js, nomPropre et nomValide) : lettres et chiffres, de 2 à 14 ; il signe les
## temps au tableau mondial.
const NOM_MIN := 2
const NOM_MAX := 14


static func nomPropre(v: String) -> String:
	var r := ""
	for ch in v:
		if (ch >= "A" and ch <= "Z") or (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"): r += ch
	return r.substr(0, NOM_MAX)


static func nomValide(v: String) -> bool:
	return v.length() >= NOM_MIN and v.length() <= NOM_MAX and nomPropre(v) == v


## Au doigt, la version web n'ouvre pas le clavier de l'appareil sur un champ de Godot : on demande le
## texte par la fenêtre du navigateur (window.prompt), qui, elle, l'ouvre.
static func saisieWeb() -> bool:
	return OS.has_feature("web") and Style.tactile()


## La fenêtre de saisie du navigateur : le texte tapé, ou null si on l'a fermée.
static func demandeTexte(question: String, valeur: String) -> Variant:
	if not OS.has_feature("web"): return null
	return JavaScriptBridge.eval("(function(){var r=window.prompt(%s,%s);return r===null?null:String(r);})()" % [JSON.stringify(question), JSON.stringify(valeur)], true)


## Le volume général : le bus Master de Godot.
func appliqueSon() -> void:
	var m := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(m, not reglages.son)
	AudioServer.set_bus_volume_db(m, linear_to_db(maxf(0.001, float(reglages.volume))))


## L'AFFICHAGE DE LA VERSION DE BUREAU. Par défaut, le plein écran, à la résolution de l'écran où
## s'ouvre le jeu ; en fenêtre, la taille choisie (« écran » : la plus grande qui y tient, la fenêtre
## agrandie). Le plein écran garde toujours la résolution de l'écran : c'est la plus nette, et Godot
## ne change pas le mode de l'écran.
static func bureau() -> bool:
	return not OS.has_feature("web") and not OS.has_feature("mobile")


## La résolution de l'écran où est la fenêtre.
static func resolutionEcran() -> Vector2i:
	return DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())


## Les tailles de fenêtre proposées : l'écran entier (""), puis les tailles courantes plus petites.
static func resolutions() -> Array:
	var e := resolutionEcran()
	var liste := [""]
	for r in [Vector2i(3840, 2160), Vector2i(2560, 1440), Vector2i(1920, 1200), Vector2i(1920, 1080), Vector2i(1680, 1050),
			Vector2i(1600, 900), Vector2i(1440, 900), Vector2i(1366, 768), Vector2i(1280, 720)]:
		if r.x < e.x and r.y < e.y: liste.append("%dx%d" % [r.x, r.y])
	return liste


func appliqueAffichage() -> void:
	if not bureau() or DisplayServer.get_name() == "headless": return
	# une taille imposée au lancement (les essais : --resolution, --windowed) passe avant
	var args := OS.get_cmdline_args()
	if args.has("--resolution") or args.has("--windowed") or args.has("-w"): return
	if reglages.affichage != "fenetre":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	var ecran := DisplayServer.window_get_current_screen()
	var utile := DisplayServer.screen_get_usable_rect(ecran)
	var t := String(reglages.resolution).split("x")
	if t.size() != 2 or not resolutions().has(reglages.resolution):
		# l'écran : la fenêtre agrandie, à la taille de ce qu'il reste à côté de la barre des tâches
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MAXIMIZED)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var taille := Vector2i(int(t[0]), int(t[1]))
	taille = Vector2i(mini(taille.x, utile.size.x), mini(taille.y, utile.size.y))
	DisplayServer.window_set_size(taille)
	DisplayServer.window_set_position(utile.position + (utile.size - taille) / 2)


## F11 en course, ou la ligne des réglages : l'un ou l'autre, et le jeu s'en souvient.
func basculeAffichage() -> void:
	reglages.affichage = "fenetre" if reglages.affichage != "fenetre" else "plein"
	sauve()
	appliqueAffichage()


func sauve() -> void:
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(reglages))


func lanceCourseRapide() -> void:
	var options: Dictionary = reglages.get("programme", {})
	championnatSolo = Championnat.programme(options, String(reglages.circuit), int(reglages.tours), randi() % 100000, String(Catalogue.voiture(reglages.voiture).get("cat", "gt"))) if programmeActif and Championnat.actif(options) else {}
	aller("course")


func finSession(course: Course) -> void:
	var programme: Dictionary = enLigne.get("championnat", {}) if enLigne != null else championnatSolo
	# le rallye en ligne : les temps de la spéciale, la tôle qu'on garde, et le classement aux temps cumulés
	if enLigne != null and RallyeTable.du(programme):
		championnatResultats = RallyeTable.attribue(programme, course)
		toleRallye = course.player.enfoncement.duplicate() if not course.player.degats.is_empty() and not course.spectator else PackedFloat32Array()
		epreuveRallye = EpreuveRallye.new({}, "", "", false)
		epreuveRallye.depuisTable(championnatResultats, enLigne.get("rallye", {}), Reseau.net.pid)
	else: championnatResultats = Championnat.attribue(programme, course) if not programme.is_empty() else {}
	# en ligne, l'hôte garde ces points tout de suite : s'il recharge avant de passer à la suite, ils
	# ne sont pas perdus (RepriseTable)
	resultatsGo = int(Reseau.net.settings().get("go", 0)) if enLigne != null else 0
	if enLigne != null: RepriseTable.garde(Reseau.net)
	# la course finie, chacun repasse « pas prêt » tout de suite : l'hôte ne peut plus lancer la suivante
	# pendant qu'un invité regarde encore ses résultats (il restait « prêt » de la course d'avant, et se
	# retrouvait coincé au salon pendant que les autres couraient)
	if enLigne != null and not course.spectator: Reseau.net.setMine({ ready = false })


## Le championnat de la table après une séance : ses points (`resultats`, Championnat.attribue), les
## flèches du classement d'avant (`precedent`), et la manche suivante — ou {} quand il est fini.
func championnatSuivant(resultats: Dictionary, precedent: Dictionary) -> Dictionary:
	var prochain := resultats.duplicate(true)
	# le classement d'avant cette séance, pour les flèches de toute la table
	if Championnat.compte(precedent, String(Championnat.manche(precedent).get("phase", ""))):
		var cl := ChampTel.classement(precedent, "")
		var avant := {}
		if not (precedent.get("points", {}) as Dictionary).is_empty():
			for i in cl.size(): avant[cl[i].cle] = i + 1
		prochain.avant = avant
	if Championnat.suite(prochain):
		prochain.index += 1
		if Championnat.manche(prochain).phase == "essais": prochain.pole = []
	else: prochain = {}
	return prochain


func sessionSuivante() -> void:
	if enLigne != null:
		if Reseau.net.isHost() and RallyeTable.du(championnatResultats):
			Reseau.net.table.championnat = RallyeTable.suivant(championnatResultats)
		elif Reseau.net.isHost():
			Reseau.net.table.championnat = championnatSuivant(championnatResultats, Reseau.net.settings().get("championnat", {}))
		resultatsGo = 0
		retourTable()
	elif Championnat.suite(championnatResultats):
		championnatSolo = championnatResultats.duplicate(true)
		championnatSolo.index += 1
		if Championnat.manche(championnatSolo).phase == "essais": championnatSolo.pole = []
		aller("course")
	else:
		aller("paddock")


## Change d'écran. `nom` : accueil, paddock, course, resultats.
func aller(nom: String, opts: Dictionary = {}) -> void:
	# GRIP RALLYE : il n'a pas de paddock ; « Paddock » et « Quitter » ramènent au choix de la spéciale
	# (l'ancien rallye, au menu)
	if nom == "paddock" and String(opts.get("mode", "")) in ["rally", "rallyold"]:
		nom = "speciales" if String(opts.mode) == "rally" else "accueil"
		# (au choix des spéciales : celles du rallye d'où l'on vient)
		opts = { retour = not rallyeEntier } if nom == "speciales" else {}
	# pas de menu sans nom (js/ui.js, menu) : le menu est la porte par laquelle tout le monde repasse
	if nom == "accueil" and not bool(reglages.get("nomChoisi", false)): nom = "nom"
	if nom in ["accueil", "garageRallye", "speciales", "salon"]: epreuveRallye = null
	if nom == "resultats" and epreuveRallye != null: nom = "classementRallye"
	ecranNom = nom
	ecranOpts = opts
	_telVu = Tel.actif()
	if nom != "resultats": arreteCommentaire()
	if nom != "course" and nom != "resultats" and nom != "programme": championnatSolo = {}
	if ecran:
		ecran.queue_free()
	# la musique des menus : partout sauf en course
	musique(nom != "course")
	# LA BATTERIE : hors de la course, le jeu ne redessine que ce qui change (low_processor_usage_mode) : un
	# menu immobile ne coûte presque plus rien, un défilement reste fluide. La course, elle, se redessine à
	# chaque image (« le jeu semble consommer beaucoup de batterie sur iPhone », Bruno).
	OS.low_processor_usage_mode = nom != "course"
	# au téléphone tenu debout, les écrans de la maquette (scripts/ui/tel) : le paddock sur un écran, le
	# championnat comme un mode du menu, l'arrivée avec le classement
	if Tel.actif():
		var neuf: Control = null
		var mode := String(opts.get("mode", reglages.mode))
		if nom == "paddock" and mode == "race" and String(reglages.get("modeTel", "")) == "champ" and ChampTel.enCours(): mode = "champ"
		if nom == "championnat" or (nom == "paddock" and mode == "champ"):
			neuf = PaddockTel.new("champ") if ChampTel.enCours() else ChampionnatTel.new()
		elif nom == "paddock" and mode in ["race", "timetrial", "training"]: neuf = PaddockTel.new(mode)
		elif nom == "resultats" and derniereCourse != null: neuf = ResultatsTel.new(derniereCourse, bool(opts.get("podium", false)))
		elif nom == "installer": neuf = InstallerTel.new()
		if neuf != null:
			ecran = neuf
			get_tree().root.add_child.call_deferred(ecran)
			return
	match nom:
		"titre": ecran = Titre.new()
		"accueil": ecran = Accueil.new()
		"nom": ecran = EcranNom.new()
		"championnat": ecran = Paddock.new("race")
		"paddock": ecran = Paddock.new(opts.get("mode", reglages.mode))
		"course":
			ecran = load("res://scenes/course.tscn").instantiate()
			ecran.set("reglageDemande", bool(opts.get("reglage", false)))
		"resultats": ecran = Resultats.new(derniereCourse, bool(opts.get("podium", false)))
		"reglages": ecran = Reglages.new(String(opts.get("retour", "accueil")))
		"comment": ecran = CommentJouer.new()
		"garageRallye", "classementRallye": ecran = preload("res://scripts/ui/garage_rallye.gd").new()
		"speciales": ecran = ChoixSpeciale.new()
		# SLOTLESS RALLY : le multijoueur est celui des rallyes (SalonRallye), au téléphone comme à l'ordinateur
		"salon": ecran = SalonRallye.new()
		"programme": ecran = ProgrammeCourse.new()
	get_tree().root.add_child.call_deferred(ecran)


## LE TÉLÉPHONE QU'ON TOURNE : couché, les écrans de l'ordinateur ; debout, ceux du téléphone (scripts/ui/tel).
## Quand l'orientation passe de l'un à l'autre, l'écran se refait dans l'autre version, avec ce qu'il
## montrait (les options de l'écran du téléphone, `optionsNom` ; celles de l'ordinateur, `optionsEcran`).
## Avant, seuls les écrans du téléphone le faisaient : couché puis remis debout, on restait sur ceux de
## l'ordinateur. La course, elle, se recadre seule ; le titre et l'écran du nom aussi.
func _tourne() -> void:
	# UN TÉLÉPHONE NE PASSE PAS EN PAYSAGE (ui/debout.gd) : couché, l'écran « remets ton téléphone debout »
	# le recouvre, la pause s'ouvre en course, et l'écran du jeu n'est pas refait ; remis debout, on le
	# retrouve tel qu'il était. Seules les tablettes passent aux écrans de l'ordinateur.
	if Debout.telephone():
		Debout.verrouille()
		var c := Debout.couche()
		if debout.montre(c) and ecran != null and ecran.has_method("basculePause") and not bool(ecran.get("enPause")):
			ecran.basculePause()
		if c: return
	var t := Tel.actif()
	if t == _telVu: return
	_telVu = t
	if not ecranNom in ["accueil", "paddock", "championnat", "resultats", "salon", "installer"]: return
	var nom := ecranNom
	var opts := ecranOpts
	if ecran is EcranTel:
		nom = ecran.nom; opts = ecran.optionsNom
	elif ecran != null and ecran.has_method("optionsEcran"):
		opts = ecran.optionsEcran()
	aller.call_deferred(nom, opts)


## L'hôte a donné le départ : tous les écrans de la table partent en course en même temps.
func demarreEnLigne(cfg: Dictionary) -> void:
	var speciale: bool = cfg.get("rallye") is Dictionary and not (cfg.rallye as Dictionary).is_empty() and not Rallye.infoSpeciale(String(cfg.trackId)).is_empty()
	if not speciale and Catalogue.circuits().filter(func(c): return c.id == cfg.trackId).is_empty():
		# un circuit que cette version n'a pas (un circuit perso du jeu web) : on reste au salon
		Reseau.net.error = "table introuvable"
		Reseau.net.backToLobby()
		return
	enLigne = cfg
	aller("course")


## L'invité ne voit plus l'hôte (Net._hotePerdu) : il sort de la course, et l'attend au salon.
func hotePerdu() -> void:
	enLigne = null
	if not (ecran is Salon or ecran is SalonTel or ecran is SalonRallye): aller("salon")


## Après le drapeau, ou en quittant une course en ligne : la table reste ouverte.
func retourTable() -> void:
	enLigne = null
	Reseau.net.backToLobby()
	aller("salon")

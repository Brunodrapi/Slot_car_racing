## LE RALLYE EN LIGNE DE BOUT EN BOUT, sans réseau (une salle factice, Léa assise à la table, qui ne roule
## pas) : l'hôte donne le départ de la première spéciale ; tout le monde sur la ligne ; il la court (le
## pilote automatique, posé près de l'arrivée pour aller vite), cabossé ; il arrive, Léa non : après l'attente
## (raccourcie ici), le classement — Léa au forfait ; l'assistance (partielle) ; RETOUR À LA TABLE : la
## spéciale suivante au programme ; le départ : la tôle gardée (moins ce qui est réparé) et le temps de
## l'assistance dans le chrono ; puis la dernière spéciale finie, le classement final, et la table rouverte
## à un nouveau rallye. Chacun seul sur sa route : la voiture de Léa (que le test fait rouler) ne se voit
## pas ; arrivé, on la regarde (SpectateurRallye), on passe d'une voiture à l'autre.
##
##   xvfb-run -a godot --path godot --resolution 1280x720 res://tests/rallye_en_ligne.tscn -- <dossier>
extends Node

const Salle := preload("res://tests/table_tel_photo.gd")
const Pilote := preload("res://tests/pointe.gd")
const Epreuve := preload("res://scripts/rallye_complet.gd")


class SalleCourse extends "res://tests/table_tel_photo.gd".SalleFausse:
	var relayer := true
	var error := ""
	var open := true


var dossier := "user://"
var echecs := 0
var pilote := false             # le pilote automatique au volant
var lea: Voiture = null         # la voiture de Léa, que le test fait rouler (l'écran de Léa n'existe pas)
var leaCourse: Course = null


func _verifie(ok: bool, quoi: String) -> void:
	if not ok: echecs += 1
	print("  " + ("ok      " if ok else "ÉCHEC   ") + quoi)


func _photo(nom: String) -> void:
	OS.low_processor_usage_mode = false          # (les menus ne redessinent qu'au besoin)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dossier, nom])
	print("photo ", nom)


func _attends(cond: Callable, max_ := 30.0) -> bool:
	var t := 0.0
	while not cond.call() and t < max_:
		await get_tree().process_frame
		t += get_process_delta_time()
	return cond.call()


func _process(dt: float) -> void:
	# Léa roule : 22 m/s sur la ligne idéale, son état posé comme s'il venait de son écran
	if lea != null and leaCourse != null and leaCourse.netDrive != null and leaCourse.state in ["racing", "finishing"]:
		var T := leaCourse.track
		if not lea.started:
			lea.started = true; lea.lapStart = leaCourse.time
		var s := minf(lea.s + 22.0 * dt, T.arrivee - 60.0)
		lea.place(s, T.targetLat(s, 0), 22.0)
		var i := leaCourse.cars.find(lea)
		leaCourse.netDrive.states[i] = NetDrive.driveState(lea, i, leaCourse.netDrive.link.now(), 0.0)
	if not pilote: return
	var v = App.ecran
	if not (v is Node2D) or not ("course" in v) or v.course == null: return
	var p: Voiture = v.course.player
	if Pilote.pilote(p, 1.2): Input.action_press("gaz")
	else: Input.action_release("gaz")


## Courir la spéciale en cours : partir, se poser à 250 m de l'arrivée (cabossé si `choc`), passer la ligne ;
## puis l'attente des autres, raccourcie.
func _spéciale(nom: String, choc: bool) -> Course:
	_verifie(await _attends(func(): return App.ecranNom == "course" and App.ecran.get("course") != null, 20.0), nom + " : la spéciale part")
	var c: Course = App.ecran.course
	var p := c.player
	var autre: Voiture = c.cars.filter(func(k): return k != p)[0]
	_verifie(c.track.ouverte and c.rallye and p.pointe and c.noContact and c.cars.size() == 2, nom + " : une spéciale, la pointe aimantée, sans contact, deux voitures (pas d'IA)")
	_verifie(is_equal_approx(p.s, autre.s) and is_equal_approx(p.lat, 0.0) and is_equal_approx(autre.lat, 0.0), nom + " : tous les deux sur la ligne de départ")
	await get_tree().create_timer(0.6).timeout
	var jeu = App.ecran
	var vMoi: VoitureVue = jeu.vues[c.cars.find(p)]
	var vLea: VoitureVue = jeu.vues[c.cars.find(autre)]
	_verifie(jeu.seulSurLaRoute() and vMoi.visible and not vLea.visible and not vLea.ombre.visible, nom + " : seul sur sa route — la voiture de Léa ne se voit pas")
	await _photo(nom + "-depart")
	lea = autre; leaCourse = c
	pilote = true
	await _attends(func(): return c.state == "racing" and p.started and p.s > c.track.depart + 30, 30.0)
	var s := c.track.arrivee - 250.0
	p.place(s, c.track.targetLat(s, 0), 18.0)
	p.posePointe()
	if choc: p._enfonce(cos(p.th), sin(p.th), 30.0)      # la face avant dans un tronc
	_verifie(await _attends(func(): return p.finished, 40.0), nom + " : la ligne d'arrivée passée (%s)" % Style.temps(float(p.lapTimes[-1]) if p.lapTimes.size() else 0.0))
	_verifie(c.state == "finishing" and c.finishDeadline - c.time > Course.RALLYE_GRACE - 5, nom + " : l'hôte attend les autres %d s" % int(Course.RALLYE_GRACE))
	_verifie(not vLea.visible and lea.s > c.track.depart + 50, nom + " : Léa roule (%d m), toujours invisible" % roundi(lea.s - c.track.depart))
	await get_tree().create_timer(1.0).timeout
	await _photo(nom + "-arrivee")
	# arrivé : il regarde ceux qui roulent encore
	_verifie(await _attends(func(): return jeu.regarde, 8.0), nom + " : arrivé, il regarde les autres")
	await get_tree().create_timer(0.3).timeout
	var S: SpectateurRallye = jeu.spectateur
	_verifie(S.visible and S.pilote == p and jeu._suivie() == autre and vLea.visible and not vMoi.visible, nom + " : la caméra sur Léa, sa voiture seule à l'écran, la mienne cachée")
	var lignes: Array = S._texte.get("lignes", [])
	_verifie(lignes.size() == 2 and lignes[0].moi and lignes[0].arrive and not lignes[1].arrive and lignes[1].f > 0.0 and lignes[1].f < 1.0,
		nom + " : L'AVANCÉE — moi arrivé (%s), Léa à %d %%" % [lignes[0].get("temps", "?") if lignes.size() else "?", roundi(float(lignes[1].f) * 100) if lignes.size() > 1 else -1])
	await _photo(nom + "-regarde")
	S.pas(1)
	await get_tree().create_timer(0.2).timeout
	_verifie(jeu._suivie() == p and vMoi.visible and not vLea.visible and S.mode == "follow", nom + " : › passe à ma voiture (au choix)")
	S.vueSuivante()
	_verifie(S.mode == "auto", nom + " : AUTO revient")
	await get_tree().create_timer(0.2).timeout
	if nom == "es2":
		# le panneau du spectateur de la table (pas de voiture à lui) : QUITTER au lieu de MENU
		S.commence(c)
		await get_tree().create_timer(0.4).timeout
		_verifie(S.pilote == null and S.M.get("quitterTexte", "") == Textes.t("specLeave") and S._texte.get("lignes", []).all(func(l): return not l.moi),
			nom + " : le spectateur de la table — QUITTER, aucune ligne à lui")
		await _photo(nom + "-spectateur")
	lea = null
	c.finishDeadline = c.time + 0.5                       # (l'attente, raccourcie)
	pilote = false
	Input.action_release("gaz")
	_verifie(await _attends(func(): return App.ecranNom == "classementRallye", 20.0), nom + " : le classement du rallye")
	return c


func _ready() -> void:
	get_tree().create_timer(240.0).timeout.connect(func(): print("ÉCHEC : trop long"); get_tree().quit(1))
	if OS.get_cmdline_user_args().size(): dossier = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	var rg: Dictionary = App.reglages
	rg.langue = "fr"; rg.nom = "Bruno"; rg.nomChoisi = true; rg.voitureRallye = "lancia-delta-s4-1986"; rg.erase("tableRallye")
	await get_tree().create_timer(0.4).timeout
	App.aller("salon")
	await get_tree().create_timer(0.5).timeout
	var salle := SalleCourse.new()
	salle.autres = [Salle.ami("1-a", "lea", "Léa", "subaru-impreza-wrc-2001", true)]
	salle.autres[0].q.rallyeTable = 1
	Reseau.net.fabriqueSalle = func(): return salle
	var e: SalonRallye = App.ecran
	await e._ouvre(true)
	SalonRallye.regle({ format = "choix", speciales = ["suede-2", "pologne-3"], nuit = OS.get_environment("GRIP_NUIT") == "1", degats = true, assistance = true })
	await get_tree().create_timer(0.3).timeout
	_verifie(Reseau.net.canStart(), "la table est prête")
	# les pneus choisis à la table (la carte de la prochaine spéciale : la Suède, la neige) : la spéciale les prend
	rg.pneusRallye = "terre"
	e._choisitPneus("neige")
	e._depart()
	# ES 1
	var c := await _spéciale("es1", true)
	var p := c.player
	_verifie(p.pneus == Rallye.PNEUS.neige.adh and p.pneusAccel == Rallye.PNEUS.neige.accel, "ES 1 sur les clous choisis à la table")
	var tole := p.enfoncement.duplicate()
	var etat := 0.0
	for z in tole: etat = maxf(etat, z / Voiture.ENFONCE_max)
	_verifie(etat > 0.1, "la voiture cabossée : %d %%" % roundi(etat * 100))
	var x = App.epreuveRallye
	_verifie(x != null and x.table and x.etape == 1 and x.classe.size() == 2, "le classement : 2 pilotes, après ES 1")
	var lea: Dictionary = x.classe.filter(func(l): return l.pid == "lea")[0]
	var moi: Dictionary = x.classe.filter(func(l): return l.joueur)[0]
	_verifie(lea.forfait and is_equal_approx(float(lea.total), float(moi.total) + RallyeTable.FORFAIT_PLUS), "Léa pas arrivée : mon temps + %d s (%s)" % [int(RallyeTable.FORFAIT_PLUS), Style.temps(float(lea.total))])
	_verifie(x.enfoncement.size() == 8 and is_equal_approx(x.etat(), etat), "l'assistance voit la tôle de la spéciale")
	await get_tree().create_timer(0.5).timeout
	var ecran = App.ecran
	ecran._repare(1)
	var cout: float = x.cout(1)
	await get_tree().create_timer(0.3).timeout
	await _photo("es1-classement")
	_verifie(cout > Epreuve.REPARATION_BASE, "assistance partielle : %.1f s" % cout)
	# RETOUR À LA TABLE
	ecran.boutons[0][1].call()
	_verifie(await _attends(func(): return App.ecran is SalonRallye, 10.0), "RETOUR À LA TABLE : la table")
	var prog: Dictionary = Reseau.net.table.championnat
	_verifie(int(prog.index) == 1 and SalonRallye.enCours(prog) and prog.temps.size() == 2, "le programme : la spéciale 2 au départ, les temps gardés")
	await get_tree().create_timer(0.4).timeout
	await _photo("table-es2")
	_verifie(Reseau.net.canStart(), "la même grille : départ possible")
	Reseau.net.start()
	# ES 2 : la tôle à moitié réparée, l'assistance dans le chrono
	_verifie(await _attends(func(): return App.ecranNom == "course" and App.ecran.get("course") != null and App.ecran.course != c, 20.0), "ES 2 : la spéciale part")
	var c2: Course = App.ecran.course
	var p2 := c2.player
	var etat2 := 0.0
	for z in p2.enfoncement: etat2 = maxf(etat2, z / Voiture.ENFONCE_max)
	_verifie(is_equal_approx(etat2, etat * (1.0 - Epreuve.REPARATIONS[1])), "ES 2 : la tôle gardée, à moitié réparée (%d %% → %d %%)" % [roundi(etat * 100), roundi(etat2 * 100)])
	_verifie(is_equal_approx(p2.penaliteDepart, cout), "ES 2 : %.1f s d'assistance dans le chrono" % p2.penaliteDepart)
	c2 = await _spéciale("es2", false)
	x = App.epreuveRallye
	moi = x.classe.filter(func(l): return l.joueur)[0]
	var temps2: float = float(c2.player.lapTimes[-1])
	_verifie(x.termine and x.etape == 2, "après ES 2 : le rallye est fini")
	_verifie(temps2 > cout and is_equal_approx(float(moi.temps), temps2), "le chrono d'ES 2 compte l'assistance (%s)" % Style.temps(temps2))
	await get_tree().create_timer(0.4).timeout
	await _photo("es2-classement-final")
	App.ecran.boutons[0][1].call()
	_verifie(await _attends(func(): return App.ecran is SalonRallye, 10.0), "la table, rallye fini")
	await get_tree().create_timer(0.4).timeout           # (l'écran de la table pose « prêt » pour l'hôte)
	prog = Reseau.net.table.championnat
	_verifie(RallyeTable.fini(prog) and not SalonRallye.enCours(prog) and Reseau.net.canStart(), "rallye fini : la table rouverte au suivant")
	await get_tree().create_timer(0.4).timeout
	await _photo("table-finie")
	Reseau.net.leave()
	print("fini" if echecs == 0 else "ÉCHECS : %d" % echecs)
	get_tree().quit(0 if echecs == 0 else 1)

## GRIP RALLYE, la pointe aimantée (Voiture._pointe), mesurée sans rendu : un pilote qui ne fait que
## lever le pied et remettre les gaz, comme le joueur, fait GRIP_TOURS tours (2) de la spéciale.
## Il lève le pied pour arriver à chaque virage sous la vitesse qu'il croit tenable : GRIP_VISE (1,2) fois
## l'adhérence de la voiture sur la terre (la vitesse prise sur la trajectoire, la voiture en travers ou pas).
## Pour chaque tour : le temps ; puis la dérive (l'angle de la caisse sur la trajectoire) en virage, le temps
## passé au-delà de 25 et 45°, la dérive la plus forte dans les virages lents (épingles), à l'entrée et au
## plus fort, les décrochages, les chocs.
##   godot --headless --path godot --script res://tests/pointe.gd
##   GRIP_POINTE="0.6,2,0.5,0.3,0.25,12,0.42,2.5" … : d'autres réglages (Rallye.reglePointe)
##   GRIP_CIRCUIT : un autre circuit, ou la spéciale (croquis : un seul passage, du départ à l'arrivée)
##   GRIP_ABIME=0.55 : avec ces dégâts tout du long (la vitesse qu'ils coûtent)
##   GRIP_ROUE=0:0.6 : la roue 0 (avant gauche ; 1 avant droite, 2 arrière gauche, 3 arrière droite) touchée
##     à 60 % tout du long (Voiture.roue) ; avec GRIP_ABIME=0.0001, sans la vitesse que coûtent les dégâts
##   GRIP_VOITURE : une autre voiture ; GRIP_TRACE=1 : chaque décrochage, =2 : une ligne tous les GRIP_PAS pas
##   GRIP_PNEUS=asphalte|neige|terre, GRIP_FREIN=0.6…1.4 : les pneus et le freinage du garage (Rallye.PNEUS, FREINS)
## Et la marge au bord extérieur dans les virages (Bruno : « les virages doivent être pris plus à la corde pour être
## moins éjectés vers l'extérieur ») : la caisse, sa plus petite distance au bord du côté extérieur, et le temps
## passé à moins de 0,5 m de lui.
extends SceneTree


func _init() -> void:
	quit.call_deferred()
	Catalogue.charge()
	if OS.get_environment("GRIP_POINTE") != "": Rallye.reglePointe(OS.get_environment("GRIP_POINTE"))
	var tours := int(OS.get_environment("GRIP_TOURS")) if OS.get_environment("GRIP_TOURS") != "" else 2
	var vise := float(OS.get_environment("GRIP_VISE")) if OS.get_environment("GRIP_VISE") != "" else 1.2
	var mid := OS.get_environment("GRIP_VOITURE") if OS.get_environment("GRIP_VOITURE") != "" else "porsche991gt3r"
	var piste := Piste.charge("res://donnees/circuits/" + (OS.get_environment("GRIP_CIRCUIT") if OS.get_environment("GRIP_CIRCUIT") != "" else Rallye.CIRCUIT))
	if piste.ouverte: tours = 1
	var h := Hasard.new(3)
	var cat: String = Catalogue.voiture(mid).cat
	var course := Course.new(piste, { modele = Catalogue.modele(mid), difficulte = Catalogue.difficulte("medium"), mode = "timetrial", laps = tours,
		difficultes = Catalogue.donnees.difficultes, nCars = 1, roster = Catalogue.roster(2, 0, cat, h), rallye = true, pointe = true, degats = OS.get_environment("GRIP_DEGATS") != "0",
		modeleDe = func(id, i): return Catalogue.modele(id), pneus = OS.get_environment("GRIP_PNEUS"),
		frein = float(OS.get_environment("GRIP_FREIN")) if OS.get_environment("GRIP_FREIN") != "" else 1.0 }, h)
	var p := course.player
	var c := p.cls
	var virages := Rallye.virages(piste)
	var lents := virages.filter(func(vg): return float(vg.kmh) < 80)
	var virage := 0.0
	var derive := 0.0
	var t25 := 0.0
	var t45 := 0.0
	var maxi := 0.0
	var herbe := 0.0
	var leve := 0.0
	var fm := 0.0
	var fmN := 0
	var fmAvant := false
	var ecartMax := 0.0
	var entree := []
	var auPlus := {}
	var tVir := {}
	var sAvant := -1.0
	var trace := OS.get_environment("GRIP_TRACE") != ""
	var faux := 0.0
	var sortie := -1.0
	var sortieS := 0.0
	var sorties: Array = []
	var n := 0
	var dAvant := 0
	var oAvant := 0
	var etat := ""
	var envers := 0.0
	var enversN := 0
	var enversAvant := false
	# les sauts (Voiture._vol) : où elle décolle, à quelle vitesse, combien de temps et de mètres en l'air,
	# la hauteur au plus haut, le choc à l'atterrissage, et si la pointe a décroché
	var vols: Array = []
	var volS := 0.0
	var volV := 0.0
	var volH := 0.0
	var volD := 0
	var enLairAvant := false
	var bordMin := INF
	var auBord := 0.0
	var enVirage := 0.0
	# GRIP_ABIME=0.55 : la voiture roule avec ces dégâts (0 : neuve, 1 : épave), du départ à l'arrivée
	var abime := float(OS.get_environment("GRIP_ABIME")) if OS.get_environment("GRIP_ABIME") != "" else -1.0
	var roueT: PackedStringArray = OS.get_environment("GRIP_ROUE").split(":") if OS.get_environment("GRIP_ROUE") != "" else PackedStringArray()
	for k in 120 * 60 * 20:   # (20 minutes : les vraies spéciales font jusqu'à 17 km)
		if roueT.size() == 2:
			p.enfoncement.fill(0)
			p.enfoncement[Voiture.ROUES_ZONES[int(roueT[0])][0]] = float(roueT[1]) * Voiture.ENFONCE_max
			p.damage = float(roueT[1])
		if abime >= 0: p.damage = abime
		var gaz := 1.0 if pilote(p, vise) else 0.0
		course.step(gaz)
		if course.state == "finished": break
		# (après l'arrivée aussi, en allant au STOP : « après l'arrivée »)
		var apres := " après l'arrivée" if course.state != "racing" else ""
		# la marge au bord extérieur, dans les virages (un virage à droite fait croître le cap : la gauche, +lat, dehors)
		var kL := piste.lineCurv(p.s, 0)
		if absf(kL) > 0.02 and course.state == "racing" and p.s > piste.depart and not p.enLair:
			var rel := Voiture.wrapAngle(p.th - piste.headingAt(p.s))
			var ext := absf(sin(rel)) * c.length * 0.5 + absf(cos(rel)) * c.width * 0.5
			var marge := (piste.hwLeftAt(p.s) - (p.lat + ext)) if kL > 0 else (piste.hwRightAt(p.s) - (-p.lat + ext))
			bordMin = minf(bordMin, marge)
			enVirage += course.dt
			if marge < 0.5: auBord += course.dt
		if p.decroches > dAvant and trace:
			print("  DÉCROCHE à s %.0f%s — avant : %s" % [p.s, apres, etat])
		dAvant = p.decroches
		if p.objetsTouches > oAvant and OS.get_environment("GRIP_OBJETS") != "":
			print("  OBJET à s %.0f%s lat %+.1f : %.0f km/h, dégâts %.0f %%%s" % [p.s, apres, p.lat, p.lastImpact * 3.6, p.damage * 100, " (calé)" if p.engineStopped else ""])
		oAvant = p.objetsTouches
		if course.state != "racing": continue
		n += 1
		etat = "v %.1f gaz %d dérive %+.1f° charge %.2f k %+.4f w %+.2f" % [p.v, gaz, rad_to_deg(p.derive), p.usage, piste.lineCurv(p.s, 0), p.w]
		if gaz == 0.0: leve += course.dt
		if p.freinMain: fm += course.dt
		if p.freinMain and not fmAvant: fmN += 1
		fmAvant = p.freinMain
		var b := absf(rad_to_deg(p.derive))
		if absf(piste.lineCurv(p.s, 0)) > 0.004 and p.v > 8 and p.decroche == 0:
			virage += course.dt; derive += b * course.dt
		if b > 25: t25 += course.dt
		if b > 45: t45 += course.dt
		maxi = maxf(maxi, b)
		if p.herbe: herbe += course.dt
		if p.herbe and sortie < 0: sortie = course.time; sortieS = p.s
		elif not p.herbe and sortie >= 0:
			sorties.append("%.0f:%.1fs" % [sortieS, course.time - sortie]); sortie = -1.0
		ecartMax = maxf(ecartMax, absf(p.ecartNez)) if p.decroche == 0 else ecartMax
		for i in lents.size():
			var vg: Dictionary = lents[i]
			if sAvant >= 0 and piste.diff(sAvant, vg.debut) > 0 and piste.diff(p.s, vg.debut) <= 0:
				entree.append(rad_to_deg(p.derive) * vg.sens)
			if p.lap == 0 and piste.diff(vg.debut - 60, p.s) >= 0 and piste.diff(p.s, vg.fin + 40) >= 0:
				tVir[i] = tVir.get(i, 0.0) + course.dt
			if piste.diff(vg.debut, p.s) >= 0 and piste.diff(p.s, vg.fin) >= 0:
				auPlus[i] = maxf(auPlus.get(i, 0.0), rad_to_deg(p.derive) * vg.sens)
		if trace and n % (int(OS.get_environment("GRIP_PAS")) if OS.get_environment("GRIP_PAS") != "" else 12) == 0 and p.lap == 0 and OS.get_environment("GRIP_TRACE") == "2":
			print("  s %6.0f v %5.1f vl %+5.1f w %+5.2f km/h %4.0f gaz %d dérive %+5.1f° braq %+5.1f° charge %4.2f écart %+5.2f αF %+5.1f αR %+5.1f Ff %+5.1f Fr %+5.1f k %+.4f%s%s" % [p.s, p.v, p.vl, p.w, p.v * 3.6, gaz, rad_to_deg(p.derive), rad_to_deg(p.delta), p.usage, p.ecartNez, rad_to_deg(p.alphaF), rad_to_deg(p.alphaR), p.Ff, p.Fr, piste.lineCurv(p.s, 0), " DÉCROCHÉE" if p.decroche > 0 else "", " FREIN À MAIN" if p.freinMain else ""])
		var vrai := piste.project(p.x, p.y, p.s, 200)
		if absf(piste.diff(p.s, vrai[0])) > 4 or absf(vrai[2] - p.lat) > 1.5:
			faux += course.dt
			if OS.get_environment("GRIP_TRACE") == "3" and n % 12 == 0: print("  PERDUE : s %.0f lat %+.1f, en vrai s %.0f lat %+.1f" % [p.s, p.lat, vrai[0], vrai[2]])
		if OS.get_environment("GRIP_TRACE") == "3" and n % 12 == 0 and (p.herbe or absf(p.ecartPointe) > 0.3 or p.decroche > 0 or p.glissePointe > 0):
			print("  t %6.2f s %6.0f lat %+5.1f km/h %4.0f gaz %d dérive %+5.1f° herbe %d écartPointe %+5.2f glisse %4.2f décroche %4.2f usage %4.2f repris %d chocs %d man %+d calé %d cap %+4.0f°" % [course.time, p.s, p.lat, p.v * 3.6, gaz, rad_to_deg(p.derive), int(p.herbe), p.ecartPointe, p.glissePointe, p.decroche, p.usage, p.rejoined, p.barrierHits, int(p.manoeuvreSens) if p.manoeuvre else 0, int(p.engineStopped), rad_to_deg(Voiture.wrapAngle(p.th - piste.headingAt(p.s)))])
		# à l'envers : la voiture roule dans le mauvais sens de la route (hors manœuvre)
		var aLEnvers := cos(p.th - piste.headingAt(p.s)) < -0.2 and p.v > 2 and not p.manoeuvre
		if aLEnvers:
			envers += course.dt
			if not enversAvant:
				enversN += 1
				if OS.get_environment("GRIP_ENVERS") != "": print("  À L'ENVERS à s %.0f lat %+.1f : %.0f km/h, décroche %.2f, cap %+.0f°, repris %d" % [p.s, p.lat, p.v * 3.6, p.decroche, rad_to_deg(Voiture.wrapAngle(p.th - piste.headingAt(p.s))), p.rejoined])
		enversAvant = aLEnvers
		if p.enLair and not enLairAvant:
			volS = p.s; volV = p.v; volH = 0.0; volD = p.decroches
		if p.enLair: volH = maxf(volH, p.z - piste.altAt(p.s))
		if enLairAvant and not p.enLair:
			vols.append("%.0f m à %.0f km/h : %.2f s, %.0f m, %.1f m de haut, retombée à %.1f m/s%s" % [volS, volV * 3.6, p.vol, p.s - volS, volH, p.atterrissage, " — DÉCROCHE" if p.decroches > volD else ""])
		enLairAvant = p.enLair
		sAvant = p.s
		if p.lap >= tours: break
	print("à l'envers %d fois, %.1f s" % [enversN, envers])
	if piste.alt.size(): print("altitude %.0f → %.0f m ; %d sauts%s" % [piste.altAt(piste.depart), piste.altAt(piste.arrivee), vols.size(), "".join(vols.map(func(q): return "\n  saut " + q))])
	if OS.get_environment("GRIP_SORTIES") != "": print("sorties dans l'herbe (s:durée) ", " ".join(sorties))
	var O := piste.objets
	if O != null:
		var nb := [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
		for so in O.sorte: nb[so] += 1
		print("objets %d (arbres %d, sapins %d, rochers %d, troncs %d, souches %d, murets %d, bornes %d, congères %d, buissons %d, cactus %d, palmiers %d) · percutés %d · dégâts %.0f %% · abandon %s · zones %d · chutes %d" % [O.x.size(), nb[0], nb[1], nb[2], nb[3], nb[4], nb[5], nb[6], nb[7], nb[8], nb[9], nb[10], p.objetsTouches, p.damage * 100, "oui" if p.abandon else "non", piste.zones.size(), p.chutes])
	var tps := ", ".join(p.lapTimes.map(func(t): return "%.2f" % t))
	var e := 0.0
	for x in entree: e += x
	var m := 0.0
	for x in auPlus.values(): m += x
	print("bord extérieur en virage : %.2f m au plus près · à moins de 0,5 m %4.1f s sur %4.1f s (%.0f %%)" % [bordMin, auBord, enVirage, 100 * auBord / maxf(1e-3, enVirage)])
	print("pointe %s · vise %.2f · tours %s s · dérive en virage %4.1f° (max %4.1f°) · >25° %5.1f s, >45° %4.1f s · épingles (%d) : %+4.1f° à l'entrée, %+4.1f° au plus fort · élargi %4.1f s (%.1f m au plus) · décrochages %d · chocs %d · herbe %4.1f s · position perdue %4.1f s · repris par le commissaire %d · pied levé %4.1f s · frein à main %d fois, %4.1f s · virages lents (1er tour) %s" % [
		[Rallye.AIMANT, Rallye.TRACTION, Rallye.MOTEUR, Rallye.TRANSFERT, Rallye.FREIN_ARR, Rallye.TENUE, Rallye.NEZ, Rallye.RATTRAPE, Rallye.ANTICIP_P, Rallye.ANGLE, Rallye.ANGLE_G, Rallye.FM_PART, Rallye.FM_DUREE, Rallye.ANGLE_AVANCE, Rallye.ANGLE_MARGE], vise, tps,
		derive / maxf(1e-3, virage), maxi, t25, t45, lents.size(), e / maxf(1, entree.size()), m / maxf(1, auPlus.size()), p.large, ecartMax, p.decroches, p.barrierHits, herbe, faux, p.rejoined, leve, fmN, fm, " ".join(tVir.keys().map(func(i): return "%.0f:%.2f" % [lents[i].debut, tVir[i]]))])


## Le pilote : le gaz tant que la voiture est sous la vitesse qu'il croit tenable (vise fois l'adhérence)
## au virage qui vient, compte tenu de la distance pour y freiner.
static func pilote(p: Voiture, vise: float) -> bool:
	var piste := p.track
	var vp := Piste.hypot(maxf(0, p.v), p.vl)       # la vitesse sur la trajectoire, la voiture en travers ou pas
	# le sol (Piste.adherence) et les pneus (Voiture.pneus) : il tient moins sur la neige, la glace ; le frein aussi
	var a0 := piste.adherencePneus(p.s, p.pneus)
	var frein := p.cls.brake * Rallye.GRIP * 0.85 * a0
	var permis := INF
	# un tremplin devant : en l'air on ne freine pas (jusqu'à une seconde de vol), il faut donc avoir levé
	# le pied avant pour le virage qui suit l'atterrissage, comme un pilote qui lit « saut, puis droite 3 »
	var tremplin := INF
	for t in piste.tremplins:
		if t >= p.s - 1 and t < tremplin: tremplin = t
	var vol := vp * 1.0
	var d := 0.0
	while d < vp * vp / (2 * frein) + vol + 30:
		var kk := absf(piste.lineCurv(p.s + d, 0))
		var ad := piste.adherencePneus(p.s + d, p.pneus)
		if kk > 1e-4:
			var vc := sqrt(vise * p.gripAt(vp) * ad / kk)
			var dFrein := d - clampf(p.s + d - tremplin, 0.0, vol)
			permis = minf(permis, sqrt(vc * vc + 2 * frein * minf(1.0, ad / a0) * maxf(0.0, dFrein)))
		d += 2
	return vp < permis - 0.3

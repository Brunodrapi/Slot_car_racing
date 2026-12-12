## GRIP RALLYE : ce que chaque vraie spéciale demande de freinage (Bruno : « pas mal de spéciales ne demandent
## que peu de freinage car les virages ne sont pas très importants (ex : Fordol) ; ce serait bien qu'il n'y ait
## pas trop de virages légers les uns après les autres, et en renforcer certains »).
## La vitesse qu'on peut tenir le long de la trajectoire idéale, comme le pilote automatique (tests/pointe.gd,
## pilote : GRIP_VISE fois l'adhérence, 1,2 par défaut ; 1,7 à l'attaque) avec la voiture GRIP_VOITURE (la
## Subaru par défaut), son accélération (qui faiblit vers sa vitesse de pointe, comme Voiture.update) et son
## freinage sur le sol de chaque point ; puis, entre le départ et l'arrivée :
##   - les freinages (une zone où il faut ralentir) d'au moins FREIN km/h, d'au moins GROS et TRES_GROS km/h,
##     et ce qu'ils font perdre de vitesse, en tout, par kilomètre (km/h) ;
##   - la plus longue portion sans un tel freinage (m), et les virages qu'elle enchaîne (Rallye.virages) ;
##   - la part du temps passée à freiner.
## GRIP_SPECIALES="norvege-2,corse-1" (toutes les vraies spéciales sinon) ; GRIP_CSV=<fichier> : le tableau ;
## GRIP_DETAIL=1 : chaque freinage (où, de quelle vitesse à laquelle).
##   godot --headless --path . --script res://tests/freinages_speciales.gd
extends SceneTree

const FREIN := 20.0
const GROS := 40.0
const TRES_GROS := 60.0


func _init() -> void:
	Catalogue.charge()
	var vid := OS.get_environment("GRIP_VOITURE") if OS.get_environment("GRIP_VOITURE") != "" else "subaru-impreza-wrc-2001"
	var m := Catalogue.modele(vid)
	var vise := float(OS.get_environment("GRIP_VISE")) if OS.get_environment("GRIP_VISE") != "" else 1.2
	var ids: Array = []
	if OS.get_environment("GRIP_SPECIALES") != "":
		ids = Array(OS.get_environment("GRIP_SPECIALES").split(","))
	else:
		var r: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://donnees/rallyes.json"))
		for ra in r.rallyes:
			if ra.id == "premieres": continue
			for sp in ra.speciales: ids.append(String(sp.id))
	var lignes := ["id;km;freinages;par_km;gros;gros_par_km;tres_gros_par_km;perte_kmh_par_km;sans_freiner_m;virages_d_affilee;temps_freinage_pct;temps_s"]
	for id in ids:
		var d := mesure(Piste.charge("res://donnees/circuits/" + id), m, vise)
		print("%-20s %5.2f km · freinages ≥%d km/h : %3d (%.1f/km), ≥%d : %3d (%.1f/km), ≥%d : %.1f/km · %3.0f km/h perdus par km · sans freiner : %4.0f m (dès %.0f m du départ, %d virages d'affilée) · freine %4.1f %% du temps · %.0f s" % [
			id, d.km, FREIN, d.freinages, d.freinages / d.km, GROS, d.gros, d.gros / d.km, TRES_GROS, d.tresGros / d.km, d.perte / d.km, d.sans, d.sansOu, d.affilee, d.pctFrein, d.temps])
		lignes.append("%s;%.2f;%d;%.2f;%d;%.2f;%.2f;%.0f;%.0f;%d;%.1f;%.0f" % [id, d.km, d.freinages, d.freinages / d.km, d.gros, d.gros / d.km, d.tresGros / d.km, d.perte / d.km, d.sans, d.affilee, d.pctFrein, d.temps])
	if OS.get_environment("GRIP_CSV") != "":
		var f := FileAccess.open(OS.get_environment("GRIP_CSV"), FileAccess.WRITE)
		f.store_string("\n".join(lignes) + "\n")
	quit()


static func mesure(T: Piste, m: Voiture.Modele, vise := 1.2) -> Dictionary:
	var i0 := T.idx(T.depart)
	var i1 := T.idx(T.arrivee)
	var n := i1 - i0 + 1
	var g := m.grip * Rallye.GRIP
	var vc := PackedFloat64Array()
	var frein := PackedFloat64Array()
	vc.resize(n); frein.resize(n)
	for q in n:
		var sq := T.depart + q * T.ds
		var k := absf(T.lineCurv(sq, 0))
		var ad := T.adherenceAt(sq)
		# (pointe.gd, pilote : vise·(g + df·v²)·adhérence = k·v², la part de l'appui bornée à 1,8 g)
		var v2 := INF
		if k > 1e-5:
			v2 = vise * 2.8 * g * ad / k
			if k > vise * m.df * ad: v2 = minf(v2, vise * g * ad / (k - vise * m.df * ad))
		vc[q] = minf(m.vmax, sqrt(v2))
		frein[q] = m.brake * Rallye.GRIP * 0.85 * ad
	# l'accélération (elle faiblit vers la vitesse de pointe) depuis l'arrêt, puis le freinage
	var v := vc.duplicate()
	v[0] = 0.0
	for q in range(1, n):
		var acc := m.accel * maxf(0.05, 1 - pow(v[q - 1] / m.vmax, 2.5))
		v[q] = minf(vc[q], sqrt(v[q - 1] * v[q - 1] + 2 * acc * T.ds))
	var libre := v.duplicate()
	for q in range(n - 2, -1, -1):
		v[q] = minf(v[q], sqrt(v[q + 1] * v[q + 1] + 2 * frein[q] * T.ds))
	# les zones de freinage : là où la vitesse tenue est sous celle qu'on aurait en accélérant
	var freinages := 0
	var gros := 0
	var tresGros := 0
	var perte := 0.0
	var tFrein := 0.0
	var temps := 0.0
	var dernier := 0
	var sans := 0.0
	var sansOu := 0.0
	var finsFrein: Array = [0]
	var q := 0
	while q < n:
		temps += T.ds / maxf(1.0, v[q])
		if v[q] < libre[q] - 0.3:
			var debut := q
			var haut := v[q]
			var bas := v[q]
			while q < n and v[q] < libre[q] - 0.3:
				bas = minf(bas, v[q])
				temps += T.ds / maxf(1.0, v[q])
				if v[q + 1 if q + 1 < n else q] < v[q]: tFrein += T.ds / maxf(1.0, v[q])
				q += 1
			var chute := (haut - bas) * 3.6
			if chute >= FREIN and OS.get_environment("GRIP_DETAIL") != "":
				print("  freinage à %5.0f m : %3.0f → %3.0f km/h" % [debut * T.ds, haut * 3.6, bas * 3.6])
			if chute >= FREIN:
				freinages += 1
				if chute >= GROS: gros += 1
				if chute >= TRES_GROS: tresGros += 1
				perte += chute
				if (debut - dernier) * T.ds > sans: sans = (debut - dernier) * T.ds; sansOu = dernier * T.ds
				finsFrein.append(debut)
				dernier = q
			continue
		q += 1
	if (n - dernier) * T.ds > sans: sans = (n - dernier) * T.ds; sansOu = dernier * T.ds
	# les virages enchaînés sans freiner : la plus longue suite de virages (Rallye.virages) entre deux freinages
	var vir := Rallye.virages(T)
	finsFrein.append(n)
	var affilee := 0
	for j in range(finsFrein.size() - 1):
		var a := T.depart + float(finsFrein[j]) * T.ds
		var b := T.depart + float(finsFrein[j + 1]) * T.ds
		var c := 0
		for vv in vir:
			if float(vv.plus) > a and float(vv.plus) < b: c += 1
		affilee = maxi(affilee, c)
	return { km = (T.arrivee - T.depart) / 1000.0, freinages = freinages, gros = gros, tresGros = tresGros, perte = perte, sans = sans, sansOu = sansOu, affilee = affilee,
		pctFrein = 100.0 * tFrein / maxf(1e-3, temps), temps = temps }

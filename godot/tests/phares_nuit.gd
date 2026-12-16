## LES PHARES LA NUIT, SUR TOUS LES CIRCUITS (Bruno : « j'ai encore des zones qui coupent les feux en mode
## nuit […] vérifie tous les circuits ») : la voiture du joueur est posée tous les GRIP_PAS mètres (20) sur
## chaque circuit, de nuit ; à chaque arrêt, l'image est prise avec ses phares, puis sans, et on mesure ce
## que ses phares ajoutent à la route devant elle (de 8 à 16 m, sur l'axe et à ±0,8 m). Là où ils
## n'ajoutent presque rien (moins de 0,03 de clarté, ou de 20 % de ce qu'ils ajoutent d'habitude sur ce
## circuit, d'ordinaire +0,16 : un faisceau que Godot ignore n'ajoute rien du tout — avant la correction,
## en peloton, la médiane était à 0), ils sont « coupés » : une photo (coupe-<circuit>-<mètres>.png)
## et la liste à la fin. On compte aussi, comme Godot, les lumières de chaque carreau du décor à l'écran :
## au-delà de 15, il en ignore (voir Nuit.ordonne) ; c'est un échec aussi. (Sous la galerie de Monaco, la
## route plus sombre rend moins de lumière : les phares y ajoutent un tiers de moins, sans être coupés.)
##
## GRIP_MODE=race : un peloton de toutes les autres voitures de la course autour du joueur (devant, derrière, à côté), leurs feux
## allumés, comme au milieu d'une course ; sinon, le joueur seul (contre-la-montre).
## GRIP_CIRCUITS=monza,spa : quelques circuits (tous par défaut).
## GRIP_ARRETS=80,160 : seulement ces arrêts (en mètres), chacun photographié (photo-<circuit>-<mètres>.png).
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-method gl_compatibility res://tests/phares_nuit.tscn -- <dossier>
extends Node

var dossier := "user://"
var pas := 20.0
var peloton := false
var bilan := []


func _ready() -> void:
	get_tree().create_timer(3000.0).timeout.connect(func(): print("ÉCHEC : trop long"); get_tree().quit(1))
	var a := OS.get_cmdline_user_args()
	if a.size(): dossier = a[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	if OS.get_environment("GRIP_PAS") != "": pas = float(OS.get_environment("GRIP_PAS"))
	peloton = OS.get_environment("GRIP_MODE") == "race"
	var ids: Array = Catalogue.circuits().map(func(c): return String(c.id))
	if OS.get_environment("GRIP_CIRCUITS") != "": ids = Array(OS.get_environment("GRIP_CIRCUITS").split(","))
	var R: Dictionary = App.reglages
	R.voiture = "porsche991gt3r"
	R.mode = "race" if peloton else "timetrial"
	R.adversaires = 12                # la grille pleine : douze voitures, le plus de lumières possible
	R.nuit = true
	R.natif = false                   # la course en GDScript : on peut y poser les voitures
	R.recul = 1.0
	print("rendu : %s · %s" % [RenderingServer.get_current_rendering_method(), "peloton" if peloton else "seul"])
	await _images(30)                 # l'App a fini de démarrer (son écran titre)
	for id in ids: await _circuit(id)
	var total := 0
	var trop := 0
	for b in bilan:
		total += (b.coupes as Array).size()
		trop += (b.get("trop", []) as Array).size()
	print("BILAN : %d arrêts sans phares sur %d circuits · %d arrêts avec plus de 15 lumières sur un carreau" % [total, bilan.size(), trop])
	print("fini" if total + trop == 0 else "ÉCHECS : %d" % (total + trop))
	get_tree().quit(0 if total + trop == 0 else 1)


func _images(n: int) -> void:
	for i in n: await get_tree().process_frame
	await RenderingServer.frame_post_draw


## La clarté moyenne de la route devant la voiture, à l'écran.
func _devant(jeu, car: Voiture) -> float:
	var img := get_viewport().get_texture().get_image()
	var xf: Transform2D = get_viewport().get_final_transform() * get_viewport().get_canvas_transform()
	var h := car.th
	var somme := 0.0
	var n := 0
	for x in [8.0, 10.0, 12.0, 14.0, 16.0]:
		for y in [-0.8, 0.0, 0.8]:
			var w := Vector2(car.x, car.y) + Vector2(x, y).rotated(h)
			var e := xf * w
			if e.x < 0 or e.y < 0 or e.x >= img.get_width() or e.y >= img.get_height(): continue
			somme += img.get_pixel(int(e.x), int(e.y)).get_luminance()
			n += 1
	return somme / maxi(1, n)


## Ce que Godot donne à chaque carreau du décor : au plus 15 lumières (MAX_LIGHTS_PER_ITEM - 1, dans
## l'ordre où elles sont entrées dans le canevas). On refait sa règle (masque, z, et le cadre droit de la
## lumière tournée qui touche celui du carreau, à l'écran : renderer_viewport.cpp, rect_cache =
## xform_cache.xform(local_rect), puis global_rect_cache.intersects(rect_cache) — un faisceau de 36 m
## tourné de 45° compte sur 34 m × 34 m) : le plus de lumières sur un carreau à l'écran, et combien sont
## allumées dans l'image (Godot en prend 64 au plus par image sur les petits téléphones).
func _compte(jeu, ecran: Rect2) -> Array:
	var xf: Transform2D = get_viewport().get_final_transform() * get_viewport().get_canvas_transform()
	var boite := func(pts: PackedVector2Array) -> Rect2:
		var r := Rect2(pts[0], Vector2.ZERO)
		for q in pts: r = r.expand(q)
		return r
	var lumieres := []
	for l in jeu.find_children("*", "Light2D", true, false):
		var li := l as PointLight2D
		if li == null or not li.enabled or not li.is_visible_in_tree() or li.texture == null: continue
		var t := li.texture.get_size() * li.texture_scale
		var r := Rect2(-t / 2 + li.offset, t)
		var m: Transform2D = xf * li.get_global_transform()
		var cadre: Rect2 = boite.call(PackedVector2Array([m * r.position, m * Vector2(r.end.x, r.position.y), m * r.end, m * Vector2(r.position.x, r.end.y)]))
		if not cadre.intersects(ecran): continue
		lumieres.append({ l = li, cadre = cadre })
	var pire := 0
	for mi in jeu.decor.get_children():
		if not (mi is MeshInstance2D) or mi.light_mask == 0: continue
		var a: AABB = mi.mesh.get_aabb()
		var m: Transform2D = xf * mi.get_global_transform()
		var bx: Rect2 = boite.call(PackedVector2Array([m * Vector2(a.position.x, a.position.y), m * Vector2(a.end.x, a.position.y), m * Vector2(a.end.x, a.end.y), m * Vector2(a.position.x, a.end.y)]))
		if not bx.intersects(ecran): continue
		var z := 0
		var n: Node = mi
		while n is CanvasItem:
			z += (n as CanvasItem).z_index
			if not (n as CanvasItem).z_as_relative: break
			n = n.get_parent()
		var k := 0
		for e in lumieres:
			var li: PointLight2D = e.l
			if not (li.range_item_cull_mask & mi.light_mask) or z < li.range_z_min or z > li.range_z_max: continue
			if bx.intersects(e.cadre): k += 1
		pire = maxi(pire, k)
	return [pire, lumieres.size()]


func _circuit(id: String) -> void:
	App.reglages.circuit = id
	App.aller.call_deferred("course")
	var jeu = null
	for i in 3000:
		await get_tree().process_frame
		jeu = App.ecran
		if jeu is Node2D and jeu.get("course") != null and jeu.get("nuit") != null and (jeu.nuit as Nuit).parVoiture.size(): break
	if not (jeu is Node2D) or jeu.get("course") == null:
		print("  %-12s ÉCHEC : la course ne s'ouvre pas (%s)" % [id, jeu])
		bilan.append({ id = id, coupes = [-1] })
		return
	var c: Course = jeu.course
	var T: Piste = c.track
	c.state = "racing"; c.countdown = 0
	var e: Dictionary = {}
	for x in jeu.nuit.parVoiture:
		if x.car == c.player: e = x
	var autres: Array = c.cars.filter(func(v): return v != c.player and not v.fantome)
	if peloton and bilan.is_empty(): print("  (peloton : %d autres voitures)" % autres.size())
	var gains := []
	var arrets := []
	var trop := []                    # les arrêts où un carreau a plus de 15 lumières
	var pireCarreau := 0
	var pireImage := 0
	var choisis: Array = Array(OS.get_environment("GRIP_ARRETS").split(",", false)).map(func(m): return float(m))
	var n := choisis.size() if choisis.size() else int(T.length / pas)
	for i in n:
		var s: float = choisis[i] if choisis.size() else i * pas
		c.player.place(s, 0, 0)
		# le peloton : devant, derrière, à côté, sur les deux files
		if peloton:
			for k in autres.size():
				var d := (k / 2 + 1) * 9.0 * (1 if k % 4 < 2 else -1)
				autres[k].place(s + d, 2.2 if k % 2 == 0 else -2.2, 0)
		jeu.camInit = false
		await _images(3)
		var avec := _devant(jeu, c.player)
		if choisis.size(): get_viewport().get_texture().get_image().save_png("%s/photo-%s-%d.png" % [dossier, id, int(s)])
		var compte := _compte(jeu, Rect2(Vector2.ZERO, get_viewport().get_texture().get_size()))
		if compte[0] > 15: trop.append(s)
		pireCarreau = maxi(pireCarreau, compte[0])
		pireImage = maxi(pireImage, compte[1])
		for l in e.phares: l.enabled = false
		await _images(1)
		var sans := _devant(jeu, c.player)
		for l in e.phares: l.enabled = true
		gains.append(avec - sans)
		arrets.append(s)
	var tries := gains.duplicate()
	tries.sort()
	var mediane: float = tries[tries.size() / 2]
	var coupes := []
	for i in gains.size():
		if gains[i] < maxf(0.03, 0.2 * mediane):
			coupes.append(arrets[i])
	# les photos des coupures (les trois premières)
	for s in coupes.slice(0, 3):
		c.player.place(s, 0, 0)
		if peloton:
			for k in autres.size():
				var d := (k / 2 + 1) * 9.0 * (1 if k % 4 < 2 else -1)
				autres[k].place(s + d, 2.2 if k % 2 == 0 else -2.2, 0)
		jeu.camInit = false
		await _images(3)
		get_viewport().get_texture().get_image().save_png("%s/coupe-%s-%d.png" % [dossier, id, int(s)])
	bilan.append({ id = id, coupes = coupes, trop = trop })
	print("  %-12s %3d arrêts · phares : +%.3f (médiane), min +%.3f · coupés : %d %s" % [id, gains.size(), mediane, tries[0], coupes.size(),
		str(coupes.slice(0, 12)) if coupes.size() else ""])
	print("  %-12s lumières : %d au plus sur un carreau, %d au plus dans l'image · plus de 15 : %d arrêts %s" % ["", pireCarreau, pireImage, trop.size(),
		str(trop.slice(0, 12)) if trop.size() else ""])
	App.aller("accueil")
	# (hors course, le jeu ne redessine que ce qui change : pas d'image à attendre, des tours de boucle)
	for i in 4: await get_tree().process_frame

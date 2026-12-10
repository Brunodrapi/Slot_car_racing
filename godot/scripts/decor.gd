## Le monde fixe du circuit : sol, route, vibreurs, bacs, protections, arbres, bâtiments.
##
## Ce n'est pas un dessin refait à la main : ce sont les ordres de dessin du jeu web, captés dans
## le navigateur (godot/outils/capture-decor.js) puis changés en triangles (maille-decor.js). Le
## rendu est donc celui du jeu web, mais peint par la carte graphique : une maille par carreau de
## 64 m, une seule texture pour tout (l'atlas), et Godot n'envoie que les carreaux visibles.
class_name Decor
extends Node2D

# Les reflets des feux arrière ne touchent que la surface sur laquelle roule la voiture.
const LUMIERE_SOL := 2
const LUMIERE_TABLIER := 4

var fond := Color("#4e7a3a")
var nCarreaux := 0
var nTriangles := 0
var champsGalerie: Array = []


## `chemin` sans extension : res://donnees/circuits/<id>-decor, ou user://decors/<id>-decor pour un
## décor téléchargé hors navigateur ; « web:<id> » pour celui que la version web vient de recevoir,
## gardé en mémoire le temps de le construire (voir telecharge).
func charge(chemin: String) -> void:
	var web := chemin.begins_with("web:")
	var meta: Dictionary = JSON.parse_string(_recu.json.get_string_from_utf8() if web else FileAccess.get_file_as_string(chemin + ".json"))
	var brut := (_recu.bin as PackedByteArray if web else FileAccess.get_file_as_bytes(chemin + ".bin")).decompress(int(meta.taille), FileAccess.COMPRESSION_DEFLATE)
	var atlas: Texture2D
	if chemin.begins_with("res://"):
		atlas = load(meta.atlas.image)
	elif web:
		var image := Image.new()
		image.load_png_from_buffer(_recu.png)
		atlas = ImageTexture.create_from_image(image)
		_recu = {}                 # construit : la page n'en garde rien
	else:
		atlas = ImageTexture.create_from_image(Image.load_from_file(chemin + ".png"))
	fond = Color(meta.fond)
	for c in meta.carreaux:
		var b: Array = c.blocs
		var tableaux := []
		tableaux.resize(Mesh.ARRAY_MAX)
		tableaux[Mesh.ARRAY_VERTEX] = _lit(brut, b[0])
		tableaux[Mesh.ARRAY_TEX_UV] = _lit(brut, b[1])
		tableaux[Mesh.ARRAY_COLOR] = _lit(brut, b[2])
		tableaux[Mesh.ARRAY_INDEX] = _lit(brut, b[3])
		var maille := ArrayMesh.new()
		maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
		var mi := MeshInstance2D.new()
		mi.mesh = maille
		mi.texture = atlas
		# 0 sous toutes les voitures, 1 le tablier d'un croisement, 2 par-dessus toutes.
		var couche := int(c.get("couche", 0))
		mi.z_index = [0, 2, 4][couche]
		mi.light_mask = [1 | LUMIERE_SOL, 1 | LUMIERE_TABLIER, 0][couche]
		add_child(mi)
		nCarreaux += 1
		nTriangles += int(c.triangles)


static func _lit(brut: PackedByteArray, bloc: Array) -> Variant:
	return bytes_to_var(brut.slice(int(bloc[0]), int(bloc[0]) + int(bloc[1])))



# Les décors téléchargés persistent entre deux versions du jeu.
const REVISIONS := {"lemans": "stands-2"}

static func _cache(id: String) -> String:
	var suffixe := "-" + str(REVISIONS[id]) if REVISIONS.has(id) else ""
	return "user://decors/%s-decor%s" % [id, suffixe]

## LA VERSION WEB NE RANGE PLUS SES DÉCORS DANS SES SAUVEGARDES. Le navigateur recharge user:// en
## entier à chaque ouverture de la page et l'y garde en mémoire : les quatorze décors du jeu hors ligne
## y pesaient 66 Mo de plus, du premier écran au dernier, et chaque circuit couru en ajoutait 5. Un
## téléphone finit par recharger la page, en pleine table. Ils vivent maintenant dans le cache
## « GRIP-decors » du service worker (outils/publie-web.sh, web/hors-ligne.js), hors de la page, et la
## page ne tient que celui du circuit en cours, le temps de le construire.
static var _recu := {}           # web : { id, json, png, bin } du décor qui vient d'arriver


## Les décors que les versions web précédentes avaient rangés dans user:// : effacés une fois.
static func nettoieWeb() -> void:
	if not OS.has_feature("web"): return
	var d := DirAccess.open("user://decors")
	if d == null: return
	for f in d.get_files(): d.remove(f)
	DirAccess.remove_absolute("user://decors")


## Le décor d'un circuit est-il là ? Sinon (version web), on le télécharge à côté de la page.
static func cheminDe(id: String) -> String:
	var local := "res://donnees/circuits/%s-decor" % id
	if FileAccess.file_exists(local + ".json"): return local
	if OS.has_feature("web"): return "web:" + id if _recu.get("id") == id else ""
	var cache := _cache(id)
	if FileAccess.file_exists(cache + ".ok"): return cache
	return ""


## Télécharge les trois fichiers du décor : dans user://decors/ hors navigateur ; dans la version web,
## ils restent en mémoire jusqu'à `charge` (le service worker les a gardés dans son cache, et les
## ressert la fois suivante sans réseau). `progres` reçoit une fraction.
static func telecharge(id: String, parent: Node, progres: Callable) -> bool:
	var web := OS.has_feature("web")
	var recu := { id = id }
	if not web: DirAccess.make_dir_recursive_absolute("user://decors")
	# La page web les sert à côté d'elle ; une version d'essai pour ordinateur va les chercher sur
	# la même page de la recette (réglage grip/decors_url du projet).
	var base := str(ProjectSettings.get_setting("grip/decors_url", "https://brunodrapi.github.io/Slot_car_racing/essais/godot/"))
	if OS.has_feature("web"):
		# window.GRIP_DECORS : une version d'essai (outils/publie-web.sh --essai) prend ceux de la recette
		base = str(JavaScriptBridge.eval("window.GRIP_DECORS ? new URL(window.GRIP_DECORS, location.href).href : window.location.href.replace(/[^/]*$/, '')"))
	var fichiers := ["%s-decor.json" % id, "%s-decor.png" % id, "%s-decor.bin" % id]
	for i in fichiers.size():
		var req := HTTPRequest.new()
		# Le navigateur décompresse déjà ce que le serveur envoie en gzip (GitHub Pages le fait) :
		# Godot ne doit pas recommencer, sinon la requête échoue.
		req.accept_gzip = not OS.has_feature("web")
		parent.add_child(req)
		var fini := [false, 0, 0, PackedByteArray()]
		# Le corps est écrit à la main : `download_file` n'écrit rien dans la version web.
		req.request_completed.connect(func(r, code, _h, b): fini[0] = true; fini[1] = r; fini[2] = code; fini[3] = b)
		var url: String = base + "decors/" + fichiers[i]
		if REVISIONS.has(id): url += "?v=" + str(REVISIONS[id])
		if req.request(url) != OK:
			req.queue_free()
			return false
		while not fini[0]:
			await parent.get_tree().process_frame
			var total := req.get_body_size()
			if total > 0: progres.call((i + float(req.get_downloaded_bytes()) / total) / fichiers.size())
		req.queue_free()
		if fini[1] != HTTPRequest.RESULT_SUCCESS or fini[2] != 200: return false
		if web:
			recu[str(fichiers[i]).get_extension()] = fini[3]
			continue
		var f := FileAccess.open(_cache(id) + "." + str(fichiers[i]).get_extension(), FileAccess.WRITE)
		if f == null: return false
		f.store_buffer(fini[3])
		f.close()
	if web:
		_recu = recu
		return true
	# Le témoin n'est posé qu'une fois les trois fichiers arrivés en entier.
	var ok := FileAccess.open(_cache(id) + ".ok", FileAccess.WRITE)
	if ok: ok.store_string("1")
	return true

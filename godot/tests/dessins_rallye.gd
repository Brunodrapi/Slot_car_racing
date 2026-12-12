## Les dessins des voitures de rallye contre leurs données (donnees/rallye-voitures.json), sans rendu :
## - la proportion de l'image (longueur sur largeur) et dessin.ratio : le jeu étire l'image à la longueur de
##   la voiture et à longueur / ratio de large ; un ratio qui n'est pas celui de l'image l'écrase (les
##   pastilles de numéro deviennent ovales) ;
## - l'ombre (…-0-ombre.png) à la même proportion que la carrosserie ;
## - les ailes dessinées (là où la silhouette touche le haut et le bas de l'image) et dessin.arriere /
##   dessin.avant, où le jeu pose les pneus (Catalogue._roueRallye) ;
## - la vignette du garage, et l'empattement de la physique (sans lui, 60 % de la longueur).
## Imprime « DESSINS OK », ou ce qui ne va pas.
##   godot --headless --path godot --script res://tests/dessins_rallye.gd
extends SceneTree

const TOL_RATIO := 0.01      # écart de proportion toléré (1 %)
const TOL_AILE := 0.03       # écart toléré entre l'aile dessinée et la roue posée (part de la longueur)


func _init() -> void:
	quit.call_deferred()
	var voitures: Array = JSON.parse_string(FileAccess.get_file_as_string("res://donnees/rallye-voitures.json"))
	var fautes := 0
	for v in voitures:
		var id := String(v.id)
		var corps := Image.load_from_file(ProjectSettings.globalize_path("res://images/voitures/%s-0.png" % id))
		var ombre := Image.load_from_file(ProjectSettings.globalize_path("res://images/voitures/%s-0-ombre.png" % id))
		var rImage := float(corps.get_width()) / corps.get_height()
		var ratio := float(v.dessin.ratio)
		var notes := []
		if absf(rImage / ratio - 1) > TOL_RATIO:
			notes.append("largeur %s de %d %% (image %.3f, ratio %.3f)" % ["écrasée" if rImage < ratio else "étirée", roundi(absf(1 - rImage / ratio) * 100), rImage, ratio])
		var rOmbre := float(ombre.get_width()) / ombre.get_height()
		if absf(rOmbre / rImage - 1) > TOL_RATIO:
			notes.append("ombre à %.3f, carrosserie à %.3f" % [rOmbre, rImage])
		var ailes := _ailes(corps)
		if ailes.size() < 2:
			notes.append("ailes introuvables")
		else:
			if absf(ailes[0] - float(v.dessin.arriere)) > TOL_AILE: notes.append("aile arrière à %.3f, roue posée à %.2f" % [ailes[0], float(v.dessin.arriere)])
			if absf(ailes[-1] - float(v.dessin.avant)) > TOL_AILE: notes.append("aile avant à %.3f, roue posée à %.2f" % [ailes[-1], float(v.dessin.avant)])
		if not FileAccess.file_exists("res://images/vignettes/%s-0.png" % id): notes.append("pas de vignette")
		if not v.has("wheelbase"): notes.append("pas d'empattement (60 %% de la longueur : %.2f m)" % (float(v.length) * 0.6))
		var L := float(v.length)
		print("%-26s image %.3f · ratio %.3f · ailes %s · dessin %.2f × %.2f m (caisse %.2f) · essieux %.2f m (dessin %.2f)%s" % [id, rImage, ratio,
			str(ailes.map(func(a): return snappedf(a, 0.001))), L, L / ratio, float(v.width), float(v.get("wheelbase", L * 0.6)),
			(float(v.dessin.avant) - float(v.dessin.arriere)) * L, ("  ← " + ", ".join(notes)) if notes.size() else ""])
		fautes += notes.size()
	print("DESSINS OK" if fautes == 0 else "DESSINS : %d point(s) à revoir" % fautes)


## Les ailes : les tronçons où la silhouette touche à la fois le haut et le bas de l'image (à 3,5 % près),
## de l'arrière (gauche) vers l'avant (droite), leurs centres en part de la longueur ; les deux plus larges
## (un rétroviseur touche aussi le bord, sur quelques pixels).
func _ailes(im: Image) -> Array:
	var W := im.get_width()
	var H := im.get_height()
	var bande := int(ceil(0.035 * H))
	var segs := []
	var debut := -1
	for x in W + 1:
		var touche := false
		if x < W:
			var haut := false
			var bas := false
			for y in bande + 1:
				if im.get_pixel(x, y).a > 0.24: haut = true
				if im.get_pixel(x, H - 1 - y).a > 0.24: bas = true
			touche = haut and bas
		if touche and debut < 0: debut = x
		elif not touche and debut >= 0:
			if x - debut > 6: segs.append([debut, x - 1])
			debut = -1
	segs.sort_custom(func(a, b): return a[1] - a[0] > b[1] - b[0])
	var deux := segs.slice(0, 2)
	deux.sort_custom(func(a, b): return a[0] < b[0])
	return deux.map(func(s): return (s[0] + s[1]) / 2.0 / W)

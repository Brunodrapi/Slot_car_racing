## Les onze voitures de rallye telles que le jeu les dessine (VoitureVue), vues de dessus, l'avant à droite,
## avec par-dessus ce que la physique en sait : le cadre de collision (longueur × largeur, en bleu clair) et
## les deux essieux (empattement, en jaune). Sous chaque voiture : la proportion du dessin (longueur sur
## largeur de l'image) et celle que le jeu lui impose (dessin.ratio), et ce que ça écrase.
## GRIP_RATIO=image : le dessin à la proportion de son image (rien d'écrasé), pour comparer.
##   xvfb-run -a godot --path godot tests/voitures_rallye_photo.tscn -- <photo.png>
extends Node2D

const PX := 44.0           # pixels par mètre (l'écran virtuel du projet : 1280 × 720 en 2560 × 1440)
const COL := 4
const CASE := Vector2(318, 222)

var etiquettes := []
var cadres := []          # [centre (m), longueur, largeur, empattement]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var sortie: String = args[0] if args.size() else "user://voitures-rallye.png"
	var image := OS.get_environment("GRIP_RATIO") == "image"
	RenderingServer.set_default_clear_color(Color("#6f7a66"))
	Catalogue.charge()
	var monde := Node2D.new()
	monde.scale = Vector2(PX, PX)
	add_child(monde)
	var dessus := Cadres.new()
	dessus.jeu = self
	dessus.z_index = 100
	monde.add_child(dessus)
	var ids: Array = Catalogue.rallyes.keys()
	var vues := []
	for i in ids.size():
		var v: Dictionary = Catalogue.rallyes[ids[i]]
		var d := Catalogue.dessin(ids[i], 0)
		var tex: Texture2D = load("res://images/voitures/%s-0.png" % ids[i])
		var rImage := float(tex.get_width()) / tex.get_height()
		if image:
			_aProportion(d, float(v.length) / rImage)
		var vue := VoitureVue.new(d)
		monde.add_child(vue)
		vues.append(vue)
		var pos := Vector2(8 + (i % COL) * CASE.x + CASE.x / 2, 52 + (i / COL) * CASE.y + 78)
		cadres.append([pos / PX, float(v.length), float(v.width), float(v.get("wheelbase", float(v.length) * 0.6))])
		var ecrase := rImage / float(v.dessin.ratio)
		etiquettes.append([pos + Vector2(-CASE.x / 2 + 10, -66), String(v.nom), Color.WHITE, 14])
		etiquettes.append([pos + Vector2(-CASE.x / 2 + 10, 76), "image %.2f · jeu %.2f · %s" % [rImage, (rImage if image else float(v.dessin.ratio)),
			("rien d'écrasé" if image or absf(ecrase - 1) < 0.01 else "largeur écrasée de %d %%" % roundi((1 - ecrase) * 100))],
			Color("#ffe9a8") if not image and ecrase < 0.95 else Color("#e8f0e0"), 12])
		etiquettes.append([pos + Vector2(-CASE.x / 2 + 10, 92), "dessinée %.2f m de large (caisse %.2f)" % [float(d.h), float(v.width)], Color("#d8e4d0"), 11])
		etiquettes.append([pos + Vector2(-CASE.x / 2 + 10, 106), "essieux %.2f m (roues dessinées à %.2f)" % [cadres[-1][3],
			(float(v.dessin.avant) - float(v.dessin.arriere)) * float(v.length)], Color("#d8e4d0"), 11])
	await get_tree().process_frame
	await get_tree().process_frame
	var A = get_node("/root/App")
	if A.ecran: A.ecran.queue_free()
	for i in vues.size():
		vues[i].place(cadres[i][0], 0.0, 0.0, 1)
	etiquettes.append([Vector2(12, 26), "Les voitures de rallye dans le jeu" + (" — à la proportion de leur image" if image else " — telles qu'aujourd'hui") +
		" · bleu : cadre de collision · jaune : essieux de la physique", Color.WHITE, 16])
	queue_redraw()
	dessus.queue_redraw()
	await get_tree().create_timer(0.6).timeout
	get_viewport().get_texture().get_image().save_png(sortie)
	print("PHOTO OK ", sortie)
	get_tree().quit()


## Le dessin remis à la proportion de son image : la largeur, les pneus et les feux suivent
## (comme Catalogue.charge, avec une autre largeur).
func _aProportion(d: Dictionary, largeur: float) -> void:
	var k := largeur / float(d.h)
	d.h = largeur
	for cote in ["avant", "arriere"]:
		for r in d[cote]:
			r.y = float(r.y) * k
			r.largeur = float(r.largeur) * k
	for cote in ["avant", "arriere"]:
		for f in d.feux[cote]:
			f.y = float(f.y) * k


func _draw() -> void:
	for e in etiquettes:
		draw_string(ThemeDB.fallback_font, e[0], e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, e[3], e[2])


class Cadres extends Node2D:
	var jeu

	func _draw() -> void:
		for c in jeu.cadres:
			var p: Vector2 = c[0]
			var L: float = c[1]
			var W: float = c[2]
			var E: float = c[3]
			draw_rect(Rect2(p - Vector2(L, W) / 2, Vector2(L, W)), Color("#7fe3ff"), false, 0.045)
			for s in [-1, 1]:
				draw_line(p + Vector2(s * E / 2, -W / 2 - 0.25), p + Vector2(s * E / 2, W / 2 + 0.25), Color("#ffd84a"), 0.05)

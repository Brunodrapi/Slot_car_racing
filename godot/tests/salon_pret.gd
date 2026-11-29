## Le salon de l'ordinateur sur une table factice : l'hôte (prêt d'office, sans bouton Prêt), puis un invité
## prêt (PRÊT en vert, coché).
##   xvfb-run -a godot --path godot --resolution 1280x720 tests/salon_pret.tscn -- <dossier>
extends Node


func _ready() -> void:
	var dossier := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() else "user://"
	App.reglages.nomChoisi = true
	await get_tree().create_timer(0.5).timeout
	var net: Net = Reseau.net
	for hote in [true, false]:
		net.state = "lobby"; net.creator = hote; net.code = "ABCD"
		net.mine = { pid = "moi", name = "Bruno", car = { modelId = "porsche991gt3r", livree = 0 }, ready = false, protocol = Net.DRIVE_PROTOCOL }
		if not hote: net.mine.ready = true
		App.aller("salon")
		await get_tree().create_timer(1.5).timeout
		var e = App.ecran
		e.set("_signature", "")
		e.call("_maj")
		# jusqu'à la barre du bas : PRÊT (l'invité), DÉPART (l'hôte)
		var bas = e.find_children("*", "Bouton", true, false).filter(func(b): return b.get_meta("cle", "") in ["pret", "depart"])
		e.call("_defile", -99999.0)
		if bas.size(): e.call("_defile", bas[0].position.y - 260)
		if bas.size(): print("  bouton %s à %s, hauteur %s, défilement %s, échelle %s" % [bas[0].get_meta("cle"), bas[0].get_global_rect(), e.get("hauteur"), e.get("defile"), e.get("cadre").scale])
		OS.low_processor_usage_mode = false
		for i in 4: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("%s : prêt %s, bouton Prêt %s" % ["hôte" if hote else "invité", net.mine.get("ready"), "oui" if e.find_children("*", "Bouton", true, false).any(func(b): return b.get_meta("cle", "") == "pret") else "non"])
		get_viewport().get_texture().get_image().save_png(dossier.path_join("salon-%s.png" % ("hote" if hote else "invite")))
	# les deux états du bouton PRÊT, tels que le salon les fait (sa couleur, sa coche), côte à côte
	var e = App.ecran
	var fond := ColorRect.new()
	fond.color = Color("#f1e6cc"); fond.position = Vector2(20, 20); fond.size = Vector2(420, 100)
	get_tree().root.add_child(fond)
	for i in 2:
		var b := Bouton.new(Textes.t("ready"), Tel.VERT if i == 1 else Salon.ROUGE_SEL, Salon.CARTE_SEL, 30)
		b.centre = true; b.position = Vector2(40 + i * 200, 42); b.size = Vector2(160, 56)
		if i == 1: e.call("_coche", b)
		get_tree().root.add_child(b)
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().get_region(Rect2i(20, 20, 420, 100)).save_png(dossier.path_join("bouton-pret.png"))
	get_tree().quit()

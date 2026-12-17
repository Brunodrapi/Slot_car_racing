## LE NOM D'OFFICE AU PREMIER LANCEMENT (App.nomOffice, EcranNom), contre outils/faux-supabase.js : l'écran
## du nom propose Pilot1, puis Pilot2 à un autre joueur ; celui qui ferme le jeu avant de valider retrouve
## le même numéro sans en reprendre un ; sans réseau, un numéro au hasard de 100 000 à 999 999 ; un nom
## déjà choisi n'en demande pas ; le bouton garde le nom proposé. Photos de l'écran dans <dossier>.
##
##   node godot/outils/faux-supabase.js 54321 <journal.json> &
##   GRIP_MONDIAL_URL=http://127.0.0.1:54321 xvfb-run -a godot --path godot --resolution 1280x720 res://tests/nom_office.tscn -- <dossier> <journal.json>
extends Node

var dossier := "user://"
var journal := ""
var echecs := []
var oks := 0
var vraie := ""                   # l'adresse du faux Supabase


func _ready() -> void:
	get_tree().create_timer(120.0).timeout.connect(func(): print("ÉCHEC : trop long"); get_tree().quit(1))
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: dossier = a[0]
	if a.size() > 1: journal = a[1]
	DirAccess.make_dir_recursive_absolute(dossier)
	vraie = OS.get_environment("GRIP_MONDIAL_URL")
	if vraie == "":
		print("ÉCHEC : GRIP_MONDIAL_URL manque (le faux Supabase)")
		get_tree().quit(1)
		return
	await _images(20)
	var A = get_node("/root/App")
	A.reglages.langue = "fr"
	# 1. Premier lancement : Pilot1
	var e = await _premier(A)
	_verifie(e != null and e.saisi == "Pilot1", "premier joueur : Pilot1 (%s)" % (e.saisi if e else "?"))
	_verifie(int(A.reglages.get("numeroPilote", 0)) == 1, "le numéro est gardé dès qu'il arrive")
	_verifie(e != null and not e.bouton.disabled, "le bouton est allumé : on garde le nom d'un toucher")
	if e and e.champ: _verifie(e.champ.text == "Pilot1" and e.champ.get_selected_text() == "Pilot1", "au clavier, le nom est dans le champ, tout sélectionné")
	await _photo("nom-office")
	# 2. Il ferme le jeu sans valider, et revient : le même, sans nouveau numéro
	A.nomOffice = ""; A._nomOfficeDemande = false
	e = await _ouvre(A)
	_verifie(e != null and e.saisi == "Pilot1", "revenu sans avoir validé : toujours Pilot1")
	_verifie(_numeros() == 1, "sans reprendre de numéro (%d demandé)" % _numeros())
	# 3. Un autre joueur : Pilot2
	A.reglages.erase("numeroPilote")
	e = await _premier(A)
	_verifie(e != null and e.saisi == "Pilot2", "joueur suivant : Pilot2 (%s)" % (e.saisi if e else "?"))
	# 4. Il valide le nom proposé
	if e:
		e._valide()
		await _images(4)
		_verifie(A.reglages.nom == "Pilot2" and bool(A.reglages.nomChoisi), "le nom proposé devient le sien")
		_verifie(A.ecranNom == "accueil", "puis le menu")
	# 5. Un nom déjà choisi : pas de numéro
	var avant := _numeros()
	A.nomOffice = ""; A._nomOfficeDemande = false
	A.aller("accueil")
	await _images(10)
	_verifie(_numeros() == avant and A.nomOffice == "", "nom déjà choisi : aucun numéro demandé")
	# 6. Sans réseau : un numéro au hasard, pas gardé
	OS.set_environment("GRIP_MONDIAL_URL", "http://127.0.0.1:9")
	A.reglages.erase("numeroPilote")
	e = await _premier(A)
	var n := int(String(e.saisi).trim_prefix("Pilot")) if e else 0
	_verifie(e != null and String(e.saisi).begins_with("Pilot") and n >= 100000 and n <= 999999, "sans réseau : Pilot et six chiffres (%s)" % (e.saisi if e else "?"))
	_verifie(not A.reglages.has("numeroPilote"), "ce numéro-là n'est pas gardé : le lancement suivant redemande")
	# 7. Le joueur tape avant que le numéro arrive : on ne lui reprend pas sa saisie
	OS.set_environment("GRIP_MONDIAL_URL", vraie)
	A.reglages.erase("numeroPilote")
	A.reglages.nom = "Pilote"; A.reglages.nomChoisi = false
	A.nomOffice = ""; A._nomOfficeDemande = false
	A.aller("nom")
	await get_tree().process_frame
	e = A.ecran
	if e is EcranNom:
		e.saisi = "Bruno"
		if e.champ: e.champ.text = "Bruno"
	await _attends(func(): return A.nomOffice != "", 10.0)
	await _images(2)
	_verifie(e is EcranNom and e.saisi == "Bruno", "une saisie commencée n'est pas remplacée")
	print("%d ok" % oks)
	if echecs.is_empty():
		print("NOM D'OFFICE OK")
		get_tree().quit(0)
	else:
		print("ÉCHECS : ", echecs)
		get_tree().quit(1)


## Un joueur neuf : pas de nom choisi, rien de gardé ; l'écran du nom s'ouvre et attend son numéro.
func _premier(A) -> Variant:
	A.reglages.erase("numeroPilote")
	A.reglages.nom = "Pilote"
	A.reglages.nomChoisi = false
	A.nomOffice = ""; A._nomOfficeDemande = false
	return await _ouvre(A)


func _ouvre(A) -> Variant:
	A.aller("accueil")                 # le menu renvoie à l'écran du nom tant qu'il n'est pas choisi
	await get_tree().process_frame
	await _attends(func(): return A.ecran is EcranNom and A.ecran.saisi != "", 10.0)
	await _images(3)
	return A.ecran if A.ecran is EcranNom else null


func _numeros() -> int:
	if journal == "" or not FileAccess.file_exists(journal): return -1
	var j = JSON.parse_string(FileAccess.get_file_as_string(journal))
	return int(j.get("numeros", 0)) if j is Dictionary else -1


func _attends(f: Callable, s: float) -> void:
	var t := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t < s * 1000: await get_tree().process_frame


# (hors course, le jeu ne redessine que ce qui change : on compte des tours de boucle, pas des images)
func _images(n: int) -> void:
	for i in n: await get_tree().process_frame


func _photo(nom: String) -> void:
	OS.low_processor_usage_mode = false
	await _images(3)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dossier, nom])


func _verifie(c: bool, quoi: String) -> void:
	if c:
		oks += 1
		print("  ok  ", quoi)
	else:
		echecs.append(quoi)
		print("  ÉCHEC  ", quoi)

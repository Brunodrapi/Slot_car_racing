## LA TABLE GARDÉE SUR L'APPAREIL : qu'une page recharge en pleine table (un téléphone à court de
## mémoire, un onglet que Safari relance, une application qui plante), et la table revient.
##
## Ce que l'écran retient, tant qu'il est à une table : le code, son rôle (hôte ou invité), son identité
## (`pid` : le championnat de la table range ses pilotes par elle, et l'hôte ne relance une manche
## qu'avec la même grille), son nom, sa voiture, spectateur ou non ; l'hôte garde en plus les réglages de
## la table et son championnat, et les points de la course qui vient de finir s'il ne les a pas encore
## portés au classement. Écrit à chaque changement et toutes les cinq secondes ; effacé quand on quitte
## la table pour de bon (Net.leave).
##
## Au lancement suivant, dans les dix minutes, le jeu va droit au salon et la reprend (Net.reprend).
## `store_var` et `var_to_str` gardent les types tels quels : un entier relu en décimal ne ferait plus la
## même grille. Dans le navigateur, la table va dans le localStorage de la page, pas dans user:// : celui-ci
## n'est recopié dans la base du navigateur qu'après coup, et une page qui meurt juste après une manche
## revenait avec la table d'avant (le championnat en retard d'une manche). Le localStorage s'écrit tout de
## suite, hors de la page.
class_name RepriseTable
extends RefCounted

const FICHIER := "user://table.bin"
const CLE_WEB := "grip-table"
const DUREE := 600.0            # dix minutes sans nouvelles : la table ne se reprend plus


## Ce que l'écran sait de sa table, maintenant.
static func etat(net: Net) -> Dictionary:
	var r := { v = 1, code = net.code, hote = net.creator, pid = net.pid, nom = String(net.mine.get("name", "")),
		voiture = net.mine.get("car"), spectateur = bool(net.mine.get("spectator", false)) }
	if net.creator:
		r.table = net.table.duplicate(true)
		# la course vient de finir et l'hôte n'a pas encore porté ses points au classement : on les garde
		if App.resultatsGo != 0 and App.resultatsGo == int(net.table.get("go", 0)) and not App.championnatResultats.is_empty():
			r.resultats = App.championnatResultats.duplicate(true)
	return r


static func garde(net: Net) -> void:
	if net.state == "off" or net.code == "": return
	ecrit(etat(net))


static func ecrit(r: Dictionary) -> void:
	r.t = Time.get_unix_time_from_system()
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try { localStorage.setItem('%s', %s) } catch (e) {}" % [CLE_WEB, JSON.stringify(var_to_str(r))], true)
		return
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f:
		f.store_var(r)
		f.close()


static func oublie() -> void:
	if OS.has_feature("web"): JavaScriptBridge.eval("try { localStorage.removeItem('%s') } catch (e) {}" % CLE_WEB, true)
	if FileAccess.file_exists(FICHIER): DirAccess.remove_absolute(FICHIER)


## La table à reprendre, ou {} : rien de gardé, trop vieux, ou illisible.
static func lit() -> Dictionary:
	var r = null
	if OS.has_feature("web"):
		var brut = JavaScriptBridge.eval("(function () { try { return localStorage.getItem('%s') } catch (e) { return null } })()" % CLE_WEB, true)
		if brut is String and brut != "": r = str_to_var(brut)
	elif FileAccess.file_exists(FICHIER):
		var f := FileAccess.open(FICHIER, FileAccess.READ)
		if f == null: return {}
		r = f.get_var()
		f.close()
	if not (r is Dictionary) or int(r.get("v", 0)) != 1 or String(r.get("pid", "")) == "" \
			or RegEx.create_from_string("^[A-Z0-9]{4}$").search(String(r.get("code", ""))) == null:
		oublie()
		return {}
	if Time.get_unix_time_from_system() - float(r.get("t", 0)) > DUREE:
		oublie()
		return {}
	return r

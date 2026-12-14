## GRIP RALLYE (branche claude/grip-rally) : un contre-la-montre sur la terre.
##
## Le circuit est Stand de frites, la forêt des Ardennes : son décor reste, et une bande de terre
## recouvre la route (TerreVue). La voiture y roule avec la physique de la terre (Voiture.terre) :
##   - moins d'adhérence (GRIP, par gripBoost : la vitesse de passage en virage la suit) ;
##   - un pic de glissement plus tardif (PIC) : la voiture tient en travers sous un plus grand angle ;
##   - la motricité (MOTRICITE) rattrape une part de l'adhérence perdue : à l'accélération les roues
##     patinent sans clouer la voiture sur place, et l'arrière, qui patine, perd un peu de sa tenue
##     (PERTE) : il part, et le braquage automatique contre-braque — c'est la dérive ; ARRIERE règle
##     l'équilibre (1 : celui du bitume) ;
##   - des roues avant qui braquent plus (BRAQUAGE) : de quoi tenir le contre-braquage sans partir
##     en tête-à-queue ;
##   - sur la terre, le frein ne tient pas plus que le sol : on glisse plus loin avant le virage ;
##   - au-delà du pic, l'adhérence chute moins que sur le bitume (CHUTE) : on tient en travers ;
##   - hors de la route, l'herbe et le gravier gardent leur adhérence d'un circuit (HORS_ROUTE).
## Le mode du menu : App.reglages.mode == "rally" (un contre-la-montre sur CIRCUIT).
## Réglé sans rendu (tests/rallye.gd, deux tours de Stand de frites, un pilote qui dose le gaz) : sur le
## bitume 93 s au tour, 2,6° de dérive moyenne en virage, 2 s au-delà de 10° ; sur la terre 106 à 108 s,
## 8° de dérive moyenne (42° au plus), 37 s au-delà de 10°, sans tête-à-queue.
class_name Rallye
extends RefCounted

const CIRCUIT := "spa"
# LA SPÉCIALE (Bruno : « Exemple d'un tracé voir PJ ») : une route point à point tirée de son croquis
# (outils/speciale.py, outils/speciales/croquis.json), le mode « rally » du menu
const SPECIALE := "croquis"
# PLUSIEURS SPÉCIALES, PLUSIEURS ENVIRONNEMENTS (Bruno : « créer plusieurs spéciales avec plusieurs
# environnement notamment monte Carlo avec la spécial qui finie [sur] la glace avec moins d'adhérence.
# Pareil des spéciales dans la neige très glissantes ») : on la choisit au menu (ChoixSpeciale), elle est
# gardée dans App.reglages.speciale. Chacune a son décor (Piste.decor) et ses surfaces (Piste.sol).
const SPECIALES := ["croquis", "montecarlo", "neige"]
# LES RALLYES, SUR DE VRAIES ROUTES (Bruno : « tu peux me refaire les rally avec les différentes spéciales »
# ; outils/rallyes.py) : chaque rallye et ses spéciales (« montecarlo-1 »…), dans donnees/rallyes.json, que
# lit l'écran de choix (ChoixSpeciale : le rallye, puis la spéciale). Les trois premières spéciales du jeu
# (SPECIALES) y forment un dernier groupe, « premieres ».
const INDEX := "res://donnees/rallyes.json"
static var _rallyes: Array = []

## La spéciale choisie au menu (App.reglages ; la première si rien, ou si elle n'existe plus).
static func speciale(reglages: Dictionary) -> String:
	var id := String(reglages.get("speciale", SPECIALE))
	return id if id in SPECIALES or not infoSpeciale(id).is_empty() else SPECIALE


## Les rallyes, dans leur ordre (lus une fois) : { id, nom, nom_en, pays, pays_en, lieu, lieu_en, decor,
## surface, speciales: [{ id, nom, km, sommet, denivele, trace, sols, inters, sauts, o }] }.
static func rallyes() -> Array:
	if _rallyes.is_empty() and FileAccess.file_exists(INDEX):
		var d = JSON.parse_string(FileAccess.get_file_as_string(INDEX))
		if d is Dictionary: _rallyes = d.get("rallyes", [])
	return _rallyes


## Le rallye d'une spéciale ({} si elle n'est dans aucun).
static func rallyeDe(id: String) -> Dictionary:
	for r in rallyes():
		for s in r.speciales:
			if s.id == id: return r
	return {}


## Ce que l'index dit d'une spéciale ({} si elle n'y est pas).
static func infoSpeciale(id: String) -> Dictionary:
	for r in rallyes():
		for s in r.speciales:
			if s.id == id: return s
	return {}


## Le nom d'une spéciale : celui des premières dans la langue du jeu (Textes), sinon le vrai nom du lieu.
static func nomSpeciale(id: String) -> String:
	if id in SPECIALES: return Textes.t("stage_" + id)
	var s := infoSpeciale(id)
	return String(s.get("nom", id)).to_upper()


## Le nom d'un rallye, dans la langue du jeu.
static func nomRallye(r: Dictionary) -> String:
	if r.get("id", "") == "premieres": return Textes.t("rallyFirst")
	var en := Textes.langue() == "en"
	return String(r.get("nom_en" if en and r.has("nom_en") else "nom", "")).to_upper()


## Le pays d'un rallye et sa phrase (la route, le décor), dans la langue du jeu.
static func paysRallye(r: Dictionary) -> String:
	if r.get("id", "") == "premieres": return ""
	return String(r.get("pays_en" if Textes.langue() == "en" and r.has("pays_en") else "pays", ""))


static func lieuRallye(r: Dictionary) -> String:
	if r.get("id", "") == "premieres": return Textes.t("rallyFirst_lieu")
	return String(r.get("lieu_en" if Textes.langue() == "en" and r.has("lieu_en") else "lieu", ""))

# LES SURFACES (Piste.sol) et leur adhérence, sur celle de la terre (celle que la voiture a déjà : GRIP) :
# l'asphalte tient 1/GRIP fois plus (celle d'un circuit), la neige tassée bien moins, la glace presque rien.
# Elle compte partout où compte le sol : la tenue en virage, le frein, les notes du copilote (Rallye.virages).
# D'une surface à l'autre, la route change en douceur sur FONDU_SOL mètres.
enum { TERRE, ASPHALTE, NEIGE, GLACE }
const SOLS := [TERRE, ASPHALTE, NEIGE, GLACE]
const ADHERENCES := { TERRE: 1.0, ASPHALTE: 1.43, NEIGE: 0.62, GLACE: 0.42 }
const FONDU_SOL := 24.0

# LES PNEUS (Bruno : « ce serait cool de pouvoir choisir le type de pneu (impact l'adhérence et la rapidité
# accélération) ») : chacun tient plus ou moins sur chaque surface (sur l'adhérence du sol, ADHERENCES ; le frein
# aussi), et pèse sur l'accélération là où il roule (`accel`, surface par surface : Bruno, « 2 », l'accélération
# liée à la surface). Les pneus terre sont ceux de toujours (rien ne change) ; les pneus asphalte, plus légers et
# sans crampons, tiennent mieux sur l'asphalte et y accélèrent plus fort, mais glissent sur la terre et la neige ;
# les pneus à clous mordent la glace et la neige, mais tiennent moins sur l'asphalte, et les clous freinent
# l'accélération sur le dur (l'asphalte, la terre). Ailleurs, l'accélération ne change que par l'adhérence : un
# pneu qui glisse patine (Voiture._pointe). Le choix du garage (App.reglages.pneusRallye), pour toutes les
# voitures ; dans un rallye complet, il se refait à l'assistance avant chaque spéciale (GarageRallye._pneus).
const PNEUS := {
	"terre": { adh = { TERRE: 1.0, ASPHALTE: 1.0, NEIGE: 1.0, GLACE: 1.0 }, accel = { TERRE: 1.0, ASPHALTE: 1.0, NEIGE: 1.0, GLACE: 1.0 } },
	"asphalte": { adh = { TERRE: 0.88, ASPHALTE: 1.10, NEIGE: 0.75, GLACE: 0.70 }, accel = { TERRE: 1.0, ASPHALTE: 1.06, NEIGE: 1.0, GLACE: 1.0 } },
	"neige": { adh = { TERRE: 0.95, ASPHALTE: 0.90, NEIGE: 1.15, GLACE: 1.55 }, accel = { TERRE: 0.94, ASPHALTE: 0.94, NEIGE: 1.0, GLACE: 1.0 } },
}
const PNEUS_ORDRE := ["terre", "asphalte", "neige"]
# LE FREINAGE (Bruno : « il faut que je puisse choisir mon niveau de freinage aussi en rally ») : ce que freine la
# voiture pied levé, en part de son frein (Course.poseFrein, comme le réglage de frein des circuits). Plus fort,
# on s'arrête plus court, mais le guide tient moins la pointe et l'arrière s'allège : la voiture élargit et part en
# travers. Le choix du garage (App.reglages.freinRallye : le rang dans FREINS), pour toutes les voitures.
const FREINS := [0.6, 0.8, 1.0, 1.2, 1.4]
const FREIN_DEFAUT := 2


## Les pneus choisis au garage (« terre » par défaut).
static func pneusChoisis(R: Dictionary) -> String:
	var p := String(R.get("pneusRallye", "terre"))
	return p if PNEUS.has(p) else "terre"


## Ce que ces pneus font à l'accélération, là où ils la changent : [le facteur, les surfaces] ([1.0, []] : rien).
static func accelPneus(p: String) -> Array:
	var d: Dictionary = PNEUS.get(p, PNEUS.terre).accel
	var f := 1.0
	for code in SOLS:
		if absf(float(d[code]) - 1.0) > absf(f - 1.0): f = float(d[code])
	return [f, SOLS.filter(func(code): return f != 1.0 and is_equal_approx(float(d[code]), f))]


## La part de chaque surface sur une spéciale (son aperçu `sols`, donnees/rallyes.json) : surface → part.
static func partSols(S: Dictionary) -> Dictionary:
	var sols := String(S.get("sols", ""))
	if sols.is_empty(): return { TERRE: 1.0 }
	var n := {}
	for j in sols.length(): n[int(sols[j])] = int(n.get(int(sols[j]), 0)) + 1
	var parts := {}
	for code in n: parts[code] = float(n[code]) / sols.length()
	return parts


## L'adhérence moyenne de ces pneus sur une spéciale (ses parts de surfaces), sur celle des pneus terre.
static func adherenceSur(p: String, parts: Dictionary) -> float:
	var d: Dictionary = PNEUS.get(p, PNEUS.terre).adh
	var t := 0.0
	for code in parts: t += float(parts[code]) * float(d.get(code, 1.0))
	return t


## Le rang du freinage choisi au garage (FREINS), et le facteur qu'il donne.
static func freinChoisi(R: Dictionary) -> int:
	return clampi(int(R.get("freinRallye", FREIN_DEFAUT)), 0, FREINS.size() - 1)


static func frein(R: Dictionary) -> float:
	return float(FREINS[freinChoisi(R)])
# L'ARRIVÉE LANCÉE ET LE STOP : on passe l'arrivée à fond, puis on s'arrête au STOP, tant de mètres plus loin
# (les panneaux : TerreVue.Panneaux)
const STOP_APRES := 150.0

## Où s'arrêter après l'arrivée d'une spéciale (le panneau STOP), là où la route le permet : plus loin
## sur la neige et la glace, où l'on freine moins (STOP_APRES divisé par l'adhérence de l'arrivée).
static func stop(T: Piste) -> float:
	return minf(T.arrivee + STOP_APRES / minf(1.0, T.adherenceAt(T.arrivee)), (T.n - 1) * T.ds - 20.0)


const ARRIVEE_ANNONCE := 100.0    # l'arrivée annoncée (le panneau jaune au damier) tant de mètres avant
const STOP_ANNONCE := 90.0        # le STOP annoncé (le panneau jaune) tant de mètres avant
const PANNEAU_RECUL := 2.2        # les panneaux, à tant du bord de la route
const TENTE_RECUL := 6.0          # les tentes (le départ, le STOP), à tant


## LA SIGNALISATION D'UNE SPÉCIALE (TerreVue.Panneaux la dessine, ObjetsRallye n'y pose rien) :
##   panneaux : { pos, cap, sorte, texte } (sorte : depart, inter, annonce, arrivee, stopAnnonce, stop),
##   lignes : { a, b, t, tirets } (en travers de la route : le départ, les intermédiaires, l'arrivée),
##   tentes : { pos, cap, couleur } (0 : celle du départ, 1 : celle du STOP).
static func signalisation(T: Piste) -> Dictionary:
	var panneaux := []
	var lignes := []
	var tentes := []
	var paire := func(s: float, sorte: String, texte := "") -> void:
		var i := T.idx(s)
		for cote in [1.0, -1.0]:
			var bord: float = T.hwL[i] if cote > 0 else T.hwR[i]
			panneaux.append({ pos = T.pos(s, cote * (bord + PANNEAU_RECUL)), cap = T.headingAt(s), sorte = sorte, texte = texte })
	var ligne := func(s: float, tirets: bool) -> void:
		var i := T.idx(s)
		lignes.append({ a = T.pos(s, T.hwL[i]), b = T.pos(s, -T.hwR[i]), t = Vector2(cos(T.headingAt(s)), sin(T.headingAt(s))), tirets = tirets })
	# le départ
	ligne.call(T.depart, false)
	paire.call(T.depart, "depart")
	var i0 := T.idx(T.depart)
	tentes.append({ pos = T.pos(T.depart - 3.0, -(T.hwR[i0] + TENTE_RECUL)), cap = T.headingAt(T.depart), couleur = 0 })
	# les intermédiaires
	for k in T.intermediaires.size():
		ligne.call(T.intermediaires[k], true)
		paire.call(T.intermediaires[k], "inter", str(k + 1))
	# l'arrivée, puis le STOP (là où la route le permet)
	paire.call(T.arrivee - ARRIVEE_ANNONCE, "annonce")
	ligne.call(T.arrivee, false)
	paire.call(T.arrivee, "arrivee")
	var st := stop(T)
	paire.call(st - STOP_ANNONCE, "stopAnnonce", "STOP")
	paire.call(st, "stop", "STOP")
	var iS := T.idx(st)
	tentes.append({ pos = T.pos(st + 4.0, T.hwL[iS] + TENTE_RECUL), cap = T.headingAt(st), couleur = 1 })
	# les tremplins : le panneau jaune du saut, SAUT_PANNEAU mètres avant la lèvre
	for j in T.tremplins: paire.call(j - SAUT_PANNEAU, "saut")
	# le sommet d'une spéciale qui grimpe vraiment (plus de COL_MIN mètres) : le panneau du col, son altitude
	if T.alt.size():
		var iH := int(T.depart)
		var lo := INF
		for i in range(int(T.depart), int(T.arrivee)):
			lo = minf(lo, T.alt[i])
			if T.alt[i] > T.alt[iH]: iH = i
		if T.alt[iH] - lo > COL_MIN: paire.call(iH * T.ds, "col", "COL %d m" % roundi(T.alt[iH]))
	return { panneaux = panneaux, lignes = lignes, tentes = tentes }
static var GRIP := 0.70
static var PIC := 2.0
static var MOTRICITE := 1.8
static var PERTE := 0.25
static var ARRIERE := 1.0
static var CHUTE := 0.2          # ce qui reste de la chute d'adhérence au-delà du pic : on tient en travers
static var BRAQUAGE := 0.75       # le braquage maximal des roues avant (rad ; 0,5 sur le bitume) : de quoi contre-braquer
const HORS_ROUTE := 0.42        # l'adhérence absolue hors de la route, comme sur un circuit
# LE PIVOT AVANT LE VIRAGE (Bruno : « comme on est en dérapage, il faut que la voiture commence à tourner
# avant le virage ») : sur la terre, le braquage automatique vise plus loin (VISEE, sur la distance de
# visée du bitume) et anticipe la courbure qui arrive dans ANTICIP secondes, avec plus de poids (FF ;
# 0,3 sur le bitume) : la voiture tourne avant le virage, l'arrière part, elle y entre en travers.
# Mesuré (tests/rallye.gd) : tournée de 13° vers l'intérieur à l'entrée des virages au lieu de 9°, des tours
# de 104 s au lieu de 111, deux fois moins de chocs.
static var VISEE := 1.5
static var ANTICIP := 0.5
static var FF := 0.8

## GRIP_TERRE="adhérence,pic,motricité,perte,arrière,chute,braquage[,visée,anticipation,ff]" : d'autres réglages,
## pour les essais (tests/rallye.gd).
static func regle(valeurs: String) -> void:
	var v := valeurs.split(",")
	if v.size() != 7 and v.size() != 10: return
	GRIP = float(v[0]); PIC = float(v[1]); MOTRICITE = float(v[2]); PERTE = float(v[3]); ARRIERE = float(v[4]); CHUTE = float(v[5]); BRAQUAGE = float(v[6])
	if v.size() == 10: VISEE = float(v[7]); ANTICIP = float(v[8]); FF = float(v[9])


## LA POINTE AIMANTÉE (Voiture._pointe ; Bruno : « aller vers du plus slot racing, avec une aimantation de la
## pointe avant de la voiture pour forcer les gros drifts ») : le mode « rally » du menu. La pointe tenue sur
## la trajectoire idéale comme le guide d'une voiture de slot, la caisse libre derrière elle : la dérive vient
## de la force centrifuge et des pneus arrière. Le pilote, lui, regarde le virage qui vient (« il faut quand même
## prendre en compte le virage qui arrive… sinon on n'aura pas de coups de frein à main quand il faut ») : il
## veut la voiture en travers devant une épingle, tire le frein à main, contre-braque quand elle en fait trop —
## à la force du volant, jamais en poussant la caisse. L'ancienne conduite reste au menu (« rallyold »).
static var NEZ := 0.42            # du centre de la voiture à sa pointe, en longueurs de voiture
static var AIMANT := 0.6          # ce que l'aimant ajoute aux roues avant pour tenir la pointe, sur l'adhérence
static var GUIDE_LENT := 1.0      # ce qu'il gagne à l'arrêt (sur l'adhérence), et perd jusqu'à 36 km/h
static var TENUE := 12.0          # la pointe ramenée sur la ligne à ce rythme (rad/s), dans la limite du guide
static var TRACTION := 2.0        # ce que les roues transmettent en long (poussée, frein), sur leur adhérence
static var MOTEUR := 0.5          # l'adhérence de côté que l'arrière perd encore quand ses roues patinent ou bloquent
static var TRANSFERT := 0.3       # pied levé, la part du poids qui passe de l'arrière à l'avant
static var FREIN_ARR := 0.25      # la part du freinage sur les roues arrière (le frein moteur)
static var RATTRAPE := 2.5        # le pilote freine la rotation de la caisse par rapport à la trajectoire (1/s)
static var ANTICIP_P := 0.25      # … et la fait tourner au rythme de la route qu'il verra dans tant de secondes
static var ANGLE_AVANCE := 0.5    # LE VIRAGE QUI VIENT : le pilote regarde la route sur tant de secondes…
static var ANGLE := 0.9           # … et veut la voiture en travers de tant (rad) devant une épingle…
const ANGLE_K0 := 0.03            # … rien dans un virage plus large que cela (courbure, 1/m : 70 km/h sur la terre)…
const ANGLE_K1 := 0.15            # … tout dans un plus serré (une épingle, 30 km/h)
static var ANGLE_G := 2.5         # il l'y met à ce rythme (1/s), dans la limite de RATTRAPE
static var ANGLE_MARGE := 0.26    # plus en travers que cela au-delà de ce qu'il veut (rad), de n'importe quel côté : il contre-braque
static var FM_PART := 0.6         # LE FREIN À MAIN : pied levé, quand il veut au moins cette part de l'angle (les épingles)…
static var FM_DUREE := 0.35       # … un coup sec, jamais plus de tant de secondes
static var FM_GLISSE := 0.85      # les roues bloquées glissent : ce qu'elles tiennent encore, sur leur adhérence
const FM_V := 6.0                 # pas en dessous de cette vitesse (m/s)
static var BRAQUAGE_P := 0.75     # les roues avant ne braquent pas plus (rad) pour suivre la trajectoire
static var TETE_A_QUEUE := 2.0    # au-delà (rad), c'est le tête-à-queue : la pointe décroche
const LACHE := 2.5                # la pointe a glissé de plus de tant de mètres hors de la ligne : elle décroche
const RAPPEL := 1.2               # après une glissade ou une reprise, la ligne visée revient sur la trajectoire en tant de secondes…
const RAPPEL_V := 2.5             # … sans aller plus vite (m/s en travers)…
const RAPPEL_A := 4.0             # … ni accélérer plus (m/s²)
const RAPPEL_HORS := 0.7         # hors de la route, la ligne visée y revient de biais : tant de m/s en travers par m/s d'avance…
const RAPPEL_HORS_MIN := 2.0      # … jamais moins vite (m/s), même au pas : la voiture ne reste pas dans l'herbe
const RAPPEL_FREIN := 0.6         # reprise en glissant de côté : la ligne visée suit la pointe et freine son élan (sur l'adhérence)
const HERBE_FREIN := 1.5          # l'herbe freine la voiture de tant (m/s²)…
const HERBE_FREIN_V := 0.05       # … plus tant par m/s : on en ressort en remettant les gaz
const DECROCHE_MIN := 0.6         # décrochée au moins tant de secondes…
const DECROCHE_MAX := 1.5         # … au plus tant
const VOLANT_LIBRE := 0.45        # décrochée, le pilote braque vers la route (rad au plus)
const MANOEUVRE := 1.0            # plus en travers que cela (rad) au moment de la reprendre : il la remet dans l'axe…
const MANOEUVRE_W := 2.2          # … sur place, en marche arrière ou avant, à ce rythme (rad/s)
const MANOEUVRE_ROUTE := 0.5      # hors de la route, il la remet le nez tourné vers elle de tant (rad)
const RECUL := 0.9                # le nez contre un arbre, un rocher, un mur, au pas : il recule tant de secondes…
const RECUL_CAP := 0.8            # … en tournant de tant (rad), et repart de biais
const BLOQUE_T := 4.0             # coincée (un mur, un arbre) gaz ouverts tant de secondes : le commissaire la remet sur la route
const CHOC_V := 6.0               # un mur touché plus vite (m/s) fait décrocher la pointe
const RACCROCHE_V := 10.0         # il la reprend quand elle est retombée sous cette vitesse
# L'ALTITUDE ET LES SAUTS (Piste.alt, Piste.tremplins ; Bruno : « Pour monte Carlo il faudrait une gestion de
# l'altitude pour monter », « pouvoir sauter avec des tremplins comme en rally ») : la pente pousse la
# voiture vers le bas de la route ; là où la route tombe plus vite que la voiture ne retombe (la lèvre d'un
# tremplin), elle décolle, vole sans adhérence ni guide, et retombe (Voiture._vol).
const GRAVITE := 9.81
const DECOLLE := 0.03             # en chute libre, plus haut que la route de tant (m) : elle vole
const DECOLLE_V := 5.0            # pas en dessous de cette vitesse (m/s)
const ATTERRIT_DOUX := 2.5        # retombée plus vite que cela (m/s, vers la route) : elle perd de l'élan…
const ATTERRIT_PERTE := 0.03      # … tant de sa vitesse par m/s de plus…
const ATTERRIT_PERTE_MAX := 0.25  # … au plus
const ATTERRIT_TRAVERS := 0.45    # retombée plus en travers que cela (rad) : la pointe décroche
const SAUT_ANNONCE := 160.0       # le copilote annonce le saut tant de mètres avant (Hud)…
const SAUT_PANNEAU := 70.0        # … et le panneau jaune du saut est planté tant de mètres avant sa lèvre
const COL_MIN := 60.0             # une spéciale qui grimpe de plus que cela (m) a son panneau de col au sommet

## GRIP_POINTE="aimant,traction,moteur,transfert[,freinArr,tenue,nez,rattrape,anticip,angle,angleG,fmPart,fmDuree,angleAvance,angleMarge]" : d'autres réglages.
static func reglePointe(valeurs: String) -> void:
	var v := valeurs.split(",")
	if v.size() < 4: return
	AIMANT = float(v[0]); TRACTION = float(v[1]); MOTEUR = float(v[2]); TRANSFERT = float(v[3])
	if v.size() > 4: FREIN_ARR = float(v[4])
	if v.size() > 5: TENUE = float(v[5])
	if v.size() > 6: NEZ = float(v[6])
	if v.size() > 7: RATTRAPE = float(v[7])
	if v.size() > 8: ANTICIP_P = float(v[8])
	if v.size() > 9: ANGLE = float(v[9])
	if v.size() > 10: ANGLE_G = float(v[10])
	if v.size() > 11: FM_PART = float(v[11])
	if v.size() > 12: FM_DUREE = float(v[12])
	if v.size() > 13: ANGLE_AVANCE = float(v[13])
	if v.size() > 14: ANGLE_MARGE = float(v[14])


## LES NOTES DU COPILOTE : les virages de la spéciale, sur la trajectoire idéale, dans l'ordre de la piste.
## Chacun : { debut, fin (m), sens (1 : à droite, -1 : à gauche), note (1 : épingle … 6 : rapide), kmh,
## angle (°, ce qu'il fait tourner), plus (le point le plus lent, m), adh (l'adhérence du sol là, sur la
## terre), sol (la surface là) }.
## Un virage, c'est là où la courbure limite la voiture (une Porsche 911 GT3 R sur ce sol, sous
## VIRAGE_KMH) ; deux morceaux du même côté à moins de FUSION mètres n'en font qu'un.
## La courbure est lue en moyenne sur ±LISSE mètres (Bruno : « les flèches, c'est vraiment pas génial au
## niveau de leur pertinence par rapport aux virages ») : un coude du tracé (les routes réelles sont des
## suites de points) n'est pas un virage, ce qu'il fait tourner sur la route l'est. Pour la même raison,
## un virage qui tourne de moins de ANGLE_MIN degrés n'est pas annoncé, et un virage ne change jamais de
## côté : des lacets serrés font autant de notes que d'épingles.
const VIRAGE_KMH := 185.0
const FUSION := 25.0
const LISSE := 8.0
const ANGLE_MIN := 15.0
const NOTES_KMH := [40.0, 60.0, 80.0, 105.0, 135.0]      # en dessous : 1, 2, 3, 4, 5 ; au-dessus : 6

static func virages(T: Piste) -> Array:
	var m := Catalogue.modele("porsche991gt3r")
	var lk0: PackedFloat64Array = T.lineK["racing"]
	var adh := T.adherence
	var tenue := func(i: int) -> float: return GRIP * (adh[i] if adh.size() == T.n else 1.0)
	# la courbure moyenne sur ±LISSE (sur une boucle, la fenêtre fait le tour ; au bout d'une spéciale,
	# elle se resserre)
	var w := maxi(1, roundi(LISSE / T.ds))
	var lk := PackedFloat64Array()
	lk.resize(T.n)
	var cumul := PackedFloat64Array()
	cumul.resize(T.n + 1)
	for i in T.n: cumul[i + 1] = cumul[i] + lk0[i]
	for i in T.n:
		if T.ouverte:
			var a := maxi(0, i - w)
			var b := mini(T.n - 1, i + w)
			lk[i] = (cumul[b + 1] - cumul[a]) / (b - a + 1)
		else:
			var somme := 0.0
			for j in range(i - w, i + w + 1): somme += lk0[posmod(j, T.n)]
			lk[i] = somme / (2 * w + 1)
	var dedans := []
	for i in T.n:
		dedans.append(Voiture.cornerSpeedFor(m, absf(lk[i]), tenue.call(i)) * 3.6 < VIRAGE_KMH)
	# on part d'un point hors virage, pour ne pas couper en deux celui qui passe la ligne (une spéciale
	# ne boucle pas : on part de son début)
	var depart := 0 if T.ouverte else dedans.find(false)
	if depart < 0: return []
	var liste := []
	var cur := {}
	for q in T.n:
		var i := (depart + q) % T.n
		if not dedans[i]: continue
		var s := i * T.ds
		var vc := Voiture.cornerSpeedFor(m, absf(lk[i]), tenue.call(i)) * 3.6
		var cote := 1 if lk[i] > 0 else -1
		if not cur.is_empty() and cote == cur.sens and T.diff(cur.fin, s) <= FUSION:
			cur.fin = s
			if vc < cur.kmh:
				cur.kmh = vc; cur.plus = s
		else:
			if not cur.is_empty(): liste.append(cur)
			cur = { debut = s, fin = s, sens = cote, kmh = vc, plus = s }
	if not cur.is_empty(): liste.append(cur)
	var garde := []
	for v in liste:
		# ce qu'il fait tourner : la trajectoire, de son entrée à sa sortie
		var somme := 0.0
		var i := T.idx(v.debut)
		while true:
			somme += lk0[i]
			if i == T.idx(v.fin): break
			i = (i + 1) % T.n
		v.angle = rad_to_deg(absf(somme) * T.ds)
		if v.angle < ANGLE_MIN: continue
		var note := 6
		for k in NOTES_KMH.size():
			if v.kmh < NOTES_KMH[k]:
				note = k + 1
				break
		v.note = note
		v.adh = T.adherenceAt(v.plus)
		v.sol = T.solAt(v.plus)
		garde.append(v)
	return garde


## CE QUE DIT LE COPILOTE d'un virage (Bruno : « l'affichage des prochains virage n'est pas suffisamment
## éclairant ») : sa note en mots, comme on la lit en rallye — « GAUCHE 3 », « ÉPINGLE DROITE » —, et ce
## qui la précise : LONG (il dure), SE FERME (le plus lent est au bout), S'OUVRE (il est au début).
## Rend [le sens et la note, les précisions (Array de mots)].
static func annonce(v: Dictionary) -> Array:
	var sens := Textes.t("noteRight" if int(v.sens) > 0 else "noteLeft")
	var titre := Textes.t("noteHairpin", sens) if glyphe(v) == 0 else "%s %d" % [sens, int(v.note)]
	var plus: Array = []
	var l := float(v.fin) - float(v.debut)
	if float(v.angle) > 110.0 and l > 55.0 or l > 90.0: plus.append(Textes.t("noteLong"))
	if l > 30.0:
		var r := (float(v.plus) - float(v.debut)) / l
		if r > 0.7: plus.append(Textes.t("noteTightens"))
		elif r < 0.25 and glyphe(v) != 0: plus.append(Textes.t("noteOpens"))
	return [titre, plus]


## La couleur d'une note, du plus lent (rouge) au plus rapide (vert) : on la lit d'un coup d'œil.
const COULEURS_NOTE := ["#ff4d3d", "#ff4d3d", "#ff8a2a", "#ffd23a", "#c8e04a", "#7fd65a", "#5fc3e8"]
static func couleurNote(v: Dictionary) -> Color:
	return Color(COULEURS_NOTE[clampi(glyphe(v), 0, 6)])


## LA FLÈCHE DE NOTE, celle des circuits (js/render.js, Renderer.paceArrow et ARROWS) : une tige qui monte,
## un arc qui tourne du côté du virage d'autant plus que la note est basse, une queue, une pointe. Note 0 :
## l'épingle, qui fait demi-tour. [tige, pli (°), rayon, queue], en unités de la flèche.
const FLECHES := {
	0: [0.9, 180.0, 0.62, 0.5],
	1: [1.0, 135.0, 0.7, 0.3], 2: [1.2, 105.0, 0.8, 0.3], 3: [1.4, 80.0, 0.9, 0.3],
	4: [1.6, 56.0, 1.0, 0.3], 5: [1.8, 36.0, 1.1, 0.3], 6: [2.0, 20.0, 1.2, 0.3],
}
const EPINGLE_KMH := 35.0      # plus lent (sur la terre) : la flèche de l'épingle (le chiffre reste 1)…
const EPINGLE_ANGLE := 140.0   # … ou un virage lent qui fait demi-tour

## La flèche d'un virage (Rallye.virages) : celle de l'épingle s'il est assez lent pour son sol (sur la
## glace, tout est lent : la vitesse se compare à celle de la terre) ou s'il fait demi-tour en note 1 ou 2.
static func glyphe(v: Dictionary) -> int:
	var surTerre := float(v.kmh) / sqrt(maxf(0.05, float(v.get("adh", 1.0))))
	if surTerre < EPINGLE_KMH or (float(v.get("angle", 0.0)) > EPINGLE_ANGLE and int(v.note) <= 2): return 0
	return int(v.note)


## Dessine la flèche `glyphe` (sens : 1 à droite, -1 à gauche ; le haut est l'avant) dans la boîte
## centrée en `centre`, de largeur `w` et de hauteur `h`, d'un trait `epais` ; `ombre` : un trait plus
## large dessous (alpha 0 : sans).
static func dessineFleche(ci: CanvasItem, centre: Vector2, w: float, h: float, glyphe: int, sens: int, couleur: Color, epais: float, ombre := Color(0, 0, 0, 0)) -> void:
	var spec: Array = FLECHES[clampi(glyphe, 0, 6)]
	var tige: float = spec[0]
	var pli := deg_to_rad(spec[1])
	var r: float = spec[2]
	var a0 := PI if sens > 0 else 0.0
	var pts := PackedVector2Array([Vector2.ZERO, Vector2(0, -tige)])
	for i in range(1, 19):
		var a := a0 + sens * pli * i / 18.0
		pts.append(Vector2(sens * r + r * cos(a), -tige + r * sin(a)))
	var cap := a0 + sens * pli + sens * PI / 2
	var dir := Vector2(cos(cap), sin(cap))
	pts.append(pts[pts.size() - 1] + dir * float(spec[3]))
	# la pointe a une taille fixe à l'arrivée : on l'ajoute après la mise à l'échelle
	var bb := Rect2(pts[0], Vector2.ZERO)
	for q in pts: bb = bb.expand(q)
	var tete := epais * 2.3
	var sc := minf((w - tete) / maxf(0.01, bb.size.x + 0.3), (h - tete) / maxf(0.01, bb.size.y + 0.3))
	var trace := PackedVector2Array()
	for q in pts: trace.append(centre + (q - bb.get_center()) * sc)
	var fin: Vector2 = trace[trace.size() - 1]
	var nrm := Vector2(-dir.y, dir.x)
	var pointe := PackedVector2Array([fin + dir * tete, fin - nrm * tete * 0.55, fin + nrm * tete * 0.55])
	if ombre.a > 0:
		ci.draw_polyline(trace, ombre, epais + maxf(2, epais * 0.5), true)
		ci.draw_colored_polygon(PackedVector2Array([fin + dir * (tete + epais * 0.3), fin - nrm * (tete * 0.55 + epais * 0.3), fin + nrm * (tete * 0.55 + epais * 0.3)]), ombre)
	ci.draw_polyline(trace, couleur, epais, true)
	ci.draw_colored_polygon(pointe, couleur)


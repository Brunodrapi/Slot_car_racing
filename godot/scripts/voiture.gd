## La voiture : la physique de js/car.js, ligne pour ligne.
##
## Les noms sont ceux du jeu web, à dessein : chaque calcul se relit à côté de son original. Les
## dégâts et les stands viennent de l'essai du jeu web (branche claude/degats-visuels) ; l'usure des
## pneus, éteinte dans le jeu web (USURE_ACTIVE), n'est pas portée.
##
## Tout se calcule en flottants 64 bits, comme JavaScript. Aucune grandeur physique ne passe par
## Vector2, qui est en simple précision dans Godot.
class_name Voiture
extends RefCounted

class Modele:
	var id: String
	var nom: String
	var vmax: float
	var accel: float
	var brake: float
	var grip: float
	var df: float
	var slide: float
	var laneK: float
	var frontDrive := 0.0  # fraction de la poussée aux roues avant
	var rearBias: float
	var cliff: float
	var slipPeak: float
	var wheelbase: float
	var length: float
	var width: float
	var zoom: float
	var drivers: int = 10
	var cat: String
	var aCourbe := false     # driveCurve : la poussée qui change avec la vitesse (certaines voitures)
	var dcFrom := 0.0
	var dcTo := 0.0
	var dcLow := 1.0
	var dcHigh := 1.0

	static func depuis(d: Dictionary) -> Modele:
		var m := Modele.new()
		for cle in ["vmax", "accel", "brake", "grip", "df", "slide", "laneK", "rearBias", "cliff", "slipPeak", "length", "width", "zoom"]:
			m.set(cle, d[cle])
		m.id = d.id
		m.nom = d.nom
		m.wheelbase = float(d.get("wheelbase", m.length * 0.6))
		m.frontDrive = float(d.get("frontDrive", 0.0))
		if d.has("drivers"): m.drivers = int(d.drivers)
		if d.has("cat"): m.cat = d.cat
		if d.has("dcFrom") and (d.dcFrom != 0 or d.dcTo != 0):
			m.aCourbe = true
			m.dcFrom = d.dcFrom; m.dcTo = d.dcTo; m.dcLow = d.dcLow; m.dcHigh = d.dcHigh
		return m

	func copie() -> Modele:
		var m := Modele.new()
		for p in get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				m.set(p.name, get(p.name))
		return m

	## js/cars.js, driveFactor.
	func driveFactor(speed: float) -> float:
		if not aCourbe:
			return 1.0
		var t := maxf(0, minf(1, (speed - dcFrom) / (dcTo - dcFrom)))
		return dcLow + (dcHigh - dcLow) * t * t * (3 - 2 * t)

# ---------- les constantes de js/car.js ----------
const KERB_ADHERENCE := 0.88
const BARRIERE := { rebond = 1.05, douceur = 9.0, pneus = 0.62, glisseRail = 0.78, glissePneus = 0.52, lacet = 0.35, seuil = 5.0 }
const BARRIERE_rebond := 1.05
const BARRIERE_douceur := 9.0
const BARRIERE_pneus := 0.62
const BARRIERE_glisseRail := 0.78
const BARRIERE_glissePneus := 0.52
const BARRIERE_lacet := 0.35
const BARRIERE_seuil := 5.0
const ARRET_LIBRE := 0.55

# ---------- les dégâts et les stands (js/car.js, essai des dégâts) ----------
## La tôle seule : un choc franc cabosse la voiture et lui coûte de la pointe et de la reprise,
## jusqu'à 35 % au maximum des dommages ; jamais d'adhérence. `abandon` : en solo seulement.
const DEGATS := { chocSeuil = 3.5, chocParVitesse = 0.018, vmax = 0.35 }
## Le rallye : la même tôle, mais la voiture abîmée perd plus de pointe et de reprise (Bruno : « plus
## pénalisants, ça doit impacter plus la vitesse ») — sur le croquis (tests/pointe.gd, GRIP_ABIME), à 45/100
## la spéciale coûte 11,5 s au lieu de 5, à 20/100 22 s au lieu de 9
const DEGATS_RALLYE := { vmax = 0.6 }
## LES ROUES TOUCHÉES (le rallye, la pointe) : un choc sur un coin de la caisse touche la roue qui y est, et
## la voiture se conduit moins bien (Bruno : « les dégâts pourraient-ils impacter aussi la conduite : le
## glissement, la capacité à tourner si la roue est impactée »). Chaque roue lit l'enfoncement de son coin, la
## moitié de celui de son flanc, un peu du nez ou de l'arrière (ROUES_ZONES, ROUE_PARTS ; les zones de
## zoneEnfonce : 0 le nez, 1 l'avant droit, 2 le flanc droit, 3 l'arrière droit, 4 l'arrière, 5 l'arrière
## gauche, 6 le flanc gauche, 7 l'avant gauche). En virage, la roue de l'extérieur porte la voiture
## (ROUE_EXTERIEUR de ce qu'on sent) : une roue avant touchée, le guide tient moins — la voiture tourne moins
## et part large (ROUE_AVANT, au plus) ; une roue arrière, l'arrière tient moins de côté — il glisse plus
## (ROUE_ARRIERE). Surtout dans les virages qui la chargent : l'avant gauche touché, les droites passent mal.
const ROUES_ZONES := [[7, 6, 0], [1, 2, 0], [5, 6, 4], [3, 2, 4]]   # avant gauche, avant droite, arrière gauche, arrière droite
const ROUE_PARTS := [1.0, 0.5, 0.4]       # le coin, le flanc, le bout
const ROUE_EXTERIEUR := 0.7
const ROUE_AVANT := 0.4
const ROUE_ARRIERE := 0.55
const FLANC_SEUIL := 6.0                 # m/s de rapprochement latéral avant qu'un coup de flanc ne casse
const ABANDON_VITESSE := 100.0 / 3.6     # m/s qui RENTRENT dans une protection : le moteur est détruit
const ABANDON_PNEUS := 0.8               # ce qu'un mur de pneus laisse passer, pour l'abandon (js/car.js)
const CHOC_SEUIL_USURE := 3.5            # USURE.chocSeuil, pour le dessin d'un choc sans dégâts
## La caisse en huit zones (le nez, les quatre coins, les deux flancs, l'arrière) : chaque choc
## enfonce la sienne et un peu ses voisines ; les dommages sont la zone la plus enfoncée.
const ENFONCE_zones := 8
const ENFONCE_creux := 0.011           # entre les deux essais : 0,015 partait trop vite, 0,0075 trop lentement (Bruno)
const ENFONCE_max := 0.3
const ENFONCE_voisines := 0.35
const ENFONCE_durete := [0.3, 0.6, 1.4, 0.6, 0.3, 0.6, 1.4, 0.6]
## L'arrêt au stand : la vitesse de la voie, la réparation (selon ce qu'il y a à réparer).
const STAND_vitesse := 22.0
const STAND_service := 3.2
const STAND_reparationBase := 1.5
const STAND_reparation := 6.5
const STAND_seuilArret := 3.0
const STAND_demiBoite := 9.0


## La zone de la caisse que touche un choc, (lx, ly) dans le repère de la voiture (zoneEnfonce).
static func zoneEnfonce(lx: float, ly: float) -> int:
	var n := ENFONCE_zones
	var px := -Piste.clamp_(lx * 1.8, -1, 1)
	var py := -Piste.clamp_(ly * 1.8, -1, 1)
	return ((int(roundf_js(atan2(py, px) / (2 * PI / n))) % n) + n) % n


## Math.round de JavaScript : le demi va vers +∞.
static func roundf_js(xx: float) -> float:
	return floorf(xx + 0.5)
const PHYS := { aimant = 0.0, ldK = 0.45, ldMin = 6.0, ff = 0.3, slip = 1.0, cliff = 1.0, steerRate = 6.0, yawK = 2.0, wLim = 0.95, selRate = 0.7, liftOff = 0.16, motricite = 1.25, drivePriority = 0.15, relax = 0.2, circle = 0.25 }
const PHYS_aimant := 0.0
const PHYS_ldK := 0.45
const PHYS_ldMin := 6.0
const PHYS_ff := 0.3
const PHYS_slip := 1.0
const PHYS_cliff := 1.0
const PHYS_steerRate := 6.0
const PHYS_yawK := 2.0
const PHYS_wLim := 0.95
const PHYS_selRate := 0.7
const PHYS_liftOff := 0.16
const PHYS_motricite := 1.25
const PHYS_drivePriority := 0.15
const PHYS_relax := 0.2
const PHYS_circle := 0.25
const LIGNE := { part = 0.5, aMin = 0.8, aMax = 6.0, vMax = 5.0 }
const LIGNE_part := 0.5
const LIGNE_aMin := 0.8
const LIGNE_aMax := 6.0
const LIGNE_vMax := 5.0
const FREIN_MIN := 0.5
const FREIN_MAX := 1.6
const MOTRICITE := { tauMontee = 0.22, tauRetour = 0.10, seuil = 0.12, perte = 0.38 }
const MOTRICITE_tauMontee := 0.22
const MOTRICITE_tauRetour := 0.10
const MOTRICITE_seuil := 0.12
const MOTRICITE_perte := 0.38
const GLISSADE := { rattrapage = true, seuilTravers = 0.15, freinTravers = 0.3 }
const GLISSADE_rattrapage := true
const GLISSADE_seuilTravers := 0.15
const GLISSADE_freinTravers := 0.3
const TRANSFERT_AV := 0.62
const RESSENTI := [[0.00, 0.62], [0.80, 1.30], [1.30, 2.50], [0.44, 0.87]]
const AIMANT := { k = 1.4, c = 1.0, devant = 0.0, max = 0.3, lache = 1.0, reprend = 0.5, derive = 1.3 }
const AIMANT_k := 1.4
const AIMANT_c := 1.0
const AIMANT_devant := 0.0
const AIMANT_max := 0.3
const AIMANT_lache := 1.0
const AIMANT_reprend := 0.5
const AIMANT_derive := 1.3
const AIDES_IA := { aimant = 1.0, ff = 0.3 }
const AIDES_IA_aimant := 1.0
const AIDES_IA_ff := 0.3
const AI_GLISSE := [0.28, 0.55]
const AI_USAGE := 0.8

var track: Piste
var cls: Modele
var gripBoost := 1.0
var terre := false            # le rallye (Rallye) : la route est de terre
var freinRatio := 1.0
var pneus := {}              # GRIP RALLYE : les pneus du joueur (Rallye.PNEUS, surface → facteur d'adhérence) ; vide : rien ne change
var pneusAccel := {}         # … et leur accélération, surface par surface (Rallye.PNEUS[…].accel) ; vide : rien ne change

var s := 0.0
var lat := 0.0
var x := 0.0
var y := 0.0
var th := 0.0
var v := 0.0
var vl := 0.0
var w := 0.0
var delta := 0.0
var beta := 0.0
var usage := 0.0
var Ff := 0.0
var Fr := 0.0
var alphaF := 0.0
var alphaR := 0.0
var slide := 0.0
var patine := 0.0
var glisseArr := 0.0
var patineFx := 0.0
var ressenti := 0.0
var surKerb := false
var herbe := false          # state === 'grass'
var grassT := 0.0
var rejoined := 0
var crashes := 0
var engineCut := 0.0
var engineStopped := false
var barrierHits := 0
var lastImpact := 0.0       # la vitesse du dernier choc, pour le son et la secousse
var sel := 0.0
var selS := 0.0
var selV := 0.0
var laneTarget := 0.0
var started := false
var checkpoint := false
var lap := 0
var lapTimes: Array[float] = []
var lapSale := false
var bestLap := -1.0
var lapStart := 0.0
var penaliteDepart := 0.0   # le rallye en ligne : le temps de l'assistance d'avant, compté dans le chrono de la spéciale
var inters := PackedFloat64Array()   # GRIP RALLYE, la spéciale : les temps aux intermédiaires (Piste.intermediaires)
var throttle := 0.0
var offT := 0.0
var braking := false

# La course (js/car.js, constructeur) : qui conduit, sa place, ses temps.
var nom := ""
var numero := 1
var livery := 0
var livree := 0
var isPlayer := false
var skill := 0.5
var finished := false
var finishTime := -1.0
var fautes := 0
var repris := 0.0
var sortieS0 := NAN        # null en JavaScript
var sortieT := 0.0
var sortieI := 0
var lapOk: Array[bool] = []
var bestLapBrut := -1.0
var blueFlag := false
var draft := false
var gridLat := NAN         # null en JavaScript : la place sur la grille, tenue jusqu'au départ
var passSide := 0
var passTimer := 0.0
var blocker: Voiture = null
var voisin: Voiture = null
var aiTimer := 0.0
var aiNoise := 0.0
var aiAllow := INF
var aiLeve := false
var aiDriven := false
var fantome := false
var accroche := true
var ecartAv := NAN
var aimantF := 0.0
var hasard: Hasard = null
# En ligne (js/net-drive.js) : la place dans la grille des humains (-1 pour l'IA), une voiture tenue
# par un autre écran, le dernier numéro d'état reçu. Les stands, l'usure et les dégâts n'existent
# pas encore ici : jamais aux stands, pneus neufs, carrosserie intacte — sur le fil comme ailleurs.
var human := -1
var netRemote := false
var netSeq := 0
var inPit := false
var damage := 0.0           # 0 = intacte, 1 = épave : l'enfoncement de la zone la plus touchée
var tyre := 1.0
# Les dégâts (essai) : `degats` est le réglage de la tôle (DEGATS, et `abandon`), ou vide si la
# course n'en a pas. `chocs` : les chocs de l'image, pour le dessin seulement — le rendu les vide.
var degats := {}
var enfoncement := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])   # Float32Array dans le jeu web : même arrondi
var chocs: Array = []
var reculChoc := 0
var grosChocFatal := false
var abandon := false
var abandonT := 0.0
var pitsDone := 0
var pitAsk := false         # l'intention ; la ligne reste `sel`
var pitState := ""          # "" | "voie" | "arret"
var pitServi := false
var pitT := 0.0
var pitT0 := 0.0
# GRIP RALLYE, LA POINTE AIMANTÉE (Rallye, _pointe) : la pointe avant tenue sur la trajectoire comme le
# guide d'une voiture de slot, la caisse libre derrière elle
var pointe := false
var derive := 0.0            # l'angle de la caisse sur sa trajectoire (rad ; > 0 : tournée à droite)
var ecartPointe := 0.0       # l'écart gardé entre la ligne visée et la trajectoire (départ, glissade, reprise)
var ecartV := 0.0            # à quelle vitesse il se résorbe (m/s)
var glissePointe := 0.0      # de combien la pointe a glissé, le guide dépassé (m)
var large := 0.0             # le temps passé le guide dépassé, à élargir
var ecartNez := 0.0          # où est la pointe par rapport à la ligne visée (m)
var latPointe := 0.0         # où est la pointe, en travers de la piste
var grillePointe := true     # la pointe suivait la place sur la grille
var chargePointe := 0.0      # ce que le guide retient (m/s²)
var decroche := 0.0          # > 0 : la pointe a décroché depuis tant de secondes
# GRIP RALLYE, L'ALTITUDE ET LES SAUTS (Piste.alt, Rallye.GRAVITE) : la hauteur de la voiture (m, celle de la
# route quand elle y roule), sa vitesse verticale (m/s), en l'air ou pas, depuis combien de temps
var z := 0.0
var vz := 0.0
var enLair := false
var vol := 0.0
var sauts := 0               # combien de fois elle a décollé
var atterrissage := 0.0      # la vitesse du dernier atterrissage, vers la route (m/s), pour le son et la secousse
var atterrissages := 0       # combien de fois elle est retombée
var freinMain := false       # le pilote tire le frein à main (les roues arrière bloquent)
var freinMainFait := false   # … il l'a tiré pour ce virage
var freinMainT := 0.0        # … depuis tant de secondes
var decroches := 0           # combien de fois
var glisseAvant := false     # la pointe glissait au pas d'avant (la ligne visée ne revient pas pendant ce temps)
var manoeuvre := false       # décrochée en travers ou à l'envers : le pilote la remet dans l'axe, sur place
var manoeuvreSens := 0.0     # … en marche arrière (-1) ou avant (1) ; il change de sens s'il touche un mur
var bloqueT := 0.0           # coincée, gaz ouverts, depuis tant de secondes
var objetsTouches := 0       # les arbres, rochers, troncs percutés (ObjetsRallye)
var chutes := 0              # les ravins, les lacs où elle est tombée (Course._chute)
var bornesFauchees := 0      # les bornes renversées (ObjetsRallye.BORNE : un petit bruit, pas un choc)
var congeres := 0            # les congères qu'elle a traversées (ObjetsRallye.CONGERE, défaites)
var neiges := 0              # la neige qui vole d'une congère, traversée ou écornée (Effets)…
var congereForce := 0.0      # … la dernière : la force de son splash (0 au pas, 1 lancée)…
var congereX := 0.0          # … et où était la congère
var congereY := 0.0
var splashs := 0             # la neige plein l'écran et le « fouf » (NeigeEcran) : au plus un tous les CONGERE_NOUVELLE
var _splashT := 1.0          # depuis le dernier (s)…
var _splashF := 0.0          # … et sa force
var _frotteT := 1.0          # depuis qu'elle ne s'est plus frottée à une congère (s)
var _dt := 1.0 / 120.0       # le pas en cours (update)
var reculT := 0.0            # le nez contre un obstacle : il recule encore tant de secondes…
var manoeuvreCap := NAN      # … et repartira dans cette direction (de biais, l'obstacle à côté)
var chocNx := 0.0            # la normale du dernier choc (vers la voiture)
var chocNy := 0.0


func _init(piste: Piste, modele: Modele, s0: float, lat0: float, h: Hasard = null) -> void:
	track = piste
	cls = modele
	hasard = h
	# Le constructeur de car.js pose la voiture sans tout remettre à zéro (place le fait ensuite).
	var P := piste.pos2(s0, lat0)
	s = s0; lat = lat0; x = P[0]; y = P[1]; th = piste.headingAt(s0)
	aiTimer = (h.random() if h else 0.0) * 0.15
	if h == null:
		place(s0, lat0, 0)


## Les aides de pilotage : le joueur n'a pas d'aimant, l'IA si.
func _aimant() -> float:
	return 0.0 if isPlayer else AIDES_IA_aimant


## Une voiture cabossée traîne : de la pointe et de la reprise ; jamais de l'adhérence sur un circuit (au
## rallye, les roues touchées tiennent moins : roue, ROUE_AVANT, ROUE_ARRIERE).
func damageFactor() -> float:
	return 1.0 - float(degats.vmax) * damage if not degats.is_empty() else 1.0


## Combien une roue est touchée (0 : intacte, 1 : son coin enfoncé au plus) — ROUES_ZONES : 0 avant gauche,
## 1 avant droite, 2 arrière gauche, 3 arrière droite.
func roue(k: int) -> float:
	var m := 0.0
	for j in 3: m = maxf(m, enfoncement[ROUES_ZONES[k][j]] * ROUE_PARTS[j])
	return Piste.clamp_(m / ENFONCE_max, 0, 1)


## Un choc qui enfonce la caisse : (nx, ny) la direction dans laquelle la tôle rentre, dans le
## monde ; `force` les m/s au-delà du seuil.
func _enfonce(nx: float, ny: float, force: float) -> void:
	if not (force > 0): return
	var cs := cos(th)
	var sn := sin(th)
	var lx := nx * cs + ny * sn
	var ly := -nx * sn + ny * cs
	var k := Voiture.zoneEnfonce(lx, ly)
	var creux := ENFONCE_creux * force
	for zp in [[k, 1.0], [(k + 1) % ENFONCE_zones, ENFONCE_voisines], [(k + ENFONCE_zones - 1) % ENFONCE_zones, ENFONCE_voisines]]:
		var z: int = zp[0]
		enfoncement[z] = minf(ENFONCE_max, enfoncement[z] + creux * zp[1] * ENFONCE_durete[z])
	var m := 0.0
	for e in enfoncement: m = maxf(m, e)
	damage = Piste.clamp_(m / ENFONCE_max, 0, 1)
	# plus de vie : c'est l'abandon, contre un mur comme contre une voiture
	# (en ligne, seul l'écran qui pilote la voiture le décide : les autres l'apprennent par le réseau)
	if damage >= 1 and degats.get("abandon", false) and not abandon and not netRemote: _abandonne()


## L'abandon : le moteur ne repartira plus (l'écran ABANDON, l'épave).
func _abandonne() -> void:
	# une voiture arrivée est classée : un choc pendant son tour au ralenti ne la fait plus abandonner
	if finished: return
	abandon = true; damage = 1.0; enfoncement.fill(ENFONCE_max)
	engineCut = INF; engineStopped = true


## Un choc, pour ce qui se voit (le dessin le lit puis vide la liste) : dans le repère de la voiture.
func noteChocFatal(vitesse: float, pneus: bool) -> void:
	# Le dessin amortit le choc sur pneus à 55 %, le seuil d'abandon à ABANDON_PNEUS.
	grosChocFatal = vitesse >= ABANDON_VITESSE * (0.55 / ABANDON_PNEUS if pneus else 1.0)


func _marque(nx: float, ny: float, vitesse: float, frotte: float, sorte: String, epave := false) -> void:
	if epave: noteChocFatal(vitesse, sorte == "tyres")
	if chocs.size() >= 12 or fantome: return
	var cs := cos(th)
	var sn := sin(th)
	chocs.append({ nx = nx * cs + ny * sn, ny = -nx * sn + ny * cs, v = vitesse, frotte = frotte, sorte = sorte, epave = epave })


func cornerSpeed(kk: float) -> float:
	return Voiture.cornerSpeedFor(cls, kk, gripBoost)


static func cornerSpeedFor(c: Modele, kk: float, boost: float = 1.0) -> float:
	if kk < 1e-5:
		return INF
	var g := c.grip * boost
	var capped := sqrt(2.8 * g / kk)
	if kk - c.df > 1e-6:
		return minf(sqrt(g / (kk - c.df)), capped)
	return capped


func progress() -> float:
	return (lap - (0 if started else 1)) * track.length + track.wrap_(s)


## Hors de la chaussée mais sur un dégagement asphalté (car.runoffAsphalt) : la voiture y garde
## son adhérence, et le son comme la fumée sont ceux de la route. Les effets et le son la
## demandaient ; elle manquait, et chaque sortie de piste les arrêtait sur une erreur.
func runoffAsphalt() -> bool:
	if terre: return false
	return track.runoffAsphaltAt(s, lat)


func place(s0: float, lat0: float, v0: float) -> void:
	var T := track
	var P := T.pos2(s0, lat0)
	s = T.wrap_(s0); lat = lat0; x = P[0]; y = P[1]; th = T.headingAt(s0)
	v = v0; vl = 0; w = 0; delta = 0; beta = 0; usage = 0; slide = 0; ressenti = 0; Ff = 0; Fr = 0
	selS = sel; selV = 0; accroche = true; aimantF = 0; ecartAv = NAN
	patine = 0; patineFx = 0; glisseArr = 0
	engineCut = 0; engineStopped = false
	z = T.altAt(s); vz = 0; enLair = false; vol = 0


static func wrapAngle(a: float) -> float:
	while a > PI: a -= 2 * PI
	while a < -PI: a += 2 * PI
	return a


static func smoothstep_(xx: float, a: float, b: float) -> float:
	var t := Piste.clamp_((xx - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


static func sgn(xx: float) -> float:
	return 1.0 if xx > 0 else (-1.0 if xx < 0 else 0.0)


## `Math.sign(this.v || 1)` : la vitesse nulle compte comme une marche avant.
func _dir() -> float:
	return 1.0 if v == 0.0 else sgn(v)


func gripAt(vv: float) -> float:
	var g := cls.grip * gripBoost
	return g + minf(cls.df * vv * vv, g * 1.8)


func speed() -> float:
	return Piste.hypot(v, vl)


func _advance(dss: float, raceTime: float) -> void:
	var T := track
	var before := T.wrap_(s)
	var after := before + dss
	if finished:
		s = T.wrap_(after)
		return
	# GRIP RALLYE, LA SPÉCIALE (Piste.ouverte) : pas de tour. Le chrono part sur la ligne de départ, note
	# chaque intermédiaire, s'arrête sur la ligne d'arrivée — c'est le seul « tour », celui de la spéciale.
	if T.ouverte:
		if not started:
			if before < T.depart and after >= T.depart:
				started = true; lapSale = false; lapStart = raceTime
		elif lap == 0:
			for si in T.intermediaires:
				if before < si and after >= si and inters.size() < T.intermediaires.size(): inters.append(raceTime - lapStart + penaliteDepart)
			if before < T.arrivee and after >= T.arrivee:
				var lt := raceTime - lapStart + penaliteDepart
				lapTimes.append(lt)
				lapOk.append(not lapSale)
				if not lapSale and (bestLap < 0 or lt < bestLap): bestLap = lt
				if bestLapBrut < 0 or lt < bestLapBrut: bestLapBrut = lt
				lap += 1
				# l'heure de l'arrivée (en ligne, l'hôte en tire celle de l'arrivée : NetDrive, finishTime)
				lapStart = raceTime
		s = T.wrap_(after)
		return
	if before < T.length / 2 and after >= T.length / 2:
		checkpoint = true
	if after >= T.length:
		if not checkpoint and started:
			s = T.wrap_(after)
			return
		checkpoint = false
		if started:
			var lt := raceTime - lapStart
			lapTimes.append(lt)
			lapOk.append(not lapSale)
			if not lapSale and (bestLap < 0 or lt < bestLap):
				bestLap = lt
			if bestLapBrut < 0 or lt < bestLapBrut:
				bestLapBrut = lt
			lap += 1
			lapSale = false
		else:
			started = true
			lapSale = false
		lapStart = raceTime
	s = T.wrap_(after)


func _desiredCurvature() -> float:
	var T := track
	var sp := maxf(0, v)
	var Ld := Piste.clamp_(PHYS_ldK * sp + 4, PHYS_ldMin, 45) * (Rallye.VISEE if terre else 1.0)
	var sAhead := s + Ld
	var latT := gridLat if not is_nan(gridLat) else T.targetLat(sAhead, selS)
	var P := T.pos2(sAhead, latT)
	var dx := P[0] - x
	var dy := P[1] - y
	var dist := Piste.hypot(dx, dy)
	if dist == 0.0: dist = 1e-6
	var alpha := wrapAngle(atan2(dy, dx) - th)
	if absf(alpha) > PI / 2:
		return sgn(alpha) * 0.25
	var kPursuit := 2 * sin(alpha) / dist
	var ff: float = Rallye.FF if terre else PHYS_ff
	# sur la terre, la courbure qui arrive dans Rallye.ANTICIP secondes : on tourne avant le virage
	var kFF := T.lineCurv(s + Ld * 0.4 + (sp * Rallye.ANTICIP if terre else 0.0), selS) if ff else 0.0
	return Piste.clamp_(kPursuit + ff * kFF, -0.25, 0.25)


func _leaveTrack() -> void:
	if herbe:
		return
	herbe = true; grassT = 0; crashes += 1
	# le rallye n'a pas de limites de piste : sortir de la route coûte déjà assez de temps
	if terre: return
	if not finished: fautes += 1
	lapSale = true


func _barrierContact(fx: float, fy: float, fth: float, raceTime: float) -> bool:
	var T := track
	var hit := T.barrierHit(self, fx, fy, fth)
	if hit.is_empty():
		return false
	var hnx := hit[1]
	var hny := hit[2]
	var b := int(hit[4])
	var vx := v * cos(th) + vl * sin(th)
	var vy := v * sin(th) - vl * cos(th)
	var pneus := T.b_pneus[b] == 1
	x = fx + (x - fx) * hit[0] + hnx * (hit[3] + .035)
	y = fy + (y - fy) * hit[0] + hny * (hit[3] + .035)
	th = wrapAngle(fth + wrapAngle(th - fth) * hit[0])
	_choc(hnx, hny, vx, vy, pneus, "tyres" if pneus else "rail", raceTime)
	return true


## GRIP RALLYE : un arbre, un rocher, un tronc au bord de la spéciale (ObjetsRallye) se percute comme une
## protection : la voiture sortie de l'objet, le rebond, le moteur calé, les bosses, l'abandon.
func _objetContact(raceTime: float) -> bool:
	var O := track.objets
	if O == null: return false
	var hit := O.contact(x, y, th, cls.length, cls.width)
	# une borne ne fait pas mur : la voiture la fauche et continue (puis ce qu'il y aurait derrière) ; une
	# congère non plus : elle la traverse, freinée, et la défait (elles se chevauchent : quelques-unes au plus)
	var n := 0
	while not hit.is_empty() and n < 4:
		var so := O.sorte[int(hit[3])]
		if so == ObjetsRallye.BORNE: _fauche(O, int(hit[3]), hit[0], hit[1])
		elif so == ObjetsRallye.CONGERE: _congere(O, int(hit[3]), hit, n == 0)
		else: break
		n += 1
		hit = O.contact(x, y, th, cls.length, cls.width)
	if hit.is_empty() or O.sorte[int(hit[3])] == ObjetsRallye.BORNE or O.sorte[int(hit[3])] == ObjetsRallye.CONGERE: return false
	var hnx := hit[0]
	var hny := hit[1]
	var vx := v * cos(th) + vl * sin(th)
	var vy := v * sin(th) - vl * cos(th)
	x += hnx * (hit[2] + .035)
	y += hny * (hit[2] + .035)
	if not engineStopped and -vx * hnx - vy * hny > 1.0: objetsTouches += 1
	_choc(hnx, hny, vx, vy, O.mou(int(hit[3])), O.matiere(int(hit[3])), raceTime)
	return true


## Une borne fauchée (Bruno : « les petits plots sur le côté de la route sont trop violents ») : elle tombe
## dans le sens où la voiture roule ; la voiture y laisse ObjetsRallye.BORNE_ELAN de sa vitesse et une
## éraflure (BORNE_TOLE), sans rebond, sans caler, sans que la pointe décroche. (hnx, hny) : de la borne
## vers la voiture.
func _fauche(O: ObjetsRallye, id: int, hnx: float, hny: float) -> void:
	var vx := v * cos(th) + vl * sin(th)
	var vy := v * sin(th) - vl * cos(th)
	var sp := Piste.hypot(vx, vy)
	O.fauche(id, atan2(vy, vx) if sp > 0.5 else atan2(-hny, -hnx))
	if fantome: return
	bornesFauchees += 1
	v *= 1 - ObjetsRallye.BORNE_ELAN; vl *= 1 - ObjetsRallye.BORNE_ELAN
	if not degats.is_empty() and not engineStopped: _enfonce(hnx, hny, sp * ObjetsRallye.BORNE_TOLE)


## Une congère (le décor « neige ») : on y entre sans rien casser (Bruno : « il faut qu'il ralentisse beaucoup,
## que ça fasse un gros splash de neige qui remplisse l'écran, mais pas de dégât »), et elle est défaite
## (« quand on rentre dedans, ça doit supprimer la congère ») : la voiture qui y entre de biais (plus de
## ObjetsRallye.CONGERE_ANGLE) y laisse jusqu'à CONGERE_PLONGEE de sa vitesse (de face ; 15 % à peine de
## biais), et la neige tassée retient presque tout ce qui y entre (CONGERE_RETIENT) : elle ne file pas loin
## derrière. Frôlée, elle tient : la voiture glisse le long de la rangée, freinée (CONGERE_FREIN) tant qu'elle
## s'y frotte. Le splash suit la vitesse (« à faible vitesse, pas de splash ») : rien sous CONGERE_SPLASH[0]
## km/h, le plus gros à CONGERE_SPLASH[1]. Ni tôle, ni moteur calé, ni abandon, et la pointe ne décroche pas.
## Le fantôme (de l'entraînement) ne la défait pas : il glisse le long, sans splash. `premiere` : une fois par pas.
func _congere(O: ObjetsRallye, id: int, hit: PackedFloat64Array, premiere: bool) -> void:
	var hnx := hit[0]
	var hny := hit[1]
	var cs := cos(th)
	var sn := sin(th)
	var vx := v * cs + vl * sn
	var vy := v * sn - vl * cs
	var sp := Piste.hypot(vx, vy)
	var impact := maxf(0, -vx * hnx - vy * hny)
	var face := clampf(0.3 + impact / 8.0, 0, 1)
	var garde := 1.0
	var nouvelle := _frotteT > ObjetsRallye.CONGERE_NOUVELLE
	var entre := not fantome and impact > 0.2 and impact > sp * sin(ObjetsRallye.CONGERE_ANGLE)
	if entre:
		# elle y entre : la congère est défaite
		garde = 1 - ObjetsRallye.CONGERE_PLONGEE * face
		impact *= ObjetsRallye.CONGERE_RETIENT
		vx += hnx * impact; vy += hny * impact
		w *= 0.7
		O.fauche(id, atan2(vy, vx) if sp > 0.5 else atan2(-hny, -hnx))
		congeres += 1
	else:
		# frôlée : elle tient ; la voiture en est sortie, sans rebond, et glisse le long
		x += hnx * (hit[2] + .035)
		y += hny * (hit[2] + .035)
		vx += hnx * impact; vy += hny * impact
		if premiere: garde = exp(-ObjetsRallye.CONGERE_FREIN * _dt)
		if nouvelle and not fantome: garde *= 1 - ObjetsRallye.CONGERE_PLONGEE * face
		_frotteT = 0.0
	vx *= garde; vy *= garde
	v = vx * cs + vy * sn
	vl = vx * sn - vy * cs
	if fantome or not (entre or nouvelle): return
	# la neige qui vole (Effets), et le splash à l'écran (NeigeEcran) : selon la vitesse
	var S: Array = ObjetsRallye.CONGERE_SPLASH
	congereForce = clampf((sp * 3.6 - float(S[0])) / (float(S[1]) - float(S[0])), 0, 1) * (0.55 + 0.45 * face)
	congereX = O.x[id]
	congereY = O.y[id]
	neiges += 1
	# (le long d'une rangée : un nouveau splash au plus tous les CONGERE_NOUVELLE, sauf s'il est bien plus gros —
	# frôlée d'abord, puis prise de face)
	if congereForce > 0 and (_splashT > ObjetsRallye.CONGERE_NOUVELLE or congereForce > _splashF + 0.15):
		splashs += 1
		_splashT = 0.0
		_splashF = congereForce


## Le choc contre ce qui ne bouge pas (une protection, un objet) : (hnx, hny) la normale vers la voiture,
## (vx, vy) sa vitesse avant le choc.
func _choc(hnx: float, hny: float, vx: float, vy: float, pneus: bool, sorte: String, raceTime: float) -> void:
	var T := track
	chocNx = hnx; chocNy = hny
	var impact := maxf(0, -vx * hnx - vy * hny)
	var tx := -hny
	var ty := hnx
	var vt := vx * tx + vy * ty
	var rendu: float = impact * BARRIERE_rebond * exp(-impact / BARRIERE_douceur) * (BARRIERE_pneus if pneus else 1.0)
	var glisse: float = vt * (BARRIERE_glissePneus if pneus else BARRIERE_glisseRail)
	var wx := hnx * rendu + tx * glisse
	var wy := hny * rendu + ty * glisse
	var cs := cos(th)
	var sn := sin(th)
	v = wx * cs + wy * sn; vl = wx * sn - wy * cs
	w *= BARRIERE_lacet; Ff = 0; Fr = 0
	slide = 0; patine = 0; patineFx = 0; throttle = 0; braking = false
	var fatal := false
	if not engineStopped:
		var effective := impact * (.55 if pneus else 1.0)
		barrierHits += 1
		lastImpact = impact
		if impact > BARRIERE_seuil:
			engineCut = Piste.clamp_(.25 + 2 * pow(effective / 20, 2), .25, 5)
			engineStopped = true
		_leaveTrack()
		if not degats.is_empty():
			var etait := abandon
			_enfonce(hnx, hny, effective - float(degats.chocSeuil))
			# l'abandon : 100 km/h qui rentrent dans un mur (les pneus n'en retiennent qu'un cinquième),
			# ou la vie à zéro (_enfonce) ; le moteur ne repartira plus
			if degats.get("abandon", false) and not abandon and not netRemote and impact * (ABANDON_PNEUS if pneus else 1.0) >= ABANDON_VITESSE:
				_abandonne()
			fatal = abandon and not etait
	_marque(hnx, hny, impact * (.55 if pneus else 1.0), absf(vt), sorte, fatal)
	var pr := T.project(x, y, s, 30)
	var dss := T.diff(s, pr[0])
	if raceTime >= 0 and dss > 0 and dss < 6:
		_advance(dss, raceTime)
	else:
		s = pr[0]
	lat = pr[2]


## Un pas de physique. `raceTime` négatif : hors course (pas de comptage des tours).
func update(dt: float, throttleIn: float, raceTime: float) -> void:
	var T := track
	var c := cls
	_dt = dt
	_splashT += dt
	_frotteT += dt
	if abandon: abandonT += dt
	var wasStopped := engineStopped
	engineCut = maxf(0, engineCut - dt)
	engineStopped = engineCut > 1e-6
	if wasStopped and not engineStopped and not pointe:
		th = T.headingAt(s); delta = 0; Ff = 0; Fr = 0
	var thr := throttleIn
	# --- la voie des stands (js/car.js) : AVANT l'accélérateur, qui commande aussi le freinage ---
	# On y est quand on l'a demandée ET qu'on est dans sa portion de circuit ; il suffit de
	# s'arrêter dans la zone. Les stands n'existent qu'avec les dégâts.
	var zone := T.pitAt(s) if not degats.is_empty() else {}
	inPit = not zone.is_empty() and (pitAsk or pitState != "")
	if inPit:
		if pitState == "": pitState = "voie"
		if pitState == "voie" and not pitServi and zone.dansZone and absf(v) < STAND_seuilArret:
			pitState = "arret"
			pitT = STAND_reparationBase + STAND_reparation * damage
			pitT0 = pitT
	elif pitState == "voie" and zone.is_empty():
		# sorti de la voie : la demande s'éteint avec la sortie
		pitState = ""
		pitAsk = false
	if zone.is_empty(): pitServi = false
	# dans la voie, l'IA freine pour la zone comme pour un virage ; le joueur se conduit lui-même
	if inPit and aiDriven:
		if pitState == "voie" and float(zone.boite) < 0 and not pitServi:
			var reste := maxf(0, -float(zone.boite))
			var vCible := minf(STAND_vitesse, sqrt(2 * c.brake * 0.8 * reste))
			thr = 1.0 if v < vCible * 0.92 else 0.0
		elif pitState == "voie":
			thr = 1.0 if v < STAND_vitesse * 0.95 else 0.0
		else:
			thr = 0.0
	if inPit and pitState != "arret" and v > STAND_vitesse: thr = 0.0
	if pitState == "arret":
		pitT -= dt
		v = 0; vl = 0; w = 0
		if pitT <= 0:
			tyre = 1; damage = 0; enfoncement.fill(0); pitsDone += 1
			pitState = "voie"
			pitAsk = false
			pitServi = true
	var cible := -1.0
	if aiDriven and not finished and not abandon and not inPit and not T.freinagesIA.is_empty():
		cible = T.freinagesIA[T.idx(s)]
	if engineStopped or (cible >= 0 and v > cible): thr = 0
	thr = Piste.clamp_(thr, 0, 1)
	throttle = thr
	offT = 0.0 if thr != 0.0 else offT + dt
	braking = v > 2 and (v > cible if cible >= 0 else thr == 0.0 and offT > 0.05)
	var hwLs := T.hwLeftAt(s)
	var hwRs := T.hwRightAt(s)
	var kb := T.kerbAt(s)
	var marge := c.width * 0.3
	# dans la voie des stands on est hors de la piste sans être hors piste : ni gravier, ni faute
	var horsRoute := not inPit and (lat > hwLs + marge or lat < -(hwRs + marge))
	var off := not inPit and (lat > hwLs + kb + marge or lat < -(hwRs + kb + marge))
	# sur la terre (le rallye), les dégagements sont de l'herbe : hors de la route, tout est meuble
	var loose := off and (terre or not T.runoffAsphaltAt(s, lat))
	# en l'air, ni herbe ni sortie : on verra où elle retombe
	if enLair: off = false; loose = false
	surKerb = horsRoute and not off
	if off: _leaveTrack()
	if not off and not engineStopped: herbe = false
	if herbe: grassT += dt
	# la pointe aimantée (le rallye) : sa propre physique, la voiture ne quitte la ligne qu'en décrochant
	if pointe:
		_pointe(dt, thr, raceTime, loose)
		return
	if grassT > 8 and not engineStopped:
		var edge := Piste.clamp_(lat, -(T.hwRightAt(s) - c.width), T.hwLeftAt(s) - c.width)
		place(s, edge, minf(8, absf(v)))
		herbe = false; grassT = 0; rejoined += 1
		return
	if engineStopped:
		var frein := exp(-dt / ARRET_LIBRE)
		v *= frein; vl *= frein; w *= frein
		if absf(v) < 0.05: v = 0
		if absf(vl) < 0.05: vl = 0
		if absf(w) < 0.02: w = 0
		th = wrapAngle(th + w * dt)
		var cs0 := cos(th)
		var sn0 := sin(th)
		var ax0 := x
		var ay0 := y
		var ath0 := th
		x += (v * cs0 + vl * sn0) * dt
		y += (v * sn0 - vl * cs0) * dt
		if (T.nBarrieres and _barrierContact(ax0, ay0, ath0, raceTime)) or (T.objets != null and _objetContact(raceTime)):
			return
		var prc := T.project(x, y, s, 30)
		if absf(T.diff(s, prc[0])) < 6:
			s = prc[0]; lat = prc[2]
		return
	var surface := 0.42 if loose else (KERB_ADHERENCE if surKerb else 1.0)
	# sur la terre, la route entière (vibreurs recouverts) ; hors de la route, l'adhérence d'un circuit
	if terre: surface = Rallye.HORS_ROUTE / maxf(1e-3, Rallye.GRIP) if loose else T.adherencePneus(s, pneus)
	var L := c.length * 0.6
	var a := L / 2
	var b := L / 2
	var kk := pow(0.28 * c.length, 2) * (5 / c.laneK)
	var enTravers: bool = GLISSADE_rattrapage and absf(beta) > GLISSADE_seuilTravers
	var brakeFrac: float = 0.0 if thr != 0.0 else Piste.clamp_(offT / 0.1, 0, 1) * (GLISSADE_freinTravers if enTravers else 1.0)
	var vv := maxf(3, absf(v))
	var peak: float = c.slipPeak * PHYS_slip * (Rallye.PIC if terre else 1.0)
	var motricite: float = PHYS_motricite * (Rallye.MOTRICITE if terre else 1.0)
	var perte: float = Rallye.PERTE if terre else MOTRICITE_perte
	var gTot := gripAt(absf(v)) * surface
	var kDes := _desiredCurvature()
	if GLISSADE_rattrapage and (absf(alphaR) > peak or absf(alphaF) > peak):
		var kLigne := T.lineCurv(s + 3, selS)
		if sgn(kDes) == sgn(kLigne) and absf(kDes) > absf(kLigne):
			kDes = kLigne
	var wLim: float = PHYS_wLim * gTot / vv
	var wDes := Piste.clamp_(v * kDes, -wLim, wLim)
	var gAxle := gTot * 0.5 / minf(1, c.rearBias)
	var ayFront := v * v * kDes * 0.5
	var aFff := peak * ayFront / maxf(1e-3, gAxle)
	var aFdes := Piste.clamp_(aFff + PHYS_yawK * peak * (wDes - w), -peak * 1.3, peak * 1.3)
	var ufront := (vl - a * w) / vv
	var steerTarget := atan(tan(aFdes) - ufront * _dir())
	var dMax := Rallye.BRAQUAGE if terre else 0.5
	var rate: float = PHYS_steerRate
	delta += Piste.clamp_(Piste.clamp_(steerTarget, -dMax, dMax) - delta, -rate * dt, rate * dt)
	usage = v * v * absf(kDes) / maxf(1e-3, gTot)
	var aF := atan((vl - a * w + v * tan(delta)) / vv)
	var aR := atan((vl + b * w) / vv)
	var base := gAxle
	var chute: float = c.cliff * PHYS_cliff * (Rallye.CHUTE if terre else 1.0)
	var cliffF: float = 1 - chute * smoothstep_(absf(aF), peak * 1.5, peak * 5)
	var cliffR: float = 1 - chute * smoothstep_(absf(aR), peak * 1.5, peak * 5)
	var dmg := damageFactor()
	var vmax := c.vmax * dmg * (1.05 if draft else 1.0)
	var accDem := thr * c.accel * c.driveFactor(maxf(0, v)) * dmg * maxf(0, 1 - pow(maxf(0, v) / vmax, 2.5)) * (1.08 if draft else 1.0) if thr != 0.0 else 0.0
	if cible >= 0: brakeFrac = 1.0 if braking else 0.0
	var transfert: float = PHYS_liftOff * brakeFrac * Piste.clamp_(freinRatio if freinRatio != 0.0 else 1.0, FREIN_MIN, FREIN_MAX)
	var gF := base * cliffF * (1 + transfert * TRANSFERT_AV)
	var gArrBrut := base * c.rearBias * (Rallye.ARRIERE if terre else 1.0) * (1 - transfert)
	var latPris := minf(1, absf(aR) / peak)
	var longDispo: float = gArrBrut * motricite * sqrt(maxf(0, 1 - latPris * latPris))
	var qy := Piste.clamp_(aR / peak, -1, 1)
	var qx: float = accDem / maxf(1e-3, gArrBrut * cliffR * motricite)
	var share := 1.0 if loose else 1 / maxf(1, Piste.hypot(qx, qy))
	var sature: float = 0.0 if loose or accDem <= 0 else Piste.clamp_((1 - share) / MOTRICITE_seuil, 0, 1)
	var tau: float = MOTRICITE_tauMontee if sature > glisseArr else MOTRICITE_tauRetour
	glisseArr += (sature - glisseArr) * (1 - exp(-dt / tau))
	var priority: float = PHYS_drivePriority
	var safeDrive := minf(accDem, longDispo * cliffR)
	var accReel := accDem if loose else safeDrive * (1 - priority) + accDem * share * priority
	patine = 0.0 if loose or accDem <= 0 else Piste.clamp_(1 - accReel / accDem, 0, 1)
	var spinFx := Piste.clamp_(1 - accReel / accDem, 0, 1) if not loose and not inPit and accDem > 0 else 0.0
	var spinTau := 0.035 if spinFx > patineFx else 0.08
	patineFx += (spinFx - patineFx) * (1 - exp(-dt / spinTau))
	var gR: float = gArrBrut * cliffR * (1.0 if loose else 1 - priority + priority * share) \
		* (1.0 if loose else 1 - perte * glisseArr)
	var FfT := -gF * Piste.clamp_(aF / peak, -1, 1)
	var FrT := -gR * Piste.clamp_(aR / peak, -1, 1)
	var relax := minf(1, dt * vv / PHYS_relax)
	Ff += (FfT - Ff) * relax
	Fr += (FrT - Fr) * relax
	# L'aimant : l'IA seulement (PHYS_aimant = 0 pour le joueur).
	var Fm := 0.0
	var aimant := _aimant()
	if aimant > 0 and not off and absf(v) > 3 and not inPit:
		var latCible := gridLat if not is_nan(gridLat) else T.targetLat(s, selS)
		var ecart := latCible - lat
		var dEcart := 0.0 if is_nan(ecartAv) else (ecart - ecartAv) / maxf(1e-4, dt)
		var plafond: float = AIMANT_max * gTot * aimant
		var tension: float = AIMANT_k * ecart
		var demande: float = tension + AIMANT_c * dEcart
		if accroche:
			if absf(tension) > plafond * AIMANT_lache: accroche = false
			else: Fm = Piste.clamp_(demande, -plafond, plafond)
		elif absf(tension) < plafond * AIMANT_reprend and absf(aR) < peak * AIMANT_derive:
			accroche = true
			Fm = Piste.clamp_(demande, -plafond, plafond)
		ecartAv = ecart
	else:
		accroche = true; ecartAv = NAN
	aimantF = Fm
	var aAim := L / 2
	var FmAv: float = Fm * (1 + AIMANT_devant / aAim) / 2
	var FmAr: float = Fm * (1 - AIMANT_devant / aAim) / 2
	var useF := absf(Ff) / maxf(1e-3, gF)
	var useR := absf(Fr) / maxf(1e-3, gR)
	var u := minf(1, maxf(useF, useR))
	var acc: float
	var dir := _dir()
	if thr != 0.0:
		acc = accReel * (maxf(0.3, 1 - PHYS_circle * u * u) if loose else 1.0)
	else:
		# sur la terre, le frein ne tient pas plus que le sol (Rallye.GRIP) : on glisse plus loin
		acc = -(1.5 + c.brake * brakeFrac * (Rallye.GRIP * T.adherenceAt(s) if terre else 1.0)) * (1 - PHYS_circle * u * u) * (1.0 if v > 1 else maxf(0, v))
	var latDrag := 0.0
	if loose:
		var sp := Piste.hypot(v, vl)
		if sp == 0.0: sp = 1e-6
		var dragA := 5 + 0.15 * sp
		acc -= dragA * v / sp
		latDrag = -dragA * vl / sp
	acc -= (absf(Ff * sin(aF)) + absf(Fr * sin(aR))) * 0.8 * dir
	var bx0 := x
	var by0 := y
	var bth0 := th
	var wDot := (-a * (Ff + FmAv) + b * (Fr + FmAr)) / kk
	w = Piste.clamp_(w + wDot * dt, -4, 4)
	th = wrapAngle(th + w * dt)
	var v0 := v
	var vl0 := vl
	v = Piste.clamp_(v0 + (acc - vl0 * w) * dt, -0.25 * c.vmax, c.vmax * dmg * 1.05)
	# la limitation de la voie : sans elle, la voie serait un raccourci
	if inPit and v > STAND_vitesse: v = STAND_vitesse
	if pitState == "arret": v = 0
	vl = vl0 + (v0 * w + Ff + Fm + Fr) * dt
	if latDrag != 0.0:
		vl += Piste.clamp_(latDrag * dt, -absf(vl0), absf(vl0))
	beta = atan2(vl, vv) * _dir()
	alphaF = aF; alphaR = aR
	slide = Piste.clamp_((maxf(absf(aF), absf(aR)) - peak * 0.8) / (peak * 2.5), 0, 1)
	var gDispo := maxf(1e-3, gTot)
	var charge := absf(Ff + Fr) / gDispo
	var glisse := maxf(absf(aF), absf(aR)) / maxf(1e-4, peak)
	var travers := th - T.headingAt(s)
	while travers > PI: travers -= PI * 2
	while travers < -PI: travers += PI * 2
	ressenti = minf(1, 0.25 * (_pente(charge, 0) + _pente(glisse, 1) + _pente(glisse, 2) + _pente(absf(travers), 3)))
	var cs := cos(th)
	var sn := sin(th)
	x += (v * cs + vl * sn) * dt
	y += (v * sn - vl * cs) * dt
	if (T.nBarrieres and _barrierContact(bx0, by0, bth0, raceTime)) or (T.objets != null and _objetContact(raceTime)):
		return
	var pr := T.project(x, y, s)
	var dss := T.diff(s, pr[0])
	if absf(dss) < 6:
		if dss > 0: _advance(dss, raceTime)
		else: s = pr[0]
		lat = pr[2]
	else:
		_advance(maxf(0, v) * dt, raceTime)


# ---------- GRIP RALLYE : la pointe aimantée (Rallye) ----------
# Une voiture de slot : la pointe avant tenue sur la trajectoire idéale, comme le guide dans sa rainure,
# la caisse libre derrière elle — sa masse, son élan, sa rotation. Le guide ne pousse que de côté ; ce
# qu'il retient est calculé (ce qu'il faut pour que la pointe suive la ligne), jamais imposé à la caisse.
# La caisse pivote autour de la pointe : la force centrifuge pousse l'arrière vers l'extérieur, les pneus
# arrière la retiennent tant qu'ils peuvent. La dérive ne vient que de là :
#   - plus vite dans le virage, plus l'arrière part (l'angle tient où les pneus équilibrent la force) ;
#   - pied levé, le moteur freine les roues arrière et le poids passe à l'avant (Rallye.TRANSFERT,
#     Rallye.FREIN_ARR) : l'arrière, qui freine et s'allège, tient moins ;
#   - à fond, les roues arrière transmettent la poussée et tiennent moins de côté (Rallye.MOTEUR) ;
#   - en travers, les pneus qui glissent freinent la voiture et le moteur pousse de biais : l'élan se perd.
# Le guide (les roues avant et l'aimant, Rallye.AIMANT) a ses limites : dépassé, la pointe glisse vers
# l'extérieur ; trop loin (Rallye.LACHE), en tête-à-queue ou contre un mur, elle décroche : la voiture
# glisse librement, puis il la reprend là où elle est, et la ramène doucement sur la ligne.

## La pointe sur la ligne : appelée une fois la voiture posée sur la grille.
func posePointe() -> void:
	pointe = true
	derive = 0; decroche = 0; glissePointe = 0; ecartPointe = 0; ecartV = 0; large = 0
	grillePointe = not is_nan(gridLat)
	latPointe = _latLigne(s)
	freinMain = false; freinMainFait = false; freinMainT = 0
	glisseAvant = false; manoeuvre = false; bloqueT = 0


func _latLigne(ss: float) -> float:
	return gridLat if not is_nan(gridLat) else track.targetLat(ss, 0)


func _pointe(dt: float, thr: float, raceTime: float, loose: bool) -> void:
	var T := track
	var c := cls
	var a := c.wheelbase * 0.5  # centre de masse encore supposé à mi-empattement
	var b := c.wheelbase * 0.5
	var dn := c.length * Rallye.NEZ            # du centre à la pointe
	var kk := pow(0.28 * c.length, 2) * (5 / c.laneK)
	# hors de la route, dans l'herbe ; sur la route, son sol (Piste.adherence : la terre, l'asphalte, la neige,
	# la glace), qui tient aussi le frein
	var adhSol := 1.0 if loose else T.adherencePneus(s, pneus)
	var surface := Rallye.HORS_ROUTE / maxf(1e-3, Rallye.GRIP) if loose else adhSol
	var gTot := gripAt(Piste.hypot(v, vl)) * surface    # l'appui vient de la vitesse, en travers ou pas
	if decroche > 0: decroche += dt
	# coincée contre un mur ou un arbre, gaz ouverts : au bout de Rallye.BLOQUE_T, le commissaire la remet sur la route
	if thr > 0 and not engineStopped and is_nan(gridLat) and Piste.hypot(v, vl) < 1.0: bloqueT += dt
	else: bloqueT = 0.0
	if bloqueT > Rallye.BLOQUE_T:
		place(s, Piste.clamp_(lat, -(T.hwRightAt(s) - c.width), T.hwLeftAt(s) - c.width), 0)
		rejoined += 1
		bloqueT = 0
		_reprendPointe()
		return
	if manoeuvre:
		_manoeuvre(dt, raceTime)
		return
	if enLair:
		_vol(dt, raceTime)
		return
	var libre := engineStopped or decroche > 0
	var bx0 := x
	var by0 := y
	var bth0 := th
	var cs := cos(th)
	var sn := sin(th)
	var u := v                                   # la vitesse dans l'axe de la caisse
	var wl := -vl                                # et de côté
	var sp := Piste.hypot(u, wl)
	# la pointe, la ligne sous elle
	var prN := T.project(x + dn * cs, y + dn * sn, s + dn, 12)
	var sN := prN[0]
	latPointe = prN[2]
	var grille := not is_nan(gridLat)
	if grille != grillePointe:
		ecartPointe = latPointe - _latLigne(sN); ecartV = 0
		grillePointe = grille
	# l'écart gardé (le départ, la reprise après un décrochage) se résorbe en douceur, en roulant ; hors de la
	# route, la ligne visée y revient de biais, et même au pas : la voiture ne reste pas dans l'herbe. Reprise en
	# glissant de côté, la ligne visée part avec la pointe et freine son élan (Rallye.RAPPEL_FREIN).
	if not libre and not glisseAvant and (ecartPointe != 0.0 or ecartV != 0.0):
		var refLat := _latLigne(sN) + ecartPointe
		var dehors := refLat > T.hwLeftAt(sN) or refLat < -T.hwRightAt(sN)
		var vRet: float = maxf(Rallye.RAPPEL_HORS_MIN, Rallye.RAPPEL_HORS * sp) if dehors else Rallye.RAPPEL_V * Piste.clamp_(sp / 8, 0, 1)
		var vise := -sgn(ecartPointe) * minf(absf(ecartPointe) / Rallye.RAPPEL, vRet)
		var acc: float = Rallye.RAPPEL_FREIN * gTot if ecartV * ecartPointe > 0 else Rallye.RAPPEL_A
		ecartV += Piste.clamp_(vise - ecartV, -acc * dt, acc * dt)
		var avant := ecartPointe
		ecartPointe += ecartV * dt
		if avant != 0.0 and sgn(ecartPointe) != sgn(avant): ecartPointe = 0; ecartV = 0
	else:
		ecartV = 0
	# la trajectoire que suit la pointe : sa direction, sa courbure, son côté (+lat)
	var h := 1.5
	var Pm := T.pos2(sN - h, _latLigne(sN - h) + ecartPointe)
	var P0 := T.pos2(sN, _latLigne(sN) + ecartPointe)
	var Pp := T.pos2(sN + h, _latLigne(sN + h) + ecartPointe)
	var d1 := maxf(1e-3, Piste.hypot(P0[0] - Pm[0], P0[1] - Pm[1]))
	var d2 := maxf(1e-3, Piste.hypot(Pp[0] - P0[0], Pp[1] - P0[1]))
	var tx := (Pp[0] - Pm[0]) / (d1 + d2)
	var ty := (Pp[1] - Pm[1]) / (d1 + d2)
	var tn := maxf(1e-6, Piste.hypot(tx, ty))
	tx /= tn; ty /= tn
	var L0 := T.pos2(sN, 0)
	var L1 := T.pos2(sN, 1)
	var mx := -ty
	var my := tx
	var sensM := 1.0                             # +lat à gauche de la trajectoire (+1) ou à droite (-1)
	if mx * (L1[0] - L0[0]) + my * (L1[1] - L0[1]) < 0:
		mx = -mx; my = -my; sensM = -1.0
	var Kx := 2 * ((Pp[0] - P0[0]) / d2 - (P0[0] - Pm[0]) / d1) / (d1 + d2)
	var Ky := 2 * ((Pp[1] - P0[1]) / d2 - (P0[1] - Pm[1]) / d1) / (d1 + d2)
	var Km := Kx * mx + Ky * my                  # la courbure, vers +lat
	# où est la pointe, à quelle vitesse
	var vx := u * cs - wl * sn
	var vy := u * sn + wl * cs
	var vNx := vx - w * dn * sn
	var vNy := vy + w * dn * cs
	var Vt := vNx * tx + vNy * ty
	# la pointe ne suit la ligne que dans le sens de la route : à reculons, la voiture à l'envers, elle décroche
	# (il la remettra dans l'axe une fois ralentie)
	if not libre and not grille and Vt < -1.0 and cos(th - T.headingAt(sN)) < 0:
		decroche = 1e-3; decroches += 1; libre = true
	var e := (x + dn * cs - P0[0]) * mx + (y + dn * sn - P0[1]) * my
	var eDot := vNx * mx + vNy * my - ecartV
	ecartNez = e
	# le gaz, le frein, et le poids qui passe d'un train à l'autre
	var gaz := thr if not engineStopped else 0.0
	var brakeFrac: float = 0.0 if gaz != 0.0 else Piste.clamp_(offT / 0.1, 0, 1)
	var dmg := damageFactor()
	var vmax := c.vmax * dmg
	var up := maxf(0, u)
	# (les pneus : plus ou moins d'accélération selon la surface où ils roulent)
	var accDem := gaz * c.accel * c.driveFactor(up) * dmg * maxf(0, 1 - pow(up / vmax, 2.5)) * T.facteurSol(s, pneusAccel) if gaz != 0.0 else 0.0
	var gF := gTot * 0.5 * (1 + Rallye.TRANSFERT * brakeFrac)
	var gR := gTot * 0.5 * (1 - Rallye.TRANSFERT * brakeFrac)
	var frein := (1.5 + c.brake * Rallye.GRIP * adhSol * brakeFrac) if gaz == 0.0 else 0.0
	var frR := frein * Rallye.FREIN_ARR
	var frF := frein - frR
	# les roues arrière : ce qu'elles transmettent en long (poussée, frein) et ce qu'elles tiennent de côté se
	# partagent leur adhérence (l'ellipse) ; au-delà, elles patinent ou bloquent et tiennent encore moins
	var cxR := gR * Rallye.TRACTION
	var dem := 0.0                               # ce qu'on leur demande en long
	var demandeAvant := accDem * c.frontDrive
	var forceAvant := minf(demandeAvant, gF * Rallye.TRACTION)
	if accDem > 0: dem = accDem - demandeAvant
	elif frR > 0: dem = -frR * Piste.clamp_(u, -1, 1)
	var trop := Piste.clamp_(1 - cxR / absf(dem), 0, 1) if absf(dem) > 1e-3 else 0.0
	if loose: trop = 0.0                         # dans l'herbe, les roues mordent : elle en ressort
	var patinageAvant := 1.0 - forceAvant / demandeAvant if demandeAvant > 0.0 else 0.0
	patine = maxf(patinageAvant, trop) if accDem > 0 else 0.0
	var spinFx := patine if accDem > 0 else 0.0
	patineFx += (spinFx - patineFx) * (1 - exp(-dt / (0.035 if spinFx > patineFx else 0.08)))
	# les roues touchées (ROUES_ZONES) : celles de l'extérieur du virage comptent le plus (un virage à droite fait
	# croître le cap : la gauche à l'extérieur)
	var roueAv := 0.0
	var roueAr := 0.0
	if damage > 0.0 and not degats.is_empty():
		var gaucheDehors := T.lineCurv(sN, 0) > 0.0
		roueAv = ROUE_EXTERIEUR * roue(0 if gaucheDehors else 1) + (1 - ROUE_EXTERIEUR) * roue(1 if gaucheDehors else 0)
		roueAr = ROUE_EXTERIEUR * roue(2 if gaucheDehors else 3) + (1 - ROUE_EXTERIEUR) * roue(3 if gaucheDehors else 2)
	var gRlat := gR * (1 - Rallye.MOTEUR * trop) * (1 - ROUE_ARRIERE * roueAr)
	var peak := c.slipPeak * Rallye.PIC
	var chute: float = c.cliff * Rallye.CHUTE
	var aR := atan2(wl - w * b, absf(u) + 0.5)
	var FyR := -gRlat * (1 - chute * smoothstep_(absf(aR), peak * 1.5, peak * 5)) * Piste.clamp_(aR / peak, -1, 1)
	var FxR := dem
	var ell := Piste.hypot(FxR / maxf(1e-3, cxR), FyR / maxf(1e-3, gR)) if not loose else 0.0
	if ell > 1:
		FxR /= ell; FyR /= ell
	# LE VIRAGE QUI VIENT : le pilote s'y prépare. Il regarde la route sur Rallye.ANGLE_AVANCE secondes : plus
	# le virage qui vient est serré, plus il veut la voiture en travers, du côté du virage (Rallye.ANGLE) ;
	# pied levé, devant une épingle, il tire le frein à main (Rallye.FM_*). Les roues arrière bloquent et
	# glissent : elles freinent dans le sens où elles glissent et ne tiennent plus de côté — la force
	# centrifuge emmène l'arrière. Il le relâche la voiture assez en travers, au bout d'un coup sec, ou dès
	# qu'on remet les gaz ; il ne le retire qu'au virage suivant.
	var tireFm := false
	var angleVise := 0.0                         # l'angle qu'il veut maintenant (rad, du côté du virage)
	var sensVir := 0.0
	var enTravers := 0.0
	if not libre and not grille and Vt > Rallye.FM_V:
		var kPrep := 0.0
		for q in 4:
			var kq := T.lineCurv(sN + Vt * Rallye.ANGLE_AVANCE * (q + 1) / 4.0, 0)
			if absf(kq) > absf(kPrep): kPrep = kq
		sensVir = sgn(kPrep)
		enTravers = derive * sensVir
		angleVise = Rallye.ANGLE * Piste.clamp_((absf(kPrep) - Rallye.ANGLE_K0) / (Rallye.ANGLE_K1 - Rallye.ANGLE_K0), 0, 1)
	if angleVise == 0.0: freinMainFait = false; freinMainT = 0.0
	elif enTravers >= angleVise * 0.7 or freinMainT >= Rallye.FM_DUREE: freinMainFait = true
	if not freinMainFait and angleVise >= Rallye.ANGLE * Rallye.FM_PART and gaz == 0.0 and not loose:
		tireFm = true
	freinMain = tireFm
	if freinMain: freinMainT += dt
	if freinMain:
		var vRy := wl - w * b
		var vR := maxf(1.0, Piste.hypot(u, vRy))
		var glisse_ := gR * Rallye.FM_GLISSE
		FxR = -glisse_ * u / vR
		FyR = -glisse_ * vRy / vR
	# La traction utilise une part du grip avant : à fond, la Mini élargit sa ligne.
	var partAvant := forceAvant / maxf(0.001, gF * Rallye.TRACTION)
	gF *= sqrt(maxf(0.0, 1.0 - partAvant * partAvant))
	var tenueAv := 1.0 - ROUE_AVANT * roueAv      # la roue avant touchée tient moins (le guide, plus bas, aussi)
	gF *= tenueAv
	var Fx := FxR + forceAvant
	var Fy := FyR
	var tau := -b * FyR
	var aF := 0.0
	var FyF := 0.0
	if libre:
		# décrochée : le pilote braque vers la route, un peu plus loin devant (en marche avant), et les roues
		# avant font ce qu'elles peuvent
		var dV := 0.0
		if not engineStopped and u > 1:
			var P := T.pos2(s + maxf(8.0, sp * 0.8), 0.5 * Piste.clamp_(lat, -(T.hwRightAt(s) - c.width), T.hwLeftAt(s) - c.width))
			dV = Piste.clamp_(wrapAngle(atan2(P[1] - y, P[0] - x) - th), -Rallye.VOLANT_LIBRE, Rallye.VOLANT_LIBRE)
		delta += Piste.clamp_(dV - delta, -6 * dt, 6 * dt)
		var cd := cos(delta)
		var sd := sin(delta)
		var wF := wl + w * a
		aF = atan2(-u * sd + wF * cd, absf(u * cd + wF * sd) + 0.5)
		FyF = -gF * (1 - chute * smoothstep_(absf(aF), peak * 1.5, peak * 5)) * Piste.clamp_(aF / peak, -1, 1)
		Fx += -FyF * sd - frF * Piste.clamp_(u, -1, 1)
		Fy += FyF * cd
		tau += a * FyF * cd
	else:
		# les roues avant suivent la trajectoire (elles contre-braquent d'elles-mêmes) ; leur frein retient
		# la pointe le long de la ligne
		var braq := Piste.clamp_(atan2(wl + w * a, maxf(1, absf(u))), -Rallye.BRAQUAGE_P, Rallye.BRAQUAGE_P)
		delta += Piste.clamp_(braq - delta, -10 * dt, 10 * dt)
		var fb := frF * Piste.clamp_(Vt, -1, 1)
		var fbx := -fb * (tx * cs + ty * sn)
		var fby := -fb * (-tx * sn + ty * cs)
		Fx += fbx; Fy += fby; tau += dn * fby
	if loose and sp > 0.1:
		var tire := Rallye.HERBE_FREIN + Rallye.HERBE_FREIN_V * sp
		Fx -= tire * u / sp; Fy -= tire * wl / sp
	# LA PENTE : son poids tire la voiture vers le bas de la route (avant le guide, qui en tient compte)
	var pt := T.penteAt(s)
	if pt != 0.0:
		var hd := T.headingAt(s)
		var gp := Rallye.GRAVITE * pt / sqrt(1 + pt * pt)
		Fx -= gp * cos(th - hd)
		Fy -= gp * sin(hd - th)
	# le pilote rattrape la caisse au volant : il freine sa rotation par rapport à la trajectoire (il ne
	# choisit pas l'angle, que les forces donnent ; il l'empêche de balancer d'un côté à l'autre)
	# il regarde où va la route : il fait tourner la caisse au rythme du virage qui arrive, un peu en avance
	# et, dans un virage lent, il la met en travers de l'angle qu'il veut (ou l'y ramène si elle en fait trop)
	if not libre:
		var kVise := Km * sensM if grille else T.lineCurv(sN + maxf(0, Vt) * Rallye.ANTICIP_P, 0)
		var wVise := Vt * kVise
		# l'écart à l'angle qu'il veut (aucun hors des virages lents) : il met la voiture en travers dans les
		# virages lents ; au-delà de Rallye.ANGLE_MARGE en trop, de n'importe quel côté, il contre-braque
		var ecartA := derive - angleVise * sensVir
		if angleVise > 0 and ecartA * sensVir < 0: wVise -= Rallye.ANGLE_G * ecartA
		elif absf(ecartA) > Rallye.ANGLE_MARGE: wVise -= Rallye.ANGLE_G * (ecartA - sgn(ecartA) * Rallye.ANGLE_MARGE)
		tau -= Rallye.RATTRAPE * (kk + dn * dn) * (w - wVise)
	# le guide : la force de côté qu'il faut à la pointe pour suivre la ligne (et y revenir)
	var G := 0.0
	var Greq := 0.0
	var cap := gF * (1 - 0.5 * pow(minf(1.0, frF / maxf(1e-3, gF * Rallye.TRACTION)), 2)) + gTot * (Rallye.AIMANT + Rallye.GUIDE_LENT * Piste.clamp_(1 - sp / 10, 0, 1)) * tenueAv
	var glisse := false
	if not libre:
		var ms := mx * cs + my * sn                # le côté de la ligne, dans le repère de la voiture
		var mc := -mx * sn + my * cs
		var om := Rallye.TENUE
		var vise := Vt * Vt * Km - om * om * e - 2 * om * eDot
		var A0 := Fx * ms + Fy * mc + tau / kk * dn * mc - w * w * dn * ms
		Greq = (vise - A0) / (1 + dn * dn * mc * mc / kk)
		G = Piste.clamp_(Greq, -cap, cap)
		glisse = absf(Greq) > cap
		Fx += G * ms; Fy += G * mc; tau += dn * G * mc
		chargePointe = absf(Greq)
		usage = absf(Greq) / maxf(1e-3, cap)
		if glisse: large += dt
		aF = 0.0; FyF = G
	else:
		chargePointe = 0; usage = 0
	ressenti = minf(1, usage) if not libre else 1.0
	# la rotation, puis l'élan
	w = Piste.clamp_(w + tau / kk * dt, -8, 8)
	u += (Fx + w * wl) * dt
	wl += (Fy - w * u) * dt
	u = Piste.clamp_(u, -0.25 * c.vmax, vmax * 1.05)
	th = wrapAngle(th + w * dt)
	v = u; vl = -wl
	cs = cos(th); sn = sin(th)
	x += (v * cs + vl * sn) * dt
	y += (v * sn - vl * cs) * dt
	# la pointe glisse : la ligne visée la suit (l'écart se résorbera une fois le guide repris)
	if glisse:
		ecartPointe += e
		glissePointe += absf(e)
	elif glissePointe > 0:
		glissePointe = maxf(0, glissePointe - Rallye.LACHE * dt)
	glisseAvant = glisse
	# ce que les autres lisent
	sp = Piste.hypot(u, wl)
	derive = -atan2(wl, u) if sp > 2 else 0.0
	beta = atan2(vl, maxf(1, absf(v)))
	alphaF = aF; alphaR = aR; Ff = FyF; Fr = FyR; glisseArr = 0
	slide = Piste.clamp_((absf(aR) - peak * 0.8) / (peak * 2.5), 0, 1)
	if (T.nBarrieres and _barrierContact(bx0, by0, bth0, raceTime)) or (T.objets != null and _objetContact(raceTime)):
		# un choc franc fait sauter la pointe (le moteur calé aussi) ; frotter le mur au pas, non
		if sp > Rallye.CHOC_V or engineStopped:
			if not libre: decroches += 1
			decroche = maxf(decroche, 1e-3)
		elif gaz > 0 and chocNx * cs + chocNy * sn < -0.5:
			# le nez contre un arbre, un rocher, un mur, au pas : il recule en braquant vers la route, puis repart
			decroche = maxf(decroche, 1e-3)
			manoeuvre = true; manoeuvreSens = -1.0; reculT = Rallye.RECUL
			# il repartira de biais : à l'opposé de l'obstacle s'il est d'un côté du nez, vers la route s'il
			# est droit devant (tourner à droite fait croître le cap ; lat > 0 : à gauche de la route)
			var aGauche := -(chocNx * sn - chocNy * cs)
			var tourne := sgn(aGauche) if absf(aGauche) > 0.25 else (sgn(lat) if lat != 0.0 else 1.0)
			manoeuvreCap = wrapAngle(th + tourne * Rallye.RECUL_CAP)
			# … sauf si ce biais l'éloigne de l'axe de la route : alors il la remet dans l'axe
			if absf(wrapAngle(manoeuvreCap - _capRoute())) > Rallye.MANOEUVRE: manoeuvreCap = NAN
		return
	_suitPiste(dt, raceTime)
	if _decolle(dt): return
	# la pointe décroche : trop loin de la ligne, ou la voiture en tête-à-queue
	if not libre and (glissePointe > Rallye.LACHE or absf(derive) > Rallye.TETE_A_QUEUE):
		decroche = 1e-3; decroches += 1; glissePointe = 0
	# il la reprend là où elle est
	elif decroche > 0 and not engineStopped and decroche >= Rallye.DECROCHE_MIN and (sp < Rallye.RACCROCHE_V or decroche >= Rallye.DECROCHE_MAX):
		# en travers de la route ou à l'envers, arrêtée : il la remet dans l'axe sur place, puis la reprend ;
		# lancée, il attend qu'elle ralentisse
		if absf(wrapAngle(th - T.headingAt(s))) > Rallye.MANOEUVRE:
			if sp < Rallye.RACCROCHE_V: manoeuvre = true
		else:
			_reprendPointe()


## Sur la route : la voiture la suit en hauteur, sauf là où la route tombe plus vite qu'elle ne retomberait
## (la lèvre d'un tremplin) : elle garde alors sa hauteur et son élan vers le haut, et, plus haut que la route
## de Rallye.DECOLLE, elle vole. Vrai si elle vient de décoller.
func _decolle(dt: float) -> bool:
	var T := track
	if T.alt.is_empty(): return false
	var zRoute := T.altAt(s)
	var hd := T.headingAt(s)
	var vRoute := v * cos(th - hd) + vl * sin(th - hd)    # la vitesse le long de la route
	var zLibre := z + vz * dt - 0.5 * Rallye.GRAVITE * dt * dt
	# (bien plus haut que la route : elle a été déplacée, remise sur la route, manœuvrée ; elle y est)
	if zLibre > zRoute and zLibre < zRoute + 0.3 and vRoute > Rallye.DECOLLE_V:
		z = zLibre; vz -= Rallye.GRAVITE * dt
		if z > zRoute + Rallye.DECOLLE:
			enLair = true; vol = 0.0; sauts += 1
			return true
		return false
	z = zRoute
	vz = vRoute * T.penteAt(s)
	return false


## EN L'AIR : ni adhérence, ni guide, ni frein ; la caisse garde son élan et sa rotation, le moteur s'emballe.
## Elle retombe sur la route : un atterrissage dur coûte de l'élan, un atterrissage en travers fait
## décrocher la pointe.
func _vol(dt: float, raceTime: float) -> void:
	var T := track
	var bx0 := x
	var by0 := y
	var bth0 := th
	var cs := cos(th)
	var sn := sin(th)
	var vx := v * cs + vl * sn                    # la vitesse dans le monde, qui ne change pas en l'air
	var vy := v * sn - vl * cs
	vol += dt
	th = wrapAngle(th + w * dt)
	cs = cos(th); sn = sin(th)
	v = vx * cs + vy * sn
	vl = vx * sn - vy * cs
	x += vx * dt; y += vy * dt
	vz -= Rallye.GRAVITE * dt
	z += vz * dt
	delta += Piste.clamp_(-delta, -4 * dt, 4 * dt)
	# les roues tournent dans le vide : le moteur s'emballe sous les gaz
	patine = 1.0 if throttle > 0 else 0.0
	patineFx += (patine - patineFx) * (1 - exp(-dt / 0.05))
	usage = 0; chargePointe = 0; ressenti = 0; slide = 0
	if (T.nBarrieres and _barrierContact(bx0, by0, bth0, raceTime)) or (T.objets != null and _objetContact(raceTime)):
		enLair = false; z = T.altAt(s); vz = 0
		decroche = maxf(decroche, 1e-3)
		return
	_suitPiste(dt, raceTime)
	var zRoute := T.altAt(s)
	if z > zRoute: return
	# elle retombe
	var hd := T.headingAt(s)
	var vRoute := v * cos(th - hd) + vl * sin(th - hd)
	atterrissage = maxf(0.0, vRoute * T.penteAt(s) - vz)
	atterrissages += 1
	enLair = false
	z = zRoute; vz = vRoute * T.penteAt(s)
	var perte := minf(Rallye.ATTERRIT_PERTE_MAX, Rallye.ATTERRIT_PERTE * maxf(0.0, atterrissage - Rallye.ATTERRIT_DOUX))
	v *= 1 - perte; vl *= 1 - perte
	derive = -atan2(-vl, v) if Piste.hypot(v, vl) > 2 else 0.0
	if absf(derive) > Rallye.ATTERRIT_TRAVERS and decroche == 0:
		decroche = 1e-3; decroches += 1


## La pointe reprise là où elle est : la ligne visée passe sous elle et part avec elle (sa vitesse de côté),
## puis revient sur la trajectoire (le rappel, dans _pointe).
func _reprendPointe() -> void:
	var T := track
	var dn := cls.length * Rallye.NEZ
	var cs := cos(th)
	var sn := sin(th)
	var prN := T.project(x + dn * cs, y + dn * sn, s + dn, 12)
	var L0 := T.pos2(prN[0], 0)
	var L1 := T.pos2(prN[0], 1)
	var vNx := v * cs + vl * sn - w * dn * sn
	var vNy := v * sn - vl * cs + w * dn * cs
	decroche = 0; glissePointe = 0; glisseAvant = false; manoeuvre = false; manoeuvreSens = 0; reculT = 0; manoeuvreCap = NAN
	latPointe = prN[2]
	ecartPointe = latPointe - _latLigne(prN[0])
	ecartV = vNx * (L1[0] - L0[0]) + vNy * (L1[1] - L0[1])


## Décrochée en travers ou à l'envers, presque arrêtée : le pilote la remet dans l'axe de la route sur place,
## en braquant à fond, en marche arrière si l'avant regarde hors de la route (ou vers un mur), en avant sinon.
func _manoeuvre(dt: float, raceTime: float) -> void:
	var T := track
	var cap := _capRoute()
	var err := wrapAngle((manoeuvreCap if not is_nan(manoeuvreCap) else cap) - th)
	if reculT > 0:
		reculT -= dt
	elif absf(err) < 0.2:
		if not is_nan(manoeuvreCap) and absf(wrapAngle(cap - th)) > Rallye.MANOEUVRE:
			# repartie de biais mais encore en travers de la route : il continue jusqu'à son axe
			manoeuvreCap = NAN; manoeuvreSens = 0.0
		else:
			v = maxf(0, v)                   # dans l'axe : il repart en avant
			_reprendPointe()
			return
	var L0 := T.pos2(s, 0)
	var L1 := T.pos2(s, 1)
	var cs := cos(th)
	var sn := sin(th)
	# en avant, s'éloignerait-elle de la route ? (de son milieu) Alors en marche arrière
	if manoeuvreSens == 0.0:
		var versLat := cs * (L1[0] - L0[0]) + sn * (L1[1] - L0[1])
		var recule := lat * versLat > 0 if absf(lat) > T.hwLeftAt(s) * 0.3 else absf(err) > PI / 2
		manoeuvreSens = -1.0 if recule else 1.0
	var sens := manoeuvreSens
	var vV := sens * 2.5 * (1.0 if reculT > 0 else Piste.clamp_(absf(err) / 0.6, 0, 1)) if not engineStopped else 0.0
	v += Piste.clamp_(vV - v, -6 * dt, 6 * dt)
	vl *= exp(-dt / 0.2)
	# en marche arrière, braquer d'un côté fait tourner l'avant de l'autre : il tourne vers la route
	w += Piste.clamp_((sgn(err) * Rallye.MANOEUVRE_W if not engineStopped else 0.0) - w, -8 * dt, 8 * dt)
	delta += Piste.clamp_(sgn(err) * sens * 0.6 - delta, -6 * dt, 6 * dt)
	throttle = 0.0; braking = false; usage = 0; ressenti = 0
	slide = 0.4; derive = 0; beta = 0; patine = 0
	var bx0 := x
	var by0 := y
	var bth0 := th
	th = wrapAngle(th + w * dt)
	cs = cos(th); sn = sin(th)
	x += (v * cs + vl * sn) * dt
	y += (v * sn - vl * cs) * dt
	if (T.nBarrieres and _barrierContact(bx0, by0, bth0, raceTime)) or (T.objets != null and _objetContact(raceTime)):
		# un mur : il repart du côté où le mur le renvoie (dans l'autre sens s'il ne le renvoie pas)
		manoeuvreSens = sgn(v) if absf(v) > 0.05 else -sens
		if manoeuvreSens != sens: reculT = 0.0
		return
	_suitPiste(dt, raceTime)


## L'axe de la route où est la voiture ; hors de la route, le nez tourné vers elle.
func _capRoute() -> float:
	var T := track
	var bord := T.hwLeftAt(s) if lat > 0 else T.hwRightAt(s)
	return T.headingAt(s) + (sgn(lat) * Rallye.MANOEUVRE_ROUTE if absf(lat) > bord else 0.0)


## Où est la voiture sur la piste (s, lat). Loin de la route, dans un virage serré, le point le plus proche
## peut sauter d'un bout à l'autre : on le cherche alors plus loin plutôt que de garder un lat périmé (la
## voiture se croirait encore dans l'herbe une fois revenue sur la route).
func _suitPiste(dt: float, raceTime: float) -> void:
	var T := track
	var pr := T.project(x, y, s)
	var dss := T.diff(s, pr[0])
	if absf(dss) >= 6:
		pr = T.project(x, y, s, 30)
		dss = T.diff(s, pr[0])
		if absf(dss) >= 40:
			_advance(maxf(0, v) * dt, raceTime)
			return
	if dss > 0: _advance(dss, raceTime)
	else: s = pr[0]
	lat = pr[2]


static func _pente(val: float, i: int) -> float:
	var r: Array = RESSENTI[i]
	return Piste.clamp_((val - r[0]) / (r[1] - r[0]), 0, 1)


## La ligne : la voiture glisse vers celle qu'on lui demande au rythme que son adhérence permet.
## Avant, le trafic : la voiture de devant (aspiration, dépassement de l'IA) et celle d'à côté
## (js/car.js, steer).
func steer(cars: Array, dt: float, ai: bool) -> void:
	var T := track
	var c := cls
	if not is_nan(gridLat):
		laneTarget = gridLat; selS = sel
		return
	# une voiture qui rentre aux stands ne double plus personne : elle vise la voie (sel = -2)
	if pitAsk or pitState != "":
		selS += Piste.clamp_(-2 - selS, -PHYS_selRate * dt, PHYS_selRate * dt); selV = 0
		laneTarget = T.targetLat(s, selS)
		return
	var bl: Voiture = null
	var bd := INF
	var vo: Voiture = null
	var vdl := INF
	var portee := c.length * 3 + maxf(0, v) * 1.0
	for o: Voiture in cars:
		if o == self or blueFlag or o.blueFlag: continue
		var d := T.diff(s, o.s)
		if d > portee: continue
		var lenSum := (c.length + o.cls.length) / 2
		var dl := o.lat - lat
		var demiLarg := (c.width + o.cls.width) / 2
		if absf(d) < lenSum:
			if absf(dl) < demiLarg + 0.6 and absf(dl) < absf(vdl):
				vo = o; vdl = dl
			continue
		if d < lenSum or d >= bd: continue
		if o.v > v + 2.5 and d > c.length * 1.5: continue
		if absf(dl) < demiLarg * 1.5 + 0.4:
			bl = o; bd = d
	blocker = bl
	voisin = vo
	draft = bl != null and bd < c.length * 3.5 and absf(bl.lat - lat) < c.width * 0.9
	if ai:
		passTimer -= dt
		if bl:
			if passSide == 0 or passTimer <= 0:
				var sAv := s + 15
				var meilleur := 0
				var place_ := -INF
				for cote in [-1, 1]:
					var latC := T.targetLat(sAv, cote)
					var room := absf(latC - T.targetLat(sAv, bl.selS))
					for o: Voiture in cars:
						if o == self or o == bl: continue
						var d := T.diff(s, o.s)
						if d > -c.length * 2 and d < 40:
							room = minf(room, absf(latC - T.targetLat(sAv, o.selS)))
					# cand.sort((a, b) => b.room - a.room) : à égalité, -1 reste devant.
					if room > place_:
						place_ = room; meilleur = cote
				passSide = meilleur if place_ > c.width * 0.9 else 0
				passTimer = 2 + hasard.random() * 1.5
			sel = passSide
		elif passSide != 0 and passTimer <= 0:
			passSide = 0; sel = 0
		elif bl == null and passSide == 0:
			sel = 0
		if vo:
			var versVoisin := sgn(vdl)
			var latVise := T.targetLat(s, sel)
			if sgn(latVise - lat) == versVoisin and absf(latVise - lat) > absf(vdl) - (c.width + vo.cls.width) / 2:
				sel = selS
	_versLigne(sel, dt)
	laneTarget = T.targetLat(s, selS)


func _versLigne(cible: float, dt: float) -> void:
	var T := track
	var reste := cible - selS
	if absf(reste) < 1e-3 and absf(selV) < 0.05:
		selS = cible; selV = 0
		return
	var latIci := T.targetLat(s, selS)
	var latVise := T.targetLat(s, cible)
	var D := maxf(0.5, absf(latVise - latIci) / absf(reste) if absf(reste) > 1e-3 else 1.0)
	var vp := maxf(0, v)
	var g := Piste.clamp_(glisseArr, 0, 1)
	var aTot := gripAt(vp) * sqrt(1 - g * g)
	var kIci := absf(T.lineCurv(s, selS))
	var budget := Piste.clamp_(LIGNE_part * (aTot - vp * vp * kIci), LIGNE_aMin, LIGNE_aMax)
	var resteM := reste * D
	var vVoulue: float = sgn(resteM) * minf(LIGNE_vMax, sqrt(2 * budget * absf(resteM)))
	var kApres := absf(T.lineCurv(s, selS + sgn(reste) * 0.05))
	if kApres > kIci and vp * vp * kApres > aTot:
		vVoulue = 0
	selV += Piste.clamp_(vVoulue - selV, -budget * dt, budget * dt)
	selS += selV / D * dt
	if (cible - selS) * reste <= 0:
		selS = cible; selV = 0

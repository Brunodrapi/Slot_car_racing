## Les effets de la course, d'après js/render.js (addEffects, _layRubber, _puff) : les traces de
## gomme qui restent sur la piste, la fumée des pneus qui glissent, la poussière hors piste.
class_name Effets
extends Node2D

const RUBBER := [0.13, 0.26, 0.42]       # l'opacité des trois bandes de gomme
const MAX_FUMEE := 420
var gomme := {}                          # "x,y,bande" -> { noeud, segments }
var fumee: Array = []                    # { x, y, vx, vy, r, grow, life, life0, col }
# GRIP RALLYE (Rallye) : sur la terre, les roues laissent des traces brunes dès qu'elles roulent, et
# soulèvent de la poussière, d'autant plus qu'on va vite et qu'on est en travers
var terre := false
const POUSSIERE := Color8(232, 214, 180)
const TRACE_TERRE := Color("#4a3522")
# … et selon la surface de la spéciale (Piste.sol) : la neige se soulève en gerbes blanches et garde des traces
# grises, la glace se raye de blanc ; sur l'asphalte, comme sur un circuit (la gomme et la fumée en glisse)
const GERBE := { Rallye.TERRE: POUSSIERE, Rallye.NEIGE: Color8(246, 249, 252), Rallye.GLACE: Color8(232, 242, 248) }
const TRACE := { Rallye.TERRE: TRACE_TERRE, Rallye.NEIGE: Color("#7f8c99"), Rallye.GLACE: Color("#f4f8fb") }
const GERBE_TAILLE := { Rallye.TERRE: 1.0, Rallye.NEIGE: 1.35, Rallye.GLACE: 0.6 }
# la terre du pays (TerreVue.TERRES : la latérite rouge du Kenya, la poussière blanche de Grèce…)
var gerbes := GERBE
var traces := TRACE
var horsPiste := Color8(190, 160, 110)


## La poussière et les traces de la terre de ce pays (Piste.decor).
func pays(decor: String) -> void:
	var t: Dictionary = TerreVue.TERRES.get(decor, {})
	if t.is_empty(): return
	gerbes = GERBE.duplicate(); gerbes[Rallye.TERRE] = t.poussiere
	traces = TRACE.duplicate(); traces[Rallye.TERRE] = t.trace
	horsPiste = (t.bord as Color).darkened(0.15)


func vide() -> void:
	for k in gomme: gomme[k].noeud.queue_free()
	gomme.clear()
	fumee.clear()


## `seule` : le rallye en ligne, chacun seul sur sa route — seule la voiture qu'on suit soulève de la
## poussière et marque la route.
func ajoute(course: Course, dt: float, seule: Voiture = null) -> void:
	var roule := course.state == "racing" or course.state == "finishing"
	for car in course.cars:
		if seule != null and car != seule:
			_retombees[car] = car.atterrissages      # (pas de gerbe en retard quand on la suivra)
			_congeresVues[car] = car.neiges
			_splashsVus[car] = car.splashs
			continue
		var h := car.th
		var c := car.cls
		var cs := cos(h)
		var sn := sin(h)
		var lx := cos(h + PI / 2)
		var ly := sin(h + PI / 2)
		var roue := func(w: float) -> Vector2: return Vector2(car.x - cs * c.length * 0.35 + lx * w * c.width * 0.4, car.y - sn * c.length * 0.35 + ly * w * c.width * 0.4)
		var cote: float = signf(car.beta) if car.beta != 0 else 1.0
		# en l'air (un saut, Voiture._vol) : ni trace, ni poussière ; retombée, une gerbe
		var surRoute: bool = roule and (not car.herbe or car.runoffAsphalt()) and not car.enLair
		if car.atterrissages != int(_retombees.get(car, 0)):
			_retombees[car] = car.atterrissages
			if terre: _retombee(car, course.track.solAt(car.s))
		# une congère (Voiture._congere) : la neige explose autour de la voiture
		if car.neiges != int(_congeresVues.get(car, 0)):
			_congeresVues[car] = car.neiges
			# la grosse gerbe avec le splash à l'écran ; les congères d'après, dans la foulée, juste une bouffée
			var gros := car.splashs != int(_splashsVus.get(car, 0))
			_splashsVus[car] = car.splashs
			_splash(car, gros)
		var spin: float = clampf(car.patineFx, 0, 1) if surRoute else 0.0
		var slip: float = 1 - (1 - clampf(car.slide, 0, 1)) * (1 - spin * 0.85) if surRoute else 0.0
		var v := absf(car.v)
		var sol := course.track.solAt(car.s) if terre else -1
		var meuble := terre and sol != Rallye.ASPHALTE
		if meuble and surRoute and not car.herbe and v > 3:
			# sur la terre, la neige, la glace : une trace légère à chaque passage, plus marquée en glisse
			for w in [-1.0, 1.0]:
				var b: Vector2 = roue.call(w)
				_gomme(b, h, v * dt * 1.2 + 0.3, maxf(slip, 0.2), sol)
			var gros: float = GERBE_TAILLE.get(sol, 1.0)
			var nuage: float = (v / 25.0 + slip * 2.0) * 10.0 * minf(dt, 0.1) * (1.3 if sol == Rallye.NEIGE else 1.0)
			var np := int(floor(nuage)) + (1 if randf() < fmod(nuage, 1.0) else 0)
			for i in np:
				var b: Vector2 = roue.call(-1.0 if randf() < 0.5 else 1.0)
				_bouffee(b.x - cs * 0.9 + (randf() - 0.5) * 0.8, b.y - sn * 0.9 + (randf() - 0.5) * 0.8,
					-cs * (2 + v * 0.15) - cote * lx * car.slide * 3 + (randf() - 0.5) * 2, -sn * (2 + v * 0.15) - cote * ly * car.slide * 3 + (randf() - 0.5) * 2,
					(0.6 + slip * 0.6 + randf() * 0.5) * gros, 0.9 + slip * 0.6 + randf() * 0.4, gerbes.get(sol, POUSSIERE), 0.6 if sol != Rallye.NEIGE else 0.75)
		elif slip > 0.08 and v > 0.5:
			for w in [-1.0, 1.0]:
				var b: Vector2 = roue.call(w)
				_gomme(b, h, v * dt * 1.2 + 0.3, slip)
		var attendu: float = 24 * slip * slip * minf(dt, 0.1) if slip > 0.15 and not meuble else 0.0
		var n := int(floor(attendu)) + (1 if randf() < fmod(attendu, 1.0) else 0)
		for i in n:
			var b: Vector2 = roue.call(-1.0 if randf() < 0.5 else 1.0)
			_bouffee(b.x - cs * 0.7 + (randf() - 0.5) * 0.7, b.y - sn * 0.7 + (randf() - 0.5) * 0.7,
				-cs * (1 + v * 0.1) - cote * lx * car.slide + (randf() - 0.5), -sn * (1 + v * 0.1) - cote * ly * car.slide + (randf() - 0.5),
				0.3 + slip * 0.4 + randf() * 0.3, 0.45 + slip * 0.4, Color8(222, 222, 226))
		if car.herbe and not car.runoffAsphalt():
			# hors de la route : la terre, ou la neige des bas-côtés
			var horsNeige := terre and course.track.decor == "neige"
			for i in 2:
				_bouffee(car.x + (randf() - 0.5) * 3, car.y + (randf() - 0.5) * 3, (randf() - 0.5) * 6, (randf() - 0.5) * 6, 1.2, 0.9, Color8(246, 249, 252) if horsNeige else horsPiste)
	for p in fumee:
		p.x += p.vx * dt; p.y += p.vy * dt
		p.vx -= p.vx * dt * 1.4; p.vy -= p.vy * dt * 1.4
		p.life -= dt
		p.r += p.grow * dt
	fumee = fumee.filter(func(p): return p.life > 0)
	queue_redraw()


## LA RETOMBÉE D'UN SAUT : une gerbe sous les quatre roues, d'autant plus grosse qu'elle est retombée fort.
var _retombees := {}


func _retombee(car: Voiture, sol: int) -> void:
	var cs := cos(car.th)
	var sn := sin(car.th)
	var force := clampf(car.atterrissage / 6.0, 0.3, 1.5)
	var col: Color = gerbes.get(sol, POUSSIERE) if sol != Rallye.ASPHALTE else Color8(222, 222, 226)
	for i in int(10 + 14 * force):
		var a := randf() * TAU
		var r := randf() * car.cls.length * 0.5
		_bouffee(car.x + cs * r * cos(a) - sn * r * sin(a), car.y + sn * r * cos(a) + cs * r * sin(a),
			cos(a) * (3 + 4 * force) + cs * car.v * 0.2, sin(a) * (3 + 4 * force) + sn * car.v * 0.2,
			(0.8 + randf() * 0.7) * (0.8 + 0.5 * force), 0.9 + randf() * 0.6, col, 0.65)


## UNE CONGÈRE défaite : une grosse gerbe de neige là où elle était, projetée devant la voiture et de côté,
## qui la recouvre presque, d'autant plus grosse que la voiture l'a traversée vite (Voiture.congereForce) ; au
## pas, la neige ne fait que s'effondrer autour d'elle (Bruno : « à faible vitesse, pas de splash »).
var _congeresVues := {}
var _splashsVus := {}
const NEIGE_SPLASH := [Color8(250, 252, 255), Color8(236, 243, 250), Color8(214, 226, 240)]


func _splash(car: Voiture, gros := true) -> void:
	var f := car.congereForce if gros else car.congereForce * 0.25
	var cs := cos(car.th)
	var sn := sin(car.th)
	var vx := car.v * cs + car.vl * sn
	var vy := car.v * sn - car.vl * cs
	# vers où la neige part : de la congère vers la voiture et devant elle
	var ox := car.x - car.congereX
	var oy := car.y - car.congereY
	var on := maxf(1e-3, Piste.hypot(ox, oy))
	ox /= on; oy /= on
	for i in int(8 + 58 * f):
		var a := randf() * TAU
		var r := randf() * 1.6
		var jet := (2.0 + randf() * 9.0) * (0.15 + 1.45 * f)
		var dx := cos(a) * 0.55 + ox * 0.6 + cs * 0.5
		var dy := sin(a) * 0.55 + oy * 0.6 + sn * 0.5
		_bouffee(car.congereX + cos(a) * r, car.congereY + sin(a) * r, dx * jet + vx * 0.35, dy * jet + vy * 0.35,
			(0.7 + randf() * 1.1) * (0.6 + 0.9 * f), (0.6 + randf() * 0.6) * (1.0 + 0.5 * f), NEIGE_SPLASH[i % 3], 0.85)


func _bouffee(x: float, y: float, vx: float, vy: float, r: float, vie: float, col: Color, opacite := 0.42) -> void:
	if fumee.size() > MAX_FUMEE: return
	fumee.append({ x = x, y = y, vx = vx, vy = vy, r = r, grow = r * 1.1, life = vie, life0 = vie, col = col, a = opacite })


## Une trace de roue ; `sol` : celle d'une surface meuble (TRACE), -1 : de la gomme.
func _gomme(p: Vector2, a: float, l: float, glisse: float, sol := -1) -> void:
	var bande := 2 if glisse > 0.62 else (1 if glisse > 0.34 else 0)
	var cle := "%d,%d,%d,%d" % [int(floor(p.x / 40)), int(floor(p.y / 40)), bande, sol]
	if not gomme.has(cle):
		var noeud := Gomme.new()
		if sol >= 0: noeud.couleur = traces.get(sol, TRACE_TERRE)
		noeud.modulate = Color(1, 1, 1, RUBBER[bande] * (0.8 if sol >= 0 else 1.0) * (1.6 if sol == Rallye.GLACE else 1.0))
		add_child(noeud)
		move_child(noeud, 0)
		gomme[cle] = { noeud = noeud }
	var g: Gomme = gomme[cle].noeud
	g.segments.append(p)
	g.segments.append(p - Vector2(cos(a), sin(a)) * l)
	if g.segments.size() > 4000: g.segments = g.segments.slice(g.segments.size() - 4000)
	g.queue_redraw()


func _draw() -> void:
	for p in fumee:
		var t: float = maxf(0, p.life) / p.life0
		var c: Color = p.col
		c.a = minf(1, t * 2.5) * float(p.a)
		draw_circle(Vector2(p.x, p.y), p.r, c)


class Gomme extends Node2D:
	var segments := PackedVector2Array()
	var couleur := Color("#141414")
	func _draw() -> void:
		if segments.size() >= 2:
			draw_multiline(segments, couleur, 0.35)

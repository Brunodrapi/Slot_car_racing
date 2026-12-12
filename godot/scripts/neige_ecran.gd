## GRIP RALLYE : la neige d'une congère jetée sur l'écran (Bruno : « il faut qu'il ralentisse beaucoup, que ça
## fasse un gros splash de neige qui remplisse l'écran, mais pas de dégât »). D'un coup, tout blanchit (un
## voile qui s'éclaircit en une demi-seconde) et des paquets de neige restent collés partout, glissent vers le
## bas et fondent en DUREE secondes ; plus la voiture y est entrée fort (Voiture.congereForce), plus il y en a
## et plus ils sont gros. Sous le tableau de bord (le chrono reste lisible).
class_name NeigeEcran
extends Control

const DUREE := 1.4
const BLANC := Color(1, 1, 1)
const OMBRE := Color(0.72, 0.8, 0.9)
var _t := 0.0                  # ce qui reste (s)
var _force := 0.0
var _paquets: Array = []       # { p : où (0 à 1), r : rayon (part de la diagonale), d : glisse, f : fond plus tôt, bosses }


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func jette(force: float) -> void:
	force = clampf(force, 0.0, 1.0)
	if force <= 0: return
	# un nouveau splash par-dessus un autre : on garde le plus fort de ce qui reste
	if _t > 0 and _force * _t / DUREE > force: return
	_force = force
	_t = DUREE
	_paquets.clear()
	for k in int(6 + 54 * force):
		var bosses := []
		for j in 3 + randi() % 3:
			var a := randf() * TAU
			bosses.append([Vector2(cos(a), sin(a)) * (0.35 + 0.35 * randf()), 0.45 + 0.35 * randf()])
		_paquets.append({ p = Vector2(randf(), randf()), r = (0.035 + 0.1 * randf()) * (0.55 + 0.65 * force),
			d = 0.03 + 0.12 * randf(), f = randf() * 0.35, bosses = bosses })
	queue_redraw()


func actif() -> bool:
	return _t > 0


func _process(dt: float) -> void:
	if _t <= 0: return
	_t = maxf(0, _t - dt)
	queue_redraw()


func _draw() -> void:
	if _t <= 0: return
	# l'écran entier (comme le tableau de bord, qui se cale sur la fenêtre et pas sur ses ancres)
	var S := get_viewport_rect().size
	var diag := S.length()
	var age := DUREE - _t
	# le voile : l'écran blanchit d'un coup, puis s'éclaircit vite
	var voile := _force * 0.8 * clampf(1.0 - age / 0.5, 0, 1)
	if voile > 0: draw_rect(Rect2(Vector2.ZERO, S), Color(0.96, 0.98, 1.0, voile))
	for q in _paquets:
		# chaque paquet fond à son heure (les plus petits d'abord), en glissant vers le bas
		var reste := clampf((_t - float(q.f) * DUREE * 0.5) / (DUREE * (1.0 - float(q.f) * 0.5)), 0, 1)
		if reste <= 0: continue
		var alpha := minf(1.0, reste * 1.8) * 0.92
		var c := Vector2(q.p.x * S.x, q.p.y * S.y + float(q.d) * age * S.y)
		var r := float(q.r) * diag * (0.85 + 0.15 * reste)
		draw_circle(c + Vector2(r * 0.05, r * 0.09), r * 0.92, Color(OMBRE, alpha * 0.3))
		draw_circle(c, r * 0.8, Color(BLANC, alpha))
		for b in q.bosses:
			draw_circle(c + b[0] * r, r * float(b[1]), Color(BLANC, alpha))
		draw_circle(c - Vector2(r * 0.2, r * 0.25), r * 0.3, Color(0.99, 1.0, 1.0, alpha))

extends Node
func _ready():
	await get_tree().process_frame
	var erreurs := 0
	for id in ["spa","lemans"]:
		for mode in ["training","race"]:
			App.reglages.circuit = id
			App.reglages.voiture = "porsche991gt3r"
			App.reglages.mode = mode
			App.reglages.degats = false
			App.reglages.adversaires = 3
			App.aller("course")
			await get_tree().process_frame
			await get_tree().process_frame
			var course: Course = App.ecran.course
			var c: Voiture = course.fantome if mode == "training" else course.cars[0]
			var depart := 526.5 if id == "spa" else 4027.5
			var fin := 546 if id == "spa" else 4073
			c.place(depart,0,5)
			course.state = "racing"
			var freine := false
			var reparti := false
			for i in 2400:
				course.step(0)
				freine = freine or c.braking
				if c.s > fin+3 and c.throttle > 0 and c.v > 2:
					reparti = true
					break
			print(id," ",mode," frein=",freine," reprise=",reparti," station=",c.s," vitesse=",c.v)
			if not freine or not reparti: erreurs += 1
	get_tree().quit(erreurs)

## Distances en mètres depuis la ligne, vitesse en km/h dans la sauvegarde.
class_name ZonesFreinage
extends RefCounted


static func contient(s: float, debut: float, fin: float, longueur: float) -> bool:
	return fposmod(s - debut, longueur) < fposmod(fin - debut, longueur)


## Même profil de référence et mêmes bornes que la liste des zones de l’éditeur.
static func prepare(p: Piste, reprises: Array) -> PackedFloat32Array:
	var limites := PackedFloat32Array()
	if reprises.is_empty(): return limites
	limites.resize(p.n)
	limites.fill(INF)
	var profil := Course.speedProfile(p, Catalogue.modele("porsche991gt3r"), "racing", 0.98)
	var zones := reprises.duplicate()
	for i in p.n:
		var j := (i + 1) % p.n
		if profil[j] >= profil[i] or profil[i] < profil[posmod(i - 1, p.n)]: continue
		while profil[(j + 1) % p.n] < profil[j]: j = (j + 1) % p.n
		if profil[i] - profil[j] < 1: continue
		var debut := i * p.ds
		var remplace := false
		for z in reprises:
			if z.has("origine") and absf(z.origine - debut) < p.ds / 2:
				remplace = true
				break
		if not remplace:
			zones.append({debut = debut, fin = j * p.ds, vitesse = roundi(profil[j] * 3.6)})
	for z in zones:
		if z.get("desactive", false): continue
		for i in p.n:
			if contient(i * p.ds, z.debut, z.fin, p.length):
				limites[i] = minf(limites[i], float(z.vitesse) / 3.6)
	return limites

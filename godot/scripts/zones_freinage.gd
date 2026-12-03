## Distances en mètres depuis la ligne, vitesse en km/h dans la sauvegarde.
class_name ZonesFreinage
extends RefCounted


static func contient(s: float, debut: float, fin: float, longueur: float) -> bool:
	return fposmod(s - debut, longueur) < fposmod(fin - debut, longueur)


## -1 conserve le calcul habituel. INF libère la partie d'une zone automatique déplacée.
static func prepare(p: Piste, reprises: Array) -> PackedFloat32Array:
	var limites := PackedFloat32Array()
	if reprises.is_empty(): return limites
	limites.resize(p.n)
	limites.fill(-1)
	for i in p.n:
		var s := i * p.ds
		for z in reprises:
			if z.has("origine") and contient(s, z.origine, z.finOrigine, p.length) and limites[i] < 0:
				limites[i] = INF
			if not z.get("desactive", false) and contient(s, z.debut, z.fin, p.length):
				var v := float(z.vitesse) / 3.6
				limites[i] = v if limites[i] < 0 else minf(v, limites[i])
	return limites

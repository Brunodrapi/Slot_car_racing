#!/usr/bin/env python3
# Le bas de la roue arrière de chaque vignette de voiture (images/vignettes), pour le podium en cartes : les
# traits de vitesse partent de là (Podium.carte). La voiture est vue de trois quarts avant, l'arrière à
# droite : depuis le bord droit, le bas du dessin descend jusqu'à la roue arrière puis remonte (le bas de
# caisse) avant la roue avant ; ce premier creux est le bas de la roue arrière.
# Écrit donnees/roues-vignettes.json (exporté avec le jeu, comme les autres données) :
# { "fichier.png": [x, y] }, en fraction de l'image. À relancer quand une vignette s'ajoute (une vignette
# absente prend un point par défaut).
#
#   python3 godot/outils/roues-vignettes.py
import json, os, sys
from PIL import Image

ici = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'images', 'vignettes')
roues = {}
for f in sorted(os.listdir(ici)):
    if not f.endswith(('.png', '.webp')): continue
    im = Image.open(os.path.join(ici, f)).convert('RGBA')
    a = im.getchannel('A'); px = a.load()
    x0, y0, x1, y1 = a.getbbox()
    # le profil du bas : pour chaque colonne, le point opaque le plus bas
    bas = {}
    for x in range(x0, x1):
        y = next((y for y in range(y1 - 1, y0 - 1, -1) if px[x, y] > 128), None)
        if y is not None: bas[x] = y
    # depuis le bord droit : le profil descend jusqu'au bas de la roue arrière, puis remonte (le bas de
    # caisse entre les roues) avant la roue avant ; on garde ce premier creux
    seuil = 0.012 * (y1 - y0)
    meilleur = None
    for x in range(x1 - 1, x0 + int((x1 - x0) * 0.66), -1):
        if x not in bas: continue
        if meilleur is None or bas[x] > meilleur[1]: meilleur = (x, bas[x])
        elif bas[x] < meilleur[1] - seuil: break
    roues[f] = [round(meilleur[0] / im.width, 4), round(meilleur[1] / im.height, 4)]
json.dump(roues, open(os.path.join(ici, '..', '..', 'donnees', 'roues-vignettes.json'), 'w'), separators=(',', ':'), sort_keys=True)
print(len(roues), 'vignettes')

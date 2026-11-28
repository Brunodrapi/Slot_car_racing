#!/bin/bash
# Exporte la version web de GRIP et la publie dans essais/godot (la recette).
#
#   bash godot/outils/publie-web.sh
#
# Le service worker que Godot écrit (l'application installable) remplit son cache À TRAVERS le cache
# HTTP du navigateur, où GitHub Pages garde chaque fichier dix minutes : juste après une publication,
# un téléphone pouvait ranger la page neuve avec le moteur d'avant, et les resservir ensemble à chaque
# ouverture (« GDExtension libraries are not supported by this engine version »). On le corrige après
# l'export : le service worker va chercher ses fichiers sur le réseau, sans le cache HTTP, et le nouveau
# remplace l'ancien dès qu'il est installé. La page, elle, se répare si elle tombe malgré tout sur un
# moteur d'une autre version (html/head_include de l'export Web).
# Les icônes et l'image de chargement (index.png) sont recopiées aussi : elles suivent l'icône et l'image de
# démarrage du projet (celles de GRIP depuis le retour du logo) ; Godot les réencode à l'identique.
#
# Avant l'export, le numéro et la date du jeu web (js/version.js) passent dans le projet
# (application/config/version, grip/date) : l'écran titre les affiche, comme celui du jeu web.
# Après, l'application installable devient GRIP, comme le jeu web (site.webmanifest, balises Apple de
# index.html) : son nom (« GRIP Recette » en recette, comme le jeu web), sa description, ses couleurs,
# une icône de 192 en plus (Chrome la demande pour proposer l'installation).
#
# LE JEU HORS LIGNE (scripts/hors_ligne.gd, web/hors-ligne.js) : la page reçoit la liste de ce qu'il faut
# télécharger — le nom du cache du service worker, les fichiers du moteur et les décors, avec leurs
# tailles — et le script qui range le moteur dans ce cache. Le service worker, lui, ne range le moteur
# qu'avec l'accord du joueur (la marque « grip-hors-ligne » dans son cache), le reporte d'une version à
# la suivante, sert la page en cache quand on l'ouvre par l'adresse du dossier, et efface aussi les
# caches de l'ancien nom (SLOTLESS). Les décors des circuits ont leur cache à lui, « GRIP-decors », que
# les versions se passent : le service worker y range chaque décor reçu et l'y reprend ; la page ne les
# garde plus dans les sauvegardes de Godot, que le navigateur recharge en mémoire à chaque ouverture.
#
# LA BOÎTE NOIRE (web/boite-noire.js, posée dans la page avec le reste) : ce que la page faisait quand
# Safari l'a relancée, montré au lancement suivant (scripts/boite_noire.gd).
#
# LE PONT D'ITCH.IO (web/pont-itch.js, posé dans la page avec le reste) : sur itch.io, la connexion Google
# et l'envoi des temps passent par itch.html, servi par la prod, comme pour le jeu web.
set -e
ICI=$(cd "$(dirname "$0")/.." && pwd)
SORTIE="$ICI/exports/web"
ESSAI="$ICI/../essais/godot"
python3 - "$ICI/../js/version.js" "$ICI/project.godot" <<'PY'
import re, sys
js, projet = sys.argv[1], sys.argv[2]
try:
    v = open(js).read()
except FileNotFoundError:
    sys.exit(0)
num = re.search(r"const APP_VERSION = '([^']+)'", v).group(1)
date = re.search(r"const APP_DATE = '([^']+)'", v).group(1)
s = open(projet).read()
s, n1 = re.subn(r'^config/version="[^"]*"$', 'config/version="%s"' % num, s, flags=re.M)
s, n2 = re.subn(r'^date="[^"]*"$', 'date="%s"' % date, s, flags=re.M)
if n1 != 1 or n2 != 1:
    sys.exit("project.godot : config/version ou grip/date introuvable")
open(projet, "w").write(s)
print("version %s · %s" % (num, date))
PY
rm -rf "$SORTIE" && mkdir -p "$SORTIE"
godot --headless --path "$ICI" --export-release "Web" "$SORTIE/index.html" > "$SORTIE/../export-web.log" 2>&1
python3 - "$SORTIE/index.service.worker.js" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
remplace = [
    ("cache.addAll(CACHED_FILES)", "cache.addAll(CACHED_FILES.map((f) => new Request(f, { cache: 'reload' }))).then(() => garderAccord(cache))"),
    ("response = await self.fetch(event.request);", "response = await self.fetch(event.request, { cache: 'reload' });"),
    # le nouveau service worker remplace l'ancien tout de suite, et efface son cache : sinon l'ancien
    # resservait sa page (cassée ou non) tant que l'application n'avait pas été fermée
    ("self.addEventListener('install', (event) => {", "self.addEventListener('install', (event) => {\n\tself.skipWaiting();"),
    # le jeu hors ligne : l'accord du joueur, les caches de l'ancien nom
    ("const FULL_CACHE = CACHED_FILES.concat(CACHEABLE_FILES);", """const FULL_CACHE = CACHED_FILES.concat(CACHEABLE_FILES);
// GRIP, le jeu hors ligne (godot/web/hors-ligne.js) : la marque dit que le joueur a accepté de garder le
// jeu sur l'appareil. Sans elle, le moteur ne va pas dans le cache ; une nouvelle version la reprend de
// l'ancienne. Les caches de l'ancien nom du jeu (SLOTLESS) s'effacent avec les autres.
const MARQUE = 'grip-hors-ligne';
const ANCIENS_PREFIXES = ['SLOTLESS-sw-cache-'];
function ancienCache(key) {
	return (key.startsWith(CACHE_PREFIX) || ANCIENS_PREFIXES.some((p) => key.startsWith(p))) && key !== CACHE_NAME;
}
async function garderAccord(cache) {
	for (const key of await caches.keys()) {
		if (!ancienCache(key)) continue;
		if (await (await caches.open(key)).match(MARQUE)) { await cache.put(MARQUE, new Response('1')); return; }
	}
}
async function accordPour(cache, url) {
	if (!CACHEABLE_FILES.some((f) => url.split('?')[0].endsWith('/' + f))) return true;
	return !!(await cache.match(MARQUE));
}
// Les décors des circuits (decors/<id>-decor.json|png|bin) : leur propre cache, que les versions se
// passent. Le premier passage le remplit, les suivants y puisent, avec ou sans réseau ; une révision
// (?v=) remplace la précédente. La page n'en garde aucun : avant, Godot les rangeait dans ses
// sauvegardes, que le navigateur recharge en mémoire à chaque ouverture (godot/scripts/decor.gd).
const DECORS = 'GRIP-decors';
function estDecor(url) {
	return /\\/decors\\/[^/?]+-decor\\.(json|png|bin)(\\?|$)/.test(url);
}
async function decor(req) {
	const c = await caches.open(DECORS);
	let r = await c.match(req);
	if (!r) {
		r = await fetch(req, { cache: 'no-cache' });
		if (r.ok) {
			const nu = req.url.split('?')[0];
			for (const k of await c.keys()) if (k.url.split('?')[0] === nu) await c.delete(k);
			await c.put(req, r.clone());
		}
	}
	return ENSURE_CROSSORIGIN_ISOLATION_HEADERS ? ensureCrossOriginIsolationHeaders(r) : r;
}"""),
    ("\t\tconst isNavigate = event.request.mode === 'navigate';", "\t\tif (estDecor(event.request.url || '')) {\n\t\t\tevent.respondWith(decor(event.request));\n\t\t\treturn;\n\t\t}\n\t\tconst isNavigate = event.request.mode === 'navigate';"),
    ("keys.filter((key) => key.startsWith(CACHE_PREFIX) && key !== CACHE_NAME)", "keys.filter((key) => ancienCache(key))"),
    # il prend la page tout de suite, même à la première visite : le décor de la première course va
    # déjà dans son cache (sinon il ne la tenait qu'à l'ouverture suivante)
    ("return ('navigationPreload' in self.registration) ? self.registration.navigationPreload.enable() : Promise.resolve();",
     "return (('navigationPreload' in self.registration) ? self.registration.navigationPreload.enable() : Promise.resolve()).then(() => self.clients.claim());"),
    ("\tif (isCacheable) {\n\t\t// And update the cache", "\tif (isCacheable && await accordPour(cache, event.request.url)) {\n\t\t// And update the cache"),
    # ouverte par l'adresse du dossier (…/essais/godot/) ou avec ?v=, la page en cache sert quand même
    ("let cached = await cache.match(event.request);", "let cached = await cache.match(event.request, { ignoreSearch: true }) || (isNavigate ? await cache.match(CACHED_FILES[0]) : undefined);"),
]
for avant, apres in remplace:
    if s.count(avant) != 1:
        sys.exit("service worker : « %s » introuvable, le modèle de Godot a changé" % avant)
    s = s.replace(avant, apres)
open(p, "w").write(s)
PY
# LE COMPTEUR DES OBJETS WEBGL. Le moteur crée et détruit des objets WebGL à chaque image (tampons, VAO,
# textures, framebuffers, fences : quelque 2 700 par seconde en course). Emscripten leur donne à chacun un
# numéro neuf, jamais repris, et ses tables JavaScript s'allongent d'autant, trous compris : la mémoire de
# la page montait sans fin, et un téléphone finissait par la recharger. On rend les numéros des objets
# détruits (OpenGL le permet : un nom effacé peut resservir).
python3 - "$SORTIE/index.js" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
avant = "getNewId:table=>{var ret=GL.counter++;"
apres = ("libere:(t,id)=>{if(id&&t[id]){(t.__libres||(t.__libres=[])).push(id)}t[id]=null},"
         "getNewId:table=>{var l=table.__libres;if(l&&l.length)return l.pop();var ret=GL.counter++;")
if s.count(avant) != 1:
    sys.exit("index.js : getNewId introuvable, le modèle d'Emscripten a changé")
s = s.replace(avant, apres)
for t in ["buffers", "framebuffers", "syncs", "textures", "vaos"]:
    a = "GL.%s[id]=null" % t
    if s.count(a) != 1:
        sys.exit("index.js : « %s » introuvable, le modèle d'Emscripten a changé" % a)
    s = s.replace(a, "GL.libere(GL.%s,id)" % t)
open(p, "w").write(s)
PY
python3 - "$SORTIE" "$ICI/project.godot" <<'PY'
import json, os, re, sys
from PIL import Image
d, projet = sys.argv[1], sys.argv[2]
recette = re.search(r'^canal="([^"]*)"', open(projet).read(), re.M).group(1) != "prod"
court = "GRIP Recette" if recette else "GRIP"
# l'icône de 192, tirée de celle de 512
Image.open(os.path.join(d, "index.512x512.png")).resize((192, 192), Image.LANCZOS).save(os.path.join(d, "index.192x192.png"))
m = json.load(open(os.path.join(d, "index.manifest.json")))
m.update({
    "id": "./", "name": "GRIP — Racing the Line" + (" (recette)" if recette else ""), "short_name": court, "lang": "fr",
    "description": "Course automobile vue de dessus : choisis ta place sur la piste, du bord jaune au bord bleu.",
    "start_url": "./index.html", "scope": "./", "display": "standalone", "orientation": "any",
    "background_color": "#0f1117", "theme_color": "#0f1117",
})
m["icons"] = [i for i in m.get("icons", []) if i.get("sizes") != "192x192"] + [{"sizes": "192x192", "src": "index.192x192.png", "type": "image/png"}]
json.dump(m, open(os.path.join(d, "index.manifest.json"), "w"), ensure_ascii=False)
p = os.path.join(d, "index.html")
s = open(p).read()
s, n = re.subn(r"<title>[^<]*</title>", "<title>%s</title>" % court, s, count=1)
balises = ('<meta name="apple-mobile-web-app-capable" content="yes">\n'
           '<meta name="apple-mobile-web-app-title" content="%s">\n'
           '<meta name="apple-mobile-web-app-status-bar-style" content="black">\n'
           '<meta name="mobile-web-app-capable" content="yes">\n'
           '<meta name="theme-color" content="#0f1117">\n') % court
if n != 1 or "<link rel=\"manifest\"" not in s:
    sys.exit("index.html : titre ou manifeste introuvable, le modèle de Godot a changé")
s = s.replace("<link rel=\"manifest\"", balises + "<link rel=\"manifest\"", 1)
open(p, "w").write(s)
PY
python3 - "$SORTIE" "$ESSAI/decors" "$ICI/web/hors-ligne.js" "$ICI/project.godot" "$ICI/web/pont-itch.js" "$ICI/web/boite-noire.js" <<'PY'
import json, os, re, sys
d, decors, script, projet, pont, boite = sys.argv[1:7]
sw = open(os.path.join(d, "index.service.worker.js")).read()
cache = re.search(r"const CACHE_PREFIX = '([^']*)'", sw).group(1) + re.search(r"const CACHE_VERSION = '([^']*)'", sw).group(1)
legers = json.loads(re.search(r"const CACHED_FILES = (\[[^\]]*\]);", sw).group(1))
lourds = json.loads(re.search(r"const CACHEABLE_FILES = (\[[^\]]*\]);", sw).group(1))
moteur = {f: os.path.getsize(os.path.join(d, f)) for f in legers + lourds}
par = {}
for f in sorted(os.listdir(decors)):
    m = re.match(r"(.+)-decor\.(json|png|bin)$", f)
    if m: par[m.group(1)] = par.get(m.group(1), 0) + os.path.getsize(os.path.join(decors, f))
version = re.search(r'^config/version="([^"]*)"', open(projet).read(), re.M).group(1)
# les révisions des décors (Decor.REVISIONS) : leur adresse porte ?v=, le cache des décors aussi
rev = re.search(r'^const REVISIONS := (\{[^}]*\})', open(os.path.join(os.path.dirname(projet), "scripts/decor.gd")).read(), re.M)
revisions = json.loads(rev.group(1)) if rev else {}
donnees = {"version": version, "cache": cache, "moteur": moteur, "lourds": lourds, "decors": par, "revisions": revisions}
# la boîte noire d'abord : elle doit lire la session d'avant avant que quoi que ce soit ne démarre
bloc = "<script>\n%s</script>\n<script>window.GRIP_HORS_LIGNE = %s;</script>\n<script>\n%s</script>\n<script>\n%s</script>\n" % (open(boite).read(), json.dumps(donnees, ensure_ascii=False), open(script).read(), open(pont).read())
p = os.path.join(d, "index.html")
s = open(p).read()
if s.count("</head>") != 1: sys.exit("index.html : </head> introuvable")
s = s.replace("</head>", bloc + "</head>", 1)
open(p, "w").write(s)
print("hors ligne : moteur %.1f Mo, %d décors %.1f Mo" % (sum(moteur.values()) / 1e6, len(par), sum(par.values()) / 1e6))
PY
for f in index.html index.js index.wasm index.side.wasm index.pck index.service.worker.js index.offline.html index.manifest.json \
         index.audio.worklet.js index.audio.position.worklet.js libgrip.web.template_release.wasm32.nothreads.wasm \
         index.png index.icon.png index.144x144.png index.180x180.png index.192x192.png index.512x512.png index.apple-touch-icon.png; do
  [ -f "$SORTIE/$f" ] && cp "$SORTIE/$f" "$ESSAI/$f"
done
grep -o '"gdextensionLibs":\[[^]]*\]' "$ESSAI/index.html"

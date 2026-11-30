#!/bin/bash
# LA PROD DE GRIP, VERSION GODOT : grip-game.github.io, et le ZIP du jeu pour itch.io.
#
#   bash godot/outils/publie-prod.sh <clone de GRIP-game/grip-game.github.io> [--itch <fichier.zip>]
#
# Depuis la 0.57.8, la prod est la version Godot (« Passer la prod sur Godot », Bruno, 30 novembre 2026) ;
# le jeu web reste dans le dépôt pour l'historique (tools/publier.sh publiait sa prod). Ce que la prod reçoit :
#   - le jeu Godot à la racine, en canal prod, avec ses décors (outils/publie-web.sh --prod) : le tableau
#     mondial s'écrit, les tables sont celles de la prod, pas de pastille RECETTE ;
#   - itch.html, le pont d'itch.io (le jeu d'itch.io l'appelle à cette adresse), et analytics.html, les
#     statistiques publiques, avec ce qu'elle charge : tirés de la version publiée du jeu web
#     (tools/build-dist.js : minifiés, canal prod) ;
#   - sw.js : la relève de l'ancien jeu web (web/releve-sw.js), que les navigateurs des anciens joueurs
#     revérifient à chaque visite ;
#   - site.webmanifest : le manifeste de l'application Godot à l'adresse de celui du jeu web, que les
#     applications déjà installées relisent (même identifiant, « ./ ») ;
#   - favicon.ico, .nojekyll, et version.json : la version publiée, dont la suivante tire son journal.
# Le contenu du clone est remplacé (son .git est gardé), puis un commit est préparé : son message est le
# journal des versions (CHANGELOG.md) depuis la version que la prod portait. Rien n'est poussé :
# `git -C <clone> push origin main` reste à faire.
#
# --itch : écrit aussi le ZIP pour itch.io — le jeu et ses décors, sans le pont ni les statistiques (c'est
# ceux de la prod qu'il appelle) —, à charger à la main sur la page du jeu (Edit game → Uploads).
#
# On ne publie qu'un dépôt sans modification en cours, et qu'une version qui a son entrée au journal.
set -euo pipefail
cible="${1:?usage : publie-prod.sh <clone de GRIP-game/grip-game.github.io> [--itch <fichier.zip>]}"
zipItch=""
if [ "${2:-}" = "--itch" ]; then zipItch="${3:?--itch <fichier.zip>}"; fi
ICI=$(cd "$(dirname "$0")/.." && pwd)
RACINE=$(cd "$ICI/.." && pwd)
[ -e "$cible/.git" ] || { echo "$cible n'est pas une copie de travail git" >&2; exit 1; }
cible=$(cd "$cible" && pwd)
cd "$RACINE"
git diff --quiet HEAD || { echo "des modifications ne sont pas encore dans un commit : on ne publie qu'un commit" >&2; exit 1; }
version=$(sed -n 's/^config\/version="\([^"]*\)"$/\1/p' "$ICI/project.godot")
date=$(sed -n 's/^date="\([^"]*\)"$/\1/p' "$ICI/project.godot")
# la version que la prod porte : version.json (la prod Godot), sinon manifeste.json (l'ancien jeu web)
avant=$(python3 - "$cible" <<'PY'
import json, os, sys
for f in ("version.json", "manifeste.json"):
    p = os.path.join(sys.argv[1], f)
    if os.path.exists(p):
        print(json.load(open(p)).get("version", "0.0.0")); break
else:
    print("0.0.0")
PY
)
journal=$(python3 - "$avant" "$version" CHANGELOG.md <<'PY'
import re, sys
avant, version, journal = sys.argv[1:4]
num = lambda v: [int(x) for x in re.split(r"[.-]", v)[:3]]
sections = []
for bloc in re.split(r"^## ", open(journal).read(), flags=re.M)[1:]:
    tete, _, corps = bloc.partition("\n")
    sections.append((tete.strip(), corps.strip()))
if not any(v == version for v, _ in sections):
    sys.exit("CHANGELOG.md n'a pas d'entrée « ## %s » : on n'en publie pas sans" % version)
dedans = [(v, c) for v, c in sections if re.match(r"^\d+\.\d+\.\d+$", v) and num(avant) < num(v) <= num(version)]
print(dedans[0][1] if len(dedans) == 1 else "\n\n".join("%s\n%s" % (v, c) for v, c in dedans))
PY
)
T=$(mktemp -d)
trap 'rm -rf "${T:?}"' EXIT
echo "GRIP $version ($date), la prod portait la $avant"
# le jeu Godot, en canal prod
bash "$ICI/outils/publie-web.sh" --prod "$T/jeu"
# le pont d'itch.io et les statistiques publiques : de la version publiée du jeu web
node "$RACINE/tools/build-dist.js" --sortie="$T/web" >/dev/null
mkdir -p "$T/prod"
cp -a "$T/jeu/." "$T/prod/"
python3 - "$T/web" "$T/prod" <<'PY'
import os, re, shutil, sys
web, prod = sys.argv[1:3]
def copie(rel):
    rel = os.path.normpath(rel.split("?")[0].split("#")[0])
    src = os.path.join(web, rel)
    if not os.path.isfile(src): sys.exit("version web : %s manque" % rel)
    os.makedirs(os.path.dirname(os.path.join(prod, rel)) or prod, exist_ok=True)
    shutil.copy2(src, os.path.join(prod, rel))
    return rel
locale = lambda u: not re.match(r"^([a-z]+:)?//|^data:|^#", u, re.I)
for page in ("itch.html", "analytics.html"):
    copie(page)
    html = open(os.path.join(web, page)).read()
    for u in re.findall(r'<(?:script|img)[^>]*\ssrc="([^"]+)"', html) + re.findall(r'<link[^>]*\shref="([^"]+)"', html):
        if not locale(u): continue
        rel = copie(u)
        if rel.endswith(".css"):
            css = open(os.path.join(web, rel)).read()
            for v in re.findall(r"url\(\s*['\"]?([^'\")]+)['\"]?\s*\)", css):
                if locale(v): copie(os.path.join(os.path.dirname(rel), v))
copie("favicon.ico")
PY
cp "$ICI/web/releve-sw.js" "$T/prod/sw.js"
cp "$T/prod/index.manifest.json" "$T/prod/site.webmanifest"
: > "$T/prod/.nojekyll"
printf '{"version":"%s","date":"%s"}\n' "$version" "$date" > "$T/prod/version.json"
# le clone reçoit la prod (son .git est gardé)
find "$cible" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +
cp -a "$T/prod/." "$cible/"
du -sh "$cible" --exclude=.git | sed 's/^/prod : /'
if [ -n "$zipItch" ]; then
  # le ZIP d'itch.io, sous les 100 Mio qu'un fichier peut peser sur GitHub (il est livré sur la branche
  # itch-io du dépôt) : compression maximale, et sans ce qui ne sert qu'à installer l'application (le
  # manifeste et ses icônes ; on n'installe pas une page d'itch.io). Les fichiers que le service worker
  # range à son installation (CACHED_FILES) restent tous : il en manquerait un, il ne s'installerait pas.
  rm -f "$zipItch"
  python3 - "$T/jeu" "$(cd "$(dirname "$zipItch")" && pwd)/$(basename "$zipItch")" <<'PY'
import json, os, re, sys, zipfile
jeu, sortie = sys.argv[1:3]
sans = {"index.manifest.json", "index.144x144.png", "index.180x180.png", "index.192x192.png", "index.512x512.png"}
sw = open(os.path.join(jeu, "index.service.worker.js")).read()
garder = set(json.loads(re.search(r"const CACHED_FILES = (\[[^\]]*\]);", sw).group(1)))
assert not (sans & garder), "le service worker range %s" % (sans & garder)
z = zipfile.ZipFile(sortie, "w", zipfile.ZIP_DEFLATED, compresslevel=9)
for d, _, fs in sorted(os.walk(jeu)):
    for f in sorted(fs):
        rel = os.path.relpath(os.path.join(d, f), jeu).replace(os.sep, "/")
        if rel not in sans: z.write(os.path.join(d, f), rel)
z.close()
z = zipfile.ZipFile(sortie)
noms = set(z.namelist())
assert "index.html" in noms and z.testzip() is None and garder <= noms
assert len(noms) <= 1000 and sum(i.file_size for i in z.infolist()) <= 500 * 1024 * 1024
taille, limite = os.path.getsize(sortie), 100 * 1024 * 1024
print("itch.io : %s, %d fichiers, %.1f Mo (marge %.2f Mo sous les 100 Mio de GitHub)" % (sortie, len(noms), taille / 1e6, (limite - taille) / 1e6))
if taille > limite: sys.exit("le ZIP dépasse les 100 Mio qu'un fichier peut peser sur GitHub")
PY
fi
git -C "$cible" add -A
if git -C "$cible" diff --cached --quiet; then echo "rien de nouveau à publier ($version)"; exit 0; fi
git -C "$cible" commit -q -F - <<MSG
GRIP $version

$journal
MSG
echo "commit prêt dans $cible : git -C $cible push origin main"

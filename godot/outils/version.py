#!/usr/bin/env python3
# MONTER LA VERSION DE GRIP. Depuis 0.57.0, la version Godot est la base du jeu : chaque évolution monte son
# numéro (application/config/version de project.godot) et sa date (grip/date), et ajoute ses lignes en tête
# du journal des versions (CHANGELOG.md, à la racine du dépôt). L'écran titre et le menu affichent ce
# numéro ; le jeu web garde le sien (js/version.js), pour l'historique.
#
#   python3 godot/outils/version.py [patch|minor|major] "Ce qui change pour le joueur." ["Une autre ligne."…]
#
# Les lignes disent ce qui change pour le joueur, en une phrase, sans détail technique (comme le reste du
# journal). Sans ligne, seul le numéro monte.
import datetime, os, re, sys

ici = os.path.dirname(os.path.abspath(__file__))
projet = os.path.join(ici, '..', 'project.godot')
journal = os.path.join(ici, '..', '..', 'CHANGELOG.md')
args = sys.argv[1:]
genre = args.pop(0) if args and args[0] in ('patch', 'minor', 'major') else 'patch'

s = open(projet, encoding='utf-8').read()
m = re.search(r'^config/version="(\d+)\.(\d+)\.(\d+)"$', s, re.M)
if not m: sys.exit('project.godot : config/version introuvable')
maj, mi, pa = map(int, m.groups())
neuf = '%d.0.0' % (maj + 1) if genre == 'major' else ('%d.%d.0' % (maj, mi + 1) if genre == 'minor' else '%d.%d.%d' % (maj, mi, pa + 1))
jour = datetime.date.today().isoformat()
s = re.sub(r'^config/version="[^"]*"$', 'config/version="%s"' % neuf, s, flags=re.M)
s, n = re.subn(r'^date="[^"]*"$', 'date="%s"' % jour, s, flags=re.M)
if n != 1: sys.exit('project.godot : grip/date introuvable')
open(projet, 'w', encoding='utf-8').write(s)

if args:
    j = open(journal, encoding='utf-8').read()
    i = j.find('\n## ')
    if i < 0: sys.exit('CHANGELOG.md : aucune version')
    bloc = '\n## %s\n%s\n' % (neuf, '\n'.join('- ' + l for l in args))
    open(journal, 'w', encoding='utf-8').write(j[:i] + bloc + j[i:])
print('version %s · %s' % (neuf, jour))

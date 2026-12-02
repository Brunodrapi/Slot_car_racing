# Éditeur de freinage de la recette

La page `freinages.html` utilise la connexion Google du jeu. Ajouter l’URL complète de cette page de recette aux redirections autorisées de Supabase Auth. Attribuer au compte administrateur la valeur `admin` pour `app_metadata.role` via l’API d’administration Supabase, en conservant ses autres métadonnées.

Depuis la racine du dépôt lié au projet Supabase, déployer avec `supabase functions deploy editeur-freinages`. Le fichier `supabase/config.toml` inclut le module de l’atelier dans la fonction. Un visiteur sans session reçoit HTTP 401 et un joueur connecté sans le rôle administrateur reçoit HTTP 403.

Les brouillons restent dans le navigateur. Le téléchargement de `tracks.js` regroupe les retouches des circuits. Après intégration du fichier dans `js/`, exécuter `node tools/godot-exporte.js <id-du-circuit>` pour chaque circuit modifié, puis utiliser le processus habituel de publication de la recette.

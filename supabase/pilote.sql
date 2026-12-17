-- LE NUMÉRO DU NOM D'OFFICE (godot/scripts/app.gd, nomOffice ; godot/scripts/mondial.gd, numeroPilote).
-- Au premier lancement, l'écran du nom propose Pilot1, Pilot2, Pilot3… : chaque appel prend le numéro
-- suivant d'un compteur commun à tous les joueurs. Le jeu le garde dès qu'il l'a reçu.
-- À exécuter dans le SQL Editor du projet Supabase. Rejouable sans toucher au compteur.
--
-- Au plus 999 999 999 : « Pilot » et neuf chiffres tiennent dans les 14 caractères d'un nom.
-- Appeler la fonction à vide ne fait que sauter des numéros : rien d'autre n'est lu ni écrit.

create sequence if not exists public.pilote_numero_seq start 1 minvalue 1 maxvalue 999999999 no cycle;
revoke all on sequence public.pilote_numero_seq from public, anon, authenticated;

create or replace function public.pilote_numero()
returns bigint language sql volatile security definer set search_path = '' as $$
  select nextval('public.pilote_numero_seq');
$$;
revoke all on function public.pilote_numero() from public;
grant execute on function public.pilote_numero() to anon, authenticated;

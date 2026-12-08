-- 4. DEMANDES INFORMATIQUES (à lancer une seule fois dans le SQL Editor)
-- Ajoute le rôle « support » (personne qui traite les demandes) et la table des demandes.
do $$ declare c text; begin
  select conname into c from pg_constraint where conrelid='public.profiles'::regclass and contype='c' and pg_get_constraintdef(oid) like '%role%';
  if c is not null then execute format('alter table public.profiles drop constraint %I', c); end if;
end $$;
alter table public.profiles add constraint profiles_role_check check (role in ('admin','saisie','lecture','support'));

create table public.demandes_info(
  id serial primary key,
  created_at timestamptz default now(),
  created_by uuid not null default auth.uid(),
  demandeur text,
  titre text not null,
  categorie text not null,
  urgence text not null default 'normale' check (urgence in ('normale','urgente','bloquante')),
  lieu text default '',
  description text default '',
  statut text not null default 'nouvelle' check (statut in ('nouvelle','en_cours','resolue','fermee')),
  reponse text default '',
  updated_at timestamptz default now());
alter table public.demandes_info enable row level security;
create policy d_lire on public.demandes_info for select to authenticated
  using (created_by=auth.uid() or public.mon_role() in ('admin','support'));
create policy d_creer on public.demandes_info for insert to authenticated
  with check (created_by=auth.uid() and public.mon_role() in ('admin','saisie','support'));
create policy d_traiter on public.demandes_info for update to authenticated
  using (public.mon_role() in ('admin','support')) with check (public.mon_role() in ('admin','support'));
create policy d_supprimer on public.demandes_info for delete to authenticated using (public.mon_role()='admin');
grant select, insert, update, delete on public.demandes_info to authenticated;
grant usage, select on all sequences in schema public to authenticated;

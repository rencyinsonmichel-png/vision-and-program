-- 1) Crée la table des contenus du site
create table if not exists public.site_content (
  section_key text primary key check (section_key in ('accueil','biographie','vision','programme','actualites','galerie','videos','contact')),
  title text not null,
  body_html text not null default '',
  updated_at timestamptz not null default now()
);

-- 2) Liste blanche des comptes autorisés à modifier le site
create table if not exists public.site_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

alter table public.site_content enable row level security;
alter table public.site_admins enable row level security;

-- Le public peut lire les textes publiés
drop policy if exists "Public can read site content" on public.site_content;
create policy "Public can read site content" on public.site_content
for select to anon, authenticated using (true);

-- Seuls les identifiants explicitement inscrits dans site_admins peuvent modifier
drop policy if exists "Admins can manage site content" on public.site_content;
create policy "Admins can manage site content" on public.site_content
for all to authenticated
using (exists (select 1 from public.site_admins a where a.user_id = auth.uid()))
with check (exists (select 1 from public.site_admins a where a.user_id = auth.uid()));

-- Un utilisateur connecté ne peut lire que sa propre ligne d’administration
drop policy if exists "Admins can read own admin row" on public.site_admins;
create policy "Admins can read own admin row" on public.site_admins
for select to authenticated using (user_id = auth.uid());

-- Après exécution : ajoutez votre UUID Auth ci-dessous dans une requête séparée :
-- insert into public.site_admins (user_id) values ('VOTRE-UUID-AUTH');

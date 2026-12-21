-- =====================================================================
-- PROYECCIÓN · versiones de la Biblia importadas y listas de reproducción
-- Pegar completo en Supabase > SQL Editor > Run. Se puede correr más de una vez.
-- =====================================================================

-- 1) Versiones de la Biblia importadas por la iglesia (archivo privado)
create table if not exists public.proy_biblias (
  id         uuid primary key default gen_random_uuid(),
  iglesia_id uuid not null default '00000000-0000-0000-0000-000000000001',
  nombre     text not null,
  abrev      text not null,
  archivo    text not null,
  orden      integer not null default 0,
  created_at timestamptz not null default now()
);
alter table public.proy_biblias enable row level security;
drop policy if exists proy_biblias_all on public.proy_biblias;
create policy proy_biblias_all on public.proy_biblias
  for all to authenticated using (public.proy_puede()) with check (public.proy_puede());

insert into storage.buckets (id, name, public)
values ('proy-biblias', 'proy-biblias', false)
on conflict (id) do nothing;

drop policy if exists proy_biblias_sel on storage.objects;
create policy proy_biblias_sel on storage.objects
  for select to authenticated using (bucket_id = 'proy-biblias' and public.proy_puede());
drop policy if exists proy_biblias_ins on storage.objects;
create policy proy_biblias_ins on storage.objects
  for insert to authenticated with check (bucket_id = 'proy-biblias' and public.proy_puede());
drop policy if exists proy_biblias_upd on storage.objects;
create policy proy_biblias_upd on storage.objects
  for update to authenticated using (bucket_id = 'proy-biblias' and public.proy_puede());
drop policy if exists proy_biblias_del on storage.objects;
create policy proy_biblias_del on storage.objects
  for delete to authenticated using (bucket_id = 'proy-biblias' and public.proy_puede());

-- 2) Listas de reproducción (imágenes y videos)
create table if not exists public.proy_listas (
  id         uuid primary key default gen_random_uuid(),
  iglesia_id uuid not null default '00000000-0000-0000-0000-000000000001',
  nombre     text not null,
  config     jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists public.proy_lista_items (
  id         uuid primary key default gen_random_uuid(),
  lista_id   uuid not null references public.proy_listas(id) on delete cascade,
  posicion   integer not null default 0,
  tipo       text not null check (tipo in ('imagen','video')),
  url        text not null,
  nombre     text,
  duracion   integer,
  created_at timestamptz not null default now()
);
create index if not exists proy_lista_items_lista_idx on public.proy_lista_items (lista_id, posicion);
alter table public.proy_listas      enable row level security;
alter table public.proy_lista_items enable row level security;
drop policy if exists proy_listas_all on public.proy_listas;
create policy proy_listas_all on public.proy_listas
  for all to authenticated using (public.proy_puede()) with check (public.proy_puede());
drop policy if exists proy_lista_items_all on public.proy_lista_items;
create policy proy_lista_items_all on public.proy_lista_items
  for all to authenticated using (public.proy_puede()) with check (public.proy_puede());

-- 3) El orden del culto acepta listas y recuerda la versión de la Biblia
alter table public.proy_culto_items add column if not exists lista_id uuid references public.proy_listas(id) on delete set null;
alter table public.proy_culto_items add column if not exists version text;
create index if not exists proy_culto_items_lista_idx on public.proy_culto_items (lista_id);
alter table public.proy_culto_items drop constraint if exists proy_culto_items_tipo_check;
alter table public.proy_culto_items add constraint proy_culto_items_tipo_check check (tipo in ('canto','biblia','texto','lista'));

notify pgrst, 'reload schema';

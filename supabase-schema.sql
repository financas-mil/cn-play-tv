-- CN Play TV — tabelas e regras de segurança (RLS)
-- Rodar no SQL Editor do projeto Supabase DO CN PLAY TV (não no do Finanças MIL).
-- Pode rodar mais de uma vez: não duplica tabelas nem regras.
-- Cada usuário só enxerga a própria lista, favoritos e continuar assistindo.

create extension if not exists pgcrypto;

-- Lista M3U salva por usuário (o link fica só na conta do dono)
create table if not exists public.playlists (
  user_id uuid primary key references auth.users (id) on delete cascade,
  playlist_url text not null,
  updated_at timestamptz not null default now()
);

-- Favoritos por usuário
create table if not exists public.favorites (
  user_id uuid not null references auth.users (id) on delete cascade,
  item_key text not null,
  name text not null,
  kind text not null default 'live' check (kind in ('live', 'movie', 'series')),
  category text,
  logo text,
  created_at timestamptz not null default now(),
  primary key (user_id, item_key)
);

-- Continuar assistindo por usuário
create table if not exists public.continue_watching (
  user_id uuid not null references auth.users (id) on delete cascade,
  item_key text not null,
  name text not null,
  kind text not null default 'live' check (kind in ('live', 'movie', 'series')),
  category text,
  logo text,
  watched_at timestamptz not null default now(),
  primary key (user_id, item_key)
);

create index if not exists favorites_user_idx on public.favorites (user_id);
create index if not exists continue_watching_user_idx
  on public.continue_watching (user_id, watched_at desc);

-- Atualiza updated_at automaticamente
create or replace function public.cnplay_touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists playlists_touch on public.playlists;
create trigger playlists_touch
  before update on public.playlists
  for each row execute function public.cnplay_touch_updated_at();

-- Segurança por linha: cada um só acessa o que é seu
alter table public.playlists enable row level security;
alter table public.favorites enable row level security;
alter table public.continue_watching enable row level security;

drop policy if exists "playlists: dono lê" on public.playlists;
create policy "playlists: dono lê" on public.playlists
  for select to authenticated using (auth.uid() = user_id);

drop policy if exists "playlists: dono cria" on public.playlists;
create policy "playlists: dono cria" on public.playlists
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "playlists: dono altera" on public.playlists;
create policy "playlists: dono altera" on public.playlists
  for update to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "playlists: dono apaga" on public.playlists;
create policy "playlists: dono apaga" on public.playlists
  for delete to authenticated using (auth.uid() = user_id);

drop policy if exists "favorites: dono lê" on public.favorites;
create policy "favorites: dono lê" on public.favorites
  for select to authenticated using (auth.uid() = user_id);

drop policy if exists "favorites: dono cria" on public.favorites;
create policy "favorites: dono cria" on public.favorites
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "favorites: dono altera" on public.favorites;
create policy "favorites: dono altera" on public.favorites
  for update to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "favorites: dono apaga" on public.favorites;
create policy "favorites: dono apaga" on public.favorites
  for delete to authenticated using (auth.uid() = user_id);

drop policy if exists "continue_watching: dono lê" on public.continue_watching;
create policy "continue_watching: dono lê" on public.continue_watching
  for select to authenticated using (auth.uid() = user_id);

drop policy if exists "continue_watching: dono cria" on public.continue_watching;
create policy "continue_watching: dono cria" on public.continue_watching
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists "continue_watching: dono altera" on public.continue_watching;
create policy "continue_watching: dono altera" on public.continue_watching
  for update to authenticated
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "continue_watching: dono apaga" on public.continue_watching;
create policy "continue_watching: dono apaga" on public.continue_watching
  for delete to authenticated using (auth.uid() = user_id);

-- Permissões básicas para quem está logado (o RLS acima limita às próprias linhas)
grant usage on schema public to authenticated;
grant select, insert, update, delete
  on public.playlists, public.favorites, public.continue_watching
  to authenticated;

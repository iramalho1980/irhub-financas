-- IrHUB | Finanças pessoais - estrutura do banco (Supabase)
-- Como usar: Supabase > SQL Editor > New query > cole tudo isto > Run.
-- Pode rodar mais de uma vez sem problema. Usa o mesmo projeto e a mesma conta do Cofre de Senhas.

create table if not exists public.irhub_items (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  id text not null,
  data jsonb not null default '{}'::jsonb,
  updated_at bigint not null default 0,
  deleted boolean not null default false,
  server_ts bigint not null default 0,
  primary key (user_id, id)
);

create table if not exists public.irhub_meta (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  updated_at bigint not null default 0
);

create index if not exists irhub_items_sync_idx on public.irhub_items(user_id, server_ts);

-- Marca o momento (do servidor) em que cada linha mudou, para os aparelhos baixarem só o que é novo.
create or replace function public.irhub_touch() returns trigger
language plpgsql as $$
begin
  new.server_ts := (extract(epoch from clock_timestamp()) * 1000)::bigint;
  return new;
end $$;

drop trigger if exists irhub_items_touch on public.irhub_items;
create trigger irhub_items_touch before insert or update on public.irhub_items
  for each row execute function public.irhub_touch();

-- Segurança: cada usuário só enxerga e altera as próprias linhas.
alter table public.irhub_items enable row level security;
alter table public.irhub_meta enable row level security;

drop policy if exists irhub_items_own on public.irhub_items;
create policy irhub_items_own on public.irhub_items
  for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

drop policy if exists irhub_meta_own on public.irhub_meta;
create policy irhub_meta_own on public.irhub_meta
  for all to authenticated
  using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

revoke all on public.irhub_items from anon;
revoke all on public.irhub_meta from anon;
grant select, insert, update, delete on public.irhub_items to authenticated;
grant select, insert, update, delete on public.irhub_meta to authenticated;

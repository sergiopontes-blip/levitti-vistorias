-- =====================================================================
--  CONFERÊNCIA DE CAIXINHAS E REVESTIMENTOS · Obra 137 — sincronização
--  Rode UMA vez no Supabase (projeto levitti-vistorias) → SQL Editor → Run.
--  Usa o mesmo cadastro (perfis) do app de vistorias: só contas aprovadas
--  leem e gravam. Uma linha por casa; casa = '_par' guarda os dados do pedido.
-- =====================================================================

create table if not exists public.cx_casas (
  obra            text not null default '137',
  casa            text not null,
  dados           jsonb not null default '{}',
  upd             bigint not null default 0,          -- hora da edição no aparelho (ms)
  atualizado_por  uuid default auth.uid(),
  atualizado_nome text,
  sync_at         timestamptz not null default now(), -- hora em que chegou no servidor
  primary key (obra, casa)
);
create index if not exists cx_casas_sync_idx on public.cx_casas (sync_at);

-- impede que uma edição antiga (feita offline) sobrescreva uma mais nova
create or replace function public.cx_casas_sync()
returns trigger language plpgsql as $$
begin
  if tg_op = 'UPDATE' and new.upd < old.upd then
    return old;
  end if;
  new.sync_at := clock_timestamp();
  new.atualizado_por := auth.uid();
  return new;
end $$;
drop trigger if exists trg_cx_casas_sync on public.cx_casas;
create trigger trg_cx_casas_sync before insert or update on public.cx_casas
for each row execute function public.cx_casas_sync();

alter table public.cx_casas enable row level security;
drop policy if exists cx_sel on public.cx_casas;
drop policy if exists cx_ins on public.cx_casas;
drop policy if exists cx_upd on public.cx_casas;
create policy cx_sel on public.cx_casas for select to authenticated using (public.vist_aprovado());
create policy cx_ins on public.cx_casas for insert to authenticated with check (public.vist_aprovado());
create policy cx_upd on public.cx_casas for update to authenticated using (public.vist_aprovado()) with check (public.vist_aprovado());

grant select, insert, update on public.cx_casas to authenticated;

do $$ begin
  alter publication supabase_realtime add table public.cx_casas;
exception when duplicate_object then null; when undefined_object then null; end $$;

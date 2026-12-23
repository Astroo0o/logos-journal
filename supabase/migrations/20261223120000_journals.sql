-- ======================================================================
-- Logos — named journals
--
-- Run this once, in the Supabase dashboard: SQL Editor -> New query ->
-- paste -> Run. It is safe to run twice. Run it BEFORE publishing the page
-- that writes `journal_id`: toRow() sends every field, so an upsert naming a
-- column the table lacks is rejected and sync stops until it exists.
--
-- Live and Backtest are gone. In their place are up to five journals with
-- names of your own; a trade belongs to exactly one. The list lives here, one
-- row per journal, so every device shows the same ones.
--
-- Nothing is deleted. A trade from before this has no journal_id, and the
-- page leaves it alone: it stays in the table and is not shown.
-- ======================================================================

create table if not exists public.journals (
  user_id    uuid    not null default auth.uid() references auth.users(id) on delete cascade,
  id         text    not null,
  name       text    not null,
  created_at bigint,
  updated_at bigint  not null default 0,
  deleted    boolean not null default false,
  primary key (user_id, id)
);

comment on table  public.journals is 'Each user''s journals. Newest updated_at wins between devices. The limit of five is kept by the app.';
comment on column public.journals.id is 'Made by the app. The first journal of every user is ''main''.';
comment on column public.journals.updated_at is 'Milliseconds since epoch of the last change, from the device that made it.';
comment on column public.journals.deleted is 'A tombstone, so the deletion reaches every device. Its trades carry their own.';

alter table public.journals enable row level security;

drop policy if exists "journals read own"   on public.journals;
drop policy if exists "journals insert own" on public.journals;
drop policy if exists "journals update own" on public.journals;

create policy "journals read own" on public.journals
  for select to authenticated using (auth.uid() = user_id);
create policy "journals insert own" on public.journals
  for insert to authenticated with check (auth.uid() = user_id);
create policy "journals update own" on public.journals
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- Row-level security decides which rows; this decides that the API may touch
-- the table at all, which newer projects no longer grant by themselves.
grant select, insert, update on public.journals to authenticated;

-- No foreign key: a trade can reach the database a moment before the journal
-- it was logged in, and must not be refused for it.
alter table public.trades add column if not exists journal_id text;

comment on column public.trades.journal_id is 'The journal this trade is in (journals.id). Null for a trade from before named journals, which the app leaves alone.';

-- PostgREST caches the schema; without this the new table and column are
-- invisible to the API for a while and syncs that name them are rejected.
notify pgrst, 'reload schema';

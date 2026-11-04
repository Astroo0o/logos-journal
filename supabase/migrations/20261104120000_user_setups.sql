-- ======================================================================
-- Logos — your own list of setups
--
-- Run this once, in the Supabase dashboard: SQL Editor -> New query ->
-- paste -> Run. It is safe to run twice. Run it BEFORE publishing the page
-- that syncs the list; without the table, the list still works on each
-- device but stays on that device, and sync shows an error.
--
-- The setup buttons in the entry form used to be ten fixed codes (P1…D2).
-- They are now whatever you add, and you can take them off again. The list
-- lives here, one row per user, so every device you sign in on shows the
-- same buttons. A trade still stores its setup as text in trades.setup,
-- so taking a name off the list never changes a trade already logged.
-- ======================================================================

create table if not exists public.user_setups (
  user_id    uuid primary key references auth.users(id) on delete cascade default auth.uid(),
  setups     jsonb  not null default '[]'::jsonb,
  updated_at bigint not null default 0
);

comment on table  public.user_setups is 'Each user''s own list of setup names for the entry form. Newest updated_at wins between devices.';
comment on column public.user_setups.setups is 'JSON array of setup names, in the order shown. Validated and capped by the app.';
comment on column public.user_setups.updated_at is 'Milliseconds since epoch of the last change, from the device that made it.';

alter table public.user_setups enable row level security;

drop policy if exists "user_setups read own"   on public.user_setups;
drop policy if exists "user_setups insert own" on public.user_setups;
drop policy if exists "user_setups update own" on public.user_setups;

create policy "user_setups read own" on public.user_setups
  for select to authenticated using (auth.uid() = user_id);
create policy "user_setups insert own" on public.user_setups
  for insert to authenticated with check (auth.uid() = user_id);
create policy "user_setups update own" on public.user_setups
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- PostgREST caches the schema; without this the new table is invisible to
-- the API for a while and the first sync of the list is rejected.
notify pgrst, 'reload schema';

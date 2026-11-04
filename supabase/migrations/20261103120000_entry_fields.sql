-- ======================================================================
-- Logos — the leaner entry form: exit time, fees, state of mind
--
-- Run this once, in the Supabase dashboard: SQL Editor -> New query ->
-- paste -> Run. It is safe to run twice. Run it BEFORE publishing the page
-- that writes these columns: toRow() sends every field, so an upsert naming
-- a column the table lacks is rejected and sync stops until it exists.
--
-- `setup` already exists (20260920120000_ai.sql). It is back in the entry
-- form as something you pick, and the labeller now only fills a blank one.
-- ======================================================================

alter table public.trades add column if not exists exit_dt  text;
alter table public.trades add column if not exists fees     numeric;
alter table public.trades add column if not exists mindset  text;

comment on column public.trades.exit_dt is 'Exit time, local wall time, same YYYY-MM-DDTHH:MM shape as dt. Optional.';
comment on column public.trades.fees    is 'Round-trip commission and fees in dollars. P&L in the app is net of this.';
comment on column public.trades.mindset is 'State of mind at entry: planned, hesitant, impulsive, fomo or revenge. Validated by the app.';

-- PostgREST caches the schema; without this the new columns are invisible to
-- the API for a while and upserts that include them are rejected.
notify pgrst, 'reload schema';

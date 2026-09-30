-- ======================================================================
-- Logos — missed trades
--
-- Run this once, in the Supabase dashboard: SQL Editor -> New query ->
-- paste -> Run. It is safe to run twice. Run it BEFORE publishing the page
-- that writes `missed`, or sync fails with an unknown-column error.
--
-- A missed trade is one you saw and didn't take. It is logged like any
-- other trade and kept out of every statistic.
-- ======================================================================

alter table public.trades add column if not exists missed boolean not null default false;

comment on column public.trades.missed is 'True for a trade that was seen but not taken. Excluded from every statistic in the app.';

-- PostgREST caches the schema; without this the new column is invisible to
-- the API for a while and upserts that include it are rejected.
notify pgrst, 'reload schema';

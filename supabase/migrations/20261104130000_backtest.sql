-- ======================================================================
-- Logos — backtest trades
--
-- Run this once, in the Supabase dashboard: SQL Editor -> New query ->
-- paste -> Run. It is safe to run twice. Run it BEFORE publishing the page
-- that writes `backtest`: toRow() sends every field, so an upsert naming a
-- column the table lacks is rejected and sync stops until it exists.
--
-- The Missed tab is gone. Its place is taken by Backtest: trades taken in
-- replay mode, kept apart from live trading with their own log, calendar
-- and analytics. `missed` stays on the table so an older page still syncs;
-- the app now always writes it false and reads a true one as a backtest.
-- ======================================================================

alter table public.trades add column if not exists backtest boolean not null default false;

comment on column public.trades.backtest is 'True for a trade taken in replay/backtest mode. Kept out of every live statistic; it has its own log, calendar and analytics.';
comment on column public.trades.missed   is 'Retired 4 Nov 2026. Always written false; a true value from an older page is read as backtest.';

-- PostgREST caches the schema; without this the new column is invisible to
-- the API for a while and upserts that include it are rejected.
notify pgrst, 'reload schema';

-- ======================================================================
-- Logos — what the AI feature adds to the database
--
-- Run this once, in the Supabase dashboard: SQL Editor -> New query ->
-- paste -> Run. It is written to be safe to run twice.
--
-- Two things live here: three columns on `trades` for what the tagger
-- decides, and a small per-day counter so a stolen session token cannot run
-- up an unbounded Anthropic bill.
-- ======================================================================

-- ---------- the trade columns ----------
-- `setup` predates the AI feature: the column, and the code that reads and
-- writes it, were already there after the setup field was taken out of the
-- entry form. The tagger fills it again. `add column if not exists` is here
-- so this file does not care which of the two is true in your project.

alter table public.trades add column if not exists setup     text;
alter table public.trades add column if not exists ai_tags   jsonb;
alter table public.trades add column if not exists ai_at     bigint;

comment on column public.trades.setup   is 'Setup code, assigned by the tagger from the playbook in settings.';
comment on column public.trades.ai_tags is 'Array of tags from the fixed vocabulary in supabase/functions/ai/index.ts.';
comment on column public.trades.ai_at   is 'updated_at as it was when this trade was tagged. Lower than updated_at means the notes changed since and the tags are stale.';

-- ---------- the daily counter ----------

create table if not exists public.ai_usage (
  user_id       uuid not null references auth.users(id) on delete cascade,
  day           date not null,
  calls         integer not null default 0,
  input_tokens  bigint  not null default 0,
  output_tokens bigint  not null default 0,
  primary key (user_id, day)
);

alter table public.ai_usage enable row level security;

-- You may read your own usage — the settings panel shows it. Nothing may
-- write it but the edge function, which uses the service key and so bypasses
-- these policies. That asymmetry is the point: a browser that could update
-- this row could reset its own quota, and the quota is the only thing
-- standing between a leaked session token and an unbounded bill.
drop policy if exists "read own ai usage" on public.ai_usage;
create policy "read own ai usage" on public.ai_usage
  for select to authenticated
  using (auth.uid() = user_id);

-- The edge function calls this rather than doing its own read-then-write:
-- two requests racing on the same row would otherwise both read the same
-- count and both decide there was room left.
create or replace function public.ai_usage_bump(
  p_user  uuid,
  p_day   date,
  p_calls integer,
  p_in    bigint,
  p_out   bigint
) returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  n integer;
begin
  insert into public.ai_usage (user_id, day, calls, input_tokens, output_tokens)
  values (p_user, p_day, p_calls, p_in, p_out)
  on conflict (user_id, day) do update
    set calls         = public.ai_usage.calls + excluded.calls,
        input_tokens  = public.ai_usage.input_tokens + excluded.input_tokens,
        output_tokens = public.ai_usage.output_tokens + excluded.output_tokens
  returning calls into n;
  return n;
end;
$$;

-- Only the service key may move the counter.
revoke all on function public.ai_usage_bump(uuid, date, integer, bigint, bigint) from public, anon, authenticated;
grant execute on function public.ai_usage_bump(uuid, date, integer, bigint, bigint) to service_role;

-- Tell the API layer about the new columns now, rather than whenever it next
-- refreshes. Without this, sync can keep failing with "Could not find the
-- 'ai_at' column of 'trades' in the schema cache" for a while after the
-- columns exist.
notify pgrst, 'reload schema';

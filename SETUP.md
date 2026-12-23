# Logos

A private trading journal. One HTML file, your own database behind it.

- **Live at:** https://gcjournal.pages.dev
- **Database:** Supabase project `GC Asia Journal` (ref `tpjvwmnpvjfifoclvbcm`)
- **Hosting:** Cloudflare Pages project `gcjournal`
- **Sign-in:** magic link to albertomontesastroo03@gmail.com — no password

> The app was renamed to Logos on 19 Sep 2026. The URL, the Cloudflare project and
> the Supabase project keep the old name **by decision, not by oversight** —
> `logos.pages.dev` belongs to another Cloudflare account and cannot be had, and a
> custom domain was not worth buying for it. Nobody sees the address but you. The
> section at the bottom records what it would take, if that ever changes.

---

## Editing the journal

**Edit `deploy/index.html`.** That is the master copy of the live site.

| What you want to change | Where |
|---|---|
| Colours, fonts, layout | `<style>` at the top |
| P&L / R / RR maths | `calc()` |
| Contract sizing from the stop | `autoContracts()`, `applyAutoSize()`; the risk is in settings |
| Win / loss / breakeven | `calc()`; the breakeven band (±R, default 0.2) is in settings as `beR` |
| Journals: the sidebar list, the pop-up, add / rename / delete | `renderJournals()`, `openJournals()`, `openJournal()`, `saveJournals()`, `deleteJournal()`; the limit is `JOURNAL_MAX_N`; synced by `syncJournals()`; needs `supabase/migrations/20261223120000_journals.sql` |
| Filling the form from a screenshot | `fillFromShot()`, `applyShot()`; the reader is `readShot()` and everything named `shot…`; off switch `SHOT_ON`; the text is read by the `shot` action in `supabase/functions/ai/index.ts` |
| Entry form and saving | `renderTrades()`, `saveTrade()` — each journal keeps its own draft in `forms` |
| Your setup list (add / take off) | `setupFieldInner()`, `addSetupFromBox()`, `removeSetup()`, `setupList()`; synced by `syncSetups()`; needs `supabase/migrations/20261104120000_user_setups.sql` |
| *Followed plan?* buttons | `mindSegHTML()`; the answers are `MINDS`, stored in the `mindset` column |
| Fees, net P&L, exit time | `autoFees()`, `formTrade()`, `exitDtFrom()`, `heldMinutes()`; the rate is in settings; needs `supabase/migrations/20261103120000_entry_fields.sql` |
| Sidebar tabs and their `Alt` numbers | `VIEWS`, `showTab()`; the numbers are generated from `VIEWS` |
| The read-only trade viewer | `viewTrade()` |
| The summary strip above the form | `statStripHTML()` |
| The log table columns | the `COLS` array |
| The log's column picker | `colPickHTML()`, `hiddenCols()` |
| Calendar | `renderCalendar()` |
| The day / week pop-up | `rangeModal()` |
| Analytics | `renderAnalytics()` |
| The Analytics range buttons | the preset list in `renderAnalytics()`, and the filter above it |
| The Ask tab | `renderAsk()`, `askSend()`, `bindAsk()` |
| The settings panel | `openSettings()`, `renderData()` |
| Export / import | `doExport()`, `doImport()`, `cleanTrade()` |
| Sync | the `CLOUD SYNC` section near the bottom |
| Labelling and Ask | the `AI` section, and `supabase/functions/ai/index.ts` |
| Security headers | `deploy/_headers` |

**Test it before publishing:**

```bash
py tools/serve.py
```

Open `http://localhost:8123`, press F12, watch the Console for red errors. The
journal only works signed in, so this uses one of your two hourly magic-link emails
the first time; after that the browser stays signed in. It is your real data.

> Use `tools/serve.py`, not `py -m http.server`. It sends the same headers
> Cloudflare will, including the Content-Security-Policy, so a CSP mistake breaks
> the preview instead of breaking the live site. It also sends no-cache, so you
> stop getting a stale page after an edit.

**Publish:**

```bash
powershell -ExecutionPolicy Bypass -File "tools\publish.ps1"
```

That backs up the current version to `backups/`, refuses to build if the publishable
key is missing or a secret key has crept in, and produces `logos.zip`. Upload it at
**Cloudflare → Workers & Pages → gcjournal → Create deployment → Production**.

> Upload the **zip**, never loose files. Selecting `index.html` and `_headers`
> individually builds successfully and then serves 404 — the uploader does not record
> their paths. This actually happened during setup.

## If you break something

1. **`backups/`** — every publish saves a timestamped copy first, last 10 kept. Copy
   one back over `deploy/index.html`.
2. **Cloudflare rollback** — the dashboard keeps every deployment; the `⋯` menu next
   to an older one restores it without touching your local files.

**Your trades are never at risk from any of this.** They live in Postgres and in each
browser's cache, not in the HTML.

## How it behaves

- **Log a trade** → pushed immediately, on your other devices within a second or two.
- **No signal, or signed out** → the journal is covered and can't be used. Whatever
  you were typing is still in the form when the connection is back. If an upload
  fails while you are connected, the trade is kept and tried again.
- **Screenshots** → in a private bucket; downloaded on demand the first time you open
  that trade on a device, then cached.
- **Conflicts** → newest edit wins, by timestamp.
- **Deleting** → writes a tombstone so the deletion reaches your other devices.
- **Header chips** → save state, sync state, export state, and the settings gear.

## The AI features

Three of them, all additive — with the function never deployed, the journal is
exactly the journal it was. **Reading a screenshot** is on (`SHOT_ON`) and needs
only the function and `GROQ_API_KEY`; see *Changes, 23 Dec 2026*. **Labelling** and
**Ask** are still off (`AI_ON`).

**Labelling** (gear → *AI labelling*) reads the notes you already wrote and puts
them into a fixed vocabulary: one of your setup codes, plus any of fourteen tags
like `moved-stop` or `revenge`. Why bother: once the same thing has the same name
every time, it can be counted — Analytics grows a **By tag** table showing what
each habit has actually cost you. Since 3 Nov 2026 the setup is picked in the entry
form; the labeller only fills in a trade whose setup is still blank, and never
overwrites one you chose.

> **It only knows the setups you describe.** The *Your setups* box is the
> only thing that tells it what a name means. Leave it empty and every trade comes
> back unlabelled — tags still work, setups don't. The page keeps only an answer
> that is already on your setup list.
>
> **Before turning AI back on:** `SETUP_CODES` in `supabase/functions/ai/index.ts`
> is still the old fixed P1…D2 list, and the model can only answer from it. Since
> 4 Nov 2026 setups are names you add yourself, so the function needs to take the
> list from the request instead, or it will never label a setup.

It never writes a label the notes don't support, and a trade with no notes is
never even sent. Rewrite a trade's notes and its labels are dropped until you
label it again; correct a price and they stay.

**Ask** is the last tab (`Alt 5`) and answers questions about the journal.
The whole journal goes up with the question — a block of exactly-computed totals
first, then one line per trade and its notes — and the answer is drawn only from
that. It is told to give sample sizes and to say when a slice is too small to
mean anything, because most slices of one person's discretionary trading are.

### Which models, and what they cost

**Nothing. Neither provider can bill you** — there is no card on either, and a
free tier that runs out stops serving until the next day rather than charging.

| | Provider | Model | Free allowance |
|---|---|---|---|
| **Labelling** | Cloudflare Workers AI | Llama 3.3 70B | 10,000 Neurons/day |
| **Ask** | Groq | Llama 3.3 70B | 1,000 req/day · 12,000 tokens/min · 100,000 tokens/day |

Both are set as constants at the top of `supabase/functions/ai/index.ts`.
`"anthropic"` is still wired for either and is a one-word change back — it is
the better model for Ask, at real money per question. See *The honest limits*
below for what you are giving up.

### Deploying it

Four steps, once. Everything below is free and none of it asks for a card.

1. **The database columns.** Supabase dashboard → SQL Editor → New query → paste
   `supabase/migrations/20260920120000_ai.sql` → Run. Safe to run twice.

2. **A Cloudflare API token**, for labelling. You already have the account this
   site is hosted on. Dashboard → My Profile → API Tokens → Create Token →
   Custom token, with **Workers AI: Read** and **Workers AI: Edit**. Copy the
   token, and copy your **Account ID** from the right-hand side of the Workers
   & Pages overview page.

3. **A Groq API key**, for Ask. [console.groq.com](https://console.groq.com/keys)
   → sign up → Create API Key. No card. While you are there, turn on **Zero Data
   Retention** under Data Controls if you would rather your notes were not
   logged at all, even for the 30 days Groq keeps them for abuse investigation.

4. **The secrets and the function.** None of these touch `deploy/index.html`:

   ```bash
   npx supabase login
   npx supabase link --project-ref tpjvwmnpvjfifoclvbcm
   ```

   ```bash
   npx supabase secrets set CF_ACCOUNT_ID=... CF_API_TOKEN=... GROQ_API_KEY=gsk_...
   ```

   ```bash
   npx supabase functions deploy ai
   ```

Reload the site. The gear now offers to label your trades.

> **Why a function and not a fetch from the page.** Any of these keys in
> `deploy/index.html` would be readable by anyone who opens the site and
> spendable by them too — a free allowance is still worth stealing.
> `tools/publish.ps1` refuses to build a file containing an `sk-ant-` or `gsk_`
> key, or a direct call to the Cloudflare AI API, next to its check for
> `sb_secret_`. The function also costs nothing in policy terms: it is served
> from `https://tpjvwmnpvjfifoclvbcm.supabase.co/functions/v1/ai`, a host
> `deploy/_headers` already allows in `connect-src` for the database, so
> **the Content-Security-Policy did not have to change** — and the browser
> never learns which provider answered, which is what made swapping them a
> change to one file.

### The honest limits of the free tiers

**Labelling is unaffected.** It is mechanical classification against a closed
schema, fifteen trades a request, and an open model does it as well as a paid
one. There is no reason to pay for this, now or later.

**Ask gives something up, and it is the thing Ask is for.** A 70B open model is
noticeably worse at refusing to find a pattern in nine trades — it will happily
tell you your Tuesdays are stronger off three samples. The system prompt leans
on this hard, in capitals, but treat confident claims about small slices with
more suspicion than you would need to on a frontier model. **Check the trade
count it quotes.** If it does not quote one, that is your answer about how much
to trust it.

**Groq allows 12,000 tokens a minute**, and one question sends your whole
journal. So the journal has a size budget: `AI_JOURNAL_CHARS` in
`deploy/index.html`, with `JOURNAL_BUDGET` in the function as the backstop. The
summary and every group table are computed from **all** your trades and always
go up whole — they are small. What gets trimmed is the per-trade lines, oldest
first, and the prompt says how many were left out so the model does not answer
as though it saw everything. Around 100 trades with notes fit; past that the
totals stay right and the oldest detail drops off.

The daily ceiling of 100,000 tokens works out at roughly **ten questions a day**
on a full journal. The function's own `MAX_CALLS_PER_DAY` of 120 sits above
that, so Groq's limit is the one you will meet first. Both messages say which
limit you hit and that nothing was charged.

### The caps this journal adds

The function stops at **120 requests per user per day** (`MAX_CALLS_PER_DAY`)
and refuses any origin but the live site and `localhost:8123`. The counter lives
in the `ai_usage` table, which you may read and only the function may write — a
browser that could update that row could reset its own quota. Today's count is
shown in the gear and under the Ask box.

> **If you move the site to a custom domain**, add it to `ORIGINS` in
> `supabase/functions/ai/index.ts` and redeploy, alongside the Supabase redirect
> URL change described at the bottom of this file. Otherwise every AI request
> from the new address is refused.

### Where the model's answers go

Nowhere near `innerHTML` unescaped. A returned setup code or tag that is not in
the known list is **dropped**, not escaped and shown — the same treatment
`cleanTrade()` gives an import file, and for the same reason: these strings reach
the page from somewhere other than a control you built. Ask's prose is escaped
and its paragraphs rebuilt, so nothing that comes back is ever treated as markup.

## Keys

`deploy/index.html` holds the **publishable** key (`sb_publishable_…`). That is meant
to be public and sits in page source by design; **row-level security is the only thing
protecting your trades.** Never put the `sb_secret_…` key in this file.

Nor any model-provider key — `CF_API_TOKEN`, `GROQ_API_KEY`, `ANTHROPIC_API_KEY`
all live in Supabase's secret store, see above. `npx supabase secrets list` shows
what is set without printing the values.

## Known limits

- **Free Supabase projects pause after a week of total inactivity.** Click *Restore*.
- **Supabase sends at most 2 auth emails per hour.** Space out new devices.
- **Free ceilings:** 500 MB database, 1 GB screenshots, 5 GB/month transfer.
- **Needs a connection for first load on a new device.** A service worker would fix
  that and make it installable on a phone.

---

## Changes, 23 Dec 2026 — named journals, and autofill from a screenshot

**Run `supabase/migrations/20261223120000_journals.sql` before publishing.** It adds
the `journals` table and `trades.journal_id`. `toRow()` sends every field, so a page
that writes it against a table without it fails every sync until it exists.

**Live and Backtest are gone. There are up to five journals, named by you.**

- **The page opens on the journal you had open last** in that browser. There is no
  chooser screen any more.
- **To change journal**, click its name in the sidebar. The pill beside the page
  title, or `Alt B`, opens the pop-up where journals are added, renamed and deleted;
  on a phone that is the only way across.
- **It starts with one**, called *My journal*. The last one can't be deleted.
- **Deleting a journal deletes its trades and screenshots**, on every device.
- Each journal numbers its own trades and has its own calendar and analytics.
  Settings and the setup list are shared. *Journals compared* in Analytics replaces
  *Live against backtest*. Editing a trade shows a *Journal* box to move it.
- **Trades from before this are not shown and not deleted.** They have no
  `journal_id`; they are still in the `trades` table. An old export file still
  imports, into whichever journal is open.
- Two devices adding journals at the same moment can end up with more than five. All
  of them show; adding is off until you are under the limit.
- **Followed plan? Yes / No** replaces *State of mind*, in the form, the log and
  Analytics. A trade that carries an old mood keeps it. No migration needed.
- **Online only.** *Work offline* is gone: with no connection, or signed out, nothing
  can be added, changed or deleted. See `notConnected()` and `showConnection()`.

**Attach a DeepCharts screenshot and the form fills itself in**: direction,
instrument, entry, stop, target, contracts and entry time. Risk and planned RR
follow from those, as they always did.

- **DeepCharts prints no prices on its position box**, only dollars, ticks, size and
  R:R. So the page measures the box against the price scale, to the pixel, and Groq
  is only asked to copy out the few labels. It never sees the whole chart, and is
  never asked for a price it would have to work out.
- **What it filled is edged in amber. Check it before saving.** Anything you typed
  is left alone, and if it doesn't fit the box — the other direction, an entry
  outside it — the stop and target stay blank and it says why. Taking the screenshot
  off takes its numbers with it. *Read again* has another go.
- **The exit is never filled in** — the box is the plan, not the result. *target* and
  *stop* beside Exit fill it in one tap.
- **Contracts are rounded down** (5.36 becomes 5), so the risk shown is a little under
  the chart's.
- **MGC or GC comes from the dollars per tick**, not the chart's name: a GC chart
  sized in micros is logged as MGC. If that can't be worked out, both are left to you.
- **The chart shows a time but no date.** Today is used, or yesterday if that time
  hasn't happened yet today. Fix the date for an older trade. The time is taken as
  your own clock's, so DeepCharts has to be set to the same time zone.
- **Keep the price scale and the box in the picture.** Without the scale you still get
  direction, size and instrument, and typing the entry places the stop and target.
  Zoomed far out, the entry can be a tick off, and it says so.

**Publishing is a push to `main`.** The Cloudflare project `gcjournal` is connected to
this repository and deploys `main` by itself; other branches get a preview address.
There is no zip to upload, and `tools/publish.ps1` is only needed if that connection
is ever removed.

To turn it on: get a free key at [console.groq.com/keys](https://console.groq.com/keys),
save it as `GROQ_API_KEY` under Supabase → Edge Functions → Secrets, and deploy the
`ai` function. The model is `GROQ_VISION_MODEL` in that file. Groq retires image models
often; when it does, the page says so and that one line needs its replacement.

---

## Changes, 13 Nov 2026 — fewer words

The explanatory text is gone from the page: the lines under headings, the hints
beside labels, the footnotes under charts and tables, and the paragraphs in
Settings. What stayed is anything that is data (trade counts, the chart readouts
that quote numbers), a state (*auto*, *Open now*), an empty-chart message, or a
warning before something destructive.

- **Settings explanations moved to tooltips.** Hover *Risk per trade $*,
  *Fees per contract $*, *Within ± R* or *Re-download everything* to read what
  each does. The fuller explanations are in this file.
- `Ctrl Enter` still saves a trade; it is now the tooltip on the Save button.
- A trade with no notes shows no Notes section, rather than a line saying so.
- The journal chooser is the two names and their numbers, nothing else.

---

## Changes, 13 Nov 2026 — one journal at a time

**The Live | Backtest tabs are gone.** The journal is one or the other, chosen on
its own screen, and Trades, Calendar and Analytics all show only that one.

- **Opening the journal asks which.** Two panes, Live and Backtest, each with its
  net P&L, trade count and win rate. Click one, or press `L` or `B`.
- **To change, go back to that screen**: the pill beside the page title (it reads
  *Live* or, in amber, *Backtest*), or `Alt B`. `Alt B` no longer flips straight
  across. `Esc` leaves the screen without changing anything.
- **The choice lasts for the browser tab.** A reload stays where you were; a new
  tab or a new day asks again, so it never quietly opens on the wrong journal.
  It is kept in `sessionStorage` under `logos-mode` — nothing is synced or stored
  with the trades.
- Each side still keeps its own half-typed trade, and editing a trade still shows
  *Logged as Live / Backtest* to move it across.
- **Analytics still has *Live against backtest*.** It is the one table where the
  two meet, and it was left in on purpose.
- Settings: the *Defaults for a new trade* fields sit two to a row, so a long
  label can't push one onto a line of its own.

---

## Changes, 13 Nov 2026 — the ledger look

Visual only, all in the `<style>` block. No data, sync or function names changed,
no migration, and `deploy/_headers` is untouched (the new font is from Google
Fonts, which the policy already allows).

- **Two typefaces.** Newsreader (`--serif`) for the wordmark, page titles, section
  headings and the headline numbers; Inter for everything read in bulk — tables,
  fields, labels and **calendar cells**. The rules live in *the ledger layer* at
  the bottom of the stylesheet.
- **Neutral greys.** Every grey in `:root` is a true neutral (r = g = b), so the
  page has no blue or warm cast. Green and red are still only P&L; amber is still
  only "needs a decision".
- **Glass tabs.** Sidebar tabs, Settings and Live | Backtest light up as glass on
  hover, stay lit when chosen, and sink slightly when pressed (`--glass`,
  `--glass-edge`, `--spring`). The top bar, pop-ups, the column menu and toasts
  are glass too, so the page shows through blurred. `prefers-reduced-motion`
  still switches the movement off.
- **Ledger rules.** A double line closes each block of totals (the stat strip and
  the Analytics tiles). Labels are one size, set wide.

---

## Changes, 12 Nov 2026 — design pass

Visual only. No data, sync or function names changed, and no migration.

- **The entry form sits on one column grid** (`.fgrid.cols`, eight tracks, two on
  a phone). Entry time and Direction span two tracks (`.f.w2`); setup, state of
  mind and notes stay free-width `.fgrid` rows. Every control is `--ctl-h` tall,
  which is what put the Direction label level with its neighbours.
- **Contracts reads just *auto*** when sized from the stop; the risk figure is in
  its tooltip and, as before, in the results row.
- **Settings is a sidebar row** (`.setbtn`) with its `Alt` number, not a bordered
  box. On a phone it is the gear alone, pinned to the right of the tab strip.
- **Phone header is two rows.** The wordmark and the view title are hidden (the
  selected tab names the view), and each status chip shows its `data-short` text:
  a bare green dot for saved, *Synced*, *12 to export*. Anything that needs you
  still says so in words.
- **Calendar:** a week with no trades shows only its label, no `$0.00 · 0 trades`.
  On a phone the label is `W1`, so it no longer wraps.
- **Settings panel:** the Export/Import and Storage/Defaults pairs get the same
  rule and spacing as the other groups.

---

## Changes, 4 Nov 2026 — Backtest replaces Missed

**Run `supabase/migrations/20261104130000_backtest.sql` before publishing.** It
adds `backtest`. `toRow()` sends every field, so a page that writes it against a
table without it fails every sync until it exists. `missed` stays on the table so
an older page still syncs; this page always writes it `false`.

**The sidebar is Trades, Calendar, Analytics** (`Alt 1`–`Alt 3`, settings
`Alt 4`). The Missed tab is gone.

**Live | Backtest tabs sit in the top bar**, next to the section title, on all
three. Backtest is for trades taken in replay mode: the same entry form, its own
log (numbered B1, B2, …), its own calendar and its own Analytics, and none of it
reaches a live number. `Alt B` flips between the two.

- **One switch for all three sections.** Log a backtest, open Calendar, and it's
  the backtest calendar. It always starts on Live when the page loads, so a new
  day never opens on the wrong journal.
- **Each side keeps its own half-typed trade**, so flipping the tabs mid-entry
  loses nothing and files nothing under the wrong side.
- **A backtest needs an exit**, like a live trade. (A missed trade didn't.)
- **Editing a trade shows *Logged as Live / Backtest*** to move it across.
  *Edit* from a calendar pop-up switches to the trade's side first.
- **Analytics has one table where the two meet:** *Live against backtest*, same
  range, with profit factor — does the edge from replay hold with real money?
  The old *Missed trades* table is gone.
- **Old Missed trades become backtests**, wherever they turn up — this browser's
  cache, the database, or an export file. Both meant "not part of my live
  record". The database had none when this shipped.
- Ask still reads live trades only.

---

## Changes, 4 Nov 2026 — your own setups

**Run `supabase/migrations/20261104120000_user_setups.sql` before publishing.**
It creates `user_setups`, one row per user holding the list. Without it the list
still works on each device but stays there, and the browser console logs that
it didn't sync; trades sync regardless.

**The ten fixed setup codes (P1…D2) are gone.** The Setup field starts empty and
holds only what you add: type a name in the box and press Enter (or *Add*). It is
added to your list and picked for the trade you're entering. *Edit list* puts a ×
on each button to take it off.

- **Taking a setup off the list never changes a trade.** A trade stores its setup
  as text. Edit a trade whose setup you've since removed and it shows in italics
  as retired, still picked, so saving it doesn't drop the label. Analytics keeps
  counting it under its name.
- **Same list on every device.** It syncs with the trades; the newest change wins.
  *Re-download everything* fetches it again; exports carry it and imports add any
  names you don't already have.
- Names are up to 24 characters, at most 40 of them, and matched without regard to
  case, so typing `asia sweep` picks an existing `Asia sweep` instead of adding a
  copy.
- Setups no longer have a fixed direction, so picking one leaves Long/Short alone.
- **`.segwrap`, not `.wrap`.** `.wrap` is the page container (`margin: 0 auto`);
  a button group that borrowed it got centred in its row.

---

## Changes, 3 Nov 2026 — a leaner entry form, net P&L, and more Analytics

**Run `supabase/migrations/20261103120000_entry_fields.sql` before publishing.**
It adds `exit_dt`, `fees` and `mindset`. `toRow()` sends every field, so a page
that writes them against a table without them fails every sync until it exists.

**The entry form follows the eight fields a lean journal needs** — time, instrument,
direction, entry and exit, size, net P&L, setup, state of mind — and nothing that
makes logging a chore:

- **Exit time**, optional, next to the entry time. A time earlier than the entry
  is taken as after midnight. The results row, log and viewer show how long it was
  held.
- **Fees**, so every P&L in the journal is **net**. Settings → *Fees per contract $*
  is the round-trip rate; a new trade fills Fees from it (shown as *auto*) and
  stores the number, so changing the rate later leaves saved trades alone. Trades
  from before this have no fees and their numbers are unchanged. A typed P&L is
  read as the net figure off the statement, so fees are not taken off it twice.
- **Setup** is back in the form as one-tap buttons. (Replaced on 4 Nov by a list
  you build yourself, above.)
- **State of mind** — Planned, Hesitant, Impulsive, FOMO, Revenge — one tap.
  Analytics has a **By state of mind** table with profit factor per row.
- **The screenshot is optional** and sits as a slim strip under the notes instead
  of a 320px column in front of the numbers. Paste and drop work as before.
- The notes box starts at two lines: a sentence or two is the point.

**Analytics** gained a second row of tiles (profit factor, expectancy, max
drawdown, longest win and losing runs, largest loss), the entry-time chart back
and fitted to the hours you actually trade, *Exits against the plan*, *By day of
the week*, and a fuller missed-trades table.

**Sync fix.** An edit or delete made while that trade was still uploading could
be undone — a deleted trade could come back. `pushPending()` now only marks a
record synced if it hasn't changed since it was read, and a save made mid-sync
gets its own pass straight away instead of waiting for the two-minute poll.

---

## Changes, 30 Sep 2026 — missed trades and position sizing

**Missed trades have their own tab**, `Alt 2`, between Trades and Calendar. It
is the same entry form and the same log, pointed at the trades you saw and
didn't take: they are numbered on their own (`M1`, `M2`, …), the strip above
the form reads *Would have made*, and the exit is optional because the trade
may not have played out when you log it. Nothing on the Missed tab reaches
any other number — the Trades stats, the calendar, Analytics and Ask all read
`taken()`. Analytics has one table that sets the two side by side.

Each of the two tabs keeps its own half-typed trade. Editing an existing trade
shows a *Logged as* switch, which is how a trade logged on the wrong tab is
moved; saving it says where it went.

**This needs the `missed` column.** `supabase/migrations/20260929120000_missed.sql`,
run before publishing a page that writes it — `toRow()` sends every field, so an
upsert naming a column the table lacks fails and sync stops.

**Contracts can be sized from the stop.** Settings → *Risk per trade $*. With
it set, entry and stop fill in contracts, rounded down so the trade never risks
more than the setting, and never fewer than one. Typing a size yourself turns it
off for that trade; the *auto* link next to Contracts turns it back on. The
results row shows the dollar risk, red when it is over the setting.

**The keyboard numbers moved.** Trades `Alt 1`, Missed `Alt 2`, Calendar
`Alt 3`, Analytics `Alt 4`, settings `Alt 5` (`Alt 6` with Ask on). The `Alt`
labels in the sidebar are now written from `VIEWS` at boot rather than typed
into the markup, so the next tab cannot leave a stale one.

**Two fixes on the way.** *Edit* in a calendar pop-up now takes you to the
trade's tab — it used to fill in the form on a tab you couldn't see. *Delete*
in a pop-up no longer throws away a trade you were halfway through typing, and
the calendar redraws without the deleted trade.

---

## Changes, 20 Sep 2026 — the AI features

**Two of them, both additive, both free, and both off until the function is
deployed.** Labelling reads your notes into your setup codes and a fixed tag
vocabulary; Ask answers questions about the journal. Everything about them is
in *The AI features* above, including why the keys live in an edge function
rather than in this page.

**Labelling runs on Cloudflare Workers AI and Ask on Groq**, both on free tiers
with no card — neither can bill you, they stop serving when the daily allowance
is gone. The provider is a constant at the top of the function and the browser
never learns which one answered, so swapping either is a change to one file.
Read *The honest limits of the free tiers* before trusting a confident answer
about a small slice of the journal.

**Ask is the fourth tab**, not an overlay, so the conversation survives you
going off to check a trade against it. Its transcript is kept for the session
only and is never written to disk — it is a scratchpad over the journal, not
part of it.

The view is one centred column rather than the full width the tables use — a
conversation is something to read, and on a wide monitor a full-width one is
unreadable. Before you have asked anything there is nothing to scroll, so the
whole group sits in the middle of the screen; the first answer anchors it back
to the top and the transcript scrolls inside itself from then on. That state is
`.askwrap.start`. **Do not call it `.empty`** — `.empty` is already a utility
class in this stylesheet, and a `.askwrap.empty` quietly picked up its
`text-align:center`, padding and top border.

**The keyboard numbers moved up by one past the tabs.** `Alt 1`–`Alt 4` are now
Trades / Calendar / Analytics / Ask, and **settings is `Alt 5`**. The branch that
claims `1..VIEWS.length` runs first, so a fifth tab would silently swallow
`Alt 5` the same way — the settings shortcut is written as `VIEWS.length + 1`
rather than a literal, so it moves on its own. This is the same class of bug as
the `Alt 5` crash fixed on 19 Sep.

**Analytics has a *This week* range.** Sunday to Saturday, the same week the
calendar draws a row for, and the week gold actually trades — it opens on the
Sunday evening, which is why `Sunday reopen` is a category elsewhere in here.

**Two columns were added to the log**, Setup and Tags, both filled by the
labeller and both hideable from the column picker like any other.

**The Day column names the day.** It used to read *Weekday* on four days out of
five, which is not something you can compare or act on; it now reads Sunday,
Monday, Tuesday and so on, and sorts into week order rather than into two
buckets. Sunday keeps its amber, because it is still the reopen and Analytics
still splits *Sunday reopen* against the rest.

**`tools/publish.ps1` now also refuses an `sk-ant-` key**, next to the existing
`sb_secret_` check.

**`tools/serve.py` honours `$PORT`** when no port is given on the command line,
so a tool that picks a free port can hand one over. `py tools/serve.py` still
serves 8123 exactly as before.

---

## Changes, 19 Sep 2026 — Logos

**Renamed to Logos.** Title, header, footer and export filenames. The IndexedDB is
now `logos-journal`; `migrateOldDB()` copies the old `gc-asia-trade-journal` cache
across once on first run and then deletes it, so a device that was signed out does
not lose trades that never reached the database. Exports are written as format
`logos-journal`, and `knownFormat()` still accepts the old `gc-asia-trade-journal`
files, so every export you already have still imports.

**Calendar**

- The **Today** button is gone. It set the month to the current month, so it did
  nothing at all whenever you were already looking at this month — which was almost
  always.
- **Clicking a day opens the day**, instead of throwing you to the Trades tab with a
  filter on. `rangeModal()` shows the day's net, win/loss and average R, then one row
  per trade with time, instrument, direction, outcome, notes, P&L and R. Clicking a
  row opens the full trade viewer. *Show in the log* still does the old thing.
- **Week rows are clickable too**, and open the whole week. They used to be clickable
  only when that Saturday itself had trades, and then filtered to the Saturday — so
  a row reading "Week 3 · $312 · 2 trades" could open an empty list.
- `dayFilter` is a `{from, to, label}` range now rather than a single date.

**The footer strip is gone.** The line under every view (*"Your trades live in your
own database..."*) was removed along with its `footer{}` rule, so no empty bordered
strip is left behind.

**Data is no longer a tab.** It lives behind the gear in the header (or `Alt 4`),
as an overlay. The tab bar is down to Trades / Calendar / Analytics.

### Security

- **Imports are rebuilt, not trusted.** `cleanTrade()` reconstructs every trade from
  known fields with known shapes and drops the rest. Before this, a hostile export
  file could set the internal `_dirty` flag (pushing rubbish into your database) or
  carry a screenshot id like `../../someone-else` that became a storage path.
- **Date and direction values are validated where they are formatted**, not trusted by
  every caller. `fmtDate`/`fmtTime`/`fmtDateTime` refuse anything that is not exactly
  the shape the app writes, and `dirPill()` only ever emits `long` or `short`. These
  strings go straight into `innerHTML` in a dozen places, and a trade can arrive from
  an import file or from the database rather than from the form. Ids that go into
  attributes are escaped.
- **`deploy/_headers` now carries a Content-Security-Policy**, plus `nosniff`,
  `Permissions-Policy` and `Cross-Origin-Opener-Policy`. The policy still allows
  inline script, because the whole app is one inline `<script>` — pinning a hash
  would mean recomputing it on every edit. What it does buy is a locked-down
  `connect-src` (only your Supabase project), `object-src 'none'`, `base-uri 'none'`,
  `form-action 'none'` and `frame-ancestors 'none'`.
- **`Alt 5` used to crash the page** — it indexed past the end of the views array.

---

## The old names, and why they stayed

**Decided 19 Sep 2026: keep `gcjournal.pages.dev`.** Everything below is the working
out, kept in case the decision is ever revisited.

### The URL: `logos.pages.dev` cannot be had

`*.pages.dev` subdomains are globally unique across **every** Cloudflare account,
and `logos` already belongs to someone else — it resolves to `172.66.45.34`, while
an unregistered subdomain does not resolve at all.

Cloudflare's **Rename** button on a Pages project does not help either. Its own
dialog says *"This will not impact any hostnames or deployments."* The `.pages.dev`
hostname is fixed when the project is created, so renaming `gcjournal` would only
change the dashboard label and leave the address bar alone.

### The only route to a clean `logos`: a custom domain

This account has **no domains** — none registered with Cloudflare, none added from
elsewhere — so there was nothing to attach, and buying one was not worth it for a URL
only one person ever reads.

If that changes, once you own a domain (registered anywhere — Cloudflare, Namecheap, Porkbun, whoever):

1. **Add the domain to Cloudflare** if it is not already there: Domains → Add domain,
   then point the registrar's nameservers at the two Cloudflare gives you. Wait for
   the zone to go Active. Skip this if you bought it through Cloudflare Registrar.
2. **Attach it to the Pages project:** Workers & Pages → `gcjournal` → Custom domains
   → *Set up a custom domain* → `logos.yourdomain.com`. With the zone in the same
   account Cloudflare writes the CNAME itself and issues the certificate; give it a
   few minutes.
3. **Tell Supabase about it, before you start using it:** Authentication → URL
   Configuration → Redirect URLs → add `https://logos.yourdomain.com`. Set **Site URL**
   to the same value. Leave `https://gcjournal.pages.dev` in the list until you are
   sure every device has moved over.
4. **Update the desktop shortcut** `Logos.url` and the **Live at** line at the top of
   this file.

> **Never add a redirect URL for a domain you do not control.** An allowlisted auth
> redirect pointing somewhere else can hand a sign-in token to whoever owns it. This
> is why `https://logos.pages.dev` was added and then immediately removed on 19 Sep —
> that domain is someone else's.

> The new address is a **new browser origin**. IndexedDB and the Supabase session do
> not cross origins, so every device is signed out once and needs a fresh magic link,
> and Supabase only sends two per hour. The trades are safe: they re-download from the
> database on sign-in. Move one device, confirm the trades come back, then do the rest.

The `.pages.dev` URL keeps working alongside the custom domain, so there is no
cut-over moment and nothing breaks while you migrate.

### The other two names

- **The Supabase project name** (`GC Asia Journal`) is cosmetic — a label in that
  dashboard. The ref `tpjvwmnpvjfifoclvbcm` cannot change, and nothing in the app
  reads the name.
- **`MGC` / `GC`** in the `INSTR` table are the Micro Gold and Gold futures contract
  symbols. They are not branding. Leave them alone.

# Changelog

All notable changes to this add-on will be documented in this file.

## 2.2.1
**BUMPED:** bumped to tududi v2.2.1 (from v2.2.0). A small bug-fix release: no
database migrations, no new dependencies and no add-on changes. Updating
straight from a 1.x version still works.

**New in tududi:**
- Search: a "has no Area" filter for tasks. Combine it with "has no Project"
  to find tasks that are not filed anywhere.

**Fixed in tududi:**
- Calendar and date picker no longer skip a month when you navigate from the
  29th, 30th or 31st.
- Global search no longer shows results of an earlier, slower search.
- MCP: date-only ranges in the habit tools cover whole days in your timezone,
  and `list_people` with `archived` returns active and archived contacts.

## 2.2.0
**BUMPED:** bumped to tududi v2.2.0 (from v2.1.7, via v2.1.8 - v2.1.12). The
upstream Dockerfile and start-up script are unchanged. Six database migrations
run on first start; keep **Create backup** enabled in the update dialog.
Updating straight from a 1.x version still works.

**Add-on change:**
- `config.yaml`: sets `TUDUDI_MCP_OAUTH=false`. tududi can now sign in MCP
  apps with OAuth, but that needs a public https address the add-on does not
  have. Left on, Profile > MCP would show `http://localhost:3002` and MCP
  clients without a token would be sent there. API keys work as before.

**Good to know (data clean-up by the migrations):**
- Subtasks that were moved to another project are detached from their old
  parent task and stay in the project they were moved to.
- Collaborators lose leftover access to tasks and notes that were moved out
  of a shared project or goal.
- Habits marked as done by an old backup are open again.

**New in tududi:**
- Color themes (Classic, Sage, Clay, Mulberry) and a separate Appearance page
  in the user menu; readable text on background photos.
- Daily Brief is linked from Insights and the app launcher.
- Project owners see tasks and notes that collaborators add to their projects.

**Fixed in tududi:**
- Several access and information disclosure gaps, and updated dependencies.
- Recurring tasks: the end date is included in every timezone, daily and
  weekly tasks follow the local calendar, the last occurrence counts once.
- Subtasks keep their parent's project, area and goal.
- Cancelled and archived tasks no longer count as open in the metrics.
- MCP: `list_tasks` and `create_task` reject unknown fields instead of
  ignoring them.
- A loading screen instead of a blank page while translations load.

## 2.1.7
**BUMPED:** bumped to tududi v2.1.7 (from v2.1.6). Small release with no add-on
changes: no new dependencies, no database migrations, and the upstream
Dockerfile and start-up script are unchanged. The automatic move from 1.x to
PostgreSQL works exactly as in 2.1.6, so updating straight from a 1.x version
is still fine (keep **Create backup** enabled).

**New in tududi:**
- Pomodoro: alarm sound and a notification that stays until clicked when a
  session ends (asks for browser notification permission).
- Task side panel: copy link and delete.
- Inbox: open a task right after capturing it; hint to the `/` menu.
- Today: open a calendar event's meeting link.
- Mobile: larger touch targets and text on small screens.

**Fixed in tududi:**
- Webhooks now send `task.updated` when a task's tags change.
- The code block copy button in Markdown no longer submits the task form.
- Blocked count refreshes after subtasks are completed.
- Weekday picker shows when creating a habit.
- Sidebar scrolls over items in expanded sections.
- Keyboard shortcuts show Option instead of Alt on a Mac.

## 2.1.6.1
**FIXED:** the move to PostgreSQL stopped at "Creating the tududi 2.x database
schema" with `extension "pg_trgm" is not available`. tududi 2.x needs the
`pg_trgm` extension (search indexes), which Alpine ships in a separate
`postgresql17-contrib` package; it is now installed, and the image build fails
if PostgreSQL cannot load the extension. Your 1.x data was not changed by the
failed attempt: update and start the add-on, and the move runs again from the
start.

## 2.1.6
**BUMPED:** bumped to tududi v2.1.6 (from v1.15.1). **Major update: tududi 2.x
runs on PostgreSQL only.**

**What happens on update:** keep **Create backup** enabled in the update
dialog. On first start the add-on moves your 1.x data to PostgreSQL by itself
and logs each step:
1. Starts the bundled PostgreSQL 17 (data in `/data/postgres`, password
   generated and kept in `/data`, reachable only inside the add-on).
2. Copies the 1.x SQLite database (with its `-wal`/`-shm` files), brings the
   copy up to tududi 1.15.1 and exports it with the 1.x code bundled for this
   purpose. This works from any 1.x version.
3. Creates the 1.x admin with the same email and password, then imports the
   export (all accounts with their passwords, data, attachments, images,
   shares, webhooks, calendar feeds).
4. Checks that no rows are missing and nothing was skipped, then renames the
   1.x database to `production.sqlite3.pre-2.0`. A copy of the export stays in
   `/data/backups/` and `/share/tududi-dev/`.

If any step fails, the add-on stops with a clear error and the 1.x database
is left untouched; the next start begins again from an empty PostgreSQL
database. Restoring the backup from the update dialog returns to 1.x.

Not carried over by tududi: API tokens (MCP clients need a new token),
two-factor sign-in, active sessions, SSO links and CalDAV client connections.

**Add-on changes:**
- `Dockerfile`: tududi v2.1.6; installs `postgresql17`, `postgresql17-client`,
  `su-exec`, `jq`; adds the 1.x bridge (`/opt/tududi-1x`: backend of tududi
  v1.15.1 running on the 2.x `node_modules` plus `sqlite3`, ~24 MB); build
  fails if the app or the bridge cannot load.
- `run.sh`: starts/stops the bundled PostgreSQL, runs the one-time move, then
  starts tududi and stops PostgreSQL cleanly when the add-on stops. Its own
  SQLite init/migration steps are gone (upstream `start.sh` prepares the
  PostgreSQL schema).
- `config.yaml`: `backup: cold` (consistent database backups), `timeout: 30`;
  `db_file` is kept to find 1.x data.
- New `tududi-bridge-export.js`, `tududi-addon-import.js`; removed the 1.x
  pre-2.0 export and the unused backup hook scripts.
- README: new "Updating from tududi 1.x" section; backup section updated.

**Upstream highlights (v1.15.1 -> v2.1.6):** PostgreSQL only (#1993), plus
the 2.0/2.1 releases' features and fixes; full notes:
https://github.com/chrisvel/tududi/releases

## 1.15.1.1
**ADDED:** automatic export for the move to tududi 2.x (still tududi v1.15.1)

This is the **last 1.x release of this add-on**. tududi 2.0 runs on PostgreSQL
only and cannot read this add-on's SQLite database, so this release keeps a
fresh export of all your data that the 2.x add-on will import:

- On every add-on start, and before every Home Assistant backup of the add-on
  (`backup_pre`), it writes `/data/backups/pre-2.0-export.json.gz` plus a small
  `pre-2.0-export.fingerprint` file (row counts and newest change of the
  content tables). The export is made as the first admin, so it holds every
  account. The 2.x add-on recomputes the fingerprint from the database and only
  migrates when it matches, so an outdated export is never imported silently.
- Both files are copied to `/share/tududi-dev/` (stable: `/share/tududi/`), so
  you can see and download them via Samba or the File editor.
- The export never blocks start-up or a backup: if it fails, a warning is
  logged and the previous export is kept.

**Required order for the move to 2.x:**
1. Update to this release (1.15.1.1) and start the add-on once. The log shows
   `Export written to ...`.
2. Use the add-on as normal; the export refreshes itself.
3. When the 2.x update appears, keep **Create backup** enabled in the update
   dialog. That backup refreshes the export right before the update and is
   your way back.
4. Do not skip this release: Home Assistant always installs the newest add-on
   version, it cannot step through versions. If 2.x finds no matching export it
   stops without changing your data; restore the backup from step 3, start
   1.15.1.1 once and update again.

**Add-on files:** `tududi-backup-pre.sh` (rewritten: the export), new
`tududi-addon-export.js` (copied into the image), `run.sh` (calls the export
before start-up), `config.yaml` (`backup_pre`, `TUDUDI_SHARE_DIR`).

## 1.15.1
**BUMPED:** bumped to tududi v1.15.1 (from v1.9.6)

This is the **final tududi 1.x release** and the last one that runs on the
addon's SQLite database. tududi 2.0 runs on PostgreSQL only and cannot upgrade
a SQLite install in place, so the addon stays on 1.x until a separate 2.x
migration release. Pure version bump: no addon option, `run.sh`, translation
or `build.yaml` change. Skips v1.9.7 (draft #95) and goes straight to the end
of the 1.x line (52 upstream commits).

**Before tududi 2.0 (coming in a later addon release):** v1.15.0 extended the
backup so it carries everything a SQLite install needs into 2.0 (#2052). The
recommended move will be: update to this release, sign in as admin, open
Backup & Restore and create a backup. It is written to `/data/backups`, so it
is also part of every Home Assistant backup of the addon. The log now shows an
upstream warning on every start that SQLite support ends with 2.0; this is
expected and needs no action yet.

**Upstream highlights (v1.9.7 -> v1.15.1):**
- Two-factor sign-in with TOTP and recovery codes (#1982).
- Signed JSON webhooks for reminders, task changes and a daily summary (#1963).
- Start date and time for tasks and projects (#1973); project completion date
  and a completed-projects history (#1966).
- Import tasks from Excel/CSV and export them back (#1977).
- Tasks open in a side panel (#2001); Today/Tomorrow/Weekend/Next week
  shortcuts in the date picker (#1965); more search filters (#1964).
- Shared areas reach loose tasks and restricted projects (#1984).
- Fixes: due time of recurring tasks (#1938), CalDAV due time both ways
  (#1933), calendar feeds on DST change days (#1967, #1969), MCP task tools
  accept "none" priority (#1945).
- Security backports in v1.15.1: project area/goal access check (#2057), push
  endpoints limited to browser push services (#2056, #2080).

**Checked, no change needed:**
- Upstream `Dockerfile`, `backend/cmd/start.sh` and `backend/scripts` are
  unchanged (apart from a developer email-preview script).
- New backend dependencies (`csv-parse`, `exceljs`, `qrcode`,
  `pg-connection-string`) all load with `require()` on Node 22.
- Database: 6 new migrations, all additive (webhooks, import jobs, user MFA,
  project completion date and visibility, task/project start dates).
- Two-factor secrets and webhook URLs are encrypted with the session secret,
  which the addon already generates and keeps in `/data`.
- Billing/pricing additions (Paddle, Team plans) are hosted-only and off
  without their env vars.

**Known limitation:** webhooks use the same safe-request check as CalDAV and
Apprise, so a webhook to a LAN address (for example a Home Assistant webhook
on `192.168.x.x:8123`) is refused unless `CALDAV_ALLOW_PRIVATE_HOSTS=true`. The
addon does not expose that setting yet.

## 1.9.6
**BUMPED:** bumped to tududi v1.9.6 (from v1.9.5)

Upstream release notes: https://github.com/chrisvel/tududi/releases/tag/v1.9.6

## 1.9.5
**BUMPED:** bumped to tududi v1.9.5 (from v1.9.4)

Upstream release notes: https://github.com/chrisvel/tududi/releases/tag/v1.9.5

## 1.9.4
**BUMPED:** bumped to tududi v1.9.4 (from v1.9.3)

Stable and dev move to v1.9.4 together. Upstream v1.9.3 -> v1.9.4 is a small
release (12 commits), mostly bug fixes. Pure version bump: no addon option,
`run.sh`, translation or `build.yaml` change. Upstream release notes:
https://github.com/chrisvel/tududi/releases/tag/v1.9.4

**Upstream highlights:**
- Notes: the sidebar notes tree is now a small library (#1922).
- Fixes: picking a status from a subtask row on Today (#1915), CSRF token on
  the forgot/reset password pages (#1912), inbox edits keep date, tags and
  people (#1925), quick capture keeps the project (#1921), goal date picker
  (#1918), assigned tasks in Everyone limited to what the viewer may read
  (#1926).
- CalDAV: PRIORITY, DTSTART and VALARM are mapped the way clients mean them
  (#1919).

**Checked, no change needed:**
- No dependency change. Upstream `Dockerfile` and `backend/cmd/start.sh` are
  unchanged; `backend/scripts` only gained a developer email-preview script.
- Database: 2 new migrations, both additive (an `email_deliveries` log table
  and a trial-reminder column on `billing_accounts`).
- Account emails (password reset, verification) now use translated templates
  in `backend/emails/`. The addon copies all of `backend/`, so they are
  included. Without SMTP configured nothing is sent, as before.
- Cloud-trial changes (7-day trial, `TUDUDI_PLANS_JSON`) only apply in hosted
  mode, which the addon does not use.

## 1.9.3
**BUMPED:** bumped to tududi v1.9.3 (from v1.9.1)

Stable and dev move to v1.9.3 together. Upstream progressed through
v1.9.2 -> v1.9.3 (31 commits). Pure version bump: no addon option, `run.sh`,
translation or `build.yaml` change. Full upstream notes:
https://github.com/chrisvel/tududi/releases

**Checked, no change needed:**
- Node / base image: no new backend runtime dependency; only frontend/dev
  dependency bumps (`i18next-http-backend` 4, security overrides). Upstream
  `Dockerfile`, `backend/cmd/start.sh` and `backend/scripts` are unchanged.
- Database: 4 new migrations, all additive (inline comment attachments,
  `site_visits`, Apprise settings on users, task due time + reminder columns).
- Apprise notifications (#1908): the Apprise server address and key are
  stored encrypted with the session secret, which the addon already persists
  in `/data/.session_secret`. Like CalDAV, upstream refuses private/LAN
  addresses unless `CALDAV_ALLOW_PRIVATE_HOSTS=true`, which the addon does not
  set yet, so only a public Apprise server works for now.
- Page-visit counting for the admin dashboard (`TUDUDI_VISIT_TRACKING`, on by
  default): stored only in the local database, no addresses kept, pruned after
  90 days. Behind ingress every visit comes from the Supervisor proxy, so the
  counts are rough. Left at the upstream default.
- Ingress: `public/index.html` only gained `theme-color` / `viewport-fit`
  meta tags; the dynamic `<base>` tag is unchanged, so no sed fixes are needed.

**Upstream highlights:**
- Optional due time on tasks, with task reminders
- Apprise notification channel
- Quick-capture tokens in the task name editors; inbox `~area` token, slash
  menu, coloured tokens and badges for picked tags/projects/areas
- Group page listing each member's assigned tasks
- Paste images into task comments
- Search/views: filter tasks and projects with no tags or no due date
- Calendar Day/Week views size events by duration
- Fixes: recurring tasks completed over MCP now advance; MCP accepts tags as a
  JSON array string; CalDAV floating/unresolved TZID times; non-ASCII
  attachment filenames; Dependabot security fixes

## 1.9.1
**BUMPED:** bumped to tududi v1.9.1

Jump from the previous pin (v1.6.3, 133 upstream commits). Upstream progressed
through v1.6.4-v1.6.11 -> v1.7.0-v1.7.12 -> v1.8.0-v1.8.2 -> v1.9.0 -> v1.9.1.
Pure version bump: no addon option, `run.sh` or `build.yaml` change. Full
upstream notes: https://github.com/chrisvel/tududi/releases

**Checked, no change needed:**
- Node / base image: upstream still builds on `node:22-alpine`; the addon is on
  Alpine 3.22 (Node 22.16). New backend dependencies (`web-push`,
  `disposable-email-domains-js`) are CommonJS and load fine.
- Database: 14 new migrations, all additive (`accounts`, push subscriptions,
  note backgrounds, onboarding, goal/area ordering, ...). The new `accounts`
  table stays empty on a self-hosted instance. `backend/cmd/start.sh` and
  `backend/scripts` are unchanged.
- Web Push (#1761): VAPID keys are generated on first use and stored in the
  database (in `/data`), so no new option is needed. Like PWA install, push
  needs the service worker, which still does not register behind HA ingress
  (`/sw.js` and the manifest scope are absolute paths). Non-fatal.
- New optional env vars (`REGISTRATION_MX_CHECK`, `VAPID_*`,
  `TUDUDI_BLOG_HOSTS`, `TUDUDI_TRIAL_*`, `RATE_LIMIT_SIGNUP_*`) only matter for
  hosted/Cloud instances or have safe defaults; the addon sets none of them.
- Ingress: `public/index.html` still uses the dynamic `<base>` tag and webpack
  `publicPath` is still `''`, so no sed fixes are needed.

**Upstream highlights:**
- Web Push notifications for Android, iOS and desktop
- Focus chip: scope the app to an area/project and prefill capture defaults
- Welcome page with starter picker for new accounts; first-plan welcome screen
- Shared side panel for creating and editing tasks, projects and other entities
- Notes: note backgrounds, create missing linked notes, lasting public links
- Photo backgrounds for the content area
- Skip a single occurrence of a recurring task
- Saved views and search can filter by task status
- In-app feedback with an admin inbox; admin dashboard trends and users table
- Slovak translation
- Fixes: CalDAV two-way sync after the first sync, deleted remote tasks, etag
  quoting; habits in Today/Plan; MCP `create_task`/`update_task` can assign
  area and person; blocked-state display on related tasks; backup restore
  reloads profile settings

## 1.6.3
**BUMPED:** bumped to tududi v1.6.3

Jump from the previous pin (v1.4.0-rc.1, 264 upstream commits). Upstream
progressed through v1.4.0 -> v1.4.1 -> v1.4.2 -> v1.5.0 -> v1.6.0 -> v1.6.1 ->
v1.6.2 -> v1.6.3. Addon-relevant changes first, then upstream highlights; full
upstream notes: https://github.com/chrisvel/tududi/releases

**Addon changes:**
- **Removed the `ff_enable_mcp` option.** Upstream dropped the `FF_ENABLE_MCP`,
  `FF_ENABLE_BACKUPS` and `FF_ENABLE_CALDAV` gates in v1.6.0 (#1632): MCP,
  backups and CalDAV are now always available. The option had no effect any
  more, so it is gone from the config, `run.sh`, translations and README. An
  existing saved value is ignored by the Supervisor (logged as an unknown
  option). The MCP endpoints stay protected by a Bearer API token.
- **Per-user backups now persist in `/data/backups`.** Backups under
  Profile > Backup are on by default now and upstream writes them to
  `TUDUDI_BACKUP_PATH` (#1485), which defaults to a path inside the image and
  would be lost on every addon update. `run.sh` sets it to `/data/backups`, so
  they survive updates and are part of Home Assistant backups.

**Checked, no change needed:**
- Node / base image: upstream still builds on `node:22-alpine`; the addon is on
  Alpine 3.22 (Node 22.16). New backend dependencies (`pg`, `pino`, `umzug`,
  `stripe`, `chrono-node`, `ejs`, `js-yaml` v5) load fine.
- Database startup: `backend/cmd/start.sh` now prepares the schema with
  `scripts/db-prepare.js` under `scripts/with-db-lock.js` and backs up SQLite
  with `VACUUM INTO` (#1485 and the PostgreSQL support). All scripts live under
  `backend/scripts`, which the addon already copies. SQLite remains the default;
  the new PostgreSQL mode only switches on with `DATABASE_URL`/`DB_DIALECT`.
- Hosted/Cloud mode, billing, landing page, demo sandbox and Turnstile captcha
  are all off unless their env vars are set - the addon sets none of them.
- Ingress: `public/index.html` still uses the dynamic `<base>` tag and webpack
  `publicPath` is still `''`, so no sed fixes are needed.
- `ENABLE_INBOX_CLARIFY` (build-time flag) was removed upstream together with
  the Inbox Clarify feature (#1657); `ENABLE_NOTE_COLOR` is gone too, note
  colours are always on (#1570).
- Still open upstream: the PWA service worker (`/sw.js`) and manifest scope are
  absolute, so PWA install and offline mode do not work behind HA ingress.
  Non-fatal, the app works normally without them.

**Upstream highlights:**
- Plan my day: a Today view in two modes, with AI help, candidate ordering and
  day hours
- Task relations (blocks, related to, duplicates), task comments with
  @mentions, replies and reactions, drag-and-drop custom ordering
- Attachments for inbox items, tasks, projects and notes (any file type)
- Notes: Notion-style block editing, live editor, Mermaid diagrams, public
  share links
- Habits: quit and measurable habits, skips, strength, history grid, reminders
  and colours
- Inbox: natural-language dates, recurrence and @person; one Add box for
  inbox, task, note and project
- Admin, user and guest roles; user groups; members without an email
  (sign-in links); calendar feeds shown on the Calendar page
- MCP: task comments and linking projects to goals

## 1.4.0-rc.1
**BUMPED:** bumped to tududi v1.4.0-rc.1 (release candidate)

Jump from the previous pin (v1.2.4). Upstream progressed through v1.3.0-rc.1 ->
v1.3.0 -> v1.3.1 -> v1.4.0-dev.1 -> v1.4.0-rc.1. Addon-relevant analysis first,
then upstream highlights; full upstream notes:
https://github.com/chrisvel/tududi/releases

**Addon-relevant:**
- Node / base image: upstream still builds on `node:22-alpine`, and the addon
  base image is already Alpine 3.22 (Node 22.16) since `1.2.4.1`. No new
  ESM-only startup dependency was added, so no `build.yaml` change is needed.
- New PWA support (#1343) ships `public/sw.js`. Webpack's copy step emits it
  into `dist/`, so the existing `cp -r dist/*` in the Dockerfile picks it up
  with no change. However, `frontend/index.tsx` registers the worker at the
  absolute path `/sw.js` and `manifest.json` uses `start_url`/`scope` of `/`,
  neither of which resolve behind HA ingress - so PWA install and offline mode
  will not work through ingress. Upstream catches the registration failure and
  treats it as non-fatal, so nothing else is affected.
- Pre-v1.2.0 database handling changed (#1291): `backend/cmd/start.sh` now
  redirects `DB_FILE` to the old `/app/backend/db` path instead of copying the
  file to the new location. The addon is unaffected - `run.sh` sets
  `DB_FILE=/data/production.sqlite3` and the image's `/app/backend/db` is
  always empty, so that fallback branch never fires.
- `webpack.config.js` (`publicPath: ''`) and `public/index.html` (dynamic
  `<base>` tag) are byte-identical to v1.2.4, so the ingress path handling the
  addon depends on is unchanged and the Dockerfile still needs zero sed fixes.
- Feature flags unchanged from v1.2.4 (`FF_ENABLE_MCP`, `FF_ENABLE_BACKUPS`,
  `FF_ENABLE_CALDAV`, `FF_ENABLE_CALENDAR`, `FF_ENABLE_HABITS`), so the
  `ff_enable_mcp` option and schema stay as they are.
- The `uuid` dependency was dropped in favour of the Node built-in
  `crypto.randomUUID()` (#1297). `nanoid@3` and `i18next` are still pinned
  upstream, so the addon's extra `npm install` lines for them remain no-ops.
- New optional upstream env vars are not exposed as addon options: templates
  marketplace (`MARKETPLACE_URL`, `MARKETPLACE_API_KEY`,
  `PROJECT_TEMPLATES_ENABLED`, `MAX_TEMPLATES_PER_USER`) and multi-LLM AI
  (`LLM_API_KEY`, `LLM_BASE_URL`, `LLM_MODEL`). All have safe defaults.
- Frontend build verified locally at the `v1.4.0-rc.1` tag using the addon's
  own flags: `tsc --noEmit` and webpack both pass under the
  `--max-old-space-size=2048` cap despite the new CodeMirror-based note editor
  (main bundle ~3.3 MiB).

**Features:**
- Subtasks are now first-class tasks with list visibility (#1346).
- Installable PWA with offline read and queued write sync (#1343).
- Project templates + marketplace (#1278), plus per-user area overrides for
  shared projects (#1276).
- GTD-aligned reports page with tabbed layout; sidebar reorganised with pinned
  items, boards, insights and admin sections (#1306, #1311).
- Rich note editor with wikilinks, backlinks, slash commands and note badges
  (#1340); working copy button on markdown code blocks (#1288).
- Multi-LLM AI support with a dedicated AI settings tab and user profile
  context (#1333); AI Daily Brief restored with a Today page toggle (#1331).
- MCP grew to 54 tools - goals, views and people tools added (#1334, #1335).
- People: User accounts can be linked to Person records, and a self-person is
  created for newly provisioned users (#1319).
- Today page gained a `#today` tagged-tasks section with a toggle setting.

**Fixes:**
- CalDAV: sync direction values aligned with model constraints (#1347); date
  timezone handling and ETag on collection GET (#1336); externally-synced tasks
  now viewable.
- Security: 5 production vulnerabilities patched via overrides and upgrades
  (#1338), plus a further Dependabot round (#1324).
- OIDC: UserInfo endpoint queried to supplement ID token claims (#1322); OIDC
  users can set an initial password without supplying a current one (#1320).
- Performance: N+1 notification queries no longer block API requests (#1296);
  `/api/profile` cached to stop redundant fetches on the Today page (#1312).
- SQLite: `SQLITE_BUSY` on system tag seeding fixed by passing the parent
  transaction (#1287); `user_project_areas` index creation made idempotent
  (#1301).
- MCP: shared-project permissions enforced (#1290); archived task status
  mapping corrected (#1318); tags persisted on task update (#1328).
- Habits: completions no longer double-counted in the Today overview or
  inflated on same-day completions (#1315, #1317).
- Telegram: due/deferred notifications batched into one message per user
  (#1329).
- Recurring tasks: monthly occurrence dates corrected for UTC+ timezones
  (#1313).
- Tasks: assigned person embedded in the task response so all users see the
  assignment (#1341); detail view always fetches fresh data to fix stale
  due dates on shared projects (#1293).

**Addon files changed:**
- `Dockerfile`: clone branch `v1.2.4` -> `v1.4.0-rc.1`.
- `config.yaml`: version `1.2.4.1` -> `1.4.0-rc.1`, updated description.

## 1.2.4.1
**FIXED:** startup crash-loop `ERR_REQUIRE_ESM` on v1.2.4
- Upstream v1.2.4 added `jose` v6 (ESM-only), loaded via `require('jose')` at
  startup in `backend/modules/oidc/service.js` regardless of whether OIDC is
  configured. `require()` of an ES Module needs Node >= 20.19 or >= 22.12; the
  addon base image (HA Alpine 3.19) ships Node 20.15.1, so the app crashed
  right after migrations and restart-looped.
- Bumped `build.yaml` base image from Alpine 3.19 to Alpine 3.22 (Node 22.16),
  matching upstream's own `node:22-alpine`. Alpine 3.19 is EOL and no longer
  rebuilt by HA docker-base (currently built: 3.22 / 3.23 / 3.24).
- Addon-side patch only - still pinned to upstream tududi v1.2.4.

## 1.2.4
**BUMPED:** bumped to tududi v1.2.4 (stable release)

Large jump from the previous pin (v1.1.0-dev.14). Upstream progressed through
v1.1.0 -> v1.1.1 -> v1.2.0 -> v1.2.1 -> v1.2.3 -> v1.2.4. Addon-relevant
highlights below; full upstream notes: https://github.com/chrisvel/tududi/releases

**Trust proxy / rate limiting (addon-relevant):**
- `TUDUDI_TRUST_PROXY=true` is now converted to a single trusted proxy hop
  (instead of boolean `true`) with a startup warning, fixing the
  `ERR_ERL_PERMISSIVE_TRUST_PROXY` error flood and 500s on auth routes behind
  a reverse proxy (#1273, fixes #1258). The addon still exports
  `TUDUDI_TRUST_PROXY=true`, which is correct for HA Ingress (a single proxy
  hop) - expect a new informational warning line at startup.

**Docker / data storage (addon-relevant):**
- Canonical data paths moved from `/app/backend/db` to `/app/db`, with an
  automatic copy of pre-v1.2.0 data on first start (#1250, #1269). The addon
  is unaffected: `run.sh` overrides `DB_FILE=/data/production.sqlite3` and
  `TUDUDI_UPLOAD_PATH=/data/uploads`, so data stays under `/data`.
- First-install robustness: `SQLITE_BUSY` race fixed via an `afterConnect`
  `busy_timeout` hook (#1271); migration guards for goals/people on clean
  installs (#1268); fail-fast on migration errors instead of a restart loop
  (#1269); `dotenv` made optional in startup scripts.

**Features / fixes:**
- CalDAV: fixes for viewing externally-synced tasks and aligning sync
  direction values with the backend model (#1274, #1275).
- Interactive project status icon on the main projects page (#1272).
- Calendar shows task titles instead of recurrence-frequency labels (#1253).
- Prevent subtask deletion on kanban / eisenhower / undo paths (#1252).
- Comprehensive MCP integration documentation (#1086).

**Addon files changed:**
- `Dockerfile`: clone branch `v1.1.0-dev.14` -> `v1.2.4`.
- `config.yaml`: version `1.1.0-dev.14.2` -> `1.2.4`, updated description.

## 1.1.0-dev.14.2
**ADDED:** Two HA config toggles for upstream Tududi feature flags

- `tududi_trust_proxy` (default `true`) - now exposed as a user option.
  Controls `TUDUDI_TRUST_PROXY`. Previously hardcoded to `true` in `.14.1`.
  Keep on for HA Ingress (the reverse proxy in front of every HA addon);
  disable only in advanced non-ingress setups where the upstream proxy is
  not trusted. `run.sh` logs a warning when disabled.
- `ff_enable_mcp` (default `false`) - new option, controls `FF_ENABLE_MCP`.
  When enabled, tududi exposes `/api/mcp/*` endpoints protected by a Bearer
  API token. Users must generate an API token in Profile -> API Keys to use
  the server. Matches upstream default.

Friendly names and descriptions for both options added in
`translations/en.yaml` so they render nicely in the HA config UI.

Addon-side change only - still pinned to upstream tududi v1.1.0-dev.14.

## 1.1.0-dev.14.1
**FIXED:** 401-after-login regression behind HA ingress
- Export `TUDUDI_TRUST_PROXY=true` so Tududi calls
  `app.set('trust proxy', true)`. Without this, Express ignores the
  `X-Forwarded-*` headers from HA ingress; combined with the upstream
  change in v1.0.0+ (#1008) that ties `cookie.secure` to `NODE_ENV`,
  the secure session cookie set on `/api/login` was not honored on the
  round-trip and every subsequent `/api/*` returned 401, bouncing the
  frontend to a 404 route.
- Addon-side patch only - still pinned to upstream tududi v1.1.0-dev.14.
- Upstream context: chrisvel/tududi#1023.

## 1.1.0-dev.14
**BUMPED:** bumped to tududi v1.1.0-dev.14 (pre-release)

**TUDUDI v1.1.0-dev.14 CHANGELOG:**
- fix: resolve OIDC session loss and migration failures by @chrisvel in #1023
- build(deps): bump follow-redirects from 1.15.11 to 1.16.0 by @dependabot in #1024
- fix: add CSRF token support to frontend requests by @chrisvel in #1025

**TUDUDI v1.1.0-dev.7 CHANGELOG:**
- fix: resolve OIDC authentication error with existing identities by @chrisvel in #1021

**TUDUDI v1.1.0-dev.6 CHANGELOG:**
- fix: allow Sunday selection in monthly weekday recurring tasks by @chrisvel in #1014
- fix: correct Sequelize alias case for OIDCIdentity-User association by @chrisvel in #1015
- fix: resolve inbox project creation bugs by @chrisvel in #1018
- fix: prevent Telegram polling errors from blocking container startup by @chrisvel in #1019
- fix: prevent task name truncation when creating from inbox by @chrisvel in #1020

**TUDUDI v1.1.0-dev.5 CHANGELOG:**
- feat: Add OIDC/SSO authentication support by @chrisvel in #1008
- Fix: Resolve 20 security vulnerabilities in dependencies by @chrisvel in #983
- Fix: Prevent subtasks from disappearing when updating parent task by @chrisvel in #984
- Fix: Bi-weekly recurring task scheduling for multi-day patterns by @chrisvel in #1005
- fix: add missing i18next dependency to package.json by @chrisvel in #1006
- fix: exclude cancelled tasks from Overdue and Due Today sections by @chrisvel in #1007
- fix: use correct InboxItem model name in MCP inbox tools by @oritromax in #986
- Bump hono from 4.12.8 to 4.12.12 by @dependabot in #1012
- Bump @hono/node-server from 1.19.11 to 1.19.13 by @dependabot in #1011
- Bump lodash from 4.17.23 to 4.18.1 by @dependabot in #1010
- Bump nodemailer from 8.0.4 to 8.0.5 by @dependabot in #1009

**TUDUDI v1.0.0 CHANGELOG (additions since v1.0.0-rc.3):**
- docs: Clarify tag validation rules and Inbox hashtag syntax by @vincent067 in #964

## 1.0.0-rc.3
**BUMPED:** bumped to tududi v1.0.0-rc.3 (release candidate)

**TUDUDI v1.0.0-rc.3 CHANGELOG (since v1.0.0-rc.2):**
- Fix initial due date calculation for weekly tasks with multiple weekdays by @chrisvel in #975

## 1.0.0-rc.2
**BUMPED:** bumped to tududi v1.0.0-rc.2 (release candidate)

**TUDUDI v1.0.0-rc.2 CHANGELOG (since v1.0.0-rc.1):**
- Fix visual overlap between subtasks icon and status dropdown by @chrisvel in #958
- Fix project update API to support clearing nullable fields by @chrisvel in #961
- Fix recurring task initial due date calculation to match recurrence pattern by @chrisvel in #965
- Fix Telegram notification spam by marking JSON field as changed by @chrisvel in #969
- Fix Today page task completion issues by @chrisvel in #970
- Fix project name overflow and add 6-word validation limit by @chrisvel in #972

## 1.0.0-rc.1
**BUMPED:** bumped to tududi v1.0.0-rc.1 (release candidate)

**TUDUDI v1.0.0-rc.1 CHANGELOG (since v1.0.0-dev.1):**
- Fix Telegram notification spam with channel-level rate limiting by @chrisvel in #951
- Add MCP Integration with client-agnostic instructions by @chrisvel in #953
- Fix date format inconsistency in Task detail screen by @chrisvel in #956

## 1.0.0-dev.1
**BUMPED:** bumped to tududi v1.0.0-dev.1 (pre-release)

**IMPROVED:** Zero sed fixes in Dockerfile
- Removed logo path sed workaround - fixed upstream in PR #946
  (Navbar.tsx and Login.tsx now use getAssetPath() for logo paths)
- Dockerfile now has zero sed fixes, all path issues resolved upstream

**TUDUDI v1.0.0-dev.1 CHANGELOG:**
- Add comprehensive LLM development documentation by @chrisvel in #939
- Fix date format inconsistency in Defer Until field by @chrisvel in #941
- Add URL detection to inbox processing service by @chrisvel in #942
- Fix notification deduplication to prevent pile-up in navbar by @chrisvel in #945
- fix: use getAssetPath() for logo images in Navbar and Login by @woytekbode in #946

## 0.89.0
**BUMPED:** bumped to tududi v0.89.0 (stable release)

**IMPROVED:** Session secret auto-generation
- When `tududi_session_secret` is not set (the default), the addon now
  auto-generates a cryptographically strong 64-byte hex secret on first
  start and persists it to `/data/.session_secret` (chmod 600).
- Sessions now survive addon restarts without any user configuration.
- The config field is now optional (`str?`) and hidden from the default
  options UI. Power users can still set it manually as an override.
- Previously, leaving the secret empty meant sessions were lost on every
  restart and a warning was logged asking the user to configure it.

**IMPROVED:** Simplified Dockerfile sed fixes
- Removed index.html sed rewrites (upstream publicPath and dynamic base tag handle this)
- Removed login-gfx.png sed rewrites (upstream already uses getAssetPath())
- Only logo path sed fixes remain (upstream bug: Navbar.tsx and Login.tsx
  hardcode absolute paths instead of using getAssetPath())

**IMPROVED:** Port option hidden from UI
- The port must match ingress_port (3002). Changing it breaks ingress access.
- Hidden from default options (int?) to prevent accidental misconfiguration.
- run.sh logs a warning if port is overridden to a non-3002 value.

**TUDUDI v0.89.0 CHANGELOG:**
- Fix remaining multi-weekday recurrence bugs by @chrisvel in #838
- Auto focus on new task by @chrisvel in #856
- Fix new task in mobile by @chrisvel in #857
- Update fonts to use local files by @chrisvel in #858
- Fix Sunday selection in monthly weekday recurrence by @chrisvel in #859
- Fix Telegram task display bug by escaping backslashes by @chrisvel in #860
- Fix tag validation error messages not shown to user by @chrisvel in #861
- Fix status dropdown z-index behind subtasks in project view by @chrisvel in #866
- Fix cancelled control tasks and subtasks by @chrisvel in #867
- Fix tag links for newly created tags (fixes #842) by @rylena in #843

## 0.88.5-rc.1
**BUMPED:** bumped to tududi v0.88.5-rc.1 (pre-release)

## 0.2.1
**BUMPED:** bumped tududi to v0.86.1

## 0.2.0
**BUMPED:** bumped tududi to v0.86

## 0.1.0
- **RELEASED:** Minimal viable product release.

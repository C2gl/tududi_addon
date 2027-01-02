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

## 2.1.6
**BUMPED:** bumped to tududi v2.1.6 (from v1.15.1). **Major update: tududi 2.x
runs on PostgreSQL only.** Same build as the development add-on 2.1.6.1, which
has been verified in Home Assistant (move from 1.x, login, restart).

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
   `/data/backups/` and `/share/tududi/`.

If any step fails, the add-on stops with a clear error and the 1.x database
is left untouched; the next start begins again from an empty PostgreSQL
database. Restoring the backup from the update dialog returns to 1.x.

Not carried over by tududi: API tokens (MCP clients need a new token),
two-factor sign-in, active sessions, SSO links and CalDAV client connections.

**Add-on changes:**
- `Dockerfile`, `run.sh`, `translations/en.yaml`: identical to the
  development add-on (bundled PostgreSQL 17 with `postgresql17-contrib`, the
  1.x bridge, the one-time move, clean PostgreSQL shutdown).
- `config.yaml`: `backup: cold` (consistent database backups), `timeout: 30`,
  `TUDUDI_SHARE_DIR=/share/tududi`; `db_file` is kept to find 1.x data.
- New `tududi-bridge-export.js`, `tududi-addon-import.js`; removed the unused
  backup hook scripts.
- Translations (de/fr/nl): `db_file` describes its new meaning.
- README: new "Updating from tududi 1.x" section; backup section updated.

**Upstream highlights (v1.15.1 -> v2.1.6):** PostgreSQL only (#1993), plus
the 2.0/2.1 releases' features and fixes; full notes:
https://github.com/chrisvel/tududi/releases

## 1.15.1
**BUMPED:** bumped to tududi v1.15.1 (from v1.9.6)

This is the **final tududi 1.x release** and the last one that runs on the
addon's SQLite database. tududi 2.0 runs on PostgreSQL only and cannot upgrade
a SQLite install in place, so the addon stays on 1.x until a separate 2.x
migration release. Pure version bump: no addon option, `run.sh`, translation
or `build.yaml` change. Skips v1.9.7 (draft #95) and goes straight to the end
of the 1.x line (52 upstream commits). Same build as the dev addon 1.15.1,
which has been verified in Home Assistant.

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
**BUMPED:** bumped to tududi v1.9.1 (from v1.6.3)

Stable and dev move to v1.9.1 together. Upstream progressed through
v1.6.4-v1.6.11 -> v1.7.0-v1.7.12 -> v1.8.0-v1.8.2 -> v1.9.0 -> v1.9.1
(133 commits). Pure version bump: no addon option, `run.sh`, translation or
`build.yaml` change. Full upstream notes:
https://github.com/chrisvel/tududi/releases

**Checked, no change needed:**
- Node / base image: Alpine 3.22 (Node 22.16) is still sufficient; the new
  backend dependencies (`web-push`, `disposable-email-domains-js`) are CommonJS.
- Database: 14 new migrations, all additive. The new `accounts` table stays
  empty on a self-hosted instance.
- Web Push (#1761): VAPID keys are generated on first use and stored in the
  database (in `/data`). Push and PWA install need the service worker, which
  still does not register behind HA ingress. Non-fatal.
- New optional env vars only matter for hosted/Cloud instances or have safe
  defaults; the addon sets none of them.

**Upstream highlights:**
- Web Push notifications for Android, iOS and desktop
- Focus chip: scope the app to an area/project and prefill capture defaults
- Welcome page with starter picker for new accounts
- Shared side panel for creating and editing tasks, projects and other entities
- Notes: note backgrounds, create missing linked notes, lasting public links
- Photo backgrounds for the content area
- Skip a single occurrence of a recurring task
- Saved views and search can filter by task status
- Slovak translation
- Fixes: CalDAV two-way sync, habits in Today/Plan, MCP can assign area and
  person, backup restore reloads profile settings

## 1.6.3
**BUMPED:** bumped to tududi v1.6.3 (from v1.4.0)

Promotes the stable addon to the same build as the dev addon `1.6.3`, which has
been verified in Home Assistant. Upstream progressed through v1.4.1 -> v1.4.2 ->
v1.5.0 -> v1.6.0 -> v1.6.1 -> v1.6.2 -> v1.6.3; full upstream notes:
https://github.com/chrisvel/tududi/releases

**Addon changes (same as dev 1.6.3):**
- **Removed the `ff_enable_mcp` option.** Upstream dropped the `FF_ENABLE_MCP`,
  `FF_ENABLE_BACKUPS` and `FF_ENABLE_CALDAV` gates in v1.6.0 (#1632): MCP,
  backups and CalDAV are now always available. The option is gone from the
  config, `run.sh`, translations (en/de/fr/nl) and README. An existing saved
  value is ignored by the Supervisor (logged as an unknown option). The MCP
  endpoints stay protected by a Bearer API token.
- **Per-user backups now persist in `/data/backups`.** Backups under
  Profile > Backup are on by default now and upstream writes them to
  `TUDUDI_BACKUP_PATH` (#1485), which defaults to a path inside the image and
  would be lost on every addon update. `run.sh` sets it to `/data/backups`, so
  they survive updates and are part of Home Assistant backups.

`Dockerfile`, `run.sh` and `translations/en.yaml` are now identical to the dev
addon's. No `build.yaml` change: Alpine 3.22 (Node 22.16) is still sufficient.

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
- Inbox Clarify (`ENABLE_INBOX_CLARIFY`) was removed upstream (#1657)

**Note for existing stable users:** upgrading from 1.4.0 runs the v1.5/v1.6
migrations on first start and takes an automatic SQLite backup first. Data stays
under `/data`.

## 1.4.0
**BUMPED:** bumped to tududi v1.4.0 (from v1.2.4)

Promotes the stable addon to the current upstream stable release, keeping it in
step with the dev addon (which ran cleanly in Home Assistant on the v1.4.0-rc.1
pin). Upstream progressed v1.2.4 -> v1.3.0-rc.1 -> v1.3.0 -> v1.3.1 ->
v1.4.0-dev.1 -> v1.4.0-rc.1 -> v1.4.0-rc.2 -> v1.4.0. Addon-relevant analysis
first, then upstream highlights; full upstream notes:
https://github.com/chrisvel/tududi/releases

**Addon-relevant:**
- No `build.yaml` change needed. Upstream still builds on `node:22-alpine` and
  the addon base image is already Alpine 3.22 (Node 22.16) since `1.2.4`. No
  new ESM-only startup dependency was added, so the `ERR_REQUIRE_ESM` class of
  failure cannot recur.
- No `run.sh`, `translations/` or option-schema change needed. The upstream
  runtime feature-flag set is unchanged from v1.2.4 (`FF_ENABLE_MCP`,
  `FF_ENABLE_BACKUPS`, `FF_ENABLE_CALDAV`, `FF_ENABLE_CALENDAR`,
  `FF_ENABLE_HABITS`), so `tududi_trust_proxy` and `ff_enable_mcp` stay as they
  are.
- Frontend build verified locally at the `v1.4.0` tag with the addon's own
  flags (`npm install --legacy-peer-deps`, then
  `NODE_OPTIONS=--max-old-space-size=2048 NODE_ENV=production npm run
  frontend:build`): `tsc --noEmit` clean, webpack exits 0 with only
  bundle-size warnings, main bundle ~3.3 MiB. The 2048 MB heap cap is still
  sufficient, so the Dockerfile needs no `NODE_OPTIONS` change.
- New PWA support (#1343) ships `public/sw.js`; webpack's copy step emits it
  into `dist/`, so the existing `cp -r dist/*` picks it up with no Dockerfile
  change (verified in the local build output). However, `frontend/index.tsx`
  registers the worker at the absolute path `/sw.js` and `manifest.json` uses
  `start_url`/`scope` of `/`, neither of which resolve behind HA Ingress - so
  PWA install and offline mode will not work through ingress. Upstream catches
  the registration failure and treats it as non-fatal, so nothing else is
  affected.
- New frontend flag `ENABLE_INBOX_CLARIFY` (#1364) gates the new inbox clarify
  flow. It is inlined by webpack's `DefinePlugin` at build time, so it cannot
  be exposed as a runtime addon option; left unset, which matches the upstream
  default (feature hidden) and the dev addon.
- `webpack.config.js` (`publicPath: ''`) and `public/index.html` (dynamic
  `<base>` tag) are byte-identical to v1.2.4, so the ingress path handling the
  addon depends on is unchanged and the Dockerfile still needs zero sed fixes.
- Pre-v1.2.0 database handling changed (#1291): `backend/cmd/start.sh` now
  redirects `DB_FILE` to the old `/app/backend/db` path instead of copying the
  file. The addon is unaffected - `run.sh` sets
  `DB_FILE=/data/production.sqlite3` and the image's `/app/backend/db` is
  always empty, so that fallback branch never fires.
- The `uuid` dependency was dropped in favour of the Node built-in
  `crypto.randomUUID()` (#1297). `nanoid@3` and `i18next` are still pinned
  upstream, so the addon's extra `npm install` lines for them remain no-ops.
- New optional upstream env vars are not exposed as addon options: templates
  marketplace (`MARKETPLACE_URL`, `MARKETPLACE_API_KEY`,
  `PROJECT_TEMPLATES_ENABLED`, `MAX_TEMPLATES_PER_USER`) and multi-LLM AI
  (`LLM_API_KEY`, `LLM_BASE_URL`, `LLM_MODEL`). All have safe defaults.

**Features (v1.2.4 -> v1.4.0):**
- Subtasks are now first-class tasks with list visibility (#1346).
- Installable PWA with offline read and queued write sync (#1343) - see the
  ingress caveat above.
- Full goals UX overhaul with area integration (#1354) and goal colours
  (#1357).
- Inbox: multiline capture with an autogrow textarea and first-line list
  preview (#1351); clarify flow behind `ENABLE_INBOX_CLARIFY` (#1364).
- Project templates + marketplace (#1278), plus per-user area overrides for
  shared projects (#1276).
- GTD-aligned reports page with tabbed layout; sidebar reorganised with pinned
  items, boards, insights and admin sections (#1306, #1311), sections now
  collapsed by default with the AI brief respecting the profile setting
  (#1358), plus broad sidebar UI refinements (#1359).
- Rich note editor with wikilinks, backlinks, slash commands and note badges
  (#1340); working copy button on markdown code blocks (#1288).
- Multi-LLM AI support with a dedicated AI settings tab and user profile
  context (#1333); AI Daily Brief restored with a Today page toggle (#1331).
- MCP grew to 54 tools - goals, views and people tools added (#1334, #1335).
- People: user accounts can be linked to Person records, and a self-person is
  created for newly provisioned users (#1319).
- Today page gained a `#today` tagged-tasks section with a toggle setting.

**Fixes (v1.2.4 -> v1.4.0):**
- Auth: password loss during migration prevented and NULL-digest error
  messages improved (#1365); `has_password` reported correctly for OIDC users
  (#1366); OIDC UserInfo endpoint queried to supplement ID token claims
  (#1322).
- CalDAV: sync direction values aligned with model constraints (#1347); task
  associations eager-loaded so tags and parent links reach clients (#1348);
  "ghost tasks" made deletable and stopped from coming back (#1372); date
  timezone handling and ETag on collection GET (#1336).
- Habits: frequency period respected for completion state and streaks (#1368).
- AI Assistant: `json_schema` response format for Anthropic compatibility
  (#1355); 503 `AI_NOT_CONFIGURED` instead of an opaque 500 when no LLM key is
  set (#1369, #1370); configurable `max_tokens` with content fallback for
  reasoning models (#1377).
- Inbox: empty content rejected via MCP and blank items surfaced (#1378).
- Security: 5 production vulnerabilities patched via overrides and upgrades
  (#1338), plus further Dependabot rounds (#1324, #1367, #1381).

**Note for existing users:** upgrading from 1.2.4 runs the v1.3.x/v1.4.0
migrations on first start. Existing data is unaffected - the addon keeps the
database and uploads under `/data`.

## 1.2.4
**BUMPED:** bumped to tududi v1.2.4 (from v1.0.0)

Brings the stable addon to full parity with the dev addon (1.2.4.1). Upstream
progressed v1.0.0 -> v1.1.0 -> v1.1.1 -> v1.2.0 -> v1.2.1 -> v1.2.3 -> v1.2.4;
full upstream notes: https://github.com/chrisvel/tududi/releases

**FIXED:** 401-after-login behind HA Ingress
- `run.sh` now exports `TUDUDI_TRUST_PROXY` (default `true`). Since v1.0.0
  (upstream #1008), session cookies are secure-flagged in production; without
  trust proxy, Express ignores HA Ingress's `X-Forwarded-*` headers, the
  cookie is not honored on the round-trip, and every `/api/*` call after
  login returns 401. Upstream context: chrisvel/tududi#1023.

**ADDED:** Two HA config toggles for upstream Tududi feature flags
- `tududi_trust_proxy` (default `true`) - keep on for HA Ingress; disable
  only in advanced non-ingress setups. `run.sh` logs a warning when disabled.
- `ff_enable_mcp` (default `false`) - controls `FF_ENABLE_MCP`. When enabled,
  tududi exposes `/api/mcp/*` endpoints protected by a Bearer API token
  (generate in Profile -> API Keys). Matches upstream default.
- Friendly names and descriptions added to translations (en/de/fr/nl).

**CHANGED:** base image Alpine 3.19 -> 3.22 (Node 20.15.1 -> 22.16)
- Required for tududi >= 1.2.x: upstream added `jose` v6 (ESM-only), loaded
  via `require('jose')` at startup, which needs Node >= 20.19 or >= 22.12.
  On Node 20.15 the addon would crash-loop with `ERR_REQUIRE_ESM`.
- Alpine 3.19 is EOL and no longer rebuilt by HA docker-base. Alpine 3.22
  matches upstream's own `node:22-alpine`.

**IMPROVED:** Zero sed fixes in Dockerfile
- Removed the logo path sed workaround - fixed upstream in PR #946
  (included since v1.0.0).

**ADDED:** HA backup pre/post scripts (parity with dev addon)

**Upstream highlights v1.0.0 -> v1.2.4 (addon-relevant):**
- OIDC/SSO authentication support (#1008) and CSRF token support (#1025).
- `TUDUDI_TRUST_PROXY=true` now converts to a single trusted proxy hop with a
  startup warning (#1273, fixes #1258) - expect one informational line at
  startup; correct for HA Ingress.
- Canonical data paths moved to `/app/db` (#1250, #1269) - addon unaffected:
  `run.sh` keeps data under `/data`.
- First-install robustness: `SQLITE_BUSY` fix (#1271), migration guards
  (#1268), fail-fast migrations (#1269).
- 20 dependency security vulnerabilities resolved (#983); many recurring-task,
  inbox, CalDAV, kanban, and Telegram fixes; goals and people features.

## 1.0.0
**Bumped:** tududi to V1
**tududi changelog:**
- Add comprehensive LLM development documentation by @chrisvel in #939
- Fix date format inconsistency in Defer Until field by @chrisvel in #941
- Add URL detection to inbox processing service by @chrisvel in #942
- Fix notification deduplication to prevent pile-up in navbar by @chrisvel in #945
- fix: use getAssetPath() for logo images in Navbar and Login by @woytekbode in #946
- Fix Telegram notification spam with channel-level rate limiting by @chrisvel in #951
- feat: Add MCP Integration with client-agnostic instructions by @chrisvel in #953
- Fix date format inconsistency in Task detail screen by @chrisvel in #956
- Fix visual overlap between subtasks icon and status dropdown by @chrisvel in #958
- Fix project update API to support clearing nullable fields by @chrisvel in #961
- Fix recurring task initial due date calculation to match recurrence pattern by @chrisvel in #965
- Fix Telegram notification spam by marking JSON field as changed by @chrisvel in #969
- Fix Today page task completion issues by @chrisvel in #970
- Fix project name overflow and add 6-word validation limit by @chrisvel in #972
- Fix initial due date calculation for weekly tasks with multiple weekdays by @chrisvel in #975
-docs: Clarify tag validation rules and Inbox hashtag syntax by @vincent067 in #964

## 0.89.1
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
- Removed 60+ unnecessary sed lines. Upstream already handles path
  rewriting via `publicPath: ''`, dynamic `<base>` tag, and path helper
  functions (`getApiPath`, `getLocalesPath`, `getAssetPath`).
- Only logo path sed fixes remain (upstream bug: Navbar.tsx and Login.tsx
  hardcode absolute paths instead of using getAssetPath())

**IMPROVED:** Port option hidden from UI
- The port must match ingress_port (3002). Changing it breaks ingress access.
- Hidden from default options (int?) to prevent accidental misconfiguration.
- run.sh logs a warning if port is overridden to a non-3002 value.

## 0.89.0
**BUMPED:** bumped to tududi v0.89.0

## 0.88.4
**BUMPED:** bumped to tududi v0.88.4


## 0.88.2
**BUMPED:** bumped to tududi v0.88.2

**TUDUDI CHANGELOG:**
- Fix sql issue by @chrisvel in chrisvel/tududi#723
- Cleanup statuses by @chrisvel in chrisvel/tududi#724
- Fix task long titles by @chrisvel in chrisvel/tududi#726
- Fix recur instance done by @chrisvel in chrisvel/tududi#727

## 0.88.0
**BUMPED:** bumped to tududi V0.88.0

## 0.87
**BUMPED:** bumped to tududi V0.87

## 0.2.1
**BUMPED:** bumped tududi to v0.86.1

## 0.2.0
**BUMPED:** bumped tududi to v0.86

## 0.1.1
- **FIXED:** Resolved "exec /init: exec format error" by temporarily removing aarch64 support

## 0.1.0
- **RELEASED:** Minimal viable product release.
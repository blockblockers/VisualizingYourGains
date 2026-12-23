# v0.2.7 — Cardiovascular & recovery analytics

**Current deployment guide:** [docs/v0.2.7-setup.md](docs/v0.2.7-setup.md). Includes the optional disabled-by-default founder-only scheduled sync candidate and manual API diagnostics. No new migration beyond 0006. Historical instructions below are retained for reference; follow the current guide first.

# v0.2.6 — private workspace navigation and date range update

Cumulative release including v0.2.5 FIT support. See [v0.2.6 setup and testing](docs/v0.2.6-setup.md) for the current instructions. Earlier release notes below are historical, not current feature status.

# VisualizingYourGains v0.2.5

**Current upgrade:** [v0.2.5 detailed FIT workout instructions](docs/release-v0.2.5.md). Apply migration 0006 after 0005 and run the new FIT RLS test. Older notes below are historical.

# VisualizingYourGains v0.2.3 — historical import and real fitness analytics

Private invitation-only beta. This release builds on v0.2.2 and does not require a new Supabase migration. Existing user accounts, manual measurements, and imported activity IDs remain in the same database. Personal API access remains restricted to the configured founder. Live API connection is **not verified fixed**: the reported response `{"enabled":true,"configured":true}` came from the status action only, not Garmin.

## Deploy
1. Back up your GitHub branch. Extract this ZIP and commit the contents at the root of `blockblockers/VisualizingYourGains` (include new `packages/providers/history-batch.js`, `packages/analytics/history.js`, `apps/account/history-view.js`, template CSV, scripts, tests, and updated existing files). Keep previous migrations.
2. No new SQL is required if 0003 and 0004 are already applied. Keep RLS policies; verify the existing two-user isolation tests before using private records.
3. Netlify: base blank, `npm run build`, publish `dist`, functions `netlify/functions`, Node 22. Keep `GARMIN_FOUNDER_USER_ID` set to your existing Supabase UID in production Functions scope. Do not commit Garmin credentials or raw archives. Clear cache and deploy. Check footer v0.2.3 in an incognito window.

## Import all historical files
- Unzip the Garmin export on your computer. In Garmin Historical file import, select all three `*summarizedActivities.json` files at once. Use Ctrl-click/Shift-click on Windows. Select Preview selected files, inspect the combined date range, individual file reports and sample distance/duration. Confirm with Garmin Connect before saving. Then Save new activities; imported rows are sent in batches of 100 and existing IDs skipped. Retrying an interrupted batch is safe.
- JSON: recognized wrappers `summarizedActivitiesExport` and API activity-list arrays. Archive conversion assumes distance in centimetres and durations in milliseconds, based on published examples, not the user's actual export. Timezone chosen for epoch timestamps when source local date is unavailable. Unknown or unvalidated fields omitted. A successful HTTP or parse result does not guarantee full metric coverage.
- ZIP: optional direct local parsing of ordinary non-encrypted, single-disk, non-ZIP64 archives containing summary JSON entries. Only matching summary JSON is read, not other files. Supported stored/deflate compression and CRC verification. ZIP max 150 MB; summary max 25 MB per file; 100 MB aggregate parsed text budget, 100 selected files, 50,000 records per JSON. Larger, nested, unsupported archives should be unzipped manually. Failed files are listed; valid files can still be saved. No raw ZIP is sent to the server.
- CSV: `/activity-import-template.csv` provides a narrow explicit-unit format with original Garmin activity IDs. It is NOT an automatic parser for Garmin Connect's localized CSV export, which may omit IDs. Do not invent IDs. Missing values can be blank; use metres, seconds, bpm and unweighted minutes as named.
- File preview includes a field-availability report (names and populated counts only). If coverage is poor, send that report after reviewing it for private information, not the archive or raw values. Existing activity IDs are skipped (first occurrence in selection wins); API sync updates existing rows, including nulls. Richer overlapping files are not merged yet. If using local API fallback for detailed fields, import that file first for those IDs, then import older archive files. Existing summary rows are not enriched by repeat file imports.

## API troubleshooting
The status response only confirms founder authorization. Open DevTools F12 > Network > Fetch/XHR; clear entries; click Test connection; select the new `garmin-personal?action=test` POST and inspect Response, or the visible app diagnostic. Sync uses `?action=import`. Share only response error code/status and sanitized error message; never Payload, Headers, Copy as cURL or key. If no request appears, look for local KEY_FORMAT message. The updated UI shows the action, status and stage; backend distinguishes malformed action/range, token failure and activity/database failure. No saved Garmin key, no scheduled sync. A server-side upstream rejection may still occur even though local PowerShell succeeded.

## Local API fallback (founder-only)
Open `scripts/garmin-local-export.ps1` in Notepad, paste the entire `& { ... }` block into Windows PowerShell, then enter your key and start/end dates. This exports a minimized API activity list to Documents, without storing credentials/tokens. It contains private activity data: import it directly via the website, not GitHub or chat. First try seven days. This uses the same officially documented personal endpoints tested earlier; the script has not been run in Windows PowerShell here. It is a manual import fallback, not automatic server sync.

## Private fitness analytics
- All imported activities are loaded using owner-filtered pages of 500, not just the latest 100 displayed in history. Up to 100,000 rows; no silently truncated total if cap reached.
- Calendar year or all history, activity-specific filter, mileage, recorded duration, moving minutes, Garmin vigorous/moderate minutes, duration-weighted average HR, coverage counts. Multisport parents explicitly marked true excluded to reduce duplicates; incomplete parent/child metadata may still need reconciliation. Sport keys compared case-insensitively, not merged into broad sport families yet.
- Monthly mileage, duration, vigorous minutes, PR frequency charts and accessible data tables; annual totals and activity mix. Missing metrics not zero. Monthly chart max 240 months; annual totals remain available for all years.
- HR zones 1–5 shown in minutes assuming API source seconds; validate against Garmin. Unvalidated archive zone fields omitted. Garmin vigorous minutes and higher-zone minutes separate; different sport zone configurations are not directly equivalent.
- Annual US 3,000 virtual mile target resets by selected calendar year; custom journeys use selected start/end and period. Map is illustrative, approximate straight-line segments, not licensed road geometry or actual GPS. No team scoring or saved custom routes yet.
- PR events: longest recorded distance and moving session by exact sport, computed from all available prior history before filtering; first observation is a baseline, strict improvements only. Historical completeness and local timestamp order affect observed events; no fastest split PRs until units validated. Garmin PR flag count separately. No persistent PR ledger yet.
- Body composition: compare manual cloud measurements with prior seven complete days of selected activity distance, duration or vigorous minutes using aligned charts and data table. No fabricated values or causal claims; missing training data unavailable. Scale data imports not yet implemented.

## Remaining roadmap (prioritized)
1. Validate actual archive fields/units using privacy-safe field reports; reconcile Garmin archive/API sources without losing populated data. Test production API and establish approved multi-user authorization. For personal testing, encrypted key storage and scheduled sync only after permitted and secured.
2. Original FIT/TCX/GPX support: use official FIT SDK/parser, session/lap/sample tables, ID reconciliation and overlap review. Garmin export supports original FIT, CSV and other formats; Garmin CSV without IDs must use a safe matching/review flow, not fake IDs. Detailed GPS tracks private, no automatic public maps.
3. Wellness and scale imports: inspect real daily-summary, sleep, HR, weight and body composition files; build distinct per-source metric tables with timezones and deduplication, source metadata and row policies. Add regional scale and strength set imports; missing device capabilities stay null. Build resting HR/HRV, sleep, stress, recovery, body-composition trend and lagged correlation dashboards. Actual archive formats not yet received.
4. More activity analytics: calendar heatmap, pace/power matched-workout comparisons, elevation/route maps, PR splits and persistent event ledger, verified units, training intensity by sport. More advanced body/strength overlays and minimum-sample association tests. No causal attribution.
5. Approved sharing, server-authoritative group challenges, licensed routes, privacy grants and revocation, load tests. Keep separate demo workspace and no real health data sharing until permissions and isolation tests pass.

## Validation
46 Node unit tests passed; JS syntax checks passed. Synthetic ZIP fixture contains fictional data only. Production build attempted, failed because esbuild is not installed in this environment; Netlify must build with npm dependencies. Local Chromium navigation blocked by environment policy, so browser smoke, actual Garmin archive, actual API and Supabase write/read tests are pending. No live repo or database modified.

Official references: https://developer.garmin.com/gc-developer-program/personal/swagger-docs/ ; https://github.com/garmin/connect-personal-api-python ; https://support.garmin.com/en-US/?faq=W1TvTPW8JZ6LfJSfK512Q8 ; https://developer.garmin.com/fit/articles/file-types/activity.html . Observed archive conversion example (not vendor contract): https://xgarrido1.gitlab.io/garmin_data/ .

# VisualizingYourGains v0.2.2

Private beta, December 17, 2026. This release separates historical activity extracts from recent Garmin Connect API synchronization and improves diagnostics for the v0.2.1 HTTP 400 error.

## Upgrade from v0.2.1

1. Back up the GitHub branch. Extract the release ZIP; commit the contents at the repository root (including `netlify/functions/garmin-personal.mjs`, `apps/account/garmin-view.js`, `packages/providers/garmin-extract.js`, `tests/`, `package.json`). Keep the existing Netlify site and Supabase project.
2. No additional SQL migration is required if 0004 (`garmin_activities`) was already applied. If not, apply the original 0004 migration from `supabase/migrations/`. Existing manual measurements and activities are not deleted. Keep owner-only policies and run the existing RLS isolation test with disposable accounts before storing real data.
3. Retain the Netlify `GARMIN_FOUNDER_USER_ID` environment variable for the existing founder (Functions scope, production context). Do not add a Garmin key to GitHub. Netlify build command `npm run build`, publish `dist`, functions `netlify/functions`, Node 22. Trigger a clean production deploy.
4. Open the site in an incognito window and sign in. Footer should say v0.2.2. The private workspace contains Garmin Live API sync and Historical file import. No new login is required.

## Historical file import (does not require a Garmin API key)

- Request the Garmin account export at https://www.garmin.com/account/datamanagement/ (Export Your Data). Download the archive when Garmin provides it and unzip it locally. Look for `DI_CONNECT/DI-Connect-Fitness/*summarizedActivities.json` (there can be multiple files; naming/layout can vary). Do not upload the full archive, which can contain sensitive information unrelated to fitness.
- In the Historical file import section, select one JSON file at a time, set your archive timestamp timezone (e.g. America/Phoenix), click Preview file and compare sample dates, distances and durations to Garmin Connect. If values are wrong, stop before saving and report the format using a redacted sample. Select Save new activities only when satisfied.
- Recognized formats: `[{"summarizedActivitiesExport":[...]}]`, a single such wrapper, or an array of API-format activity objects with `activityId`, `startTimeLocal` and `activityType` object. Archive conversion assumes centimetres for distance and milliseconds for durations, as observed in public export examples; actual user file not yet tested. Only a conservative subset of archive metrics is mapped. Unknown metrics remain null. If the archive lacks local date, `beginTimestamp` is converted from epoch milliseconds using the chosen timezone; travel may shift the recorded local date.
- Files are parsed client-side (25 MB, 50,000 record limits); the selected normalized rows are sent to Supabase in chunks of 100, not raw JSON. `user_id, activity_id` is the existing primary key. File import uses ignore-duplicates, so existing records remain intact. Live API sync upserts the same IDs, replacing the archive summary with the API summary for that activity (including nulls for missing API fields). Source and date basis are stored inside `metrics` JSON; no new column needed. Only import your own data. Private data is not shared.
- CSV, FIT, TCX, GPX, direct ZIP ingestion, non-activity wellness/scale exports, and detailed telemetry are not supported in this release. The goal is a small verifiable activity ingestion slice. Historical totals, PRs and geographic scoring are still not connected to the real account view.

## Recent Garmin API sync

The same Personal API endpoint that succeeded in PowerShell is called server-side. v0.2.2 removes the extra Accept header from the token POST to match Garmin's published curl example; this is a compatibility adjustment, not a confirmed fix. The key is request-only, not persisted. Enter key, Test connection, re-enter key, select 7 or 30 days, then Sync recent activities. Repeat if a full page indicates more results. Use Restart sync window to refresh. Watch must first sync with Garmin Connect. No scheduled background sync, persistent token/key storage, or streaming watch connection. Founder-only until Garmin terms permit broader access.

## If API still fails

Copy only the on-screen error message. For additional detail: browser F12 > Network > select failed `garmin-personal` request > Response tab. Copy only the JSON response (error/code/upstreamStatus). Never copy request headers, payload, Authorization, key or tokens. `KEY_FORMAT` is local validation; `GARMIN_TOKEN` is Garmin rejecting token request (upstream status reported); `GARMIN_ACTIVITY` is Garmin rejecting activity retrieval; `DATABASE_WRITE` is Supabase rejecting saving; `NETWORK_OR_TIMEOUT` reports the failed stage. If the token exchange still fails from Netlify but succeeds locally, investigate upstream/cloud egress differences before changing authentication or persisting credentials. The file path remains independent of this service.

## Verification

37 automated unit tests pass, including prior 30 tests plus seven new extract/diagnostic cases. JavaScript syntax checked. Production build could not complete locally because npm dependencies (`esbuild`, Supabase SDK) are not installed or cached; verify Netlify build. No live database, Garmin, browser storage or deployment tests were performed in this environment. Actual export format/unit coverage and duplicate handling against Supabase should be tested with a few activities first, and a second test account should confirm RLS.

References: https://developer.garmin.com/gc-developer-program/personal/personal-api/ ; https://support.garmin.com/en-US/?faq=W1TvTPW8JZ6LfJSfK512Q8 ; https://xgarrido1.gitlab.io/garmin_data/ (public archive conversion example, not official schema guarantee).

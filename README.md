# VisualizingYourGains v0.1.1 — journeys and records
Working name only. Standalone multi-device fitness intelligence platform. The product baseline is `docs/product-baseline.md` (user handoff v0.2). This first code release is a synthetic-data prototype, not a production multi-user service.

## Run on Windows / macOS / Linux
Install Node.js 22+ and Python 3 (or use any static web server). No npm dependencies are required in this prototype.

```sh
npm test
npm run build
npm run dev
```
Open http://localhost:8080. On Windows if `python3` is not recognized, use `py -m http.server 8080 --directory dist` after `npm run build`. The separate `visualizingyourgains-preview.html` can be opened directly in a browser with no tools; it is the interactive demo without the installable PWA features.

## Deploy demo (public synthetic data only)
Create a GitHub repository, upload source (do not commit secrets), and create a Cloudflare Pages project linked to it. Build command `npm run build`, output directory `dist`, root repository, Node 22. Alternatively build locally and upload the contents of `dist` as a static site. HTTPS is required for service worker/installability outside localhost. On Android use Chrome's install option when available; on iPhone Safari Share > Add to Home Screen; desktop Chrome/Edge install option when available. Physical-device installation is not yet tested. Never upload actual Garmin exports into this public demo.

## New in v0.1.1
See `docs/RELEASE-v0.1.1.md` for exact features, defaults, acceptance checks and limitations. Annual seasons, custom city endpoints, sport filters, zone summaries and PR history run on synthetic data.

## Backend next step
Create a development Supabase project (free tier suitable for initial experiments). Apply `supabase/migrations/0001_foundation.sql` using SQL editor or CLI once reviewed. It intentionally permits authenticated users to read only their own raw records, permits profile writes, and blocks ingestion and share-grant writes from clients. It is not deployed or verified against a running database. No live auth UI exists yet. Next: wire email auth, sign-out, session handling, account deletion, server-side ingestion, two-user RLS tests and explicit sharing summary endpoints. Do not use real data before passing those gates. Never place service-role keys or Garmin credentials in browser code.

## Garmin
1. Read https://developer.garmin.com/gc-developer-program/overview/ and request Starter access for multi-user OAuth. Ask Garmin about derived analytics, sharing/leaderboards, retention, monetization and fees. Personal API is founder-only; never reuse it for other users.
2. Export a small sample of your own account data (https://www.garmin.com/account/datamanagement/) or individual FIT/TCX activity, plus daily wellness CSV if available. Keep raw exports private; share only a redacted sample privately for parser design.
3. Implement ingestion adapter and official OAuth after obtaining documentation and approved scopes. No working Garmin sync is claimed; adapter deliberately throws until configured.

## Contents
- `apps/web`: responsive demo UI, install manifest, static-shell service worker.
- `packages/analytics`: metric/chart registries, aggregation, lagged Pearson correlation, zone seconds.
- `packages/geo`: explicitly schematic virtual route, clamped marker interpolation and credit conversion.
- `packages/providers`: Garmin adapter boundary, no real API calls.
- `fixtures`: deterministic fictional daily data and users.
- `supabase/migrations`: proposed initial schema and fail-closed RLS.
- `tests`: eleven unit tests. `.github/workflows/ci.yml` runs unit tests and builds static output.
- `docs`: requirements, architecture and release status.

## Known limitations
No real authentication, data import, Garmin sync, live Bluetooth, real maps, persistent challenges, or cross-user data access. Actual PWA service worker and install behavior remain unverified because local HTTP navigation was blocked in the build environment. Standalone HTML preview was browser-tested in Chromium. No React/ECharts/MapLibre dependencies installed because the npm registry was unreachable. The prototype uses plain JavaScript/SVG as a reversible design choice, with modular code retained for migration to the intended React/TypeScript/Vite stack. The annual route uses a fixed virtual target and schematic waypoints over a real low-resolution US outline; custom routes use approximate straight-line distances, not navigable routes. HR trace is illustrative and not a medical monitor. The UI is not fully accessibility audited; some controls lose focus when re-rendered. No public beta until privacy, terms, authorization, deletion, and security gates pass.

## v0.1.2 — VisualizingYourGains

The working product name is now VisualizingYourGains. Navigate to Body Composition to explore scale, segmental and tape measurements, select the time period and compare with prior seven-day activity totals. Choose My local measurements or use the manual form to add/update/delete entries. Manual entries use browser localStorage, not a secure account; use only test data on shared devices. Demo and manual datasets stay separate. Local entries are one per metric/date, in imperial mass/length units. Clinical DXA bone density requires a consistent site and method; it is not estimated from scale bone mass. No device connection, real training overlay or cloud sync is enabled. See docs/RELEASE-v0.1.2.md.

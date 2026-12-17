# v0.2.0 candidate
- Account root with email/password login, logout and password recovery via Supabase JS SDK; admin-created accounts only by design (disable signup in dashboard).
- Private manual measurement CRUD, 39 registry metrics, chart filters; RLS and DB metric/unit constraints. Date-only manual readings, one per day/metric; same-day upserts overwrite. No automated migration of old browser data. No profile UI or registration workflow.
- Previous dashboard retained at /demo/ with practice-only measurements, no persisted entries. Root service worker replaces old cache-first shell; no offline data. Netlify config bundled.
- Local Garmin read probe only; no key input or sync online until permissions and security review.
- 21 unit tests passed, no dependency installation or complete build due to network restriction, no actual DB or auth tests. See README for deployment and acceptance gates.

# Architecture decisions — v0.1.0

## Target architecture
Garmin Connect (approved OAuth + feeds) / FIT/CSV imports / future sensors → server-side ingestion → canonical activities and daily metrics in Supabase Postgres → authorized analytics summaries and scoring → responsive React/TypeScript PWA. Use Cloudflare Pages/Workers or compatible serverless hosting, ECharts and MapLibre as in baseline. Raw telemetry compressed in restricted object storage, not per-second SQL rows. Keep no paid AI dependency. Identity: Supabase Auth, user-owned records protected by RLS, summary sharing via narrow server-side endpoints. OAuth secrets encrypted server-side; no provider credentials in frontend. Separate environments. Provider contracts gate use/sharing of derived data.

## Decisions made for this release
- PulseAtlas is a provisional brand, dark graphite/teal visual identity, US customary display units for fixtures. User preference and production SI units are next.
- Dependency-free JS/SVG prototype rather than untested external packages: npm registry was inaccessible. Port view components to React/TypeScript, ECharts and MapLibre before adding production feature complexity. Core data and calculation modules are separated now.
- Synthetic 365-day daily summaries, synthetic challenge totals independent from daily chart fixtures, and fictional participants. No user data. 2,300 virtual miles is a demonstration target only. Screen-space marker interpolation will be replaced by cumulative geodesic distance on licensed geometry.
- No authentication simulation that could be mistaken for real auth. SQL migration is intentionally restricted: raw metric and activity writes, share grant mutation, and any peer reads require future backend. RLS policies must be tested with actual two-user sessions before real data.
- Initial registry is small and partial; full provenance, evidence, coverage, formula version and sharing scope fields must be implemented before real analytics. No causal inference. Correlation is descriptive Pearson only with a 30 pair / 70% gate. No automated advice.
- Direct BLE is future work, not claimed supported. Garmin bridge first, with exact sensor/watch model compatibility test. Safari/iOS import or Garmin fallback.

## Next increments and release gates
| Release | Work | Gate |
|---|---|---|
| 0.1.1 | React/Vite port or reviewed retention of JS; Supabase login; preferences; personal-data access | Two authenticated users cannot read/write others' records; logout and session handling verified |
| 0.2 | CSV/FIT import + Garmin Personal API proof | Idempotent ingest; normalized timestamps/units; real authorized data or explicit blocker |
| 0.3 | Real summaries, chart controls, export, missingness | Reconcile metrics with source, test date filters and accessible tables |
| 0.4 | Activity details, strength, recovery | Source and sport-specific coverage tests |
| 0.5 | MapLibre route + challenges | Licensed geometry, deterministic distance/minute scoring, simulated two-user and team results |
| 0.6 | Groups, consent sharing | Revocation, access isolation, edit/delete scoring ledger |
| 0.7 | HR sensor and HIIT | Actual supported sensor test; gaps, boundaries, recording fallback |
| 0.8 | Advanced analytics | Matched effort, validated registry, lag correlation, sample quality and comparisons |
| 0.9 | Approved Garmin OAuth + controlled beta | Vendor terms, secure tokens, backfill/revocation, privacy review, load test |
| 1.0 | Public release | Operational and commercial clearance |

Parallel: request Garmin Starter access now, inspect export, identify exact watch and OTbeat models, assess map licensing, and select privacy/data retention policies. See baseline sections 9 and 15 for detailed safeguards and metric validation requirements.

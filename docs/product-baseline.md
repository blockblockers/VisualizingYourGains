# Health & Performance Intelligence Platform
## Product and technical handoff — v0.2 planning baseline (analytics expansion)
**Date:** December 10, 2026 | **Status:** Proposed; implementation not started

## 1. Mission and project instructions
Build a standalone, multi-user, mobile-responsive web application/PWA that makes fitness and wellness data more useful than individual device-vendor dashboards. Combine personal analytics, hybrid-athlete performance, live heart-rate training and social virtual journeys. Garmin is the first provider, not a permanent architectural dependency. Users must not need ChatGPT, prompts, or an AI subscription. Keep recurring development costs near zero, use open-source components, and design for optional future commercialization. No product name has been selected.

In the new project, use this handoff as the baseline. Maintain a versioned Git repository, README, architecture decisions, migrations, test fixtures, release notes and deployment instructions. Start with the smallest end-to-end vertical slice; do not claim vendor integration works until tested with authorized data. Keep the application functional with imports and synthetic demo data even without vendor approval.

## 2. Product pillars and experience
- Personal health intelligence: configurable dashboard, historical trends, comparisons, goals, automatically generated statistical observations.
- Hybrid performance: strength, bodybuilding, cycling, rowing, walking, running, tennis, pickleball and HIIT/Orangetheory; distinguish sport-specific metrics and avoid misleading comparisons.
- Social fitness geography: solo and team virtual journeys, competitive races, cooperative challenges, private clubs and optional corporate wellness groups.
- Live training: compatible Bluetooth heart-rate sensors, configurable zones, workout recording and post-workout analysis.

Navigation: Overview / Health / Activities / Strength / Recovery / HIIT / Explore / Challenges / Groups / Goals / Settings. Onboarding: create account, select units/timezone/goals, connect approved provider or import files, choose sharing settings, see initial dashboard. Show empty states and metric availability; no fabricated measurements. Provide accessible keyboard navigation, high contrast, reduced motion, mobile layouts and chart tables. Use clear units and accessible zone labels, not color alone.

## 3. Garmin and provider integrations
| Path | Use | Status |
|---|---|---|
| Garmin Personal API | Founder proof of concept for own account | Official; obtain key and verify scopes/limits |
| Garmin Connect Developer Program Starter | Multi-user OAuth and supported feeds | Official; confirm enrollment, permitted usage, limits, costs and available fields |
| Enterprise access | Scale or additional features/history | Commercial terms to confirm |
| Garmin account export / FIT / TCX / GPX / CSV | Historical import and independent fallback | Implement format-specific parsers; completeness varies |
| Strava, Withings, Fitbit | Later provider adapters | Verify approval, privacy and API terms separately |
| Apple Health | Later companion app or user-authorized import | Not a direct general-purpose browser/cloud API |

Never collect provider passwords. Use approved OAuth flow, state and PKCE where specified, server-side token exchange, encrypted tokens, revocation and deletion. Personal credentials must not be repurposed for multi-user access. Use environment secrets, not committed credentials. Prefer vendor-supported push/webhooks; pull only where supported. Historical availability is not guaranteed; allow user-provided exports. Verify whether contracts permit derived analytics, challenge sharing, retention, display, and commercialization before enabling those features for vendor data. Unofficial endpoints are not production dependencies.

Provider adapter interface: authorize, disconnect, capabilities, fetch/backfill if permitted, receive events, normalize, reconcile, delete. Store source IDs, data provenance, timestamps, units, quality, device model, raw file reference and sync status. Handle retries, exponential backoff, idempotency, duplicate deliveries, rate limits and expired credentials. Preserve provider-specific metrics without pretending all vendors calculate them identically.

## 4. Data and dashboard requirements
| Area | Candidate metrics (device/API dependent) |
|---|---|
| Cardiovascular | Resting HR, HRV, VO2 max, activity HR, zones, pace/power versus HR |
| Wellness | Steps, stress, Body Battery, respiration, SpO2, activity minutes |
| Sleep/recovery | Duration, stages, score, consistency, training readiness, recovery time |
| Training | Load, effect, duration, distance, elevation, cadence, power, personal records |
| Strength | Exercise, sets, reps, weights, volume, estimated 1RM, muscle group trends |
| Body composition | Weight, body fat, muscle mass where provided |
| HIIT | HR trace, zone durations, intensity minutes, intervals, recovery and goals |

Dashboard features: drag/reorder cards, selectable 7/30/90/365-day and custom ranges, rolling averages, year-over-year comparisons, personal baselines, calendar heatmaps, drill-downs, annotations, exports, metric overlays with clearly labeled axes, trend summaries, custom goals and benchmark history. Strength exercise aliases and manual editing; mark estimated 1RM as an estimate. Compare similar workouts and conditions rather than treating all activities as equivalent. Keep missing data null rather than zero.

Statistical engine (no paid AI required): rolling mean/median, regression, robust anomaly detection, baseline deviations, trend and goal forecasts, lagged Pearson/Spearman correlations, confidence intervals where appropriate and minimum sample counts. Correlation explorer selects two metrics, date window, lag, filters and scatterplot; display sample size, missingness and confounders; no causal or diagnostic claims. Generate template-based insights only when data quality and thresholds justify them. Optional future AI is opt-in, bounded by budget and consent, and not essential to functionality. Proprietary scores must disclose formula and limitations; do not diagnose or prescribe treatment.

## 5. Virtual journeys and social geography
### Core feature
A person or team selects a real-world route (e.g. Phoenix, AZ to Washington, DC). Exercise earned anywhere advances a virtual marker along the route. The marker is NOT the person's physical location. Provide preset routes and later custom origin/destination/waypoints. Show completed/remaining segments, percent complete, total actual activity, virtual credited distance, milestones, ETA, recent progress, avatars and leaderboard. Display route geometry and landmarks rather than merely drawing a straight line. Phoenix–DC prototype can use synthetic 2,300-mile target only if explicitly labeled demo; final length comes from licensed route geometry.

### Challenge types
- Solo distance, competitive race, cooperative group total, team relay, season-long league, invitation-only club.
- Sport-specific walking/running/cycling/rowing; mixed activity with explicit equivalence weights; steps, elevation, active-minute and consistency challenges.
- Active-minute journey example: 30 eligible minutes = 1 virtual mile; keep actual minutes and virtual miles separate. Elevation-only challenges can use mountain profiles instead of horizontal distance.
- Heart-rate-zone goals should reward completing personalized safe ranges, not encourage maximum intensity or endless high-zone competition.
- Optional corporate groups with no employer access to individual health data by default; aggregate reporting only after legal/privacy review.

### Map implementation
Use MapLibre GL JS, licensed OSM-derived or other basemaps, GeoJSON route layers, geodesic segment distances and optionally Turf.js. For each route version, persist polyline and cumulative length array. Precompute route on creation, cache geometry under provider terms, interpolate coordinates at cumulative credited distance, clamp at finish. For competitive journeys render individual progress markers; for cooperative journeys render shared marker plus contributions. Route version is immutable after start. Do not call routing API for each workout or map refresh. Use a compliant tile source; public OSM tile servers are not a guaranteed free commercial CDN. Consider PMTiles/static regional maps and simplified geometry for cost control; include attribution and license requirements. For custom routes use an approved routing service or self-host only when justified by usage. Use appropriate walking/cycling/driving geometry for the virtual experience; not navigation guidance.

### Rules and fairness
Persist challenge start/end, timezone, eligibility, allowed sports, source policy, metric, conversion factor, caps, manual-entry policy, teams, visibility and scoring version. Credit activities in challenge time window with documented boundary handling. Do not count daily steps plus the same workout distance, duplicate Garmin/Strava activities or both OTF and Garmin records of a single class. Use normalized activity identity and overlap matching with user review. Store actual vs credited units; default distance contests to comparable sports or separate divisions. For minutes use elapsed active time, not double-weighted provider intensity minutes unless rules explicitly say so. Recompute deterministically after edits/deletes; retain adjustment ledger. Prevent self-editing leaderboard totals; mark manual entries; allow moderator review and tie rules. Offer personal rest goals and avoid manipulative streaks.

### Views and future enhancements
Map race replay/time slider; checkpoints and landmark cards; country/state progress; world map/globe; elevation profile; projected finish dates using trailing pace (show uncertainty); daily/weekly activity heatmap; team contribution stacked bars; pace comparison; milestone notifications; virtual postcards and badges; private group challenges and optional public leaderboards. Real GPS tracks and geographic heatmaps are private, opt-in and redact start/end/home locations before sharing. Public virtual avatars use display name, not real location, health readings or exact workout timestamps. Provide leave/block/report controls and consent revocation. Group sharing of provider-derived totals requires permitted vendor terms.

## 6. Orangetheory / live HR sensor strategy
### Priority A: Garmin as recording bridge
Test the user's exact OTbeat Burn or other sensor with their Garmin model. Compatible OTbeat Burn variants broadcast Bluetooth/ANT+; a compatible Garmin can record external HR during a cardio/HIIT activity. Try ANT+ if available to preserve Bluetooth for studio connection; confirm simultaneous pairing and studio behavior, not guaranteed. Sync workout to Garmin and ingest HR trace if API/export permits. Garmin does not automatically supply studio treadmill/rower telemetry, official Splat Points, or Orangetheory benchmark history. User can record class as HIIT and tag it OTF.

### Priority B: direct Bluetooth in web app
Prototype Web Bluetooth on supported HTTPS Chromium desktop/Android environments. User explicitly selects sensor; check standard BLE Heart Rate Service 0x180D and measurement characteristic 0x2A37; parse flags for 8-/16-bit HR and optional RR intervals; subscribe to notifications. Test exact OTbeat/OTconnect model; proprietary BLE payloads may not expose the standard service. Record timestamped samples, signal status, reconnect, pause/resume, stop/save; use local buffer/IndexedDB and batched uploads, not per-second server writes. Respect background/screen-lock limitations and explicitly show recording interruption. Browser Safari/iOS support is limited; use Garmin/import fallback or later native companion. PWA alone cannot guarantee reliable background capture or direct ANT+ access. Never connect to another member's sensor without permission; no interference with studio system.

### Priority C: post-class data and official account access
Support user-entered summaries and permitted report/file imports with confirmation, source labels and deduplication. Explore official Orangetheory partnership for OAuth/history, if available. No verified public commercial API identified as of this handoff; unofficial libraries are research references only, not a supported production approach. Do not scrape private endpoints or store studio login passwords. Studio treadmill/rower metrics, exact class summaries and benchmark history require actual authorized source or manual entries.

### Live dashboard
Large BPM and % personalized max HR, current zone, elapsed/active time, zone duration bars, rolling HR chart, intensity points, target progress, interval timer, session history, post-session report, recovery between intervals, class comparisons, optional sound/vibration with consent. Default OTF-style example zone bands: grey <61%, blue 61–<71%, green 71–<84%, orange 84–<92%, red >=92%; configurable and labeled as approximate, with personalized max HR and versioned thresholds. Confirm current studio zone boundaries/rounding before claiming equivalence. Compute points as accumulated valid seconds >=84% / 60 (show whole completed minutes for points), optional target 12–20 minutes, not more-is-better. User may choose different thresholds and lower targets. Do not assert identical official Splat Points: max HR, sampling, rounding and missing data may differ. Use generic intensity-point naming unless brand rights permit otherwise.

For zone time, integrate elapsed time between valid HR samples with bounded gap (e.g. 5 seconds, configurable), exclude pauses/missing signal, show coverage and unknown time. Validate max HR and zone settings; do not automatically infer safe exertion from age alone. Fitness feedback is informational, not emergency monitoring. No high-intensity incentives beyond goal range; users should follow clinician/studio guidance where applicable.

## 7. Architecture and cost controls
Proposed stack: React + TypeScript + Vite PWA; Apache ECharts; MapLibre; Cloudflare Pages/Workers; Supabase Postgres/Auth/RLS; object storage for compressed FIT/HR traces (Supabase or R2 after evaluation); GitHub CI; server-side TypeScript ingestion, optional Python tooling for file parsing if required. Static frontend and client-side rendering/calculations where practical; authoritative challenge scoring on backend. Use webhooks, batching and incremental summary updates. Store daily rollups and compressed raw series; use indexes, pagination, retention policy consistent with contracts and user rights. Avoid always-on compute and mandatory LLMs. Browser computation must not expose another user's records. Use database backups, tested restores and usage alarms before launch.

Planning estimates, NOT vendor quotes: development $0–5/mo plus domain; 100–500 active users $5–30/mo; 500–1,000 $25–50; 1,000–5,000 $30–100; 5,000–10,000 $50–200. Costs highly dependent on sample density, tile traffic, egress, sync frequency and storage. Excludes Garmin/other vendor licensing, maps beyond free quota, legal, support, tax, labor, payment fees and AI. Recheck free-tier quotas, commercial eligibility, uptime, backups and current prices. For sizing: 1,000 users x 60 minutes x 1 sample/sec x 20 workouts/month = 72 million HR samples/month; batch/compress rather than individual SQL rows. Load-test before public release. Add hard spending caps, abuse controls and rate limits where possible.

Optional monetization after contractual clearance: free basic dashboards, one provider and basic challenges; proposed $4.99/mo advanced correlations, customization, extended analytics and multi-provider features. Do not lock legally required data exports/deletion behind payments. Pricing is a hypothesis, not commitment. Model conversion, transaction fees, licensing, map usage, support and retention before selecting plan.

## 8. Database sketch
All personal records carry user_id, timestamps and provenance. Suggested tables:
- profiles, preferences, consent_events, connections (encrypted tokens in restricted storage), devices, sync_jobs, ingestion_events, imports.
- activities (canonical identity, provider links, sport, start/end, duration, distance_m, elevation_m), activity_sources, activity_samples_refs, laps, strength_sets, exercise_catalog, daily_metrics, sleep_sessions, metric_definitions, goal_definitions, goal_results, insight_results.
- hr_sessions, hr_sample_chunks, hr_zone_config_versions, hr_zone_summaries, interval_events.
- routes, route_versions, milestones, challenges, challenge_rule_versions, memberships, teams, invitations, activity_credits, challenge_progress, moderation_events.
- groups, group_members, sharing_preferences, audit_events, subscription_entitlements (optional).

Use SI units internally, UTC timestamps plus original timezone, local-day definitions, source-specific unique constraints. RLS on all user-owned tables; group results served via narrow authorized views/API, never raw health tables. Service-role credentials remain server only. Challenge credits unique per canonical activity + challenge + rule version; use transaction/upsert and recalculation. Store raw payload only if needed and permitted. Test deletion cascades and object cleanup.

## 9. Security, privacy and compliance
Private by default. Explicit consent for each provider and sharing scope; disconnect, export, delete, opt out, retention controls; data minimization. Encryption in transit/at rest and dedicated token encryption; least privilege; row-level isolation; audit logs without secrets/health payloads; secure OAuth redirects, CSRF, XSS prevention, webhook validation where supported, abuse prevention, dependency scanning, recovery procedure. Use synthetic demo data in development and screenshots. No health data advertising or sale. Separate public avatar progress from actual location and raw HR. Document incident response and assess applicable consumer health privacy laws, FTC breach rules, state laws, GDPR if relevant and vendor terms with qualified counsel before launch. HIPAA applicability is not automatic. Decide age eligibility; initial private adult beta recommended. Do not promise compliance before review.

## 10. Implementation roadmap and acceptance gates
| Version | Deliverable | Gate |
|---|---|---|
| 0.1 | Repo, auth, RLS, responsive shell, demo data | Two users cannot access one another's records |
| 0.2 | FIT/CSV import and personal Garmin proof | Authorized real data or documented blocker; duplicate import safe |
| 0.3 | Overview and metric explorer | Accurate units, missing values, date filters and export |
| 0.4 | Activity, strength, sleep and recovery | Sport-specific comparison and provenance tests |
| 0.5 | Virtual journey MVP | Phoenix–DC route, markers, deterministic distance/minutes credit, solo/group demo |
| 0.6 | Groups and challenges | Invitations, privacy, team scoring, duplicates/edits handled |
| 0.7 | HIIT dashboard and sensor prototype | Known test samples reproduce expected zones; real sensor test or explicit blocker |
| 0.8 | Statistical insights and custom dashboards | Minimum samples, lag, uncertainty, configurable cards |
| 0.9 | Approved multi-user OAuth, sync, security beta | Provider permissions, revocation/deletion, load/cost tests |
| 1.0 | Public launch if approved | Commercial terms, privacy/legal review, operational readiness |

Parallel early work: apply for Garmin developer access; inspect personal export; identify exact OTbeat and Garmin models; test external sensor pairing and BLE service; choose licensed map source. Build simulated map and HR prototype early, not dependent on vendor access. Add Stripe or equivalent only after launch model selected.

Testing: unit tests for route interpolation (zero, midpoint, finish, beyond finish, antimeridian), cumulative distance, minute conversion, timezone/DST, overlapping activities, duplicate events, edits/deletion, paused workouts, HR boundary values (61/71/84/92%), missing sample gaps and max HR changes. Integration tests for import, token expiry/revoke, webhook retry, RLS and cross-group access. E2E two-user challenge, cooperative total, privacy settings, mobile chart accessibility, Bluetooth disconnect/reconnect and unsupported browser fallback. Confirm totals reconcile with actual source records; no exact OTF score claim unless validated. Performance test compressed telemetry, map tile requests and large history.

## 11. Proposed repository layout
```text
apps/web/                 # PWA UI, charts, maps, live sensor UI
apps/api/                 # Worker API, OAuth, webhook handlers
packages/domain/          # canonical models, units, scoring rules
packages/providers/       # Garmin/import adapters, future providers
packages/analytics/       # statistical insights, HR zone calculation
packages/geo/             # routes, interpolation, milestones
supabase/migrations/      # schema, RLS, indexes
fixtures/                 # synthetic data and licensed sample routes
tests/                   # unit, integration, end-to-end
docs/                    # decisions, security, provider contracts, release notes
```
CI: lint, typecheck, unit tests, integration/RLS tests, build; preview deployment with synthetic data. Separate dev/staging/prod credentials. Maintain .env.example, setup instructions and migration rollback plan. Never put secrets in front-end bundle.

## 12. First new-project prompt
Read this handoff as the product baseline. Create the v0.1 architecture and implementation plan for a standalone multi-user PWA with Garmin-first ingestion, virtual map journeys, group challenges and HIIT/OTbeat support. Prioritize zero-cost development, privacy and extensibility. Start with an executable repo scaffold, synthetic fixtures, authentication/RLS schema, dashboard shell and a demonstration Phoenix-to-Washington virtual challenge. Do not assume vendor approvals or live API access. Provide a versioned handoff, tests and deploy instructions for each release. Identify decisions requiring my input, but make sensible documented defaults for reversible choices. Keep AI optional and all ordinary user workflows inside the web app. Follow section 15 as the detailed visualization, statistical analytics and consent-based peer comparison specification; build metric and chart registries from the outset.

## 13. Open decisions / external dependencies
Product name and branding; initial target audience; actual Garmin and OTbeat models; Garmin Starter commercial terms, fees, data scopes/history/derived sharing; exact OTF sensor BLE support and coexistence with studio; official OTF data access; map provider/license/quota and route presets; data retention, jurisdiction, adult-only beta, free/paid tier and challenge fairness rules. No vendor access, hardware pairing, route calculation, pricing contract or load testing was performed for this handoff. Architecture and budgets are proposed defaults, not commitments.

## 14. Reference links (reviewed December 10, 2026)
- Garmin developer overview: https://developer.garmin.com/gc-developer-program/overview/
- Personal API: https://developer.garmin.com/gc-developer-program/personal/personal-api/
- Developer FAQ: https://developer.garmin.com/gc-developer-program/enterprise/program-faq/
- Health API: https://developer.garmin.com/gc-developer-program/enterprise/health-api/
- Activity API: https://developer.garmin.com/gc-developer-program/enterprise/activity-api/
- Garmin export: https://www.garmin.com/account/datamanagement/
- OTF product information: https://www.orangetheory.com/en-us/product-information
- OTF HR zones: https://www.orangetheory.com/en-us/articles/understanding-heart-rate-zones-and-how-they-help-boost-your-fitness
- OTF app FAQ: https://www.orangetheory.com/en-us/app-faq
- Garmin sensor pairing example: https://www8.garmin.com/manuals/webhelp/GUID-0F89E6A5-EC1C-4382-964E-27DC4B5FC932/EN-US/GUID-A00BCA10-7BC7-41D5-AA1A-29CF0EFC7E68.html
- OTbeat Burn manual (third-party mirror): https://manualsfile.com/product/k4smlw2uo21.html
- Web Bluetooth compatibility: https://developer.mozilla.org/en-US/docs/Web/API/Web_Bluetooth_API
- MapLibre: https://maplibre.org/maplibre-gl-js/docs/
- OSM tile policy: https://operations.osmfoundation.org/policies/tiles/
- Map data options: https://makewithmaplibre.com/data/
- Hosting pricing (verify at implementation): https://supabase.com/pricing ; https://developers.cloudflare.com/workers/platform/pricing/
- Unofficial OTF library (research only): https://otf-api.readthedocs.io/en/stable/guides/workouts/

## 15. Advanced visualization and analytics specification (v0.2 planning revision)

### 15.1 Product mandate
Treat analytics and visual storytelling as first-class features, not a collection of vendor-style widgets. Every visualization must answer an identifiable question, support drill-down to source data, expose relevant context and enable personal or authorized peer comparison where meaningful. Research established sports-science and visualization practices before implementing each metric; record source, formula, limitations and validation evidence in a versioned metric catalog. Novel metrics are experimental until validated. All workflows remain inside the standalone web app; no paid AI dependency.

### 15.2 Universal analysis controls
- Scope: me; me versus my past; individually selected consenting friends; selected teams/private groups; eligible all-platform aggregate; named public challenge participants only with explicit permission. All-platform never means unrestricted access to personal records.
- Time: workout, hour, day, week, month, quarter, year, lifetime; rolling 7/14/28/30/90/180/365 days; custom dates; calendar-period versus trailing-window comparison; same period last year; training block; challenge season; before/after a user event.
- Alignment: absolute date, elapsed workout time, distance, interval number, days since challenge start or training block start. Toggle local dates and shared challenge timezone where appropriate. No mixing of incomparable bin durations.
- Filters: sport, device, source, workout type, indoor/outdoor, intensity, route, terrain/elevation, duration, data quality, optional self-reported perceived effort, weather where available and permitted. Cohort filters: activity type, experience, optional broad age bands and other voluntarily supplied relevant characteristics; never infer sensitive traits. Explain selection bias.
- Measures: sum, count, duration-weighted mean, median, min/max where meaningful, quantiles, rolling variability, per-session and per-active-day rates, baseline-relative change, percentiles, absolute and percent changes with zero-denominator handling. Show eligible observation counts, data coverage, units and last sync.
- Linked interactions: crosshair, brush/zoom, click a point to open activity/day, toggle series, synchronized time windows, save view, CSV of authorized displayed data, printable report, keyboard navigation and accessible table alternative. Share saved configuration separately from data. Users can pin any approved view to their dashboard.

### 15.3 Visualization catalog and use cases
| View | Question / interaction | Comparison scope | Priority |
|---|---|---|---|
| KPI cards + sparklines | What changed versus a defined prior period? | Self, authorized peer aggregate | MVP |
| Linked time-series small multiples | How do resting HR, HRV, sleep, load and stress evolve together? | All allowed scopes | MVP |
| Calendar heatmap | Which days/seasons show consistent training or missing data? | Self, selected users with consent, aggregate | MVP |
| Cumulative distance/minutes curves | Am I on track and who is progressing fastest? | Self, group, challenge | MVP |
| Goal bullet chart and pace-to-target | How close am I to my weekly target or virtual finish? | Self, opted-in group | MVP |
| Virtual journey map and elevation profile | Where is each avatar; what landmarks are next? | Solo/team/competition | MVP |
| HR zone timeline + stacked duration bars | How was effort distributed within/across workouts? | Self; explicitly shared summaries | MVP |
| Workout overlay/replay | Compare intervals, recovery, pace, power and HR at equal elapsed time or distance | Self, consenting peers | P1 |
| HR/workload scatter and efficiency frontier | Is output improving at a comparable cardiovascular effort? | Self, comparable consented cohort | P1 |
| Route segment replay | Compare pace/HR/elevation for repeat routes; align by distance | Self; sanitized shared routes only | P1 |
| Correlation matrix and lag heatmap | Which associations recur and at what time offset? | Self, qualified aggregate analysis | P1 |
| Scatterplot + fitted line + residuals | Is the association robust, nonlinear or outlier-driven? | Self; cohort aggregates where permitted | P1 |
| Rolling correlation timeline | Did an association change across training blocks? | Self, qualified aggregates | P2 |
| Distribution histogram, ECDF, box plot | Where do my comparable sessions fall within a distribution? | Self, qualified cohort | P1 |
| Percentile fan / peer bands | How does my progress compare with median and interquartile range? | Consented aggregate | P1 |
| Indexed growth chart | Who has improved most from their own baseline? | Self, selected peers, eligible cohorts | P1 |
| Fitness fingerprint radar | How balanced are explicitly defined normalized dimensions? | Self, selected consenting peers | P2 |
| Fitness landscape scatter | How do training volume, consistency and recovery vary across participants? | Binned aggregate; no identifiable health scatter by default | P2 |
| Activity mix treemap / stacked bars | Which sports dominate my training time? | Self, consenting peers, team aggregate | P1 |
| Hour-of-day × weekday heatmap | When do I train, sleep or recover best? | Self, broad aggregates | P1 |
| Training block before/after slopegraph | Which comparable metrics changed after a program? | Self, authorized aggregate | P1 |
| Personal record timeline | When did I set milestones in pace, distance, power and strength? | Self, opt-in records | P1 |
| Strength progression and muscle-group volume | Are lifts progressing and training distribution changing? | Self, opt-in shared results | P1 |
| Recovery phase plot | How does today's load relate to next-day baseline deviations? | Self, qualified aggregate | P2 |
| Animated challenge replay / 3D globe | How did virtual teams move over time? | Challenge participants | P2 |
| Cohort journey flow | What share of users reached each milestone? | Qualified group aggregate | P2 |

### 15.4 Heart rate and multisport metric catalog
Define each metric's exact formula, input source, valid population, sample frequency, aggregation, minimum coverage, context, units, exclusions and version. Use user-specific max HR and resting HR where appropriate, preserving effective dates and source. Do not assume age-predicted max HR is exact. Distinguish measured from estimated and vendor-derived metrics.

- Absolute HR (bpm), resting HR, overnight HR, peak HR, duration-weighted mean, median and percentiles; show sampling coverage and distinguish daily resting HR from a workout minimum.
- Relative intensity: %HRmax = 100 × HR / HRmax; %HR reserve = 100 × (HR - resting HR)/(HRmax - resting HR). Reject invalid denominators; never silently mix zone methods. Display configurable zones, target-range time, interval time, time above/below target, zone transition count with hysteresis, and actual covered seconds. No interpolation over long signal gaps; paused time separate. Independent OTF-style points use documented threshold and duration; do not call official Splat Points unless validated.
- HR recovery: HR at standardized interval end minus HR 60 or 120 seconds later, with protocol, posture/activity, recovery type and sample coverage retained. Compare like protocols, not arbitrary workout ends. No clinical interpretation.
- Matched-effort efficiency: median speed at selected HR band or watts at selected HR band during stable comparable segments; exclude warm-up, pauses, steep/variable conditions where possible; show pace in min/km or min/mi separately. Alternative matched-workload HR at similar speed/power. HR kinetics lag makes short intervals unsuitable for steady-state comparisons.
- Cardiac drift exploratory metric: ratio of external output to HR in comparable first/second steady-state halves; drift = 100 × (1 - ratio_second/ratio_first), with explicit protocol and coverage. Heat, hydration, terrain, fatigue and duration can alter results; do not interpret as diagnosis.
- HRV: preserve measurement method (e.g., RMSSD versus unspecified vendor metric), time of measurement and units; compare personal rolling median and variability under similar measurement conditions; avoid raw cross-device ranks. Optional log transform for compatible positive RMSSD values.
- Workload: distance, moving/elapsed time, ascent, power, cadence, sets/reps/weight, session RPE × duration if entered; separate external work from internal response. Optional zone-weighted minutes with documented configurable weights, labeled experimental workload proxy; no claim of validated injury prediction or universal training score.
- Distance: total by sport, pace bands, longest activity, cumulative distance, elevation per distance, repeat-route benchmarks, distance per active day; indoor estimated distance labeled. Never convert rowing/cycling/running miles into equivalent physical effort without explicit challenge rules.
- Goals: target-range adherence, weekly minutes, consistency, distance/strength progression, individual baseline improvements, planned recovery days. Do not reward maximal HR, excessive intensity, exercising through illness or compulsive streaks. Pause goals and support rest days.
- Multi-metric hypotheses: sleep duration versus next-morning HRV; load versus next-day resting HR; sleep consistency versus matched-session output; stress versus sleep; workout time of day versus perceived effort; strength volume versus lift progression; distance versus cumulative training minutes; elevation/heat versus matched-pace HR. Each observation is descriptive, not a causal or medical recommendation.

### 15.5 Statistics and comparison methodology
- Use pairwise aligned observations with documented lag direction (X on day t versus Y on t+k). Provide negative and positive lags, 0/1/2/3/7/14 days presets and custom bounds; use actual calendar dates, not row offsets when dates are missing. Disclose missingness and sample size for each cell.
- Pearson for linear association and Spearman for monotonic association; scatterplots reveal nonlinearity/outliers. Support raw, detrended and within-person baseline-relative views; explain that overlapping rolling averages and repeated observations induce autocorrelation and spurious correlation. Never present unadjusted ordinary independent-sample significance as reliable for serial data. Use appropriate block bootstrap or time-series modeling only after validation; otherwise label descriptive only.
- Suggested initial product gate: 30 paired daily observations and 70% coverage for exploratory correlation, with higher requirements for inference; these are engineering defaults, not statistical guarantees. Constant series, insufficient samples, invalid units and incompatible sources return unavailable. No extrapolation across missing dates. For automated scanning use prespecified hypotheses, false-discovery control where inference is justified, independent validation periods and report effect sizes/uncertainty rather than cherry-picked strongest values.
- Within-person and between-person relationships are different. Do not pool repeated daily measurements as independent people. For aggregate analysis compute per-person summaries or appropriate repeated-measure methods, then cohort distributions; weight people equally by default. Show cohort eligibility, time window, sample counts and measurement compatibility; account for survivorship/selection bias and confounding. No clinical population norms unless externally validated.
- Baselines: trailing personal median, IQR or robust MAD with minimum coverage; exclude current observation from baseline. Version formulas and avoid future-data leakage. Indexed progression = 100 × current/baseline only for positive meaningful baselines; for HR/HRV show absolute and percent change without assuming higher/lower always better. Compare equivalent elapsed challenge windows and similar sports; show absolute output alongside relative change.
- Forecasts: simple recent median/mean eligible credit rate, uncertainty/scenario range and remaining target; no ETA when rate unavailable or zero. Validate against holdout periods and never imply a guaranteed finish.
- Template insights include metric, period, effect magnitude, n, quality caveat and link to evidence. Example: 'Across 42 matched rides, median HR at 150–170 W was 5 bpm lower than the prior period; conditions may differ.' Do not state causation. Support dismissing insights and choosing frequency.

### 15.6 Social comparison permissions and fairness
Implement a metric-specific share grant (owner, recipient/group/public challenge, metric/summary type, date range, expiry, consent version). Scope defaults to private; separate opt-in for anonymized platform benchmarks, named peer comparisons, public challenge scores and location. Explicitly authorize each health metric category, not merely friendship. No live HR or precise GPS sharing by default. Revocation invalidates API responses, caches and saved shared views; exports already received cannot be recalled. Block/mute/report, invitation controls, private groups and moderation. Adult beta by default.

All-users views should default to aggregate median, IQR, deciles, histogram or binned density, never a raw table of everyone. Proposed initial suppression floor: 30 distinct consenting eligible users per released aggregate bucket; increase if risk warrants. This is not anonymity or legal compliance. Prevent differencing via overlapping filters, query limits, approved coarse cohorts, suppression of small complementary buckets, cache consistency, rounded counts and reviewed aggregate release policies. No health-data rankings across all users. Public challenge rankings only for approved metrics, explicit participation and vendor-permitted usage. GPS heatmaps require separate opt-in, coarse aggregation, minimum distinct-user thresholds and home/work redaction; keep virtual position distinct from real location.

For friends/groups offer side-by-side small multiples, selected series overlays, baseline-indexed progress, shared challenge maps, cumulative distance/minutes, goal completion and team contribution. Do not use HRmax, HRV, raw resting HR or highest-intensity minutes to determine a winner. Rank fair metrics by sport-specific rules or explicitly disclosed equivalent credits; provide personal improvement and consistency alternatives. Label missing data versus zero and synchronize comparison windows. No data provider sharing beyond contractual approval; use imported data/demo fixtures until rights are verified.

### 15.7 UI design and performance standards
- Chart selection by task: lines for time trends, bars for comparisons (zero baseline), scatter for relationships, distributions for variability, maps for spatial questions, small multiples for many users. Use radar only for defined normalized profiles with visible individual values and limitations; area is not a score. Prefer aligned scales and panels over dual axes; if needed clearly label axes and avoid misleading apparent correlations. Show raw points or extrema when smoothing/downsampling could hide peaks.
- Direct labels, units, clear legends, accessible palette, patterns/line styles in addition to color, adequate contrast, screen-reader chart summary/data table, keyboard operation, touch targets, reduced motion and responsive rendering. Avoid 3D distortions except optional geographical globe. Never silently truncate axes or imply continuity over missing data. Show relevant uncertainty bands, not ornamental precision. Provide metric definition and provenance on click.
- ECharts for primary plots, MapLibre for geo, shared chart configuration schema; evaluate specialized libraries only when required. Use server-side authorized aggregates, client-side rendering and Web Workers for expensive local calculations. Level-of-detail sampling with min/max preservation, lazy-load raw HR/FIT telemetry, progressive rendering, cached route geometry and precomputed daily/weekly summary tables. No per-view paid AI calls. Cache keys include identity, permissions, cohort version, filters and metric version; never serve cached private data to another user.
- Metric registry fields: id, version, display_name, description, unit, required_inputs, source_compatibility, aggregation, timezone_policy, formula, eligibility, coverage_threshold, interpretation, privacy_class, allowed_sharing_scopes, validation_tests, evidence_urls. Chart registry fields: id, supported_metrics, scope, grain, encodings, filters, accessible_summary, data_contract, interaction_config, fallback. Analytics API returns values, units, window, n, coverage, provenance, formula_version, uncertainty where valid and suppression reason.

### 15.8 Development and acceptance criteria
MVP (v0.3 and v0.5–0.6): chart registry, date/filter controls, time series, heatmap, distance/minutes goals, individual and group virtual journeys, authorized comparison overlays, consent model. P1 (v0.4, v0.7–0.8): HR zone analysis, session replay, comparable-workload efficiency, distributions, correlation explorer, saved views and selected-user comparisons. P2 (post-MVP): cohort benchmarks after privacy/vendor review, lag matrix, rolling correlations, fitness fingerprints and richer animated views. Treat roadmap priorities as additions to section 10 rather than delaying v0.1 foundations.

Acceptance tests: known synthetic series reproduce expected sums, weighted HR, zone seconds, HRR, drift, percentile, Pearson/Spearman and lag results; verify timezone/DST, gaps, constant series, duplicates, incompatible devices, invalid baselines, outliers and no future leakage. Test correlation with autocorrelated but unrelated series, multiple-testing false discoveries and Simpson's paradox fixtures. Confirm comparable-workload selection and no unqualified causal claims. Verify two users cannot access each other's raw data without grants; expired/revoked grants invalidate cache; small cohorts suppressed; filtering cannot trivially reconstruct individuals; public maps reveal no actual GPS. Test visual snapshots with color-vision accessibility, keyboard and screen-reader table, mobile performance, large histories and downsampling preserving peaks. Initial targets: typical dashboard interactive within 2 seconds after data loaded on representative device; chart changes within 250 ms for cached summary data; benchmark and adjust rather than guarantee. Track hosting cost per active user, bytes per workout and queries per dashboard.

### 15.9 Research references and verification status
Reviewed December 10, 2026. These sources inform design principles; they do not validate proposed proprietary metrics or prove device integration.
- UK Office for National Statistics, visualization principles: https://service-manual.ons.gov.uk/data-visualisation/guidance/principles
- ONS, uncertainty: https://service-manual.ons.gov.uk/data-visualisation/guidance/showing-uncertainty-in-charts
- UK Government Analysis Function, charts: https://analysisfunction.civilservice.gov.uk/policy-store/data-visualisation-charts/
- Accessible charts checklist: https://analysisfunction.civilservice.gov.uk/policy-store/charts-a-checklist/
- Berkelmans et al., Heart Rate Monitoring in Team Sports (2018): https://pmc.ncbi.nlm.nih.gov/articles/PMC5990631/
- Buchheit, Monitoring training status with HR measures (2014): https://www.frontiersin.org/journals/physiology/articles/10.3389/fphys.2014.00073/full
- The athlete monitoring cycle: https://bjsm.bmj.com/content/51/20/1451
- NIST, autocorrelation: https://itl.nist.gov/div898/handbook/eda/section3/eda35c.htm
- Garmin Health API: https://developer.garmin.com/gc-developer-program/enterprise/health-api/
Open decisions: cohort size and privacy release policy, precise scoring rules, metric validation protocols, eligible data sharing under vendor contracts and performance budgets. No actual user data, hardware, cohort privacy evaluation or implemented chart tests have been conducted. Proposed defaults are reversible engineering choices, not clinical standards.

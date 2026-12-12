# VisualizingYourGains v0.1.2

- Rebrand display name, application manifest, package name, cache and responsive wordmark. Preserve earlier challenge, activity, intensity and PR screens.
- Body metric registry: mass, fat %, skeletal muscle, estimated bone mass, water, fat-free mass, fat mass, BMI, visceral fat index, BMR, clinical DXA density, 13 tape sites and five segmental regions with muscle/fat mass and fat %. Metric availability depends on source.
- Independent fictional dataset and browser-local manual dataset. Manual upsert by metric/date; edit/delete, numeric/date validation, date-window trends and bilateral same-day difference. No manual data is sent to a server or mixed into demo. Local storage is not encrypted by the app and is not account-scoped.
- Aligned charts plus baseline-indexed overlay (first matched observation = 100 when both starting values are positive) of the selected body measurement and preceding seven-day training (minutes, distance, or Z4+Z5), filtered by sport; no causal claims. Real training overlay is disabled until real data ingestion. No extrapolation of observations. Demo is not a validation study. No body composition PR rankings.
- Draft owner-only database migration; not applied/tested against Supabase. Future adapters must retain device, method, region/site, source ID, units and timestamps; normalize mass/length to SI at ingestion and preserve original units. For DXA retain site and protocol; never combine different sites. No vendor integration has been authorized or tested. Same-day local readings overwrite; production should retain timestamps, device changes, quality and multiple readings per day.
- Next: authorized Garmin Health/scale feed availability, generic CSV import, metric/imperial preferences, Withings API evaluation, per-exercise strength logs and nutrition context, real-data matched training-block comparisons with minimum coverage. No automatic ranking of activities by causal benefit.

Sources (device capability, not integration approval):
- https://www.garmin.com/en-US/newsroom/press-release/sports-fitness/2020-measure-more-with-the-index-s2-smart-scale-from-garmin/
- https://support.withings.com/hc/en-us/articles/10974250686353-Body-Scan-Learn-more-about-Segmental-Body-Composition
- https://developer.withings.com/developer-guide/v3/integration-guide/surveys/data-api/all-available-health-data-body-scan/
- https://pubmed.ncbi.nlm.nih.gov/33929337/

Validation: 16 Node tests passed. Chromium content-render tests passed navigation, controls, manual save/restore/edit/delete with mocked storage, mobile width and no JS errors. Direct file/HTTP navigation was blocked by environment policy; real localStorage persistence and PWA installation remain unverified.

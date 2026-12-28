# ChargeMap AI — updated build notes

This revision preserves the existing India-wide application and adds the missing evidence-data integration layer.

## What is now implemented
- CSV upload + basic validation for district EV registrations, road/traffic indicators, grid capacity and candidate-site constraints.
- Data-readiness endpoint with record and coverage counts.
- Per-district intelligence endpoint that returns observed EV, road/traffic and grid records and leaves missing observations null.
- Candidate-site feasibility ranking using only supplied factors, with factor-weight coverage shown.
- Site Recommender source updated to display district evidence and uploaded feasibility candidates.
- Added data templates, sourcing/quality guidance, API tests and stricter saved-model dependency pins.

## What is deliberately not fabricated
The source ZIP did not contain validated district-level EV registrations, measured traffic counts, spare grid hosting capacity or verified buildable parcels. Therefore the corresponding CSV templates are empty. The app cannot honestly train a district EV-demand model or validate real site feasibility until real observations are supplied. The existing population-coverage recommender remains the fallback and is labelled as such.

## Verification
- Backend/API test suite: 11 passed in the build environment.
- Existing prebuilt frontend remains in `frontend/dist`.
- The updated React source is in `frontend/src`; regenerate the frontend bundle after installing Node dependencies with `cd frontend && npm ci && npm run build`.
- The test environment had scikit-learn 1.8.0 while the supplied model artifacts were serialized with 1.9.1, so test output includes version warnings. `backend/requirements.txt` now pins scikit-learn 1.9.1 and xgboost 3.1.3; launch scripts require Python 3.11+.
- External live OSM services and the frontend rebuild were not verified in this environment.

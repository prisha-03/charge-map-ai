# ChargeMap AI — EV Charging Intelligence for India

District-level analysis of EV charging infrastructure: **where is supply thin compared with similar districts, and where would a new charger reach the most unserved people?**

Built from 28,439 charging stations, 734 district boundaries and WorldPop 2020 population. React website + FastAPI backend + a reproducible ML pipeline.

![overview](docs/screenshots/overview.png)

## Run it (one command)

The website is already built (`frontend/dist`), so you only need Python 3.11+ (the saved model artifacts were serialized with scikit-learn 1.9.1).

```bash
./start.sh            # macOS / Linux      (Windows: double-click start.bat)
```
Then open **http://127.0.0.1:8000**. (API docs: `/docs`.)

Manual equivalent:
```bash
cd backend
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --port 8000
```

**Developing the frontend** (hot reload, needs Node 18+): run the backend as above, then in another terminal
`cd frontend && npm install && npm run dev` → http://localhost:5173. After changes, `npm run build` refreshes `frontend/dist`.

## What's in the website

| Page | What it does |
|---|---|
| Overview | National KPIs, stations by state, states furthest below the national pattern, largest district gaps |
| Map & gaps | District choropleth (status, shortfall, stations, population…), state filter, station layer (zoom in), district details |
| Districts | Search / filter / sort all 734 districts |
| Site recommender | Pick a district → greedy max-coverage finds the best new charger locations from the 1 km population grid |
| ML models | Cross-validated model comparison, feature importance, honest caveats, what-if predictor |
| EV forecast | National EV sales 2025–2030 scenarios with rolling-origin backtest |
| Live city search | Your original OpenStreetMap city lookup (needs internet) |
| Evidence layers | Upload district EV registrations, road/traffic, grid capacity and candidate-site constraints; coverage and missingness are explicit |

## The ML, and how far to trust it

**Task.** Predict the *recorded number of charging stations* in a district from population, area, density, urban share (share of people in ≥1000/km² cells), densest-cell size, population within 50 km and distance to a big city. Districts with far *fewer* stations than comparable districts are flagged as **underserved**.

**What makes the evaluation credible**
- **Spatial cross-validation:** 5 folds grouped by *state* (whole states held out), with **nested** hyper-parameter tuning.
- **Baselines to beat:** mean, and "stations ∝ population".
- **No leakage:** no feature is derived from the station count. (The earlier gap-category classifier in `train_models.py` was trained on the very variables that defined its label, so its ~87 % accuracy is not meaningful. It is kept for reference and marked.)
- Predictions used for the gap analysis are **out-of-fold**.

**Results** (state-held-out CV, 734 districts)

| Model | MAE | R² | Spearman ρ |
|---|---|---|---|
| Mean baseline | 37.5 | −0.02 | −0.23 |
| Stations ∝ population (baseline) | 29.4 | 0.28 | 0.68 |
| Poisson GLM | 26.8 | 0.41 | 0.72 |
| Random Forest | 26.9 | 0.30 | 0.72 |
| Ridge (log target) | 24.9 | 0.35 | 0.72 |
| Gradient Boosting (Poisson) | 25.0 | 0.33 | 0.76 |
| XGBoost (Poisson) | 24.2 | 0.20 | 0.77 |
| ANN (MLP, log target) | 23.0 | 0.41 | 0.78 |
| **Median ensemble of the 6 models (production)** | **23.5** | **0.41** | **0.76** |

Read this honestly:
- The ensemble beats "stations ∝ population" by about **20 %** MAE. A real but **modest** improvement, not a precise forecaster.
- Fold-to-fold std is ~7–11 MAE, so the ranking of the top models is **indicative, not proven** (no significance test was run).
- Random 5-fold gives MAE 20.1 vs 23.0 for the same model: random splits are optimistic for geographic data.
- For the biggest districts the models **disagree by up to ×3** (e.g. South 24 Parganas: 297–1,019 expected stations). That is why the app shows the **min–max range** across models, and only calls a district "underserved" when ≥ half the models independently flag it. **Treat the direction as reliable, the exact shortfall number as approximate.**
- Adding latitude/longitude helped Random Forest, but it is deliberately excluded: it lets a model memorise "this region has few stations", hiding the regional gaps we want to find.

**What "expected" means.** It is *what comparable districts have*, not *what the district needs*. Stations exist where demand **and** investment exist.

**National EV-sales forecast.** Only 10 yearly points per series, so no ML beyond trend models. Rolling-origin backtest sMAPE is ~70 % for **every** model, so the output is a wide-range scenario. The 2024 value (total sales −36 % vs 2023) looks suspicious: verify it against Vahan/SIAM. A "without 2024" variant is provided. The forecast is national and is **not** allocated to districts.

**Site recommender.** Greedy maximal coverage on the 1 km WorldPop grid (aggregated to ≈ 3 km cells): a cell is "served" if a station is within the service radius; each new site maximises the *unserved population* it brings in range. It optimises **population coverage, not EV demand**, and returns cell centres, not verified parcels.

## Known limitations (please read before presenting results)
1. **No district-level EV registrations** → charging *demand* is not modelled. The single most valuable next step is a Vahan export at state/district level (all states, incl. private two-wheelers and cars, ideally monthly). Then train a demand model and replace the population weights in the recommender.
2. Station data is incomplete (about half of rows lack power/port counts). "Zero stations" can mean "not mapped".
3. Boundaries are geoBoundaries 2021 (e.g. Andhra Pradesh still has 14 districts); one placeholder polygon ("DATA NOT AVAILABLE") is dropped.
4. WorldPop 2020 population (sums to 1.407 bn, consistent with the raster) is an estimate.
5. Population-only coverage ignores roads, traffic, highways, grid capacity and land. OSM roads/highways are the natural next layer.

## Completing demand and real-world feasibility (new)

The project now includes validated-input workflows for the four missing evidence layers: district EV registrations, road/traffic, grid capacity and candidate-site constraints. Templates are in `backend/data/enrichment/templates/`; the API reports coverage at `/api/data-readiness`, exposes per-district evidence at `/api/districts/{district_id}/intelligence`, and ranks uploaded candidate sites at `/api/site-candidates/{district_id}`. The website's Site Recommender shows the supplied district evidence and any uploaded candidate shortlist.

**Important:** no authoritative district EV, traffic-count or spare-grid-capacity dataset was present in the uploaded ZIP. These are not safe to invent or infer from unrelated data. The new workflow accepts source-backed CSVs and keeps unknown values null. Until those files are supplied, the core site optimiser still uses population coverage and is labelled accordingly. The relative site score uses road access (25%), traffic (25%), grid capacity (30%) and land availability (20%), renormalising weights for observed fields only; it is a screening score, not engineering approval. See `backend/data/enrichment/README.md` for source and validation guidance.

## Re-create everything from raw data
```bash
cd backend
python run_pipeline.py              # ~5 min: features → train/tune/evaluate → forecast
python run_pipeline.py --skip-train # fast: skip model tuning
python -m pytest tests              # API tests
```
Steps: `build_features.py` (dedup stations, district join, raster statistics, state inference, web geometry) → `train_final_models.py` (nested spatial CV, ensemble, gap analysis) → `forecast_ev_national.py`.

## API (FastAPI, see `/docs`)
`GET /api/summary · /api/meta · /api/states · /api/districts (GeoJSON) · /api/districts/table · /api/districts/{id} · /api/stations · /api/gaps · /api/models/report · /api/forecast/national · /api/recommendations/{district_id}` · `POST /api/predict` (what-if) · `GET /api/live/stations?city=` (OpenStreetMap) · `GET /api/data-readiness` · `GET /api/districts/{id}/intelligence` · `GET /api/site-candidates/{id}` · `POST /api/data/upload/{kind}`.

## Folder structure
```
ChargeMap-AI/
├── start.sh / start.bat          one-command run
├── backend/
│   ├── app/                      FastAPI (main.py, store.py, reco.py, services.py)
│   ├── build_features.py         step 1
│   ├── train_final_models.py     step 2 (models, CV, ensemble, gaps)
│   ├── forecast_ev_national.py   step 3
│   ├── run_pipeline.py           runs 1→3
│   ├── common.py                 shared helpers + feature definitions (used by training AND API)
│   ├── tests/                    pytest API tests
│   ├── data/raw|processed        inputs / intermediate files
│   ├── outputs/final/            model report, predictions, saved models, charts
│   └── *.py (others)             your original exploration scripts (kept; superseded by the three above)
├── frontend/                     React + Vite (src/), prebuilt in dist/
└── docs/screenshots/
```

Data: station records from public sources you collected; boundaries © geoBoundaries (ODbL); population © WorldPop; map tiles © OpenStreetMap contributors.

## Added in the research/epoch-training update

- State-level EV registration extracts (2020–2025) are included under `backend/data/raw/ev_registrations/`. These cover 21 states/UTs and are **state/category/year**, not district/RTO-level. They are retained as a separate adoption dataset and are not misrepresented as district demand labels.
- Dataset inventory, coverage and limitations: `backend/data/metadata/dataset_register.csv` and `DATASET_SOURCES_AND_NEXT_DOWNLOADS.md`.
- Configurable ANN epoch training: from `backend/`, run:

```bash
python train_ann_epochs.py --epochs 500 --patience 40
```

The run records the requested epoch budget and actual completed epochs (early stopping can stop sooner), per-epoch loss history, test predictions, metrics, loss plot and model under `backend/outputs/ann_epoch_training/`.

**Reproducibility note:** The included epoch-training run used 500 maximum epochs and early stopping patience 40; it completed 171 epochs. On its 80/20 random split (not spatial holdout), it obtained MAE 26.667, RMSE 81.409 and R² 0.360. This is a separate ANN training experiment for recorded district station counts, not EV charging demand. Do not compare it directly to the state-grouped spatial cross-validation results in `backend/outputs/final/model_report.json`.

## Data still requiring acquisition / validation

The India-wide OSM road extract is large (~1.6 GB); source and acquisition instructions are in `DATASET_SOURCES_AND_NEXT_DOWNLOADS.md`. BEE lists a 26-Oct-2025 public charging-station PDF. Nationwide transformer-level spare-capacity data and district-level EV registrations/charging sessions were not available as verified, clean open tables in this build. They remain explicit data gaps, not synthetic data.
## Frontend rebuild

The React source is in `frontend/src`. The launcher rebuilds the production frontend automatically when source files are newer than `frontend/dist/index.html` (Node.js/npm must be installed). To build it manually:

```bash
cd frontend
npm ci
npm run build
cd ..
```

Then start the app with `./start.sh`.

# ChargeMap AI — dataset sources and acquisition status

## Integrated in this package

- Existing cleaned charging stations (28,439 records) and district/geospatial/population features.
- EV registration extracts supplied with this project: `backend/data/raw/ev_registrations/`.
  - `ev_registrations_state_year.csv`: 126 rows × 3 columns.
  - `ev_registrations_state_category.csv`: 357 rows × 3 columns.
  - `ev_registrations_state_category_year.csv`: 2,142 rows × 4 columns.
  - Coverage: 21 states/UTs, 2020–2025. This is state-level, not district/RTO-level. Treat 2025 as potentially partial-year.
- Dataset inventory: `backend/data/metadata/dataset_register.csv`.

## Additional datasets: verified source links, not falsely represented as already downloaded

1. **Road network:** Geofabrik India OpenStreetMap extract: https://download.geofabrik.de/asia/india/ . The PBF is approximately 1.6 GB and changes frequently; use the included downloader only when needed. OSM attribution and ODbL terms apply.
2. **Public charging stations cross-check:** BEE E-Mobility page: https://beeindia.gov.in/show_content.php?lang=1&level=2&lid=67&ls_id=345 . It lists public charging station data dated 26 October 2025 as a 7.4 MB PDF. Extract/validate before merging; do not append blindly to the current station file.
3. **Land use/land cover:** ISRO NRSC Bhuvan: https://bhuvan-app1.nrsc.gov.in/2dresources/bhuvanstore2.php and https://www.nrsc.gov.in/nrscnew/Apps_LULC.php . Some products require account/request or service access; verify license and resolution before use.
4. **Grid/substation capacity:** CEA https://cea.nic.in/ and state DISCOM/SLDC portals. A complete, verified nationwide open geospatial dataset with transformer-level spare capacity was not identified. Do not fabricate capacity or infer it from substation points.
5. **Population:** Existing WorldPop 2020 raster remains in the project. Newer annual population grids can be sourced from https://www.worldpop.org/ after verifying product/period and licensing.
6. **EV registrations:** Use VAHAN dashboard https://vahan.parivahan.gov.in/ for current official reporting. The supplied extract is not a district-level dataset. For district-level modelling, obtain RTO-level exports with clear reporting periods and category definitions.

## Modelling guardrail

The current district model target is recorded station count (supply), not EV charging demand. State-level EV registrations are included as a separate adoption dataset but are NOT joined to districts or used to claim district-level demand. A genuine demand model requires an observed target such as charging sessions, kWh dispensed, utilisation, or an explicitly documented proxy with limitations.

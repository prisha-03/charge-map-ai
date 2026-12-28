@echo off
REM One-command start (Windows). Creates a virtual env on first run, then serves API + website.
python -c "import sys; raise SystemExit(0 if sys.version_info >= (3,11) else 1)"
if errorlevel 1 (echo ChargeMap AI requires Python 3.11+ for its saved ML model artifacts. & exit /b 1)
cd /d "%~dp0backend"
if not exist venv python -m venv venv
call venv\Scripts\activate
pip install -q -r requirements.txt
echo Open http://127.0.0.1:8000  (API docs: /docs)
uvicorn app.main:app --port 8000

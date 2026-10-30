@echo off
rem Serves the GANH! web build locally and opens the browser.
rem Needs Python installed (https://www.python.org/downloads/). Windows-only helper.
setlocal
cd /d "%~dp0"
echo Serving GANH! web build at http://localhost:8080 ...
echo (Keep this window open while playing. Press Ctrl+C to stop.)
start "" "http://localhost:8080"
python -m http.server 8080 2>nul
if errorlevel 1 (
  py -3 -m http.server 8080
)
if errorlevel 1 (
  echo.
  echo Python was not found. Install it from https://www.python.org/downloads/
  echo ^(tick "Add python.exe to PATH" during install^), then run this file again.
  pause
)
pause

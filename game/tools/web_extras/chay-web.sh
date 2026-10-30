#!/bin/sh
# Serves the GÁNH! web build locally and opens the browser. macOS / Linux helper.
cd "$(dirname "$0")" || exit 1
PY=python3
command -v python3 >/dev/null 2>&1 || PY=python
command -v "$PY" >/dev/null 2>&1 || { echo "Can python3 / python khong co tren may. Cai Python roi chay lai."; exit 1; }
echo "Phuc vu GÁNH! ban Web tai http://localhost:8080 ... (Ctrl+C de tat)"
( sleep 1
  xdg-open http://localhost:8080 2>/dev/null || open http://localhost:8080 2>/dev/null || true ) &
exec "$PY" -m http.server 8080

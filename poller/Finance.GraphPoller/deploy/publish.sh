#!/usr/bin/env bash
# Produces a self-contained-ish framework-dependent publish folder for the
# Finance Graph poller. Copy the ./publish folder to the UAT/prod server.
set -euo pipefail
cd "$(dirname "$0")/.."
OUT="${1:-./publish}"
echo "Publishing Finance.GraphPoller -> $OUT (Release)"
dotnet publish Finance.GraphPoller.csproj -c Release -o "$OUT"
echo
echo "Published. Sanity check that the SQL + config shipped:"
ls -1 "$OUT" | grep -E "Finance.GraphPoller.dll|appsettings.json|web.config" || true
ls -1 "$OUT/database" 2>/dev/null || echo "WARNING: database/ folder missing from publish output!"
echo
echo "On the server: set Graph__ClientSecret (machine env var), then deploy/install-service.ps1"

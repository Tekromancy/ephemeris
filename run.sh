
git checkout main && git pull --ff-only
git apply --check /tmp/ephemeris-v1.0.2-http-bounds.patch
git apply /tmp/ephemeris-v1.0.2-http-bounds.patch
python3 bin/ephemeris bar-json
git add -A
git commit -m "Release Ephemeris v1.0.2 — bounded HTTP byte ceilings, wall-clock transfer deadlines & sync budgets"
git tag -a v1.0.2 -m "Ephemeris v1.0.2"
git push origin main --follow-tags
git rev-parse HEAD

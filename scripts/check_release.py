#!/usr/bin/env python3
"""Fail closed: route documentation or demo UI is not implementation evidence."""
import json
from pathlib import Path
root = Path(__file__).resolve().parents[1]
rows = json.loads((root / 'docs/API_COVERAGE.json').read_text())
# Internal endpoints must be reviewed, not called by mobile.
mobile = [row for row in rows if '/internal/' not in row['path'] and not row['path'].endswith('/webhooks/livekit')]
missing = [row for row in mobile if row['status'] != 'verified integrated' or not row.get('evidence')]
for row in missing:
    print(f"BLOCKED {row['service']} {row['method']} {row['path']}: {row['status']}")
print(f"{len(mobile)-len(missing)}/{len(mobile)} mobile operations verified with evidence")
raise SystemExit(bool(missing))

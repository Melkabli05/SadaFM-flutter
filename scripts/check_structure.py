#!/usr/bin/env python3
"""Check project-local imports and basic feature boundaries (not a Dart analyzer)."""
from pathlib import Path
import re
import sys
root = Path(__file__).resolve().parents[1]
lib = root / 'lib'
errors = []
files = sorted([*lib.rglob('*.dart'), *(root / 'test').rglob('*.dart')])
for file in files:
    source = file.read_text()
    for uri in re.findall(r"^\s*(?:import|export|part)\s+['\"]([^'\"]+)['\"]", source, re.MULTILINE):
        if uri.startswith('package:sadafm_mobile/'):
            target = lib / uri.removeprefix('package:sadafm_mobile/')
        elif ':' not in uri:
            target = file.parent / uri
        else:
            continue
        # Flutter generates this file during gen-l10n.
        if target == lib / 'l10n/app_localizations.dart':
            continue
        if not target.is_file():
            errors.append(f'{file.relative_to(root)}: missing {uri}')
        if file.is_relative_to(lib / 'features'):
            parts = file.relative_to(lib).parts
            if parts[2] in ('data', 'models') and '/presentation/' in uri:
                errors.append(f'{file.relative_to(root)}: lower layer imports presentation')
            if '/presentation/screens/' in uri:
                errors.append(f'{file.relative_to(root)}: feature imports another route screen')
for feature in (lib / 'features').iterdir():
    if feature.is_dir():
        for file in feature.glob('*.dart'):
            errors.append(f'{file.relative_to(root)}: flat feature file')
if errors:
    print('\n'.join(errors), file=sys.stderr)
    sys.exit(1)
print(f'PASS: local imports and basic feature boundaries across {len(files)} Dart files.')

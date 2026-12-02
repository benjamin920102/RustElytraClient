#!/usr/bin/env python3
"""Fail CI if the runtime JAR or either required nested dependency is absent."""
import json
from pathlib import Path
from zipfile import ZipFile

root = Path(__file__).resolve().parents[1]
libs = root / 'build' / 'libs' / '1.21.11'
jars = sorted(p for p in libs.glob('*.jar') if not p.name.endswith(('-sources.jar', '-dev.jar')))
if len(jars) != 1:
    raise SystemExit(f'Expected one runtime JAR, found {jars}')
with ZipFile(jars[0]) as jar:
    bad = jar.testzip()
    if bad:
        raise SystemExit(f'Corrupt JAR entry: {bad}')
    metadata = json.loads(jar.read('fabric.mod.json'))
    if metadata['id'] != 'rust-elytra-client' or metadata['version'] != 'beta1.9':
        raise SystemExit(f'Unexpected mod metadata: {metadata}')
    nested = [entry['file'] for entry in metadata.get('jars', [])]
    for dep in ('rustclientcore', 'nether-pathfinder'):
        if not any(dep in Path(name).name.lower() and name in jar.namelist() for name in nested):
            raise SystemExit(f'Missing nested dependency: {dep}; found {nested}')
    if 'dev/rstminecraft/RustElytraClient.class' not in jar.namelist():
        raise SystemExit('Missing main class')
print(f'Verified runtime JAR: {jars[0]}')

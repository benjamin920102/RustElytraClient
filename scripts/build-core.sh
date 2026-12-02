#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
CORE="${1:-.ci-deps/RustClientCore}"
if [[ ! -d "$CORE/.git" && ! -f "$CORE/build.gradle" ]]; then
    mkdir -p "$(dirname "$CORE")"
    git clone --depth 1 --branch master https://github.com/RSTminecraft/RustClientCore.git "$CORE"
fi
CORE="$(cd "$CORE" && pwd)"
# Avoid accidentally publishing a different Minecraft or Core version.
for expected in 'minecraft_version=1.21.11' 'yarn_mappings=1.21.11+build.6' 'mod_version=1.3-SNAPSHOT' 'maven_group=dev.rstminecraft' 'archives_base_name=RustClientCore'; do
    if ! grep -Fxq "$expected" "$CORE/gradle.properties"; then
        echo "RustClientCore version mismatch: expected $expected" >&2
        exit 1
    fi
done
if [[ -d "$CORE/.git" ]]; then
    git -C "$CORE" rev-parse HEAD
fi
# Upstream declares LICENSE in its Gradle file but ships LICENSE.txt.
if [[ ! -e "$CORE/LICENSE" && -f "$CORE/LICENSE.txt" ]]; then
    cp "$CORE/LICENSE.txt" "$CORE/LICENSE"
fi
# Use the same released Loom version for both projects; patch only this checkout.
python3 - "$CORE/build.gradle" <<'PY'
from pathlib import Path
import sys
p = Path(sys.argv[1])
s = p.read_text(encoding='utf-8')
s = s.replace("'1.17-SNAPSHOT'", "'1.17.19'")
p.write_text(s, encoding='utf-8')
PY
bash "$ROOT/gradlew" -p "$CORE" --no-daemon --stacktrace --console=plain '-Dorg.gradle.jvmargs=-Xmx2G -Dfile.encoding=UTF-8' publishToMavenLocal
# The main project consumes the exact Maven coordinates above.

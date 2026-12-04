#!/usr/bin/env bash
# Runs inside a fresh container (see test-fresh.sh): /box/specforge is the unpacked bundle.
set -euo pipefail
cd /box/specforge
echo "--- the box: $(. /etc/os-release && echo "$PRETTY_NAME"), $(uname -m), glibc $(ldd --version 2>&1 | head -1 | grep -o '[0-9.]*$')"
command -v curl >/dev/null && echo "(curl is installed)" || echo "(no curl, as on a fresh box)"
bin/specforge version
node="runtime/node/bin/node"

echo "--- start, and check"
bin/specforge start
bin/specforge status
"$node" /box/check.mjs http://127.0.0.1:8080 /box/out-first data/initial-admin-password.txt
bin/specforge stop

echo "--- rebuild from source, offline, and check the new build"
bin/specforge-build
bin/specforge start
"$node" /box/check.mjs http://127.0.0.1:8080 /box/out-rebuilt data/initial-admin-password.txt
bin/specforge stop

echo "--- build a project SpecForge generated, offline"
source bin/env.sh
mkdir -p /tmp/generated && cd /tmp/generated
jar xf /box/out-rebuilt/code.zip
shopt -s globstar nullglob   # bash alone: minimal boxes (Rocky 8) have no "find"
poms=(**/pom.xml)
cd "$(dirname "${poms[0]:?no pom.xml in the generated code}")"
mvn -o -B -q package
ls target/*.jar
echo "--- passed"

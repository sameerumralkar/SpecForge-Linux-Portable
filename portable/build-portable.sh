#!/usr/bin/env bash
# Builds the portable SpecForge for Linux, for the CPU it runs on (x64 or arm64): one folder with everything it
# needs to run, and to be rebuilt, on a fresh box with no internet:
#   app/specforge.jar          SpecForge, ready to run
#   runtime/jdk                Java 21 (a full JDK)
#   runtime/node               Node.js, with npm
#   runtime/maven              Maven, set to work offline from repository/
#   runtime/fonts, runtime/lib fonts and the font libraries Java needs to draw diagrams
#   repository/                every Maven library: to build SpecForge, run its tests, and build the projects it generates
#   source/                    SpecForge's source, with frontend/node_modules installed (for this CPU)
#   bin/, conf/, install/      start/stop, rebuild, settings, system service
#
# Run it on Linux with a JDK 21 in JAVA_HOME, and Node.js 22+ (with npm) and Maven 3.9+ on the PATH. It copies
# those into the bundle, then builds everything with the copies, which proves they work.
#   portable/build-portable.sh 1.2.0
# Gives dist/specforge-<version>-linux-<x64|arm64>.tar.gz and its .sha256.
set -euo pipefail

version="${1:?usage: portable/build-portable.sh <version, e.g. 1.2.0>}"
version="${version#v}"
root="$(cd "$(dirname "$0")/.." && pwd)"
[ "$(uname -s)" = Linux ] || { echo "Build the Linux bundle on Linux." >&2; exit 1; }
case "$(uname -m)" in
  x86_64|amd64) arch=x64 ;;
  aarch64|arm64) arch=arm64 ;;
  *) echo "Unsupported CPU: $(uname -m)" >&2; exit 1 ;;
esac
name="specforge-$version-linux-$arch"
work="$root/build/portable"
B="$work/specforge"
out="$root/dist"
rm -rf "${work:?}"
mkdir -p "$B/runtime" "$B/app" "$B/source" "$B/data" "$B/logs" "$B/run" "$B/.npm" "$out"
step() { echo; echo "=== $*"; }

step "1. Java, Node.js and Maven"
jdk="${JAVA_HOME:?Set JAVA_HOME to a JDK 21}"
"$jdk/bin/javac" -version 2>&1 | grep -q 'javac 21' || { echo "JAVA_HOME must be a JDK 21: $("$jdk/bin/javac" -version 2>&1)" >&2; exit 1; }
node_home="$(cd "$(dirname "$(readlink -f "$(command -v node)")")/.." && pwd)"
[[ "$(node -v)" =~ ^v(2[2-9]|[3-9][0-9]) ]] || { echo "Node.js 22 or later is needed, not $(node -v)" >&2; exit 1; }
[ -x "$node_home/bin/npm" ] || { echo "npm isn't next to node in $node_home/bin" >&2; exit 1; }
mvn_home="$(mvn -v | sed -n 's/^Maven home: //p')"
[ -x "$mvn_home/bin/mvn" ] || { echo "Can't find Maven's home" >&2; exit 1; }
# Copy the real folders: on build machines these paths are often links (a copied link points nowhere on the box).
copy_tool() { mkdir -p "$2" && cp -a "$(readlink -f "$1")/." "$2/"; }
copy_tool "$jdk" "$B/runtime/jdk"
copy_tool "$node_home" "$B/runtime/node"
copy_tool "$mvn_home" "$B/runtime/maven"
for t in runtime/jdk/bin/java runtime/jdk/bin/javac runtime/jdk/bin/jar runtime/node/bin/node runtime/node/bin/npm runtime/maven/bin/mvn; do
  [ -x "$B/$t" ] || { echo "Missing after copying: $t" >&2; exit 1; }
done
rm -rf "$B/runtime/jdk/demo" "$B/runtime/jdk/man" "$B/runtime/node/share/man" "$B/runtime/node/share/doc"
maven_settings() { # maven_settings <true|false>: Maven's settings, offline or not, libraries in repository/
  cat > "$B/runtime/maven/conf/settings.xml" <<XML
<?xml version="1.0" encoding="UTF-8"?>
<!-- SpecForge portable: Maven keeps its libraries in repository/ in the SpecForge folder, and works offline.
     To let it download (for libraries the folder doesn't have yet), set offline to false. -->
<settings xmlns="http://maven.apache.org/SETTINGS/1.2.0">
  <localRepository>\${env.SPECFORGE_HOME}/repository</localRepository>
  <offline>$1</offline>
  <interactiveMode>false</interactiveMode>
</settings>
XML
}
maven_settings false
echo "Java $("$jdk/bin/java" -version 2>&1 | head -1), Node.js $(node -v), npm $(npm -v), $(mvn -v | head -1)"

step "2. Source"
(cd "$root" && git ls-files --cached --others --exclude-standard -z | grep -zv -E '^(dist|build)/' | tar --null -T - -cf -) | tar -xf - -C "$B/source"
cp -a "$root/portable/files/." "$B/"
chmod +x "$B/bin/"* "$B/install/"*

step "3. Build with the bundled tools"
export SPECFORGE_HOME="$B"
# shellcheck disable=SC1091
source "$B/bin/env.sh"
echo "using: $(command -v java), $(command -v node), $(command -v npm), $(command -v mvn)"
# Build with the bundled tools only, so a tool missing from the bundle fails the build instead of going unnoticed.
for t in java node npm mvn; do
  case "$(command -v "$t")" in "$B"/*) ;; *) echo "$t isn't the bundled one: $(command -v "$t")" >&2; exit 1 ;; esac
done
# Downloads from Maven Central sometimes break off: retry them.
export MAVEN_ARGS="-Daether.connector.http.retryHandler.count=5 -Daether.connector.http.retryHandler.requestSentEnabled=true -Daether.connector.requestTimeout=120000"
(cd "$B/source/frontend" && npm ci --no-audit --no-fund && npm test && npm run build)
(cd "$B/source/backend" && mvn -B -ntp clean verify && mvn -B -ntp -q dependency:go-offline)
cp "$(ls "$B"/source/backend/target/spec-builder-backend-*.jar | grep -v -- '-plain' | head -1)" "$B/app/specforge.jar"

step "4. Build a project SpecForge generates, so that works offline too"
gen="$work/generated"
mkdir -p "$gen"
# (a throwaway run on the build machine, only to generate projects: no sign-in)
java -jar "$B/app/specforge.jar" --server.port=18089 --server.address=127.0.0.1 --specforge.data-dir="$gen/data" \
  --specforge.auth.enabled=false > "$gen/app.log" 2>&1 &
app=$!
for _ in $(seq 1 90); do curl -fs http://127.0.0.1:18089/actuator/health | grep -q UP && break; sleep 2; done
for id in $(curl -fs http://127.0.0.1:18089/api/projects | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>JSON.parse(s).forEach(p=>console.log(p.id)))'); do
  curl -fs "http://127.0.0.1:18089/api/projects/$id/generate/code.zip" -o "$gen/$id.zip"
  mkdir -p "$gen/$id" && (cd "$gen/$id" && jar xf "../$id.zip")
  project="$(dirname "$(find "$gen/$id" -name pom.xml | head -1)")"
  (cd "$project" && mvn -B -ntp -q package && mvn -B -ntp -q dependency:go-offline)
  echo "built the generated project $(basename "$project"): $(ls "$project"/target/*.jar | xargs -n1 basename)"
  built=yes
done
[ "${built:-}" = yes ] || { echo "No generated project was built: see $gen/app.log" >&2; cat "$gen/app.log" | tail -30; exit 1; }
kill "$app"; wait "$app" 2>/dev/null || true
rm -rf "${gen:?}"

step "5. Fonts for drawing diagrams on a box with none"
"$root/portable/bundle-fonts.sh" "$B/runtime"

step "6. Offline from here on: check that a rebuild works without the internet"
maven_settings true
unset MAVEN_ARGS
rm -rf "$B/source/backend/target" "$B/source/frontend/dist"
"$B/bin/specforge-build"
rm -rf "$B/source/backend/target" "$B/source/frontend/dist" "${B:?}/.npm/"* "$B/data/"* "$B/logs/"* "$B/run/"* "$B/app/specforge.jar.previous"

step "7. Version and notices"
commit="$(cd "$root" && git rev-parse --short HEAD 2>/dev/null || echo unknown)"
cat > "$B/VERSION" <<TXT
SpecForge $version, portable, for Linux ($arch). Built $(date -u +%Y-%m-%d) from commit $commit.
Java:    $("$B/runtime/jdk/bin/java" -version 2>&1 | head -1)
Node.js: $("$B/runtime/node/bin/node" -v), npm $("$B/runtime/node/bin/npm" -v)
Maven:   $("$B/runtime/maven/bin/mvn" -v 2>/dev/null | head -1)
TXT
cp "$root/portable/README.txt" "$root/portable/THIRD-PARTY.txt" "$B/"
cat "$B/VERSION"
du -sh "$B/runtime/jdk" "$B/runtime/node" "$B/runtime/maven" "$B/repository" "$B/source" "$B" 2>/dev/null

step "8. Package"
tar -C "$work" -czf "$out/$name.tar.gz" specforge
(cd "$out" && sha256sum "$name.tar.gz" > "$name.tar.gz.sha256")
ls -la "$out/$name.tar.gz"

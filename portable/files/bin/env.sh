# Puts SpecForge's own Java, Node.js/npm and Maven first on the PATH, for building or running commands by hand:
#   source bin/env.sh
#   java -version; node -v; npm -v; mvn -v
# Everything stays inside this folder: Maven's libraries in repository/, npm's cache in .npm/.
if [ -n "${BASH_SOURCE:-}" ]; then _sf_here="${BASH_SOURCE[0]}"; else _sf_here="$0"; fi
SPECFORGE_HOME="$(cd "$(dirname "$_sf_here")/.." && pwd)"
unset _sf_here
export SPECFORGE_HOME
export JAVA_HOME="$SPECFORGE_HOME/runtime/jdk"
export MAVEN_HOME="$SPECFORGE_HOME/runtime/maven"
export NODE_HOME="$SPECFORGE_HOME/runtime/node"
export PATH="$JAVA_HOME/bin:$NODE_HOME/bin:$MAVEN_HOME/bin:$PATH"
export npm_config_cache="$SPECFORGE_HOME/.npm"
export npm_config_update_notifier=false
# Fonts for rendering diagrams (PNG/SVG) on a box with no fonts installed.
if [ -f "$SPECFORGE_HOME/runtime/fonts/fonts.conf" ]; then
  export FONTCONFIG_FILE="$SPECFORGE_HOME/runtime/fonts/fonts.conf"
fi
if [ -d "$SPECFORGE_HOME/runtime/lib" ]; then
  export LD_LIBRARY_PATH="$SPECFORGE_HOME/runtime/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi

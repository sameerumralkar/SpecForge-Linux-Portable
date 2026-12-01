#!/usr/bin/env bash
# Tries a portable SpecForge bundle on fresh Linux installs, with no network at all: unpacks it into a new
# container of each kind, starts SpecForge and checks it (pages, API, sample project, specs, generated code,
# diagrams as PNG and SVG, the shared library), rebuilds it from source offline and checks again, then builds a
# project SpecForge generated, offline. Needs Docker, and a bundle for this machine's CPU.
#   portable/test-fresh.sh dist/specforge-1.2.0-linux-x64.tar.gz [image ...]
set -euo pipefail
bundle="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
shift
images=("$@")
[ ${#images[@]} -gt 0 ] || images=(ubuntu:24.04 debian:12-slim rockylinux/rockylinux:9-minimal rockylinux/rockylinux:8-minimal)
here="$(cd "$(dirname "$0")" && pwd)"

for image in "${images[@]}"; do
  echo; echo "################ $image"
  box="$(mktemp -d)"
  tar -xzf "$bundle" -C "$box"
  cp "$here/test-inside.sh" "$here/check.mjs" "$box/"
  chmod -R a+rwX "$box"   # the container's user (1000) owns the unpacked folder, as whoever unpacked it would
  # A fresh box: nothing installed, no network, an ordinary user.
  docker run --rm --network none --user 1000:1000 -e HOME=/tmp -v "$box:/box" "$image" bash /box/test-inside.sh
  # Clean up from inside, as root: the container's user owns what it wrote.
  docker run --rm -v "$box:/box" "$image" sh -c 'rm -rf /box/* /box/.[!.]*' 
  rm -rf "${box:?}"
done
echo; echo "All fresh boxes passed: ${images[*]}"

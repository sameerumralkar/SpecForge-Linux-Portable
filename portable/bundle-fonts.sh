#!/usr/bin/env bash
# Puts fonts, and the font libraries Java needs to draw diagrams (FreeType, fontconfig and theirs), into a
# SpecForge runtime folder, so diagrams render as PNG/SVG on a fresh box that has no fonts installed:
#   <runtime>/lib     libfreetype, libfontconfig, libpng16, libexpat, libuuid
#   <runtime>/fonts   DejaVu fonts, and fonts.conf (which also looks at the box's own fonts, if it has any)
# The libraries come from Debian 10 (glibc 2.28), so they work on every Linux with glibc 2.28 or newer, whatever
# the build machine runs. Needs Docker, or FONT_BUNDLE pointing at a folder this script made before.
#   portable/bundle-fonts.sh <runtime folder>
set -euo pipefail
dest="${1:?usage: portable/bundle-fonts.sh <runtime folder>}"
mkdir -p "$dest/lib" "$dest/fonts/cache"

if [ -n "${FONT_BUNDLE:-}" ]; then
  src="$FONT_BUNDLE"
else
  src="$(mktemp -d)"
  docker run --rm -v "$src:/out" debian:buster bash -ec '
    printf "%s\n" "deb http://archive.debian.org/debian buster main" "deb http://archive.debian.org/debian buster-updates main" \
      "deb http://archive.debian.org/debian-security buster/updates main" > /etc/apt/sources.list
    apt-get -o Acquire::Check-Valid-Until=false -qq update >/dev/null
    cd /tmp
    apt-get -qq download libfreetype6 libfontconfig1 libpng16-16 libexpat1 libuuid1 fonts-dejavu-core >/dev/null
    for d in *.deb; do dpkg-deb -x "$d" /tmp/root; done
    mkdir -p /out/lib /out/fonts
    for so in libfreetype.so.6 libfontconfig.so.1 libpng16.so.16 libexpat.so.1 libuuid.so.1; do
      f="$(find /tmp/root -name "$so*" -type f | head -1)"
      cp "$f" "/out/lib/$so"
    done
    cp /tmp/root/usr/share/fonts/truetype/dejavu/*.ttf /out/fonts/
    cp /tmp/root/usr/share/doc/libfreetype6/copyright /out/fonts/COPYRIGHT.freetype
    cp /tmp/root/usr/share/doc/libfontconfig1/copyright /out/fonts/COPYRIGHT.fontconfig
    cp /tmp/root/usr/share/doc/fonts-dejavu-core/copyright /out/fonts/COPYRIGHT.dejavu
    chmod -R a+rX /out'
fi
cp "$src"/lib/* "$dest/lib/"
cp "$src"/fonts/* "$dest/fonts/" 2>/dev/null || true
cat > "$dest/fonts/fonts.conf" <<'XML'
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<!-- SpecForge's fonts: the DejaVu fonts next to this file, then any fonts the box has of its own. -->
<fontconfig>
  <dir prefix="relative">.</dir>
  <dir>/usr/share/fonts</dir>
  <dir>/usr/local/share/fonts</dir>
  <cachedir prefix="relative">cache</cachedir>
  <alias><family>sans-serif</family><prefer><family>DejaVu Sans</family></prefer></alias>
  <alias><family>serif</family><prefer><family>DejaVu Serif</family></prefer></alias>
  <alias><family>monospace</family><prefer><family>DejaVu Sans Mono</family></prefer></alias>
</fontconfig>
XML
ls "$dest/lib" "$dest/fonts" | tr '\n' ' '; echo

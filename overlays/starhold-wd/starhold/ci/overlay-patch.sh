#!/usr/bin/env bash
# Copyright 2026 Munim, Inc. Licensed under the Apache License, Version 2.0 (Apache-2.0).
# One-off patch, run by ci/overlay-build.sh inside the base tree (Starhold). Not part of the repo.
# 2026-12-05: the Gaia DR3 corrections (same files as pico-overlay-build-v2) PLUS the white-dwarf fix:
#  - data/GaiaOverrides.kt, test/GaiaOverridesTest.kt: from THIS overlay (v2: nine systems, GJ 3106 dropped).
#  - data/WhiteDwarfs.kt, test/WhiteDwarfsTest.kt: new. A white dwarf's catalogue rv includes its gravitational
#    redshift, so it takes a companion's rv when it has one, and otherwise counts as unknown.
#  - Other staged Starhold files from munimtechnologies/pico-contest-staging are copied as they are; its v1 Gaia
#    files and its retyped Star.kt are skipped.
#  - data/Star.kt gets a one-line edit: StarCsv.parse returns GaiaOverrides.apply(WhiteDwarfs.apply(out)).
#  - ui/FieldScreen.kt: the SDK 6.3.4 Toolbar fix (a no-op on d59b825) and the Gaia credit in the footer.
set -u
APP=starhold
STAGE=/tmp/staging
if [ ! -d "$STAGE/.git" ]; then
  command -v git > /dev/null || (apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git > /dev/null)
  git clone -q --depth 1 https://github.com/munimtechnologies/pico-contest-staging "$STAGE" || echo "STAGING clone failed"
fi
echo "STAGING $(git -C "$STAGE" rev-parse HEAD 2>/dev/null || echo none)"
if [ -d "$STAGE/$APP/app" ]; then
  ( cd "$STAGE/$APP" && find app -type f | sort ) | while read -r F; do
    case "$F" in
      */data/Star.kt) echo "skip    $F (base file edited in place below)"; continue ;;
      */data/GaiaOverrides.kt|*/GaiaOverridesTest.kt|*/WhiteDwarfs.kt|*/WhiteDwarfsTest.kt) echo "skip    $F (from the overlay)"; continue ;;
    esac
    mkdir -p "$(dirname "$F")" && cp "$STAGE/$APP/$F" "$F" && echo "staged  $F $(sha256sum "$F" | cut -c1-16)"
  done
else
  echo "STAGING has no $APP/app folder"
fi
D=app/src/main/java/com/munimtech/starhold/data
echo "overlay GaiaOverrides.kt $(sha256sum $D/GaiaOverrides.kt | cut -c1-16) entries=$(grep -c '^        Astrometry(' $D/GaiaOverrides.kt)"
echo "overlay WhiteDwarfs.kt $(sha256sum $D/WhiteDwarfs.kt | cut -c1-16)"
S=$D/Star.kt
sed -i '0,/^        return out$/s//        return GaiaOverrides.apply(WhiteDwarfs.apply(out))/' "$S"
echo "PATCH $S gaia-wd-apply=$(grep -c 'return GaiaOverrides.apply(WhiteDwarfs.apply(out))' "$S") plain-return-out-left=$(grep -c '^        return out$' "$S")"
F=app/src/main/java/com/munimtech/starhold/ui/FieldScreen.kt
sed -i 's/Toolbar(cornerSize = ToolbarDefaults\.CornerRadius)/Toolbar(cornerSize = 32.dp)/' "$F"
sed -i '/^import com\.pico\.spatial\.ui\.design\.windows\.ToolbarDefaults$/d' "$F"
echo "PATCH $F ToolbarDefaults-left=$(grep -c 'ToolbarDefaults' "$F") fixed-calls=$(grep -c 'Toolbar(cornerSize = 32.dp)' "$F")"
sed -i 's/Data: HYG database v4 (CC BY-SA 4\.0)\. " +/Data: HYG database v4 (CC BY-SA 4.0); motions of the closest-passing stars from ESA Gaia DR3 (CC BY-SA 3.0 IGO). " +/' "$F"
echo "PATCH $F gaia-credit=$(grep -c 'closest-passing stars from ESA Gaia DR3' "$F")"

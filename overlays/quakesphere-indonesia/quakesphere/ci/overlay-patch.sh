#!/usr/bin/env bash
# Copyright 2026 Munim, Inc. Licensed under the Apache License, Version 2.0 (Apache-2.0).
# One-off patch, run by ci/overlay-build.sh inside the base tree (Quakesphere). Not part of the repo.
# 2026-12-06 (run 25): superset of quakesphere-weakfit-build-v1 (staging Tour + tests, GlobeScreen edits, the
# re-aimed Japan slice and SectionJapanTest, the weak-fit rule SheetRule + SectionWindow edits + SheetRuleTest),
# plus the re-aimed Indonesia slice:
#  - geo/Section.kt is edited in place: the "Indonesia" preset runs due north along 120.75 E from the Sunda
#    trench (11.0 S) to the Flores Sea (4.0 S) with a 400 km half-width, instead of (11.5 S, 112.0 E) to
#    (3.0 S, 113.5 E) at 150 km, which held only 5 M6.0+ quakes and no fit.
#  - SectionIndonesiaTest (new, in the overlay): by hand about 15 M6.0+ quakes below 70 km on one sheet dipping
#    about 68 degrees north (r2 about 0.94); it prints the full listing at M6.0+ and M6.3+.
# overlay-build.sh then saves every changed source file byte for byte under OUT/src.
set -u
APP=quakesphere
STAGE=/tmp/staging
if [ ! -d "$STAGE/.git" ]; then
  command -v git > /dev/null || (apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git > /dev/null)
  git clone -q --depth 1 https://github.com/munimtechnologies/pico-contest-staging "$STAGE" || echo "STAGING clone failed"
fi
echo "STAGING $(git -C "$STAGE" rev-parse HEAD 2>/dev/null || echo none)"
if [ -d "$STAGE/$APP/app" ]; then
  ( cd "$STAGE/$APP" && find app -type f | sort ) | while read -r F; do
    case "$F" in
      */ui/GlobeScreen.kt) echo "skip    $F (base file edited in place below)"; continue ;;
      */ui/SectionWindow.kt) echo "skip    $F (base file edited in place below)"; continue ;;
      */geo/Section.kt) echo "skip    $F (base file edited in place below)"; continue ;;
      */SectionJapanTest.kt|*/SheetRuleTest.kt|*/geo/SheetRule.kt|*/SectionIndonesiaTest.kt) echo "skip    $F (from the overlay)"; continue ;;
    esac
    mkdir -p "$(dirname "$F")" && cp "$STAGE/$APP/$F" "$F" && echo "staged  $F $(sha256sum "$F" | cut -c1-16)"
  done
else
  echo "STAGING has no $APP/app folder; building the base with the in-place edits only"
fi
F=app/src/main/java/com/munimtech/quakesphere/ui/GlobeScreen.kt
sed -i 's/Toolbar(cornerSize = ToolbarDefaults\.CornerRadius)/Toolbar(cornerSize = 32.dp)/' "$F"
sed -i '/^import com\.pico\.spatial\.ui\.design\.windows\.ToolbarDefaults$/d' "$F"
sed -i 's/TourScript\.build(state\.catalog, state\.minMag\.toDouble())/TourScript.build(state.catalog, state.minMag.toDouble(), state.plates)/' "$F"
echo "PATCH $F ToolbarDefaults-left=$(grep -c 'ToolbarDefaults' "$F") fixed-calls=$(grep -c 'Toolbar(cornerSize = 32.dp)' "$F") tour-with-plates=$(grep -c 'state.minMag.toDouble(), state.plates)' "$F")"
S=app/src/main/java/com/munimtech/quakesphere/geo/Section.kt
sed -i 's/CrossSection("Japan-Kurils", LatLon(39\.0, 145\.5), LatLon(42\.5, 128\.5))/CrossSection("Japan-Kurils", LatLon(38.5, 144.5), LatLon(44.5, 128.0))/' "$S"
echo "PATCH $S japan-new=$(grep -c 'CrossSection("Japan-Kurils", LatLon(38.5, 144.5), LatLon(44.5, 128.0))' "$S") japan-old-left=$(grep -c 'LatLon(39.0, 145.5)' "$S")"

# Indonesia: north across the Sunda slab under Flores, wide because the deep quakes spread along the arc.
sed -i 's/^        CrossSection("Indonesia", LatLon(-11\.5, 112\.0), LatLon(-3\.0, 113\.5)),/        \/\/ Indonesia: due north across the Sunda slab under Flores; 400 km wide because its deep M6+ quakes spread along the arc.\n        CrossSection("Indonesia", LatLon(-11.0, 120.75), LatLon(-4.0, 120.75), halfWidthKm = 400.0),/' "$S"
echo "PATCH $S indonesia-new=$(grep -c 'CrossSection("Indonesia", LatLon(-11.0, 120.75), LatLon(-4.0, 120.75), halfWidthKm = 400.0)' "$S") indonesia-comment=$(grep -c 'Indonesia: due north across the Sunda slab' "$S") indonesia-old-left=$(grep -c 'LatLon(-11.5, 112.0)' "$S")"

# Weak-fit rule in the cross-section window.
W=app/src/main/java/com/munimtech/quakesphere/ui/SectionWindow.kt
B="${OVERLAY:-/work/quakesphere}/ci/sectionwindow-weakfit.txt"
[ -f "$B" ] || B=ci/sectionwindow-weakfit.txt
sed 's/\r$//' "$B" > /tmp/weakfit-block.txt
echo "BLOCK $B lines=$(wc -l < /tmp/weakfit-block.txt)"
sed -i 's/^        val fit = remember(points) { SectionMath\.fitDip(points) }$/        val rawFit = remember(points) { SectionMath.fitDip(points) }\n        val fit = SheetRule.sheetOrNull(rawFit)/' "$W"
sed -i 's/^import com\.munimtech\.quakesphere\.geo\.SectionMath$/&\nimport com.munimtech.quakesphere.geo.SheetRule/' "$W"
sed -i -e '/^                "Fewer than 8 quakes deeper than 70 km here, so no dip is fitted\. Lower the magnitude filter or widen the slice\."$/{r /tmp/weakfit-block.txt' -e 'd}' "$W"
echo "PATCH $W rawfit=$(grep -c 'val rawFit = remember(points)' "$W") sheet-rule=$(grep -c 'SheetRule.sheetOrNull(rawFit)' "$W") import=$(grep -c '^import com.munimtech.quakesphere.geo.SheetRule$' "$W") weak-msg=$(grep -c 'do not line up in one sheet' "$W") fewer-msg=$(grep -c 'Fewer than 8 quakes deeper' "$W") old-fit-left=$(grep -c 'val fit = remember(points)' "$W")"
rm -f ci/sectionwindow-weakfit.txt

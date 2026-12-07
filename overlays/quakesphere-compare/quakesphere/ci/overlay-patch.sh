#!/usr/bin/env bash
# Copyright 2026 Munim, Inc. Licensed under the Apache License, Version 2.0 (Apache-2.0).
# One-off patch, run by ci/overlay-build.sh inside the base tree (Quakesphere c8640c5). Not part of the repo.
# 2026-12-07: "compare the plates side by side", stacked on the green v0.9.0 change set:
#  1. overlays/quakesphere-indonesia from munimtechnologies/pico-contest-staging, byte for byte, with its own
#     patch script (this reproduces the files built green as quakesphere-indonesia-build-v1 = v0.9.0);
#  2. new files from THIS overlay: geo/SlabCompare.kt (pure), ui/SlabCompareView.kt, test SlabCompareTest.kt;
#  3. three small edits by sed (blocks from ci/*.txt in this overlay):
#     - GlobeScreen.kt: showSection() turns the comparison off; a side-panel button turns it on; debug command
#       `compare` (on/off) for emulator tests and the demo recording;
#     - SectionWindow.kt: shows SlabCompareView while the comparison is on.
set -u
STG=/tmp/stg-cmp
command -v git > /dev/null || (apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git > /dev/null)
rm -rf "$STG"
git clone -q --depth 1 https://github.com/munimtechnologies/pico-contest-staging "$STG" || { echo "STAGING clone failed"; exit 0; }
echo "STAGING-CMP $(git -C "$STG" rev-parse HEAD)"
D="$STG/overlays/quakesphere-indonesia/quakesphere"
if [ ! -f "$D/ci/overlay-patch.sh" ]; then echo "MISSING overlay quakesphere-indonesia"; exit 0; fi
( cd "$D" && find app -type f | sort ) | while read -r F; do
  mkdir -p "$(dirname "$F")" && cp "$D/$F" "$F" && echo "layer   quakesphere-indonesia $F $(sha256sum "$F" | cut -c1-16)"
done
sed 's/\r$//' "$D/ci/overlay-patch.sh" > /tmp/patch-indonesia.sh
echo "RUN     quakesphere-indonesia patch"
OVERLAY="$D" bash /tmp/patch-indonesia.sh

HERE="${OVERLAY:-/work/quakesphere}"
G=app/src/main/java/com/munimtech/quakesphere/ui/GlobeScreen.kt
W=app/src/main/java/com/munimtech/quakesphere/ui/SectionWindow.kt
sed 's/\r$//' "$HERE/ci/sidepanel-compare.txt" > /tmp/sidepanel-compare.txt
sed 's/\r$//' "$HERE/ci/sectionwindow-compare.txt" > /tmp/sectionwindow-compare.txt
echo "BLOCKS sidepanel=$(wc -l < /tmp/sidepanel-compare.txt) sectionwindow=$(wc -l < /tmp/sectionwindow-compare.txt)"

sed -i 's/^        SectionStore\.section = s$/&\n        SlabCompareStore.on = false/' "$G"
sed -i '/^        state\.tour?\.let { Text(it\.blurb, fontSize = 15\.sp) }$/r /tmp/sidepanel-compare.txt' "$G"
sed -i 's/^        "section" -> Sections\.named(c\.arg)?\.let(showSection)$/        "compare" -> { showSection(SectionStore.section ?: Sections.presets.first()); SlabCompareStore.on = c.arg != "off" }\n&/' "$G"
echo "PATCH $G compare-off=$(grep -c '^        SlabCompareStore.on = false$' "$G") compare-button=$(grep -c 'Compare the plates side by side' "$G") compare-command=$(grep -c '^        "compare" -> ' "$G") section-command=$(grep -c '^        "section" -> Sections.named' "$G") tour-with-plates=$(grep -c 'state.minMag.toDouble(), state.plates)' "$G")"

sed -i '/^fun SectionWindow(modifier: Modifier = Modifier) {$/r /tmp/sectionwindow-compare.txt' "$W"
echo "PATCH $W compare-branch=$(grep -c '^        SlabCompareView(modifier)$' "$W") sheet-rule=$(grep -c 'SheetRule.sheetOrNull(rawFit)' "$W")"

S=app/src/main/java/com/munimtech/quakesphere/geo/Section.kt
echo "CHECK indonesia-new=$(grep -c 'CrossSection("Indonesia", LatLon(-11.0, 120.75), LatLon(-4.0, 120.75), halfWidthKm = 400.0)' "$S") japan-new=$(grep -c 'LatLon(38.5, 144.5), LatLon(44.5, 128.0)' "$S")"
rm -f ci/sidepanel-compare.txt ci/sectionwindow-compare.txt

#!/usr/bin/env bash
# Copyright 2026 Munim, Inc. Licensed under the Apache License, Version 2.0 (Apache-2.0).
# One-off patch, run by ci/overlay-build.sh inside the base tree (Quakesphere main, expected v0.10.0). Not part of
# the repo. 2026-12-07:
#  1. copies the repo's documents as they are on main to $OUT/repo-docs (exact bytes for the next README refresh);
#  2. app/build.gradle.kts: the APK still calls itself 0.8.0 (versionCode 8); make it 0.11.0 (11);
#  3. ci/demo/shots.txt: show every M6+ quake in the demo (minmag 6, so the tour's numbers match the dots), add the
#     "plates side by side" view after the Andes slice, fix the stale "3,800 quakes" caption (the catalogue holds
#     about 4,000) and the "eight stops" comment, and re-time the last shots to end at 173 s (recording 178 s).
# If main does not hold the compare view yet (v0.10.0 not committed), nothing is patched and main is built as is.
set -u
O="${OUT:-/out/quakesphere}"
HERE="${OVERLAY:-/work/quakesphere}"
G=app/src/main/java/com/munimtech/quakesphere/ui/GlobeScreen.kt
B=app/build.gradle.kts
S=ci/demo/shots.txt
echo "BASE-HEAD $(curl -fsSL --retry 2 https://api.github.com/repos/munimtechnologies/quakesphere/commits/main 2> /dev/null | grep -m1 '"sha"' | cut -d'"' -f4)"

sed 's/\r$//' "$HERE/ci/shots-compare.txt" > /tmp/shots-compare.txt
rm -f ci/shots-compare.txt
echo "BLOCK shots-compare=$(wc -l < /tmp/shots-compare.txt)"

mkdir -p "$O/repo-docs/ci"
for F in README.md CHANGELOG.md CITATION.cff NOTICE .gitignore; do
  if [ -f "$F" ]; then cp "$F" "$O/repo-docs/$F"; fi
done
if [ -d docs ]; then cp -r docs "$O/repo-docs/docs"; fi
if [ -d ci/demo ]; then cp -r ci/demo "$O/repo-docs/ci/demo"; fi
cp "$B" "$O/repo-docs/app-build.gradle.kts"
echo "DOCS files=$(find "$O/repo-docs" -type f | wc -l) crlf-readme=$(grep -c $'\r' README.md) crlf-shots=$(grep -c $'\r' "$S")"

HAVE=$(grep -c 'SlabCompareStore.on = c.arg != "off"' "$G")
echo "GUARD compare-command-in-base=$HAVE"
if [ "$HAVE" != "1" ]; then
  echo "GUARD main has no compare view (v0.10.0 not committed yet): nothing patched, main built as is"
  exit 0
fi

echo "WAS   $B $(grep -n '^ *versionCode = \|^ *versionName = ' "$B" | tr -s ' ' | tr '\n' ';')"
sed -i 's/^\( *\)versionCode = [0-9][0-9]*$/\1versionCode = 11/; s/^\( *\)versionName = "[0-9.]*"$/\1versionName = "0.11.0"/' "$B"
echo "PATCH $B versionCode-11=$(grep -c '^ *versionCode = 11$' "$B") versionName-0.11.0=$(grep -c '^ *versionName = "0\.11\.0"$' "$B") version-lines=$(grep -c '^ *versionCode = \|^ *versionName = ' "$B")"

sed -i \
  -e 's/^0     cmd spin on$/&\n0     cmd minmag 6/' \
  -e 's/^# The tour runs eight stops by itself /# The tour runs nine stops by itself /' \
  -e 's/the deepest quake, Japan, the replay with sound, and a hand-back\.$/the deepest quake, Japan, a quake far from any plate edge, the replay with sound, and a hand-back./' \
  -e 's/^142   caption True scale: /149.5 caption True scale: /' \
  -e 's/^142\.5 cmd stretch 1$/150   cmd stretch 1/' \
  -e 's/^150   cmd stretch 3$/156   cmd stretch 3/' \
  -e 's/^151   caption About 3,800 quakes /157   caption About 4,000 quakes /' \
  -e 's/^151\.5 cmd spin on$/157.5 cmd spin on/' \
  -e 's/^162   caption Open source /165   caption Open source /' \
  -e 's/^171   end$/173   end/' \
  -e 's/^@length 176$/@length 178/' \
  "$S"
sed -i '/^129\.5 cmd section Andes$/r /tmp/shots-compare.txt' "$S"
echo "PATCH $S minmag=$(grep -c '^0     cmd minmag 6$' "$S") nine-stops=$(grep -c 'runs nine stops' "$S") far-in-comment=$(grep -c 'a quake far from any plate edge' "$S") compare-caption=$(grep -c '^138   caption Sinking plates side by side' "$S") compare-on=$(grep -c '^138\.5 cmd compare$' "$S") compare-off=$(grep -c '^149   cmd compare off$' "$S") true-scale=$(grep -c '^149\.5 caption True scale' "$S") stretch1=$(grep -c '^150   cmd stretch 1$' "$S") stretch3=$(grep -c '^156   cmd stretch 3$' "$S") quakes-4000=$(grep -c '^157   caption About 4,000 quakes' "$S") spin=$(grep -c '^157\.5 cmd spin on$' "$S") open-source=$(grep -c '^165   caption Open source' "$S") end=$(grep -c '^173   end$' "$S") length=$(grep -c '^@length 178$' "$S") old-left=$(grep -c '^142 \|^142\.5 \|^151 \|^151\.5 \|^162 \|^171 \|3,800\|eight stops' "$S")"

mkdir -p "$O/src-extra/ci/demo"
cp "$S" "$O/src-extra/ci/demo/shots.txt" && echo "saved   src-extra/$S $(sha256sum "$S" | cut -c1-16)"

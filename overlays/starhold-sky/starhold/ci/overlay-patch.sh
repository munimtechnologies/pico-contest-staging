#!/usr/bin/env bash
# Copyright 2026 Munim, Inc. Licensed under the Apache License, Version 2.0 (Apache-2.0).
# One-off patch, run by ci/overlay-build.sh inside the base tree (Starhold d59b825). Not part of the repo.
# 2026-12-07, second version of the sky-window build. Steps 1 and 2 are unchanged from starhold-sky-build-v1:
#  1. overlays/starhold-wd (Gaia DR3 overrides v2 + white-dwarf rv rule; built green as starhold-wd-build-v1 and
#     committed as v0.6.0),
#  2. overlays/starhold-portal (sky window; built green alone on a1edbda as starhold-portal-build-v1).
# Both are taken byte for byte from munimtechnologies/pico-contest-staging and their own patch scripts run in
# that order. The portal script's Toolbar edit is a no-op on d59b825; its other edits touch lines the wd script
# leaves alone (the footer credit is elsewhere in FieldScreen.kt).
# New in this version:
#  3. copies the repo's documents as they are at the base commit to $OUT/repo-docs (exact bytes for the next
#     README refresh; README and docs/ did not change between d59b825 and v0.6.0);
#  4. app/build.gradle.kts: the APK still calls itself 0.5.0 (versionCode 5); make it 0.7.0 (7).
set -u
O="${OUT:-/out/starhold}"
B=app/build.gradle.kts
mkdir -p "$O/repo-docs/ci"
for X in README.md CITATION.cff NOTICE .gitignore; do
  if [ -f "$X" ]; then cp "$X" "$O/repo-docs/$X"; fi
done
if [ -d docs ]; then cp -r docs "$O/repo-docs/docs"; fi
if [ -d ci/demo ]; then cp -r ci/demo "$O/repo-docs/ci/demo"; fi
cp "$B" "$O/repo-docs/app-build.gradle.kts"
echo "DOCS files=$(find "$O/repo-docs" -type f | wc -l) crlf-readme=$(grep -c $'\r' README.md)"

STG=/tmp/stg-sky
command -v git > /dev/null || (apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq git > /dev/null)
rm -rf "$STG"
git clone -q --depth 1 https://github.com/munimtechnologies/pico-contest-staging "$STG" || { echo "STAGING clone failed"; exit 0; }
echo "STAGING-SKY $(git -C "$STG" rev-parse HEAD)"
for N in starhold-wd starhold-portal; do
  D="$STG/overlays/$N/starhold"
  if [ ! -f "$D/ci/overlay-patch.sh" ]; then echo "MISSING overlay $N"; continue; fi
  ( cd "$D" && find app -type f | sort ) | while read -r F; do
    mkdir -p "$(dirname "$F")" && cp "$D/$F" "$F" && echo "layer   $N $F $(sha256sum "$F" | cut -c1-16)"
  done
  sed 's/\r$//' "$D/ci/overlay-patch.sh" > "/tmp/patch-$N.sh"
  echo "RUN     $N patch"
  bash "/tmp/patch-$N.sh"
done
F=app/src/main/java/com/munimtech/starhold/ui/FieldScreen.kt
S=app/src/main/java/com/munimtech/starhold/data/Star.kt
echo "CHECK gaia-credit=$(grep -c 'closest-passing stars from ESA Gaia DR3' "$F") sky-entities=$(grep -c 'scene.sky.entities()' "$F") sky-switch=$(grep -c 'scene.sky.setOn(it)' "$F") sky-command=$(grep -c '"window" -> scene.sky.setOn' "$F") bare-root-left=$(grep -c 'content.addEntity(scene.root)' "$F") ToolbarDefaults-left=$(grep -c 'ToolbarDefaults' "$F") gaia-wd-apply=$(grep -c 'return GaiaOverrides.apply(WhiteDwarfs.apply(out))' "$S")"

echo "WAS   $B $(grep -n '^ *versionCode = \|^ *versionName = ' "$B" | tr -s ' ' | tr '\n' ';')"
sed -i 's/^\( *\)versionCode = [0-9][0-9]*$/\1versionCode = 7/; s/^\( *\)versionName = "[0-9.]*"$/\1versionName = "0.7.0"/' "$B"
echo "PATCH $B versionCode-7=$(grep -c '^ *versionCode = 7$' "$B") versionName-0.7.0=$(grep -c '^ *versionName = "0\.7\.0"$' "$B") version-lines=$(grep -c '^ *versionCode = \|^ *versionName = ' "$B")"

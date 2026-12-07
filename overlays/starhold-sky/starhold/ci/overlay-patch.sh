#!/usr/bin/env bash
# Copyright 2026 Munim, Inc. Licensed under the Apache License, Version 2.0 (Apache-2.0).
# One-off patch, run by ci/overlay-build.sh inside the base tree (Starhold d59b825). Not part of the repo.
# 2026-12-07: stacks the two green Starhold change sets so they can be committed together without retyping:
#  1. overlays/starhold-wd (Gaia DR3 overrides v2 + white-dwarf rv rule; built green as starhold-wd-build-v1),
#  2. overlays/starhold-portal (v0.6 sky window; built green alone on a1edbda as starhold-portal-build-v1).
# Both are taken byte for byte from munimtechnologies/pico-contest-staging and their own patch scripts run in
# that order. The portal script's Toolbar edit is a no-op on d59b825; its other edits touch lines the wd script
# leaves alone (the footer credit is elsewhere in FieldScreen.kt).
set -u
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

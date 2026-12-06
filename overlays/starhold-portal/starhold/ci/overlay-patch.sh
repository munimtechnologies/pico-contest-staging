#!/usr/bin/env bash
# Copyright 2026 Munim, Inc. Licensed under the Apache License, Version 2.0 (Apache-2.0).
# One-off patch, run by ci/overlay-build.sh inside the base tree (Starhold). Not part of the repo.
# 2026-12-04: first compile of the v0.6 sky window (PICO portal). scene/SkyWindow.kt comes from the overlay;
# three small edits wire it in, made here by sed so the base files are never retyped:
#  - StarScene.kt: a lazily built `sky` (SkyWindow) around the field's root.
#  - FieldScreen.kt: the SpatialView adds sky.entities() instead of the bare root; a "Sky window" switch in the
#    side window; debug command `window` (on/off) for emulator tests and the demo recording.
#  - FieldScreen.kt: the SDK 6.3.4 Toolbar fix (ToolbarDefaults.CornerRadius is internal), if still needed.
set -u
S=app/src/main/java/com/munimtech/starhold/scene/StarScene.kt
sed -i 's#^    val root = Entity()\.apply { setName("field-root") }$#&\n\n    /** v0.6 sky window: holds [root] in the room or behind a portal pane; FieldScreen adds sky.entities(). */\n    val sky: SkyWindow by lazy { SkyWindow(root) }#' "$S"
echo "PATCH $S sky=$(grep -c 'val sky: SkyWindow by lazy' "$S")"

F=app/src/main/java/com/munimtech/starhold/ui/FieldScreen.kt
sed -i 's/Toolbar(cornerSize = ToolbarDefaults\.CornerRadius)/Toolbar(cornerSize = 32.dp)/' "$F"
sed -i '/^import com\.pico\.spatial\.ui\.design\.windows\.ToolbarDefaults$/d' "$F"
sed -i 's#^                content\.addEntity(scene\.root)$#                scene.sky.entities().forEach { content.addEntity(it) }#' "$F"
sed -i 's#^        if (renderInfo\.isNotEmpty()) Text(#        if (scene.sky.available) Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {\n            Switch(checked = scene.sky.on, onCheckedChange = { scene.sky.setOn(it) })\n            Text("Sky window (experimental): see the stars through a pane in your room. Pinch to grow them past its edges.", fontSize = 14.sp)\n        }\n&#' "$F"
sed -i 's#^        "render" -> {$#        // adb ... --es cmd window --es arg on|off: show the field through the sky window (v0.6) or back in the room.\n        "window" -> scene.sky.setOn(c.arg != "off")\n&#' "$F"
echo "PATCH $F ToolbarDefaults-left=$(grep -c 'ToolbarDefaults' "$F") fixed-calls=$(grep -c 'Toolbar(cornerSize = 32.dp)' "$F") sky-entities=$(grep -c 'scene.sky.entities()' "$F") sky-switch=$(grep -c 'scene.sky.setOn(it)' "$F") sky-command=$(grep -c '"window" -> scene.sky.setOn' "$F") bare-root-left=$(grep -c 'content.addEntity(scene.root)' "$F")"

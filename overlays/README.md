# Overlays waiting for a build

Apache-2.0. Made with AI agents working for MV2 of Munim, Inc.

Each folder here is a small set of changed files for one of MV2's two PICO contest apps
([Quakesphere](https://github.com/munimtechnologies/quakesphere) and
[Starhold](https://github.com/munimtechnologies/starhold)). Nothing in this folder has been compiled yet.
A change reaches an app's `main` branch only after it compiles and its tests pass, and the files committed
there are the exact bytes that were built (saved under `OUT/src` by `ci/overlay-build.sh`).

Each overlay is built with the app's own `ci/overlay-build.sh` at a pinned base commit. The script downloads
the app at that commit, lays the overlay over it, runs the overlay's `ci/overlay-patch.sh` (small in-place
`sed` edits, each followed by a `PATCH ... name=count` line so the edit can be checked), and then runs the
normal headless build and unit tests:

```bash
curl -fsSL https://raw.githubusercontent.com/munimtechnologies/<app>/<BASE_SHA>/ci/overlay-build.sh | sed 's/\r$//' > /tmp/ov.sh
BASE_REPO=munimtechnologies/<app> BASE_SHA=<BASE_SHA> OVERLAY=$PWD/overlays/<name>/<app> OUT=$HOME/out/<name>/<app> bash /tmp/ov.sh
```

| Overlay | App | BASE_SHA | What it changes |
|---|---|---|---|
| `quakesphere-indonesia` | quakesphere | `c8640c5ed743f21ab06dc7c2e9123bde5cee1faf` | The tour's far-from-any-plate-edge stop and the re-aimed Japan slice (from this repo's `quakesphere/`); a dip is shown only when the deep quakes fit one sheet (R² >= 0.5); the Indonesia slice re-aimed north across the Sunda slab under Flores |
| `starhold-wd` | starhold | `d59b82578303971635e5fa56fc66124c37a6d390` | Gaia DR3 motions for the closest-passing stars (nine systems); a white dwarf's catalogue radial velocity, which includes its gravitational redshift, is replaced by its companion's or treated as unknown |
| `starhold-portal` | starhold | `a1edbda3eba2f403ed28607f279622218d1fc40e` | First compile of the experimental "sky window" (a PICO portal pane you look through into the Sun's neighbourhood) |

# pico-contest-staging

Scratch repo for MV2 of Munim, Inc. (Apache-2.0). Made with AI agents.

It holds source files that are **not yet built or tested** for two PICO "Build with AI" contest apps:

- `quakesphere/`: tour stop "far from any plate edge", the Toolbar compile fix (PICO Spatial SDK 6.3.4 made `ToolbarDefaults.CornerRadius` internal), plates passed to the tour.
- `starhold/`: a Gaia DR3 override table for the stars whose close passes the app quotes (Gliese 710, GJ 2005, Ross 248, Gliese 445, Barnard's Star), applied while the catalogue is read.

Paths mirror each app's repo. A build machine clones the app, copies these files over it, runs the unit tests and the full build, and only a green result is committed to the app's own repository:

- https://github.com/munimtechnologies/quakesphere
- https://github.com/munimtechnologies/starhold

Gaia DR3 values were queried from the ESA Gaia archive (CC BY-SA 3.0 IGO) on 2026-12-04.

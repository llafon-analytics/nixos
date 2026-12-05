# Overlays

The list lives in `overlays/default.nix`; it is applied to the system package set, which Home
Manager shares (`useGlobalPkgs`).

It is currently empty. A corrective overlay is a temporary fix: it needs an entry in
`temp-fixes.toml` and a `TEMP-FIX(<id>)` marker.

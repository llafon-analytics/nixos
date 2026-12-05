# Overlays

La liste est dans `overlays/default.nix` ; elle est appliquée au jeu de paquets du système, que
Home Manager partage (`useGlobalPkgs`).

Elle est vide pour l'instant. Un overlay correctif est un fix temporaire : il doit avoir son
entrée dans `temp-fixes.toml` et un marqueur `TEMP-FIX(<id>)`.

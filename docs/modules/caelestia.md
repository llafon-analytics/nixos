# Caelestia

[Caelestia Shell](https://github.com/caelestia-dots/shell) remplace HyprPanel, qui
n'est plus maintenu. C'est un shell Quickshell/QML pour Hyprland qui fournit la barre,
les notifications, le launcher, le verrouillage et le fond d'écran.

## Câblage

| Emplacement | Rôle |
|---|---|
| `flake.nix` | input `caelestia-shell`, avec `inputs.nixpkgs.follows = "nixpkgs-unstable"` |
| `modules/nixos/home-manager.nix` | `inputs.caelestia-shell.homeManagerModules.default` dans `home-manager.sharedModules` |
| `modules/home/caelestia.nix` | module partagé, importé par `modules/home/common.nix` |

Le `follows` pointe sur `nixpkgs-unstable` et non sur `nixpkgs` : Caelestia se
construit sur `quickshell` (git), qui suit nixos-unstable. Le forcer sur la 26.11
stable est le principal risque de casse au build.

Le shell est lancé par son service systemd utilisateur (`programs.caelestia.systemd`),
rattaché à `graphical-session.target` — il n'y a donc pas d'`exec-once` dans
`hyprland.base.lua`.

## Thème

Caelestia embarque un schéma `catppuccin` avec ses quatre variantes. On épingle
`catppuccin` / `latte` / mode `light` (Latte n'existe qu'en clair) pour rester aligné
sur Stylix.

Le schéma est un état runtime (`~/.local/state/caelestia/scheme.json`). Depuis Caelestia
1.0, les palettes sont chargées par la bibliothèque partagée `caelestia-lib`.
Home Manager installe `dotfiles/caelestia/latte-light.txt` sous
`~/.config/caelestia/schemes/catppuccin/latte/light.txt` ; ce fichier prend priorité
sur la palette intégrée. Le patch temporaire `caelestia-latte-palette` est retiré.

La palette reprend les couleurs Latte, y compris les rôles neutres Material 3,
et l'accent Pink `ea76cb` pour `primary`, `secondary` et `tertiary`.
Les rôles « container » des accents gardent leurs teintes pastel.

Après la création des liens Home Manager, le schéma est réappliqué :

```sh
caelestia scheme set -n catppuccin -f latte -m light
```

!!! warning "Cohabitation avec Stylix"
    Caelestia 1.0 lit la configuration partagée `~/.config/caelestia/config.json`
    (et non plus `cli.json`). Toutes les cibles de thème intégrées
    (`theme.targets.*`) y sont désactivées pour que Stylix reste seul responsable
    des applications externes. Le shell garde ses réglages dans `shell.json`.

    Contrôle après reconstruction : le schéma actif doit être `catppuccin/latte/light`,
    les trois couleurs d'accent doivent valoir `ea76cb` dans `scheme.json`,
    et `~/.config/gtk-3.0/gtk.css` et `~/.config/btop/btop.conf` doivent rester
    des symlinks vers `/nix/store`.

## Raccourcis

| Raccourci | Action |
|---|---|
| `SUPER + space` | launcher |
| `SUPER + M` | dashboard |
| `SUPER + B` | sidebar (notifications) |
| `SUPER + X` | verrouillage |
| `SUPER + W` | sélecteur de fenêtres — **rofi**, Caelestia n'a pas d'équivalent |

Les touches volume/luminosité restent sur `pamixer` / `brightnessctl` ; Caelestia
affiche son OSD par-dessus.

## Verrouillage et mise en veille

Le démon idle de Caelestia (`general.idle` dans `modules/home/caelestia.nix`) est la seule
source de vérité : il verrouille la session après inactivité et avant la mise en veille, sans
éteindre les écrans. hypridle est désactivé (fix temporaire `hypridle-forced-off` : le module
nixpkgs de hyprlock l'active d'office). hyprlock reste installé comme secours, avec sa config
dans `dotfiles/hyprlock/`.

!!! danger "Ne pas lancer hyprlock pendant que Caelestia tourne"
    Bug amont connu ([shell#988](https://github.com/caelestia-dots/shell/issues/988)) :
    hyprlock fait crasher le shell. Ne l'utiliser que si `systemctl --user is-active caelestia`
    indique que le shell ne tourne pas.

Caelestia utilise son propre `pam.d/passwd` (`pam_faillock` + `pam_unix`) via
`pam_start_confdir`, sans passer par `/etc/pam.d`. Si le déverrouillage échoue,
ajouter `security.pam.services.caelestia = {};` dans `modules/nixos/desktop/default.nix`.

## Fond d'écran

`paths.wallpapersDir` pointe sur `~/Pictures/Wallpapers`, alimenté par `home.file`
depuis `dotfiles/wallpaper/`. Sélection initiale, une fois la session lancée :

```sh
caelestia wallpaper -f ~/Pictures/Wallpapers/wall3.png
caelestia shell wallpaper get
```

Le choix est ensuite persisté dans l'état de Caelestia et modifiable via le launcher.

## Météo

Les données viennent d'[Open-Meteo](https://open-meteo.com). Sans réglage, Caelestia
déduit la ville de l'adresse IP (ip-api.com), qui tombe sur le point de sortie du FAI
(Argenteuil). `services.weatherLocation` fixe donc les coordonnées de Bouc-Bel-Air
(`43.45217,5.413`), sur les deux machines.

Le modèle par défaut d'Open-Meteo utilise déjà Météo-France (AROME/ARPEGE) pour la
France, puis d'autres modèles au-delà de leur horizon. Forcer `meteofrance_seamless`
laisserait vides les jours 5 à 7 et les probabilités de pluie.

## Réglages

`programs.caelestia.settings` est volontairement minimal. Les clés amont
(`bar.*`, `services.gpuType`, `bar.statusIcons`, `appearance.*`) ne sont pas
documentées de façon stable et **une clé inconnue est ignorée silencieusement**.
Ne pas les deviner : lire les valeurs effectives après un premier lancement, puis
n'ajouter que ce qui est réellement voulu.

```sh
caelestia shell -s          # liste les cibles IPC
caelestia shell drawers list
caelestia scheme get
systemctl --user status caelestia
journalctl --user -u caelestia -e
```

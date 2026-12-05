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

Le schéma est un état runtime (`~/.local/state/caelestia/scheme.json`) dont les
couleurs sont calculées par le CLI, pas un fichier déclaratif. Il est donc réappliqué
à chaque activation Home Manager :

```sh
caelestia scheme set -n catppuccin -f latte -m light
```

Le schéma `catppuccin/latte` livré par caelestia-cli est un remix Material You (son
« pink » est bleu). Le paquet est donc patché (fix temporaire `caelestia-latte-palette`) :
les couleurs nommées reprennent la vraie palette Latte, et les trois rôles d'accent sont le
vrai Pink `ea76cb` (`primary` : workspace actif et titre de la fenêtre active ; `secondary` :
icônes d'état et du tray ; `tertiary` : icône du système et horloge), avec `base`
(`eff1f5`) pour ce qui est posé dessus. Le texte des workspaces reste neutre et le bouton
d'extinction rouge (`error`). Les rôles « container » restent les roses
pâles générés par Caelestia à partir de `ea76cb`.

!!! warning "Cohabitation avec Stylix"
    Laissé à ses valeurs par défaut, le CLI Caelestia réécrit `gtk.css`, les couleurs
    Hyprland, `btop.conf` et les séquences de couleurs du terminal à **chaque**
    changement de schéma — ce qui entre en collision avec les symlinks en lecture seule
    de Stylix. Tous les `cli.settings.theme.enable*` sont donc à `false` dans
    `modules/home/caelestia.nix` : Caelestia ne théme que sa propre interface.

    Contrôle de non-régression : `~/.config/gtk-3.0/gtk.css` et `~/.config/btop/btop.conf`
    doivent rester des symlinks vers `/nix/store`. Si l'un est devenu un fichier normal,
    c'est qu'un `enable*` a été oublié.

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

`paths.wallpaperDir` pointe sur `~/Pictures/Wallpapers`, alimenté par `home.file`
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

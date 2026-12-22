# Caelestia

[Caelestia Shell](https://github.com/caelestia-dots/shell) replaces HyprPanel, which is
no longer maintained. It is a Quickshell/QML shell for Hyprland providing the bar,
notifications, launcher, lockscreen and wallpaper.

## Wiring

| Location | Role |
|---|---|
| `flake.nix` | `caelestia-shell` input, with `inputs.nixpkgs.follows = "nixpkgs-unstable"` |
| `modules/nixos/home-manager.nix` | `inputs.caelestia-shell.homeManagerModules.default` in `home-manager.sharedModules` |
| `modules/home/caelestia.nix` | shared module, imported by `modules/home/common.nix` |

The `follows` points at `nixpkgs-unstable` rather than `nixpkgs`: Caelestia builds on
`quickshell` (git), which tracks nixos-unstable. Pinning it to stable 26.11 is the
likeliest way to break the build.

The shell is started by its own systemd user service
(`programs.caelestia.systemd`), bound to `graphical-session.target` — so there is no
`exec-once` in `hyprland.base.lua`.

## Theming

Caelestia ships a built-in `catppuccin` scheme with all four flavours. We pin
`catppuccin` / `latte` / `light` mode (Latte only exists as light) to stay aligned with
Stylix.

The scheme is runtime state (`~/.local/state/caelestia/scheme.json`).
Since Caelestia 1.0, palettes are loaded by the shared `caelestia-lib`.
Home Manager installs `dotfiles/caelestia/latte-light.txt` at
`~/.config/caelestia/schemes/catppuccin/latte/light.txt`; this file takes precedence
over the built-in palette. The temporary fix `caelestia-latte-palette` is retired.

The palette uses Latte colours, including the neutral Material 3 roles,
and Pink `ea76cb` for `primary`, `secondary` and `tertiary`.
Accent container roles retain their pastel hues.

The scheme is reapplied after Home Manager links the configuration:

```sh
caelestia scheme set -n catppuccin -f latte -m light
```

!!! warning "Coexisting with Stylix"
    Caelestia 1.0 reads shared configuration in `~/.config/caelestia/config.json`
    rather than `cli.json`. All built-in theme targets (`theme.targets.*`)
    are disabled there so that Stylix alone manages external applications.
    The shell still uses `shell.json` for its own settings.

    After rebuilding, check that the active scheme is `catppuccin/latte/light`,
    its three accent colours are `ea76cb` in `scheme.json`, and
    `~/.config/gtk-3.0/gtk.css` and `~/.config/btop/btop.conf` remain symlinks into
    `/nix/store`.

## Keybinds

| Keybind | Action |
|---|---|
| `SUPER + space` | launcher |
| `SUPER + M` | dashboard |
| `SUPER + B` | sidebar (notifications) |
| `SUPER + X` | lock |
| `SUPER + W` | window switcher — **rofi**, Caelestia has no equivalent |

Volume and brightness keys stay on `pamixer` / `brightnessctl`; Caelestia renders its
OSD on top.

## Lockscreen and idle

Caelestia's idle daemon (`general.idle` in `modules/home/caelestia.nix`) is the single source of
truth: it locks the session after inactivity and before sleep, without blanking the screens.
hypridle is disabled (temporary fix `hypridle-forced-off`: the nixpkgs hyprlock module enables it
unconditionally). hyprlock stays installed as a fallback, configured from `dotfiles/hyprlock/`.

!!! danger "Never run hyprlock while Caelestia is running"
    Known upstream bug ([shell#988](https://github.com/caelestia-dots/shell/issues/988)):
    hyprlock crashes the shell. Only use it when `systemctl --user is-active caelestia`
    shows that the shell is not running.

Caelestia uses its own `pam.d/passwd` (`pam_faillock` + `pam_unix`) via
`pam_start_confdir`, bypassing `/etc/pam.d`. If unlocking fails, add
`security.pam.services.caelestia = {};` to `modules/nixos/desktop/default.nix`.

## Wallpaper

`paths.wallpapersDir` points at `~/Pictures/Wallpapers`, populated by `home.file` from
`dotfiles/wallpaper/`. Initial selection, once the session is up:

```sh
caelestia wallpaper -f ~/Pictures/Wallpapers/wall3.png
caelestia shell wallpaper get
```

The choice is then persisted in Caelestia's state and changeable from the launcher.

## Weather

Data comes from [Open-Meteo](https://open-meteo.com). Left unset, Caelestia derives the
city from the IP address (ip-api.com), which lands on the ISP's exit point (Argenteuil).
`services.weatherLocation` therefore pins the coordinates of Bouc-Bel-Air
(`43.45217,5.413`), on both machines.

Open-Meteo's default model already uses Météo-France (AROME/ARPEGE) for France, then other
models beyond their horizon. Forcing `meteofrance_seamless` would leave days 5 to 7 and the
precipitation probabilities empty.

## Settings

`programs.caelestia.settings` is deliberately minimal. Upstream keys (`bar.*`,
`services.gpuType`, `bar.statusIcons`, `appearance.*`) are not stably documented and
**an unknown key is silently ignored**. Do not guess them: read the effective values
after a first launch, then add only what is actually wanted.

```sh
caelestia shell -s          # list IPC targets
caelestia shell drawers list
caelestia scheme get
systemctl --user status caelestia
journalctl --user -u caelestia -e
```

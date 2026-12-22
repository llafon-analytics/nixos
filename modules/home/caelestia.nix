{
  config,
  lib,
  ...
}:

{
  # Caelestia Shell — replaces hyprpanel (unmaintained).
  # Bar, notifications, launcher, lockscreen and wallpaper all live here.
  programs.caelestia = {
    enable = true;

    # Started by graphical-session.target, so no exec-once in hyprland.base.lua.
    systemd.enable = true;

    settings = {
      launcher.actionPrefix = "/";
      # Without a location, the city comes from IP geolocation (ip-api.com), which
      # resolves to the ISP's exit point (Argenteuil) instead of Bouc-Bel-Air.
      # Coordinates skip the geocoding lookup. Open-Meteo's default model already uses
      # Météo-France (AROME/ARPEGE) in France; forcing `meteofrance_seamless` would blank
      # days 5-7 and the precipitation probabilities.
      services.weatherLocation = "43.45217,5.413";
      services.weatherUnits = "celsius";
      services.sensorUnits = "celsius";

      # Keep the bar controls aligned with the selected Nexus settings.  The
      # laptop keeps its hardware-specific indicators while the desktop bar
      # stays focused on the shared controls.
      bar = {
        activeWindow = {
          compact = false;
          inverted = false;
          showOnHover = false;
        };
        popouts = {
          activeWindow = true;
          tray = true;
          statusIcons = true;
        };
        tray = {
          background = false;
          recolour = true;
          compact = false;
        };
        statusIcons = [
          {
            id = "lockStatus";
            enabled = true;
          }
          {
            id = "audio";
            enabled = true;
          }
          {
            id = "microphone";
            enabled = true;
          }
          {
            id = "kbLayout";
            enabled = false;
          }
          {
            id = "network";
            enabled = true;
          }
        ]
        ++ lib.optionals (config.home.username == "laptop") [
          {
            id = "bluetooth";
            enabled = true;
          }
          {
            id = "battery";
            enabled = true;
          }
        ];
      };

      # Upstream's default terminal command isn't installed here, so CLI apps
      # launched from the launcher silently fail to spawn. Force kitty.
      general.apps.terminal = [
        "kitty"
        "-e"
      ];

      # Caelestia's own idle daemon (IdleMonitors.qml) is now the single
      # source of truth for idle behaviour (hypridle is disabled, see
      # modules/nixos/desktop/default.nix). Set the full timeout list explicitly: it
      # replaces upstream's default list, which ends in suspend/hibernate,
      # so idle only ever locks — screens are never blanked or put to sleep.
      # `timeout` is in seconds (Quickshell's IdleMonitor, not milliseconds).
      general.idle = {
        lockBeforeSleep = true;
        timeouts = [
          {
            timeout = 300;
            idleAction = "lock";
          }
        ];
      };
    };

    # Required for shell IPC, scheme and wallpaper commands.
    cli.enable = true;
  };

  # The C++ CLI and shell share this config. The upstream HM module still
  # writes cli.json, which the new library no longer reads.
  xdg.configFile."caelestia/config.json".text = builtins.toJSON {
    paths.wallpapersDir = "${config.home.homeDirectory}/Pictures/Wallpapers";
    apps.terminal = [
      "kitty"
      "-e"
    ];

    # Stylix owns external application themes, including read-only symlinks.
    # Disable every built-in target using the new shared config schema.
    theme.targets = {
      terminal = false;
      hypr = false;
      discord = false;
      spicetify = false;
      pandora = false;
      fuzzel = false;
      btop = false;
      nvtop = false;
      htop = false;
      gtk = false;
      qt = false;
      warp = false;
      chromium = false;
      zed = false;
      cava = false;
    };
  };

  # The shared library searches user schemes before its built-in resources.
  # Keep the full Latte scheme declarative: no package overrides or patches.
  xdg.configFile."caelestia/schemes/catppuccin/latte/light.txt" = {
    source = ../../dotfiles/caelestia/latte-light.txt;
  };

  # Reapply after Home Manager links the custom scheme and shared config.
  # CLI 1.0 reloads the scheme even if its name/mode did not change.
  # Preserve the last known state if loading the new scheme fails.
  home.activation.caelestiaScheme = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run --quiet ${config.programs.caelestia.cli.package}/bin/caelestia \
      scheme set -n catppuccin -f latte -m light || true
  '';
}

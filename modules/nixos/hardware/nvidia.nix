{ config, lib, ... }:
let
  driver = config.boot.kernelPackages.nvidiaPackages.production;

  # TEMP-FIX(nvidia-open-dev-memory-table): open-gpu-kernel-modules PR #1542 (commit 4e49e2a9).
  # On a failed DMA mapping insert, 620.x unlinks a VirtualMemory that still has live mappings
  # from DevMemoryTable; the next walk of that tree can loop forever under the RM API lock and
  # freeze the whole desktop (NVIDIA/open-gpu-kernel-modules#1540). The patch only keeps the
  # tree consistent: the mapping failure itself still happens.
  # Applied only to versions checked by hand (bug present, patch applies cleanly), so that a
  # driver that ships the fix is never patched twice; any other version gets a warning instead.
  devMemoryTableFixVersions = [ "620.73.04" ];

  patchedDriver =
    if lib.elem driver.version devMemoryTableFixVersions then
      # Only the open kernel module is rebuilt: passthru is not part of the userspace derivation.
      driver.overrideAttrs (old: {
        passthru = old.passthru // {
          open = old.passthru.open.overrideAttrs (oldOpen: {
            patches = (oldOpen.patches or [ ]) ++ [ ./patches/nvidia-open-dev-memory-table.patch ];
          });
        };
      })
    else
      lib.warn (
        "nvidia.nix: driver ${driver.version} is not in devMemoryTableFixVersions, the "
        + "open-gpu-kernel-modules PR #1542 patch is NOT applied. Check whether this version "
        + "still needs it (see temp-fix nvidia-open-dev-memory-table)."
      ) driver;
in
{
  nixpkgs.config.cudaSupport = true;
  # Enable OpenGL
  hardware.graphics = {
    enable = true;
  };

  # Load nvidia driver for Xorg and Wayland
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {

    # Modesetting is required.
    modesetting.enable = true;

    # Nvidia power management. Experimental, and can cause sleep/suspend to fail.
    # Enable this if you have graphical corruption issues or application crashes after waking
    # up from sleep. This fixes it by saving the entire VRAM memory to /tmp/ instead
    # of just the bare essentials.
    powerManagement.enable = false;

    # Fine-grained power management. Turns off GPU when not in use.
    # Experimental and only works on modern Nvidia GPUs (Turing or newer).
    powerManagement.finegrained = false;

    # Use the NVidia open source kernel module (not to be confused with the
    # independent third-party "nouveau" open source driver).
    # Support is limited to the Turing and later architectures. Full list of
    # supported GPUs is at:
    # https://github.com/NVIDIA/open-gpu-kernel-modules#compatible-gpus
    # Only available from driver 515.43.04+
    open = true;

    # Enable the Nvidia settings menu,
    # accessible via `nvidia-settings`.
    nvidiaSettings = true;

    # Production branch of the NVIDIA driver, built for the selected kernel
    # (open module patched above, see TEMP-FIX(nvidia-open-dev-memory-table)).
    package = patchedDriver;
  };
}

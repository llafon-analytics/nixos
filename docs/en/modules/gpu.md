# GPU

- `modules/nixos/hardware/amdgpu.nix` (laptop): amdgpu in the initrd, RADV for Vulkan, ROCm OpenCL, 32-bit graphics.
- `modules/nixos/hardware/nvidia.nix` (desktop): open kernel module, driver
  `config.boot.kernelPackages.nvidiaPackages.production`, global `cudaSupport`. Every package that
  supports CUDA is built with it, Home Manager included; the CPU-only exceptions are temporary
  fixes (`thunderbird-onnx-cpu`, `obs-backgroundremoval-cpu`).

### `nvidia-open` kernel module patch (NVIDIA PR #1542)

The open kernel module is rebuilt with
`modules/nixos/hardware/patches/nvidia-open-dev-memory-table.patch` (commit `4e49e2a9` of
[NVIDIA/open-gpu-kernel-modules#1542](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1542),
not merged). Without it, a failed GPU memory mapping (`NVRM: intermapRegisterDmaMapping: Failed to
insert new mapping node`, common under Proton) corrupts an internal driver table: the whole system
freezes or the driver crashes when the game exits
([#1540](https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1540)). The patch prevents the
freeze, not the mapping failure itself.

- Only the `open` subpackage changes (`overrideAttrs` in `passthru`); the userspace libraries keep
  the same derivation.
- The patch is applied only to the versions listed in `devMemoryTableFixVersions` (checked by hand:
  bug present, patch applies). Any other version prints an evaluation warning and stays unpatched:
  check whether the new version ships the fix, otherwise add it to the list.
- Temporary fix `nvidia-open-dev-memory-table`; `temp-fixes check nvidia-open-dev-memory-table`
  succeeds once the patch no longer applies to the selected driver's sources.
- Rollback: pick the previous generation at boot, or remove the patch (see
  [Rollback](../operations/rollback.md)).

## Discord and Discord Canary NVENC

Both hosts install Discord and Discord Canary with Vencord through
`modules/nixos/packages/common.nix`, built by `pkgs/discord-nvenc` (patch script:
`pkgs/discord-nvenc/patch-voice-engine.py`). Both packages are wrapped so the clients start with
`/run/opengl-driver/lib` in
`LD_LIBRARY_PATH`, exposing the NVIDIA libraries needed by the screen-sharing
patch.

Both Discord packages are also patched at Nix build time, directly against the
`index.js` shipped by their current packaged versions. Since 1.0.168, nixpkgs wraps the client
in a `buildFHSEnv` that ignores `postInstall`, and Discord links
`~/.config/discord/<version>/modules` to the unwrapped package's modules: the patch is therefore
applied to `discord.unwrappedDiscord` and handed back through `override { unwrappedDiscord = …; }`. The
configuration does not copy the full upstream patcher `index.js`, because that
file may target a different Discord client version.

The contextual patch applies only the behavior observed in
`relativemodder/discord-linux-vulkan-video-patcher`:

- `setTransportOptions` removes `vaapi` from video experiments and adds
  `linux-nvenc` + `useCaptureDeviceForEncode` on Linux;
- `setDesktopSourceWithOptions` forces `useCaptureDeviceForEncode = true` on
  Linux;
- `createVoiceConnectionWithOptions` adds `linux-vulkan` to connection
  experiments on Linux, in both of its variants (separate media process or not).

Each replacement is strict: if the expected anchor is missing or appears more
than once, the build fails. In that case, inspect the new packaged
`discord_voice/index.js` and adjust the minimal patch anchors instead of copying
a complete upstream file.

Since 1.0.171, the client no longer ships the legacy module updater, and the new one does not start
on NixOS: left alone, it finds no modules and stops on
"Cannot find module 'discord_desktop_core'". The same `postInstall` therefore adds
`disableUpdater` and `localModulesRoot` (the package's `modules` directory) to
`resources/build_info.json`, like the upstream fix NixOS/nixpkgs#596428 (temporary fix
`discord-local-modules-root`, to remove once that fix reaches nixpkgs-unstable).

`gpu_encoder_helper` and `discord_voice.node` remain executable. There is no user
service and nothing automatically mutates `~/.config/discord` or
`~/.config/discordcanary`.

### Migrating from the old user service

If the old `discord-nvenc-patch` service already ran, it may have replaced the
`~/.config/discord/*/modules/discord_voice` or
`~/.config/discordcanary/*/modules/discord_voice` symlink with a local copy. In
that case, remove the local version directory after rebuilding so Discord
recreates it from the patched Nix package:

```sh
rm -rf ~/.config/discord/0.0.* ~/.config/discordcanary/1.0.*
```

Adjust the version numbers if Discord has changed.

Chromium hardware video decoding is disabled (`--disable-accelerated-video-decode`): through
nvidia-vaapi-driver, received streams juddered. Temporary fixes `discord-nvenc-patch` and
`discord-no-vaapi-decode`.

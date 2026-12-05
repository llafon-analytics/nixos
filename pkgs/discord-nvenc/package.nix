# TEMP-FIX(discord-nvenc-patch)
# Official Discord client (Vencord build) patched for NVIDIA screen sharing:
# the voice engine is forced onto NVENC/Vulkan, and Chromium's VAAPI decode is
# disabled.
#
# TEMP-FIX(discord-openh264-stale-path): not enforced by this derivation. Host 1.0.161
# hardcodes libopenh264-2.5.1-linux64.7.so while the remotely updated UI downloads and keeps
# only 2.7.0, so H.264 streams fail to decode. Worked around by hand in
# ~/.config/discord/discord_asset_cache/openh264 (see temp-fixes.toml).
{
  lib,
  writeText,
  python3,
  symlinkJoin,
  makeWrapper,
  # A discord / discord-canary derivation.
  discord,
  installDir,
  bins,
}:

let
  patchScript = writeText "discord-nvenc-patch.py" (builtins.readFile ./patch-voice-engine.py);

  # Since 1.0.168 nixpkgs wraps the real client in buildFHSEnv, which ignores
  # postInstall, and Discord stages its modules straight from the unwrapped
  # package. Patch that one and hand it back to the wrapper.
  unwrapped = discord.unwrappedDiscord.overrideAttrs (oldAttrs: {
    postInstall = (oldAttrs.postInstall or "") + ''
      voice_dir="$out/opt/${installDir}/modules/discord_voice"
      voice_index="$voice_dir/index.js"

      chmod u+w "$voice_index"
      ${python3}/bin/python3 ${patchScript} "$voice_index"
      chmod +x "$voice_dir/gpu_encoder_helper" "$voice_dir/discord_voice.node"
    '';
  });

  patched = discord.override { unwrappedDiscord = unwrapped; };
in
symlinkJoin {
  name = "${patched.pname or "discord"}-nvenc-${patched.version or "wrapped"}";
  paths = [ patched ];
  nativeBuildInputs = [ makeWrapper ];
  # TEMP-FIX(discord-no-vaapi-decode): hardware video decode is disabled below.
  postBuild = ''
    for bin in ${lib.concatStringsSep " " bins}; do
      if [ -e "$out/bin/$bin" ]; then
        # Chromium's VAAPI decode (nvidia-vaapi-driver) makes received streams judder;
        # NVENC encoding lives in discord_voice and is unaffected.
        wrapProgram "$out/bin/$bin" \
          --prefix LD_LIBRARY_PATH : /run/opengl-driver/lib \
          --add-flags "--disable-accelerated-video-decode"
      fi
    done
  '';
}

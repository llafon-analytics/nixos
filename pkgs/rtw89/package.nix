{
  lib,
  stdenv,
  fetchFromGitHub,
  kernel,
  kernelModuleMakeFlags,
  bc,
}:

stdenv.mkDerivation {
  pname = "rtw89";
  version = "0-unstable-2026-03-05";

  src = fetchFromGitHub {
    owner = "morrownr";
    repo = "rtw89";
    rev = "d2f175eafa0a4ef9cc65e7073a77e60238cae614";
    hash = "sha256-2LMbwZP+esxooSowEdV+cpOjU+Zn6KWQhEVfftMW15s=";
  };

  nativeBuildInputs = [ bc ] ++ kernel.moduleBuildDependencies;

  hardeningDisable = [
    "pic"
    "format"
  ];

  # Out-of-tree Kbuild against the selected kernel. kernelModuleMakeFlags are kept out of
  # this step: their unwrapped CC breaks morrownr's Makefile ("input file 'core.o' is the
  # same as output file").
  buildPhase = ''
    runHook preBuild
    make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build M="$PWD" modules
    runHook postBuild
  '';

  # Install through kbuild rather than copying the .ko files: with kernelModuleMakeFlags
  # (kmodigest as cmd_sign), modules_install signs and compresses each module and writes
  # the <module>.ko.cer certificate that aggregateModules requires for external modules
  # since 26.11.
  installPhase = ''
    runHook preInstall

    make -C ${kernel.dev}/lib/modules/${kernel.modDirVersion}/build M="$PWD" \
      ${lib.escapeShellArgs kernelModuleMakeFlags} modules_install \
      INSTALL_MOD_PATH=$out \
      INSTALL_MOD_DIR=kernel/drivers/net/wireless/realtek/rtw89 \
      DEPMOD=true

    # Upstream asks for rtw89.conf in /etc/modprobe.d to blacklist the in-kernel driver.
    install -Dm444 rtw89.conf $out/etc/modprobe.d/rtw89.conf

    runHook postInstall
  '';

  enableParallelBuilding = true;

  meta = {
    description = "Realtek rtw89 (out-of-kernel) Wi-Fi 6/6E/7 driver bundle (morrownr)";
    homepage = "https://github.com/morrownr/rtw89";
    license = lib.licenses.gpl2Only;
    platforms = lib.platforms.linux;
  };
}

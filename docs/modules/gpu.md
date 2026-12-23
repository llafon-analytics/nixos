# GPU

## `modules/nixos/hardware/amdgpu.nix` (laptop)

- Charge `amdgpu` en initrd.
- Définit `services.xserver.videoDrivers = [ "amdgpu" ]`.
- Active la stack graphics 32 bits.
- Ajoute des composants Vulkan/ROCm.

## `modules/nixos/hardware/nvidia.nix` (desktop)

- Active `cudaSupport`.
- Définit `services.xserver.videoDrivers = [ "nvidia" ]`.
- `hardware.nvidia.open = true`.
- Pilote : `config.boot.kernelPackages.nvidiaPackages.production` (branche production de nixpkgs).
- `cudaSupport` est global : tout paquet qui le supporte est construit avec CUDA, y compris côté
  Home Manager. Les exceptions CPU sont des fix temporaires (`thunderbird-onnx-cpu`,
  `obs-backgroundremoval-cpu`).

### Patch du module noyau `nvidia-open` (PR NVIDIA #1542)

Le module noyau ouvert est reconstruit avec
`modules/nixos/hardware/patches/nvidia-open-dev-memory-table.patch` (commit `4e49e2a9` de
[NVIDIA/open-gpu-kernel-modules#1542](https://github.com/NVIDIA/open-gpu-kernel-modules/pull/1542),
non fusionnée). Sans lui, un échec de mapping mémoire GPU (`NVRM: intermapRegisterDmaMapping: Failed
to insert new mapping node`, fréquent sous Proton) corrompt une table interne du pilote : le système
entier gèle ou le pilote plante à la fermeture du jeu
([#1540](https://github.com/NVIDIA/open-gpu-kernel-modules/issues/1540)). Le patch empêche le gel,
pas l'échec de mapping lui-même.

- Seul le sous-paquet `open` change (`overrideAttrs` dans `passthru`) ; les bibliothèques userspace
  gardent la même dérivation.
- Le patch n'est appliqué qu'aux versions listées dans `devMemoryTableFixVersions` (vérifiées à la
  main : bug présent, patch applicable). Pour une autre version, l'évaluation affiche un
  avertissement et le pilote reste non patché : vérifier si la nouvelle version contient le correctif,
  sinon l'ajouter à la liste.
- Fix temporaire `nvidia-open-dev-memory-table` ; `temp-fixes check nvidia-open-dev-memory-table`
  réussit quand le patch ne s'applique plus aux sources du pilote sélectionné.
- Retour arrière : choisir la génération précédente au démarrage, ou retirer le patch (voir
  [Rollback](../operations/rollback.md)).

## Discord et Discord Canary NVENC

Les deux hosts installent Discord et Discord Canary avec Vencord via
`modules/nixos/packages/common.nix`, construits par `pkgs/discord-nvenc` (script de patch :
`pkgs/discord-nvenc/patch-voice-engine.py`). Les paquets sont enveloppés pour lancer les clients avec
`/run/opengl-driver/lib` dans
`LD_LIBRARY_PATH`, ce qui expose les bibliothèques NVIDIA attendues par le patch
de partage d'écran.

Les deux paquets sont aussi patchés au build Nix, directement sur leur
`index.js` livré par la version courante. Depuis la 1.0.168, nixpkgs enveloppe le client dans un
`buildFHSEnv` qui ignore `postInstall`, et Discord lie `~/.config/discord/<version>/modules` vers les
modules du paquet non enveloppé : le patch s'applique donc à `discord.unwrappedDiscord`, réinjecté
via `override { unwrappedDiscord = …; }`. La configuration ne
copie pas le `index.js` complet du patcher upstream, car ce fichier peut viser
une autre version du client Discord.

Le patch contextuel applique uniquement les changements nécessaires observés
dans `relativemodder/discord-linux-vulkan-video-patcher`:

- `setTransportOptions` retire `vaapi` des expériences vidéo et ajoute
  `linux-nvenc` + `useCaptureDeviceForEncode` sous Linux;
- `setDesktopSourceWithOptions` force `useCaptureDeviceForEncode = true` sous
  Linux;
- `createVoiceConnectionWithOptions` ajoute `linux-vulkan` aux expériences de
  connexion sous Linux, dans ses deux variantes (processus média séparé ou non).

Chaque remplacement est strict: si l'ancre attendue est absente ou apparaît plus
d'une fois, le build échoue. Il faut alors inspecter le nouveau
`discord_voice/index.js` packagé et adapter les ancres du patch minimal, plutôt
que copier un fichier upstream complet.

Depuis la 1.0.171, le client n'a plus l'ancien gestionnaire de modules, et le nouveau ne démarre pas
sous NixOS : sans indication, il ne trouve aucun module et s'arrête sur
« Cannot find module 'discord_desktop_core' ». Le même `postInstall` ajoute donc
`disableUpdater` et `localModulesRoot` (le dossier `modules` du paquet) à
`resources/build_info.json`, comme le correctif amont NixOS/nixpkgs#596428 (fix temporaire
`discord-local-modules-root`, à retirer quand ce correctif atteint nixpkgs-unstable).

Les binaires `gpu_encoder_helper` et `discord_voice.node` restent exécutables. Il
n'y a pas de service utilisateur et rien ne modifie automatiquement `~/.config/discord`
ou `~/.config/discordcanary`.

### Migration depuis l'ancien service utilisateur

Si l'ancien service `discord-nvenc-patch` a déjà tourné, il a pu remplacer le
lien `~/.config/discord/*/modules/discord_voice` ou
`~/.config/discordcanary/*/modules/discord_voice` par une copie locale. Dans ce
cas, supprimer le dossier de version local après le rebuild pour laisser Discord
le recréer depuis le paquet Nix patché:

```sh
rm -rf ~/.config/discord/0.0.* ~/.config/discordcanary/1.0.*
```

Adapter les numéros si Discord a changé de version.

Le décodage vidéo matériel de Chromium est désactivé (`--disable-accelerated-video-decode`) : via
nvidia-vaapi-driver, les streams reçus saccadaient. Fix temporaires `discord-nvenc-patch` et
`discord-no-vaapi-decode`.

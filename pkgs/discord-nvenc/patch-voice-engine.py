import sys
from pathlib import Path

voice_index = Path(sys.argv[1])
text = voice_index.read_text()

def replace_once(old, new):
    global text
    count = text.count(old)
    if count != 1:
        raise SystemExit(f"Expected exactly one match, found {count}: {old[:120]!r}")
    text = text.replace(old, new, 1)

replace_once(
    "        setTransportOptions: (options) => instance.setTransportOptions(options),",
    """        setTransportOptions: (options) => {
          let patchedOptions = options;
          if (process.platform === 'linux'
              && options != null
              && typeof options === 'object'
              && typeof options.videoEncoderExperiments === 'string') {
              const values = [];
              const seen = new Set();
              for (const part of options.videoEncoderExperiments.split(',')) {
                  const token = part.trim();
                  if (!token || token === 'vaapi' || seen.has(token)) {
                      continue;
                  }
                  values.push(token);
                  seen.add(token);
              }
              for (const token of ['linux-nvenc', 'useCaptureDeviceForEncode']) {
                  if (seen.has(token)) {
                      continue;
                  }
                  values.push(token);
                  seen.add(token);
              }
              const nextVideoEncoderExperiments = values.join(',');
              if (nextVideoEncoderExperiments !== options.videoEncoderExperiments) {
                  patchedOptions = {
                      ...options,
                      videoEncoderExperiments: nextVideoEncoderExperiments,
                  };
              }
          }
          return instance.setTransportOptions(patchedOptions);
      },""",
)

replace_once(
    "        setDesktopSourceWithOptions: (options) => instance.setDesktopSourceWithOptions(options),",
    """        setDesktopSourceWithOptions: (options) => {
          let patchedOptions = options;
          if (process.platform === 'linux'
              && options != null
              && typeof options === 'object'
              && options.useCaptureDeviceForEncode !== true) {
              patchedOptions = {
                  ...options,
                  useCaptureDeviceForEncode: true,
              };
          }
          return instance.setDesktopSourceWithOptions(patchedOptions);
      },""",
)

# Since host 1.0.168 the factory has two variants (media host process or not);
# both must receive the linux-vulkan connection experiment.
replace_once(
    "if (RUN_MEDIA_HOST) {\n    const createVoiceRaw = VoiceEngine.createVoiceConnectionWithOptions;",
    """function nvencPatchConnectionOptions(connectionOptions) {
    if (process.platform !== 'linux' || connectionOptions == null || typeof connectionOptions !== 'object') {
        return connectionOptions;
    }
    const experiments = Array.isArray(connectionOptions.experiments) ? [...connectionOptions.experiments] : [];
    if (experiments.includes('linux-vulkan')) {
        return connectionOptions;
    }
    experiments.push('linux-vulkan');
    return {
        ...connectionOptions,
        experiments,
    };
}
if (RUN_MEDIA_HOST) {
    const createVoiceRaw = VoiceEngine.createVoiceConnectionWithOptions;""",
)

replace_once(
    "const instance = createVoiceRaw(userId, connectionOptions, onConnectCallback);",
    "const instance = createVoiceRaw(userId, nvencPatchConnectionOptions(connectionOptions), onConnectCallback);",
)

replace_once(
    "const instance = new VoiceEngine.VoiceConnection(userId, connectionOptions, onConnectCallback);",
    "const instance = new VoiceEngine.VoiceConnection(userId, nvencPatchConnectionOptions(connectionOptions), onConnectCallback);",
)

voice_index.write_text(text)

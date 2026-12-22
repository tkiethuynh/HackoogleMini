#!/bin/sh

managed_mode=$(getprop persist.chrome.managed_mode)
if test -n "${managed_mode}" ; then
  is_managed_mode=true
else
  is_managed_mode=false
fi


exec /bin/logwrapper /chrome/cast_cli start cast async \
        --managed-mode="${is_managed_mode}" \
        --disable-mdns="${is_managed_mode}" \
        --alsa-amp-element-name=PCM \
        --audio-output-channels=1 \
        --default-eureka-name-prefix=GoogleHome \
        --enable-cic-compensation-filter-for-libaa=true \
        --enable-hi-res-audio-support=false \
        --enable-multichannel=true \
        --enable-multizone=true \
        --disable-features=MojoVideoCapture,BackgroundVideoTrackOptimization \
        --libaa-classifiers-audio-gain-linear=6.8 \
        --max-output-volume-dba1m=85 \
        --max-tts-volume-dba1m=82 \
        --min-tts-volume-dba1m=52 \
        --max-voice-call-volume-dba1m=82 \
        --min-voice-call-volume-dba1m=48 \
        --omaha-beta-app-id="{2d48982d-9e85-4967-ae79-d90741e5a523}" \
        --omaha-prod-app-id="{6117439b-1508-4065-9e69-2a006d8f7730}" \
        --sandbox-thread-priority \
        --setup-ssid-suffix=o \
        --skip-gpu-data-loading \
        --tensorflow-classifiers-audio-gain-linear=27.2 \
        --user-eq-max-bands=2 \
        --audio-input-mic-sensitivity=-39 \
        --voice-call-aec-gain-fixed=51:0:51:0:51:0:45:6:39:12:33:18:29:22:25:26:24:27:24:27:24:27

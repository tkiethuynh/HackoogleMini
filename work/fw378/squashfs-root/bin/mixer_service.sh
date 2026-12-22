#!/bin/sh

exec /bin/logwrapper /system/chrome/bin/iot_audio \
        --alsa-output-buffer-size=1024 \
        --alsa-output-period-size=512 \
        --audio-output-channels=1 \
        --audio-output-sample-rate=48000 \
        --alsa-check-close-timeout=-1 \
        --default-cpu-cores=1

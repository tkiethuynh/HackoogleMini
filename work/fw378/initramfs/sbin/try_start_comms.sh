#!/bin/sh

if /bin/exists /system/chrome/bin/comms_exe
then
    setprop ctl.start comms_exe
fi

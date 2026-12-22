#!/bin/bash

# Exit early if the prebuilt squashfs is not present.
if ! (/bin/exists /system/modular_updater/prebuilt_images/localhome.squashfs)
then
  exit
fi

mknod /dev/loop0 b 7 0

mkdir -p /data/lhp/mount
chmod 755 /data/lhp/mount

# mount the squashfs image
mount /system/modular_updater/prebuilt_images/localhome.squashfs /data/lhp/mount -t squashfs -o ro,loop=/dev/loop0

# use symbolic link to align the log prefix
ln -s /data/lhp/mount/bin/localhomeplatform_binary /data/lhp/localhome

# The mounted image is started in init.rc.base
setprop ctl.start localhome

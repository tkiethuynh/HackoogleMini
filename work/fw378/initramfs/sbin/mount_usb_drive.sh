#!/bin/sh
#
# Script to mount and umount USB drive (/dev/sd{a b}1) to
# /data/usb/

USB_DRIVE_BLOCK_BASE="/dev/block/sd"
USB_DRIVE_PATH="/data/usb"
POLLING_PERIOD=5

mkdir -p ${USB_DRIVE_PATH}

while true ; do
  for x in a b
  do
    USB_DRIVE_BLOCK_DEV="${USB_DRIVE_BLOCK_BASE}${x}1"
    # watch /dev/block/sd${x}1
    echo "waiting for plugging USB drive ${x}"
    while /bin/exists ${USB_DRIVE_BLOCK_DEV} ; do
      if mount -t vfat -o fmask=0000,dmask=0000 ${USB_DRIVE_BLOCK_DEV} ${USB_DRIVE_PATH} ; then
        echo "USB drive ${x} mounted"
        break;
      fi # mount
    done # while loop
    sleep ${POLLING_PERIOD};

    # watch /dev/block/sd${x}1
    echo "waiting for unplugging USB drive ${x}"
    while true ; do
      if /bin/exists ${USB_DRIVE_BLOCK_DEV}; then
      else
        if umount ${USB_DRIVE_PATH} ; then
          echo "USB drive ${x} umounted"
          break;
        else
          # check /proc/mounts to see if has been umounted (by user) already
          if grep ${USB_DRIVE_PATH} /proc/mounts; then
          else
            echo "USB drive ${x} umounted by user"
            break;
          fi
        fi # umount
      fi # exists
      sleep ${POLLING_PERIOD};
    done # true
  done # for loop
done

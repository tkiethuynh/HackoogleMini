#!/bin/sh
#
# Script to decide whether to mount cache in recovery or not.
# It assumes yaffs2 filesystem and cache partition is mtdblock8.

# Do not mount if it is cold boot and doing FDR.
# We cannot use crash counter value because bootloader always sets it to 0
# before booting into recovery.
if grep "warm_boot=0" /proc/cmdline; then
  echo "It is cold boot."
  if grep "wipe_data" /proc/fts; then
    echo "FTS has instructions to do FDR, not mounting cache"
    exit 0
  fi
fi

echo "Mounting cache"
if mount -t yaffs2 -o nosuid,nodev,noatime /dev/block/mtdblock8 /cache; then
  echo "Successfully mounted to /cache"
  exit 0
fi

echo "Failed to mount cache"
exit 1

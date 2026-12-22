#!/bin/sh

logfile_dir="/cache/recovery"
logfile_path="${logfile_dir}/recovery.log"
partition_name="recovery"
source_image_path="/system/boot/recovery.img"

flash_image_args="$partition_name $source_image_path"

# If FTS is directing us to boot into recovery,
# but we're on the main image (not recovery), something
# is probably wrong with the recovery image.
# Ensure it gets rewritten on corruption anywhere.
if grep bootloader.command=boot-recovery /proc/fts ; then
  flash_image_args="--scan-all $flash_image_args"
fi

mkdir -p "$logfile_dir"
/bin/flash_image $flash_image_args >> $logfile_path 2>&1

#!/bin/sh

# Checks the integrity of the given partition and ensures it is mounted as RW.
# Only supports ext rw,nodev,noatime partitions.
# WARNING: Expects that the partition is already mounted. If it is not, it will
#          be formatted and mounted.

# Check and attempt to fix FS errors.
# fsck should not be run on mounted partitions, but we do want it mounted by the
# kernel first. See b/121001898 for details.
# Usage largely matches that of Android's fs_mgr.
run_fsck () {
  fsck_flags="-y"
  reboot_mode=$(${run_path}/bin/sed -e \
    "s/.*androidboot\.reboot_mode=\(\S*\).*/\1/" /proc/cmdline)
  if ${run_path}/bin/test "${reboot_mode}" == "cold_boot"; then
    fsck_flags="-fy"
  fi
  ${run_path}/bin/e2fsck "${fsck_flags}" "${partition}"
}

partition=$1
mount_point=$2
run_path=$3

line=$(${run_path}/bin/grep "${partition}" /proc/mounts)

if ${run_path}/bin/test "${line}" != "" ; then
  ${run_path}/bin/umount "${mount_point}"
  run_fsck
  ${run_path}/bin/mount -t ext4 "${partition}" "${mount_point}" -o rw,nodev,noatime

  line=$(${run_path}/bin/grep "${partition}" /proc/mounts)
  ${run_path}/bin/echo "${line}" | ${run_path}/bin/grep "\brw\b" > /dev/null

  if ${run_path}/bin/test $? == 0 ; then
    ${run_path}/bin/touch $mount_point/rw_test
    ${run_path}/bin/rm $mount_point/rw_test

    new_line=$(${run_path}/bin/grep "$partition" /proc/mounts)
    if ${run_path}/bin/test "$new_line" != "" ; then
      ${run_path}/bin/echo "$new_line" | ${run_path}/bin/grep "\brw\b" > /dev/null
      if ${run_path}/bin/test $? == 0 ; then
        ${run_path}/bin/echo "${mount_point} is already mounted with rw"
        exit
      else
        ${run_path}/bin/echo "${mount_point} is re-mounted with ro"
        ${run_path}/bin/umount "${mount_point}"
      fi
    else
      ${run_path}/bin/echo "${mount_point} is corrupted"
    fi
  else
    ${run_path}/bin/echo "${mount_point} is mounted with ro"
    ${run_path}/bin/umount "${mount_point}"
  fi
fi

${run_path}/bin/echo "formatting ${partition} as ext4"
default_ld_path="${LD_LIBRARY_PATH}"
export LD_LIBRARY_PATH="${run_path}/vendor/lib:${run_path}/lib:${run_path}/usr/lib"
${run_path}/bin/make_ext4fs "${partition}"
export LD_LIBRARY_PATH="${default_ld_path}"
${run_path}/bin/echo "mounting newly formatted partition"
${run_path}/bin/mount -t ext4 "${partition}" "${mount_point}" -o rw,nodev,noatime

#!/bin/sh
#
# Script to copy all prefs files from /data/updater/prefs
# to /data/chrome/update/prefs. After copying, the old
# prefs directory is deleted.
#

OLD_PREFS_DIR=/data/updater/prefs
NEW_PREFS_DIR=/data/chrome/update/prefs

# Exit if old directory doesn't exist.
if exists $OLD_PREFS_DIR ; then : ; else
  exit;
fi

# Create new prefs directory.
mkdir -p $NEW_PREFS_DIR
chown chrome:chrome $NEW_PREFS_DIR
chmod 700 $NEW_PREFS_DIR

# Loop over files in old directory and copy to new directory.
cd $OLD_PREFS_DIR
for src_file in `ls` ; do
  dst_file=$NEW_PREFS_DIR/$src_file

  # Copy and set permission.
  dd if=$src_file of=$dst_file
  chown chrome:chrome $dst_file
  chmod 600 $dst_file
done

# Delete old prefs directory, so copy only happen once.
rm -r $OLD_PREFS_DIR

#!/bin/sh
# Marvell's PR2.5 implementation had a bug (b/24701347) where devices don't
# have unique device ids in their PR device certificates. Unfortunately
# fixing the bug in the PR CDM is not sufficient because the old, non-unique
# device id was cached in the key file and continue to be used. In order for the
# PR CDM to generate a new, unique device id, we will need to remove the old
# drmstore and keyfile. We use a marker file to indicate whether we have done
# that or not to avoid deleting the files each time when the device boots up.

set -e

DEVICE_ID_RESET_MARKER=/data/netflix/playready/.device_id_reset
KEYFILE=/data/netflix/playready/keyfile.dat
DRMSTORE=/data/netflix/playready/drmstore

# If the marker exists, the old keyfile.dat has been deleted and the
# device ID has been reset. Do nothing and just exit.
if /bin/exists $DEVICE_ID_RESET_MARKER ; then
  exit;
fi

# Remove the old drmstore and keyfile
if /bin/exists $KEYFILE ; then
  rm $KEYFILE
fi
if /bin/exists $DRMSTORE ; then
  rm $DRMSTORE
fi

# Create the marker
touch $DEVICE_ID_RESET_MARKER
chmod 0600 $DEVICE_ID_RESET_MARKER

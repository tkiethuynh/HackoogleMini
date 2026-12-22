#!/bin/sh

# This script receives the core dump event from kernel. If the crashed process
# is monitored by gWifi, it emits a DBus signal
# org.chromium.CrashReporter.UserCrash to indicate process crash. The DBus
# signal will be captured by gWifi stack for diagnostics purpose.
#
# Note: DO NOT read core dump data from stdin!
#
# arguments:
#   $1    executable filename
#   $2    PID
#   $3    hostname
#   $4    signal
#   $5    time

EXECUTABLE=$1
PID=$2
HOSTNAME=$3
SIGNAL=$4
TIME=$5

if (! /bin/exists /bin/dbus-send) || \
    (! /bin/exists /gwifi/bin); then
  # gWifi is not enabled in this build, return early
  return
fi

# monitor all executables under /gwifi/bin
monitored_processes=$(ls /gwifi/bin)

# additional executables not under /gwifi/bin
monitored_processes="${monitored_processes} dbus-daemon"

for p in $monitored_processes ; do
  case "$p" in
    "${EXECUTABLE}")
      echo "gWifi process ${p} crashed"
      # when kernel calls the executable defined in
      # /proc/sys/kernel/core_pattern, kernel does not run any shell, thus
      # need to specify the LD_LIBRARY_PATH for shared libs loading
      LD_LIBRARY_PATH=/system/lib dbus-send --type=signal --system / "org.chromium.CrashReporter.UserCrash"
      return
      ;;
    *)
      ;;
  esac
done

echo "Ignoring ${EXECUTABLE} crash, it is not gWifi process"

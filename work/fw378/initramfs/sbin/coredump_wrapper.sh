#!/bin/sh

# this script receives the core dump event and calls multiple user space
# programs to handle it.
# Note: only one of the programs defined here can read the core dump data from
# stdin.
#
# arguments:
#   $1    coredump directory
#   $2    executable filename
#   $3    PID
#   $4    hostname
#   $5    signal
#   $6    time

CORE_DIR=$1
EXECUTABLE=$2
PID=$3
HOSTNAME=$4
SIGNAL=$5
TIME=$6

# core dump will be generated in /data/coredump/ if the directory exists and
# writable.
/bin/sh /sbin/coredump.sh ${CORE_DIR} ${EXECUTABLE} ${PID} ${HOSTNAME} ${SIGNAL} ${TIME}

# gWifi core dump handler. Emits DBus signal
# org.chromium.CrashReporter.UserCrash to indicate process crash.
/bin/sh /sbin/gwifi_coredump.sh ${EXECUTABLE} ${PID} ${HOSTNAME} ${SIGNAL} ${TIME}

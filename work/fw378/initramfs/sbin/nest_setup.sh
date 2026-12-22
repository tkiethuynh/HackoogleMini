#!/bin/sh

# nldaemon folder structure
mkdir -p /data/misc/libdaemon/run
mkdir -p /data/nestlabs/log/archive

# Tuntap needed for the weave tunnel
mkdir -p /dev/net 0770 root root
mknod /dev/net/tun c 10 200
chmod 0666 /dev/net/tun

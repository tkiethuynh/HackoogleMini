#!/bin/sh

# Reboot retail device every 24 hours (86400 seconds), since there is no time available (no
# internet connectivity on retail demo devices).
sleep 86400

echo "Rebooting retail demo device (each 24 hours)"
reboot

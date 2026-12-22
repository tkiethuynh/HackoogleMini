#!/bin/sh

enable_iptables_rules() {
  iptables-restore "$1"
  ip6tables-restore "$1"
}

retail_demo=$(getprop persist.demo_mode)
retail_demo_iptables_rules='/etc/iptables/retail_demo_iptables.rules'
iptables_rules='/etc/iptables/iptables.rules'

if /bin/test "${retail_demo}" = 'standalone'; then
  enable_iptables_rules "${retail_demo_iptables_rules}"
else
  enable_iptables_rules "${iptables_rules}"
fi

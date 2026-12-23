table inet filter {
	chain input {
		type filter hook input priority filter; policy drop;
		iifname "lo" accept comment "Accept any localhost traffic"
		ct state { established, related } accept comment "Accept traffic originated from us"
		ct state invalid drop comment "Drop invalid connections"
		tcp dport 113 reject comment "Reject AUTH to make it fail fast"
		ip protocol icmp icmp type { echo-reply, destination-unreachable, echo-request, time-exceeded, parameter-problem } accept comment "Accept ICMP"
		icmpv6 type { destination-unreachable, packet-too-big, time-exceeded, parameter-problem, echo-request, echo-reply } accept comment "Accept basic IPv6 functionality"
		icmpv6 type { nd-router-solicit, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert } ip6 hoplimit 255 accept comment "Allow IPv6 SLAAC"
		icmpv6 type { mld-listener-query, mld-listener-report, mld-listener-done, mld2-listener-report } ip6 saddr fe80::/10 accept comment "Allow IPv6 multicast listener discovery on link-local"
		ip6 saddr fe80::/10 udp sport 547 udp dport 546 accept comment "Accept DHCPv6 replies from IPv6 link-local addresses"
		iifname "wwan*" drop comment "drop all connections on wwan"
		iifname "usb*" udp dport 67 accept comment "accept incoming DHCP on usb*"
		iifname "wlan*" udp dport 67 accept comment "accept incoming DHCP on wlan*"
		iifname "p2p-wlan*" udp dport 67 accept comment "accept incoming DHCP on p2p-wlan*"
		tcp dport 24727 accept comment "accept connections for BundID AusweisApp2"
		tcp dport 22 accept comment "accept SSH"
		iifname "docker*" accept comment "Allow incoming network traffic from Docker"
		iifname "wlan*" tcp dport 53 accept comment "Accept DNS over TCP on wlan*"
		iifname "wlan*" udp dport 53 accept comment "Accept DNS over UDP on wlan*"
		iifname "usb*" accept comment "Allow incoming network traffic from USB"
		iifname "waydroid0" accept comment "Allow incoming network traffic from Waydroid"
		iifname "tailscale0" accept comment "Allow all traffic over Tailscale"
		udp dport 41641 accept comment "Allow Tailscale WireGuard direct UDP"
		iifname "wlan*" ip saddr 192.168.9.0/24 accept comment "Allow homelab LAN on Wi-Fi"
	}

	chain forward {
		type filter hook forward priority filter; policy drop;
		iifname "docker*" accept comment "Allow outgoing network traffic from Docker"
		ct state { established, related } counter  accept comment "accept established connections"
		iifname "wlan*" accept comment "Accept forwarding from wlan*"
		iifname "usb*" accept comment "Allow outgoing network traffic from USB"
		ct state { established, related } counter  accept comment "accept established connections"
		iifname "waydroid0" accept comment "Allow outgoing network traffic from Waydroid"
		oifname "waydroid0" ct state { established, related } counter  accept comment "Allow established traffic to Waydroid"
		iifname "tailscale0" accept comment "Allow forwarding from Tailscale"
		oifname "tailscale0" accept comment "Allow forwarding to Tailscale"
	}

	chain output {
		type filter hook output priority filter; policy accept;
	}
}
table ip waydroid_nat {
	chain postrouting {
		type nat hook postrouting priority srcnat; policy accept;
		ip saddr 192.168.240.0/24 oifname != "waydroid0" masquerade
	}
}
table ip filter {
	chain DOCKER {
		iifname != "docker0" oifname "docker0" counter  drop
	}

	chain DOCKER-FORWARD {
		counter  jump DOCKER-CT
		counter  jump DOCKER-INTERNAL
		counter  jump DOCKER-BRIDGE
		iifname "docker0" counter  accept
	}

	chain DOCKER-BRIDGE {
		oifname "docker0" counter  jump DOCKER
	}

	chain DOCKER-CT {
		oifname "docker0" xt match "conntrack" counter  accept
	}

	chain DOCKER-INTERNAL {
	}

	chain FORWARD {
		type filter hook forward priority filter; policy accept;
		counter  jump ts-forward
		counter  jump DOCKER-USER
		counter  jump DOCKER-FORWARD
	}

	chain DOCKER-USER {
	}

	chain INPUT {
		type filter hook input priority filter; policy accept;
		counter  jump ts-input
	}

	chain ts-forward {
		iifname "tailscale0*" counter  meta mark set meta mark & 0xffff04ff | 0x00000400
		meta mark & 0x0000ff00 == 0x00000400 counter  accept
		oifname "tailscale0*" ip saddr 100.64.0.0/10 counter  drop
		oifname "tailscale0*" counter  accept
	}

	chain ts-input {
		iifname "lo*" ip saddr 100.87.139.99 counter  accept
		iifname "tailscale0*" counter  accept
		udp dport 41641 counter  accept
		iifname != "tailscale0*" ip saddr 100.115.92.0/23 counter  return
		iifname != "tailscale0*" ip saddr 100.64.0.0/10 counter  drop
	}
}
table ip nat {
	chain DOCKER {
	}

	chain PREROUTING {
		type nat hook prerouting priority dstnat; policy accept;
		xt match "addrtype" counter  jump DOCKER
	}

	chain OUTPUT {
		type nat hook output priority dstnat; policy accept;
		ip daddr != 127.0.0.0/8 xt match "addrtype" counter  jump DOCKER
	}

	chain POSTROUTING {
		type nat hook postrouting priority srcnat; policy accept;
		counter  jump ts-postrouting
		ip saddr 172.17.0.0/16 oifname != "docker0" counter  xt target "MASQUERADE"
	}

	chain ts-postrouting {
		meta mark & 0x0000ff00 == 0x00000400 counter  masquerade
	}
}
table ip6 filter {
	chain DOCKER {
	}

	chain DOCKER-FORWARD {
		counter  jump DOCKER-CT
		counter  jump DOCKER-INTERNAL
		counter  jump DOCKER-BRIDGE
	}

	chain DOCKER-BRIDGE {
	}

	chain DOCKER-CT {
	}

	chain DOCKER-INTERNAL {
	}

	chain FORWARD {
		type filter hook forward priority filter; policy accept;
		counter  jump ts-forward
		counter  jump DOCKER-USER
		counter  jump DOCKER-FORWARD
	}

	chain DOCKER-USER {
	}

	chain INPUT {
		type filter hook input priority filter; policy accept;
		counter  jump ts-input
	}

	chain ts-forward {
		iifname "tailscale0*" counter  meta mark set meta mark & 0xffff04ff | 0x00000400
		meta mark & 0x0000ff00 == 0x00000400 counter  accept
		oifname "tailscale0*" counter  accept
	}

	chain ts-input {
		iifname "lo*" ip6 saddr fd7a:115c:a1e0::3f38:8b65 counter  accept
		iifname "tailscale0*" counter  accept
		udp dport 41641 counter  accept
	}
}
table ip6 nat {
	chain DOCKER {
	}

	chain PREROUTING {
		type nat hook prerouting priority dstnat; policy accept;
		xt match "addrtype" counter  jump DOCKER
	}

	chain OUTPUT {
		type nat hook output priority dstnat; policy accept;
		ip6 daddr != ::1 xt match "addrtype" counter  jump DOCKER
	}

	chain POSTROUTING {
		type nat hook postrouting priority srcnat; policy accept;
		counter  jump ts-postrouting
	}

	chain ts-postrouting {
		meta mark & 0x0000ff00 == 0x00000400 counter  masquerade
	}
}
table ip mangle {
	chain PREROUTING {
		type filter hook prerouting priority mangle; policy accept;
		ct state established,related meta mark set ct mark & 0x0000ff00
	}

	chain OUTPUT {
		type filter hook output priority mangle; policy accept;
		ct state new meta mark & 0x0000ff00 != 0x00000000 ct mark set meta mark & 0x0000ff00
	}
}
table ip6 mangle {
	chain PREROUTING {
		type filter hook prerouting priority mangle; policy accept;
		ct state established,related meta mark set ct mark & 0x0000ff00
	}

	chain OUTPUT {
		type filter hook output priority mangle; policy accept;
		ct state new meta mark & 0x0000ff00 != 0x00000000 ct mark set meta mark & 0x0000ff00
	}
}
table ip raw {
	chain PREROUTING {
		type filter hook prerouting priority raw; policy accept;
	}
}

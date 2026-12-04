# 2026-12-04 14:39:54 by RouterOS 7.24.7
#
# model = E50UG
# serial number = <redacted>
/interface bridge
add comment="lab switch" frame-types=admit-only-vlan-tagged name=br0 \
    priority=0xf000 vlan-filtering=yes
/interface vlan
add interface=br0 name=vlan10-family vlan-id=10
add interface=br0 name=vlan20-platform vlan-id=20
add interface=br0 name=vlan30-lab vlan-id=30
/interface list
add name=MGMT
add name=FAMILY
add name=PLATFORM
add name=LAB
add comment="lab + platform" include=LAB,PLATFORM name=SEGMENTS
/ip pool
add name=pool-lab ranges=10.27.30.100-10.27.30.199
/ip dhcp-server
add address-pool=pool-lab interface=vlan30-lab lease-time=1h name=dhcp-lab
/interface bridge port
add bridge=br0 comment="uplink 2F mesh (family)" frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether1 pvid=10
add bridge=br0 comment="trunk for kim-sever" interface=ether2 pvid=10
add bpdu-guard=yes bridge=br0 comment="lab thinkpad" edge=yes frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether3 pvid=30
/ip neighbor discovery-settings
set discover-interface-list=MGMT
/ip settings
set rp-filter=strict
/ipv6 settings
set disable-ipv6=yes
/interface bridge vlan
add bridge=br0 comment=family tagged=br0 untagged=ether1,ether2 vlan-ids=10
add bridge=br0 comment=platform tagged=br0,ether2 vlan-ids=20
add bridge=br0 comment=lab tagged=br0 untagged=ether3 vlan-ids=30
/interface list member
add interface=ether5 list=MGMT
add interface=vlan10-family list=FAMILY
add interface=vlan20-platform list=PLATFORM
add interface=vlan30-lab list=LAB
/ip address
add address=192.168.99.1/24 comment="oob mgmt" interface=ether5 network=\
    192.168.99.0
add address=10.27.20.1/24 comment=platform interface=vlan20-platform network=\
    10.27.20.0
add address=10.27.30.1/24 comment=lab interface=vlan30-lab network=10.27.30.0
add address=10.27.15.2/24 comment=family interface=vlan10-family network=\
    10.27.15.0
/ip dhcp-server lease
add address=10.27.30.10 client-id=1:84:a9:38:50:97:8 comment="kali E14" \
    mac-address=84:A9:38:50:97:08 server=dhcp-lab
/ip dhcp-server network
add address=10.27.30.0/24 comment=lab dns-server=10.27.30.1 gateway=\
    10.27.30.1 ntp-server=10.27.30.1
/ip dns
set allow-remote-requests=yes servers=10.27.15.11,1.1.1.1
/ip firewall address-list
add address=10.0.0.0/8 comment=rfc1918 list=NOT_INTERNET
add address=172.16.0.0/12 comment=rfc1918 list=NOT_INTERNET
add address=192.168.0.0/16 comment=rfc1918 list=NOT_INTERNET
add address=100.64.0.0/10 comment=cgnat list=NOT_INTERNET
add address=169.254.0.0/16 comment=link-local list=NOT_INTERNET
/ip firewall filter
add action=accept chain=input comment="in: mgmt ssh/winbox" dst-port=22,8291 \
    in-interface-list=MGMT protocol=tcp src-address=192.168.99.0/24
add action=accept chain=input comment="in: est/rel" connection-state=\
    established,related,untracked
add action=drop chain=input comment="in: invalid" connection-state=invalid
add action=accept chain=input comment="in: ping" protocol=icmp
add action=accept chain=input comment="in: dhcp from lab" dst-port=67 \
    in-interface-list=LAB protocol=udp
add action=accept chain=input comment="in: dns udp from segments" dst-port=53 \
    in-interface-list=SEGMENTS protocol=udp
add action=accept chain=input comment="in: dns tcp from segments" dst-port=53 \
    in-interface-list=SEGMENTS protocol=tcp
add action=accept chain=input comment="in: ntp from segments" dst-port=123 \
    in-interface-list=SEGMENTS protocol=udp
add action=drop chain=input comment="in: drop everything else" log-prefix=\
    "IN-DROP "
add action=accept chain=forward comment="fwd: est/rel" connection-state=\
    established,related,untracked
add action=drop chain=forward comment="fwd: invalid" connection-state=invalid
add action=drop chain=forward comment="fwd: mgmt is not a path" \
    in-interface-list=MGMT
add action=drop chain=forward comment="fwd: nothing routes into mgmt" \
    out-interface-list=MGMT
add action=drop chain=forward comment="fwd: lab -> private blocked" \
    dst-address-list=NOT_INTERNET in-interface-list=LAB
add action=drop chain=forward comment="fwd: platform -> private blocked" \
    dst-address-list=NOT_INTERNET in-interface-list=PLATFORM
add action=accept chain=forward comment="fwd: lab -> internet" disabled=yes \
    in-interface-list=LAB out-interface-list=FAMILY
add action=accept chain=forward comment="fwd: platform -> internet" \
    in-interface-list=PLATFORM out-interface-list=FAMILY
add action=drop chain=forward comment="fwd: drop everything else"
/ip firewall nat
add action=masquerade chain=srcnat comment="nat: platform -> internet" \
    out-interface-list=FAMILY src-address=10.27.20.0/24
add action=masquerade chain=srcnat comment="nat: lab -> internet" \
    out-interface-list=FAMILY src-address=10.27.30.0/24
/ip route
add comment="default via T626Pro" dst-address=0.0.0.0/0 gateway=10.27.15.1
/ip service
set ftp disabled=yes
set ssh available-from=192.168.99.0/24
set telnet disabled=yes
set www disabled=yes
set winbox available-from=192.168.99.0/24
set api disabled=yes
set api-ssl disabled=yes
/system clock
set time-zone-name=Asia/Bangkok
/system identity
set name=kim-hex
/system ntp client
set enabled=yes
/system ntp server
set enabled=yes
/system ntp client servers
add address=time.cloudflare.com
add address=th.pool.ntp.org
/system package update
set channel=long-term
/tool mac-server
set allowed-interface-list=none
/tool mac-server mac-winbox
set allowed-interface-list=MGMT

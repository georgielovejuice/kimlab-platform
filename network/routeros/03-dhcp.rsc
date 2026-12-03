# 2026-12-03 17:04:03 by RouterOS 7.24.7
#
# model = E50UG
# serial number = <redacted>
/interface bridge
add comment="lab switch" frame-types=admit-only-vlan-tagged name=br0 \
    vlan-filtering=yes
/interface vlan
add interface=br0 name=vlan10-family vlan-id=10
add interface=br0 name=vlan20-platform vlan-id=20
add interface=br0 name=vlan30-lab vlan-id=30
/ip pool
add name=pool-lab ranges=10.27.30.100-10.27.30.199
/ip dhcp-server
add address-pool=pool-lab interface=vlan30-lab lease-time=1h name=dhcp-lab
/interface bridge port
add bridge=br0 comment="uplink 2F mesh (family)" frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether1 pvid=10
add bridge=br0 comment="trunk for kim-sever" interface=ether2 pvid=10
add bridge=br0 comment="lab thinkpad" frame-types=\
    admit-only-untagged-and-priority-tagged interface=ether3 pvid=30
/interface bridge vlan
add bridge=br0 comment=family tagged=br0 untagged=ether1,ether2 vlan-ids=10
add bridge=br0 comment=platform tagged=br0,ether2 vlan-ids=20
add bridge=br0 comment=lab tagged=br0 untagged=ether3 vlan-ids=30
/ip address
add address=192.168.99.1/24 comment="oob mgmt" interface=ether5 network=\
    192.168.99.0
add address=172.16.10.1/24 comment="bench only" interface=vlan10-family \
    network=172.16.10.0
add address=10.27.20.1/24 comment=platform interface=vlan20-platform network=\
    10.27.20.0
add address=10.27.30.1/24 comment=lab interface=vlan30-lab network=10.27.30.0
/ip dhcp-server network
add address=10.27.30.0/24 comment=lab dns-server=10.27.30.1 gateway=\
    10.27.30.1
/ip service
set ftp disabled=yes
set telnet disabled=yes
set www disabled=yes
set api disabled=yes
set api-ssl disabled=yes
/system clock
set time-zone-name=Asia/Bangkok
/system identity
set name=kim-hex
/system package update
set channel=long-term

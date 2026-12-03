# network tests

Bench tests run from the Mac (en6, usb 10/100) plugged into each hEX port.
Pass = result matched what the design says should happen.

## vlan isolation - 2026-12-03

ROS 7.24.7, br0 vlan-filtering=yes, no firewall rules yet.

| # | port | frame | mac ip | target | expected | got | pass |
|---|---|---|---|---|---|---|---|
| 1 | ether3 | untagged | 10.27.30.50 | 10.27.30.1 | reply | reply | yes |
| 2 | ether3 | untagged | 172.16.10.50 | 172.16.10.1 | none | none | yes |
| 3 | ether1 | untagged | 172.16.10.50 | 172.16.10.1 | reply | reply | yes |
| 4 | ether1 | untagged | 10.27.30.50 | 10.27.30.1 | none | none | yes |
| 5 | ether2 | untagged | 172.16.10.50 | 172.16.10.1 | reply | reply | yes |
| 6 | ether2 | tag 20 | 10.27.20.50 | 10.27.20.1 | reply | reply | yes |
| 7 | ether2 | tag 30 | 10.27.30.50 | 10.27.30.1 | none | none | yes |

Open findings (no firewall yet):

| # | from | to | got | fix |
|---|---|---|---|---|
| F1 | lab 10.27.30.50 | ssh 10.27.30.1 (router) | login prompt | FIXED 2026-12-03: input drop + ssh available-from mgmt |
| F2 | lab 10.27.30.50 | 10.27.20.0/24 | routed (no filter) | firewall: forward rules |
| F3 | any bridge port | mac-winbox / mac-telnet | allowed on all interfaces after reset (default) | FIXED 2026-12-03: mac-telnet none, mac-winbox MGMT |
| F4 | any bridge port | neighbor discovery (MNDP) | router identity/version visible | FIXED 2026-12-03: discovery MGMT only |
| F5 | lab | router over ipv6 link-local | no ipv6 rules | FIXED 2026-12-03: disable-ipv6=yes |
| F6 | lab port | packets with src 192.168.99.2 (mgmt subnet) accepted into vlan30-lab, dropped only by rule 5 | no anti-spoofing | FIXED 2026-12-03: rp-filter=strict |
| F7 | ether5 | mac-winbox (udp 20561) and mndp (udp 5678) hit input drop | fallback access may be broken | CLOSED 2026-12-03: neighbors + mac-winbox on ether5 work (also with mac on wrong subnet 10.99.99.99); no rule needed |

## input chain - 2026-12-03

Mac on ether3 (lab), DHCP. Input chain rules 0-5, ROS 7.24.7.

| # | test | expected | got | rule hit | pass |
|---|---|---|---|---|---|
| 8 | dhcp on ether3 | lease 10.27.30.1xx | 10.27.30.199 | 4 dhcp from lab | yes |
| 9 | ping 10.27.30.1 | reply | reply | 3 ping (1st), 1 est/rel (2nd) | yes |
| 10 | nc 10.27.30.1:22 | timeout | timeout | 5 drop | yes |
| 11 | nc 10.27.30.1:8291 | timeout | timeout | 5 drop | yes |
| 12 | winbox neighbors on ether3 | hEX not listed | 0 neighbors | discovery = MGMT | yes |

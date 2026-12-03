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
| F1 | lab 10.27.30.50 | ssh 10.27.30.1 (router) | login prompt | firewall: lab -> router input drop |
| F2 | lab 10.27.30.50 | 10.27.20.0/24 | routed (no filter) | firewall: forward rules |
| F3 | any bridge port | mac-winbox / mac-telnet | allowed on all interfaces after reset (default) | /tool mac-server + mac-winbox allowed-interface-list=MGMT |
| F4 | any bridge port | neighbor discovery (MNDP) | router identity/version visible | /ip neighbor discovery-settings set discover-interface-list=MGMT |

# ip / vlan plan

Phase A: hEX inline between the 2F mesh node and kim-sever only.

| vlan | name | subnet | gateway | dhcp | hEX address | ports |
|---|---|---|---|---|---|---|
| 10 | family | 10.27.15.0/24 | 10.27.15.1 (T626Pro) | T626Pro, pool .100-.254 | 10.27.15.2 (at cutover; bench uses 172.16.10.1) | ether1 untagged, ether2 untagged |
| 20 | platform | 10.27.20.0/24 | 10.27.20.1 (hEX) | none, static only | 10.27.20.1 | ether2 tagged |
| 30 | lab | 10.27.30.0/24 | 10.27.30.1 (hEX) | hEX, pool .100-.199 | 10.27.30.1 | ether3 untagged |
| - | oob mgmt | 192.168.99.0/24 | none | none | 192.168.99.1 | ether5 (not in bridge) |

## family lan statics (outside the T626Pro pool)

| ip | what |
|---|---|
| 10.27.15.1 | T626Pro |
| 10.27.15.2 | hEX (vlan10-family) |
| 10.27.15.10 | kim-sever (vmbr0) |
| 10.27.15.11 | CT100 adguard + unbound |

## per-vlan ranges

| range | use |
|---|---|
| .1 | gateway |
| .2-.99 | static (servers, k3s nodes, reservations) |
| .100-.199 | dhcp pool (vlan 30 only) |
| .200-.254 | spare |

## vlan 20 statics (planned, set by terraform cloud-init)

| ip | vm |
|---|---|
| 10.27.20.11 | k3s-cp1 |
| 10.27.20.21 | k3s-w1 |
| 10.27.20.22 | k3s-w2 |

## vlan 30

| ip | what |
|---|---|
| 10.27.30.10 | kali E14, static dhcp lease, mac XX:XX:XX:XX:XX:XX |

## routing

- hEX default route 0.0.0.0/0 via 10.27.15.1 (added at cutover).
- Phase A: hEX masquerades vlan 20/30 out vlan10-family. No change on the T626Pro.
- Phase B: hEX becomes main router, T626Pro bridge mode, no double NAT.
- rp-filter=strict now. Switch to loose if phase B adds policy routing (routing tables), VRRP or asymmetric paths.

## nat and egress

- srcnat masquerade for 10.27.20.0/24 and 10.27.30.0/24 out FAMILY.
- platform (vlan 20): internet allowed (image pulls, cloudflared, LINE api).
- lab (vlan 30): internet OFF by default (egress filtering). Open only for updates:
  /ip firewall filter enable [find comment="fwd: lab -> internet"]  ... then disable again.
- lab and platform can never open connections to private ranges (NOT_INTERNET list).

## ipv6

- family lan: T626Pro has SLAAC and DHCPv6 off -> family devices use IPv4 + link-local IPv6 only.
- hEX: ipv6 disabled in phase A (/ipv6 settings set disable-ipv6=yes). The bridge still forwards IPv6 frames at L2, so family IPv6 passes through untouched if it is turned on later.
- phase B: revisit (hEX as main router can take an IPv6 prefix from True; public IPv6 for the minecraft LXC was the original reason for buying the hEX).

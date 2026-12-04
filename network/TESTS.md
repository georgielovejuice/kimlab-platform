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
| F2 | lab 10.27.30.50 | 10.27.20.0/24 | routed (no filter) | FIXED 2026-12-03: forward chain, tests A1-B2 |
| F3 | any bridge port | mac-winbox / mac-telnet | allowed on all interfaces after reset (default) | FIXED 2026-12-03: mac-telnet none, mac-winbox MGMT |
| F4 | any bridge port | neighbor discovery (MNDP) | router identity/version visible | FIXED 2026-12-03: discovery MGMT only |
| F5 | lab | router over ipv6 link-local | no ipv6 rules | FIXED 2026-12-03: disable-ipv6=yes |
| F6 | lab port | packets with src 192.168.99.2 (mgmt subnet) accepted into vlan30-lab, dropped only by rule 5 | no anti-spoofing | FIXED 2026-12-03: rp-filter=strict |
| F8 | lab | reverse dns of family ips through the hEX resolver | nmap printed a family hostname next to its ip -> lab learns family hostnames | low; option: nmap -n, or block PTR for 15.27.10.in-addr.arpa |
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

## forward chain - baseline, no forward rules - 2026-12-03

Kali E14 10.27.30.10 on ether3 (lab). Mac on ether2: untagged 172.16.10.50 (family, bench), tagged vlan 20 10.27.20.50 (platform).
Test service: python3 -m http.server 8080 on the target.

| # | from | to | test | expected | got | pass |
|---|---|---|---|---|---|---|
| A1 | kali 10.27.30.10 | mac 172.16.10.50:8080 | ping, curl, nmap | reachable | ping ok, 200, 8080 open | yes |
| A2 | mac 172.16.10.50 | kali 10.27.30.10:8080 | curl | reachable | 200 | yes |
| B1 | kali 10.27.30.10 | mac 10.27.20.50:8080 (tag 20) | ping, curl, nmap | reachable | ping ok, 200, open 5000 7000 8080 | yes |
| B2 | mac 10.27.20.50 | kali 10.27.30.10:8080 | curl | reachable | 200 | yes |

Note: nmap from the lab also found 5000/tcp and 7000/tcp open on the Mac = macOS AirPlay Receiver.
Real family devices expose services like this, which is why lab -> family must be blocked.

## forward chain - rules on - 2026-12-03

Forward rules 0-8 (est/rel, invalid, mgmt in/out drop, lab/platform -> NOT_INTERNET drop, lab/platform -> FAMILY accept, drop all).
Same setup and commands as the baseline.

| # | from | to | expected | got | pass |
|---|---|---|---|---|---|
| A1 | kali (lab) | mac family 172.16.10.50:8080 | blocked | ping fail, curl 000, nmap filtered | yes |
| A2 | mac family | kali 10.27.30.10:8080 | blocked | 1st run invalid (route lost, went out wifi). rerun with route via 172.16.10.1/en6: curl 000, rule 8 drop all +3 pkts | yes |
| B1 | kali (lab) | mac platform 10.27.20.50:8080 | blocked | ping fail, curl 000, nmap filtered | yes |
| B2 | mac platform | kali 10.27.30.10:8080 | blocked | 1st run invalid. rerun with route via 10.27.20.1/vlan0: curl 000, rule 5 platform -> private +4 pkts | yes |

Counters after tests: rule 10 (lab -> private) 31 pkts = A1 + B1. Rules 11 and 14 = 0.
Likely cause: mac's static route to 10.27.30.0/24 was removed on the link change, so curl went out wifi.

Not testable on the bench (no wan yet): lab/platform -> internet allowed. Test at cutover.

Final forward counters: rule 4 lab -> private 31 pkts (A1, B1), rule 5 platform -> private 4 pkts (B2), rule 8 drop all 3 pkts (A2).
Lesson: a timeout is not proof of a block. Check the route on the client and the counter on the firewall.

## dns - 2026-12-04

| # | from | test | expected | got | pass |
|---|---|---|---|---|---|
| D1 | kali 10.27.30.10 | dig @10.27.30.1 router.lab | 10.27.30.1 (static) | 10.27.30.1 | yes |
| D2 | kali 10.27.30.10 | dig @10.27.30.1 example.com | fail, no upstream on bench | timeout | yes |

Invalid run: "dig 10.27.30.1 example.com" (no @) went to kali's own resolver over wifi and got an answer. Check the ;; SERVER: line.
Retest D2 at cutover: should resolve via AdGuard 10.27.15.11.

## cutover - 2026-12-04

| # | test | expected | got | pass |
|---|---|---|---|---|
| pre | mac wifi: ping .10 .11, dig @10.27.15.11 after cables moved | ok | ok | yes |
| C6 | hEX ping 10.27.15.1, 1.1.1.1, :resolve example.com | ok | ok, 104.20.23.154 | yes |
| C7 | hEX ntp client | synchronized | th.pool.ntp.org stratum 2, 0.386 ms | yes |
| C1 | family phone on wifi browses | loads | loads | yes |
| C2 | mac wifi dig @10.27.15.11 example.com | answer | answer | yes |
| C3 | proxmox ui + adguard ui from mac | load | load | yes |
| C4 | phone on mobile data via tailscale -> proxmox ui | loads | loads | yes |
| C5 | phone on mobile data -> ai-pathfinder, n8n (cloudflare tunnel) | load | load | yes |
| C11 | mac wifi: ping 10.27.15.2 / nc :22 | ping ok, ssh timeout | ping ok, timeout | yes |
| C9 run 1 | kali nmap -Pn -p 22,53,80,443,8006 10.27.15.1,.10,.11 | filtered | ports open + target MACs shown -> kali scanned over its wifi (family lan), never touched the hEX | INVALID |
| C9 | kali (wifi off, eth0 10.27.30.10) nmap -Pn -p 22,53,80,443,8006 10.27.15.1,.10,.11 | filtered, no MACs | all 15 ports filtered, no MACs | yes |
| C8, C10 | kali internet toggle, dns via adguard | - | pending | - |

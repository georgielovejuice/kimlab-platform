# cutover plan - phase A

Objective: put the hEX inline between the 2F mesh node and kim-sever. Family LAN unchanged, lab/platform routed + NATed by the hEX.
Owner: Chanathip. Window: 2026-12-04 afternoon. Expected family impact: two short DNS/server blips (seconds), not internet.

## before

- [ ] hEX export + encrypted backup copied to ~/hex-backups
- [ ] /etc/network/interfaces on kim-sever copied to /root/interfaces.bak
- [ ] family told: "internet stays up, ad-blocking may blip for a minute"
- [ ] cables: kim-sever cable, cable from E14 (becomes mesh -> ether1), mac cable stays on ether5

## steps

| # | where | change | time | check | rollback |
|---|---|---|---|---|---|
| 1 | kim-sever | vmbr0 vlan-aware (bridge-vlan-aware yes, bridge-vids 2-4094), ifreload -a, auto-rollback timer armed | 10 min | ping 10.27.15.10 / .11, proxmox ui | timer restores interfaces.bak after 3 min |
| 2 | hEX (ether5) | vlan10-family: remove 172.16.10.1, add 10.27.15.2/24; default route via 10.27.15.1; bridge priority 0xF000 | 5 min | /ip address, /ip route | re-add 172.16.10.1, remove route |
| 3 | cables | mesh LAN port -> hEX ether1, hEX ether2 -> kim-sever nic0 | 2 min | ether1, ether2 running | kim-sever cable back to mesh (30 s) |
| 4 | tests | family, hEX upstream, lab, services | 20 min | test list below | step 3 rollback |
| 5 | hEX | export 07-cutover, commit, update IPPLAN/LOG/TESTS | 10 min | git log | - |

## tests after step 3

| # | test | expected |
|---|---|---|
| C1 | phone on wifi: open a website | works |
| C2 | mac wifi: dig @10.27.15.11 example.com | answer (adguard up) |
| C3 | proxmox ui https://10.27.15.10:8006, adguard ui | reachable |
| C4 | tailscale: reach 10.27.15.10 from phone off wifi | works |
| C5 | cloudflare tunnel: ai-pathfinder + n8n from phone on mobile data | works |
| C6 | hEX: /ping 10.27.15.1, /ping 1.1.1.1, :put [:resolve example.com] | replies, resolves |
| C7 | hEX: /system ntp client print | synchronized |
| C8 | kali on ether3, lab internet enabled: curl https://example.com | 200, then disable rule -> fails |
| C9 | kali: nmap 10.27.15.0/24 (incl .1 .10 .11) | filtered / no hosts |
| C10 | kali: dig @10.27.30.1 example.com | resolves via adguard (D2 retest) |
| C11 | family device: ping 10.27.15.2 | reply (icmp only), ssh/winbox refused |

## risks

| risk | mitigation |
|---|---|
| ifreload breaks kim-sever networking | auto-rollback timer; physical console as last resort |
| hEX STP interferes with mesh | hEX bridge priority 0xF000 (never root); rollback = cable back |
| family DNS down if hEX fails | DHCP gives 1.1.1.1 as 2nd DNS; rollback = cable back |
| flaky mac dongle during work | mgmt via E14 on ether5 as backup, or winbox by mac |

## success

- C1-C11 pass
- family notices nothing beyond a short blip
- export committed, docs updated

## fallback

Any family-facing failure we can't fix in 10 minutes: kim-sever cable back to the mesh node. The hEX then carries nothing for the family. Debug on the bench.

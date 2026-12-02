# Network lab log

Phase 0 of kimlab-platform: learn the MikroTik hEX and build the home lab network by hand, then convert it to Terraform (terraform-routeros).

Rules for this file:
- One entry per change or finding: what, why, result, rollback.
- Newest entry at the bottom.
- No passwords, keys, or `.backup` files. Exports go in `routeros/` after a secrets check.

## Current state

Update this table whenever something changes.

| Item | Value |
|---|---|
| ISP router | True T626Pro, 10.27.15.1, CGNAT on IPv4 |
| Family LAN | 10.27.15.0/24; DHCP hands out DNS 10.27.15.11 (AdGuard) + 1.1.1.1 |
| 2F link | True mesh node, wireless backhaul to 1F; no cable between floors yet |
| kim-sever | Proxmox VE, one NIC `nic0` -> `vmbr0` 10.27.15.10/24, gw 10.27.15.1, not VLAN-aware |
| AdGuard + Unbound | CT 100, static 10.27.15.11/24 on `vmbr0` |
| hEX | E50UG on the bench, factory config, 192.168.88.1 on the LAN bridge |
| Mac management link | `en6` (USB 10/100 dongle) -> hEX ether2, DHCP 192.168.88.254 |

## Entries

### 2026-12-02 - Inventory before Phase 0

- What: read kim-sever's network config (`/etc/network/interfaces`, `ip -br link`, `ip -br addr`, `pct config 100`).
- Found: one NIC (`nic0`); `vmbr0` is a plain bridge with 10.27.15.10/24. AdGuard CT 100 is static at 10.27.15.11. Running: CT 100 adguard, CT 102 net-proxy, CT 103 tailscale, CT 105 immich, VM 200 vm-dev (16 GB RAM).
- Why it matters: one NIC means one trunk cable to the hEX (family LAN untagged + VLAN 20 tagged). A static AdGuard IP means cutover does not depend on DHCP. The 1.1.1.1 fallback in DHCP means a kim-sever outage costs the family ad blocking, not internet.
- Open: T626Pro DHCP pool range; free LAN port on the 2F mesh node; RAM upgrade (2 x 8 GB arriving).

### 2026-12-02 - hEX powered on, bench link to the Mac

- What: powered on the hEX; Mac USB dongle (`en6`) -> ether2. ether1 empty; family LAN untouched.
- Problem: `en6` showed 10.250.0.132 and `ping 192.168.88.1` failed. `ipconfig getpacket en6` returned "not found": no current DHCP lease, so the address was left over from a previous network.
- Fix: `sudo ipconfig set en6 DHCP` forced a full DHCP exchange (Discover, Offer, Request, Ack).
- Result: lease 192.168.88.254/24; router and DNS 192.168.88.1; lease time 0x708 = 1800 s (30 min); server_identifier 192.168.88.1. Ping 3/3, ~0.8 ms, TTL 64 (no router hop, same L2 segment). ARP: 192.168.88.1 at 38:32:7a:4d:4d:ff.
- Mac routing: two default routes. `en0` (Wi-Fi, via 10.27.15.1) is unscoped and wins; `en6` (via 192.168.88.1) carries the `I` flag (interface-scoped), so it is used only for traffic bound to `en6`. Internet stays on Wi-Fi.
- Lesson: an address on an interface does not prove which network you are on. Check the lease (`ipconfig getpacket`) and who handed it out.
- Rollback: none needed (no config change on the hEX).

## Next

- Module 1 steps 3-4: log in with WinBox 4; record `version`, `architecture-name`, `current-firmware`, `upgrade-firmware`.

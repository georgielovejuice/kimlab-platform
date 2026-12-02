# network log - kimlab-platform phase 0

Newest last. No passwords, keys or .backup files here.

## state

| item | value |
|---|---|
| isp router | True T626Pro 10.27.15.1, CGNAT |
| family lan | 10.27.15.0/24, DHCP DNS 10.27.15.11 + 1.1.1.1 |
| 2F link | True mesh node, wireless backhaul, no cable between floors |
| kim-sever | PVE, nic0 -> vmbr0 10.27.15.10/24, not vlan-aware |
| adguard+unbound | CT100 10.27.15.11 static |
| hEX | E50UG "kim-hex", bench, factory config + mik user, 192.168.88.1, ROS 7.24.7 long-term, arm |
| mgmt link | mac en6 (usb 10/100) -> hEX ether2, 192.168.88.254 |

## log

2026-12-02  inventory kim-sever
  nic0 only; vmbr0 10.27.15.10/24, plain bridge
  CT100 adguard 10.27.15.11 static; running: 100, 102, 103, 105, VM200 (16G)
  T626Pro DHCP hands out DNS 10.27.15.11, 1.1.1.1
  open: T626Pro DHCP pool range, free LAN port on 2F mesh node

2026-12-02  bench link: mac en6 -> hEX ether2
  en6 had stale 10.250.0.132, no lease (ipconfig getpacket en6: not found)
  sudo ipconfig set en6 DHCP -> 192.168.88.254/24, gw/dns .88.1, lease 1800s
  ping 192.168.88.1 ok, ttl 64. hEX lan mac 38:32:7a:4d:4d:ff
  mac default route stays on en0; en6 default is ifscope

2026-12-02  first login (winbox, admin + sticker pw)
  defconf notice -> OK, config kept
  ROS 7.21.5 long-term (factory 7.20), arm, 512M ram, 128M nand (104M free), bad blocks 0.1%
  routerboot en7562 7.21.5, current = upgrade
  clock wrong (2026-07-02); set time-zone-name=Asia/Bangkok
  /export header includes serial (= ip cloud ddns name) -> strip before commit

2026-12-03  update channel stable -> long-term
  /system package update set channel=long-term
  check failed: "could not resolve dns name" -> expected, hEX has no wan yet
  clock still wrong (2026-07-03, ~1h ahead) -> set by hand, ntp in module 6

2026-12-03  clock set by hand; factory snapshot
  /system clock set date=2026-12-03 ...
  /export file=00-factory-default   -> 6.1 KiB
  /system backup save name=00-factory password=...   -> 31.2 KiB (encrypted, stays out of git)

2026-12-03  identity kim-hex; reviewed factory export
  /system identity set name=kim-hex
  00-factory-default.rsc copied to routeros/ (has my 2 changes: tz, channel)
  finding: /disk settings auto-media-sharing + auto-smb-sharing on bridge
    -> any usb disk gets shared over SMB to the LAN. turn off.
  header has software id + serial -> strip before commit

2026-12-03  own user, admin off, services trimmed
  /user add name=mik group=full; tested ssh mik@ in 2nd tab, then /user disable admin
  /disk settings set auto-media-sharing=no auto-smb-sharing=no
  /ip service disable telnet,ftp,api
  still on: ssh 22, www 80 (plain http), winbox 8291, api-ssl 8729 (no cert)
  admin last-logged-in shows 2026-07-03 -> logged before clock fix

2026-12-03  safe mode drill
  ctrl+x -> identity drill-test -> closed terminal tab (no ctrl+x exit)
  reconnect: identity back to kim-hex. rollback works.
  note: ssh escape ~. only works right after Enter; closing the tab does the same

2026-12-03  recovery kit on E14 (kali)
  netinstall-cli (linux) + routeros-7.24.7-arm.npk saved offline
  use only if hEX won't boot; reset button covers config/password problems

2026-12-03  upgrade 7.21.5 -> 7.24.7 long-term
  backup pre-7.24.7 + export pre-7.24.7 on router
  scp routeros-7.24.7-arm.npk -> /system reboot -> package installed on boot
  /system routerboard upgrade -> reboot
  routerboot current = upgrade = 7.24.7 (minimum-firmware 7.21.5)
  config, users, identity kept through upgrade

## next

- strip header, commit export
- disable www + api-ssl until terraform needs https

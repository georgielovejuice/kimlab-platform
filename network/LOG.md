# network log - kimlab-platform phase 0

Newest last. No passwords, keys or .backup files here.

## state

| item | value |
|---|---|
| isp router | True T626Pro 10.27.15.1, CGNAT |
| family lan | 10.27.15.0/24, DHCP DNS 10.27.15.11 + 1.1.1.1 |
| 2F link | True mesh node -> hEX ether1 -> hEX ether2 -> kim-sever (since 2026-12-04) |
| kim-sever | PVE, nic0 -> vmbr0 10.27.15.10/24, vlan-aware, tagged vids: 20 |
| adguard+unbound | CT100 10.27.15.11 static |
| hEX | E50UG "kim-hex", inline 2F, 10.27.15.2, ROS 7.24.7 long-term, arm, ntp synced |
| mgmt link | mac en6 (usb 10/100) -> hEX ether5, 192.168.99.2 -> 192.168.99.1 |

## log

2026-12-02  inventory kim-sever
  nic0 only; vmbr0 10.27.15.10/24, plain bridge
  CT100 adguard 10.27.15.11 static; running: 100, 102, 103, 105, VM200 (16G)
  T626Pro DHCP hands out DNS 10.27.15.11, 1.1.1.1
  open: T626Pro DHCP pool range, free LAN port on 2F mesh node

2026-12-02  bench link: mac en6 -> hEX ether2
  en6 had stale 10.250.0.132, no lease (ipconfig getpacket en6: not found)
  sudo ipconfig set en6 DHCP -> 192.168.88.254/24, gw/dns .88.1, lease 1800s
  ping 192.168.88.1 ok, ttl 64. hEX lan mac XX:XX:XX:XX:XX:XX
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
  clock still wrong (2026-07-03, ~1h ahead) -> set by hand, ntp later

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

2026-12-03  www + api-ssl off; export 01-module1.rsc
  /ip service disable www,api-ssl
  diff vs factory: smb sharing off, services off, identity, dhcp-client named client1 (7.24 adds names)
  users are not in /export -> .backup still needed for a full restore

2026-12-03  reset to blank, oob mgmt on ether5
  backup + export pre-reset (copied to ~/hex-backups)
  /system reset-configuration no-defaults=yes keep-users=yes
  winbox via mac (mac on ether4), then:
  ether5 192.168.99.1/24 "oob mgmt" (outside any bridge)
  identity kim-hex, tz, channel long-term, services off, smb off (again, reset wiped them)
  mac en6 static 192.168.99.2/24 -> ssh mik@192.168.99.1 ok
  no bridge, no firewall rules -> router open, bench only

2026-12-03  br0 ports + vlan table (filtering still off)
  br0: ether1 pvid 10 untagged-only, ether2 pvid 10 admit-all (trunk), ether3 pvid 30 untagged-only
  ingress-filtering=yes on all three
  vlan 10: tagged br0, untagged ether1,ether2
  vlan 20: tagged br0,ether2
  vlan 30: tagged br0, untagged ether3
  ether1 not hw-offloaded (no H flag): ether1 <-> ether2 bridged by cpu

2026-12-03  vlan interfaces + vlan filtering on
  /interface vlan: vlan10-family, vlan20-platform, vlan30-lab on br0
  safe mode: /interface bridge set br0 frame-types=admit-only-vlan-tagged ingress-filtering=yes vlan-filtering=yes
  ether2, ether3 keep H with filtering on (switch chip does vlan filtering); ether1 cpu
  br0 mac XX:XX:XX:XX:XX:XX (auto-mac), rstp, priority 0x8000

2026-12-03  vlan addresses (filtering committed, safe mode off)
  vlan10-family 172.16.10.1/24 (bench only, real family ip at cutover)
  vlan20-platform 10.27.20.1/24
  vlan30-lab 10.27.30.1/24

2026-12-03  test ether3 (lab access port)
  mac 10.27.30.50/24 -> ping 10.27.30.1 ok, arp XX:XX:XX:XX:XX:XX (br0)
  mac 172.16.10.50/24 -> ping 172.16.10.1 fails -> vlan 30 can't reach vlan 10 at L2. good.
  ping 10.27.20.1 from 10.27.30.50 failed: mac had no route/gateway for 10.27.20.0/24, went out en0
  ssh mik@10.27.30.1 from lab works -> open hole, firewall must block lab -> router mgmt

2026-12-03  test ether1 (family access port)
  mac 172.16.10.50/24 -> ping 172.16.10.1 ok
  mac 10.27.30.50/24 -> ping 10.27.30.1 fails -> vlan 30 not on ether1. good.
  dongle: 100baseTX full-duplex, supports VLAN_MTU

2026-12-03  test ether2 (trunk to kim-sever)
  macos vlan v20 (vlan0, tag 20) 10.27.20.50 -> ping 10.27.20.1 ok
  macos vlan v30 (vlan0, tag 30) 10.27.30.50 -> ping 10.27.30.1 fails -> vlan 30 dropped on trunk. good.
  en6 jumped back to 10.250.0.132 after createVLAN -> likely a saved manual ip in the macos service, check networksetup -getinfo
  native vlan (untagged -> 10) not tested yet

2026-12-03  test ether2 native vlan; fixed mac dongle config
  untagged 172.16.10.50 on ether2 -> ping 172.16.10.1 ok (native = vlan 10)
  root cause of 10.250.0.132: macos service "USB 10/100 LAN" was Manual 10.250.0.132
  sudo networksetup -setdhcp "USB 10/100 LAN"
  back on ether5, ssh mik@192.168.99.1 ok
  note: service AX88179A exists = usb gigabit adapter, use it for speed tests

2026-12-03  vlan export committed (65afed2); ip plan
  02-vlans.rsc header says 2026-11-19 -> clock lost again after reboots (no rtc, no ntp yet)
  T626Pro dhcp pool 10.27.15.100-10.27.15.254 -> statics .2-.99
  hEX family ip will be 10.27.15.2. plan in IPPLAN.md

2026-12-03  10.27.15.2 free
  ping 10.27.15.2 no reply, arp (incomplete) on en0

2026-12-03  dhcp for lab only
  decision: vlan 20 static only (no dhcp). k3s nodes .11 .21 .22 via cloud-init
  /ip pool pool-lab 10.27.30.100-199; dhcp-server dhcp-lab on vlan30-lab, lease 1h
  /ip dhcp-server network 10.27.30.0/24 gw .1 dns .1
  mac on ether3: DHCP -> 10.27.30.199 (pool hands out from the top), lease 0xe10 = 3600s
  next: static lease for kali at 10.27.30.10 once its mac is known

2026-12-03  firewall zones
  /interface list MGMT FAMILY PLATFORM LAB
  members: ether5 -> MGMT, vlan10-family -> FAMILY, vlan20-platform -> PLATFORM, vlan30-lab -> LAB

2026-12-03  l2 mgmt + services locked to MGMT (F3 F4 F5, F1 2nd layer)
  /tool mac-server allowed-interface-list=none (mac-telnet off)
  /tool mac-server mac-winbox allowed-interface-list=MGMT
  /ip neighbor discovery-settings discover-interface-list=MGMT (cdp, lldp, mndp)
  /ip service ssh,winbox -> available-from 192.168.99.0/24
    note: 7.24 warns "address" is deprecated, new name is available-from
  /ipv6 settings disable-ipv6=yes

2026-12-03  input chain (safe mode, committed)
  0 accept mgmt ssh/winbox from 192.168.99.0/24 on MGMT
  1 accept est/rel/untracked  2 drop invalid  3 accept icmp
  4 accept udp 67 from LAB    5 drop all
  tests from ether3 pass (TESTS.md 8-12). drop counter 164 pkts incl. mac background traffic

2026-12-03  read input drop log (log=yes for ~2 min, then off)
  most drops: mac -> x.x.x.255 udp 20561 (winbox mac protocol), ~2/s
  mac on ether3 still sent with src 192.168.99.2 -> arrived on vlan30-lab -> F6 anti-spoofing
  nc tests: 3 SYNs each to :22 and :8291 (tcp retransmit), all dropped
  dhcp discover on ether5 dropped (no dhcp there, expected); mndp 5678 dropped -> F7

2026-12-03  F6 F7
  /ip settings set rp-filter=strict (drop packets whose src is not routed back out the same interface)
  mac-winbox on ether5 works through the input chain, also with mac at 10.99.99.99 -> layer 2, F7 closed

2026-12-03  input chain export committed (5798b16)
  send-redirects and tcp-syncookies left at defaults (yes / no) after reading mikrotik docs
  clock only needs setting after a reboot (no rtc); ntp at cutover

2026-12-03  incident: lost access on ether5 (~20:30-20:45)
  symptom: mac 192.168.99.2 on ether5, link up, arp (incomplete), winbox neighbors empty
  not the firewall: mndp announcements and mac access sit below the ip firewall
  macos re-applies the saved DHCP config on every link flap -> hexoob needed after each one
  power-cycled hEX -> neighbors back (uptime 00:04:20), mac-winbox syn timeout once
  usb 10/100 dongle (realtek, en6) link led flapping green/orange -> suspect dongle
  logs were in ram -> lost on reboot, can't confirm whether the hEX hung
  todo: swap to AX88179A gigabit adapter for mgmt; check link-downs counters

2026-12-03  incident root cause: mac usb 10/100 dongle
  swap test: E14 on ether5, same cable, 192.168.99.2/24 -> ssh/config works
  ether5 R (running), counters normal -> hEX port and cable ok, fault is the realtek dongle
  action: use AX88179A on the mac for mgmt, retire the 10/100 dongle

2026-12-03  kali on ether3, fixed lease
  E14 (kali) eth0 "Wired connection 1" -> dhcp 10.27.30.198, mac XX:XX:XX:XX:XX:XX
  /ip dhcp-server lease make-static + address=10.27.30.10 comment="kali E14"
  renew -> kali 10.27.30.10

2026-12-03  forward chain, tests
  baseline (no rules): A1 A2 B1 B2 all reachable
  rules 0-8 added in safe mode from ether5
  after: all four blocked, nmap shows filtered
  counters: rule 10 = 31 pkts (A1, B1). rules 11, 14 = 0 -> A2, B2 never reached the hEX, rerun
  F2 closed for lab side. lab/platform -> internet still untested (no wan on bench)

2026-12-03  A2 B2 rerun, forward chain proven
  checked route -n get 10.27.30.10 before each curl
  A2 -> rule 8 (3 pkts), B2 -> rule 5 (4 pkts), both curl 000
  all four paths blocked and confirmed by counters

2026-12-03  bpdu guard on lab port, forward export committed (3c5eb8a)
  /interface bridge port set [find interface=ether3] bpdu-guard=yes edge=yes

2026-12-04  nat; lab internet off by default
  /ip firewall nat: masquerade 10.27.20.0/24 and 10.27.30.0/24 out FAMILY
  decision: lab has no internet by default (attack box, egress filtering)
  /ip firewall filter disable [find comment="fwd: lab -> internet"]
  default route 0.0.0.0/0 via 10.27.15.1 goes in at cutover

2026-12-04  dns resolver for lab + platform
  /interface list SEGMENTS include=LAB,PLATFORM
  /ip dns allow-remote-requests=yes servers=10.27.15.11,1.1.1.1
  /ip dns static router.lab -> 10.27.30.1 (bench test)
  input: accept udp/tcp 53 from SEGMENTS (above drop all)
  kali: dig @10.27.30.1 router.lab -> 10.27.30.1. example.com -> timeout (no upstream route yet)
  first "example.com answered" was a test mistake: dig without @ used kali's own resolver over wifi

2026-12-04  ntp client + server
  /system ntp client enabled, servers time.cloudflare.com, th.pool.ntp.org -> status waiting (no wan yet)
  /system ntp server enabled, use-local-clock=no (serves time only once synced)
  input: accept udp 123 from SEGMENTS
  dhcp network 10.27.30.0/24 ntp-server=10.27.30.1
  router.lab static removed

2026-12-04 ~13:50  physical cutover (done before hEX/proxmox prep steps)
  mesh LAN port -> hEX ether1, hEX ether2 -> kim-sever nic0, mac on ether5
  family checks from mac wifi: ping 10.27.15.10 ok, 10.27.15.11 ok, dig @10.27.15.11 example.com ok
  bridge host table vid 10: kim-sever XX:XX:XX:XX:XX:XX + proxmox guests BC:24:11:* on ether2 (E = switch chip),
    T626Pro XX:XX:XX:XX:XX:XX + family devices on ether1 (cpu, no E)
  hEX still has bench 172.16.10.1 on vlan10, no default route -> step 2 next

2026-12-04 ~14:00  hEX on the family lan + internet path
  safe mode: vlan10-family 10.27.15.2/24 added, 172.16.10.1 removed
  /ip route 0.0.0.0/0 via 10.27.15.1; br0 priority 0xF000 (never stp root)
  ping 10.27.15.1 ok, ping 1.1.1.1 ok (ttl 53 -> ~11 hops), :resolve example.com -> 104.20.23.154
  ntp: synchronized, th.pool.ntp.org stratum 2, offset 0.386 ms -> clock problem fixed

2026-12-04 ~14:15  proxmox vmbr0 vlan-aware
  cp /etc/network/interfaces /root/interfaces.bak
  systemd-run --on-active=180 --unit=net-rollback (restore + ifreload) as dead man's switch
  vmbr0: bridge-vlan-aware yes, bridge-vids 20; ifreload -a
  bridge vlan show: nic0 1 PVID untagged + 20 tagged; all guests (tap200, veth100/102/103/105/106) 1 PVID untagged
  mac wifi: ping .10 .11 ok, dig @10.27.15.11 ok

2026-12-04 ~14:25  cutover tests
  C1-C5, C11 pass. C8-C10 (kali) pending
  phase A running. hEX stays inline until phase B.

2026-12-04  pre-departure: watchdog
  /system watchdog: watchdog-timer=yes (reboot on software hang), automatic-supout=yes, watch-address none (kept off on purpose)

2026-12-04  pre-departure: external monitoring
  UptimeRobot check on https://ai-pathfinder.kimlarp.xyz (covers hEX -> kim-sever -> cloudflare tunnel)
  uptime kuma on the pc can't alert when the pc or home network is down -> monitor must live outside what it watches

2026-12-04  committed + pushed
  8b7b522 phase A cutover; remote github.com/georgielovejuice/kimlab-platform
  history checked: no serial / software id in any commit

2026-12-04  gitleaks
  gitleaks detect --source . -v -> 9 commits, ~65.6 KB, no leaks found
  docs/img/raw/ added to .gitignore (unredacted screenshots never committed)

2026-12-04  C9 first run invalid: kali dual-homed
  nmap from kali showed open ports and target MACs on 10.27.15.0/24 -> same L2 -> it went out kali's wifi
  a lab machine joined to the family wifi bypasses the vlan + firewall completely
  rule: lab laptop never on family wifi. rerun with wifi off

2026-12-04 15:01  C9 rerun from the lab
  kali wifi off, route to 10.27.15.10 via 10.27.30.1 dev eth0
  nmap -Pn -p 22,53,80,443,8006 .1 .10 .11 -> all filtered, no MACs (targets behind a router now)
  finding F8: lab learned a family hostname via reverse dns through the hEX resolver (low); hostname masked in the screenshot

## next

- before making the repo public: redact MACs, run gitleaks
- README with topology diagram, vlan table, firewall policy, test evidence
- kali tests C8-C10 when home

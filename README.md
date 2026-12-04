# kimlab-platform

![MikroTik](https://img.shields.io/badge/MikroTik-RouterOS_7.24-293239?logo=mikrotik&logoColor=white)
![Proxmox](https://img.shields.io/badge/Proxmox-VE_9-E57000?logo=proxmox&logoColor=white)
![Kali Linux](https://img.shields.io/badge/Kali_Linux-nmap-557C94?logo=kalilinux&logoColor=white)
![k3s](https://img.shields.io/badge/k3s-in_progress-FFC61C?logo=k3s&logoColor=black)

Home lab infrastructure, built by hand first, then as code. Part 1 is the network: a MikroTik hEX that segments my Proxmox server and an attack lab away from my family's home network.

| Part | Status |
|---|---|
| Network: VLANs, firewall, NAT, DNS, NTP | **live** |
| k3s + Argo CD on Proxmox | in progress |
| Network as Terraform | planned |

## Topology

```mermaid
flowchart LR
    isp[ISP router] -. mesh .- home[Family devices]
    isp -. mesh .- node[Mesh node]
    node -- "VLAN 10" --- hex[MikroTik hEX]
    hex -- "trunk 10 + 20" --- pve[Proxmox]
    hex -- "VLAN 30" --- kali[Kali lab]
    hex -- "OOB mgmt" --- admin[Admin]
```

Family traffic never routes through the hEX. It only fronts the server.

## Segments

| VLAN | Subnet | For |
|---|---|---|
| 10 family | 10.27.15.0/24 | home devices, Proxmox host, DNS |
| 20 platform | 10.27.20.0/24 | k3s VMs |
| 30 lab | 10.27.30.0/24 | Kali attacker |
| mgmt | 192.168.99.0/24 | out-of-band port, outside the bridge |

![Bridge VLANs](docs/img/01-bridge-vlans.png)

## Policy

| From \ To | Family | Platform | Lab | Internet |
|---|---|---|---|---|
| Platform | **deny** | - | deny | allow |
| Lab | **deny** | deny | - | off by default |
| Family | bridged | deny | deny | via ISP |

Stateful, default deny. Management locked to one port at L2 and L3, strict reverse-path filtering, BPDU guard and untagged-only access ports.

![Firewall rules with hit counters](docs/img/02-firewall-filter.png)

## Proof

Every rule is tested twice: open with no rules, blocked with rules, confirmed by the rule's hit counter.

![nmap from the lab](docs/img/03-nmap-filtered.png)

[Test results](network/TESTS.md) · [Cutover plan](network/CUTOVER.md) · [IP plan](network/IPPLAN.md) · [RouterOS exports](network/routeros/)

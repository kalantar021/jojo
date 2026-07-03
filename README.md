# JOJONET

**GRE, TUN/TCP, Paqet & VXLAN tunnel manager for Iran ↔ Foreign servers**

Interactive Bash CLI to create, manage, and monitor tunnels between an Iran server (DNAT + NAT) and a foreign server (tunnel endpoint).

**Version:** 1  
**Author:** [@B_khaneman](https://t.me/B_khaneman)  
**Persian guide:** [README.fa.md](README.fa.md)

> **Installation:** use `install.sh` only (packages, download, setup, and menu launch are handled by the installer).

---

## Repository layout

```
jojonet/
├── jojonet          # main CLI (Bash)
├── install.sh       # installer (run this)
├── README.md
├── README.fa.md
├── LICENSE
├── .gitignore
└── .gitattributes
```

---

## Features

| Feature | Description |
|---------|-------------|
| GRE tunnel | `ip tunnel` GRE, MTU 1310, systemd oneshot |
| TUN/TCP tunnel | LocalTun binaries over TCP (when GRE is blocked) |
| Paqet tunnel | Raw socket + KCP ([paqet](https://github.com/hanselime/paqet)) |
| VXLAN tunnel | UDP overlay (`ip link type vxlan`) when GRE is blocked |
| Iran role | `ip_forward`, nftables DNAT, masquerade (GRE/TUN/VXLAN) or port forward (Paqet) |
| Foreign role | Tunnel only — no NAT |
| Multi-tunnel | Many independent tunnels per server |
| Boot persistence | Automatic — `systemd` + `jojonet-boot.service` on every install/tunnel |
| CLI quick mode | `sudo jojonet PEER_IP` |

---

## Quick GRE setup

Only the **peer public IP** is required on each side.

| Server | Command |
|--------|---------|
| Iran | `sudo jojonet FOREIGN_PUBLIC_IP` |
| Foreign | `sudo jojonet IRAN_PUBLIC_IP` |

Or use menu option **1**.

Subnet `X` is auto-matched from the IP pair hash on both servers.

---

## Quick TUN/TCP setup

Use when GRE is filtered. Menu option **2** or:

```bash
sudo jojonet --tun-tcp PEER_IP
```

| Role | Binary | Internal IP |
|------|--------|-------------|
| Foreign | `tun-server` | `30.10.X.1/24` |
| Iran | `tun-client` | `30.10.X.2/24` + NAT |

Keys auto-sync via SSH when possible.

---

## Quick Paqet setup

Menu option **3** or:

```bash
sudo jojonet --paqet PEER_IP
```

| Step | Server | Role |
|------|--------|------|
| 1 | Foreign | Paqet server (listen port, default 443) |
| 2 | Iran | Paqet client + forward ports (default 443 tcp+udp) |

---

## Quick VXLAN setup

Menu option **4** or:

```bash
sudo jojonet --vxlan PEER_IP
```

| Step | Server | Role |
|------|--------|------|
| 1 | Foreign | VXLAN endpoint (UDP, default port 4789) |
| 2 | Iran | VXLAN client + DNAT port 443 to tunnel peer |

Tunnel subnet: `172.21.X.0/30` (Iran `.1`, Foreign `.2`). VNI is auto-computed.

---

## Menu

```
1) Quick GRE Tunnel
2) TUN/PrivateIP/TCP (Backhaul-style)
3) Paqet Tunnel (Raw/KCP)
4) VXLAN Tunnel (UDP overlay)
5) Advanced GRE Setup
6) Manage Tunnels
7) Network Status
8) Stealth Mode
0) Exit
```

---

## Requirements

- Linux with `systemd`
- Root access
- Dependencies and boot persistence are handled automatically by `install.sh` and `jojonet`

---

## Verify

```bash
systemctl status 'jojonet@*'
ip -d link show type gre
ping -c 3 172.20.X.2
```

---

## License

MIT — see [LICENSE](LICENSE)

---

## Credits

- [Azumi67/LocalTun_TCP](https://github.com/Azumi67/LocalTun_TCP) v1.7
- [hanselime/paqet](https://github.com/hanselime/paqet) / [behzadea12/Paqet-Tunnel-Manager](https://github.com/behzadea12/Paqet-Tunnel-Manager)

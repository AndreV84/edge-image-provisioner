# edge-image-provisioner

Offline batch provisioner for Raspberry Pi OS images: turn one golden image
into any number of node-specific images with deterministic hostnames and
static IPs, entirely without booting the nodes.

## How it works

`batch_provision.sh [ID]` runs the full lifecycle for one node:

1. Copies the golden image (`golden.img`, override with `GOLDEN_IMAGE=...`)
   to `node-$ID.img`.
2. Attaches it to a free loop device and mounts partition 2.
3. Calls `provision_image.sh` to inject identity and networking offline.
4. Unmounts and detaches, leaving a flash-ready image.

`provision_image.sh [hostname] [wlan_ip] [eth_ip]` edits the mounted rootfs
directly:

- writes `/etc/hostname` and rewrites the `127.0.1.1` line in `/etc/hosts`
- rewrites the `address1=` line under `[ipv4]` in two NetworkManager
  connection profiles (wireless and wired) with a `/24` address and gateway
- leaves credentials untouched; it only chmods `600` the profile files

## Deterministic addressing

Node ID is the only input; everything else derives from it:

| Node ID | Hostname | WLAN IP        | ETH IP         |
|---------|----------|----------------|----------------|
| 96      | node-96  | `10.189.204.96` | `10.189.205.96`  |

A `/24` per VLAN (default) gives a batch of nodes predictable addresses
with no DHCP bookkeeping — node 96 is always `.204.96`/`.205.96`, on any
site, in any order the images are flashed. Site-specific ranges and mask
are overridable via `WLAN_PREFIX`, `ETH_PREFIX`, `GATEWAY_WLAN`,
`GATEWAY_ETH`, and `NETMASK` (e.g. `NETMASK=22` spans both VLANs in one
supernet).

## Requirements

- Linux host with `losetup`, `mount`, `sed`
- A golden Raspberry Pi OS image (ext4 rootfs, NetworkManager-based)
- Run as root (`sudo`)

## License

MIT

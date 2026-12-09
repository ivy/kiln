# Share the network over a Thunderbolt cable

Connect another computer to the laptop with a Thunderbolt or USB4 cable, and it gets the laptop's network: an address, DNS, and the internet through whichever connection the laptop itself uses. The cable is also the fastest link between the two, for a Moonlight stream or a file copy.

kiln ships everything the laptop side needs:

- The kernel's `thunderbolt_net` driver, which turns a host-to-host cable into a network interface, `thunderbolt0`. A computer at the other end isn't a Thunderbolt device, so bolt neither lists it nor asks to authorise it.
- A NetworkManager profile, **Thunderbolt peer** (`/usr/lib/NetworkManager/system-connections/kiln-thunderbolt-peer.nmconnection`), that matches any `thunderbolt*` interface and shares the laptop's connection: NetworkManager runs dnsmasq for the peer's DHCP and DNS, and masquerades its traffic.
- `kiln-thunderbolt-firewall.service`, which lets the peer's DHCP, DNS and forwarded traffic through ufw (`/usr/libexec/kiln/thunderbolt-firewall`). Anything else the peer sends to the laptop is blocked, as from any other network.

## Connect

1. Plug the cable into a Thunderbolt or USB4 port on each computer.
2. On the other computer, let the new wired interface use DHCP, which is NetworkManager's default for a wired connection.

The laptop keeps its own route to the internet, and the peer gets a default route through the cable. If the peer also has Wi-Fi, give the cable a lower route metric there so the cable wins, or turn the Wi-Fi off while the cable is in.

## Check the link

On the laptop:

```bash
nmcli connection show --active                 # Thunderbolt peer on thunderbolt0
ip -br addr show thunderbolt0                  # the laptop's address on the cable
ip neigh show dev thunderbolt0                 # the peer's address
grep . /sys/bus/thunderbolt/devices/*-*/{device_name,rx_speed,rx_lanes,tx_speed,tx_lanes}
```

The last line names the peer and the link's speed per lane and direction.

To measure throughput, run `iperf3 -s` on one side and `iperf3 -c ADDRESS -P 4` and `iperf3 -c ADDRESS -P 4 -R` on the other. The laptop's firewall doesn't let iperf3 in from the cable, so for a server on the laptop add a rule for the run and delete it afterwards:

```bash
sudo ufw allow in on thunderbolt0 proto tcp to any port 5201
sudo ufw delete allow in on thunderbolt0 proto tcp to any port 5201
```

## Stream over the cable

In Moonlight, add the other computer by its address on the cable, from `ip neigh show dev thunderbolt0`. A host that's already paired stays paired: Moonlight knows it by its identity, not its address.

## Disconnect

Unplug the cable. `thunderbolt0` goes away, and NetworkManager stops sharing on it. The laptop's own connection is the one it had before. Check it with `nmcli connection show --active` and `ip route`.

# 06 — Network Configuration (Pi-hole DHCP + DNS)

## Goal
Make the entire network route DNS through Pi-hole. Use Pi-hole's built-in DHCP server for full control and per-device statistics.

## Architecture Decision: Pi-hole DHCP

```
                    ┌──────────────┐
                    │   Internet   │
                    └──────┬───────┘
                           │
                    ┌──────┴───────┐
                    │    Router    │
                    │ 192.168.1.1  │
                    │ DHCP: OFF ✗  │
                    └──────┬───────┘
                           │
              ┌────────────┼────────────┐
              │            │            │
        ┌─────┴─────┐ ┌───┴────┐ ┌─────┴─────┐
        │  Pi-hole  │ │ Laptop │ │  Phone...  │
        │ .250      │ │ .221   │ │  .x        │
        │ DHCP: ON ✓│ │        │ │            │
        │ DNS: ON ✓ │ │        │ │            │
        └───────────┘ └────────┘ └────────────┘
```

**Benefits**:
- Each device gets an IP from Pi-hole → per-device blocking statistics
- No reliance on router's (often limited) DHCP/DNS settings
- Single source of truth for DNS filtering
- Can add/remove devices easily

## Step 1: Enable Pi-hole DHCP Server

```bash
# Via CLI (preferred for automation)
sudo pihole-FTL --config dhcp.active true
sudo pihole-FTL --config dhcp.start 192.168.1.100
sudo pihole-FTL --config dhcp.end 192.168.1.199
sudo pihole-FTL --config dhcp.router 192.168.1.1

# Verify
pihole-FTL --config dhcp.active
# Output: true
```

Alternatively via web admin: Settings → DHCP → Enable DHCP Server.

### DHCP Range Explained
| Setting | Value | Reason |
|---------|-------|--------|
| Start | 192.168.1.100 | Bottom of dynamic pool |
| End | 192.168.1.199 | Top of dynamic pool |
| Router | 192.168.1.1 | Clients still use router as gateway |
| Lease time | 24h (default) | Reasonable for home network |

**Static IPs reserved**:
- 192.168.1.1 — Router
- 192.168.1.220 — Pi-hole (static reserved)
- 192.168.1.xxx — Any other static devices

## Step 2: Disable Router DHCP

**CRITICAL**: Having two DHCP servers on the same network = chaos.

1. Log into router admin: `http://192.168.1.1`
2. Find DHCP Server settings (usually under Network or LAN)
3. **Disable DHCP**
4. Save and apply

**TP-Link specific**: Advanced → Network → DHCP Server → Uncheck "Enable DHCP Server" → Save.

> **Warning**: After disabling router DHCP, existing devices keep their leases until expiry. To speed up:
> ```bash
> # On each client device, renew DHCP:
> # Linux: sudo dhclient -r && sudo dhclient
> # Windows: ipconfig /release && ipconfig /renew
> # macOS: sudo ipconfig set en0 DHCP
> # Or simply: disconnect and reconnect to WiFi
> ```

## Step 3: Verify DNS Resolution Through Pi-hole

On any client device (after DHCP renew):
```bash
# Check DHCP server is Pi-hole
cat /var/lib/dhcp/dhclient.leases | grep dhcp-server
# OR
ip route show | grep default  # Should show router IP
nslookup pi.hole
# Should resolve to 192.168.1.250

# Check DNS server
cat /etc/resolv.conf
# Should show: nameserver 192.168.1.250
```

## Step 4: Configure Router DNS (Optional Backup)

Even with Pi-hole DHCP, configure router's DNS to Pi-hole as a fallback:

In router admin:
- Primary DNS: `192.168.1.250`
- Secondary DNS: `1.1.1.1` (Cloudflare, as fallback)

> Some ISP routers don't allow custom DNS. If yours doesn't, skip this — the DHCP method already captures all clients.

## Step 5: Make the Pi-hole Host Use Itself for DNS

The Pi itself should use Pi-hole for DNS:
```bash
# Should already be set from dhcpcd.conf static config:
cat /etc/dhcpcd.conf | grep domain_name_servers
# Should show: static domain_name_servers=127.0.0.1

# Verify
cat /etc/resolv.conf
# Should show: nameserver 127.0.0.1
```

## Step 6: Configure Firewall on Pi

```bash
# Allow DNS, DHCP, HTTP, HTTPS from LAN only
sudo ufw allow from 192.168.1.0/24 to any port 53 proto tcp
sudo ufw allow from 192.168.1.0/24 to any port 53 proto udp
sudo ufw allow from 192.168.1.0/24 to any port 67 proto udp
sudo ufw allow from 192.168.1.0/24 to any port 80 proto tcp
sudo ufw allow from 192.168.1.0/24 to any port 443 proto tcp
sudo ufw enable
```

## Deliverable
- [ ] Pi-hole DHCP server enabled (range: .100-.199)
- [ ] Router DHCP disabled
- [ ] Client devices receiving Pi-hole as DNS via DHCP
- [ ] Pi uses 127.0.0.1 for DNS
- [ ] Firewall configured

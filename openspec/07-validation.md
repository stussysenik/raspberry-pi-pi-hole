# 07 — Validation & Testing

## Goal
Prove Pi-hole is blocking ads and working correctly.

## Step 1: Admin Panel Access

```bash
# From any device on network, open:
# http://192.168.1.250/admin
# Or: http://pihole.local/admin

# Login with password set in step 05
```

Check admin panel shows:
- Total queries > 0
- Queries blocked > 0
- Domains on blocklist > 100,000

## Step 2: DNS Blocking Test

From any client device:
```bash
# Test 1: Blocked domain (should return 0.0.0.0 or Pi-hole IP)
nslookup doubleclick.net
# Expected answer: 0.0.0.0 or 192.168.1.250

# Test 2: Allowed domain (should return real IP)
nslookup google.com
# Expected: real IP address(es)

# Test 3: Known ad-serving domain
dig analytics.google.com
# Expected: 0.0.0.0
```

## Step 3: Browser Ad Test

1. Open browser on any client device
2. Visit: https://canyoublockit.com/
3. Should show most ads blocked
4. Alternative: Visit any ad-heavy site (e.g., cnn.com, forbes.com)

## Step 4: Pi-hole Query Log

```bash
# Watch live queries (on Pi)
pihole -t
# Ctrl+C to exit

# Or via API:
curl -s http://localhost/admin/api.php?summary | python3 -m json.tool
```

## Step 5: Verify All Clients Using Pi-hole

```bash
# On Pi, check active clients
pihole -c

# Or via SQLite:
sudo sqlite3 /etc/pihole/pihole-FTL.db "SELECT ip, name FROM network_addresses WHERE lastQuery > strftime('%s','now') - 3600;"
```

## Step 6: Restart Survival Test

```bash
# Reboot Pi and verify Pi-hole auto-starts
sudo reboot

# After reconnect (~60s):
ssh pi@192.168.1.250
pihole status
# Should show all [✓] green

# Check web admin is accessible
curl -s -o /dev/null -w "%{http_code}" http://localhost/admin
# Expected: 200
```

## Step 7: Performance Baselines

```bash
# DNS response time (should be < 10ms for cached, < 50ms for fresh)
dig google.com | grep "Query time"

# Memory usage (Pi-hole is light)
free -h
# FTL should use ~50-100MB

# CPU usage
top -bn1 | head -5
```

## Step 8: Optional — Additional Blocklists

```bash
# Add popular blocklists:
# OISD full list (comprehensive, well-maintained)
pihole adlist add https://big.oisd.nl/

# Update gravity (blocklist database)
pihole updateGravity
```

## Deliverable
- [ ] Admin panel accessible and showing stats
- [ ] Ad domains resolving to 0.0.0.0
- [ ] Legitimate domains resolving correctly
- [ ] Browser ad blocking works
- [ ] All network clients using Pi-hole DNS
- [ ] Survives reboot
- [ ] Performance within normal range

# Home Router: ASUS ZenWiFi XD6

How to get into the home router and how it is set up. Written 2026-11-18, read straight from the router's
settings. The August diagnosis in `README.md` describes the **old** setup (TP-Link AX10 + Deco M4,
`192.168.1.x`); this ASUS mesh replaced the Decos.

## Quick access

| What | Value |
|---|---|
| Web page | http://192.168.50.1 (HTTPS: https://192.168.50.1:8443) |
| Login name | **`ramarm0825`**, not `admin` |
| Password | the web page password; SSH uses the same one |
| SSH | `ssh ramarm0825@192.168.50.1`, which logs in with the Mac's key and no password |
| Shell | BusyBox; settings live in `nvram` |

## The network

```
Telmex/Infinitum modem (Huawei)  192.168.1.254
        │  WAN: DHCP → router gets 192.168.1.186  (double NAT — harmless, see README.md)
        ▼
ZenWiFi XD6 main unit, 2F   192.168.50.1   MAC 10:7C:61:29:BA:00   ← router, DHCP, logs
        │  wireless backhaul (AiMesh)
        ▼
ZenWiFi XD6 node, 1F        192.168.50.122 MAC 10:7C:61:29:BA:10   (2.4 GHz radio = …BA:11)
```

| Setting | Value |
|---|---|
| Model / firmware | ZenWiFi XD6 (`RT-AX82_XD6`), 3.0.0.4.388_25572 |
| LAN | `192.168.50.0/24`, DHCP `.2`–`.254`, lease 24 h |
| WiFi 2.4 GHz | `Enzo y su Familia`, WPA2-AES, **auto channel** (was 9 on 2026-11-18; it moves) |
| WiFi 5 GHz | `Enzo y su Familia_5G`, **fixed at channel 149, 80 MHz** since 2026-11-19 (was auto: DFS ch 124 at 160 MHz, which the Mac could not see) |
| Smart Connect | off (the two bands are separate networks) |
| Remote web access from the internet | off |
| Auto firmware update | off (it checks, but does not install) |
| Time zone | GMT-6, `pool.ntp.org` |

### Reserved addresses (DHCP)

| Device | MAC | IP |
|---|---|---|
| Pi Zero (Homebridge) | `B8:27:EB:9B:8A:88` | `192.168.50.188` |

To add one: web page → LAN → DHCP Server → Manual Assignment. Or over SSH (the entry format is
`<MAC>IP>>name`, with entries joined back to back):

```bash
nvram set dhcp_staticlist="<B8:27:EB:9B:8A:88>192.168.50.188>>homebridge"
nvram commit; service restart_dnsmasq
```

## SSH

Set up on 2026-11-18 in the web page under **Administration → System → Service**:

- **Enable SSH = LAN only**, port 22. It cannot be reached from the internet.
- Password login is allowed. The Mac's `~/.ssh/id_ed25519.pub` is in **Authorized Keys**, so the Mac logs in
  with no password.
- Gotchas:
  - The login name is `ramarm0825`, not `admin`. Logging in as `admin` fails with "Permission denied", and the
    router's log records it as "Login attempt for nonexistent user".
  - After a few failed logins the router stops answering SSH from that computer for a few minutes
    (brute-force protection). Wait, then try again.
  - Clicking **Apply** on that page restarts the SSH service.
  - Expect a "not using a post-quantum key exchange" warning. It is harmless; the router's SSH server is old.
- Adding another computer: paste its public key into **Authorized Keys** (one key per line), then click Apply.

## Logs

- The router writes its log to `/tmp/syslog.log` and the older half to `syslog.log-1`, and copies both to
  `/jffs/syslog.log*`, so they **survive a reboot**.
- **But they only cover about 17 hours.** The log is capped at 256 KB, and WiFi join/leave messages
  (`wlceventd`) fill it quickly. Anything from the weekend is gone by Monday.
- **It is now also sent to the Pi** (Administration → System → Remote Log Server = `192.168.50.188`, port 514).
  The Pi keeps **30 days** in `/var/log/router/router.log` (`router-syslog.service`; details in
  `~/Development/pizero/TROUBLESHOOTING.md` §13). The catch: while the Pi itself is off the WiFi, the messages
  sent to it are lost, so check the router's own log as well.

```bash
# On the router (only the last ~17 h)
ssh ramarm0825@192.168.50.1 'cat /jffs/syslog.log-1 /jffs/syslog.log'

# The 30-day copy on the Pi
ssh homebridge 'ls /var/log/router/; tail -50 /var/log/router/router.log'

# Did the router reboot? (the log restarts with the date "Dec 31 18:00" until the clock syncs)
ssh ramarm0825@192.168.50.1 'uptime; grep -n "Dec 31 18:00:1" /jffs/syslog.log*'

# Channel changes and 2.4 GHz interference
ssh ramarm0825@192.168.50.1 'grep acsd /jffs/syslog.log*'
```

### Useful commands on the router

```bash
nvram get <key>                 # read one setting, e.g. lan_ipaddr, wl0_ssid, dhcp_staticlist
wl -i eth5 chanspec             # current 2.4 GHz channel  (eth6 = 5 GHz)
wl -i eth5 assoclist            # devices on 2.4 GHz of this unit
cat /var/lib/misc/dnsmasq.leases  # who has which IP
uptime                          # time since the last reboot
```

Change settings over SSH only if you know the key name. `nvram set …; nvram commit` then
`service restart_<thing>`. Anything unclear is safer to change in the web page.

## What the log showed (2026-11-18)

- **The router rebooted at about 22:17.** The log just stops; it does not say why.
- `acsd` reported "tx pkt delay suddenly jump" 8 times in 17 h. That is 2.4 GHz interference.
- Two devices drop and rejoin the WiFi constantly: `7C:F6:66:00:33:0B` (~500 times) and `68:FF:7B:C5:0A:A4`
  (~360 times). Probably smart plugs or bulbs. It is harmless, but it is most of what fills the log.
- The Pi stays on the 1F node (`…BA:11`) and rode out the router reboot.

## Log review 2026-11-21 (Pi copy, Nov 18 22:38 → Nov 21 22:06)

- **The internet link to Telmex never dropped.** There were no WAN events, and the router has run without a
  reboot since Nov 18 22:19.
- **5 GHz has stayed on channel 149** since the fix. Now 8 devices are on 5 GHz and 15 on 2.4 GHz (before the fix
  it was 3 and 23).
- **2.4 GHz is still noisy.** There were 18 "tx pkt delay suddenly jump" events in 3 days, and auto channel moved
  2.4 GHz from 1 back to 9.
- **The worst device is the `HS100` smart plug** (TP-Link, `68:ff:7b:c5:0a:a4`, .121). It dropped and rejoined
  816 times in 3 days, about every 5 minutes, with weak signal (around -78 dBm). It is the previously unidentified
  noisy device. Fix: move it or the mesh unit closer, or leave it unplugged if it isn't used. The other
  noisy device, `7C:F6:66:00:33:0B`, did not appear again.
- Phones and watches drop a few dozen times a day; that is normal for phones going to sleep.
- **Pi:** no reboots since Nov 17. It dropped off the WiFi 3 times, and each time came back in under 2 minutes on
  its own:
  - Nov 19 07:24, the planned 5 GHz change;
  - Nov 20 14:47, recovered by net-watchdog plus wifi-kick;
  - Nov 21 12:52, a short drop.
- The 10–57 minute gaps in the Pi's copy of the log were quiet periods, not outages: the Pi's journal shows no
  disconnect at those times.

## Pending, by choice

- ~~Move 5 GHz off channel 124/160~~ **Done 2026-11-19 07:30.** Root cause of "internet slow / hanging":
  auto channel had put 5 GHz on radar (DFS) channel 124 at 160 MHz. The Mac could not see `_5G` at all, so it
  and 23 other devices crowded onto 2.4 GHz. Set over SSH with
  `nvram set wl1_chanspec=149/80 wl1_bw=3 wl1_bw_160=0 wl1_acs_dfs=0; nvram commit; service restart_wireless`
  (before: `wl1_chanspec=0 wl1_bw=0 wl1_bw_160=1 wl1_acs_dfs=1`). WiFi was out ~22 s; the 1F node and the Pi
  reconnected on their own, and 2.4 GHz picked ch 1 on restart. The Mac had to join `_5G` from the WiFi menu
  (`networksetup` gave error -3900). Result for the Mac on 5 GHz, 864 Mbps:
  router 98–142 → **3.7 ms**, Google 75 → **13 ms**, no loss.
  **If it gets slow again:** check the Mac is on `_5G`: `system_profiler SPAirPortDataType | grep Channel`
  should say 5GHz.
- **Fix the 2.4 GHz channel to 1, 6 or 11** (at 20 MHz). Auto channel keeps moving, and that is what drops the
  Pi and smart-home devices. The decision was to leave it on auto until it causes another failure (see
  `~/Development/pizero/TROUBLESHOOTING.md`).
- Never pin the Pi to one mesh unit (BSSID). On 2026-11-15 that left it stranded; see TROUBLESHOOTING.md §12.

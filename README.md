# inetmonit

A small Bash watchdog that reboots a Linux machine when it loses Internet connectivity.

Run it from cron on a headless box (Raspberry Pi, mini PC, remote server, homelab VM). Every run pings a few hosts. If none of them answers several runs in a row, the machine reboots. If rebooting doesn't bring the connection back, it stops after a few tries instead of rebooting forever.

## How it works

1. Each run pings every host in `HOSTS`. If **any** host answers, the box is online and the failure counters reset.
2. If no host answers, a failure is counted.
3. After `FAIL_THRESHOLD` failed runs in a row (3 by default), the machine reboots.
4. After `MAX_REBOOTS` reboots in a row without the connection coming back (3 by default), it stops rebooting and waits quietly. When the connection returns, everything resets.

Step 4 matters. If your ISP is down for six hours, a naive script reboots the box every few minutes for six hours. inetmonit reboots three times, then waits.

The counters live in `/var/lib/inetmonit`, so they survive reboots.

## Install

```bash
git clone https://github.com/proars/inetmonit.git
sudo install -m 755 inetmonit/inetmonit.sh /usr/local/bin/inetmonit.sh
```

Add it to **root's** crontab (it needs root to reboot):

```bash
sudo crontab -e
```

```text
# check every 5 minutes
*/5 * * * * /usr/local/bin/inetmonit.sh
```

With the defaults, a reboot happens after about 15 minutes without Internet (3 failed checks, 5 minutes apart).

## Settings

The defaults work for most setups. To change them, create `/etc/default/inetmonit` and set only what you need:

```bash
# /etc/default/inetmonit
HOSTS="1.1.1.1 8.8.8.8 192.168.1.1"
FAIL_THRESHOLD=4
MAX_REBOOTS=2
```

| Setting | Default | What it does |
|---|---|---|
| `HOSTS` | `1.1.1.1 8.8.8.8 9.9.9.9` | Hosts to ping. Online if any one answers |
| `PING_COUNT` | `2` | Pings sent to each host |
| `PING_TIMEOUT` | `3` | Seconds to wait for a reply |
| `FAIL_THRESHOLD` | `3` | Failed runs in a row before a reboot |
| `MAX_REBOOTS` | `3` | Reboots in a row before giving up. `0` = no limit |
| `LOG_FILE` | `/var/log/inetmonit.log` | Log file |
| `STATE_DIR` | `/var/lib/inetmonit` | Where the counters are kept |
| `LOG_OK` | `0` | `1` also logs every successful check |
| `DRY_RUN` | `0` | `1` logs the reboot instead of doing it |
| `REBOOT_CMD` | `/sbin/shutdown -r now` | Command used to reboot |

Use IP addresses in `HOSTS` rather than hostnames. If DNS is broken, a hostname check fails even when the link is fine.

Adding your router's IP to `HOSTS` is usually a bad idea: the router answers even when the ISP is down, so the box never reboots. Only add it if a dead local link is the problem you're trying to fix.

## Test it safely

Dry run with a host that never answers (`192.0.2.1` is a reserved test address):

```bash
for i in 1 2 3; do
  sudo HOSTS=192.0.2.1 PING_TIMEOUT=1 DRY_RUN=1 /usr/local/bin/inetmonit.sh
done
tail /var/log/inetmonit.log
```

You should see three `FAIL` lines and one `DRY RUN: would reboot now`. Reset the counters afterwards:

```bash
sudo rm -f /var/lib/inetmonit/failures /var/lib/inetmonit/reboots /var/lib/inetmonit/gave_up
```

## Log

Only failures, reboots and recoveries are logged, so the file stays small:

```text
2026-11-26 03:10:01 FAIL: no reply from 1.1.1.1 8.8.8.8 9.9.9.9 (failure 1/3)
2026-11-26 03:15:01 FAIL: no reply from 1.1.1.1 8.8.8.8 9.9.9.9 (failure 2/3)
2026-11-26 03:20:01 FAIL: no reply from 1.1.1.1 8.8.8.8 9.9.9.9 (failure 3/3)
2026-11-26 03:20:01 REBOOT: rebooting now (reboot 1/3)
2026-11-26 03:26:01 OK: connection is back (after 1 reboot(s))
```

If you want a rotation anyway, create `/etc/logrotate.d/inetmonit`:

```text
/var/log/inetmonit.log {
    monthly
    rotate 6
    compress
    missingok
    notifempty
}
```

## Requirements

- Linux with Bash, `ping` and cron (Debian, Ubuntu, Raspberry Pi OS, and most others)
- root, for the reboot
- `flock` (part of util-linux) is used to stop overlapping runs if it's available

## License

MIT, see [LICENSE](LICENSE).

## Star history

If inetmonit saved you a trip to a remote box, a star helps other people find it.

[![Star History Chart](https://api.star-history.com/svg?repos=proars/inetmonit&type=Date)](https://star-history.com/#proars/inetmonit&Date)

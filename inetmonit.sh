#!/usr/bin/env bash
#
# inetmonit.sh - reboot a Linux box when it loses Internet connectivity.
#
# Run it from root's cron (e.g. every 5 minutes). Each run pings a list of
# hosts. If none of them answers, a failure is counted. After FAIL_THRESHOLD
# failed runs in a row the machine reboots. After MAX_REBOOTS reboots in a row
# without the connection coming back, it stops rebooting and only logs, so a
# long ISP outage doesn't turn into an endless reboot loop.
#
# https://github.com/proars/inetmonit
# License: MIT

set -u

# ---- Settings ---------------------------------------------------------------
# Every setting can be overridden in /etc/default/inetmonit or via environment.

HOSTS="${HOSTS:-1.1.1.1 8.8.8.8 9.9.9.9}"  # online if ANY of these answers
PING_COUNT="${PING_COUNT:-2}"              # pings per host
PING_TIMEOUT="${PING_TIMEOUT:-3}"          # seconds to wait for each reply
FAIL_THRESHOLD="${FAIL_THRESHOLD:-3}"      # failed runs in a row before reboot
MAX_REBOOTS="${MAX_REBOOTS:-3}"            # reboots in a row before giving up (0 = no limit)
LOG_FILE="${LOG_FILE:-/var/log/inetmonit.log}"
STATE_DIR="${STATE_DIR:-/var/lib/inetmonit}"
LOG_OK="${LOG_OK:-0}"                      # 1 = also log every successful check
DRY_RUN="${DRY_RUN:-0}"                    # 1 = log the reboot but don't do it
REBOOT_CMD="${REBOOT_CMD:-/sbin/shutdown -r now}"

CONFIG_FILE="${CONFIG_FILE:-/etc/default/inetmonit}"
# shellcheck source=/dev/null
[ -r "$CONFIG_FILE" ] && . "$CONFIG_FILE"

# ---- Helpers ----------------------------------------------------------------

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >>"$LOG_FILE"
}

read_counter() {
    local value
    value=$(cat "$STATE_DIR/$1" 2>/dev/null)
    case "$value" in
        ''|*[!0-9]*) echo 0 ;;
        *) echo "$value" ;;
    esac
}

write_counter() {
    echo "$2" >"$STATE_DIR/$1"
}

is_online() {
    local host
    for host in $HOSTS; do
        if ping -c "$PING_COUNT" -W "$PING_TIMEOUT" "$host" >/dev/null 2>&1; then
            return 0
        fi
    done
    return 1
}

# ---- Main -------------------------------------------------------------------

if [ "$DRY_RUN" != "1" ] && [ "$(id -u)" -ne 0 ]; then
    echo "inetmonit: must run as root (or set DRY_RUN=1 to test)" >&2
    exit 1
fi

mkdir -p "$STATE_DIR" || exit 1

# Don't let two runs overlap if the network is slow and cron fires again.
exec 9>"$STATE_DIR/lock"
if command -v flock >/dev/null 2>&1; then
    flock -n 9 || exit 0
fi

failures=$(read_counter failures)
reboots=$(read_counter reboots)

if is_online; then
    if [ "$failures" -gt 0 ] || [ "$reboots" -gt 0 ]; then
        log "OK: connection is back (after $reboots reboot(s))"
    elif [ "$LOG_OK" = "1" ]; then
        log "OK"
    fi
    write_counter failures 0
    write_counter reboots 0
    rm -f "$STATE_DIR/gave_up"
    exit 0
fi

failures=$((failures + 1))
write_counter failures "$failures"

# Already gave up during this outage: stay quiet until the connection returns.
if [ -e "$STATE_DIR/gave_up" ]; then
    exit 0
fi

log "FAIL: no reply from $HOSTS (failure $failures/$FAIL_THRESHOLD)"

if [ "$failures" -lt "$FAIL_THRESHOLD" ]; then
    exit 0
fi

if [ "$MAX_REBOOTS" -gt 0 ] && [ "$reboots" -ge "$MAX_REBOOTS" ]; then
    log "GIVE UP: already rebooted $reboots time(s) in a row, not rebooting again until the connection returns"
    touch "$STATE_DIR/gave_up"
    exit 0
fi

reboots=$((reboots + 1))
write_counter reboots "$reboots"
write_counter failures 0

if [ "$DRY_RUN" = "1" ]; then
    log "DRY RUN: would reboot now (reboot $reboots/$MAX_REBOOTS)"
    exit 0
fi

log "REBOOT: rebooting now (reboot $reboots/$MAX_REBOOTS)"
sync
$REBOOT_CMD

# inetmonit

A simple Linux shell script to monitor Internet connectivity and automatically reboot the system if PING checks fail — ideal for headless servers or remote boxes.

---

## ⚙️ Features

*   **Ping-based connectivity checks**  
    Sends ICMP pings to a configurable target (default: `8.8.8.8`).
*   **Automatic reboot**  
    If pings fail after a configurable number of attempts, the script reboots the machine.
*   **Logging support**  
    Appends timestamped logs to `/var/log/inetmonit.log`.

---

## 🛠️ Installation & Configuration

**Download the script**

**(Optional) Configure variables**  
Open the script and adjust defaults as needed:

*   `TARGET="8.8.8.8"` — host to ping
*   `RETRIES=3` — number of ping failures before reboot
*   `LOGFILE="/var/log/inetmonit.log"` — path to log file

**Set up cron**  
Edit the crontab:

`crontab -e`

Add a line to check every 5 minutes:

`*/5 * * * * /path_to/inetmonit.sh`

Or for every 30 minutes:

`*/30 * * * * /path_to/inetmonit.sh`

**Configure log rotation**  
Prevent logs from growing indefinitely. Create, for example, `/etc/logrotate.d/inetmonit`:

---

## 🧪 Usage

Run manually to test configuration:

```
sudo /full/path/inetmonit.sh
```

Then check:

```
tail -n 20 /var/log/inetmonit.log
```

---

## ✅ Requirements

*   Linux (tested on Debian/Ubuntu, should work on any POSIX system)
*   `ping` command available
*   Cron service enabled
*   (Optional) `logrotate` for managing logs

---

## 🫂 Contributing

Contributions welcome! Feel free to open issues or submit pull requests to improve.

---

## 📄 License

This project is available under the [MIT License](LICENSE).

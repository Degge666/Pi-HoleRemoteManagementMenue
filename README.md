# Pi-Hole Remote Management Menu V0.2 (α) 🛠️

A clean, interactive Bash menu script to comfortably manage your **remote Pi-Hole** installation over SSH — from one place, without constantly typing commands.

Perfect for people who run Pi-Hole on a Raspberry Pi (or similar) and want fast access from their daily driver (macOS, Linux, Windows/WSL).

## License

This project is licensed under the **MIT License** – see the [LICENSE](LICENSE) file for details.

## Main Features

- 📊 **Beautiful live header dashboard**  
  - Shows: connection status, remote IP, CPU temperature, Pi-Hole enabled/disabled

- ⚡ **SSH ControlMaster / multiplexing**  
  - Only one password / key prompt → all following commands are instant

- 🚦 **Quick Pi-Hole controls**  
  - Enable / Disable / Timed disable  
  - Reload DNS  
  - Set or change admin password  
  - Open web interface in default browser

- 🛠️ **One-click full update**  
  - `apt update && apt full-upgrade && pihole -up` in one go

- 🎥 **Streaming & gaming domain fixes** (Domain Shield submenu)  
  - Quick toggle for **Spotify ads**  
  - Block / Allow **any custom domain** on the fly

- 🖥️ **System monitoring & maintenance**  
  - Launch `padd.sh` (beautiful dashboard)  
  - Launch `htop`  
  - Reboot / Shutdown remote Pi  
  - Open full interactive remote shell

- 🔧 **Smart first-run setup**  
  - Hostname + username only asked once → saved inside script

- 🖥️ **Cross-platform starter files** (auto-created)  
  - Windows → `start_pi_control.bat` (uses Git Bash)  
  - macOS → `pi-control.sh` (double-click friendly)

- 🍎 **macOS bonus**:
  - closes terminal window gracefully on exit

## Prerequisites

**Local machine**
- Bash (macOS, Linux, Git Bash, WSL, …)
- `ssh` client installed
- Write permission in script directory (to save config & create starter)

**Remote Raspberry Pi / server**
- SSH server running
- User with `sudo` rights (for pihole & apt commands)
- `vcgencmd` available (temperature reading – usually pre-installed on Raspberry Pi OS)
- Optional but recommended: `padd.sh` in home directory (for option 1)

## Installation & Quick Start

1. Download or clone the script

2. Make it executable
   ```bash
   chmod +x pi-control.sh
3. Run the script:
   ```bash
   ./pi-control.sh
   
→ First run: enter hostname (e.g. raspberrypi.local) and username
→ Script creates starter files and saves config inside itself

## Security Notes for GitHub / Sharing
Before you commit or share the script:
- Make sure these two lines are empty:r share the script:
   ```bash
   PI_NAME_AND_SUFFIX=""
   PI_USER=""
The script automatically fills and persists them when you run it — do not commit personal values!
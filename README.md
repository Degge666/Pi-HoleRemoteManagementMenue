# Pi-Hole Remote Management Tool 🛠️

A lightweight, interactive Bash script to manage your Pi-Hole instance remotely via SSH. It provides a clean dashboard view and quick access to essential maintenance tasks.

## Features
- 📊 **Live Status Dashboard:** Real-time view of Pi-Hole status, IP address, and CPU temperature.
- ⚡ **SSH Master Sessions:** Uses SSH Multiplexing for lightning-fast command execution after the initial login.
- 🚫 **AdBlock Control:** Toggle blocking ON/OFF or set a timed disable (e.g., for 300 seconds).
- 🧹 **DNS Cache Flush:** One-click local DNS cache clearing (supports macOS, Linux, and Windows/WSL).
- 🔄 **Integrated Updates:** Run system updates and Pi-Hole updates simultaneously.
- 📺 **Streaming Fixes:** Quick-access patterns for managing YouTube and Spotify ad-blocking.
- 🍏 **macOS Optimized:** Includes AppleScript support to gracefully close the terminal window on exit.

## Prerequisites
- **Local:** Bash environment (Linux, macOS, or WSL on Windows).
- **Remote:** A running Pi-Hole instance with SSH access enabled.
- **Dependencies:** `ssh`, `vcgencmd` (for temperature), `padd.sh` (optional, for status monitor).

## Installation & Usage
1. Clone this repository or download the script.
2. Make it executable:
   ```bash
   chmod +x pi-control.sh
3. Run the script:
   ```bash
   ./pi-control.sh

## Configuration
On the first run, the script will prompt you for your Pi's Hostname/IP and Username. These values are stored locally within the script using a self-updating mechanism, so you won't have to enter them again.

Note for GitHub Contributors: Please ensure your PI_NAME_AND_SUFFIX and PI_USER variables are empty before committing changes to avoid leaking personal data.
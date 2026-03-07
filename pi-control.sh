#!/bin/bash

# Tool Name and Version
# --- Fixed Config ---
version_string="V0.2 (α)"
tool_name="Pi-Hole Remote Management Menu"
default_sleep=4

# --- Dynamic Config ---
PI_NAME_AND_SUFFIX=""
PI_USER=""

# --- Environment Variables ---
SCRIPT_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
DIR_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OS_TYPE=""
SOCKET="$HOME/.ssh/pi_master_socket"; mkdir -p "$HOME/.ssh"

# --- Colors ---
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'
PURPLE='\033[0;35m'; CYAN='\033[0;36m'; GRAY='\033[90m'; NC='\033[0m'
# ----------------------

# --- 1. System Detection & Starter Creation ---

# 1. Select System
#if [[ "$OSTYPE" == "darwin"* ]]; then OS_TYPE="mac"
#elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" || "$OSTYPE" == "win32" ]]; then OS_TYPE="windows"
#else OS_TYPE="linux"; fi

detect_os() {
    case "$OSTYPE" in
        darwin*)  OS_TYPE="macOS" ;;
        linux*)   OS_TYPE="Linux" ;;
        msys*|cygwin*) OS_TYPE="Windows" ;;
        *)        OS_TYPE="Unknown" ;;
    esac
}

create_starters() {
    # Path logic for cross-platform convenience
    if [ "$OS_TYPE" == "Windows" ]; then
        if [ ! -f "$DIR_PATH/start_pi_control.bat" ]; then
            GIT_PATH="C:\Program Files\Git\bin\sh.exe"
            if [ ! -f "$GIT_PATH" ]; then
                echo -e "${YELLOW}>> Git Bash not found at default path.${NC}"
                read -p "Please enter full path to sh.exe: " GIT_PATH
            fi
            echo "@echo off" > "$DIR_PATH/start_pi_control.bat"
            echo "start \"\" \"$GIT_PATH\" --login -i -c \"$SCRIPT_PATH\"" >> "$DIR_PATH/start_pi_control.bat"
            echo -e "${GREEN}>> Windows Starter (.bat) created.${NC}"
        fi
    elif [ "$OS_TYPE" == "macOS" ]; then
        if [ ! -f "$DIR_PATH/pi-control.command" ]; then
            cp "$SCRIPT_PATH" "$DIR_PATH/pi-control.command"
            chmod +x "$DIR_PATH/pi-control.command"
            echo -e "${GREEN}>> macOS Starter (.command) created.${NC}"
        fi
    fi
}

smart_read() { printf "${YELLOW}>> %s [%s]: ${NC}" "$1" "$2"; read UI; eval "$3=\"${UI:-$2}\""; }

persist_config() {
    # Create a temporary file for cross-platform sed compatibility
    sed "s|^PI_NAME_AND_SUFFIX=.*|PI_NAME_AND_SUFFIX=\"$1\"|" "$SCRIPT_PATH" > "$SCRIPT_PATH.tmp" && mv "$SCRIPT_PATH.tmp" "$SCRIPT_PATH"
    sed "s|^PI_USER=.*|PI_USER=\"$2\"|" "$SCRIPT_PATH" > "$SCRIPT_PATH.tmp" && mv "$SCRIPT_PATH.tmp" "$SCRIPT_PATH"
    chmod +x "$SCRIPT_PATH"
}

# --- 2. Remote Functions ---

check_pihole() {
    # Ask the friend (Pi) if he knows the pihole command
    ssh -S "$SOCKET" "$NEW_U@$FULL_HOST" "command -v pihole >/dev/null 2>&1"
    return $?
}

install_pihole() {
    echo -e "${CYAN}>> Summoning the Pi-hole Installer...${NC}"
    ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "curl -sSL https://install.pi-hole.net | bash"
    echo -e "${GREEN}>> Ritual finished. Returning to menu...${NC}"
    sleep "$default_sleep"
}

show_header() {
    clear
    local CURRENT_LOGIN="$NEW_U@$FULL_HOST"

    # Check if we have an active master session
    if ssh -S "$SOCKET" -O check "$NEW_U@$FULL_HOST" 2>/dev/null; then
        SESSION_STATUS="${GREEN}Connected${NC}"
        # Fetch stats from the target
        PI_IP=$(ssh -S "$SOCKET" "$NEW_U@$FULL_HOST" "hostname -I | awk '{print \$1}'" 2>/dev/null)
        PI_TEMP=$(ssh -S "$SOCKET" "$NEW_U@$FULL_HOST" "vcgencmd measure_temp | cut -d '=' -f2" 2>/dev/null)
        STATUS_RAW=$(ssh -S "$SOCKET" "$NEW_U@$FULL_HOST" "pihole status" 2>/dev/null)

        if [[ "$STATUS_RAW" == *"enabled"* ]]; then
            PH_STATUS="${GREEN}ACTIVE${NC}"
        else
            PH_STATUS="${RED}DISABLED${NC}"
        fi
    else
        SESSION_STATUS="${RED}Disconnected${NC}"
        PI_IP="---.---.---.---"
        PI_TEMP="--'C"
        PH_STATUS="${YELLOW}UNKNOWN${NC}"
    fi

    echo -e "${CYAN}================================================${NC}"
    echo -e "${CYAN}     ${tool_name} ${version_string}${NC}"
    echo -e "${CYAN}------------------------------------------------${NC}"
    echo -e " Local System:    ${YELLOW}$OS_TYPE${NC}"
    echo -e " Remote Login:    ${YELLOW}$CURRENT_LOGIN${NC}"
    echo -e " SSH-Session:     $SESSION_STATUS | IP: ${CYAN}$PI_IP${NC}"
    echo -e " Pi-Hardware:     Temp: ${YELLOW}$PI_TEMP${NC}"
    echo -e " Pi-Hole Service: $PH_STATUS"
    echo -e "${CYAN}================================================${NC}"
}

# --- 3. Initialization ---

detect_os
create_starters

# Clean up dead socket from previous crashes
ssh -S "$SOCKET" -O exit /dev/null 2>/dev/null

# Host and User setup
show_header
smart_read "Host (Name.Suffix)" "$PI_NAME_AND_SUFFIX" "FULL_HOST"
smart_read "Username" "$PI_USER" "NEW_U"

## Save host and user
#persist_config "$FULL_HOST" "$NEW_U"

# Establish Master Connection
echo -e "\n${BLUE}>> Traveling to $NEW_U@$FULL_HOST...${NC}"
ssh -M -f -N -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o ControlPath="$SOCKET" "$NEW_U@$FULL_HOST"

if [ $? -eq 0 ]; then
    # Save ONLY if connection was successful to avoid bricking config
    persist_config "$FULL_HOST" "$NEW_U"
else
    echo -e "${RED}!! Journey failed (Login failed) !!${NC}"
    sleep 2
    exit 1
fi

persist_config "$FULL_HOST" "$NEW_U"

# --- 4. Main Menu Loop ---

while true; do
    # Check if Pi-hole is available on the remote host
    if check_pihole; then
        PI_INSTALL_OPT="${GRAY}20) Install Pi-hole (Already installed)${NC}"
        CAN_INSTALL=false
    else
        PI_INSTALL_OPT="${GREEN}20) Install Pi-hole (Summon now!)${NC}"
        CAN_INSTALL=true
    fi

    show_header
    echo -e " ${GREEN}1)${NC}  PADD Status Monitor      ${RED}10) Pi REBOOT${NC}"
    echo -e " ${GREEN}2)${NC}  HTOP Load Monitor        ${RED}11) Pi SHUTDOWN${NC}"
    echo -e " ${GREEN}3)${NC}  Clear Local DNS Cache    ${GREEN}12)${NC} Open Terminal"
    echo -e " ${GREEN}4)${NC}  Open Web Dashboard       ${GREEN}13)${NC} ${YELLOW}Block/Allow Domain Fixes${NC}"
    echo -e " ${GREEN}5)${NC}  Reload DNS (SUDO)"
    echo -e " ${GREEN}6)${NC}  AdBlock ON/OFF/TIMED"
    echo -e " ${GREEN}8)${NC}  ${YELLOW}FULL UPDATE (Pi)${NC}"
    echo -e " ${GREEN}9)${NC}  Set Admin Password"
    echo -e " $PI_INSTALL_OPT"
    echo -e " ${GREEN}q)${NC}  Quit Adventure"
    echo -e "${CYAN}================================================${NC}"
    read -p "Your Command: " CHOICE

    case $CHOICE in
        1) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "./padd.sh" ;;
        2) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "htop" ;;
        3)
            echo -e "${BLUE}>> Flushing local DNS...${NC}"
            if [ "$OS_TYPE" == "macOS" ]; then sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder
            elif [ "$OS_TYPE" == "Windows" ]; then ipconfig /flushdns
            else [ -x "$(command -v resolvectl)" ] && sudo resolvectl flush-caches || echo "Manual flush needed"; fi
            sleep "$default_sleep" ;;
        4)
            URL="http://$FULL_HOST/admin/login"
            if [ "$OS_TYPE" == "macOS" ]; then open "$URL"
            elif [ "$OS_TYPE" == "Windows" ]; then start "$URL"
            else xdg-open "$URL" 2>/dev/null || echo "Visit: $URL"; fi ;;
        5) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole reloaddns"; sleep "$default_sleep" ;;
        6)
            read -p "Action (Empty=ON, 0=OFF, Secs=Timed): " V
            if [ -z "$V" ]; then ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole enable"
            elif [ "$V" == "0" ]; then ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole disable"
            else ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole disable ${V}s"; fi; sleep "$default_sleep" ;;
        8)
            echo -e "${YELLOW}>> Starting Remote Update Quest on $FULL_HOST...${NC}"

            # Remote Pi Updates: OS and Pi-hole
            ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo apt update && sudo apt full-upgrade -y && sudo pihole -up"

            echo -e "${GREEN}>> Remote System and Pi-Hole are now up to date!${NC}"
            sleep "$default_sleep" ;;
        9) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole -a -p" ;;
        10) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo reboot" ;;
        11) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo shutdown -h now"; break ;;
        12) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "bash --login" ;;
        13)
            echo -e "${YELLOW}>> Streaming & Domain Shield...${NC}"
            echo -e " ${CYAN}1)${NC} Spotify Ads"
            echo -e " ${CYAN}2)${NC} Custom Domain"
            read -p "Your Choice: " SC

            case $SC in
                1)
                    DOM="ads-ak-spotify-com.akamaized.net"
                    echo -e "Action for Spotify: ${GREEN}e) Enable (Allow)${NC} | ${RED}d) Disable (Block)${NC}"
                    read -p ">> " ACT
                    if [ "$ACT" == "e" ]; then
                        ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole denylist -d $DOM"
                        echo -e "${GREEN}>> Spotify Ads ALLOWED.${NC}"
                    elif [ "$ACT" == "d" ]; then
                        ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole denylist $DOM"
                        echo -e "${RED}>> Spotify Ads BLOCKED.${NC}"
                    fi
                    ;;
                2)
                    read -p "Enter Domain: " DOM
                    if [ -n "$DOM" ]; then
                        echo -e "Action for $DOM: ${GREEN}e) Enable (Allow)${NC} | ${RED}d) Disable (Block)${NC}"
                        read -p ">> " ACT
                        if [ "$ACT" == "e" ]; then
                            ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole denylist -d $DOM"
                            echo -e "${GREEN}>> $DOM ALLOWED.${NC}"
                        elif [ "$ACT" == "d" ]; then
                            ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole denylist $DOM"
                            echo -e "${RED}>> $DOM BLOCKED.${NC}"
                        fi
                    fi
                    ;;
            esac
            sleep "$default_sleep" ;;
        20)
            if [ "$CAN_INSTALL" = true ]; then install_pihole; else echo -e "${RED}>> Pi-hole is already here!${NC}"; sleep 1; fi ;;
        q) break ;;
    esac
done

# --- Exit Section ---
echo -e "\n${BLUE}>> Closing SSH-Master-Session...${NC}"
ssh -S "$SOCKET" -O exit "$NEW_U@$FULL_HOST" 2>/dev/null
echo -e "${GREEN}>> Safe travels!${NC}"
[ "$OS_TYPE" == "macOS" ] && osascript -e 'tell application "Terminal" to close first window' & >/dev/null 2>&1
exit 0
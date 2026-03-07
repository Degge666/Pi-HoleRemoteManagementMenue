#!/bin/bash
# Tool Name and Version
# --- Fixed Config ---
version_string="0.1 (α)"
tool_name="Pi-Hole Remote Management Menu"
default_sleep=2  
# --- Dynamic Config ---
PI_NAME_AND_SUFFIX=""
PI_USER=""
# ----------------------


# 1. Select System
if [[ "$OSTYPE" == "darwin"* ]]; then OS_TYPE="mac"
elif [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" || "$OSTYPE" == "win32" ]]; then OS_TYPE="windows"
else OS_TYPE="linux"; fi

SOCKET="$HOME/.ssh/pi_master_socket"; mkdir -p "$HOME/.ssh"
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; BLUE='\033[0;34m'
PURPLE='\033[0;35m'; CYAN='\033[0;36m'; NC='\033[0m'

# 2. Function Definition

smart_read() { printf "${YELLOW}>> %s [%s]: ${NC}" "$1" "$2"; read UI; eval "$3=\"${UI:-$2}\""; }

persist_config() {
    [ "$OS_TYPE" == "mac" ] && SED_OP="-i ''" || SED_OP="-i"
    sed $SED_OP "s/^PI_NAME_AND_SUFFIX=.*/PI_NAME_AND_SUFFIX=\"$1\"/" "$0"
    sed $SED_OP "s/^PI_USER=.*/PI_USER=\"$2\"/" "$0"
}

show_header() {
    clear
    # Dynamic Logic
    local CURRENT_LOGIN="---@---"
    if [[ -n "$NEW_U" && -n "$FULL_HOST" ]]; then
        CURRENT_LOGIN="$NEW_U@$FULL_HOST"
    elif [[ -n "$FULL_HOST" ]]; then
        CURRENT_LOGIN="???@$FULL_HOST"
    fi

    # SSH-Master-Connection test
    if [[ -n "$NEW_U" && -n "$FULL_HOST" ]] && ssh -S "$SOCKET" -O check "$NEW_U@$FULL_HOST" 2>/dev/null; then
        SESSION_STATUS="${GREEN}Connected${NC}"
        HOST_STATUS="${GREEN}ONLINE${NC}"
        STATUS_RAW=$(ssh -S "$SOCKET" "$NEW_U@$FULL_HOST" "pihole status" 2>/dev/null)
        PI_IP=$(ssh -S "$SOCKET" "$NEW_U@$FULL_HOST" "hostname -I | awk '{print \$1}'" 2>/dev/null)
        PI_TEMP=$(ssh -S "$SOCKET" "$NEW_U@$FULL_HOST" "vcgencmd measure_temp | cut -d '=' -f2" 2>/dev/null)

        if [[ "$STATUS_RAW" == *"enabled"* ]]; then
            PH_STATUS="${GREEN}AKTIV${NC}"
        else
            PH_STATUS="${RED}DEAKTIVIERT${NC}"
        fi
    else
        SESSION_STATUS="${RED}Disconnected${NC}"
        HOST_STATUS="${RED}OFFLINE / NOT AVAILABLE${NC}"
        PI_IP="---.---.---.---"
        PI_TEMP="--'C"
        PH_STATUS="${YELLOW}UNKNOWN (disconnected)${NC}"
    fi

echo -e "${CYAN}================================================${NC}"
    echo -e "${CYAN}     ${tool_name} V${version_string}${NC}"
    echo -e "${CYAN}------------------------------------------------${NC}"
    echo -e " Local System:    ${YELLOW}$OS_TYPE${NC}"
    echo -e " Remote Login:    ${YELLOW}$CURRENT_LOGIN${NC}"
    echo -e " SSH-Session:     $SESSION_STATUS | IP: ${CYAN}$PI_IP${NC}"
    echo -e " Pi-Hardware:     $HOST_STATUS | Temp: ${YELLOW}$PI_TEMP${NC}"
    echo -e " Pi-Hole Service: $PH_STATUS"
    echo -e "${CYAN}================================================${NC}"
}

# 3. Startup

# cut old connection
ssh -S "$SOCKET" -O exit /dev/null 2>/dev/null

# Host and User?
show_header
smart_read "Host (Name.Suffix)" "$PI_NAME_AND_SUFFIX" "FULL_HOST"

show_header
smart_read "Username" "$PI_USER" "NEW_U"

# Connect
show_header
echo -e "\n${BLUE}>> Connect to $NEW_U@$FULL_HOST...${NC}"
ssh -M -f -N -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o ControlPath="$SOCKET" "$NEW_U@$FULL_HOST"

if [ $? -ne 0 ]; then
    echo -e "${RED}!! LOGIN FEHLGESCHLAGEN !!${NC}"
    exit
fi

# Save Host and User to Script
#persist_config "$FULL_HOST" "$NEW_U"
##########################
# Final Header before connecting
#show_header
#echo -e "\n${BLUE}>> Verbinde zu $NEW_U@$FULL_HOST...${NC}"
#ssh -M -f -N -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o ControlPath="$SOCKET" "$NEW_U@$FULL_HOST"
#
#if [ $? -ne 0 ]; then
#    echo -e "${RED}!! LOGIN FAILED !!${NC}"
#    exit
#fi
#persist_config "$NEW_N" "$NEW_S" "$NEW_U"
persist_config "$FULL_HOST" "$NEW_U"
###########################

# 4. HAUPTMENÜ
while true; do
    show_header
    echo -e " ${GREEN}1)${NC}  PADD Status Monitor      ${RED}10) Pi REBOOT${NC}"
    echo -e " ${GREEN}2)${NC}  HTOP load Monitor        ${RED}11) Pi SWITCH OFF${NC}"
    echo -e " ${GREEN}3)${NC}  ${CYAN}Clear DNS-Cache     ${NC}     ${GREEN}12)${NC} Terminal"
    echo -e " ${GREEN}4)${NC}  Web-Dashboard            ${GREEN}13)${NC} ${YELLOW}Streaming Fixes${NC}"
    echo -e " ${GREEN}5)${NC}  ${PURPLE}Reload DNS (SUDO)${NC}        ${GREEN}q)${NC} Quit"
    echo -e " ${GREEN}6)${NC}  AdBlock ON/OFF/TIMED OFF"
    echo -e " ${GREEN}8)${NC}  ${YELLOW}FULL UPDATE (Local+Pi)${NC}"
    echo -e " ${GREEN}9)${NC}  Set Password"
    echo -e "${CYAN}================================================${NC}"
    read -p "Choice [1-13 + q]: " CHOICE

    case $CHOICE in
    1) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "./padd.sh" ;;
    2) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "htop" ;;
    3)
       case "$OS_TYPE" in
       "mac") sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder ;;
       "windows") ipconfig /flushdns ;;
       "linux") [ -x "$(command -v resolvectl)" ] && sudo resolvectl flush-caches || echo "DNS-Flush nötig" ;;
       esac
       echo -e "${GREEN}>> Local DNS-Cache cleared.${NC}"; sleep "$default_sleep" ;;
    4)
       case "$OS_TYPE" in
       "mac") open "http://$FULL_HOST/admin/login" ;;
       "windows") start "http://$FULL_HOST/admin/login" ;;
       "linux") xdg-open "http://$FULL_HOST/admin/login" 2>/dev/null || echo "URL: http://$FULL_HOST/admin/login" ;;
       esac ;;
    5) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole reloaddns"; sleep "$default_sleep" ;;
    6)
       echo -e "${CYAN}----------------------------------------${NC}"
       echo -e " ${GREEN}Enter = ON${NC} | ${RED}0 = OFF${NC} | ${YELLOW}Seconds = OFF${NC}"
       read -p "Eingabe: " V
       if [ -z "$V" ]; then
          ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole enable"
       elif [ "$V" == "0" ]; then
          ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole disable"
       else
          ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole disable ${V}s"
       fi
       sleep default_sleep ;;
    8)
       echo -e "${YELLOW}>> Started Updates...${NC}"
       [ "$OS_TYPE" == "mac" ] && brew update && brew upgrade
       ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo apt update && sudo apt full-upgrade -y && sudo pihole -up"
       echo -e "${GREEN}>> Update finished.${NC}"; sleep default_sleep ;;
    9) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole -a -p" ;;
    10) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo reboot" ;;
    11) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo shutdown -h now"; break ;;
    12) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "bash --login" ;;
    13)
        echo -e "${YELLOW}----------------------------------------${NC}"
        echo -e " ${RED}1) Spotify BLOCK${NC} | ${RED}2) YouTube BLOCK${NC}"
        echo -e " 3) MANUELL BLOCK  | ${GREEN}4) RADIKAL ALLOW${NC}"
        read -p "Wahl: " STREAM_C
        YT_LIST="s.youtube.com ads.youtube.com youtube.com video-stats.l.google.com youtube-ui.l.google.com"
        SPOT_LIST="ads-ak-spotify-com.akamaized.net"
        case $STREAM_C in
        1) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole denylist $SPOT_LIST" ;;
        2) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole denylist s.youtube.com ads.youtube.com" ;;
        3) read -p "Domain: " CD; [ ! -z "$CD" ] && ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole denylist $CD" ;;
        4) ssh -S "$SOCKET" -t "$NEW_U@$FULL_HOST" "sudo pihole denylist -d $YT_LIST $SPOT_LIST; sudo pihole allowlist $YT_LIST; sudo pihole reloaddns" ;;
        esac ;;
    q) break ;;
    esac
done

# Exit section
echo -e "\n${BLUE}>> Closing SSH-Master-Session...${NC}"
ssh -S "$SOCKET" -O exit "$NEW_U@$FULL_HOST" 2>/dev/null

echo -e "${GREEN}>> Returning to Host-System. See you!${NC}"

if [ "$OS_TYPE" == "mac" ]; then
    # Mac: Queue closing Terminal window.
    osascript -e 'tell application "Terminal" to close first window' & >/dev/null 2>&1
else
    # Linux/Windows: Nothing required
    :
fi

sleep "$default_sleep"
exit

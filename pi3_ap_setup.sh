#!/bin/bash

# Exit immediately if a command exits with a non-zero status
set -e

# Ensure the script is run as root
if [ "$EUID" -ne 0 ]; then
  echo "Please run this script as root."
  echo "Usage: sudo $0 <SSID> <PASSWORD>"
  exit 1
fi

# Check that exactly two parameters are provided
if [ "$#" -ne 2 ]; then
    echo "Error: Missing parameters."
    echo "Usage: sudo $0 <SSID> <PASSWORD>"
    echo "Example: sudo $0 YAPBox_Network SuperSecretPassword"
    exit 1
fi

SSID="$1"
PASSWORD="$2"

# Validate password length (WPA2 strictly requires 8-63 characters)
if [ "${#PASSWORD}" -lt 8 ]; then
    echo "Error: WPA2 password must be at least 8 characters long."
    exit 1
fi

# --- Configuration ---
IFACE="wlan0"
CON_NAME="Hotspot"
# ---------------------

echo "Starting Raspberry Pi 3 Access Point setup using NetworkManager..."

# 1. Clean up any existing connection with the same name to prevent duplicates
echo "Cleaning up any old '$CON_NAME' configurations..."
nmcli connection delete "$CON_NAME" 2>/dev/null || true

# 2. Create the base Wi-Fi connection profile
echo "Creating new Hotspot profile for '$SSID'..."
nmcli connection add type wifi ifname "$IFACE" con-name "$CON_NAME" autoconnect yes ssid "$SSID"

# 3. Configure as an Access Point and share the internet connection (NAT + DHCP)
echo "Configuring AP mode and shared internet routing..."
nmcli connection modify "$CON_NAME" 802-11-wireless.mode ap 802-11-wireless.band bg ipv4.method shared

# 4. Set Wi-Fi security to standard WPA2-PSK
echo "Setting up WPA2 Wi-Fi security..."
nmcli connection modify "$CON_NAME" wifi-sec.key-mgmt wpa-psk wifi-sec.psk "$PASSWORD"

# 5. Apply Raspberry Pi 3 specific hardware fixes
echo "Applying Pi 3 compatibility fixes..."
nmcli connection modify "$CON_NAME" wifi-sec.pmf 1 802-11-wireless.channel 6

# 6. Bring the hotspot up
echo "Starting the Access Point..."
nmcli connection up "$CON_NAME"

echo ""
echo "Success! The hotspot '$SSID' should now be broadcasting."
echo "Any devices that connect will automatically be routed through your Pi's internet connection."
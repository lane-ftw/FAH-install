#!/bin/bash

# Check if sudo is installed
if command -v sudo &> /dev/null; then
    SUDO="sudo"
else
    SUDO=""
fi

# Detect CPU architecture
ARCH=$(uname -m)
case "$ARCH" in
    x86_64|amd64)
        FAH_ARCH="debian-stable-64bit"
        ;;
    aarch64|arm64)
        FAH_ARCH="debian-stable-arm64"
        ;;
    *)
        echo "Error: This script only supports x86_64 and arm64 (detected: $ARCH)."
        exit 1
        ;;
esac

# Update and upgrade system
echo "Updating package lists..."
$SUDO apt update

read -p "Upgrade installed packages? (apt upgrade) (y/N): " upgrade_sys

upgrade_sys="${upgrade_sys:-n}"

if [[ "${upgrade_sys,,}" == "y" ]]; then
    echo "Upgrading installed packages..."
    $SUDO apt upgrade -y
fi

# Download and install Folding@home client
echo "Downloading Folding@home client for $ARCH..."
wget -O latest.deb "https://download.foldingathome.org/releases/public/fah-client/${FAH_ARCH}/release/latest.deb"
# Extract version from the .deb metadata
pkg_version=$(dpkg-deb -f ./latest.deb Version)
echo "Installing Folding@home client ($pkg_version)..."
$SUDO apt install -y ./latest.deb

# Prompt user to get their Folding@home token
echo "Get your Folding@home token here (leave blank to fold anonymously):"
echo "https://app.foldingathome.org"

# Prompt for user inputs (token and machine name)
read -p "Enter your Folding@home account token (optional): " account_token
read -p "Enter your machine's name (optional, defaults to hostname): " machine_name

# Build config.xml
echo "Configuring Folding@home client..."
config_lines=""
[ -n "$account_token" ] && config_lines+="  <account-token v=\"$account_token\"/>"$'\n'
[ -n "$machine_name" ] && config_lines+="  <machine-name v=\"$machine_name\"/>"$'\n'

$SUDO bash -c "cat > /etc/fah-client/config.xml <<EOF
<config>
${config_lines}</config>
EOF"

# Restart Folding@home client
echo "Restarting Folding@home client..."
$SUDO systemctl restart fah-client

# Check if the service is enabled
if $SUDO systemctl is-enabled --quiet fah-client; then
    echo "Folding@home client service is enabled to start on boot."
else
    echo "WARNING: Folding@home client service is NOT enabled to start on boot."
    echo "You can enable it manually with: $SUDO systemctl enable fah-client"
fi

read -p "Do you want to clean up downloaded installation files? (Y/n): " remove_files
remove_files="${remove_files:-y}"  # Default to "y" if empty

if [[ "${remove_files,,}" == "y" ]]; then
    rm -f latest.deb
    echo "Cleaned up installation files."
else
    echo "Keeping installation files."
fi

echo "Folding@home ($pkg_version) setup is complete!"
echo "https://app.foldingathome.org"

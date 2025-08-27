#!/usr/bin/env bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

if [[ $EUID -eq 0 ]]; then
  echo "This script should not be executed as root! Exiting..."
  exit 1
fi

if [[ ! "$(grep -i nixos </etc/os-release)" ]]; then
  echo "This installation script only works on NixOS! Download an iso at https://nixos.org/download/"
  echo "Keep in mind that this script is not intended for use while in the live environment."
  exit 1
fi

if [ -f "$HOME/NixOS/flake.nix" ]; then
  flake=$HOME/NixOS
elif [ -f "/etc/nixos/flake.nix" ]; then
  flake=/etc/nixos
else
  echo "Error: flake not found. ensure flake.nix exists in either $HOME/NixOS or /etc/nixos"
  exit 1
fi
echo -e "${GREEN}Rebuilding from $flake${NC}"
currentUser=$(logname)

# replace username variable in flake.nix with $USER
sudo sed -i -e "s/username = \".*\"/username = \"$currentUser\"/" "$flake/flake.nix"

generate_nixos_hw_config() {
  local host="$1"
  local target="$flake/hosts/$host/hardware-configuration.nix"
  sudo mkdir -p "$(dirname "$target")"
  sudo nixos-generate-config --show-hardware-config > "$target"
  sudo git -C "$flake" add "hosts/$host/hardware-configuration.nix"
  echo -e "${GREEN}Generated hardware config for host '$host' at $target${NC}"
}


generate_nixos_hw_config "NixOS"
generate_nixos_hw_config "$HOSTNAME"

# nh os switch "$flake"
sudo nixos-rebuild switch --flake "$flake"
# rm "$flake"/hosts/Default/hardware-configuration.nix &>/dev/null
# git restore --staged "$flake"/hosts/Default/hardware-configuration.nix &>/dev/null

echo
read -rsn1 -p"$(echo -e "${GREEN}Press any key to continue${NC}")"

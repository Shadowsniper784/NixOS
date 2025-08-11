#!/usr/bin/env bash

set -e

# Get the directory of this script
SCRIPT_DIR=$( cd -- "$( dirname -- "${BASH_SOURCE[0]}" )" &> /dev/null && pwd )

# Build the ISO
nix build "$SCRIPT_DIR/..#nixosConfigurations.iso.config.system.build.isoImage"

# Run the ISO in QEMU
qemu-system-x86_64 \
  -m 4G \
  -vga virtio \
  -display gtk,gl=on \
  -cdrom result/iso/*.iso


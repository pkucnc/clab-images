#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="archlinux-server-pku-${build_version}.qcow2"
DISK_SIZE="10G"
PACKAGES=(qemu-guest-agent)
SERVICES=(qemu-guest-agent.service)

function pre() {
  echo "Preparing to build ${IMAGE_NAME} with disk size ${DISK_SIZE}"
}

function inchroot() {
  echo "Setting up the image environment for ${IMAGE_NAME}..."
  
  # Install required tools for handling RPM packages
  pacman -S --noconfirm --needed rpmextract wget curl
  
  # Get the latest clab-guest-tools version from rpm repository
  echo "Fetching latest clab-guest-tools version..."
  latest_rpm=$(curl -s "https://git.pku.edu.cn/api/packages/lcpu/rpm/el9/repodata/primary.xml.gz" | \
    gunzip | grep -o 'package/clab-guest-tools/[^"]*\.rpm' | \
    sort -V | tail -1)
  
  if [ -z "$latest_rpm" ]; then
    echo "Failed to get latest clab-guest-tools version, falling back to known version"
    latest_rpm="package/clab-guest-tools/0.0.20250930-1.el9/noarch/clab-guest-tools-0.0.20250930-1.el9.noarch.rpm"
  fi
  
  rpm_url="https://git.pku.edu.cn/api/packages/lcpu/rpm/el9/${latest_rpm}"
  echo "Downloading clab-guest-tools from: ${rpm_url}"
  
  # Download and extract clab-guest-tools RPM
  cd /tmp
  wget -O clab-guest-tools.rpm "${rpm_url}" || {
    echo "Failed to download clab-guest-tools RPM"
    exit 1
  }
  
  # Extract RPM directly to root filesystem
  cd /
  rpmextract.sh /tmp/clab-guest-tools.rpm
  
  # Clean up
  rm -f /tmp/clab-guest-tools.rpm
  
  echo "clab-guest-tools installation completed"
}

function post() {
  # compress the image, which is qcow2 format
  qemu-img convert -f qcow2 -O qcow2 -o compression_type=zstd -m 8 "${1}" "${2}"
  rm "${1}"
}

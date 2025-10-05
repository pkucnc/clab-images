#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="ubuntu20.04-server-pku-${build_version}.qcow2"
DISK_SIZE="10G"
PACKAGES=(qemu-guest-agent build-essential)
SERVICES=(qemu-guest-agent.service)

function pre() {
  echo "Preparing to build ${IMAGE_NAME} with disk size ${DISK_SIZE}"
}

function inchroot() {
  echo "Setting up the image environment for ${IMAGE_NAME}..."
  distribution=$(cat /etc/os-release | grep UBUNTU_CODENAME | cut -d = -f 2)
  sudo curl https://git.pku.edu.cn/api/packages/lcpu/debian/repository.key -o /etc/apt/keyrings/lcpu.asc
  echo "deb [signed-by=/etc/apt/keyrings/lcpu.asc] https://git.pku.edu.cn/api/packages/lcpu/debian $distribution main" | sudo tee -a /etc/apt/sources.list.d/lcpu.list
  sudo apt install -y clab-guest-agent
}

function post() {
  # compress the image, which is qcow2 format
  qemu-img convert -f qcow2 -O qcow2 -o compression_type=zstd -m 8 "${1}" "${2}"
  rm "${1}"
}
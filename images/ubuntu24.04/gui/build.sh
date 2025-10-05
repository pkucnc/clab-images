#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="ubuntu24.04-server-pku-${build_version}.qcow2"
BASE_IMAGE=$(ls -t ${ORIG_PWD}/output/ubuntu24.04-server-pku-*.qcow2 | head -n 1)
DISK_SIZE="15G"
PACKAGES=(qemu-guest-agent ubuntu-desktop)
SERVICES=(qemu-guest-agent.service)

function pre() {
  echo "Preparing to build ${IMAGE_NAME} with disk size ${DISK_SIZE}"
}

function inchroot() {
  echo "Setting up the image environment for ${IMAGE_NAME}..."
  distribution=$(cat /etc/os-release | grep UBUNTU_CODENAME | cut -d = -f 2)
  curl https://git.pku.edu.cn/api/packages/pkuhpc/debian/repository.key -o /etc/apt/keyrings/shadowdesk.asc
  echo "deb [signed-by=/etc/apt/keyrings/shadowdesk.asc] https://git.pku.edu.cn/api/packages/pkuhpc/debian $distribution main" | sudo tee -a /etc/apt/sources.list.d/shadowdesk.list
  apt update
  apt install -y shadowdesk
  # change desktop mode to wayland in /etc/gdm3/custom.conf
  # replace #WaylandEnable=false with WaylandEnable=false
  sed -i 's/#WaylandEnable=false/WaylandEnable=false/' /etc/gdm3/custom.conf
}

function post() {
  # compress the image, which is qcow2 format
  qemu-img convert -f qcow2 -O qcow2 -o compression_type=zstd -m 8 "${1}" "${2}"
  rm "${1}"
}
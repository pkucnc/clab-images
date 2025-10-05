#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="ubuntu22.04-server-pku-${build_version}.qcow2"
DISK_SIZE="10G"
PACKAGES=(qemu-guest-agent)
SERVICES=(qemu-guest-agent.service)

function pre() {
  echo "Preparing to build ${IMAGE_NAME} with disk size ${DISK_SIZE}"
}

function inchroot() {
  echo "Setting up the image environment for ${IMAGE_NAME}..."
}

function post() {
  # compress the image, which is qcow2 format
  qemu-img convert -f qcow2 -O qcow2 -o compression_type=zstd -m 8 "${1}" "${2}"
  rm "${1}"
}
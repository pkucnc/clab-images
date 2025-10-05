#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="ics-server-${build_version}.qcow2"
BASE_IMAGE=$(ls -t ${ORIG_PWD}/output/ubuntu24.04-server-pku-*.qcow2 | head -n 1)
DISK_SIZE="10G"
PACKAGES=(build-essential ics-deps earlyoom)
SERVICES=(unattended-upgrades.service earlyoom.service)

function pre() {
  # 不能为空
  echo "Preparing to build ${IMAGE_NAME} with disk size ${DISK_SIZE}"
}

function inchroot() {
  # 不能为空
  echo "In chroot"
}

function post() {
  # Convert raw image to qcow2 format
  qemu-img convert -f qcow2 -O qcow2 -o compression_type=zstd -m 8 "${1}" "${2}"
  rm "${1}"
}

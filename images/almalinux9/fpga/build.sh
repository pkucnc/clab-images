#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="almalinux9.6-fpga-${build_version}.qcow2"
BASE_IMAGE=$(ls -t ${ORIG_PWD}/output/almalinux9.6-gui-*.qcow2 | head -n 1)
DISK_SIZE="15G"
PACKAGES=(tftp-server)
SERVICES=(tftp.service)

function pre() {
  # 不能为空
  echo "Preparing to build ${IMAGE_NAME} with disk size ${DISK_SIZE}"
}

function inchroot() {
  echo "in chroot"
}


function post() {
  # Convert raw image to qcow2 format
  qemu-img convert -f qcow2 -O qcow2 -o compression_type=zstd -m 8 -c "${1}" "${2}"
  rm "${1}"
}

#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="rockylinux10.0-pku-${build_version}.qcow2"
DISK_SIZE="15G"
PACKAGES=(wget curl)
SERVICES=()

function pre() {
  echo "Preparing to build ${IMAGE_NAME} with disk size ${DISK_SIZE}"
}

function inchroot() {
  dnf update -y
  dnf -y install epel-release
  sed -e 's|^metalink=|#metalink=|g' \
      -e 's|^#baseurl=https\?://download.fedoraproject.org/pub/epel/|baseurl=https://mirrors.pku.edu.cn/epel/|g' \
      -e 's|^#baseurl=https\?://download.example/pub/epel/|baseurl=https://mirrors.pku.edu.cn/epel/|g' \
      -i.bak \
      /etc/yum.repos.d/epel.repo
  dnf -y config-manager --set-enabled powertools
  dnf -y group install "Development Tools"
  wget -O /etc/yum.repos.d/lcpu.repo https://git.pku.edu.cn/api/packages/lcpu/rpm/el$(rpm -E %{rhel}).repo
  dnf install -y clab-guest-tools
  sed -i 's/^SELINUX=enforcing/SELINUX=disabled/' /etc/selinux/config
  mkdir -p /etc/default/grub.d
  cat > /etc/default/grub.d/cloud.cfg << EOF
  GRUB_CMDLINE_LINUX_DEFAULT="${GRUB_CMDLINE_LINUX_DEFAULT} console=ttyS0 earlyprintk=ttyS0"
EOF
}

function post() {
  # Convert raw image to qcow2 format
  qemu-img convert -f qcow2 -O qcow2 -o compression_type=zstd -m 8 "${1}" "${2}"
  rm "${1}"
}
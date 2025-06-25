#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="almalinux8.10-eda-${build_version}.qcow2"
BASE_IMAGE=$(ls -t ${ORIG_PWD}/output/almalinux8.10-pku-*.qcow2 | head -n 1)
DISK_SIZE="150G"
PACKAGES=(redhat-lsb-core libXScrnSaver libnsl libpng12 boost-locale tmux libgfortran ksh java-21-openjdk mesa-libGLU tcsh motif xterm glibc.i686)
SERVICES=(lmg.service)

function pre() {
  cp -a ${ORIG_PWD}/assets/eda/opt "${MOUNT}"/
}

function inchroot() {
  chmod 644 /opt/eda/Synopsys/scl/2021.03/admin/license/Synopsys.dat
  echo "* hard nofile 4096" >> /etc/security/limits.conf
  echo "* soft nofile 4096" >> /etc/security/limits.conf
  dnf -y install epel-release
  sed -e 's|^metalink=|#metalink=|g' \
      -e 's|^#baseurl=https\?://download.fedoraproject.org/pub/epel/|baseurl=https://mirrors.lcpu.dev/epel/|g' \
      -e 's|^#baseurl=https\?://download.example/pub/epel/|baseurl=https://mirrors.lcpu.dev/epel/|g' \
      -i.bak \
      /etc/yum.repos.d/epel.repo
  dnf -y config-manager --set-enabled powertools
  dnf -y group install "Development Tools" "Server with GUI"
  sed -i 's/^SELINUX=.*/SELINUX=disabled/' /etc/selinux/config
  rm /etc/yum.repos.d/{rpmfusion-free-updates-testing.repo,rpmfusion-nonfree-updates.repo,rpmfusion-nonfree-updates-testing.repo,rpmfusion-free-updates.repo}
  wget -O /etc/yum.repos.d/shadowdesk.repo https://git.pku.edu.cn/api/packages/pkuhpc/rpm/el$(rpm -E %{rhel}).repo
  wget -O /etc/yum.repos.d/lcpu.repo https://git.pku.edu.cn/api/packages/lcpu/rpm/el$(rpm -E %{rhel}).repo
  dnf install -y shadowdesk clab-guest-tools
}


function post() {
  # Convert raw image to qcow2 format
  qemu-img convert -c -f qcow2 -O qcow2 "${1}" "${2}"
  rm "${1}"
}

#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="almalinux8.10-gui-${build_version}.qcow2"
BASE_IMAGE=$(ls -t ${ORIG_PWD}/output/almalinux8.10-pku-*.qcow2 | head -n 1)
DISK_SIZE="30G"
PACKAGES=(redhat-lsb-core libXScrnSaver libnsl libpng12 boost-locale tmux libgfortran ksh java-21-openjdk mesa-libGLU tcsh motif xterm glibc.i686)
SERVICES=()

function pre() {
  
}

function inchroot() {
  dnf -y group install "Server with GUI"
  rm /etc/yum.repos.d/{rpmfusion-free-updates-testing.repo,rpmfusion-nonfree-updates.repo,rpmfusion-nonfree-updates-testing.repo,rpmfusion-free-updates.repo}
  wget -O /etc/yum.repos.d/shadowdesk.repo https://git.pku.edu.cn/api/packages/pkuhpc/rpm/el$(rpm -E %{rhel}).repo
  dnf install -y shadowdesk
}


function post() {
  # Convert raw image to qcow2 format
  qemu-img convert -c -f qcow2 -O qcow2 "${1}" "${2}"
  rm "${1}"
}

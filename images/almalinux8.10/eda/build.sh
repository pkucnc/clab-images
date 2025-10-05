#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="almalinux8.10-eda-${build_version}.qcow2"
BASE_IMAGE=$(ls -t ${ORIG_PWD}/output/almalinux8.10-gui-*.qcow2 | head -n 1)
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
}


function post() {
  # Convert raw image to qcow2 format
  qemu-img convert -m 8 -f qcow2 -O qcow2 "${1}" "${2}"
  rm "${1}"
}

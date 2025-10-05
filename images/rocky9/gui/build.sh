#!/bin/bash
# shellcheck disable=SC2034,SC2154

# Image configuration
IMAGE_NAME="rockylinux9.6-gui-${build_version}.qcow2"
BASE_IMAGE=$(ls -t ${ORIG_PWD}/output/rockylinux9.6-pku-*.qcow2 | head -n 1)
DISK_SIZE="15G"
PACKAGES=(libXScrnSaver libnsl libpng12 boost-locale tmux libgfortran ksh java-21-openjdk mesa-libGLU tcsh motif xterm glibc.i686 dbus-x11 texinfo glib2-devel ncurses ncurses-devel)
SERVICES=()

function pre() {
  # 不能为空
  echo "Preparing to build ${IMAGE_NAME} with disk size ${DISK_SIZE}"
}

function inchroot() {
  dnf -y group install "Server with GUI"
  wget -O /etc/yum.repos.d/shadowdesk.repo https://git.pku.edu.cn/api/packages/pkuhpc/rpm/el$(rpm -E %{rhel}).repo
  rm -rf /etc/yum.repos.d/{rpmfusion-free-updates-testing.repo,rpmfusion-nonfree-updates.repo,rpmfusion-nonfree-updates-testing.repo,rpmfusion-free-updates.repo}
  dnf install -y shadowdesk
  sed -i 's/^SELINUX=enforcing/SELINUX=disabled/' /etc/selinux/config
  ln -s /usr/lib64/libX11.so.6 /usr/lib64/libX11.so
}


function post() {
  # Convert raw image to qcow2 format
  qemu-img convert -f qcow2 -O qcow2 -o compression_type=zstd -m 8 -c "${1}" "${2}"
  rm "${1}"
}

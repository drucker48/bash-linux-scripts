#!/bin/bash

kernel_upgrade() {
    wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.14.21/amd64/linux-headers-5.14.21-051421-generic_5.14.21-051421.202111210831_amd64.deb -P /tmp/
    wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.14.21/amd64/linux-headers-5.14.21-051421_5.14.21-051421.202111210831_all.deb -P /tmp/
    wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.14.21/amd64/linux-image-unsigned-5.14.21-051421-generic_5.14.21-051421.202111210831_amd64.deb -P /tmp/
    wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.14.21/amd64/linux-modules-5.14.21-051421-generic_5.14.21-051421.202111210831_amd64.deb -P /tmp/
    dpkg -i /tmp/*.deb
}

nvidia510() {
    apt install nvidia-driver-510 -y
}

bluez() {
    add-apt-repository ppa:bluetooth/bluez -y
    apt-get update
    apt-get install bluez -y
}

killerwifi() {
    mkdir /tmp/linux-firmware
    mkdir /tmp/backport-iwlwifi
    apt-get install -y git
    apt-get install -y build-essential
    git clone git://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git /tmp/linux-firmware
    cp /tmp/linux-firmware/iwlwifi-* /lib/firmware/
    git clone https://git.kernel.org/pub/scm/linux/kernel/git/iwlwifi/backport-iwlwifi.git /tmp/backport-iwlwifi 
    make /tmp/backport-iwlwifi/defconfigs/iwlwifi-public
    cd /tmp/backport-iwlwifi/    
    make -j4
    make install
    update-initramfs -u
}

main() {
    kernel_upgrade
    nvidia510
    bluez
    killerwifi
}

cleanup() {
    apt-get dist-upgrade
    apt-get --purge autoremove
    reboot
}

main

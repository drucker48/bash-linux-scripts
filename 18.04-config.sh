#!/bin/bash
#Author: D Rucker
# Description: Configure Ubuntu 18.04 laptops after ISO install. 

purge_packages() {
	if dpkg -s old-package-name > /dev/null 2>&1 ; then
		echo "Uninstalling Old Packages."
		sudo dpkg -r old-package-name > /dev/null 2>&1
	else
		echo "Bootstrap package not installed"
	fi
}

check_hardware_version() {
	HARDWARE_VERSION=$(sudo cat /proc/cpuinfo |grep "model name" |awk 'FNR <= 1' | cut -d : -f 2)
	if [ "$HARDWARE_VERSION" == " 11th Gen Intel(R) Core(TM) i7-11800H @ 2.30GHz" ]; then
		echo "Detected Intel new generation hardware will perform kernel upgrades."
	        return 0	
	else
		echo "Hardware compatibility check done"
		return 1
	fi
}

clientctl_requirements() {
	if ping -q -c 1 -W 1 8.8.8.8 >/dev/null; then
		echo "Internet is available"
		wget -q -O - https://res-083.company.tech/company-repo.pubkey | sudo apt-key add -
		echo deb [arch=amd64] https://eng:ao0Aeheum1phasiep3eibooR0@res-083.company.tech/apt-bionic bionic main | sudo tee -a /etc/apt/sources.list.d/aurora.list
		sudo apt install ca-certificates && sudo update-ca-certificates && sudo apt update && sudo apt install aurora-linux-bootstrap && sudo apt install python3-pexpect
	else
		echo "Machine doesn't have internet available"
		exit
	fi
}

kernel_upgrade() {
	wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.11/amd64/linux-headers-5.11.0-051100_5.11.0-051100.202102142330_all.deb -P /tmp/
    	wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.11/amd64/linux-headers-5.11.0-051100-generic_5.11.0-051100.202102142330_amd64.deb -P /tmp/
    	wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.11/amd64/linux-image-unsigned-5.11.0-051100-generic_5.11.0-051100.202102142330_amd64.deb -P /tmp/
    	wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.11/amd64/linux-modules-5.11.0-051100-generic_5.11.0-051100.202102142330_amd64.deb -P /tmp/
    	dpkg -i /tmp/*.deb
}

get_wifi_drivers() {
	    mkdir /opt/linux-firmware
	    mkdir /opt/backport-iwlwifi
	    apt-get install -y git
	    apt-get install -y build-essential
	    git clone git://git.kernel.org/pub/scm/linux/kernel/git/firmware/linux-firmware.git /opt/linux-firmware
	    cp /opt/linux-firmware/iwlwifi-* /lib/firmware/
	    git clone https://git.kernel.org/pub/scm/linux/kernel/git/iwlwifi/backport-iwlwifi.git /opt/backport-iwlwifi
}

post_reboot_tags() {
	touch /opt/.post_reboot.txt
}

check_kernel_version() {
        KERNEL_VERSION=$(uname -r |cut -c1-3)
        if [ "$KERNEL_VERSION" == "5.4" ]; then
                echo "Kernel will upgrade now"
		kernel_upgrade
		get_wifi_drivers
		post_reboot_tags
		sudo reboot
        else
                echo "Latest kernel is already installed"
        fi
}


cleanup() {
	rm -r /opt/linux-firmware /opt/backport-iwlwifi
	rm /opt/.post_reboot.txt
}

killerwifi() {
    make /opt/backport-iwlwifi/defconfigs/iwlwifi-public
    cd /opt/backport-iwlwifi/
    make -j4
    make install
    update-initramfs -u
    cleanup
}

install_drivers() {
        KERNEL_VERSION=$(uname -r |cut -c1-6)
        if [ "$KERNEL_VERSION" == "5.11.0" ]; then
                echo "Will Install drivers"
		killerwifi
		sudo reboot
        else
                echo "Will install drivers"
		get_wifi_drivers
                killerwifi

        fi
}


main() {
	POST_REBOOT_FILE="/opt/.post_reboot.txt"
	if [ -f "$POST_REBOOT_FILE" ] ; then
		install_drivers
	else
		purge_packages
		clientctl_requirements
		check_kernel_version
	fi 
}

main

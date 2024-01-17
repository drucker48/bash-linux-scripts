#!/bin/bash

scriptcreate() {

echo "#!/bin/bash


get_bread_type() {
#marcos function
     if dmidecode | grep -q "7590"; then
	echo deb [arch=amd64,arm64] https://eng:ao0Aeheum1phasiep3eipooS0@res-083.aurora.tech/apt-bionic bionic main > /etc/apt/sources.list.d/aurora.list
     else
        echo deb [arch=amd64] https://eng:ao0Aeheum1phasiep3eipooS0@res-083.aurora.tech/apt-bionic bionic main > /etc/apt/sources.list.d/aurora.list
     fi
}

make_sandwich() {
     apt-get purge linux-image-5.4* -y
     dpkg -r aurora-linux-bootstrap

     wget -q -O - https://res-083.aurora.tech/aurora-repo.pubkey | sudo apt-key add -

     #echo deb [arch=amd64] https://eng:ao0Aeheum1phasiep3eipooS0@res-083.aurora.tech/apt-bionic bionic main > /etc/apt/sources.list.d/aurora.list

     apt install ca-certificates && update-ca-certificates
     apt update && apt install aurora-linux-bootstrap

     clientctl --bootstrap

}

main() {
     get_bread_type
     make_sandwich
}

main" > /opt/postinstall.sh

}

xpskernel() {
     wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.11/amd64/linux-headers-5.11.0-051100_5.11.0-051100.202102142330_all.deb -P /tmp/
     wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.11/amd64/linux-headers-5.11.0-051100-generic_5.11.0-051100.202102142330_amd64.deb -P /tmp/
     wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.11/amd64/linux-image-unsigned-5.11.0-051100-generic_5.11.0-051100.202102142330_amd64.deb -P /tmp/
     wget -c https://kernel.ubuntu.com/~kernel-ppa/mainline/v5.11/amd64/linux-modules-5.11.0-051100-generic_5.11.0-051100.202102142330_amd64.deb -P /tmp/

     dpkg -i /tmp/*.deb

}

main() {
     scriptcreate
     xpskernel
     get_bread_type
}
main
reboot

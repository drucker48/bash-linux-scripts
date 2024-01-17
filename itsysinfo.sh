#!/bin/bash

# Author: D Rucker
# Created 06/24/22
# Last modified Date: 06/30/22 by D Rucker
# Description: This script will return the following set of system information:

exec > >(tee -ia it_sysreport.txt)

# -Hostname information:
echo -e "\e[31;43m***** HOSTNAME INFORMATION *****\e[0m"
hostnamectl
echo ""
# -File system disk space usage:
echo -e "\e[31;43m***** FILE SYSTEM DISK SPACE USAGE > 90% *****\e[0m"
df -H | grep -vE '^Filesystem|tmpfs|cdrom' | awk '{print $5,$1}' | while read output
do
        usep=$(echo $output | awk '{print $1}' | cut -d'%' -f1  )
        partition=$(echo $output | awk '{print $2}' )
        
	if [ $usep -ge 90 ]
	then
        echo "Running out of space \"$partition ($usep%)\" on $(hostname) as of $(date)"
	else
	echo $partition usage on $(hostname) has not exceeded 90% capacity threshold!	
    fi
done
# -Free and used memory in the system:
echo -e "\e[31;43m ***** FREE AND USED MEMORY *****\e[0m"
free
echo ""
# -System uptime and load:
echo -e "\e[31;43m***** SYSTEM UPTIME AND LOAD *****\e[0m"
uptime
echo ""
# -Logged-in users:
echo -e "\e[31;43m***** CURRENTLY LOGGED-IN USERS *****\e[0m"
who
echo ""
# -Top 5 processes as far as memory usage is concerned
echo -e "\e[31;43m***** TOP 5 MEMORY-CONSUMING PROCESSES *****\e[0m"
ps -eo %mem,%cpu,comm --sort=-%mem | head -n 6
echo ""
# Show connected devices 
echo -e "\e[31;43m***** CONNECTED DEVICES *****\e[0m"
lsusb
echo ""
# Network status 
echo -e "\e[31;43m***** NETWORK STATUS *****\e[0m"
echo installing net-tools . . .
apt install net-tools
echo
echo
ifconfig
echo""
echo Display network statistics . . .
netstat -r
echo""
echo Display kernel Address Resolution . . .
arp -e
echo""
echo 
echo Display NetworkManager configs . . .
netconf=$(</etc/NetworkManager/NetworkManager.conf)
echo "$netconf"
echo
echo
echo Running Ping test . . . 
ping -c 10 8.8.8.8
echo""
echo -e "\e[31;43m***** Graphics Drivers *****\e[0m"
nvidia-smi
echo""
echo -e "\e[31;43m***** Storage Devices *****\e[0m"
fdisk -l
echo""
echo -e "\e[31;43m***** Check Chef Enrollment *****\e[0m"
echo Locating Chef dir . . .
find /opt/chef -mtime -1 -type f -print &> /dev/null

if [ $? -eq 0 ]
        then
        echo Chef appears to be installed. Attempting run . . .
	chef-client
	echo Chef run succesful!
	else
	echo Chef run failed. Try reinstalling? 
fi
echo
echo
echo System report completed. Please share output file with IT.
echo -e "\e[1;32mDone.\e[0m"

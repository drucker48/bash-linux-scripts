#!/bin/bash

# Author: D Rucker
# Created: 06/24/22
# Description: This script will back up specified directories from a local machine to a remote host
# Modified: 07/01/22 by D Rucker

clear
echo "Would you like to tranfer a directory or a single file? (d/f)?"
read ynu
echo
	if [ $ynu == d ]
	then
	echo 	
	# Confirm which dir/file should be backed up
	echo "What directory would you like to backup? (i.e /etc)" 
	read -p "backup:" backup_file
	echo
	echo
	echo "Confirming the backup file/dir is: "$backup_file
	echo
	# Create backup of specified directories
	echo "Creating backup of $backup_file..."
	tar cvf /tmp/backup1.tar $backup_file
	echo
	# Compress the backup file
	echo "Compressing backup file for $backup_file"
	gzip /tmp/backup1.tar
	# Confirm backup and iniate archive to vDesk
	find /tmp/backup1.tar.gz -mtime -1 -type f -print &> /dev/null
		if [ $? -eq 0 ]
		then
		echo Backup file was created and compressed!
		echo
		echo
		echo Initiating archive of backup to remote machine. . .
		echo
		echo
		echo
		echo "What is the login username for your vDesk?" 
		read -p "vDesk username:" user_vdesk
		echo
		echo
		echo "Confirming vDesk username is:" $user_vdesk
		echo
		echo
		echo
		echo
		echo "Initiating backup of $backup_file to $user_vdesk's vdesk"
		scp -i ~/.ssh/id_ed25519 /tmp/backup1.tar.gz $user_vdesk@$user_vdesk.vdesk.cloud.company.domain:/home/$user_vdesk
		echo
		echo
		echo "Backup completed! Connecting to vDesk to confirm backup in $user_vdesk home directory (Filename: backup1.tar.gz)" . . .
		echo
		echo
		ssh -i ~/.ssh/id_ed25519 $user_vdesk@$user_vdesk.vdesk.cloud.company.domain
		else
		echo Backup failed
		fi
	elif [ $ynu == f ]
	then
	echo Initiating transfer of files. . .
	echo 
	echo "What is the name of the file you would like to transfer?"
	read -p "transfer:" transfer_file 
	echo
	echo
	find /home -name $transfer_file -mtime -1 -type f -print &> /dev/null 
	if [ $? -eq 0 ]
	then
	echo $transfer_file was located. Initiating transfer to vDesk . . . .
	echo 
	echo 
	echo "What is the login username for your vDesk?" 
	read -p "vDesk username:" user_vdesk
	echo
	echo 
	echo Confirming vDesk username is $user_vdesk
	echo
	echo 
	echo "Initiating backup of $transfer_file to $user_vdesk's vdesk"
	scp -i ~/.ssh/id_ed25519 $transfer_file $user_vdesk@$user_vdesk.vdesk.cloud.company.domain:/home/$user_vdesk
	echo
	echo
	echo "Backup completed! Connecting to vDesk to confirm backup in $user_vdesk home directory (Filename: backup1.tar.gz)" . . .
	echo
	echo
	ssh -i ~/.ssh/id_ed25519 $user_vdesk@$user_vdesk.vdesk.cloud.company.domain
	fi
fi
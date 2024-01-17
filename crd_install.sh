#!/bin/bash

# Author: D Rucker
# Date: April 4th 2023 
# Description: This script will install Chrome Remote Desktop on a Linux machine


# Check python version and upgrade as needed 
function python() {
if ! hash python; then
    echo "python is not installed"
    exit 1
fi

ver=$(python3 -V 2>&1 | sed 's/.* \([0-9]\).\([0-9]\).*/\1\2/')
if [ "$ver" -lt "33" ]; then
    echo "This script requires python 3.3 or higher. Updating . . ."
    sleep 5 
    apt-get update
    echo
    echo
    apt-get install build-essential libpq-dev libssl-dev openssl libffi-dev zlib1g-dev
    echo "Installing Python3.7 . . ."
    apt-get install python3-pip python3.7-dev
    sudo apt-get install python3.7
    sudo update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.6 1
    sudo update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.7 2
    echo "Configure Python3 to point to -v 3.7."
    echo 
    sudo update-alternatives --config python3
    echo
fi
}

# Install Chrome Remote Desktop 
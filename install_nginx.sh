#!/usr/bin/env bash
# Description: This script will install nginx on Amazon EC2 Instances 
# Author: Dylan Rucker 
# Last modified 08/19/24


# Start with a fresh shell
clear
# Exit script when command fails
set -euo pipefail

# nginx config directory 
NGINX_USR_DIR="/usr/share/nginx"

# Publicly accessible S3 bucket for downloading docs
PUB_S3_BUCKET="https://pubdata-download.s3.amazonaws.com"

# start logging
logger="/var/log/nginx_installer.log"
exec > >(tee -ia $logger)

# colors for output to terminal
RED="\033[0;31m"
GREEN="\033[0;32m"
NC="\033[0m"

### Helper functions ###
function log() {
    echo >&2 -e "[$(date +"%Y-%m-%d %H:%M:%S")] ${1-}"
}

function die() {
    local msg=${1-}
    local code=${2-1} # Bash parameter expansion - default exit status 1. See https://wiki.bash-hackers.org/syntax/pe#use_a_default_value
    log "$msg"
    exit "$code"
}

print-exit() {
    echo -e "${RED}${1}${NC}"
    die
}

print-ok() {
    echo -e "${GREEN}${1}${NC}"
}
### End of helper functions ###

##### Sanity checks #####
root_check() {
    if [ "$(id -u)" != "0" ]; then
        print-exit "You need to run this script with sudo."
    else
        print-ok "Script ran with sudo permissions."
    fi
}

network_check() {
    if ping -q -c 1 -W 1 8.8.8.8 >/dev/null; then
		print-ok "Internet is available"
    else
        print-exit "Internet not available." 
    fi
}

ec2_check() {
    if [[ $( curl -m 1 -s http://169.254.169.254/latest/api/token && echo "This is an EC2 Instance" ) == "This is an EC2 Instance" ]]; then
        print-ok "Confirmed this is an Amazon EC2 Instance."
    else
        print-exit "This should only be run on and EC2 instance"
    fi
}
### End of sanity checks ### 

install_utils() {
    if [[ $( rpm -q yum-utils 2>/dev/null ) == "package yum-utils is not installed" ]]; then
        log "🌎 Downloading yum-utils . . ."
        echo
        yum install yum-utils
        print-ok "yum-utils installed."
    elif [[ $( rpm -q yum-utils 2>/dev/null ) == "package yum-utils is installed" ]]; then
        print-ok "yum-utils already installed." 
    fi
}

config_nginx_repo() {
    # create nginx repo file
    log "📁 Creating nginx repo file. . ." 
    touch /etc/yum.repos.d/nginx.repo

    #configure contents of repo file for Amazon Linux 2023
    if find /etc/yum.repos.d/nginx.repo -mtime -1 -type f -print 2>/dev/null; then
        print-ok "nginx repo file created. Applying contents . . ."
    fi 

    cat >/etc/yum.repos.d/nginx.repo <<EOF
[nginx-stable]
name=nginx stable repo
baseurl=http://nginx.org/packages/amzn/2023/\$basearch/
gpgcheck=1
enabled=1
gpgkey=https://nginx.org/keys/nginx_signing.key
module_hotfixes=true
priority=9

[nginx-mainline]
name=nginx mainline repo
baseurl=http://nginx.org/packages/mainline/amzn/2023/\$basearch/
gpgcheck=1
enabled=0
gpgkey=https://nginx.org/keys/nginx_signing.key
module_hotfixes=true
priority=9
EOF
    print-ok "nginx repo file configured."
    echo
}

install_nginx() {
    log "🧩 Running updates and enabling nginx mainline . . ."
    yum update
    yum-config-manager --enable nginx-mainline
    echo
    echo
    # install nginx package 
    if [[ $( rpm -q nginx 2>/dev/null ) == "package nginx is not installed" ]]; then
        log "📦 Installing nginx package..."
        yum install nginx -y
        print-ok "nginx installed successfully." 
    fi
}

remove_default_nginx_html() {
    if find /usr/share/nginx/index.html -mtime -1 -type f -print 2>/dev/null; then
        rm /usr/share/nginx/index.html
        log "🗑️ Removed default html doc from nginx dir."
        sleep 5
    fi
}

download_proj_html() {
    echo
    log "🌎 Downloading project index.html doc from S3 . . ."
    wget --directory-prefix="${NGINX_USR_DIR}" ${PUB_S3_BUCKET}/index.html
    echo
    print-ok "✅ Download html doc completed. Starting nginx."
    systemctl start nginx
}

main() {
    log "👶 Initiating nginx install process..."
    sleep 5
    echo
    log "🔎 Running sanity checks..."
    root_check
    network_check
    ec2_check
    log "👍 Sanity checks completed. Starting nginx configuration. . ."
    install_utils
    config_nginx_repo
    install_nginx
    remove_default_nginx_html
    download_proj_html
}
main
die "✅ nginx install and config completed. Exiting script." 0
#!/usr/bin/env bash
# Author: D Rucker
# Automated provisioning of a linux workstation.
# Depends on a Ubuntu 22.04 LTS base setup with linux autoinstall.
#

# Force any error along the way to bail the whole thing.
set -euo pipefail
#set -x

# Source helper scripts

################################################################################
# Util functions
################################################################################
#
# Helper functions for provisioning scripts that do NOT change system state when called.

# Define colors
RED="\033[0;31;43m"
NC="\033[0m"

verify_run_as_root() {
    case "$(id -u)" in
        "0") ;;

        *)
            echo "Run as root!"
            exit 1
            ;;
    esac
}

prompt_user_info() {
    # TODO: prompt to confirm these entered correctly
    echo -e "${RED}Enter your Okta username (without the @company.domain)${NC}"
    read -r -p "Username: " MY_USER
    export MY_USER

    read -r -p "Full Name: " MY_NAME
    export MY_NAME
}

machine_owner() {
    echo "${MY_USER}" >/etc/company_machine_owner
}

#
# Primary configuration steps
#

export GRP_ADD=(
    docker
)

# To Build the PGP Keyring - run the following on a system w/ gpg setup
# get_keyring() {
#     # we want the output of curl to split SC ignore
#     # shellcheck disable=SC2046
#     gpg --no-default-keyring --armor --export \
#     $(curl -s https://storage.googleapis.com/ai-encrypt/it-group |awk '{printf $1 " "}') \
#     $(curl -s https://storage.googleapis.com/ai-encrypt/control-group |awk '{printf $1 " "}')

# }

get_serial_number() {
    serial_number="$(dmidecode -s system-serial-number)"
    # remove spaces from serial (fix for VMWare)
    echo "${serial_number// /}"
}

mk_users() {
    echo "Password should be minimum of 14 characters containing minimum of one number, one uppercase, one lowercase and one special character."
    local list_of_groups
    # adjust the default adduser.conf to allow usernames with a period
    sed -i -e "s/.*NAME_REGEX.*/NAME_REGEX='^[a-z][-.a-z0-9_]*$'/g" /etc/adduser.conf
    list_of_groups=$(tr ' ' ',' <<<"${GRP_ADD[*]}")
    # add user/group as uid/gid 1551 to match vdesk
    [[ $(getent group "${MY_USER}") ]] || addgroup --gid 1551 "${MY_USER}"
    [[ $(getent passwd "${MY_USER}") ]] || adduser "${MY_USER}" --uid 1551 --gid 1551 --gecos "${MY_NAME},,,,,"
    for grp in "${GRP_ADD[@]}"; do
        [[ $(getent group "${grp}") ]] || groupadd "${grp}"
    done
    # intentional splitting of ${list_of_groups}
    # shellcheck disable=SC2086
    usermod -aG adm,cdrom,sudo,dip,plugdev,lpadmin,${list_of_groups} "${MY_USER}"
    get_aurora_desktop
    # set the user's default browser to chrome
    sudo -u "${MY_USER}" xdg-settings set default-web-browser google-chrome.desktop
}

change_hostname() {
    echo "Setting hostname"
    local old_host
    old_host=$(hostname)
    result=${MY_USER//./-}
    host_name="${result}-$(get_serial_number)"
    sed -i -e "s/${old_host}/${host_name}/" /etc/hosts
    sed -i -e "s/${old_host}/${host_name}/" /etc/hostname
    hostname "${host_name}"
}

get_desktop() {
    echo "Setting the desktop background to aurora"
    # we set system-wide defaults in post-install
    wget -q https://storage.googleapis.com/cloud-bucket/company-picture.png -O /usr/share/backgrounds/company_picture.png
}

main() {
    verify_run_as_root
    prompt_user_info
    machine_owner

    CRYPT_VOL=$(awk '{print $1}' </etc/crypttab)
    export CRYPT_VOL

    # order matters
    mk_users
    change_hostname
    get_desktop
    echo "linux-deploy process completed"
}

main

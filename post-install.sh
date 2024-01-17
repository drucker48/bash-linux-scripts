#!/usr/bin/env bash
# Author: D Rucker
# Description: Script will ensure machines are configured properly
# after iso installation and prep for user bootstraping 

# TODO: move debs to the PPA

# To update slack version:
# get the deb from https://slack.com/downloads/linux and upload to https://console.cloud.google.com/storage/browser/ai-images/Ubuntu-Installer-Files/
# bump the version here
SLACK_VERSION="4.33.73"
# TODO: hardcode the sha256 here and verify

# To update the VPN version:
# get the tarball from #neteng
# unpack and upload the GlobalProtect_UI_focal_deb-${VPN_VERSION}.deb file to https://console.cloud.google.com/storage/browser/ai-images/Ubuntu-Installer-Files/
# bump the version here
VPN_VERSION="6.1.1.0-49"
# TODO: hardcode the sha256 here and verify

# major version of Nvidia driver to use
NVIDIA_MAJOR_VERSION=525

INSTALLER_BUCKET="https://storage.googleapis.com/cloud-bucket/folder"

# Exit script if commands fail
set -euo pipefail
set -x

DOWNLOAD_DIR=$(mktemp -d)

# dont prompt on apt commands
export DEBIAN_FRONTEND=noninteractive

FLOCK_FILE="/tmp/lock.$(basename "$0").file"

root_check() {
    if [ "$(id -u)" != "0" ]
    then
        echo "You need to run this script with sudo."
        return 1
    fi
}

PKG_ADD=(
    docker-ce-cli
    docker-ce
    bazel
    chrome-gnome-shell
    google-cloud-cli
    # nvidia files needed to make GL apps work plus `prime-select nvidia` in clientctl
    # see also the `prime-select nvidia` in clientctl
    "libnvidia-decode-${NVIDIA_MAJOR_VERSION}"
    "libnvidia-encode-${NVIDIA_MAJOR_VERSION}"
    "libnvidia-gl-${NVIDIA_MAJOR_VERSION}"
    "linux-modules-nvidia-${NVIDIA_MAJOR_VERSION}-generic-hwe-22.04"
    nvidia-cuda-toolkit
    nvidia-prime
    nvidia-settings
    "nvidia-utils-${NVIDIA_MAJOR_VERSION}"
    "xserver-xorg-video-nvidia-${NVIDIA_MAJOR_VERSION}"
    mesa-utils
    # end nvidia stuff
    code
    gnome-software-plugin-snap
    tpm2-openssl
    tpm2-tools
    "${DOWNLOAD_DIR}/google-chrome-stable_current_amd64.deb"
    "${DOWNLOAD_DIR}/slack-desktop-${SLACK_VERSION}-amd64.deb"
    "${DOWNLOAD_DIR}/GlobalProtect_UI_focal_deb-${VPN_VERSION}.deb"
)

_preconfig_bazel() {
    # set up repo and keys for bazel
    curl -fsSL https://bazel.build/bazel-release.pub.gpg | gpg --yes --dearmor -o /usr/share/keyrings/bazel.gpg
    chmod a+r /usr/share/keyrings/bazel.gpg
    echo "deb [signed-by=/usr/share/keyrings/bazel.gpg] https://storage.googleapis.com/bazel-apt stable jdk1.8" > /etc/apt/sources.list.d/bazel.list
}

_preconfig_docker() {
    # set up repo and keys for docker (required by aurora-engineering-workstation)
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --yes --dearmor -o /usr/share/keyrings/docker.gpg
    chmod a+r /usr/share/keyrings/docker.gpg
    echo "deb [signed-by=/usr/share/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu jammy stable" > /etc/apt/sources.list.d/docker.list
}

_preconfig_gcloud() {
    # set up repo and keys for google cloud sdk for key escrow
    # TODO: remove when replaced key escrow process
    curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg | gpg --yes --dearmor -o /usr/share/keyrings/cloud.google.gpg
    chmod a+r /usr/share/keyrings/cloud.google.gpg
    echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" > /etc/apt/sources.list.d/google-cloud-sdk.list
}

_preconfig_nvidia_container() {
    # set up repo and keys for nvidia container toolkit
    curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | gpg --yes --dearmor -o /usr/share/keyrings/nvidia-container-toolkit.gpg
    echo "deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit.gpg] https://nvidia.github.io/libnvidia-container/stable/ubuntu18.04/\$(ARCH) /" > /etc/apt/sources.list.d/nvidia-container-toolkit.list
}  

_preconfig_vscode() {
    # repo and keys for vscode
    curl -fsSL https://packages.microsoft.com/keys/microsoft.asc | gpg --yes --dearmor -o /usr/share/keyrings/vscode.gpg
    echo "deb [signed-by=/usr/share/keyrings/vscode.gpg] https://packages.microsoft.com/repos/code stable main" > /etc/apt/sources.list.d/vscode.list

}

download_packages() {
    wget --directory-prefix="${DOWNLOAD_DIR}" https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb
    wget --directory-prefix="${DOWNLOAD_DIR}" ${INSTALLER_BUCKET}/GlobalProtect_UI_focal_deb-${VPN_VERSION}.deb
    wget --directory-prefix="${DOWNLOAD_DIR}" ${INSTALLER_BUCKET}/slack-desktop-${SLACK_VERSION}-amd64.deb
}

_install_mipi_camera() {
    echo "Installing support for Intel MIPI cameras"
    apt-get -y install linux-oem-22.04c "linux-modules-nvidia-${NVIDIA_MAJOR_VERSION}-oem-22.04c"
    apt-get -y purge linux-generic-hwe-22.04 linux-image-generic-hwe-22.04 "linux-modules-nvidia-${NVIDIA_MAJOR_VERSION}-generic-hwe-22.04" linux-headers-generic-hwe-22.04
    add-apt-repository ppa:oem-solutions-engineers/oem-projects-meta
    apt-get update
    apt-get -y install oem-somerville-muk-meta
    apt-get update
    apt-get -y dist-upgrade
    apt-get -y install libcamhal-ipu6ep0
}

install_packages() {
    update-ca-certificates
    _preconfig_docker
    _preconfig_bazel
    _preconfig_gcloud
    _preconfig_nvidia_container
    _preconfig_vscode
    apt-get update
    apt-get -y --no-install-recommends install "${PKG_ADD[@]}"
    apt-get -y dist-upgrade
    apt-get -y autoremove --purge
    # support Dell 5680 cameras https://wiki.ubuntu.com/IntelMIPICamera
    # TODO: remove when ubuntu supports
    if [[ "$(dmidecode -s system-product-name)" = "Precision 5680" ]]; then
        _install_mipi_camera
    fi
}

_postconfig_chrome() {
    # per https://confluence.int.aurora.tech/display/IS/Linux+Chrome+Management
    mkdir -p /etc/opt/chrome/policies/enrollment/
    chmod 755 /etc/opt/chrome/policies/enrollment/
    echo "bed58b3e-980f-4ec8-8e26-efb676d0466b" > /etc/opt/chrome/policies/enrollment/CloudManagementEnrollmentToken
    # install gnome-shell-integration
    install_chrome_extension "gphhapmejobijbbhgpjhcjognlahblep" "GNOME Shell integration"
}

install_chrome_extension() {
    preferences_dir_path="/opt/google/chrome/extensions"
    pref_file_path="$preferences_dir_path/$1.json"
    upd_url="https://clients2.google.com/service/update2/crx"
    mkdir -p "$preferences_dir_path"
    echo "{" > "$pref_file_path"
    echo " \"external_update_url\": \"$upd_url\"" >> "$pref_file_path"
    echo "}" >> "$pref_file_path"
    echo "Added $pref_file_path [$2]"
}

_postconfig_pam_password() {
    # password requirements: >=14 characters with at least one number, one uppercase, one lowercase and one special character
    cat > /etc/security/pwquality.conf<< EOF
retry=3
minlen=14
lcredit=-1
ucredit=-1
dcredit=-1
ocredit=-1
enforce_for_root
EOF
}

final_settings() {
    # disable prompting for ubuntu release upgrades
    sed -i -e 's/Prompt=lts/Prompt=never/' /etc/update-manager/release-upgrades
    _postconfig_chrome
    _postconfig_pam_password
    # set system-wide favorites
    # https://help.gnome.org/admin/system-admin-guide/unstable/desktop-favorite-applications.html.en
    echo -e "user-db:user\nsystem-db:local" > /etc/dconf/profile/user
    mkdir -p /etc/dconf/db/local.d/
    echo -e "[org/gnome/shell]\nfavorite-apps = ['slack.desktop', 'google-chrome.desktop', 'code.desktop', 'org.gnome.Terminal.desktop']" > /etc/dconf/db/local.d/00-favorite-apps
    dconf update
    systemctl disable systemd-networkd-wait-online.service
}

main() {
    # grab a lock to prevent this from running if already running in background
    exec 205> "$FLOCK_FILE"
    if ! flock -n 205 ; then
        echo "$(basename "$0") is already running; output may be in /var/log/cloud-init-output.log"
        exit 1
    fi
    echo "Running $0"
    root_check
    download_packages
    install_packages
    final_settings
    echo "Pet Puppy Processed Post-install Perfectly!" | boxes -d dog
    # unlock
    exec 205>&-
    rm -rf "$FLOCK_FILE"
}

main

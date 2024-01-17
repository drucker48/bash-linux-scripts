#!/bin/bash


echo 'Downloading gcloud SDK package'
    HOME=$(/Users/"$local_user")
    gcloud_file=$(google-cloud-cli-402.0.0-darwin-arm.tar.gz)
    gcloud_url="https://dl.google.com/dl/cloudsdk/channels/rapid/downloads/google-cloud-cli-402.0.0-darwin-arm.tar.gz"
    (cd "$HOME" && curl -O -L "$gcloud_url")
    echo
    echo 'Unpacking gcloud cli download. . .'
    /usr/bin/gunzip "${HOME}/${gcloud_file}" -C "$HOME" 
    echo 'running gcloud install script . . .'
    bash "$HOME"/google-cloud-sdk/install.sh
    "$HOME"/google-cloud-sdk/bin/gcloud init
    "$HOME"/google-cloud-sdk/bin/gcloud components update
    "$HOME"/google-cloud-sdk/bin/gcloud auth application-default login
    #print_header 'Downloading gcloud SDK package' |pv -qL 10
    #cd "$HOME"
    #/opt/homebrew/bin/brew install --cask google-cloud-sdk 
    #echo
    #echo
    #echo
    #/opt/homebrew/bin/gcloud init 
    #/opt/homebrew/bin/gcloud components update
    #/opt/homebrew/bin/gcloud auth application-default login
    echo 'Verifying access to the bucket . . .'
    curl -s https://storage.googleapis.com/ai-encrypt/ascii_keyring | gpg --import
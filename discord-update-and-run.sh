#!/usr/bin/env bash
set -e

# temp file for the download
TMPDEB="$(mktemp --suffix=.deb)"

# fetch latest .deb silently
wget -qO "$TMPDEB" \
     "https://discord.com/api/download?platform=linux&format=deb"

# install (you’ll be prompted for sudo unless you set up nopasswd—see below)
sudo apt install --install-recommends -y "$TMPDEB"

# clean up
rm -f "$TMPDEB"

# exec the real Discord
exec /usr/bin/discord "$@"

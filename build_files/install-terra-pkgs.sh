#!/bin/bash

set -ouex pipefail

# Packages to install
packages=(
    klassy
    noctalia-greeter
    starship
)

# Enable repos
# dnf5 -y install --nogpgcheck --repofrompath 'terra,https://repos.fyralabs.com/terra$releasever' terra-release terra-gpg-keys
dnf5 -y config-manager setopt "terra".enabled=true

# Check if base image packages are being replaced with a dry run
dnf5 --setopt=tsflags=test -y install "${packages[@]}" 2>&1 | tee /tmp/dryrun.log

# Check log for upgrading and downgrading
if grep -qE '^(Upgrading|Downgrading):' /tmp/dryrun.log; then
    echo "::notice::Detected package replacements. Aborting build."
    exit 1
fi

# Install packages
dnf5 -y install "${packages[@]}"

# Disable repos
dnf5 -y config-manager setopt "terra*".enabled=false

### Starship
# Insert into bashrc without expanding $(...)
tee -a "/etc/bashrc" <<'EOF'

# Check if Starship is installed
if command -v starship &>/dev/null; then
    # Enable Starship shell prompt
    eval "$(starship init bash)"
fi
EOF

### Noctalia Greeter
sed -i '/^\[default_session\]/,/^\[/ s|^command = .*|command = "/usr/bin/noctalia-greeter-session"|' /etc/greetd/config.toml
systemctl disable plasmalogin.service
systemctl enable greetd

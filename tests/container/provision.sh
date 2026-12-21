#!/usr/bin/env bash
# Runs inside the test container as root; started by run.sh. Prepares the base
# a desktop install would already have, creates a sudo user like a real
# workstation's, then runs the playbook as that user, twice.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

echo "::group::Prepare the container"
apt-get update
# What a desktop install ships and the playbook assumes: sudo, Python for
# Ansible, the tools get_url/unarchive/apt rely on, and systemd (installing it
# turns /etc/default/locale into a link to /etc/locale.conf, as on a desktop).
# systemd is installed, not running.
apt-get install -y --no-install-recommends \
    sudo python3 pipx git curl wget ca-certificates gpg xz-utils unzip file \
    fontconfig locales tzdata keyboard-configuration openssh-client \
    xdg-utils libcap2-bin procps iproute2 systemd
# Kali desktops ship Firefox ESR; kali/chrome.yaml makes it the default browser.
if grep -q '^ID=kali' /etc/os-release; then
    apt-get install -y --no-install-recommends firefox-esr
fi
useradd --create-home --shell /bin/bash tester
echo 'tester ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/tester
cp -r /src /home/tester/workstation-loadouts
rm -f /home/tester/workstation-loadouts/ansible.log
chown -R tester:tester /home/tester/workstation-loadouts
echo "::endgroup::"

# su -l gives the playbook the HOME and USER a login would; -w passes the
# test settings through.
as_tester() {
    su -l tester -w PROFILES,SKIP_TAGS,GITHUB_TOKEN -c "set -euo pipefail; $1"
}

echo "::group::Install Ansible"
as_tester "pipx install --include-deps 'ansible>=15.1,<16'"
echo "::endgroup::"

play='cd ~/workstation-loadouts && ANSIBLE_BECOME_ASK_PASS=False ANSIBLE_FORCE_COLOR=1 \
    ~/.local/bin/ansible-playbook site.yaml -e "profiles=$PROFILES" --skip-tags "$SKIP_TAGS"'

echo "::group::First run"
as_tester "$play"
echo "::endgroup::"

echo "::group::Second run (idempotency check)"
as_tester "$play" | tee /tmp/second-run.log
echo "::endgroup::"

sed 's/\x1b\[[0-9;]*m//g' /tmp/second-run.log > /tmp/second-run.txt
# PLAY RECAP line, e.g. "localhost : ok=120 changed=0 unreachable=0 failed=0 ..."
if ! grep -E '^localhost +:' /tmp/second-run.txt | grep -q ' changed=0 '; then
    echo "::error::The second run changed something. Tasks that are not idempotent:"
    awk '/^TASK \[/ { task = $0 } /^changed: / { print task }' /tmp/second-run.txt | sort -u
    exit 1
fi
echo "Second run made no changes."

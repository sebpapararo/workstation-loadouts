#!/usr/bin/env bash
# Run the playbook in a throwaway container, twice, and fail if the first run
# errors or the second run changes anything (the idempotency check).
#
#   tests/container/run.sh <kali|ubuntu> [profiles]     profiles default: full
#
# Used by .github/workflows/test.yaml and runnable locally with Docker. Set
# GITHUB_TOKEN to lift the GitHub API rate limit for the release lookups.
# Tags that need a desktop session, a display manager or VMware are skipped;
# see SKIP_TAGS below.
set -euo pipefail

platform="${1:?usage: $0 <kali|ubuntu> [profiles]}"
profiles="${2:-full}"

case "$platform" in
    kali)   image=docker.io/kalilinux/kali-rolling:latest ;;
    ubuntu) image=docker.io/library/ubuntu:26.04 ;;
    *)      echo "unknown platform: $platform" >&2; exit 2 ;;
esac

# desktop/xfce/gnome: xfconf and dconf need a running desktop session.
# autologin: needs LightDM or GDM. shared_folder: VMware only.
skip_tags="desktop,xfce,gnome,autologin,shared_folder"

repo="$(cd "$(dirname "$0")/../.." && pwd)"

exec docker run --rm \
    -v "$repo:/src:ro" \
    -e PROFILES="$profiles" \
    -e SKIP_TAGS="$skip_tags" \
    -e GITHUB_TOKEN="${GITHUB_TOKEN:-}" \
    "$image" \
    bash /src/tests/container/provision.sh

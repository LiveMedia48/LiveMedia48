#!/usr/bin/env bash
set -euo pipefail
if [[ $# -lt 1 ]]; then echo "Usage: bash clone-live-media.sh <LiveMedia48-repository-url>" >&2; exit 2; fi
repo_url="$1"; shift
case "$repo_url" in https://github.com/LiveMedia48/*|git@github.com:LiveMedia48/*) ;; *) echo "Only LiveMedia48 GitHub repositories are supported." >&2; exit 2;; esac
printf '\n\033[1;32m'
if command -v figlet >/dev/null 2>&1; then figlet -f standard "Live Media"; printf '\033[0;91m'; figlet -f standard -w 200 "Entertainment"; else printf 'Live Media\n\033[0;91mEntertainment\n'; fi
printf '\033[0;90m%s\033[0m\n\n' 'DEVELOPMENT • AUTOMATION • OPEN SOURCE • AI INNOVATION • DIGITAL SOLUTIONS'
exec git clone "$repo_url" "$@"

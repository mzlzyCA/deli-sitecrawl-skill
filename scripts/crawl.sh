#!/bin/sh
# deli-sitecrawl-skill / crawl.sh
# macOS / Linux launcher: locates PowerShell 7 (pwsh) and runs crawl.ps1.
#
# Sleep prevention while the crawl runs (Unix counterpart of the Windows
# SetThreadExecutionState call inside crawl.ps1):
#   macOS  -> caffeinate -is  (blocks idle + system sleep)
#   Linux  -> systemd-inhibit (best effort, skipped when unavailable)
#
# Manual run:   sh /path/to/scripts/crawl.sh
# Scheduled:    sh /path/to/scripts/install-task.sh   (launchd / crontab)

set -e

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CRAWL_PS1="$SCRIPT_DIR/crawl.ps1"

if [ ! -f "$CRAWL_PS1" ]; then
    echo "ERROR: crawl.ps1 not found at $CRAWL_PS1" >&2
    exit 1
fi

# Locate pwsh: PATH first, then well-known install locations
PWSH=$(command -v pwsh 2>/dev/null || true)
if [ -z "$PWSH" ]; then
    for c in /usr/local/bin/pwsh /opt/homebrew/bin/pwsh /usr/bin/pwsh \
             /snap/bin/pwsh /usr/local/microsoft/powershell/7/pwsh \
             /opt/microsoft/powershell/7/pwsh \
             "$HOME/.local/bin/pwsh" "$HOME/.local/share/powershell-7/pwsh"; do
        if [ -x "$c" ]; then PWSH="$c"; break; fi
    done
fi
if [ -z "$PWSH" ]; then
    echo "ERROR: PowerShell 7 (pwsh) not found." >&2
    echo "  macOS:  brew install --cask powershell" >&2
    echo "  Linux:  https://aka.ms/powershell (apt / dnf / snap / tar.gz)" >&2
    exit 1
fi

OS=$(uname -s)
if [ "$OS" = "Darwin" ] && command -v caffeinate >/dev/null 2>&1; then
    exec caffeinate -is "$PWSH" -NoProfile -File "$CRAWL_PS1"
elif [ "$OS" = "Linux" ] && command -v systemd-inhibit >/dev/null 2>&1 \
        && systemd-inhibit --what=sleep --why "probe" true >/dev/null 2>&1; then
    exec systemd-inhibit --what=sleep --why "deli-sitecrawl-skill daily crawl" \
        "$PWSH" -NoProfile -File "$CRAWL_PS1"
else
    exec "$PWSH" -NoProfile -File "$CRAWL_PS1"
fi

#!/bin/sh
# deli-sitecrawl-skill / uninstall-task.sh
# Remove the daily crawl schedule on macOS and Linux.
#   macOS -> unload + delete the LaunchAgent plist
#   Linux -> strip the cron entry from the user crontab

set -e

OS=$(uname -s)

if [ "$OS" = "Darwin" ]; then
    LABEL="com.devsite-crawler.daily"
    PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
    launchctl unload "$PLIST" >/dev/null 2>&1 || true
    rm -f "$PLIST"
    echo "OK. LaunchAgent removed ($PLIST)."
else
    if ! command -v crontab >/dev/null 2>&1; then
        echo "ERROR: crontab not found." >&2
        exit 1
    fi
    TMP=$(mktemp)
    crontab -l 2>/dev/null | grep -v "deli-sitecrawl-skill/scripts/crawl.sh" > "$TMP" || true
    crontab "$TMP"
    rm -f "$TMP"
    echo "OK. cron entry removed."
fi

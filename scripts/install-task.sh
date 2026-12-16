#!/bin/sh
# deli-sitecrawl-skill / install-task.sh
# Register the daily crawl on macOS and Linux (Unix counterpart of
# install-task.ps1 on Windows):
#   macOS -> LaunchAgent (launchd): daily 02:00; if the Mac was asleep at
#            trigger time, the missed run fires on wake-up.
#   Linux -> user crontab: daily 02:00 (missed runs while powered off are
#            NOT caught up by cron; pair with an always-on host).
#
# Usage:   sh install-task.sh [HH:MM]     (default 02:00)
# Test:    sh crawl.sh                    (run once right now)
# Remove:  sh uninstall-task.sh

set -e

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
CRAWL_SH="$SCRIPT_DIR/crawl.sh"
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/../../../.." && pwd)
DATA_DIR="$REPO_ROOT/dev-site-crawls"
mkdir -p "$DATA_DIR"

TIME="${1:-02:00}"
HOUR=${TIME%%:*}
MINUTE=${TIME#*:}

OS=$(uname -s)

if [ "$OS" = "Darwin" ]; then
    LABEL="com.devsite-crawler.daily"
    PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
    LAUNCHD_LOG="$DATA_DIR/launchd.log"
    mkdir -p "$HOME/Library/LaunchAgents"

    cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/sh</string>
        <string>$CRAWL_SH</string>
    </array>
    <key>StartCalendarInterval</key>
    <dict>
        <key>Hour</key>
        <integer>$HOUR</integer>
        <key>Minute</key>
        <integer>$MINUTE</integer>
    </dict>
    <key>StandardOutPath</key>
    <string>$LAUNCHD_LOG</string>
    <key>StandardErrorPath</key>
    <string>$LAUNCHD_LOG</string>
</dict>
</plist>
EOF

    launchctl unload "$PLIST" >/dev/null 2>&1 || true
    launchctl load -w "$PLIST"
    echo "OK. LaunchAgent registered: $PLIST"
    echo "  Runs daily at $TIME; missed runs fire on wake-up."
    echo "  caffeinate keeps the Mac awake during the crawl."
    echo "  launchd console log: $LAUNCHD_LOG"
    echo "  crawl output log:    $DATA_DIR/crawl-<date>.log"
    echo ""
    echo "Test now:   sh \"$CRAWL_SH\""
    echo "Uninstall:  sh \"$SCRIPT_DIR/uninstall-task.sh\""

elif [ "$OS" = "Linux" ]; then
    if ! command -v crontab >/dev/null 2>&1; then
        echo "ERROR: crontab not found. Install cron/anacron or use a systemd timer." >&2
        exit 1
    fi
    CRON_LINE="$MINUTE $HOUR * * * /bin/sh $CRAWL_SH >> $DATA_DIR/cron.log 2>&1"
    TMP=$(mktemp)
    # drop any previous entry (cron line + its comment), then re-append
    crontab -l 2>/dev/null | grep -v "deli-sitecrawl-skill/scripts/crawl.sh" > "$TMP" || true
    echo "# deli-sitecrawl-skill/scripts/crawl.sh daily crawl" >> "$TMP"
    echo "$CRON_LINE" >> "$TMP"
    crontab "$TMP"
    rm -f "$TMP"
    echo "OK. crontab entry installed (daily $TIME):"
    echo "  $CRON_LINE"
    echo "  systemd-inhibit keeps the system awake during the crawl (when available)."
    echo "  cron console log: $DATA_DIR/cron.log"
    echo "  crawl output log: $DATA_DIR/crawl-<date>.log"
    echo "  note: cron does not catch up runs missed while the host was powered off."
    echo ""
    echo "Test now:   sh \"$CRAWL_SH\""
    echo "Uninstall:  sh \"$SCRIPT_DIR/uninstall-task.sh\""

else
    echo "ERROR: unsupported OS: $OS (this installer covers macOS and Linux;" >&2
    echo "on Windows use install-task.ps1 instead)" >&2
    exit 1
fi

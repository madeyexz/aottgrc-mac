#!/bin/bash
# Prepare AottgRC.app to run on a current macOS (Apple silicon via Rosetta).
# Usage: ./setup.sh [path/to/AottgRC.app]
set -euo pipefail

APP="${1:-$(cd "$(dirname "$0")" && pwd)/AottgRC.app}"
ID=unity.DefaultCompany.AottgRC

chmod +x "$APP/Contents/MacOS/AottgRC"
xattr -dr com.apple.quarantine "$APP" 2>/dev/null || true
codesign --force --deep --sign - "$APP"

# Skip Unity's resolution dialog. It crashes on current macOS.
# Do not hold Option when you open the game: Option shows the dialog again.
defaults write "$ID" "Screenmanager Press alt to display" -int 1

# Stop the "quit unexpectedly - reopen windows?" prompt from blocking launch.
defaults write "$ID" ApplePersistenceIgnoreState -bool YES
rm -rf "$HOME/Library/Saved Application State/$ID.savedState"

echo "Ready: open \"$APP\""

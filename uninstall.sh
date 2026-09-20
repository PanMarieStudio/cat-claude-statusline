#!/usr/bin/env bash
# cat-claude-statusline uninstaller
# https://github.com/PanMarieStudio/cat-claude-statusline
set -euo pipefail

MARKER="cat-claude-statusline"
TARGET_DIR="$HOME/.claude/scripts"
TARGET_FILE="$TARGET_DIR/statusline.py"
SETTINGS_FILE="$HOME/.claude/settings.json"
EXACT_COMMAND='python3 "$HOME/.claude/scripts/statusline.py"'

# --- Colors ---
RED='\033[31m'
GREEN='\033[32m'
YELLOW='\033[33m'
RESET='\033[0m'

ok()   { echo -e "${GREEN}✓${RESET} $1"; }
warn() { echo -e "${YELLOW}⚠${RESET} $1"; }

echo "cat-claude-statusline uninstaller"
echo "================================"
echo ""

# --- Step 1: Handle statusline.py ---
if [ ! -f "$TARGET_FILE" ]; then
    warn "statusline.py not found, skipping."
else
    EXISTING_LINE2=$(sed -n '2p' "$TARGET_FILE" 2>/dev/null || echo "")
    if echo "$EXISTING_LINE2" | grep -q "$MARKER"; then
        rm "$TARGET_FILE"
        ok "Removed statusline.py"
    else
        warn "statusline.py was not installed by this tool, skipping."
    fi
fi

# --- Step 2: Handle settings.json ---
if [ ! -f "$SETTINGS_FILE" ]; then
    warn "settings.json not found, skipping."
else
    # Clean up stale .tmp
    rm -f "${SETTINGS_FILE}.tmp" 2>/dev/null || true

    RESULT=$(python3 -c "
import json, sys

settings_path = '$SETTINGS_FILE'
tmp_path = settings_path + '.tmp'
exact_command = 'python3 \"\$HOME/.claude/scripts/statusline.py\"'

try:
    with open(settings_path) as f:
        data = json.load(f)
except (json.JSONDecodeError, ValueError):
    print('INVALID_JSON')
    sys.exit(0)

if not isinstance(data, dict):
    print('NOT_OBJECT')
    sys.exit(0)

status_line = data.get('statusLine')
if status_line is None or 'statusLine' not in data:
    print('NO_KEY')
    sys.exit(0)

if not isinstance(status_line, dict) or status_line.get('command') != exact_command:
    print('NOT_OURS')
    sys.exit(0)

del data['statusLine']
with open(tmp_path, 'w') as f:
    json.dump(data, f, indent=2)
    f.write('\n')
print('REMOVED')
" 2>/dev/null || echo "PARSE_ERROR")

    case "$RESULT" in
        REMOVED)
            mv "${SETTINGS_FILE}.tmp" "$SETTINGS_FILE"
            ok "Removed statusLine config from settings.json"
            ;;
        NO_KEY)
            warn "No statusLine config found in settings.json, skipping."
            ;;
        NOT_OURS)
            warn "statusLine was not configured by this tool, skipping."
            ;;
        INVALID_JSON)
            warn "settings.json is not valid JSON, skipping."
            ;;
        NOT_OBJECT)
            warn "settings.json root is not an object, skipping."
            ;;
        *)
            warn "Could not parse settings.json, skipping."
            ;;
    esac
fi

# --- Step 3: Clean up scripts directory ---
rmdir "$TARGET_DIR" 2>/dev/null || true

# --- Step 4: Completion ---
echo ""
echo "================================"
ok "Uninstall complete!"
echo ""
echo "Restart your Claude Code session to apply changes."

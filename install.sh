#!/usr/bin/env bash
# cat-claude-statusline installer
# https://github.com/PanMarieStudio/cat-claude-statusline
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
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
err()  { echo -e "${RED}✗${RESET} $1"; }

# --- Prerequisite Checks ---
echo "cat-claude-statusline installer"
echo "================================"
echo ""

# Check python3
if ! command -v python3 &> /dev/null; then
    err "python3 is required but not found."
    echo "  Install Python 3.6+ and try again."
    exit 1
fi

# Check python3 version >= 3.6
PY_VERSION=$(python3 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')" 2>/dev/null || echo "0.0")
PY_MAJOR=$(echo "$PY_VERSION" | cut -d. -f1)
PY_MINOR=$(echo "$PY_VERSION" | cut -d. -f2)
if [ "$PY_MAJOR" -lt 3 ] || { [ "$PY_MAJOR" -eq 3 ] && [ "$PY_MINOR" -lt 6 ]; }; then
    err "Python 3.6+ is required. Found: $PY_VERSION"
    exit 1
fi
ok "python3 $PY_VERSION"

# Check ~/.claude/ exists
if [ ! -d "$HOME/.claude" ]; then
    err "$HOME/.claude/ not found. Please install Claude Code first."
    echo "  https://claude.ai/download"
    exit 1
fi
ok "Claude Code detected"

echo ""

# --- Step 1: Prepare scripts directory ---
if [ -e "$TARGET_DIR" ] && [ ! -d "$TARGET_DIR" ]; then
    err "$TARGET_DIR exists but is not a directory. Please fix manually."
    exit 1
fi
mkdir -p "$TARGET_DIR"

# --- Step 2: Handle existing statusline.py ---
SCRIPT_INSTALLED=false

if [ -f "$TARGET_FILE" ]; then
    # Check ownership via marker on line 2
    EXISTING_LINE2=$(sed -n '2p' "$TARGET_FILE" 2>/dev/null || echo "")
    if echo "$EXISTING_LINE2" | grep -q "$MARKER"; then
        # Ours — update silently
        SCRIPT_INSTALLED=true
    else
        # Not ours — prompt
        echo "An existing statusline.py was found that was not installed by this tool."
        read -r -p "Overwrite? (y/N): " REPLY
        if [[ "$REPLY" =~ ^[Yy]$ ]]; then
            cp "$TARGET_FILE" "${TARGET_FILE}.bak" 2>/dev/null || true
            ok "Backed up existing statusline.py to statusline.py.bak"
            SCRIPT_INSTALLED=true
        else
            warn "Skipping script installation."
            echo "  To install manually, copy statusline.py to: $TARGET_DIR/"
        fi
    fi
else
    SCRIPT_INSTALLED=true
fi

# --- Step 3: Copy and set permissions (only if installing) ---
if [ "$SCRIPT_INSTALLED" = true ]; then
    if ! cp "$SCRIPT_DIR/statusline.py" "$TARGET_FILE"; then
        err "Failed to copy statusline.py"
        exit 1
    fi
    if ! chmod +x "$TARGET_FILE"; then
        err "Failed to set permissions on statusline.py"
        exit 1
    fi
    ok "Installed statusline.py"

    # --- Step 4: Smoke test ---
    if echo '{"context_window":{"context_window_size":1000000,"current_usage":{"input_tokens":100000,"cache_creation_input_tokens":0,"cache_read_input_tokens":0}}}' | python3 "$TARGET_FILE" 2>/dev/null | grep -q "CTX:10%"; then
        ok "Smoke test passed"
    else
        warn "Smoke test failed. The script may not work correctly."
    fi
fi

echo ""

# --- Step 5: Handle settings.json ---
print_manual_config() {
    echo ""
    echo "  Add this to your ~/.claude/settings.json:"
    echo ""
    echo '  "statusLine": {'
    echo '    "type": "command",'
    echo '    "command": "python3 \"$HOME/.claude/scripts/statusline.py\"",'
    echo '    "refreshInterval": 30'
    echo '  }'
    echo ""
}

# Clean up stale .tmp
rm -f "${SETTINGS_FILE}.tmp" 2>/dev/null || true

if [ ! -f "$SETTINGS_FILE" ] || [ ! -s "$SETTINGS_FILE" ]; then
    # File doesn't exist or is empty — create new
    python3 -c "
import json
config = {
    'statusLine': {
        'type': 'command',
        'command': 'python3 \"\$HOME/.claude/scripts/statusline.py\"',
        'refreshInterval': 30
    }
}
with open('${SETTINGS_FILE}.tmp', 'w') as f:
    json.dump(config, f, indent=2)
    f.write('\n')
"
    mv "${SETTINGS_FILE}.tmp" "$SETTINGS_FILE"
    ok "Created settings.json with statusLine config"
else
    # File exists — try to parse and merge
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

if 'statusLine' not in data:
    # No statusLine key — add it
    data['statusLine'] = {
        'type': 'command',
        'command': exact_command,
        'refreshInterval': 30
    }
    with open(tmp_path, 'w') as f:
        json.dump(data, f, indent=2)
        f.write('\n')
    print('ADDED')
    sys.exit(0)

status_line = data.get('statusLine')

if isinstance(status_line, dict) and status_line.get('command') == exact_command:
    print('ALREADY_INSTALLED')
    sys.exit(0)

# statusLine exists but is null, non-dict, or different command — treat as different
print('DIFFERENT')
" 2>/dev/null || echo "PARSE_ERROR")

    case "$RESULT" in
        ADDED)
            mv "${SETTINGS_FILE}.tmp" "$SETTINGS_FILE"
            ok "Added statusLine config to settings.json"
            ;;
        ALREADY_INSTALLED)
            ok "statusLine already configured (no changes needed)"
            ;;
        DIFFERENT)
            echo "You have a custom statusLine configured in settings.json."
            read -r -p "Overwrite? (y/N): " REPLY
            if [[ "$REPLY" =~ ^[Yy]$ ]]; then
                cp "$SETTINGS_FILE" "${SETTINGS_FILE}.bak" 2>/dev/null || true
                ok "Backed up settings.json to settings.json.bak"
                python3 -c "
import json
settings_path = '$SETTINGS_FILE'
tmp_path = settings_path + '.tmp'
with open(settings_path) as f:
    data = json.load(f)
data['statusLine'] = {
    'type': 'command',
    'command': 'python3 \"\$HOME/.claude/scripts/statusline.py\"',
    'refreshInterval': 30
}
with open(tmp_path, 'w') as f:
    json.dump(data, f, indent=2)
    f.write('\n')
"
                mv "${SETTINGS_FILE}.tmp" "$SETTINGS_FILE"
                ok "Updated statusLine config in settings.json"
            else
                warn "Skipping settings.json update."
                print_manual_config
            fi
            ;;
        INVALID_JSON)
            err "settings.json exists but is not valid JSON. Please fix it manually."
            print_manual_config
            ;;
        NOT_OBJECT)
            err "settings.json root is not a JSON object. Please fix it manually."
            print_manual_config
            ;;
        *)
            err "Could not parse settings.json."
            print_manual_config
            ;;
    esac
fi

# --- Step 6: Completion ---
echo ""
echo "================================"
ok "Installation complete!"
echo ""
echo "Open a new Claude Code session to see the cat status line!"

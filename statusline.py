#!/usr/bin/env python3
# cat-claude-statusline — https://github.com/PanMarieStudio/cat-claude-statusline
"""Cat-themed status line for Claude Code."""
import sys
import json
import time

# ANSI color codes
RED = "\033[31m"
GREEN = "\033[32m"
YELLOW = "\033[33m"
DIM = "\033[2m"
RESET = "\033[0m"

# Cat faces
CAT_HAPPY = "\U0001f63b"   # 😻 (heart eyes)
CAT_NORMAL = "\U0001f63a"  # 😺 (smile)
CAT_SAD = "\U0001f63f"     # 😿 (crying)
CAT_DEFAULT = "\U0001f431" # 🐱 (neutral / no data)


def meter(usage, label, width=12, ctx_mode=False):
    """Usage meter: starts at 0%, fills up as usage increases."""
    if not isinstance(usage, (int, float)):
        return f"{CAT_DEFAULT} {label}:---"

    if ctx_mode:
        if usage < 30:
            color = GREEN
            cat = CAT_HAPPY
        elif usage < 50:
            color = YELLOW
            cat = CAT_NORMAL
        else:
            color = RED
            cat = CAT_SAD
    else:
        if usage < 50:
            color = GREEN
            cat = CAT_HAPPY
        elif usage < 80:
            color = YELLOW
            cat = CAT_NORMAL
        else:
            color = RED
            cat = CAT_SAD

    clamped = max(0, min(usage, 100))
    filled = int(clamped / 100 * width)
    bar = "\u2588" * filled + "\u2591" * (width - filled)

    return f"{cat} {color}{label}:{usage:.0f}% {bar}{RESET}"


def context_usage(ctx):
    """Context usage as a percentage of the model's FULL context window.

    Claude Code v2.1.336+ reports `used_percentage` relative to the
    auto-compact window (e.g. 400K on a 1M model), not the full window.
    This meter always measures against `context_window_size` instead, so
    100% means the model's whole context window (1M tokens on a 1M model).
    """
    size = ctx.get("context_window_size")
    if isinstance(size, bool) or not isinstance(size, (int, float)) or size <= 0:
        return None

    # Tokens currently in the context window = input + cache writes + cache reads
    # of the most recent API response. `current_usage` is null before the first
    # response and right after /compact: the window is empty at that point.
    current = ctx.get("current_usage")
    if not isinstance(current, dict):
        return 0.0
    tokens = 0
    for key in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"):
        value = current.get(key)
        if isinstance(value, (int, float)) and not isinstance(value, bool):
            tokens += value
    return tokens * 100.0 / size


def countdown(resets_at):
    """Calculate time remaining until rate limit reset."""
    if not isinstance(resets_at, (int, float)):
        return ""
    try:
        diff = resets_at - time.time()
        if diff <= 0:
            return ""
        h = int(diff // 3600)
        m = int((diff % 3600) // 60)
        if h > 0:
            return f"{h}h{m:02d}m"
        return f"{m}m"
    except Exception:
        return ""


def main():
    try:
        data = json.load(sys.stdin)
    except (json.JSONDecodeError, ValueError):
        print("cat-claude-statusline: waiting for data...")
        return

    # --- Extract fields safely (per-field protection) ---
    def safe_dict(val):
        return val if isinstance(val, dict) else {}

    ctx = safe_dict(data.get("context_window"))
    used = context_usage(ctx)

    rl = safe_dict(data.get("rate_limits"))
    five_h = safe_dict(rl.get("five_hour"))
    seven_d = safe_dict(rl.get("seven_day"))
    five_h_used = five_h.get("used_percentage")
    seven_d_used = seven_d.get("used_percentage")
    five_h_resets = five_h.get("resets_at")
    seven_d_resets = seven_d.get("resets_at")

    model = safe_dict(data.get("model"))
    model_name = model.get("display_name") if isinstance(model.get("display_name"), str) else ""

    cost_data = safe_dict(data.get("cost"))
    total_cost = cost_data.get("total_cost_usd")

    workspace = safe_dict(data.get("workspace"))
    project_dir = workspace.get("project_dir") if isinstance(workspace.get("project_dir"), str) else ""

    # --- Line 1: All meters ---
    line1_parts = []

    line1_parts.append(meter(used, "CTX", ctx_mode=True))

    try:
        five_h_display = min(five_h_used, 100) if isinstance(five_h_used, (int, float)) else None
    except Exception:
        five_h_display = None
    five_h_meter = meter(five_h_display, "5h")
    five_h_cd = countdown(five_h_resets)
    if five_h_cd:
        five_h_meter += f" {DIM}{five_h_cd}{RESET}"
    line1_parts.append(five_h_meter)

    try:
        seven_d_display = min(seven_d_used, 100) if isinstance(seven_d_used, (int, float)) else None
    except Exception:
        seven_d_display = None
    seven_d_meter = meter(seven_d_display, "1w")
    seven_d_cd = countdown(seven_d_resets)
    if seven_d_cd:
        seven_d_meter += f" {DIM}{seven_d_cd}{RESET}"
    line1_parts.append(seven_d_meter)

    # --- Line 2: Model name + session cost ---
    line2_parts = []
    if model_name:
        line2_parts.append(f"{DIM}{model_name}{RESET}")
    if isinstance(total_cost, (int, float)):
        if total_cost >= 1:
            line2_parts.append(f"${total_cost:.2f}")
        else:
            line2_parts.append(f"${total_cost:.3f}")

    # --- Line 3: Project path ---
    print(" | ".join(line1_parts))
    if line2_parts:
        print(" | ".join(line2_parts))
    if project_dir:
        print(f"{DIM}{project_dir}{RESET}")


if __name__ == "__main__":
    try:
        main()
    except Exception:
        print("cat-claude-statusline: error")

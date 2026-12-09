# 🐱 cat-claude-statusline

A cat-themed custom status line for [Claude Code](https://claude.ai/download). Monitor your context window, rate limits, and session cost — all with expressive cat faces.

## Preview

![preview](preview.png)

## What is this?

Claude Code's [status line](https://docs.anthropic.com/en/docs/claude-code) feature lets you display custom information below the input box. This tool adds a visual dashboard showing:

- **CTX** — Context window usage, measured against the model's **full** context window (100% = the whole window, e.g. 1M tokens on a 1M-context model)
- **5h** — 5-hour rate limit usage (Claude Pro/Max)
- **1w** — 7-day rate limit usage (Claude Pro/Max)
- **Countdown** — Time until rate limits reset
- **Model** — Current model name
- **Cost** — Session cost in USD
- **Path** — Current project directory

## Features

### CTX (Context Window)

| Usage | Color | Cat | Meaning |
|-------|-------|-----|---------|
| 0–29% | 🟢 Green | 😻 | All good |
| 30–49% | 🟡 Yellow | 😺 | Getting there |
| 50%+ | 🔴 Red | 😿 | Watch out |
| No data | — | 🐱 | Data not available |

CTX is calculated as *tokens currently in the context window ÷ the model's full context window size*. It does **not** use Claude Code's pre-calculated `used_percentage`: since Claude Code v2.1.336 that value is relative to the auto-compact window (400K by default on 1M-context models), which makes the same conversation look much "fuller" than it is.

### 5h / 1w (Rate Limits)

| Usage | Color | Cat | Meaning |
|-------|-------|-----|---------|
| 0–49% | 🟢 Green | 😻 | All good |
| 50–79% | 🟡 Yellow | 😺 | Getting there |
| 80%+ | 🔴 Red | 😿 | Watch out |
| No data | — | 🐱 | Data not available |

Cat faces convey status even without color support.

## Prerequisites

- [Claude Code](https://claude.ai/download) installed (`~/.claude/` must exist)
- Python 3.6+

## Installation

```bash
git clone https://github.com/PanMarieStudio/cat-claude-statusline.git
cd cat-claude-statusline
./install.sh
```

Then open a **new** Claude Code session. The cat status line will appear below the input box.

## Updating

If you already installed an earlier version, pull the latest code and run the installer again:

```bash
cd cat-claude-statusline
git pull
./install.sh
```

The installer replaces `~/.claude/scripts/statusline.py` and leaves your `settings.json` as it is. The status line refreshes within about 30 seconds; no restart is needed.

**You should update if your CTX meter suddenly started showing much higher numbers** (after Claude Code v2.1.336). See [Changelog](#changelog).

## What You'll See

The status line displays 3 lines of information:

**Line 1 — Meters**
| Meter | What it shows |
|-------|--------------|
| `CTX` | Context window usage against the model's full context window. Higher = your conversation is getting large, each request costs more tokens. |
| `5h` | 5-hour rate limit usage (Claude Pro/Max only). Resets every 5 hours. |
| `1w` | 7-day rate limit usage (Claude Pro/Max only). Resets weekly. |

The `5h` and `1w` meters show a countdown timer (e.g., `2h10m`) indicating when the rate limit resets.

**Line 2 — Model & Cost**

Shows the current model name and session cost in USD.

**Line 3 — Project Path**

Shows the full path of the current project directory.

## Uninstall

```bash
cd cat-claude-statusline
./uninstall.sh
```

This only removes what was installed by this tool. Your other settings are left untouched.

## Troubleshooting

**Status line not showing**
→ Open a new Claude Code session. Existing sessions won't pick up the change.

**"---" for 5h/1w meters**
→ Rate limit data is only available for Claude Pro/Max subscribers. API key users won't see these meters.

**CTX jumped to a much higher number than before**
→ You are running an older version of this tool on Claude Code v2.1.336 or later. [Update](#updating) to the latest version.

**Claude Code compacts the conversation before CTX reaches 100%**
→ That is expected. Auto-compaction is triggered by Claude Code's auto-compact window (400K tokens by default on 1M-context models, i.e. around 37–40% on this meter), not by this meter. Run `/autocompact` in Claude Code to see or change that window.

**"---" for the CTX meter**
→ Your Claude Code version does not send the context window size. Update Claude Code.

**Emoji not displaying properly**
→ Make sure your terminal uses a font that supports Unicode emoji (most modern terminals do).

**Cost not showing**
→ The `cost` field may not be available in older versions of Claude Code.

**settings.json error during install**
→ The installer will print the config block for you to add manually.

## Privacy Note

Line 3 displays your full project directory path. This may be visible if you share your screen or record your terminal. You can remove line 3 by editing `~/.claude/scripts/statusline.py`.

## Compatibility

- macOS
- Linux
- Python 3.6+
- bash / zsh

Windows is not supported.

## Changelog

### 2026-12-09

- **CTX now measures against the model's full context window.** Claude Code v2.1.336 changed its pre-calculated `used_percentage` to be relative to the auto-compact window instead of the full context window, so the CTX meter started showing much higher numbers (for example 63% instead of 25% on a 1M-context model). CTX is now calculated from the token counts and `context_window_size`, so 100% always means the whole context window.

### 2026-09-20

- Initial release.

## License

[MIT](LICENSE)

#!/usr/bin/env bash
# =============================================================================
# REQUIREMENTS
#   - tmux >= 3.2 (status-format[] / multi-line status / #[align=])
#   - default-terminal set to a 256-color/truecolor term (e.g. tmux-256color)
#   - a Nerd Font patched font (you're using Operator Mono + Nerd Fonts)
# =============================================================================

CURRENT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

tmux source-file "$CURRENT_DIR/panda-syntax.conf"

#!/usr/bin/env bash
# Claude Code status line: the full starship prompt, then model | context usage | session cost
# appended to the prompt's last line. Reads the status line JSON from stdin.
# Segments with missing data are omitted.

input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
model=$(echo "$input" | jq -r '.model.display_name // empty')
ctx=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // empty')

# STARSHIP_SHELL=sh makes starship emit plain ANSI without the bash \[ \] wrappers.
# Run inside the session directory so directory, git and language modules match it.
out=$(cd "$cwd" 2>/dev/null && STARSHIP_SHELL=sh starship prompt)

extras=""
[ -n "$model" ] && extras="$model"
[ -n "$ctx" ] && extras="${extras:+$extras | }ctx $(printf '%.0f' "$ctx")%"
[ -n "$cost" ] && extras="${extras:+$extras | }\$$(printf '%.2f' "$cost")"

printf '%s' "$out"
[ -n "$extras" ] && printf ' | %s' "$extras"

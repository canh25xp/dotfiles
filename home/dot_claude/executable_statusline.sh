#!/usr/bin/env bash
# Claude Code status line: user@host:cwd | model | context usage | session cost.
# Reads the status line JSON from stdin. Segments with missing data are omitted.

input=$(cat)

cwd=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
model=$(echo "$input" | jq -r '.model.display_name // empty')
ctx=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // empty')

out=$(printf '\033[01;32m%s@%s\033[00m:\033[01;34m%s\033[00m' "$(whoami)" "$(hostname -s)" "$cwd")
[ -n "$model" ] && out="$out | $model"
[ -n "$ctx" ] && out="$out | ctx $(printf '%.0f' "$ctx")%"
[ -n "$cost" ] && out="$out | \$$(printf '%.2f' "$cost")"

printf '%s' "$out"

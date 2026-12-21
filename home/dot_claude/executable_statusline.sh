#!/usr/bin/env bash
# Claude Code status line: model | context usage | session cost.
# Reads the status line JSON from stdin. Segments with missing data are omitted.

input=$(cat)

model=$(echo "$input" | jq -r '.model.display_name // empty')
ctx=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
cost=$(echo "$input" | jq -r '.cost.total_cost_usd // empty')

out=""
[ -n "$model" ] && out="$model"
[ -n "$ctx" ] && out="${out:+$out | }ctx $(printf '%.0f' "$ctx")%"
[ -n "$cost" ] && out="${out:+$out | }\$$(printf '%.2f' "$cost")"

printf '%s' "$out"

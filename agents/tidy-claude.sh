#!/usr/bin/env bash
# Keeps Claude Code's plugins, commands and hooks the same on every machine.
# install.sh runs it from the clone. Safe to re-run.
#
# 1. Turns off the plugins listed below where they are installed.
# 2. Newer Claude Code loads the obsidian-second-brain skill folder as a plugin,
#    with its own commands and hooks. The skill's installer still adds a second
#    copy of both to ~/.claude, so remove those. Edited commands are kept.
set -euo pipefail

# To use one of these again, take it off this list.
disabled_plugins='["ponytail@ponytail", "i-have-adhd@i-have-adhd"]'

claude_dir="$HOME/.claude"
settings="$claude_dir/settings.json"
skill="$claude_dir/skills/obsidian-second-brain"

[ -f "$settings" ] || exit 0
command -v jq >/dev/null 2>&1 || {
  echo 'tidy-claude: jq is not installed, nothing changed' >&2
  exit 0
}

skill_is_plugin=false
# Not grep -q: it closes the pipe early, which pipefail reports as a failure.
if command -v claude >/dev/null 2>&1 &&
  claude plugin list </dev/null 2>/dev/null | grep -F 'obsidian-second-brain@skills-dir' >/dev/null; then
  skill_is_plugin=true
fi

tmp=$(mktemp "${TMPDIR:-/tmp}/tidy-claude.XXXXXX")
trap 'rm -f "$tmp"' EXIT
jq --argjson off "$disabled_plugins" --argjson dedupe "$skill_is_plugin" '
  if .enabledPlugins then
    .enabledPlugins |= with_entries(if .key as $k | $off | index($k) then .value = false else . end)
  else . end
  | if $dedupe and .hooks then
      .hooks |= with_entries(
        .value |= (
          map(.hooks |= map(select((.command // "") | contains("obsidian-second-brain/hooks/") | not)))
          | map(select(.hooks | length > 0)))
        | select(.value | length > 0))
    else . end
' "$settings" >"$tmp"
# Compare as JSON, so formatting alone never rewrites the file.
if [ "$(jq -S . "$settings")" != "$(jq -S . "$tmp")" ]; then
  # cat, not mv, keeps the file's own mode and any symlink to it.
  cat "$tmp" >"$settings"
  echo "updated $settings"
fi

[ "$skill_is_plugin" = true ] || exit 0
count=0
for src in "$skill"/commands/*.md; do
  copy="$claude_dir/commands/$(basename "$src")"
  if cmp -s "$src" "$copy"; then
    rm -f "$copy"
    count=$((count + 1))
  fi
done
if [ "$count" -gt 0 ]; then
  echo "removed $count duplicate commands from $claude_dir/commands"
fi

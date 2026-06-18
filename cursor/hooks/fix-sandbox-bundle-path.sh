#!/bin/bash
#
# preToolUse hook (matcher: Shell)
#
# Cursor's sandbox sets BUNDLE_PATH to a temp dir. Bundler then can't find
# git-sourced gems because they were installed into the real gem directory.
# Fix: symlink $BUNDLE_PATH/ruby/<ver> → real Gem.dir so all gems (including
# git checkouts) are transparently available inside the sandbox.
#
# The symlink is created once per sandbox session; the [ -L ] guard makes
# subsequent invocations a fast no-op (no ruby process spawned).
#
# Do not require $BUNDLE_PATH/ruby to exist first — Cursor sets BUNDLE_PATH
# before that directory exists, which was causing the fix to never run.

input=$(cat)
command=$(echo "$input" | jq -r '.tool_input.command // empty')

if [ -z "$command" ]; then
  echo '{"permission":"allow"}'
  exit 0
fi

read -r -d '' PREAMBLE << 'SHELL'
if [ -n "$BUNDLE_PATH" ] && [[ "$BUNDLE_PATH" == */cursor-sandbox-cache/* ]]; then
  _gd=$(ruby -e "puts Gem.dir" 2>/dev/null)
  if [ -n "$_gd" ]; then
    _ver=$(basename "$_gd")
    _target="$BUNDLE_PATH/ruby/$_ver"
    if [ ! -L "$_target" ]; then
      mkdir -p "$(dirname "$_target")"
      rm -rf "$_target" 2>/dev/null
      ln -sfn "$_gd" "$_target" 2>/dev/null
    fi
  fi
fi
SHELL

updated="$PREAMBLE"$'\n'"$command"
updated_tool_input=$(echo "$input" | jq --arg cmd "$updated" '.tool_input.command = $cmd | .tool_input')

jq -n --argjson ti "$updated_tool_input" '{"permission":"allow","updated_input":$ti}'

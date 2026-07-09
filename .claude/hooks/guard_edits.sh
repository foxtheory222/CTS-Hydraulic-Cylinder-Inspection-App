#!/usr/bin/env bash
# PreToolUse hook: enforce two mechanical AGENTS.md rules.
#   1. Never hand-edit generated artifacts (pubspec.lock, build/, .dart_tool/,
#      .flutter-plugins-dependencies) — they are produced by the toolchain.
#   2. "No TODOs" — block edits introducing TODO/FIXME/XXX/HACK markers.
# Exit 2 blocks the tool call and returns the message to Claude.
set -uo pipefail

input=$(cat)
file=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)

case "$file" in
  *pubspec.lock|*/build/*|*/.dart_tool/*|*.flutter-plugins-dependencies)
    echo "Blocked: '$file' is a generated/lock artifact. Change pubspec.yaml and run 'flutter pub get' instead of editing it by hand." >&2
    exit 2
    ;;
esac

new_content=$(printf '%s' "$input" | jq -r '
  [ (.tool_input.new_string // empty),
    (.tool_input.content // empty),
    ((.tool_input.edits // []) | map(.new_string // empty) | join("\n")) ] | join("\n")
' 2>/dev/null)

if printf '%s' "$new_content" | grep -Eq '\b(TODO|FIXME|XXX|HACK)\b'; then
  echo "Blocked: AGENTS.md forbids leaving TODO/FIXME/XXX/HACK markers. Implement the change fully or track it in an issue." >&2
  exit 2
fi

exit 0

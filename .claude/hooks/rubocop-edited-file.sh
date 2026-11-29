#!/bin/bash
# PostToolUse (Edit|Write): corrige o estilo do arquivo Ruby editado e devolve
# ao agente o que o RuboCop não conseguiu corrigir sozinho.
set -uo pipefail
source "$(dirname "$0")/env.sh"

file=$(jq -r '.tool_input.file_path // .tool_response.filePath // empty')
case "$file" in
  *.rb|*.rake|*/Gemfile|*.ru) ;;
  *) exit 0 ;;
esac
[ -f "$file" ] || exit 0

if ! output=$(bin/rubocop --autocorrect --format emacs --force-exclusion "$file" 2>&1); then
  echo "RuboCop: ofensas que precisam de correção manual em $file:" >&2
  echo "$output" | grep -v "\[Corrected\]" >&2
  exit 2
fi

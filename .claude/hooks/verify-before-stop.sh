#!/bin/bash
# Stop: se o turno mexeu em código, a suíte precisa estar verde antes de o
# agente encerrar. Vermelho → o turno continua com a falha como instrução.
set -uo pipefail
source "$(dirname "$0")/env.sh"

input=$(cat)
stop_hook_active=$(echo "$input" | jq -r '.stop_hook_active // false')

# Só verifica quando há mudança não commitada ou commit local não enviado em código.
code='app lib config db spec Gemfile Gemfile.lock'
changed=$(git status --porcelain -- $code)
if [ -z "$changed" ] && git rev-parse -q --verify '@{u}' >/dev/null; then
  changed=$(git diff --name-only '@{u}'...HEAD -- $code)
fi
[ -z "$changed" ] && exit 0

if ! pg_isready -q 2>/dev/null; then
  echo '{"systemMessage": "Verificação antes de encerrar pulada: Postgres não está rodando."}'
  exit 0
fi

if output=$(bundle exec rspec --format progress 2>&1); then
  exit 0
fi

summary=$(echo "$output" | sed -n '/^Failures:/,$p' | tail -60)
[ -z "$summary" ] && summary=$(echo "$output" | tail -40)

if [ "$stop_hook_active" = "true" ]; then
  # Já foi bloqueado uma vez neste ciclo: não prende o agente num laço,
  # mas deixa claro para quem está acompanhando que a suíte está vermelha.
  jq -n --arg msg "A suíte continua vermelha depois de uma tentativa de correção. Rode bundle exec rspec." \
    '{systemMessage: $msg}'
  exit 0
fi

jq -n --arg reason "A suíte (bundle exec rspec) está vermelha depois das suas mudanças. Corrija antes de encerrar; não enfraqueça nem apague testes para passar.

$summary" '{decision: "block", reason: $reason}'

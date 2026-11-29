#!/bin/bash
# Prepara a sessão de nuvem para o agente rodar bin/ci. O setup script do
# ambiente instala Ruby e gems quando o container nasce; este hook põe esse
# Ruby no PATH da sessão e cobre o que não sobrevive a um resume (Postgres
# parado) ou muda entre branches (Gemfile.lock, schema).
set -euo pipefail

if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  exit 0
fi

cd "${CLAUDE_PROJECT_DIR:-.}"

version=$(sed "s/^ruby-//" .ruby-version)
rubybin="/opt/rbenv/versions/$version/bin"
if [ ! -x "$rubybin/ruby" ]; then
  echo "AVISO: Ruby $version (.ruby-version) não está instalado; bin/ci não vai rodar."
  echo "Instale com: rbenv install config/ruby-build/$version (ou rbenv install $version)."
  exit 0
fi
export PATH="$rubybin:$PATH"
if [ -n "${CLAUDE_ENV_FILE:-}" ]; then
  echo "export PATH=\"$rubybin:\$PATH\"" >> "$CLAUDE_ENV_FILE"
fi

if ! pg_isready -q 2>/dev/null; then
  service postgresql start >/dev/null
fi

# Gems: só reinstala quando Gemfile/Gemfile.lock mudaram desde a última vez.
# O hash fica em tmp/, que o git ignora.
hashes=tmp/.session-start-bundle.sha256
if ! sha256sum --check --status "$hashes" 2>/dev/null; then
  rm -f "$hashes"
  bundle install --quiet
  sha256sum .claude/hooks/session-start.sh .ruby-version Gemfile Gemfile.lock > "$hashes"
fi

# Banco de teste no schema atual da branch.
RAILS_ENV=test bin/rails db:prepare >/dev/null

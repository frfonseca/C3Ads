# Carregado pelos hooks: entra na raiz do projeto e põe no PATH o Ruby de
# .ruby-version, quando instalado via rbenv (é como o ambiente de nuvem o instala).
cd "${CLAUDE_PROJECT_DIR:-$(git rev-parse --show-toplevel)}"
_rubybin="/opt/rbenv/versions/$(sed "s/^ruby-//" .ruby-version)/bin"
if [ -x "$_rubybin/ruby" ]; then
  export PATH="$_rubybin:$PATH"
fi
unset _rubybin

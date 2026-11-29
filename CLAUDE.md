# C3Ads — guia para agentes

Esteira de Instagram para dois negócios próprios (venda de um imóvel e uma
lavanderia): foto ou evento → conteúdo gerado → **aprovação humana** →
publicação → anúncio opcional. Rails 8.1, Postgres, Solid Queue, AASM, RubyLLM.

Este arquivo é um índice: fica abaixo de 100 linhas (o `bin/ci` confere).
Detalhe vai para `docs/`.

## Comandos

| Para | Rode |
|---|---|
| Tudo que o CI roda (lint, specs, auditorias, Brakeman) | `bin/ci` |
| Specs | `bundle exec rspec` |
| Estilo, corrigindo o que der | `bin/rubocop -a` |
| Painel em http://app.lvh.me:3000 | `bin/dev` |
| Jobs | `bin/jobs` |

O trabalho só está pronto com `bin/ci` verde.

## Invariantes — nunca quebrar

1. **Nada é publicado sem aprovação humana.** Aprovar é só por
   `Post#approve_by!`. Nunca escreva `state`, `approved_at` ou `approved_by`
   direto (`update`, `update_column(s)`, `update_all`, `write_attribute`).
   Prova em `spec/models/post_spec.rb`.
2. **Asset nasce privado.** Página pública nunca expõe asset privado
   (ex.: matrícula do imóvel).
3. **Anúncio nasce `PAUSED`**, no cliente real e no fake.
4. **Cookie de sessão preso a `app.<dominio>`**, nunca ao domínio-pai.
5. **Chamada externa só pelos clientes em `app/services/`**, cada um com fake.
   Teste nunca faz HTTP real.

Se uma tarefa parece exigir quebrar uma delas, pare e pergunte.

## Como trabalhar aqui

- PR sempre contra `main`; `main` só muda por PR (ruleset no GitHub).
- Testes de **integração primeiro** (request specs, jobs executados de verdade).
  Teste unitário é a última escolha.
- Bug encontrado → teste que reproduz primeiro, correção depois.
- Nunca apague, pule ou afrouxe um teste para ficar verde.
- Mensagens de commit e de PR em português.

## O harness deste repositório

Configurado em `.claude/settings.json`:

- **SessionStart**: põe o Ruby de `.ruby-version` no PATH, sobe o Postgres,
  roda `bundle install` se o Gemfile mudou e prepara o banco de teste.
- **Depois de editar um arquivo Ruby**: `bin/rubocop -a` nele; o que sobrar
  volta para você corrigir.
- **Antes de encerrar o turno**: se houve mudança em código, roda a suíte;
  vermelho bloqueia o encerramento.
- **Permissões**: push em `main`, force push, `kamal`, `credentials` e
  leitura de chaves e `.env` são negados.

Quando você errar do mesmo jeito pela segunda vez, ou o humano corrigir algo
seu, registre em `docs/harness/log.md` e proponha o guia ou sensor que teria
evitado.

## Onde está cada coisa

| Caminho | O quê |
|---|---|
| `README.md` | Como rodar, domínios, notas de compatibilidade |
| `docs/decisions/` | Decisões e seus porquês (ADRs) |
| `docs/harness/log.md` | Erros recorrentes de agentes e o que mudou no harness |
| `app/models/post.rb` | State machine e a invariante de aprovação |
| `app/services/meta/`, `app/services/content/` | Clientes externos e fakes |
| `lib/landing_page_constraint.rb` | Subdomínio → landing page |

Armadilhas conhecidas (detalhe no README): `json` fixada em 2.x; defaults de
colunas `jsonb` ficam no modelo, não no banco.

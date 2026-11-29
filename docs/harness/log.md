# Log do harness

Erros recorrentes de agentes e o que mudou no harness por causa deles.

Regra: o mesmo erro pela segunda vez, ou uma correção feita pelo humano, vira
uma entrada aqui com o guia (CLAUDE.md, `docs/`, skill) ou sensor (teste,
cop, hook, check do CI) que teria evitado. A entrada fecha quando a mudança
entra e o erro para de aparecer.

Formato:

```
## AAAA-MM-DD — título curto
- O que aconteceu:
- Por que o harness não pegou:
- Mudança: (link do PR)
- Status: aberto | fechado
```

## 2026-11-29 — Agente rodou bundle com o Ruby errado
- O que aconteceu: no ambiente de nuvem, `ruby`/`bundle` do PATH eram 3.3.6;
  o projeto exige o de `.ruby-version`. Gems foram instaladas para a versão
  errada e `bundle exec` não achava executáveis.
- Por que o harness não pegou: nada punha o Ruby certo no PATH da sessão.
- Mudança: setup script do ambiente instala o Ruby de `.ruby-version`;
  `.claude/hooks/session-start.sh` exporta o PATH e avisa se faltar.
- Status: fechado

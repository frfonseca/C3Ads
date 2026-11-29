# 0001 — Solid Queue como fila de jobs

Data: 2026-11-29. Status: aceita.

## Contexto

O repositório dizia duas coisas ao mesmo tempo. `config/application.rb` e o
Gemfile usavam Sidekiq (com Redis e `sidekiq-cron`), mas
`config/environments/production.rb` usava Solid Queue, que sobrescreve o
valor de `application.rb`. Os testes e o desenvolvimento exercitariam uma
fila diferente da de produção.

## Decisão

Solid Queue em desenvolvimento e produção, guardando a fila no Postgres, num
banco próprio (`queue`). Sem Redis.

- Testes usam o adaptador `:test` do Active Job; specs executam os jobs com
  `perform_enqueued_jobs`.
- As filas de `config/sidekiq.yml` passaram para `config/queue.yml`:
  `critical` antes de `default` num worker; `video` num worker próprio com 1
  thread (ffmpeg não compete com publicação numa VPS de 2 vCPU).
- Jobs recorrentes vão em `config/recurring.yml`, no lugar de `sidekiq-cron`.
- Em produção, os workers rodam dentro do Puma (`SOLID_QUEUE_IN_PUMA`) enquanto
  houver um servidor só.

## Consequências

- Uma dependência de infraestrutura a menos (Redis) em desenvolvimento, CI,
  staging e produção.
- `database.yml` ganhou os bancos `queue` (desenvolvimento e produção) e
  `cache`/`cable` (produção), que `production.rb`, `cache.yml` e `cable.yml`
  já esperavam.
- O painel `/sidekiq` saiu. Se for preciso ver a fila, avaliar
  `mission_control-jobs`.
- Throughput menor que o do Sidekiq, irrelevante no volume deste projeto.

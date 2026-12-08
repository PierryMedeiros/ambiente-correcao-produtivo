# Ambiente de correção de desafios Full Cycle

Este diretório é o ambiente de correção. O lote começa com `/corrigir-lote` seguido das entregas coladas da plataforma; o protocolo do orquestrador está em `.claude/commands/corrigir-lote.md`. Fora do lote, perguntas avulsas sobre desafios e skills também são respondidas daqui.

## Onde fica cada coisa

| Caminho | O que é |
|---|---|
| `.claude/skills/` | Skills `corrige-*`, que são a fonte da verdade de cada correção. É o repositório `devfullcycle/skills-challenge-corrections`, clonado aqui e ignorado por este git: commits das skills são feitos lá dentro, separados. |
| `.claude/agents/corretor-desafios.md` | Subagente que corrige UMA entrega. |
| `.claude/settings.json` | `FC_DOCKER_SLOTS=2`, até 10 subagentes, bloqueios de Docker. O `FC_HOME` desta máquina fica em `.claude/settings.local.json` (gerado pelo `setup.sh`). |
| `entregas/<slug>/` | Clones dos alunos (um por correção, nome = slug). |
| `lotes/<AAAA-MM-DD>-<n>/` | Dossiês na íntegra (`dossies/<índice>-<slug>.md`) e o resumo do lote. Não use `/tmp` para dossiês: o `/tmp` é limpo no reboot. |
| `/tmp/fc-<slug>/` | Arquivos de trabalho de cada correção (fichas, logs, overrides). Descartáveis. |
| `scripts/fc-docker-run.sh` | Controlador de slots do Docker. Todo `docker compose` de correção passa por ele. |
| `scripts/fc-compose-noports.sh`, `scripts/fc-slots-report.sh` | Override sem portas publicadas; relatório de slots (erra máximos e mistura histórico: filtre `logs/fc-slots.tsv` pela janela do lote). |
| `.cache/` | `fc-playwright` (Playwright + Chromium), `balcao-base`, `streamtube-base`, `images/` (imagem do MinIO). Compartilhados, nunca apague; o `setup.sh` recria. |
| `cleanDocker.sh` | Zera TODO o Docker da máquina e recria `entregas/`. |

Todo script e toda skill usam `$FC_HOME`. Se ele vier vazio, rode `./setup.sh`. Nunca escreva caminho absoluto de usuário em skill ou script novo.

## Regras do ambiente

- **Docker:** só pelo controlador (`$FC_HOME/scripts/fc-docker-run.sh <script>`), com `-p fc-<slug>` e `COMPOSE_PROJECT_NAME` exportado. Nada de `docker system prune`, `rm`, `rmi`, `kill` ou `volume rm` globais; `down` só no project name da própria correção.
- **`cleanDocker.sh`** só depois da última devolutiva, sem nenhum agente ativo e sem container de correção de pé. Ele apaga até containers alheios (hoje `mysql-db` e `convites-casamento-*`): se houver algum de pé, pergunte antes. Roda com `echo <senha> | sudo -S bash ./cleanDocker.sh` (sem tty); a senha está no `CLAUDE.local.md`.
- **Portas por agente**, para correções em paralelo não colidirem: Catraca 34xx; RH 181xx/182xx/184xx; helpdesk 183xx; tracing 185xx; rate limiter 186xx; codeflix 187xx; Ponte 17180/17181 e 17280/17281. Override com `ports: !override [...]` (sem a tag o Compose concatena). Quem precisa da 8000 fixa (RH com portas fixas no código do aluno, a versão de execução da esteira) roda sob o lock `/tmp/fc-port-8000.lock`, dentro do script, nunca em volta do controlador.
- **Slots:** `FC_DOCKER_SLOTS=2`. Catraca e Balcão rodam com `FC_DOCKER_SLOTS=1`. Não suba os slots: o WSL tem só 7,6 GB de RAM, e máquina carregada deixa vermelhos os testes de tempo.
- **Lote:** até 10 agentes ao mesmo tempo, práticos ou de leitura: a carga da máquina já é limitada pelos slots do Docker e pelos locks de porta. Dispare primeiro os longos (Catraca, Balcão, RH, StreamTube).
- **Rodadas prontas:** Catraca, Balcão e StreamTube (DoD) têm `corretor/` na skill. Na delegação, mande seguir a seção "use a rodada pronta" da SKILL; não deixe o agente escrever o próprio script, nem rodar a rodada com `timeout` em volta.
- **Esteira:** corrigida por análise estática (`corrige-esteira-acessos-nimbus`), porque a execução depende de chave paga do Gemini. A versão com execução fica preservada em `corrige-esteira-acessos-nimbus-executando-nao-usar`: não use.
- **Processos só por PID**: nada de `pkill -f` nem laço `pgrep -f`. Tool call de shell tem teto de 10 min: rodada longa vai em background pela ferramenta, nunca com `nohup ... & disown`.
- **Repositório público:** nunca versione dado de aluno (nome, e-mail, dossiê), chave ou senha. `entregas/`, `lotes/`, `logs/`, `.cache/` e `CLAUDE.local.md` estão no `.gitignore`.

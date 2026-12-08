# Ambiente de correção produtivo

Ambiente para corrigir em lote os desafios dos alunos da Full Cycle com Claude Code: um orquestrador recebe as entregas coladas da plataforma, delega cada uma a um subagente `corretor-desafios`, que segue a skill `corrige-*` do desafio, confere os vereditos e devolve as devolutivas.

## Montar do zero

Pré-requisitos da máquina: Linux ou WSL2, Docker (o usuário no grupo `docker`), Node.js LTS, `uv`, Python 3, `jq`, Java (PlantUML da arqueologia), `curl` e o `gh` autenticado (`gh auth login`). Também é preciso ter acesso de leitura ao repositório das skills, `devfullcycle/skills-challenge-corrections`.

```bash
git clone https://github.com/PierryMedeiros/ambiente-correcao-produtivo
cd ambiente-correcao-produtivo
./setup.sh
```

O `setup.sh` faz tudo o que o clone não traz, e pode ser rodado de novo a qualquer momento para conferir o ambiente:

1. Confere os programas acima.
2. **Clona as skills de correção direto em `.claude/skills/`.** Essa pasta é obrigatória: o Claude Code só reconhece skills de projeto em `.claude/skills/`. As skills são um repositório próprio, ignorado por este git; para atualizá-las, rode `./setup.sh` de novo ou faça `git pull` dentro de `.claude/skills`.
3. Grava o `FC_HOME` (o caminho desta pasta na sua máquina) em `.claude/settings.local.json`, que fica fora do git. Todos os scripts e skills usam essa variável.
4. Cria `entregas/`, `lotes/`, `logs/` e `.cache/`.
5. Monta os caches que as rodadas prontas usam: Playwright 1.65.2 com Chromium, e os repositórios base do Balcão e do StreamTube nos commits certos.
6. Cria os arquivos de segredo locais, que você precisa preencher:
   - `.claude/skills/corrige-esteira-acessos-nimbus/.env`: `GOOGLE_API_KEY`, a chave do Google AI Studio usada pela correção da esteira;
   - `CLAUDE.local.md`: a senha do sudo, que o orquestrador usa para rodar o `cleanDocker.sh` no fim do lote.

Termina com `Ambiente pronto` ou com a lista do que falta, marcado com `[!]`.

Se preferir montar à mão, clone as skills com o destino explícito, para não precisar renomear nada:

```bash
git clone https://github.com/devfullcycle/skills-challenge-corrections .claude/skills
```

## Rodar um lote

1. Abra o Claude Code **nesta pasta** (`cd ~/fullcycle/ambiente-correcao-produtivo && claude`). Aberto em outra pasta, ele não carrega estas configurações nem a memória do ambiente.
2. Digite `/corrigir-lote` e cole as entregas da plataforma.
3. Ao final: tabela de vereditos, devolutivas na ordem, tempos do lote e, se der, o `cleanDocker.sh`.

## Estrutura

| Caminho | Conteúdo | Versionado |
|---|---|---|
| `CLAUDE.md` | Regras do ambiente (carregadas em toda sessão) | sim |
| `.claude/commands/corrigir-lote.md` | Protocolo do orquestrador | sim |
| `.claude/agents/corretor-desafios.md` | Subagente corretor | sim |
| `.claude/settings.json` | Variáveis do ambiente e bloqueios de Docker | sim |
| `.claude/settings.local.json` | `FC_HOME` desta máquina (gerado pelo `setup.sh`) e permissões pessoais | não |
| `setup.sh` | Monta e confere o ambiente | sim |
| `CLAUDE.local.md` | Senha do sudo (gerado pelo `setup.sh`, você preenche) | não |
| `.claude/skills/` | Skills de correção (repo `skills-challenge-corrections`) | não |
| `scripts/` | Controlador de slots, override sem portas, relatório | sim |
| `cleanDocker.sh` | Zera o Docker da máquina e recria `entregas/` | sim |
| `entregas/` | Clones dos alunos | não |
| `lotes/` | Dossiês e resumos de cada lote | não |
| `logs/fc-slots.tsv` | Histórico do controlador de slots | não |
| `.cache/` | Playwright, repositórios base e imagens (gerado pelo `setup.sh`) | não |

## Variáveis

| Variável | Valor | Para quê |
|---|---|---|
| `FC_HOME` | caminho absoluto desta pasta (em `.claude/settings.local.json`, gravado pelo `setup.sh`) | usado por todos os scripts e skills |
| `FC_DOCKER_SLOTS` | `2` | correções com Docker ao mesmo tempo |
| `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS` | `10` | agentes ao mesmo tempo (no máximo 6 práticos, pela regra do `CLAUDE.md`) |
| `CLAUDE_CODE_SUBAGENT_MODEL` | `claude-sonnet-5-5` | modelo dos corretores (o `model:` do `corretor-desafios.md` vale mais e está igual) |
| `model` / `effortLevel` | `claude-sonnet-5-5` / `high` | modelo e esforço do orquestrador (a sessão aberta nesta pasta) |
| `effort:` no `corretor-desafios.md` | `medium` | esforço dos corretores |

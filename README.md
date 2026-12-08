# Ambiente de correção produtivo

Ambiente para corrigir em lote os desafios dos alunos da Full Cycle com Claude Code: um orquestrador recebe as entregas coladas da plataforma, delega cada uma a um subagente `corretor-desafios`, que segue a skill `corrige-*` do desafio, confere os vereditos e devolve as devolutivas.

## Montar do zero

```bash
cd ~/fullcycle
git clone https://github.com/PierryMedeiros/ambiente-correcao-produtivo
cd ambiente-correcao-produtivo

# 1. Skills de correção (repositório próprio, ignorado por este git)
git clone https://github.com/devfullcycle/skills-challenge-corrections .claude/skills

# 2. Ajuste FC_HOME em .claude/settings.json para o caminho absoluto desta pasta

# 3. Segredos locais (nunca versionados)
#    - .claude/skills/corrige-esteira-acessos-nimbus/.env  (modelo: .env.exemplo: GOOGLE_API_KEY e MODELO_CORRECAO)
#    - CLAUDE.local.md com a senha do sudo, usada pelo cleanDocker.sh (ver abaixo)

# 4. Caches compartilhados em .cache/ (as rodadas prontas dependem deles)
mkdir -p .cache/fc-playwright && (cd .cache/fc-playwright && npm init -y >/dev/null && npm i playwright && npx playwright install chromium)
git clone https://github.com/devfullcycle/mba-ia-desafio-harness-legado .cache/balcao-base && git -C .cache/balcao-base checkout e515681 && (cd .cache/balcao-base/blackbox && npm ci)
git clone https://github.com/devfullcycle/mba-ia-greenfield-project .cache/streamtube-base && git -C .cache/streamtube-base checkout 8459b2f
```

O `CLAUDE.local.md` é lido pelo Claude Code junto com o `CLAUDE.md`, mas fica fora do git. Exemplo:

```markdown
# Local (não versionar)
- Senha do sudo (cleanDocker.sh): <senha>
```

Pré-requisitos da máquina: Docker, Node.js LTS, `uv`, Python 3, `jq`, `gh` autenticado, Java (PlantUML da arqueologia).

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
| `.claude/skills/` | Skills de correção (repo `skills-challenge-corrections`) | não |
| `scripts/` | Controlador de slots, override sem portas, relatório | sim |
| `cleanDocker.sh` | Zera o Docker da máquina e recria `entregas/` | sim |
| `entregas/` | Clones dos alunos | não |
| `lotes/` | Dossiês e resumos de cada lote | não |
| `logs/fc-slots.tsv` | Histórico do controlador de slots | não |
| `.cache/` | Playwright e repositórios base | não |

## Variáveis (`.claude/settings.json`)

| Variável | Valor | Para quê |
|---|---|---|
| `FC_HOME` | caminho absoluto desta pasta | usado por todos os scripts e skills |
| `FC_DOCKER_SLOTS` | `2` | correções com Docker ao mesmo tempo |
| `CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS` | `10` | agentes ao mesmo tempo (no máximo 6 práticos, pela regra do `CLAUDE.md`) |
| `CLAUDE_CODE_SUBAGENT_MODEL` | modelo dos corretores | |

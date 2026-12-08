#!/usr/bin/env bash
: "${FC_HOME:?FC_HOME nao definido: abra o Claude Code na pasta do ambiente de correcao (ver .claude/settings.json)}"
# Gera um override de Compose que DESPUBLICA todas as portas de host do projeto.
#
# Motivo: `docker compose -p fc-<slug>` isola nome de container, rede e volume,
# mas NAO isola porta publicada. Dois corretores rodando o mesmo template ao
# mesmo tempo brigam por `0.0.0.0:9000`, `6379`, `1025`, `3000` e afins. O erro
# tipico e `Bind for 0.0.0.0:9000 failed: port is already allocated`, e o caso
# pior e silencioso: o `curl` do corretor responde a partir do processo de OUTRO
# corretor que ja ocupava a porta, e o dossie sai com evidencia falsa.
#
# Com as portas despublicadas, os servicos continuam se enxergando pela rede do
# Compose (host = nome do servico, que e justamente a convencao que estes
# projetos exigem). Toda interacao do corretor passa a ser por
# `docker compose exec`, de dentro da stack.
#
# Uso:
#   cd <diretorio-do-projeto-com-compose>
#   OV=$($FC_HOME/scripts/fc-compose-noports.sh <slug>)
#   docker compose -p "fc-<slug>" -f compose.yaml -f "$OV" up -d --build
#
# Argumentos:
#   $1  slug do aluno/desafio (obrigatorio)
#   $2  caminho do compose (opcional; por padrao o Compose descobre sozinho)
#
# Saida: imprime no stdout o caminho do override gerado.
#        0  override gerado
#        1  nao consegui listar os servicos do projeto
#        2  uso incorreto

set -uo pipefail

SLUG="${1:-}"
COMPOSE_FILE="${2:-}"

if [ -z "$SLUG" ]; then
  echo "fc-compose-noports: falta o slug." >&2
  echo "uso: $0 <slug> [arquivo-compose]" >&2
  exit 2
fi

# O slug vira nome de projeto do Compose (`-p fc-<slug>`), que so aceita
# minusculas, digitos, hifen e underscore. Falhar aqui e melhor do que falhar
# depois no `up`, com a stack meio subida.
if ! printf '%s' "$SLUG" | grep -qE '^[a-z0-9][a-z0-9_-]*$'; then
  echo "fc-compose-noports: slug invalido: '$SLUG'" >&2
  echo "  Use so minusculas, digitos, hifen e underscore (ex: joao-streamtube)." >&2
  exit 2
fi

args=()
if [ -n "$COMPOSE_FILE" ]; then
  if [ ! -f "$COMPOSE_FILE" ]; then
    echo "fc-compose-noports: compose nao encontrado: '$COMPOSE_FILE'" >&2
    exit 2
  fi
  args+=(-f "$COMPOSE_FILE")
fi

services=$(docker compose ${args[@]+"${args[@]}"} config --services 2>/dev/null)

if [ -z "$services" ]; then
  echo "fc-compose-noports: nao consegui listar os servicos." >&2
  echo "  Rode a partir do diretorio que contem o compose, ou passe o caminho em \$2." >&2
  echo "  Se o compose depende de .env, crie o .env antes (cp .env.example .env)." >&2
  exit 1
fi

OUT="/tmp/fc-${SLUG}/compose.noports.yaml"
mkdir -p "$(dirname "$OUT")" 2>/dev/null

{
  echo "# Gerado por fc-compose-noports.sh para o slug '${SLUG}'."
  echo "# Despublica as portas de host para nao colidir com outros corretores."
  echo "# Arquivo de correcao, fora do repositorio do aluno. Nao versionar."
  echo "services:"
  while IFS= read -r svc; do
    [ -n "$svc" ] || continue
    printf '  %s:\n    ports: !override []\n' "$svc"
  done <<< "$services"
} > "$OUT"

echo "$OUT"
